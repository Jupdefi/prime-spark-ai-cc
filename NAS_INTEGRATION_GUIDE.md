# NAS Integration Guide - Prime Spark AI

**Generated:** 2025-01-23
**NAS Model:** Argon EON Pi4 NAS (4x 2TB SSDs, 8TB combined)
**OS:** OpenMediaVault
**Tailscale IP:** 100.101.179.98
**Local IP:** 192.168.1.49
**Hostname:** nas

---

## Table of Contents

1. [Overview](#overview)
2. [NAS Specifications](#nas-specifications)
3. [Integration Tasks](#integration-tasks)
4. [Portainer Agent Setup](#portainer-agent-setup)
5. [Nextcloud Sync Configuration](#nextcloud-sync-configuration)
6. [Storage Shares Setup](#storage-shares-setup)
7. [Backup Strategy](#backup-strategy)
8. [Network Configuration](#network-configuration)
9. [Verification Steps](#verification-steps)

---

## Overview

The Argon EON NAS serves as the **central storage and backup hub** for the entire Prime Spark AI ecosystem. It provides:

- **Centralized Storage**: 8TB combined storage for all nodes
- **Backup Target**: Automated backups for all services and data
- **Docker Host**: Additional container capacity via Portainer agent
- **File Sync**: Nextcloud synchronization with primecore2
- **NFS/SMB Shares**: Network storage for Docker volumes and datasets

**Role in Ecosystem:**
```
┌──────────────────────────────────────────────────────┐
│              Prime Spark AI Ecosystem                 │
│                                                       │
│  PrimeCore1-4  ──┐                                   │
│  Pi5 Gateway   ──┼──► NAS (Storage & Backup)         │
│  PrimeSandbox  ──┘                                   │
│                                                       │
│  All nodes backup to and mount storage from NAS      │
└──────────────────────────────────────────────────────┘
```

---

## NAS Specifications

### Hardware
- **Model**: Argon EON Pi4 NAS
- **CPU**: Raspberry Pi 4 8GB RAM
- **Storage**: 4x 2TB 2.5" SSDs (8TB combined)
- **Network**: Gigabit Ethernet
- **Case**: Argon EON with active cooling

### Software Stack
- **OS**: OpenMediaVault (OMV)
- **Admin Access**: admin / openmediavault
- **SSH Access**: naspi@192.168.1.49 (password: password2)
- **Docker**: Installed with Portainer (standalone)
- **Services**: Nextcloud (to sync with primecore2)

### Network Configuration
- **Local IP**: 192.168.1.49
- **Tailscale IP**: 100.101.179.98
- **Hostname**: nas
- **DNS**: Resolves as nas.tailscale.domain

### Current Services
- OpenMediaVault web UI (port 80)
- Portainer (standalone - to be replaced with agent)
- Nextcloud (to sync with primecore2)
- Docker daemon

---

## Integration Tasks

### Task 1: Portainer Agent Deployment

**Objective**: Replace standalone Portainer with Portainer agent and link to primecore1

**Steps:**

1. **SSH into NAS**
   ```bash
   ssh naspi@192.168.1.49
   # Or via Tailscale:
   ssh naspi@100.101.179.98
   ```

2. **Stop and remove existing Portainer**
   ```bash
   # Find the container
   docker ps -a | grep portainer

   # Stop and remove
   docker stop portainer
   docker rm portainer

   # Remove the volume if you want a fresh start
   docker volume rm portainer_data
   ```

3. **Deploy Portainer Agent**
   ```bash
   docker run -d \
     --name portainer-agent \
     --restart=always \
     -v /var/run/docker.sock:/var/run/docker.sock \
     -v /var/lib/docker/volumes:/var/lib/docker/volumes \
     -p 9001:9001 \
     portainer/agent:latest
   ```

4. **Verify agent is running**
   ```bash
   docker ps | grep portainer-agent
   curl http://localhost:9001
   ```

5. **Add endpoint in primecore1 Portainer**

   Access Portainer on primecore1: http://100.119.209.90:9001 (or http://141.136.35.51:9001)

   - Navigate to: **Environments → Add environment**
   - Select: **Docker Standalone → Agent**
   - **Name**: `NAS - Storage Hub`
   - **Environment URL**: `100.101.179.98:9001`
   - **Public IP**: Leave blank
   - Click **Add environment**

6. **Verify connection**

   The NAS should appear in your Portainer dashboard as a new environment.

---

### Task 2: Nextcloud Sync Configuration

**Objective**: Sync Nextcloud on NAS with Nextcloud on primecore2

**Architecture:**
```
┌────────────────┐         ┌────────────────┐
│  primecore2    │         │    NAS         │
│  Nextcloud     │◄───────►│  Nextcloud     │
│  (Primary)     │  Sync   │  (Replica)     │
└────────────────┘         └────────────────┘
```

**Option A: Federation (Recommended)**

Nextcloud Federation allows sharing files between two Nextcloud instances:

1. **On primecore2 Nextcloud (Primary)**
   - Admin UI → Settings → Sharing
   - Enable **Federation sharing**
   - Note the Federation ID format: `user@100.89.173.82`

2. **On NAS Nextcloud (Replica)**
   - Admin UI → Settings → Sharing
   - Enable **Federation sharing**
   - Add primecore2 as a trusted server:
     - URL: `http://100.89.173.82` (or the actual Nextcloud port)

3. **Share folders bidirectionally**
   - On primecore2: Share a folder → Enter NAS user: `admin@100.101.179.98`
   - On NAS: Accept the share
   - Changes sync automatically

**Option B: External Storage (Alternative)**

Mount primecore2's Nextcloud storage on the NAS:

1. **On NAS Nextcloud**
   - Admin UI → Apps → Enable "External storage support"
   - Admin UI → External storages
   - Add storage:
     - **Type**: WebDAV
     - **URL**: `http://100.89.173.82/remote.php/dav/files/username/`
     - **Username**: primecore2 Nextcloud user
     - **Password**: User's password
     - **Mount point**: `/primecore2-sync`

2. **Verify**
   - Files from primecore2 should appear in `/primecore2-sync` folder

**Option C: Docker Volume Sync (Most Efficient)**

Use rsync or lsyncd to sync the underlying Nextcloud data directories:

1. **On NAS**
   ```bash
   # Install lsyncd for real-time sync
   sudo apt update && sudo apt install lsyncd

   # Create sync config
   sudo nano /etc/lsyncd/lsyncd.conf.lua
   ```

2. **Add configuration:**
   ```lua
   settings {
       logfile = "/var/log/lsyncd/lsyncd.log",
       statusFile = "/var/log/lsyncd/lsyncd.status",
       statusInterval = 20,
       nodaemon = false
   }

   sync {
       default.rsync,
       source = "/mnt/nas/nextcloud-data",
       target = "naspi@100.89.173.82:/path/to/primecore2/nextcloud-data",
       rsync = {
           archive = true,
           compress = true,
           verbose = true
       }
   }
   ```

3. **Start lsyncd**
   ```bash
   sudo systemctl enable lsyncd
   sudo systemctl start lsyncd
   sudo systemctl status lsyncd
   ```

**Recommendation**: Start with **Option A (Federation)** as it's the most Nextcloud-native approach.

---

### Task 3: Storage Shares Setup

**Objective**: Configure NFS and SMB shares for ecosystem-wide storage

#### NFS Setup (Recommended for Linux nodes)

1. **Install NFS server on NAS**
   ```bash
   ssh naspi@100.101.179.98
   sudo apt update
   sudo apt install nfs-kernel-server -y
   ```

2. **Create mount points**
   ```bash
   sudo mkdir -p /mnt/nas/{models,datasets,backups,docker-volumes,media}
   sudo chown -R naspi:naspi /mnt/nas
   ```

3. **Configure NFS exports**
   ```bash
   sudo nano /etc/exports
   ```

   Add these lines:
   ```
   # Prime Spark AI NFS Exports
   /mnt/nas/models        100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
   /mnt/nas/datasets      100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
   /mnt/nas/backups       100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
   /mnt/nas/docker-volumes 100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
   /mnt/nas/media         100.0.0.0/8(ro,sync,no_subtree_check)
   ```

   **Note**: `100.0.0.0/8` allows all Tailscale IPs (100.x.x.x) to access the shares

4. **Apply exports**
   ```bash
   sudo exportfs -ra
   sudo systemctl restart nfs-kernel-server
   sudo systemctl enable nfs-kernel-server
   ```

5. **Verify exports**
   ```bash
   sudo exportfs -v
   showmount -e localhost
   ```

#### SMB/CIFS Setup (Optional, for Windows compatibility)

1. **Install Samba**
   ```bash
   sudo apt install samba samba-common-bin -y
   ```

2. **Configure Samba**
   ```bash
   sudo nano /etc/samba/smb.conf
   ```

   Add at the end:
   ```ini
   [models]
       path = /mnt/nas/models
       browseable = yes
       read only = no
       guest ok = no
       valid users = naspi

   [datasets]
       path = /mnt/nas/datasets
       browseable = yes
       read only = no
       guest ok = no
       valid users = naspi

   [backups]
       path = /mnt/nas/backups
       browseable = yes
       read only = no
       guest ok = no
       valid users = naspi

   [media]
       path = /mnt/nas/media
       browseable = yes
       read only = yes
       guest ok = yes
   ```

3. **Set Samba password**
   ```bash
   sudo smbpasswd -a naspi
   # Enter password: password2 (or choose a new one)
   ```

4. **Restart Samba**
   ```bash
   sudo systemctl restart smbd nmbd
   sudo systemctl enable smbd nmbd
   ```

#### Mount NFS shares on other nodes

**On primecore1, primecore2, primecore3, primecore4, pi5:**

1. **Install NFS client**
   ```bash
   sudo apt update
   sudo apt install nfs-common -y
   ```

2. **Create mount points**
   ```bash
   sudo mkdir -p /mnt/nas/{models,datasets,backups,docker-volumes,media}
   ```

3. **Add to /etc/fstab for auto-mount**
   ```bash
   sudo nano /etc/fstab
   ```

   Add:
   ```
   # NAS mounts via Tailscale
   100.101.179.98:/mnt/nas/models        /mnt/nas/models        nfs defaults,_netdev 0 0
   100.101.179.98:/mnt/nas/datasets      /mnt/nas/datasets      nfs defaults,_netdev 0 0
   100.101.179.98:/mnt/nas/backups       /mnt/nas/backups       nfs defaults,_netdev 0 0
   100.101.179.98:/mnt/nas/docker-volumes /mnt/nas/docker-volumes nfs defaults,_netdev 0 0
   100.101.179.98:/mnt/nas/media         /mnt/nas/media         nfs defaults,_netdev,ro 0 0
   ```

4. **Mount all**
   ```bash
   sudo mount -a
   ```

5. **Verify mounts**
   ```bash
   df -h | grep nas
   ls -la /mnt/nas/models
   ```

---

### Task 4: Backup Strategy

**Objective**: Automated backups of all nodes to NAS

#### Backup Architecture
```
┌──────────────────────────────────────────────────┐
│           Backup Strategy Overview               │
├──────────────────────────────────────────────────┤
│                                                  │
│  Daily:                                          │
│    - Docker volumes → /mnt/nas/backups/daily    │
│    - PostgreSQL dumps → /mnt/nas/backups/db     │
│    - Config files → /mnt/nas/backups/configs    │
│                                                  │
│  Weekly:                                         │
│    - Full system snapshots                       │
│    - Nextcloud data                              │
│    - Supabase database                           │
│                                                  │
│  Monthly:                                        │
│    - Archive old backups                         │
│    - Offload to external storage (optional)      │
│                                                  │
└──────────────────────────────────────────────────┘
```

#### Create backup scripts

**Script 1: Docker Volume Backup**

Create on NAS:
```bash
sudo nano /usr/local/bin/backup-docker-volumes.sh
```

Add:
```bash
#!/bin/bash
# Prime Spark AI - Docker Volume Backup Script
# Backs up all Docker volumes from all nodes to NAS

BACKUP_DIR="/mnt/nas/backups/docker-volumes"
DATE=$(date +%Y%m%d-%H%M%S)
NODES=("100.119.209.90:primecore1" "100.89.173.82:primecore2" "100.77.229.6:primecore3" "100.67.42.36:primecore4" "100.109.171.59:pi5")

mkdir -p "$BACKUP_DIR"

for node in "${NODES[@]}"; do
    IP="${node%%:*}"
    NAME="${node##*:}"

    echo "Backing up Docker volumes from $NAME ($IP)..."

    # Create backup directory for this node
    mkdir -p "$BACKUP_DIR/$NAME"

    # Get list of volumes and backup each
    ssh "$IP" "docker volume ls -q" | while read volume; do
        echo "  - Backing up volume: $volume"
        ssh "$IP" "docker run --rm -v $volume:/source -v /tmp:/backup alpine tar czf /backup/$volume-$DATE.tar.gz -C /source ."
        scp "$IP:/tmp/$volume-$DATE.tar.gz" "$BACKUP_DIR/$NAME/"
        ssh "$IP" "rm /tmp/$volume-$DATE.tar.gz"
    done

    echo "Completed backup for $NAME"
done

# Cleanup old backups (keep last 7 days)
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +7 -delete

echo "Docker volume backup completed at $(date)"
```

Make executable:
```bash
sudo chmod +x /usr/local/bin/backup-docker-volumes.sh
```

**Script 2: Database Backup**

```bash
sudo nano /usr/local/bin/backup-databases.sh
```

Add:
```bash
#!/bin/bash
# Prime Spark AI - Database Backup Script

BACKUP_DIR="/mnt/nas/backups/databases"
DATE=$(date +%Y%m%d-%H%M%S)

mkdir -p "$BACKUP_DIR"

# Supabase PostgreSQL (primecore2)
echo "Backing up Supabase PostgreSQL..."
ssh 100.89.173.82 "docker exec supabase-db pg_dumpall -U postgres" | gzip > "$BACKUP_DIR/supabase-$DATE.sql.gz"

# TimescaleDB (pi5)
echo "Backing up TimescaleDB..."
ssh 100.109.171.59 "docker exec prime-spark-timescaledb pg_dumpall -U postgres" | gzip > "$BACKUP_DIR/timescaledb-$DATE.sql.gz"

# Nextcloud DB (primecore2)
echo "Backing up Nextcloud PostgreSQL..."
ssh 100.89.173.82 "docker exec nextcloud-db pg_dumpall -U postgres" | gzip > "$BACKUP_DIR/nextcloud-db-$DATE.sql.gz"

# Airflow DB (pi5)
echo "Backing up Airflow PostgreSQL..."
ssh 100.109.171.59 "docker exec prime-spark-airflow-db pg_dumpall -U postgres" | gzip > "$BACKUP_DIR/airflow-db-$DATE.sql.gz"

# Cleanup old backups (keep last 14 days)
find "$BACKUP_DIR" -name "*.sql.gz" -mtime +14 -delete

echo "Database backup completed at $(date)"
```

Make executable:
```bash
sudo chmod +x /usr/local/bin/backup-databases.sh
```

**Script 3: Configuration Backup**

```bash
sudo nano /usr/local/bin/backup-configs.sh
```

Add:
```bash
#!/bin/bash
# Prime Spark AI - Configuration Files Backup

BACKUP_DIR="/mnt/nas/backups/configs"
DATE=$(date +%Y%m%d-%H%M%S)
NODES=("100.119.209.90:primecore1" "100.89.173.82:primecore2" "100.77.229.6:primecore3" "100.67.42.36:primecore4" "100.109.171.59:pi5")

mkdir -p "$BACKUP_DIR"

for node in "${NODES[@]}"; do
    IP="${node%%:*}"
    NAME="${node##*:}"

    echo "Backing up configs from $NAME..."

    # Backup docker-compose files and .env files
    ssh "$IP" "tar czf /tmp/configs-$DATE.tar.gz \
        /opt/*/docker-compose.yml \
        /opt/*/.env \
        /home/*/.env \
        /etc/systemd/system/*.service \
        2>/dev/null || true"

    scp "$IP:/tmp/configs-$DATE.tar.gz" "$BACKUP_DIR/$NAME-configs-$DATE.tar.gz"
    ssh "$IP" "rm /tmp/configs-$DATE.tar.gz"
done

# Cleanup old backups (keep last 30 days)
find "$BACKUP_DIR" -name "*-configs-*.tar.gz" -mtime +30 -delete

echo "Configuration backup completed at $(date)"
```

Make executable:
```bash
sudo chmod +x /usr/local/bin/backup-configs.sh
```

#### Schedule backups with cron

```bash
sudo crontab -e
```

Add:
```cron
# Prime Spark AI Backup Schedule

# Docker volumes - Daily at 2 AM
0 2 * * * /usr/local/bin/backup-docker-volumes.sh >> /var/log/prime-spark-backups.log 2>&1

# Databases - Daily at 3 AM
0 3 * * * /usr/local/bin/backup-databases.sh >> /var/log/prime-spark-backups.log 2>&1

# Configs - Weekly on Sunday at 4 AM
0 4 * * 0 /usr/local/bin/backup-configs.sh >> /var/log/prime-spark-backups.log 2>&1
```

---

## Network Configuration

### Tailscale Integration

The NAS is already on Tailscale with IP **100.101.179.98**. Ensure it remains connected:

```bash
# On NAS
sudo tailscale status
sudo tailscale up --accept-routes
```

### Firewall Configuration (if UFW is enabled)

```bash
# Allow NFS
sudo ufw allow from 100.0.0.0/8 to any port 2049
sudo ufw allow from 100.0.0.0/8 to any port 111

# Allow SMB (if using Samba)
sudo ufw allow from 100.0.0.0/8 to any port 445
sudo ufw allow from 100.0.0.0/8 to any port 139

# Allow Portainer agent
sudo ufw allow from 100.119.209.90 to any port 9001

# Allow SSH from Tailscale
sudo ufw allow from 100.0.0.0/8 to any port 22
```

---

## Verification Steps

### 1. Verify Portainer Agent

```bash
# From primecore1
curl http://100.101.179.98:9001

# Should return Portainer agent info
```

### 2. Verify NFS Shares

```bash
# From any node
showmount -e 100.101.179.98

# Should list all exports
```

### 3. Verify Mounts

```bash
# From any node with mounts
df -h | grep 100.101.179.98

# Should show mounted NFS shares
```

### 4. Test Write Access

```bash
# From any node
touch /mnt/nas/models/test-file.txt
ls -la /mnt/nas/models/

# Verify on NAS
ssh naspi@100.101.179.98 "ls -la /mnt/nas/models/"
```

### 5. Verify Backups

```bash
# Run a manual backup
ssh naspi@100.101.179.98 "sudo /usr/local/bin/backup-databases.sh"

# Check backup files
ssh naspi@100.101.179.98 "ls -lh /mnt/nas/backups/databases/"
```

### 6. Verify Nextcloud Sync

Access both Nextcloud instances and check if files are syncing:
- primecore2: http://100.89.173.82 (Nextcloud port)
- NAS: Check if files appear in federated shares

---

## Troubleshooting

### NFS Mount Issues

```bash
# Check NFS server status
ssh naspi@100.101.179.98 "sudo systemctl status nfs-kernel-server"

# Check exports
ssh naspi@100.101.179.98 "sudo exportfs -v"

# Test mount manually
sudo mount -t nfs 100.101.179.98:/mnt/nas/models /mnt/nas/models -v

# Check firewall
ssh naspi@100.101.179.98 "sudo ufw status"
```

### Portainer Agent Connection Issues

```bash
# Check agent is running
ssh naspi@100.101.179.98 "docker ps | grep portainer-agent"

# Check logs
ssh naspi@100.101.179.98 "docker logs portainer-agent"

# Test connectivity from primecore1
curl -v http://100.101.179.98:9001
```

### Backup Script Failures

```bash
# Check logs
ssh naspi@100.101.179.98 "tail -f /var/log/prime-spark-backups.log"

# Test script manually
ssh naspi@100.101.179.98 "sudo /usr/local/bin/backup-databases.sh"

# Check disk space
ssh naspi@100.101.179.98 "df -h /mnt/nas"
```

---

## Security Considerations

1. **SSH Keys**: Set up SSH keys for password-less authentication
   ```bash
   # On each node
   ssh-copy-id naspi@100.101.179.98
   ```

2. **Backup Encryption**: Consider encrypting sensitive backups
   ```bash
   # Add to backup scripts
   gpg --encrypt --recipient your-email@example.com backup.tar.gz
   ```

3. **Access Control**: Use NFS `no_root_squash` carefully, only for trusted networks

4. **Monitoring**: Add NAS to Prometheus monitoring
   ```bash
   # Install node-exporter on NAS
   ssh naspi@100.101.179.98
   docker run -d --name=node-exporter --restart=always \
     -p 9100:9100 \
     prom/node-exporter:latest
   ```

---

## Next Steps

After completing this integration:

1. **Update ARCHITECTURE.md** with NAS details
2. **Update TAILSCALE_ACL_RULES.md** with NAS access rules
3. **Update PORTAINER_ENDPOINTS_TAILSCALE.md** with NAS endpoint
4. **Create backup restore procedures**
5. **Set up monitoring alerts for backup failures**
6. **Document disaster recovery procedures**

---

## Summary

The NAS integration provides:

✅ **8TB centralized storage** for entire ecosystem
✅ **Automated daily backups** of Docker volumes and databases
✅ **NFS/SMB shares** for cross-node storage
✅ **Portainer agent** for centralized management
✅ **Nextcloud sync** with primecore2
✅ **Tailscale integration** for secure access

**Status**: Ready for deployment
**Estimated Setup Time**: 2-3 hours
**Dependencies**: SSH access, Tailscale connectivity

---

**Document Version:** 1.0
**Created:** 2025-01-23
**Author:** Prime Spark AI Team
