---
description: Update existing AGENTS.md to reflect current knowledge entries
---

# Update AGENTS.md for Knowledge Base

I'll help you refresh the AGENTS.md file to reflect the current state of your knowledge base. This is useful after adding, removing, or modifying knowledge entries.

## When to Use This Command

Use `/km-update-agents-md` when:
- You've added new knowledge entries with `/km-add`
- You've modified existing decisions, issues, or patterns
- The AGENTS.md file is out of sync with actual knowledge files
- You want to regenerate summaries based on updated content

## Step 1: Detect Existing AGENTS.md Files

I'll check which scopes have AGENTS.md files:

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

# Get both scopes
PROJECT_SCOPE=$(get_project_scope_location "$GIT_ROOT")
USER_SCOPE=$(get_user_scope_location "$PROJECT")

# Check for existing AGENTS.md files
USER_AGENTS="$USER_SCOPE/AGENTS.md"
PROJECT_AGENTS="$PROJECT_SCOPE/AGENTS.md"

HAS_USER_AGENTS=false
HAS_PROJECT_AGENTS=false

[ -f "$USER_AGENTS" ] && HAS_USER_AGENTS=true
[ -f "$PROJECT_AGENTS" ] && HAS_PROJECT_AGENTS=true
```

## Step 2: Determine Which to Update

Based on command arguments and existing files:

**If `--scope=user` provided**: Update user scope AGENTS.md only
**If `--scope=project` provided**: Update project scope AGENTS.md only
**If `--scope=both` provided**: Update both scopes
**If no flag provided**:
  - If only one AGENTS.md exists, update that one
  - If both exist, ask which to update (or offer both)
  - If neither exists, suggest using `/km-generate-agents-md` instead

## Step 3: Preserve Custom Edits (Optional)

Before regenerating, I can:

1. **Read the existing AGENTS.md**
2. **Check for custom content** (like hand-edited summaries or notes)
3. **Ask if you want to preserve** specific sections
4. **Merge preserved content** into the regenerated file

This ensures you don't lose manually curated descriptions.

## Step 4: Scan Current Knowledge

I'll scan all knowledge files in the target scope(s):

```bash
TARGET_DIR="[determined from scope selection]"

# Find all current knowledge files
DECISIONS=$(find "$TARGET_DIR/decisions" -name "*.md" -type f 2>/dev/null | sort)
ISSUES=$(find "$TARGET_DIR/issues" -name "*.md" -type f 2>/dev/null | sort)
PATTERNS=$(find "$TARGET_DIR/patterns" -name "*.md" -type f 2>/dev/null | sort)

# Count entries
DECISION_COUNT=$(echo "$DECISIONS" | grep -c . || echo "0")
ISSUE_COUNT=$(echo "$ISSUES" | grep -c . || echo "0")
PATTERN_COUNT=$(echo "$PATTERNS" | grep -c . || echo "0")
```

## Step 5: Detect Changes

I'll compare with existing AGENTS.md to identify:

- **New entries**: Files that exist but aren't in AGENTS.md
- **Removed entries**: References in AGENTS.md to files that no longer exist
- **Modified entries**: Files with newer modification times than AGENTS.md

I'll report these changes:

```
Detected changes:
- 2 new decisions added
- 1 issue removed
- 3 entries modified since last update
```

## Step 6: Regenerate Content

For each knowledge entry, I'll:

1. **Read the current file content** using Read tool
2. **Extract key sections** (same as generate command)
3. **Generate updated entry** with current information
4. **Preserve any custom "When to reference" sections** if requested

### Guidelines for "When to reference" Section

When regenerating entries, use these guidelines to create comprehensive "When to reference" sections:

**Include 3 types of triggers**:

1. **Direct triggers** - Obvious use cases explicitly mentioned in the content
2. **Related/adjacent triggers** - Connected activities that would benefit from this knowledge
   - Example: If pattern is about "local development workflow", include "running tests", "debugging", "building", "deploying"
3. **Question/command triggers** - Specific questions or commands that should invoke this knowledge
   - Example: If pattern describes a `dwo-dev-workflow` tool, include "running e2e tests", "running unit tests", "building the operator"

**Strategy**: Think broadly about:
- What tasks would use this knowledge?
- What commands would someone run?
- What questions would someone ask?
- What related activities connect to this topic?

**Format**: Write 2-3 scenarios covering different trigger types

**Example of comprehensive "When to reference"**:
> "When running tests (unit, integration, e2e), building or deploying the operator locally, debugging operator behavior, setting up development environment, or executing any local development tasks"

This ensures AI agents recognize when to apply the knowledge in various related contexts, not just the obvious ones.

### Guidelines for Keywords Section

When regenerating entries, extract comprehensive keywords that help AI agents match knowledge to queries:

**What to include** (8-15 keywords per entry):

1. **Technology names**: Tools, libraries, frameworks, languages
2. **Action verbs**: testing, building, deploying, debugging, running, migrating, implementing
3. **Command names**: Specific commands or tools mentioned (make, docker, npm, pytest, etc.)
4. **Problem symptoms**: Error messages or issues addressed
5. **Domain concepts**: Technical concepts or patterns discussed
6. **Related activities**: Adjacent tasks that benefit from this knowledge

**Format**: Lowercase, comma-separated

**Example for development workflow pattern**:
> testing, e2e, unit, integration, build, deploy, debug, local, development, make, commands, workflow, dwo-dev-workflow

**Strategy**: Extract all proper nouns, action verbs, command names, problem types, and related concepts from the content.

## Step 7: Write Updated AGENTS.md

I'll write the refreshed AGENTS.md file, which includes:

- Updated entry counts
- New entries added
- Removed entries deleted
- Modified entries with current content
- Updated "Last Updated" timestamp in metadata section

## Step 8: Post-Update Actions

After updating:

**For user scope**:
- File is saved to `~/.claude/knowledge/repos/[repo]/AGENTS.md`
- No git action needed

**For project scope**:
- File is updated at `<git-root>/.knowledge/AGENTS.md`
- I'll suggest git commands:
  ```bash
  git add .knowledge/AGENTS.md
  git commit -m "Update AGENTS.md knowledge base index"
  git push
  ```

## Comparison with /km-generate-agents-md

| Feature | /km-generate-agents-md | /km-update-agents-md |
|---------|------------------------|----------------------|
| Use case | Create new AGENTS.md | Refresh existing AGENTS.md |
| Preserves edits | No | Optional |
| Shows changes | No | Yes (diff summary) |
| Existing file required | No | Yes |

## Implementation

When this command is invoked, I will:

1. Use Bash to detect existing AGENTS.md files
2. Use Read tool to load existing AGENTS.md and all knowledge entries
3. Analyze changes (additions, removals, modifications)
4. Regenerate entries with current content
5. Optionally preserve custom edits
6. Use Write tool to update AGENTS.md
7. Provide git commands if project scope

## Options

**Flags**:
- `--scope=user` - Update user scope only
- `--scope=project` - Update project scope only
- `--scope=both` - Update both scopes
- `--preserve-edits` - Attempt to preserve manually edited sections
- `--force` - Regenerate completely without preserving any edits
- `--dry-run` - Show what would change without writing

## Example Output

```
Updating AGENTS.md for knowledge-manager (user scope)...

Scanning knowledge base...
- Found 5 decisions (was 4 - 1 new)
- Found 3 issues (was 3 - no change)
- Found 2 patterns (was 3 - 1 removed)

Changes detected:
✓ New: decisions/2026-01-19-use-redis.md
✗ Removed: patterns/old-pattern.md (file no longer exists)
⟳ Modified: decisions/2026-01-14-postgres.md (file updated)

Reading knowledge entries...
[Reads each file and extracts key information]

Generating updated AGENTS.md...
- Overview section: preserved
- 5 decision entries: 1 new, 1 updated, 3 unchanged
- 3 issue entries: all unchanged
- 2 pattern entries: 1 removed

Writing to ~/.claude/knowledge/repos/knowledge-manager/AGENTS.md...
✓ AGENTS.md updated successfully!

Last updated: 2026-01-19
Total entries: 10 (5 decisions + 3 issues + 2 patterns)

This file will be loaded automatically in future Claude Code sessions.
```

## Maintenance Workflow

Recommended workflow for keeping AGENTS.md current:

1. **After adding knowledge**:
   ```
   /km-add
   [Create new decision/issue/pattern]
   /km-update-agents-md
   ```

2. **After modifying knowledge**:
   ```
   [Edit knowledge file directly]
   /km-update-agents-md
   ```

3. **Periodic refresh** (weekly/monthly):
   ```
   /km-update-agents-md --scope=both
   ```

This ensures AI agents always have current, accurate context when starting sessions.
