# Knowledge Manager Plugin for Claude Code

A lightweight knowledge management system for Claude Code that automatically injects project-specific architectural decisions and issue resolutions into your sessions.

## Repository

This is the source repository for the Knowledge Manager plugin.

**Repository**: https://github.com/akurinnoy/knowledge-manager-plugin
**Installation Location**: `~/.claude/plugins/local/knowledge-manager` (symlinked)

### Development Setup

1. Clone this repository:
   ```bash
   git clone https://github.com/akurinnoy/knowledge-manager-plugin.git
   ```
2. Create symlink to Claude plugins directory:
   ```bash
   ln -s /path/to/knowledge-manager-plugin ~/.claude/plugins/local/knowledge-manager
   ```
3. Enable plugin in `~/.claude/settings.json`
4. Restart Claude Code

### Repository Structure

```
knowledge-manager/
├── .claude-plugin/
│   └── plugin.json               # Plugin manifest
├── .gitignore                    # Git ignore rules
├── LICENSE                       # EPL-2.0 license
├── README.md                     # This file
├── CLAUDE.md                     # Development guide for AI agents
├── marketplace/                  # Local marketplace (for easy installation)
│   ├── .claude-plugin/
│   │   └── marketplace.json      # Marketplace configuration
│   └── knowledge-manager -> ../  # Symlink to plugin root
├── hooks/
│   ├── hooks.json                # Hook configuration
│   ├── handlers/
│   │   └── session-start.sh      # SessionStart hook (multi-scope)
│   └── lib/
│       └── resolve-knowledge-base.sh # Scope resolution library
├── commands/
│   ├── km-add.md                 # /km-add command (scope-aware)
│   ├── km-config.md              # /km-config command (scope configuration)
│   ├── km-configure-permissions.md # /km-configure-permissions command
│   ├── km-generate-agents-md.md  # /km-generate-agents-md command
│   ├── km-link-repo.md           # /km-link-repo command (cross-repo)
│   ├── km-list-repos.md          # /km-list-repos command (cross-repo)
│   ├── km-list.md                # /km-list command (multi-scope)
│   ├── km-load.md                # /km-load command (explicit loading)
│   ├── km-move.md                # /km-move command (scope migration)
│   ├── km-search.md              # /km-search command (multi-scope)
│   ├── km-unlink-repo.md         # /km-unlink-repo command (cross-repo)
│   ├── km-update-agents-md.md    # /km-update-agents-md command
│   └── km-update.md              # /km-update command
├── templates/
│   ├── AGENTS.md                 # AI agent table of contents template
│   ├── decision.md               # ADR template
│   ├── issue-resolution.md       # Issue template
│   └── pattern.md                # Pattern template
└── docs/
    ├── km-config-schema.md       # Configuration file schema
    └── configuration-guide.md    # Two-scope system guide
```

### Contributing

Contributions welcome! To modify:
1. Edit files in this repository
2. Test changes (plugin will reload on Claude Code restart)
3. Commit and push changes

---

## Overview

This plugin helps you:
- Document architectural decisions (ADRs)
- Capture issue resolutions
- Define common patterns
- Automatically load project knowledge at session start
- Prevent accidental reversal of intentional decisions

## Installation

### Local Installation (Recommended for Testing)

**Note**: This plugin is not yet published to an official Claude Code marketplace.

1. Clone this repository:
   ```bash
   git clone https://github.com/akurinnoy/knowledge-manager-plugin.git
   cd knowledge-manager-plugin
   ```

2. Add the local marketplace in Claude Code:
   - Start Claude Code in any directory
   - Ask Claude to add a marketplace
   - Provide the path: `/path/to/knowledge-manager-plugin/marketplace`

   Example:
   ```
   You: Add a marketplace from /Users/you/knowledge-manager-plugin/marketplace
   ```

3. Install the plugin:
   - Ask Claude to install the `knowledge-manager` plugin
   - Choose **User scope** (recommended) or **Project scope**
   - The plugin will be automatically enabled

   Example:
   ```
   You: Install the knowledge-manager plugin
   ```

4. Restart your Claude Code session if needed. The `/km-*` commands should now be available.

**How it works**: The repository includes a `marketplace/` directory with a symlink to the plugin. Git tracks this symlink, so when you clone the repo, you get a ready-to-use local marketplace.

### Via Official Marketplace (Future)

Once published to an official Claude Code marketplace, installation will be:
```bash
# Add marketplace (if needed)
claude # then ask to add the marketplace

# Install plugin
claude # then ask to install knowledge-manager
```

## Permissions Configuration

The Knowledge Manager plugin requires read access to your knowledge base directory (`~/.claude/knowledge/`) to automatically load knowledge at session start.

### Required Permissions

Add these permissions to `~/.claude/settings.json` (global, recommended) or to each repository's `.claude/settings.local.json` (per-project):

```json
{
  "permissions": {
    "allow": [
      "Bash(cat:*)",
      "Bash(find:*)",
      "Bash(grep:*)",
      "Bash(ls:*)",
      "Bash(test:*)",
      "Bash(source:*)",
      "Bash(basename:*)",
      "Bash(git rev-parse:*)",
      "Read(~/.claude/knowledge/**)"
    ]
  }
}
```

**Why each permission is needed**:

| Permission | Purpose |
|------------|---------|
| `Bash(cat:*)` | Read AGENTS.md and knowledge entry files (used by SessionStart hook) |
| `Bash(find:*)` | Enumerate knowledge directories for metadata extraction |
| `Bash(grep:*)` | Extract title/date/status from knowledge files |
| `Bash(ls:*)` | Sort files by modification timestamp |
| `Bash(test:*)` | Check if files and directories exist |
| `Bash(source:*)` | Load bash library functions (`resolve-knowledge-base.sh`) |
| `Bash(basename:*)` | Extract repository names from paths |
| `Bash(git rev-parse:*)` | Detect git repository root directory |
| `Read(~/.claude/knowledge/**)` | Direct file access when Claude explicitly reads knowledge files |

### Configuration Options

**Option A: Global Configuration (Recommended)**

Add permissions to `~/.claude/settings.json` once, and they'll work for all repositories:

```bash
# Edit your global Claude Code settings
vim ~/.claude/settings.json

# Add the permissions from the example above
# Restart Claude Code
```

**Option B: Per-Project Configuration**

Add permissions to each repository's `.claude/settings.local.json` for fine-grained control:

```bash
# In your project repository
mkdir -p .claude
vim .claude/settings.local.json

# Add the permissions from the example above
# Optionally commit to share with team
git add .claude/settings.local.json
git commit -m "Add Knowledge Manager permissions"
```

### Permission Template

A complete permissions template is available in the plugin directory:

```bash
cat ~/.claude/plugins/local/knowledge-manager/.claude/settings.local.json
```

You can copy this template to your global or project settings.

### Troubleshooting Permissions

**Symptom**: Claude doesn't seem to know about my knowledge base

**Solutions**:
1. Verify AGENTS.md exists: `ls ~/.claude/knowledge/repos/[repo-name]/AGENTS.md`
2. Check permissions are configured:
   ```bash
   # Check global settings
   cat ~/.claude/settings.json | grep -A 10 permissions

   # Or check project settings
   cat .claude/settings.local.json | grep -A 10 permissions
   ```
3. Restart Claude Code session (permissions are loaded at startup)
4. Test hook manually:
   ```bash
   cd /path/to/your/repo
   export CLAUDE_PLUGIN_ROOT=~/.claude/plugins/local/knowledge-manager
   bash $CLAUDE_PLUGIN_ROOT/hooks/handlers/session-start.sh | jq -r '.hookSpecificOutput.additionalContext' | wc -c
   ```
   - Should show ~12000+ characters if AGENTS.md loads successfully
   - Should show ~2000-5000 characters with metadata fallback
   - Should show ~500 characters or less if permissions are missing

**Note**: The SessionStart hook gracefully degrades without permissions - it won't crash, but knowledge won't be loaded automatically.

## Quick Start

### 1. Create Your First Knowledge Entry

```bash
/km-add
```

Follow the prompts to create a decision, issue resolution, or pattern.

### 2. List All Knowledge

```bash
/km-list
```

Shows all documented knowledge for the current project.

### 3. Search Knowledge

```bash
/km-search redis
```

Finds entries matching your search term.

### 4. Update an Entry

```bash
/km-update
```

Update status, add notes, or modify existing entries.

## Directory Structure

### User Scope (Personal Notes)

```
~/.claude/knowledge/
├── .templates/           # Templates for new entries
│   ├── decision.md
│   ├── issue-resolution.md
│   ├── pattern.md
│   └── AGENTS.md
└── repos/               # Per-project knowledge (user scope)
    └── [repo-name]/    # Git repository name
        ├── .km-config.json  # Cross-repo links
        ├── AGENTS.md   # AI agent table of contents (curated knowledge summary)
        ├── decisions/  # Personal decision drafts
        ├── issues/     # Personal issue notes
        ├── patterns/   # Personal pattern drafts
        └── index.md    # Quick reference (optional)
```

### Project Scope (Team Knowledge)

```
<git-root>/
├── .claude/
│   └── settings.local.json  # Project configuration
└── .knowledge/              # Team knowledge (committed to git)
    ├── AGENTS.md           # AI agent table of contents (curated knowledge summary)
    ├── decisions/          # Architectural Decision Records (team)
    ├── issues/             # Issue resolutions (team)
    └── patterns/           # Common patterns (team)
```

**Both scopes are active simultaneously** when project scope is enabled.

## How It Works

### Automatic Discovery

When you start a Claude session in a git repository:

1. **SessionStart hook** detects the repository name
2. Checks for knowledge at `~/.claude/knowledge/repos/[repo-name]/` and `<git-root>/.knowledge/`
3. **Loads AGENTS.md** if it exists (curated knowledge summary), or falls back to auto-generated metadata
4. Injects knowledge context into Claude's session
5. Claude reads full knowledge files when working on related features

### Example Session

```
[You start Claude in my-project]

Claude receives context:
  # Project Knowledge Base: my-project

  ## Recent Architectural Decisions (3 total)
  - **Use Redis for session storage** (Accepted, 2026-01-12)
    File: ~/.claude/knowledge/repos/my-project/decisions/...

  Use /km-list to see all entries

You: Add caching to the API

Claude: I see we have a decision about Redis for session storage.
        Let me check that first to understand our caching strategy...
        [Reads decision file and applies the pattern]
```

## Knowledge Scopes

The Knowledge Manager supports two knowledge scopes to match how knowledge matures over time:

### User Scope (Personal Notes)

**Location**: `~/.claude/knowledge/repos/[repo-name]/`

**Characteristics**:
- Personal notes and drafts
- NOT committed to git
- Private to you
- Fast experimentation and learning

**When to use**:
- Initial exploration of a problem
- Draft decisions that need validation
- Personal reminders and notes
- Incomplete understanding
- Work in progress

### Project Scope (Team Knowledge)

**Location**: `<git-root>/.knowledge/`

**Characteristics**:
- Team-shared knowledge
- Committed to git
- Available to all team members
- Validated and mature

**When to use**:
- Finalized architectural decisions
- Validated patterns
- Issue resolutions useful to the team
- Established best practices

### Knowledge Maturity Workflow

The typical workflow for knowledge:

1. **Start in user scope** (personal exploration)
   ```bash
   /km-add --scope=user
   # Create draft decision, experiment, learn
   ```

2. **Refine over time** (validation)
   ```bash
   # Update and improve the entry as you learn more
   # Test approaches, validate assumptions
   ```

3. **Promote to project scope** (share with team)
   ```bash
   /km-move decisions/2026-01-14-postgres.md project
   git add .knowledge/decisions/2026-01-14-postgres.md
   git commit -m "docs: add PostgreSQL decision to team knowledge"
   git push
   ```

4. **Team benefits** (shared understanding)
   - Decision now loads automatically for all team members
   - Prevents accidental reversal of decisions
   - Captures organizational knowledge

### Enabling Project Scope

Project scope is opt-in. To enable it:

```bash
/km-config enable-project-scope
```

This creates:
- `.claude/settings.local.json` - Project configuration
- `.knowledge/` directory - Team knowledge structure
- Git-tracked directories (decisions/, issues/, patterns/)

### Scope Selection

When creating new knowledge:

```bash
/km-add                      # Prompts for scope (if both available)
/km-add --scope=user         # Force user scope (personal)
/km-add --scope=project      # Force project scope (team)
```

### Searching Scopes

```bash
/km-search redis             # Search both scopes (default)
/km-search --user-only redis # Search only personal notes
/km-search --project-only redis # Search only team knowledge
```

### Moving Between Scopes

Use `/km-move` to migrate entries:

```bash
# Promote to team knowledge
/km-move decisions/2026-01-14-postgres.md project

# Demote to personal notes
/km-move decisions/2026-01-10-experiment.md user

# Interactive mode - browse and select
/km-move --interactive
```

See `/km-move` command documentation for git integration details.

## Knowledge Entry Types

### 1. Architectural Decision Records (ADRs)

Document important design choices:
- What was decided
- Why it was chosen
- What alternatives were considered
- What trade-offs were accepted

**Status values**: Proposed, Accepted, Deprecated, Superseded

**Example use cases**:
- "Use PostgreSQL for primary database"
- "Implement JWT for authentication"
- "Adopt microservices architecture"

### 2. Issue Resolutions

Capture how problems were solved:
- What went wrong
- Root cause analysis
- How it was fixed
- How to prevent recurrence

**Example use cases**:
- "Memory leak in WebSocket connections"
- "Database connection pool exhaustion"
- "Race condition in payment processing"

### 3. Common Patterns

Define reusable approaches:
- When to use the pattern
- How to implement it
- What to avoid (anti-patterns)

**Example use cases**:
- "Error handling middleware"
- "Database transaction pattern"
- "API versioning strategy"

## AGENTS.md - AI Agent Knowledge Index

### What is AGENTS.md?

AGENTS.md is a curated table of contents file that provides AI agents (like Claude) with rich summaries of your knowledge base at session start. Instead of just seeing file names and dates, Claude understands **what each decision, issue, or pattern is about** without needing to read individual files.

### Problem it Solves

**Without AGENTS.md**: Claude sees metadata only
```
## Architectural Decisions (5 total)
- **Use PostgreSQL for Primary Database** (Accepted, 2026-01-14)
  File: decisions/2026-01-14-use-postgresql.md
```

Claude knows a file exists but doesn't know:
- What database was chosen
- Why it was chosen
- When to apply this decision

**With AGENTS.md**: Claude gets rich context
```markdown
### Use PostgreSQL for Primary Database (Accepted, 2026-01-14)
**File**: `decisions/2026-01-14-use-postgresql.md`
**Quick Summary**: Selected PostgreSQL over MongoDB for its strong ACID
guarantees, mature JSON support via jsonb, and better transaction handling
for our financial data requirements.
**Key Points**:
- Chosen option: PostgreSQL 15 with jsonb for flexible schema
- Rationale: Financial data requires ACID transactions
- Trade-offs: More complex queries than MongoDB
**When to reference**: When designing database schemas, implementing data
migrations, or evaluating NoSQL alternatives
```

Now Claude understands the decision and knows when to apply it!

### How to Use AGENTS.md

#### 1. Generate Initial AGENTS.md

After creating several knowledge entries, generate AGENTS.md:

```bash
/km-generate-agents-md
# Choose scope (user or project)
# Claude scans all entries and creates AGENTS.md
```

#### 2. Keep it Updated

After adding or modifying knowledge:

```bash
/km-add
# Create new decision
/km-update-agents-md
# Refresh AGENTS.md with new entry
```

#### 3. Manual Refinement (Optional)

AGENTS.md is a markdown file you can edit directly:
- Refine summaries for clarity
- Improve "When to reference" sections
- Add project-specific context

#### 4. Commit to Git (Project Scope)

For team knowledge bases:

```bash
git add .knowledge/AGENTS.md
git commit -m "Update knowledge base index"
git push
```

Now all team members get the same rich context!

### AGENTS.md Structure

Each entry follows this format:

```markdown
### [Entry Title] ([Status/Date])
**File**: `category/filename.md`
**Quick Summary**: [1-2 sentence overview]
**Key Points**:
- [Most important fact 1]
- [Most important fact 2]
- [Most important fact 3]
**When to reference**: [Situations where Claude should read the full file]
```

### Benefits

1. **Rich Session Context**: Claude understands your knowledge without reading files
2. **Curated Quality**: You control what AI agents see
3. **Predictable Tokens**: ~1,500-2,500 tokens total (vs. variable metadata)
4. **Backward Compatible**: Falls back to metadata if AGENTS.md missing
5. **Team Collaboration**: Project scope AGENTS.md is versioned with code

### Token Budget

- **Per entry**: ~150-200 tokens
- **Typical knowledge base** (10-15 entries): ~1,500-2,500 tokens
- **Loaded automatically** at every session start
- **Replaces** auto-generated metadata summaries

This is a good investment of context - Claude gets comprehensive knowledge overview in a controlled, curated format.

### Maintenance

**When to regenerate**:
- After adding 3+ new entries
- After significant changes to existing entries
- When starting a new project phase
- Periodically (weekly/monthly for active projects)

**Quick workflow**:
```bash
# After working session with new knowledge
/km-update-agents-md
git add .knowledge/AGENTS.md
git commit -m "Update knowledge index"
git push
```

## Commands Reference

### /km-load

Load knowledge base summary into the current Claude session.

**When to use**:
- SessionStart hook didn't load knowledge automatically
- Need to refresh knowledge during a long session
- Want to explicitly see what knowledge is available
- Troubleshooting knowledge loading issues

**What it does**:
1. Detects current repository
2. Finds AGENTS.md in user and/or project scopes
3. Reads and displays the full knowledge summaries
4. Makes knowledge available for the current session

**Result**:
- Displays curated summaries from AGENTS.md (if available)
- Falls back to listing recent entries (if AGENTS.md missing)
- Knowledge becomes available for Claude to reference

**Example**:
```bash
/km-load
# Output:
# Repository: devworkspace-operator
#
# ## User Scope Knowledge
# [Full AGENTS.md content displayed]
#
# I've loaded the knowledge base for this project...
```

### /km-add

Create a new knowledge entry.

**Interactive workflow**:
1. Detects current project and available scopes
2. Prompts for scope selection (user vs. project)
3. Asks for entry type (decision/issue/pattern)
4. Prompts for title and details
5. Creates file with template
6. Saves to selected scope

**Scope flags**:
```bash
/km-add                  # Interactive (prompts for scope)
/km-add --scope=user     # Force user scope (personal)
/km-add --scope=project  # Force project scope (team)
```

**File naming**:
- Decisions: `YYYY-MM-DD-short-slug.md`
- Issues: `YYYY-MM-DD-issue-ref-slug.md`
- Patterns: `descriptive-name.md`

### /km-list

List all knowledge entries for the current project from both scopes.

**Shows**:
- Project scope entries (team knowledge, committed to git)
- User scope entries (personal notes)
- All decisions with status and date
- All issue resolutions with date
- All patterns with category
- File paths for easy access
- Scope labels for each entry

### /km-search <query>

Search knowledge base for matching entries across scopes.

**Scope flags**:
```bash
/km-search redis                  # Search both scopes (default)
/km-search --user-only redis      # Search only user scope
/km-search --project-only redis   # Search only project scope
/km-search --all redis            # Search both scopes + linked repos
/km-search --repo=backend-api redis # Search specific repo
```

**Searches**:
- File titles
- Section headings
- Content text
- Keywords

**Results are grouped by scope** for clarity.

### /km-move <entry-path> <target-scope>

Move knowledge entries between user and project scopes.

**Usage**:
```bash
# Promote to team knowledge
/km-move decisions/2026-01-14-postgres.md project

# Demote to personal notes
/km-move decisions/2026-01-10-experiment.md user

# Interactive mode
/km-move --interactive
```

**Git integration**:
- Uses `git rm` when moving from project scope (preserves history)
- Requires manual `git add` when promoting to project scope (review before sharing)
- Checks for cross-repository references

### /km-config [command]

Configure knowledge base scopes and settings.

**Commands**:
```bash
/km-config                        # Interactive configuration wizard
/km-config list                   # Show current configuration
/km-config enable-project-scope   # Enable team knowledge
/km-config disable-project-scope  # Disable team knowledge
/km-config set-user-scope <path>  # Change user scope location
```

See `/km-config` documentation for full details.

### /km-generate-agents-md

Generate an AGENTS.md table of contents file for AI agents.

**Purpose**: Create a curated summary of all knowledge entries that AI agents can understand at session start, without needing to read individual files.

**What it does**:
1. Scans all knowledge entries in the target scope
2. Reads each file and extracts key information
3. Generates structured summaries (1-2 sentences + key points per entry)
4. Creates AGENTS.md with rich context for AI agents

**Usage**:
```bash
/km-generate-agents-md                # Interactive scope selection
/km-generate-agents-md --scope=user    # Generate for user scope
/km-generate-agents-md --scope=project # Generate for project scope
/km-generate-agents-md --scope=both    # Generate for both scopes
```

**Output**: Creates `AGENTS.md` in the target scope directory:
- User scope: `~/.claude/knowledge/repos/[repo-name]/AGENTS.md`
- Project scope: `<git-root>/.knowledge/AGENTS.md`

**When to use**:
- Setting up knowledge base for the first time
- After adding multiple knowledge entries
- To create initial curated context for AI agents

**Benefit**: Future Claude sessions will load AGENTS.md automatically, providing rich knowledge context (~1,500-2,500 tokens) instead of basic metadata summaries.

**Key feature**: Generates comprehensive "When to reference" sections that include:
- **Direct triggers**: Obvious use cases from the content
- **Related activities**: Connected tasks that benefit from this knowledge
- **Question triggers**: Specific questions or commands that should invoke this knowledge

Example: A pattern about "local development workflow" will include triggers for "running tests", "building", "deploying", "debugging" - not just "setting up dev environment".

### /km-update-agents-md

Refresh existing AGENTS.md to reflect current knowledge entries.

**Purpose**: Keep AGENTS.md synchronized with your knowledge base after adding, modifying, or removing entries.

**What it does**:
1. Detects changes since last update (new, modified, removed entries)
2. Regenerates affected entries
3. Optionally preserves manual edits to summaries
4. Updates AGENTS.md with current content

**Usage**:
```bash
/km-update-agents-md                    # Interactive (updates existing AGENTS.md)
/km-update-agents-md --scope=user       # Update user scope only
/km-update-agents-md --scope=project    # Update project scope only
/km-update-agents-md --scope=both       # Update both scopes
/km-update-agents-md --preserve-edits   # Keep manual customizations
```

**When to use**:
- After running `/km-add` to add new knowledge
- After editing knowledge files directly
- Periodically (weekly/monthly) to keep AGENTS.md current

**Recommended workflow**:
```bash
/km-add
# [Create new decision]
/km-update-agents-md
# AGENTS.md now includes the new decision
```

### /km-update [search-term]

Update an existing entry.

**Can update**:
- Status (for decisions)
- Add new information
- Add related references
- Update implementation notes
- Add lessons learned

**Automatically detects** which scope the entry is in.

## Cross-Repository Knowledge Linking

Link related repositories to share knowledge across projects. This is especially useful for:
- Microservices with shared architectural patterns
- Related projects with cross-cutting decisions
- Tracking dependencies between repositories (e.g., CI pipelines ↔ service accounts)

### Reference Format

Use `@repo-name/path/file.md` to reference knowledge entries in other repositories:

```markdown
## Related Decisions
- [Service Account Setup](@backend-api/decisions/2026-01-10-service-accounts.md)
- [Pipeline Architecture](@my-project/decisions/2026-01-08-tekton-pipelines.md)
```

**Benefits**:
- File system independent (portable across machines)
- Easy to parse and validate
- Clean and readable
- Claude Code automatically understands these references

### Cross-Repository Commands

#### /km-link-repo [repo-name]

Link a related repository to the current project.

**Usage**:
```bash
/km-link-repo                          # Interactive mode - choose from detected repos
/km-link-repo backend-api     # Quick link with auto-detection
```

**What it does**:
- Creates/updates `.km-config.json` configuration file
- Enables automatic knowledge loading from related repo at session start
- Allows cross-repo search with `/km-search --all`

**Example**:
```bash
cd ~/projects/my-project
/km-link-repo related-service

# Prompts for:
# - Reason for relationship (e.g., "Service account dependencies")
# - Priority (1-10, affects loading order)
# - Auto-load at session start (yes/no)
```

#### /km-list-repos [--all]

Show all linked repositories and their configuration.

**Usage**:
```bash
/km-list-repos         # List repos linked to current project
/km-list-repos --all   # List all repos with knowledge
```

**Shows**:
- Manual links with priority and reason
- Auto-detected links (git submodules, etc.)
- Knowledge summary (count of decisions, issues, patterns)
- Loading configuration

**Example output**:
```
Repository: my-project

Manual Links (2):
  1. backend-api (Priority: 1)
     Reason: Service account dependencies
     Knowledge: 5 decisions, 2 issues, 1 pattern

  2. backend-api (Priority: 3)
     Reason: API contract dependencies
     Knowledge: 12 decisions, 8 issues, 3 patterns

Loading Configuration:
- Maximum repos to load: 3
- Entries per repo: 3
```

#### /km-unlink-repo <repo-name>

Remove a repository relationship.

**Usage**:
```bash
/km-unlink-repo backend-api
```

**What it does**:
- Removes repo from `.km-config.json`
- Stops auto-loading knowledge at session start
- Does NOT delete knowledge files or cross-repo references in markdown

### Cross-Repository Search

Search across linked repositories:

```bash
/km-search redis                    # Search current repo only (default)
/km-search --all redis              # Search current + all linked repos
/km-search --repo=backend-api redis # Search specific repo
```

**Results are grouped by repository:**
```
Found 3 matches across 2 repositories:

=== my-project (current) ===
1. **Decision**: Use Redis for caching
   ...

=== backend-api (related) ===
2. **Pattern**: Redis connection pooling
   ...
```

### Session Start Behavior

When you start Claude Code in a repository with linked repos:

1. **Current repo**: Loads 5 most recent entries per category (decisions/issues/patterns)
2. **Related repos**: Loads 3 most recent entries per category from top 3 linked repos by priority
3. **Performance**: Target <200ms total load time

**Example context**:
```
# Project Knowledge Base: my-project

## Recent Architectural Decisions (5 total)
- **Use Tekton for CI pipelines** (Accepted, 2026-01-08)
  File: ~/.claude/knowledge/repos/my-project/decisions/...

## Related Repositories

### Knowledge from: backend-api

## Decisions (3 total)
- **Service Account RBAC Policy** (Accepted, 2026-01-10)
  File: ~/.claude/knowledge/repos/backend-api/decisions/...
```

### Configuration File

Repository relationships are stored in `~/.claude/knowledge/repos/[repo-name]/.km-config.json`:

```json
{
  "version": "1.0",
  "repository": {
    "name": "my-project"
  },
  "relationships": {
    "manual": [
      {
        "name": "related-service",
        "path": "/home/user/projects/related-service",
        "reason": "Service account dependencies",
        "priority": 1,
        "auto_load": true
      }
    ]
  },
  "loading": {
    "max_related_repos": 3,
    "entries_per_related_repo": 3,
    "auto_load_detected": true
  }
}
```

See `docs/km-config-schema.md` for full schema documentation.

### Obsidian Integration (Optional)

Since Claude Code is the primary consumer of these references, Obsidian compatibility is optional.

**To use with Obsidian:**
1. Open `~/.claude/knowledge/` as an Obsidian vault
2. All repositories are accessible under `repos/` subdirectory
3. Optionally add wikilinks alongside `@` references:

```markdown
## Related Decisions
<!-- Claude Code reference (required) -->
- [Service Accounts](@backend-api/decisions/2026-01-10-service-accounts.md)

<!-- Obsidian wikilink (optional, for clickability) -->
- [[repos/backend-api/decisions/2026-01-10-service-accounts|Service Accounts]]
```

### Tag Conventions (Optional)

All templates include an optional `**Tags**:` field for better navigation in external tools like Obsidian.

**Format**:
```markdown
**Tags**: #tag1 #tag2 #tag3
```

**Guidelines**:
- Use lowercase with hyphens: `#security`, `#ci-cd`, `#kubernetes`
- Keep tags focused and descriptive (3-5 tags per entry)
- Tags are primarily for Obsidian's tag panes, graph views, and filtering
- **Important**: Tags are NOT extracted at session start, so they have **zero token overhead** in Claude Code

**Suggested Tag Categories**:
- **Technology**: `#redis`, `#kubernetes`, `#postgresql`, `#react`, `#python`
- **Domain**: `#security`, `#performance`, `#monitoring`, `#testing`, `#deployment`
- **Architecture**: `#microservices`, `#api`, `#database`, `#caching`, `#authentication`
- **Process**: `#ci-cd`, `#automation`, `#workflow`, `#migration`, `#refactoring`

**Example**:
```markdown
# Use Redis for Session Storage

**Date**: 2026-01-13
**Status**: Accepted
**Tags**: #redis #caching #session-management #performance #infrastructure

## Context...
```

**Obsidian Benefits**:
- Browse by tag in Obsidian's tag pane
- Filter entries by multiple tags
- Visualize relationships in graph view with tag-based queries
- Quick tag-based search (faster than full-text)

## Templates

### Decision Template

```markdown
# [Decision Title]
**Date**: YYYY-MM-DD
**Status**: Proposed | Accepted | Deprecated | Superseded
**Deciders**: [Names]

## Context and Problem Statement
[What problem are we solving?]

## Considered Options
1. [Option 1]
2. [Option 2]

## Decision Outcome
**Chosen option**: "[Option X]"

### Rationale
[Why this option?]

### Consequences
- Positive: [Benefits]
- Negative: [Trade-offs]
```

### Issue Resolution Template

```markdown
# [Issue Title]
**Date**: YYYY-MM-DD
**Issue Reference**: #123

## Problem Description
[What went wrong?]

## Root Cause
[Why did it happen?]

## Solution
[How was it fixed?]

## Prevention
[How to prevent recurrence]
```

### Pattern Template

```markdown
# [Pattern Name]
**Category**: Architecture | Build | Testing | Deployment

## Intent
[What problem does this solve?]

## When to Use
[Specific scenarios]

## Example
[Implementation example]

## Anti-Patterns
[What NOT to do]
```

## Best Practices

### When to Create Knowledge

**Always document**:
- Major architectural decisions
- Tricky bugs that took hours to solve
- Design patterns used across the project
- Trade-offs in technology choices

**Consider documenting**:
- Configuration changes with rationale
- Performance optimization decisions
- Security considerations
- Deprecated approaches

**Don't document**:
- Trivial changes
- Obvious implementations
- Temporary workarounds
- Work in progress

### Writing Good Entries

**Decisions**:
- Focus on the "why" not the "what"
- Document alternatives considered
- Be honest about trade-offs
- Link to relevant issues/PRs

**Issue Resolutions**:
- Include root cause, not just symptoms
- Explain investigation process
- Document prevention measures
- Link to related issues

**Patterns**:
- Provide concrete examples
- Explain when NOT to use
- Link to actual code examples
- Keep updated as patterns evolve

### Maintenance

**Review quarterly**:
- Mark deprecated decisions as Superseded
- Archive outdated patterns
- Update examples in patterns
- Clean up resolved issues

**Link related entries**:
- Reference related decisions
- Connect issues to patterns
- Track decision evolution

## Advanced Usage

### Project-Specific Index

Create `~/.claude/knowledge/repos/[project]/index.md` for a quick reference:

```markdown
# My Project Knowledge

## Key Decisions
- Database: PostgreSQL (see 2026-01-10-postgres-decision.md)
- Auth: JWT tokens (see 2026-01-08-jwt-auth.md)

## Common Issues
- Memory leaks: Check WebSocket handlers
- Performance: Use Redis caching pattern

## Important Patterns
- Error handling: See error-handling-middleware.md
```

This gets loaded automatically on every session start.

### Cross-Repository Patterns

For patterns that apply across multiple projects, use:
```
~/.claude/knowledge/global/patterns/
```

(Future enhancement: SessionStart hook will load both project and global knowledge)

### Git Versioning (Optional)

Version control your knowledge base:

```bash
cd ~/.claude/knowledge
git init
git add .
git commit -m "Initial knowledge base"
git remote add origin <your-repo>
git push
```

**Benefits**:
- Track knowledge evolution
- Sync across machines
- Team collaboration
- Rollback if needed

## Troubleshooting

### Plugin Not Loading

1. Check `~/.claude/settings.json` has:
   ```json
   {
     "enabledPlugins": {
       "knowledge-manager": true
     }
   }
   ```

2. Restart Claude Code

3. Verify plugin exists:
   ```bash
   ls ~/.claude/plugins/local/knowledge-manager/
   ```

### No Knowledge Shown at Session Start

1. Check you're in a git repository:
   ```bash
   git rev-parse --show-toplevel
   ```

2. Check knowledge directory exists:
   ```bash
   ls ~/.claude/knowledge/repos/[your-repo-name]/
   ```

3. Create first entry with `/km-add`

### Hook Errors

Check hook script is executable:
```bash
chmod +x ~/.claude/plugins/local/knowledge-manager/hooks/handlers/session-start.sh
```

Test hook manually:
```bash
~/.claude/plugins/local/knowledge-manager/hooks/handlers/session-start.sh
```

Should output valid JSON.

## Performance

The SessionStart hook is optimized for speed:
- Only lists files, doesn't read full content
- Limits to 5 most recent entries per category
- Uses file timestamps for sorting
- Target execution time: <200ms

Even with 100+ entries, the hook should complete quickly.

## Future Enhancements

Planned features:
- SessionEnd hook for automatic knowledge capture
- Global patterns shared across projects
- Knowledge analytics (most referenced entries)
- MCP server for advanced querying
- Team collaboration workflows

## Contributing

This is a local plugin. To customize:

1. Edit files in `~/.claude/plugins/local/knowledge-manager/`
2. Modify templates in `~/.claude/knowledge/.templates/`
3. Adjust hook behavior in `hooks/handlers/session-start.sh`

## License

Eclipse Public License 2.0 (EPL-2.0) - See [LICENSE](LICENSE) file for details.
