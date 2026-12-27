# iPhone port plan

## Goal

Create a native iPhone game build from the existing codebase while preserving the original source history and keeping platform-specific work isolated.

## Important toolchain constraint

A native iOS application must be built, signed, and packaged with Apple's Xcode toolchain on macOS. A Linux GitHub Codespace can inspect and edit the source and run Linux checks, but it cannot replace Xcode or sign an iPhone app. The project therefore needs a macOS build runner or another supported Mac build service before device installation can happen.

## Proposed layers

### 1. Platform shell

Owns:
- application startup and shutdown,
- foreground/background lifecycle,
- orientation and safe areas,
- persistent storage and save paths,
- audio session setup and interruptions,
- haptics,
- controller connection/disconnection,
- iOS logging and crash diagnostics.

### 2. Input abstraction

Expose gameplay actions rather than platform-specific button codes:
- move,
- look,
- jump,
- interact,
- primary saber attack,
- secondary saber action,
- block,
- Force power selection/use,
- pause/menu.

Map both touch controls and supported controllers to the same actions. Controller support must not be required to start or finish the first prototype.

### 3. Rendering

The existing renderer is legacy desktop-era code. Before choosing a migration, inventory the actual graphics API calls and shader/material assumptions.

Preferred investigation order:
1. Confirm whether a modern OpenGL ES path can be used as a temporary compatibility bridge on target iOS versions and hardware.
2. Evaluate a Metal backend or a maintained abstraction layer for long-term support.
3. Keep renderer-specific code behind a narrow interface so gameplay and game rules are not coupled to one graphics API.

Do not claim a Metal port exists until it is implemented and tested on device.

### 4. Audio

Audit the current sound backend, codecs, mixing, and streaming assumptions. Add an iOS audio backend with interruption handling and sensible mobile memory/latency settings.

### 5. Performance

Set budgets only after profiling a baseline device. Track:
- frame time and frame pacing,
- memory and asset streaming peaks,
- thermal throttling,
- battery use,
- shader and texture costs,
- load and resume times.

## First device prototype

The first iPhone prototype should be deliberately small:
- one test arena,
- one player,
- one enemy,
- third-person camera,
- movement and jump,
- saber on/off and basic attacks,
- block and one Force ability,
- touch HUD,
- controller mapping,
- pause and restart.

No open-world streaming, spacecraft, mounts, large campaign, or voice acting should be added before this combat loop is stable.

## Build and delivery sequence

1. Reproducible Linux build and automated source checks.
2. iOS platform shell and renderer feasibility prototype.
3. Xcode project and unsigned development build.
4. Signed install on a physical iPhone.
5. Touch/controller functional tests and performance profiling.
6. TestFlight or another suitable distribution route when the build is stable.

## Release and content note

The source code's GPLv2 licence does not grant rights to proprietary game assets or the Star Wars intellectual property. Use only assets that are owned, original, or appropriately licensed, and review naming/branding before any public distribution.
