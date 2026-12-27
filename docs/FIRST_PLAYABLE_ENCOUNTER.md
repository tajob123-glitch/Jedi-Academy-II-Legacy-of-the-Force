# First playable encounter: design specification

Status: implementation target, not yet implemented  
Platform: iPhone, landscape  
Engine: pinned OpenJK-iOS single-player build

## Purpose

Prove that the project can deliver one complete third-person action encounter on an iPhone before expanding into campaign content or large environments.

This is a production specification. It does not claim that the encounter, assets, or gameplay systems already exist.

## Encounter: The Abandoned Relay

The player enters a compact, original industrial relay station. A hostile security unit blocks the exit route. The encounter teaches movement, camera control, a basic melee weapon attack, one short-range Force-style ability, and enemy recovery through play rather than a long tutorial.

All names, dialogue, character designs, level geometry, textures, audio and story content created for this slice must be original or appropriately licensed. Do not import commercial game assets into the repository.

## Player flow

1. Load the encounter from the project-owned new-game entry.
2. Spawn at a safe entry point with the camera behind the player.
3. Move through a short approach space; verify touch movement, camera look, jump and collision.
4. Trigger the enemy's awareness when entering its detection range or line of sight.
5. Defeat the enemy using the basic attack and the first Force ability.
6. Reach the exit trigger and receive a clear encounter-complete state.
7. Save the completion flag, return to the title flow, and verify that progress restores.

## Enemy behaviour

Use one enemy archetype with a small, testable state machine:

- Idle: waits at its guard position.
- Alert: faces the player and signals awareness.
- Approach: moves into its effective attack range.
- Attack: performs a telegraphed attack with a clear active window.
- Recover: becomes briefly vulnerable after an attack.
- Stagger: reacts to a confirmed player hit or ability.
- Defeated: stops combat logic and plays the defeat response.

The enemy must not damage the player through walls or outside its attack window. The player must receive readable feedback when taking damage.

## Minimum acceptance checks

### Touch
- Left-side movement input moves the player consistently.
- Right-side camera input rotates the view without moving the player.
- Attack and ability controls are reachable in landscape without covering essential view.
- Touch cancellation, pause/resume and app backgrounding do not leave movement or attacks stuck.

### Controller
- Movement, camera, attack, ability, pause and confirm actions are mapped.
- Connecting or disconnecting a controller does not break touch input.
- The same encounter can be completed with controller only.

### Combat
- Attacks register only when the hit volume and timing are valid.
- One attack cannot apply repeated damage every frame to the same target.
- Enemy hit reactions and defeat state are visible.
- Ability use has a clear resource/cooldown rule and feedback.

### Progress
- Encounter completion is saved.
- Relaunching restores the completion flag.
- Missing or invalid save data safely falls back to a new game.

### Performance and stability
- The encounter loads and completes repeatedly without a crash.
- Record device model, iOS version, build SHA, frame rate observations and memory observations.
- Do not declare the slice complete from desktop or CI results alone.

## Explicit non-goals for this slice

- Open-world planets or seamless streaming.
- Spaceflight, speeders or creature mounts.
- Multiple enemy classes or boss encounters.
- Full campaign dialogue or recorded voice acting.
- Online multiplayer.
- Final art, music or cinematic presentation.

These remain later milestones after the mobile movement/combat loop is stable.
