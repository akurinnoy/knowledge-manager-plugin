---
description: Update existing knowledge entry
argument-hint: [search-term]
---

# Update Knowledge Entry

I'll help you update an existing knowledge entry.

Search term: {{args}}

## Implementation

When this command is invoked, I will:

1. **Detect Current Project and Scopes**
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
   SCOPES=$(get_both_scopes "$PROJECT" "$GIT_ROOT")
   ```

2. **Find Entry to Update**

   Search across both scopes:

   If search term provided:
   - Search for entries matching the term in both scopes
   - Show list of matches with scope labels
   - Ask which one to update

   If no search term:
   - List recent entries from both scopes (last 10 total)
   - Show scope for each entry
   - Ask which one to update

   ```bash
   # Search both scopes
   while IFS= read -r scope_path; do
       if [ ! -d "$scope_path" ]; then
           continue
       fi

       SCOPE_LABEL=$(get_scope_label "$scope_path" "$GIT_ROOT")
       echo "=== $SCOPE_LABEL ==="

       # Find matching entries
       grep -r -i "{{args}}" "$scope_path" --include="*.md" 2>/dev/null
   done <<< "$SCOPES"
   ```

3. **Read Current Content**
   - Use Read tool to load the current file
   - Display current content (or summary)

4. **Guide Updates**

   Ask what you want to update:
   - Change status (for decisions: Proposed → Accepted, Accepted → Deprecated)
   - Add new information to existing sections
   - Add related references
   - Update implementation notes
   - Add lessons learned

5. **Make Changes**
   - Use Edit tool to update specific sections
   - Update "Last Updated" metadata field
   - Preserve existing content

6. **Update Metadata**
   - Update `.km-meta.json` with new lastUpdated timestamp
   - Keep entry counts accurate

## Example Usage

```
User: /km-update redis

Claude: Searching for entries matching "redis" across both scopes...

        Found 3 entries:

        === Project Scope (shared) ===
        1. Decision: Use Redis for session storage (2026-01-12)
           File: ~/my-project/.knowledge/decisions/2026-01-12-use-redis-session-storage.md

        === User Scope (personal) ===
        2. Decision: Redis Cluster experiment (DRAFT) (2026-01-13)
           File: ~/.claude/knowledge/repos/my-project/decisions/2026-01-13-redis-cluster.md

        3. Issue: Redis connection timeout (2026-01-11)
           File: ~/.claude/knowledge/repos/my-project/issues/2026-01-11-redis-timeout.md

        Which entry would you like to update? (1-3)

User: 1

Claude: Reading current content...

        # Use Redis for session storage
        **Status**: Proposed
        **Date**: 2026-01-12
        **Scope**: Project (team knowledge)
        ...

        What would you like to update?
        1. Change status (Proposed → Accepted/Deprecated)
        2. Add implementation notes
        3. Add related references
        4. Update consequences
        5. Other

User: 1

Claude: Current status: Proposed

        Change to:
        1. Accepted
        2. Deprecated
        3. Superseded

User: 1

Claude: Updated status to "Accepted"
        Updated Last Updated to 2026-01-14

        Entry updated successfully!
        File: ~/my-project/.knowledge/decisions/2026-01-12-use-redis-session-storage.md
        Scope: Project (team knowledge - commit this change to share with team)
```

## Status Transitions

For **Decisions**, valid status transitions:
- Proposed → Accepted
- Proposed → Deprecated (if rejected)
- Accepted → Deprecated (if no longer valid)
- Accepted → Superseded (if replaced by new decision)

For **Issues**, can add:
- Follow-up notes
- Related occurrences
- Additional prevention measures

For **Patterns**, can update:
- Examples
- Anti-patterns
- Related patterns

## Smart Updates

I'll help maintain consistency:
- When changing decision status to "Superseded", I'll ask for the link to the new decision
- When updating issue resolutions, I'll suggest linking to related issues
- When updating patterns, I'll check if examples need refreshing
