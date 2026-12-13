"""Guard example attribution, grade windows, evidence separation and report export."""
from pathlib import Path
import json
import tempfile
import unittest

from scripts import echo_standards as review


class GradeStandardsTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.report = review.build()
        cls.words = {item["word"]: item for item in cls.report["words"]}
        cls.guide = review.GUIDE.read_text(encoding="utf-8")

    def test_examples_are_illustrations_with_sources(self):
        self.assertEqual(self.report["summary"], {
            "rows": 32, "examples": 93, "bank": 10258, "recurring": 117,
            "Practice": 58, "Protected": 35, "Other": 0,
        })
        self.assertEqual({r["grade"] for r in self.report["rows"]}, set(review.GRADES))
        for row in self.report["rows"]:
            self.assertEqual(not row["cc"], row["grade"] == "PreK")
            self.assertTrue(row["ny"])
        self.assertEqual(self.words["toy"]["grades"], ["2 · NY"])
        self.assertEqual(self.words["boil"]["grades"], ["2 · CC"])
        self.assertEqual(self.words["cage"]["grades"], ["2 · NY", "2 · CC"])
        self.assertEqual(self.words["photograph"]["grades"], ["4 · Both", "5 · Both"])
        self.assertIn("grade-standards.md", (review.DOC / "roadmap.md").read_text(encoding="utf-8"))

    def test_bad_mappings_fail(self):
        for before, after in (("O01 O02 O03 LM", "O00"), ("[n13]", "[missing]"),
                              ("[n13]", "[c16]"), ("CC the of", "Required the of"),
                              ("| PreK | [PKRF1, PKRF4][n13] | —", "| PreK | [PKRF1][n13] | [RF.K.1][c15]")):
            with self.subTest(after=after), self.assertRaises(ValueError):
                review.parse_guide(self.guide.replace(before, after, 1), self.report["titles"].keys())

    def test_kindergarten_frequency_examples_are_not_interchangeable(self):
        k = {word: row for word, row in self.words.items() if row["note"]}
        self.assertEqual(set(k), set("the of to you she my is are do does".split()))
        self.assertEqual({w for w in k if k[w]["state"] == "Practice"}, {"of", "to", "are", "my"})
        self.assertEqual(k["do"]["places"], {"Contrast spell": ["D25"]})
        self.assertEqual(k["she"]["places"]["Guide"], ["F042"])
        self.assertEqual(k["you"]["places"]["Card read"], ["F071.other"])
        self.assertEqual(k["the"]["places"]["Recall spell"], ["F124.the"])
        self.assertEqual(k["the"]["places"]["Sentence"][0], "F008")
        self.assertEqual(k["the"]["places"]["Passage"][0], "01")
        self.assertEqual(k["the"]["count"], 121)
        self.assertEqual(k["does"]["count"], 0)
        self.assertNotIn("Lesson spell", k["is"]["places"])

    def test_placement_is_not_practice(self):
        for word, item in self.words.items():
            if item["state"] == "Protected":
                self.assertNotIn("Practice", item["places"], word)
        self.assertIn("Game probe", self.words["dog"]["places"])
        self.assertIn("Comparison base", self.words["boy"]["places"])
        self.assertIn("Card read", self.words["boy"]["places"])
        self.assertIn("Practice", self.words["auditory"]["places"])
        self.assertIn("Practice", self.words["advocacy"]["places"])
        self.assertIn("Practice", self.words["conceivable"]["places"])
        self.assertNotIn("Practice", self.words["analytical"]["places"])
        self.assertFalse(self.words["sam"]["grades"])
        self.assertEqual(review.TOKEN.findall(review.normalize("It’s it. A hat belongs to Sam’s cat.")),
                         ["it's", "it", "a", "hat", "belongs", "to", "sam's", "cat"])

    def test_offline_report_matches_json(self):
        with tempfile.TemporaryDirectory() as temp:
            folder = Path(temp)
            review.write(self.report, folder / "check.html", True)
            review.write(self.report, folder / "check.json", False)
            html = (folder / "check.html").read_text(encoding="utf-8")
            payload = json.JSONDecoder().raw_decode(html.split("const data=", 1)[1])[0]
            self.assertEqual(payload, json.loads((folder / "check.json").read_text(encoding="utf-8")))
            self.assertEqual(payload, self.report)
            for token in ("fetch(", "localStorage", "<script src", "/*REVIEW*/null"):
                self.assertNotIn(token, html)
            with self.assertRaises(ValueError):
                review.write(self.report, folder / "check.md", True)
