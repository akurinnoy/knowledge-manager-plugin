---
description: Link a related repository for cross-repository knowledge sharing
argument-hint: <repo-name>
---

# Link Related Repository

Establish an explicit relationship between the current repository and another repository for cross-repository knowledge linking.

## What This Command Does

Creates or updates the `.km-config.json` configuration file to link the current repository with another repository. This enables:
- Cross-repository knowledge references using `@repo-name/path` format
- Automatic loading of knowledge from related repositories at session start
- Cross-repository search with `/km-search --all`

## Usage

```bash
/km-link-repo                          # Interactive mode
/km-link-repo <repo-name>              # Quick link with auto-detection
/km-link-repo <repo-name> <repo-path>  # Explicit path
```

## Implementation

When invoked, I will:

### Step 1: Detect Current Repository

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

# Get user scope location (where .km-config.json lives)
USER_SCOPE=$(get_user_scope_location "$PROJECT")
CONFIG_FILE="$USER_SCOPE/.km-config.json"
```

**Note:** Cross-repository links are always stored in user scope, as they represent personal knowledge relationships.

### Step 2: Get Repository to Link

**If repository name argument provided:**
- Use the provided name
- Auto-detect path by searching:
  1. Same parent directory as current repo
  2. Current directory's siblings
  3. Common workspace directories (`~/Workspace`, `~/Projects`, etc.)
  4. Git submodules in current repo

**If no argument provided (interactive mode):**
- Scan for potential repositories:
  1. Git submodules in current repo
  2. Sibling directories with git repos
  3. Existing knowledge repos at `~/.claude/knowledge/repos/`
- Display numbered list of detected repositories
- Ask: "Which repository would you like to link?"
- Allow manual input if desired repo not listed

### Step 3: Verify Repository

- Check if repository path exists
- Check if it's a valid git repository
- Check if knowledge exists at `~/.claude/knowledge/repos/<repo-name>/`

If repository exists but has no knowledge:
- Warn: "Repository '<repo-name>' has no knowledge entries yet"
- Ask: "Link anyway?" (Yes/No)

### Step 4: Gather Relationship Details

Ask the user (with sensible defaults):

1. **Reason** (optional):
   - Prompt: "Why is this repository related? (e.g., 'Service account dependencies', 'Shared architecture')"
   - Default: "" (empty)
   - Purpose: Helps understand the relationship

2. **Priority** (optional):
   - Prompt: "Priority for loading (1=highest, 10=lowest)?"
   - Default: 5 (medium priority)
   - Purpose: Determines loading order when multiple repos are linked

3. **Auto-load** (optional):
   - Prompt: "Auto-load knowledge from this repo at session start?"
   - Default: Yes
   - Purpose: Whether to include in session start context

### Step 5: Update Configuration

Create or update `.km-config.json`:

**If file doesn't exist:**
```json
{
  "version": "1.0",
  "repository": {
    "name": "current-repo",
    "path": "/absolute/path/to/current/repo"
  },
  "relationships": {
    "manual": [
      {
        "name": "linked-repo",
        "path": "/absolute/path/to/linked/repo",
        "reason": "User-provided reason",
        "priority": 5,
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

**If file exists:**
- Read existing configuration with `jq`
- Add new relationship to `relationships.manual` array
- Check for duplicates (same repo name)
- If duplicate: ask "Update existing link?" (Yes/No)
- Write updated configuration

**Implementation using jq:**

```bash
# Create new relationship object
NEW_RELATIONSHIP=$(cat <<EOF
{
  "name": "$REPO_NAME",
  "path": "$REPO_PATH",
  "reason": "$REASON",
  "priority": $PRIORITY,
  "auto_load": $AUTO_LOAD
}
EOF
)

# Update config file
if [ ! -f "$CONFIG_FILE" ]; then
    # Create new config
    mkdir -p "$(dirname "$CONFIG_FILE")"
    cat > "$CONFIG_FILE" <<EOF
{
  "version": "1.0",
  "repository": {
    "name": "$PROJECT",
    "path": "$(git rev-parse --show-toplevel 2>/dev/null)"
  },
  "relationships": {
    "manual": [
      $NEW_RELATIONSHIP
    ]
  },
  "loading": {
    "max_related_repos": 3,
    "entries_per_related_repo": 3,
    "auto_load_detected": true
  }
}
EOF
else
    # Check for existing link
    EXISTING=$(jq -r ".relationships.manual[]? | select(.name == \"$REPO_NAME\") | .name" "$CONFIG_FILE" 2>/dev/null)

    if [ -n "$EXISTING" ]; then
        # Update existing link
        TMP_FILE=$(mktemp)
        jq ".relationships.manual |= map(if .name == \"$REPO_NAME\" then $NEW_RELATIONSHIP else . end)" "$CONFIG_FILE" > "$TMP_FILE"
        mv "$TMP_FILE" "$CONFIG_FILE"
    else
        # Add new link
        TMP_FILE=$(mktemp)
        jq ".relationships.manual += [$NEW_RELATIONSHIP]" "$CONFIG_FILE" > "$TMP_FILE"
        mv "$TMP_FILE" "$CONFIG_FILE"
    fi
fi
```

### Step 6: Verify and Report

After updating configuration:

1. **Count knowledge entries in linked repository:**
   ```bash
   DECISIONS=$(find "$KNOWLEDGE_BASE/repos/$REPO_NAME/decisions" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
   ISSUES=$(find "$KNOWLEDGE_BASE/repos/$REPO_NAME/issues" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
   PATTERNS=$(find "$KNOWLEDGE_BASE/repos/$REPO_NAME/patterns" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
   ```

2. **Display confirmation:**
   ```
   ✓ Successfully linked repository: <repo-name>

   Details:
   - Repository: <repo-name>
   - Path: <repo-path>
   - Reason: <reason>
   - Priority: <priority>
   - Auto-load: <yes/no>

   Knowledge Summary:
   - Decisions: <count>
   - Issues: <count>
   - Patterns: <count>

   This knowledge will be loaded automatically at session start.

   Next steps:
   - Use @<repo-name>/decisions/file.md format to reference entries
   - Run /km-list-repos to see all linked repositories
   - Run /km-search --all to search across all repos
   ```

3. **Suggest preview:**
   - Ask: "Would you like to preview what knowledge would be loaded from this repo?"
   - If yes: Show top 3 most recent entries from each category

## Error Handling

### Repository Not Found
```
Error: Repository '<repo-name>' not found.

Searched in:
- ~/Workspace/<repo-name>
- ~/Projects/<repo-name>
- (parent directory)/<repo-name>

Please provide the full path: /km-link-repo <repo-name> /full/path/to/repo
```

### Not in Git Repository
```
Error: Must be in a git repository to link repositories.

Current directory is not a git repository. Please:
1. Navigate to a git repository
2. Run /km-link-repo again
```

### Invalid Repository Path
```
Error: '<path>' is not a valid git repository.

The provided path exists but is not a git repository.
Please check the path and try again.
```

### jq Not Available
```
Error: jq command not found.

The knowledge manager plugin requires jq for JSON processing.
Please install jq:
- macOS: brew install jq
- Linux: apt-get install jq or yum install jq
```

## Examples

### Example 1: Interactive Mode

```bash
user: /km-link-repo

assistant: I'll help you link a related repository.

Current repository: devspaces-images

Detected potential repositories:
1. konflux-release-data (sibling directory)
2. shared-library (git submodule)
3. backend-api (existing knowledge)

Which repository would you like to link? (1-3, or enter name manually)
user: 1

assistant: Linking 'konflux-release-data'...

Why is this repository related? (optional)
user: Service account dependencies

Priority for loading (1=highest, 10=lowest)? [default: 5]
user: 1

Auto-load knowledge at session start? [Y/n]
user: y

assistant: ✓ Successfully linked repository: konflux-release-data

Details:
- Repository: konflux-release-data
- Path: /home/user/projects/related-service
- Reason: Service account dependencies
- Priority: 1
- Auto-load: yes

Knowledge Summary:
- Decisions: 5
- Issues: 2
- Patterns: 1

This knowledge will be loaded automatically at session start.
```

### Example 2: Quick Link

```bash
user: /km-link-repo konflux-release-data

assistant: Found repository: konflux-release-data
Path: /home/user/projects/related-service

Why is this repository related? (optional)
user: Required for pipeline configuration

assistant: ✓ Successfully linked repository: konflux-release-data

Details:
- Repository: konflux-release-data
- Path: /home/user/projects/related-service
- Reason: Required for pipeline configuration
- Priority: 5 (default)
- Auto-load: yes

Knowledge Summary:
- Decisions: 5
- Issues: 2
- Patterns: 1
```

### Example 3: Explicit Path

```bash
user: /km-link-repo backend-api ~/Projects/backend-api

assistant: ✓ Successfully linked repository: backend-api

Details:
- Repository: backend-api
- Path: /Users/user/Projects/backend-api
- Priority: 5 (default)
- Auto-load: yes

Knowledge Summary:
- Decisions: 12
- Issues: 8
- Patterns: 3
```

## See Also

- `/km-list-repos` - View all linked repositories
- `/km-unlink-repo` - Remove a repository link
- `/km-search --all` - Search across all linked repositories
- Configuration schema: `docs/km-config-schema.md`
