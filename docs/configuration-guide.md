# Knowledge Manager Configuration Guide

Complete guide to configuring and using the two-scope knowledge management system.

## Table of Contents

1. [Overview](#overview)
2. [Configuration Architecture](#configuration-architecture)
3. [Knowledge Maturity Lifecycle](#knowledge-maturity-lifecycle)
4. [Configuration Files](#configuration-files)
5. [Permissions Configuration](#permissions-configuration)
6. [Use Case Examples](#use-case-examples)
7. [Migration Guides](#migration-guides)
8. [Troubleshooting](#troubleshooting)
9. [Performance Considerations](#performance-considerations)

## Overview

The Knowledge Manager uses a **two-scope system** to support knowledge maturity:

- **User Scope**: Personal notes and drafts (`~/.claude/knowledge/repos/[repo-name]/`)
- **Project Scope**: Team knowledge committed to git (`<git-root>/.knowledge/`)

Both scopes are active simultaneously when project scope is enabled, allowing knowledge to flow from personal exploration to shared team understanding.

### Key Principles

1. **Start personal, mature to shared** - Begin with user scope, promote to project scope when ready
2. **Opt-in team knowledge** - Project scope is disabled by default
3. **Git-aware** - Project scope integrates with git for team collaboration
4. **Backward compatible** - Existing installations work unchanged (user scope only)

## Configuration Architecture

### Priority Order

Configuration is resolved in this order (highest to lowest):

1. **Local project settings** - `<git-root>/.claude/settings.local.json`
2. **Global user settings** - `~/.claude/settings.json`
3. **Built-in defaults** - Hardcoded fallbacks

### Scope Resolution Algorithm

```bash
# For user scope
1. Check ~/.claude/settings.json for knowledgeManager.userScope
2. Expand tilde (~) to $HOME
3. Append /repos/[repo-name]
4. Default: ~/.claude/knowledge/repos/[repo-name]

# For project scope
1. Check <git-root>/.claude/settings.local.json for knowledgeManager.projectScope.enabled
2. If disabled, check ~/.claude/settings.json for global default
3. If enabled, get path from knowledgeManager.projectScope.path
4. Resolve as: <git-root>/<path>
5. Default path: .knowledge
6. If disabled everywhere: project scope not available
```

### Scope Availability Matrix

| Project Scope Enabled | User Scope | Project Scope | Default for /km-add |
|----------------------|------------|---------------|---------------------|
| No (default)         | ✓          | ✗             | user                |
| Yes (local config)   | ✓          | ✓             | Interactive prompt  |
| Yes (global config)  | ✓          | ✓             | Interactive prompt  |

## Knowledge Maturity Lifecycle

The typical knowledge lifecycle:

### Stage 1: Exploration (User Scope)

**Characteristics:**
- Incomplete understanding
- Experimental ideas
- Personal notes
- Draft decisions

**Example:**
```bash
cd ~/my-project
/km-add --scope=user

# Creates: ~/.claude/knowledge/repos/my-project/decisions/2026-01-14-experiment.md
# Status: Proposed (DRAFT)
# Not in git, not visible to team
```

### Stage 2: Validation (User Scope)

**Characteristics:**
- Testing approaches
- Gathering evidence
- Refining understanding
- Documenting trade-offs

**Example:**
```bash
# Update entry as you learn more
/km-update experiment

# Entry remains in user scope while validating
# Can share informally via copy-paste if needed
```

### Stage 3: Maturation (Migration)

**Characteristics:**
- Decision validated
- Trade-offs documented
- Ready for team consumption

**Example:**
```bash
# Promote to project scope
/km-move decisions/2026-01-14-experiment.md project

# Moves to: ~/my-project/.knowledge/decisions/2026-01-14-experiment.md
# Updates status to "Accepted"
# Ready to commit to git
```

### Stage 4: Team Knowledge (Project Scope)

**Characteristics:**
- Committed to git
- Loaded automatically for team
- Prevents accidental reversal
- Part of organizational memory

**Example:**
```bash
git add .knowledge/decisions/2026-01-14-experiment.md
git commit -m "docs: add validated decision on X"
git push

# Now available to entire team
# Loaded at session start for everyone
```

### Stage 5: Evolution (Optional)

**Characteristics:**
- Decision superseded
- New context emerged
- Pattern deprecated

**Example:**
```bash
# Update status in project scope
/km-update experiment
# Change status to "Superseded"
# Reference the new decision

# Or demote back to user scope if experimental again
/km-move decisions/2026-01-14-experiment.md user
```

## Configuration Files

### Global Settings (~/.claude/settings.json)

**Location:** `~/.claude/settings.json`

**Purpose:** User-wide defaults for all repositories

**Schema:**
```json
{
  "knowledgeManager": {
    "userScope": "~/.claude/knowledge",
    "projectScope": {
      "enabled": false,
      "defaultPath": ".knowledge"
    },
    "searchBothScopes": true
  }
}
```

**Fields:**

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `userScope` | string | `~/.claude/knowledge` | Path to user scope root |
| `projectScope.enabled` | boolean | `false` | Global default for project scope |
| `projectScope.defaultPath` | string | `.knowledge` | Default path when enabling project scope |
| `searchBothScopes` | boolean | `true` | Whether /km-search searches both scopes by default |

**Example configurations:**

**Minimal (use all defaults):**
```json
{
  "knowledgeManager": {
    "projectScope": {
      "enabled": true
    }
  }
}
```

**Custom user scope location:**
```json
{
  "knowledgeManager": {
    "userScope": "~/Documents/knowledge-base",
    "projectScope": {
      "enabled": true,
      "defaultPath": "docs/decisions"
    }
  }
}
```

### Local Project Settings (<git-root>/.claude/settings.local.json)

**Location:** `<git-root>/.claude/settings.local.json`

**Purpose:** Repository-specific configuration (committed to git)

**Schema:**
```json
{
  "knowledgeManager": {
    "projectScope": {
      "enabled": true,
      "path": ".knowledge",
      "structure": "nested"
    }
  }
}
```

**Fields:**

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `projectScope.enabled` | boolean | (required) | Enable project scope for this repo |
| `projectScope.path` | string | `.knowledge` | Relative path from git root |
| `projectScope.structure` | string | `nested` | Directory structure: `"nested"` or `"flat"` |

**Structure types:**

**Nested (default):**
```
.knowledge/
├── decisions/
├── issues/
└── patterns/
```

**Flat:**
```
.knowledge/
├── 2026-01-14-postgres.md
├── 2026-01-13-memory-leak.md
└── error-handling-pattern.md
```

**Example configurations:**

**Standard nested structure:**
```json
{
  "knowledgeManager": {
    "projectScope": {
      "enabled": true,
      "path": ".knowledge"
    }
  }
}
```

**Custom path in docs directory:**
```json
{
  "knowledgeManager": {
    "projectScope": {
      "enabled": true,
      "path": "docs/decisions"
    }
  }
}
```

**Flat structure (single directory):**
```json
{
  "knowledgeManager": {
    "projectScope": {
      "enabled": true,
      "path": ".adr",
      "structure": "flat"
    }
  }
}
```

### Permissions Configuration

**Location:** `~/.claude/settings.json` (global) or `.claude/settings.local.json` (per-project)

**Purpose:** Grant Claude Code permission to read knowledge files at session start

#### Why Permissions Are Needed

The SessionStart hook executes bash commands to load knowledge context. Additionally, Claude needs Read tool permissions to directly access knowledge files when explicitly requested. Claude Code's security model requires explicit permissions for all tool operations.

Without proper permissions:
- Hook executes but cannot read files
- Knowledge context is not loaded
- Claude can't directly access knowledge files
- Claude doesn't know about your knowledge base

With proper permissions:
- AGENTS.md loads automatically at session start (~12,000 characters)
- Knowledge available immediately in every session
- Claude can directly read knowledge files when needed
- No manual workarounds required

#### Required Permissions

Add these permissions to either global or project settings:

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

#### Permission Details

| Permission | Purpose | When Used |
|------------|---------|-----------|
| `Bash(cat:*)` | Read AGENTS.md and knowledge files | SessionStart hook (primary loading) |
| `Bash(find:*)` | Enumerate knowledge directories | Metadata fallback mode |
| `Bash(grep:*)` | Extract title/date/status from files | Metadata fallback mode |
| `Bash(ls:*)` | Sort files by modification timestamp | List recent entries |
| `Bash(test:*)` | Check if files/directories exist | Path validation |
| `Bash(source:*)` | Load `resolve-knowledge-base.sh` library | Scope resolution |
| `Bash(basename:*)` | Extract repository name from path | User scope path |
| `Bash(git rev-parse:*)` | Detect git repository root | Project scope path |
| `Read(~/.claude/knowledge/**)` | Direct file access via Read tool | Explicit file reading by Claude |

#### Configuration Options

**Option A: Global Permissions (Recommended)**

Add to `~/.claude/settings.json` once, works for all repositories:

```json
{
  "enabledPlugins": {
    "knowledge-manager": true
  },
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
  },
  "knowledgeManager": {
    "userScope": "~/.claude/knowledge",
    "projectScope": {
      "enabled": false,
      "defaultPath": ".knowledge"
    }
  }
}
```

**Benefits:**
- One-time setup
- Works for all repositories
- No per-project configuration needed

**Option B: Per-Project Permissions**

Add to `<git-root>/.claude/settings.local.json`:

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
  },
  "knowledgeManager": {
    "projectScope": {
      "enabled": true,
      "path": ".knowledge"
    }
  }
}
```

**Benefits:**
- Fine-grained control per repository
- Can commit to git (team shares permissions)
- Overrides global settings

**Best Practice:** Use global permissions for convenience, unless you have specific security requirements that vary by project.

#### Permission Template

A complete permissions template is available in the plugin:

```bash
cat ~/.claude/plugins/local/knowledge-manager/.claude/settings.local.json
```

Copy this template to your global or project settings as needed.

#### Graceful Degradation

The hook gracefully handles missing permissions:

**With full permissions:**
```
# Hook loads AGENTS.md
# Claude sees ~12,000 characters of knowledge context
# Rich summaries available immediately
```

**With partial permissions (find/grep but not cat):**
```
# Hook falls back to metadata extraction
# Claude sees ~2,000-5,000 characters of metadata
# Knows files exist but not their content
```

**With no permissions:**
```
# Hook executes but cannot read files
# Claude sees ~500 characters or less
# No knowledge context loaded
```

**Important:** The hook never crashes - it simply returns less context without permissions.

#### Testing Permissions

Verify permissions are working:

```bash
# Test SessionStart hook manually
cd /path/to/your/repo
export CLAUDE_PLUGIN_ROOT=~/.claude/plugins/local/knowledge-manager
bash $CLAUDE_PLUGIN_ROOT/hooks/handlers/session-start.sh | jq -r '.hookSpecificOutput.additionalContext' | wc -c
```

**Expected output:**
- **12,000+ characters**: AGENTS.md loaded successfully (full permissions working)
- **2,000-5,000 characters**: Metadata fallback (cat permission missing)
- **500 or fewer characters**: No knowledge loaded (permissions missing)

**If knowledge isn't loading:**

1. Check permissions are configured:
   ```bash
   cat ~/.claude/settings.json | grep -A 10 "permissions"
   # or
   cat .claude/settings.local.json | grep -A 10 "permissions"
   ```

2. Verify AGENTS.md exists:
   ```bash
   ls ~/.claude/knowledge/repos/[repo-name]/AGENTS.md
   # or
   ls .knowledge/AGENTS.md
   ```

3. Restart Claude Code (permissions loaded at startup)

4. Test hook manually (see above)

#### Security Considerations

**Wildcard permissions:**

The permissions use wildcards (`Bash(cat:*)`) which allow the command on any file path. This follows Claude Code's standard permission model.

**Scope of access:**

These permissions grant read access to:
- User scope: `~/.claude/knowledge/`
- Project scope: `<git-root>/.knowledge/`
- Git metadata: `git rev-parse`, `basename`

**No write access:** These permissions do not grant ability to modify, delete, or create files. Commands that modify files (like `/km-add`) will prompt for additional permissions when executed.

**Recommendation:** Use global permissions unless you have specific security requirements that vary by repository.

## Use Case Examples

### Use Case 1: Solo Developer

**Scenario:** Working alone, want to track decisions

**Configuration:**
```bash
# No project scope needed, use user scope only
# (default configuration, no setup required)
```

**Workflow:**
```bash
/km-add decision "Use PostgreSQL"
# Creates in user scope
# Simple, fast, no git overhead
```

### Use Case 2: Small Team (Shared Repo)

**Scenario:** 3-5 developers, shared repository, want team decisions

**Configuration:**
```bash
cd ~/my-project
/km-config enable-project-scope
git add .claude/settings.local.json .knowledge/
git commit -m "chore: enable knowledge base"
git push
```

**Workflow:**
```bash
# Developer A drafts decision
/km-add --scope=user decision "API versioning"
# Validates locally

# When ready, promote to team
/km-move decisions/2026-01-14-api-versioning.md project
git add .knowledge/decisions/2026-01-14-api-versioning.md
git commit -m "docs: add API versioning decision"
git push

# Developer B pulls changes
git pull
# Decision now loads automatically in their sessions
```

### Use Case 3: Large Team (Multiple Repos)

**Scenario:** 10+ developers, microservices, cross-repo dependencies

**Configuration:**

**Repository A (service):**
```bash
cd ~/service-a
/km-config enable-project-scope
/km-link-repo service-b
/km-link-repo platform-decisions
```

**Repository B (service):**
```bash
cd ~/service-b
/km-config enable-project-scope
/km-link-repo service-a
/km-link-repo platform-decisions
```

**Platform decisions repo:**
```bash
cd ~/platform-decisions
/km-config enable-project-scope
# Central knowledge repository
```

**Workflow:**
```bash
# In service-a
/km-add --scope=project decision "Use gRPC for inter-service communication"
git add .knowledge/decisions/2026-01-14-grpc.md
git commit -m "docs: add gRPC decision"
git push

# Reference platform decision
echo "See also: @platform-decisions/decisions/2026-01-01-api-standards.md" >> .knowledge/decisions/2026-01-14-grpc.md

# In service-b
/km-search --all grpc
# Finds decision in service-a automatically via link
```

### Use Case 4: Monorepo with Multiple Projects

**Scenario:** Single repo with multiple sub-projects

**Configuration:**
```bash
# Enable project scope at repo root
cd ~/monorepo
/km-config enable-project-scope docs/architecture

# Structure:
# monorepo/
#   docs/architecture/decisions/   (shared across all sub-projects)
#   packages/api/
#   packages/web/
```

**Workflow:**
```bash
# Decisions affect entire monorepo
/km-add --scope=project decision "Shared component library"
git add docs/architecture/decisions/2026-01-14-components.md
git commit -m "docs: shared components decision"
```

### Use Case 5: Open Source Project

**Scenario:** Public repository, want to share architectural decisions with contributors

**Configuration:**
```bash
cd ~/oss-project
/km-config enable-project-scope docs/adr  # Use docs/adr for visibility
git add .claude/settings.local.json docs/adr/
git commit -m "docs: add architectural decision records"
git push
```

**Workflow:**
```bash
# Create public decision
/km-add --scope=project decision "Plugin architecture"
git add docs/adr/decisions/2026-01-14-plugins.md
git commit -m "docs(adr): add plugin architecture decision"
git push

# Contributors see decisions in docs/ directory
# Claude Code users get automatic session loading
```

## Migration Guides

### Migrating from Single-Location Setup

**Before (old setup):**
```bash
# All knowledge in user scope only
~/.claude/knowledge/repos/my-project/
```

**After (two-scope setup):**
```bash
# Enable project scope
cd ~/my-project
/km-config enable-project-scope

# Selectively promote mature knowledge
/km-list  # Review all entries
/km-move decisions/2026-01-10-postgres.md project
/km-move patterns/error-handling.md project

# Leave drafts in user scope
# (they remain in ~/.claude/knowledge/repos/my-project/)

# Commit team knowledge
git add .claude/settings.local.json .knowledge/
git commit -m "docs: enable team knowledge base"
git push
```

### Migrating from External ADR Tools

**From adr-tools:**
```bash
# Existing structure:
# docs/adr/
#   0001-record-architecture-decisions.md
#   0002-use-postgresql.md

# Enable project scope with custom path
/km-config enable-project-scope docs/adr

# Files already exist, just configure Claude Code to use them
# No migration needed!

# Optional: adjust templates to match
cp ~/.claude/knowledge/.templates/decision.md ~/my-project/docs/adr/.template.md
```

**From other Markdown-based systems:**
```bash
# Enable project scope
/km-config enable-project-scope

# Copy existing files
cp -r docs/decisions/*.md ~/my-project/.knowledge/decisions/

# Ensure filenames match format (YYYY-MM-DD-slug.md)
# Update front matter if needed

# Commit
git add .knowledge/
git commit -m "docs: import existing decisions"
```

### Migrating Between User Scopes

**Scenario:** Moving to a new machine or user scope location

```bash
# On old machine
OLD_SCOPE="$HOME/.claude/knowledge"
tar czf knowledge-backup.tar.gz "$OLD_SCOPE"

# On new machine
NEW_SCOPE="$HOME/Documents/knowledge"
mkdir -p "$NEW_SCOPE"
tar xzf knowledge-backup.tar.gz -C "$NEW_SCOPE" --strip-components=3

# Update global settings
/km-config set-user-scope ~/Documents/knowledge

# Verify
/km-config list
```

## Troubleshooting

### Problem: Project scope not working

**Symptoms:**
- `/km-add` doesn't prompt for scope
- `/km-list` doesn't show project scope section
- Session start doesn't load project knowledge

**Solutions:**

1. **Check if project scope is enabled:**
   ```bash
   /km-config list
   # Should show "✓ Project Scope: ENABLED"
   ```

2. **Verify settings file exists:**
   ```bash
   cat .claude/settings.local.json
   # Should have knowledgeManager.projectScope.enabled: true
   ```

3. **Check if in git repository:**
   ```bash
   git rev-parse --show-toplevel
   # Should output git root path
   ```

4. **Re-enable project scope:**
   ```bash
   /km-config enable-project-scope
   ```

### Problem: Entries not visible in session start

**Symptoms:**
- Created entries with `/km-add`
- Don't appear in session start context

**Solutions:**

1. **Check directory structure:**
   ```bash
   # For user scope
   ls -la ~/.claude/knowledge/repos/$(basename $(git rev-parse --show-toplevel))/

   # For project scope
   ls -la .knowledge/
   ```

2. **Verify files have .md extension:**
   ```bash
   find ~/.claude/knowledge/repos/*/decisions/ -type f
   # All files should end with .md
   ```

3. **Check hook execution:**
   ```bash
   # Test session-start hook manually
   ~/.claude/plugins/local/knowledge-manager/hooks/handlers/session-start.sh
   # Should output JSON with knowledge context
   ```

4. **Restart Claude Code:**
   - Exit and restart to reload hook

### Problem: /km-move fails with git errors

**Symptoms:**
```
error: pathspec '.knowledge/decisions/file.md' did not match any files
```

**Solutions:**

1. **Check if file is tracked:**
   ```bash
   git ls-files .knowledge/decisions/file.md
   # Should show file if tracked
   ```

2. **Check working directory:**
   ```bash
   pwd
   # Should be at git root
   cd $(git rev-parse --show-toplevel)
   ```

3. **Move manually and commit:**
   ```bash
   mv ~/.claude/knowledge/repos/my-project/decisions/file.md .knowledge/decisions/
   git add .knowledge/decisions/file.md
   git commit -m "docs: add file to team knowledge"
   ```

### Problem: Search doesn't find entries

**Symptoms:**
- `/km-search <query>` returns no results
- Know entries exist

**Solutions:**

1. **Check search scope:**
   ```bash
   /km-search --user-only <query>    # Try user scope only
   /km-search --project-only <query> # Try project scope only
   ```

2. **Verify content exists:**
   ```bash
   grep -r "<query>" ~/.claude/knowledge/repos/my-project/
   grep -r "<query>" .knowledge/
   ```

3. **Check file permissions:**
   ```bash
   ls -la ~/.claude/knowledge/repos/my-project/decisions/
   # All files should be readable
   ```

### Problem: Duplicate entries in both scopes

**Symptoms:**
- Same entry exists in user and project scope
- Search shows duplicates

**Solutions:**

1. **Compare files:**
   ```bash
   diff ~/.claude/knowledge/repos/my-project/decisions/file.md .knowledge/decisions/file.md
   ```

2. **Decide which to keep:**
   ```bash
   # Keep project scope version (team knowledge)
   rm ~/.claude/knowledge/repos/my-project/decisions/file.md

   # Or keep user scope version (personal notes)
   git rm .knowledge/decisions/file.md
   git commit -m "docs: remove duplicate from project scope"
   ```

3. **Prevent future duplicates:**
   - Always use `/km-move` instead of manual copying
   - Don't manually create same file in both scopes

## Performance Considerations

### Session Start Performance

**Target:** <200ms total hook execution time

**Optimization strategies:**

1. **Limit entries loaded per scope:**
   ```bash
   # Default: 5 most recent per category per scope
   # With 2 scopes, 3 categories: 30 entries max
   # Time: ~150ms typical
   ```

2. **Use file metadata instead of full reads:**
   ```bash
   # Hook only reads first few lines (title, date, status)
   # Full content loaded on-demand when Claude needs it
   ```

3. **Lazy load related repos:**
   ```bash
   # Related repos: 3 entries per repo, max 3 repos
   # Only loaded if .km-config.json exists and auto_load: true
   ```

**Benchmarking:**
```bash
time ~/.claude/plugins/local/knowledge-manager/hooks/handlers/session-start.sh
# Should complete in <200ms
```

### Search Performance

**Grep-based search is fast for typical knowledge bases:**

| Entries | User Scope | Project Scope | Both Scopes | --all (3 repos) |
|---------|-----------|---------------|-------------|-----------------|
| 10      | ~20ms     | ~20ms         | ~30ms       | ~60ms           |
| 50      | ~40ms     | ~40ms         | ~60ms       | ~150ms          |
| 100     | ~60ms     | ~60ms         | ~100ms      | ~250ms          |
| 500     | ~200ms    | ~200ms        | ~350ms      | ~800ms          |

**Optimization tips:**

1. **Use specific scopes when possible:**
   ```bash
   /km-search --project-only <query>  # Faster than both scopes
   ```

2. **Avoid --all unless needed:**
   ```bash
   /km-search <query>         # Search current repo only (fast)
   /km-search --all <query>   # Search all linked repos (slower)
   ```

3. **Use more specific queries:**
   ```bash
   /km-search "PostgreSQL authentication"  # Better than "postgres"
   ```

### Disk Space

**Typical knowledge base sizes:**

- **Small project** (1-2 developers, 6 months): ~50 entries, ~200KB
- **Medium project** (5 developers, 1 year): ~150 entries, ~600KB
- **Large project** (20+ developers, 2+ years): ~500 entries, ~2MB

**Negligible disk usage** - even large knowledge bases are <5MB.

### Git Repository Size

**Project scope knowledge adds minimal size to git repository:**

- Each entry: 1-5KB typically
- 100 entries: ~300KB
- Git compression: ~50% reduction

**Best practices:**
- Don't commit binary files to .knowledge/
- Use `.gitignore` for any generated files
- Commit only final entries, not drafts

## Best Practices

### Configuration Best Practices

1. **Start with user scope only** - Don't enable project scope until team is ready
2. **Use default paths** - `.knowledge` is recognized convention
3. **Commit settings files** - `.claude/settings.local.json` should be in git
4. **Document in README** - Mention knowledge base in project README

### Knowledge Maturity Best Practices

1. **Draft in user scope** - Don't prematurely commit to team
2. **Validate before promoting** - Test approaches, gather evidence
3. **Review before git commit** - Ensure quality before sharing
4. **Update status transitions** - Mark as "Accepted" when promoting

### Search Best Practices

1. **Use specific scopes** - `--user-only` for drafts, `--project-only` for decisions
2. **Search before creating** - Avoid duplicate knowledge
3. **Use cross-repo search sparingly** - `--all` only when needed

### Maintenance Best Practices

1. **Quarterly review** - Update status, archive deprecated entries
2. **Promote mature knowledge** - Move validated entries to project scope
3. **Clean up user scope** - Delete obsolete personal notes
4. **Update cross-repo references** - Keep links current

## Advanced Topics

### Custom Scope Locations

**Scenario:** Want knowledge in a different location

```bash
# Global change (affects all repos)
/km-config set-user-scope ~/Dropbox/knowledge

# Project-specific change
cd ~/my-project
/km-config enable-project-scope docs/decisions/adr
```

### Multiple Project Scopes (Not Supported)

**Not possible:** A repository can only have ONE project scope location

**Workaround:** Use subdirectories within project scope
```
.knowledge/
├── backend/
│   ├── decisions/
│   └── patterns/
└── frontend/
    ├── decisions/
    └── patterns/
```

### Integration with External Tools

**Obsidian:**
```bash
# Open user scope as vault
# File > Open Vault > ~/.claude/knowledge/

# Optionally add wikilinks alongside @ references
# (See README for details)
```

**GitHub Pages / MkDocs:**
```bash
# Serve project scope as documentation
mkdocs serve

# mkdocs.yml points to .knowledge/ directory
# Auto-generates navigation from files
```

**git-cliff (Changelog Generator):**
```bash
# Include knowledge commits in changelog
git-cliff --tag-pattern "docs:.*" > CHANGELOG.md
```

## Conclusion

The two-scope system supports knowledge maturity while maintaining simplicity:

- **User scope** for personal exploration and drafts
- **Project scope** for validated team knowledge
- **Seamless migration** between scopes as knowledge matures
- **Git integration** for collaboration
- **Backward compatible** with existing setups

Start with user scope, enable project scope when ready, and promote knowledge as it matures.

For questions or issues, see the main [README](../README.md) or file an issue in the repository.
