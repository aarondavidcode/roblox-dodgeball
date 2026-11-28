# Cursor Cloud agents — roblox-dodgeball

Luau lives under `scripts/` with colocated Studio docs per script. The game runs in **Roblox Studio** with a **local place** (arena, teams, spawns). **All scripts reach Studio through Rojo** — [`default.project.json`](../default.project.json) is the sync manifest ([`docs/rojo-manifest.md`](../docs/rojo-manifest.md), [`docs/rojo-studio-sync.md`](../docs/rojo-studio-sync.md)).

**Do not** instruct copy-paste into Explorer. **Do not** finish a task that adds Luau without updating `default.project.json` and running `bash scripts/check-rojo-sync.sh`.

## Agent playbook

### Source of truth

| Area | Use |
|------|-----|
| `scripts/<Name>/*.lua` | Luau edited on disk; synced by Rojo |
| `scripts/<Name>/<Name>.md` | Explorer path, **human-built** place objects, config knobs, auto-created instances |
| `default.project.json` | **Required** mapping: repo path → Explorer instance name |
| `README.md` | System map and Explorer table (keep in sync with manifest) |

**New human Studio objects** (spawn names, UI children, teams, folders) → update **only** that script’s colocated `.md` ([doc template](../docs/rojo-colocated-doc-standard.md)). No paste steps.

**Gameplay-only change** with **no** new Explorer setup → doc edit optional.

**New or renamed script** → disk file + **`default.project.json` entry** + `docs/rojo-manifest.md` row + README table row if user-facing + `bash scripts/check-rojo-sync.sh`.

**One feature → one PR.** Lua + markdown; do not add npm/node unless the task requires it.

### Repo folders vs Studio `require()`

GitHub uses nested folders; Studio uses **flat Explorer names** (`ServerScriptService/DodgeballConfig`, `ServerScriptService/throw/DefaultThrow`). Luau uses `WaitForChild("DodgeballConfig")` etc. — **instance names** must match `default.project.json`. Do not switch to `script.Parent` repo-style requires unless docs change too.

### Rojo file types

| Disk suffix | Roblox class |
|-------------|--------------|
| `*.server.lua` | `Script` |
| `*.client.lua` | `LocalScript` |
| plain `*.lua` (mapped module paths) | `ModuleScript` |
| `scripts/ball-physics/src/` | `ReplicatedStorage/BallPhysics` ModuleScript tree |

Edit under `scripts/` only — no parallel game `src/` tree.

### Do not hand-build (scripts create these)

- `ReplicatedStorage/DodgeballRemotes` and its RemoteEvents  
- `ReplicatedStorage/RoundStatus` (attributes for UI and match state)  
- `ServerScriptService/DodgeballRoundBridge`  
- `ReplicatedStorage.BallPhysicsReplication` (BallPhysics server runtime RemoteEvent)

### BallPhysics (vendored)

- `scripts/ball-physics/src/` → `ReplicatedStorage/BallPhysics` ([ball-physics/README.md](../scripts/ball-physics/README.md)).
- Game tag: **`BALL_PHYSICS_TAG`**; **DodgeballBallTemplate** adds it.
- Tuning: **`BALL_PHYSICS_*`** in **DodgeballConfig**; **BallPhysicsAutoSetup** copies into library `Config` at startup.
- Throws: **DefaultThrow** — no double-impulse for curve. **DodgeballThrowerCollision** stacks separately.

### Architecture

Extend **LobbyService**, **DodgeballService**, **DodgeballOutCharacter**, **LobbyPracticeBallService**, **RoundService**, **TeamAutoBalance**, **DodgeballThrowerCollision**, **DodgeballConfig**, BallPhysics stack, documented client LocalScripts.

**Semantics:**

- **`MatchParticipant`** — playing **this** match.  
- **`JoinNextMatch`** — queued for **next** lobby countdown; explicit `false` persists until toggle or rejoin.

**Spawns (human-built in place):**

- Lobby pad: **Neutral** on; `LOBBY_SPAWN_NAME` / `LOBBY_SPAWN_TAG` in **DodgeballConfig**.  
- Team pads: **Neutral** off; **TeamColor** matches **Teams**.

### User-facing errors

Prefer: *“Check Rojo is connected”* / *“Add `scripts/...` to `default.project.json`”* — not *“re-paste DodgeballService”*.

### Verify (optional in cloud)

```bash
bash scripts/check-rojo-sync.sh
stylua scripts/
selene scripts/ 2>/dev/null || true
rojo build default.project.json -o /tmp/rojo-test.rbxlx
rojo sourcemap default.project.json -o /tmp/sourcemap.json
```

Play test: **F5** in Studio with Rojo connected — not in the cloud VM.

### Cloud environment

- Install: `.cursor/install-tools.sh`  
- Persistent rule: [`.cursor/rules/rojo-source-of-truth.mdc`](rules/rojo-source-of-truth.mdc)