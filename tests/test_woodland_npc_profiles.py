"""Keep the reusable NPC catalog in step with the reviewed local model inventory."""

import json
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[1]


class WoodlandNPCProfilesTests(unittest.TestCase):
    def test_every_reviewed_model_has_one_npc_profile(self):
        lock = json.loads((ROOT / "config/woodland_models.lock.json").read_text(encoding="utf-8"))
        script = (ROOT / "game/scripts/woodland_npc_profiles.gd").read_text(encoding="utf-8")
        block = script.split("const PROFILES := {", 1)[1].split("\n}", 1)[0]
        profiles = re.findall(r'^\s*"([a-z0-9-]+)":\s*\[', block, re.M)

        self.assertEqual(len(profiles), len(set(profiles)))
        self.assertEqual(set(profiles), set(lock))
