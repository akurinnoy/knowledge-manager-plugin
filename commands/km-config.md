---
description: Configure knowledge base scopes and settings
argument-hint: [command]
---

# Configure Knowledge Base

I'll help you configure knowledge base scopes and settings.

Arguments: {{args}}

## Available Commands

- (no args) - Interactive configuration wizard
- `list` - Show current configuration
- `enable-project-scope [path]` - Enable project scope for current repository
- `disable-project-scope` - Disable project scope
- `set-user-scope <path>` - Change user scope location
- `show-settings` - Show raw settings files

## Implementation

When this command is invoked, I will:

### Parse Command

```bash
# Source the resolution library
source "${CLAUDE_PLUGIN_ROOT}/hooks/lib/resolve-knowledge-base.sh"

# Detect project
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || echo "")
PROJECT=$(basename "$GIT_ROOT" 2>/dev/null || echo "")

# Parse command
COMMAND="{{args}}"

# Trim whitespace
COMMAND=$(echo "$COMMAND" | xargs)
```

## Commands

### Interactive Mode (no arguments)

If no arguments provided, run interactive configuration wizard:

```bash
echo "Knowledge Manager Configuration"
echo "================================"
echo ""
echo "What would you like to configure?"
echo ""
echo "  1. Enable project scope (team knowledge in git)"
echo "  2. Disable project scope"
echo "  3. Change user scope location"
echo "  4. Show current configuration"
echo "  5. Exit"
echo ""
echo "Enter choice (1-5):"

read -r CHOICE

case $CHOICE in
    1)
        # Enable project scope
        ;;
    2)
        # Disable project scope
        ;;
    3)
        # Change user scope
        ;;
    4)
        # Show configuration
        ;;
    5)
        exit 0
        ;;
    *)
        echo "Invalid choice"
        exit 1
        ;;
esac
```

### List Configuration

**Command:** `/km-config list`

Show current configuration for the repository:

```bash
echo "Knowledge Base Configuration"
echo "============================"
echo ""

# Get current scopes
if [ -n "$GIT_ROOT" ]; then
    PROJECT_SCOPE=$(get_project_scope_location "$GIT_ROOT")
    USER_SCOPE=$(get_user_scope_location "$PROJECT")

    echo "Repository: $PROJECT"
    echo "Git root: $GIT_ROOT"
    echo ""

    # Project scope status
    if [ -n "$PROJECT_SCOPE" ]; then
        echo "✓ Project Scope: ENABLED"
        echo "  Location: $PROJECT_SCOPE"
        echo "  Status: Team knowledge (committed to git)"

        # Check if directory exists
        if [ -d "$PROJECT_SCOPE" ]; then
            ENTRY_COUNT=$(find "$PROJECT_SCOPE" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
            echo "  Entries: $ENTRY_COUNT"
        else
            echo "  Entries: 0 (directory not created yet)"
        fi
    else
        echo "✗ Project Scope: DISABLED"
        echo "  To enable: /km-config enable-project-scope"
    fi

    echo ""

    # User scope status
    echo "✓ User Scope: ENABLED (default)"
    echo "  Location: $USER_SCOPE"
    echo "  Status: Personal notes (not committed to git)"

    if [ -d "$USER_SCOPE" ]; then
        ENTRY_COUNT=$(find "$USER_SCOPE" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
        echo "  Entries: $ENTRY_COUNT"
    else
        echo "  Entries: 0 (directory not created yet)"
    fi
else
    echo "Not in a git repository"
    echo ""

    # Show global user scope only
    USER_SCOPE="$HOME/.claude/knowledge"
    echo "✓ User Scope: ENABLED (default)"
    echo "  Location: $USER_SCOPE"
    echo "  Status: Personal notes"
fi

echo ""
echo "Configuration files:"
echo "  Global: ~/.claude/settings.json"

if [ -n "$GIT_ROOT" ]; then
    LOCAL_SETTINGS="$GIT_ROOT/.claude/settings.local.json"
    if [ -f "$LOCAL_SETTINGS" ]; then
        echo "  Local:  $LOCAL_SETTINGS (active)"
    else
        echo "  Local:  $LOCAL_SETTINGS (not created)"
    fi
fi
```

**Example output:**

```
Knowledge Base Configuration
============================

Repository: my-project
Git root: ~/my-project

✓ Project Scope: ENABLED
  Location: ~/my-project/.knowledge
  Status: Team knowledge (committed to git)
  Entries: 5

✓ User Scope: ENABLED (default)
  Location: ~/.claude/knowledge/repos/my-project
  Status: Personal notes (not committed to git)
  Entries: 3

Configuration files:
  Global: ~/.claude/settings.json
  Local:  ~/my-project/.claude/settings.local.json (active)
```

### Enable Project Scope

**Command:** `/km-config enable-project-scope [path]`

Enable project scope for the current repository:

```bash
# Check if in git repository
if [ -z "$GIT_ROOT" ]; then
    echo "Error: Must be in a git repository to enable project scope"
    exit 1
fi

# Parse path argument (default: .knowledge)
PROJECT_PATH=$(echo "{{args}}" | awk '{print $2}')
if [ -z "$PROJECT_PATH" ]; then
    PROJECT_PATH=".knowledge"
fi

# Create .claude directory if it doesn't exist
CLAUDE_DIR="$GIT_ROOT/.claude"
mkdir -p "$CLAUDE_DIR"

# Create or update settings.local.json
SETTINGS_FILE="$CLAUDE_DIR/settings.local.json"

if [ -f "$SETTINGS_FILE" ]; then
    # Update existing file
    if command -v jq &> /dev/null; then
        jq '.knowledgeManager.projectScope.enabled = true | .knowledgeManager.projectScope.path = "'$PROJECT_PATH'"' "$SETTINGS_FILE" > "$SETTINGS_FILE.tmp"
        mv "$SETTINGS_FILE.tmp" "$SETTINGS_FILE"
    else
        echo "Warning: jq not found, creating new settings file"
    fi
fi

# Create settings file if it doesn't exist or jq not available
if [ ! -f "$SETTINGS_FILE" ] || [ ! -s "$SETTINGS_FILE" ]; then
    cat > "$SETTINGS_FILE" << EOF
{
  "knowledgeManager": {
    "projectScope": {
      "enabled": true,
      "path": "$PROJECT_PATH",
      "structure": "nested"
    }
  }
}
EOF
fi

# Create project scope directory structure
PROJECT_SCOPE_DIR="$GIT_ROOT/$PROJECT_PATH"
mkdir -p "$PROJECT_SCOPE_DIR"/{decisions,issues,patterns}

# Create .gitkeep files to ensure directories are tracked
touch "$PROJECT_SCOPE_DIR/decisions/.gitkeep"
touch "$PROJECT_SCOPE_DIR/issues/.gitkeep"
touch "$PROJECT_SCOPE_DIR/patterns/.gitkeep"

# Show success message
echo "✓ Project scope enabled!"
echo ""
echo "Configuration:"
echo "  Location: $PROJECT_SCOPE_DIR"
echo "  Structure:"
echo "    - decisions/"
echo "    - issues/"
echo "    - patterns/"
echo ""
echo "Settings file created: $SETTINGS_FILE"
echo ""
echo "Next steps:"
echo "  1. Review the settings: cat $SETTINGS_FILE"
echo "  2. Add to git: git add .claude/settings.local.json $PROJECT_PATH/"
echo "  3. Commit: git commit -m 'chore: enable knowledge base project scope'"
echo "  4. Create your first team knowledge entry: /km-add --scope=project"
echo ""
echo "Note: The $PROJECT_PATH/ directory is now tracked in git and will be shared with your team."
```

**Example:**

```
User: /km-config enable-project-scope

Claude: ✓ Project scope enabled!

        Configuration:
          Location: ~/my-project/.knowledge
          Structure:
            - decisions/
            - issues/
            - patterns/

        Settings file created: ~/my-project/.claude/settings.local.json

        Next steps:
          1. Review the settings: cat ~/my-project/.claude/settings.local.json
          2. Add to git: git add .claude/settings.local.json .knowledge/
          3. Commit: git commit -m 'chore: enable knowledge base project scope'
          4. Create your first team knowledge entry: /km-add --scope=project

        Note: The .knowledge/ directory is now tracked in git and will be shared with your team.
```

**With custom path:**

```
User: /km-config enable-project-scope docs/knowledge

Claude: ✓ Project scope enabled!

        Configuration:
          Location: ~/my-project/docs/knowledge
          Structure:
            - decisions/
            - issues/
            - patterns/
        ...
```

### Disable Project Scope

**Command:** `/km-config disable-project-scope`

Disable project scope (team knowledge):

```bash
# Check if in git repository
if [ -z "$GIT_ROOT" ]; then
    echo "Error: Must be in a git repository"
    exit 1
fi

# Check if project scope is currently enabled
PROJECT_SCOPE=$(get_project_scope_location "$GIT_ROOT")
if [ -z "$PROJECT_SCOPE" ]; then
    echo "Project scope is already disabled"
    exit 0
fi

# Warn about existing entries
if [ -d "$PROJECT_SCOPE" ]; then
    ENTRY_COUNT=$(find "$PROJECT_SCOPE" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')

    if [ "$ENTRY_COUNT" -gt 0 ]; then
        echo "Warning: Project scope contains $ENTRY_COUNT knowledge entries"
        echo "Location: $PROJECT_SCOPE"
        echo ""
        echo "Disabling project scope will:"
        echo "  - Keep existing files in place (no data loss)"
        echo "  - Stop loading them at session start"
        echo "  - Stop showing them in /km-list"
        echo ""
        echo "Are you sure you want to disable? (y/N)"
        read -r CONFIRM

        if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
            echo "Cancelled"
            exit 0
        fi
    fi
fi

# Update settings file
SETTINGS_FILE="$GIT_ROOT/.claude/settings.local.json"

if [ -f "$SETTINGS_FILE" ] && command -v jq &> /dev/null; then
    jq '.knowledgeManager.projectScope.enabled = false' "$SETTINGS_FILE" > "$SETTINGS_FILE.tmp"
    mv "$SETTINGS_FILE.tmp" "$SETTINGS_FILE"

    echo "✓ Project scope disabled"
    echo ""
    echo "Settings updated: $SETTINGS_FILE"
    echo ""
    echo "Notes:"
    echo "  - Existing files remain in $PROJECT_SCOPE"
    echo "  - They will not be loaded in future sessions"
    echo "  - Use /km-config enable-project-scope to re-enable"
else
    echo "Error: Settings file not found or jq not available"
    exit 1
fi
```

### Change User Scope Location

**Command:** `/km-config set-user-scope <path>`

Change the global user scope location:

```bash
# Parse path argument
NEW_PATH=$(echo "{{args}}" | awk '{print $2}')

if [ -z "$NEW_PATH" ]; then
    echo "Error: Path required"
    echo "Usage: /km-config set-user-scope <path>"
    exit 1
fi

# Expand tilde
NEW_PATH="${NEW_PATH/#\~/$HOME}"

# Validate path is absolute
if [[ "$NEW_PATH" != /* ]]; then
    echo "Error: Path must be absolute (start with /)"
    echo "Example: /km-config set-user-scope ~/.claude/my-knowledge"
    exit 1
fi

# Check current user scope
CURRENT_SCOPE="$HOME/.claude/knowledge"
SETTINGS_FILE="$HOME/.claude/settings.json"

if [ -f "$SETTINGS_FILE" ] && command -v jq &> /dev/null; then
    CURRENT_SCOPE=$(jq -r '.knowledgeManager.userScope // "~/.claude/knowledge"' "$SETTINGS_FILE")
fi

echo "Changing user scope location"
echo ""
echo "  Current: $CURRENT_SCOPE"
echo "  New:     $NEW_PATH"
echo ""

# Check if current scope has data
if [ -d "$CURRENT_SCOPE/repos" ]; then
    REPO_COUNT=$(find "$CURRENT_SCOPE/repos" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')

    if [ "$REPO_COUNT" -gt 0 ]; then
        echo "Warning: Current user scope contains knowledge for $REPO_COUNT repositories"
        echo ""
        echo "You should migrate your existing knowledge:"
        echo "  mv $CURRENT_SCOPE/repos/* $NEW_PATH/repos/"
        echo ""
        echo "Continue anyway? (y/N)"
        read -r CONFIRM

        if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
            echo "Cancelled"
            exit 0
        fi
    fi
fi

# Create new directory structure
mkdir -p "$NEW_PATH/repos"
mkdir -p "$NEW_PATH/.templates"

# Update global settings
mkdir -p "$HOME/.claude"

if [ -f "$SETTINGS_FILE" ]; then
    if command -v jq &> /dev/null; then
        jq '.knowledgeManager.userScope = "'$NEW_PATH'"' "$SETTINGS_FILE" > "$SETTINGS_FILE.tmp"
        mv "$SETTINGS_FILE.tmp" "$SETTINGS_FILE"
    fi
else
    cat > "$SETTINGS_FILE" << EOF
{
  "knowledgeManager": {
    "userScope": "$NEW_PATH"
  }
}
EOF
fi

echo "✓ User scope location updated"
echo ""
echo "Settings file: $SETTINGS_FILE"
echo "New location: $NEW_PATH"
echo ""
echo "Don't forget to migrate existing knowledge if needed!"
```

### Show Settings

**Command:** `/km-config show-settings`

Show raw settings files:

```bash
echo "Knowledge Manager Settings"
echo "=========================="
echo ""

# Global settings
GLOBAL_SETTINGS="$HOME/.claude/settings.json"
echo "Global settings: $GLOBAL_SETTINGS"

if [ -f "$GLOBAL_SETTINGS" ]; then
    echo "---"
    cat "$GLOBAL_SETTINGS"
    echo "---"
else
    echo "(file does not exist - using defaults)"
fi

echo ""

# Local settings (if in git repo)
if [ -n "$GIT_ROOT" ]; then
    LOCAL_SETTINGS="$GIT_ROOT/.claude/settings.local.json"
    echo "Local settings: $LOCAL_SETTINGS"

    if [ -f "$LOCAL_SETTINGS" ]; then
        echo "---"
        cat "$LOCAL_SETTINGS"
        echo "---"
    else
        echo "(file does not exist - project scope disabled)"
    fi
else
    echo "Not in a git repository (no local settings)"
fi
```

## Configuration File Schema

### Global Settings (~/.claude/settings.json)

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
- `userScope` - Path to user-scoped knowledge (default: `~/.claude/knowledge`)
- `projectScope.enabled` - Global default for project scope (default: `false`)
- `projectScope.defaultPath` - Default path for new project scopes (default: `.knowledge`)
- `searchBothScopes` - Whether to search both scopes by default (default: `true`)

### Local Settings (<git-root>/.claude/settings.local.json)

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
- `projectScope.enabled` - Enable project scope for this repository (required)
- `projectScope.path` - Relative path from git root (default: `.knowledge`)
- `projectScope.structure` - Directory structure: `"nested"` or `"flat"` (default: `"nested"`)

## Example Usage

### Setup Project Scope for Team Knowledge

```
User: cd ~/my-project
User: /km-config enable-project-scope

Claude: ✓ Project scope enabled!

        Configuration:
          Location: ~/my-project/.knowledge
          ...

User: git add .claude/settings.local.json .knowledge/
User: git commit -m 'chore: enable knowledge base'
User: git push
```

### Check Current Configuration

```
User: /km-config list

Claude: Knowledge Base Configuration
        ============================

        Repository: my-project
        Git root: ~/my-project

        ✓ Project Scope: ENABLED
          Location: ~/my-project/.knowledge
          Status: Team knowledge (committed to git)
          Entries: 5

        ✓ User Scope: ENABLED (default)
          Location: ~/.claude/knowledge/repos/my-project
          Status: Personal notes (not committed to git)
          Entries: 3
        ...
```

## See Also

- `/km-add` - Create knowledge entries (with scope selection)
- `/km-move` - Move entries between scopes
- `/km-list` - List entries from both scopes
