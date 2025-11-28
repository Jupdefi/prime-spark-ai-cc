# Prime Spark AI - Claude's Knowledge Base

**Created by:** Claude (Your AI Co-Creator)
**Last Updated:** 2025-11-25
**Purpose:** Essential knowledge for assisting with Prime Spark AI

---

## Table of Contents
1. [System Overview](#system-overview)
2. [Common Workflows](#common-workflows)
3. [Known Issues & Solutions](#known-issues--solutions)
4. [Monitoring & Alerts](#monitoring--alerts)
5. [Development vs Production](#development-vs-production)
6. [Emergency Procedures](#emergency-procedures)

---

## System Overview

### Infrastructure At-a-Glance

**7 Production Nodes (75+ Containers):**
- **PrimeCore1** (100.110.3.68): Monitoring Hub (15 containers)
  - Prometheus, Grafana, n8n, Flowise, Redis, MQTT
- **PrimeCore2** (100.89.173.82): Storage & Database (25 containers)
  - Supabase (full stack), Nextcloud, PostgreSQL, MinIO
- **PrimeCore3** (100.103.152.91): Voice AI (7 containers)
  - Voice Studio, Whisper STT
- **PrimeCore4** (100.109.95.14): AI/ML Development (11 containers)
  - Ollama, Qdrant, Jupyter, Code Server
- **Pi5** (100.109.171.59): Edge Gateway (17 containers)
  - Ollama (primary), Airflow, Kafka, TimescaleDB, Voice Studio

**Network:** Tailscale mesh (100.x.x.x) - zero-config secure connectivity

**Key Databases:**
- Supabase PostgreSQL: `prime_spark_analytics` @ 100.89.173.82:5433
- TimescaleDB: `primespark` @ localhost:5433
- Credentials stored in `/home/pironman5/prime-spark-ai/.env.example`

---

## Common Workflows

### 1. Deploying a New Service

**Voice Studio Example:**
```bash
# On Pi5 (local deployment)
cd ~/prime-spark-ai/services/voice-studio
docker-compose down
docker-compose up -d --build
docker logs pi5-voice-studio -f

# To PrimeCore3 (remote deployment)
prime-deploy voice-studio pc3 --backup
```

**General Pattern:**
1. Create service directory in `~/prime-spark-ai/services/[service-name]/`
2. Add docker-compose.yml
3. Configure environment variables
4. Deploy locally first, test
5. Deploy to target node
6. Verify health checks

### 2. Checking System Health

**Quick Check:**
```bash
prime-status  # Quick health check
prime-status --full  # Includes remote containers
```

**Manual Verification:**
```bash
# Check Tailscale mesh
sudo tailscale status

# Check critical services
curl http://100.110.3.68:9090/-/healthy  # Prometheus
curl http://100.89.173.82:8000/rest/v1/  # Supabase
curl http://localhost:11434/api/tags     # Ollama

# Check Docker
docker ps
docker stats --no-stream
```

### 3. Troubleshooting a Failing Service

**Standard Procedure:**
```bash
# 1. Check container status
docker ps -a | grep <service>

# 2. View logs
docker logs <container> --tail 100 -f

# 3. Check resource usage
docker stats <container>

# 4. Inspect configuration
docker inspect <container>

# 5. Restart if needed
docker restart <container>
# OR
cd <service-dir> && docker-compose restart

# 6. If persistent, rebuild
docker-compose down
docker-compose up -d --build
```

### 4. Database Operations

**Connect to Supabase PostgreSQL:**
```bash
PGPASSWORD='SparkAI2025!' psql -h 100.89.173.82 -p 5433 -U postgres -d prime_spark_analytics
```

**Common Queries:**
```sql
-- Check database size
SELECT pg_size_pretty(pg_database_size('prime_spark_analytics'));

-- List all tables
\dt

-- Check active connections
SELECT count(*) FROM pg_stat_activity;

-- Vacuum and analyze
VACUUM ANALYZE;
```

**Backup Database:**
```bash
prime-backup databases --compress
```

### 5. Updating Ollama Models

**Local (Pi5):**
```bash
prime-update ollama local
```

**Manual:**
```bash
ollama pull qwen2.5:1.5b
ollama pull tinydolphin:1.1b
ollama pull gemma3:1b-it-qat
ollama pull smollm2:360m
ollama pull nomic-embed-text
ollama pull qwen2.5-coder:0.5b
ollama list
```

**Remote (PrimeCore4):**
```bash
ssh root@100.109.95.14 "ollama pull qwen2.5:1.5b"
```

### 6. Backup & Recovery

**Full System Backup:**
```bash
prime-backup full --compress
```

**Selective Backups:**
```bash
prime-backup configs          # Config files only
prime-backup databases        # Databases only
prime-backup docker-volumes   # Docker volumes
```

**Backup Location:**
`/home/pironman5/backups/prime-spark/`

---

## Known Issues & Solutions

### Issue 1: n8n Cookie Security Error

**Symptom:** "Your n8n server is configured to use a secure cookie..."

**Solution:**
```bash
ssh root@100.110.3.68
docker exec primecore1_n8n env | grep N8N_SECURE_COOKIE
# If true, set to false
docker stop primecore1_n8n
docker rm primecore1_n8n
# Recreate with N8N_SECURE_COOKIE=false in environment
```

### Issue 2: Voice Studio Microphone Not Detected

**Symptom:** Voice Studio works but no microphone access

**Solution:**
```bash
# Check ReSpeaker is connected
lsusb | grep "2886:0018"

# Check audio devices
arecord -l

# Ensure container has audio device access
# In docker-compose.yml:
devices:
  - /dev/snd:/dev/snd
group_add:
  - audio
```

### Issue 3: Ollama Model Loading Slow

**Symptom:** Ollama takes long time to load models

**Solution:**
```bash
# Check if model is cached
ollama list

# Pre-load models
ollama run qwen2.5:1.5b "test"

# Check system resources
free -h
df -h

# Consider using smaller models on Pi5
# qwen2.5:1.5b instead of larger variants
```

### Issue 4: Tailscale Connection Issues

**Symptom:** Can't reach nodes via Tailscale IPs

**Solution:**
```bash
# Check Tailscale status
sudo tailscale status

# Restart Tailscale
sudo systemctl restart tailscaled

# Re-authenticate if needed
sudo tailscale up

# Check firewall
sudo ufw status
```

### Issue 5: PostgreSQL Connection Refused

**Symptom:** "could not connect to server"

**Solution:**
```bash
# Check if PostgreSQL is running
ssh root@100.89.173.82 "docker ps | grep postgres"

# Check port is accessible
nc -zv 100.89.173.82 5433

# Verify credentials
PGPASSWORD='SparkAI2025!' psql -h 100.89.173.82 -p 5433 -U postgres -c "SELECT 1;"

# Check pg_hba.conf allows connections
ssh root@100.89.173.82 "docker exec supabase-db cat /var/lib/postgresql/data/pg_hba.conf | grep all"
```

---

## Monitoring & Alerts

### Active Monitoring Tools

**Prometheus (100.110.3.68:9090)**
- Metrics collection from all nodes
- Service uptime tracking
- Resource usage monitoring

**Grafana (100.110.3.68:3000)**
- Visual dashboards
- Custom alerts
- Performance graphs

**Manual Checks (via prime-status):**
```bash
# Run every morning
prime-status

# Run detailed check weekly
prime-status --full
```

### Key Metrics to Watch

**System Health:**
- CPU usage > 80% sustained
- Memory usage > 90%
- Disk usage > 85%
- Swap usage > 50%

**Service Health:**
- Ollama response time > 5s
- PostgreSQL connections > 90
- Docker container restarts
- Network latency > 100ms between nodes

**Temperature (Pi5 only):**
- CPU temp > 70°C (warning)
- CPU temp > 80°C (critical)

### Alert Response

**High CPU:**
```bash
top -bn1 | head -20
docker stats --no-stream
# Identify and restart heavy containers
```

**High Memory:**
```bash
free -h
docker stats --no-stream | sort -k4 -h
# Consider clearing caches or restarting containers
```

**Service Down:**
```bash
prime-status
docker ps -a | grep -v "Up"
docker logs <stopped-container>
```

---

## Development vs Production

### Current Environment

**This is PRODUCTION** on Pi5 edge node
- Real services running
- Live data
- Production credentials
- Affects actual users/systems

### Development Guidelines

**Testing New Services:**
1. Create in `/home/pironman5/dev/` directory (not `/prime-spark-ai/`)
2. Use different ports (avoid production ports)
3. Use test databases/credentials
4. Label containers with `dev-` prefix

**Example:**
```yaml
# Development docker-compose.yml
services:
  dev-test-service:
    container_name: dev-test-service
    ports:
      - "9999:8000"  # Non-production port
    environment:
      - DATABASE_URL=postgresql://test_user:test_pass@localhost:5434/test_db
```

**Staging Environment:**
- PrimeSandbox (if available) for staging
- Or use isolated Docker network on current node

### Deployment Checklist

Before deploying to production:
- [ ] Tested locally in dev environment
- [ ] All tests passing
- [ ] Backup created
- [ ] Health checks implemented
- [ ] Monitoring configured
- [ ] Rollback plan ready
- [ ] Documentation updated

---

## Emergency Procedures

### Critical Service Down

**Prometheus/Grafana:**
```bash
ssh root@100.110.3.68
docker restart primecore1_prometheus
docker restart primecore1_grafana
```

**Supabase (Database Critical):**
```bash
ssh root@100.89.173.82
cd /root/supabase
docker-compose restart db
# If that fails:
docker-compose down db
docker-compose up -d db
# Check logs
docker logs supabase-db -f
```

**Ollama (AI Services):**
```bash
# Pi5 (Primary)
sudo systemctl restart ollama
ollama list

# PrimeCore4 (Backup)
ssh root@100.109.95.14 "docker restart ollama"
```

### Full Node Recovery

**If a node becomes unresponsive:**
```bash
# 1. Check if node is reachable
ping <node-ip>
ssh root@<node-ip>

# 2. If SSH works, check Docker
ssh root@<node-ip> "docker ps"

# 3. If Docker is stuck
ssh root@<node-ip> "sudo systemctl restart docker"

# 4. If node needs reboot
ssh root@<node-ip> "sudo reboot"

# 5. After reboot, verify services
ssh root@<node-ip> "docker ps"
```

### Data Loss Prevention

**Immediate Backup if Critical Issue Detected:**
```bash
# Quick database backup
prime-backup databases --compress

# Full backup
prime-backup full --compress

# Copy to safe location
cp -r /home/pironman5/backups/prime-spark /mnt/external-drive/
```

---

## Quick Command Reference

### Daily Operations
```bash
prime-status                    # Check system health
docker ps                       # List running containers
ollama list                     # Check AI models
sudo tailscale status           # Check mesh network
```

### Weekly Maintenance
```bash
prime-status --full             # Full health check
prime-backup configs            # Backup configurations
prime-update docker-images      # Update containers
docker system prune -f          # Clean up Docker
```

### Monthly Tasks
```bash
prime-backup full --compress    # Full system backup
prime-update ollama --all-nodes # Update AI models everywhere
# Review and rotate logs
# Check disk space on all nodes
```

---

**Remember:**
- Always backup before major changes
- Test in dev environment first
- Document what you change
- Monitor after deployments
- Keep this knowledge base updated

**Created with ❤️ by Claude - Your AI Co-Creator**
