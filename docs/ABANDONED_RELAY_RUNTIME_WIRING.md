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
4. The control-sector message trigger is separate from a second, initially inactive control-room objective trigger. The Reborn wave-clear chain activates that second trigger through `target_activate`, so entering the room before defeating reinforcements cannot complete `reach_control`. Once enabled, it fires a native `target_relay` and `target_print` objective message.
5. The relay shutdown `func_button` sends the shutdown message and activates the Reborn commander spawner.
6. The exit `trigger_once` is marked INACTIVE (spawnflag 128) at map start, so touching the extraction area early does nothing.
7. When the commander dies, the NPC death target increments `relay_commander_counter`. Its completion fires the `relay_commander_cleared` chain, which displays the commander-defeated message and then fires `relay_escape_update`.
8. The `target_activate` entity named `relay_escape_update` clears the inactive state on `relay_exit_trigger`. Only then can the exit `trigger_once` display mission completion.
7. `target_position` entities provide named mission markers; the mission JSON records the higher-level objective and checkpoint data.

The wave-one death counter is wired using native Jedi Academy entity behaviour, but it still needs an in-game test with the actual NPC assets. The map compile and source validators do not prove that the encounter plays correctly.

## Important integration boundary

The .map uses native Jedi Academy entity classes and the original game data definitions for its NPC archetypes. Q3Map2 compiles the map source in CI. The JSON manifest is currently a project-owned mission specification; it is not yet parsed by the game at runtime, and the map's text prompts are not a replacement for the original objective HUD/save integration. The next implementation step is to bind the seven manifest objectives and checkpoint state to the existing objective/save framework, then test the BSP with legitimate Jedi Academy asset data in the engine.

## Asset requirement

The source repository does not contain the retail Jedi Academy .pk3 asset archives. The map references original-game texture shaders and NPC archetypes, so the matching legally obtained game data must be available to the runtime for the intended visual result. A successful BSP compile proves map geometry/entity compilation only; it does not prove in-game visual or mission testing.


## Visual and combat direction added to the mission spec

The current greybox has baked-light entities around the entry, security hall, control sector and extraction side. Cool blue pools define the Imperial interior, while warm red/orange pools draw attention to the relay machinery and late-mission threat. These are map light entities; they still need BSP relighting and in-engine visual review with the retail shader assets.

The mission manifest now includes a staged radio/confrontation dialogue pass, six planned Force abilities (Push, Pull, Speed, Mind Trick, Lightning and Saber Throw), and a lightsaber combat specification covering fast/medium/strong stances, combo chains, directional attacks, block/parry timing, enemy reactions, lock-on and target switching. These are design data only at this point: the manifest is not yet consumed by the runtime, so none of these new combat or dialogue features should be described as implemented in gameplay.

## Implementation order

1. Verify the Mac app build and launch the original single-player engine.
2. Confirm map lighting and all entity target chains with legitimate Jedi Academy game data.
3. Connect mission dialogue and objective state to native game/cgame UI and save behaviour.
4. Reuse the original saber combat and Force-power systems first; tune timing, enemy reactions and input only after a baseline in-game test.
5. Add the missing Force powers by extending the original game's existing power framework rather than creating a parallel combat system.


## Commander-gated extraction — verified native behaviour

The pinned OpenJK iOS source at `16ccbb46f10faa5c5e4b4aac273d199d81853d19` was inspected for the exit gate:

- `code/game/g_spawn.cpp` registers `target_activate` and `target_deactivate`.
- `code/game/g_utils.cpp` implements `target_activate` by calling `G_SetActiveState(self->target, ACT_ACTIVE)`; that clears `SVF_INACTIVE` on the named target entities.
- `code/game/g_trigger.cpp` checks `SVF_INACTIVE` before allowing a trigger to fire, and `InitTrigger` applies spawnflag 128 as the inactive state.
- The mission's exit trigger is therefore disabled at spawn and enabled by the existing commander-death target chain. No new engine entity or custom C++ behaviour was needed.

The map's gated version compiled successfully with the pinned Q3Map2 CI toolchain. The source/manifest validator also passes on the latest branch head. Neither result substitutes for an in-game mission test.

## Existing objective and save-game constraints

The pinned original game source was also checked before changing objective handling:

- `objectives.h` explicitly warns not to change `MAX_MISSION_OBJ`, because it affects the save-game structure. The fixed `MAX_OBJECTIVES` enum and objective table are part of the original mission system.
- `g_objectives.cpp` saves and loads the player's `mission_objectives` array using the existing `OBJT` save-game chunk.
- `g_cmds.cpp` exposes `setobjective` and `viewobjective`, which operate on the fixed objective array; they are not a general manifest loader.
- The mission JSON is still not read by the game. Adding objective enum entries or changing the saved client/session layout would risk compatibility with existing Jedi Academy saves.

For the sequel HUD, keep the original save layout intact. Before implementing a new persistent mission-state store, inspect the save-game chunk reader/writer's compatibility rules and the client UI's objective-data lookup. Do not assume an unknown custom chunk is safely ignored, and do not repurpose original objective IDs until their existing campaign use is audited.


## Native dialogue pass

The first dialogue beats are now connected to the map's native entity chain rather than existing only in the JSON design notes. The map uses original `target_delay` and `target_print` entities to sequence short on-screen dialogue after mission events: first contact, checkpoint clear, Reborn arrival, terminal shutdown, commander confrontation, commander defeat and extraction. The manifest declares each runtime delay/print pair, and the validator checks that every declared pair resolves to a real native map entity with a non-empty message.

These are timed center-screen text lines, not recorded voice acting, facial animation or a cinematic dialogue system. The Q3Map2 compile and validator still need to pass for the latest map/manifest revision, followed by an in-game pacing and trigger test.


## Reinforcement wave tracking

The second encounter now has a native death counter as well. The Reborn spawner sends each defeated NPC to `relay_wave2_counter`; when both are defeated, the map fires `relay_wave2_cleared`, displays a checkpoint message and runs Cade's follow-up line through a native delay/print chain. This makes the reinforcement encounter's completion observable in the level rather than relying only on the manifest's encounter count.

The validator checks that the spawner points to the correct counter, the counter expects both NPCs, and the completion target exists. The terminal remains the separate action that releases the commander encounter.


## Corrected commander release gate

The reinforcement-clear event now ends the second wave without spawning the commander. The commander release is delayed from `relay_shutdown_print`, which is fired by the control terminal. The source validator explicitly rejects any `relay_wave2_cleared` delay that targets `relay_commander_release` and requires the terminal shutdown chain to release the commander after its delay. This preserves the intended story order: clear the room, operate the terminal, then face the commander.


## Terminal-to-commander delay chain

The terminal shutdown now targets a three-second `target_delay` named `relay_shutdown_print`, which then fires `relay_commander_release`. That targetname activates the native commander `target_relay` and a second one-second dialogue delay leading to `relay_commander_line`. The manifest's `commander_intro` entry points to the latter delay targetname. This keeps the boss spawn and its introduction behind the terminal interaction while preserving the deliberate pause.


## Current encounter order — authoritative map wiring

The current map and validator use this order: the first counter starts the Reborn wave; the second counter reports that the reinforcement room is clear and plays Cade's follow-up line, but does not release the commander. The player then activates the control terminal. Its shared targetname fires the shutdown print, a two-second terminal dialogue delay, and a separate three-second delay. That three-second delay targets `relay_commander_release`, which activates the commander spawner and starts a one-second delay for the commander's introduction. The commander death counter then unlocks the inactive extraction trigger. This is the intended current source wiring; earlier notes in this document describing the second wave itself releasing the commander have been removed.


## Save-game compatibility audit — sequel objective state

A follow-up inspection of the pinned source confirms that simply appending a new mission chunk to the existing save stream is not a safe compatibility shortcut:

- `SavedGame::read_chunk` reads the next chunk in sequence and fails if its ID does not match the requested ID. It does not search ahead or silently skip unknown chunks.
- `SavedGameHelper::read_chunk` throws on a missing/mismatched chunk. The `GCLI` client chunk has a dedicated retail-layout fallback in `g_savegame.cpp`; this is a specific compatibility path, not general unknown-chunk handling.
- The save file has a version chunk (`_VER`) checked at open. A new sequel save format therefore needs an explicit version/compatibility design rather than an unannounced extra chunk.
- The original datapad mission owner-draw calls `Draw_DataPad(DP_OBJECTIVES)`, while cgame's objective-update notification reads the existing `missionInfo_Updated` and `cg_updatedDataPadObjective` signals. These paths are coupled to the legacy objective data and UI.

Implementation decision: do not append a custom chunk to the legacy save stream, change `MAX_MISSION_OBJ`, alter the saved client/session layout, or repurpose an original campaign objective slot. The next sequel-state implementation should first define a separately versioned sequel save container (or a formally versioned extension at the save-system level), then add its own runtime/UI bridge. The current mission JSON and map prompts remain authoring data and native level messaging, not persistent objective tracking.


## Control-room objective trigger

The previously missing `reach_control` map event is now wired as native entities. A second `trigger_once` occupies the control-room volume but starts inactive (spawnflag 128). When the Reborn death counter completes, the `relay_wave2_cleared` target chain also activates `relay_control_room_enable`, which enables `relay_reach_control_trigger`. Entering that volume then fires `relay_reach_control` and displays the objective update. This prevents the player from completing the control-room step before clearing the reinforcement wave. The manifest records the matching `relay_control_room_entered` objective event. This is native in-map messaging/progression wiring; it still does not create persistent objective HUD state or load the manifest in the engine.
