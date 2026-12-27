#!/usr/bin/env python3
"""Validate project-owned sequel mission manifests without engine dependencies."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_MANIFESTS = sorted((ROOT / "sequel" / "missions").glob("*.json"))
REQUIRED_ENEMY_STATES = {"idle", "alert", "approach", "attack", "recover", "stagger", "defeated"}

def validate(path: Path) -> list[str]:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        return [f"{path}: {exc}"]
    errors = []
    for field in ("id", "title", "location", "player", "objectives", "encounters", "exit"):
        if field not in data:
            errors.append(f"{path}: missing required field '{field}'")
    if errors:
        return errors
    if data.get("schema_version") != 1:
        errors.append(f"{path}: schema_version must be 1")
    if not isinstance(data["objectives"], list) or not data["objectives"]:
        errors.append(f"{path}: at least one objective is required")
        objectives = []
    else:
        objectives = data["objectives"]
    objective_ids = [item.get("id") for item in objectives]
    if len(objective_ids) != len(set(objective_ids)):
        errors.append(f"{path}: objective ids must be unique")
    if any(not item.get("id") or not item.get("type") or not item.get("target") and not item.get("target_group") for item in objectives):
        errors.append(f"{path}: every objective needs an id, type, and target or target_group")
    player = data["player"]
    if not player.get("spawn") or not player.get("required_actions"):
        errors.append(f"{path}: player needs a spawn marker and required actions")
    encounter_ids = [item.get("id") for item in data["encounters"]]
    if len(encounter_ids) != len(set(encounter_ids)):
        errors.append(f"{path}: encounter ids must be unique")
    for encounter in data["encounters"]:
        states = set(encounter.get("states", []))
        missing = REQUIRED_ENEMY_STATES - states
        if missing:
            errors.append(f"{path}: encounter {encounter.get('id')} missing states {sorted(missing)}")
        for transition in encounter.get("transitions", []):
            if len(transition) != 2 or not set(transition).issubset(states):
                errors.append(f"{path}: invalid state transition {transition}")
        if not encounter.get("spawn_marker") or not encounter.get("enemy_archetype"):
            errors.append(f"{path}: encounter {encounter.get('id')} needs spawn_marker and enemy_archetype")
    force_ids = {item.get("id") for item in data.get("force_abilities", [])}
    if "force_push" in player.get("required_actions", []) and "force_push" not in force_ids:
        errors.append(f"{path}: required Force Push action has no ability definition")
    exit_config = data["exit"]
    if exit_config.get("requires_objectives_complete") and not exit_config.get("completion_state"):
        errors.append(f"{path}: gated exit requires a completion_state")
    return errors

def main() -> int:
    manifests = [Path(arg) for arg in sys.argv[1:]] if len(sys.argv) > 1 else DEFAULT_MANIFESTS
    if not manifests:
        print("No mission manifests found.")
        return 1
    failures = [error for path in manifests for error in validate(path)]
    if failures:
        print("\n".join(failures))
        return 1
    print(f"Validated {len(manifests)} mission manifest(s).")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
