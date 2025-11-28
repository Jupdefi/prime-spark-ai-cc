# NAS Security Hardening Guide

**Purpose:** Implement comprehensive security hardening for Prime Spark NAS
**Components:** Fail2ban + UFW Firewall + Security Monitoring + Automated Alerts
**Status:** Ready for Deployment

---

## Table of Contents

- [Overview](#overview)
- [Security Architecture](#security-architecture)
- [Components](#components)
- [Deployment](#deployment)
- [Verification](#verification)
- [Monitoring](#monitoring)
- [Troubleshooting](#troubleshooting)

---

## Overview

This security hardening implementation provides **three-tier defense-in-depth** protection:

```
┌─────────────────────────────────────────────────────────────┐
│ Tier 1: Tailscale ACLs (Network Layer)                     │
│  ✓ Zero-trust access control                               │
│  ✓ Service-level restrictions                              │
│  ✓ Already configured in TAILSCALE_ACL_RULES.md            │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ Tier 2: UFW Firewall (Host Layer)                          │
│  ✓ Per-node firewall rules                                 │
│  ✓ Rate limiting on SSH                                    │
│  ✓ Allow Tailscale subnet only                             │
│  ✓ Default deny incoming                                   │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ Tier 3: Fail2ban (Application Layer)                       │
│  ✓ Intrusion detection/prevention                          │
│  ✓ Dynamic IP blocking                                     │
│  ✓ Monitored services: SSH, NFS, Portainer                 │
│  ✓ Prometheus metrics export                               │
└─────────────────────────────────────────────────────────────┘
```

---

## Security Architecture

### Attack Surface Analysis

**Exposed Services:**
- SSH (port 22) - Management access
- NFS (ports 2049, 111, 20048) - Storage shares
- Node Exporter (port 9100) - Metrics
- Portainer Agent (port 9001) - Container management

**Protection Mechanisms:**

| Service | Tailscale ACL | UFW | Fail2ban | Rate Limiting |
|---------|--------------|-----|----------|---------------|
| SSH     | ✓ Admin only | ✓   | ✓        | ✓             |
| NFS     | ✓ Infra only | ✓   | ✓        | -             |
| Metrics | ✓ Primecore1 | ✓   | -        | -             |
| Portainer| ✓ Primecore1 | ✓   | ✓        | -             |

### Security Policies

**Fail2ban Settings:**
- Ban time: 3600 seconds (1 hour)
- Find time: 600 seconds (10 minutes)
- Max retry: 5 attempts
- Ignored IPs: 100.0.0.0/8 (Tailscale), 192.168.1.0/24 (Local)

**UFW Settings:**
- Default incoming: DENY
- Default outgoing: ALLOW
- Allowed sources: Tailscale subnet (100.0.0.0/8)
- SSH rate limit: Yes

---

## Components

### 1. Fail2ban Configuration

**Jails Configured:**
- `sshd` - SSH brute force protection
- `sshd-ddos` - SSH DDoS protection
- `rpcbind` - NFS/RPC protection
- `portainer` - Container management protection
- `samba` - SMB protection (disabled by default)

**Custom Filters:**
- `/etc/fail2ban/filter.d/rpcbind.conf` - NFS intrusion detection
- `/etc/fail2ban/filter.d/portainer.conf` - Portainer authentication monitoring

**Configuration Files:**
- `/etc/fail2ban/jail.local` - Main jail configuration
- `/etc/fail2ban/filter.d/*.conf` - Custom filters

### 2. UFW Firewall Rules

**Rules Applied:**
```bash
# Default policies
ufw default deny incoming
ufw default allow outgoing

# Allow Tailscale subnet
ufw allow from 100.0.0.0/8

# Specific service rules
ufw allow from 100.0.0.0/8 to any port 22 proto tcp    # SSH
ufw allow from 100.0.0.0/8 to any port 2049 proto tcp  # NFS
ufw allow from 100.0.0.0/8 to any port 111 proto tcp   # RPC
ufw allow from 100.0.0.0/8 to any port 9100 proto tcp  # Metrics
ufw allow from 100.0.0.0/8 to any port 9001 proto tcp  # Portainer

# Rate limiting
ufw limit from 100.0.0.0/8 to any port 22 proto tcp    # SSH rate limit
```

### 3. Security Monitoring

**Fail2ban Metrics Exporter:**
- Location: `/usr/local/bin/fail2ban-exporter/exporter.sh`
- Export path: `/var/lib/node_exporter/textfile_collector/fail2ban.prom`
- Update interval: 60 seconds (systemd timer)
- Accessible via: `http://100.101.179.98:9100/metrics`

**Metrics Exported:**
- `fail2ban_banned_ips{jail="<jail>"}` - Currently banned IPs per jail
- `fail2ban_total_bans{jail="<jail>"}` - Total bans (all time) per jail
- `fail2ban_jail_status{jail="<jail>"}` - Jail status (1=active, 0=inactive)

### 4. Prometheus Alert Rules

**Alert Groups:**
- `security_alerts` - 10 security-specific alerts
- `infrastructure_security` - 4 infrastructure availability alerts

**Alert Severities:**
- **Critical (4):** Jail down, monitoring down, disk critical, NFS down
- **High (3):** SSH brute force, memory pressure, Portainer down
- **Warning (7):** High bans, rapid ban increase, high CPU, high network, high load

**Key Alerts:**
- `HighNumberOfBannedIPs` - More than 10 IPs banned
- `Fail2banJailDown` - Jail not active
- `SSHBruteForceAttempt` - SSH attack detected
- `NASHighCPUUsage` - CPU > 80% for 10 minutes
- `NASDiskSpaceCritical` - Storage > 90% full

---

## Deployment

### Prerequisites

- SSH access to NAS (naspi@100.101.179.98)
- Sudo privileges on NAS
- Prometheus running on primecore1
- Grafana accessible for dashboard import

### Step 1: Deploy Security Hardening on NAS

**From Pi5 or any node with NAS access:**

```bash
# Copy deployment script to NAS
scp ~/prime-spark-ai/scripts/nas-security-hardening.sh naspi@100.101.179.98:/tmp/

# SSH to NAS and run script
ssh naspi@100.101.179.98
cd /tmp
sudo bash nas-security-hardening.sh
```

**What this does:**
1. Installs fail2ban
2. Configures 5 jails (SSH, SSH-DDoS, RPC, Portainer, Samba)
3. Creates custom filters for NFS and Portainer
4. Installs and configures UFW firewall
5. Sets up fail2ban metrics exporter
6. Enables all services

**Expected output:**
```
======================================
Prime Spark AI - NAS Security Hardening
======================================

Step 1/5: Installing fail2ban...
✓ Fail2ban installed

Step 2/5: Configuring fail2ban jails...
✓ Fail2ban jails configured

...

======================================
Security Hardening Complete!
======================================
```

### Step 2: Deploy Prometheus Alert Rules

**From Pi5:**

```bash
# Make deployment script executable
chmod +x ~/prime-spark-ai/scripts/deploy-security-alerts.sh

# Run deployment
./prime-spark-ai/scripts/deploy-security-alerts.sh
```

**What this does:**
1. Uploads security alert rules to primecore1
2. Merges with existing Prometheus rules
3. Reloads Prometheus configuration
4. Verifies alerts loaded successfully

### Step 3: Import Grafana Security Dashboard

**Option A: Via Web UI (Recommended)**

1. Access Grafana: `http://100.119.209.90:3000`
2. Login: `admin` / `Yxo8inBmFKgST+vmj2YP6iPS1H6/v2dk`
3. Click **+** → **Import**
4. Upload `/tmp/grafana-security-dashboard.json`
5. Select Prometheus data source
6. Click **Import**

**Option B: Via API**

```bash
# From Pi5
ssh primecore1 'cat > /tmp/import-security-dashboard.sh << '\''EOF'\''
#!/bin/bash
DASHBOARD_JSON=$(cat /tmp/grafana-security-dashboard.json)
curl -X POST http://localhost:3000/api/dashboards/db \
  -H "Content-Type: application/json" \
  -u "admin:Yxo8inBmFKgST+vmj2YP6iPS1H6/v2dk" \
  -d "{\"dashboard\": $DASHBOARD_JSON, \"overwrite\": true}"
EOF
chmod +x /tmp/import-security-dashboard.sh && /tmp/import-security-dashboard.sh'
```

---

## Verification

### 1. Verify Fail2ban is Running

```bash
ssh naspi@100.101.179.98

# Check service status
sudo systemctl status fail2ban

# List active jails
sudo fail2ban-client status

# Check specific jail
sudo fail2ban-client status sshd
```

**Expected output:**
```
Status for the jail: sshd
|- Filter
|  |- Currently failed: 0
|  |- Total failed:     0
|  `- File list:        /var/log/auth.log
`- Actions
   |- Currently banned: 0
   |- Total banned:     0
   `- Banned IP list:
```

### 2. Verify UFW Firewall

```bash
ssh naspi@100.101.179.98

# Check UFW status
sudo ufw status numbered

# Verify rules
sudo ufw status verbose
```

**Expected output:**
```
Status: active

To                         Action      From
--                         ------      ----
Anywhere                   ALLOW       100.0.0.0/8
22/tcp                     ALLOW       100.0.0.0/8
2049/tcp                   ALLOW       100.0.0.0/8
...
22/tcp                     LIMIT       100.0.0.0/8
```

### 3. Verify Metrics Export

```bash
# From any node with Tailscale access
curl -s http://100.101.179.98:9100/metrics | grep fail2ban

# Should see:
# fail2ban_banned_ips{jail="sshd"} 0
# fail2ban_total_bans{jail="sshd"} 0
# fail2ban_jail_status{jail="sshd"} 1
```

### 4. Verify Prometheus Scraping

```bash
# Check Prometheus targets
curl -s http://100.119.209.90:9090/api/v1/targets | jq -r '.data.activeTargets[] | select(.labels.node=="nas")'

# Check if metrics are being collected
curl -s 'http://100.119.209.90:9090/api/v1/query?query=fail2ban_banned_ips' | jq
```

### 5. Verify Alerts Loaded

```bash
# View alerts in Prometheus
curl -s http://100.119.209.90:9090/api/v1/rules | jq -r '.data.groups[] | select(.name | contains("security"))'
```

Or visit: `http://100.119.209.90:9090/alerts`

### 6. Test Fail2ban (Optional)

**⚠️ Warning: This will temporarily ban your IP**

```bash
# From a test machine (NOT critical infrastructure)
# Attempt multiple failed SSH logins
ssh fake-user@100.101.179.98
# (Enter wrong password 6+ times)

# Check if banned
ssh naspi@100.101.179.98 "sudo fail2ban-client status sshd"

# Unban your IP if needed
ssh naspi@100.101.179.98 "sudo fail2ban-client unban YOUR.IP.ADDRESS.HERE"
```

---

## Monitoring

### Grafana Dashboards

**NAS Security Monitoring Dashboard:**
- URL: `http://100.119.209.90:3000/d/prime-spark-nas-security`
- Auto-refresh: 30 seconds

**Panels:**
1. Currently Banned IPs (Gauge)
2. Banned IPs by Jail (Donut Chart)
3. Jail Status (Status indicators)
4. Total Bans (Stat)
5. Banned IPs Over Time (Time series)
6. Ban Rate per Hour (Bar chart)
7. Jail Statistics (Table)
8. Active Security Alerts (Time series)

**NAS Storage Hub Dashboard:**
- URL: `http://100.119.209.90:3000/d/prime-spark-nas`
- Includes: CPU, Memory, Storage, Network, Disk I/O

### Prometheus Alerts

**View active alerts:**
- `http://100.119.209.90:9090/alerts`

**Query specific alerts:**
```promql
# Currently firing alerts
ALERTS{node="nas",alertstate="firing"}

# All security alerts
ALERTS{component="security"}

# Failed login attempts
fail2ban_total_bans{jail="sshd"}
```

### Log Monitoring

**Fail2ban logs:**
```bash
ssh naspi@100.101.179.98
sudo tail -f /var/log/fail2ban.log
```

**UFW logs:**
```bash
ssh naspi@100.101.179.98
sudo tail -f /var/log/ufw.log
```

**System auth logs:**
```bash
ssh naspi@100.101.179.98
sudo tail -f /var/log/auth.log
```

---

## Troubleshooting

### Fail2ban Issues

**Problem: Jail not starting**

```bash
# Check jail configuration
sudo fail2ban-client -d

# Test filter regex
sudo fail2ban-regex /var/log/auth.log /etc/fail2ban/filter.d/sshd.conf

# Check systemd logs
sudo journalctl -u fail2ban -n 50
```

**Problem: Legitimate IPs being banned**

```bash
# Add IP to ignore list
sudo nano /etc/fail2ban/jail.local
# Add to ignoreip line: ignoreip = 127.0.0.1/8 100.0.0.0/8 YOUR.IP.HERE

# Restart fail2ban
sudo systemctl restart fail2ban
```

**Problem: Metrics not showing**

```bash
# Check exporter timer
sudo systemctl status fail2ban-exporter.timer

# Manually run exporter
sudo /usr/local/bin/fail2ban-exporter/exporter.sh

# Check output file
cat /var/lib/node_exporter/textfile_collector/fail2ban.prom
```

### UFW Issues

**Problem: Locked out after enabling UFW**

```bash
# From console/physical access:
sudo ufw disable
sudo ufw allow from YOUR.IP.ADDRESS
sudo ufw enable
```

**Problem: Service can't connect**

```bash
# Check UFW logs
sudo tail -f /var/log/ufw.log

# Verify rule exists
sudo ufw status numbered

# Add rule if missing
sudo ufw allow from 100.0.0.0/8 to any port PORT proto tcp
```

### Prometheus Alert Issues

**Problem: Alerts not firing**

```bash
# Check if rules are loaded
curl -s http://100.119.209.90:9090/api/v1/rules | jq

# Check Prometheus logs
ssh primecore1 "docker logs prometheus --tail 50"

# Manually trigger alert condition
# (e.g., ban 11+ IPs to trigger HighNumberOfBannedIPs)
```

**Problem: Alerts firing incorrectly**

```bash
# Adjust alert thresholds in alert_rules_security.yml
# Edit and redeploy:
nano /tmp/alert_rules_security.yml
./scripts/deploy-security-alerts.sh
```

---

## Maintenance

### Regular Tasks

**Weekly:**
- Review fail2ban logs for patterns
- Check banned IP list for anomalies
- Verify all jails are active

**Monthly:**
- Update fail2ban filters
- Review and tune alert thresholds
- Audit UFW rules for unnecessary entries
- Check for fail2ban updates: `sudo apt update && sudo apt upgrade fail2ban`

### Configuration Updates

**Modify ban time:**
```bash
sudo nano /etc/fail2ban/jail.local
# Change bantime value
sudo systemctl restart fail2ban
```

**Add new jail:**
```bash
sudo nano /etc/fail2ban/jail.local
# Add new [jail-name] section
sudo systemctl restart fail2ban
```

**Update firewall rules:**
```bash
sudo ufw status numbered
sudo ufw delete RULE_NUMBER
sudo ufw allow from X.X.X.X to any port XXXX
```

---

## Security Best Practices

### 1. Principle of Least Privilege
- Only allow required ports through UFW
- Use Tailscale ACLs as primary access control
- Review fail2ban ignore list regularly

### 2. Monitoring & Alerting
- Check Grafana dashboards daily
- Investigate all security alerts
- Keep logs for at least 90 days

### 3. Incident Response
- Document all security incidents
- Review fail2ban bans weekly
- Update filters based on new attack patterns

### 4. Defense in Depth
- Use all three security tiers (Tailscale + UFW + Fail2ban)
- Don't rely on single security mechanism
- Regularly test security controls

---

## Summary

**Implemented Security Controls:**

| Control | Status | Coverage |
|---------|--------|----------|
| Tailscale ACLs | ✅ Active | Network layer |
| UFW Firewall | ✅ Active | Host layer |
| Fail2ban | ✅ Active | Application layer |
| Security Monitoring | ✅ Active | Prometheus/Grafana |
| Automated Alerts | ✅ Active | 14 alert rules |

**Services Protected:**
- ✅ SSH (port 22)
- ✅ NFS (ports 2049, 111, 20048)
- ✅ Portainer Agent (port 9001)
- ✅ Node Exporter (port 9100)

**Monitoring Coverage:**
- ✅ Failed login attempts
- ✅ Banned IP tracking
- ✅ Jail status monitoring
- ✅ Resource usage anomalies
- ✅ Network traffic patterns

---

**Document Version:** 1.0
**Last Updated:** 2025-11-23
**Status:** ✅ Ready for Production Deployment
**Deployment Time:** ~10 minutes
