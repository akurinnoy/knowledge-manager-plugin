#!/usr/bin/env bash

# Knowledge Base Location Resolution Library
# Provides functions to resolve user and project scope locations

# Get user scope location for a repository
# Args:
#   $1 - Repository name
# Returns:
#   Path to user scope knowledge directory
get_user_scope_location() {
    local repo_name="$1"
    local settings_file="$HOME/.claude/settings.json"

    if [ -f "$settings_file" ] && command -v jq &> /dev/null; then
        local user_scope
        user_scope=$(jq -r '.knowledgeManager.userScope // "~/.claude/knowledge"' "$settings_file" 2>/dev/null)
        echo "${user_scope/#\~/$HOME}/repos/$repo_name"
    else
        echo "$HOME/.claude/knowledge/repos/$repo_name"
    fi
}

# Get project scope location (if enabled)
# Args:
#   $1 - Git repository root path
# Returns:
#   Path to project scope knowledge directory, or empty string if disabled
get_project_scope_location() {
    local git_root="$1"

    # Return empty if no git root provided
    if [ -z "$git_root" ]; then
        echo ""
        return 0
    fi

    local local_settings="$git_root/.claude/settings.local.json"
    local global_settings="$HOME/.claude/settings.json"

    # Check if project scope is enabled
    local enabled=false
    local project_path=""

    # Check local settings first (highest priority)
    if [ -f "$local_settings" ] && command -v jq &> /dev/null; then
        # Parse both values in single jq call for performance
        local scope_config
        scope_config=$(jq -r '.knowledgeManager.projectScope // {}' "$local_settings" 2>/dev/null)
        if [ -n "$scope_config" ]; then
            enabled=$(echo "$scope_config" | jq -r '.enabled // false')
            if [ "$enabled" = "true" ]; then
                project_path=$(echo "$scope_config" | jq -r '.path // ".knowledge"')
            fi
        fi
    fi

    # Fall back to global settings if not enabled in local
    if [ "$enabled" = "false" ] && [ -f "$global_settings" ] && command -v jq &> /dev/null; then
        # Parse both values in single jq call for performance
        local scope_config
        scope_config=$(jq -r '.knowledgeManager.projectScope // {}' "$global_settings" 2>/dev/null)
        if [ -n "$scope_config" ]; then
            enabled=$(echo "$scope_config" | jq -r '.enabled // false')
            if [ "$enabled" = "true" ]; then
                project_path=$(echo "$scope_config" | jq -r '.defaultPath // ".knowledge"')
            fi
        fi
    fi

    if [ "$enabled" = "true" ]; then
        echo "$git_root/$project_path"
    else
        echo ""
    fi
}

# Get both scopes for a repository
# Args:
#   $1 - Repository name
#   $2 - Git repository root path
# Returns:
#   One or two lines: project scope path (if enabled), then user scope path
# Note: Project scope is returned first (higher priority in session context)
get_both_scopes() {
    local repo_name="$1"
    local git_root="$2"

    local project_scope
    project_scope=$(get_project_scope_location "$git_root")

    local user_scope
    user_scope=$(get_user_scope_location "$repo_name")

    # Project scope first (higher priority in session context)
    if [ -n "$project_scope" ]; then
        echo "$project_scope"
    fi

    # User scope always included
    echo "$user_scope"
}

# Get knowledge structure type for a scope
# Args:
#   $1 - Scope location path
# Returns:
#   "nested" or "flat"
get_knowledge_structure() {
    local scope_location="$1"

    # Check if this is a git root with .claude/settings.local.json
    local parent_dir
    parent_dir=$(dirname "$scope_location")
    while [ "$parent_dir" != "/" ]; do
        if [ -d "$parent_dir/.git" ]; then
            local settings="$parent_dir/.claude/settings.local.json"
            if [ -f "$settings" ] && command -v jq &> /dev/null; then
                local structure
                structure=$(jq -r '.knowledgeManager.projectScope.structure // "nested"' "$settings" 2>/dev/null)
                echo "$structure"
                return 0
            fi
            break
        fi
        parent_dir=$(dirname "$parent_dir")
    done

    # Default to nested structure
    echo "nested"
}

# Check if a path is in project scope
# Args:
#   $1 - Path to check
#   $2 - Git root (optional)
# Returns:
#   0 if in project scope, 1 otherwise
is_project_scope() {
    local path="$1"
    local git_root
    git_root="${2:-$(git rev-parse --show-toplevel 2>/dev/null)}"

    if [ -z "$git_root" ]; then
        return 1
    fi

    # Normalize paths with proper error handling
    local abs_path
    local path_dir
    path_dir=$(dirname "$path")

    # Safely resolve absolute path with error handling
    if ! abs_path=$(cd "$path_dir" 2>/dev/null && pwd -P); then
        return 1
    fi

    # Validate abs_path is not empty
    if [ -z "$abs_path" ]; then
        return 1
    fi

    # Append basename to get full path
    abs_path="$abs_path/$(basename "$path")"

    local abs_git_root
    # Safely resolve git root with error handling
    if ! abs_git_root=$(cd "$git_root" 2>/dev/null && pwd -P); then
        return 1
    fi

    # Validate abs_git_root is not empty
    if [ -z "$abs_git_root" ]; then
        return 1
    fi

    # Check if path is under git root
    if [[ "$abs_path" == "$abs_git_root"* ]]; then
        return 0
    else
        return 1
    fi
}

# Get scope label for display purposes
# Args:
#   $1 - Scope location path
#   $2 - Git root (optional)
# Returns:
#   "Project Scope (shared)" or "User Scope (personal)"
get_scope_label() {
    local scope_path="$1"
    local git_root
    git_root="${2:-$(git rev-parse --show-toplevel 2>/dev/null)}"

    if is_project_scope "$scope_path" "$git_root"; then
        echo "Project Scope (shared)"
    else
        echo "User Scope (personal)"
    fi
}

# Check if search should cover both scopes by default
# Returns:
#   0 if should search both, 1 otherwise
should_search_both_scopes() {
    local settings_file="$HOME/.claude/settings.json"

    if [ -f "$settings_file" ] && command -v jq &> /dev/null; then
        local search_both
        search_both=$(jq -r '.knowledgeManager.searchBothScopes // true' "$settings_file" 2>/dev/null)
        if [ "$search_both" = "true" ]; then
            return 0
        fi
    fi

    # Default to searching both scopes
    return 0
}

# Get default scope for new entries
# Returns:
#   "user" or "project"
get_default_entry_scope() {
    local git_root
    git_root=$(git rev-parse --show-toplevel 2>/dev/null)

    # If project scope is enabled, use it as default
    local project_scope
    project_scope=$(get_project_scope_location "$git_root")
    if [ -n "$project_scope" ]; then
        echo "project"
    else
        echo "user"
    fi
}
