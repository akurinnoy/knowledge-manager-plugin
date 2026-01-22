---
description: Move knowledge entries between user and project scopes
argument-hint: <entry-path> <target-scope>
---

# Move Knowledge Entry

I'll move a knowledge entry between user scope (personal notes) and project scope (team knowledge).

Arguments: {{args}}

## When to Use

**Promote to project scope** (user → project):
- Personal note is mature and ready to share with team
- Decision has been validated and should be committed to git
- Issue resolution is useful for the whole team
- Pattern is established and should be documented

**Demote to user scope** (project → user):
- Experimental decision that isn't ready for team consumption
- Draft that needs more work before sharing
- Personal notes that were accidentally committed

## Usage Modes

### Direct Mode
```
/km-move <entry-path> <target-scope>
```

**Examples:**
- `/km-move decisions/2026-01-14-postgres.md project`
- `/km-move issues/2026-01-10-memory-leak.md user`
- `/km-move patterns/error-handling.md project`

**Target scope values:**
- `project`: Move to project scope (team knowledge, committed to git)
- `user`: Move to user scope (personal notes, not in git)

### Interactive Mode
```
/km-move --interactive
/km-move -i
```

In interactive mode:
1. List all entries from both scopes with numbers
2. Ask user to select entry number
3. Ask user to confirm target scope
4. Execute move with confirmation

## Workflow

### 1. Validate Prerequisites

- Check we're in a git repository
- Verify project scope is enabled (if moving to project scope)
- Parse arguments to determine mode (direct vs interactive)

### 2. Determine Source and Target

**Direct mode:**
- Parse entry path and target scope from arguments
- Detect which scope contains the entry (user or project)
- Validate entry exists at specified path

**Interactive mode:**
- List all entries from both scopes
- Use AskUserQuestion to select entry
- Use AskUserQuestion to confirm target scope

### 3. Validate Move Operation

Check that:
- Source and target scopes are different (can't move to same scope)
- Entry exists at source location
- Target scope is available
- No filename conflict at destination

**For project scope target:**
- Verify project scope is enabled
- Warn that this will add file to git

**For user scope target:**
- Confirm demotion from shared knowledge

### 4. Execute Move

**Moving to project scope:**
1. Copy file to `<git-root>/.knowledge/<category>/<filename>`
2. Use `git rm` to remove from user scope (if it was tracked)
3. Tell user to `git add` the new file
4. Preserve modification time if possible

**Moving to user scope:**
1. Copy file to `~/.claude/knowledge/repos/<repo>/<category>/<filename>`
2. Use `git rm` to remove from project scope
3. Tell user to commit the removal

Use Bash tool with `cp` and `git rm` commands.

### 5. Verify and Update References

After moving:
1. Check if other files reference this entry
2. Search for `@repo/<category>/<filename>` references
3. Update references to reflect new scope location
4. List files that may need reference updates

### 6. Confirm Success

Show summary:
- Old location (source)
- New location (destination)
- Scope transition (user → project or project → user)
- List of files with references that may need updating

**If moved to project scope:**
- Remind to `git add <new-path>`
- Remind to `git commit` and push
- Suggest running `/km-update-agents-md` to refresh table of contents

**If moved to user scope:**
- Remind to `git commit` the removal
- Note that file is now personal and won't be shared

## Error Handling

### Not in Git Repository
```
Error: Must be in a git repository to move entries.
Please run this command from within a git repository.
```

### Project Scope Not Enabled
```
Error: Project scope is not enabled for this repository.
Cannot move to project scope. Use /km-config to enable it.
```

### Entry Not Found
```
Error: Entry not found at path: [path]
Available entries:
[list entries]
```

### Target Scope Same as Source
```
Error: Entry is already in [scope] scope.
No move needed.
```

### Filename Conflict
```
Error: Entry with same name already exists in target scope.
Source: [source-path]
Conflict: [target-path]

Options:
- Rename the entry before moving
- Merge content manually
- Delete the conflicting entry first
```

## Implementation Notes

- Use Read tool to check file existence
- Use Bash with `cp` to copy files
- Use Bash with `git rm` to remove from git (preserves history)
- Use Grep to find cross-references
- Preserve file modification times when possible
- Show clear before/after paths to avoid confusion
- Always confirm destructive operations

## Advanced Usage

### Batch Move (Future)
Move multiple entries at once:
```
/km-move --batch --pattern="decisions/2026-*" --to=project
```

### Merge on Conflict (Future)
Automatically merge similar entries when moving:
```
/km-move --merge decisions/redis.md project
```
