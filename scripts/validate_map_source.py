#!/usr/bin/env python3
"""Structural checks for the original Jedi Academy .map greybox."""
from pathlib import Path
import re
import sys

path = Path(sys.argv[1] if len(sys.argv) > 1 else "sequel/maps/the_abandoned_relay.map")
source = path.read_text(encoding="utf-8")

def top_level_blocks(text):
    blocks = []
    depth = 0
    start = None
    for index, char in enumerate(text):
        if char == "{":
            if depth == 0:
                start = index
            depth += 1
        elif char == "}":
            depth -= 1
            if depth < 0:
                raise SystemExit("Unexpected closing brace")
            if depth == 0 and start is not None:
                blocks.append(text[start:index + 1])
                start = None
    if depth != 0:
        raise SystemExit("Unbalanced braces")
    return blocks

entities = top_level_blocks(source)
if not entities:
    raise SystemExit("No map entities found")
worlds = [e for e in entities if re.search(r'"classname"\\s+"worldspawn"', e)]
starts = [e for e in entities if re.search(r'"classname"\\s+"info_player_start"', e)]
guards = [e for e in entities if re.search(r'"classname"\\s+"NPC_spawner"', e)]
if len(worlds) != 1 or not starts or not guards:
    raise SystemExit("Expected one worldspawn, player start, and NPC spawner")

world_blocks = top_level_blocks(worlds[0][1:-1])
brushes = world_blocks[1:]
if not brushes:
    raise SystemExit("Worldspawn has no brushes")
plane_pattern = re.compile(
    r'\\(\\s*-?\\d+(?:\\.\\d+)?\\s+-?\\d+(?:\\.\\d+)?\\s+-?\\d+(?:\\.\\d+)?\\s*\\)\\s*'
    r'\\(\\s*-?\\d+(?:\\.\\d+)?\\s+-?\\d+(?:\\.\\d+)?\\s+-?\\d+(?:\\.\\d+)?\\s*\\)\\s*'
    r'\\(\\s*-?\\d+(?:\\.\\d+)?\\s+-?\\d+(?:\\.\\d+)?\\s+-?\\d+(?:\\.\\d+)?\\s*\\)'
)
for index, brush in enumerate(brushes, 1):
    planes = plane_pattern.findall(brush)
    if len(planes) != 6:
        raise SystemExit(f"Brush {index} has {len(planes)} planes; expected 6")
print(f"Map structure OK: {len(brushes)} world brushes, {len(starts)} player start, {len(guards)} NPC spawner.")
