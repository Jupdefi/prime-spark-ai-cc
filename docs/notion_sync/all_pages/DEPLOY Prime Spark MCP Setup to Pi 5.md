# DEPLOY: Prime Spark MCP Setup to Pi 5

*Synced from Notion*

🔗 [View in Notion](https://notion.so/2a5c730ec2c881d1b792c4d2b57e7d4b)

---

# 🚀 DEPLOYMENT INSTRUCTIONS FOR BRIDGE AGENT

> This page contains deployment commands for your Bridge Agent to execute

## 🎯 Deployment Target

Device:

Raspberry Pi 5 (Local)

Purpose:

Install Prime Spark MCP infrastructure for Claude Code

Status:

⏳ Ready to Deploy

## 📝 Deployment Steps

### Step 1: Prepare Environment

```bash
# Create directories
mkdir -p ~/prime-spark-setup
mkdir -p /root/scripts
cd ~/prime-spark-setup

# Verify prerequisites
node --version  # Should be 18+
docker --version  # Should be running
which claude-code  # Should exist
```

### Step 2: Create Installer Script

```bash
cat > install-prime-spark-mcps.sh << 'INSTALLER'
#!/bin/bash
set -e

echo "Prime Spark - MCP Installation"

# Check Node.js version
NODE_VERSION=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
if [ "$NODE_VERSION" -lt 18 ]; then
    echo "Error: Node.js 18+ required. Current: $(node --version)"
    exit 1
fi

echo "✓ Node.js version OK"

# Create config directory
mkdir -p ~/.config/claude-code
echo "✓ Config directory created"

# Install MCP servers
echo "Installing MCP servers..."
npm install -g @modelcontextprotocol/server-docker 2>&1 | tail -1
echo "✓ Docker MCP installed"

npm install -g @modelcontextprotocol/server-github 2>&1 | tail -1
echo "✓ GitHub MCP installed"

npm install -g @modelcontextprotocol/server-filesystem 2>&1 | tail -1
echo "✓ Filesystem MCP installed"

npm install -g @modelcontextprotocol/server-postgres 2>&1 | tail -1
echo "✓ PostgreSQL MCP installed"

npm install -g @modelcontextprotocol/server-slack 2>&1 | tail -1
echo "✓ Slack MCP installed"

# Create configuration
cat > ~/.config/claude-code/mcp.json << 'EOF'
{
  "mcpServers": {
    "docker": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-docker"],
      "env": {"DOCKER_HOST": "unix:///var/run/docker.sock"}
    },
    "github": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-github"],
      "env": {"GITHUB_TOKEN": "REPLACE_WITH_YOUR_GITHUB_TOKEN"}
    },
    "filesystem": {
      "command": "npx",
      "args": [
        "-y",
        "@modelcontextprotocol/server-filesystem",
        "/root/infrastructure",
        "/root/supabase-stack",
        "/root/ai-workbench",
        "/root/prime-spark-live"
      ]
    },
    "postgres": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-postgres"],
      "env": {"POSTGRES_CONNECTION_STRING": "REPLACE_WITH_YOUR_POSTGRES_STRING"}
    },
    
```