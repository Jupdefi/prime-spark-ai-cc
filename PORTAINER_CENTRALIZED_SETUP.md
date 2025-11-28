# 🐳 Portainer Centralized Management Setup
**Deployed:** November 9, 2025
**Main Instance:** PrimeCore1 (primecore1.online)

---

## ✅ Deployment Status: COMPLETE

All Portainer Agents have been successfully deployed and upgraded to version **2.33.1-alpine** across your infrastructure!

---

## 🎯 Architecture Overview

**Centralized Management Model:**
- **Main Portainer Instance:** PrimeCore1 (Orchestration Hub)
- **Agent-Based Endpoints:** Pi 5, PrimeCore2, PrimeCore3, PrimeCore4
- **Single Access Point:** http://primecore1.online:9001 or http://141.136.35.51:9001

---

## 📊 Deployed Infrastructure

| Machine | Role | Agent Version | Port | Access URL |
|---------|------|---------------|------|------------|
| **PrimeCore1** | 🎛️ Main Portainer | 2.33.1 | 9001 | http://141.136.35.51:9001 |
| **Pi 5** | 🤖 Agent | 2.33.1-alpine | 9001 | Internal: localhost:9001 |
| **PrimeCore2** | 🤖 Agent | 2.33.1-alpine | 9003 | Internal: 147.93.84.82:9003 |
| **PrimeCore3** | 🤖 Agent | 2.33.1-alpine | 9004 | Internal: 168.231.79.57:9004 |
| **PrimeCore4** | 🤖 Agent | 2.33.1-alpine | 9002 | Internal: 69.62.123.97:9002 |

---

## 🔧 How to Configure Endpoints

### Step 1: Access PrimeCore1 Portainer

Open your browser and navigate to:
```
http://primecore1.online:9001
```
or
```
http://141.136.35.51:9001
```

Log in with your Portainer credentials.

### Step 2: Add Environment Endpoints

For each agent, follow these steps:

#### 🍀 Add Pi 5 Endpoint

1. Go to **Environments** → **Add environment**
2. Select **Docker Standalone** → **Agent**
3. Fill in the details:
   - **Name:** `Pi 5 - Edge Computing`
   - **Environment URL:** `192.168.1.92:9001` (or use VPN IP: `100.98.113.7:9001`)
   - **Public IP:** `192.168.1.92`
4. Click **Add environment**

#### 🌐 Add PrimeCore2 Endpoint

1. Go to **Environments** → **Add environment**
2. Select **Docker Standalone** → **Agent**
3. Fill in the details:
   - **Name:** `PrimeCore2 - Memory & Data`
   - **Environment URL:** `147.93.84.82:9003`
   - **Public IP:** `147.93.84.82`
4. Click **Add environment**

#### 🔊 Add PrimeCore3 Endpoint

1. Go to **Environments** → **Add environment**
2. Select **Docker Standalone** → **Agent**
3. Fill in the details:
   - **Name:** `PrimeCore3 - Voice Systems`
   - **Environment URL:** `168.231.79.57:9004`
   - **Public IP:** `168.231.79.57`
4. Click **Add environment**

#### 🖼️ Add PrimeCore4 Endpoint

1. Go to **Environments** → **Add environment**
2. Select **Docker Standalone** → **Agent**
3. Fill in the details:
   - **Name:** `PrimeCore4 - Image & Code`
   - **Environment URL:** `69.62.123.97:9002`
   - **Public IP:** `69.62.123.97`
4. Click **Add environment**

### Step 3: Verify Connections

After adding all endpoints:

1. Go to **Home** in Portainer
2. You should see 5 environments:
   - **local** (PrimeCore1 itself)
   - **Pi 5 - Edge Computing**
   - **PrimeCore2 - Memory & Data**
   - **PrimeCore3 - Voice Systems**
   - **PrimeCore4 - Image & Code**
3. Each should show a green status indicator
4. Click on each environment to view its containers

---

## 🚀 Quick Access Guide

### Access Main Portainer Dashboard
```bash
# Via domain
http://primecore1.online:9001

# Via IP
http://141.136.35.51:9001

# HTTPS (if configured)
https://primecore1.online:9444
```

### Direct Agent Access (for troubleshooting)
```bash
# Pi 5 Agent
curl http://192.168.1.92:9001

# PrimeCore2 Agent
curl http://147.93.84.82:9003

# PrimeCore3 Agent
curl http://168.231.79.57:9004

# PrimeCore4 Agent
curl http://69.62.123.97:9002
```

---

## 🔍 Container Summary

Based on pre-deployment checks:

| Machine | Containers | Notes |
|---------|-----------|-------|
| PrimeCore1 | ~30+ | Open-WebUI, MQTT, Node Exporter, etc. |
| PrimeCore2 | ~30 | Memory & Data services |
| PrimeCore3 | ~13 | Voice processing systems |
| PrimeCore4 | Various | Image & code development |
| Pi 5 | Various | Edge AI, Hailo, local services |

**Total Containers Under Management:** 100+ containers across 5 machines

---

## 🛠️ Maintenance & Operations

### Restart an Agent
```bash
# On Pi 5
docker restart portainer-agent

# On PrimeCore2
ssh primecore2 "docker restart portainer-agent"

# On PrimeCore3
ssh primecore3 "docker restart portainer-agent"

# On PrimeCore4
ssh primecore4 "docker restart portainer-agent"
```

### Check Agent Status
```bash
# Pi 5
docker ps | grep portainer-agent

# PrimeCore2
ssh primecore2 "docker ps | grep portainer-agent"

# PrimeCore3
ssh primecore3 "docker ps | grep portainer-agent"

# PrimeCore4
ssh primecore4 "docker ps | grep portainer-agent"
```

### View Agent Logs
```bash
# Pi 5
docker logs portainer-agent -f

# PrimeCore2
ssh primecore2 "docker logs portainer-agent -f"
```

### Update Agents (in the future)
```bash
# Pull new version and restart
docker pull portainer/agent:latest
docker stop portainer-agent
docker rm portainer-agent
docker run -d \
  --name portainer-agent \
  --restart=always \
  -p 9001:9001 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v /var/lib/docker/volumes:/var/lib/docker/volumes \
  portainer/agent:latest
```

---

## 📡 Network Configuration

### Agent Communication Ports

All agents communicate on port **9001** (internal container port), mapped to different host ports:

- **Pi 5:** Host port 9001 → Container port 9001
- **PrimeCore2:** Host port 9003 → Container port 9001
- **PrimeCore3:** Host port 9004 → Container port 9001
- **PrimeCore4:** Host port 9002 → Container port 9001

### Firewall Requirements

Ensure these ports are accessible from PrimeCore1:
- Pi 5: Port 9001
- PrimeCore2: Port 9003
- PrimeCore3: Port 9004
- PrimeCore4: Port 9002

If using VPN/NetBird, ensure connectivity across the mesh network.

---

## 🔐 Security Considerations

### Current Setup
- ✅ Docker socket mounted (required for agent operation)
- ✅ Volume access enabled for backup/restore
- ✅ Auto-restart enabled for high availability
- ⚠️ HTTP only (no SSL/TLS on agents)

### Recommended Security Enhancements

1. **Enable SSL/TLS on main Portainer:**
   ```bash
   # Use port 9444 with SSL cert
   # Configure reverse proxy (Nginx/Traefik)
   ```

2. **Use Edge Agent for internet-exposed endpoints:**
   - Better security for cloud servers
   - No need to open inbound ports
   - Tunnel-based communication

3. **Implement RBAC (Role-Based Access Control):**
   - Create teams for different access levels
   - Restrict environment access per team
   - Use Portainer Business Edition for advanced RBAC

4. **Enable audit logging:**
   - Track all container operations
   - Monitor access patterns
   - Set up alerts for suspicious activity

---

## 🎯 What You Can Do Now

From the centralized Portainer dashboard on PrimeCore1, you can:

✅ **View all containers** across all 5 machines in one place
✅ **Start/stop/restart** containers remotely
✅ **Access container logs** from any machine
✅ **Execute commands** inside containers
✅ **Inspect container details** (networks, volumes, env vars)
✅ **Deploy new stacks** via Docker Compose
✅ **Manage images** (pull, build, push)
✅ **Monitor resource usage** (CPU, memory, network)
✅ **Create/restore backups** across all endpoints
✅ **Manage networks and volumes**

---

## 🧹 Optional Cleanup

### Remove Old Portainer from Pi 5

Once you've confirmed the centralized setup works, you can remove the old Portainer CE instance from Pi 5:

```bash
# Stop and remove the old Portainer CE
docker stop portainer-portainer-1
docker rm portainer-portainer-1

# Optionally remove the old stopped instance
docker rm portainer_old

# Keep the volume if you want to preserve data
# Or remove it to free up space:
# docker volume rm portainer_data
```

**Note:** Keep the Portainer Agent running on Pi 5!

---

## 📞 Troubleshooting

### Agent Won't Connect

1. **Check agent is running:**
   ```bash
   docker ps | grep portainer-agent
   ```

2. **Check port accessibility:**
   ```bash
   # From PrimeCore1
   telnet <agent-ip> <agent-port>
   # Example: telnet 192.168.1.92 9001
   ```

3. **Check agent logs:**
   ```bash
   docker logs portainer-agent
   ```

4. **Restart the agent:**
   ```bash
   docker restart portainer-agent
   ```

### Firewall Issues

If endpoints show as "offline":
```bash
# Check if port is accessible from PrimeCore1
ssh primecore1 "curl -v telnet://192.168.1.92:9001"
```

### Version Mismatch

All agents are now on version **2.33.1-alpine**, matching the main Portainer instance.

---

## 📋 Summary

**What Was Done:**
1. ✅ Upgraded PrimeCore1 Portainer from 2.27.9 → 2.33.1
2. ✅ Deployed Portainer Agent on Pi 5 (port 9001)
3. ✅ Upgraded Portainer Agent on PrimeCore2 (port 9003)
4. ✅ Upgraded Portainer Agent on PrimeCore3 (port 9004)
5. ✅ Upgraded Portainer Agent on PrimeCore4 (port 9002)

**Next Steps:**
1. 🔄 Configure endpoints in PrimeCore1 Portainer UI (manual step)
2. ✅ Verify all endpoints are online
3. 🧹 Optional: Remove old Portainer CE from Pi 5
4. 🔐 Optional: Implement SSL/TLS and enhanced security

**Your centralized container management system is now READY! 🎉**

Access everything from: **http://primecore1.online:9001**
