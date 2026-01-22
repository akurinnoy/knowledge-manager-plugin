---
description: Unlink a related repository
argument-hint: <repo-name>
---

# Unlink Related Repository

Remove a repository relationship from the current repository's configuration.

## What This Command Does

Removes a linked repository from `.km-config.json`, stopping:
- Automatic loading of knowledge from that repository at session start
- Inclusion in `/km-search --all` results (unless using specific `--repo` flag)

**Note:** This does NOT delete any knowledge files or cross-repository references in markdown files.

## Usage

```bash
/km-unlink-repo <repo-name>     # Remove specific repository link
/km-unlink-repo                 # Interactive mode - choose from list
```

## Implementation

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

### Step 2: Load Configuration

Check if configuration file exists:

```bash
if [ ! -f "$CONFIG_FILE" ]; then
    echo "No related repositories configured for this project."
    echo "Use /km-link-repo to link repositories."
    exit 0
fi
```

### Step 3: Get Repository to Unlink

**If repository name argument provided:**
- Use the provided name
- Find in manual or detected relationships

**If no argument provided (interactive mode):**
- List all current relationships (manual + detected)
- Display numbered list with details
- Ask: "Which repository would you like to unlink?"

**Interactive list format:**

```
Current Related Repositories:

Manual Links:
  1. konflux-release-data (Priority: 1)
     Reason: Service account dependencies

  2. backend-api (Priority: 3)
     Reason: API contract dependencies

Detected Links:
  3. shared-library (git_submodule)

Which repository would you like to unlink? (1-3 or 'cancel')
```

### Step 4: Verify Repository Exists in Config

```bash
# Check manual relationships
IS_MANUAL=$(jq -r ".relationships.manual[]? | select(.name == \"$REPO_NAME\") | .name" "$CONFIG_FILE" 2>/dev/null)

# Check detected relationships
IS_DETECTED=$(jq -r ".relationships.detected[]? | select(.name == \"$REPO_NAME\") | .name" "$CONFIG_FILE" 2>/dev/null)

if [ -z "$IS_MANUAL" ] && [ -z "$IS_DETECTED" ]; then
    echo "Error: Repository '$REPO_NAME' is not linked to this project."
    echo ""
    echo "Current linked repositories:"
    # List current relationships
    exit 1
fi
```

### Step 5: Show Impact and Confirm

Display what will be removed:

```
Repository to unlink: <repo-name>
Type: <Manual | Detected>

Current configuration:
- Path: <repo-path>
- Reason: <reason> (if manual)
- Priority: <priority> (if manual)
- Detection method: <method> (if detected)

Knowledge summary:
- Decisions: <count>
- Issues: <count>
- Patterns: <count>

Impact of unlinking:
- Knowledge will NOT be loaded automatically at session start
- Cross-repo search will NOT include this repository (unless using --repo flag)
- Existing @<repo-name>/path references in markdown will NOT be removed
- Knowledge files in ~/.claude/knowledge/repos/<repo-name>/ will NOT be deleted

Are you sure you want to unlink '<repo-name>'? (yes/no)
```

If user confirms:
- Proceed to remove
- Otherwise: Cancel and exit

### Step 6: Remove Relationship from Config

**For manual relationships:**

```bash
# Remove from manual array
TMP_FILE=$(mktemp)
jq ".relationships.manual |= map(select(.name != \"$REPO_NAME\"))" "$CONFIG_FILE" > "$TMP_FILE"
mv "$TMP_FILE" "$CONFIG_FILE"
```

**For detected relationships:**

```bash
# Remove from detected array
TMP_FILE=$(mktemp)
jq ".relationships.detected |= map(select(.name != \"$REPO_NAME\"))" "$CONFIG_FILE" > "$TMP_FILE"
mv "$TMP_FILE" "$CONFIG_FILE"
```

**Clean up empty config:**

After removal, check if configuration is empty:

```bash
MANUAL_COUNT=$(jq '.relationships.manual | length' "$CONFIG_FILE" 2>/dev/null)
DETECTED_COUNT=$(jq '.relationships.detected | length' "$CONFIG_FILE" 2>/dev/null)

if [ "$MANUAL_COUNT" -eq 0 ] && [ "$DETECTED_COUNT" -eq 0 ]; then
    # Option 1: Remove entire relationships section
    TMP_FILE=$(mktemp)
    jq 'del(.relationships)' "$CONFIG_FILE" > "$TMP_FILE"
    mv "$TMP_FILE" "$CONFIG_FILE"

    # Option 2: Keep file but show empty state
    # (keeps loading preferences)
fi
```

### Step 7: Report Success

```
✓ Successfully unlinked repository: <repo-name>

The repository has been removed from your configuration.

Knowledge impact:
- <repo-name> will no longer be loaded at session start
- Use /km-search --repo=<repo-name> to explicitly search this repo
- Knowledge files remain at ~/.claude/knowledge/repos/<repo-name>/

Remaining linked repositories: <count>

To see all linked repositories:
  /km-list-repos

To link this repository again:
  /km-link-repo <repo-name>
```

### Step 8: Check for Orphaned References (Optional)

Optionally scan current repository's knowledge for references to the unlinked repo:

```bash
REFERENCES=$(grep -r "@$REPO_NAME/" "$KNOWLEDGE_BASE/repos/$PROJECT" 2>/dev/null | wc -l | tr -d ' ')

if [ "$REFERENCES" -gt 0 ]; then
    echo ""
    echo "Note: Found $REFERENCES reference(s) to @$REPO_NAME/ in your knowledge base."
    echo "These references will still work, but you may want to review them."
    echo ""
    echo "To find these references:"
    echo "  /km-search \"@$REPO_NAME/\""
fi
```

## Output Examples

### Example 1: Interactive Mode

```bash
user: /km-unlink-repo

A: Current Related Repositories:

Manual Links:
  1. konflux-release-data (Priority: 1)
     Reason: Service account dependencies

  2. backend-api (Priority: 3)
     Reason: API contract dependencies

Detected Links:
  3. shared-library (git_submodule)

Which repository would you like to unlink? (1-3 or 'cancel')

user: 2

A: Repository to unlink: backend-api
Type: Manual

Current configuration:
- Path: /home/user/projects/backend-api
- Reason: API contract dependencies
- Priority: 3

Knowledge summary:
- Decisions: 12
- Issues: 8
- Patterns: 3

Impact of unlinking:
- Knowledge will NOT be loaded automatically at session start
- Cross-repo search will NOT include this repository
- Existing @backend-api/path references will NOT be removed

Are you sure you want to unlink 'backend-api'? (yes/no)

user: yes

A: ✓ Successfully unlinked repository: backend-api

The repository has been removed from your configuration.

Remaining linked repositories: 2

To see all linked repositories:
  /km-list-repos
```

### Example 2: Direct Unlink

```bash
user: /km-unlink-repo konflux-release-data

A: Repository to unlink: konflux-release-data
Type: Manual

Current configuration:
- Path: /home/user/projects/related-service
- Reason: Service account dependencies
- Priority: 1

Knowledge summary:
- Decisions: 5
- Issues: 2
- Patterns: 1

Are you sure you want to unlink 'konflux-release-data'? (yes/no)

user: yes

A: ✓ Successfully unlinked repository: konflux-release-data

Note: Found 3 reference(s) to @konflux-release-data/ in your knowledge base.
These references will still work, but you may want to review them.

To find these references:
  /km-search "@konflux-release-data/"

Remaining linked repositories: 1
```

### Example 3: Repository Not Linked

```bash
user: /km-unlink-repo unknown-repo

A: Error: Repository 'unknown-repo' is not linked to this project.

Current linked repositories:
- konflux-release-data
- backend-api

To see details of linked repositories:
  /km-list-repos

To link a new repository:
  /km-link-repo <repo-name>
```

### Example 4: No Linked Repositories

```bash
user: /km-unlink-repo

A: No related repositories configured for this project.

Use /km-link-repo to link repositories.
```

## Advanced Features

### Force Unlink (Skip Confirmation)

```bash
/km-unlink-repo <repo-name> --force
```

Skips the confirmation prompt and removes immediately.

### Unlink Multiple Repositories

```bash
/km-unlink-repo repo1 repo2 repo3
```

Removes multiple repositories in one command.

### Show References Before Unlinking

```bash
/km-unlink-repo <repo-name> --show-refs
```

Shows all references to the repository before unlinking:

```
Found 5 references to @konflux-release-data/:

1. decisions/2026-01-08-tekton-pipelines.md:15
   [Service Accounts](@konflux-release-data/decisions/2026-01-10-service-accounts.md)

2. decisions/2026-01-08-tekton-pipelines.md:28
   [RBAC Policy](@konflux-release-data/decisions/2026-01-09-rbac.md)

...

Proceed with unlinking? (yes/no)
```

## Error Handling

### Not in Git Repository

```
Error: Must be in a git repository to manage repository links.

Current directory is not a git repository. Please:
1. Navigate to a git repository
2. Run /km-unlink-repo again
```

### No Configuration File

```
No related repositories configured for this project.

Use /km-link-repo to link repositories.
```

### jq Not Available

```
Error: jq command not found.

The knowledge manager plugin requires jq for JSON processing.
Please install jq:
- macOS: brew install jq
- Linux: apt-get install jq or yum install jq
```

### File Permission Error

```
Error: Cannot write to configuration file.

Path: ~/.claude/knowledge/repos/<repo-name>/.km-config.json
Permission: Read-only

Please check file permissions and try again.
```

## Important Notes

### What Gets Removed

- ✓ Repository entry from `.km-config.json`
- ✓ Auto-loading at session start
- ✓ Inclusion in default cross-repo search

### What Stays

- ✓ Knowledge files at `~/.claude/knowledge/repos/<repo-name>/`
- ✓ Cross-repository references (`@repo-name/path`) in markdown files
- ✓ Ability to manually search the repo with `--repo` flag

### Re-linking

You can always re-link a repository later with:

```bash
/km-link-repo <repo-name>
```

The previous configuration (reason, priority) will not be restored automatically.

## See Also

- `/km-link-repo` - Link a related repository
- `/km-list-repos` - View all linked repositories
- `/km-search --repo=<name>` - Search specific repository
- Configuration schema: `docs/km-config-schema.md`
