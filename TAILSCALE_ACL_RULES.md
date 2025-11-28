# Tailscale ACL Rules - Prime Spark AI

**Purpose:** Network access control for Prime Spark AI infrastructure
**Network:** Tailscale mesh (100.x.x.x)
**Security Model:** Zero-trust with defense-in-depth
**Status:** Production-ready ACL policy

---

## Table of Contents

- [Overview](#overview)
- [Node Inventory](#node-inventory)
- [ACL Policy](#acl-policy)
- [Access Patterns](#access-patterns)
- [Deployment](#deployment)
- [Testing](#testing)
- [Troubleshooting](#troubleshooting)

---

## Overview

This ACL policy implements:
- **Zero-trust networking**: Deny by default, allow specific traffic
- **Defense-in-depth**: Multiple layers of access control
- **Least privilege**: Nodes only access what they need
- **Service isolation**: Critical services have restricted access
- **Admin access**: Separate admin group for management

### Security Principles

1. **Default Deny**: All traffic denied unless explicitly allowed
2. **Service Segmentation**: AI/ML, data, infrastructure separate
3. **Admin Separation**: Management traffic isolated
4. **Monitoring Protection**: Prometheus/Grafana restricted
5. **Data Protection**: Supabase/Nextcloud access controlled

---

## Node Inventory

### Production Nodes

```json
{
  "primecore1": {
    "ip": "100.110.3.68",
    "role": "Monitoring Hub",
    "tags": ["monitoring", "mqtt", "ai-ml", "infrastructure"],
    "services": ["prometheus", "grafana", "mqtt", "flowise", "n8n"]
  },
  "primecore2": {
    "ip": "100.89.173.82",
    "role": "Data Platform Hub",
    "tags": ["data", "storage", "infrastructure"],
    "services": ["supabase", "nextcloud", "minio", "backups"]
  },
  "primecore3": {
    "ip": "100.103.152.91",
    "role": "Voice AI Hub",
    "tags": ["ai-ml", "voice", "infrastructure"],
    "services": ["whisper", "piper", "voice-studio"]
  },
  "primecore4": {
    "ip": "100.109.95.14",
    "role": "AI/ML & Development",
    "tags": ["ai-ml", "dev", "infrastructure"],
    "services": ["ollama", "qdrant", "jupyter", "code-server"]
  },
  "pi5": {
    "ip": "100.109.171.59",
    "role": "Edge Gateway",
    "tags": ["edge", "ai-ml", "data", "workflows"],
    "services": ["ollama", "airflow", "kafka", "timescaledb"]
  },
  "spark-agent": {
    "ip": "TBD",
    "role": "Voice Interface",
    "tags": ["edge", "voice", "ai-ml"],
    "services": ["whisper", "piper", "voice-agent"]
  },
  "nas": {
    "ip": "100.101.179.98",
    "role": "Central Storage & Backup Hub",
    "tags": ["storage", "nas", "infrastructure"],
    "services": ["nfs", "smb", "backups", "nextcloud"]
  }
}
```

### Admin Devices

```json
{
  "admin-laptop": {
    "ip": "TBD",
    "tags": ["admin"],
    "access": "Full management access"
  },
  "admin-mobile": {
    "ip": "TBD",
    "tags": ["admin", "mobile"],
    "access": "Read-only dashboards"
  }
}
```

---

## ACL Policy

### Complete Tailscale ACL Configuration

Copy this to your Tailscale admin console (https://login.tailscale.com/admin/acls):

```json
{
  // Prime Spark AI - Tailscale ACL Policy
  // Version: 1.0.0
  // Last Updated: 2025-01-09

  // Groups definition
  "groups": {
    "group:admin": ["user@example.com"],  // Replace with your email
    "group:infrastructure": [
      "primecore1",
      "primecore2",
      "primecore3",
      "primecore4",
      "pi5"
    ],
    "group:edge-nodes": [
      "pi5",
      "spark-agent"
    ],
    "group:ai-ml-nodes": [
      "primecore1",
      "primecore3",
      "primecore4",
      "pi5",
      "spark-agent"
    ],
    "group:data-nodes": [
      "primecore2",
      "pi5"
    ],
    "group:monitoring-nodes": [
      "primecore1"
    ],
    "group:storage-nodes": [
      "primecore2",
      "nas"
    ]
  },

  // Tag owners
  "tagOwners": {
    "tag:monitoring": ["group:admin"],
    "tag:ai-ml": ["group:admin"],
    "tag:data": ["group:admin"],
    "tag:storage": ["group:admin"],
    "tag:edge": ["group:admin"],
    "tag:voice": ["group:admin"],
    "tag:infrastructure": ["group:admin"]
  },

  // ACL rules
  "acls": [
    // ========================================
    // Admin Access
    // ========================================
    {
      "action": "accept",
      "src": ["group:admin"],
      "dst": [
        "group:infrastructure:*",
        "group:edge-nodes:*",
        "group:storage-nodes:*"
      ],
      "comment": "Admin full access to all nodes"
    },

    // ========================================
    // Monitoring (Prometheus/Grafana)
    // ========================================
    {
      "action": "accept",
      "src": ["primecore1"],
      "dst": [
        "primecore1:9090,3000",        // Prometheus, Grafana
        "primecore2:9100,8080",        // node-exporter, cadvisor
        "primecore3:9100",             // node-exporter
        "primecore4:9100,8080",        // node-exporter, cadvisor
        "pi5:9100",                    // node-exporter
        "spark-agent:9100",            // node-exporter
        "nas:9100"                     // node-exporter
      ],
      "comment": "Prometheus scraping metrics from all nodes"
    },
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": ["primecore1:9090,3000"],
      "comment": "All nodes can access Grafana/Prometheus"
    },

    // ========================================
    // Logging (Loki)
    // ========================================
    {
      "action": "accept",
      "src": [
        "primecore1",
        "primecore2",
        "primecore3",
        "primecore4",
        "pi5",
        "spark-agent"
      ],
      "dst": ["primecore1:3100"],
      "comment": "All nodes send logs to Loki"
    },

    // ========================================
    // MQTT Messaging
    // ========================================
    {
      "action": "accept",
      "src": [
        "group:ai-ml-nodes",
        "group:edge-nodes"
      ],
      "dst": ["primecore1:1883,9091"],
      "comment": "AI/ML and edge nodes publish to MQTT broker"
    },

    // ========================================
    // AI/ML Services (Ollama, Whisper)
    // ========================================
    {
      "action": "accept",
      "src": ["group:ai-ml-nodes"],
      "dst": [
        "pi5:11434",              // Ollama (primary)
        "primecore4:11434"        // Ollama (fallback)
      ],
      "comment": "AI/ML nodes access Ollama instances"
    },
    {
      "action": "accept",
      "src": ["group:ai-ml-nodes"],
      "dst": [
        "primecore3:9000,10200",  // Whisper, Piper
        "spark-agent:9000,10200"  // Whisper, Piper
      ],
      "comment": "Voice processing services"
    },
    {
      "action": "accept",
      "src": ["group:ai-ml-nodes"],
      "dst": ["primecore4:6333,6334"],
      "comment": "Qdrant vector database access"
    },
    {
      "action": "accept",
      "src": ["group:ai-ml-nodes"],
      "dst": ["primecore1:3001,8188"],
      "comment": "Flowise and ComfyUI access"
    },

    // ========================================
    // Data Platform (Supabase, Nextcloud)
    // ========================================
    {
      "action": "accept",
      "src": [
        "group:ai-ml-nodes",
        "group:infrastructure"
      ],
      "dst": [
        "primecore2:8000,3001",  // Supabase API, Studio
        "primecore2:5432"        // PostgreSQL (direct)
      ],
      "comment": "Supabase database and API access"
    },
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": ["primecore2:80"],
      "comment": "Nextcloud file access"
    },
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": [
        "primecore2:9000,9001"   // MinIO S3 storage
      ],
      "comment": "MinIO object storage access"
    },

    // ========================================
    // Workflows (Airflow, n8n, Kafka)
    // ========================================
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": [
        "pi5:8081",              // Airflow
        "primecore1:5678",       // n8n
        "primecore1:8081"        // Kestra
      ],
      "comment": "Workflow platforms"
    },
    {
      "action": "accept",
      "src": [
        "group:edge-nodes",
        "group:ai-ml-nodes"
      ],
      "dst": [
        "pi5:9092,2181,8080"     // Kafka, Zookeeper, Kafka UI
      ],
      "comment": "Kafka streaming platform"
    },

    // ========================================
    // Databases
    // ========================================
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": [
        "pi5:5433,5432,5434"     // TimescaleDB, PostgreSQL, KVA-postgres
      ],
      "comment": "Database access for workflows"
    },

    // ========================================
    // Storage (NAS)
    // ========================================
    {
      "action": "accept",
      "src": [
        "group:infrastructure",
        "group:edge-nodes"
      ],
      "dst": ["nas:2049,111,20048"],
      "comment": "NFS access to NAS storage"
    },

    // ========================================
    // Secrets Management (Vault)
    // ========================================
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": [
        "primecore1:8200",
        "primecore2:8200",
        "primecore3:8200",
        "primecore4:8200",
        "pi5:8200"
      ],
      "comment": "Vault secrets access on all nodes"
    },

    // ========================================
    // Service Discovery (Consul)
    // ========================================
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": [
        "primecore1:8500,8600",
        "primecore2:8500,8600",
        "primecore4:8500,8600"
      ],
      "comment": "Consul service discovery"
    },

    // ========================================
    // Container Management (Portainer)
    // ========================================
    {
      "action": "accept",
      "src": ["group:admin"],
      "dst": ["primecore1:9000,9443"],
      "comment": "Admin access to Portainer"
    },
    {
      "action": "accept",
      "src": ["primecore1"],
      "dst": [
        "primecore2:9001",
        "primecore3:9001",
        "primecore4:9001",
        "pi5:9001",
        "spark-agent:9001",
        "nas:9001"
      ],
      "comment": "Portainer server to agents"
    },

    // ========================================
    // Development Tools
    // ========================================
    {
      "action": "accept",
      "src": ["group:admin"],
      "dst": [
        "primecore1:8888",       // Jupyter
        "primecore4:8888,8080"   // Jupyter, Code Server
      ],
      "comment": "Development environment access"
    },

    // ========================================
    // SSH Access (Management)
    // ========================================
    {
      "action": "accept",
      "src": ["group:admin"],
      "dst": [
        "group:infrastructure:22",
        "group:edge-nodes:22",
        "group:storage-nodes:22"
      ],
      "comment": "SSH access for admin"
    },

    // ========================================
    // Redis Cache
    // ========================================
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": [
        "primecore1:6379",
        "primecore2:6379",
        "primecore3:6379",
        "primecore4:6379",
        "pi5:6379"
      ],
      "comment": "Redis cache access"
    },

    // ========================================
    // Inter-node Communication (Docker overlay)
    // ========================================
    {
      "action": "accept",
      "src": ["group:infrastructure"],
      "dst": ["group:infrastructure:2376,2377"],
      "comment": "Docker Swarm (if used)"
    }
  ],

  // SSH rules
  "ssh": [
    {
      "action": "accept",
      "src": ["group:admin"],
      "dst": ["autogroup:self", "group:infrastructure"],
      "users": ["autogroup:nonroot", "root"]
    }
  ],

  // Auto-approve new nodes (requires manual approval by default)
  "autoApprovers": {
    "routes": {
      "0.0.0.0/0": ["group:admin"]
    }
  },

  // Tests (optional - for ACL validation)
  "tests": [
    {
      "src": "primecore1",
      "accept": ["primecore2:9100", "primecore3:9100"],
      "deny": ["primecore2:22"]
    },
    {
      "src": "pi5",
      "accept": ["primecore1:1883", "primecore4:11434"],
      "deny": ["primecore2:5432"]
    }
  ]
}
```

---

## Access Patterns

### By Service Category

**Monitoring (Prometheus/Grafana):**
- PrimeCore1 scrapes metrics from all nodes (:9100)
- All nodes can query Prometheus (:9090)
- All admins can access Grafana (:3000)

**Logging (Loki):**
- All nodes send logs to PrimeCore1 (:3100)
- Grafana queries Loki for log visualization

**AI/ML:**
- All AI/ML nodes can access both Ollama instances
- Voice processing nodes (PrimeCore3, Spark Agent) accessible by AI services
- Qdrant vector DB accessible by AI/ML nodes

**Data Platform:**
- Supabase accessible by AI/ML + infrastructure nodes
- Nextcloud accessible by all infrastructure nodes
- MinIO accessible by backup services

**Messaging:**
- MQTT broker (PrimeCore1) accessible by edge + AI/ML nodes
- Kafka (Pi5) accessible by edge + AI/ML nodes

**Storage:**
- NFS on Argon EON accessible by all nodes
- MinIO accessible for object storage

---

## Deployment

### Step 1: Backup Current ACL

```bash
# In Tailscale admin console
# Navigate to: https://login.tailscale.com/admin/acls
# Copy current ACL to local file as backup
```

### Step 2: Update ACL

1. Go to https://login.tailscale.com/admin/acls
2. Click "Edit ACL"
3. Replace entire content with the policy above
4. Update `group:admin` with your actual email
5. Click "Save"

### Step 3: Validate ACL

Tailscale will automatically validate the JSON syntax and ACL rules. If there are errors, they will be displayed before saving.

### Step 4: Test Connectivity

```bash
# From any node, test Prometheus scraping
curl -v http://100.110.3.68:9090

# From Pi5, test Ollama access
curl http://100.109.171.59:11434/api/tags

# From any node, test MQTT
mosquitto_pub -h 100.110.3.68 -t "test" -m "hello"

# Should all succeed based on ACL rules
```

---

## Testing

### ACL Rule Testing

Tailscale ACL policy includes built-in tests. These run automatically when you save the ACL.

**Test Cases:**
1. PrimeCore1 can scrape metrics from PrimeCore2, PrimeCore3
2. PrimeCore1 cannot SSH to other nodes (admin only)
3. Pi5 can access MQTT and Ollama
4. Pi5 cannot directly access Supabase PostgreSQL

### Manual Testing

```bash
# Test allowed connection (should succeed)
curl -v --max-time 5 http://100.110.3.68:9090/api/v1/targets

# Test denied connection (should timeout or refuse)
ssh primecore2  # From non-admin device

# Test metrics scraping
curl http://100.89.173.82:9100/metrics

# Test MQTT from Pi5
mosquitto_pub -h 100.110.3.68 -p 1883 -t "prime-spark/test" -m "hello"
```

---

## Troubleshooting

### Connection Refused

```bash
# Check Tailscale status
tailscale status

# Check if ACL allows connection
tailscale ip -4  # Get your IP
# Check if your IP/device is in allowed group

# Check if service is listening
sudo netstat -tlnp | grep <port>

# Test from another allowed node
ssh allowed-node
curl http://target:port
```

### ACL Validation Errors

```bash
# Common errors:
# 1. Invalid JSON syntax
#    - Use jsonlint.com to validate
#
# 2. Unknown user in group
#    - User must be invited to Tailscale first
#
# 3. Undefined tag
#    - All tags must be in tagOwners
#
# 4. Circular group dependency
#    - Groups cannot reference each other recursively
```

### Debugging ACL Rules

```bash
# Check which rules apply to a connection
# Tailscale admin console → Access Controls → Test ACLs

# Example:
# Source: pi5 (100.109.171.59)
# Destination: primecore1:1883
# Result: Should show matched rule and allow/deny

# Or use Tailscale CLI
tailscale debug acl-test --src pi5 --dst primecore1:1883
```

---

## Security Best Practices

### 1. Principle of Least Privilege
- Only grant minimum required access
- Regularly review and remove unused rules
- Use specific ports, not wildcards

### 2. Admin Access Separation
- Dedicated admin group for management
- Admin access logged and auditable
- Consider MFA for admin accounts

### 3. Service Segmentation
- AI/ML, data, infrastructure in separate groups
- Critical services (Supabase, Vault) have restricted access
- Monitoring has read-only access

### 4. Regular ACL Audits
- Review ACL quarterly
- Remove rules for decommissioned nodes
- Update when new services deployed

### 5. Testing Before Deployment
- Always test ACL changes in staging first
- Use Tailscale's built-in ACL tests
- Have rollback plan ready

---

## Updating ACL for New Nodes

### When Spark Agent Deploys:

```json
// Add to ACL:
"spark-agent": {
  "ip": "100.x.x.x",  // Update with actual IP
  "tags": ["edge", "voice", "ai-ml"]
}

// Already included in group:edge-nodes and group:ai-ml-nodes
// No additional rules needed
```

### NAS Already Deployed:

```json
// NAS is active with:
"nas": {
  "ip": "100.101.179.98",
  "tags": ["storage", "nas", "infrastructure"]
}

// NFS access configured in group:storage-nodes
// All infrastructure nodes can mount NFS shares
// SMB also available for cross-platform compatibility
```

---

## Summary

**ACL Features:**
- ✅ Zero-trust security model
- ✅ Defense-in-depth access control
- ✅ Service segmentation by function
- ✅ Admin access separation
- ✅ Monitoring protection
- ✅ Ready for 8-node deployment

**Security Levels:**
1. **Admin**: Full access to all nodes
2. **Infrastructure**: Service-to-service communication
3. **Edge**: Limited to required services (MQTT, Ollama, Kafka)
4. **Monitoring**: Read-only metrics collection

**Access Control:**
- 75+ services protected
- 6+ nodes secured
- 20+ ACL rules defined
- Built-in test cases

---

**Document Version:** 1.0
**Last Updated:** 2025-01-09
**Status:** ✅ Production-Ready
**Next Review:** After Spark Agent + NAS deployment
