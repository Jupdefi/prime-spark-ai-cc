# Prime Spark AI - System Architecture

**Version:** 3.0.0 (Updated for Actual Deployment)
**Last Updated:** 2025-01-09
**Status:** 75 Containers Deployed, Production-Ready Core

---

## Table of Contents
1. [Overview](#overview)
2. [Architecture Diagram](#architecture-diagram)
3. [Node Infrastructure](#node-infrastructure)
4. [Data Flow Pathways](#data-flow-pathways)
5. [API Integration Points](#api-integration-points)
6. [Network Topology](#network-topology)
7. [Component Interactions](#component-interactions)

---

## Overview

Prime Spark AI is a hybrid edge-cloud AI platform spanning 7 production nodes with 75+ containers, connecting Raspberry Pi edge devices with enterprise cloud infrastructure via Tailscale mesh networking. The system includes centralized storage and backup via an 8TB NAS.

**Key Design Principles:**
- **Edge-First Processing**: AI inference happens locally when possible
- **Intelligent Fallback**: Cloud resources used when edge is overloaded
- **Distributed Storage**: Supabase, Nextcloud, MinIO across multiple tiers
- **Event-Driven**: MQTT + Kafka streams enable real-time responsiveness
- **Mesh Networking**: Tailscale provides zero-config secure connectivity

**Major Platform Components:**
- 11 AI/ML Services (Ollama, Open WebUI, ComfyUI, Flowise, etc.)
- 20+ Data Services (Supabase stack, Nextcloud, PostgreSQL, TimescaleDB)
- 5 Messaging Services (MQTT, Kafka)
- 5 Workflow Services (Airflow stack, n8n)
- 34 Infrastructure Services (Vault, Consul, Prometheus, Grafana, etc.)

---

## Architecture Diagram

### High-Level System View

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                         PRIME SPARK AI PLATFORM                               │
│                  Hybrid Edge-Cloud Infrastructure (75 Containers)             │
└──────────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                              CLIENT LAYER                                    │
│  • Web Apps • Mobile Apps • CLI Tools • IoT Devices                         │
└────────────────────────────┬────────────────────────────────────────────────┘
                             │ HTTPS/WebSocket
                             ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           API GATEWAY LAYER                                  │
│  ┌─────────────────────────────────────────────────────────────┐            │
│  │ FastAPI Server (Port 8000) + Supabase Kong Gateway          │            │
│  │  • Authentication (JWT + Supabase Auth)                      │            │
│  │  • Request Validation (Pydantic)                             │            │
│  │  • Rate Limiting                                             │            │
│  │  • CORS Middleware                                           │            │
│  │  • Health Checks                                             │            │
│  └─────────────────────────────────────────────────────────────┘            │
└────────┬────────────────────────────────────────────────────────────────────┘
         │
         └──────────────┬──────────────┬──────────────┬───────────
                        │              │              │
                  Tailscale Mesh Network (100.x.x.x)
                        │              │              │
         ┌──────────────┴──────────────┴──────────────┴───────────┐
         ▼              ▼              ▼              ▼           ▼
    ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐  ┌─────────┐
    │PrimeCore│   │PrimeCore│   │PrimeCore│   │PrimeCore│  │  Pi5    │
    │    1    │   │    2    │   │    3    │   │    4    │  │ Gateway │
    │(15 cont)│   │(25 cont)│   │( 7 cont)│   │(11 cont) │ │(17 cont)│
    └─────────┘   └─────────┘   └─────────┘   └─────────┘  └─────────┘
         │              │              │              │           │
         ▼              ▼              ▼              ▼           ▼
```

---

## Node Infrastructure

### Current Deployment (7 Nodes + 1 Incoming)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                            PRODUCTION NODES                                  │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ PRIMECORE1 (VPS - Oracle Cloud) ──────────────────────────────────────────┐
│                                                                              │
│ Tailscale IP: 100.110.3.68                                                  │
│ Role: Central Hub - Monitoring, Messaging, AI/ML Workflows                  │
│ Containers: 15                                                               │
│                                                                              │
│ Infrastructure (6):                                                          │
│   • vault - Secret management                                               │
│   • portainer - Container management UI                                     │
│   • node-exporter - Prometheus metrics                                      │
│   • caddy - Reverse proxy/SSL                                               │
│   • consul - Service discovery                                              │
│   • redis - Cache/message broker                                            │
│                                                                              │
│ Monitoring (2):                                                              │
│   • prometheus (9090) - Metrics collection from all 5 nodes                 │
│   • grafana (3000) - Metrics visualization                                  │
│                                                                              │
│ Messaging (2):                                                               │
│   • primespark-mqtt (1883/9091) - MQTT broker (Eclipse Mosquitto)          │
│   • primespark-mqtt-exporter - MQTT metrics for Prometheus                  │
│                                                                              │
│ AI/ML (3):                                                                   │
│   • flowise (3001) - LangChain workflow automation                          │
│   • openwebui (3000) - Web UI for LLMs                                      │
│   • llamaparse - Document parsing                                           │
│                                                                              │
│ Automation (2):                                                              │
│   • n8n - Workflow automation                                               │
│   • mlflow - ML experiment tracking                                         │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ PRIMECORE2 (Tailscale Node) ──────────────────────────────────────────────┐
│                                                                              │
│ Tailscale IP: 100.89.173.82                                                 │
│ Role: Data Platform Hub - Supabase & Nextcloud                              │
│ Containers: 25                                                               │
│                                                                              │
│ Supabase Stack (13):                                                         │
│   • supabase-db - PostgreSQL 15 + pgvector                                  │
│   • supabase-kong - API Gateway                                             │
│   • supabase-rest - PostgREST API                                           │
│   • supabase-auth - Authentication                                          │
│   • supabase-storage - Object storage                                       │
│   • supabase-realtime - WebSocket server                                    │
│   • supabase-meta - Metadata management                                     │
│   • supabase-studio (3001) - Admin UI                                       │
│   • supabase-edge-functions - Serverless functions                          │
│   • supabase-pooler - Connection pooling                                    │
│   • supabase-vector - Vector search                                         │
│   • supabase-imgproxy - Image optimization                                  │
│   • supabase-analytics - Usage analytics                                    │
│                                                                              │
│ Nextcloud Stack (4):                                                         │
│   • nextcloud - File sync & collaboration                                   │
│   • nextcloud-db - PostgreSQL database                                      │
│   • nextcloud-redis - Cache                                                 │
│   • nextcloud-cron - Background jobs                                        │
│                                                                              │
│ Storage & Backup (3):                                                        │
│   • primecore2-minio - S3-compatible storage                                │
│   • primecore2-backup-manager - Backup coordination                         │
│   • primecore2-backup-scheduler - Backup scheduling                         │
│                                                                              │
│ Infrastructure (5):                                                          │
│   • vault, portainer-agent, node-exporter, caddy, consul                    │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ PRIMECORE3 (Tailscale Node) ──────────────────────────────────────────────┐
│                                                                              │
│ Tailscale IP: 100.103.152.91                                                │
│ Role: Voice AI Platform                                                     │
│ Containers: 7                                                                │
│                                                                              │
│ Voice AI Stack (2):                                                          │
│   • primecore3-voice-studio - Voice processing UI                           │
│   • primecore3-whisper - Speech-to-text                                     │
│                                                                              │
│ Infrastructure (5):                                                          │
│   • vault, portainer-agent, node-exporter, caddy, consul                    │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ PRIMECORE4 (Tailscale Node) ──────────────────────────────────────────────┐
│                                                                              │
│ Tailscale IP: 100.109.95.14                                                 │
│ Role: AI/ML & Development Platform                                          │
│ Containers: 11                                                               │
│                                                                              │
│ AI/ML Stack (4):                                                             │
│   • primecore_ollama (11434) - Local LLM server                             │
│   • primecore_comfyui - Stable Diffusion UI                                 │
│   • primecore_qdrant (6333) - Vector database                               │
│   • primecore_jupyter - Jupyter notebooks                                   │
│                                                                              │
│ Development (2):                                                             │
│   • primecore_code_server - VS Code in browser                              │
│   • prime-spark-command-core - Command center UI                            │
│                                                                              │
│ Infrastructure (5):                                                          │
│   • vault, portainer-agent, node-exporter, caddy, consul                    │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ PI5 (Edge Gateway - Current Control Node) ────────────────────────────────┐
│                                                                              │
│ Hardware: Raspberry Pi 5 8GB, Pironman5 case, Hailo-8 AI accelerator       │
│ Tailscale IP: 100.109.171.59                                                │
│ Role: Edge Gateway, Data Pipeline, Local AI                                 │
│ Containers: 17                                                               │
│                                                                              │
│ Airflow Stack (4):                                                           │
│   • prime-spark-airflow-webserver (8081) - Airflow UI                      │
│   • prime-spark-airflow-scheduler - DAG scheduler                           │
│   • prime-spark-airflow-worker - Task executor                              │
│   • prime-spark-airflow-db - PostgreSQL for Airflow                        │
│                                                                              │
│ Data Streaming (3):                                                          │
│   • prime-spark-kafka (9092) - Message broker                               │
│   • prime-spark-zookeeper (2181) - Kafka coordination                       │
│   • prime-spark-kafka-ui (8080) - Kafka admin UI                            │
│                                                                              │
│ Databases (3):                                                               │
│   • prime-spark-timescaledb (5433) - Time-series database                  │
│   • postgres-1 (5432) - General PostgreSQL                                  │
│   • kva-postgres - KVA application database                                 │
│                                                                              │
│ AI/ML (2):                                                                   │
│   • ollama (11434) - Local LLM server                                       │
│   • open-webui (3000) - Web UI for LLMs                                     │
│                                                                              │
│ Storage (1):                                                                 │
│   • kva-minio - S3-compatible storage                                       │
│                                                                              │
│ Infrastructure (3):                                                          │
│   • portainer-agent - Container management                                  │
│   • prime-spark-node-exporter (9100) - Prometheus metrics                  │
│   • prime-spark-api (8000) - REST API server                                │
│                                                                              │
│ Smart Home (1):                                                              │
│   • homeassistant - Home automation                                         │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ PRIMESANDBOX (Development/Testing Node) ──────────────────────────────────┐
│                                                                              │
│ Role: Experimental workloads, feature testing                               │
│ Status: Online, container count TBD                                         │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ SPARK AGENT (Incoming - Week of 2025-01-09) ──────────────────────────────┐
│                                                                              │
│ Hardware: Pironman5 Max Pi5 16GB, 2TB NVMe SSD, Hailo-8                     │
│ Audio: ReSpeaker USB 4 Mic Array                                            │
│ Role: Voice Interface & Audio Processing                                    │
│ Planned Services:                                                            │
│   • Voice recognition (Whisper)                                             │
│   • Voice synthesis (Piper/Coqui TTS)                                       │
│   • Audio processing pipeline                                               │
│   • Task execution agent                                                    │
│   • Local LLM inference (Ollama)                                            │
│   • Hailo-8 accelerated inference                                           │
└─────────────────────────────────────────────────────────────────────────────┘

┌─ ARGON EON NAS (Storage Hub) ──────────────────────────────────────────────┐
│                                                                              │
│ Hardware: Argon EON Pi4 8GB, 4x 2TB SSDs (8TB combined)                     │
│ Tailscale IP: 100.101.179.98                                                │
│ Local IP: 192.168.1.49                                                      │
│ Role: Central Storage & Backup Hub                                          │
│ OS: OpenMediaVault                                                           │
│ Containers: TBD (Portainer agent + Nextcloud)                               │
│                                                                              │
│ Services:                                                                    │
│   • NFS/SMB file sharing (models, datasets, backups)                        │
│   • Automated backup target for all nodes                                   │
│   • Nextcloud sync with primecore2                                          │
│   • Docker volume storage                                                   │
│   • Media storage and serving                                               │
│                                                                              │
│ Infrastructure (2):                                                          │
│   • portainer-agent - Container management                                  │
│   • node-exporter - Prometheus metrics                                      │
└─────────────────────────────────────────────────────────────────────────────┘

```

---

## Data Flow Pathways

### Flow 1: LLM Inference (Edge-First with Failover)

```
┌─────────┐
│ Client  │
└────┬────┘
     │ POST /api/llm/generate
     ▼
┌──────────────────┐
│ API Gateway      │
│ • Authenticate   │───────┐
│ • Validate       │       │ Check Supabase cache
└────┬─────────────┘       ▼
     │              ┌──────────────┐
     │              │ Supabase DB  │
     │              │ pgvector     │
     │         Hit  └──────┬───────┘
     │  ◄──────────────────┘
     │
     │ Miss
     ▼
┌──────────────────┐
│ Router Manager   │
│ • Check health   │
│ • Route decision │
└────┬─────────────┘
     │
     ├──────────────┬──────────────┐
     │ Edge-first   │ Cloud fallback│
     ▼              ▼               ▼
┌─────────┐   ┌─────────┐    ┌─────────┐
│ Pi5     │   │PrimeCore│    │ Cloud   │
│ Ollama  │   │ Ollama  │    │ LLM API │
│ (local) │   │ (mesh)  │    │ (backup)│
└────┬────┘   └────┬────┘    └────┬────┘
     │             │              │
     └─────────────┴──────────────┘
                   │ Response
                   ▼
           ┌──────────────┐
           │ Supabase DB  │──► Cache result (pgvector)
           └──────┬───────┘
                  │
                  ▼
           ┌──────────────┐
           │ MQTT         │──► Publish event
           │ edge.ai.     │    (async)
           │ inference    │
           └──────┬───────┘
                  │
                  ▼
           ┌──────────────┐
           │TimescaleDB   │──► Store metrics
           │ai_inference_ │
           │results       │
           └──────────────┘
                  │
                  ▼
           ┌──────────────┐
           │ Client       │◄── Return response
           └──────────────┘
```

### Flow 2: Voice Processing (Spark Agent - Planned)

```
┌──────────────┐
│ User Speech  │
└──────┬───────┘
       │ Audio → ReSpeaker 4-Mic Array
       ▼
┌──────────────────┐
│ Spark Agent      │
│ • Beamforming    │
│ • Noise Cancel   │
│ • VAD Detection  │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ Whisper (local)  │──► Speech-to-Text
│ Hailo-8 Accel    │
└────────┬─────────┘
         │ Transcription
         ▼
┌──────────────────┐
│ Ollama (local)   │──► Intent Processing
│ or Pi5 via mesh  │
└────────┬─────────┘
         │ LLM Response
         ▼
┌──────────────────┐
│ Piper TTS        │──► Text-to-Speech
└────────┬─────────┘
         │ Audio
         ▼
┌──────────────────┐
│ Speaker Output   │
└──────────────────┘
```

### Flow 3: Data Persistence Tiering

```
┌───────────────┐
│ Write Request │
└───────┬───────┘
        │
        ├───────────────┬───────────────┬───────────────┐
        ▼               ▼               ▼               ▼
    ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐
    │ Tier 1  │    │ Tier 2  │    │ Tier 3  │    │ Tier 4  │
    │ Supabase│    │ NAS     │    │ MinIO   │    │ Next    │
    │ (hot)   │    │ (warm)  │    │ (cold)  │    │ cloud   │
    │ pgvector│    │ 8TB     │    │ S3      │    │ storage │
    └─────────┘    └─────────┘    └─────────┘    └─────────┘
```

### Flow 4: Edge-to-Cloud Sync

```
┌──────────────┐
│ Edge Device  │
│ (Pi5/Agent)  │
└──────┬───────┘
       │ Telemetry generated
       ▼
┌──────────────┐
│ MQTT Pub     │──► Publish to broker
│              │    (PrimeCore1:1883)
└──────┬───────┘
       │
       │ Tailscale Mesh
       ▼
┌──────────────┐
│ MQTT Broker  │──► Topic: edge.telemetry
│ (PrimeCore1) │
└──────┬───────┘
       │
       ├────────────────────┬────────────────────┐
       ▼                    ▼                    ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│ Prometheus   │    │ Supabase     │    │ Kafka        │
│ Scraper      │    │ Realtime     │    │ Bridge       │
└──────────────┘    └──────────────┘    └──────┬───────┘
                                               │
                                               ▼
                                        ┌──────────────┐
                                        │TimescaleDB   │
                                        │Ingester      │
                                        └──────────────┘
```

---

## API Integration Points

### Endpoint Categories

**1. Health & Status**
```
GET  /health                      # Basic health check
GET  /api/health/detailed         # All subsystems across mesh

Response:
{
  "status": "healthy",
  "mesh_status": "connected",
  "nodes": {
    "primecore1": "healthy",
    "primecore2": "healthy",
    "primecore3": "healthy",
    "primecore4": "healthy",
    "pi5": "healthy",
    "spark-agent": "healthy"
  },
  "subsystems": {
    "supabase": "healthy",
    "mqtt": "healthy",
    "kafka": "healthy",
    "ollama": "healthy"
  }
}
```

**2. Authentication (Supabase)**
```
POST /api/auth/login              # Login via Supabase Auth
POST /api/auth/register           # Register user
POST /api/auth/refresh            # Refresh token
GET  /api/auth/me                 # Current user

Example:
curl -X POST http://100.109.171.59:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "password": "password"}'
```

**3. LLM Operations**
```
POST /api/llm/generate            # Sync generation
POST /api/llm/generate/stream     # Streaming generation
GET  /api/llm/models              # List models across mesh
POST /api/llm/embeddings          # Generate embeddings (nomic-embed-text)

Example:
curl -X POST http://100.109.171.59:8000/api/llm/generate \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -d '{
    "prompt": "Explain quantum computing",
    "model": "llama3.2:latest",
    "max_tokens": 500,
    "use_cache": true,
    "prefer_node": "pi5"
  }'
```

**4. Vector Search (Supabase pgvector)**
```
POST /api/vectors/search          # Semantic search
POST /api/vectors/store           # Store embeddings
GET  /api/vectors/collections     # List collections

Example:
curl -X POST http://100.89.173.82:8000/api/vectors/search \
  -H "Authorization: Bearer <token>" \
  -d '{
    "query": "How do I configure Tailscale?",
    "collection": "documentation",
    "limit": 10,
    "threshold": 0.7
  }'
```

**5. File Operations (Nextcloud)**
```
POST /api/files/upload            # Upload to Nextcloud
GET  /api/files/download/{path}   # Download from Nextcloud
GET  /api/files/list/{path}       # List directory
DELETE /api/files/{path}          # Delete file

Example:
curl -X POST http://100.89.173.82:8000/api/files/upload \
  -H "Authorization: Bearer <token>" \
  -F "file=@document.pdf" \
  -F "path=/ai-outputs/"
```

**6. MQTT Messaging**
```
POST /api/mqtt/publish            # Publish message
POST /api/mqtt/subscribe          # Subscribe to topic
GET  /api/mqtt/status             # Broker status

Example:
curl -X POST http://100.110.3.68:8000/api/mqtt/publish \
  -H "Authorization: Bearer <token>" \
  -d '{
    "topic": "edge/telemetry/pi5",
    "message": {"cpu": 45, "temp": 62},
    "qos": 1
  }'
```

**7. Voice Processing (Spark Agent - Planned)**
```
POST /api/voice/stt               # Speech-to-Text
POST /api/voice/tts               # Text-to-Speech
POST /api/voice/process           # Full voice pipeline
GET  /api/voice/status            # Agent status

Example:
curl -X POST http://<spark-agent-ip>:8000/api/voice/stt \
  -H "Authorization: Bearer <token>" \
  -F "audio=@recording.wav" \
  -F "model=whisper-large-v3"
```

**8. System Information**
```
GET  /api/system/info             # Infrastructure details
GET  /api/mesh/status             # Tailscale mesh status
GET  /api/containers/list         # All 75 containers

Response (system/info):
{
  "total_nodes": 6,
  "total_containers": 75,
  "mesh_network": "tailscale",
  "nodes": [
    {"id": "primecore1", "ip": "100.110.3.68", "containers": 15},
    {"id": "primecore2", "ip": "100.89.173.82", "containers": 25},
    {"id": "primecore3", "ip": "100.103.152.91", "containers": 7},
    {"id": "primecore4", "ip": "100.109.95.14", "containers": 11},
    {"id": "pi5", "ip": "100.109.171.59", "containers": 17},
    {"id": "primesandbox", "ip": "TBD", "status": "online"}
  ]
}
```

---

## Network Topology

### Tailscale Mesh Network

```
                    TAILSCALE MESH (100.x.x.x/32)

┌────────────────────────────────────────────────────────────┐
│                     Mesh Topology                          │
│                                                            │
│   ┌──────────┐         ┌──────────┐         ┌──────────┐ │
│   │PrimeCore1│◄───────►│PrimeCore2│◄───────►│PrimeCore3│ │
│   │100.110.  │         │100.89.   │         │100.103.  │ │
│   │  3.68    │         │ 173.82   │         │ 152.91   │ │
│   └────┬─────┘         └────┬─────┘         └────┬─────┘ │
│        │                    │                    │        │
│        │      ┌─────────────┴─────────────┐      │        │
│        │      │                           │      │        │
│        ▼      ▼                           ▼      ▼        │
│   ┌──────────┐                         ┌──────────┐      │
│   │PrimeCore4│◄───────────────────────►│   Pi5    │      │
│   │100.109.  │                         │100.109.  │      │
│   │  95.14   │                         │ 171.59   │      │
│   └──────────┘                         └────┬─────┘      │
│                                             │             │
│                     ┌───────────────────────┴─────┐       │
│                     ▼                             ▼       │
│              ┌──────────┐                  ┌──────────┐  │
│              │  Spark   │                  │  Argon   │  │
│              │  Agent   │                  │ EON NAS  │  │
│              │ (incoming)│                 │(incoming)│  │
│              └──────────┘                  └──────────┘  │
└────────────────────────────────────────────────────────────┘

All nodes can directly communicate with each other via Tailscale
No VPN server needed - fully decentralized mesh
Automatic NAT traversal and firewall penetration
```

### Network Segmentation

**1. Tailscale Mesh (100.x.x.x/32)**
- PrimeCore1: 100.110.3.68
- PrimeCore2: 100.89.173.82
- PrimeCore3: 100.103.152.91
- PrimeCore4: 100.109.95.14
- Pi5: 100.109.171.59
- Argon NAS: 100.101.179.98 (active)
- Spark Agent: TBD (will auto-assign on join)
- Purpose: Encrypted mesh for all service-to-service communication

**2. Edge LAN (192.168.1.0/24) - Local Only**
- Router: 192.168.1.1
- Pi5: 192.168.1.100
- Argon NAS: 192.168.1.49 (active)
- Spark Agent: TBD (local IP)
- Purpose: Local edge-to-edge communication, NFS/SMB access

**3. Docker Networks (Per-Node Bridge)**
```
Each node has: prime-spark-network (bridge)
Services communicate within node via bridge
Cross-node via Tailscale mesh
```

### Port Mapping by Node

**PrimeCore1 (100.110.3.68):**
```
1883  → MQTT Broker
9091  → MQTT WebSocket
9090  → Prometheus
3000  → Grafana
3001  → Flowise
8000  → API endpoints
```

**PrimeCore2 (100.89.173.82):**
```
8000  → Supabase Kong Gateway
3001  → Supabase Studio
5432  → PostgreSQL (pgvector)
9000  → MinIO
```

**PrimeCore3 (100.103.152.91):**
```
8000  → Voice Studio API
9000  → Whisper API
```

**PrimeCore4 (100.109.95.14):**
```
11434 → Ollama LLM
6333  → Qdrant Vector DB
8888  → Jupyter
8080  → Code Server
```

**Pi5 (100.109.171.59):**
```
8000  → Prime Spark API
8081  → Airflow Webserver
9092  → Kafka Broker
2181  → Zookeeper
8080  → Kafka UI
5433  → TimescaleDB
11434 → Ollama (local)
3000  → Open WebUI
```

---

## Component Interactions

### Service Dependency Graph

```
┌──────────────────────────────────────────────────────────┐
│                   DEPENDENCY HIERARCHY                    │
└──────────────────────────────────────────────────────────┘

Level 0 (Foundation)
┌─────────────┐  ┌─────────────┐  ┌─────────────┐
│ Tailscale   │  │   Vault     │  │   Consul    │
│ Mesh        │  │ (secrets)   │  │ (discovery) │
└─────────────┘  └─────────────┘  └─────────────┘

Level 1 (Data Platforms)
┌────────────┐  ┌────────────┐  ┌────────────┐  ┌────────────┐
│ Supabase   │  │ Nextcloud  │  │ Zookeeper  │  │   Ollama   │
│ PostgreSQL │  │ PostgreSQL │  │            │  │    LLM     │
└────────────┘  └────────────┘  └──────┬─────┘  └────────────┘
                                       │
                                       ▼
                                ┌────────────┐
                                │   Kafka    │
                                └──────┬─────┘
                                       │
                                       ▼
                                ┌────────────┐
                                │TimescaleDB │
                                └────────────┘

Level 2 (Messaging & Storage)
┌────────────┐  ┌────────────┐  ┌────────────┐
│    MQTT    │  │   MinIO    │  │  Qdrant    │
│   Broker   │  │  Storage   │  │  Vectors   │
└────────────┘  └────────────┘  └────────────┘

Level 3 (Application Services)
┌────────────┐  ┌────────────┐  ┌────────────┐
│  Airflow   │  │   n8n      │  │  Flowise   │
│  Pipeline  │  │ Workflows  │  │ LangChain  │
└────────────┘  └────────────┘  └────────────┘
       │              │              │
       └──────────────┴──────────────┘
                      │
                      ▼
               ┌────────────┐
               │Prime Spark │
               │    API     │
               └────────────┘

Level 4 (Observability)
┌────────────┐  ┌────────────┐  ┌────────────┐
│Prometheus  │  │  Grafana   │  │   Node     │
│            │──▶│            │  │  Exporters │
└────────────┘  └────────────┘  └────────────┘
```

### Startup Sequence (Recommended)

```bash
# 1. Foundation (all nodes in parallel)
# Tailscale already running as system service
ssh primecore1 "docker start vault consul"
ssh primecore2 "docker start vault consul"
ssh primecore3 "docker start vault consul"
ssh primecore4 "docker start vault consul"

# 2. Data Platforms
ssh primecore2 "docker-compose -f supabase-docker-compose.yml up -d"
ssh primecore2 "docker-compose -f nextcloud-docker-compose.yml up -d"
ssh pi5 "docker start prime-spark-zookeeper prime-spark-kafka"

# 3. Messaging & Storage
ssh primecore1 "docker start primespark-mqtt redis"
ssh primecore4 "docker start primecore_qdrant"
ssh pi5 "docker start prime-spark-timescaledb"

# 4. AI/ML Services
ssh primecore1 "docker start ollama openwebui flowise"
ssh primecore4 "docker start primecore_ollama primecore_comfyui"
ssh pi5 "docker start ollama open-webui"

# 5. Workflows & Automation
ssh primecore1 "docker start n8n mlflow"
ssh pi5 "docker-compose -f airflow-docker-compose.yml up -d"

# 6. Monitoring (last)
ssh primecore1 "docker start prometheus grafana"
# Node exporters start automatically

# 7. API Gateways
ssh primecore1 "docker start caddy"
ssh primecore2 "docker start caddy"
ssh pi5 "docker start prime-spark-api"
```

---

## Deployment Preparation

### Spark Agent Setup (Week of 2025-01-09)

**Pre-deployment Checklist:**
- [ ] Install Tailscale: `curl -fsSL https://tailscale.com/install.sh | sh`
- [ ] Join mesh: `tailscale up`
- [ ] Install Docker: `curl -fsSL https://get.docker.com | sh`
- [ ] Configure ReSpeaker drivers
- [ ] Install Hailo runtime: `sudo apt install hailo-all`
- [ ] Deploy voice services container stack
- [ ] Test MQTT connectivity to PrimeCore1
- [ ] Verify Ollama access via mesh

**Planned Services:**
```yaml
services:
  whisper:
    image: onerahmet/openai-whisper-asr-webservice
    environment:
      ASR_MODEL: large-v3
      ASR_ENGINE: faster_whisper
    devices:
      - /dev/hailo0

  piper-tts:
    image: rhasspy/piper
    volumes:
      - ./voices:/voices

  voice-agent:
    build: ./voice-agent
    environment:
      OLLAMA_HOST: http://100.109.171.59:11434
      MQTT_BROKER: mqtt://100.110.3.68:1883
      TAILSCALE_IP: ${SPARK_AGENT_IP}
```

### Argon EON NAS Setup (Week of 2025-01-09)

**Pre-deployment Checklist:**
- [ ] Install Tailscale
- [ ] Join mesh network
- [ ] Configure RAID array (if desired)
- [ ] Install NFS server: `sudo apt install nfs-kernel-server`
- [ ] Install Samba: `sudo apt install samba`
- [ ] Create mount points on all nodes
- [ ] Set up backup scripts
- [ ] Configure MinIO (optional, for S3 API)

**NFS Exports:**
```bash
/mnt/argon/models *(rw,sync,no_subtree_check,no_root_squash)
/mnt/argon/backups *(rw,sync,no_subtree_check,no_root_squash)
/mnt/argon/media *(ro,sync,no_subtree_check)
```

**Mount on Other Nodes:**
```bash
# Add to /etc/fstab on each node
<nas-tailscale-ip>:/mnt/argon/models /mnt/models nfs defaults 0 0
<nas-tailscale-ip>:/mnt/argon/backups /mnt/backups nfs defaults 0 0
```

---

## Technology Stack Summary

**Networking:**
- Tailscale (Mesh VPN)
- Docker Networking (Bridge)
- Caddy (Reverse Proxy/SSL)

**Data Platforms:**
- Supabase (PostgreSQL 15 + pgvector + 13 microservices)
- Nextcloud (File sync + collaboration)
- TimescaleDB (Time-series)
- MinIO (S3-compatible object storage)
- Qdrant (Vector database)

**Messaging:**
- Eclipse Mosquitto (MQTT broker)
- Apache Kafka (Streaming)
- Zookeeper (Coordination)

**AI/ML:**
- Ollama (2 instances - Pi5, PrimeCore4)
- Open WebUI (2 instances)
- Whisper (Speech-to-text)
- Flowise (LangChain workflows)
- ComfyUI (Stable Diffusion)
- MLflow (Experiment tracking)
- Hailo-8 (AI accelerator on Pi5 + Spark Agent)

**Workflows:**
- Apache Airflow (Data pipelines)
- n8n (Workflow automation)

**Monitoring:**
- Prometheus (Metrics collection)
- Grafana (Visualization)
- Node Exporter (System metrics on all 5 nodes)

**Infrastructure:**
- Vault (Secrets - 5 instances)
- Consul (Service discovery - 3 instances)
- Portainer (Container management - 5 agents)

---

## Conclusion

Prime Spark AI is a **production-deployed** hybrid edge-cloud platform with:

✅ **6 Nodes Online** (PrimeCore1-4, Pi5, PrimeSandbox)
✅ **75 Containers Running** across all infrastructure
✅ **Tailscale Mesh** providing zero-config secure connectivity
✅ **Distributed Data Platforms** (Supabase, Nextcloud, TimescaleDB)
✅ **Dual AI/ML Stack** (Edge + Cloud inference)
✅ **Real-time Messaging** (MQTT + Kafka)
✅ **Comprehensive Monitoring** (Prometheus + Grafana)
✅ **Full Observability** across all nodes

**Incoming This Week:**
- Spark Agent (Voice interface with Hailo-8)
- Argon EON NAS (8TB unified storage)

**Current Status**: Production-ready with 75 services operational, ready for voice agent and NAS integration.

---

**Document Version:** 3.0.0
**Last Updated:** 2025-01-09
**Maintained By:** Prime Spark AI Team
