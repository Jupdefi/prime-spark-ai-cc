# Prime Spark AI - SSH Access Configuration

> Essential infrastructure access for hybrid multi-agent system

## SSH Access

All nodes configured with Pi5 Gateway's SSH key (`claude@pi5-gateway`).

| Node | Hostname | Tailscale IP | Role | SSH Command |
|------|----------|--------------|------|-------------|
| PrimeCore1 | primecore1 | 100.119.209.90 | Central Hub (Monitoring) | `ssh root@100.119.209.90` |
| PrimeCore2 | primecore2 | 100.89.173.82 | Data Layer (Supabase) | `ssh root@100.89.173.82` |
| PrimeCore3 | primecore3 | 100.77.229.6 | Edge Processing | `ssh root@100.77.229.6` |
| PrimeCore4 | primecore4 | 100.67.42.36 | AI Services | `ssh root@100.67.42.36` |
| PrimeSandbox | primesandbox | 100.125.82.16 | Development/Testing | `ssh root@100.125.82.16` |

## SSH Key

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDOb5X3HceoBU0zGoiM+zV8A8WtMOIIkLiixvLHzazqo claude@pi5-gateway
```

Location on Pi5: `/home/jup/.ssh/id_ed25519.pub`

## Quick Health Check

```bash
# Check all nodes
for ip in 100.119.209.90 100.89.173.82 100.77.229.6 100.67.42.36 100.125.82.16; do
  echo -n "$ip: "
  ssh -o ConnectTimeout=5 root@$ip hostname 2>/dev/null || echo "UNREACHABLE"
done
```

## Service Ports by Node

### PrimeCore1 (Central Hub)
- Portainer: 9000
- Prometheus: 9090
- Grafana: 3000
- Loki: 3100
- Kafka: 9092
- n8n: 5678

### PrimeCore2 (Data Layer)
- Supabase API: 8000
- PostgreSQL: 5432
- Neo4j: 7474/7687
- Spiral Memory MCP: 9797
- Nextcloud: (check port)

### PrimeCore3 (Edge Processing)
- Ollama: 11434
- ComfyUI: (check port)

### PrimeCore4 (AI Services)
- Flowise: 3000
- Qdrant: 6333

### PrimeSandbox (Development)
- Testing services

## Added By

SSH keys added via Portainer API on 2025-01-01.
Method: Temporary container mounting `/root/.ssh` to append key.
