# Legacy engine port map

Date: 2026-12-27
Status: source inspection only; no port code has been added.

This map records concrete entry points in the legacy source tree so future work can be targeted instead of rewriting the engine blindly.

## Existing seams

| Concern | Legacy source location | What it currently represents | Mobile implication |
|---|---|---|---|
| Gameplay input commands | `code/client/cl_input.cpp` | Converts held/released key states into movement and action commands; tracks multiple simultaneous sources through `kbutton_t`. | Preserve the press/release semantics, but feed them from touch and controller events as well as keyboard input. Analog stick values need a separate continuous path rather than being reduced to key presses. |
| Renderer initialization | `code/renderer/tr_init.cpp` | Initializes the existing renderer and its graphics state. | Renderer startup must be isolated from iOS app lifecycle and graphics-device creation. |
| OpenGL declarations/loading | `code/renderer/qgl.h`, `code/renderer/qgl_linked.h` | Desktop OpenGL function declarations and linkage path. | This is not a Metal backend. Inventory renderer calls before selecting a translation or replacement strategy. |
| macOS startup | `code/mac/mac_main.c` | Legacy Mac application startup and platform initialization. | Historical reference only; not a UIKit entry point. |
| macOS graphics | `code/mac/mac_glimp.c` | Uses Apple AGL context APIs. | AGL is not the iOS graphics interface and cannot be reused as the iPhone renderer. |
| macOS input | `code/mac/mac_input.c` | Legacy Mac input handling. | Needs a new touch and GameController event source. |
| macOS audio | `code/mac/mac_snddma.c` | Legacy Mac sound DMA backend. | Needs an iOS audio-session-aware backend or a supported cross-platform audio layer. |
| Windows startup/graphics/input | `code/win32/win_main.cpp`, `code/win32/win_glimp.cpp`, `code/win32/win_input.cpp` | Win32 entry point, WGL graphics setup, and Windows input. | These files are not suitable as an iOS platform shell. |
| Legacy build recipe | `code/unix/Makefile` | Historical Quake 3 Unix Makefile with old platform assumptions and fixed paths. | Not a reliable modern Linux or iOS build definition without significant work. |

## Input integration direction

The existing `cl_input.cpp` already models actions as held/released states. A mobile adapter should therefore:
1. Translate touch-down/touch-up into the same semantic press/release lifecycle.
2. Translate controller button-down/button-up into that lifecycle.
3. Feed analog movement and look axes without quantising them to keyboard directions.
4. Handle touch cancellation, app suspension, controller disconnect, and focus loss by releasing held actions to prevent stuck movement/attacks.
5. Keep touch and controller available simultaneously.

Do not wire HUD widgets directly into gameplay internals. They should submit input state through the adapter.

## Renderer integration direction

The current renderer depends on desktop OpenGL entry points. Before implementing a mobile backend:
1. Inventory the renderer's GL calls and extension assumptions.
2. Identify which calls are core rendering requirements versus optional effects.
3. Define a narrow renderer-facing resource/command boundary.
4. Keep the current desktop path compiling while a mobile backend is developed independently.
5. Require an animated character, lit world geometry, and a transparent saber effect in the device proof scene.

A wrapper around a few GL calls or a blank Metal screen is not a completed renderer port.

## Build truth

The successful OpenJK reference workflow builds a separate checkout of `JACoders/OpenJK`; it does not compile this repository's legacy source tree. The old `code/unix/Makefile` is not sufficient evidence of a reproducible build. The exact legacy source compile remains an open gate.

## Immediate next engineering task

Compare these same functional areas against OpenJK's maintained source, then choose a baseline. Do not start a broad source transplant until the client, game, renderer, and platform boundaries have been compared and the required runtime assets/data are understood.
