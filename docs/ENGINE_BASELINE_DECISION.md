# Engine baseline decision — investigation notes

Date: 2026-12-27

## Current fork state

The `Development` branch contains the active project work. The original `master` reference branch remains untouched. Project documentation and validation work have been added; the original legacy engine source files have not yet been modified.

The repository contains legacy Jedi Academy source and configuration/gameplay definitions under `base/`, but this source checkout is not established as a complete installable game. The required retail binary asset archives have not been verified as present or distributable.

## Candidate technical baseline: OpenJK

OpenJK is a maintained community codebase for Jedi Academy/Jedi Outcast, with GPLv2 licensing and a CMake-based build. Its project README describes supported desktop platforms including Linux and macOS/Apple Silicon.

Official references:
- https://github.com/JACoders/OpenJK
- https://github.com/JACoders/OpenJK/wiki/Compilation-guide
- https://github.com/JACoders/OpenJK/blob/master/CMakeLists.txt

OpenJK is **not** an iOS-ready game project. Existing project evidence does not establish an iOS app target, UIKit lifecycle integration, a complete touch/GameController layer, an iPhone-ready renderer, signing, or an iPhone-ready asset package. It remains a candidate code baseline to evaluate, not a finished mobile port.

## CI validation — 2026-12-27

A GitHub Actions workflow successfully configured and compiled the OpenJK single-player targets on Ubuntu 24.04 / Linux x86-64.

Run:
https://github.com/tajob123-glitch/Jedi-Academy-II-Legacy-of-the-Force/actions/runs/52050080160

The workflow checks out `JACoders/OpenJK` into a separate `openjk/` directory and builds that checkout. It does **not** compile the legacy engine source stored in this repository. This is a successful candidate-baseline build only.

## Recommendation

Do not transplant large amounts of OpenJK code into this fork blindly. The next step is a file-level comparison of the legacy source snapshot and OpenJK, focusing on:
- client and game module boundaries;
- renderer API and shader/material assumptions;
- platform startup and lifecycle;
- input command generation and controller support;
- audio backend and asset loading;
- build dependencies and required runtime data.

Then choose one of two controlled paths:

1. **Preferred if compatibility is good:** create a separate experimental branch based on OpenJK and port only intended single-player/gameplay customisations, keeping this current fork as a reference.
2. **If the legacy fork contains essential unique work:** selectively backport build-system and platform improvements after a file-by-file comparison.

No source merge or upstream replacement has been performed.

## Mobile feasibility

The legacy renderer is built around desktop OpenGL and platform-specific graphics entry points. The existing Mac path uses AGL, and the Windows path uses WGL. A supported iPhone renderer and app shell therefore remain substantial engineering work.

SDL documents an iOS platform layer, including iOS app integration and controller-related facilities, but SDL support alone does not make this engine portable: the renderer and platform dependencies must also be adapted. See the SDL iOS documentation:
https://wiki.libsdl.org/SDL2/README-ios

Native iOS builds must use Apple's Xcode toolchain on macOS. A Linux CI build cannot sign or package the app for iPhone.

## Product and licensing distinction

The requested sequel concept includes an original campaign and major new features. GPL source code is only an engine/code starting point; it does not grant rights to Star Wars branding, characters, story, music, voice performances, or proprietary game assets. Any public or commercial release needs a separate rights plan. Original placeholder content can be used for technical prototyping.
