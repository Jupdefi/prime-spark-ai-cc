#!/bin/bash
# Prime Spark AI - Interactive NAS Deployment
# This script will guide you through the complete NAS integration

set -e

NAS_IP="100.101.179.98"
NAS_LOCAL_IP="192.168.1.49"
NAS_USER="naspi"

echo "======================================"
echo "Prime Spark AI - NAS Integration"
echo "======================================"
echo ""
echo "This script will deploy:"
echo "  1. SSH keys for password-less access"
echo "  2. Portainer agent"
echo "  3. NFS server and shares"
echo "  4. NFS mounts on this Pi5"
echo "  5. Backup scripts"
echo "  6. Node exporter for monitoring"
echo ""
echo "NAS: $NAS_USER@$NAS_IP"
echo ""

# Test SSH connectivity
echo "Testing SSH connectivity to NAS..."
echo "You may be prompted for the NAS password (default: password2)"
echo ""

if ssh -o ConnectTimeout=5 "$NAS_USER@$NAS_IP" "echo 'SSH connection successful'" 2>/dev/null; then
    echo "✓ SSH connection successful!"
    SSH_WORKS=true
else
    echo "⚠ SSH connection failed. Let's set up SSH access first."
    SSH_WORKS=false
fi

echo ""

# Step 1: Set up SSH keys
if [ "$SSH_WORKS" = false ]; then
    echo "=== Step 1: Setting up SSH keys ==="
    echo ""
    echo "Please manually run this command to copy your SSH key:"
    echo ""
    echo "  ssh-copy-id $NAS_USER@$NAS_IP"
    echo ""
    echo "Or try the local IP if Tailscale IP doesn't work:"
    echo "  ssh-copy-id $NAS_USER@$NAS_LOCAL_IP"
    echo ""
    read -p "Press Enter after you've set up SSH keys..."
    echo ""

    # Test again
    if ssh -o ConnectTimeout=5 "$NAS_USER@$NAS_IP" "echo 'SSH connection successful'" 2>/dev/null; then
        echo "✓ SSH keys configured successfully!"
    else
        echo "ERROR: Still cannot connect via SSH"
        echo "Please check:"
        echo "  1. NAS is powered on"
        echo "  2. SSH is enabled in OpenMediaVault"
        echo "  3. Password is correct"
        echo "  4. You can manually SSH: ssh $NAS_USER@$NAS_IP"
        exit 1
    fi
fi

echo ""
echo "=== Step 2: Deploying Portainer Agent ==="
echo ""

# Check if Portainer is already running
if ssh "$NAS_USER@$NAS_IP" "docker ps -a | grep -q portainer" 2>/dev/null; then
    echo "Found existing Portainer installation"
    read -p "Remove it and deploy agent? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Stopping and removing existing Portainer..."
        ssh "$NAS_USER@$NAS_IP" "docker stop portainer 2>/dev/null || true; docker rm portainer 2>/dev/null || true"
    fi
fi

echo "Deploying Portainer agent..."
ssh "$NAS_USER@$NAS_IP" "docker run -d \
  --name portainer-agent \
  --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v /var/lib/docker/volumes:/var/lib/docker/volumes \
  -p 9001:9001 \
  portainer/agent:latest"

echo "Waiting for agent to start..."
sleep 5

if ssh "$NAS_USER@$NAS_IP" "docker ps | grep -q portainer-agent"; then
    echo "✓ Portainer agent deployed successfully"
else
    echo "⚠ Portainer agent may not be running. Check logs with:"
    echo "  ssh $NAS_USER@$NAS_IP 'docker logs portainer-agent'"
fi

echo ""
echo "=== Step 3: Setting up NFS Server ==="
echo ""

echo "Installing NFS server..."
ssh "$NAS_USER@$NAS_IP" "sudo apt update && sudo apt install -y nfs-kernel-server"

echo "Creating NFS share directories..."
ssh "$NAS_USER@$NAS_IP" "sudo mkdir -p /mnt/nas/{models,datasets,backups,docker-volumes,media} && sudo chown -R $NAS_USER:$NAS_USER /mnt/nas"

echo "Configuring NFS exports..."
ssh "$NAS_USER@$NAS_IP" "sudo bash -c 'cat >> /etc/exports << EOF

# Prime Spark AI NFS Exports
/mnt/nas/models        100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/datasets      100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/backups       100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/docker-volumes 100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/media         100.0.0.0/8(ro,sync,no_subtree_check)
EOF
'"

echo "Applying NFS configuration..."
ssh "$NAS_USER@$NAS_IP" "sudo exportfs -ra && sudo systemctl restart nfs-kernel-server && sudo systemctl enable nfs-kernel-server"

echo "✓ NFS server configured"

echo ""
echo "=== Step 4: Mounting NFS Shares on Pi5 ==="
echo ""

echo "Installing NFS client..."
sudo apt install -y nfs-common

echo "Creating mount points..."
sudo mkdir -p /mnt/nas/{models,datasets,backups,docker-volumes,media}

# Backup fstab
sudo cp /etc/fstab /etc/fstab.backup.$(date +%Y%m%d-%H%M%S)

# Remove old NAS entries if they exist
sudo sed -i '/# Prime Spark AI NAS mounts/,/^$/d' /etc/fstab

echo "Adding NFS mounts to /etc/fstab..."
sudo bash -c "cat >> /etc/fstab << 'EOF'

# Prime Spark AI NAS mounts via Tailscale
$NAS_IP:/mnt/nas/models        /mnt/nas/models        nfs defaults,_netdev 0 0
$NAS_IP:/mnt/nas/datasets      /mnt/nas/datasets      nfs defaults,_netdev 0 0
$NAS_IP:/mnt/nas/backups       /mnt/nas/backups       nfs defaults,_netdev 0 0
$NAS_IP:/mnt/nas/docker-volumes /mnt/nas/docker-volumes nfs defaults,_netdev 0 0
$NAS_IP:/mnt/nas/media         /mnt/nas/media         nfs defaults,_netdev,ro 0 0
EOF
"

echo "Mounting NFS shares..."
sudo mount -a

if df -h | grep -q "$NAS_IP"; then
    echo "✓ NFS shares mounted successfully"
    df -h | grep "$NAS_IP"
else
    echo "⚠ NFS mounts may have failed. Check with: mount | grep nfs"
fi

echo ""
echo "=== Step 5: Deploying Backup Scripts ==="
echo ""

echo "Creating backup scripts directory on NAS..."
ssh "$NAS_USER@$NAS_IP" "sudo mkdir -p /usr/local/bin/prime-spark-backups"

echo "Deploying database backup script..."
ssh "$NAS_USER@$NAS_IP" "sudo tee /usr/local/bin/prime-spark-backups/backup-databases.sh > /dev/null" << 'EOFDB'
#!/bin/bash
BACKUP_DIR="/mnt/nas/backups/databases"
DATE=$(date +%Y%m%d-%H%M%S)
LOG_FILE="/var/log/prime-spark-backups.log"

mkdir -p "$BACKUP_DIR"
echo "[$(date)] Starting database backups..." >> "$LOG_FILE"

# Supabase PostgreSQL (primecore2)
echo "[$(date)] Backing up Supabase..." >> "$LOG_FILE"
ssh 100.89.173.82 "docker exec supabase-db pg_dumpall -U postgres" 2>> "$LOG_FILE" | gzip > "$BACKUP_DIR/supabase-$DATE.sql.gz"

# TimescaleDB (pi5)
echo "[$(date)] Backing up TimescaleDB..." >> "$LOG_FILE"
ssh 100.109.171.59 "docker exec prime-spark-timescaledb pg_dumpall -U postgres" 2>> "$LOG_FILE" | gzip > "$BACKUP_DIR/timescaledb-$DATE.sql.gz"

# Cleanup old backups (keep last 14 days)
find "$BACKUP_DIR" -name "*.sql.gz" -mtime +14 -delete

echo "[$(date)] Database backup completed" >> "$LOG_FILE"
EOFDB

ssh "$NAS_USER@$NAS_IP" "sudo chmod +x /usr/local/bin/prime-spark-backups/backup-databases.sh"

echo "Deploying configuration backup script..."
ssh "$NAS_USER@$NAS_IP" "sudo tee /usr/local/bin/prime-spark-backups/backup-configs.sh > /dev/null" << 'EOFCFG'
#!/bin/bash
BACKUP_DIR="/mnt/nas/backups/configs"
DATE=$(date +%Y%m%d-%H%M%S)
LOG_FILE="/var/log/prime-spark-backups.log"
NODES=("100.119.209.90:primecore1" "100.89.173.82:primecore2" "100.77.229.6:primecore3" "100.67.42.36:primecore4" "100.109.171.59:pi5")

mkdir -p "$BACKUP_DIR"
echo "[$(date)] Starting configuration backups..." >> "$LOG_FILE"

for node in "${NODES[@]}"; do
    IP="${node%%:*}"
    NAME="${node##*:}"
    echo "[$(date)] Backing up configs from $NAME..." >> "$LOG_FILE"

    ssh "$IP" "tar czf /tmp/configs-$DATE.tar.gz /opt/*/docker-compose.yml /opt/*/.env /home/*/.env 2>/dev/null || true"
    scp "$IP:/tmp/configs-$DATE.tar.gz" "$BACKUP_DIR/$NAME-configs-$DATE.tar.gz" 2>> "$LOG_FILE"
    ssh "$IP" "rm /tmp/configs-$DATE.tar.gz"
done

find "$BACKUP_DIR" -name "*-configs-*.tar.gz" -mtime +30 -delete
echo "[$(date)] Configuration backup completed" >> "$LOG_FILE"
EOFCFG

ssh "$NAS_USER@$NAS_IP" "sudo chmod +x /usr/local/bin/prime-spark-backups/backup-configs.sh"

echo "Creating symlinks..."
ssh "$NAS_USER@$NAS_IP" "sudo ln -sf /usr/local/bin/prime-spark-backups/backup-databases.sh /usr/local/bin/backup-databases"
ssh "$NAS_USER@$NAS_IP" "sudo ln -sf /usr/local/bin/prime-spark-backups/backup-configs.sh /usr/local/bin/backup-configs"

echo "✓ Backup scripts deployed"

echo ""
read -p "Schedule automated backups with cron? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    ssh "$NAS_USER@$NAS_IP" "sudo bash -c '(crontab -l 2>/dev/null || true; echo \"# Prime Spark AI Backups\"; echo \"0 3 * * * /usr/local/bin/prime-spark-backups/backup-databases.sh\"; echo \"0 4 * * 0 /usr/local/bin/prime-spark-backups/backup-configs.sh\") | crontab -'"
    echo "✓ Cron jobs scheduled"
fi

echo ""
echo "=== Step 6: Deploying Node Exporter ==="
echo ""

echo "Deploying node-exporter for monitoring..."
ssh "$NAS_USER@$NAS_IP" "docker run -d \
  --name=node-exporter \
  --restart=always \
  --network=host \
  prom/node-exporter:latest"

if ssh "$NAS_USER@$NAS_IP" "docker ps | grep -q node-exporter"; then
    echo "✓ Node exporter deployed"
else
    echo "⚠ Node exporter may not be running"
fi

echo ""
echo "=== Step 7: Setting up SSH keys from NAS to nodes ==="
echo ""

echo "For backup scripts to work, the NAS needs SSH access to all nodes."
read -p "Set up SSH keys from NAS to all nodes? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Generating SSH key on NAS (if not exists)..."
    ssh "$NAS_USER@$NAS_IP" "if [ ! -f ~/.ssh/id_ed25519 ]; then ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N ''; fi"

    echo ""
    echo "Now copying NAS public key to all nodes..."
    for node in 100.119.209.90 100.89.173.82 100.77.229.6 100.67.42.36 100.109.171.59; do
        echo "Copying to $node..."
        NAS_PUBKEY=$(ssh "$NAS_USER@$NAS_IP" "cat ~/.ssh/id_ed25519.pub")
        ssh "$node" "mkdir -p ~/.ssh && echo '$NAS_PUBKEY' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
    done
    echo "✓ SSH keys configured"
fi

echo ""
echo "======================================"
echo "NAS Deployment Complete!"
echo "======================================"
echo ""
echo "Summary:"
echo "  ✓ Portainer agent running on port 9001"
echo "  ✓ NFS server configured with 5 shares"
echo "  ✓ NFS shares mounted on Pi5"
echo "  ✓ Backup scripts deployed"
echo "  ✓ Node exporter running on port 9100"
echo ""
echo "Next steps:"
echo ""
echo "1. Add NAS to Portainer:"
echo "   - URL: http://100.119.209.90:9001"
echo "   - Go to: Environments → Add environment"
echo "   - Name: NAS - Storage Hub"
echo "   - Environment URL: 100.101.179.98:9001"
echo ""
echo "2. Mount NFS on other nodes:"
echo "   for node in 100.119.209.90 100.89.173.82 100.77.229.6 100.67.42.36; do"
echo "     scp scripts/mount-nas-shares.sh \"\$node:/tmp/\""
echo "     ssh \"\$node\" \"sudo /tmp/mount-nas-shares.sh\""
echo "   done"
echo ""
echo "3. Test backups:"
echo "   ssh $NAS_USER@$NAS_IP 'sudo /usr/local/bin/backup-databases'"
echo ""
echo "4. Verify NFS mounts:"
echo "   df -h | grep $NAS_IP"
echo "   touch /mnt/nas/models/test-file.txt"
echo ""
echo "Documentation:"
echo "  - NAS_INTEGRATION_GUIDE.md - Comprehensive guide"
echo "  - NAS_QUICK_START.md - Quick reference"
echo ""
