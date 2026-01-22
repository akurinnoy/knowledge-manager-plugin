---
description: Search knowledge base for relevant entries
argument-hint: <search-query>
---

# Search Knowledge Base

I'll search the project knowledge base for entries matching your query.

Query: {{args}}

## Implementation Steps

### 1. Detect Project and Scopes

- Use `resolve-knowledge-base.sh` library functions
- Get git repository root and name
- Determine available scopes (project and/or user)
- Exit with error if not in a git repository

### 2. Parse Search Flags

Extract and process flags from arguments:

**Supported flags:**
- (no flag): Search both user and project scopes (default)
- `--user-only`: Search only user scope (personal notes)
- `--project-only`: Search only project scope (team knowledge)
- `--all`: Search current repository AND all linked repositories
- `--repo=<name>`: Search only in the specified repository

**Examples:**
```
/km-search redis                      # Search both scopes
/km-search --user-only redis          # Search only personal notes
/km-search --project-only redis       # Search only team knowledge
/km-search --all redis                # Search current + linked repos
/km-search --repo=backend-api redis   # Search specific repo
```

### 3. Execute Search

Based on the parsed flags:

**Both scopes (default):**
- Search both project scope (if enabled) and user scope
- Use `grep -r` with case-insensitive matching
- Group results by scope (project scope first)

**User scope only:**
- Search `~/.claude/knowledge/repos/$PROJECT/`

**Project scope only:**
- Search `<git-root>/.knowledge/` (if enabled)
- Show error if project scope not enabled

**All linked repos:**
- Load linked repositories from `.km-config.json`
- Search each linked repo's user scope
- Respect `auto_load` and `priority` settings

**Specific repo:**
- Search `~/.claude/knowledge/repos/$REPO_NAME/`
- Show error if repository not found

### 4. Process and Display Results

For each matching file:

1. **Extract metadata** (title, date, status)
2. **Show context** (matching lines with surrounding context)
3. **Group by category** (decisions, issues, patterns)
4. **Display file path** for easy access

**Result format:**
```
## [Scope Name]

### Decisions (X matches)
- **[Title]** ([Status], [Date])
  File: /path/to/file.md
  Matches: [relevant excerpt]

### Issues (X matches)
- **[Title]** ([Date])
  File: /path/to/file.md
  Matches: [relevant excerpt]

### Patterns (X matches)
- **[Title]**
  File: /path/to/file.md
  Matches: [relevant excerpt]
```

### 5. Rank by Relevance

Order results by:
1. Scope priority (project scope first)
2. Match quality (title matches > content matches)
3. Recency (newer entries first within each category)

### 6. Offer Next Actions

After displaying results, suggest:
- Read specific files for more detail
- Refine search with different flags
- Add new knowledge if no relevant results found

## Error Handling

### Not in Git Repository
```
Error: Not in a git repository. Knowledge manager requires a git repository.
Please run this command from within a git repository.
```

### Repository Not Found (--repo flag)
```
Error: Repository '[repo-name]' not found.
Available repositories: [list]
Use /km-list-repos to see all available repositories.
```

### No Linked Repositories (--all flag)
```
No linked repositories configured.
Use /km-link-repo to link repositories, or search current repo only.
```

### Project Scope Not Enabled (--project-only flag)
```
Error: Project scope is not enabled for this repository.
Use /km-config to enable project scope, or search user scope with --user-only.
```

### No Results Found
```
No results found for query: "[query]"

Suggestions:
- Try broader search terms
- Check spelling
- Search across all repos with --all
- Add new knowledge with /km-add
```

## Implementation Notes

- Use Read tool to access knowledge files when displaying results
- Use Bash tool with `grep -r` for searching
- Parse metadata from file headers (# title, **Date**, **Status**)
- Show 2-3 lines of context around matches for relevance
- Limit results to top 20 matches per scope to avoid overwhelming output
- Sort by modification time when relevance is equal

## Advanced Features

### Fuzzy Matching (Future)
Consider partial matches and typo tolerance using approximate grep patterns.

### Full-Text Indexing (Future)
For large knowledge bases, consider building a search index for faster queries.

### Tag-Based Search (Future)
Support searching by tags (`#tag`) from frontmatter or inline.
