# Standard colocated script docs (Rojo)

Use this pattern in `scripts/<Name>/<Name>.md` (and when editing existing docs).

## Required sections

1. **Purpose** — one short paragraph.
2. **Rojo sync** — Explorer path, instance type, repo file path, pointer to [`default.project.json`](../default.project.json) / [`rojo-manifest.md`](rojo-manifest.md).
3. **What you build in Studio** — human place objects only (spawns, folders, tags, UI children).
4. **Config / API** — as needed.

## Rojo sync block (template)

```markdown
## Rojo sync

| Object | Explorer path | Type |
|--------|---------------|------|
| `DodgeballExample` | `ServerScriptService/DodgeballExample` | **Script** |

**Source:** `scripts/DodgeballExample/DodgeballExample.server.lua` — must appear in `default.project.json`.
```

## Do not include

- Copy-paste steps from GitHub into Studio.
- “Re-paste” troubleshooting (use: reconnect Rojo, run `bash scripts/check-rojo-sync.sh`, verify manifest).

## Lua file header (template)

```lua
-- Studio setup: DodgeballExample.md — synced via Rojo (default.project.json).
```