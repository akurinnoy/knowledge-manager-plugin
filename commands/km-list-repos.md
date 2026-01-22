---
description: List all linked repositories and their knowledge summaries
argument-hint: [--all]
---

# List Related Repositories

Display all repositories linked to the current repository and their knowledge summaries.

## What This Command Does

Shows:
- Current repository information
- Manually linked repositories with their configuration
- Auto-detected repositories (git submodules, etc.)
- Knowledge summary for each linked repository
- Loading configuration and priorities

## Usage

```bash
/km-list-repos          # List related repos for current project
/km-list-repos --all    # List all repos with knowledge
```

## Implementation

### Step 1: Determine Mode

Check for `--all` flag in arguments:
- If `--all`: List all repositories with knowledge at `~/.claude/knowledge/repos/`
- Otherwise: List related repositories for current project only

### Step 2: Get Current Repository

```bash
# Source the resolution library
source "${CLAUDE_PLUGIN_ROOT}/hooks/lib/resolve-knowledge-base.sh"

# Detect project (if in git repo)
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || echo "")

if [ -z "$GIT_ROOT" ] && [[ "{{args}}" != *"--all"* ]]; then
    echo "Error: Not in a git repository"
    echo "Use /km-list-repos --all to see all repositories with knowledge"
    exit 1
fi

if [ -n "$GIT_ROOT" ]; then
    PROJECT=$(basename "$GIT_ROOT")
    USER_SCOPE=$(get_user_scope_location "$PROJECT")
    CONFIG_FILE="$USER_SCOPE/.km-config.json"
fi
```

### Step 3: Display Current Repository Info

```
Repository: <repo-name>
Git Path: /full/path/to/repo

Knowledge Scopes:
  User Scope: ~/.claude/knowledge/repos/<repo-name>/
    - Decisions: <count> (<count> accepted, <count> proposed)
    - Issues: <count>
    - Patterns: <count>

  Project Scope: ~/repo/.knowledge/  [ENABLED/DISABLED]
    - Decisions: <count> (<count> accepted, <count> proposed)
    - Issues: <count>
- Patterns: <count>
```

### Step 4: Load and Display Relationships

**If config file exists:**

```bash
# Load manual relationships
MANUAL_REPOS=$(jq -r '.relationships.manual[]? | @json' "$CONFIG_FILE" 2>/dev/null)

# Load detected relationships
DETECTED_REPOS=$(jq -r '.relationships.detected[]? | @json' "$CONFIG_FILE" 2>/dev/null)

# Load loading preferences
MAX_REPOS=$(jq -r '.loading.max_related_repos // 3' "$CONFIG_FILE" 2>/dev/null)
ENTRIES_PER_REPO=$(jq -r '.loading.entries_per_related_repo // 3' "$CONFIG_FILE" 2>/dev/null)
```

**Display format:**

```
Related Repositories:

Manual Links (<count>):
  1. <repo-name> (Priority: <priority>)
     Path: <repo-path>
     Reason: <reason>
     Auto-load: <yes/no>
     Knowledge: <decisions> decisions, <issues> issues, <patterns> patterns
     Status: <Active | No knowledge | Path not found>

  2. <repo-name> (Priority: <priority>)
     ...

Detected Links (<count>):
  3. <repo-name> (<detection-method>)
     Path: <repo-path>
     Auto-load: <yes/no>
     Knowledge: <decisions> decisions, <issues> issues, <patterns> patterns
     Last Detected: <timestamp>

Loading Configuration:
- Maximum repos to load: <max_repos>
- Entries per repo: <entries_per_repo>
- Auto-load detected: <yes/no>

Note: At session start, top <max_repos> repos by priority will be loaded.
Manually linked repos with higher priority (lower number) are loaded first.
```

**If no relationships exist:**

```
No related repositories configured.

To link a repository, use:
  /km-link-repo <repo-name>

To auto-detect relationships (git submodules), ensure your .gitmodules file is present.
```

### Step 5: Calculate Knowledge Counts

For each related repository:

```bash
count_knowledge() {
    local repo_name="$1"
    local knowledge_dir="$KNOWLEDGE_BASE/repos/$repo_name"

    if [ ! -d "$knowledge_dir" ]; then
        echo "0,0,0,no_knowledge"
        return
    fi

    local decisions=$(find "$knowledge_dir/decisions" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
    local issues=$(find "$knowledge_dir/issues" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
    local patterns=$(find "$knowledge_dir/patterns" -name "*.md" -type f 2>/dev/null | wc -l | tr -d ' ')

    echo "$decisions,$issues,$patterns,active"
}
```

### Step 6: Show Status Indicators

For each repository, show status:
- **Active**: Repository has knowledge and path exists
- **No knowledge**: Repository path exists but no knowledge entries
- **Path not found**: Configured path doesn't exist
- **Unreachable**: Path exists but is not accessible

### Step 7: --all Mode Implementation

When `--all` flag is provided:

```bash
# List all repositories with knowledge
KNOWLEDGE_REPOS=$(find "$KNOWLEDGE_BASE/repos" -mindepth 1 -maxdepth 1 -type d -exec basename {} \;)

echo "All Repositories with Knowledge:"
echo ""

for repo in $KNOWLEDGE_REPOS; do
    # Count knowledge
    COUNTS=$(count_knowledge "$repo")
    DECISIONS=$(echo "$COUNTS" | cut -d',' -f1)
    ISSUES=$(echo "$COUNTS" | cut -d',' -f2)
    PATTERNS=$(echo "$COUNTS" | cut -d',' -f3)

    # Check if linked to current repo
    LINKED=""
    if [ -f "$CONFIG_FILE" ]; then
        IS_LINKED=$(jq -r ".relationships.manual[]? | select(.name == \"$repo\") | .name" "$CONFIG_FILE" 2>/dev/null)
        if [ -n "$IS_LINKED" ]; then
            LINKED=" [linked to current repo]"
        fi
    fi

    echo "$repo$LINKED"
    echo "  Decisions: $DECISIONS | Issues: $ISSUES | Patterns: $PATTERNS"
    echo "  Location: ~/.claude/knowledge/repos/$repo/"
    echo ""
done

echo "To link any of these repositories to your current project:"
echo "  /km-link-repo <repo-name>"
```

## Output Examples

### Example 1: Repository with Relationships

```
Repository: devspaces-images
Knowledge Location: ~/.claude/knowledge/repos/devspaces-images/
Git Path: /home/user/projects/my-project

Knowledge Summary:
- Decisions: 8 (6 accepted, 2 proposed)
- Issues: 4
- Patterns: 2

Related Repositories:

Manual Links (2):
  1. konflux-release-data (Priority: 1)
     Path: /home/user/projects/related-service
     Reason: Service account dependencies
     Auto-load: yes
     Knowledge: 5 decisions, 2 issues, 1 pattern
     Status: Active

  2. backend-api (Priority: 3)
     Path: /home/user/projects/backend-api
     Reason: API contract dependencies
     Auto-load: yes
     Knowledge: 12 decisions, 8 issues, 3 patterns
     Status: Active

Detected Links (1):
  3. shared-library (git_submodule)
     Path: /home/user/projects/shared-library
     Auto-load: yes
     Knowledge: 0 decisions, 0 issues, 2 patterns
     Last Detected: 2026-01-13T10:30:00Z
     Status: Active

Loading Configuration:
- Maximum repos to load: 3
- Entries per repo: 3
- Auto-load detected: yes

Note: At session start, top 3 repos by priority will be loaded.
Manually linked repos with higher priority (lower number) are loaded first.

Commands:
- /km-unlink-repo <name> to remove a relationship
- /km-link-repo to add a new relationship
- /km-search --all to search across all linked repos
```

### Example 2: No Relationships

```
Repository: my-project
Knowledge Location: ~/.claude/knowledge/repos/my-project/
Git Path: /home/user/projects/my-project

Knowledge Summary:
- Decisions: 3 (2 accepted, 1 proposed)
- Issues: 1
- Patterns: 0

No related repositories configured.

To link a repository, use:
  /km-link-repo <repo-name>

To auto-detect relationships (git submodules), ensure your .gitmodules file is present.
```

### Example 3: --all Mode

```bash
user: /km-list-repos --all

A: All Repositories with Knowledge:

devspaces-images [current]
  Decisions: 8 | Issues: 4 | Patterns: 2
  Location: ~/.claude/knowledge/repos/devspaces-images/

konflux-release-data [linked to current repo]
  Decisions: 5 | Issues: 2 | Patterns: 1
  Location: ~/.claude/knowledge/repos/konflux-release-data/

backend-api
  Decisions: 12 | Issues: 8 | Patterns: 3
  Location: ~/.claude/knowledge/repos/backend-api/

shared-library
  Decisions: 0 | Issues: 0 | Patterns: 2
  Location: ~/.claude/knowledge/repos/shared-library/

frontend-app
  Decisions: 6 | Issues: 3 | Patterns: 4
  Location: ~/.claude/knowledge/repos/frontend-app/

To link any of these repositories to your current project:
  /km-link-repo <repo-name>
```

### Example 4: Repository with Issues

```
Repository: devspaces-images
Knowledge Location: ~/.claude/knowledge/repos/devspaces-images/

Related Repositories:

Manual Links (1):
  1. konflux-release-data (Priority: 1)
     Path: /Users/user/old-location/konflux-release-data
     Reason: Service account dependencies
     Auto-load: yes
     Knowledge: N/A
     Status: Path not found ⚠️

Warning: Repository 'konflux-release-data' path no longer exists.
The repository may have been moved or deleted.

To update the path:
  /km-link-repo konflux-release-data /new/path/to/repo

To remove this link:
  /km-unlink-repo konflux-release-data
```

## Advanced Features

### Show Decision Status Breakdown

For each repository, optionally show decision status breakdown:

```bash
# Add --detailed flag
/km-list-repos --detailed
```

Output includes:
```
  1. konflux-release-data (Priority: 1)
     ...
     Decisions: 5 total
       - Accepted: 4
       - Proposed: 1
       - Deprecated: 0
```

### Filter by Status

```bash
# Show only active relationships
/km-list-repos --status=active

# Show only broken relationships (path not found)
/km-list-repos --status=broken
```

## Error Handling

### Not in Git Repository (without --all)

```
Error: Must be in a git repository to list related repos.

Current directory is not a git repository.

Use /km-list-repos --all to see all repositories with knowledge.
```

### No Knowledge Directory

```
No knowledge found for this repository.

To start capturing knowledge, use:
  /km-add decision
  /km-add issue
  /km-add pattern
```

### jq Not Available

```
Error: jq command not found.

The knowledge manager plugin requires jq for JSON processing.
Please install jq:
- macOS: brew install jq
- Linux: apt-get install jq or yum install jq
```

## See Also

- `/km-link-repo` - Link a related repository
- `/km-unlink-repo` - Remove a repository link
- `/km-search --all` - Search across all linked repositories
- Configuration schema: `docs/km-config-schema.md`
