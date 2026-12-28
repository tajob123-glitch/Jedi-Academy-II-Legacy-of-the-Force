#!/usr/bin/env python3
"""Validate sequel mission manifests and their native Jedi Academy map wiring."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_MANIFESTS = sorted((ROOT / "sequel" / "missions").glob("*.json"))
REQUIRED_ENEMY_STATES = {"idle", "alert", "approach", "attack", "recover", "stagger", "defeated"}

def parse_entities(text: str):
    blocks = []
    depth = 0
    start = None
    for index, char in enumerate(text):
        if char == "{":
            if depth == 0:
                start = index + 1
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0 and start is not None:
                blocks.append(text[start:index])
                start = None
    return [dict(re.findall(r'"([^"]+)"\s+"([^"]*)"', block))
            for block in blocks]

def validate(path: Path) -> list[str]:
    errors = []
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        return [f"{path}: {exc}"]
    for field in ("id", "title", "location", "player", "objectives", "encounters", "exit"):
        if field not in data:
            errors.append(f"{path}: missing required field '{field}'")
    if errors:
        return errors
    if data.get("schema_version") != 1:
        errors.append(f"{path}: schema_version must be 1")
    objectives = data["objectives"]
    encounters = data["encounters"]
    if not objectives:
        errors.append(f"{path}: at least one objective is required")
    objective_ids = [item.get("id") for item in objectives]
    if len(objective_ids) != len(set(objective_ids)):
        errors.append(f"{path}: objective ids must be unique")
    # Keep the authored objective order aligned with the native encounter order.
    required_sequence = ["clear_checkpoint", "clear_reinforcements",
                         "reach_control", "stop_transmission", "defeat_commander", "escape"]
    positions = [objective_ids.index(item) for item in required_sequence if item in objective_ids]
    if len(positions) != len(required_sequence) or positions != sorted(positions):
        errors.append(f"{path}: objectives must progress through checkpoint, reinforcements, control, shutdown, commander and escape")
    wave2_objective = next((item for item in objectives
                            if item.get("id") == "clear_reinforcements"), None)
    if not wave2_objective or wave2_objective.get("target_group") != "relay_security_wave_2":
        errors.append(f"{path}: clear_reinforcements must track the Reborn encounter")
    encounter_ids = [item.get("id") for item in encounters]
    # Objective event hooks are authored data, not engine runtime yet; keep
    # their references and encounter progression internally consistent.
    event_objectives = {
        event.get("trigger"): event.get("objective")
        for event in data.get("mission_events", [])
        if event.get("type") == "objective_update"
    }
    for trigger, objective_id in (
        ("relay_wave1_cleared", "clear_checkpoint"),
        ("relay_wave2_cleared", "clear_reinforcements"),
        ("relay_control_room_entered", "reach_control"),
        ("relay_control_terminal_activated", "stop_transmission"),
        ("relay_commander_cleared", "escape"),
    ):
        if event_objectives.get(trigger) != objective_id:
            errors.append(
                f"{path}: mission event {trigger} must update objective {objective_id}"
            )
    for event in data.get("mission_events", []):
        objective_id = event.get("objective")
        if event.get("type") == "objective_update" and objective_id not in objective_ids:
            errors.append(
                f"{path}: event {event.get('trigger')} references unknown objective {objective_id}"
            )
    if len(encounter_ids) != len(set(encounter_ids)):
        errors.append(f"{path}: encounter ids must be unique")
    objective_groups = {item.get("target_group") for item in objectives if item.get("target_group")}
    if not objective_groups.issubset(set(encounter_ids)):
        errors.append(f"{path}: objectives reference unknown encounter groups {sorted(objective_groups - set(encounter_ids))}")
    for encounter in encounters:
        states = set(encounter.get("states", []))
        missing = REQUIRED_ENEMY_STATES - states
        if missing:
            errors.append(f"{path}: encounter {encounter.get('id')} missing states {sorted(missing)}")
        for transition in encounter.get("transitions", []):
            if len(transition) != 2 or not set(transition).issubset(states):
                errors.append(f"{path}: invalid state transition {transition}")
        if encounter.get("count", 0) < 1:
            errors.append(f"{path}: encounter {encounter.get('id')} must spawn at least one enemy")
    supported_objective_types = {"reach_marker", "defeat_all_enemies", "interact"}
    for objective in objectives:
        objective_id = objective.get("id", "<unnamed>")
        objective_type = objective.get("type")
        if objective_type not in supported_objective_types:
            errors.append(f"{path}: objective {objective_id} has unsupported type {objective_type}")
        if objective_type in {"interact", "reach_marker"} and not objective.get("target"):
            errors.append(f"{path}: {objective_type} objective {objective_id} has no target")
        if objective_type == "defeat_all_enemies" and not objective.get("target_group"):
            errors.append(f"{path}: defeat_all_enemies objective {objective_id} has no target_group")
        if not objective.get("completion_text"):
            errors.append(f"{path}: objective {objective_id} has no completion_text")
    exit_config = data["exit"]
    if exit_config.get("requires_objectives_complete") and not exit_config.get("completion_state"):
        errors.append(f"{path}: gated exit requires a completion_state")
    map_ref = data.get("location", {}).get("map")
    if map_ref:
        map_path = ROOT / (map_ref + ".map")
        try:
            entities = parse_entities(map_path.read_text(encoding="utf-8"))
        except OSError as exc:
            return errors + [f"{path}: cannot read linked map {map_path}: {exc}"]
        named = {}
        for entity in entities:
            if entity.get("targetname"):
                named.setdefault(entity["targetname"], []).append(entity)
        starts = [e for e in entities if e.get("classname") == "info_player_start"]
        if len(starts) != 1:
            errors.append(f"{map_path}: expected exactly one info_player_start, found {len(starts)}")
        for encounter in encounters:
            marker = encounter.get("spawn_marker")
            matches = named.get(marker, [])
            if not any(e.get("classname") == "NPC_spawner" for e in matches):
                errors.append(f"{map_path}: encounter {encounter.get('id')} has no NPC_spawner named {marker}")
        for objective in objectives:
            target = objective.get("target") or objective.get("target_group")
            if target and objective.get("type") in {"interact", "reach_marker"} and target not in named:
                errors.append(f"{map_path}: objective {objective.get('id')} references missing map target {target}")
        trigger_targets = {e.get("target") for e in entities if e.get("classname") in {"trigger_once", "func_button"}}
        relay_targets = {e.get("target") for e in entities if e.get("classname") == "target_relay"}
        for encounter in encounters:
            marker = encounter.get("spawn_marker")
            if marker not in relay_targets and marker not in trigger_targets:
                errors.append(f"{map_path}: encounter {encounter.get('id')} is not connected to a trigger/relay chain")

        # Mission event hooks must resolve to native map entities. Keep the
        # commander defeat -> counter -> escape update path tied to the NPC death.
        for event in data.get("mission_events", []):
            runtime_target = event.get("runtime_target")
            if runtime_target:
                counters = [e for e in named.get(runtime_target, [])
                            if e.get("classname") == "target_counter"]
                if not counters:
                    errors.append(f"{map_path}: event {event.get('trigger')} references missing target_counter {runtime_target}")
                elif event.get("trigger") == "relay_commander_cleared":
                    commander = [e for e in named.get("relay_commander", [])
                                 if e.get("classname") == "NPC_spawner"]
                    if not any(e.get("NPC_target") == runtime_target for e in commander):
                        errors.append(f"{map_path}: commander spawner is not wired to {runtime_target}")
        exit_markers = named.get(exit_config.get("marker"), [])
        if not any(e.get("classname") == "target_position" for e in exit_markers):
            errors.append(f"{map_path}: mission exit marker {exit_config.get('marker')} is missing")

        # Verify the first encounter is actually reachable from the entry trigger,
        # and that its death counter advances to the Reborn reinforcement wave.
        entry_triggers = [e for e in entities if e.get("classname") == "trigger_once"
                          and e.get("target") == "relay_intro_print"]
        entry_relays = [e for e in named.get("relay_intro_print", [])
                        if e.get("classname") == "target_relay"]
        if not entry_triggers or not any(e.get("target") == "relay_security_wave_1"
                                         for e in entry_relays):
            errors.append(f"{map_path}: entry trigger must start the first security encounter")
        wave1_spawners = [e for e in named.get("relay_security_wave_1", [])
                          if e.get("classname") == "NPC_spawner"]
        wave1_counters = [e for e in named.get("relay_wave1_counter", [])
                          if e.get("classname") == "target_counter"]
        if not any(e.get("NPC_target") == "relay_wave1_counter" for e in wave1_spawners):
            errors.append(f"{map_path}: first security wave is not wired to relay_wave1_counter")
        if not any(int(e.get("count", "0")) == 2 and e.get("target") == "relay_wave1_cleared"
                   for e in wave1_counters):
            errors.append(f"{map_path}: relay_wave1_counter must count both guards and fire relay_wave1_cleared")
        wave1_clear_relays = [e for e in named.get("relay_wave1_cleared", [])
                              if e.get("classname") == "target_relay"]
        if not any(e.get("target") == "relay_security_wave_2" for e in wave1_clear_relays):
            errors.append(f"{map_path}: clearing the first wave must start the Reborn reinforcement wave")

        # The relay terminal is the only intended path that starts the commander
        # release sequence; the second wave clear only reports the room is secure.
        terminal_buttons = [e for e in named.get("relay_control_terminal", [])
                            if e.get("classname") == "func_button"]
        if not any(e.get("target") == "relay_shutdown_print" for e in terminal_buttons):
            errors.append(f"{map_path}: relay control terminal must start the shutdown sequence")

        wave2_spawners = [e for e in named.get("relay_security_wave_2", [])
                           if e.get("classname") == "NPC_spawner"]
        wave2_counters = [e for e in named.get("relay_wave2_counter", [])
                          if e.get("classname") == "target_counter"]
        if not any(e.get("NPC_target") == "relay_wave2_counter" for e in wave2_spawners):
            errors.append(f"{map_path}: Reborn reinforcement spawner is not wired to relay_wave2_counter")
        if not any(int(e.get("count", "0")) == 2 and e.get("target") == "relay_wave2_cleared"
                   for e in wave2_counters):
            errors.append(f"{map_path}: relay_wave2_counter must count both Reborn reinforcements and fire relay_wave2_cleared")
        # The control-room objective is deliberately gated until the
        # Reborn reinforcement counter completes. The trigger occupies the
        # control-room volume but is activated only by the wave-two clear chain.
        control_triggers = [e for e in named.get("relay_reach_control_trigger", [])
                            if e.get("classname") == "trigger_once"]
        if not any(int(e.get("spawnflags", "0"), 0) & 128 for e in control_triggers):
            errors.append(f"{map_path}: reach_control trigger must begin inactive")
        control_enable = [e for e in named.get("relay_control_room_enable", [])
                          if e.get("classname") == "target_activate"]
        if not any(e.get("target") == "relay_reach_control_trigger" for e in control_enable):
            errors.append(f"{map_path}: control-room activation must enable the reach_control trigger")
        wave2_relays = [e for e in named.get("relay_wave2_cleared", [])
                        if e.get("classname") == "target_relay"]
        if not any(e.get("target") == "relay_control_room_enable" for e in wave2_relays):
            errors.append(f"{map_path}: wave-two clear must enable the control-room objective trigger")
        reach_relays = [e for e in named.get("relay_reach_control", [])
                        if e.get("classname") == "target_relay"]
        if not any(e.get("target") == "relay_control_room_print" for e in reach_relays):
            errors.append(f"{map_path}: reach_control trigger must display its objective update")
        reach_prints = [e for e in named.get("relay_control_room_print", [])
                        if e.get("classname") == "target_print" and e.get("message", "").strip()]
        if not reach_prints:
            errors.append(f"{map_path}: reach_control objective update target_print is missing")

        # The commander must not spawn when wave two is defeated. The terminal
        # shutdown is the deliberate story beat that releases the commander.
        premature_release = [e for e in named.get("relay_wave2_cleared", [])
                             if e.get("classname") == "target_delay"
                             and e.get("target") == "relay_commander_release"]
        if premature_release:
            errors.append(f"{map_path}: wave two must not release the commander before terminal shutdown")
        commander_release = [e for e in named.get("relay_shutdown_print", [])
                             if e.get("classname") == "target_delay"]
        if not any(e.get("target") == "relay_commander_release" and float(e.get("wait", "0")) >= 3
                   for e in commander_release):
            errors.append(f"{map_path}: terminal shutdown must delay the commander entrance by at least three seconds")
        commander_release_relay = [e for e in named.get("relay_commander_release", [])
                                   if e.get("classname") == "target_relay"]
        if not any(e.get("target") == "relay_commander" for e in commander_release_relay):
            errors.append(f"{map_path}: delayed commander release must target the Reborn commander spawner")
        # Dialogue entries declared as runtime chains must resolve to
        # native target_delay and target_print entities in the linked map.
        for line in data.get("runtime_dialogue", []):
            delay_name = line.get("delay_targetname")
            print_name = line.get("print_targetname")
            delays = [e for e in named.get(delay_name, [])
                      if e.get("classname") == "target_delay"]
            prints = [e for e in named.get(print_name, [])
                      if e.get("classname") == "target_print"]
            if not delays:
                errors.append(f"{map_path}: dialogue {line.get('id')} has no native target_delay {delay_name}")
            elif not any(e.get("target") == print_name for e in delays):
                errors.append(f"{map_path}: dialogue delay {delay_name} does not target {print_name}")
            if not prints:
                errors.append(f"{map_path}: dialogue {line.get('id')} has no native target_print {print_name}")
            elif not any(e.get("message", "").strip() for e in prints):
                errors.append(f"{map_path}: dialogue target_print {print_name} has an empty message")

        # A gated exit must begin inactive and only be enabled by the
        # commander-defeat target chain. This uses native target_activate.
        runtime_gate = exit_config.get("runtime_gate")
        if exit_config.get("requires_objectives_complete") and runtime_gate:
            trigger_name = runtime_gate.get("trigger_targetname")
            activation_name = runtime_gate.get("activation_targetname")
            exit_triggers = [e for e in named.get(trigger_name, [])
                             if e.get("classname") == "trigger_once"]
            if not any(int(e.get("spawnflags", "0"), 0) & 128 for e in exit_triggers):
                errors.append(f"{map_path}: gated exit trigger {trigger_name} must start inactive (spawnflag 128)")
            activators = [e for e in named.get(activation_name, [])
                          if e.get("classname") == "target_activate"]
            if not any(e.get("target") == trigger_name for e in activators):
                errors.append(f"{map_path}: target_activate {activation_name} must enable exit trigger {trigger_name}")
            commander_counters = [e for e in named.get("relay_commander_counter", [])
                                  if e.get("classname") == "target_counter"]
            commander_relays = []
            for counter in commander_counters:
                commander_relays.extend(e for e in named.get(counter.get("target"), [])
                                        if e.get("classname") == "target_relay")
            if not any(e.get("target") == activation_name for e in commander_relays):
                errors.append(f"{map_path}: commander defeat counter must lead to exit activation {activation_name}")
        elif exit_config.get("requires_objectives_complete"):
            errors.append(f"{path}: gated exit is missing runtime_gate wiring")

        # Native NPC_spawner death targets must feed a target_counter whose
        # completion target activates the next encounter relay.
        for encounter in encounters:
            marker = encounter.get("spawn_marker")
            spawners = [e for e in named.get(marker, []) if e.get("classname") == "NPC_spawner"]
            for spawner in spawners:
                death_target = spawner.get("NPC_target")
                if not death_target:
                    continue
                counters = [e for e in named.get(death_target, []) if e.get("classname") == "target_counter"]
                if not counters:
                    errors.append(f"{map_path}: NPC_spawner {marker} has NPC_target {death_target} but no matching target_counter")
                    continue
                for counter in counters:
                    if int(counter.get("count", "0")) != int(spawner.get("count", "0")):
                        errors.append(f"{map_path}: target_counter {death_target} count does not match NPC_spawner {marker} count")
                    completion_target = counter.get("target")
                    next_relays = [e for e in named.get(completion_target, []) if e.get("classname") == "target_relay"]
                    if not completion_target or not next_relays:
                        errors.append(f"{map_path}: target_counter {death_target} does not activate a target_relay chain")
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
    print(f"Validated {len(manifests)} mission manifest(s), linked map targets, player starts and encounter spawners.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
