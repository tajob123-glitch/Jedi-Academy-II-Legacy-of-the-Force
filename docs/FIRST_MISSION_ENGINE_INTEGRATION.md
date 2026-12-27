# First Mission: Engine Entity Integration Notes

This document records the verified OpenJK iOS engine entity hooks and the map-compilation route relevant to implementing **The Abandoned Relay**. It is an implementation map, not a playable map or proof that the mission is integrated.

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
| Spawn an enemy from a spawn definition | `NPC_spawner` | Registered generic NPC spawner; accepts the `NPC_type` spawn field, implemented in `code/game/NPC_spawn.cpp` |
| Named built-in enemy archetypes | `NPC_Stormtrooper`, `NPC_Human_Merc`, `NPC_Jedi` | Registered NPC spawn classes |

These names are taken from the engine's spawn table, not inferred from the mission JSON.

## Map compilation route

The engine requires a compiled BSP level; the JSON mission manifest is not a substitute for one. The appropriate open-source toolchain is Q3Map2, which supports Jedi Academy's id Tech 3 map format and converts editable `.map` source into a `.bsp` level.

The Jedi Academy game profile is `-game ja`. The established compiler invocation pattern is:

```sh
q3map2 -v -game ja -fs_basepath "<Jedi Academy GameData path>" -meta "<map source .map>"
```

The base path must point to a legally obtained Jedi Academy GameData directory so the compiler can resolve the game's shader and asset definitions. This project must not copy proprietary game data into the repository or CI artifacts. The compiler can compile original geometry while resolving the required game definitions from a user-provided local installation.

The `-meta` stage builds BSP geometry; visibility and lighting are separate stages and must be added after the basic BSP compile is proven. A successful compiler exit is not enough: the resulting BSP must also load in the pinned OpenJK iOS engine.

**Tooling decision:** use Q3Map2 compatible with Jedi Academy, not a generic Quake 3-only preset. Before checking a map into the project, validate the source with the JA game profile and inspect compiler output for missing shaders, leaks, invalid brushes, and missing entity data.

## Important implementation constraints

- `trigger_once` and `trigger_multiple` are real touch triggers. The trigger code expects a target or targets to activate; the mission's event graph must therefore be expressed as real target-linked entities or implemented through a deliberate game-code bridge.
- `target_level_change` requires a map name. Its implementation raises a game error if the map name is absent. It is a map-transition mechanism, not a generic “mission complete” flag.
- `target_autosave` is registered in the spawn table, but its full behaviour and safe use for this mission still need to be inspected before relying on it.
- The `NPC_spawner` implementation in `code/game/NPC_spawn.cpp` was inspected. It defaults `count` to 1; `wait` defaults to 500 ms (a supplied value is converted from seconds to milliseconds); `delay` is read in seconds and converted to milliseconds. If `targetname` is present, the spawner waits for a use event and sets its use callback to `useF_NPC_Spawn`. Without `targetname`, it automatically spawns during map startup (or immediately if called outside the spawn phase). This gives us a verified route for a simple guard: use an appropriate registered `NPC_*` class, with its `NPC_type` set by that class wrapper, and choose automatic or triggered spawning deliberately.
- The spawn-field table in `code/game/g_spawn.cpp` explicitly parses `NPC_type` into the entity's NPC type field. Therefore the generic `NPC_spawner` can be configured with an existing NPC definition name without adding a new C++ wrapper. The repository contains a `human_merc` definition in `base/ext_data/npcs/human_merc.npc`, with a blaster, 100 health, enemy team assignment, and movement/AI tuning.
- The dedicated `NPC_Stormtrooper` wrapper chooses between `StormTrooper` and `StormTrooper2` definitions (randomly for its default spawnflags); this is a valid alternative, but less deterministic for repeatable testing.
- The actual `NPC_spawner` body does not by itself establish all map keys required for every archetype. The generic `NPC_type` field and `human_merc` config are verified, while map geometry, exact origin conventions, and target activation still need a real map load test.
- A named spawner can be fired by a target chain, but the exact target/use linkage and valid map geometry still need an engine load test.
- The existing mission manifest uses abstract marker IDs. Those IDs are not engine entity names and are not automatically consumed by OpenJK.
- No Abandoned Relay BSP has been authored, compiled, or loaded yet.

## Next implementation sequence

1. Establish a reproducible Q3Map2 tool install for CI without distributing game assets.
2. Create a clean-room, minimal test map containing a player start and a generic `NPC_spawner` configured with `NPC_type = human_merc`.
3. Compile it with the Jedi Academy game profile against legally supplied game data.
4. Add a target-linked trigger only after its use/target contract is verified.
5. Load the resulting BSP in the pinned iOS engine build.
6. Only then connect the mission manifest to engine entities or add a narrow runtime loader.

Do not claim the mission is playable until the map loads and the encounter can be completed in an actual engine build.

## Verified trigger and target behaviour

The upstream iOS engine source was inspected directly:

- `trigger_once` sets its wait to -1, installs the shared multi-trigger touch/use handlers, initializes its brush trigger volume, and links the entity. Its delay is converted from seconds to milliseconds.
- The shared multi-trigger path activates the entity's use behaviour and ultimately fires its configured targets. This is the correct touch-trigger family for a one-time player exit, provided the map supplies a valid brush model and target.
- `target_relay` installs a use handler and fires its configured targets through `G_UseTargets`. It supports optional delay and wait fields, and an inactive spawnflag.
- `NPC_spawner` with a non-empty `targetname` waits for a use event; its spawn routine installs `useF_NPC_Spawn`. Without a targetname it auto-spawns during map startup. It accepts `NPC_type`, and the existing `human_merc` NPC definition is available in the repository.

### Candidate first-encounter wiring (engine behaviour verified; map still untested)

1. Player reaches an exit brush configured as `trigger_once`.
2. The trigger fires a named `target_relay`.
3. The relay activates a named `NPC_spawner` or a mission-completion target, depending on encounter phase.

This is only a wiring plan, not a tested map. Neither the project nor the upstream engine tree contains an example `.map`, `.bsp`, or `.ent` level to validate brush geometry, compiler output, or complete entity key syntax.
