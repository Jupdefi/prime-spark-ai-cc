# Prime Spark AI - Agent Team Guide

**Your AI Dream Team for Maximum Productivity**

---

## 🤖 Your Specialized Agents

### 1. **@prime-architect** (Sonnet)
**When to use:** Planning new services, reviewing architecture, making design decisions

**Example:**
```
@prime-architect I want to add a new caching layer for AI responses. 
Should I use Redis on PC1 or deploy a new instance on Pi5?
```

**Strengths:**
- System design reviews
- Service placement recommendations
- Performance architecture
- Scalability planning

---

### 2. **@prime-deployer** (Sonnet)
**When to use:** Deploying services, creating docker-compose files, managing updates

**Example:**
```
@prime-deployer Deploy the new voice-cloning service to PrimeCore3. 
It needs GPU access and should integrate with existing Voice Studio.
```

**Strengths:**
- Zero-downtime deployments
- Docker expertise
- Multi-node orchestration
- Rollback procedures

---

### 3. **@prime-sre** (Haiku - Fast!)
**When to use:** Troubleshooting, monitoring, urgent issues, health checks

**Example:**
```
@prime-sre Voice Studio on PC3 is returning 500 errors. 
Investigate and fix ASAP.
```

**Strengths:**
- Fast incident response
- Log analysis
- Resource optimization
- Quick diagnostics

---

### 4. **@prime-security** (Sonnet)
**When to use:** Security reviews, credential management, vulnerability checks

**Example:**
```
@prime-security Review the new API endpoints for security issues 
and recommend authentication strategy.
```

**Strengths:**
- Security audits
- Credential rotation
- Container security
- Access control

---

### 5. **@prime-data** (Sonnet)
**When to use:** Database work, data pipelines, analytics, backups

**Example:**
```
@prime-data Create a data pipeline that syncs Notion updates 
to our Supabase analytics database.
```

**Strengths:**
- Database optimization
- ETL pipelines
- Backup strategies
- Query optimization

---

## 🚀 Productivity Workflows

### Workflow 1: Deploying a New Service

**Team approach:**
```bash
# Step 1: Design review
@prime-architect I want to add real-time chat using WebSockets. 
Which node should host it?

# Step 2: Security check
@prime-security What security considerations for WebSocket service?

# Step 3: Deploy
@prime-deployer Deploy WebSocket service to recommended node with 
security measures applied.

# Step 4: Monitor
@prime-sre Set up monitoring for the new WebSocket service.
```

---

### Workflow 2: Troubleshooting an Issue

**Fast incident response:**
```bash
# Immediate response (use Haiku for speed)
@prime-sre Supabase is down on PC2. Investigate now!

# If database issue
@prime-data Check database integrity and recent queries.

# If security incident
@prime-security Audit recent access logs for suspicious activity.
```

---

### Workflow 3: Planning a Major Feature

**Structured approach:**
```bash
# Step 1: Brainstorm
/superpowers:brainstorm
# Discuss feature requirements

# Step 2: Write implementation plan
/superpowers:write-plan

# Step 3: Architecture review
@prime-architect Review this plan for the new AI agent orchestration system.

# Step 4: Execute with sub-agents
/superpowers:execute-plan
# Or: /superpowers:subagent-driven-development
```

---

## 💡 Built-in Specialized Agents

These are available via Task tool:

### **Backend Development**
- `backend-architect` - API design, microservices
- `fastapi-pro` - FastAPI optimization
- `python-pro` - Python best practices
- `nodejs-backend-patterns` - Node.js APIs

### **Infrastructure**
- `deployment-engineer` - CI/CD, Docker, Kubernetes
- `performance-engineer` - Performance optimization
- `security-auditor` - DevSecOps, compliance

### **AI/ML**
- `ml-engineer` - ML pipelines, model deployment

### **Testing & Quality**
- `test-automator` - Test automation
- `tdd-orchestrator` - Test-driven development
- `debugger` - Debugging specialist

**How to use:**
```
I need help optimizing this FastAPI endpoint for performance.
[Claude will invoke fastapi-pro agent automatically]
```

---

## 🦸 Superpowers Skills

### Development Workflow Skills

**1. /superpowers:brainstorming**
- Refine ideas before coding
- Explore alternatives
- Validate approach

**2. /superpowers:writing-plans**
- Create detailed implementation plans
- Break down complex features
- Document step-by-step

**3. /superpowers:executing-plans**
- Execute plans in controlled batches
- Review checkpoints
- Maintain quality

**4. /superpowers:subagent-driven-development**
- Dispatch agents for independent tasks
- Code review between tasks
- Fast iteration

### Quality & Testing Skills

**5. /superpowers:test-driven-development**
- Write tests first
- Red-Green-Refactor cycle
- Ensure test validity

**6. /superpowers:systematic-debugging**
- Root cause investigation
- Pattern analysis
- Hypothesis testing

**7. /superpowers:verification-before-completion**
- Verify before claiming done
- Run tests
- Confirm output

### Code Review Skills

**8. /superpowers:requesting-code-review**
- Review implementation
- Verify requirements
- Quality gates

**9. /superpowers:receiving-code-review**
- Handle feedback
- Verify suggestions
- Avoid blind implementation

### Infrastructure Skills

**10. /superpowers:using-git-worktrees**
- Isolated development
- Feature branches
- Safe experimentation

**11. /superpowers:finishing-a-development-branch**
- Complete work
- Merge decisions
- Cleanup

---

## 🎯 Recommended Workflows by Task Type

### New Feature Development
```bash
1. /superpowers:brainstorming
2. @prime-architect (design review)
3. /superpowers:writing-plans
4. @prime-security (security review)
5. /superpowers:test-driven-development
6. /superpowers:executing-plans
7. @prime-deployer (deployment)
8. @prime-sre (monitoring setup)
```

### Bug Fix
```bash
1. @prime-sre (investigate issue)
2. /superpowers:systematic-debugging
3. /superpowers:root-cause-tracing
4. /superpowers:test-driven-development (reproduce bug)
5. Fix + verify
6. /superpowers:verification-before-completion
```

### Database Changes
```bash
1. @prime-data (plan schema changes)
2. @prime-architect (review data model)
3. prime-backup databases --compress
4. @prime-data (execute migration)
5. @prime-sre (monitor performance)
```

### Security Audit
```bash
1. @prime-security (full audit)
2. /sast-configuration (static analysis)
3. @prime-architect (review findings)
4. @prime-deployer (apply fixes)
```

### Performance Optimization
```bash
1. @prime-sre (identify bottlenecks)
2. @prime-architect (review system design)
3. @prime-data (optimize queries if DB)
4. performance-engineer agent (via Task tool)
5. @prime-sre (verify improvements)
```

---

## 🔥 Power User Tips

### Parallel Agent Dispatch
```bash
# Investigate multiple issues simultaneously
@prime-sre Check Voice Studio on PC3
@prime-data Analyze slow queries on Supabase
@prime-security Audit recent API access

# Or use superpowers
/superpowers:dispatching-parallel-agents
```

### Agent Model Selection
- Use **Haiku** for @prime-sre when speed matters
- Use **Sonnet** for architecture, security, complex tasks
- Use **Opus** for critical decisions (if available)

### Combining Skills and Agents
```bash
# Start with skill
/superpowers:brainstorming

# Then validate with agent
@prime-architect Review this approach

# Execute with another skill
/superpowers:subagent-driven-development
```

---

## 📊 Agent Response Time Guide

**Haiku (Fast - 2-5s):**
- @prime-sre for urgent issues
- Quick health checks
- Log analysis
- Simple troubleshooting

**Sonnet (Balanced - 5-15s):**
- @prime-architect for design
- @prime-deployer for deployments
- @prime-security for audits
- @prime-data for database work

**Opus (Thorough - 15-30s):**
- Critical architecture decisions
- Complex security reviews
- Major system redesigns

---

## 🎓 Training Your Team

### Week 1: Learn the Basics
- Use @prime-sre for daily health checks
- Deploy one service with @prime-deployer
- Run /superpowers:brainstorming once

### Week 2: Advanced Workflows
- Complete one feature with /superpowers:writing-plans
- Execute with /superpowers:subagent-driven-development
- Security audit with @prime-security

### Week 3: Master Coordination
- Run parallel agents for complex tasks
- Combine skills and agents
- Optimize your personal workflow

---

## 🚨 Emergency Response Team

**Critical incident:**
```bash
@prime-sre [Immediate investigation - Haiku for speed]
@prime-security [Check for security breach]
@prime-data [Verify data integrity]
prime-backup full --compress [Emergency backup]
```

---

**Remember:**
- Match agent to task
- Use Haiku for speed, Sonnet for quality
- Combine agents for complex workflows
- Leverage superpowers skills
- Always verify before deploying to production

**Your AI Dream Team is Ready! 🚀**
