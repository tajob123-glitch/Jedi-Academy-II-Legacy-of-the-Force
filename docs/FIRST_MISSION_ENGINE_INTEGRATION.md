# First Mission: Engine Entity Integration Notes

This document records the verified OpenJK iOS engine entity hooks relevant to implementing **The Abandoned Relay**. It is an implementation map, not a playable map or proof that the mission is integrated.

## Verified entity classnames

The pinned engine is Nodman/OpenJK-iOS, branch `ios`, commit `16ccbb46f10faa5c5e4b4aac273d199d81853d19`.

The entity spawn table in `code/game/g_spawn.cpp` registers:

| Mission requirement | Engine classname | Verified purpose |
|---|---|---|
| Player starting point | `info_player_start` | Registered player start entity |
| One-shot exit/approach volume | `trigger_once` | Touch trigger; configured to fire once |
| Repeatable volume | `trigger_multiple` | Touch/use trigger with optional wait |
| Objective event routing | `target_relay` | Registered target entity |
| Timed event routing | `target_delay` | Registered target entity |
| Mission/map transition | `target_level_change` | Registered map transition target |
| Save checkpoint candidate | `target_autosave` | Registered autosave target |
| Spawn an enemy from a spawn definition | `NPC_spawner` | Registered NPC spawner |
| Named built-in enemy archetypes | `NPC_Stormtrooper`, `NPC_Human_Merc`, `NPC_Jedi` | Registered NPC spawn classes |

These names are taken from the engine's spawn table, not inferred from the mission JSON.

## Important implementation constraints

- `trigger_once` and `trigger_multiple` are real touch triggers. The trigger code expects a target or targets to activate; the mission's event graph must therefore be expressed as real target-linked entities or implemented through a deliberate game-code bridge.
- `target_level_change` requires a map name. Its implementation raises a game error if the map name is absent. It is a map-transition mechanism, not a generic “mission complete” flag.
- `target_autosave` is registered in the spawn table, but its full behaviour and safe use for this mission still need to be inspected before relying on it.
- `NPC_spawner` is registered, but its required key/value fields and the exact supported enemy definition still need to be verified from its implementation and an existing valid map.
- The existing mission manifest uses abstract marker IDs. Those IDs are not engine entity names and are not automatically consumed by OpenJK.
- A valid playable level also needs a compiled BSP and the required map assets. No Abandoned Relay BSP has been authored or compiled yet.

## Next implementation sequence

1. Inspect the exact `NPC_spawner` implementation and a known-good map entity block.
2. Verify the required keys and target linkage for the chosen enemy archetype.
3. Build a small, original test map with a player start, one enemy, and one exit trigger using only verified entity syntax.
4. Compile and load that map in the pinned iOS engine build.
5. Only then connect the mission manifest to engine entities or add a narrow runtime loader.

Do not claim the mission is playable until the map loads and the encounter can be completed in an actual engine build.
