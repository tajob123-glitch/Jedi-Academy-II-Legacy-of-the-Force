#!/usr/bin/env python3
"""Small structural check for the original Jedi Academy .map greybox."""
from pathlib import Path
import re
import sys

path = Path(sys.argv[1] if len(sys.argv) > 1 else "sequel/maps/the_abandoned_relay.map")
source = path.read_text(encoding="utf-8")
if source.count("{") != source.count("}"):
    raise SystemExit("Unbalanced entity/brush braces")
entities = re.findall(r"\{([^{}]*)\}", source, re.S)
if not entities:
    raise SystemExit("No map entities found")
worlds = [e for e in entities if re.search(r'"classname"\s+"worldspawn"', e)]
starts = [e for e in entities if re.search(r'"classname"\s+"info_player_start"', e)]
guards = [e for e in entities if re.search(r'"classname"\s+"NPC_spawner"', e)]
if len(worlds) != 1 or not starts or not guards:
    raise SystemExit("Expected one worldspawn, player start, and NPC spawner")
brushes = re.findall(r'\{([^{}]*)\}', worlds[0], re.S)
if not brushes:
    raise SystemExit("Worldspawn has no brushes")
for index, brush in enumerate(brushes, 1):
    planes = re.findall(r'\(\s*-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s*\)\s*'
                        r'\(\s*-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s*\)\s*'
                        r'\(\s*-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s*\)',
                        brush)
    if len(planes) != 6:
        raise SystemExit(f"Brush {index} has {len(planes)} planes; expected 6")
print(f"Map structure OK: {len(brushes)} world brushes, {len(starts)} player start, {len(guards)} NPC spawner.")
