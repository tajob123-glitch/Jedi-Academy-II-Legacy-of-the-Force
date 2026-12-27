# Engine baseline decision — investigation notes

Date: 2026-12-27

## Current fork state

The `Development` branch is seven commits ahead of `master` and zero commits behind it. Those seven commits are project documentation and repository validation additions; no original engine source files have been changed. The `master` reference branch remains untouched.

The repository includes substantial configuration and gameplay definition text under `base/` (NPC, saber, vehicle, UI and other definitions), but the source tree inspection did not identify the retail binary asset archives needed to run the original game. A source checkout is not a complete installable game.

## Candidate technical baseline: OpenJK

OpenJK is a maintained community codebase for Jedi Academy/Jedi Outcast, with GPLv2 licensing and a CMake-based build. Its project README describes support for Linux and macOS, including ARM/Apple Silicon, and points developers to a maintained compilation guide. Its CMake configuration includes architecture detection for ARM64 and configurable engine/game/renderer targets.

Official references:
- https://github.com/JACoders/OpenJK
- https://github.com/JACoders/OpenJK/wiki/Compilation-guide
- https://github.com/JACoders/OpenJK/blob/master/CMakeLists.txt

OpenJK is **not** an iOS-ready game project. The reviewed README/CMake evidence does not establish an iOS target, UIKit lifecycle, GameController/touch layer, Metal renderer, iPhone signing, or an iPhone-ready asset package. Its value is as a more modern and buildable engine baseline to evaluate, not as a finished mobile port.

## Recommendation

Do not transplant large amounts of OpenJK code into this fork blindly. First run a reproducible Linux build of OpenJK in CI and compare its engine/game/renderer boundaries against this fork. Then choose one of two controlled paths:

1. **Preferred if compatibility is good:** create a separate experimental branch based on OpenJK and port only the intended single-player/gameplay customisations, keeping this current fork as a reference.
2. **If the existing fork contains essential unique work:** selectively backport build-system and platform improvements after a file-by-file comparison.

No source merge or upstream replacement has been performed by this memo.

## Required next proof

- Record a successful Linux build of the candidate baseline.
- Confirm the exact single-player target and runtime requirements.
- Confirm asset/data requirements without copying proprietary assets into the repository.
- Prototype a narrow input/rendering seam suitable for touch/controller and a future Metal backend.
- Only then create the first gameplay prototype.

## Important product distinction

The requested sequel concept includes an original campaign and major new features. The GPL source code is only an engine/code starting point; it does not grant rights to Star Wars branding, characters, story, music, voice performances, or proprietary game assets. Any public or commercial release needs a separate rights plan. A private prototype can still use original placeholder content while the technical foundation is developed.
