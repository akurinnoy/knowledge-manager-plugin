# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a **Claude Code plugin** that provides a two-scope knowledge management system for documenting architectural decisions, issue resolutions, and common patterns. The plugin integrates with Claude Code through hooks and slash commands.

**Key Concepts:**
- **User Scope**: Personal notes stored in `~/.claude/knowledge/repos/[repo-name]/` (not in git)
- **Project Scope**: Team knowledge stored in `<git-root>/.knowledge/` (committed to git)
- **Knowledge Maturity**: Entries start as personal drafts (user scope) and get promoted to team knowledge (project scope) when validated
- **Cross-Repository Linking**: Projects can link related repositories using `@repo-name/path` reference format

## Architecture

### Plugin Structure

```
.claude-plugin/
  plugin.json         # Plugin manifest (name, version, author)

hooks/
  hooks.json          # Hook registry (SessionStart hook)
  handlers/
    session-start.sh  # Bash script that runs on session start
  lib/
    resolve-knowledge-base.sh  # Scope resolution library

commands/
  km-*.md             # Slash command implementations (Claude prompts)

templates/
  decision.md         # ADR template
  issue-resolution.md # Issue template
  pattern.md          # Pattern template
  AGENTS.md           # AI agent table of contents template

docs/
  km-config-schema.md      # .km-config.json schema
  configuration-guide.md   # Two-scope system guide
```

### How It Works

1. **SessionStart Hook** (`hooks/handlers/session-start.sh`):
   - Detects git repository name
   - Resolves both user and project scope locations using `resolve-knowledge-base.sh`
   - **Checks for AGENTS.md in each scope** (curated table of contents for AI agents)
   - If AGENTS.md exists: loads its full content (~1,500-2,500 tokens)
   - If AGENTS.md missing: falls back to auto-generated metadata summaries (5 recent entries per scope)
   - Loads linked repository knowledge (3 repos max, 3 entries each)
   - Outputs JSON with knowledge context injected into Claude
   - Target performance: <200ms

2. **Slash Commands** (`commands/*.md`):
   - Each `.md` file is a prompt template loaded when user runs `/km-command`
   - Commands receive `{{args}}` variable with user input
   - Commands use `resolve-knowledge-base.sh` to determine scope locations
   - Claude executes the prompt, which guides through interactive flows
   - **Key command: `/km-load`** - Explicitly loads AGENTS.md into current session (useful when SessionStart hook fails or for refreshing context)

3. **Scope Resolution** (`hooks/lib/resolve-knowledge-base.sh`):
   - Provides bash functions for determining knowledge locations
   - Reads config from `~/.claude/settings.json` and `.claude/settings.local.json`
   - Implements priority: local project config > global user config > defaults

### AGENTS.md - AI Agent Table of Contents

**Purpose**: Provide curated, rich summaries of knowledge entries to AI agents at session start.

**Problem it solves**: The default SessionStart hook loads only metadata (titles, dates, file paths). Claude knows files exist but not what they say. AGENTS.md provides structured summaries so Claude understands available knowledge without needing to read individual files.

**Location**:
- User scope: `~/.claude/knowledge/repos/[repo-name]/AGENTS.md`
- Project scope: `<git-root>/.knowledge/AGENTS.md`

**Structure per entry**:
```markdown
### [Decision Title] ([Status], [Date])
**File**: `decisions/YYYY-MM-DD-slug.md`
**Quick Summary**: [1-2 sentence summary]
**Key Points**:
- Chosen option: [what]
- Rationale: [why]
- Trade-offs: [consequences]
**When to reference**: [scenarios where Claude should read full file]
```

**Token Budget**:
- ~150-200 tokens per entry
- Typical knowledge base (10-15 entries): ~1,500-2,500 tokens total
- Replaces variable metadata summaries (~2,730 tokens)
- Predictable, curated content

**Benefits**:
1. **Rich Context**: Claude understands decisions without reading files
2. **Curated Quality**: Manual refinement of summaries
3. **Predictable Size**: Single file per scope, controlled token usage
4. **Backward Compatible**: Falls back to metadata if AGENTS.md missing
5. **Git-Friendly**: Project scope AGENTS.md versioned with team knowledge

**Maintenance**:
- `/km-generate-agents-md` - Create initial AGENTS.md by scanning knowledge
- `/km-update-agents-md` - Refresh after adding/modifying knowledge
- Manual editing encouraged for best quality summaries

**Hook Integration** (session-start.sh lines 110-126, 158-224):
```bash
# Function to load AGENTS.md if it exists
load_agents_md() {
    local scope_path="$1"
    local agents_file="$scope_path/AGENTS.md"

    if [ -f "$agents_file" ]; then
        cat "$agents_file"
        return 0
    else
        return 1
    fi
}

# In build_knowledge_context() loop:
if agents_content=$(load_agents_md "$scope_path"); then
    # AGENTS.md exists - use curated content
    context+="$agents_content\n\n"
else
    # Fall back to auto-generated summaries
    [existing metadata extraction logic]
fi
```

### Configuration Priority

1. `<git-root>/.claude/settings.local.json` (project-specific, committed to git)
2. `~/.claude/settings.json` (user global settings)
3. Built-in defaults

### Key Bash Functions (resolve-knowledge-base.sh)

- `get_user_scope_location()` - Returns `~/.claude/knowledge/repos/[repo-name]`
- `get_project_scope_location()` - Returns `<git-root>/.knowledge` if enabled
- `get_both_scopes()` - Returns both scopes in priority order (project first)
- `is_project_scope()` - Checks if path is in project scope
- `get_scope_label()` - Returns display label for scope

### Permissions Model

The SessionStart hook requires explicit bash command permissions to read knowledge files. Additionally, the Read tool permission enables Claude to directly access knowledge files when explicitly requested. This follows Claude Code's security model where all tool operations must be explicitly allowed.

**Required permissions** (in `.claude/settings.json` or `.claude/settings.local.json`):
```json
{
  "permissions": {
    "allow": [
      "Bash(cat:*)",           // Read AGENTS.md and knowledge files
      "Bash(find:*)",          // Enumerate knowledge directories
      "Bash(grep:*)",          // Extract file metadata
      "Bash(ls:*)",            // Sort files by timestamp
      "Bash(test:*)",          // Check file/directory existence
      "Bash(source:*)",        // Load bash library functions
      "Bash(basename:*)",      // Extract repository names
      "Bash(git rev-parse:*)", // Detect git root directory
      "Read(~/.claude/knowledge/**)"  // Direct file access via Read tool
    ]
  }
}
```

**Why each permission is needed**:
- **`Bash(cat:*)`** - Reads AGENTS.md file content (primary knowledge loading mechanism used by SessionStart hook)
- **`Bash(find:*)`** - Scans knowledge directories for .md files (metadata fallback mode)
- **`Bash(grep:*)`** - Extracts title/date/status from files (metadata fallback mode)
- **`Bash(ls:*)`** - Sorts files by modification time (recent entries first)
- **`Bash(test:*)`** - Checks if files/directories exist using `[ -f ]`, `[ -d ]` operators
- **`Bash(source:*)`** - Loads bash library functions from `resolve-knowledge-base.sh`
- **`Bash(basename:*)`** - Gets repository name from git path
- **`Bash(git rev-parse:*)`** - Detects git repository root directory
- **`Read(~/.claude/knowledge/**)`** - Enables direct file reading when Claude explicitly accesses knowledge files via Read tool

**Permission scope precedence**:
1. **Project**: `<git-root>/.claude/settings.local.json` (highest priority)
2. **Global**: `~/.claude/settings.json`
3. **Default**: Built-in Claude Code defaults (lowest priority)

**Graceful degradation**: Without permissions, the hook still executes but cannot load knowledge. It returns empty context instead of failing. This prevents breaking Claude Code sessions while alerting users to missing permissions.

**Testing permissions**:
```bash
# Test hook manually to verify permission setup
cd /path/to/repo
export CLAUDE_PLUGIN_ROOT=/path/to/knowledge-manager
bash hooks/handlers/session-start.sh | jq -r '.hookSpecificOutput.additionalContext' | wc -c

# Expected results:
# ~12000+ characters - AGENTS.md loaded successfully (permissions working)
# ~2000-5000 characters - Metadata fallback (cat permission missing, but find/grep working)
# ~500 characters - No knowledge loaded (permissions missing)
```

**Configuration locations**:

Users should add permissions to one of:
- **Global (recommended)**: `~/.claude/settings.json` - works for all repositories
- **Per-project**: `<git-root>/.claude/settings.local.json` - fine-grained control per repo
- **Plugin example**: `.claude/settings.local.json` in plugin root - reference template only

See `.claude/README.md` in the plugin directory for a complete permissions template.

## Development Commands

### Testing the Plugin

Since this is a plugin installed via symlink, changes are reflected immediately:

```bash
# Edit files in this repo
vim commands/km-add.md

# Restart Claude Code to reload plugin
# (No build step needed - the plugin is Bash + Markdown)
```

### Testing Hooks

```bash
# Test SessionStart hook manually
cd /path/to/some/git/repo
export CLAUDE_PLUGIN_ROOT=/path/to/knowledge-manager
./hooks/handlers/session-start.sh
```

Expected output: JSON with `hookSpecificOutput.additionalContext` containing knowledge summary.

### Validating Bash Scripts

```bash
# Check bash syntax
bash -n hooks/handlers/session-start.sh
bash -n hooks/lib/resolve-knowledge-base.sh

# Run shellcheck if available
shellcheck hooks/**/*.sh
```

### Testing Commands Locally

Commands are markdown prompts, but you can test the embedded bash:

```bash
# Extract bash code blocks from command and test
# (Bash code is typically in ```bash blocks within the .md files)
```

## Common Development Tasks

### Adding a New Slash Command

1. Create `commands/km-mycommand.md`
2. Use existing commands as templates (they follow similar structure)
3. Include `---\ndescription: ...\n---` frontmatter
4. Write the prompt that Claude will execute
5. Test by running `/km-mycommand` in Claude Code

### Modifying the SessionStart Hook

**Important**: The hook must:
- Execute in <200ms (performance critical)
- Output valid JSON with `hookSpecificOutput.hookEventName` and `additionalContext`
- Handle missing directories gracefully (don't fail if no knowledge exists)
- Use `jq -Rs .` to properly escape markdown for JSON

**Testing changes**:
```bash
cd ~/some-repo-with-knowledge
time bash /path/to/knowledge-manager/hooks/handlers/session-start.sh
```

### Modifying Templates

Templates are in `templates/*.md` and also get copied to `~/.claude/knowledge/.templates/`:

1. Edit `templates/decision.md` (or other template)
2. The next `/km-add` will use the updated template from this repo
3. If user has local templates, they take precedence over plugin templates

### Adding Cross-Repository Features

Cross-repo references use format: `@repo-name/category/file.md`

Key files:
- `.km-config.json` schema: `docs/km-config-schema.md`
- Link command: `commands/km-link-repo.md`
- Session loading: `hooks/handlers/session-start.sh` (lines 210-235)

## Important Implementation Details

### SessionStart Hook JSON Format

The hook MUST output:
```json
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "markdown string here"
  }
}
```

Use `jq -Rs .` to escape the markdown string for JSON.

### Scope Resolution Pattern

All commands should follow this pattern:
```bash
source "${CLAUDE_PLUGIN_ROOT}/hooks/lib/resolve-knowledge-base.sh"
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
PROJECT_SCOPE=$(get_project_scope_location "$GIT_ROOT")
USER_SCOPE=$(get_user_scope_location "$(basename "$GIT_ROOT")")
```

### Cross-Repository Reference Validation

Pattern: `@repo-name/category/filename.md`

Validation approach:
```bash
# Extract references
grep -oE '@[^/]+/[^)]+\.md' "$FILE"

# Parse and check
repo_name=$(echo "$ref" | sed 's/@//' | cut -d'/' -f1)
rel_path=$(echo "$ref" | sed 's/@[^/]*\///')
full_path="$HOME/.claude/knowledge/repos/$repo_name/$rel_path"
test -f "$full_path"
```

### Performance Constraints

- **SessionStart hook**: <200ms total (critical for UX)
- **Knowledge loading**: Max 5 entries per scope per category
- **Related repos**: Max 3 repos, 3 entries each
- Use `find ... | xargs ls -t | head -N` for efficient file listing

## Project-Specific Conventions

### Filename Conventions

- **Decisions**: `YYYY-MM-DD-short-slug.md` (e.g., `2026-01-14-use-redis.md`)
- **Issues**: `YYYY-MM-DD-issue-ref-slug.md` (e.g., `2026-01-10-gh-123-memory-leak.md`)
- **Patterns**: `descriptive-name.md` (e.g., `error-handling-middleware.md`)

### Template Structure

All templates include:
- Frontmatter metadata (Date, Status, etc.)
- Structured sections (Context, Solution, etc.)
- **Related Knowledge** section for `@repo-name/path` references
- **Tags** field (optional, for Obsidian integration)

### Git Integration

Commands that modify project scope (`.knowledge/`) should:
- Use `git rm` when removing files (preserves history)
- Prompt user to manually `git add` when promoting (review before sharing)
- Never auto-commit (user controls commits)

## Testing Strategy

### Manual Testing Checklist

When modifying core functionality:

1. **Hook Loading**:
   - Start Claude in a repo with user scope knowledge
   - Start Claude in a repo with project scope knowledge
   - Start Claude in a repo with both scopes
   - Start Claude in a repo with no knowledge

2. **Scope Selection**:
   - `/km-add` with only user scope available
   - `/km-add` with both scopes available
   - `/km-add --scope=user` (explicit)
   - `/km-add --scope=project` (explicit)

3. **Cross-Repository**:
   - Create entry with `@other-repo/path` reference
   - Validate reference exists vs. doesn't exist
   - `/km-link-repo` to link a repo
   - `/km-search --all` to search across repos

### Edge Cases

- Empty knowledge directories (no entries)
- Missing jq (graceful degradation)
- Not in a git repository
- Project scope disabled
- Corrupted JSON config files
- Very large knowledge bases (100+ entries)

## Troubleshooting Common Issues

### Hook Not Loading Knowledge

Check:
1. Is the hook executable? `chmod +x hooks/handlers/session-start.sh`
2. Does knowledge directory exist? `ls ~/.claude/knowledge/repos/[repo-name]`
3. Are there .md files? `find ~/.claude/knowledge/repos/[repo-name] -name "*.md"`
4. Test hook output: `bash hooks/handlers/session-start.sh | jq .`

### Invalid JSON from Hook

- Ensure all markdown is escaped with `jq -Rs .`
- Check for unmatched quotes in knowledge entry titles
- Test with `bash session-start.sh | jq .` (will show JSON parse errors)

### Scope Not Detected

- Verify git repository: `git rev-parse --show-toplevel`
- Check config files exist and are valid JSON
- Source `resolve-knowledge-base.sh` and test functions directly

### Cross-Repository References Broken

- Use `/km-list-repos --all` to see available repos
- Check exact filename matches (case-sensitive)
- Verify repo name matches `basename` of git root

## Plugin Installation Context

**Where it's installed**: `~/.claude/plugins/local/knowledge-manager/` (symlinked from this repo)

**How to reinstall**:
```bash
ln -sf /path/to/knowledge-manager-plugin ~/.claude/plugins/local/knowledge-manager
```

**How to enable**:
```json
// In ~/.claude/settings.json
{
  "enabledPlugins": {
    "knowledge-manager": true
  }
}
```

## Related Documentation

- `README.md` - User-facing documentation and complete feature guide
- `docs/km-config-schema.md` - JSON schema for `.km-config.json`
- `docs/configuration-guide.md` - Two-scope system detailed guide
