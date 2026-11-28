# Rojo manifest (complete sync list)

**Source of truth:** [`default.project.json`](../default.project.json). Every Luau file below must have a `$path` entry there. Run **`bash scripts/check-rojo-sync.sh`** after changes.

| Repo path | Explorer path | Instance type |
|-----------|---------------|---------------|
| `scripts/ball-physics/src` (directory tree) | `ReplicatedStorage/BallPhysics` | ModuleScript tree |
| `scripts/DodgeballConfig/DodgeballConfig.lua` | `ServerScriptService/DodgeballConfig` | ModuleScript |
| `scripts/DodgeballDebugConfig/DodgeballDebugConfig.lua` | `ServerScriptService/DodgeballDebugConfig` | ModuleScript |
| `scripts/DodgeballBallTemplate/DodgeballBallTemplate.lua` | `ServerScriptService/DodgeballBallTemplate` | ModuleScript |
| `scripts/DodgeballThrowerCollision/DodgeballThrowerCollision.lua` | `ServerScriptService/DodgeballThrowerCollision` | ModuleScript |
| `scripts/DodgeballOutCharacter/DodgeballOutCharacter.lua` | `ServerScriptService/DodgeballOutCharacter` | ModuleScript |
| `scripts/DodgeballSpawnProtection/DodgeballSpawnProtection.lua` | `ServerScriptService/DodgeballSpawnProtection` | ModuleScript |
| `scripts/DodgeballBallPhysicsDebug/DodgeballBallPhysicsDebug.lua` | `ServerScriptService/DodgeballBallPhysicsDebug` | ModuleScript |
| `scripts/DodgeballBallVisualEffectsConfig/DodgeballBallVisualEffectsConfig.lua` | `ServerScriptService/DodgeballBallVisualEffectsConfig` | ModuleScript |
| `scripts/TeamAutoBalance/TeamAutoBalance.server.lua` | `ServerScriptService/TeamAutoBalance` | Script |
| `scripts/DodgeballService/DodgeballService.server.lua` | `ServerScriptService/DodgeballService` | Script |
| `scripts/DodgeballDashService/DodgeballDashService.server.lua` | `ServerScriptService/DodgeballDashService` | Script |
| `scripts/RoundService/RoundService.server.lua` | `ServerScriptService/RoundService` | Script |
| `scripts/LobbyService/LobbyService.server.lua` | `ServerScriptService/LobbyService` | Script |
| `scripts/LobbyPracticeBallService/LobbyPracticeBallService.server.lua` | `ServerScriptService/LobbyPracticeBallService` | Script |
| `scripts/DodgeballMatchNpc/DodgeballMatchNpc.lua` | `ServerScriptService/DodgeballMatchNpc` | ModuleScript |
| `scripts/DodgeballSinglePlayerTest/DodgeballSinglePlayerTest.server.lua` | `ServerScriptService/DodgeballSinglePlayerTest` | Script |
| `scripts/BallPhysicsAutoSetup/BallPhysicsAutoSetup.server.lua` | `ServerScriptService/BallPhysicsAutoSetup` | Script |
| `scripts/throw/DefaultThrow/DefaultThrow.lua` | `ServerScriptService/throw/DefaultThrow` | ModuleScript |
| `scripts/DodgeballThrowInput/DodgeballThrowInput.client.lua` | `StarterPlayer/StarterPlayerScripts/DodgeballThrowInput` | LocalScript |
| `scripts/DodgeballDashClient/DodgeballDashClient.client.lua` | `StarterPlayer/StarterPlayerScripts/DodgeballDashClient` | LocalScript |
| `scripts/DodgeballOutClient/DodgeballOutClient.client.lua` | `StarterPlayer/StarterPlayerScripts/DodgeballOutClient` | LocalScript |
| `scripts/LobbyJoinNextMatchClient/LobbyJoinNextMatchClient.client.lua` | `StarterPlayer/StarterPlayerScripts/LobbyJoinNextMatchClient` | LocalScript |
| `scripts/BallPhysicsClient/BallPhysicsClient.client.lua` | `StarterPlayer/StarterPlayerScripts/BallPhysicsClient` | LocalScript |
| `scripts/DodgeballBallVisualEffectsClient/DodgeballBallVisualEffectsClient.client.lua` | `StarterPlayer/StarterPlayerScripts/DodgeballBallVisualEffectsClient` | LocalScript |
| `scripts/ballVisualEffects/BallVisualEffectRegistry/BallVisualEffectRegistry.lua` | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/BallVisualEffectRegistry` | ModuleScript |
| `scripts/ballVisualEffects/BallVisualEffectThrowState/BallVisualEffectThrowState.lua` | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/BallVisualEffectThrowState` | ModuleScript |
| `scripts/ballVisualEffects/BallVisualEffectColors/BallVisualEffectColors.lua` | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/BallVisualEffectColors` | ModuleScript |
| `scripts/ballVisualEffects/BallVisualEffectRemoteDefaults/BallVisualEffectRemoteDefaults.lua` | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/BallVisualEffectRemoteDefaults` | ModuleScript |
| `scripts/ballVisualEffects/BallVisualEffectShell/BallVisualEffectShell.lua` | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/BallVisualEffectShell` | ModuleScript |
| `scripts/ballVisualEffects/SpeedGlow/SpeedGlow.lua` | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/SpeedGlow` | ModuleScript |
| `scripts/ballVisualEffects/DodgeballBallVisualEffectsDebug/DodgeballBallVisualEffectsDebug.lua` | `StarterPlayer/StarterPlayerScripts/ballVisualEffects/DodgeballBallVisualEffectsDebug` | ModuleScript |
| `scripts/RoundStatusClient/RoundStatusClient.client.lua` | `StarterGui/RoundStatus/RoundStatusClient` | LocalScript |

## Not synced (intentional)

| Path | Why |
|------|-----|
| `scripts/**/*.md` | Documentation only (`globIgnorePaths` in project file) |
| `scripts/DodgeballBallVisualEffectsDebug/DodgeballBallVisualEffectsDebug.lua` | Duplicate; canonical copy is under `scripts/ballVisualEffects/...` |

## New script checklist

1. File on disk under `scripts/`.
2. Entry in `default.project.json` (correct parent service and **instance name**).
3. Row in this file (or regenerate via check script).
4. Row in [README.md](../README.md) scripts table if user-facing.
5. Colocated `*.md` with Explorer path and place setup (not paste instructions).