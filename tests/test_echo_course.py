import copy
import json
import re
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from scripts import echo_course


class EchoCourseTests(unittest.TestCase):
    def setUp(self):
        self.course = echo_course.read_json(echo_course.DOC / "course.json")
        self.checks = echo_course.read_json(echo_course.DOC / "checks.json")

    def test_inventory_and_public_map(self):
        echo_course.validate(self.course, self.checks)
        table = (echo_course.DOC / "phonics-coverage.md").read_text(encoding="utf-8")
        for key in self.course["groups"]:
            rows = [line for line in table.splitlines() if f"| {key} · " in line]
            self.assertEqual(len(rows), 1, key)
            ids = [x["id"] for x in self.course["lessons"] if x["group"] == key]
            self.assertEqual(re.findall(r"F[0-9]{3}", rows[0]), ids)

    def test_each_target_has_both_forms(self):
        del self.checks["words"]["F089"]["B"]
        with self.assertRaisesRegex(ValueError, "F089"):
            echo_course.validate(self.course, self.checks)

    def test_focus_inventory_and_prior_decisions(self):
        focus = self.checks["focus"]
        parents = {k.split(".")[0] for k in focus["routes"]}
        self.assertEqual((len(parents), len(focus["routes"]), len(focus["review_only"])), (10, 27, 42))
        self.assertTrue(parents.isdisjoint(focus["review_only"]))
        del focus["review_only"][0]
        with self.assertRaisesRegex(ValueError, "Unresolved audit decisions"):
            echo_course.validate(self.course, self.checks)

    def test_reject_mismatched_focus_checks(self):
        cases = [
            ("O08.last", "play", "word", "Middle sound in bed?", "position"),
            ("LC.c", "spell", "example", "kid", "word context"),
            ("LQ.qu", "read", "word", "q", "changed mapping"),
            ("F016.initial", "read", "word", "fish", "feature mismatch"),
            ("F073.aw", "read", "word", "haul", "feature mismatch"),
            ("F073.aw", "read", "word", "flaw", "reused target"),
            ("F089.join", "read", "parts", ["sun", "set"], "parts"),
            ("F109.one", "meaning", "options", ["bike's"] * 3, "choices"),
            ("F109.one", "meaning", "answer", "birds'", "answer"),
            ("F124.said", "read", "word", "some", "different word"),
        ]
        for key, direction, field, invalid, error in cases:
            with self.subTest(key=key, field=field):
                focus = copy.deepcopy(self.checks["focus"])
                focus["routes"][key]["forms"]["A"][direction][-1][field] = invalid
                with self.assertRaisesRegex(ValueError, error):
                    known = {code for group in ("words", "letters", "oral") for code in self.checks[group]}
                    echo_course.validate_focus(focus, known, self.checks["words"])

    def test_keep_observation_cards_available_and_separate(self):
        cards = self.checks["focus"]["review_cards"]
        card = cards.pop("F120")
        with self.assertRaisesRegex(ValueError, "Missing observation card"):
            echo_course.validate(self.course, self.checks)
        cards["F120"] = card
        card["teach"] += " Use transport."
        with self.assertRaisesRegex(ValueError, "F120 observation card leaks"):
            echo_course.validate(self.course, self.checks)

    def test_reject_spoken_ownership_and_taught_prompts(self):
        routes = self.checks["focus"]["routes"]
        form = routes["F109.many"]["forms"]["B"]
        form["read"] = form.pop("meaning")
        with self.assertRaisesRegex(ValueError, "directions"):
            echo_course.validate(self.course, self.checks)
        form["meaning"] = form.pop("read")
        routes["F073.aw"]["transfer"] += " Model flaw."
        with self.assertRaisesRegex(ValueError, "teaching card"):
            echo_course.validate(self.course, self.checks)

    def test_game_data_matches_validated_authoring_pair(self):
        for name in echo_course.DATA_FILES:
            self.assertEqual((echo_course.DOC / name).read_bytes(),
                             (echo_course.GAME_DATA / name).read_bytes(), name)

    def test_detect_leaked_item(self):
        self.checks["words"]["F003"]["B"]["read"][0] = self.course["lessons"][0]["read"]
        with self.assertRaisesRegex(ValueError, "F003"):
            echo_course.validate(self.course, self.checks)

    def test_reject_cycles(self):
        self.course["lessons"][0]["review"] = "F001"
        with self.assertRaisesRegex(ValueError, "F001"):
            echo_course.validate(self.course, self.checks)

    def test_detect_unrelated_dictation_context(self):
        self.checks["words"]["F050"]["A"]["spell"][0]["context"] = "unrelated word"
        with self.assertRaisesRegex(ValueError, "F050"):
            echo_course.validate(self.course, self.checks)

    def test_build_offline_helper(self):
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / "helper.html"
            with patch("sys.argv", ["echo_course.py", "--html", str(target)]):
                echo_course.main()
            html = target.read_text(encoding="utf-8")
            embedded = html.partition("const payload=")[2].partition(";\nif(payload")[0]
            self.assertEqual(json.loads(embedded), [self.course, self.checks])
            self.assertNotIn("/*COURSE_DATA*/", html)
