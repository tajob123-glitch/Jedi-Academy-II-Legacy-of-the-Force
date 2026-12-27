# Jedi Academy II: Legacy of the Force

## Project status

This repository is the working development fork. Active work belongs on the `Development` branch. The original `master` branch remains an untouched reference.

**Current stage: 0 — source audit, candidate-baseline validation, and mobile-port planning.**

The checked-in repository contains the legacy Jedi Academy source tree. It does not yet contain a playable iPhone build, an Xcode project, a modern mobile build pipeline, or a verified build of this exact source tree.

## Target experience

- iPhone-first, landscape gameplay.
- Touchscreen controls and external game-controller support.
- Third-person Jedi action with lightsaber combat and Force abilities.
- A new single-player campaign and original supporting content.
- A larger world structure, with streaming and travel systems introduced incrementally.
- Future desktop builds for macOS and Windows where technically and legally practical.

## Development principles

1. Preserve the upstream source and keep active changes on `Development`.
2. Make small, reviewable commits; do not replace large engine subsystems without a working migration path.
3. Build and test the exact source baseline before changing rendering, input, or gameplay.
4. Keep platform-specific code isolated behind clear interfaces.
5. Treat performance, memory use, thermal limits, and touch ergonomics as first-class mobile requirements.
6. Do not bundle proprietary game data or third-party assets unless their licences explicitly allow it.
7. Record every build result and distinguish verified behaviour from plans.

## Roadmap

### Stage 0 — Audit and foundations
- [x] Map the legacy source layout and inspect representative platform entry points, graphics, input, and audio files.
- [x] Add repository sanity checks.
- [x] Run a successful Linux x86-64 single-player build of the maintained OpenJK candidate baseline in CI.
- [ ] Reproduce a build of the exact legacy source tree in this repository.
- [ ] Complete a file-level comparison between this source snapshot and the OpenJK candidate.
- [x] Document the iOS toolchain gap and proposed mobile input/rendering boundaries.

### Stage 1 — First buildable baseline
- Establish a reproducible supported build of the selected source baseline.
- Identify exact compiler versions, third-party dependencies, and runtime data requirements.
- Separate platform services from gameplay code.

### Stage 2 — Mobile platform layer
- Add an iOS application target and a supported renderer path.
- Add lifecycle, safe-area, orientation, storage, audio-session, and controller handling.
- Add scalable touch controls and configurable layouts.
- Validate on a real iPhone; simulator success alone is not sufficient.

### Stage 3 — First playable combat prototype
- One controllable player character.
- Third-person camera and movement.
- Lightsaber activation, attacks, blocking, and hit feedback.
- One test opponent with basic combat AI.
- One small test arena and a repeatable start/restart flow.
- Touch and controller input for all essential actions.

### Stage 4 — Vertical slice
- Original mission, dialogue, save/load, sound, UI, and a polished environment.
- Performance and memory budgets suitable for supported iPhones.

### Stage 5 — Expand the game
- Larger streamed environments, NPCs, quests, vehicles, creatures, and travel.
- Campaign, voice acting, cinematics, and additional worlds.

## Latest validation

- Repository source-sanity workflow: **passed** on 2026-12-27. This checks expected files and runs the Python audit script; it is not a game compile.
- OpenJK candidate reference build: **passed** on Linux x86-64 on 2026-12-27. GitHub Actions run: https://github.com/tajob123-glitch/Jedi-Academy-II-Legacy-of-the-Force/actions/runs/52050080160
- Important distinction: that workflow checks out `JACoders/OpenJK` into a separate CI directory and compiles that candidate. It does **not** compile the legacy source files stored in this repository.
- Exact legacy source-tree compile: **not yet verified**.
- Native iOS build: **not available yet**; no Xcode project or signed device build exists.

## Current limitations and risks

- The checked-in Unix Makefile is an old Quake 3-era build file with historical Linux/Mesa/Glide/X11 assumptions. It is not a modern iOS build configuration.
- The checked-in Mac graphics path uses legacy AGL; the Windows path uses WGL; the renderer is based on desktop OpenGL.
- Native iOS builds require Apple's toolchain on macOS. Linux Codespaces is useful for source editing and Linux checks, but cannot by itself produce a signed iPhone app.
- A source checkout is not a complete installable game; required retail asset archives have not been established as present or distributable.
- The source-code licence does not grant rights to Star Wars trademarks, characters, proprietary game data, or commercial game assets. Any public release requires a separate rights review.

## Definition of the first playable milestone

The first milestone is complete only when an installable iPhone build launches, starts a test level, allows the player to move and fight using both touch and a connected controller, and can be restarted without crashing. A source-code change or successful Linux reference compile alone does not meet this definition.
