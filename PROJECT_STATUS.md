# Jedi Academy II: Legacy of the Force

## Project status

This repository is the working development fork. Active work belongs on the `Development` branch. The original `master` branch is being kept as an untouched reference.

**Current stage: 0 — source audit and mobile-port planning (in progress).**

The initial repository sanity workflow is passing. A follow-up inspection has confirmed that the checked-in Mac graphics path uses legacy AGL, the Windows path uses WGL, and the renderer is based on desktop OpenGL. This is not yet a compiler/build validation.

The repository currently contains the legacy Jedi Academy source tree. It is not yet a playable iPhone build, and no iOS app target or modern mobile build pipeline has been verified.

## Target experience

- iPhone-first, landscape gameplay.
- Touchscreen controls and external game-controller support.
- Third-person Jedi action with lightsaber combat and Force abilities.
- A new single-player campaign and original supporting content.
- A larger world structure, with streaming and travel systems introduced incrementally.
- Future desktop builds for macOS and Windows where technically and legally practical.

## Development principles

1. Preserve the upstream source and keep all active changes on `Development`.
2. Make small, reviewable commits; do not replace large engine subsystems without a working migration path.
3. Build and test the existing engine before changing rendering, input, or gameplay.
4. Keep platform-specific code isolated behind clear interfaces.
5. Treat performance, memory use, thermal limits, and touch ergonomics as first-class mobile requirements.
6. Do not bundle proprietary game data or third-party assets unless their licences explicitly allow it.
7. Record every build result and distinguish verified behaviour from plans.

## Roadmap

### Stage 0 — Audit and foundations
- [x] Map initial engine modules and inspect representative platform entry points, graphics, input, and audio files.
- [x] Add a lightweight repository sanity workflow and confirm its first run passes.
- [ ] Map all build dependencies and establish a reproducible engine compile.
- [ ] Audit source history against upstream/OpenJK and choose the build baseline.
- Establish repeatable desktop/Linux build checks in cloud CI.
- Document the iOS toolchain gap and proposed port boundary.

### Stage 1 — First buildable baseline
- Get a reproducible supported desktop build.
- Identify the exact renderer, audio, filesystem, and input dependencies.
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

- GitHub Actions run: `Source sanity checks` — **passed** on 2026-12-27.
- Checks performed: required file presence and Python audit script execution.
- Engine compile: **not yet attempted/verified**.
- Native iOS build: **not available yet**; no Xcode project or signed device build exists.

## Current limitations and risks

- The checked-in Unix Makefile describes very old Linux, Mesa/Glide, and X11-era targets. It is not an iOS build configuration.
- No iOS project, Xcode project, or mobile CI workflow has been verified in the current source tree.
- Native iOS builds require Apple's toolchain on macOS. GitHub Codespaces is useful for source editing and Linux builds, but it cannot by itself produce a signed native iPhone app.
- The source-code licence does not grant rights to Star Wars trademarks, characters, proprietary game data, or commercial game assets. Any public release requires a separate rights review.

## Definition of the first playable milestone

The first milestone is complete only when an installable iPhone build launches, starts a test level, allows the player to move and fight using both touch and a connected controller, and can be restarted without crashing. A source-code change or a successful Linux compile alone does not meet this definition.
