# Prime Spark - Claude Code Setup & MCPs

*Synced from Notion*

🔗 [View in Notion](https://notion.so/2a5c730ec2c8816d8526c17f0c84e8c1)

---

# 🚀 Prime Spark - Complete Claude Code Setup

> Deploy this to your local Claude Code using your Bridge Agent

## 📦 What This Contains

Complete setup package for Prime Spark infrastructure management:

• ✅ All Skills (docx, pptx, xlsx, pdf) - Built-in

• ✅ 6 MCP Servers (Docker, GitHub, Filesystem, PostgreSQL, Slack, Custom)

• ✅ 100+ Ready-to-use prompts

• ✅ Automation workflows

• ✅ CI/CD pipeline

• ✅ Security hardening

• ✅ Monitoring setup

## 🎯 Quick Start for Bridge Agent Deployment

### Step 1: Download Files

These 13 files need to be deployed to your Pi 5:

1. install-prime-spark-mcps.sh

1. - Main installer

1. prime-spark-mcp.js

1. - Custom MCP server

1. prime-spark-workflows.sh

1. - Automation scripts

1. Configuration files and documentation

### Step 2: Installation Command

Once files are on your Pi, run:

```bash
cd ~/prime-spark-setup
chmod +x install-prime-spark-mcps.sh
./install-prime-spark-mcps.sh
```

### Step 3: Configure Credentials

```bash
nano ~/.config/claude-code/mcp.json
```

Add:

• GitHub Token: [Get from

• https://github.com/settings/tokens

• ]

• PostgreSQL Connection: [Your Supabase connection string]

• Slack Webhook: [Optional]

### Step 4: Test Installation

```bash
claude-code
```

Test with:

```javascript
> List all Prime Spark services
> Show contents of /root/prime-spark-live/
> Create a test Word document
```

## 📚 Skills Available (Built-in)

No installation needed - these are already in Claude Code:

### docx - Word Documents

• User manuals

• Technical documentation

• Reports and proposals

### pptx - Presentations

• Infrastructure overviews

• Stakeholder updates

• Training materials

### xlsx - Spreadsheets

• Container inventories

• Resource tracking

• Metrics and analytics

### pdf - PDF Generation

• Professional reports

• Deployment guides

• Documentation exports

## 🔌 MCP Servers (Auto-Installed)

### 1. Docker MCP

Purpose:

Manage your 29+ containers

Example Commands:

```javascript
> List all running containers
> Show logs for supabase-kong
> Restart ollama-webui container
> Monitor resource usage for all containers
```

### 2. GitHub MCP

Purpose:

Version control and CI/CD

Example Commands:

```javascript
> Push latest Prime Spark code to GitHub
> Create issue: "Add health monitoring"
> List all repositories
> Show recent commits
```

### 3. Filesystem MCP

Purpose:

File operations on your Pi and VPS

Example Commands:

```javascript
> Show contents of /root/prime-spark-live/
> Read server.js file
> Search for docker-compose files
> Backup configuration files
```

### 4. PostgreSQL MCP

Purpose:

Supabase database management

Example Commands:

```javascript
> Show all database tables
> Run query: SELECT * FROM services
> Check database connection status
> Optimize slow queries
```

### 5. Slack MCP

Purpose:

Notifications and alerts

Example Commands:

```javascript
> Send deployment notification to #prime-spark
> Alert when CPU exceeds 80%
> Post status update
```

### 6. Prime Spark Custom MCP

Purpose:

Direct dashboard control

Example Commands:

```javascript
> Get Prime Spark dashboard statistics
> Start ai-workbench service group
> Stop supabase-stack temporarily
> Restart nginx container
```

## 💡 Common Use Cases

### Morning Health Check

```javascript
Good morning! Perform Prime Spark health check:
- List all 29+ containers and their status
- Check CPU, memory, and disk usage
- Verify dashboard accessibility at http://46.202.194.118:9999
- Identify any stopped or unhealthy containers
- Create a summary report as Word document
```

### Deploy Updates Safely

```javascript
Deploy Prime Spark updates safely:
1. Create backup of current configuration
2. Pull latest code from GitHub
3. Restart affected containers
4. Wait 30 seconds and verify health
5. Create deployment log
6. If anything fails, rollback to backup
```

### Create Documentation

```javascript
Create comprehensive Prime Spark user manual:
1. System overview and architecture
2. All 29+ services documented
3. Access URLs and procedures  
4. Common operations
5. Troubleshooting guide
Format as professional Word document with table of contents
```

### Troubleshoot Issues

```javascript
supabase-kong container is down. Please investigate:
1. Check container logs for errors
2. Verify dependencies are running
3. Check resource usage
4. Review recent changes
5. Attempt restart with monitoring
6. Document findings and solution
```

### Generate Reports

```javascript
Generate Prime Spark weekly report:
1. Container uptime statistics
2. Resource usage trends
3. Top 10 containers by CPU/memory
4. Restart incidents
5. Recommendations
Create as PowerPoint presentation
```

## 🗂️ Your Infrastructure

### VPS Details

• Host:

• 46.202.194.118

• Dashboard:

• http://46.202.194.118:9999

• Containers:

• 29+ active services

### Directory Structure

```javascript
/root/
├── infrastructure/     # Core services
├── supabase-stack/    # Database & auth
├── ai-workbench/      # AI services
├── control-panel/     # Dashboard
└── scripts/           # Automation
```

### Service Groups

Infrastructure Stack:

• nginx (reverse proxy)