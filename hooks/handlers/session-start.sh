#!/usr/bin/env bash

# Knowledge Manager SessionStart Hook
# Auto-discovers and loads project knowledge into Claude context

# Auto-detect plugin root if not set
if [ -z "${CLAUDE_PLUGIN_ROOT:-}" ]; then
    CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fi

set -euo pipefail

# Source the knowledge base resolution library
source "${CLAUDE_PLUGIN_ROOT}/hooks/lib/resolve-knowledge-base.sh"

# Function to detect current project
detect_project() {
    local git_root
    local repo_name

    # Try to find git repository
    git_root=$(git rev-parse --show-toplevel 2>/dev/null || echo "")

    if [ -z "$git_root" ]; then
        echo "none"
        return
    fi

    repo_name=$(basename "$git_root")
    echo "$repo_name"
}

# Function to load knowledge from a scope directory
# Args:
#   $1 - knowledge_dir (full path to scope directory)
#   $2 - max_entries (optional, default 5)
#   $3 - repo_name_for_refs (optional, for @ references)
load_scope_knowledge() {
    local knowledge_dir="$1"
    local max_entries="${2:-5}"
    local repo_name_for_refs="${3:-}"
    local context=""

    # Check if knowledge exists
    if [ ! -d "$knowledge_dir" ]; then
        echo ""
        return 0
    fi

    # Load recent decisions (limited)
    if [ -d "$knowledge_dir/decisions" ]; then
        # Single-pass file collection using mapfile
        local decision_files=()
        mapfile -t decision_files < <(find "$knowledge_dir/decisions" -name "*.md" -type f -printf '%T@\t%p\n' 2>/dev/null | sort -rn | cut -f2 | head -n "$max_entries")

        local decision_count
        decision_count=${#decision_files[@]}
        if [ "$decision_count" -gt 0 ]; then
            context+="#### Decisions ($decision_count total)\n\n"

            # Process each decision file
            for decision_file in "${decision_files[@]}"; do
                # Single read with head, then in-memory grep
                local metadata
                metadata=$(head -20 "$decision_file" 2>/dev/null)

                local title
                title=$(echo "$metadata" | grep -m 1 "^# " | sed 's/^# //')
                if [ -z "$title" ]; then
                    local filename="${decision_file##*/}"
                    title="${filename%.md}"
                fi

                local date
                date=$(echo "$metadata" | grep -m 1 "^\*\*Date\*\*:" | sed 's/^\*\*Date\*\*: //')
                [ -z "$date" ] && date="Unknown"

                local status
                status=$(echo "$metadata" | grep -m 1 "^\*\*Status\*\*:" | sed 's/^\*\*Status\*\*: //')
                [ -z "$status" ] && status="Unknown"

                context+="- **$title** ($status, $date)\n"
                context+="  File: $decision_file\n"
                if [ -n "$repo_name_for_refs" ]; then
                    local filename="${decision_file##*/}"
                    context+="  Reference: @${repo_name_for_refs}/decisions/${filename}\n"
                fi
            done

            context+="\n"
        fi
    fi

    # Load recent issues (limited)
    if [ -d "$knowledge_dir/issues" ]; then
        # Single-pass file collection using mapfile
        local issue_files=()
        mapfile -t issue_files < <(find "$knowledge_dir/issues" -name "*.md" -type f -printf '%T@\t%p\n' 2>/dev/null | sort -rn | cut -f2 | head -n "$max_entries")

        local issue_count
        issue_count=${#issue_files[@]}
        if [ "$issue_count" -gt 0 ]; then
            context+="#### Issues ($issue_count total)\n\n"

            for issue_file in "${issue_files[@]}"; do
                # Single read with head, then in-memory grep
                local metadata
                metadata=$(head -20 "$issue_file" 2>/dev/null)

                local title
                title=$(echo "$metadata" | grep -m 1 "^# " | sed 's/^# //')
                if [ -z "$title" ]; then
                    local filename="${issue_file##*/}"
                    title="${filename%.md}"
                fi

                local date
                date=$(echo "$metadata" | grep -m 1 "^\*\*Date\*\*:" | sed 's/^\*\*Date\*\*: //')
                [ -z "$date" ] && date="Unknown"

                context+="- **$title** ($date)\n"
                context+="  File: $issue_file\n"
                if [ -n "$repo_name_for_refs" ]; then
                    local filename="${issue_file##*/}"
                    context+="  Reference: @${repo_name_for_refs}/issues/${filename}\n"
                fi
            done

            context+="\n"
        fi
    fi

    # Load patterns (all, typically fewer than decisions/issues)
    if [ -d "$knowledge_dir/patterns" ]; then
        # Single-pass file collection using mapfile
        local pattern_files=()
        mapfile -t pattern_files < <(find "$knowledge_dir/patterns" -name "*.md" -type f -printf '%T@\t%p\n' 2>/dev/null | sort -rn | cut -f2 | head -n "$max_entries")

        local pattern_count
        pattern_count=${#pattern_files[@]}
        if [ "$pattern_count" -gt 0 ]; then
            context+="#### Patterns ($pattern_count total)\n\n"

            for pattern_file in "${pattern_files[@]}"; do
                # Single read with head, then in-memory grep
                local metadata
                metadata=$(head -20 "$pattern_file" 2>/dev/null)

                local title
                title=$(echo "$metadata" | grep -m 1 "^# " | sed 's/^# //')
                if [ -z "$title" ]; then
                    local filename="${pattern_file##*/}"
                    title="${filename%.md}"
                fi

                context+="- **$title**\n"
                context+="  File: $pattern_file\n"
                if [ -n "$repo_name_for_refs" ]; then
                    local filename="${pattern_file##*/}"
                    context+="  Reference: @${repo_name_for_refs}/patterns/${filename}\n"
                fi
            done

            context+="\n"
        fi
    fi

    echo -e "$context"
}

# Function to load AGENTS.md if it exists
# Args:
#   $1 - scope_path (full path to scope directory)
# Returns:
#   0 if AGENTS.md exists and was loaded, 1 otherwise
#   Outputs the content of AGENTS.md to stdout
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

# Function to build knowledge context (two-scope system)
build_knowledge_context() {
    local repo_name="$1"
    local git_root
    git_root=$(git rev-parse --show-toplevel 2>/dev/null || echo "")
    local context=""
    local has_knowledge=false

    # Add header
    context="# Project Knowledge Base: $repo_name\n\n"
    context+="This project has documented knowledge that should inform your decisions:\n\n"

    # Cache scope resolution (avoid repeated jq calls)
    local scopes
    scopes=$(get_both_scopes "$repo_name" "$git_root")
    local scope_count=0

    while IFS= read -r scope_path; do
        if [ ! -d "$scope_path" ]; then
            continue
        fi

        has_knowledge=true
        scope_count=$((scope_count + 1))

        # Determine scope type and label
        local scope_label
        scope_label=$(get_scope_label "$scope_path" "$git_root")

        # Add scope section header
        context+="## $scope_label\n"
        context+="Location: \`$scope_path\`\n\n"

        # Try to load AGENTS.md first (curated table of contents)
        local agents_content
        if agents_content=$(load_agents_md "$scope_path"); then
            # AGENTS.md exists - use curated content
            context+="$agents_content\n\n"
        else
            # No AGENTS.md - fall back to auto-generated summaries

            # Load index if it exists
            if [ -f "$scope_path/index.md" ]; then
                context+="### Quick Reference\n"
                context+="$(cat "$scope_path/index.md")\n\n"
            fi

            # Load decisions (last 5 for this scope)
            if [ -d "$scope_path/decisions" ]; then
                local decision_files=()
                mapfile -t decision_files < <(find "$scope_path/decisions" -name "*.md" -type f -printf '%T@\t%p\n' 2>/dev/null | sort -rn | cut -f2 | head -n 5)

                local decision_count
                decision_count=${#decision_files[@]}
                if [ "$decision_count" -gt 0 ]; then
                    context+="### Architectural Decisions ($decision_count total)\n\n"

                    for decision_file in "${decision_files[@]}"; do
                        local metadata
                        metadata=$(head -20 "$decision_file" 2>/dev/null)

                        local title
                        title=$(echo "$metadata" | grep -m 1 "^# " | sed 's/^# //')
                        if [ -z "$title" ]; then
                            local filename="${decision_file##*/}"
                            title="${filename%.md}"
                        fi

                        local date
                        date=$(echo "$metadata" | grep -m 1 "^\*\*Date\*\*:" | sed 's/^\*\*Date\*\*: //')
                        [ -z "$date" ] && date="Unknown"

                        local status
                        status=$(echo "$metadata" | grep -m 1 "^\*\*Status\*\*:" | sed 's/^\*\*Status\*\*: //')
                        [ -z "$status" ] && status="Unknown"

                        context+="- **$title** ($status, $date)\n"
                        context+="  File: $decision_file\n"
                    done

                    context+="\n"
                fi
            fi

            # Load issues (last 5 for this scope)
            if [ -d "$scope_path/issues" ]; then
                local issue_files=()
                mapfile -t issue_files < <(find "$scope_path/issues" -name "*.md" -type f -printf '%T@\t%p\n' 2>/dev/null | sort -rn | cut -f2 | head -n 5)

                local issue_count
                issue_count=${#issue_files[@]}
                if [ "$issue_count" -gt 0 ]; then
                    context+="### Issue Resolutions ($issue_count total)\n\n"

                    for issue_file in "${issue_files[@]}"; do
                        local metadata
                        metadata=$(head -20 "$issue_file" 2>/dev/null)

                        local title
                        title=$(echo "$metadata" | grep -m 1 "^# " | sed 's/^# //')
                        if [ -z "$title" ]; then
                            local filename="${issue_file##*/}"
                            title="${filename%.md}"
                        fi

                        local date
                        date=$(echo "$metadata" | grep -m 1 "^\*\*Date\*\*:" | sed 's/^\*\*Date\*\*: //')
                        [ -z "$date" ] && date="Unknown"

                        context+="- **$title** ($date)\n"
                        context+="  File: $issue_file\n"
                    done

                    context+="\n"
                fi
            fi

            # Load patterns (all for this scope)
            if [ -d "$scope_path/patterns" ]; then
                local pattern_files=()
                mapfile -t pattern_files < <(find "$scope_path/patterns" -name "*.md" -type f -printf '%T@\t%p\n' 2>/dev/null | sort -rn | cut -f2)

                local pattern_count
                pattern_count=${#pattern_files[@]}
                if [ "$pattern_count" -gt 0 ]; then
                    context+="### Common Patterns ($pattern_count total)\n\n"

                    for pattern_file in "${pattern_files[@]}"; do
                        local metadata
                        metadata=$(head -20 "$pattern_file" 2>/dev/null)

                        local title
                        title=$(echo "$metadata" | grep -m 1 "^# " | sed 's/^# //')
                        if [ -z "$title" ]; then
                            local filename="${pattern_file##*/}"
                            title="${filename%.md}"
                        fi

                        context+="- **$title**\n"
                        context+="  File: $pattern_file\n"
                    done

                    context+="\n"
                fi
            fi
        fi

        # Add separator between scopes
        if [ $scope_count -eq 1 ]; then
            context+="\n---\n\n"
        fi
    done <<< "$scopes"

    # If no knowledge found, return empty
    if [ "$has_knowledge" = "false" ]; then
        echo ""
        return 0
    fi

    # Load knowledge from related repositories (check user scope config)
    local user_scope
    user_scope=$(get_user_scope_location "$repo_name")
    local config_file="$user_scope/.km-config.json"

    if [ -f "$config_file" ] && command -v jq &> /dev/null; then
        # Parse all config values in a single jq call for performance
        local config_data
        config_data=$(jq -r '.' "$config_file" 2>/dev/null)

        if [ -n "$config_data" ]; then
            local max_related_repos
            max_related_repos=$(echo "$config_data" | jq -r '.loading.max_related_repos // 3')
            # Validate numeric value
            if ! [[ "$max_related_repos" =~ ^[0-9]+$ ]]; then
                max_related_repos=3
            fi

            local entries_per_repo
            entries_per_repo=$(echo "$config_data" | jq -r '.loading.entries_per_related_repo // 3')
            # Validate numeric value
            if ! [[ "$entries_per_repo" =~ ^[0-9]+$ ]]; then
                entries_per_repo=3
            fi

            # Get manual relationships sorted by priority (lower number = higher priority)
            local related_repos
            related_repos=$(echo "$config_data" | jq -r '.relationships.manual[]? | select(.auto_load == true) | "\(.priority // 5):\(.name)"' 2>/dev/null | sort -n | cut -d':' -f2 | head -n "$max_related_repos")

            if [ -n "$related_repos" ]; then
                context+="\n---\n\n"
                context+="## Related Repositories\n\n"

                while IFS= read -r related_repo; do
                    # Try to find this related repo in user scope
                    local related_repo_path
                    related_repo_path=$(get_user_scope_location "$related_repo")
                    if [ -d "$related_repo_path" ]; then
                        context+="### Knowledge from: $related_repo\n\n"
                        local related_knowledge
                        related_knowledge=$(load_scope_knowledge "$related_repo_path" "$entries_per_repo" "$related_repo")
                        context+="$related_knowledge"
                    fi
                done <<< "$related_repos"
            fi
        fi
    fi

    # Add usage instructions
    context+="\n---\n\n"
    context+="**Using Knowledge Base:**\n"
    context+="- Use /km-search to search across both scopes\n"
    context+="- Use /km-move to promote entries from user scope to project scope\n"
    context+="- Use /km-config to enable/configure project scope\n"
    context+="- Use /km-add to document new decisions or issue resolutions\n"
    context+="- Read referenced files above when working on related features\n"
    context+="- Respect documented decisions unless explicitly asked to reconsider\n"

    echo -e "$context"
}

# Main execution
PROJECT=$(detect_project)

if [ "$PROJECT" = "none" ]; then
    # Not in a git repository, output minimal hook response
    cat << 'EOF'
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": ""
  }
}
EOF
    exit 0
fi

# Build knowledge context
KNOWLEDGE_CONTEXT=$(build_knowledge_context "$PROJECT")

# Output hook response with knowledge context
cat << EOF
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": $(echo "$KNOWLEDGE_CONTEXT" | jq -Rs .)
  }
}
EOF

exit 0
