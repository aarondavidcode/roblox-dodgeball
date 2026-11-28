# DodgeballDashService

**Purpose:** Server-authoritative **velocity burst** dash along the player’s current run direction (or facing when idle). Cooldown, speed, and distance come from **DodgeballConfig**.

## Explorer

| Object | Path | Type |
|--------|------|------|
| `DodgeballDashService` | `ServerScriptService/DodgeballDashService` | **Script** |

Synced from [DodgeballDashService.server.lua](./DodgeballDashService.server.lua) via Rojo.

## Dependencies

| Needs | Notes |
|-------|--------|
| `DodgeballConfig` | `DASH_SPEED`, `DASH_DISTANCE`, `DASH_COOLDOWN_SECONDS`, `DASH_REMOTE_NAME` |
| `ReplicatedStorage/DodgeballRemotes` | Created if missing; adds `RequestDash` and dash tuning attributes |

## What scripts create (do not duplicate)

| Name | Location | Created by |
|------|----------|------------|
| `RequestDash` | `ReplicatedStorage/DodgeballRemotes` | **This script** (unless already present) |
| Player attribute `DashCooldownUntil` | `Player` | Set when a dash succeeds (server time) |

## Config knobs

| Key | Meaning |
|-----|---------|
| `DASH_SPEED` | Horizontal burst speed (studs/s) |
| `DASH_DISTANCE` | How far the burst travels before it ends (studs) |
| `DASH_COOLDOWN_SECONDS` | Re-use delay |
| `DASH_REMOTE_NAME` | RemoteEvent name (default `RequestDash`) |

Folder attributes on `DodgeballRemotes`: `DASH_SPEED`, `DASH_DISTANCE`, `DASH_COOLDOWN_SECONDS` (for client UI).

## Rules

- Blocked while **IsOut**, while seated, or during **InMatch** when `MatchParticipant` is not true.
- Direction: `Humanoid.MoveDirection` on the XZ plane; if nearly idle, `HumanoidRootPart` look vector.
- Dash stops after configured distance or duration (`distance ÷ speed`), or if OUT / invalid mid-dash.

## Related

- Client input + cooldown UI: [DodgeballDashClient.md](../DodgeballDashClient/DodgeballDashClient.md)