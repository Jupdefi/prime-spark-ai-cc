# Prime Spark AI - n8n Workflows

This directory contains n8n workflow definitions for the Prime Spark AI orchestration system.

## Workflows

### 1. Agent Task Handoff (`1-agent-task-handoff.json`)
Handles context handoff between AI agents in the system.

**Endpoints:**
- `POST /webhook/agent-handoff` - Initiate agent handoff

**Features:**
- Agent availability verification
- Context persistence in Supabase
- MQTT notification to target agent
- Infrastructure event logging

### 2. Infrastructure Health Monitoring (`2-infrastructure-monitoring.json`)
Monitors the health of all Prime Spark infrastructure services.

**Trigger:** Every 5 minutes (scheduled)

**Services Monitored:**
- Prometheus (PrimeCore1)
- Nextcloud (PrimeCore2)
- Ollama (Pi5)
- Ollama (PrimeCore4)
- Supabase (PrimeCore2)

**Features:**
- Parallel health checks
- Health status analysis and aggregation
- Automatic alert creation for unhealthy services
- Event logging

### 3. Service Deployment Pipeline (`3-service-deployment-pipeline.json`)
Manages service deployments across the Prime Spark infrastructure.

**Endpoints:**
- `POST /webhook/deploy-service` - Initiate deployment
- `POST /webhook/deployment-callback` - Receive deployment status updates

**Features:**
- Request validation (service name, target node, version)
- Deployment tracking in database
- MQTT-based deployment triggering
- Success/failure notifications
- Event logging

**Supported Nodes:** primecore1, primecore2, primecore4, pi5, nas

### 4. Agent Registration & Discovery (`4-agent-registration-discovery.json`)
Service registry for AI agents with heartbeat monitoring.

**Endpoints:**
- `POST /webhook/agent/register` - Register new agent
- `POST /webhook/agent/heartbeat` - Agent heartbeat
- `GET /webhook/agents/discover` - Discover active agents

**Trigger:** Every 1 minute (stale agent check)

**Features:**
- Agent registration with capabilities
- Heartbeat monitoring
- Automatic inactive marking after 2 minutes
- Discovery API with grouping by type, node, capability
- MQTT broadcast of registry events

**Agent Types:** claude-code, task-executor, orchestrator, monitor, deployer, data-processor, voice-assistant

### 5. Alert Escalation Chain (`5-alert-escalation-chain.json`)
Multi-channel alerting with automatic escalation.

**Endpoints:**
- `POST /webhook/alert/trigger` - Trigger new alert
- `POST /webhook/alert/acknowledge` - Acknowledge alert
- `POST /webhook/alert/resolve` - Resolve alert

**Trigger:** Every 5 minutes (escalation check)

**Severity Levels:**
- `critical` (4): MQTT, Slack, Email, SMS - 5 min escalation
- `high` (3): MQTT, Slack, Email - 15 min escalation
- `medium` (2): MQTT, Slack - 60 min escalation
- `low` (1): MQTT only - 240 min escalation
- `info` (0): MQTT only - no escalation

**Features:**
- Multi-channel notifications based on severity
- Automatic escalation for unacknowledged alerts
- Alert lifecycle management (create, acknowledge, resolve)
- Event logging

## Prerequisites

### Credentials Required
- **Supabase PostgreSQL**: Database connection for state persistence
- **MQTT (PrimeCore1)**: Message broker for inter-service communication
- **Slack OAuth2** (optional): For Slack notifications
- **SMTP** (optional): For email notifications

### Database Tables
These workflows expect the following tables in Supabase:
- `agents` - Agent registry
- `alerts` - Alert records
- `deployments` - Deployment tracking
- `context_handovers` - Agent handoff context
- `infrastructure_events` - Event logging
- `notifications` - Notification queue

## Import Instructions

1. Open n8n at http://100.119.209.90:5678
2. Go to Workflows
3. Click Import from File
4. Select the JSON file
5. Configure credentials (Supabase, MQTT, etc.)
6. Activate the workflow

## API Usage Examples

### Register an Agent
```bash
curl -X POST http://100.119.209.90:5678/webhook/agent/register \
  -H "Content-Type: application/json" \
  -d '{
    "agent_id": "claude-code-pi5",
    "agent_type": "claude-code",
    "name": "Claude Code Agent (Pi5)",
    "capabilities": ["code-generation", "code-review", "debugging"],
    "node": "pi5",
    "endpoint": "http://100.109.171.59:3000/agent"
  }'
```

### Trigger a Deployment
```bash
curl -X POST http://100.119.209.90:5678/webhook/deploy-service \
  -H "Content-Type: application/json" \
  -d '{
    "service_name": "voice-hub",
    "target_node": "pi5",
    "version": "1.2.0",
    "docker_image": "ghcr.io/primespark-ai/voice-hub:1.2.0",
    "ports": ["8080:8080"],
    "requested_by": "admin"
  }'
```

### Trigger an Alert
```bash
curl -X POST http://100.119.209.90:5678/webhook/alert/trigger \
  -H "Content-Type: application/json" \
  -d '{
    "title": "High CPU Usage",
    "description": "CPU usage exceeded 90% on PrimeCore1",
    "severity": "high",
    "category": "performance",
    "source": "prometheus",
    "node": "primecore1"
  }'
```

### Discover Active Agents
```bash
curl http://100.119.209.90:5678/webhook/agents/discover
```

---

## Hybrid Memory Workflows

The following workflows integrate with the Spiral Memory MCP system for hybrid memory management.

### 6. Hybrid Memory - Store (`6-hybrid-memory-store.json`)
Stores memories in the hybrid memory system via n8n webhook.

**Endpoints:**
- `POST /webhook/memory/store` - Store a memory

**Features:**
- Forwards to MCP store endpoint
- Logs storage events to infrastructure_events
- MQTT notification on successful storage
- Error handling with detailed logging

**Request Body:**
```json
{
  "content": "The memory content to store",
  "tags": ["optional", "tags"],
  "importance": 0.7,
  "agent": "agent-identifier",
  "session": "session-id",
  "memoryType": "episodic|semantic|procedural",
  "metadata": {}
}
```

### 7. Hybrid Memory - Search (`7-hybrid-memory-search.json`)
Searches memories across hybrid backends via n8n webhook.

**Endpoints:**
- `POST /webhook/memory/search` - Search memories

**Features:**
- Multi-backend search (Qdrant, Supabase, Redis, AgensGraph)
- Semantic similarity threshold
- Memory type and tag filtering
- Search event logging

**Request Body:**
```json
{
  "query": "What did we discuss about deployment?",
  "memoryTypes": ["episodic", "semantic"],
  "backends": ["qdrant", "supabase"],
  "agent": "optional-agent-filter",
  "session": "optional-session-filter",
  "tags": ["optional-tag-filter"],
  "minImportance": 0.5,
  "semanticThreshold": 0.5,
  "limit": 10,
  "includeDecayed": false
}
```

### 8. Hybrid Memory - Health Monitor (`8-hybrid-memory-health-monitor.json`)
Monitors health of all hybrid memory backends.

**Trigger:** Every 5 minutes (scheduled)

**Backends Monitored:**
- Qdrant (vector search)
- Supabase (structured storage)
- Redis (caching)
- Ollama (embeddings)
- Whisper (voice transcription)
- AgensGraph (graph database)

**Features:**
- Detailed health check analysis
- Latency monitoring per backend
- Automatic alert triggering for unhealthy backends
- MQTT health status publishing
- Critical/degraded/healthy status classification

**Alert Severity:**
- `critical`: Qdrant, Redis, or Ollama down
- `high`: Other backends down
- `medium`: High latency (>5000ms)

### 9. Voice to Memory Pipeline (`9-voice-to-memory-pipeline.json`)
Transcribes voice audio and optionally stores as memory.

**Endpoints:**
- `POST /webhook/memory/voice` - Process voice input

**Features:**
- Base64 audio or binary upload support
- Multi-language transcription via Whisper
- Optional automatic memory storage
- Voice event MQTT notifications

**Request Body (JSON):**
```json
{
  "audio": "base64-encoded-audio-data",
  "language": "en",
  "storeAsMemory": true,
  "agent": "voice-agent",
  "session": "session-id",
  "tags": ["voice", "meeting"]
}
```

**Binary Upload:**
Upload audio file as `multipart/form-data` with field name `audio`.

### 10. Hybrid Memory - Sync & Consolidation (`10-hybrid-memory-sync.json`)
Synchronizes and consolidates memories across backends.

**Endpoints:**
- `POST /webhook/memory/sync` - Manual sync trigger

**Trigger:** Every 1 hour (scheduled)

**Features:**
- Health validation before sync
- Redis cache analysis
- Memory consolidation across backends
- Dry-run mode support
- MQTT sync event notifications

**Request Body (Manual Sync):**
```json
{
  "syncType": "full|incremental",
  "backends": ["qdrant", "supabase", "redis", "agensgraph"],
  "batchSize": 100,
  "dryRun": false,
  "triggeredBy": "manual"
}
```

---

## Memory API Usage Examples

### Store a Memory
```bash
curl -X POST http://100.119.209.90:5678/webhook/memory/store \
  -H "Content-Type: application/json" \
  -d '{
    "content": "The deployment to PrimeCore4 completed successfully at 2:30 PM",
    "tags": ["deployment", "primecore4", "success"],
    "importance": 0.8,
    "agent": "deployment-monitor",
    "memoryType": "episodic"
  }'
```

### Search Memories
```bash
curl -X POST http://100.119.209.90:5678/webhook/memory/search \
  -H "Content-Type: application/json" \
  -d '{
    "query": "deployment status primecore4",
    "memoryTypes": ["episodic"],
    "semanticThreshold": 0.6,
    "limit": 5
  }'
```

### Process Voice Input
```bash
# With base64 audio
curl -X POST http://100.119.209.90:5678/webhook/memory/voice \
  -H "Content-Type: application/json" \
  -d '{
    "audio": "'$(base64 -w0 recording.wav)'",
    "language": "en",
    "storeAsMemory": true,
    "tags": ["meeting", "notes"]
  }'
```

### Trigger Manual Sync
```bash
curl -X POST http://100.119.209.90:5678/webhook/memory/sync \
  -H "Content-Type: application/json" \
  -d '{
    "syncType": "full",
    "triggeredBy": "admin"
  }'
```
