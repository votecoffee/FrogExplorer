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
