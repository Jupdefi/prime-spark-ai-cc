#!/bin/bash
# Prime Spark AI - Deploy Portainer Agent on NAS
# This script deploys the Portainer agent on the NAS and prepares it for centralized management

set -e

NAS_IP="100.101.179.98"
NAS_USER="naspi"
NAS_LOCAL_IP="192.168.1.49"

echo "======================================"
echo "Prime Spark AI - NAS Portainer Agent"
echo "======================================"
echo ""
echo "Deploying Portainer agent on NAS..."
echo "NAS IP (Tailscale): $NAS_IP"
echo "NAS IP (Local): $NAS_LOCAL_IP"
echo ""

# Check if we can reach the NAS
echo "Checking NAS connectivity..."
if ! ping -c 1 "$NAS_IP" &> /dev/null; then
    echo "ERROR: Cannot reach NAS at $NAS_IP"
    echo "Please ensure:"
    echo "  1. NAS is powered on"
    echo "  2. Tailscale is running on NAS"
    echo "  3. You can SSH to the NAS"
    exit 1
fi

echo "✓ NAS is reachable"
echo ""

# Test SSH access
echo "Testing SSH access..."
if ! ssh -o ConnectTimeout=5 "$NAS_USER@$NAS_IP" "echo 'SSH connection successful'" &> /dev/null; then
    echo "ERROR: Cannot SSH to NAS"
    echo "Please ensure:"
    echo "  1. SSH is enabled on the NAS"
    echo "  2. You have the correct credentials"
    echo "  3. SSH keys are set up (recommended)"
    echo ""
    echo "To set up SSH keys, run:"
    echo "  ssh-copy-id $NAS_USER@$NAS_IP"
    exit 1
fi

echo "✓ SSH access verified"
echo ""

# Stop and remove existing Portainer (if any)
echo "Checking for existing Portainer installation..."
if ssh "$NAS_USER@$NAS_IP" "docker ps -a | grep -q portainer" 2>/dev/null; then
    echo "Found existing Portainer installation"
    read -p "Do you want to remove it and deploy the agent? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Stopping and removing existing Portainer..."
        ssh "$NAS_USER@$NAS_IP" "docker stop portainer 2>/dev/null || true"
        ssh "$NAS_USER@$NAS_IP" "docker rm portainer 2>/dev/null || true"
        echo "✓ Existing Portainer removed"
    else
        echo "Aborting deployment"
        exit 0
    fi
fi

echo ""
echo "Deploying Portainer agent..."

# Deploy the agent
ssh "$NAS_USER@$NAS_IP" "docker run -d \
  --name portainer-agent \
  --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v /var/lib/docker/volumes:/var/lib/docker/volumes \
  -p 9001:9001 \
  portainer/agent:latest"

echo ""
echo "Waiting for agent to start..."
sleep 5

# Verify the agent is running
if ssh "$NAS_USER@$NAS_IP" "docker ps | grep -q portainer-agent"; then
    echo "✓ Portainer agent is running"
else
    echo "ERROR: Portainer agent failed to start"
    echo "Check logs with:"
    echo "  ssh $NAS_USER@$NAS_IP 'docker logs portainer-agent'"
    exit 1
fi

# Test the agent endpoint
echo ""
echo "Testing agent endpoint..."
if curl -s -o /dev/null -w "%{http_code}" "http://$NAS_IP:9001" | grep -q "200\|403"; then
    echo "✓ Agent endpoint is responding"
else
    echo "WARNING: Agent endpoint not responding yet"
    echo "This might take a few more seconds"
fi

echo ""
echo "======================================"
echo "Portainer Agent Deployed Successfully!"
echo "======================================"
echo ""
echo "Next steps:"
echo ""
echo "1. Access Portainer on primecore1:"
echo "   http://100.119.209.90:9001"
echo "   or http://141.136.35.51:9001"
echo ""
echo "2. Add the NAS as a new environment:"
echo "   - Navigate to: Environments → Add environment"
echo "   - Select: Docker Standalone → Agent"
echo "   - Name: NAS - Storage Hub"
echo "   - Environment URL: 100.101.179.98:9001"
echo "   - Public IP: (leave blank)"
echo "   - Click: Add environment"
echo ""
echo "3. Verify the endpoint appears in your Portainer dashboard"
echo ""
echo "The NAS is now ready for centralized management!"
