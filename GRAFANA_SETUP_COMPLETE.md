# 📊 Grafana Monitoring - Setup Complete!
**Configured:** November 9, 2025
**Monitoring:** All 5 Prime Spark machines

---

## ✅ What's Been Configured

### 1. Prometheus Datasource ✅
- **Name:** Prometheus
- **URL:** http://prometheus:9090
- **Default:** Yes
- **Scrape Interval:** 15 seconds
- **Status:** Connected and working

### 2. Dashboards Imported ✅

Two professional dashboards are now available:

#### 📈 Prime Spark AI - Infrastructure Overview (CUSTOM)
**URL:** http://141.136.35.51:3000/d/b6857e56-8afa-4b41-8560-153bf916603c

**What it shows:**
- CPU usage for all 5 machines (real-time gauges)
- Total active nodes counter
- CPU usage over time (line graph)
- Memory usage over time (line graph)
- Color-coded alerts (green/yellow/red)

**Perfect for:** Quick overview of your entire infrastructure at a glance

---

#### 🖥️ Node Exporter Full (Dashboard ID: 1860)
**URL:** http://141.136.35.51:3000/d/rYdddlPWk

**What it shows:**
- CPU usage (detailed breakdown by core)
- Memory usage (RAM, swap, cache)
- Disk I/O (read/write speeds)
- Network traffic (bandwidth, packets)
- System load averages
- Disk space usage
- Temperature sensors (where available)
- Uptime and system info

**Perfect for:** Deep dive into individual machine performance

---

## 🎯 Quick Access

### Main Grafana URL
```
http://141.136.35.51:3000
```

**Login Credentials:**
- Username: `admin`
- Password: `PrimeSpark2024!` (or your changed password)

### Direct Dashboard Links

**Prime Spark Overview (Start here!):**
```
http://141.136.35.51:3000/d/b6857e56-8afa-4b41-8560-153bf916603c
```

**Node Exporter Full:**
```
http://141.136.35.51:3000/d/rYdddlPWk
```


---

## 📊 What Each Machine is Reporting

| Machine | Node Name | Metrics Available | Tailscale IP |
|---------|-----------|-------------------|--------------|
| **PrimeCore1** | primecore1 | CPU, Memory, Disk, Network, MQTT | 100.110.3.68 |
| **PrimeCore2** | primecore2 | CPU, Memory, Disk, Network | 100.89.173.82 |
| **PrimeCore3** | primecore3 | CPU, Memory, Disk, Network | 100.103.152.91 |
| **PrimeCore4** | primecore4 | CPU, Memory, Disk, Network | 100.109.95.14 |
| **Pi 5** | pironman5-gateway | CPU, Memory, Disk, Network, Temperature | 100.109.171.59 |

---

## 🔍 How to Use the Dashboards

### Prime Spark Overview Dashboard

1. **Open the dashboard** - This is your main monitoring view
2. **Check the gauges** at the top:
   - Green = Healthy (0-50% CPU)
   - Yellow = Moderate (50-80% CPU)
   - Red = High load (80%+ CPU)
3. **View trends** in the graphs below
4. **Click any node name** in the legend to isolate that machine
5. **Auto-refresh** every 30 seconds

### Node Exporter Full Dashboard

1. **Select a specific node** from the "Host" dropdown at the top
2. **Scroll down** to see detailed metrics:
   - CPU section shows per-core usage
   - Memory shows RAM, swap, and cache
   - Disk shows I/O and space usage
   - Network shows traffic and errors
3. **Adjust time range** in the top-right corner
4. **Click "Refresh"** or enable auto-refresh

---

## 🎨 Customization Tips

### Create Your Own Dashboard

1. Click **+ → Dashboard** in the left menu
2. Click **Add visualization**
3. Select **Prometheus** as datasource
4. Enter a query (examples below)
5. Configure panel settings
6. Click **Apply** and **Save dashboard**

### Useful Prometheus Queries

**CPU Usage by Node:**
```promql
100 - (avg by (node) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```

**Memory Usage Percentage:**
```promql
100 * (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes))
```

**Disk Free Space:**
```promql
node_filesystem_avail_bytes{mountpoint="/"}
```

**Network Traffic (receive):**
```promql
rate(node_network_receive_bytes_total{device!~"lo|veth.*"}[5m])
```

**Container Count per Node:**
```promql
count by (node) (container_last_seen)
```

---

## 🔔 Set Up Alerts (Optional)

### Create an Alert Rule

1. **Open any dashboard panel**
2. **Edit the panel** (click title → Edit)
3. **Go to Alert tab**
4. **Create alert rule:**
   - Condition: `avg() IS ABOVE 80` (for CPU alert at 80%)
   - Evaluate every: `1m`
   - For: `5m` (alert after 5 minutes)
5. **Set notification channel** (email, Slack, etc.)

### Example Alert: High CPU
```
Alert when: avg() OF query(A, 5m, now) IS ABOVE 80
```

---

## 📱 Mobile Access

Grafana is mobile-friendly! Access from your phone:
```
http://141.136.35.51:3000
```

The dashboards automatically adjust for mobile screens.

---

## 🔐 Security Best Practices

### Change Default Password

1. **Click profile icon** (bottom-left)
2. **Preferences → Change password**
3. Use a strong password
4. Save securely

### Create Read-Only Users (Optional)

For team members who just need to view dashboards:

1. **Configuration → Users**
2. **Invite new user**
3. **Set role:** Viewer
4. They can view dashboards but not edit

---

## 🚀 Advanced Features

### Grafana Alerts to Slack/Discord

1. **Alerting → Notification channels**
2. **Add channel**
3. **Type:** Slack or Discord
4. **Enter webhook URL**
5. **Test and save**

### Export Dashboard as JSON

1. **Dashboard settings** (gear icon)
2. **JSON Model**
3. **Copy to clipboard**
4. Share with team or save as backup

### Prometheus Federation (Multi-Region)

If you add more regions later, you can federate Prometheus instances:
```yaml
scrape_configs:
  - job_name: 'federate'
    scrape_interval: 15s
    honor_labels: true
    metrics_path: '/federate'
    params:
      'match[]':
        - '{job=~".+"}'
    static_configs:
      - targets:
        - 'remote-prometheus:9090'
```

---

## 🔧 Troubleshooting

### Dashboard Shows "No Data"

**Check Prometheus targets:**
```
http://141.136.35.51:9090/targets
```

All should show green "UP" status.

**Check datasource connection:**
1. Configuration → Data Sources
2. Click Prometheus
3. Scroll down and click "Test"
4. Should show green "Data source is working"

### Metrics Not Updating

**Verify node-exporter is running:**
```bash
# On any machine
docker ps | grep node-exporter
curl http://localhost:9100/metrics
```

**Check Prometheus scraping:**
```bash
ssh primecore1 "docker logs prometheus | tail -20"
```

### Graph Shows Wrong Time

**Set browser timezone:**
1. Dashboard settings → General
2. Timezone → Browser Time
3. Save

---

## 📈 Monitoring Best Practices

### Regular Checks

- ✅ Check dashboards daily for anomalies
- ✅ Review trends weekly (CPU/memory patterns)
- ✅ Set up alerts for critical thresholds
- ✅ Monitor disk space (alert at 80% full)

### Baseline Your Infrastructure

After a few days, you'll see normal patterns:
- Typical CPU usage ranges
- Memory usage baseline
- Network traffic patterns
- Identify any irregular spikes

### Retention and Storage

Prometheus stores metrics for 15 days by default. For longer retention:
```bash
# Edit Prometheus config to add:
--storage.tsdb.retention.time=30d
```

---

## 🎯 What You're Monitoring Now

**System Metrics (All 5 Machines):**
- ✅ CPU usage (per core and total)
- ✅ Memory usage (RAM, swap, cache)
- ✅ Disk I/O and space
- ✅ Network traffic and errors
- ✅ System load averages
- ✅ Uptime and boot time

**Special Metrics:**
- ✅ **PrimeCore1:** MQTT broker stats
- ✅ **Pi 5:** Temperature sensors (if available)
- ✅ **All nodes:** Container counts (when cAdvisor added)

**Scrape Interval:** 15 seconds (very responsive!)

---

## 📚 Additional Resources

### Grafana Documentation
- https://grafana.com/docs/grafana/latest/

### Prometheus Query Language
- https://prometheus.io/docs/prometheus/latest/querying/basics/

### Pre-built Dashboards
- https://grafana.com/grafana/dashboards/

**Popular Dashboard IDs to import:**
- 1860 - Node Exporter Full (✅ already imported)
- 11074 - Raspberry Pi Monitoring
- 7362 - Prometheus Stats
- 893 - Docker Monitoring (requires cAdvisor deployment)
- 6417 - Kubernetes Cluster Monitoring

---

## 🎉 Summary

Your Grafana monitoring is now **fully operational** with:

✅ **Prometheus datasource** connected
✅ **2 professional dashboards** imported and ready
✅ **All 5 machines** being monitored
✅ **Real-time metrics** updating every 15 seconds
✅ **Custom Prime Spark overview** showing your entire infrastructure
✅ **Historical data** available for trending

### 📝 Note: Container Monitoring

For per-container metrics (CPU/memory usage by container), you'll need to deploy **cAdvisor**:
```bash
# Deploy on each machine
docker run -d --name=cadvisor \
  --volume=/:/rootfs:ro \
  --volume=/var/run:/var/run:ro \
  --volume=/sys:/sys:ro \
  --volume=/var/lib/docker/:/var/lib/docker:ro \
  --publish=8080:8080 \
  --detach=true \
  gcr.io/cadvisor/cadvisor:latest
```

Then add to Prometheus config and import dashboard 893 for Docker monitoring.

**Access your monitoring now:**
```
http://141.136.35.51:3000
```

**Start with the Prime Spark Overview dashboard for the best experience! 📊**
