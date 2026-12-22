"""Keep longer-word arcade practice aligned with the course and apart from checks."""
import re
import unittest

from scripts import echo_course, echo_word_families


class LongerWordArcadeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        data = echo_course.GAME_DATA
        cls.lessons = {row["id"] for row in echo_course.read_json(data / "course.json")["lessons"]}
        cls.sets = echo_course.read_json(data.parent / "echo_valley_syllables.json")
        cls.stories = {row["id"]: row for row in echo_course.read_json(data.parent / "echo_valley_stories.json")}
        cls.blocked = echo_word_families.protected_words()
        cls.blocked.update(
            re.sub(r"[\[\]]", "", item)
            for row in echo_course.read_json(data / "spelling_checks.json")
            for form in ("a", "b")
            for item in row[form]
        )

    def test_reading_sets_and_field_reports(self):
        practiced = set()
        linked = set()
        for group in self.sets:
            if "course_lesson" not in group:
                continue
            with self.subTest(route=group["id"]):
                lesson = group["course_lesson"]
                self.assertIn(lesson, self.lessons)
                self.assertNotIn(lesson, linked)
                self.assertTrue(group["cue"].strip())
                story = self.stories[group["application_story"]]
                self.assertEqual(len(story["sentences"]), 4)
                self.assertTrue(story.get("unit"))
                words = set()
                for parts in group["words"]:
                    self.assertEqual(len(parts), 2)
                    for part in parts:
                        self.assertEqual(len(part["letters"]), len(part["sounds"].split()))
                    word = "".join(letter for part in parts for letter in part["letters"])
                    self.assertNotIn(word, practiced | words | self.blocked)
                    self.assertFalse(any(root in word for root in echo_word_families.RESERVED))
                    words.add(word)
                self.assertEqual(len(words), 4)
                self.assertTrue(words & echo_course.tokens(" ".join(story["sentences"])))
                practiced.update(words)
                linked.add(lesson)
        self.assertEqual(linked, {"F089", "F090", "F093", "F094", "F095"})

    def test_dictation_uses_fresh_words_and_masked_contexts(self):
        blocked = self.blocked.copy()
        blocked.update("".join(letter for part in parts for letter in part["letters"])
                       for group in self.sets for parts in group["words"])
        for story in self.stories.values():
            blocked.update(echo_course.tokens(" ".join(story["sentences"])))
        frames = {}
        for group in self.sets:
            if "course_lesson" not in group:
                continue
            with self.subTest(route=group["id"]):
                self.assertEqual(len(group["dictation"]), 4)
                self.assertTrue(group["spelling_cue"].strip())
                for row in group["dictation"]:
                    self.assertEqual(len(row["parts"]), 2)
                    self.assertTrue(all(re.fullmatch("[a-z]+", part) for part in row["parts"]))
                    word = "".join(row["parts"])
                    self.assertNotIn(word, blocked | frames.keys())
                    self.assertFalse(any(root in word for root in echo_word_families.RESERVED))
                    self.assertEqual(row["frame"].count("___"), 1)
                    frames[word] = row["frame"]
        self.assertEqual(len(frames), 20)
        for word, frame in frames.items():
            self.assertFalse(echo_course.tokens(frame) & frames.keys(), word)

    def test_workshop_words_follow_their_course_rule(self):
        sets = echo_course.read_json(echo_course.GAME_DATA.parent / "echo_valley_workshop.json")
        expected = {"F104": {"double", "keep"}, "F105": {"drop-e", "keep"},
                    "F106": {"y-to-i", "keep"}, "F110": {"prefix"}}
        self.assertEqual({row["course_lesson"] for row in sets}, set(expected))
        self.assertEqual(len({row["id"] for row in sets}), len(sets))
        previous = {"".join(letter for part in parts for letter in part["letters"])
                    for group in self.sets for parts in group["words"]}
        previous.update("".join(item["parts"]) for group in self.sets for item in group.get("dictation", []))
        targets = set()
        for row in sets:
            self.assertIn(row["course_lesson"], self.lessons)
            self.assertEqual(len(row["items"]), 4)
            self.assertEqual({item["change"] for item in row["items"]}, expected[row["course_lesson"]])
            for item in row["items"]:
                with self.subTest(word=item["word"]):
                    base, affix, change = (item[key] for key in ("base", "affix", "change"))
                    self.assertNotIn(base, self.blocked)
                    self.assertNotIn(item["word"], self.blocked | previous | targets)
                    self.assertFalse(any(root in item["word"] for root in echo_word_families.RESERVED))
                    if change == "prefix":
                        built = affix + base
                    elif change == "double":
                        self.assertRegex(base, r"[aeiou][^aeiouwxy]$")
                        built = base + base[-1] + affix
                    elif change == "drop-e":
                        self.assertTrue(base.endswith("e") and affix[0] in "aeiou")
                        built = base[:-1] + affix
                    elif change == "y-to-i":
                        self.assertRegex(base, r"[^aeiou]y$")
                        self.assertEqual(affix, "ed")
                        built = base[:-1] + "i" + affix
                    else:
                        self.assertEqual(change, "keep")
                        built = base + affix
                    self.assertEqual(item["word"], built)
                    self.assertEqual(item["frame"].count("___"), 1)
                    self.assertTrue(item["explain"].strip())
                    targets.add(built)
        self.assertEqual(len(targets), 16)
        for row in sets:
            for item in row["items"]:
                self.assertFalse(targets & echo_course.tokens(item["frame"] + " " + row["hint"]))

    def test_context_choices_use_distinct_practice_families(self):
        root = echo_course.GAME_DATA.parent
        sets = echo_course.read_json(root / "echo_valley_word_choices.json")
        self.assertEqual({row["course_lesson"] for row in sets}, {"F114", "F115", "F116", "F117"})
        self.assertEqual(len({row["id"] for row in sets}), len(sets))
        blocked = self.blocked.copy()
        for group in self.sets:
            blocked.update("".join(letter for part in parts for letter in part["letters"])
                           for parts in group["words"])
            blocked.update("".join(row["parts"]) for row in group.get("dictation", []))
        for story in self.stories.values():
            blocked.update(echo_course.tokens(" ".join(story["sentences"])))
        for group in echo_course.read_json(root / "echo_valley_workshop.json"):
            blocked.update(word for item in group["items"] for word in (item["base"], item["word"]))

        exposed = set()
        for group in sets:
            self.assertIn(group["course_lesson"], self.lessons)
            self.assertEqual(len(group["items"]), 4)
            for item in group["items"]:
                with self.subTest(word=item["answer"]):
                    choices = set(item["choices"])
                    self.assertEqual(len(choices), 3)
                    self.assertIn(item["answer"], choices)
                    self.assertTrue(all(re.fullmatch("[a-z]+", word) for word in choices))
                    self.assertFalse(choices & (blocked | exposed))
                    self.assertTrue(item["hint"].strip() and item["explain"].strip())
                    self.assertEqual(item["frame"].count("___"), 1)
                    self.assertFalse(choices & echo_course.tokens(item["frame"] + " " + item["hint"]))
                    exposed.update(choices)
        self.assertEqual(len(exposed), 48)
        for group in sets:
            for item in group["items"]:
                self.assertFalse((exposed - set(item["choices"])) & echo_course.tokens(
                    " ".join(item[key] for key in ("frame", "hint", "explain"))))

    def test_subject_spelling_uses_fresh_exact_words_and_separate_prompts(self):
        sets = echo_course.read_json(echo_course.GAME_DATA.parent / "echo_valley_subject_spelling.json")
        lessons = {story["course_lesson"] for story in self.stories.values() if "meaning_term" in story}
        self.assertEqual({course["course_lesson"] for course in sets}, lessons)
        self.assertEqual(len({course["id"] for course in sets}), 4)
        visible = set().union(*(echo_course.tokens(" ".join(story["sentences"])) for story in self.stories.values()))
        previous = {"".join(item["parts"]) for group in self.sets for item in group.get("dictation", [])}
        held = self.blocked | visible | previous
        targets = set()
        for course in sets:
            self.assertEqual(len(course["dictation"]), 3)
            for item in course["dictation"]:
                word = "".join(item["parts"])
                with self.subTest(word=word):
                    self.assertGreaterEqual(len(item["parts"]), 2)
                    self.assertTrue(all(re.fullmatch("[a-z]+", part) for part in item["parts"]))
                    self.assertNotIn(word, held | targets)
                    self.assertFalse(any(root in word for root in echo_word_families.RESERVED))
                    self.assertEqual(item["frame"].count("___"), 1)
                    self.assertTrue(item["explain"].strip())
                    targets.add(word)
        for course in sets:
            for item in course["dictation"]:
                self.assertFalse(targets & echo_course.tokens(item["frame"] + " " + course["spelling_cue"]))

    def test_subject_reports_pair_a_meaning_with_a_supported_line(self):
        reports = [story for story in self.stories.values() if "meaning_term" in story]
        self.assertEqual({row["course_lesson"] for row in reports}, {"F120", "F121", "F122", "F123"})
        by_id = {row["id"]: row for row in reports}
        primary = {row["id"] for row in reports if "follow_up_for" not in row}
        follow_ups = [row for row in reports if "follow_up_for" in row]
        self.assertEqual(len(primary), 4)
        self.assertEqual(len(follow_ups), len(primary))
        self.assertEqual({row["follow_up_for"] for row in follow_ups}, primary)
        for extra in follow_ups:
            original = by_id[extra["follow_up_for"]]
            with self.subTest(follow_up=extra["id"]):
                self.assertEqual(extra["course_lesson"], original["course_lesson"])
                self.assertEqual(extra["meaning_term"], original["meaning_term"])
                self.assertFalse(set(extra["sentences"]) & set(original["sentences"]))
                self.assertNotEqual(extra["questions"][0]["evidence"], original["questions"][0]["evidence"])
                self.assertNotEqual(extra["questions"][0]["answer"], original["questions"][0]["answer"])
        for story in reports:
            with self.subTest(report=story["id"]):
                self.assertIn(story["course_lesson"], self.lessons)
                self.assertNotIn(story["meaning_term"], self.blocked)
                self.assertEqual(len(story["sentences"]), 4)
                self.assertIn(story["meaning_term"], echo_course.tokens(" ".join(story["sentences"])))
                self.assertEqual(len(story["questions"]), 1)
                question = story["questions"][0]
                clue = question["clue"]
                self.assertEqual(len(set(question["choices"])), 3)
                self.assertIn(question["answer"], question["choices"])
                self.assertEqual(len(set(clue["options"])), 3)
                self.assertLessEqual(set(clue["options"]), set(range(len(story["sentences"]))))
                self.assertIn(question["evidence"], clue["options"])
                self.assertTrue(clue["explain"].strip())
