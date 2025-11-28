#!/bin/bash
# Prime Spark AI - Deploy Backup Scripts on NAS
# This script deploys automated backup scripts to the NAS

set -e

NAS_IP="100.101.179.98"
NAS_USER="naspi"

echo "======================================"
echo "Prime Spark AI - Deploy Backup Scripts"
echo "======================================"
echo ""

# Create backup scripts directory
echo "Creating backup scripts directory on NAS..."
ssh "$NAS_USER@$NAS_IP" "sudo mkdir -p /usr/local/bin/prime-spark-backups"
echo "✓ Directory created"
echo ""

# Deploy backup-databases.sh
echo "Deploying database backup script..."
ssh "$NAS_USER@$NAS_IP" "sudo tee /usr/local/bin/prime-spark-backups/backup-databases.sh > /dev/null" << 'EOFDB'
#!/bin/bash
# Prime Spark AI - Database Backup Script

BACKUP_DIR="/mnt/nas/backups/databases"
DATE=$(date +%Y%m%d-%H%M%S)
LOG_FILE="/var/log/prime-spark-backups.log"

mkdir -p "$BACKUP_DIR"

echo "[$(date)] Starting database backups..." >> "$LOG_FILE"

# Supabase PostgreSQL (primecore2)
echo "[$(date)] Backing up Supabase PostgreSQL..." >> "$LOG_FILE"
ssh 100.89.173.82 "docker exec supabase-db pg_dumpall -U postgres" 2>> "$LOG_FILE" | gzip > "$BACKUP_DIR/supabase-$DATE.sql.gz"

# TimescaleDB (pi5)
echo "[$(date)] Backing up TimescaleDB..." >> "$LOG_FILE"
ssh 100.109.171.59 "docker exec prime-spark-timescaledb pg_dumpall -U postgres" 2>> "$LOG_FILE" | gzip > "$BACKUP_DIR/timescaledb-$DATE.sql.gz"

# Nextcloud DB (primecore2)
echo "[$(date)] Backing up Nextcloud PostgreSQL..." >> "$LOG_FILE"
ssh 100.89.173.82 "docker exec nextcloud-db pg_dumpall -U postgres" 2>> "$LOG_FILE" | gzip > "$BACKUP_DIR/nextcloud-db-$DATE.sql.gz"

# Airflow DB (pi5)
echo "[$(date)] Backing up Airflow PostgreSQL..." >> "$LOG_FILE"
ssh 100.109.171.59 "docker exec prime-spark-airflow-db pg_dumpall -U postgres" 2>> "$LOG_FILE" | gzip > "$BACKUP_DIR/airflow-db-$DATE.sql.gz"

# Cleanup old backups (keep last 14 days)
find "$BACKUP_DIR" -name "*.sql.gz" -mtime +14 -delete

echo "[$(date)] Database backup completed" >> "$LOG_FILE"
EOFDB

ssh "$NAS_USER@$NAS_IP" "sudo chmod +x /usr/local/bin/prime-spark-backups/backup-databases.sh"
echo "✓ Database backup script deployed"
echo ""

# Deploy backup-configs.sh
echo "Deploying configuration backup script..."
ssh "$NAS_USER@$NAS_IP" "sudo tee /usr/local/bin/prime-spark-backups/backup-configs.sh > /dev/null" << 'EOFCFG'
#!/bin/bash
# Prime Spark AI - Configuration Files Backup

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

    # Backup docker-compose files and .env files
    ssh "$IP" "tar czf /tmp/configs-$DATE.tar.gz \
        /opt/*/docker-compose.yml \
        /opt/*/.env \
        /home/*/.env \
        /etc/systemd/system/*.service \
        2>/dev/null || true"

    scp "$IP:/tmp/configs-$DATE.tar.gz" "$BACKUP_DIR/$NAME-configs-$DATE.tar.gz" 2>> "$LOG_FILE"
    ssh "$IP" "rm /tmp/configs-$DATE.tar.gz"
done

# Cleanup old backups (keep last 30 days)
find "$BACKUP_DIR" -name "*-configs-*.tar.gz" -mtime +30 -delete

echo "[$(date)] Configuration backup completed" >> "$LOG_FILE"
EOFCFG

ssh "$NAS_USER@$NAS_IP" "sudo chmod +x /usr/local/bin/prime-spark-backups/backup-configs.sh"
echo "✓ Configuration backup script deployed"
echo ""

# Create symlinks for easier access
echo "Creating symlinks..."
ssh "$NAS_USER@$NAS_IP" "sudo ln -sf /usr/local/bin/prime-spark-backups/backup-databases.sh /usr/local/bin/backup-databases"
ssh "$NAS_USER@$NAS_IP" "sudo ln -sf /usr/local/bin/prime-spark-backups/backup-configs.sh /usr/local/bin/backup-configs"
echo "✓ Symlinks created"
echo ""

# Set up SSH keys for password-less backups (if not already done)
echo "Setting up SSH keys for password-less backups..."
echo "NOTE: You'll need to run ssh-copy-id manually for each node if not already done"
echo ""
echo "Run these commands on the NAS:"
for node in "100.119.209.90" "100.89.173.82" "100.77.229.6" "100.67.42.36" "100.109.171.59"; do
    echo "  ssh-copy-id $node"
done
echo ""

# Schedule backups with cron
echo "Setting up cron jobs..."
read -p "Do you want to schedule automated backups? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    ssh "$NAS_USER@$NAS_IP" "sudo crontab -l 2>/dev/null || true" > /tmp/nas-crontab

    # Add backup jobs if not already there
    if ! grep -q "prime-spark-backups" /tmp/nas-crontab; then
        cat >> /tmp/nas-crontab << 'EOFCRON'

# Prime Spark AI Backup Schedule
# Databases - Daily at 3 AM
0 3 * * * /usr/local/bin/prime-spark-backups/backup-databases.sh

# Configs - Weekly on Sunday at 4 AM
0 4 * * 0 /usr/local/bin/prime-spark-backups/backup-configs.sh
EOFCRON

        cat /tmp/nas-crontab | ssh "$NAS_USER@$NAS_IP" "sudo crontab -"
        echo "✓ Cron jobs scheduled"
    else
        echo "Cron jobs already configured"
    fi
    rm /tmp/nas-crontab
fi

echo ""
echo "======================================"
echo "Backup Scripts Deployed Successfully!"
echo "======================================"
echo ""
echo "Scripts installed:"
echo "  /usr/local/bin/backup-databases"
echo "  /usr/local/bin/backup-configs"
echo ""
echo "Backup schedule:"
echo "  - Databases: Daily at 3:00 AM"
echo "  - Configs: Weekly on Sunday at 4:00 AM"
echo ""
echo "Backup locations:"
echo "  - Databases: /mnt/nas/backups/databases/"
echo "  - Configs: /mnt/nas/backups/configs/"
echo ""
echo "Test backups manually with:"
echo "  ssh $NAS_USER@$NAS_IP 'sudo /usr/local/bin/backup-databases'"
echo "  ssh $NAS_USER@$NAS_IP 'sudo /usr/local/bin/backup-configs'"
echo ""
echo "View logs:"
echo "  ssh $NAS_USER@$NAS_IP 'sudo tail -f /var/log/prime-spark-backups.log'"
