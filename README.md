# Roblox dodgeball

Red vs Blue dodgeball for **Roblox Studio**. Luau lives in this repo under `scripts/` and syncs into your place with **[Rojo](https://rojo.space/)** ([`default.project.json`](default.project.json)). Markdown beside each script documents Explorer paths and what you build in the 3D world (arena, teams, spawns).

The playable game is your **local Roblox place**. Git is the script source; the place file is not committed.

**Repo layout:** Each script lives under `scripts/<Name>/` with colocated `<Name>.md`. Studio uses **flat Explorer names** (table below), not GitHub folder paths. Module `require()` uses instance names (`DodgeballConfig`, `throw.DefaultThrow`, etc.).

## Game systems (short map)

| System | Server scripts | Client scripts | Shared config |
|--------|----------------|----------------|---------------|
| Teams | `TeamAutoBalance`, `LobbyService` | — | `DodgeballConfig` |
| Lobby and matches | `LobbyService`, `LobbyPracticeBallService` | `LobbyJoinNextMatchClient` | `DodgeballConfig` |
| Dodgeballs | `DodgeballService`, `DodgeballBallTemplate`, `DodgeballThrowerCollision`, `DodgeballOutCharacter`, `BallPhysicsAutoSetup` | `DodgeballThrowInput`, `BallPhysicsClient` | `DodgeballConfig`, `throw/DefaultThrow`, `ReplicatedStorage/BallPhysics` |
| Dash | `DodgeballDashService` | `DodgeballDashClient` | `DASH_*` in `DodgeballConfig` |
| Rounds | `RoundService` | `RoundStatusClient` (optional UI) | `DodgeballConfig` |

**Typical flow:** Players wait on a **lobby spawn** → opt in to the next match → countdown → Red/Blue on arena pads → rounds until one team is all OUT → first to **3** round wins wins the match → back to lobby.

**Test in Studio:** **F5** for one player, **Test → 2 Players** (or more) for teams and lobby logic. For solo arena testing, set `SINGLE_PLAYER_TESTING = true` in **DodgeballDebugConfig** and chat `/testmatch [npcCount]` — see [DodgeballSinglePlayerTest.md](scripts/DodgeballSinglePlayerTest/DodgeballSinglePlayerTest.md). Watch **View → Output** for `[TeamAutoBalance]`, `[LobbyService]`, `[DodgeballService]`, `[RoundService]`.

## Development (Rojo only)

1. `rokit install` (or install Rojo per [docs/rojo-studio-sync.md](docs/rojo-studio-sync.md)).
2. `rojo serve` at repo root.
3. Open your dodgeball place in Studio → Rojo plugin → **Connect**.

After adding scripts, update [`default.project.json`](default.project.json) and run `bash scripts/check-rojo-sync.sh`. Full path list: [docs/rojo-manifest.md](docs/rojo-manifest.md).

Agents: [`.cursor/AGENTS.md`](.cursor/AGENTS.md) · rule: [`.cursor/rules/rojo-source-of-truth.mdc`](.cursor/rules/rojo-source-of-truth.mdc)

## Scripts → Explorer (Rojo sync)

Instance **names** must match [`default.project.json`](default.project.json). See [docs/rojo-manifest.md](docs/rojo-manifest.md) for the authoritative list.

| Repo path | Explorer path | Instance type | Studio setup doc |
|-----------|---------------|---------------|------------------|
| [scripts/DodgeballConfig/DodgeballConfig.lua](scripts/DodgeballConfig/DodgeballConfig.lua) | `ServerScriptService/DodgeballConfig` | ModuleScript | [DodgeballConfig.md](scripts/DodgeballConfig/DodgeballConfig.md) |
| [scripts/DodgeballBallTemplate/DodgeballBallTemplate.lua](scripts/DodgeballBallTemplate/DodgeballBallTemplate.lua) | `ServerScriptService/DodgeballBallTemplate` | ModuleScript | [DodgeballBallTemplate.md](scripts/DodgeballBallTemplate/DodgeballBallTemplate.md) |
| [scripts/DodgeballThrowerCollision/DodgeballThrowerCollision.lua](scripts/DodgeballThrowerCollision/DodgeballThrowerCollision.lua) | `ServerScriptService/DodgeballThrowerCollision` | ModuleScript | [DodgeballThrowerCollision.md](scripts/DodgeballThrowerCollision/DodgeballThrowerCollision.md) |
| [scripts/DodgeballOutCharacter/DodgeballOutCharacter.lua](scripts/DodgeballOutCharacter/DodgeballOutCharacter.lua) | `ServerScriptService/DodgeballOutCharacter` | ModuleScript | [DodgeballOutCharacter.md](scripts/DodgeballOutCharacter/DodgeballOutCharacter.md) |
| [scripts/DodgeballSpawnProtection/DodgeballSpawnProtection.lua](scripts/DodgeballSpawnProtection/DodgeballSpawnProtection.lua) | `ServerScriptService/DodgeballSpawnProtection` | ModuleScript | [DodgeballSpawnProtection.md](scripts/DodgeballSpawnProtection/DodgeballSpawnProtection.md) |
| [scripts/TeamAutoBalance/TeamAutoBalance.server.lua](scripts/TeamAutoBalance/TeamAutoBalance.server.lua) | `ServerScriptService/TeamAutoBalance` | Script | [TeamAutoBalance.md](scripts/TeamAutoBalance/TeamAutoBalance.md) |
| [scripts/DodgeballService/DodgeballService.server.lua](scripts/DodgeballService/DodgeballService.server.lua) | `ServerScriptService/DodgeballService` | Script | [DodgeballService.md](scripts/DodgeballService/DodgeballService.md) |
| [scripts/throw/DefaultThrow/DefaultThrow.lua](scripts/throw/DefaultThrow/DefaultThrow.lua) | `ServerScriptService/throw/DefaultThrow` | ModuleScript | [DefaultThrow.md](scripts/throw/DefaultThrow/DefaultThrow.md) |
| [scripts/DodgeballThrowInput/DodgeballThrowInput.client.lua](scripts/DodgeballThrowInput/DodgeballThrowInput.client.lua) | `StarterPlayer/StarterPlayerScripts/DodgeballThrowInput` | LocalScript | [DodgeballThrowInput.md](scripts/DodgeballThrowInput/DodgeballThrowInput.md) |
| [scripts/DodgeballDashService/DodgeballDashService.server.lua](scripts/DodgeballDashService/DodgeballDashService.server.lua) | `ServerScriptService/DodgeballDashService` | Script | [DodgeballDashService.md](scripts/DodgeballDashService/DodgeballDashService.md) |
| [scripts/DodgeballDashClient/DodgeballDashClient.client.lua](scripts/DodgeballDashClient/DodgeballDashClient.client.lua) | `StarterPlayer/StarterPlayerScripts/DodgeballDashClient` | LocalScript | [DodgeballDashClient.md](scripts/DodgeballDashClient/DodgeballDashClient.md) |
| [scripts/RoundService/RoundService.server.lua](scripts/RoundService/RoundService.server.lua) | `ServerScriptService/RoundService` | Script | [RoundService.md](scripts/RoundService/RoundService.md) |
| [scripts/RoundStatusClient/RoundStatusClient.client.lua](scripts/RoundStatusClient/RoundStatusClient.client.lua) | `StarterGui/RoundStatus/RoundStatusClient` | LocalScript | [RoundStatusClient.md](scripts/RoundStatusClient/RoundStatusClient.md) |
| [scripts/LobbyService/LobbyService.server.lua](scripts/LobbyService/LobbyService.server.lua) | `ServerScriptService/LobbyService` | Script | [LobbyService.md](scripts/LobbyService/LobbyService.md) |
| [scripts/LobbyPracticeBallService/LobbyPracticeBallService.server.lua](scripts/LobbyPracticeBallService/LobbyPracticeBallService.server.lua) | `ServerScriptService/LobbyPracticeBallService` | Script | [LobbyPracticeBallService.md](scripts/LobbyPracticeBallService/LobbyPracticeBallService.md) |
| [scripts/LobbyJoinNextMatchClient/LobbyJoinNextMatchClient.client.lua](scripts/LobbyJoinNextMatchClient/LobbyJoinNextMatchClient.client.lua) | `StarterPlayer/StarterPlayerScripts/LobbyJoinNextMatchClient` | LocalScript | [LobbyJoinNextMatchClient.md](scripts/LobbyJoinNextMatchClient/LobbyJoinNextMatchClient.md) |
| [scripts/ball-physics/src/](scripts/ball-physics/) (v1.0.0) | `ReplicatedStorage/BallPhysics` (**ModuleScript** root + children) | Module tree | [ball-physics/README.md](scripts/ball-physics/README.md) |
| [scripts/BallPhysicsAutoSetup/BallPhysicsAutoSetup.server.lua](scripts/BallPhysicsAutoSetup/BallPhysicsAutoSetup.server.lua) | `ServerScriptService/BallPhysicsAutoSetup` | Script | [BallPhysicsAutoSetup.md](scripts/BallPhysicsAutoSetup/BallPhysicsAutoSetup.md) |
| [scripts/BallPhysicsClient/BallPhysicsClient.client.lua](scripts/BallPhysicsClient/BallPhysicsClient.client.lua) | `StarterPlayer/StarterPlayerScripts/BallPhysicsClient` | LocalScript | [BallPhysicsClient.md](scripts/BallPhysicsClient/BallPhysicsClient.md) |
| [scripts/DodgeballBallVisualEffectsClient/DodgeballBallVisualEffectsClient.client.lua](scripts/DodgeballBallVisualEffectsClient/DodgeballBallVisualEffectsClient.client.lua) | `StarterPlayer/StarterPlayerScripts/DodgeballBallVisualEffectsClient` | LocalScript | [DodgeballBallVisualEffectsClient.md](scripts/DodgeballBallVisualEffectsClient/DodgeballBallVisualEffectsClient.md) |
| [scripts/ballVisualEffects/](scripts/ballVisualEffects/) | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/*` | ModuleScripts | per-folder `.md` |
| [scripts/DodgeballBallVisualEffectsConfig/DodgeballBallVisualEffectsConfig.lua](scripts/DodgeballBallVisualEffectsConfig/DodgeballBallVisualEffectsConfig.lua) | `ServerScriptService/DodgeballBallVisualEffectsConfig` | ModuleScript | [DodgeballBallVisualEffectsConfig.md](scripts/DodgeballBallVisualEffectsConfig/DodgeballBallVisualEffectsConfig.md) |
| [scripts/DodgeballDebugConfig/DodgeballDebugConfig.lua](scripts/DodgeballDebugConfig/DodgeballDebugConfig.lua) | `ServerScriptService/DodgeballDebugConfig` | ModuleScript | [DodgeballDebugConfig.md](scripts/DodgeballDebugConfig/DodgeballDebugConfig.md) |
| [scripts/DodgeballMatchNpc/DodgeballMatchNpc.lua](scripts/DodgeballMatchNpc/DodgeballMatchNpc.lua) | `ServerScriptService/DodgeballMatchNpc` | ModuleScript | [DodgeballMatchNpc.md](scripts/DodgeballMatchNpc/DodgeballMatchNpc.md) |
| [scripts/DodgeballSinglePlayerTest/DodgeballSinglePlayerTest.server.lua](scripts/DodgeballSinglePlayerTest/DodgeballSinglePlayerTest.server.lua) | `ServerScriptService/DodgeballSinglePlayerTest` | Script | [DodgeballSinglePlayerTest.md](scripts/DodgeballSinglePlayerTest/DodgeballSinglePlayerTest.md) |
| [scripts/DodgeballBallPhysicsDebug/DodgeballBallPhysicsDebug.lua](scripts/DodgeballBallPhysicsDebug/DodgeballBallPhysicsDebug.lua) | `ServerScriptService/DodgeballBallPhysicsDebug` | ModuleScript | [DodgeballBallPhysicsDebug.md](scripts/DodgeballBallPhysicsDebug/DodgeballBallPhysicsDebug.md) |

Do not duplicate ModuleScripts in Studio with different names. Do not hand-create `ReplicatedStorage/DodgeballRemotes`, `RoundStatus`, or `ServerScriptService/DodgeballRoundBridge` — scripts create those at run time.

**Third-party:** [thaalish/ball-physics](https://github.com/thaalish/ball-physics) v1.0.0 (MIT) — vendored under `scripts/ball-physics/`.

**Place setup you build (not in repo):** arena in `Workspace`, **Teams** named `Red` and `Blue`, team **SpawnLocations** with matching **TeamColor** and **Neutral** off, lobby **SpawnLocation** (**Neutral** on), folder `Workspace/Dodgeballs` with ball Parts, lobby practice **spawn volumes** tagged `LobbyBallSpawnVolume` (optional exclude zones). **Tag arena and lobby floor/walls with `DodgeballArena`** so OUT ragdolls do not fall through (see [DodgeballOutCharacter.md](scripts/DodgeballOutCharacter/DodgeballOutCharacter.md)). Details live in each script’s markdown.

## Publish

**File → Publish to Roblox** happens in Studio. Set experience visibility in [create.roblox.com](https://create.roblox.com).

## Cloud agents

[`.cursor/environment.json`](.cursor/environment.json) · [`.cursor/AGENTS.md`](.cursor/AGENTS.md) · [Cloud Agents dashboard](https://cursor.com/dashboard?tab=cloud-agents)