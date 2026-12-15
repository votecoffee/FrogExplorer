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
        cls.decks = {d["id"]: d for d in cls.bank["decks"]}

    def test_all_chapters_and_game_patterns_have_depth(self):
        report = self.report
        self.assertEqual([report[k] for k in ("decks", "groups", "entries", "unique", "lessons")],
                         [143, 1661, 18543, 10258, 124])
        self.assertGreaterEqual(min(report["deck_sizes"].values()), 50)
        self.assertEqual(len(report["game_patterns"]), 16)
        self.assertEqual(sum(report["game_patterns"].values()), 2464)
        self.assertEqual(min(report["game_patterns"].values()), 100)
        self.assertEqual(max(report["game_patterns"].values()), 241)
        # A word in several linked decks counts only once per chapter.
        self.assertEqual(report["chapter_unique"], {
            "01": 1846, "02": 1050, "03": 401, "04": 515, "05": 856, "06": 1794,
            "07": 610, "08": 753, "09": 1047, "10": 4375, "11": 2734, "12": 3651,
        })
        course = families.read_json(families.DOC / "course.json")
        covered = {code for d in self.bank["decks"] for code in d["lessons"]}
        self.assertEqual({c["id"] for c in course["chapters"]},
                         {l["chapter"] for l in course["lessons"] if l["id"] in covered})

    def test_shared_play_and_review(self):
        self.assertEqual(self.report["shared_unique"], 511)
        self.assertEqual(self.report["review_unique"], 1133)
        self.assertEqual(self.report["review_groups"], 58)
        self.assertEqual({k for k, d in self.decks.items() if "prompt" in d},
                         {"first-sounds", "last-sounds", "clap", "rhyming"})
        for key in families.SHARED:
            self.assertIn("helper", self.decks[key]["prompt"])
        self.assertEqual({k for k in self.decks if k.startswith("review-")},
                         {"review-a", "review-i", "review-o", "review-u", "review-e", "review-long"})
        # A larger mixed family keeps all the beginner words in a separate choice.
        simple = set(self.decks["short-a"]["groups"][0]["words"])
        mixed = set(self.decks["review-a"]["groups"][0]["words"])
        self.assertLess(simple, mixed)
        self.assertTrue({"mats", "doormat", "acrobat"} <= mixed - simple)

    def test_spelling_and_meaning_across_levels(self):
        targets = {(d["id"], g["label"]): set(g["words"])
                   for d in self.bank["decks"] for g in d["groups"]}
        self.assertTrue({"women", "children", "wolves"} <= targets["early-common", "Special plurals"])
        self.assertFalse(any(w.endswith("ed") for w in targets["early-common", "Special plurals"]))
        self.assertTrue({"hotter", "hottest"} <= targets["compare-spelling", "Double the last letter"])
        self.assertTrue({"absorption", "absorbent"} <= targets["lab-families", "Absorb family"])
        self.assertTrue({"assembly", "assembled"} <= targets["technical-families", "Assemble family"])
        words = set().union(*targets.values())
        self.assertFalse(words.intersection({"childs", "sheeps", "knowed", "womans", "tooths", "knifes"}))

    def test_helper_and_review_guards(self):
        for key, error in (("first-sounds", "helper prompt"), ("review-a", "review ending"),
                           ("review-long", "review group"), ("early", "ten rounds")):
            sample = copy.deepcopy(self.bank)
            deck = next(d for d in sample["decks"] if d["id"] == key)
            if key == "first-sounds":
                del deck["prompt"]
            elif key == "review-a":
                deck["groups"][0]["words"].append("lamp")
            elif key == "review-long":
                deck["groups"][0]["words"] = deck["groups"][0]["words"][:9]
            else:
                deck["groups"] = deck["groups"][:2]
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, error):
                families.validate(sample)

    def test_assessment_sources_and_reserved_families(self):
        # Include a placement item, a pilot, an unfamiliar label, a core word, a
        # focused check, a later related spelling and the secondary transfer word.
        protected = families.protected_words()
        for word in ("hat", "catnap", "faip", "loin", "slurp", "wears", "portability",
                     "handbell", "viaduct", "griddle", "sandbank", "rubble",
                     "bunks", "swirls", "fizzes", "perked", "cooed", "seeded", "dabbed",
                     "reseal", "illiquid", "overfeed", "drinkable", "injection", "lectures", "refraction"):
            self.assertIn(word, protected)
        for word in ("hat", "daybreak", "greatly", "steakhouses", "handbell", "rubble", "waxing", "reseal"):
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
                first["groups"][0]["words"] = first["groups"][0]["words"][:4]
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
