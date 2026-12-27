# iOS port adoption decision

Date: 2026-12-27

## Important discovery

A public OpenJK-derived iOS port already exists:

- Repository: https://github.com/Nodman/OpenJK-iOS
- Branch: `ios`
- Pinned revision: `16ccbb46f10faa5c5e4b4aac273d199d81853d19`
- Player guide: https://github.com/Nodman/OpenJK-iOS/blob/ios/docs/ios.md
- Developer guide: https://github.com/Nodman/OpenJK-iOS/blob/ios/docs/ios-dev.md

This project reports OpenJK single-player and multiplayer apps running on iOS/iPadOS 17+ and A12-or-newer devices. Its iOS guide documents touch controls, controller support, configurable touch layout, and use of user-supplied game data. The upstream project provides an iOS-specific CMake configuration, iOS platform source, ANGLE integration, Xcode build presets, and an unsigned IPA build script.

## Baseline choice

Use this existing iOS-enabled fork as the technical baseline rather than inventing a new iOS port from desktop OpenJK. It is pinned as the `engine/openjk` Git submodule on this branch only.

The earlier plain OpenJK baseline was useful for confirming the maintained engine's Linux build. The iOS fork has the actual iOS platform work required for our target.

## Build validation

The `OpenJK iOS build` workflow runs on a macOS GitHub Actions runner with Xcode 26, verifies the exact pinned submodule revision, invokes the upstream iOS build script, checks embedded renderer modules, and uploads unsigned IPA artifacts.

An unsigned IPA is not installable until signed by a trusted sideloading or distribution process. This workflow does not include proprietary game data, signing credentials, or a promise that the artifact will launch on every device.

## Product scope

This baseline can provide a working iPhone port of the existing Jedi Academy engine/game. It does not itself create our new sequel campaign, open-world planets, new story, voice acting, vehicles, or upgraded game systems. Those are separate development layers to build after confirming the iOS engine baseline.

## Device and install notes

The upstream player guide specifies iOS 17+ and A12+ devices, with iPhone XR/XS or newer as its stated compatibility range. It documents sideloading and explains that the user must supply their own legitimate game data. Free Apple ID signing has expiry and app-count limits. Follow the upstream instructions rather than bundling retail assets into this repository.

## Licensing and attribution

Keep the GPLv2 notices and upstream attribution intact. Do not copy proprietary Star Wars/Jedi Academy game assets, music, story content, or branding into this repository without the necessary rights.
