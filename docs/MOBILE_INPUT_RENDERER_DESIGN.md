# Mobile input and renderer design

Date: 2026-12-27
Status: design proposal; no mobile code has been merged.

## Verified upstream facts

- OpenJK's single-player build is controlled by `BuildSPEngine`, `BuildSPGame`, and `BuildSPRdVanilla` in the root CMake configuration.
- The existing shared SDL input implementation is `shared/sdl/sdl_input.cpp`. It currently handles keyboard/mouse and SDL joystick input.
- The single-player vanilla renderer initializes desktop OpenGL in `code/rd-vanilla/tr_init.cpp`.
- The renderer CMake target calls `find_package(OpenGL REQUIRED)` in `code/rd-vanilla/CMakeLists.txt`.

These facts mean that enabling an iOS SDL window alone will not produce an iPhone game. The current SP renderer has a hard desktop-OpenGL dependency and must be replaced or ported to an iOS-compatible graphics backend.

## Recommended input architecture

Keep gameplay commands independent from the physical input device. Add an input-source layer which converts all sources into the same semantic actions:

| Semantic action | Touch UI | Controller |
|---|---|---|
| Move | Left virtual stick | Left stick |
| Look | Right-side drag zone | Right stick |
| Jump | On-screen button | Face button |
| Attack | On-screen saber button | Face/trigger mapping |
| Block | Hold on-screen button | Shoulder button |
| Force power | Context/action button | Shoulder/face mapping |
| Interact | Context button | Face button |
| Pause | Menu button | Start/options |

Implementation rules:
1. Do not let UI buttons call gameplay functions directly. They submit press/release state to the semantic input layer.
2. Preserve analog values for movement and camera look; do not reduce sticks to only four keyboard directions.
3. Support simultaneous movement, camera, and combat inputs.
4. Keep controller mapping configurable and persist user remaps.
5. Respect iOS safe areas, landscape orientation, and touch cancellation when the app is interrupted.
6. Controller and touch inputs must be usable together; a connected controller should not disable touch UI.
7. Add dead-zone, sensitivity, inversion, and left/right-handed touch-layout settings.

## Recommended renderer strategy

Do not try to force the current desktop OpenGL renderer into an iPhone build by changing only CMake flags.

Create a renderer boundary with two implementations:
- Desktop reference backend: existing OpenJK OpenGL renderer, retained for Linux CI and compatibility.
- Mobile backend: a deliberate Metal-capable renderer implementation, initially limited to the features needed by a small test scene.

The mobile renderer proof should demonstrate:
- device/swapchain creation and frame presentation;
- vertex/index buffers and basic textured geometry;
- depth testing and alpha blending;
- shader/material loading;
- skeletal model rendering and animation;
- light, shadow, and particle basics;
- texture/mesh memory budgeting and device-loss/background handling.

A minimal Metal triangle is not enough to call the port complete. The gate is a small in-engine scene showing an animated character, a world surface, a light, and a transparent lightsaber blade.

## Incremental implementation gates

1. Build the unmodified OpenJK SP engine on Linux (reference CI).
2. Identify the exact SDL version and whether its iOS platform layer is usable for app lifecycle, touch and GameController events.
3. Add a compile-time mobile platform target without changing desktop behaviour.
4. Prove iOS app lifecycle and input events in a minimal shell.
5. Prove a Metal render backend with a simple scene.
6. Port model/material/animation rendering incrementally.
7. Connect semantic input to the existing gameplay command layer.
8. Profile on a real iPhone before expanding scene complexity.

## Current non-goals

- No claims of an iOS build or playable prototype yet.
- No replacement of the renderer before the Linux reference build is understood.
- No importing proprietary game assets into this repository.
- No large-scale open-world, campaign, vehicle, or voice work before the engine and mobile rendering gates are passed.
