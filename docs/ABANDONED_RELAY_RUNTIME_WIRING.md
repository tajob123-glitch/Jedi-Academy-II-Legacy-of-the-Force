# The Abandoned Relay — original-engine wiring

This mission is authored for the Jedi Academy single-player entity system, not the separate browser prototype.

## Original gameplay code reused

- `code/game/NPC_spawn.cpp`: `SP_NPC_spawner` supports named NPC spawners that wait for a target to activate them.
- `code/game/g_target.cpp`: `target_relay` forwards activation to its target; `target_print` sends mission text to the activating player.
- `code/game/g_spawn.cpp`: registers the original `trigger_once`, `func_button`, `target_relay`, `target_print`, `target_position` and `NPC_spawner` entity classes.
- `code/game/g_objectives.cpp` and `code/game/objectives.h`: existing Jedi Academy mission objective and save-game framework.

## Map event chain

1. The entry `trigger_once` sends the briefing message and activates the first named NPC spawner through a `target_relay`.
2. Each NPC spawned by the first wave receives its `NPC_target` death target from the spawner. The original `NPC_Spawn_Do` code copies that value to the spawned NPC's `target`, and the original combat death path calls `G_UseTargets`. Both deaths therefore increment the `target_counter`.
3. When the counter reaches zero, it activates the second named NPC spawner through the `relay_wave1_cleared` target chain.
4. The control-sector `trigger_once` displays the control-room message; it does not itself activate the second wave.
5. The relay shutdown `func_button` sends the shutdown message and activates the Reborn commander spawner.
6. The exit `trigger_once` displays the mission-complete message.
7. `target_position` entities provide named mission markers; the mission JSON records the higher-level objective and checkpoint data.

The wave-one death counter is wired using native Jedi Academy entity behaviour, but it still needs an in-game test with the actual NPC assets. The map compile and source validators do not prove that the encounter plays correctly.

## Important integration boundary

The .map uses native Jedi Academy entity classes and the original game data definitions for its NPC archetypes. Q3Map2 compiles the map source in CI. The JSON manifest is currently a project-owned mission specification; it is not yet parsed by the game at runtime, and the map's text prompts are not a replacement for the original objective HUD/save integration. The next implementation step is to bind the six manifest objectives and checkpoint state to the existing objective/save framework, then test the BSP with legitimate Jedi Academy asset data in the engine.

## Asset requirement

The source repository does not contain the retail Jedi Academy .pk3 asset archives. The map references original-game texture shaders and NPC archetypes, so the matching legally obtained game data must be available to the runtime for the intended visual result. A successful BSP compile proves map geometry/entity compilation only; it does not prove in-game visual or mission testing.
