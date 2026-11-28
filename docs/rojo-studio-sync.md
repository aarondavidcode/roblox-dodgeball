# Rojo sync for local Studio development

**All Luau changes flow through Rojo.** Edit files under `scripts/` in this repo, save, and let the Studio Rojo plugin apply updates. There is no supported copy-paste workflow.

Mapping is defined in [`default.project.json`](../default.project.json). The full list of paths is in [`rojo-manifest.md`](rojo-manifest.md). After any add/rename, run:

```bash
bash scripts/check-rojo-sync.sh
```

## What gets synced

| Disk pattern | Roblox instance |
|--------------|-----------------|
| `*.server.lua` | `Script` |
| `*.client.lua` | `LocalScript` |
| Plain `*.lua` / `*.luau` (module paths) | `ModuleScript` |
| `scripts/ball-physics/src/` | `ReplicatedStorage/BallPhysics` (ModuleScript tree) |
| `scripts/throw/DefaultThrow/` | `ServerScriptService/throw/DefaultThrow` |
| `scripts/ballVisualEffects/*/` | `StarterPlayerScripts/ballVisualEffects/*` |

Explorer **instance names** must match `WaitForChild` / `require` in code. Repo folder names are for organization only.

## Place file (keep local)

**Do not commit** your full game place. Keep your dodgeball place on your machine:

- Build once in Studio: Workspace arena, `Teams` (Red/Blue), spawns, `Workspace/Dodgeballs`, optional `StarterGui/RoundStatus/CountdownLabel`, lobby volumes, etc. (see each script’s colocated `.md`).
- Open that place when you **Connect** in the Rojo plugin — scripts merge in; world objects stay as you built them.
- `default.project.json` includes a minimal `StarterGui/RoundStatus` **ScreenGui** with only `RoundStatusClient`. If you already have `RoundStatus`, sync updates the script and leaves your labels alone (`$ignoreUnknownInstances`).

Smoke-test (scripts only, not a playable arena): `rojo build default.project.json -o build/dev.rbxlx` (gitignored).

## Daily workflow

1. **Install tooling** — [Rokit](https://github.com/rojo-rbx/rokit): `rokit install` at repo root ([`rokit.toml`](../rokit.toml)).
2. Clone and open this repo in Cursor.
3. **Rojo plugin** in Roblox Studio ([Rojo releases](https://github.com/rojo-rbx/rojo/releases)).
4. Terminal at repo root: `rojo serve` (default port 34872).
5. Open your **local** dodgeball place → Rojo plugin → **Connect** to `localhost:34872`.
6. Edit Luau under `scripts/`; save → Studio updates matching instances.

**Formatter (optional):** `stylua scripts/`

## Adding a new script (agents and humans)

1. Add the file under `scripts/<Name>/` with the correct suffix (`.server.lua`, `.client.lua`, or `.lua`).
2. Add a `$path` entry in `default.project.json` under the correct service/folder, with the **Explorer instance name** the code will `require`.
3. Add a row to [`docs/rojo-manifest.md`](rojo-manifest.md) and the table in [`README.md`](../README.md) when user-facing.
4. Colocated `scripts/<Name>/<Name>.md`: Explorer path, place setup, config — **not** paste steps.
5. `bash scripts/check-rojo-sync.sh`

## Cloud agents

`bash .cursor/install-tools.sh` installs StyLua, Selene, and Rojo. Verify with:

```bash
bash scripts/check-rojo-sync.sh
rojo build default.project.json -o /tmp/rojo-test.rbxlx
rojo sourcemap default.project.json
```

Playbook: [`.cursor/AGENTS.md`](../.cursor/AGENTS.md). Rule: [`.cursor/rules/rojo-source-of-truth.mdc`](../.cursor/rules/rojo-source-of-truth.mdc).

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Infinite yield on `WaitForChild` | Instance missing in Studio — check `default.project.json`, reconnect Rojo, run `check-rojo-sync.sh`. |
| `require` fails after sync | Explorer **name** must match manifest; reconnect Rojo after renames. |
| Duplicate `RoundStatus` | Use one ScreenGui; delete an empty duplicate Rojo created before you had labels. |
| `BallPhysics` errors | Root must be a **ModuleScript** named `BallPhysics`, not a Folder — see [ball-physics/README.md](../scripts/ball-physics/README.md). |
| Plugin won’t connect | Firewall; try `rojo serve --port 34872` and match port in the plugin. |
| Stale code in Studio | Save file on disk; confirm Rojo connected; check you edited the path listed in manifest. |