# Legacy of the Force — campaign and world direction

This is the direction for the original OpenJK/Jedi Academy single-player project. It is a development specification, not a claim that these systems are already playable.

## Core premise

A later-era story follows Cade Katarn as a field operative connected to Luke Skywalker's Jedi Academy. Luke Skywalker and Kyle Katarn are older, experienced mentors: Luke is calm, measured and focused on rebuilding the Order; Kyle is pragmatic, dry-witted and battle-tested, with a complicated history that makes him cautious about repeating past mistakes. They are major story characters, not disposable mission briefers. Their advice, disagreements and decisions shape the campaign.

The opening arc begins with The Abandoned Relay. Its recovered navigation data points toward a larger Remnant operation and establishes the need to return to the Academy for debriefing.

## The Jedi Academy hub

- A persistent Yavin IV academy hub is the campaign's home base.
- Explore the temple grounds, training areas, hangars, library/archives, meditation spaces and surrounding jungle paths.
- Speak with Luke, Kyle, instructors and students; receive missions, training and character conversations.
- Training spaces provide repeatable lightsaber, Force and movement challenges.
- Academy state changes as the story progresses: new students arrive, NPC conversations update, rooms unlock and mission consequences are reflected.
- Use the original engine's map and server systems. Build the hub as connected playable map areas with reliable transitions first; do not promise a seamless open world until memory, asset streaming and save-state constraints are solved.

## Open-world structure

The target is a connected, explorable campaign rather than one enormous map. Use a central Academy hub, a starship/mission-selection layer and several substantial planetary regions. Each region should have optional paths, side missions, enemy patrols, hidden Force-related discoveries, environmental puzzles and return routes. Mission completion should persist important world and story flags.

Initial world structure:
1. Yavin IV — Jedi Academy hub and surrounding jungle.
2. Imperial/Remnant relay outpost — The Abandoned Relay mission region.
3. A populated settlement and industrial district for investigation and side quests.
4. A hostile wilderness/ruin region for exploration, traversal and Force puzzles.
5. Later campaign locations unlocked through story progress.

## Vehicle and space travel

- A player-piloted starship is the long-term travel interface between planets.
- Start with a hangar launch sequence, a short controllable space-flight segment and a landing/arrival transition.
- Add a small number of controllable ground vehicles only where they serve the location and mission design.
- Vehicle handling should include acceleration, braking, steering, collision response, camera follow, entry/exit and clear controller/touch support.
- Space travel should be staged and bounded initially. Seamless planetary flight, orbit, atmospheric entry and uninterrupted landing are a later technical milestone, not a first-release promise.
- Keep vehicle/space systems modular so the core single-player game remains playable without them.

## Lightsaber dismemberment and combat

The original Jedi Academy codebase already has its own saber, Ghoul2 character and dismemberment-related systems. Preserve and investigate those first; do not bolt on a separate gore engine.

Target behaviour:
- Location-aware saber strikes against supported enemy rigs.
- Dismemberment only where the original skeleton/model surfaces and game rules support it.
- Clear hit reactions, stagger, knockback, block recoil and death states.
- Stance identity (fast, medium, strong), readable attack wind-up, combo links, directional attacks, blocks, parries and recovery windows.
- Distinct duel behaviour for trained saber enemies versus blaster troops.
- Respect the game's existing dismemberment/gore settings and add a clear option if new effects are introduced.
- Never promise every character can be dismembered: compatible Ghoul2 assets and valid bolt/surface mappings are required.

## Physics and environmental interaction

Improve the existing idTech3 movement and game physics incrementally:
- More convincing knockback and momentum transfer.
- Force Push/Pull impulses on supported NPCs and props.
- Ragdoll-like reactions only if compatible with the existing Ghoul2/engine implementation; otherwise use authored death animations and controlled physics props.
- Movable crates, loose weapons, breakable set dressing and physics-based puzzles.
- Consistent collision, grounded movement, slopes, steps, vehicle collision and network/server authority.
- Performance budgets for mobile-class devices; avoid expensive per-frame simulation for every object.

## Force progression

Build on the original Force power framework and unlock powers through training and story progression. The intended roster includes Push, Pull, Speed, Mind Trick, Lightning and Saber Throw, with rank upgrades and meaningful Force-energy costs. Each power needs an actual input binding, cooldown/energy rules, target validation, feedback and enemy counterplay before it is considered implemented.

## Story and character direction

- Luke: older, wiser Grand Master figure; compassionate but not naïve, willing to challenge Cade when necessary.
- Kyle: older veteran Jedi and mentor; practical, sharp humour, tactical experience and emotional depth.
- Cade: capable but still developing, with room for player choices, relationships and earned progression.
- Dialogue should use in-engine conversations with speaker identity, subtitles, camera staging and interrupt/skip behaviour. Radio chatter is useful in missions but should not replace important face-to-face Academy scenes.
- Give Luke and Kyle distinct voices and roles; do not reduce them to exposition dispensers.
- Story choices should affect dialogue, mission support and Academy state, while keeping the main campaign coherent.

## Technical implementation sequence

1. Get the native Apple Silicon Mac build compiling and launchable; verify the engine with legitimate game data.
2. Compile and test The Abandoned Relay in the original engine; confirm lights, NPC spawners, target chains and map readability.
3. Audit existing Ghoul2 dismemberment, saber damage traces, hit locations and Force powers. Record what already works before changing it.
4. Tune saber combat and supported dismemberment in one controlled duel test map.
5. Add physics interactions using existing engine facilities and a small set of test props.
6. Implement Academy hub conversations and persistent story flags.
7. Add connected planetary regions and mission progression.
8. Prototype one ground vehicle and one short space-flight segment.
9. Expand toward a larger explorable campaign only after memory, loading, save and performance tests pass.

## Scope and verification rules

- The campaign direction above is planned content. It is not yet implemented in gameplay.
- A source commit, JSON entry or successful map compile does not prove runtime behaviour.
- Verify each system in the original engine with real game assets and record the tested platform, map, controls and result.
- Keep the original OpenJK/Jedi Academy engine as the foundation. Do not substitute the browser prototype or a parallel renderer.
- Mac build and a first playable original-engine mission remain the immediate priorities.
