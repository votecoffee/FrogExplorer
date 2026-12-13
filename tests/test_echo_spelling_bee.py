"""Check the complete Spelling Bee library, caller and assessment boundaries."""
import copy
import json
from pathlib import Path
import tempfile
import unittest

from scripts import echo_spelling_bee as bee


class SpellingBeeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bank = bee.read_json(bee.BANK)
        cls.report = bee.validate(cls.bank)
        cls.words = {s["id"]: {w for w, _ in s["items"]}
                     for level in cls.bank["levels"] for s in level["skills"]}

    def test_round_depth_and_links(self):
        self.assertEqual(len(self.report["levels"]), 16)
        self.assertEqual(len(self.report["skills"]), 128)
        self.assertEqual(self.report["lessons"], 124)
        self.assertGreaterEqual(min(self.report["skills"].values()), 18)
        self.assertEqual(self.report["library"], 2729)
        self.assertEqual(self.report["recorded"], 36)
        self.assertEqual(self.report["combined"], 2741)
        self.assertEqual(self.report["pairs"], 336)
        self.assertEqual(self.report["patterns"], 222)
        self.assertEqual(self.report["review_sentences"], self.report["combined"])

    def test_related_examples_match_the_spelling_feature(self):
        patterns = {w: group for level in self.bank["levels"] for skill in level["skills"]
                    for group in skill["patterns"] for w in group["words"]}
        self.assertEqual(set(patterns), set(self.bank["review_sentences"]))
        for word, related, different in [
            ("bridge", "badge", "orange"), ("teen", "bee", "leader"),
            ("moonlight", "upright", "butterfly"),
            ("woolen", "look", "balloon"), ("teachers'", "students'", "student's"),
            ("talk", "chalkboard", "doubts"), ("unpacking", "unlocking", "repacking"),
            ("flipped", "mapped", "mapping"), ("pollination", "narration", "narrate"),
            ("phoneme", "homophone", "microscope"),
        ]:
            with self.subTest(word=word):
                self.assertIs(patterns[word], patterns[related])
                self.assertIsNot(patterns[word], patterns[different])

    def test_two_short_rounds_per_pattern_exclude_quick_only_anchors(self):
        sizes = []
        for level in self.bank["levels"]:
            for skill in level["skills"]:
                members = self.words[skill["id"]]
                for group in skill["patterns"]:
                    pool = members.intersection(group["words"])
                    sizes.append(len(pool))
                    self.assertGreaterEqual(len(pool), 8, group["title"])
        self.assertEqual(len(sizes), 222)
        self.assertEqual(sum(sizes), self.report["library"])
        sample = copy.deepcopy(self.bank)
        skill = next(s for level in sample["levels"] for s in level["skills"] if s["id"] == "ee-ea")
        group = next(g for g in skill["patterns"] if "teen" in g["words"])
        group["words"] = ["teen"] + [w for w in group["words"] if w != "teen"][:7]
        with self.assertRaisesRegex(ValueError, "eight library"):
            bee.validate(sample)

    def test_invalid_related_examples_fail(self):
        for error, change in [
            ("Missing patterns", lambda groups: groups.clear()),
            ("Invalid writing", lambda groups: groups[0].update(write=" ")),
            ("Invalid writing", lambda groups: groups[0].update(write="At daybreak.")),
            ("Incorrect shared root", lambda groups: groups[0].update(root="am")),
            ("pattern word", lambda groups: groups[0]["words"].append("bridge")),
            ("pattern word", lambda groups: groups[0]["words"].append("am")),
            ("eight library", lambda groups: groups[0].update(words=groups[0]["words"][:7])),
            ("Every spelling", lambda groups: groups[0]["words"].pop()),
        ]:
            sample = copy.deepcopy(self.bank)
            change(sample["levels"][0]["skills"][0]["patterns"])
            with self.subTest(error=error), self.assertRaisesRegex(ValueError, error):
                bee.validate(sample)

    def test_review_contexts_include_quick_only_words_and_distinguish_meanings(self):
        contexts = self.bank["review_sentences"]
        self.assertTrue(set(dict(bee.quick_rows())) <= contexts.keys())
        for word, cue in [("sunset", "purple"), ("pilot's", "single"), ("pilots'", "two"),
                          ("their", "lunch"), ("they're", "asleep"), ("discrete", "stages")]:
            self.assertIn(cue, contexts[word])
        for error, change in [
            ("exactly one", lambda items: items.pop("sunset")),
            ("exactly one", lambda items: items.update(unknownword="Test {word}.")),
            ("Missing review", lambda items: items.update(mat=None)),
            ("Repeated review", lambda items: items.update(mat=items["sat"])),
            ("Repeated review", lambda items: items.update(mat=dict(bee.quick_rows())["sunset"])),
            ("Answer in clue", lambda items: items.update(mat="My mat is a {word}.")),
            ("Invalid blank", lambda items: items.update(mat="We need a floor covering.")),
            ("Reserved comparison", lambda items: items.update(mat="We met at daybreak on the {word}.")),
        ]:
            sample = copy.deepcopy(self.bank)
            change(sample["review_sentences"])
            with self.subTest(error=error), self.assertRaisesRegex(ValueError, error):
                bee.validate(sample)

    def test_contrast_pairs_belong_to_their_skill(self):
        comparisons = {tuple(pair) for level in self.bank["levels"] for skill in level["skills"]
                       for pair in skill.get("pairs", [])}
        for pair in [("mat", "sat"), ("hummed", "humming"), ("artist's", "artists'"),
                     ("device", "devise"), ("strategic", "strategically"),
                     ("discreet", "discrete"), ("pilot's", "pilots'"), ("none", "nun"),
                     ("pollinate", "pollination"), ("flipped", "flipping"),
                     ("explorer's", "explorers'"), ("beans", "jeans"), ("genetic", "genetically"),
                     ("precede", "proceed"), ("tidies", "tidied")]:
            self.assertIn(pair, comparisons)
        for change, error in (("other", "Invalid comparison"), ("duplicate", "Invalid comparison"),
                              ("missing", "Incomplete comparisons"), ("swap", "Mismatched forms")):
            sample = copy.deepcopy(self.bank)
            pairs = next(s["pairs"] for level in sample["levels"] for s in level["skills"]
                         if s["id"] == "pair-ment")
            if change == "other":
                pairs[0][1] = "sat"
            elif change == "duplicate":
                pairs.append(pairs[0])
            elif change == "missing":
                pairs.pop()
            else:
                pairs[0].reverse()
            with self.subTest(change=change), self.assertRaisesRegex(ValueError, error):
                bee.validate(sample)

    def test_specific_trouble_spots(self):
        for skill, examples in {
            "short-a": {"pan", "mat"}, "sh": {"shin", "fish"}, "magic-i": {"bite", "bike"},
            "c-k": {"kite", "coat"},
            "ge-dge": {"bridge", "cottage"}, "two-oo": {"raccoon", "look"},
            "kn-wr": {"knuckle", "written"},
            "ed-t": {"jumped"}, "ed-d": {"loved"}, "ed-extra": {"wanted"},
            "possession": {"teacher's", "teachers'", "children's"},
            "confused": {"accept", "except", "principal", "principle", "advice", "advise"},
            "sound-alike": {"their", "they're"}, "double": {"sitting", "winning"},
            "stress": {"transferred", "limited"}, "stress-ity": {"responsibility"},
            "unusual": {"fluorescent", "conscience"}, "stem": {"algorithm", "velocity"},
            "editing": {"stationery", "stationary"},
        }.items():
            with self.subTest(skill=skill):
                self.assertTrue(examples <= self.words[skill])

    def test_malformed_content_fails(self):
        for error, change in (
            ("Reserved target", lambda skill: skill["items"][0].__setitem__(0, "cat")),
            ("Reserved target", lambda skill: skill["items"][0].__setitem__(0, "daybreak")),
            ("Invalid blank", lambda skill: skill["items"][0].__setitem__(1, "No word here.")),
            ("Answer in clue", lambda skill: skill["items"][0].__setitem__(1, "I am {word}.")),
            ("Repeated target", lambda skill: skill["items"].append(skill["items"][0])),
            ("two rounds", lambda skill: skill["items"].pop()),
            ("Lesson links", lambda skill: skill["lessons"].append("F077")),
            ("Invalid ID", lambda skill: skill.update(id="vowels")),
            ("Invalid ID", lambda skill: skill.update(id="due-words")),
            ("Invalid ID", lambda skill: skill.update(id="related-words")),
            ("Invalid ID", lambda skill: skill.update(id="pattern-round")),
        ):
            sample = copy.deepcopy(self.bank)
            change(sample["levels"][0]["skills"][0])
            with self.subTest(error=error), self.assertRaisesRegex(ValueError, error):
                bee.validate(sample)

    def test_bad_mix_or_spelling_pattern(self):
        sample = copy.deepcopy(self.bank)
        group = sample["levels"][1]["skills"].pop()
        with self.assertRaisesRegex(ValueError, "eight skills"):
            bee.validate(sample)
        sample["levels"][1]["skills"].append(group)
        sample["levels"][1]["skills"][0]["items"][0][0] = "microplastics"
        with self.assertRaisesRegex(ValueError, "Wrong pattern"):
            bee.validate(sample)

    def test_offline_caller_has_the_same_words_and_sentence_keys(self):
        with tempfile.TemporaryDirectory() as directory:
            page = Path(directory) / "bee.html"
            bee.build_html(self.bank, page)
            html = page.read_text(encoding="utf-8")
            value = json.JSONDecoder().raw_decode(html.split("const levels=", 1)[1])[0]
            self.assertEqual(value, self.bank["levels"])
            contexts = json.JSONDecoder().raw_decode(html.split("const alternatives=", 1)[1])[0]
            self.assertEqual(contexts, self.bank["review_sentences"])
            for term in ("fetch(", "localStorage", "<script src", "/*BANK*/null", "/*REVIEW*/null"):
                self.assertNotIn(term, html)
            with self.assertRaisesRegex(ValueError, "separate HTML"):
                bee.build_html(self.bank, bee.TEMPLATE)
