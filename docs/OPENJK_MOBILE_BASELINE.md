# OpenJK mobile baseline branch

This branch is the isolated engine-baseline experiment for Jedi Academy II: Legacy of the Force.

## Branch safety

- `master` remains the original reference.
- `Development` remains the legacy-source development branch.
- `openjk-mobile` is a separate experiment based on the current Development snapshot, with OpenJK pinned as a Git submodule at `engine/openjk`.
- No legacy source files have been deleted or overwritten.

## Pinned engine

- Upstream: https://github.com/JACoders/OpenJK
- Pinned commit: `e0d2d8ed1901bd274dfff43bfd8ec293e069714b`
- Pin date: 2026-12-01
- Integration: Git submodule, so the upstream source stays separately traceable and can be updated deliberately.

## Why this structure

This lets us work against a reproducible OpenJK source revision without copying thousands of upstream files into the legacy tree or mixing the two codebases prematurely. It also keeps the legacy repository available for a later file-by-file comparison and selective migration.

## Validation

The `OpenJK mobile baseline validation` GitHub Actions workflow checks out this repository including the pinned submodule, verifies the exact submodule commit, configures the single-player targets, and compiles them on Linux x86-64.

A successful Linux compile is only a source/build milestone. It is not an iOS build, does not prove touch controls or Metal rendering, and does not provide a playable app.

## Next gates

1. Verify the pinned submodule checkout and Linux build.
2. Inspect the OpenJK SDL, input, renderer, game-module and platform seams at the pinned revision.
3. Identify what can be retained for a mobile app shell and what needs replacement.
4. Prototype iOS lifecycle and input with a real SDL iOS target.
5. Plan a Metal-capable renderer path; the desktop OpenGL renderer is not sufficient.
6. Produce and test a signed iPhone build using Apple's toolchain on a hosted Mac.

## Content and rights

Use original placeholder assets and story content during technical development. The GPLv2 engine licence does not grant rights to Star Wars branding, characters, proprietary game assets, music, or voice performances.
