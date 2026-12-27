# Technical audit — initial source review

Date: 2026-12-27

## Repository baseline

- Working repository: `tajob123-glitch/Jedi-Academy-II-Legacy-of-the-Force`
- Active branch: `Development`
- Original reference branch: `master` (do not modify during this phase)
- Source tree: approximately 2,514 entries in the recursive Git tree at the time of review.
- The README identifies this as Jedi Academy source released under GNU GPL version 2.

## Findings verified from the checked-in files

### Build system

The file `code/unix/Makefile` identifies itself as a Quake 3 Unix Makefile and lists historical targets:
- Linux i386 full client
- Linux Alpha dedicated server
- SGI IRIX full client

It references old Mesa/Glide and X11 libraries and hard-coded historical source/build paths. It is not a modern portable build definition and must not be treated as the iPhone build system.

The tree includes legacy Visual Studio solution files, but the initial filename audit did not find an Xcode project, iOS target, Android Gradle project, CMake root, or existing GitHub Actions workflow.

### Source layout

The source tree includes legacy engine and game modules, renderer code, platform-specific directories, UI code, tools, and a `base` data directory. The presence of source files and configuration data does not prove that the complete retail asset package is present.

### Immediate engineering conclusion

Do not start by replacing the renderer or rewriting gameplay. First establish a known buildable baseline and map the boundaries between:
- platform entry points and lifecycle,
- renderer and graphics API,
- input and controller abstraction,
- audio backend,
- filesystem and asset loading,
- client/game modules.

Then introduce the iOS platform layer behind those boundaries.

## Required follow-up investigation

- Determine which source revision and upstream changes are present on `Development`.
- Identify all supported compilers and third-party dependencies.
- Locate the actual client entry point and platform abstraction interfaces.
- Identify the renderer's OpenGL calls and assess a Metal-compatible strategy.
- Identify audio backend dependencies and iOS audio-session requirements.
- Inspect asset formats and verify which content is present and distributable.
- Establish a reproducible Linux build before attempting platform migration.

## Validation status

This is a source inspection, not a successful build. No executable has been produced or run as part of this audit.

## Follow-up platform-boundary inspection

The following source files were inspected directly on `Development`:

| Area | Files | Finding |
|---|---|---|
| macOS-era platform entry/lifecycle | `code/mac/mac_main.c` | Contains the legacy platform startup path and input/network initialization. It is not an iOS application entry point. |
| macOS-era graphics | `code/mac/mac_glimp.c` | Uses Apple AGL APIs (`aglGetError`, AGL pixel-format/context setup). AGL is not the iOS graphics API and cannot be reused as an iPhone renderer. |
| macOS-era input | `code/mac/mac_input.c` | Separate legacy input implementation; it is not UIKit/GameController integration. |
| macOS-era audio | `code/mac/mac_snddma.c` | Uses legacy Mac sound structures; this is not an AVAudioSession backend. |
| Windows startup | `code/win32/win_main.cpp` | Has a Win32 `WinMain` entry point and platform initialization. |
| Windows graphics | `code/win32/win_glimp.cpp` | Creates a WGL/OpenGL context using Win32 window/device-context APIs. |
| Renderer interface | `code/renderer/qgl.h`, `code/renderer/tr_init.cpp` | Renderer is built around legacy desktop OpenGL entry points and extension loading. |
| Gameplay input | `code/client/cl_input.cpp` | Existing gameplay input is part of the legacy client input system; it still needs a deliberate touch/controller mapping layer. |

### Porting consequence

The existing Mac directory is useful as historical reference for platform separation, but it is not a shortcut to iOS. The AGL graphics path, legacy Mac input/audio services, Win32 WGL path, and desktop OpenGL renderer all require replacement or adaptation for a supported iPhone target. A Metal-capable renderer path must be proven before treating the engine as viable on current iOS devices.

### What the first CI run proves

The GitHub Actions workflow completed successfully on 2026-12-27. It checked that expected source/documentation files exist and that the audit script runs. It did **not** compile the C/C++ engine, link an executable, launch a game, test assets, or test an iPhone build. This is a repository sanity check only.

### Recommended next engineering gate

Before touching renderer/gameplay code, establish a supported Linux build of the existing client or a maintained OpenJK-based build path. Record exact compiler versions, dependencies, build commands, and any source patches. If the current fork cannot be built reproducibly, decide whether to port this source directly or rebase selected changes onto a maintained OpenJK codebase. Keep that decision evidence-based and preserve the current fork as the reference.
