---
description: Add new knowledge entry (decision, issue resolution, or pattern)
---

# Add Knowledge Entry

I'll help you document a knowledge entry for the current project.

## Workflow

### 1. Detect Project and Scope

- Check if we're in a git repository
- Get repository name and root
- Determine available scopes (user and/or project)
- Parse `--scope` flag from args if provided:
  - `--scope=user`: Force user scope (personal notes)
  - `--scope=project`: Force project scope (team knowledge)

### 2. Select Target Scope

**If --scope flag provided:**
- Use the specified scope directly
- Validate that scope is available

**If no flag (interactive mode):**
- Check if project scope is enabled
- If both scopes available, use AskUserQuestion to let user choose:
  - **User Scope**: Personal notes (not committed to git)
  - **Project Scope**: Team knowledge (committed to git, shared)
- If only user scope exists, use it by default
- Show scope location path for confirmation

### 3. Ask Entry Type

Use AskUserQuestion to select entry type:
1. **decision** - Architectural Decision Record (ADR)
2. **issue** - Issue Resolution
3. **pattern** - Common Pattern

### 4. Gather Information

**For Decision (ADR):**
- Title/Summary of decision
- Context (what prompted this decision)
- Considered options
- Chosen option and rationale
- Consequences (trade-offs, implications)
- Status (proposed, accepted, deprecated, superseded)

**For Issue Resolution:**
- Issue title and reference (GitHub issue #, Jira ticket, etc.)
- Problem description
- Root cause analysis
- Solution implemented
- Prevention measures

**For Pattern:**
- Pattern name
- Problem it solves
- When to use (and when not to use)
- Implementation approach
- Examples
- Related patterns

### 5. Generate Filename

Create filename following conventions:

**Decisions:** `YYYY-MM-DD-short-slug.md`
- Example: `2026-01-22-use-postgresql.md`

**Issues:** `YYYY-MM-DD-issue-ref-slug.md`
- Example: `2026-01-22-gh-456-memory-leak.md`

**Patterns:** `descriptive-name.md`
- Example: `error-handling-middleware.md`

Ensure filename is URL-safe and descriptive.

### 6. Load Template

Use appropriate template from `templates/` directory:
- `templates/decision.md` for ADRs
- `templates/issue-resolution.md` for issues
- `templates/pattern.md` for patterns

Copy template to knowledge directory using Write tool.

### 7. Populate Template

Fill in the template with gathered information:
- Replace placeholders with actual values
- Format sections properly (markdown)
- Add current date
- Set appropriate status

### 8. Create Entry

Write the populated template to:
- `$KNOWLEDGE_DIR/decisions/$FILENAME` (for decisions)
- `$KNOWLEDGE_DIR/issues/$FILENAME` (for issues)
- `$KNOWLEDGE_DIR/patterns/$FILENAME` (for patterns)

Create category directory if it doesn't exist.

### 9. Confirm and Next Steps

Show success message with:
- File path where entry was created
- Scope (user vs project)
- Reminder to edit if needed

**If project scope:**
- Remind user to `git add` the file
- Remind user to commit and push to share with team

**Suggest next actions:**
- Edit the file to add more details
- Link related knowledge using `@repo/path` references
- Run `/km-update-agents-md` to refresh AGENTS.md table of contents

## Error Handling

### Not in Git Repository
Show error and exit. Knowledge manager requires git repository context.

### Project Scope Not Enabled (--scope=project)
Show error explaining project scope must be enabled first.
Suggest using `/km-config` to enable it.

### Invalid Scope Flag
Show error for unrecognized --scope value.
Valid values: `user` or `project`.

## Implementation Notes

- Use Write tool to create knowledge files
- Use Bash tool to create directories (`mkdir -p`)
- Use Read tool to load templates
- Validate all user input before creating files
- Show full file paths for easy access
- Format dates as YYYY-MM-DD consistently
