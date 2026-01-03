# Nextcloud Configuration for Prime Spark

## Instances

| Instance | URL | Tailscale | Version | Purpose |
|----------|-----|-----------|---------|---------|
| PrimeCore2 | https://primecore2.tailf63d71.ts.net | 100.89.173.82 | 28.0.14 | Primary storage |
| NAS | https://nas.tailf63d71.ts.net | 100.101.179.98 | 32.0.0 | Backup sync |

## Supabase (PrimeCore2)

| Service | URL | Port | Purpose |
|---------|-----|------|---------|
| Studio | https://primecore2.tailf63d71.ts.net:8443 | 3001 | Dashboard UI |
| Kong API | http://100.89.173.82:8000 | 8000 | API Gateway |
| PostgREST | http://100.89.173.82:3000 | 3000 | REST API |
| PostgreSQL | 100.89.173.82:5432 | 5432 | Database |

### AI Assistant (Grok via LiteLLM)

Supabase AI uses Grok API through a LiteLLM proxy:

```
Studio → api.openai.com → nginx-ssl (172.28.0.10) → LiteLLM → Grok API
```

Config location: `/primecore2/data_layer/litellm/`

```bash
# Test AI from Studio container
docker exec supabase-studio node -e "
fetch('https://api.openai.com/v1/chat/completions', {
  method: 'POST',
  headers: {
    'Authorization': 'Bearer sk-proj-grokcd9598629964e27397775db66255e08715bec357cff0268f',
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({model: 'gpt-4', messages: [{role: 'user', content: 'Hello'}]})
}).then(r => r.json()).then(j => console.log(j.choices[0].message.content))
"
```

### Environment Variables

```bash
# Supabase (add to .env)
export SUPABASE_URL="http://100.89.173.82:8000"
export SUPABASE_ANON_KEY="<from /primecore2/data_layer/supabase/.env>"
export SUPABASE_SERVICE_KEY="<from /primecore2/data_layer/supabase/.env>"
```

## PrimeCore Integration

| Service | Node | Port | Purpose |
|---------|------|------|---------|
| Nextcloud | PrimeCore2 | 8080 | Primary instance |
| Supabase Studio | PrimeCore2 | 3001 | Database UI |
| Supabase API | PrimeCore2 | 8000 | Kong gateway |
| LiteLLM | PrimeCore2 | 4010 | AI proxy (Grok) |
| Collabora | PrimeCore3 | 9980 | Document editing |
| Ollama AI | PrimeCore3 | 11434 | AI Assistant (llama3.2:1b) |
| TURN Server | PrimeCore4 | 3478 | Talk video calls |
| Prometheus | PrimeCore1 | 9090 | Monitoring |
| Exporter | PrimeCore1 | 9205 | Nextcloud metrics |

## Environment Variables

```bash
# Nextcloud MCP (PrimeCore2) - HTTPS via Tailscale
export NEXTCLOUD_BASE_URL="https://primecore2.tailf63d71.ts.net"
export NEXTCLOUD_USERNAME="theprimesparkai@gmail.com"
export NEXTCLOUD_PASSWORD="NextcloudAdmin2025!"

# Nextcloud Monitoring Token (for Prometheus/Grafana - no auth needed)
export NEXTCLOUD_MONITOR_TOKEN="018059acdbf747f5cdbaced90b650b31bbb0867b6937aea17533e0072701e44f"
# Endpoint: /ocs/v2.php/apps/serverinfo/api/v1/info?format=json&skipApps=true&skipUpdate=true
# Header: NC-Token: $NEXTCLOUD_MONITOR_TOKEN

# NAS Nextcloud (for backup sync)
export NAS_NEXTCLOUD_URL="https://nas.tailf63d71.ts.net"
export NAS_NEXTCLOUD_USERNAME="admin"
export NAS_NEXTCLOUD_PASSWORD="NextcloudAdmin2025!"

# Gmail SMTP (App Password)
export NEXTCLOUD_SMTP_USER="theprimesparkai@gmail.com"
export NEXTCLOUD_SMTP_PASS="luej kafh rkyf cxuc"
```

## SMTP Configuration

```bash
# Configured via occ:
mail_smtpmode: smtp
mail_smtphost: smtp.gmail.com
mail_smtpport: 587
mail_smtpsecure: tls
mail_smtpauth: 1
mail_smtpname: theprimesparkai@gmail.com
mail_from_address: theprimesparkai
mail_domain: gmail.com
```

## Collabora (Document Editing)

Deployed on PrimeCore3:
```bash
docker run -d --name collabora \
  -p 9980:9980 \
  -e "aliasgroup1=https://primecore2.tailf63d71.ts.net" \
  -e "extra_params=--o:ssl.enable=false --o:ssl.termination=true" \
  --restart unless-stopped \
  collabora/code:latest
```

Nextcloud config:
- `richdocuments.wopi_url`: http://100.77.229.6:9980
- `richdocuments.public_wopi_url`: http://100.77.229.6:9980

## AI Assistant (Ollama)

Connected to Ollama on PrimeCore3:
- URL: http://100.77.229.6:11434
- Model: llama3.2:1b
- Service Name: Ollama (PrimeCore3)

## TURN Server (Talk)

Deployed on PrimeCore4:
```bash
docker run -d --name coturn \
  -p 3478:3478 -p 3478:3478/udp \
  -p 5349:5349 -p 5349:5349/udp \
  -p 49160-49200:49160-49200/udp \
  --restart unless-stopped \
  coturn/coturn:latest
```

Nextcloud Talk config:
- STUN: 100.119.209.90:3478
- TURN: 100.119.209.90:3478 (secret: turnpass123)

## External Storage

| Mount ID | Mount Point | Type | Host | Status |
|----------|-------------|------|------|--------|
| 4 | /NAS Backup | Nextcloud | nas.tailf63d71.ts.net | ✅ Active |

NAS SSH: `ssh naspi@100.101.179.98`

## Auto-Tagging Rules

| Tag | Rule | Files Tagged |
|-----|------|--------------|
| document | *.pdf, *.doc*, *.xls*, *.ppt* | Auto |
| media | *.jpg, *.png, *.mp4, *.mp3 | Auto |
| large-file | Size > 100MB | Auto |
| primespark | Path contains /PrimeSpark/ | Auto |

## Prometheus Exporter

Running on PrimeCore1:
```bash
cd ~/prime-spark-ai/services/nextcloud-exporter
docker-compose up -d
```

Metrics endpoint: http://100.110.3.68:9205/metrics

Grafana dashboard: http://100.119.209.90:3000/d/nextcloud-overview/nextcloud

## NAS Storage Architecture

**Important**: NAS Nextcloud uses `/srv/nextcloud` on microSD (29GB), NOT the MergerFS pool.

| Storage | Mount Point | Size | Purpose |
|---------|-------------|------|---------|
| MicroSD | /srv/nextcloud | 29GB | Nextcloud app + SQLite DB |
| MergerFS Pool | /srv/mergerfs/pool | 5.36 TiB | Available for user files |

## Folder Structure

```
/PrimeSpark/
├── agents/           # Agent configurations and logs
├── memories/         # Memory exports and backups
├── documents/        # Project documentation
├── exports/          # Data exports (CSV, JSON)
├── models/           # Model configs and weights
├── backups/          # System backups
└── shared/           # Cross-node shared files
```

## Sync Setup (rclone)

Automated backup from PrimeCore2 -> NAS every 6 hours (00:00, 06:00, 12:00, 18:00 UTC):

**Status**: ✅ Active

**Source**: `/primecore2/data_layer/nextcloud/data/admin/files/`
**Destination**: `nas-nextcloud:/PrimeCore2-Backup`

```bash
# Check timer status
ssh primecore2 "systemctl list-timers | grep nextcloud"

# Manual sync
ssh primecore2 "~/nextcloud-backup.sh"

# Check logs
ssh primecore2 "journalctl -u nextcloud-backup.service -f"
```

rclone config on PrimeCore2: `~/.config/rclone/rclone.conf`

## Quick Test Commands

```bash
# Test Nextcloud
curl -s https://primecore2.tailf63d71.ts.net/status.php | jq .

# Test Supabase Studio
curl -sL https://primecore2.tailf63d71.ts.net:8443/ -o /dev/null -w "%{http_code}"

# Test Supabase API
curl http://100.89.173.82:8000/rest/v1/ -H "apikey: $SUPABASE_ANON_KEY"

# Test LiteLLM proxy
curl http://100.89.173.82:4010/v1/models -H "Authorization: Bearer sk-proj-grokcd9598629964e27397775db66255e08715bec357cff0268f"

# Test SMTP
docker exec -u www-data nextcloud php /tmp/test_mail.php

# Test Collabora
curl http://100.77.229.6:9980/hosting/discovery | head -5

# Test Ollama
curl http://100.77.229.6:11434/api/tags

# Test TURN
docker logs coturn | tail -10

# Check external storage
docker exec -u www-data nextcloud php occ files_external:list
```
