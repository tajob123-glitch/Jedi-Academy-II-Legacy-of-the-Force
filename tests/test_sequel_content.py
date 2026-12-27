#!/usr/bin/env python3
"""Regression tests for project-owned mission manifest validation."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VALIDATOR = ROOT / "scripts" / "validate_sequel_content.py"
MANIFEST = ROOT / "sequel" / "missions" / "the_abandoned_relay.json"

class MissionManifestTests(unittest.TestCase):
    def setUp(self):
        self.payload = json.loads(MANIFEST.read_text(encoding="utf-8"))

    def run_validator(self, payload):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "mission.json"
            path.write_text(json.dumps(payload), encoding="utf-8")
            return subprocess.run([sys.executable, str(VALIDATOR), str(path)], capture_output=True, text=True)

    def test_first_mission_manifest_passes(self):
        result = subprocess.run([sys.executable, str(VALIDATOR), str(MANIFEST)], capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_missing_force_push_definition_fails(self):
        self.payload["force_abilities"] = []
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("no ability definition", result.stdout)

    def test_invalid_enemy_transition_fails(self):
        self.payload["encounters"][0]["transitions"].append(["idle", "teleport"])
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("invalid state transition", result.stdout)

    def test_unknown_objective_marker_fails(self):
        self.payload["objectives"][0]["target"] = "missing_marker"
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("unknown marker", result.stdout)

    def test_duplicate_location_markers_fail(self):
        self.payload["location"]["markers"].append(dict(self.payload["location"]["markers"][0]))
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("marker ids must be unique", result.stdout)

    def test_player_spawn_must_use_player_spawn_role(self):
        self.payload["player"]["spawn"] = "relay_exit"
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("player_spawn marker", result.stdout)

    def test_enemy_spawn_must_use_enemy_spawn_role(self):
        self.payload["encounters"][0]["spawn_marker"] = "relay_entry"
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("enemy_spawn marker", result.stdout)

    def test_non_string_marker_reference_fails_cleanly(self):
        self.payload["objectives"][0]["target"] = ["relay_control_room"]
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("unknown marker", result.stdout)

    def test_invalid_location_does_not_crash_validator(self):
        self.payload["location"] = None
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("location must be an object", result.stdout)

    def test_non_string_enemy_state_fails_cleanly(self):
        self.payload["encounters"][0]["states"].append({"bad": "state"})
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("states must contain strings", result.stdout)

    def test_non_object_root_fails_cleanly(self):
        result = self.run_validator(["not", "a", "mission"])
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("root must be a JSON object", result.stdout)

    def test_non_list_encounters_fails_cleanly(self):
        self.payload["encounters"] = {"enemy": "guard"}
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("encounters must be a list", result.stdout)

    def test_duplicate_objective_ids_fail(self):
        self.payload["objectives"].append(dict(self.payload["objectives"][0]))
        result = self.run_validator(self.payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("objective ids must be unique", result.stdout)

if __name__ == "__main__":
    unittest.main()
