# DodgeballSinglePlayerTest

**Purpose:** Chat commands to start an arena match with one human player plus test NPCs (Studio debug).

## Explorer

| Object | Path | Type |
|--------|------|------|
| `DodgeballSinglePlayerTest` | `ServerScriptService/DodgeballSinglePlayerTest` | **Script** |

**Source:** `scripts/DodgeballSinglePlayerTest/DodgeballSinglePlayerTest.server.lua` — synced via [`default.project.json`](../../default.project.json).

## Setup

1. Set **`SINGLE_PLAYER_TESTING = true`** in [DodgeballDebugConfig](../DodgeballDebugConfig/DodgeballDebugConfig.md) and sync with Rojo.
2. `rojo serve` + Studio **Connect** (all server scripts must be in [rojo-manifest.md](../../docs/rojo-manifest.md)).
3. Play with **F5** (one client).

## Commands

| Chat | Action |
|------|--------|
| `/testmatch` | Start match with **3** NPCs (default) |
| `/testmatch 5` | Start match with **5** NPCs (1–15) |
| `/starttest` / `/starttest 7` | Alias for `/testmatch` |
| `/testhelp` | Prints command summary to **Output** |
| `/testout` / `/outself` | During **InMatch**, eliminate yourself like a valid ball hit; if only NPCs remain on your team, they are eliminated too so the round can reset |

Match must be in **Lobby** phase. NPCs are removed when the match returns to lobby.

## Related

- [DodgeballMatchNpc](../DodgeballMatchNpc/DodgeballMatchNpc.md)
- [DodgeballDebugConfig](../DodgeballDebugConfig/DodgeballDebugConfig.md)