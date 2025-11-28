#!/bin/bash
# Prime Spark AI - NAS Security Hardening
# Implements fail2ban + UFW firewall + monitoring

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
TAILSCALE_SUBNET="100.0.0.0/8"
LOCAL_SUBNET="192.168.1.0/24"
ADMIN_EMAIL="admin@primespark.local"
BAN_TIME="3600"        # 1 hour
FIND_TIME="600"        # 10 minutes
MAX_RETRY="5"

echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}Prime Spark AI - NAS Security Hardening${NC}"
echo -e "${GREEN}======================================${NC}"
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Please run with sudo${NC}"
    exit 1
fi

echo -e "${YELLOW}Step 1/5: Installing fail2ban...${NC}"
apt update > /dev/null 2>&1
apt install -y fail2ban > /dev/null 2>&1
echo -e "${GREEN}✓ Fail2ban installed${NC}"

echo ""
echo -e "${YELLOW}Step 2/5: Configuring fail2ban jails...${NC}"

# Create fail2ban local configuration
cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
# Ban settings
bantime  = 3600
findtime = 600
maxretry = 5

# Notification (configure email/webhook later)
destemail = admin@primespark.local
sender = fail2ban@nas.primespark.local
action = %(action_mwl)s

# Ignore Tailscale IPs and local network
ignoreip = 127.0.0.1/8 ::1 100.0.0.0/8 192.168.1.0/24

[sshd]
enabled = true
port    = ssh
logpath = /var/log/auth.log
maxretry = 5
bantime = 3600

[sshd-ddos]
enabled = true
port    = ssh
logpath = /var/log/auth.log
maxretry = 10
bantime = 1800

# NFS protection (monitor rpcbind)
[rpcbind]
enabled = true
port    = 111,2049,20048
logpath = /var/log/syslog
maxretry = 5
bantime = 3600
filter = rpcbind

# Portainer protection
[portainer]
enabled = true
port    = 9001
logpath = /var/log/docker.log
maxretry = 5
bantime = 3600
filter = portainer

# SMB/Samba protection (if enabled)
[samba]
enabled = false
port    = 445,139
logpath = /var/log/samba/log.*
maxretry = 3
bantime = 7200
EOF

echo -e "${GREEN}✓ Fail2ban jails configured${NC}"

# Create custom filters
echo ""
echo -e "${YELLOW}Creating custom fail2ban filters...${NC}"

# RPC/NFS filter
cat > /etc/fail2ban/filter.d/rpcbind.conf << 'EOF'
[Definition]
failregex = ^.*rpcbind.*refused connect from <HOST>
            ^.*nfsd.*NFSPROC.*<HOST>.*authentication failed
ignoreregex =
EOF

# Portainer filter
cat > /etc/fail2ban/filter.d/portainer.conf << 'EOF'
[Definition]
failregex = ^.*portainer.*authentication failed.*from <HOST>
            ^.*Failed login attempt from <HOST>
ignoreregex =
EOF

echo -e "${GREEN}✓ Custom filters created${NC}"

echo ""
echo -e "${YELLOW}Step 3/5: Installing and configuring UFW...${NC}"

apt install -y ufw > /dev/null 2>&1

# Reset UFW to defaults
ufw --force reset > /dev/null 2>&1

# Default policies
ufw default deny incoming
ufw default allow outgoing

# Allow Tailscale subnet (all infrastructure)
ufw allow from $TAILSCALE_SUBNET comment "Tailscale mesh network"

# Allow local network
ufw allow from $LOCAL_SUBNET comment "Local network"

# Explicit service rules (redundant but clear)
ufw allow from $TAILSCALE_SUBNET to any port 22 proto tcp comment "SSH from Tailscale"
ufw allow from $TAILSCALE_SUBNET to any port 2049 proto tcp comment "NFS from Tailscale"
ufw allow from $TAILSCALE_SUBNET to any port 111 proto tcp comment "RPC from Tailscale"
ufw allow from $TAILSCALE_SUBNET to any port 9100 proto tcp comment "Node exporter"
ufw allow from $TAILSCALE_SUBNET to any port 9001 proto tcp comment "Portainer agent"

# Rate limiting on SSH
ufw limit from $TAILSCALE_SUBNET to any port 22 proto tcp comment "Rate limit SSH"

# Enable UFW
echo "y" | ufw enable > /dev/null 2>&1

echo -e "${GREEN}✓ UFW firewall configured and enabled${NC}"

echo ""
echo -e "${YELLOW}Step 4/5: Setting up fail2ban metrics exporter...${NC}"

# Create fail2ban metrics exporter script
mkdir -p /usr/local/bin/fail2ban-exporter
cat > /usr/local/bin/fail2ban-exporter/exporter.sh << 'EXPORTEOF'
#!/bin/bash
# Fail2ban Prometheus Exporter
# Exports fail2ban statistics to Prometheus textfile collector

METRICS_DIR="/var/lib/node_exporter/textfile_collector"
METRICS_FILE="$METRICS_DIR/fail2ban.prom"
TEMP_FILE="$METRICS_FILE.$$"

mkdir -p "$METRICS_DIR"

{
    echo "# HELP fail2ban_banned_ips Number of banned IPs per jail"
    echo "# TYPE fail2ban_banned_ips gauge"

    # Get list of jails
    jails=$(fail2ban-client status | grep "Jail list" | sed 's/.*Jail list:\s*//' | tr ',' '\n' | xargs)

    for jail in $jails; do
        # Get ban count for each jail
        banned=$(fail2ban-client status "$jail" | grep "Currently banned" | awk '{print $NF}')
        total=$(fail2ban-client status "$jail" | grep "Total banned" | awk '{print $NF}')

        echo "fail2ban_banned_ips{jail=\"$jail\"} $banned"
        echo "fail2ban_total_bans{jail=\"$jail\"} $total"
    done

    echo "# HELP fail2ban_jail_status Status of fail2ban jail (1=active, 0=inactive)"
    echo "# TYPE fail2ban_jail_status gauge"

    for jail in $jails; do
        status=$(fail2ban-client status "$jail" 2>/dev/null && echo 1 || echo 0)
        echo "fail2ban_jail_status{jail=\"$jail\"} $status"
    done
} > "$TEMP_FILE"

mv "$TEMP_FILE" "$METRICS_FILE"
EXPORTEOF

chmod +x /usr/local/bin/fail2ban-exporter/exporter.sh

# Create systemd service for exporter
cat > /etc/systemd/system/fail2ban-exporter.service << 'SERVICEEOF'
[Unit]
Description=Fail2ban Prometheus Exporter
After=fail2ban.service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/fail2ban-exporter/exporter.sh
User=root

[Install]
WantedBy=multi-user.target
SERVICEEOF

# Create systemd timer (run every minute)
cat > /etc/systemd/system/fail2ban-exporter.timer << 'TIMEREOF'
[Unit]
Description=Run fail2ban exporter every minute

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min

[Install]
WantedBy=timers.target
TIMEREOF

systemctl daemon-reload
systemctl enable fail2ban-exporter.timer
systemctl start fail2ban-exporter.timer

echo -e "${GREEN}✓ Fail2ban metrics exporter configured${NC}"

echo ""
echo -e "${YELLOW}Step 5/5: Starting services...${NC}"

# Restart fail2ban with new configuration
systemctl restart fail2ban
systemctl enable fail2ban

# Verify services
if systemctl is-active --quiet fail2ban; then
    echo -e "${GREEN}✓ Fail2ban is running${NC}"
else
    echo -e "${RED}✗ Fail2ban failed to start${NC}"
    journalctl -u fail2ban -n 20 --no-pager
    exit 1
fi

if systemctl is-active --quiet fail2ban-exporter.timer; then
    echo -e "${GREEN}✓ Fail2ban exporter is running${NC}"
else
    echo -e "${RED}✗ Fail2ban exporter timer failed to start${NC}"
fi

echo ""
echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}Security Hardening Complete!${NC}"
echo -e "${GREEN}======================================${NC}"
echo ""

# Display status
echo -e "${YELLOW}Service Status:${NC}"
fail2ban-client status
echo ""

echo -e "${YELLOW}UFW Status:${NC}"
ufw status numbered
echo ""

echo -e "${YELLOW}Active Jails:${NC}"
fail2ban-client status | grep "Jail list"
echo ""

echo -e "${YELLOW}Metrics Available:${NC}"
if [ -f /var/lib/node_exporter/textfile_collector/fail2ban.prom ]; then
    echo -e "${GREEN}✓ Fail2ban metrics: /var/lib/node_exporter/textfile_collector/fail2ban.prom${NC}"
    echo "   (Accessible via node_exporter on port 9100)"
else
    echo -e "${YELLOW}  Metrics will be available after first collection cycle (1 minute)${NC}"
fi
echo ""

echo -e "${YELLOW}Next Steps:${NC}"
echo "  1. Deploy Prometheus alert rules on primecore1"
echo "  2. Update Grafana dashboard with security panels"
echo "  3. Test fail2ban with: fail2ban-client status sshd"
echo "  4. Monitor metrics at: http://100.101.179.98:9100/metrics"
echo ""

echo -e "${GREEN}Security configuration saved to:${NC}"
echo "  - /etc/fail2ban/jail.local"
echo "  - /etc/fail2ban/filter.d/*.conf"
echo "  - /usr/local/bin/fail2ban-exporter/exporter.sh"
echo ""
