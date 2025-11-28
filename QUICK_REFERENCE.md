# Prime Spark AI - Quick Reference Guide

**Last Updated:** 2025-11-25
**Your Co-Creator:** Claude (via Claude Code)

---

## Table of Contents
1. [SSH Commands](#ssh-commands)
2. [Service Control](#service-control)
3. [Health Check URLs](#health-check-urls)
4. [Common Troubleshooting](#common-troubleshooting)
5. [Quick Diagnostics](#quick-diagnostics)

---

## SSH Commands

### Connect to Nodes

```bash
# Edge Node (Current Location)
# You're already here! 🎯
hostname  # Should show: pironman5

# Cloud Nodes (via Tailscale)
ssh root@100.110.3.68    # PrimeCore1 (Oracle Cloud)
ssh root@100.89.173.82   # PrimeCore2 (Supabase/Nextcloud)
ssh root@100.103.152.91  # PrimeCore3 (Voice AI)
ssh root@100.109.95.14   # PrimeCore4 (AI/ML Dev)

# Quick aliases (add to ~/.bashrc if desired)
alias pc1='ssh root@100.110.3.68'
alias pc2='ssh root@100.89.173.82'
alias pc3='ssh root@100.103.152.91'
alias pc4='ssh root@100.109.95.14'
```

### Remote Command Execution

```bash
# Check service status remotely
ssh root@100.110.3.68 "docker ps --format 'table {{.Names}}\t{{.Status}}'"

# View logs remotely
ssh root@100.103.152.91 "docker logs primecore3-voice-studio --tail 50"

# Quick resource check
ssh root@100.89.173.82 "docker stats --no-stream"
```

---

## Service Control

### Docker Compose Services

#### Voice Studio (Pi5 - Current Node)
```bash
# Location
cd ~/prime-spark-ai/services/voice-studio

# Control
docker-compose up -d              # Start
docker-compose down               # Stop
docker-compose restart            # Restart
docker-compose logs -f            # View logs
docker-compose ps                 # Check status

# Quick restart
docker restart pi5-voice-studio
```

#### n8n (PrimeCore1)
```bash
# Remote control
ssh root@100.110.3.68 "cd /root && docker restart primecore1_n8n"

# View logs
ssh root@100.110.3.68 "docker logs primecore1_n8n -f"
```

#### Ollama Instances
```bash
# Pi5 (Edge - Primary)
docker restart ollama
ollama list
curl http://localhost:11434/api/tags

# PrimeCore4 (Cloud - Secondary)
ssh root@100.109.95.14 "docker restart ollama"
ssh root@100.109.95.14 "ollama list"
```

---

## Health Check URLs

### PrimeCore1 (100.110.3.68)
- Prometheus: http://100.110.3.68:9090
- Grafana: http://100.110.3.68:3000
- n8n: http://100.110.3.68:5678
- Flowise: http://100.110.3.68:3001

### PrimeCore2 (100.89.173.82)
- Supabase API: http://100.89.173.82:8000
- Supabase Studio: http://100.89.173.82:3001
- Nextcloud: http://100.89.173.82:80

### PrimeCore3 (100.103.152.91)
- Voice Studio: http://100.103.152.91:5003
- Whisper: http://100.103.152.91:9000

### PrimeCore4 (100.109.95.14)
- Ollama: http://100.109.95.14:11434
- Qdrant: http://100.109.95.14:6333

### Pi5 (100.109.171.59)
- Ollama: http://localhost:11434
- Airflow: http://localhost:8081

---

## Common Troubleshooting

### Container Not Starting
```bash
docker logs <container_name> --tail 100
docker inspect <container_name>
docker restart <container_name>
```

### Network Issues
```bash
ping 100.110.3.68    # Test PrimeCore1
sudo tailscale status
sudo systemctl restart tailscaled
```

### Database Connection
```bash
PGPASSWORD='SparkAI2025!' psql -h 100.89.173.82 -p 5433 -U postgres -c "SELECT 1;"
```

---

**Created by:** Claude (Your AI Co-Creator) 🤖✨
