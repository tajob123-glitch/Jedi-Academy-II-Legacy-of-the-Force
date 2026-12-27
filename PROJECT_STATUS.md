# Jedi Academy II: Legacy of the Force

## Current project status

Active development is on the `openjk-mobile` branch of the user's fork. The `master` and `Development` branches are preserved and are not the active iOS work area.

**Current stage: mobile engine baseline and original-content scaffolding.**

The project uses the existing OpenJK iOS port from Nodman/OpenJK-iOS, pinned at `16ccbb46f10faa5c5e4b4aac273d199d81853d19`. The first original mission, "The Abandoned Relay", exists as a structured JSON manifest with a host-side validator. It is not yet loaded by the game engine and is not playable.

## Verified work

- [x] Preserved the original project branches; active changes are isolated to `openjk-mobile`.
- [x] Adopted an existing iOS OpenJK port as the mobile engine candidate.
- [x] Pinned the iOS engine submodule to a fixed upstream commit.
- [x] Identified Q3Map2 as the appropriate Jedi Academy map compiler and documented the JA compile profile.
- [x] Added macOS/Xcode iOS build workflow. **The latest retry was cancelled before any build steps ran; no iOS compilation result or IPA is available yet.**
- [x] Added Linux source validation and mission-manifest checks.
- [x] Added the first original mission manifest and regression tests.
- [x] A Linux OpenJK reference build has passed previously, but it compiles a separate OpenJK checkout, not this exact project tree.

## Not yet achieved

- [ ] A successful compile of the pinned iOS engine.
- [ ] An installable or signed iPhone build.
- [ ] A reproducible Q3Map2 tool installation and successful BSP compile.
- [ ] Loading the mission manifest inside the game.
- [ ] A playable original mission, new combat logic, or original campaign content.
- [ ] New planets, vehicles, mounts, spacecraft, or voiced dialogue.

## First playable milestone

The first playable milestone is a real iPhone build that launches a compact original test level, supports third-person movement and camera control, lightsaber combat, one Force ability, one enemy, touch and controller input, mission completion, and restart/save behaviour.

## Development rules

1. Keep all current work on `openjk-mobile`; do not overwrite `master` or `Development`.
2. Make small commits and preserve upstream engine code until the pinned baseline is verified.
3. Do not bundle proprietary game data, Star Wars assets, or third-party content without appropriate rights. User-supplied game data must be legally obtained.
4. Distinguish source validation, reference builds, iOS compilation, and real-device testing. None substitutes for another.
5. Do not claim a feature works until it has been built and tested.
