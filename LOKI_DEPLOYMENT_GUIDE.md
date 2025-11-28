# Loki + Promtail Deployment Guide - Prime Spark AI

**Purpose:** Centralized log aggregation across all 6+ nodes and 75+ containers
**Architecture:** Loki on PrimeCore1, Promtail on all nodes
**Retention:** 30 days
**Status:** ✅ Ready to deploy

---

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [Prerequisites](#prerequisites)
- [Deployment Steps](#deployment-steps)
- [Grafana Integration](#grafana-integration)
- [Verification](#verification)
- [Log Queries](#log-queries)
- [Troubleshooting](#troubleshooting)

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│ Loki (PrimeCore1: 100.110.3.68:3100)                        │
│ - Receives logs from all nodes                               │
│ - 30-day retention                                           │
│ - Integrated with Grafana                                   │
└─────────────────────────────────────────────────────────────┘
                           ▲
                           │ HTTP Push
         ┌─────────────────┼─────────────────┐
         │                 │                 │
    ┌────┴────┐       ┌────┴────┐      ┌────┴────┐
    │Promtail │       │Promtail │      │Promtail │
    │PrimeCore│       │PrimeCore│      │   Pi5   │
    │    1    │       │  2,3,4  │      │         │
    └─────────┘       └─────────┘      └─────────┘
         │                 │                 │
         ▼                 ▼                 ▼
   15 containers     25/7/11 cont.     17 containers
```

**Components:**
- **Loki**: Log aggregation server (PrimeCore1)
- **Promtail**: Log shipper (all nodes)
- **Grafana**: Log visualization (PrimeCore1)

**Log Flow:**
1. Promtail discovers Docker containers
2. Promtail tails container logs
3. Promtail pushes logs to Loki via HTTP
4. Loki indexes and stores logs
5. Grafana queries Loki for visualization

---

## Prerequisites

✅ **PrimeCore1 Requirements:**
- Docker and Docker Compose installed
- Prometheus + Grafana already running
- Tailscale mesh connected
- At least 20GB free storage for logs

✅ **All Nodes Requirements:**
- Docker installed
- Tailscale mesh connected
- Access to `/var/lib/docker/containers`

---

## Deployment Steps

### Step 1: Deploy Loki on PrimeCore1

```bash
# SSH to PrimeCore1
ssh primecore1

# Navigate to prime-spark-ai directory
cd /opt/prime-spark-ai  # Or wherever you keep the configs

# Copy configuration files (if deploying from local machine)
scp -r /home/pironman5/prime-spark-ai/configs/loki primecore1:/opt/prime-spark-ai/configs/
scp /home/pironman5/prime-spark-ai/docker-compose.loki-stack.yml primecore1:/opt/prime-spark-ai/

# Create data directory
mkdir -p data/loki

# Deploy Loki + Promtail for PrimeCore1
docker-compose -f docker-compose.loki-stack.yml up -d

# Verify Loki is running
docker logs loki

# Check Loki health
curl http://localhost:3100/ready

# Expected: ready
```

### Step 2: Deploy Promtail on PrimeCore2

```bash
# SSH to PrimeCore2
ssh primecore2

# Create deployment directory
mkdir -p /opt/prime-spark-logging
cd /opt/prime-spark-logging

# Copy Promtail configuration
scp pironman5@100.109.171.59:/home/pironman5/prime-spark-ai/configs/loki/promtail-config.yml .
scp pironman5@100.109.171.59:/home/pironman5/prime-spark-ai/docker-compose.promtail-remote.yml docker-compose.yml

# Update promtail-config.yml for remote Loki:
# Change: url: http://loki:3100/loki/api/v1/push
# To: url: http://100.110.3.68:3100/loki/api/v1/push

sed -i 's|url: http://loki:3100|url: http://100.110.3.68:3100|g' promtail-config.yml

# Create .env file
cat > .env <<EOF
NODE_HOSTNAME=primecore2
NODE_IP=100.89.173.82
EOF

# Deploy Promtail
docker-compose up -d

# Verify
docker logs promtail
```

### Step 3: Deploy Promtail on PrimeCore3

```bash
# SSH to PrimeCore3
ssh primecore3

# Create deployment directory
mkdir -p /opt/prime-spark-logging
cd /opt/prime-spark-logging

# Copy files
scp pironman5@100.109.171.59:/home/pironman5/prime-spark-ai/configs/loki/promtail-config.yml .
scp pironman5@100.109.171.59:/home/pironman5/prime-spark-ai/docker-compose.promtail-remote.yml docker-compose.yml

# Update for remote Loki
sed -i 's|url: http://loki:3100|url: http://100.110.3.68:3100|g' promtail-config.yml

# Create .env file
cat > .env <<EOF
NODE_HOSTNAME=primecore3
NODE_IP=100.103.152.91
EOF

# Deploy
docker-compose up -d
```

### Step 4: Deploy Promtail on PrimeCore4

```bash
# SSH to PrimeCore4
ssh primecore4

# Create deployment directory
mkdir -p /opt/prime-spark-logging
cd /opt/prime-spark-logging

# Copy files
scp pironman5@100.109.171.59:/home/pironman5/prime-spark-ai/configs/loki/promtail-config.yml .
scp pironman5@100.109.171.59:/home/pironman5/prime-spark-ai/docker-compose.promtail-remote.yml docker-compose.yml

# Update for remote Loki
sed -i 's|url: http://loki:3100|url: http://100.110.3.68:3100|g' promtail-config.yml

# Create .env file
cat > .env <<EOF
NODE_HOSTNAME=primecore4
NODE_IP=100.109.95.14
EOF

# Deploy
docker-compose up -d
```

### Step 5: Deploy Promtail on Pi5 (Local)

```bash
# On Pi5 (local machine)
cd /home/pironman5/prime-spark-ai

# Copy config for local deployment
cp configs/loki/promtail-config.yml /tmp/promtail-config-pi5.yml

# Update for remote Loki
sed -i 's|url: http://loki:3100|url: http://100.110.3.68:3100|g' /tmp/promtail-config-pi5.yml

# Create .env file
cat > /tmp/promtail.env <<EOF
NODE_HOSTNAME=pi5
NODE_IP=100.109.171.59
EOF

# Deploy using modified config
docker run -d \
  --name promtail \
  --restart unless-stopped \
  -v /tmp/promtail-config-pi5.yml:/etc/promtail/config.yml:ro \
  -v /var/log:/var/log:ro \
  -v /var/lib/docker/containers:/var/lib/docker/containers:ro \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --env-file /tmp/promtail.env \
  grafana/promtail:latest \
  -config.file=/etc/promtail/config.yml

# Verify
docker logs promtail
```

---

## Grafana Integration

### Configure Loki Datasource

```bash
# SSH to PrimeCore1
ssh primecore1

# Copy Loki datasource config to Grafana provisioning
cp /opt/prime-spark-ai/configs/loki/grafana-datasource-loki.yml \
   /opt/prime-spark-ai/configs/grafana/datasources/

# Restart Grafana to load datasource
docker restart grafana

# Wait 10 seconds
sleep 10

# Verify datasource in Grafana
curl -u admin:$GRAFANA_PASSWORD http://localhost:3000/api/datasources | jq '.[] | select(.name=="Loki")'
```

### Access Logs in Grafana

1. **Open Grafana:**
   ```
   http://100.110.3.68:3000
   ```

2. **Navigate to Explore:**
   - Click the compass icon (left sidebar)
   - Select "Loki" from datasource dropdown

3. **Run your first query:**
   ```
   {job="docker"}
   ```

---

## Verification

### Check All Promtails Are Sending Logs

```bash
# Query Loki for all unique nodes
curl -s http://100.110.3.68:3100/loki/api/v1/label/node/values | jq .

# Expected output:
{
  "status": "success",
  "data": [
    "primecore1",
    "primecore2",
    "primecore3",
    "primecore4",
    "pi5"
  ]
}
```

### Check Container Discovery

```bash
# Query for all unique containers
curl -s http://100.110.3.68:3100/loki/api/v1/label/container/values | jq .

# Should list all 75+ containers
```

### Test Log Query

```bash
# Query logs from last 5 minutes
curl -G -s "http://100.110.3.68:3100/loki/api/v1/query_range" \
  --data-urlencode 'query={job="docker"}' \
  --data-urlencode 'start='$(date -u -d '5 minutes ago' +%s)000000000 \
  --data-urlencode 'end='$(date -u +%s)000000000 \
  | jq '.data.result[0:3]'  # Show first 3 results
```

---

## Log Queries

### Basic Queries

```logql
# All logs
{job="docker"}

# Logs from specific node
{node="primecore2"}

# Logs from specific container
{container="prometheus"}

# Logs from specific service
{service="ollama"}

# Logs from specific category
{category="ai-ml"}

# Error logs only
{level="ERROR"}
```

### Advanced Queries

```logql
# Search for specific text
{job="docker"} |= "connection failed"

# Regex search
{job="docker"} |~ "error|ERROR|Error"

# Exclude certain logs
{job="docker"} != "debug"

# Combine filters
{node="pi5", category="ai-ml"} |= "inference"

# Supabase logs
{service=~"supabase.*"}

# All AI/ML service logs
{category="ai-ml"}
```

### Metrics Queries

```logql
# Rate of logs per second
rate({job="docker"}[5m])

# Error rate by container
sum by (container) (rate({level="ERROR"}[1m]))

# Logs count by node
count_over_time({job="docker"}[1h])

# Top 10 chattiest containers
topk(10, sum by (container) (count_over_time({job="docker"}[1h])))
```

### Pattern Extraction

```logql
# Extract patterns
{job="docker"} | pattern `<timestamp> <level> <message>`

# Extract JSON fields
{job="docker"} | json | line_format "{{.message}}"

# Parse and filter
{container="api-server"}
  | json
  | level="ERROR"
  | line_format "{{.timestamp}} - {{.message}}"
```

---

## Useful Grafana Dashboards

### Create Log Dashboard

1. Go to Grafana: http://100.110.3.68:3000
2. Create new dashboard
3. Add panels:

**Panel 1: Log Volume by Node**
```logql
sum by (node) (count_over_time({job="docker"}[5m]))
```

**Panel 2: Error Rate**
```logql
sum by (container) (rate({level="ERROR"}[5m]))
```

**Panel 3: Top Containers by Log Volume**
```logql
topk(10, sum by (container) (count_over_time({job="docker"}[1h])))
```

**Panel 4: Live Logs (Table)**
```logql
{job="docker"}
```
- Visualization: Logs
- Options: Show time, Show labels

---

## Troubleshooting

### Promtail Not Sending Logs

```bash
# Check Promtail logs
docker logs promtail

# Common issues:
# 1. Cannot connect to Loki
#    - Check firewall: sudo ufw allow 3100/tcp
#    - Check Tailscale connectivity: ping 100.110.3.68

# 2. Cannot read Docker logs
#    - Check permissions: ls -la /var/lib/docker/containers
#    - Add to docker group: sudo usermod -aG docker $(whoami)

# 3. Configuration error
#    - Validate YAML: yamllint /etc/promtail/config.yml
```

### Loki Not Receiving Logs

```bash
# Check Loki logs
docker logs loki

# Check Loki metrics
curl http://100.110.3.68:3100/metrics | grep loki_ingester

# Check disk space
df -h /loki

# If Loki is OOM:
docker update --memory 4G loki
docker restart loki
```

### No Logs in Grafana

```bash
# Verify datasource
curl -u admin:password http://100.110.3.68:3000/api/datasources | jq '.[] | select(.name=="Loki")'

# Test direct query
curl -G "http://100.110.3.68:3100/loki/api/v1/query" \
  --data-urlencode 'query={job="docker"}' \
  --data-urlencode 'limit=10'

# Check Grafana can reach Loki
docker exec grafana wget -qO- http://loki:3100/ready
```

---

## Maintenance

### Log Retention

Logs are automatically deleted after 30 days. To change retention:

```yaml
# Edit configs/loki/loki-config.yml
limits_config:
  retention_period: 720h  # 30 days (change as needed)

# Restart Loki
docker restart loki
```

### Disk Space Management

```bash
# Check Loki disk usage
du -sh /opt/prime-spark-ai/data/loki/*

# Typical storage: ~1-2GB per day for 75 containers
# 30 days retention: ~30-60GB

# If running low on space:
# 1. Reduce retention (see above)
# 2. Add more storage
# 3. Offload old logs to NAS (after deployment)
```

### Performance Tuning

```yaml
# For high log volumes, adjust in loki-config.yml:

# Increase ingestion rate
limits_config:
  ingestion_rate_mb: 32      # Default: 16
  ingestion_burst_size_mb: 64  # Default: 32

# Increase query parallelism
querier:
  max_concurrent: 40  # Default: 20
```

---

## Next Steps

After deployment:

1. ✅ **Create Dashboards:**
   - Import pre-built Loki dashboards from grafana.com
   - Create custom dashboards for your use cases

2. ✅ **Set Up Alerts:**
   - Configure Prometheus Alertmanager
   - Create alert rules in Loki for critical errors

3. ✅ **Optimize Queries:**
   - Add more labels to containers (via docker labels)
   - Create derived fields for tracing integration

4. ✅ **Integrate with Spark Agent/NAS:**
   - Deploy Promtail when new nodes come online
   - Ensure logs are included in NAS backups

---

## Summary

**Deployment Checklist:**
- ✅ Loki deployed on PrimeCore1
- ✅ Promtail deployed on PrimeCore1
- ✅ Promtail deployed on PrimeCore2
- ✅ Promtail deployed on PrimeCore3
- ✅ Promtail deployed on PrimeCore4
- ✅ Promtail deployed on Pi5
- ✅ Loki datasource added to Grafana
- ✅ Log queries working in Grafana

**Access:**
- Loki API: http://100.110.3.68:3100
- Grafana Explore: http://100.110.3.68:3000/explore

**Benefits:**
- Centralized logging across all 6+ nodes
- 30-day log retention
- Fast log search and filtering
- Integration with Grafana dashboards
- Correlation with Prometheus metrics

---

**Document Version:** 1.0
**Last Updated:** 2025-01-09
**Status:** ✅ Ready to Deploy
