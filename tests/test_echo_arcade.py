"""Keep longer-word arcade practice aligned with the course and apart from checks."""
import re
import unittest

from scripts import echo_course, echo_word_families


class LongerWordArcadeTests(unittest.TestCase):
    def test_reading_sets_and_field_reports(self):
        data = echo_course.GAME_DATA
        lessons = {row["id"] for row in echo_course.read_json(data / "course.json")["lessons"]}
        sets = echo_course.read_json(data.parent / "echo_valley_syllables.json")
        stories = {row["id"]: row for row in echo_course.read_json(data.parent / "echo_valley_stories.json")}
        blocked = echo_word_families.protected_words()
        blocked.update(
            re.sub(r"[\[\]]", "", item)
            for row in echo_course.read_json(data / "spelling_checks.json")
            for form in ("a", "b")
            for item in row[form]
        )
        practiced = set()
        linked = set()
        for group in sets:
            if "course_lesson" not in group:
                continue
            with self.subTest(route=group["id"]):
                lesson = group["course_lesson"]
                self.assertIn(lesson, lessons)
                self.assertNotIn(lesson, linked)
                self.assertTrue(group["cue"].strip())
                story = stories[group["application_story"]]
                self.assertEqual(len(story["sentences"]), 4)
                self.assertTrue(story.get("unit"))
                words = set()
                for parts in group["words"]:
                    self.assertEqual(len(parts), 2)
                    for part in parts:
                        self.assertEqual(len(part["letters"]), len(part["sounds"].split()))
                    word = "".join(letter for part in parts for letter in part["letters"])
                    self.assertNotIn(word, practiced | words | blocked)
                    self.assertFalse(any(root in word for root in echo_word_families.RESERVED))
                    words.add(word)
                self.assertEqual(len(words), 4)
                self.assertTrue(words & echo_course.tokens(" ".join(story["sentences"])))
                practiced.update(words)
                linked.add(lesson)
        self.assertEqual(linked, {"F089", "F090", "F093", "F094", "F095"})
