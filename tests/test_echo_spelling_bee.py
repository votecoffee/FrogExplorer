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
        self.assertTrue(all(len(s["items"]) >= 24 for s in self.bank["levels"][0]["skills"]))
        self.assertEqual(self.report["library"], 3163)
        self.assertEqual(self.report["recorded"], 36)
        self.assertEqual(self.report["combined"], 3175)
        self.assertEqual(self.report["pairs"], 374)
        self.assertEqual(self.report["patterns"], 222)
        self.assertEqual(self.report["contrasts"], 150)
        self.assertEqual(self.report["sentence_practice"], 300)
        self.assertEqual(self.report["sentence_targets"], 600)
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

    def test_three_short_rounds_per_pattern_exclude_quick_only_anchors(self):
        sizes = []
        for level in self.bank["levels"]:
            for skill in level["skills"]:
                members = self.words[skill["id"]]
                for group in skill["patterns"]:
                    pool = members.intersection(group["words"])
                    sizes.append(len(pool))
                    self.assertGreaterEqual(len(pool), 12, group["title"])
        self.assertEqual(len(sizes), 222)
        self.assertEqual(sum(sizes), self.report["library"])
        sample = copy.deepcopy(self.bank)
        skill = next(s for level in sample["levels"] for s in level["skills"] if s["id"] == "ee-ea")
        group = next(g for g in skill["patterns"] if "teen" in g["words"])
        group["words"] = ["teen"] + [w for w in group["words"] if w != "teen"][:11]
        with self.assertRaisesRegex(ValueError, "twelve library"):
            bee.validate(sample)

    def test_printed_patterns_give_three_distinct_rounds_and_keep_clues(self):
        cards = list(bee.pattern_cards(self.bank))
        self.assertEqual(cards, list(bee.pattern_cards(self.bank)))
        self.assertEqual(len(cards), 222)
        visited = set()
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "patterns.txt"
            bee.build_patterns(self.bank, path)
            text = path.read_text(encoding="utf-8")
            self.assertEqual(text.count("Independent ___ / 4"), 666)
            self.assertNotIn("{word}", text)
            printed = [row.split()[2] for row in text.splitlines() if row.startswith(" [  ]  ")]
            self.assertCountEqual(printed, set.union(*self.words.values()))
            for index, (_, skill, group, rounds) in enumerate(cards, 1):
                self.assertIn(f"P{index:03d}   {group['title']}", text)
                self.assertEqual([len(batch) for batch in rounds], [4, 4, 4])
                for i, batch in enumerate(rounds):
                    clues = self.bank["review_sentences"] if i == 1 else dict(skill["items"])
                    for word, sentence in batch:
                        self.assertIn(word, group["words"])
                        self.assertIn(word, self.words[skill["id"]])
                        self.assertNotIn(word, visited)
                        visited.add(word)
                        self.assertEqual(sentence, clues[word].replace("{word}", word))
            self.assertEqual(len(visited), 2664)
            with self.assertRaisesRegex(ValueError, "text file"):
                bee.build_patterns(self.bank, path.with_suffix(".json"))

    def test_mixed_pattern_examples_and_integrity(self):
        models = {tuple(c["anchors"]): c["model"] for level in self.bank["levels"] for c in level["contrasts"]}
        for anchors in [("mat", "bit"), ("bridge", "village"), ("coins", "enjoys"),
                        ("teachers'", "teacher's"), ("sitting", "sleeping"), ("specific", "specifically")]:
            self.assertIn(anchors, models)
        for error, change in [
            ("Missing contrasts", lambda rows: rows.clear()),
            ("library anchors", lambda rows: rows[0].update(anchors=["mat", "bridge"])),
            ("library anchors", lambda rows: rows[0].update(anchors=["mat", "teen"])),
            ("identical patterns", lambda rows: rows[0].update(anchors=["mat", "sat"])),
            ("identical patterns", lambda rows: rows.append(dict(rows[0], anchors=["bit", "mat"]))),
            ("contrast feedback", lambda rows: rows[0].update(explain="")),
            ("Missing anchor", lambda rows: rows[0].update(model="A pup sat down.")),
            ("Missing pattern comparison", lambda rows: rows.pop()),
        ]:
            sample = copy.deepcopy(self.bank)
            change(sample["levels"][0]["contrasts"])
            with self.subTest(error=error), self.assertRaisesRegex(ValueError, error):
                bee.validate(sample)

    def test_mixed_clues_never_print_other_answers(self):
        for second in (True, False):
            sample = copy.deepcopy(self.bank)
            clue = "A bit of dirt landed on the {word}."
            if second:
                sample["review_sentences"]["mat"] = clue
            else:
                sample["levels"][0]["skills"][1]["items"][0][1] = clue
            with self.assertRaisesRegex(ValueError, "Contrast clue for mat"):
                bee.validate(sample)

    def test_comparison_cards_use_balanced_fresh_words_and_match_keys(self):
        cards = list(bee.comparison_cards(self.bank))
        self.assertEqual(len(cards), 150)
        self.assertEqual(cards, list(bee.comparison_cards(self.bank)))
        for level, entry, labels, rounds in cards:
            groups = {w: g for s in level["skills"] for g in s["patterns"] for w in g["words"]}
            seen = set()
            held = {w.lower() for line in entry["sentences"] for w in bee.sentence_parts(line)[1::2]}
            self.assertEqual(len(rounds), 6)
            self.assertTrue(set(entry["anchors"]) <= {w for w, _, _ in rounds[0]})
            for i, batch in enumerate(rounds):
                if i < 5:
                    self.assertTrue(held.isdisjoint(w for w, _, _ in batch))
                self.assertEqual(sorted(i for _, _, i in batch), [0, 0, 1, 1])
                for word, sentence, side in batch:
                    self.assertIn(word, sentence)
                    self.assertIs(groups[word], groups[entry["anchors"][side]])
                    self.assertEqual(groups[word]["title"], labels[side])
                    seen.add(word)
            self.assertEqual(len(seen), 24)
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "cards.txt"
            bee.build_cards(self.bank, path)
            text = path.read_text(encoding="utf-8")
            self.assertEqual(text.count("Key in order"), 900)
            self.assertNotIn("{word}", text)
            for _, entry, _, _ in cards:
                self.assertIn(entry["model"], text)
            with self.assertRaisesRegex(ValueError, "text file"):
                bee.build_cards(self.bank, path.with_suffix(".json"))

    def test_sentence_cards_are_paired_in_reading_order(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "sentences.txt"
            bee.build_sentences(self.bank, path)
            text = path.read_text(encoding="utf-8")
            self.assertEqual(text.count("Sentence A   Date"), 150)
            self.assertEqual(text.count("Sentence B   Date"), 150)
            self.assertEqual(text.count("Frame    "), 300)
            self.assertIn("One pilot's badge lay beside both pilots' maps.", text)
            self.assertIn("2   pilots'   ·   Plural owners ending in s", text)
            self.assertIn("We'll wait an hour for the train.", text)
            for level in self.bank["levels"]:
                for entry in level["contrasts"]:
                    for line in entry["sentences"]:
                        parts = bee.sentence_parts(line)
                        self.assertIn("".join(parts) + "\nFrame    " + "____".join(parts[::2]), text)
            with self.assertRaisesRegex(ValueError, "text file"):
                bee.build_sentences(self.bank, path.with_suffix(".json"))

    def test_invalid_sentence_practice_fails(self):
        for problem, line in [
            ("Invalid two-word", "The [ant] hid."),
            ("Invalid two-word", "The [ant] [hid] in a [cup]."),
            ("Invalid two-word", "The [ant]s [hid]."),
            ("Invalid two-word", "The [ant] [hid] at daybreak."),
            ("Wrong sentence", "The [mat] [hid]."),
            ("Wrong sentence", "The [ant] [ran]."),
            ("Wrong sentence", "The [ant] [sat]."),
            ("Visible comparison", "The [ant] [hid] by the fan."),
            ("Repeated sentence", "The [ant] saw [him]."),
        ]:
            sample = copy.deepcopy(self.bank)
            sample["levels"][0]["contrasts"][0]["sentences"][0] = line
            with self.subTest(line=line), self.assertRaisesRegex(ValueError, problem):
                bee.validate(sample)
        sample = copy.deepcopy(self.bank)
        sample["levels"][0]["contrasts"][0]["sentences"].pop()
        with self.assertRaisesRegex(ValueError, "Need two sentences"):
            bee.validate(sample)

    def test_invalid_related_examples_fail(self):
        for error, change in [
            ("Missing patterns", lambda groups: groups.clear()),
            ("Invalid writing", lambda groups: groups[0].update(write=" ")),
            ("Invalid writing", lambda groups: groups[0].update(write="At daybreak.")),
            ("Incorrect shared root", lambda groups: groups[0].update(root="am")),
            ("pattern word", lambda groups: groups[0]["words"].append("bridge")),
            ("pattern word", lambda groups: groups[0]["words"].append("am")),
            ("twelve library", lambda groups: groups[0].update(words=groups[0]["words"][:11])),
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
            ("two rounds", lambda skill: skill.update(items=skill["items"][:17])),
            ("Lesson links", lambda skill: skill["lessons"].append("F077")),
            ("Invalid ID", lambda skill: skill.update(id="vowels")),
            ("Invalid ID", lambda skill: skill.update(id="due-words")),
            ("Invalid ID", lambda skill: skill.update(id="related-words")),
            ("Invalid ID", lambda skill: skill.update(id="pattern-round")),
            ("Invalid ID", lambda skill: skill.update(id="contrast")),
            ("Invalid ID", lambda skill: skill.update(id="mix")),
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
            bee.build_html(self.bank, page, start_sentences=True)
            self.assertEqual(page.read_text(encoding="utf-8"),
                             html.replace('data-start="caller"', 'data-start="sentences"'))
            with self.assertRaisesRegex(ValueError, "separate HTML"):
                bee.build_html(self.bank, bee.TEMPLATE)
