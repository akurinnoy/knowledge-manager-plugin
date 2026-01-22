---
description: Load knowledge base summary into current session
---

# /km-load - Load Knowledge Base Summary

**Purpose**: Explicitly load knowledge base content into the current Claude session.

**When to use**:
- SessionStart hook didn't load knowledge
- Need to refresh knowledge during a long session
- Want to see what knowledge is available
- Troubleshooting knowledge loading issues

---

## Instructions for Claude

When the user runs `/km-load`, follow these steps:

### Step 1: Detect Repository and Knowledge Locations

Run this bash command to find where knowledge is stored:

```bash
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
if [ -z "$GIT_ROOT" ]; then
    echo "ERROR: Not in a git repository"
    exit 1
fi

REPO_NAME=$(basename "$GIT_ROOT")
USER_AGENTS="$HOME/.claude/knowledge/repos/$REPO_NAME/AGENTS.md"
PROJECT_AGENTS="$GIT_ROOT/.knowledge/AGENTS.md"

echo "Repository: $REPO_NAME"
echo ""
echo "Checking for AGENTS.md files..."
echo ""

if [ -f "$USER_AGENTS" ]; then
    echo "USER_SCOPE_AGENTS=$USER_AGENTS"
else
    echo "USER_SCOPE_AGENTS=NOT_FOUND"
fi

if [ -f "$PROJECT_AGENTS" ]; then
    echo "PROJECT_SCOPE_AGENTS=$PROJECT_AGENTS"
else
    echo "PROJECT_SCOPE_AGENTS=NOT_FOUND"
fi
```

### Step 2: Read and Display AGENTS.md Files

Based on the bash output above:

**If USER_SCOPE_AGENTS path is shown:**
- Use the Read tool to read that file
- Display the entire content under the heading "## User Scope Knowledge"
- This contains curated summaries of personal knowledge entries

**If PROJECT_SCOPE_AGENTS path is shown:**
- Use the Read tool to read that file
- Display the entire content under the heading "## Project Scope Knowledge"
- This contains curated summaries of team knowledge entries

**If neither file exists:**
- Inform the user that no AGENTS.md files were found
- Suggest running `/km-add` to create knowledge entries
- Suggest running `/km-generate-agents-md` to create the AGENTS.md summary

### Step 3: Provide Context

After displaying the knowledge, tell the user:

"I've loaded the knowledge base for this project. I can now answer questions based on the decisions, issues, and patterns documented above. Ask me anything about this project!"

---

## Troubleshooting

**If Read tool fails with permission error:**
- Add `"Read(~/.claude/knowledge/**)"` to `~/.claude/settings.json`
- Restart Claude Code
- Run `/km-load` again

**If no AGENTS.md found but you know entries exist:**
- Run `/km-generate-agents-md` to create the summary file
- Then run `/km-load` again

**If SessionStart hook should do this automatically:**
- Check permissions with `/km-configure-permissions`
- Verify hook is working by restarting Claude Code
