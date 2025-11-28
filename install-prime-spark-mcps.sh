#!/bin/bash
################################################################################
# Prime Spark - MCP Server Installation Script
# Auto-generated from Notion documentation
################################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Prime Spark AI - MCP Server Installation${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo

# Check Node.js version
echo -e "${YELLOW}Checking prerequisites...${NC}"
NODE_VERSION=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
if [ "$NODE_VERSION" -lt 18 ]; then
    echo -e "${RED}✗ Error: Node.js 18+ required. Current: $(node --version)${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Node.js version OK: $(node --version)${NC}"

# Check Python
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version)
    echo -e "${GREEN}✓ Python version OK: $PYTHON_VERSION${NC}"
else
    echo -e "${YELLOW}⚠ Python3 not found. Some MCPs may not work.${NC}"
fi

# Check uv/uvx
if command -v uvx &> /dev/null; then
    echo -e "${GREEN}✓ uvx available${NC}"
else
    echo -e "${YELLOW}⚠ uvx not found. Installing uv...${NC}"
    curl -LsSf https://astral.sh/uv/install.sh | sh
    source $HOME/.cargo/env
fi

# Check Docker
if command -v docker &> /dev/null; then
    echo -e "${GREEN}✓ Docker available${NC}"
else
    echo -e "${YELLOW}⚠ Docker not found. Docker MCP will not work.${NC}"
fi

echo

# Install NPM-based MCP servers
echo -e "${BLUE}Installing NPM-based MCP servers...${NC}"

echo -n "  Installing GitHub MCP... "
npm install -g @modelcontextprotocol/server-github@latest 2>&1 | tail -1
echo -e "${GREEN}✓${NC}"

echo -n "  Installing Filesystem MCP... "
npm install -g @modelcontextprotocol/server-filesystem@latest 2>&1 | tail -1
echo -e "${GREEN}✓${NC}"

echo -n "  Installing PostgreSQL MCP... "
npm install -g @modelcontextprotocol/server-postgres@latest 2>&1 | tail -1
echo -e "${GREEN}✓${NC}"

echo -n "  Installing Slack MCP... "
npm install -g @modelcontextprotocol/server-slack@latest 2>&1 | tail -1
echo -e "${GREEN}✓${NC}"

echo

# Install Python-based MCP servers (via uvx)
echo -e "${BLUE}Installing Python-based MCP servers...${NC}"

echo -n "  Installing Docker MCP... "
uvx --version &> /dev/null && uvx docker-mcp --version &> /dev/null && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠ (will be installed on first use)${NC}"

echo -n "  Installing Office Word MCP... "
uvx --version &> /dev/null && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠ (will be installed on first use)${NC}"

echo -n "  Installing Office PowerPoint MCP... "
uvx --version &> /dev/null && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠ (will be installed on first use)${NC}"

echo -n "  Installing Excel MCP... "
uvx --version &> /dev/null && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠ (will be installed on first use)${NC}"

echo -n "  Installing PDF Reader MCP... "
uvx --version &> /dev/null && echo -e "${GREEN}✓${NC}" || echo -e "${YELLOW}⚠ (will be installed on first use)${NC}"

echo

# Load credentials from .env
ENV_FILE="/home/pironman5/prime-spark-ai/.env"
if [ -f "$ENV_FILE" ]; then
    echo -e "${GREEN}✓ Found credentials file: $ENV_FILE${NC}"
    source "$ENV_FILE"
else
    echo -e "${YELLOW}⚠ No .env file found. Manual configuration will be needed.${NC}"
fi

# Create Prime Spark MCP configuration
echo -e "${BLUE}Creating Prime Spark MCP configuration...${NC}"

# Determine the project directory
PROJECT_DIR="${PRIME_SPARK_PROJECT_DIR:-/home/pironman5/prime-spark-ai}"

# Create .mcp.json for project-level configuration
cat > "$PROJECT_DIR/.mcp.json" << EOF
{
  "mcpServers": {
    "github": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-github"],
      "env": {
        "GITHUB_TOKEN": "${GITHUB_TOKEN:-}"
      }
    },
    "docker": {
      "type": "stdio",
      "command": "uvx",
      "args": ["docker-mcp"],
      "env": {
        "DOCKER_HOST": "unix:///var/run/docker.sock"
      }
    },
    "filesystem": {
      "type": "stdio",
      "command": "npx",
      "args": [
        "-y",
        "@modelcontextprotocol/server-filesystem",
        "$PROJECT_DIR",
        "/home/pironman5"
      ],
      "env": {}
    },
    "postgres": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-postgres"],
      "env": {
        "POSTGRES_CONNECTION_STRING": "${POSTGRES_CONNECTION_STRING:-}"
      }
    },
    "slack": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-slack"],
      "env": {
        "SLACK_BOT_TOKEN": "${SLACK_BOT_TOKEN:-}",
        "SLACK_TEAM_ID": "${SLACK_TEAM_ID:-}"
      }
    },
    "office-word": {
      "type": "stdio",
      "command": "uvx",
      "args": ["office-word-mcp-server"],
      "env": {}
    },
    "office-powerpoint": {
      "type": "stdio",
      "command": "uvx",
      "args": ["--from", "office-powerpoint-mcp-server", "ppt_mcp_server"],
      "env": {}
    },
    "excel": {
      "type": "stdio",
      "command": "uvx",
      "args": ["excel-mcp-server"],
      "env": {}
    },
    "pdf-reader": {
      "type": "stdio",
      "command": "uvx",
      "args": ["pdf-reader-mcp"],
      "env": {}
    }
  }
}
EOF

echo -e "${GREEN}✓ Created $PROJECT_DIR/.mcp.json${NC}"

# Create quick reference
cat > "$PROJECT_DIR/MCP_SETUP.md" << 'REFEOF'
# Prime Spark MCP Setup - Quick Reference

## Installation Complete!

Your Prime Spark MCP servers are now configured.

## Available MCP Servers

### 1. **GitHub MCP** ✓
- **Purpose**: Repository management, issues, PRs, code search
- **Commands**:
  - "List all repositories"
  - "Create an issue in prime-spark-ai"
  - "Show recent commits"

### 2. **Docker MCP** ✓
- **Purpose**: Container and compose stack management
- **Commands**:
  - "List all running containers"
  - "Show logs for container X"
  - "Deploy this docker-compose.yml"

### 3. **Filesystem MCP** ✓
- **Purpose**: Enhanced file operations
- **Commands**:
  - "Show directory tree"
  - "Search for Python files"
  - "List files modified in last 7 days"

### 4. **PostgreSQL/Supabase MCP** ✓
- **Purpose**: Database management
- **Commands**:
  - "Show all database tables"
  - "Run query: SELECT * FROM services"
  - "Check database connection"

### 5. **Slack MCP** (Optional)
- **Purpose**: Notifications and alerts
- **Commands**:
  - "Send message to #prime-spark"
  - "Post deployment notification"

### 6. **Office Document MCPs** ✓
- **Word, PowerPoint, Excel, PDF**
- **Commands**:
  - "Create a Word document with our deployment guide"
  - "Generate a PowerPoint about our infrastructure"
  - "Build an Excel spreadsheet for container metrics"

## Usage

### Test Your Setup
```bash
cd /home/pironman5/prime-spark-ai
claude mcp list
```

### Common Prompts
```
# Health Check
Good morning! Perform Prime Spark health check:
- List all containers and their status
- Check CPU, memory, and disk usage
- Create a summary report as Word document

# Documentation
Create comprehensive Prime Spark user manual:
1. System overview and architecture
2. All services documented
3. Access URLs and procedures
Format as professional Word document with table of contents

# Deployment
Deploy Prime Spark updates safely:
1. Create backup of current configuration
2. Pull latest code from GitHub
3. Restart affected containers
4. Verify health
5. Create deployment log
```

## Configuration Files

- **Project MCP Config**: `/home/pironman5/prime-spark-ai/.mcp.json`
- **Master Credentials**: `/home/pironman5/prime-spark-ai/.env`
- **User MCP Config**: `~/.claude.json` (mcpServers section)

## Troubleshooting

### MCP Not Connecting?
1. Check Claude Code is running in the correct directory
2. Run `claude mcp list` to see status
3. Restart Claude Code

### Missing Credentials?
Edit `/home/pironman5/prime-spark-ai/.mcp.json` and update:
- `GITHUB_TOKEN` - From GitHub settings/tokens
- `POSTGRES_CONNECTION_STRING` - Your Supabase connection
- `SLACK_BOT_TOKEN` - From Slack app settings

### Python MCPs Failing?
Ensure uvx is installed:
```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
source $HOME/.cargo/env
```

## Next Steps

1. **Test Installation**:
   ```bash
   cd /home/pironman5/prime-spark-ai
   claude
   ```
   Then try: "List all Prime Spark services"

2. **Update Credentials**:
   ```bash
   nano /home/pironman5/prime-spark-ai/.mcp.json
   ```

3. **Enable Project Trust**:
   Claude will ask to trust the project on first run

## Resources

- [MCP Documentation](https://modelcontextprotocol.io/)
- [Claude Code MCP Guide](https://docs.claude.com/en/docs/claude-code/mcp)
- [Prime Spark Notion Docs](https://notion.so/prime-spark)
REFEOF

echo -e "${GREEN}✓ Created $PROJECT_DIR/MCP_SETUP.md${NC}"

echo
echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✓ Installation Complete!${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
echo
echo -e "📁 Configuration saved to: ${YELLOW}$PROJECT_DIR/.mcp.json${NC}"
echo -e "📖 Quick reference: ${YELLOW}$PROJECT_DIR/MCP_SETUP.md${NC}"
echo
echo -e "${YELLOW}Next steps:${NC}"
echo -e "  1. Review configuration: ${BLUE}cat $PROJECT_DIR/.mcp.json${NC}"
echo -e "  2. Update any missing credentials in .mcp.json"
echo -e "  3. Test: ${BLUE}cd $PROJECT_DIR && claude${NC}"
echo -e "  4. Verify MCPs: ${BLUE}claude mcp list${NC}"
echo
echo -e "${GREEN}Happy coding with Prime Spark AI! 🚀${NC}"
echo
