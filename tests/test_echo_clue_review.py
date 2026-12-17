"""Verify the helper-only Spelling Bee prompt exports and their separation from keys."""
import copy
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from scripts import echo_clue_review as clues
from scripts import echo_spelling_bee as bee


class ClueReviewTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        temp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(temp.cleanup)
        cls.dest = Path(temp.name)
        cls.bank = bee.read_json(bee.BANK)
        cls.cards = clues.build(cls.bank, cls.dest)
        cls.pages = [cls.dest / name for name in clues.NAMES]
        cls.books = []
        for path in cls.pages:
            data = path.read_text(encoding="utf-8").split('<script id="library" type="application/json">')[1]
            cls.books.append(json.loads(data.split("</script>")[0]))

    def test_only_extra_practice_has_a_key(self):
        pages = self.cards
        self.assertEqual(len(pages), 222)
        self.assertEqual(len({p["level"] for p in pages}), 16)
        self.assertEqual(len({p["code"] for p in pages}), 222)
        checks = bee.read_json(bee.CHECKS)
        cards = bee.check_cards(self.bank, checks)
        lessons = bee.lesson_cards(self.bank, bee.read_json(bee.LESSONS), checks)
        schedules = bee.practice_sets(self.bank, cards, lessons)
        total = set()
        for page, card, lesson in zip(pages, cards, lessons):
            key, _, _, _, _, forms = card
            self.assertEqual(page["pattern"], key)
            targets = {item["target"] for item in page["items"]}
            slots = {(item["batch"], item["position"]): item["target"] for item in page["items"]}
            self.assertEqual(slots, {(i, j): w for i, batch in enumerate(schedules[key], 1)
                                     for j, w in enumerate(batch, 1)})
            self.assertTrue(targets.isdisjoint(w for form in forms for w, _, _ in form))
            self.assertTrue(targets.isdisjoint(bee.focus_word(w, key) for w in lesson["examples"]))
            self.assertTrue(total.isdisjoint(targets))
            total.update(targets)
        self.assertEqual(len(total), 1803)
        self.assertEqual(sum(map(len, schedules.values())), 610)
        self.assertEqual(self.books[0]["cards"], self.cards)

    def test_neutral_prompts_and_order(self):
        for role, book in enumerate(self.books[1:], 1):
            self.assertEqual(set(book), {"edition", "role", "cards"})
            self.assertEqual(book["edition"], self.books[0]["edition"])
            self.assertEqual(book["role"], role)
            self.assertEqual(len(book["cards"]), len(self.cards))
            for blind, private in zip(book["cards"], sorted(self.cards, key=lambda c: c["code"])):
                expected = [{k: item[k] for k in ("id", "hint", "lines")} for item in private["items"]]
                if role == 2:
                    expected.reverse()
                self.assertEqual(blind, {"code": private["code"], "items": expected})
                answers = {item["target"] for item in private["items"]}
                for record in blind["items"]:
                    for line in record["lines"]:
                        self.assertEqual(line.count("____"), 1)
                        self.assertTrue(answers.isdisjoint(bee.visible_words(line)))
                    self.assertTrue(answers.isdisjoint(bee.visible_words(record["hint"])))

    def test_revision_and_apostrophe(self):
        changed = copy.deepcopy(self.cards)
        changed[0]["items"][0]["lines"][0] += "!"
        self.assertNotEqual(clues.edition_for(changed, 1)["edition"], self.books[0]["edition"])
        items = {item["target"]: item for p in self.cards for item in p["items"]}
        self.assertEqual(items["pan"]["lines"], ["Use a frying ____.", "Oil sizzles in the flat ____."])
        for target, n in [("friends'", 7), ("how've", 5)]:
            self.assertEqual(items[target]["hint"], f"Starts with {target[0]} · {n} letters and an apostrophe")
        self.assertEqual(len([p for p in self.cards if p["pattern"] == "P126"][0]["items"]), 3)

    @unittest.skipUnless(shutil.which("node"), "Node.js needed for the offline tools")
    def test_round_trip_agreement_and_caller_parity(self):
        folder = Path(__file__).parent
        subprocess.run(["node", folder / "echo_clue_review.cjs", *self.pages], check=True)
        caller = self.dest / "caller.html"
        bee.build_html(self.bank, caller, start_practice=True)
        subprocess.run(["node", folder / "echo_spelling_visits.cjs", caller, self.pages[0]], check=True)
