"""Tests for the coverage review. Counts describe the reviewed revision only."""
from collections import Counter
import re
import unittest

from scripts import echo_course_audit as audit


class PhonicsAuditTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.report = audit.analyze()
        cls.register = (audit.DOC / "lesson-audit.md").read_text(encoding="utf-8")

    def test_review_register(self):
        rows = re.findall(r"^\| (O\d{2}|L[A-Z]|F\d{3}) \| [^|]+ \| (Hold|Revise|Extend) \| ([^|]+) \|$",
                          self.register, re.MULTILINE)
        expected = ({f"F{i:03}" for i in range(1, 126)}
                    | {f"O{i:02}" for i in range(1, 13)}
                    | {"L" + x for x in "ABCDEFGHIJKLMNOPQRSTUVWXYZ"})
        self.assertEqual({r[0] for r in rows}, expected)
        self.assertEqual(len(rows), len(expected))
        self.assertEqual(Counter(r[1] for r in rows), {"Hold": 52, "Revise": 85, "Extend": 26})

    def test_roadmap_accounts_for_every_revision_and_extension_once(self):
        roadmap = (audit.DOC / "roadmap.md").read_text(encoding="utf-8")
        queue = roadmap.split("### Revision and extension register")[1].split("**First delivery.**")[0]
        rows = [s.split("|") for s in queue.splitlines() if re.match(r"^\| [1-8] · ", s)]
        self.assertEqual(len(rows), 8)
        drafted = set(self.report["focus"]["shared_play"]["cards"])
        self.assertEqual(drafted, set((rows[0][2] + rows[0][3]).split()) | {"O08"})
        first = self.report["focus"]["first_steps"]
        revised = set(first["letter_cards"] + first["word_cards"])
        self.assertEqual(revised, set((rows[1][2] + rows[1][3]).split()) | {"LC", "LK", "LQ"})
        cards = self.report["focus"]["consonants"]
        self.assertEqual(set(cards["lessons"]), set((rows[2][2] + rows[2][3]).split()))
        vowels = self.report["focus"]["vowels"]
        self.assertEqual(set(vowels["lessons"]), set((rows[3][2] + rows[3][3]).split()))
        alternatives = self.report["focus"]["alternatives"]
        self.assertEqual(set(alternatives["lessons"]), set((rows[4][2] + rows[4][3]).split()))
        syllables = self.report["focus"]["syllables"]
        self.assertEqual(set(syllables["lessons"]), set((rows[5][2] + rows[5][3]).split()))
        endings = self.report["focus"]["endings"]
        self.assertEqual(set(endings["lessons"]), set((rows[6][2] + rows[6][3]).split()))
        final = self.report["focus"]["derivation"]
        self.assertEqual(set(final["lessons"]), set((rows[7][2] + rows[7][3]).split()))
        coverage = self.report["coverage"]
        self.assertEqual(len(coverage["lesson_sources"]), 163)
        self.assertEqual(coverage["missing"] + coverage["unknown"], [])
        self.assertEqual(coverage["overlapping"], ["LC", "LK", "LQ", "O08"])
        for i, category in [(2, "Revise"), (3, "Extend")]:
            planned = [lesson for row in rows for lesson in row[i].split()]
            original = re.findall(r"^\| (\w+) \| [^|]+ \| " + category + r" \|", self.register, re.MULTILINE)
            self.assertCountEqual(planned, original)

    def test_derivation_holds_familiar_words_out_of_new_checks(self):
        cards = self.report["focus"]["derivation"]
        self.assertEqual((len(cards["cards"]), len(cards["prompts"])), (32, 128))
        self.assertEqual(cards["by_direction"], {"read.pair": 15, "spell.pair": 15, "read.compare": 14,
                         "spell.compare": 12, "spell.word": 2, "read.context": 3, "spell.context": 3})
        new, practice = map(set, (cards["independent"], cards["context_only"]))
        self.assertEqual((len(new), len(practice)), (116, 12))
        self.assertEqual(len(cards["report_targets"]), 24)
        self.assertLessEqual(set(cards["report_targets"]), new)
        self.assertFalse(cards["independent_in_prior_focus"])
        for pool in [cards["in_core"], cards["in_paired_checks"], *cards["in_earlier_pools"].values()]:
            self.assertFalse(new.intersection(pool))
        self.assertLessEqual({"irregular", "irresponsible", "illegal", "illogical"}, practice)
        self.assertFalse(cards["in_other_print_or_comparisons"])
        self.assertEqual(cards["family_links"]["injection"], "inject")
        self.assertNotIn("misery", cards["family_links"])

    def test_inflections_separate_familiar_contractions_and_original_bases(self):
        cards = self.report["focus"]["endings"]
        contexts = cards["context_only"]
        self.assertEqual((len(cards["cards"]), len(cards["prompts"]), len(contexts)), (29, 124, 16))
        self.assertEqual(len(set(cards["stems"].values())), 108)
        self.assertEqual(cards["by_direction"], {"read.pair": 13, "spell.pair": 19, "read.compare": 10,
                         "spell.compare": 4, "read.context": 4, "spell.context": 4})
        self.assertEqual(contexts["she's"], "she has")
        self.assertEqual(set(cards["in_core"]), {"she's", "they'll", "we've", "you'll"})
        self.assertFalse(cards["new_targets_in_prior_focus"])
        self.assertFalse(cards["in_other_print_or_comparisons"])
        for pool in cards["in_earlier_pools"].values():
            self.assertFalse(set(pool) - contexts.keys())
        self.assertEqual(cards["stems"]["cages"], "cage")
        self.assertIn("dip", cards["stems_in_core"])

    def test_longer_words_and_reports_keep_their_own_targets(self):
        cards = self.report["focus"]["syllables"]
        self.assertEqual((len(cards["cards"]), len(cards["prompts"]), len(cards["reports"])), (22, 88, 14))
        self.assertEqual(cards["by_direction"], {"read.pair": 12, "read.compare": 10,
                         "spell.pair": 8, "spell.word": 12, "spell.compare": 2})
        self.assertFalse(cards["prompts"].keys() & cards["reports"].keys())
        for key in ("in_core", "in_paired_checks", "all_in_instruction", "reports_in_core",
                    "reports_in_paired_checks", "in_first_steps", "in_play_print"):
            self.assertFalse(cards[key], key)
        for key in ("all_in_prior_focus", "all_in_earlier_pools"):
            self.assertFalse(any(cards[key].values()), key)
        self.assertIn("tunnel", cards["report_text_in_core"]["miner"])
        self.assertEqual(cards["compound_parts_in_core"]["backstroke"], ["back"])

    def test_alternating_vowels_context_and_family_reuse(self):
        cards = self.report["focus"]["alternatives"]
        self.assertEqual((len(cards["lessons"]), len(cards["cards"]), len(cards["prompts"])), (9, 35, 131))
        self.assertEqual({w: len(refs) for w, refs in cards["prompts"].items() if len(refs) > 1},
                         {"bow": 4, "read": 4, "perfect": 4})
        self.assertEqual(cards["later_in_instruction"], {})
        self.assertEqual(cards["in_other_print_or_comparisons"], {})
        self.assertEqual(cards["reserved_families"], {"great": [], "steak": [], "break": []})
        self.assertEqual(cards["by_direction"], {"read.pair": 6, "read.word": 16, "read.context": 3,
                                                 "read.compare": 5, "spell.compare": 6, "spell.word": 22})
        self.assertEqual([len(cards[k]) for k in ("in_core", "in_paired_checks", "in_play_print",
                                                  "in_first_steps", "in_instruction")], [48, 9, 3, 0, 31])
        self.assertEqual(len(cards["in_earlier_pools"]["other routes combined"]), 67)
        self.assertEqual(set(cards["in_consonants"]), {"cat", "weather"})
        self.assertEqual(set(cards["in_vowels"]), {"bread", "grow", "head", "snow"})
        self.assertEqual(cards["related_to_base"], {x + "s": x for x in "pair stair care scare bear wear".split()})
        self.assertEqual(cards["related_in_core"], {"stairs": "F084.A.read.0"})
        self.assertEqual(cards["retained_bases"], {"boys": "boy", "enjoying": "enjoy",
                                                   "annoyed": "annoy", "toys": "toy"})

    def test_vowel_positions_and_exposure(self):
        cards = self.report["focus"]["vowels"]
        self.assertEqual((len(cards["lessons"]), len(cards["cards"]), len(cards["prompts"])), (19, 49, 192))
        self.assertEqual({w: len(refs) for w, refs in cards["prompts"].items() if len(refs) > 1},
                         {"says": 2, "row": 4})
        self.assertEqual(cards["later_in_instruction"], {})
        self.assertEqual(cards["reserved_families"], {"great": [], "steak": [], "break": []})
        self.assertEqual(cards["invented_labels"], ["figh", "jight", "vight", "zigh"])
        self.assertEqual(cards["by_direction"], {"read.pair": 15, "read.word": 17, "read.context": 1,
                                                 "read.label": 1, "read.compare": 10, "spell.pair": 3,
                                                 "spell.compare": 6, "spell.word": 30})
        self.assertEqual([len(cards[k]) for k in ("in_core", "in_paired_checks", "in_play_print",
                                                  "in_first_steps", "in_consonants")], [58, 13, 5, 2, 0])
        self.assertEqual(len(cards["in_earlier_pools"]["other routes combined"]), 125)

    def test_consonant_later_words_and_comparisons_are_accounted_for(self):
        cards = self.report["focus"]["consonants"]
        self.assertEqual((len(cards["lessons"]), len(cards["cards"]), len(cards["prompts"])), (20, 76, 301))
        self.assertEqual([w for w, refs in cards["prompts"].items() if len(refs) > 1], ["wind"])
        self.assertEqual(len(cards["prompts"]["wind"]), 4)
        self.assertEqual({ref for ref in cards["in_own_instruction"] if ".B." in ref},
                         {"F040.wind.B.0", "F040.wind.B.1"})
        self.assertEqual(cards["by_direction"], {"read.pair": 62, "read.word": 13, "read.context": 1,
                                                  "spell.pair": 48, "spell.word": 27})
        self.assertEqual([len(cards[k]) for k in ("in_core", "in_paired_checks", "in_play_print",
                                                  "in_first_steps")], [88, 11, 12, 3])
        self.assertEqual(len(cards["in_earlier_pools"]["other routes combined"]), 177)
        self.assertIn("F028.open.A.1.isolate", cards["in_other_print_or_comparisons"]["plum"])

    def test_initial_reserve_is_clear_of_planned_instruction_and_play_print(self):
        first = self.report["focus"]["first_steps"]
        self.assertEqual(len(first["prompts"]), 64)
        self.assertEqual(first["in_play_print"], {})
        later = {w for w, ref in first["prompts"].items() if ".B." in ref}
        self.assertEqual(len(later), 32)
        self.assertFalse(later.intersection(first["in_first_instruction"]))
        self.assertEqual(len(first["in_core"]), 34)
        self.assertEqual(len(first["in_paired_checks"]), 10)
        self.assertEqual(len(first["in_earlier_pools"]["other routes combined"]), 46)
        self.assertIn("pat", first["in_core"])
        self.assertIn("sap", first["in_paired_checks"])

    def test_play_print_stays_separate_from_private_spoken_prompts(self):
        play = self.report["focus"]["shared_play"]
        self.assertEqual(len(play["cards"]), 12)
        self.assertEqual((play["invitations"], play["two_line_pages"], play["picture_choices"],
                          play["letter_boards"]), (128, 16, 8, 44))
        self.assertEqual(len(play["possible_print"]), 75)
        self.assertEqual(play["in_core"], {})
        self.assertEqual(play["in_paired_checks"], {})
        self.assertIn("O02.return.A.0.page", play["possible_print"]["head"])
        self.assertIn("O12.start.A.0.start", play["possible_print"]["cat"])
        self.assertIn("O12.start.A.0.target", play["possible_print"]["mat"])
        self.assertNotIn("fox", play["possible_print"])

    def test_overlap_uses_union(self):
        pools = dict(self.report["pools"])
        union = pools.pop("other routes combined")
        self.assertEqual(set(union["hits"]), set().union(*(p["hits"] for p in pools.values())))
        for pool in self.report["pools"].values():
            self.assertEqual(pool["total"], len(pool["hits"]))
            self.assertEqual(pool["total"], pool["A"] + pool["B"])
        self.assertEqual(audit.words("Kate's KATE’S cat cats yo-yo."), {"kate's", "cat", "cats", "yo-yo"})

    def test_focused_comparisons_preserve_the_original_pools(self):
        focus = self.report["focus"]
        self.assertEqual(focus["pattern_and_join_count"], 824)
        self.assertEqual(focus["pattern_and_join_in_card_text"], [])
        self.assertEqual(focus["pattern_and_join_in_core"]["napkin"], "F089.A.spell.0")
        locations = focus["pattern_and_join_locations"]
        self.assertEqual(focus["pattern_and_join_in_practice_sentences"], [])
        self.assertEqual(focus["still_observation_only"], [])
        self.assertEqual({w: data["core"] for w, data in locations.items() if data["core"]},
                         focus["pattern_and_join_in_core"])
        self.assertEqual(len(focus["pattern_and_join_in_core"]), 60)
        other = {word: ref for word, ref in focus["pattern_and_join_in_core"].items()
                 if locations[word]["focused"].startswith("F032.")}
        self.assertFalse(any(v["focused"].startswith("F034.") and w in {"age", "stage"}
                             for w, v in locations.items()))
        self.assertEqual(other, {"age": "F034.A.read.0", "stage": "F034.A.read.1"})
        self.assertEqual(focus["secondary_terms"], 168)
        self.assertEqual(focus["secondary_in_pilot_teaching"], [])
        self.assertEqual(set(focus["secondary_in_core"]), {"portable", "spectator", "television", "hydrology"})
        self.assertIn("F124.has", focus["core_in_card_text"]["has"])
        pools = dict(focus["pattern_and_join_in_earlier_pools"])
        self.assertEqual(set(pools.pop("other routes combined")), set().union(*pools.values()))

    def test_private_review_targets(self):
        review = self.report["focus"]["private_review_targets"]
        self.assertEqual(sum(len(v) for v in review.values()), 532)
        self.assertEqual(review["F087"]["F087.family.A.read.0"], ["comp", "o", "sition"])
        self.assertEqual(review["F096"]["F096.al.B.spell.0"], ["ment", "al", ""])

    def test_related_words_stay_visible_in_a_separate_inventory(self):
        focus = self.report["focus"]
        sources = focus["comparison_words"]
        self.assertEqual((len(sources), sum(map(len, sources.values()))), (276, 300))
        self.assertEqual(len(focus["shared_comparison_words"]), 24)
        self.assertIn("try", focus["shared_comparison_words"])
        self.assertEqual(sources["try"], {"F106.past.A.read.1": "tried", "F106.keepIng.A.spell.0": "trying"})
        self.assertEqual(sources["vie"], {"F106.ie.B.read.0": "vying"})
        self.assertEqual(sources["submit"]["F117.mit.A.spell.0"], "submission")
        self.assertEqual(len(focus["comparison_words_in_core"]), 47)

    def test_subject_transfers_are_distinct_from_initial_prompts(self):
        linked = self.report["focus"]["subject_visit_map"]
        self.assertEqual((len(linked), len({r["card"] for r in linked.values()})), (14, 14))
        visits = [form for route in linked.values() for form in route["forms"].values()]
        checks = {w for v in visits for items in v["check"].values() for w in items}
        transfer = {w for v in visits for w in [v["transfer_spelling"], *v["transfer_reading"], v["passage_term"]]}
        self.assertEqual((len(checks), len(transfer)), (96, 92))
        self.assertTrue(checks.isdisjoint(transfer))
        self.assertEqual(linked["F122.shift"]["forms"]["B"]["read_together"], ["solidity · solid"])
        self.assertEqual(linked["F122.shift"]["forms"]["B"]["transfer_reading"], ["practicality", "practical"])

    def test_earlier_family_and_memory_word_sources(self):
        focus = self.report["focus"]
        prior = focus["recall_also_in_applications"]
        self.assertEqual(len(prior), 6)
        self.assertEqual(prior["F075.through"], "F038.quiet.A.read")
        families = focus["reserved_family_locations"]
        self.assertEqual(set(families), {"break", "great", "steak"})
        self.assertIn("F052", families["great"]["cards"]["great"])
        self.assertIn("daybreak", families["break"]["core"])
        self.assertEqual(families["steak"]["applications"]["beefsteak"], "F077.steak.B.read")

    def test_baseline_findings(self):
        hashes = self.report["inputs"]
        if (hashes["course.json"], self.report["base_checks_sha256"]) != (
            "32c6bc091fcfbb7f11c2d9dc2e97fa231de3de0c8bde552214276ebe3a5556d9",
            "e268af54b828bda03506727bb796b8fa9a6683fbc20c16be50d3916c251d7e69",
        ):
            self.skipTest("New content revision. The published baseline is historical.")
        orders = self.report["B_in_earlier_practice"]
        self.assertEqual(orders["file"], {})
        self.assertEqual(orders["course.md suggested base sequence"], {"price": "F033.B.read.1"})
        self.assertEqual(self.report["same_word_in_contrast"], ["D31.A", "D31.B"])
        self.assertEqual(self.report["selected_literal_spellings"]["F073 aw"]["B"], [])
        self.assertEqual(len(self.report["selected_literal_spellings"]["F073 aw"]["A"]), 4)
