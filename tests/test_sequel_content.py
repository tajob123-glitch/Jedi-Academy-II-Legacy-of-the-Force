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
    def run_validator(self, payload):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "mission.json"
            path.write_text(json.dumps(payload), encoding="utf-8")
            return subprocess.run([sys.executable, str(VALIDATOR), str(path)], capture_output=True, text=True)

    def test_first_mission_manifest_passes(self):
        result = subprocess.run([sys.executable, str(VALIDATOR), str(MANIFEST)], capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_missing_force_push_definition_fails(self):
        payload = json.loads(MANIFEST.read_text(encoding="utf-8"))
        payload["force_abilities"] = []
        result = self.run_validator(payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("no ability definition", result.stdout)

    def test_invalid_enemy_transition_fails(self):
        payload = json.loads(MANIFEST.read_text(encoding="utf-8"))
        payload["encounters"][0]["transitions"].append(["idle", "teleport"])
        result = self.run_validator(payload)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("invalid state transition", result.stdout)

if __name__ == "__main__":
    unittest.main()
