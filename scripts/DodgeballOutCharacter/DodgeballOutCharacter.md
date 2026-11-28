# DodgeballOutCharacter

**Purpose:** When a player or test NPC is OUT mid-round, their character **ragdolls** instead of being removed. After `OUT_BALL_COLLIDE_GRACE_SECONDS`, parts move to `DodgeballOut` so they no longer collide with balls or other players until round reset.

## Explorer

| Object | Path | Type |
|--------|------|------|
| `DodgeballOutCharacter` | `ServerScriptService/DodgeballOutCharacter` | **ModuleScript** |

Paste from [DodgeballOutCharacter.lua](./DodgeballOutCharacter.lua).

## What you build in Studio

**Required (CollectionService):** Tag every **walkable** arena and lobby surface (floor, walls, barriers) with **`DodgeballArena`** (or value of `ARENA_COLLISION_TAG` in **DodgeballConfig**). Tag the **Model** or individual **Parts**. On load, those parts get collision group `DodgeballArena` so OUT ragdolls still hit the world while skipping `Default` (other players and untagged balls’ throwers).

Untagged floor stays on `Default`; OUT parts use `DodgeballOut`, which does **not** collide with `Default`, so ragdolls fall through untagged floors.

On first `require`, registers `DodgeballOut` / `DodgeballArena` and sets pairwise rules with `DodgeballBall`, `DodgeballThrower`, etc.

## API (server)

| Function | Role |
|----------|------|
| `applyToCharacter(player, character)` | Ragdoll OUT player; ball collision grace, then ghost collision |
| `applyToNpc(npc)` | Same for test NPC models |
| `clearPlayer(player)` | Cancel grace + restore part collision groups |
| `clearNpc(npc)` | Cancel OUT VFX/collision on an NPC model |
| `restoreNpc(npc)` | `clearNpc` + undo ragdoll (between-round NPC reset) |

**DodgeballService** and **DodgeballMatchNpc** call these from elimination and `ClearAllOuts`. While OUT, the server **re-applies** motor ragdoll on a short interval and on bad Humanoid states; **DodgeballOutClient** disables **Animate** on the local player.

**Place setup:** No extra parts. Ensure Rojo syncs **DodgeballOutClient** (see [DodgeballOutClient.md](../DodgeballOutClient/DodgeballOutClient.md)).

## Config

| Key | Meaning |
|-----|---------|
| `OUT_BALL_COLLIDE_GRACE_SECONDS` | Seconds after OUT that balls still collide with the ragdoll (default `1`) |
| `ARENA_COLLISION_TAG` | CollectionService tag on floor/walls (default `DodgeballArena`) |
| `ARENA_COLLISION_GROUP` | PhysicsService group assigned to tagged parts (default `DodgeballArena`) |
| `OUT_RAGDOLL_TIP_IMPULSE` | Small `ApplyImpulse` on HRP when OUT (default `30`; `0` = off) |

See [DodgeballConfig.md](../DodgeballConfig/DodgeballConfig.md).

## Related scripts

Required by **DodgeballService**. Cooperates with [DodgeballThrowerCollision.md](../DodgeballThrowerCollision/DodgeballThrowerCollision.md) (reverts thrower no-collide before OUT grace).