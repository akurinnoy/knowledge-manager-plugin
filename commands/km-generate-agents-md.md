---
description: Generate AGENTS.md table of contents for AI agents
---

# Generate AGENTS.md for Knowledge Base

I'll help you create an AGENTS.md file that provides a curated table of contents for AI agents to understand what knowledge is available in this repository.

## Step 1: Detect Project and Scope

First, let me detect the repository and available knowledge scopes:

```bash
# Source the resolution library
source "${CLAUDE_PLUGIN_ROOT}/hooks/lib/resolve-knowledge-base.sh"

# Detect project
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || echo "")
if [ -z "$GIT_ROOT" ]; then
    echo "Error: Not in a git repository"
    exit 1
fi

PROJECT=$(basename "$GIT_ROOT")

# Check for --scope flag in args
SCOPE_ARG="{{args}}"
if [[ "$SCOPE_ARG" == *"--scope=user"* ]]; then
    TARGET_SCOPE="user"
elif [[ "$SCOPE_ARG" == *"--scope=project"* ]]; then
    TARGET_SCOPE="project"
else
    # Interactive: ask user which scope
    TARGET_SCOPE=""
fi

# Get both available scopes
PROJECT_SCOPE=$(get_project_scope_location "$GIT_ROOT")
USER_SCOPE=$(get_user_scope_location "$PROJECT")
```

## Step 2: Select Target Scope

If `--scope` flag not provided, I'll ask which scope to generate AGENTS.md for:

- **user** - Personal knowledge (generates `~/.claude/knowledge/repos/[repo]/AGENTS.md`)
- **project** - Team knowledge (generates `<git-root>/.knowledge/AGENTS.md`)

If both scopes exist and both have knowledge, I can optionally generate AGENTS.md for both.

## Step 3: Scan Knowledge Entries

I'll scan all knowledge files in the target scope:

```bash
TARGET_DIR="[determined from scope selection]"

# Find all knowledge files
DECISIONS=$(find "$TARGET_DIR/decisions" -name "*.md" -type f 2>/dev/null | sort)
ISSUES=$(find "$TARGET_DIR/issues" -name "*.md" -type f 2>/dev/null | sort)
PATTERNS=$(find "$TARGET_DIR/patterns" -name "*.md" -type f 2>/dev/null | sort)

DECISION_COUNT=$(echo "$DECISIONS" | grep -c . || echo "0")
ISSUE_COUNT=$(echo "$ISSUES" | grep -c . || echo "0")
PATTERN_COUNT=$(echo "$PATTERNS" | grep -c . || echo "0")
```

## Step 4: Extract Key Information

For each knowledge entry, I'll:

1. **Read the full file** using the Read tool
2. **Extract key sections**:
   - For decisions: Title, Date, Status, Decision Outcome, Rationale, Consequences
   - For issues: Title, Date, Problem Description, Root Cause, Solution, Prevention
   - For patterns: Title, Intent, When to Use, Example
3. **Summarize** into 1-2 sentences for "Quick Summary"
4. **Extract key points** (3-5 bullets maximum)
5. **Generate comprehensive "When to reference"** section using these guidelines:

### Guidelines for "When to reference" Section

This is CRITICAL - a good "When to reference" section helps AI agents recognize when to apply this knowledge. Think broadly:

**Include 3 types of triggers**:

1. **Direct triggers** - Obvious use cases explicitly mentioned in the content
   - Example: If pattern is about "database migrations", include "implementing database migrations"

2. **Related/adjacent triggers** - Connected activities that would benefit from this knowledge
   - Example: If pattern is about "local development workflow", include "running tests", "debugging", "building", "deploying"
   - Think: "What else would someone doing this activity also be doing?"

3. **Question/command triggers** - Specific questions or commands that should invoke this knowledge
   - Example: If pattern describes a `dwo-dev-workflow` tool, include "running e2e tests", "running unit tests", "building the operator"
   - Think: "What questions or commands would lead someone to need this knowledge?"

**Format**: Write 2-3 scenarios covering different trigger types, separated by commas or "or"

**Examples of GOOD "When to reference" sections**:

✅ Pattern about development workflow tool:
> "When running tests (unit, integration, e2e), building or deploying the operator locally, debugging operator behavior, setting up development environment, or executing any local development tasks"

✅ Decision about database choice:
> "When designing database schemas, implementing data migrations, choosing storage engines for new features, evaluating NoSQL alternatives, or troubleshooting query performance"

✅ Pattern about reconciliation model:
> "When implementing new controllers, debugging reconciliation loops, optimizing performance, experiencing cache-related issues, or reviewing controller code for best practices"

**Examples of BAD "When to reference" sections** (too narrow):

❌ "When setting up local dev environment"
   - Missing: running tests, building, deploying, debugging

❌ "When implementing database migrations"
   - Missing: schema design, choosing storage, evaluating alternatives

**Strategy**: After reading the knowledge entry, ask yourself:
- What tasks would use this knowledge?
- What commands would someone run?
- What questions would someone ask?
- What related activities connect to this topic?

Include ALL of these in the "When to reference" section.

### Guidelines for Keywords Section

**CRITICAL**: Generate a comprehensive, comma-separated list of keywords that would help AI agents match this knowledge to user queries.

**What to include**:

1. **Technology names**: Specific tools, libraries, frameworks, languages mentioned
   - Example: PostgreSQL, Redis, React, Python, Kubernetes

2. **Action verbs**: What someone would DO that relates to this knowledge
   - Example: testing, building, deploying, debugging, running, migrating, implementing

3. **Command names**: Specific commands or tools mentioned in the content
   - Example: make, docker, kubectl, npm, pytest, dwo-dev-workflow

4. **Problem symptoms**: Error messages, symptoms, or issues addressed
   - Example: "memory leak", "connection refused", "timeout", "crash"

5. **Domain concepts**: Technical concepts or patterns discussed
   - Example: reconciliation, caching, authentication, routing, validation

6. **Related activities**: Adjacent tasks that would benefit from this knowledge
   - Example: If pattern is about "database migrations", include: schema, tables, indexes, ALTER, DDL

**Format**: Lowercase, comma-separated, 8-15 keywords per entry

**Examples of GOOD keyword lists**:

✅ Pattern about development workflow tool:
> testing, e2e, unit, integration, build, deploy, debug, local, development, make, commands, workflow, dwo-dev-workflow

✅ Decision about database choice:
> postgresql, database, schema, migration, sql, jsonb, acid, nosql, mongodb, storage, queries, performance

✅ Pattern about reconciliation:
> reconciliation, controller, kubernetes, caching, client, performance, reads, updates, fresh, cached

**Examples of BAD keyword lists** (too narrow):

❌ "database, postgresql"
   - Missing: schema, migration, sql, queries, performance, etc.

❌ "development, workflow"
   - Missing: testing, building, deploying, commands, tool names

**Strategy**: After reading the content, extract:
- All proper nouns (technology/tool names)
- All action verbs
- All command names mentioned
- All problem types addressed
- All related concepts

Include ALL of these as keywords.

## Step 5: Generate AGENTS.md Structure

I'll create the AGENTS.md file following this structure:

```markdown
# Knowledge Base for [Repository Name]

> **⚠️ CRITICAL INSTRUCTION FOR AI AGENTS**: Before answering ANY question about
> building, testing, deploying, debugging, running commands, or implementing features
> for this project, you MUST check if a relevant decision, issue, or pattern exists
> in this knowledge base. The "Keywords" and "When to reference" sections will help
> you identify relevant entries. Do NOT suggest generic solutions (like `make` commands)
> without first consulting this knowledge base.

## Overview
[2-3 sentence overview of what knowledge is documented]

**Total Knowledge Loaded**: [N] entries ([X] decision + [Y] issue + [Z] patterns)

## Architectural Decisions ([N] total)

[For each decision, generate entry with:
 - Title, Status, Date
 - File path
 - **Keywords** (8-15 comma-separated keywords)
 - Quick Summary (1-2 sentences)
 - Key Points (3-5 bullets)
 - When to reference (comprehensive with 3 trigger types)]

## Issue Resolutions ([N] total)

[For each issue, generate entry with Keywords field]

## Common Patterns ([N] total)

[For each pattern, generate entry with Keywords field]

## Cross-Repository References

[Check for .km-config.json and list related repos if any]

## How to Use This Knowledge Base

[Standard usage instructions]
```

## Step 6: Review and Customize

After generating the initial AGENTS.md, I'll:

1. **Show you the generated content**
2. **Ask if you want to customize** any summaries or "when to reference" sections
3. **Offer to refine** specific entries if needed

## Step 7: Write AGENTS.md

I'll write the final AGENTS.md file to the appropriate location:

- User scope: `~/.claude/knowledge/repos/[repo-name]/AGENTS.md`
- Project scope: `<git-root>/.knowledge/AGENTS.md`

For project scope, I'll remind you to:
```bash
git add .knowledge/AGENTS.md
git commit -m "Add AGENTS.md knowledge base table of contents"
git push
```

## Example Output

Here's an example entry I'll generate:

```markdown
### Use PostgreSQL for Primary Database (Accepted, 2026-01-14)

**File**: `decisions/2026-01-14-use-postgresql.md`

**Keywords**: postgresql, database, schema, migration, sql, jsonb, acid, nosql, mongodb, storage, queries, performance, transactions, relational

**Quick Summary**: Selected PostgreSQL over MongoDB for its strong ACID guarantees, mature JSON support via jsonb, and better transaction handling for our financial data requirements.

**Key Points**:
- **Chosen option**: PostgreSQL 15 with jsonb for flexible schema
- **Rationale**: Financial data requires ACID transactions; jsonb provides schema flexibility without sacrificing consistency
- **Trade-offs**: Slightly more complex queries than MongoDB; requires careful schema design upfront

**When to reference**: When designing database schemas, implementing data migrations, choosing storage engines for new features, evaluating NoSQL alternatives, troubleshooting query performance, or planning database upgrades
```

Note how this entry helps AI agents:
- **Keywords**: Cover all technologies, actions, and concepts → helps semantic matching
- **When to reference**: Includes direct triggers, related activities, and problem scenarios
- **Combined effect**: AI agents can match "database", "schema", "migration", "sql", "queries" etc. to this knowledge

## Implementation Notes

When this command is invoked, I will:

1. Use Bash to detect repository and scan knowledge files
2. Use Read tool to load each knowledge entry
3. Analyze content and extract key information
4. Generate structured AGENTS.md content
5. Use Write tool to save AGENTS.md to appropriate location
6. Provide git commands if project scope

The generated AGENTS.md will immediately be used by the SessionStart hook in future sessions, providing AI agents with rich context about available knowledge.

## Token Budget Awareness

I'll aim to keep each entry at ~150-200 tokens:
- Title + metadata: ~30 tokens
- Quick Summary: ~30 tokens
- Key Points: ~60 tokens
- When to reference: ~30 tokens

For a typical knowledge base of 10-15 entries, the total AGENTS.md will be ~1,500-2,500 tokens, which is optimal for session loading.

## Options

**Flags**:
- `--scope=user` - Generate for user scope only
- `--scope=project` - Generate for project scope only
- `--scope=both` - Generate for both scopes (if both exist)
- `--dry-run` - Show preview without writing file
