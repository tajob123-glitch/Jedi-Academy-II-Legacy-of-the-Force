# Jedi Academy II: Legacy of the Force

## Current project status

Active development is on the `openjk-mobile` branch of the user's fork. The `master` and `Development` branches are preserved and are not the active iOS work area.

**Current stage: mobile engine baseline and original-content scaffolding.**

The project uses the existing OpenJK iOS port from Nodman/OpenJK-iOS, pinned at `16ccbb46f10faa5c5e4b4aac273d199d81853d19`. The first original mission, "The Abandoned Relay", has an original-format Jedi Academy map, a structured mission manifest, three target-triggered encounter spawners, objective triggers, message targets, navigation markers, a relay shutdown button and target relays that sequence enemy groups. The extraction trigger now starts inactive and is enabled through the native target_activate chain only after the Reborn commander death counter fires. The mission manifest is still project data and is not yet loaded as a complete campaign sequence by the engine. The map now includes native timed center-print dialogue chains for seven mission beats; the newest dialogue-expanded BSP compile is running, and the map has not yet been tested in-game. The pinned OpenJK iOS configuration has now compiled successfully in CI and produced an unsigned package. The native Apple Silicon macOS build workflow has been added and its first run is queued; no Mac package is available yet.

## Verified work

- [x] Preserved the original project branches; active changes are isolated to `openjk-mobile`.
- [x] Adopted an existing iOS OpenJK port as the mobile engine candidate.
- [x] Pinned the iOS engine submodule to a fixed upstream commit.
- [x] Identified Q3Map2 as the appropriate Jedi Academy map compiler and documented the JA compile profile.
- [x] Added the iOS build workflow for the pinned OpenJK engine; the pinned iOS engine configuration compiled successfully in CI and an unsigned package was uploaded. Signing, installation and runtime play have not been verified.
- [x] Added a native Apple Silicon macOS build workflow that compiles the same pinned OpenJK single-player engine and packages the app bundle. The first macOS build is queued with no runner assigned; no Mac package is confirmed yet.
- [x] Added Linux source validation and mission-manifest checks.
- [x] Added the first original mission manifest and host-side validation.
- [x] Expanded the mission into three connected industrial sectors using original Jedi Academy .map geometry and entity conventions.
- [x] Added three target-triggered NPC encounter spawners, objective triggers, target messages, map markers, three staged encounter relays and an interactive relay shutdown button.
- [x] Sequenced the relay mission's second Reborn wave before the dual-saber commander; the second wave's death counter now releases the commander, and validation guards against premature spawning.
- [x] Q3Map2 successfully compiled the mission BSP in CI, including the commander-gated extraction version.
- [x] Added structural checks for mission objectives, encounter spawners, map interactions, commander-gated extraction and declared native dialogue chains.
- [x] A Linux OpenJK reference build has passed previously, but it compiles a separate OpenJK checkout, not this exact project tree.

## Not yet achieved

- [x] A successful CI compile of the pinned iOS engine configuration (unsigned package only).
- [ ] An installable or signed iPhone build; the uploaded iOS package is unsigned and has not been installed or runtime-tested.
- [x] Reproducible Q3Map2 toolchain and successful BSP compile in CI.
- [ ] Connecting the mission manifest to the original game objective/save systems and loading it in-game.
- [ ] Testing all NPC archetypes and target chains in the running game.
- [ ] Testing the compiled mission with legitimate Jedi Academy asset data in the actual engine.
- [ ] A playable original mission, runtime objective progression, and complete new campaign content.
- [ ] New planets, vehicles, mounts, spacecraft, or voiced dialogue.

## First playable milestone

The first playable milestone is a real iPhone or Mac build that launches a compact original test level, supports third-person movement and camera control, lightsaber combat, one Force ability, one enemy, touch/controller input where supported, mission completion, and restart/save behaviour.

## Development rules

1. Keep all current work on `openjk-mobile`; do not overwrite `master` or `Development`.
2. Make small commits and preserve upstream engine code until the pinned baseline is verified.
3. Do not bundle proprietary game data, Star Wars assets, or third-party content without appropriate rights. User-supplied game data must be legally obtained.
4. Distinguish source validation, reference builds, iOS compilation, and real-device testing. None substitutes for another.
5. Do not claim a feature works until it has been built and tested.


### Abandoned Relay encounter follow-through

- Added a native death counter for both Reborn reinforcements.
- The reinforcement-clear event now displays a checkpoint message and Cade's timed follow-up line.
- The terminal remains the commander-release interaction; defeating the reinforcement wave alone does not bypass the console.
- Latest Q3Map2 and source-validation runs for the reinforcement update are pending. Earlier map compile and source validation revisions passed, but the latest revision is not yet verified in-game.
