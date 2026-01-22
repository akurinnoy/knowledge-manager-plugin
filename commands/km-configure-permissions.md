---
description: Check and configure permissions for Knowledge Manager plugin
---

# /km-configure-permissions - Interactive Permission Setup

**Purpose**: Help users configure required permissions for the Knowledge Manager plugin to load knowledge at session start.

**What this command does**:
1. Checks current permission configuration (global and project)
2. Compares against required permissions
3. Shows permission status (configured vs missing)
4. Generates configuration snippets
5. Provides setup instructions

---

## Step 1: Check Current Permissions

I'll check your current permission configuration in both global and project settings.

```bash
echo "=== Checking Permissions Configuration ==="
echo ""

# Check global settings
echo "Global Settings (~/.claude/settings.json):"
if [ -f ~/.claude/settings.json ]; then
    if grep -q "permissions" ~/.claude/settings.json; then
        echo "✓ Permissions section found"
        cat ~/.claude/settings.json | grep -A 20 '"permissions"' | head -25
    else
        echo "✗ No permissions section found"
    fi
else
    echo "✗ File does not exist"
fi

echo ""
echo "---"
echo ""

# Check project settings
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
if [ -n "$GIT_ROOT" ] && [ -f "$GIT_ROOT/.claude/settings.local.json" ]; then
    echo "Project Settings (.claude/settings.local.json):"
    if grep -q "permissions" "$GIT_ROOT/.claude/settings.local.json"; then
        echo "✓ Permissions section found"
        cat "$GIT_ROOT/.claude/settings.local.json" | grep -A 20 '"permissions"' | head -25
    else
        echo "✗ No permissions section found"
    fi
else
    echo "Project Settings: Not configured (no .claude/settings.local.json)"
fi

echo ""
echo "---"
echo ""
```

## Step 2: Verify Required Permissions

Now I'll check which required permissions are configured:

```bash
echo "=== Required Permissions Status ==="
echo ""

REQUIRED_PERMS=(
    "Bash(cat:*)"
    "Bash(find:*)"
    "Bash(grep:*)"
    "Bash(ls:*)"
    "Bash(test:*)"
    "Bash(source:*)"
    "Bash(basename:*)"
    "Bash(git rev-parse:*)"
    "Read(~/.claude/knowledge/**)"
)

# Check global settings
if [ -f ~/.claude/settings.json ]; then
    echo "Global Settings:"
    for perm in "${REQUIRED_PERMS[@]}"; do
        if grep -q "\"$perm\"" ~/.claude/settings.json; then
            echo "  ✓ $perm"
        else
            echo "  ✗ $perm (missing)"
        fi
    done
    echo ""
fi

# Check project settings
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
if [ -n "$GIT_ROOT" ] && [ -f "$GIT_ROOT/.claude/settings.local.json" ]; then
    echo "Project Settings:"
    for perm in "${REQUIRED_PERMS[@]}"; do
        if grep -q "\"$perm\"" "$GIT_ROOT/.claude/settings.local.json"; then
            echo "  ✓ $perm"
        else
            echo "  ✗ $perm (missing)"
        fi
    done
    echo ""
fi

echo "---"
echo ""
```

## Step 3: Test Hook Loading

Let me test if the SessionStart hook can load knowledge with current permissions:

```bash
echo "=== Testing SessionStart Hook ==="
echo ""

GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
if [ -n "$GIT_ROOT" ]; then
    export CLAUDE_PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$HOME/.claude/plugins/local/knowledge-manager}"

    if [ -f "$CLAUDE_PLUGIN_ROOT/hooks/handlers/session-start.sh" ]; then
        echo "Running hook test..."
        HOOK_OUTPUT=$(bash "$CLAUDE_PLUGIN_ROOT/hooks/handlers/session-start.sh" 2>&1)

        if echo "$HOOK_OUTPUT" | grep -q "hookSpecificOutput"; then
            CONTEXT_SIZE=$(echo "$HOOK_OUTPUT" | jq -r '.hookSpecificOutput.additionalContext' 2>/dev/null | wc -c)

            echo "Hook executed successfully"
            echo "Context size: $CONTEXT_SIZE characters"
            echo ""

            if [ "$CONTEXT_SIZE" -gt 10000 ]; then
                echo "✓ EXCELLENT: AGENTS.md loaded successfully (full permissions working)"
            elif [ "$CONTEXT_SIZE" -gt 2000 ]; then
                echo "⚠ PARTIAL: Metadata fallback mode (cat permission may be missing)"
            elif [ "$CONTEXT_SIZE" -gt 500 ]; then
                echo "⚠ LIMITED: Minimal knowledge loaded (some permissions missing)"
            else
                echo "✗ FAIL: No knowledge loaded (permissions missing or no knowledge files)"
            fi
        else
            echo "✗ Hook failed to execute properly"
        fi
    else
        echo "✗ Hook script not found at: $CLAUDE_PLUGIN_ROOT/hooks/handlers/session-start.sh"
    fi
else
    echo "⚠ Not in a git repository - skipping hook test"
fi

echo ""
echo "---"
echo ""
```

## Step 4: Configuration Recommendation

Based on the analysis above, here's what I recommend:

### Option A: Global Configuration (Recommended for Most Users)

**Why**: One-time setup, works for all repositories.

**Configuration to add to `~/.claude/settings.json`**:

```json
{
  "enabledPlugins": {
    "knowledge-manager": true
  },
  "permissions": {
    "allow": [
      "Bash(cat:*)",
      "Bash(find:*)",
      "Bash(grep:*)",
      "Bash(ls:*)",
      "Bash(test:*)",
      "Bash(source:*)",
      "Bash(basename:*)",
      "Bash(git rev-parse:*)",
      "Read(~/.claude/knowledge/**)"
    ]
  },
  "knowledgeManager": {
    "userScope": "~/.claude/knowledge",
    "projectScope": {
      "enabled": false,
      "defaultPath": ".knowledge"
    }
  }
}
```

**How to apply**:
1. Edit `~/.claude/settings.json`
2. Merge the permissions into your existing `permissions.allow` array (if you already have one)
3. Save the file
4. Restart Claude Code

### Option B: Per-Project Configuration

**Why**: Fine-grained control, can commit to git for team.

**Configuration to add to `<git-root>/.claude/settings.local.json`**:

```json
{
  "permissions": {
    "allow": [
      "Bash(cat:*)",
      "Bash(find:*)",
      "Bash(grep:*)",
      "Bash(ls:*)",
      "Bash(test:*)",
      "Bash(source:*)",
      "Bash(basename:*)",
      "Bash(git rev-parse:*)",
      "Read(~/.claude/knowledge/**)"
    ]
  },
  "knowledgeManager": {
    "projectScope": {
      "enabled": true,
      "path": ".knowledge"
    }
  }
}
```

**How to apply**:
1. Create `.claude/settings.local.json` in your git repository root
2. Add the above configuration
3. Save the file
4. Optionally commit to git: `git add .claude/settings.local.json && git commit -m "Add Knowledge Manager permissions"`
5. Restart Claude Code

## Step 5: Verification

After configuring permissions, verify they work:

```bash
echo "=== Verification Steps ==="
echo ""
echo "1. Restart Claude Code (permissions are loaded at startup)"
echo ""
echo "2. Run this test again:"
echo "   /km-configure-permissions"
echo ""
echo "3. Or test the hook manually:"
echo "   cd $(git rev-parse --show-toplevel 2>/dev/null || echo '.')"
echo "   export CLAUDE_PLUGIN_ROOT=~/.claude/plugins/local/knowledge-manager"
echo "   bash \$CLAUDE_PLUGIN_ROOT/hooks/handlers/session-start.sh | jq -r '.hookSpecificOutput.additionalContext' | wc -c"
echo ""
echo "   Expected: ~12,000+ characters if AGENTS.md exists"
echo ""
echo "4. Check knowledge loaded in new session:"
echo "   Start a new Claude session and ask: 'What knowledge do you have about this project?'"
echo ""
```

## Permission Details Reference

Here's what each permission does:

| Permission | Purpose | Critical? |
|------------|---------|-----------|
| `Bash(cat:*)` | Read AGENTS.md and knowledge files | ✓ YES - SessionStart hook |
| `Bash(find:*)` | Enumerate knowledge directories | ✓ YES - Fallback mode |
| `Bash(grep:*)` | Extract metadata from files | ✓ YES - Fallback mode |
| `Bash(ls:*)` | Sort files by timestamp | ✓ YES - Recent entries |
| `Bash(test:*)` | Check file existence | ✓ YES - Path validation |
| `Bash(source:*)` | Load bash libraries | ✓ YES - Scope resolution |
| `Bash(basename:*)` | Extract repo name | ✓ YES - User scope |
| `Bash(git rev-parse:*)` | Detect git root | ✓ YES - Project scope |
| `Read(~/.claude/knowledge/**)` | Direct file access via Read tool | ✓ YES - Explicit reading |

All permissions are required for full functionality. The hook gracefully degrades without bash permissions but won't load knowledge. The Read permission enables Claude to directly access knowledge files when explicitly requested.

## Troubleshooting

**If permissions still not working after configuration:**

1. **Check JSON syntax**:
   ```bash
   cat ~/.claude/settings.json | jq .
   # Should parse without errors
   ```

2. **Check file location**:
   ```bash
   ls -la ~/.claude/settings.json
   # Should exist and be readable
   ```

3. **Restart Claude Code completely**:
   - Quit all Claude Code instances
   - Wait 5 seconds
   - Start fresh session

4. **Check for permission conflicts**:
   - Project settings override global settings
   - Make sure you don't have conflicting `permissions` blocks

5. **Verify knowledge files exist**:
   ```bash
   ls ~/.claude/knowledge/repos/$(basename $(git rev-parse --show-toplevel 2>/dev/null))/
   # Should show knowledge files
   ```

**Still having issues?**

Run the verification steps above and share the output. The hook test will show exactly what's being loaded and help diagnose the issue.

---

**Next Steps:**

- If you just configured permissions, restart Claude Code now
- Run `/km-configure-permissions` again to verify
- Create your first knowledge entry with `/km-add`
- Generate AGENTS.md with `/km-generate-agents-md`

For more information, see:
- [README: Permissions Configuration](../README.md#permissions-configuration)
- [Configuration Guide: Permissions](../docs/configuration-guide.md#permissions-configuration)
- [CLAUDE.md: Permissions Model](../CLAUDE.md#permissions-model)
