# NAS Quick Start Guide - Prime Spark AI

**NAS:** Argon EON Pi4 (100.101.179.98)
**Last Updated:** 2025-01-23

This guide provides a streamlined deployment path for integrating your NAS into the Prime Spark AI ecosystem.

---

## Prerequisites

- NAS is powered on and connected to network
- Tailscale is running on NAS (IP: 100.101.179.98)
- SSH access to NAS: `naspi@192.168.1.49` or `naspi@100.101.179.98`
- SSH access from current machine to NAS (password: password2)

---

## Quick Deployment (5 Steps)

### Step 1: Set up SSH keys (Recommended)

```bash
# From your Pi5 or any control node
ssh-copy-id naspi@100.101.179.98

# Test password-less login
ssh naspi@100.101.179.98 "echo 'SSH key setup successful'"
```

### Step 2: Deploy Portainer Agent

```bash
cd /home/pironman5/prime-spark-ai
./scripts/deploy-nas-portainer-agent.sh
```

**What it does:**
- Removes existing standalone Portainer (if any)
- Deploys Portainer agent on port 9001
- Verifies agent is running

**After completion:**
1. Access Portainer on primecore1: http://100.119.209.90:9001
2. Go to: **Environments → Add environment**
3. Select: **Docker Standalone → Agent**
4. **Name:** `NAS - Storage Hub`
5. **Environment URL:** `100.101.179.98:9001`
6. Click **Add environment**

### Step 3: Set up NFS Shares

```bash
./scripts/setup-nas-nfs.sh
```

**What it does:**
- Installs NFS server on NAS
- Creates directories: models, datasets, backups, docker-volumes, media
- Configures NFS exports for Tailscale network (100.0.0.0/8)
- Starts and enables NFS service

### Step 4: Mount NFS Shares on Nodes

**On each node (primecore1, primecore2, primecore3, primecore4, pi5):**

```bash
# Copy the script to each node first
scp /home/pironman5/prime-spark-ai/scripts/mount-nas-shares.sh <node-ip>:/tmp/

# Then SSH to the node and run:
ssh <node-ip>
sudo /tmp/mount-nas-shares.sh
```

**Or do it all at once:**

```bash
# From Pi5, mount NFS locally
cd /home/pironman5/prime-spark-ai
sudo ./scripts/mount-nas-shares.sh

# Mount on all other nodes
for node in 100.119.209.90 100.89.173.82 100.77.229.6 100.67.42.36; do
    echo "Mounting NFS on $node..."
    scp scripts/mount-nas-shares.sh "$node:/tmp/"
    ssh "$node" "sudo /tmp/mount-nas-shares.sh"
done
```

**What it does:**
- Installs NFS client
- Creates mount points
- Adds mounts to /etc/fstab for auto-mount on boot
- Mounts all NFS shares

### Step 5: Deploy Backup Scripts

```bash
./scripts/deploy-nas-backup-scripts.sh
```

**What it does:**
- Deploys backup scripts to NAS
- Sets up automated backups via cron:
  - Databases: Daily at 3:00 AM
  - Configs: Weekly on Sunday at 4:00 AM

**Important:** Set up SSH keys from NAS to all nodes for password-less backups:

```bash
# SSH to NAS
ssh naspi@100.101.179.98

# Generate SSH key if not exists
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N ""

# Copy to all nodes
for node in 100.119.209.90 100.89.173.82 100.77.229.6 100.67.42.36 100.109.171.59; do
    ssh-copy-id "$node"
done
```

---

## Verification

### 1. Verify Portainer Agent

```bash
# From Pi5 or any node
curl http://100.101.179.98:9001

# Should return Portainer agent info
```

Check Portainer UI:
- Access: http://100.119.209.90:9001
- Should see "NAS - Storage Hub" in environments list

### 2. Verify NFS Shares

```bash
# Check NFS exports on NAS
ssh naspi@100.101.179.98 "showmount -e localhost"

# Check mounts on any node
df -h | grep 100.101.179.98

# Test write access
touch /mnt/nas/models/test-file.txt
ls -la /mnt/nas/models/
```

### 3. Test Backup Scripts

```bash
# Run database backup manually
ssh naspi@100.101.179.98 "sudo /usr/local/bin/backup-databases"

# Check backup files
ssh naspi@100.101.179.98 "ls -lh /mnt/nas/backups/databases/"

# View logs
ssh naspi@100.101.179.98 "sudo tail -f /var/log/prime-spark-backups.log"
```

### 4. Verify Nextcloud (Optional)

If Nextcloud is installed on NAS and primecore2:
- Access NAS Nextcloud web UI
- Set up Federation sharing with primecore2
- See NAS_INTEGRATION_GUIDE.md for detailed Nextcloud sync setup

---

## Post-Deployment Tasks

### 1. Deploy Node Exporter for Monitoring

```bash
# SSH to NAS
ssh naspi@100.101.179.98

# Deploy node-exporter
docker run -d \
  --name=node-exporter \
  --restart=always \
  --network=host \
  prom/node-exporter:latest
```

### 2. Update Prometheus to Scrape NAS

Add to Prometheus configuration (on primecore1):
```yaml
scrape_configs:
  - job_name: 'nas'
    static_configs:
      - targets: ['100.101.179.98:9100']
        labels:
          node: 'nas'
          role: 'storage'
```

### 3. Test Backups

```bash
# Manually trigger a backup to test
ssh naspi@100.101.179.98 "sudo /usr/local/bin/backup-databases"
ssh naspi@100.101.179.98 "sudo /usr/local/bin/backup-configs"

# Check for errors
ssh naspi@100.101.179.98 "sudo tail -100 /var/log/prime-spark-backups.log"
```

### 4. Update Tailscale ACLs

The updated ACL rules are in `tailscale-acl.json`. Apply them:

1. Go to https://login.tailscale.com/admin/acls
2. Copy contents of `tailscale-acl.json`
3. Paste into ACL editor
4. Save

Or use the documentation in `TAILSCALE_ACL_RULES.md` for manual updates.

---

## Storage Organization

### Recommended Directory Structure

```
/mnt/nas/
├── models/              # AI/ML models (shared across all nodes)
│   ├── ollama/          # Ollama models
│   ├── whisper/         # Whisper models
│   ├── stable-diffusion/ # SD models
│   └── embeddings/      # Embedding models
│
├── datasets/            # Training and reference datasets
│   ├── audio/
│   ├── images/
│   └── text/
│
├── backups/             # Automated backups (managed by scripts)
│   ├── databases/       # Daily DB dumps
│   └── configs/         # Weekly config backups
│
├── docker-volumes/      # Persistent Docker volumes
│   ├── primecore1/
│   ├── primecore2/
│   ├── primecore3/
│   ├── primecore4/
│   └── pi5/
│
└── media/               # Media files (read-only for most nodes)
    ├── audio/
    ├── video/
    └── images/
```

### Setting Permissions

```bash
# SSH to NAS
ssh naspi@100.101.179.98

# Set ownership
sudo chown -R naspi:naspi /mnt/nas

# Set permissions (755 for directories, 644 for files)
sudo find /mnt/nas -type d -exec chmod 755 {} \;
sudo find /mnt/nas -type f -exec chmod 644 {} \;

# Make backups directory more restrictive
sudo chmod 750 /mnt/nas/backups
```

---

## Common Tasks

### Add a New Model to Shared Storage

```bash
# From any node with NFS mounted
cp model.gguf /mnt/nas/models/ollama/

# Verify it's accessible from other nodes
ssh 100.119.209.90 "ls -lh /mnt/nas/models/ollama/"
```

### Restore a Database Backup

```bash
# List available backups
ssh naspi@100.101.179.98 "ls -lh /mnt/nas/backups/databases/"

# Restore to a specific database
ssh naspi@100.101.179.98 "gunzip < /mnt/nas/backups/databases/supabase-20250123-030000.sql.gz" | \
ssh 100.89.173.82 "docker exec -i supabase-db psql -U postgres"
```

### Check NFS Mount Status

```bash
# On any node
mount | grep nfs
df -h | grep 100.101.179.98

# Show detailed NFS stats
nfsstat -m
```

### Manually Trigger Backups

```bash
# Database backup
ssh naspi@100.101.179.98 "sudo /usr/local/bin/backup-databases"

# Config backup
ssh naspi@100.101.179.98 "sudo /usr/local/bin/backup-configs"
```

---

## Troubleshooting

### NFS Mount Issues

```bash
# Check NFS server status
ssh naspi@100.101.179.98 "sudo systemctl status nfs-kernel-server"

# Check exports
ssh naspi@100.101.179.98 "sudo exportfs -v"

# Test mount manually
sudo mount -t nfs -v 100.101.179.98:/mnt/nas/models /mnt/nas/models

# Check firewall
ssh naspi@100.101.179.98 "sudo ufw status"
```

### Portainer Agent Not Connecting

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
ssh naspi@100.101.179.98 "sudo tail -100 /var/log/prime-spark-backups.log"

# Test SSH from NAS to nodes
ssh naspi@100.101.179.98 "ssh 100.119.209.90 'echo test'"

# Check disk space on NAS
ssh naspi@100.101.179.98 "df -h /mnt/nas"
```

### Stale NFS Mounts

```bash
# Unmount stale mounts
sudo umount -f /mnt/nas/models

# Remount
sudo mount -a

# Or use lazy unmount if forced doesn't work
sudo umount -l /mnt/nas/models
```

---

## Maintenance

### Weekly Tasks
- [ ] Check backup logs: `ssh naspi@100.101.179.98 "tail -100 /var/log/prime-spark-backups.log"`
- [ ] Verify backup files exist: `ssh naspi@100.101.179.98 "ls -lh /mnt/nas/backups/databases/"`
- [ ] Check NAS disk usage: `ssh naspi@100.101.179.98 "df -h"`

### Monthly Tasks
- [ ] Test database restore from backup
- [ ] Review and clean up old models/datasets
- [ ] Check NFS mount status on all nodes
- [ ] Update NAS system packages: `ssh naspi@100.101.179.98 "sudo apt update && sudo apt upgrade"`

### Quarterly Tasks
- [ ] Review backup retention policy
- [ ] Check for and apply OMV updates
- [ ] Verify Tailscale connectivity
- [ ] Review storage usage and plan expansion if needed

---

## Next Steps

After successful deployment:

1. **Configure Nextcloud Sync** (if needed)
   - See `NAS_INTEGRATION_GUIDE.md` section "Nextcloud Sync Configuration"

2. **Optimize Docker Volume Storage**
   - Move frequently accessed volumes to NAS
   - Use NFS mounts for shared volumes

3. **Set up Disaster Recovery**
   - Document restore procedures
   - Test full system restore
   - Consider offsite backup replication

4. **Monitor Storage Usage**
   - Add Grafana dashboards for NAS metrics
   - Set up alerts for low disk space
   - Track backup success/failure rates

---

## Summary

**What You've Deployed:**
- ✅ Portainer agent on NAS (centralized management)
- ✅ NFS server with 5 shares (8TB storage)
- ✅ Automated backups (databases + configs)
- ✅ NFS mounts on all nodes
- ✅ Tailscale integration for secure access

**Storage Capacity:**
- Total: 8TB (4x 2TB SSDs)
- Available for: models, datasets, backups, volumes, media

**Backup Schedule:**
- Databases: Daily at 3:00 AM (14-day retention)
- Configs: Weekly on Sunday at 4:00 AM (30-day retention)

**Access:**
- Tailscale: 100.101.179.98
- Local: 192.168.1.49
- SSH: naspi@100.101.179.98
- Portainer: http://100.119.209.90:9001 (NAS - Storage Hub environment)

---

**Deployment Status:** ✅ Ready to Deploy
**Estimated Time:** 30-45 minutes
**Documentation:** See `NAS_INTEGRATION_GUIDE.md` for detailed procedures

---

**Version:** 1.0
**Created:** 2025-01-23
**Author:** Prime Spark AI Team
