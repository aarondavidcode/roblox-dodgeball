# DodgeballOutClient

**Purpose:** While the local player has `IsOut`, disables the default **Animate** LocalScript (and stops tracks) so client animation does not fight server ragdoll and stand the character back up.

## Rojo sync

| Object | Explorer path | Type |
|--------|---------------|------|
| `DodgeballOutClient` | `StarterPlayer/StarterPlayerScripts/DodgeballOutClient` | **LocalScript** |

**Source:** `scripts/DodgeballOutClient/DodgeballOutClient.client.lua` — entry in `default.project.json`.

NPC test rigs are server-only; **DodgeballOutCharacter** disables Animate on the server for them.