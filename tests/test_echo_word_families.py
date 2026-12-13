"""Guard practice coverage and separation from Echo Valley assessments."""
import copy
import json
import tempfile
import unittest
from pathlib import Path

from scripts import echo_word_families as families


class WordFamiliesTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank = families.read_json(families.BANK)
        cls.report = families.validate(cls.bank)

    def test_all_chapters_and_game_patterns_have_depth(self):
        report = self.report
        self.assertEqual([report[k] for k in ("decks", "groups", "entries", "unique", "lessons")],
                         [112, 350, 3943, 3095, 124])
        self.assertGreaterEqual(min(report["deck_sizes"].values()), 25)
        self.assertEqual(len(report["game_patterns"]), 16)
        self.assertEqual(sum(report["game_patterns"].values()), 799)
        self.assertEqual(min(report["game_patterns"].values()), 35)
        self.assertEqual(max(report["game_patterns"].values()), 76)
        course = families.read_json(families.DOC / "course.json")
        covered = {code for d in self.bank["decks"] for code in d["lessons"]}
        self.assertEqual({c["id"] for c in course["chapters"]},
                         {l["chapter"] for l in course["lessons"] if l["id"] in covered})

    def test_assessment_sources_and_reserved_families(self):
        # Include a placement item, a pilot, an unfamiliar label, a core word, a
        # focused check, a later related spelling and the secondary transfer word.
        protected = families.protected_words()
        for word in ("hat", "catnap", "faip", "loin", "slurp", "wears", "portability"):
            self.assertIn(word, protected)
        for word in ("hat", "daybreak", "greatly", "steakhouses"):
            sample = copy.deepcopy(self.bank)
            sample["decks"][0]["groups"][0]["words"].append(word)
            with self.subTest(word=word), self.assertRaisesRegex(ValueError, "Reserved"):
                families.validate(sample)

    def test_wrong_pattern_duplicate_and_mislabeled_rime(self):
        for word, error in (("blankets", "Ending"), ("mat", "Duplicate"), ("zooming", "Pattern")):
            sample = copy.deepcopy(self.bank)
            sample["decks"][0]["groups"][0]["words"].append(word)
            with self.subTest(word=word), self.assertRaisesRegex(ValueError, error):
                families.validate(sample)

    def test_group_size_and_stable_links(self):
        for change, error in (("words", "group"), ("labels", "group"), ("ids", "pattern links")):
            sample = copy.deepcopy(self.bank)
            first = sample["decks"][0]
            if change == "words":
                first["groups"][0]["words"] = ["mat", "sat"]
            if change == "labels":
                first["groups"][1]["label"] = first["groups"][0]["label"]
            if change == "ids":
                first["id"] = "renamed"
            with self.subTest(change=change), self.assertRaisesRegex(ValueError, error):
                families.validate(sample)

    def test_companion_uses_the_exact_practice_bank(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "words.html"
            families.build_html(self.bank, path)
            html = path.read_text(encoding="utf-8")
            payload = json.JSONDecoder().raw_decode(html.split("const data=", 1)[1])[0]
            self.assertEqual(self.bank["decks"], payload["decks"])
            self.assertEqual(payload["unique"], self.report["unique"])
            self.assertEqual(payload["patterns"], list(self.report["game_patterns"]))
            self.assertNotIn("<script src", html)
            self.assertNotIn("/*BANK*/null", html)
            self.assertNotIn("fetch(", html)
            self.assertNotIn("localStorage", html)
