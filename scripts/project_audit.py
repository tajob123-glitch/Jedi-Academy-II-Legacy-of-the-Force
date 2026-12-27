#!/usr/bin/env python3
"""Lightweight repository sanity checks; this does not compile the game."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
required = [
    "LICENSE.txt",
    "README.md",
    "code/unix/Makefile",
    "code/renderer/tr_init.cpp",
    "PROJECT_STATUS.md",
    "docs/TECHNICAL_AUDIT.md",
    "docs/IOS_PORT_PLAN.md",
    "docs/ENGINE_BASELINE_DECISION.md",
    "docs/MOBILE_INPUT_RENDERER_DESIGN.md",
    "docs/LEGACY_ENGINE_PORT_MAP.md",
    ".github/workflows/openjk-reference-build.yml",
]
missing = [path for path in required if not (root / path).is_file()]
if missing:
    print("ERROR: required repository files are missing:")
    for path in missing:
        print(f"  - {path}")
    sys.exit(1)

print("PASS: expected source and project documentation files are present.")

ios_projects = list(root.rglob("*.xcodeproj/project.pbxproj"))
ios_projects += list(root.rglob("*.xcworkspace/contents.xcworkspacedata"))
if ios_projects:
    print("iOS project metadata found:")
    for path in ios_projects:
        print(f"  - {path.relative_to(root)}")
else:
    print("NOTICE: no Xcode project/workspace found; native iOS packaging is not set up yet.")

cmake_files = list(root.rglob("CMakeLists.txt"))
if cmake_files:
    print(f"CMake files found: {len(cmake_files)}")
else:
    print("NOTICE: no CMakeLists.txt found in the current repository snapshot.")

print("This audit is not a compiler test and does not certify a playable build.")
