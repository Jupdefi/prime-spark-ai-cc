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
