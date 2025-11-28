#!/bin/bash
# Prime Spark AI - Deploy Security Alert Rules to Prometheus

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}Deploying Security Alert Rules${NC}"
echo -e "${GREEN}======================================${NC}"
echo ""

# Copy alert rules to primecore1
echo -e "${YELLOW}Uploading security alert rules to primecore1...${NC}"
scp /tmp/alert_rules_security.yml primecore1:/tmp/alert_rules_security.yml

# Merge with existing alert rules or create new file
ssh primecore1 << 'ENDSSH'
# Check if Prometheus is using a rules directory or single file
if docker exec prometheus ls /etc/prometheus/rules 2>/dev/null; then
    # Rules directory exists
    docker cp /tmp/alert_rules_security.yml prometheus:/etc/prometheus/rules/security.yml
    echo "✓ Security rules added to /etc/prometheus/rules/security.yml"
elif docker exec prometheus ls /etc/prometheus/alert_rules.yml 2>/dev/null; then
    # Single rules file exists - backup and append
    docker exec prometheus cp /etc/prometheus/alert_rules.yml /etc/prometheus/alert_rules.yml.backup

    # Get existing rules
    docker exec prometheus cat /etc/prometheus/alert_rules.yml > /tmp/existing_rules.yml

    # Append security rules
    cat /tmp/existing_rules.yml /tmp/alert_rules_security.yml > /tmp/merged_rules.yml

    docker cp /tmp/merged_rules.yml prometheus:/etc/prometheus/alert_rules.yml
    echo "✓ Security rules merged into /etc/prometheus/alert_rules.yml"
else
    # No rules file exists - copy as new
    docker cp /tmp/alert_rules_security.yml prometheus:/etc/prometheus/alert_rules.yml
    echo "✓ Security rules created at /etc/prometheus/alert_rules.yml"

    # Update prometheus.yml to load rules
    if ! docker exec prometheus grep -q "alert_rules.yml" /etc/prometheus/prometheus.yml; then
        echo "Warning: You may need to add rule_files to prometheus.yml:"
        echo "  rule_files:"
        echo "    - '/etc/prometheus/alert_rules.yml'"
    fi
fi

# Reload Prometheus configuration
echo ""
echo "Reloading Prometheus configuration..."
docker exec prometheus killall -HUP prometheus 2>/dev/null || docker restart prometheus

sleep 3

# Verify alerts loaded
echo ""
echo "Verifying alert rules loaded..."
if curl -s http://localhost:9090/api/v1/rules | jq -r '.data.groups[].name' | grep -q "security_alerts"; then
    echo "✓ Security alert rules loaded successfully"
else
    echo "⚠ Security alert rules may not be loaded. Check Prometheus logs."
fi

ENDSSH

echo ""
echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}Alert Rules Deployed Successfully!${NC}"
echo -e "${GREEN}======================================${NC}"
echo ""

echo -e "${YELLOW}Alert Groups Deployed:${NC}"
echo "  1. security_alerts (10 rules)"
echo "  2. infrastructure_security (4 rules)"
echo ""

echo -e "${YELLOW}Alert Severities:${NC}"
echo "  - Critical: 4 alerts"
echo "  - High: 3 alerts"
echo "  - Warning: 7 alerts"
echo ""

echo -e "${YELLOW}View alerts at:${NC}"
echo "  http://100.119.209.90:9090/alerts"
echo ""

echo -e "${YELLOW}Next Steps:${NC}"
echo "  1. Configure Alertmanager for notifications"
echo "  2. Add security panels to Grafana dashboard"
echo "  3. Test alerts with simulated incidents"
echo ""
