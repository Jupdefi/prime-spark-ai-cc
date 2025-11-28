# Prime Spark AI - New Node Deployment Guide

**Week of:** 2025-01-09
**New Nodes:** Spark Agent + Argon EON NAS
**Target State:** 8 nodes, 85+ containers

---

## Overview

This guide covers the deployment of two new nodes to the Prime Spark AI infrastructure:

1. **Spark Agent** - Pironman5 Max Pi5 16GB with Hailo-8 for voice processing
2. **Argon EON NAS** - 8TB storage for unified model repository and backups

After deployment, the infrastructure will expand from **75 containers across 6 nodes** to **85+ containers across 8 nodes**.

---

## Pre-Deployment Checklist

### Hardware Requirements

**Spark Agent:**
- [ ] Pironman5 Max Pi5 16GB RAM
- [ ] 2TB NVMe SSD installed
- [ ] Hailo-8 AI accelerator connected
- [ ] ReSpeaker USB 4 Mic Array connected
- [ ] Network cable or WiFi configured
- [ ] Power supply connected

**Argon EON NAS:**
- [ ] Raspberry Pi 4 4GB RAM
- [ ] 4x 2TB HDDs installed in Argon EON case
- [ ] Network cable connected
- [ ] Power supply connected

### Software Requirements

**Both Nodes:**
- [ ] Fresh Raspberry Pi OS installation
- [ ] SSH enabled
- [ ] Static IP or DHCP reservation configured
- [ ] Internet connectivity verified

---

## Part 1: Spark Agent Deployment

### Step 1: Base System Setup

```bash
# SSH into the Spark Agent
ssh pi@<spark-agent-ip>

# Update system
sudo apt update && sudo apt upgrade -y

# Install required packages
sudo apt install -y \
  git \
  curl \
  build-essential \
  python3-pip \
  python3-venv \
  alsa-utils \
  pulseaudio

# Verify audio devices
arecord -l  # Should show ReSpeaker 4-Mic Array
aplay -l
```

### Step 2: Install Tailscale

```bash
# Install Tailscale
curl -fsSL https://tailscale.com/install.sh | sh

# Join the mesh network
sudo tailscale up

# Verify connection
tailscale status
tailscale ip -4  # Note this IP for configuration

# Test connectivity to existing nodes
ping 100.110.3.68  # PrimeCore1
ping 100.109.171.59  # Pi5
```

### Step 3: Install Hailo Runtime

```bash
# Add Hailo repository
wget -qO - https://hailo.ai/hailo-apt-key.gpg | sudo apt-key add -
echo "deb https://hailo.ai/ubuntu-repos $(lsb_release -cs) main" | \
  sudo tee /etc/apt/sources.list.d/hailo.list

# Install Hailo runtime
sudo apt update
sudo apt install -y hailo-all

# Verify Hailo device
hailortcli fw-control identify
# Expected: Hailo-8 device detected

# Test inference
cd /opt/hailo/detection_example
python3 detection.py --input /dev/video0
```

### Step 4: Configure ReSpeaker 4-Mic Array

```bash
# Install ReSpeaker drivers (if not auto-detected)
git clone https://github.com/respeaker/seeed-voicecard
cd seeed-voicecard
sudo ./install.sh

# Reboot
sudo reboot

# After reboot, verify device
arecord -l | grep -i respeaker

# Test recording
arecord -D plughw:CARD=ArrayUAC10,DEV=0 -f S16_LE -r 16000 -c 4 -d 5 test.wav
aplay test.wav

# Test playback
speaker-test -D plughw:CARD=ArrayUAC10,DEV=0 -c 2
```

### Step 5: Install Docker

```bash
# Install Docker
curl -fsSL https://get.docker.com | sh

# Add user to docker group
sudo usermod -aG docker $USER
newgrp docker

# Verify installation
docker --version
docker-compose --version
```

### Step 6: Deploy Spark Agent Services

```bash
# Create project directory
mkdir -p ~/spark-agent
cd ~/spark-agent

# Copy docker-compose file
scp pi5:/home/pironman5/prime-spark-ai/docker-compose.spark-agent.yml .

# Create .env file with Tailscale IPs
cat > .env <<EOF
PI5_TAILSCALE=100.109.171.59
PRIMECORE1_TAILSCALE=100.110.3.68
MQTT_USERNAME=primeai
MQTT_PASSWORD=<from-vault>
SPARK_AGENT_TAILSCALE=$(tailscale ip -4)
EOF

# Create voice agent code directory
mkdir -p voice-agent
cd voice-agent

# Create Dockerfile for voice agent
cat > Dockerfile <<'DOCKERFILE'
FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    portaudio19-dev \
    alsa-utils \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Expose API port
EXPOSE 8000

# Run the application
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
DOCKERFILE

# Create requirements.txt
cat > requirements.txt <<EOF
fastapi==0.104.1
uvicorn==0.24.0
pydantic==2.5.0
paho-mqtt==1.6.1
openai==1.3.0
pyaudio==0.2.14
numpy==1.26.2
scipy==1.11.4
webrtcvad==2.0.10
EOF

# Create voice agent application
cat > main.py <<'PYTHON'
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import os
import asyncio
import paho.mqtt.client as mqtt
import httpx

app = FastAPI(title="Spark Voice Agent")

# Configuration from environment
OLLAMA_HOST = os.getenv("OLLAMA_HOST", "http://100.109.171.59:11434")
MQTT_BROKER = os.getenv("MQTT_BROKER", "mqtt://100.110.3.68:1883")
WHISPER_URL = os.getenv("WHISPER_URL", "http://whisper-stt:9000")
PIPER_URL = os.getenv("PIPER_URL", "http://piper-tts:10200")

class VoiceRequest(BaseModel):
    audio_data: bytes
    format: str = "wav"

class TextRequest(BaseModel):
    text: str

@app.get("/health")
async def health():
    return {
        "status": "healthy",
        "services": {
            "ollama": OLLAMA_HOST,
            "mqtt": MQTT_BROKER,
            "whisper": WHISPER_URL,
            "piper": PIPER_URL
        }
    }

@app.post("/voice/stt")
async def speech_to_text(request: VoiceRequest):
    """Convert speech to text using Whisper"""
    async with httpx.AsyncClient() as client:
        response = await client.post(
            f"{WHISPER_URL}/asr",
            files={"audio_file": request.audio_data}
        )
        return response.json()

@app.post("/voice/tts")
async def text_to_speech(request: TextRequest):
    """Convert text to speech using Piper"""
    async with httpx.AsyncClient() as client:
        response = await client.post(
            f"{PIPER_URL}/api/tts",
            json={"text": request.text}
        )
        return response.content

@app.post("/voice/process")
async def process_voice(request: VoiceRequest):
    """Full voice pipeline: STT -> LLM -> TTS"""
    # 1. Speech to Text
    stt_response = await speech_to_text(request)
    transcript = stt_response.get("text", "")

    # 2. LLM Processing
    async with httpx.AsyncClient() as client:
        llm_response = await client.post(
            f"{OLLAMA_HOST}/api/generate",
            json={
                "model": "llama3.2:latest",
                "prompt": transcript,
                "stream": False
            }
        )
        llm_text = llm_response.json().get("response", "")

    # 3. Text to Speech
    audio_response = await text_to_speech(TextRequest(text=llm_text))

    return {
        "transcript": transcript,
        "llm_response": llm_text,
        "audio": audio_response
    }
PYTHON

cd ..  # Back to ~/spark-agent

# Start services
docker-compose -f docker-compose.spark-agent.yml up -d

# Verify services
docker-compose -f docker-compose.spark-agent.yml ps

# Check logs
docker-compose -f docker-compose.spark-agent.yml logs -f voice-agent
```

### Step 7: Verify Spark Agent

```bash
# Test health endpoint
curl http://localhost:8000/health

# Test MQTT connectivity
mosquitto_pub -h 100.110.3.68 -t "spark/test" -m "Hello from Spark Agent"

# Test Ollama via mesh
curl http://100.109.171.59:11434/api/tags

# Verify in Prometheus (from any browser)
# Open http://100.110.3.68:9090
# Query: up{job="spark-agent"}
```

### Step 8: Update Prime Spark AI Configuration

```bash
# SSH to Pi5
ssh pi@100.109.171.59

cd /home/pironman5/prime-spark-ai

# Update .env with Spark Agent Tailscale IP
echo "SPARK_AGENT_TAILSCALE=<spark-agent-tailscale-ip>" >> .env
echo "ENABLE_VOICE_PROCESSING=true" >> .env

# Restart services to pick up new configuration
docker-compose restart
```

---

## Part 2: Argon EON NAS Deployment

### Step 1: Base System Setup

```bash
# SSH into the NAS
ssh pi@<nas-ip>

# Update system
sudo apt update && sudo apt upgrade -y

# Install required packages
sudo apt install -y \
  nfs-kernel-server \
  samba \
  rsync \
  mdadm \
  smartmontools
```

### Step 2: Configure RAID (Optional)

```bash
# Check available disks
lsblk

# Create RAID 5 array (example with 4 disks)
sudo mdadm --create --verbose /dev/md0 \
  --level=5 \
  --raid-devices=4 \
  /dev/sda /dev/sdb /dev/sdc /dev/sdd

# Create filesystem
sudo mkfs.ext4 /dev/md0

# Create mount point
sudo mkdir -p /mnt/argon

# Add to fstab
echo "/dev/md0 /mnt/argon ext4 defaults 0 0" | sudo tee -a /etc/fstab

# Mount
sudo mount -a

# Verify
df -h /mnt/argon
```

### Step 3: Install Tailscale

```bash
# Install Tailscale
curl -fsSL https://tailscale.com/install.sh | sh

# Join the mesh
sudo tailscale up

# Verify
tailscale status
tailscale ip -4  # Note this IP
```

### Step 4: Configure NFS Server

```bash
# Create export directories
sudo mkdir -p /mnt/argon/models
sudo mkdir -p /mnt/argon/backups
sudo mkdir -p /mnt/argon/media
sudo mkdir -p /mnt/argon/docker-volumes

# Set permissions
sudo chown -R nobody:nogroup /mnt/argon/models
sudo chown -R nobody:nogroup /mnt/argon/backups
sudo chmod -R 777 /mnt/argon/models
sudo chmod -R 777 /mnt/argon/backups

# Configure exports
sudo cat > /etc/exports <<EOF
/mnt/argon/models 100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/argon/backups 100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/argon/media 100.0.0.0/8(ro,sync,no_subtree_check)
/mnt/argon/docker-volumes 100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
EOF

# Reload exports
sudo exportfs -ra

# Start NFS server
sudo systemctl enable nfs-kernel-server
sudo systemctl start nfs-kernel-server

# Verify
sudo exportfs -v
```

### Step 5: Configure Samba (Optional)

```bash
# Install Samba
sudo apt install -y samba samba-common-bin

# Configure shares
sudo cat > /etc/samba/smb.conf <<EOF
[global]
   workgroup = PRIMESPARK
   server string = Argon EON NAS
   security = user
   map to guest = Bad User

[models]
   path = /mnt/argon/models
   browseable = yes
   read only = no
   guest ok = yes
   create mask = 0777
   directory mask = 0777

[backups]
   path = /mnt/argon/backups
   browseable = yes
   read only = no
   guest ok = yes
   create mask = 0777
   directory mask = 0777
EOF

# Restart Samba
sudo systemctl restart smbd
sudo systemctl enable smbd
```

### Step 6: Mount NAS on All Nodes

Run this on **each node** (PrimeCore1-4, Pi5, Spark Agent):

```bash
# Get NAS Tailscale IP
NAS_IP=$(ssh argon-nas "tailscale ip -4")

# Create mount points
sudo mkdir -p /mnt/models
sudo mkdir -p /mnt/backups

# Add to fstab
echo "$NAS_IP:/mnt/argon/models /mnt/models nfs defaults,_netdev 0 0" | sudo tee -a /etc/fstab
echo "$NAS_IP:/mnt/argon/backups /mnt/backups nfs defaults,_netdev 0 0" | sudo tee -a /etc/fstab

# Mount
sudo mount -a

# Verify
df -h | grep mnt
ls -la /mnt/models
ls -la /mnt/backups
```

### Step 7: Configure Automated Backups

Create backup script on NAS:

```bash
# Create backup script
sudo cat > /usr/local/bin/backup-all-nodes.sh <<'BASH'
#!/bin/bash

BACKUP_ROOT="/mnt/argon/backups"
DATE=$(date +%Y%m%d-%H%M%S)

# Backup each node's Docker volumes
for node in primecore1 primecore2 primecore3 primecore4 pi5 spark-agent; do
    echo "Backing up $node..."
    BACKUP_DIR="$BACKUP_ROOT/$node/$DATE"
    mkdir -p "$BACKUP_DIR"

    ssh $node "docker run --rm -v /var/lib/docker/volumes:/volumes -v $BACKUP_DIR:/backup alpine tar czf /backup/volumes.tar.gz /volumes"

    # Keep only last 7 days
    find "$BACKUP_ROOT/$node" -type d -mtime +7 -exec rm -rf {} +
done

echo "Backup completed: $DATE"
BASH

sudo chmod +x /usr/local/bin/backup-all-nodes.sh

# Add cron job (daily at 2 AM)
echo "0 2 * * * /usr/local/bin/backup-all-nodes.sh >> /var/log/backup.log 2>&1" | sudo crontab -
```

### Step 8: Update Environment Variables

```bash
# SSH to Pi5
ssh pi@100.109.171.59

cd /home/pironman5/prime-spark-ai

# Update .env
echo "ARGON_NAS_TAILSCALE=<nas-tailscale-ip>" >> .env
echo "ENABLE_NAS_STORAGE=true" >> .env
echo "NAS_NFS_MODELS=/mnt/models" >> .env
echo "NAS_NFS_BACKUPS=/mnt/backups" >> .env
```

---

## Part 3: Final Verification

### System-Wide Health Check

```bash
# From Pi5, run comprehensive health check
cd /home/pironman5/prime-spark-ai

# Create verification script
cat > verify-new-nodes.sh <<'BASH'
#!/bin/bash

echo "========================================="
echo "PRIME SPARK AI - NEW NODES VERIFICATION"
echo "========================================="

echo ""
echo "1. Tailscale Mesh Status"
tailscale status | grep -E "(primecore|pi5|spark|argon)"

echo ""
echo "2. Spark Agent Services"
ssh spark-agent "docker ps --format 'table {{.Names}}\t{{.Status}}'"

echo ""
echo "3. NAS NFS Exports"
ssh argon-nas "sudo exportfs -v"

echo ""
echo "4. NFS Mounts on All Nodes"
for node in primecore1 primecore2 primecore3 primecore4 pi5 spark-agent; do
    echo "  $node:"
    ssh $node "df -h | grep '/mnt/models\|/mnt/backups'" || echo "    Not mounted"
done

echo ""
echo "5. Total Container Count"
total=0
for node in primecore1 primecore2 primecore3 primecore4 pi5 spark-agent; do
    count=$(ssh $node "docker ps -q | wc -l")
    echo "  $node: $count containers"
    total=$((total + count))
done
echo "  TOTAL: $total containers"

echo ""
echo "6. Prometheus Targets"
curl -s http://100.110.3.68:9090/api/v1/targets | \
    jq -r '.data.activeTargets[] | "\(.labels.instance): \(.health)"' | \
    grep -E "(spark-agent|argon)"

echo ""
echo "7. MQTT Connectivity"
mosquitto_sub -h 100.110.3.68 -t "spark/#" -C 1 -W 5 && \
    echo "  ✓ MQTT broker accessible" || \
    echo "  ✗ MQTT broker not accessible"

echo ""
echo "8. Voice Agent API"
curl -s http://spark-agent:8000/health | jq '.'

echo ""
echo "========================================="
echo "VERIFICATION COMPLETE"
echo "========================================="
BASH

chmod +x verify-new-nodes.sh
./verify-new-nodes.sh
```

### Expected Results

After successful deployment:

- **8 nodes online**: PrimeCore1-4, Pi5, Spark Agent, Argon NAS, PrimeSandbox
- **85+ containers running**: Original 75 + 10 new on Spark Agent
- **Tailscale mesh**: All 8 nodes showing "active" status
- **NFS mounts**: All nodes can access `/mnt/models` and `/mnt/backups`
- **Voice processing**: Spark Agent responding on port 8000
- **Monitoring**: Prometheus scraping all 8 nodes

---

## Troubleshooting

### Spark Agent Issues

**Hailo not detected:**
```bash
# Check device
ls -la /dev/hailo*
# Reinstall runtime
sudo apt install --reinstall hailo-all
```

**ReSpeaker not detected:**
```bash
# Check USB devices
lsusb | grep -i seed
# Reinstall drivers
cd seeed-voicecard && sudo ./install.sh
```

**Docker containers failing:**
```bash
# Check logs
docker-compose logs whisper-stt
docker-compose logs piper-tts
# Verify devices are accessible
docker run --rm --device /dev/hailo0 alpine ls -la /dev/hailo0
```

### NAS Issues

**NFS not mounting:**
```bash
# On NAS, check exports
sudo exportfs -v
# On client, check connectivity
ping <nas-tailscale-ip>
showmount -e <nas-tailscale-ip>
# Manual mount
sudo mount -t nfs <nas-ip>:/mnt/argon/models /mnt/models
```

**RAID array degraded:**
```bash
# Check array status
cat /proc/mdstat
# Check disk health
sudo smartctl -a /dev/sda
```

---

## Rollback Procedure

If deployment fails:

```bash
# Spark Agent
ssh spark-agent "docker-compose down"
# Remove from Tailscale
tailscale down

# Argon NAS
# Unmount on all clients
for node in primecore1 primecore2 primecore3 primecore4 pi5; do
    ssh $node "sudo umount /mnt/models /mnt/backups"
done
# Remove from Tailscale
ssh argon-nas "tailscale down"
```

---

## Post-Deployment Tasks

1. Update Notion documentation with new node details
2. Create Grafana dashboards for Spark Agent metrics
3. Test voice processing end-to-end
4. Verify backups are running
5. Update README.md with new architecture
6. Tag release: v3.0.0-spark-agent-nas

---

**Document Version:** 1.0
**Last Updated:** 2025-01-09
**Author:** Prime Spark AI Team
