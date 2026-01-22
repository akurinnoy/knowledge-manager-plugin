# Knowledge Base for [Repository Name]

> **⚠️ CRITICAL INSTRUCTION FOR AI AGENTS**: Before answering ANY question about building, testing, deploying, debugging, running commands, or implementing features for this project, you MUST check if a relevant decision, issue, or pattern exists in this knowledge base. The "Keywords" and "When to reference" sections will help you identify relevant entries. Do NOT suggest generic solutions (like `make` commands) without first consulting this knowledge base.

## Overview

[Brief description of this repository's knowledge base focus areas - 2-3 sentences about what architectural decisions, issues, and patterns are documented here]

**Total Knowledge Loaded**: [N] entries ([X] decisions + [Y] issues + [Z] patterns)

---

## Architectural Decisions ([N] total)

### [Decision Title] ([Status], [YYYY-MM-DD])

**File**: `decisions/YYYY-MM-DD-slug.md`

**Keywords**: [comma-separated list of key terms that would trigger this knowledge - technologies, actions, concepts, commands]

**Quick Summary**: [1-2 sentence summary of what was decided and the primary outcome/benefit]

**Key Points**:
- **Chosen option**: [What technology/approach was selected]
- **Rationale**: [Primary reason for this choice]
- **Trade-offs**: [Main consequences or limitations to be aware of]

**When to reference**: [Specific situations where Claude should read this decision, e.g., "When implementing caching", "When adding authentication", "Before suggesting build commands"]

---

<!-- Add more decision entries by replicating the above pattern -->

---

## Issue Resolutions ([N] total)

### [Issue Title] ([YYYY-MM-DD])

**File**: `issues/YYYY-MM-DD-issue-slug.md`

**Keywords**: [comma-separated list of key terms - error messages, technologies, symptoms, commands that triggered the issue]

**Quick Summary**: [1-2 sentence description of what went wrong and how it was resolved]

**Key Points**:
- **Problem**: [What went wrong]
- **Root Cause**: [Why it happened]
- **Solution**: [How it was fixed]
- **Prevention**: [How to avoid in future]

**When to reference**: [Situations where Claude should read this, e.g., "When encountering similar errors", "When modifying related code", "Before suggesting similar approaches"]

---

<!-- Add more issue entries by replicating the above pattern -->

---

## Common Patterns ([N] total)

### [Pattern Name]

**File**: `patterns/pattern-name.md`

**Keywords**: [comma-separated list of key terms - technologies, code patterns, architectural concepts]

**Quick Summary**: [1-2 sentence description of the pattern and what problem it solves]

**Key Points**:
- **Use cases**: [When to apply this pattern]
- **Implementation**: [High-level approach]
- **Anti-patterns**: [What to avoid]

**When to reference**: [Situations where Claude should read this, e.g., "When implementing feature X", "When refactoring code in area Y", "Before suggesting architectural changes"]

---

<!-- Add more pattern entries by replicating the above pattern -->

---

## How to Maintain This File

This file is a **curated table of contents** for AI agents. When adding new knowledge:

1. **Add a new entry** using the appropriate template above
2. **Keep summaries brief** (~150-200 tokens per entry)
3. **Be specific in "When to reference"** - help Claude know when to read the full file
4. **Use clear keywords** - include error messages, command names, technology names
5. **Update the total count** in the Overview section

**Generate this file automatically:**
- `/km-generate-agents-md` - Create initial AGENTS.md by scanning knowledge
- `/km-update-agents-md` - Refresh after adding/modifying knowledge

**Manual editing is encouraged** for the best quality summaries.
