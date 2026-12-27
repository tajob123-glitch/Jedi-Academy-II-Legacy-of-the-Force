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
    if not isinstance(data, dict):
        return [f"{path}: mission root must be a JSON object"]

    errors = []
    marker_ids = set()
    marker_roles = {}
    for field in ("id", "title", "location", "player", "objectives", "encounters", "exit"):
        if field not in data:
            errors.append(f"{path}: missing required field '{field}'")
    if errors:
        return errors
    if not isinstance(data["location"], dict) or not data["location"].get("id"):
        errors.append(f"{path}: location must be an object with an id")
        markers = []
    else:
        markers = data["location"].get("markers", [])
        if not isinstance(markers, list):
            errors.append(f"{path}: location markers must be a list")
            markers = []
        if any(not isinstance(marker, dict) or not isinstance(marker.get("id"), str) or not marker.get("id") or not isinstance(marker.get("role"), str) for marker in markers):
            errors.append(f"{path}: every location marker needs a string id and role")
            markers = [marker for marker in markers if isinstance(marker, dict) and isinstance(marker.get("id"), str) and marker.get("id") and isinstance(marker.get("role"), str)]
        marker_id_list = [marker["id"] for marker in markers]
        if len(marker_id_list) != len(set(marker_id_list)):
            errors.append(f"{path}: location marker ids must be unique")
        marker_roles = {marker["id"]: marker["role"] for marker in markers}
        marker_ids = set(marker_id_list)
    if not isinstance(data["player"], dict):
        errors.append(f"{path}: player must be an object")
        player = {}
    else:
        player = data["player"]
    if data.get("schema_version") != 1:
        errors.append(f"{path}: schema_version must be 1")

    objectives = data["objectives"]
    if not isinstance(objectives, list) or not objectives:
        errors.append(f"{path}: at least one objective is required")
        objectives = []
    if any(not isinstance(item, dict) for item in objectives):
        errors.append(f"{path}: objectives must contain objects")
        objectives = [item for item in objectives if isinstance(item, dict)]
    objective_ids = [item.get("id") for item in objectives]
    if len(objective_ids) != len(set(objective_ids)):
        errors.append(f"{path}: objective ids must be unique")
    for item in objectives:
        if not item.get("id") or not item.get("type") or not (item.get("target") or item.get("target_group")):
            errors.append(f"{path}: every objective needs an id, type, and target or target_group")
        if item.get("target") is not None:
            target = item["target"]
            if not isinstance(target, str) or target not in marker_ids:
                errors.append(f"{path}: objective {item.get('id')} references unknown marker {target}")
            elif marker_roles.get(target) not in {"objective", "mission_exit"}:
                errors.append(f"{path}: objective {item.get('id')} references marker {target} with incompatible role")

    actions = player.get("required_actions", [])
    if not isinstance(player.get("spawn"), str) or player.get("spawn") not in marker_ids or marker_roles.get(player.get("spawn")) != "player_spawn":
        errors.append(f"{path}: player spawn must reference a player_spawn marker")
    if not isinstance(actions, list) or not actions or any(not isinstance(action, str) for action in actions):
        errors.append(f"{path}: player needs a list of required action names")

    encounters = data["encounters"]
    if not isinstance(encounters, list):
        errors.append(f"{path}: encounters must be a list")
        encounters = []
    if any(not isinstance(item, dict) for item in encounters):
        errors.append(f"{path}: encounters must contain objects")
        encounters = [item for item in encounters if isinstance(item, dict)]
    encounter_ids = [item.get("id") for item in encounters]
    if len(encounter_ids) != len(set(encounter_ids)):
        errors.append(f"{path}: encounter ids must be unique")
    for encounter in encounters:
        states = encounter.get("states", [])
        if not isinstance(states, list):
            errors.append(f"{path}: encounter {encounter.get('id')} states must be a list")
            states = []
        if any(not isinstance(state, str) for state in states):
            errors.append(f"{path}: encounter {encounter.get('id')} states must contain strings")
            states = [state for state in states if isinstance(state, str)]
        state_set = set(states)
        missing = REQUIRED_ENEMY_STATES - state_set
        if missing:
            errors.append(f"{path}: encounter {encounter.get('id')} missing states {sorted(missing)}")
        transitions = encounter.get("transitions", [])
        if not isinstance(transitions, list):
            errors.append(f"{path}: encounter {encounter.get('id')} transitions must be a list")
            transitions = []
        for transition in transitions:
            if not isinstance(transition, list) or len(transition) != 2 or any(not isinstance(state, str) for state in transition) or not set(transition).issubset(state_set):
                errors.append(f"{path}: invalid state transition {transition}")
        if not encounter.get("id") or not encounter.get("spawn_marker") or not encounter.get("enemy_archetype"):
            errors.append(f"{path}: each encounter needs id, spawn_marker, and enemy_archetype")
        elif encounter["spawn_marker"] not in marker_ids or marker_roles.get(encounter["spawn_marker"]) != "enemy_spawn":
            errors.append(f"{path}: encounter {encounter['id']} must reference an enemy_spawn marker")

    abilities = data.get("force_abilities", [])
    if not isinstance(abilities, list):
        errors.append(f"{path}: force_abilities must be a list")
        abilities = []
    ability_ids = {item.get("id") for item in abilities if isinstance(item, dict) and isinstance(item.get("id"), str)}
    if "force_push" in actions and "force_push" not in ability_ids:
        errors.append(f"{path}: required Force Push action has no ability definition")

    exit_config = data["exit"]
    if not isinstance(exit_config, dict):
        errors.append(f"{path}: exit must be an object")
    else:
        exit_marker = exit_config.get("marker")
        if not isinstance(exit_marker, str) or exit_marker not in marker_ids or marker_roles.get(exit_marker) != "mission_exit":
            errors.append(f"{path}: exit must reference a mission_exit marker")
        if exit_config.get("requires_objectives_complete") and not exit_config.get("completion_state"):
            errors.append(f"{path}: gated exit requires a completion_state")
    if data.get("save_checkpoint") and data["save_checkpoint"] != (exit_config.get("completion_state") if isinstance(exit_config, dict) else None):
        errors.append(f"{path}: save_checkpoint must match the exit completion_state")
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
