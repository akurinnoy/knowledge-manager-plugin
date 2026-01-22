# Knowledge Manager Configuration Schema

This document describes the configuration file format for cross-repository knowledge linking.

## File Location

Per-repository configuration: `~/.claude/knowledge/repos/[repo-name]/.km-config.json`

## Example Configuration

```json
{
  "version": "1.0",
  "repository": {
    "name": "my-project",
    "path": "/home/user/projects/my-project"
  },
  "relationships": {
    "manual": [
      {
        "name": "related-service",
        "path": "/home/user/projects/related-service",
        "reason": "Service account dependencies",
        "priority": 1,
        "auto_load": true
      }
    ],
    "detected": [
      {
        "name": "shared-library",
        "path": "/home/user/projects/shared-library",
        "detection_method": "git_submodule",
        "auto_load": true,
        "last_detected": "2026-01-13T10:30:00Z"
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

## Schema Definition

### Root Object

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `version` | string | Yes | Config format version (currently "1.0") |
| `repository` | object | Yes | Information about this repository |
| `relationships` | object | No | Related repository configurations |
| `loading` | object | No | Session start loading preferences |

### repository Object

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | Yes | Repository name (from git) |
| `path` | string | No | Absolute path to repository |

### relationships Object

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `manual` | array | No | Explicitly configured relationships |
| `detected` | array | No | Auto-discovered relationships |

### manual Relationship Object

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `name` | string | Yes | - | Related repository name |
| `path` | string | No | - | Path to related repository |
| `reason` | string | No | - | Why this relationship exists |
| `priority` | integer | No | 5 | Loading priority (1=highest, 10=lowest) |
| `auto_load` | boolean | No | true | Load at session start |

### detected Relationship Object

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `name` | string | Yes | - | Related repository name |
| `path` | string | No | - | Path to related repository |
| `detection_method` | string | No | - | How relationship was found: `git_submodule`, `package_dependency`, `monorepo_sibling` |
| `auto_load` | boolean | No | true | Load at session start |
| `last_detected` | string | No | - | ISO 8601 timestamp of last detection |

### loading Object

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `max_related_repos` | integer | No | 3 | Maximum number of related repos to load |
| `entries_per_related_repo` | integer | No | 3 | Maximum entries per related repo |
| `auto_load_detected` | boolean | No | true | Auto-load detected relationships |

## Usage Notes

### Priority

The `priority` field determines the loading order when multiple repositories are linked:
- 1 = Highest priority (loaded first)
- 10 = Lowest priority (loaded last)
- Only the top `max_related_repos` (default: 3) repositories are loaded at session start

### Detection Methods

- `git_submodule`: Detected from `.gitmodules` file
- `package_dependency`: Detected from `package.json`, `requirements.txt`, etc.
- `monorepo_sibling`: Detected as sibling directory in monorepo structure

### Performance Considerations

The default settings are optimized for fast session start (<200ms):
- `max_related_repos`: 3
- `entries_per_related_repo`: 3

If you increase these values, session start may be slower.

## Creating Configuration

Configuration files are typically created by the `/km-link-repo` command, but can be manually created or edited.

### Minimal Configuration

```json
{
  "version": "1.0",
  "repository": {
    "name": "my-project"
  }
}
```

### Adding Manual Relationships

Use the `/km-link-repo` command:

```bash
cd ~/projects/my-project
/km-link-repo other-project
```

Or manually edit `.km-config.json`:

```json
{
  "version": "1.0",
  "repository": {
    "name": "my-project"
  },
  "relationships": {
    "manual": [
      {
        "name": "other-project",
        "reason": "Shared dependencies",
        "priority": 1,
        "auto_load": true
      }
    ]
  }
}
```

## Migration

No migration is needed for existing knowledge bases. The plugin will:
1. Work without any configuration file (single-repo mode)
2. Create configuration files when you use `/km-link-repo`
3. Automatically detect relationships if `auto_load_detected` is enabled
