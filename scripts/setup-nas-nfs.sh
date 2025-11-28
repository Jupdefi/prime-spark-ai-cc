#!/bin/bash
# Prime Spark AI - Setup NFS on NAS
# This script configures NFS server on the NAS and sets up shares for the ecosystem

set -e

NAS_IP="100.101.179.98"
NAS_USER="naspi"

echo "======================================"
echo "Prime Spark AI - NFS Setup on NAS"
echo "======================================"
echo ""

# Check connectivity
echo "Checking NAS connectivity..."
if ! ping -c 1 "$NAS_IP" &> /dev/null; then
    echo "ERROR: Cannot reach NAS at $NAS_IP"
    exit 1
fi
echo "✓ NAS is reachable"
echo ""

# Install NFS server
echo "Installing NFS server on NAS..."
ssh "$NAS_USER@$NAS_IP" "sudo apt update && sudo apt install -y nfs-kernel-server"
echo "✓ NFS server installed"
echo ""

# Create mount points
echo "Creating NFS share directories..."
ssh "$NAS_USER@$NAS_IP" "sudo mkdir -p /mnt/nas/{models,datasets,backups,docker-volumes,media}"
ssh "$NAS_USER@$NAS_IP" "sudo chown -R $NAS_USER:$NAS_USER /mnt/nas"
echo "✓ Directories created"
echo ""

# Configure exports
echo "Configuring NFS exports..."
ssh "$NAS_USER@$NAS_IP" "sudo tee -a /etc/exports > /dev/null" << 'EOF'

# Prime Spark AI NFS Exports
# Allow all Tailscale IPs (100.x.x.x) to access
/mnt/nas/models        100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/datasets      100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/backups       100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/docker-volumes 100.0.0.0/8(rw,sync,no_subtree_check,no_root_squash)
/mnt/nas/media         100.0.0.0/8(ro,sync,no_subtree_check)
EOF

echo "✓ NFS exports configured"
echo ""

# Apply exports
echo "Applying NFS configuration..."
ssh "$NAS_USER@$NAS_IP" "sudo exportfs -ra"
ssh "$NAS_USER@$NAS_IP" "sudo systemctl restart nfs-kernel-server"
ssh "$NAS_USER@$NAS_IP" "sudo systemctl enable nfs-kernel-server"
echo "✓ NFS server restarted"
echo ""

# Verify exports
echo "Verifying NFS exports..."
ssh "$NAS_USER@$NAS_IP" "sudo exportfs -v"
echo ""

# Configure firewall (if UFW is enabled)
if ssh "$NAS_USER@$NAS_IP" "sudo ufw status | grep -q active" 2>/dev/null; then
    echo "Configuring firewall for NFS..."
    ssh "$NAS_USER@$NAS_IP" "sudo ufw allow from 100.0.0.0/8 to any port 2049"
    ssh "$NAS_USER@$NAS_IP" "sudo ufw allow from 100.0.0.0/8 to any port 111"
    echo "✓ Firewall configured"
else
    echo "UFW not active, skipping firewall configuration"
fi

echo ""
echo "======================================"
echo "NFS Setup Complete!"
echo "======================================"
echo ""
echo "Available NFS shares:"
echo "  - /mnt/nas/models        (AI/ML models)"
echo "  - /mnt/nas/datasets      (Training datasets)"
echo "  - /mnt/nas/backups       (System backups)"
echo "  - /mnt/nas/docker-volumes (Docker volumes)"
echo "  - /mnt/nas/media         (Media files - read-only)"
echo ""
echo "To mount on other nodes, run:"
echo "  ./scripts/mount-nas-shares.sh <node-ip>"
echo ""
echo "Or manually mount with:"
echo "  sudo mount -t nfs $NAS_IP:/mnt/nas/models /mnt/nas/models"
