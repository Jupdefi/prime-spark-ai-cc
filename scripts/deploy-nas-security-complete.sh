#!/bin/bash
# Prime Spark AI - Complete NAS Security Deployment
# Orchestrates all security hardening steps

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}=============================================${NC}"
echo -e "${BLUE}Prime Spark AI - Complete Security Deployment${NC}"
echo -e "${BLUE}=============================================${NC}"
echo ""

echo -e "${YELLOW}This script will deploy:${NC}"
echo "  1. Fail2ban + UFW on NAS"
echo "  2. Security alert rules to Prometheus"
echo "  3. Security dashboard to Grafana"
echo ""

read -p "Continue with deployment? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled"
    exit 0
fi

echo ""
echo -e "${GREEN}Step 1/4: Deploying security hardening to NAS...${NC}"
echo -e "${YELLOW}Note: You may be prompted for NAS password (password22)${NC}"

# Copy script to NAS
scp ~/prime-spark-ai/scripts/nas-security-hardening.sh naspi@100.101.179.98:/tmp/

# Execute on NAS
ssh -t naspi@100.101.179.98 'sudo bash /tmp/nas-security-hardening.sh'

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ NAS security hardening completed${NC}"
else
    echo -e "${RED}✗ NAS security hardening failed${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}Step 2/4: Deploying Prometheus alert rules...${NC}"
sleep 2

~/prime-spark-ai/scripts/deploy-security-alerts.sh

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Alert rules deployed${NC}"
else
    echo -e "${RED}✗ Alert rules deployment failed${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}Step 3/4: Uploading Grafana security dashboard...${NC}"

# Copy dashboard to primecore1
scp /tmp/grafana-security-dashboard.json primecore1:/tmp/

# Import dashboard
ssh primecore1 'cat > /tmp/import-security-dashboard.sh << '\''EOF'\''
#!/bin/bash
DASHBOARD_JSON=$(cat /tmp/grafana-security-dashboard.json)
curl -X POST http://localhost:3000/api/dashboards/db \
  -H "Content-Type: application/json" \
  -u "admin:Yxo8inBmFKgST+vmj2YP6iPS1H6/v2dk" \
  -d "{\"dashboard\": $DASHBOARD_JSON, \"overwrite\": true}"
EOF
chmod +x /tmp/import-security-dashboard.sh && /tmp/import-security-dashboard.sh'

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Security dashboard imported${NC}"
else
    echo -e "${RED}✗ Dashboard import failed (may already exist)${NC}"
fi

echo ""
echo -e "${GREEN}Step 4/4: Verifying deployment...${NC}"
sleep 2

echo ""
echo -e "${YELLOW}Checking fail2ban on NAS...${NC}"
if ssh naspi@100.101.179.98 'sudo fail2ban-client status' > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Fail2ban is running${NC}"
else
    echo -e "${RED}✗ Fail2ban not running${NC}"
fi

echo -e "${YELLOW}Checking UFW on NAS...${NC}"
if ssh naspi@100.101.179.98 'sudo ufw status' | grep -q "Status: active"; then
    echo -e "${GREEN}✓ UFW firewall is active${NC}"
else
    echo -e "${RED}✗ UFW not active${NC}"
fi

echo -e "${YELLOW}Checking metrics export...${NC}"
if curl -s http://100.101.179.98:9100/metrics | grep -q "fail2ban_banned_ips"; then
    echo -e "${GREEN}✓ Fail2ban metrics are being exported${NC}"
else
    echo -e "${YELLOW}⚠ Metrics not yet available (wait 1 minute)${NC}"
fi

echo -e "${YELLOW}Checking Prometheus alerts...${NC}"
if curl -s http://100.119.209.90:9090/api/v1/rules | grep -q "security_alerts"; then
    echo -e "${GREEN}✓ Security alert rules loaded${NC}"
else
    echo -e "${RED}✗ Alert rules not loaded${NC}"
fi

echo ""
echo -e "${BLUE}=============================================${NC}"
echo -e "${BLUE}Security Deployment Complete!${NC}"
echo -e "${BLUE}=============================================${NC}"
echo ""

echo -e "${GREEN}Access Points:${NC}"
echo "  • Prometheus Alerts: http://100.119.209.90:9090/alerts"
echo "  • Grafana Security Dashboard: http://100.119.209.90:3000/d/prime-spark-nas-security"
echo "  • Grafana NAS Storage: http://100.119.209.90:3000/d/prime-spark-nas"
echo ""

echo -e "${GREEN}Grafana Login:${NC}"
echo "  Username: admin"
echo "  Password: Yxo8inBmFKgST+vmj2YP6iPS1H6/v2dk"
echo ""

echo -e "${YELLOW}Security Status:${NC}"
ssh naspi@100.101.179.98 'sudo fail2ban-client status' 2>/dev/null || echo "  (Run on NAS: sudo fail2ban-client status)"
echo ""

echo -e "${YELLOW}Next Steps:${NC}"
echo "  1. Review security dashboards in Grafana"
echo "  2. Configure alert notifications (email/webhook)"
echo "  3. Test fail2ban by intentional failed login"
echo "  4. Monitor for 24 hours and adjust thresholds"
echo ""

echo -e "${GREEN}Documentation:${NC}"
echo "  ~/prime-spark-ai/NAS_SECURITY_HARDENING.md"
echo ""
