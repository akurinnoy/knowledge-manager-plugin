---
description: List all knowledge entries for current project
---

# List Knowledge Entries

I'll show all documented knowledge for the current project.

## Implementation

When this command is invoked, I will:

1. **Detect Current Project and Load Scopes**
   ```bash
   # Source the resolution library
   source "${CLAUDE_PLUGIN_ROOT}/hooks/lib/resolve-knowledge-base.sh"

   # Detect project
   GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || echo "")
   PROJECT=$(basename "$GIT_ROOT")

   # Get both scopes
   SCOPES=$(get_both_scopes "$PROJECT" "$GIT_ROOT")
   ```

2. **Check if Knowledge Exists**
   - If no knowledge directories exist in any scope, inform you that no knowledge is documented yet
   - Suggest using `/km-add` to create your first entry

3. **List All Entries by Scope and Category**

For each scope (project scope first, then user scope):
- Display scope label and location
- List all entries within that scope
- Check for cross-repository references

```bash
# Extract @repo-name/path references
grep -oE '@[^/]+/[^)]+\.md' "$ENTRY_FILE" 2>/dev/null
```

### Architectural Decisions

List all decision files with:
- Title (from `# ` line)
- Date (from `**Date**:`)
- Status (from `**Status**:`)
- Cross-repo references (if any)
- File path

```bash
find "$KNOWLEDGE_DIR/decisions" -name "*.md" -type f | sort
```

### Issue Resolutions

List all issue files with:
- Title
- Date
- Issue reference (if available)
- Cross-repo references (if any)
- File path

```bash
find "$KNOWLEDGE_DIR/issues" -name "*.md" -type f | sort
```

### Common Patterns

List all pattern files with:
- Title
- Category (from `**Category**:`)
- Last updated
- Cross-repo references (if any)
- File path

```bash
find "$KNOWLEDGE_DIR/patterns" -name "*.md" -type f | sort
```

### Optional: --show-refs Flag

If `--show-refs` flag is provided in {{args}}:
- Display ALL cross-repo references found in the knowledge base
- Group references by target repository
- Show which entries reference which repos

```bash
# Extract all references from all entries
grep -rh -oE '@[^/]+/[^)]+\.md' "$KNOWLEDGE_DIR" 2>/dev/null | sort | uniq
```

## Example Output

### Example 1: Standard List (Both Scopes)

```
# Knowledge Base: my-project

## Project Scope (shared)
Location: ~/my-project/.knowledge

### Architectural Decisions (2)

1. **Use Tekton for CI pipelines**
   Status: Accepted
   Date: 2026-01-08
   References: → @konflux-release-data/decisions/2026-01-10-service-accounts.md
   File: ~/my-project/.knowledge/decisions/2026-01-08-tekton-pipelines.md

2. **API versioning strategy**
   Status: Accepted
   Date: 2026-01-08
   References: → @backend-api/patterns/api-versioning.md
   File: ~/my-project/.knowledge/decisions/2026-01-08-api-versioning.md

### Common Patterns (1)

1. **Error handling middleware pattern**
   Category: Architecture
   File: ~/my-project/.knowledge/patterns/error-handling-middleware.md

---

## User Scope (personal)
Location: ~/.claude/knowledge/repos/my-project

### Architectural Decisions (1)

1. **Migrate to TypeScript** (DRAFT)
   Status: Proposed
   Date: 2026-01-10
   File: ~/.claude/knowledge/repos/my-project/decisions/2026-01-10-migrate-typescript.md

### Issue Resolutions (2)

1. **Memory leak in WebSocket connections**
   Date: 2026-01-11
   File: ~/.claude/knowledge/repos/my-project/issues/2026-01-11-websocket-memory-leak.md

2. **Database connection pool exhaustion**
   Date: 2026-01-09
   File: ~/.claude/knowledge/repos/my-project/issues/2026-01-09-db-pool-exhaustion.md

---
Total: 6 knowledge entries
  Project scope: 3 entries (committed to git)
  User scope: 3 entries (personal notes)

Cross-repo references: 2

Use /km-search <query> to search both scopes
Use /km-move <file> project to promote personal notes to team knowledge
Use /km-add to create a new entry
Use /km-list --show-refs to see all cross-repo references
```

### Example 2: With --show-refs Flag

```
User: /km-list --show-refs

# Knowledge Base: my-project

## Architectural Decisions (3)
[... standard listing ...]

---

## Cross-Repository References

Found 3 references to 2 repositories:

### References to: konflux-release-data
- @konflux-release-data/decisions/2026-01-10-service-accounts.md
  Referenced by: decisions/2026-01-08-tekton-pipelines.md

- @konflux-release-data/patterns/rbac-policy.md
  Referenced by: decisions/2026-01-09-permissions.md

### References to: backend-api
- @backend-api/patterns/api-versioning.md
  Referenced by: decisions/2026-01-08-api-versioning.md

Note: To link these repositories and enable auto-loading:
  /km-link-repo konflux-release-data
  /km-link-repo backend-api
```

## Navigation

After listing, I can:
- Read any specific file if you want to see details
- Help you update an entry with `/km-update`
- Create a new entry with `/km-add`
