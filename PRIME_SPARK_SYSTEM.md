# Prime Spark v2.0 - Complete System Reference

> **Last Updated**: 2026-01-01 | **Nodes**: 8 | **Containers**: 70+

A hybrid edge-cloud AI platform with Tailscale mesh networking.

---

## Quick Links

| Resource | URL |
|----------|-----|
| Spark UI | http://100.119.209.90:3002 |
| Grafana | http://100.119.209.90:3000 |
| Prometheus | http://100.119.209.90:9090 |
| API Docs | http://100.119.209.90:8000/docs |
| Portainer | http://100.119.209.90:9000 |
| Supabase Studio | http://100.89.173.82:3001 |
| Neo4j Browser | http://100.89.173.82:7474 |
| n8n Workflows | http://100.67.42.36:5678 |
| Open WebUI | http://100.125.82.16:8000 |

---

## Node Architecture

### Cloud Nodes (VPS)

| Node | Public IP | Tailscale IP | Role | Containers |
|------|-----------|--------------|------|------------|
| **PrimeCore1** | 141.136.35.51 | 100.119.209.90 | Orchestration Hub | 12 |
| **PrimeCore2** | 147.93.84.82 | 100.89.173.82 | Memory & Data | 23 |
| **PrimeCore3** | 168.231.79.57 | 100.77.229.6 | Voice Systems | 5 |
| **PrimeCore4** | 69.62.123.97 | 100.67.42.36 | Workflows | 4 |
| **PrimeSandbox** | primesandbox.online | 100.125.82.16 | Testing/Dev | 14 |

### Edge Nodes (Raspberry Pi)

| Node | Tailscale IP | Role | Containers |
|------|--------------|------|------------|
| **SparkAgent-Edge-Pi** | 100.109.171.59 | Voice Hub | 5 |
| **jups-edge-pi5** | 100.126.3.86 | Development | 4 |
| **NAS-Storage-Hub** | 100.101.179.98 | Storage | 3 |

---

## Container Inventory

### PrimeCore1 - Orchestration Hub (12 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| spark-ui | spark-ui:v2.2 | 3002 | Web Interface |
| grafana | grafana/grafana:latest | 3000 | Monitoring |
| prometheus | prom/prometheus:latest | 9090 | Metrics |
| postgres | postgres:15-alpine | 5432 | Database |
| qdrant-main | qdrant/qdrant:latest | 6333, 6334 | Vector DB |
| redis-app | redis/redis-stack:latest | 6380, 8001 | Cache |
| litellm-proxy | ghcr.io/berriai/litellm:main-latest | 4000 | LLM Gateway |
| phoenix | arizephoenix/phoenix:latest | 6006 | LLM Tracing |
| postgrest | postgrest/postgrest:latest | - | REST API |
| mosquitto | eclipse-mosquitto:latest | 1883, 9001 | MQTT |
| caddy-proxy | caddy:latest | - | Reverse Proxy |
| portainer | portainer/portainer-ce:latest | 9000, 9443 | Container Mgmt |

### PrimeCore2 - Memory & Data (23 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| memory-core-neo4j | neo4j:5.12 | 7474, 7687 | Graph DB |
| memory-core-spiral-mcp | spiral-memory-mcp:latest | 3100, 9797 | Memory MCP |
| supabase-db | supabase/postgres:15.8.1.060 | - | Postgres |
| supabase-kong | kong:2.8.1 | 8000, 8443 | API Gateway |
| supabase-studio | supabase/studio | 3001 | Admin UI |
| supabase-auth | supabase/gotrue | - | Auth |
| supabase-rest | postgrest/postgrest | - | REST API |
| supabase-realtime | supabase/realtime | - | Websockets |
| supabase-storage | supabase/storage-api | - | File Storage |
| supabase-analytics | supabase/logflare | 4000 | Logs |
| supabase-pooler | supabase/supavisor | 5432, 6543 | Connection Pool |
| supabase-meta | supabase/postgres-meta | - | DB Admin |
| supabase-edge-functions | supabase/edge-runtime | - | Edge Functions |
| supabase-vector | timberio/vector | - | Log Shipper |
| supabase-imgproxy | darthsim/imgproxy | - | Image Processing |
| primecore2-minio | quay.io/minio/minio | 9001, 9002 | Object Storage |
| nextcloud | nextcloud:28-apache | 8080 | File Sync |
| nextcloud-db | postgres:15 | - | NC Database |
| nextcloud-redis | redis:7-alpine | - | NC Cache |
| nextcloud-cron | nextcloud:28-apache | - | NC Jobs |
| portainer-agent | portainer/agent | 9003 | Agent |
| promtail | grafana/promtail | - | Log Collector |
| node-exporter | prom/node-exporter | - | Metrics |

### PrimeCore3 - Voice Systems (5 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| whisper | fedirz/faster-whisper-server:latest-cpu | 8100 | STT |
| kokoro-tts | ghcr.io/remsky/kokoro-fastapi-cpu | 8880 | TTS |
| portainer-agent | portainer/agent | 9004 | Agent |
| promtail | grafana/promtail | - | Logs |
| primecore3-node-exporter | prom/node-exporter | 9100 | Metrics |

### PrimeCore4 - Workflows (4 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| n8n | n8nio/n8n:latest | 5678 | Workflow Automation |
| portainer-agent | portainer/agent | 9001 | Agent |
| promtail | grafana/promtail | - | Logs |
| node-exporter | prom/node-exporter | - | Metrics |

### PrimeSandbox - Testing (14 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| spark-watcher-server | prime-spark/watcher-server | 8765, 8766 | Grok Voice Agent |
| ollama | ollama/ollama | 11434 | Local LLM |
| openwebui | ghcr.io/open-webui/open-webui | 8000 | Chat UI |
| whisper | onerahmet/openai-whisper-asr-webservice | 9000 | STT |
| edge-tts | rhasspy/larynx | 5500 | TTS |
| n8n | n8nio/n8n | 5678 | Workflows |
| qdrant | qdrant/qdrant | 6333 | Vector DB |
| redis | redis:7-alpine | 6379 | Cache |
| caddy | caddy | - | Proxy |
| consul | hashicorp/consul | - | Service Discovery |
| vault | hashicorp/vault | - | Secrets |
| portainer-agent | portainer/agent | 9001 | Agent |
| promtail | grafana/promtail | - | Logs |
| node-exporter | prom/node-exporter | - | Metrics |

### SparkAgent-Edge-Pi (5 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| prime-spark-voice-hub | voice_interface-voice-hub | 8005 | Voice Processing |
| prime-spark-v2 | prime-spark-v2:latest | 3002 | Edge UI |
| prime-spark-voice-redis | redis:7-alpine | - | Voice Cache |
| portainer-agent | portainer/agent | 9001 | Agent |
| promtail | grafana/promtail | - | Logs |

### NAS-Storage-Hub (3 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| nextcloud | nextcloud | 8081 | File Storage |
| portainer-agent | portainer/agent | 9001 | Agent |
| node-exporter | prom/node-exporter | - | Metrics |

### jups-edge-pi5 - Development (4 containers)

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| big-bear-home-assistant | ghcr.io/home-assistant/home-assistant | - | Home Automation |
| whisper | rhasspy/wyoming-whisper | 10300 | STT (Wyoming) |
| kokoro-tts | ghcr.io/remsky/kokoro-fastapi-cpu | 8880 | TTS |
| portainer_agent | portainer/agent | 9001 | Agent |

---

## Service Port Reference

### Core Services

| Service | Node | Port | Protocol |
|---------|------|------|----------|
| Spark UI | PrimeCore1 | 3002 | HTTP |
| FastAPI | PrimeCore1 | 8000 | HTTP |
| Grafana | PrimeCore1 | 3000 | HTTP |
| Prometheus | PrimeCore1 | 9090 | HTTP |
| Portainer | PrimeCore1 | 9000 | HTTP |
| LiteLLM | PrimeCore1 | 4000 | HTTP |
| Phoenix | PrimeCore1 | 6006 | HTTP |

### Databases

| Service | Node | Port | Protocol |
|---------|------|------|----------|
| PostgreSQL | PrimeCore1 | 5432 | TCP |
| Redis | PrimeCore1 | 6380 | TCP |
| Qdrant | PrimeCore1 | 6333/6334 | HTTP/gRPC |
| Neo4j | PrimeCore2 | 7474/7687 | HTTP/Bolt |
| Supabase Postgres | PrimeCore2 | 5432 | TCP |

### Voice/AI

| Service | Node | Port | Protocol |
|---------|------|------|----------|
| Whisper STT | PrimeCore3 | 8100 | HTTP |
| Kokoro TTS | PrimeCore3 | 8880 | HTTP |
| Whisper Wyoming | jups-edge-pi5 | 10300 | TCP |
| Ollama | PrimeSandbox | 11434 | HTTP |

### Messaging

| Service | Node | Port | Protocol |
|---------|------|------|----------|
| MQTT | PrimeCore1 | 1883 | MQTT |
| MQTT WS | PrimeCore1 | 9001 | WebSocket |

---

## GitHub Repositories

| Repository | Purpose |
|------------|---------|
| [Jupdefi/Spark-ai-interface](https://github.com/Jupdefi/Spark-ai-interface) | Next.js Web UI |
| [Jupdefi/prime-spark-v2.o-system](https://github.com/Jupdefi/prime-spark-v2.o-system) | Core System |
| [Jupdefi/Prime-Spark-v2-ray-cluster](https://github.com/Jupdefi/Prime-Spark-v2-ray-cluster) | Ray Cluster |
| [Jupdefi/spark-watcher-server](https://github.com/Jupdefi/spark-watcher-server) | Watcher Voice Agent |
| [prime-Spark-ai-project/Prime-Spark-spiral-memory-mcp](https://github.com/prime-Spark-ai-project/Prime-Spark-spiral-memory-mcp) | Spiral Memory MCP |

---

## Notion Documentation

| Page | Description |
|------|-------------|
| [Workspace Map](https://www.notion.so/Prime-Spark-v2-0-Workspace-map-2c5c730ec2c88057b98df2b3a20c1820) | Main hub |
| [Architecture Overview](https://www.notion.so/Architecture-Overview-2c9c730ec2c881989f81e796447eb4ee) | System design |
| [Services & Ports](https://www.notion.so/Services-Ports-2c9c730ec2c88168a9abc1b48608515b) | Port reference |
| [Environment Variables](https://www.notion.so/V2-Environment-Variables-2c9c730ec2c881559ba2f69bdf892875) | Config |
| [Memory Architecture](https://www.notion.so/Memory-Architecture-Holy-Trinity-2c9c730ec2c88116b9f3e75d7cfeea56) | Memory system |
| [Spiral Memory MCP](https://www.notion.so/Spiral-Memory-MCP-2c9c730ec2c881e6b30cd0af56ed4af3) | MCP docs |
| [Agent System](https://www.notion.so/Agent-System-2c9c730ec2c881aebbe6ce30d420fc98) | Agents |
| [Spark Prime Meta-Agent](https://www.notion.so/Spark-Prime-Meta-Agent-2c9c730ec2c88106ab92f992cce5a944) | Core agent |
| [PrimeCore1](https://www.notion.so/PrimeCore1-site-Orchestration-2a3c730ec2c880a3bf4cf4b0a8da956b) | Node docs |
| [PrimeCore2](https://www.notion.so/PrimeCore2-site-Memory-Data-2a3c730ec2c880419bf1ed8d62a9966a) | Node docs |
| [PrimeCore3](https://www.notion.so/PrimeCore3-site-Voice-Systems-2a3c730ec2c880e1b3fce70db510b672) | Node docs |
| [PrimeCore4](https://www.notion.so/PrimeCore4-site-Code-Images-2a6c730ec2c8809ebd5cca0018bb1d73) | Node docs |
| [PrimeSandbox](https://www.notion.so/Primesandbox-online-AI-Test-Development-Server-2a6c730ec2c880e085a1e2522c97717e) | Node docs |
| [Spark UI](https://www.notion.so/Spark-UI-Web-Interface-2dbc730ec2c8812993f5ef379aac2b37) | UI docs |
| [Watcher Spark](https://www.notion.so/Watcher-Spark-Voice-Agent-2dbc730ec2c881d6be7ad43cd39fcf15) | Voice agent |
| [Ray Cluster](https://www.notion.so/Ray-Cluster-System-Reference-2dbc730ec2c881cb8b3aefc8c0157dab) | Ray docs |

---

## API Endpoints

### Health Checks

```bash
# Quick health
curl http://100.119.209.90:8000/health

# Deep health with circuit breakers
curl http://100.119.209.90:8000/health/deep

# Prometheus metrics
curl http://100.119.209.90:9090/api/v1/targets
```

### LLM Gateway (LiteLLM)

```bash
# Models list
curl http://100.119.209.90:4000/v1/models

# Chat completion
curl http://100.119.209.90:4000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"model":"ollama/llama3.2","messages":[{"role":"user","content":"Hello"}]}'
```

### Voice Services

```bash
# Whisper STT (PrimeCore3)
curl -X POST http://100.77.229.6:8100/v1/audio/transcriptions \
  -F "file=@audio.wav"

# Kokoro TTS (PrimeCore3)
curl -X POST http://100.77.229.6:8880/v1/audio/speech \
  -H "Content-Type: application/json" \
  -d '{"input":"Hello world","voice":"bf_lily"}'
```

### Databases

```bash
# Supabase REST (via Kong)
curl http://100.89.173.82:8000/rest/v1/table_name \
  -H "apikey: $SUPABASE_ANON_KEY"

# Neo4j HTTP
curl http://100.89.173.82:7474/db/neo4j/tx/commit \
  -H "Content-Type: application/json" \
  -d '{"statements":[{"statement":"MATCH (n) RETURN count(n)"}]}'

# Qdrant
curl http://100.119.209.90:6333/collections
```

---

## MCP Servers Available

| Server | Purpose | Endpoint |
|--------|---------|----------|
| github | Repository management | GitHub API |
| docker | Container operations | Local Docker |
| supabase-postgrest | Supabase CRUD | PrimeCore2:8000 |
| filesystem | File operations | Local FS |
| nextcloud | File sync | PrimeCore2:8080 |
| portainer | Container management | PrimeCore1:9000 |
| primespark | Node/service management | Multiple |
| pai-memory | Persistent AI memory | SQLite |
| office-powerpoint | Presentation creation | Local |
| pdf-reader | Document processing | Local |
| context7 | Library documentation | API |
| Notion | Workspace management | Notion API |

---

## Tailscale Network

```
┌─────────────────────────────────────────────────────────────────┐
│                    TAILSCALE MESH (100.x.x.x)                    │
└─────────────────────────────────────────────────────────────────┘
                              │
    ┌─────────────────────────┼─────────────────────────┐
    │                         │                         │
┌───────────┐          ┌───────────┐          ┌───────────┐
│ CLOUD VPS │          │ CLOUD VPS │          │ EDGE Pi   │
├───────────┤          ├───────────┤          ├───────────┤
│ PrimeCore1│          │ PrimeCore2│          │ SparkAgent│
│ .209.90   │◄────────►│ .173.82   │◄────────►│ .171.59   │
│ Orch Hub  │          │ Memory    │          │ Voice Hub │
└───────────┘          └───────────┘          └───────────┘
    │                         │                         │
    │    ┌───────────┐        │                         │
    │    │ PrimeCore3│        │                         │
    └───►│ .229.6    │◄───────┘                         │
         │ Voice Sys │                                  │
         └───────────┘                                  │
              │                                         │
         ┌───────────┐   ┌───────────┐   ┌───────────┐  │
         │ PrimeCore4│   │ Sandbox   │   │ NAS       │  │
         │ .42.36    │   │ .82.16    │   │ .179.98   │◄─┘
         │ Workflows │   │ Testing   │   │ Storage   │
         └───────────┘   └───────────┘   └───────────┘
```

---

## Common Operations

### Start/Stop Services

```bash
# PrimeCore1 (local)
docker compose up -d
docker compose down

# Remote nodes via Portainer API or SSH
ssh root@primecore2.site "cd /opt/prime-spark && docker compose up -d"
```

### View Logs

```bash
# Local
docker logs -f spark-ui --tail=100

# Via Grafana/Loki
# http://100.119.209.90:3000 → Explore → Loki
```

### Deploy Updates

```bash
# Build and push
docker build -t spark-ui:v2.3 .
docker tag spark-ui:v2.3 registry/spark-ui:v2.3

# Deploy
docker pull registry/spark-ui:v2.3
docker compose up -d
```

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Container not starting | `docker logs <container>` |
| Port conflict | `netstat -tlnp \| grep <port>` |
| Tailscale unreachable | `tailscale status`, `tailscale ping <ip>` |
| High memory | `docker stats`, check for leaks |
| Supabase 500 | Check `supabase-kong` and `supabase-rest` logs |
| Neo4j auth fail | Default: neo4j/neo4j, change on first login |

---

## Version History

- **v2.0.0** (2025-12) - Initial Prime Spark v2 release
- **v2.1.0** (2025-12) - Added Spiral Memory MCP
- **v2.2.0** (2026-01) - Added Watcher Spark voice agent
