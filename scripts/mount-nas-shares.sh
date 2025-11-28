#!/bin/bash
# Prime Spark AI - Mount NAS Shares on Nodes
# This script mounts NFS shares from the NAS on any node

set -e

NAS_IP="100.101.179.98"

# Check if running as root or with sudo
if [ "$EUID" -ne 0 ]; then
    echo "Please run with sudo"
    exit 1
fi

echo "======================================"
echo "Prime Spark AI - Mount NAS Shares"
echo "======================================"
echo ""

# Install NFS client if not already installed
echo "Installing NFS client..."
apt update > /dev/null 2>&1
apt install -y nfs-common > /dev/null 2>&1
echo "✓ NFS client installed"
echo ""

# Create mount points
echo "Creating mount points..."
mkdir -p /mnt/nas/{models,datasets,backups,docker-volumes,media}
echo "✓ Mount points created"
echo ""

# Test NFS server availability
echo "Testing NFS server connectivity..."
if ! showmount -e "$NAS_IP" > /dev/null 2>&1; then
    echo "ERROR: Cannot reach NFS server at $NAS_IP"
    echo "Please ensure:"
    echo "  1. NAS is running and NFS is configured"
    echo "  2. Firewall allows NFS traffic"
    echo "  3. You can ping $NAS_IP"
    exit 1
fi
echo "✓ NFS server is accessible"
echo ""

# Check if already in /etc/fstab
if grep -q "$NAS_IP:/srv/mergerfs/pool/prime-spark" /etc/fstab || grep -q "$NAS_IP:/mnt/nas" /etc/fstab; then
    echo "NFS mounts already configured in /etc/fstab"
    echo "Updating to use 7.2TB pool..."
    # Backup fstab
    cp /etc/fstab /etc/fstab.backup.$(date +%Y%m%d-%H%M%S)
    # Remove old NAS entries
    sed -i '/# Prime Spark AI NAS mounts/,+5d' /etc/fstab
else
    # Backup fstab
    cp /etc/fstab /etc/fstab.backup.$(date +%Y%m%d-%H%M%S)
fi

# Add to /etc/fstab
echo "Adding NFS mounts to /etc/fstab (7.2TB pool)..."
cat >> /etc/fstab << EOF

# Prime Spark AI NAS mounts via Tailscale (7.2TB MergerFS Pool)
$NAS_IP:/srv/mergerfs/pool/prime-spark/models        /mnt/nas/models        nfs defaults,_netdev 0 0
$NAS_IP:/srv/mergerfs/pool/prime-spark/datasets      /mnt/nas/datasets      nfs defaults,_netdev 0 0
$NAS_IP:/srv/mergerfs/pool/prime-spark/backups       /mnt/nas/backups       nfs defaults,_netdev 0 0
$NAS_IP:/srv/mergerfs/pool/prime-spark/docker-volumes /mnt/nas/docker-volumes nfs defaults,_netdev 0 0
$NAS_IP:/srv/mergerfs/pool/prime-spark/media         /mnt/nas/media         nfs defaults,_netdev,ro 0 0
EOF
echo "✓ /etc/fstab updated"

echo ""
echo "Mounting NFS shares..."
mount -a

# Verify mounts
echo ""
echo "Verifying mounts..."
if df -h | grep -q "$NAS_IP"; then
    echo "✓ NFS shares mounted successfully"
    echo ""
    df -h | grep "$NAS_IP"
else
    echo "ERROR: NFS shares not mounted"
    echo "Check /var/log/syslog for errors"
    exit 1
fi

echo ""
echo "======================================"
echo "NAS Shares Mounted Successfully!"
echo "======================================"
echo ""
echo "Available mounts:"
echo "  /mnt/nas/models        - AI/ML models"
echo "  /mnt/nas/datasets      - Training datasets"
echo "  /mnt/nas/backups       - System backups"
echo "  /mnt/nas/docker-volumes - Docker volumes"
echo "  /mnt/nas/media         - Media files (read-only)"
echo ""
echo "Test with:"
echo "  ls -la /mnt/nas/models"
echo "  touch /mnt/nas/models/test-file.txt"
