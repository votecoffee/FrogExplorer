"""Check the complete Spelling Bee library, caller and assessment boundaries."""
import copy
import json
from pathlib import Path
import re
import shutil
import subprocess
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
        self.assertGreaterEqual(min(self.report["skills"].values()), 24)
        self.assertEqual(self.report["library"], 3801)
        self.assertEqual(self.report["recorded"], 36)
        self.assertEqual(self.report["combined"], 3813)
        self.assertEqual(self.report["pairs"], 450)
        self.assertEqual(self.report["patterns"], 222)
        self.assertEqual(self.report["contrasts"], 150)
        self.assertEqual(self.report["sentence_practice"], 300)
        self.assertEqual(self.report["sentence_targets"], 600)
        self.assertEqual(self.report["review_sentences"], self.report["combined"])

    def test_focused_visits_balance_patterns_and_separate_pairs(self):
        for level in self.bank["levels"]:
            for skill in level["skills"]:
                batches = bee.skill_batches(skill)
                self.assertEqual(batches, bee.skill_batches(skill))
                count = 5 if skill["id"] == "useful" else 3
                self.assertEqual([len(row) for row in batches], [8] * count)
                self.assertEqual(len({w for row in batches for w, _ in row}), 8 * count)
                for batch in batches:
                    self.assertTrue(set(batch) <= {tuple(item) for item in skill["items"]})
                    targets = {w for w, _ in batch}
                    self.assertFalse(any(set(pair) <= targets for pair in skill.get("pairs", [])))
                    sizes = [len(targets.intersection(g["words"])) for g in skill["patterns"]]
                    self.assertLessEqual(max(sizes) - min(sizes), 1)
                    self.assertGreater(min(sizes), 0)

    def test_mixed_visits_complete_the_library_without_giving_answers(self):
        clues = self.bank["review_sentences"]
        for level in self.bank["levels"]:
            batches = bee.level_batches(level, clues)
            self.assertEqual(batches, bee.level_batches(level, clues))
            self.assertEqual(len(batches), 24)
            first = {w for s in level["skills"] for row in bee.skill_batches(s) for w, _ in row}
            original = {w: c for s in level["skills"] for w, c in s["items"]}
            mixed = set()
            for row in batches:
                self.assertEqual(len(row), 8)
                self.assertEqual({s for _, _, s in row}, {skill["id"] for skill in level["skills"]})
                targets = {word for word, _, _ in row}
                for word, clue, skill in row:
                    self.assertIn(word, self.words[skill])
                    self.assertNotIn(word, mixed)
                    self.assertEqual(clue, clues[word] if word in first else original[word])
                    self.assertTrue(targets.isdisjoint(re.findall(
                        r"[a-z]+(?:'[a-z]*)?", clue.replace("{word}", " ").lower())))
                    mixed.add(word)
            self.assertEqual(first | mixed, set(original))
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "visits.txt"
            bee.build_visits(self.bank, path)
            text = path.read_text(encoding="utf-8")
            self.assertEqual(text.count("Independent ___ / 8"), 770)
            self.assertEqual(text.count("Skill key in order"), 384)
            records = text.split("/    Mixed visit record\n")[1:]
            self.assertEqual(len(records), 16)
            for level, record in zip(self.bank["levels"], records):
                rows = [line for line in record.splitlines() if re.match(r"^  \d\d    ______", line)]
                self.assertEqual(len(rows), 24)
                batches = bee.level_batches(level, clues)
                for i, (line, batch) in enumerate(zip(rows, batches), 1):
                    self.assertEqual(int(line.split()[0]), i)
                    positions = [int(n) for n in re.findall(r"([1-8]) __", line)]
                    self.assertEqual([batch[n-1][2] for n in positions], [s["id"] for s in level["skills"]])
            bad = list(batches[0])
            bad[0] = bad[1]
            with self.assertRaisesRegex(ValueError, "one item per skill"):
                list(bee.visit_positions(self.bank["levels"][-1], [bad]))
            self.assertNotIn("{word}", text)
            with self.assertRaisesRegex(ValueError, "text file"):
                bee.build_visits(self.bank, path.with_suffix(".json"))

    def test_both_contexts_hide_every_library_spelling_in_the_level(self):
        checked = 0
        for level in self.bank["levels"]:
            targets = {w for skill in level["skills"] for w, _ in skill["items"]}
            for skill in level["skills"]:
                for word, primary in skill["items"]:
                    for clue in (primary, self.bank["review_sentences"][word]):
                        text = clue.replace("{word}", " ").replace("’", "'").lower()
                        self.assertFalse(targets.intersection(re.findall(r"[a-z]+(?:'[a-z]*)?", text)), word)
                        checked += 1
        self.assertEqual(checked, 2 * self.report["library"])

    def test_starters_mix_level_skills_and_exclude_unknown_or_repeated_words(self):
        starters = [level["starter"] for level in self.bank["levels"]]
        self.assertEqual(len({w for entry in starters for w in entry["words"]}), 128)
        for level, starter in zip(self.bank["levels"], starters):
            counts = [len(self.words[s["id"]].intersection(starter["words"])) for s in level["skills"]]
            self.assertEqual(sum(counts), 8)
            self.assertIn(sum(n > 0 for n in counts), (2, 3))
        for change in (lambda s: s.update(after=" "), lambda s: s["words"].pop(),
                       lambda s: s["words"].__setitem__(1, s["words"][0]),
                       lambda s: s["words"].__setitem__(1, "research"),
                       lambda s: s.update(words=list(sorted(self.words["short-a"]))[:8])):
            sample = copy.deepcopy(self.bank)
            change(sample["levels"][0]["starter"])
            with self.assertRaisesRegex(ValueError, "starter"):
                bee.validate(sample)

    def test_cross_group_leaks_and_misleading_contractions_fail(self):
        self.assertEqual(bee.visible_words("The pilot’s {word} isn’t on the pilots’ maps."),
                         {"the", "pilot's", "isn't", "on", "pilots'", "maps"})
        for word, bad, error in [("archive", "Keep an {word} of photos.", "Skill clue"),
                                 ("dig", "We can {word} here.", "Mixed level clue for dig.*'we'"),
                                 ("confident", "I feel {word} while the game’s in progress.",
                                  "Mixed level clue for confident.*game's"),
                                 ("game's", "The {word} score changed.", "contracted is")]:
            for alternate in (False, True):
                sample = copy.deepcopy(self.bank)
                if alternate:
                    sample["review_sentences"][word] = bad
                else:
                    row = next(r for l in sample["levels"] for s in l["skills"]
                               for r in s["items"] if r[0] == word)
                    row[1] = bad
                with self.assertRaisesRegex(ValueError, error):
                    bee.validate(sample)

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
            ("three rounds", lambda skill: skill.update(items=skill["items"][:23])),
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

    def test_pattern_checks_cover_the_library_in_print_order(self):
        records = bee.read_json(bee.CHECKS)
        cards = bee.check_cards(self.bank, records)
        self.assertEqual(len(cards), 222)
        self.assertEqual(len({w for *_, forms in cards for form in forms for w, _, _ in form}), 1332)
        for card, original in zip(cards, bee.pattern_cards(self.bank)):
            self.assertEqual(card[1:4], original[:3])
            for items, source in zip(card[-1], (dict(card[2]["items"]), self.bank["review_sentences"])):
                self.assertEqual(len(items), 3)
                for word, marked, clue in items:
                    self.assertEqual(clue, source[word])
                    self.assertIn("[", marked)
        self.assertEqual(records[35]["a"][0], "m[a]k[e]")
        self.assertIn("teacher[s']", records[121]["a"])
        self.assertIn("pilot['s]", records[122]["b"])
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "checks.txt"
            bee.build_checks(self.bank, path)
            text = path.read_text(encoding="utf-8")
            self.assertEqual(text.count(" [  ]  "), 1332)
            for key, _, _, group, focus, _ in cards:
                self.assertIn(key + "    " + group["title"], text)
                self.assertIn(focus, text)

    def test_pattern_checks_reject_bad_keys_and_spans(self):
        records = bee.read_json(bee.CHECKS)
        for field, value in [("a", ["[a]m"]), ("a", ["am", "[a]n", "i[t]"]),
                             ("a", ["[a[m]", "a[n]", "i[t]"]), ("a", ["m[a]t", "a[n]", "i[t]"]),
                             ("a", records[0]["b"]), ("focus", " "), ("focus", "Spell AM."), ("skill", "other")]:
            bad = [dict(records[0], **{field: value}), *records[1:]]
            with self.assertRaises(ValueError):
                bee.check_cards(self.bank, bad)
        with self.assertRaises(ValueError):
            bee.check_cards(self.bank, records[:-1])

    def test_pattern_lessons_are_distinct_from_both_checks(self):
        keys = bee.read_json(bee.CHECKS)
        cards = bee.check_cards(self.bank, keys)
        lessons = bee.lesson_cards(self.bank, bee.read_json(bee.LESSONS), keys)
        self.assertEqual(len(lessons), 222)
        self.assertEqual({lesson["level"] for lesson in lessons}, set(self.report["levels"]))
        self.assertEqual({lesson["skill"] for lesson in lessons}, set(self.report["skills"]))
        self.assertEqual(len({lesson["teach"] for lesson in lessons}), len(cards))
        self.assertEqual(len({lesson["clue"] for lesson in lessons}), len(cards))
        taught = {bee.focus_word(m, r["key"]) for r in lessons for m in r["examples"]}
        checked = {w for *_, forms in cards for form in forms for w, _, _ in form}
        self.assertEqual(len(taught), 666)
        self.assertFalse(taught & checked)
        self.assertFalse(taught & bee.families.protected_words())
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "lessons.txt"
            bee.build_lessons(self.bank, path)
            text = path.read_text(encoding="utf-8")
            for lesson, (key, level, skill, group, _, _) in zip(lessons, cards):
                self.assertEqual((lesson["key"], lesson["level"], lesson["pattern"]),
                                 (key, level["id"], group["title"]))
                self.assertIn(lesson["lesson"], skill["lessons"])
                self.assertIn(lesson["teach"], text)
                self.assertIn("Meaning clue    " + lesson["clue"], text)
                for marked in lesson["examples"]:
                    word = bee.focus_word(marked, key)
                    self.assertIn(dict(skill["items"])[word].replace("{word}", word), text)

    def test_pattern_lessons_reject_clue_leaks_and_mismatches(self):
        keys = bee.read_json(bee.CHECKS)
        records = bee.read_json(bee.LESSONS)
        row = records[1]
        a, b, c = row["examples"]
        for change in (dict(examples=[a, b]), dict(examples=[a, a, c]), dict(examples=[a, b, "m[a]t"]),
                       dict(examples=[a, b, "p[a]n"]), dict(examples=[a, b, "s[a]d["]),
                       dict(lesson="F077"), dict(pattern="Other"), dict(teach="Write MAT on a strip."),
                       dict(teach="Try " + bee.focus_word(c, "P002") + "."), dict(clue="  "),
                       dict(clue="Try a RAP!"), dict(clue="A mat."), dict(clue="Sad."), dict(teach="Try sad.")):
            invalid = [records[0], {**row, **change}, *records[2:]]
            with self.assertRaises(ValueError):
                bee.lesson_cards(self.bank, invalid, keys)

    def test_more_practice_partitions_the_entire_library(self):
        checks = bee.read_json(bee.CHECKS)
        cards = bee.check_cards(self.bank, checks)
        lessons = bee.lesson_cards(self.bank, bee.read_json(bee.LESSONS), checks)
        practice = bee.practice_sets(self.bank, cards, lessons)
        self.assertEqual(len(practice), 222)
        self.assertEqual(practice["P009"], [["shallow", "shrub", "shuffle"], ["shred", "shelter", "shimmer"]])
        self.assertEqual({k for k, batches in practice.items() if sum(map(len, batches)) < 6}, {"P126"})
        self.assertEqual(sum(map(len, practice.values())), 610)
        with tempfile.TemporaryDirectory() as directory:
            export = Path(directory) / "sets.txt"
            bee.build_practice(self.bank, export)
            text = export.read_text(encoding="utf-8")
        self.assertEqual(text.count("\n Set "), 610)
        self.assertEqual(practice["P126"], [["must've", "how've", "there've"]])
        self.assertEqual(text.count("Another day    Say the full form."), 1)
        all_words = set()
        for (key, _, skill, group, _, forms), lesson in zip(cards, lessons):
            self.assertIn("After spelling    " + group["write"], text)
            protected = {word for form in forms for word, _, _ in form}
            models = {bee.focus_word(marked, key) for marked in lesson["examples"]}
            primary = dict(skill["items"])
            extra = set()
            self.assertIn(key + "    " + group["title"], text)
            for batch in practice[key]:
                self.assertIn(len(batch), (2, 3))
                for word in batch:
                    self.assertNotIn(word, protected | models | all_words)
                    extra.add(word)
                    all_words.add(word)
                    self.assertIn("  " + word + "\n    " + primary[word].replace("{word}", word)
                                  + "\n    " + self.bank["review_sentences"][word].replace("{word}", word), text)
            self.assertEqual(extra | protected | models, set(group["words"]) & primary.keys())
        self.assertEqual(len(all_words), 1803)

    def test_more_practice_rejects_disclosures_and_too_few_words(self):
        checks = bee.read_json(bee.CHECKS)
        cards = bee.check_cards(self.bank, checks)
        lessons = bee.lesson_cards(self.bank, bee.read_json(bee.LESSONS), checks)
        for frame in ("Set the {word} on the MAT.", "Use the {word} by a dam.", "Open the pan."):
            book = copy.deepcopy(self.bank)
            book["review_sentences"]["pan"] = frame
            with self.assertRaisesRegex(ValueError, "practice sentence in P002"):
                bee.practice_sets(book, cards, lessons)
        short = copy.deepcopy(cards)
        short[1][3]["words"] = ["pan", "ant"]
        with self.assertRaisesRegex(ValueError, "three more practice words in P002"):
            bee.practice_sets(self.bank, short, lessons)

    def test_starting_guide_samples_all_skills_and_keeps_preschool_unscored(self):
        cards = bee.check_cards(self.bank, bee.read_json(bee.CHECKS))
        guide = bee.validate_starts(self.bank, cards, bee.read_json(bee.STARTS))
        self.assertEqual(len(guide["play"]), 4)
        self.assertEqual([len(item["patterns"]) for item in guide["settings"]], [2, 4, 6, 4, 4])
        skills = {key: skill["id"] for key, _, skill, *_ in cards}
        sample = [skills[key] for item in guide["levels"] for key in item["patterns"]]
        self.assertEqual(len(set(sample)), 128)
        self.assertEqual(sample, [s["id"] for level in self.bank["levels"] for s in level["skills"]])
        for edit in (
            lambda g: g["levels"][0]["patterns"].reverse(),
            lambda g: g["levels"].pop(),
            lambda g: g["settings"][0].update(patterns=["P002", "P002"]),
            lambda g: g["settings"][0].update(patterns=["P002", "P999"]),
            lambda g: g["settings"][0].update(coach="Try mat today."),
            lambda g: g["play"][0].update(patterns=["P002"]),
            lambda g: g["actions"].pop("skip"),
        ):
            invalid = copy.deepcopy(guide)
            edit(invalid)
            with self.assertRaises(ValueError):
                bee.validate_starts(self.bank, cards, invalid)

    @unittest.skipUnless(shutil.which("node"), "Node.js required for offline scheduling checks")
    def test_guided_visits(self):
        with tempfile.TemporaryDirectory() as directory:
            page = Path(directory) / "bee.html"
            bee.build_html(self.bank, page)
            subprocess.run(["node", Path(__file__).with_name("echo_spelling_visits.cjs"), page],
                           check=True, timeout=45)

    def test_offline_caller_has_the_same_words_and_sentence_keys(self):
        with tempfile.TemporaryDirectory() as directory:
            page = Path(directory) / "bee.html"
            bee.build_html(self.bank, page)
            html = page.read_text(encoding="utf-8")
            value = json.JSONDecoder().raw_decode(html.split("const levels=", 1)[1])[0]
            self.assertEqual(value, self.bank["levels"])
            contexts = json.JSONDecoder().raw_decode(html.split("const alternatives=", 1)[1])[0]
            self.assertEqual(contexts, self.bank["review_sentences"])
            quick = json.JSONDecoder().raw_decode(html.split("const quickOnly=", 1)[1])[0]
            library = {w for level in value for s in level["skills"] for w, _ in s["items"]}
            self.assertEqual(quick, {w: c for w, c in bee.quick_rows() if w not in library})
            self.assertEqual(len(quick), 12)
            self.assertEqual(library | set(quick), set(contexts))
            self.assertIn(bee.VISITS.read_text(encoding="utf-8"), html)
            self.assertIn(bee.CHECK_PANEL.read_text(encoding="utf-8"), html)
            self.assertIn(bee.LESSON_PANEL.read_text(encoding="utf-8"), html)
            self.assertIn(bee.START_PANEL.read_text(encoding="utf-8"), html)
            self.assertIn(bee.PRACTICE_PANEL.read_text(encoding="utf-8"), html)
            starts = json.JSONDecoder().raw_decode(html.split("const startingGuide=", 1)[1])[0]
            self.assertEqual(starts, bee.read_json(bee.STARTS))
            lessons = json.JSONDecoder().raw_decode(html.split("const lessonLibrary=", 1)[1])[0]
            self.assertEqual(lessons, bee.lesson_cards(self.bank, bee.read_json(bee.LESSONS), bee.read_json(bee.CHECKS)))
            checks = json.JSONDecoder().raw_decode(html.split("const checkLibrary=", 1)[1])[0]
            self.assertEqual(checks, bee.read_json(bee.CHECKS))
            practice = json.JSONDecoder().raw_decode(html.split("const practiceLibrary=", 1)[1])[0]
            self.assertEqual(practice, bee.practice_sets(self.bank, bee.check_cards(self.bank, checks), lessons))
            self.assertNotIn("/*GUIDED_VISITS*/", html)
            for term in ("fetch(", "localStorage", "<script src", "/*BANK*/null", "/*REVIEW*/null", "/*QUICK*/null"):
                self.assertNotIn(term, html)
            bee.build_html(self.bank, page, start_sentences=True)
            self.assertEqual(page.read_text(encoding="utf-8"),
                             html.replace('data-start="caller"', 'data-start="sentences"'))
            bee.build_html(self.bank, page, start_guide=True)
            self.assertEqual(page.read_text(encoding="utf-8"),
                             html.replace('data-start="caller"', 'data-start="guide"'))
            with self.assertRaisesRegex(ValueError, "one start screen"):
                bee.build_html(self.bank, page, start_guide=True, start_sentences=True)
            bee.build_html(self.bank, page, start_practice=True)
            self.assertEqual(page.read_text(encoding="utf-8"),
                             html.replace('data-start="caller"', 'data-start="practice"'))
            with self.assertRaisesRegex(ValueError, "separate HTML"):
                bee.build_html(self.bank, bee.TEMPLATE)
