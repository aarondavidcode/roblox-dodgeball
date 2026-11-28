# DodgeballDashClient

**Purpose:** Local dash input and cooldown HUD. Fires `RequestDash` on the server.

## Explorer

| Object | Path | Type |
|--------|------|------|
| `DodgeballDashClient` | `StarterPlayer/StarterPlayerScripts/DodgeballDashClient` | **LocalScript** |

Synced from [DodgeballDashClient.client.lua](./DodgeballDashClient.client.lua) via Rojo.

## Input

| Platform | Control |
|----------|---------|
| Keyboard | **Left Shift** |
| Gamepad | **Left Bumper** (ButtonL1) |
| Touch | On-screen **DASH** button (bottom-right) |

All platforms show the cooldown bar and timer next to the button.

## UI (auto-created)

| Instance | Parent | Notes |
|----------|--------|-------|
| `DodgeballDashGui` | `PlayerGui` | `ResetOnSpawn = false` |
| Cooldown bar + label | Bottom-right | Reads `Player.DashCooldownUntil` and `DodgeballRemotes.DASH_COOLDOWN_SECONDS` |

## Dependencies

| Needs | Notes |
|-------|--------|
| **DodgeballDashService** | Creates `RequestDash` |
| **DodgeballRemotes** | Dash tunable attributes |

## Test in Studio

**F5** → move with WASD → **Left Shift** → short burst in move direction. Stand still → burst forward. Cooldown bar drains and shows seconds until ready.