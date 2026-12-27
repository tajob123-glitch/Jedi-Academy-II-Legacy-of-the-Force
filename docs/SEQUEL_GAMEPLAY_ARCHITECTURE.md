# Sequel gameplay architecture

Status: design baseline for the first original playable slice  
Target: iPhone first, landscape, touch controls and controller  
Engine baseline: Nodman/OpenJK-iOS, pinned in `engine/openjk`

## Product direction

This repository is developing an original single-player Jedi action-adventure concept on top of an iOS-capable OpenJK engine. The first goal is not to build every planet or vehicle at once. It is to establish one polished, repeatable gameplay loop that can be expanded without destabilising the mobile engine.

The eventual game direction includes a new campaign, a player-created Jedi identity, responsive third-person movement, lightsaber combat, Force abilities, large explorable locations, speeders and creature mounts, and a personal spacecraft for travel between worlds. The first milestone deliberately limits scope to a compact test location and one complete encounter.

## First playable vertical slice

The first playable milestone is considered complete only when all of these work in a signed installable iPhone build:

1. Launch directly into a project-owned title/menu flow.
2. Start a new game and load a small original test environment.
3. Move, turn, jump and use a stable third-person camera with touch controls.
4. Perform lightsaber attacks with readable hit reactions and reliable collision.
5. Use at least one Force ability with a visible gameplay effect.
6. Fight one enemy archetype that can detect, approach, attack and recover.
7. Complete the encounter and show a clear success state.
8. Save and restore the minimum required player progress.
9. Repeat the full loop using a supported physical controller.

A desktop compile, source-only change, or unsigned IPA is not sufficient evidence that this milestone is complete. Device testing is required.

## Technical layers

### 1. Mobile foundation

Keep the upstream iOS platform layer as isolated as practical. Preserve its touch layout editor, gamepad mapping, safe-area handling, graphics backend selection, and device defaults. Project-specific UI should use landscape-safe layouts and must not assume a keyboard or mouse.

### 2. Player controller and camera

Build on the existing Jedi Academy movement and animation systems where they provide useful behaviour. Add project-owned tuning for acceleration, stopping, turning, jump response, camera follow, camera collision and target framing. Touch and controller input must feed the same gameplay actions so they do not become two separate control implementations.

### 3. Combat

Keep combat deterministic and legible on a phone screen. Separate input buffering, attack selection, hit detection, damage, reaction animation and effects. Use the existing saber combat framework as a technical reference, but keep new encounter rules and balancing in project-owned code.

### 4. Force abilities

Represent each ability with a common lifecycle: availability, input start, target selection, resource/cooldown check, effect, interruption and release. This allows new abilities to share targeting and UI behaviour without duplicating input handling.

### 5. Enemies and encounters

Start with one enemy state machine: idle/patrol, notice, approach, attack, defend or evade, stagger, defeated. Keep perception, decision-making and animation presentation separate. Add further archetypes only after this loop is stable on-device.

### 6. World and streaming

Begin with one compact environment and explicit spawn/exit points. Later locations can be divided into streamable areas with defined memory budgets, collision boundaries, navigation data and save checkpoints. A seamless planet is a later optimisation, not a prerequisite for the first playable build.

### 7. Vehicles and interplanetary travel

Treat ground mounts, speeders and spacecraft as separate control modes sharing a common interaction and camera framework. Prototype one vehicle only after on-foot movement and combat are reliable. Planet transitions can initially be controlled loading sequences; seamless flight is not required for the first release milestone.

### 8. Audio and narrative

Use original dialogue, music, sound effects and story material for project-owned content. Keep dialogue data separate from presentation so temporary text can be replaced with recorded voice acting later. The first slice can use placeholder voice lines, but the final campaign goal is a fully voiced original cast.

## Engineering rules

- Keep `master` and `Development` untouched; active iOS work stays on `openjk-mobile`.
- Keep the upstream iOS engine pinned and changes auditable.
- Do not commit retail game data, proprietary models, textures, music, voice recordings or other commercial game assets.
- Keep new project systems in clearly named project-owned modules rather than scattering unrelated edits through upstream code.
- Prefer small changes that can be built and tested independently.
- Record the exact device, iOS version, build revision and test result for each on-device milestone.
- Do not call a feature complete until it has been exercised on an iPhone with both touch and controller input where relevant.

## Milestone sequence

| Milestone | Exit condition |
| --- | --- |
| A. iOS engine baseline | CI produces both unsigned app packages and module checks pass. |
| B. Install and launch | A signed build installs and launches on the target iPhone with legitimate user-supplied game data. |
| C. First playable encounter | The full movement, saber, Force and enemy loop works on-device. |
| D. Original campaign shell | Project-owned title flow, save slots, mission start/end and dialogue framework work. |
| E. First explorable location | A larger environment with navigation, interaction and checkpoints works within mobile memory limits. |
| F. Travel prototype | One ground vehicle or mount works with touch and controller. |
| G. World expansion | Additional locations and eventually spacecraft/planet travel are added after profiling. |

## Current blocker

Milestone A is waiting on the hosted macOS/Xcode workflow. The workflow must finish successfully and its IPA artifacts must be checked before moving to install testing. The current workflow produces unsigned packages; a legitimate signing and sideloading step is still required before the game can be tested on the user's iPhone.
