import copy
import json
import re
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from scripts import echo_course


class EchoCourseTests(unittest.TestCase):
    def setUp(self):
        self.course = echo_course.read_json(echo_course.DOC / "course.json")
        self.checks = echo_course.read_json(echo_course.DOC / "checks.json")

    def test_derivation_keys_and_sentence_disclosure(self):
        section = self.checks["focus"]["derivation"]
        roots = echo_course.MIXED_GROUPS["F077.families"].split()
        echo_course.validate_derivation(section, roots, set())
        for key, changes, error in [
                ("F110.join", {"part": ["", "miss", "tate"]}, "reviewed spelling"),
                ("F112.il", {"link": "egible"}, "family key"),
                ("F112.look", {"link": "let"}, "family key"),
                ("F113.inter", {"gloss": "interschool"}, "meaning key"),
                ("F115.able", {"line": "Is the [drinkable] water safe?"}, "plain sentence"),
                ("F116.ion", {"part": ["injec", "tion", ""]}, "reviewed spelling"),
                ("F116.apply", {"line": "We studied refraction."}, "plain sentence"),
                ("F119.plural", {"line": "The lectures mention refraction."}, "disclosed another"),
                ("F119.past", {"word": "capture"}, "reviewed spelling")]:
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, error):
                changed = copy.deepcopy(section)
                changed["cards"][key]["forms"]["A"][0].update(changes)
                echo_course.validate_derivation(changed, roots, set())
        for key in ("F112.bridge", "F119.rhythm", "F119.family"):
            changed = copy.deepcopy(section)
            changed["cards"][key]["modes"]["spell"] = "pair"
            with self.assertRaisesRegex(ValueError, "directions"):
                echo_course.validate_derivation(changed, roots, set())

    def test_endings_and_expansion_keys(self):
        section = self.checks["focus"]["endings"]
        roots = echo_course.MIXED_GROUPS["F077.families"].split()
        echo_course.validate_endings(section, roots, set())
        for key, edit, error in [
                ("F097.nouns", {"sound": "/z/"}, "base and ending"),
                ("F099.finalE", {"stem": "cag", "part": ["cag", "es", ""]}, "base and ending"),
                ("F102.afterD", {"sound": "/d/"}, "base and ending"),
                ("F104.double", {"stem": "tagg"}, "consonant choice"),
                ("F104.x", {"change": "Double"}, "consonant choice"),
                ("F108.meaning", {"full": "he has"}, "contraction expansion"),
                ("F108.not", {"omitted": "no"}, "contraction expansion"),
                ("F108.have", {"line": "By now we've seen what she’s done."}, "disclosed"),
                ("F101.voice", {"line": "A door [banged] shut."}, "unmarked"),
                ("F097.nouns", {"line": "The bunks hold quilts."}, "disclosed"),
                ("F099.review", {"line": "A dancer stomps then stops to reel."}, "disclosed")]:
            with self.subTest(key=key):
                bank = copy.deepcopy(section)
                bank["cards"][key]["forms"]["A"][0].update(edit)
                with self.assertRaisesRegex(ValueError, error):
                    echo_course.validate_endings(bank, roots, set())
        for key in ("F099.review", "F099.dictate", "F102.review", "F102.dictate"):
            for form in section["cards"][key]["forms"].values():
                self.assertEqual(len({item["sound"] for item in form}), 3)
            bank = copy.deepcopy(section)
            bank["cards"][key]["forms"]["B"].pop()
            with self.assertRaisesRegex(ValueError, "form"):
                echo_course.validate_endings(bank, roots, set())

    def test_syllable_forms_and_report_guardrails(self):
        section = self.checks["focus"]["syllables"]
        roots = echo_course.MIXED_GROUPS["F077.families"].split()
        echo_course.validate_syllables(section, roots, set())
        for key, edit, error in [
                ("F088.closed", {"part": ["f", "lat", "bed"]}, "reviewed spelling"),
                ("F092.ia", {"cue": "a bias about a vial"}, "cue disclosure"),
                ("F095.double", {"word": "bridal", "cue": "a bridal shop"}, "reviewed spelling")]:
            with self.subTest(key=key):
                bank = copy.deepcopy(section)
                bank["cards"][key]["forms"]["A"][0].update(edit)
                with self.assertRaisesRegex(ValueError, error):
                    echo_course.validate_syllables(bank, roots, set())
        for edit, error in [({"word": "miner"}, "transfer word"),
                            ({"line": "The [sandbank] appeared. It was dry."}, "plain report"),
                            ({"key": "a handbell"}, "report disclosure")]:
            bank = copy.deepcopy(section)
            bank["reports"]["F088"]["A"].update(edit)
            with self.assertRaisesRegex(ValueError, error):
                echo_course.validate_syllables(bank, roots, set())
        bank = copy.deepcopy(section)
        bank["lessons"]["F094"]["line"] = "A carver at work."
        with self.assertRaisesRegex(ValueError, "prompt in instruction"):
            echo_course.validate_syllables(bank, roots, set())

    def validate_alternatives(self, bank):
        roots = echo_course.MIXED_GROUPS["F077.families"].split()
        echo_course.validate_alternatives(bank, roots, set())

    def test_alternatives_preserve_meanings_and_features(self):
        for key, edit, error in [
                ("F070.retained", {"base": "to"}, "retained base"),
                ("F070.place", {"explain": "At the end of the base."}, "position clue"),
                ("F072.bow", {"meaning": "ribbon knot · vowel in snow"}, "context key"),
                ("F076.read", {"cue": "I read it.", "line": "I read it."}, "context key"),
                ("F081.perfect", {"meaning": "action · stronger second beat"}, "context key"),
                ("F082.erIr", {"part": ["g", "e", "rm"]}, "reviewed spelling"),
                ("F084.air", {"related": {"word": "bears", "cue": "two bears"}}, "related spelling"),
                ("F084.are", {"related": {"word": "cares", "cue": "she cares for a girl"}}, "later word"),
                ("F084.ear", {"cue": "the bear and a cowbell"}, "later word")]:
            with self.subTest(key=key):
                bank = copy.deepcopy(self.checks["focus"]["alternatives"])
                bank["cards"][key]["forms"]["A"][0].update(edit)
                with self.assertRaisesRegex(ValueError, error):
                    self.validate_alternatives(bank)

    def test_alternatives_keep_transfer_and_local_speech_separate(self):
        for text, error in [("steaks", "Reserved ea"), ("convoy", "later word"), ("wears", "relative")]:
            with self.subTest(text=text):
                bank = copy.deepcopy(self.checks["focus"]["alternatives"])
                bank["lessons"]["F076"]["line"] += " " + text
                with self.assertRaisesRegex(ValueError, error):
                    self.validate_alternatives(bank)
        for key in ("F072.bow", "F076.read", "F081.perfect"):
            bank = copy.deepcopy(self.checks["focus"]["alternatives"])
            bank["cards"][key]["modes"]["spell"] = "pair"
            with self.assertRaisesRegex(ValueError, "directions"):
                self.validate_alternatives(bank)
        bank = copy.deepcopy(self.checks["focus"]["alternatives"])
        bank["cards"]["F078.afterW"]["fields"]["spell"] = ["Vowel letter", "Other letters"]
        with self.assertRaisesRegex(ValueError, "written r"):
            self.validate_alternatives(bank)

    def validate_vowel_section(self, bank, labels=()):
        roots = echo_course.MIXED_GROUPS["F077.families"].split()
        echo_course.validate_vowels(bank, roots, set(labels))

    def test_vowels_preserve_families_forms_and_invented_labels(self):
        bank = self.checks["focus"]["vowels"]
        self.validate_vowel_section(bank)
        cards = bank["cards"]
        self.assertEqual(len(cards), 49)
        self.assertEqual(cards["F058.sign"]["modes"], {"read": "label"})
        self.assertEqual(cards["F045.meaning"]["after"], "F045.switch")
        self.assertEqual(cards["F044.short"]["after"], "F044.long")
        with self.assertRaisesRegex(ValueError, "earlier invented"):
            self.validate_vowel_section(bank, ["figh"])
        for word, message in [("steakhouse", "Reserved ea family"), ("greatest", "Reserved ea family"),
                              ("breakfast", "Reserved ea family"), ("lime", "later word in teaching")]:
            sample = copy.deepcopy(bank)
            sample["lessons"]["F054"]["transfer"] += " Try " + word + "."
            with self.assertRaisesRegex(ValueError, message):
                self.validate_vowel_section(sample)

    def test_vowels_reject_invalid_comparisons_and_helper_keys(self):
        for key, update, error in [
                ("F043.switch", {"word": "map", "cue": "a map", "part": ["m", "a", "p"]}, "minimal pair"),
                ("F044.short", {"explain": "The vowel is long."}, "short i exception"),
                ("F049.suffix", {"base": "noticing"}, "base"),
                ("F050.choice", {"word": "pay", "cue": "pay a bill", "part": ["p", "ay", ""]}, "mixed"),
                ("F057.medial", {"word": "cereal", "cue": "some cereal", "part": ["cer", "e", "al"]}, "word frame"),
                ("F058.sign", {"meaning": "An ordinary word"}, "label"),
                ("F062.row", {"meaning": "an argument · rhymes with cow"}, "meaning"),
                ("F065.ue", {"part": ["b", "ue", ""]}, "focus spelling")]:
            with self.subTest(key=key):
                bank = copy.deepcopy(self.checks["focus"]["vowels"])
                bank["cards"][key]["forms"]["A"][0].update(update)
                with self.assertRaisesRegex(ValueError, error):
                    self.validate_vowel_section(bank)

    def test_vowel_directions_and_earlier_reading_requirement(self):
        for key, field, value, error in [
                ("F043.jobs", "modes", {"read": "pair"}, "directions"),
                ("F045.meaning", "after", "F045.long", "reading link"),
                ("F053.choice", "fields", {"read": ["Letter", "Meaning"]}, "observations"),
                ("F062.row", "modes", {"read": "context", "spell": "pair"}, "directions")]:
            with self.subTest(key=key):
                bank = copy.deepcopy(self.checks["focus"]["vowels"])
                bank["cards"][key][field] = value
                with self.assertRaisesRegex(ValueError, error):
                    self.validate_vowel_section(bank)

    def test_consonant_inventory_and_boundaries(self):
        bank = self.checks["focus"]["consonants"]
        echo_course.validate_consonants(bank)
        cards = bank["cards"]
        self.assertEqual(len(cards["F025.squ"]["loci"]), 3)
        self.assertEqual(len(cards["F025.thr"]["loci"]), 2)
        self.assertEqual(cards["F040.wind"]["modes"], {"read": "context"})
        self.assertEqual(cards["F029.c"]["modes"], {"read": "word", "spell": "pair"})
        self.assertEqual(cards["F017.end"]["modes"], {"read": "pair", "spell": "word"})
        self.assertTrue(all(len(c["forms"][f]) == 2 for c in cards.values() for f in "AB"))
        del cards["F027.pt"]
        with self.assertRaisesRegex(ValueError, "Consonant features"):
            echo_course.validate_consonants(bank)

    def test_consonant_rejects_unmatched_features(self):
        for key, change, reason in [
                ("F040.wind", {"meaning": "turn · rhymes with lined"}, "meaning"),
                ("F028.open", {"isolate": ["plug", "best"]}, "isolated comparisons"),
                ("F014.start", {"part": ["t", "h", "in"]}, "private target"),
                ("F021.onk", {"word": "bonnet", "cue": "a bonnet"}, "private target"),
                ("F033.i", {"word": "curl", "cue": "a curl", "part": ["", "c", "url"]}, "private target"),
                ("F026.lk", {"word": "walk", "cue": "walk now"}, "private target"),
                ("F018.wh", {"word": "whole", "cue": "whole apple"}, "private target"),
                ("F027.pt", {"cue": "spelling cue"}, "cue")]:
            with self.subTest(key=key):
                bank = copy.deepcopy(self.checks["focus"]["consonants"])
                bank["cards"][key]["forms"]["A"][0].update(change)
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate_consonants(bank)

    def test_consonant_limits_and_reserve(self):
        for key, attr, value, reason in [
                ("F025.thr", "loci", ["First in group", "Second in group", "Third in group"], "positions"),
                ("F035.gn", "modes", {"read": "pair", "spell": "pair"}, "directions"),
                ("F040.wind", "modes", {"read": "context", "spell": "word"}, "directions")]:
            with self.subTest(key=key):
                bank = copy.deepcopy(self.checks["focus"]["consonants"])
                bank["cards"][key][attr] = value
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate_consonants(bank)
        bank = copy.deepcopy(self.checks["focus"]["consonants"])
        bank["lessons"]["F021"]["line"] = "Yank the rope."
        with self.assertRaisesRegex(ValueError, "later word"):
            echo_course.validate_consonants(bank)

    def test_first_steps_preserve_the_later_pair(self):
        steps = self.checks["focus"]["first_steps"]
        echo_course.validate_first_steps(steps)
        self.assertEqual(set(steps["letters"]), set(self.checks["letters"]))
        self.assertEqual(len(steps["words"]), 8)
        card = steps["words"]["F001"]
        self.assertEqual({ch for form in card["forms"].values()
                          for word in form["read"] + [x["word"] for x in form["spell"]] for ch in word},
                         set("mastipn"))
        card["model"] += " Now sit."
        with self.assertRaisesRegex(ValueError, "keep later words"):
            echo_course.validate_first_steps(steps)

    def test_first_steps_reject_early_load_and_frame_changes(self):
        for key, word, reason in [
                ("F001", "ran", "first seven"), ("F001", "tan", "reused word"),
                ("F002", "rim", "target vowel"), ("F003", "fix", "plain frame"),
                ("F006", "get", "plain frame"), ("F008", "quite", "initial qu"),
                ("F010", "yoke", "initial y")]:
            with self.subTest(key=key, word=word):
                steps = copy.deepcopy(self.checks["focus"]["first_steps"])
                steps["words"][key]["forms"]["A"]["read"][0] = word
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate_first_steps(steps)

    def test_letter_examples_and_case_guidance(self):
        for key, field, error in [("LX", "anchors", ["box", "exit"]), ("LQ", "anchors", ["qat", "quit"]),
                                  ("LM", "foils", "mm"), ("LA", "upper", "")]:
            with self.subTest(key=key):
                steps = copy.deepcopy(self.checks["focus"]["first_steps"])
                steps["letters"][key][field] = error
                with self.assertRaisesRegex(ValueError, key):
                    echo_course.validate_first_steps(steps)

    def test_shared_play_inventory_and_held_position_prompts(self):
        focus = self.checks["focus"]
        cards = focus["play_cards"]
        self.assertEqual({k.split(".")[0] for k in cards}, set(self.checks["oral"]))
        self.assertEqual(len(cards), 32)
        self.assertEqual(sum(len(form) for card in cards.values() for form in card["forms"].values()), 128)
        for key in ("O08.last", "O08.middle"):
            for letter in "AB":
                self.assertEqual(cards[key]["forms"][letter], [
                    {"ask": p["word"], "note": p["cue"]} for p in focus["routes"][key]["forms"][letter]["play"]
                ])
        del cards["O11.remove"]
        with self.assertRaisesRegex(ValueError, "Play card inventory"):
            echo_course.validate_play(focus)

    def test_reject_mixed_play_invitations_and_answer_leaks(self):
        for key, field, invalid, reason in [
            ("O01.order", "score", 1, "unexpected play field"),
            ("O02.return", "lines", ["One line only."], "two printed lines"),
            ("O03.three", "units", ["I", "jump"], "unit count"),
            ("O04.joinThree", "units", ["ba", "na", "na"], "spoken chunks"),
            ("O05.choose", "match", 1, "picture key"),
            ("O05.make", "pictures", [], "unexpected play field"),
            ("O06.cluster", "units", ["s", "nap"], "onset"),
            ("O07.match", "anchor", "leaf", "picture key"),
            ("O07.first", "pictures", [], "unexpected play field"),
            ("O08.last", "ask", "Middle sound in bus?", "original position"),
            ("O09.cluster", "units", ["f", "short a", "g"], "unit count"),
            ("O10.three", "tiles", ["f", "i", "n"], "sound sequence"),
            ("O11.remove", "tiles", ["s", "m", "i", "l", "e"], "tile set"),
            ("O12.start", "tiles", ["s", "a", "t"], "change prompt"),
        ]:
            with self.subTest(key=key, field=field):
                focus = copy.deepcopy(self.checks["focus"])
                focus["play_cards"][key]["forms"]["A"][0][field] = invalid
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate_play(focus)

    def test_play_form_balance_and_direction(self):
        focus = self.checks["focus"]
        cards = focus["play_cards"]
        examples = [
            ("O09.three", "O09.three", "B", "change one sound"),
            ("O11.add", "O11.remove", "A", "change direction"),
            ("O12.middle", "O12.end", "B", "substitution position"),
            ("O01.detail", "O01.detail", "A", "repeated play invitation"),
        ]
        for target, source, letter, reason in examples:
            with self.subTest(target=target):
                test = copy.deepcopy(focus)
                test["play_cards"][target]["forms"]["A"][1] = cards[source]["forms"][letter][0]
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate_play(test)

    def test_inventory_and_public_map(self):
        echo_course.validate(self.course, self.checks)
        table = (echo_course.DOC / "phonics-coverage.md").read_text(encoding="utf-8")
        for key in self.course["groups"]:
            rows = [line for line in table.splitlines() if f"| {key} · " in line]
            self.assertEqual(len(rows), 1, key)
            ids = [x["id"] for x in self.course["lessons"] if x["group"] == key]
            self.assertEqual(re.findall(r"F[0-9]{3}", rows[0]), ids)

    def test_each_target_has_both_forms(self):
        del self.checks["words"]["F089"]["B"]
        with self.assertRaisesRegex(ValueError, "F089"):
            echo_course.validate(self.course, self.checks)

    def test_focus_inventory_and_prior_decisions(self):
        focus = self.checks["focus"]
        parents = {k.split(".")[0] for k in focus["routes"]}
        self.assertEqual((len(parents), len(focus["routes"]), len(focus["review_only"])), (52, 219, 0))
        self.assertTrue(parents.isdisjoint(focus["review_only"]))
        focus["review_only"].append("F121")
        with self.assertRaisesRegex(ValueError, "Unresolved audit decisions"):
            echo_course.validate(self.course, self.checks)

    def test_reject_mismatched_focus_checks(self):
        cases = [
            ("O08.last", "play", "word", "Middle sound in bed?", "position"),
            ("LC.c", "spell", "example", "kid", "word context"),
            ("LQ.qu", "read", "word", "q", "changed mapping"),
            ("F016.initial", "read", "word", "fish", "feature mismatch"),
            ("F073.aw", "read", "word", "haul", "feature mismatch"),
            ("F073.aw", "read", "word", "flaw", "reused target"),
            ("F007.e", "read", "word", "sad", "feature mismatch"),
            ("F009.voiced", "read", "word", "extra", "feature mismatch"),
            ("F009.initial", "read", "word", "xray", "application word"),
            ("F024.tw", "read", "word", "swan", "feature mismatch"),
            ("F024.sc", "read", "word", "scene", "feature mismatch"),
            ("F030.kTeam", "read", "word", "mask", "feature mismatch"),
            ("F030.kConsonant", "read", "word", "beak", "feature mismatch"),
            ("F031.chConsonant", "read", "word", "scratch", "feature mismatch"),
            ("F032.geVowel", "read", "word", "badge", "feature mismatch"),
            ("F034.soft", "read", "word", "geese", "feature mismatch"),
            ("F036.gn", "read", "word", "castle", "feature mismatch"),
            ("F037.sh", "read", "word", "chime", "feature mismatch"),
            ("F038.igh", "read", "word", "laugh", "feature mismatch"),
            ("F039.voiced", "read", "word", "version", "feature mismatch"),
            ("F041.all", "read", "word", "poll", "feature mismatch"),
            ("F042.firstO", "read", "word", "menu", "feature mismatch"),
            ("F048.s", "read", "word", "wise", "feature mismatch"),
            ("F052.eigh", "read", "word", "height", "application word"),
            ("F055.y", "read", "word", "money", "feature mismatch"),
            ("F055.ey", "read", "word", "prey", "feature mismatch"),
            ("F056.ie", "read", "word", "friend", "feature mismatch"),
            ("F056.ie", "read", "word", "pierce", "feature mismatch"),
            ("F059.y", "read", "word", "penny", "feature mismatch"),
            ("F063.oe", "read", "word", "goes", "application word"),
            ("F067.ui", "read", "word", "build", "application word"),
            ("F074.w", "read", "word", "quack", "feature mismatch"),
            ("F075.though", "read", "word", "through", "different word"),
            ("F079.ore", "read", "word", "floor", "feature mismatch"),
            ("F080.wor", "read", "word", "worn", "application word"),
            ("F083.ur", "read", "word", "early", "feature mismatch"),
            ("F085.eer", "read", "word", "sincere", "application word"),
            ("F086.ure", "read", "word", "picture", "application word"),
            ("F087.initialA", "read", "word", "apple", "feature mismatch"),
            ("F096.el", "read", "word", "table", "feature mismatch"),
            ("F103.compare", "read", "word", "builder", "feature mismatch"),
            ("F105.softC", "read", "word", "manageable", "application word"),
            ("F106.past", "read", "word", "played", "feature mismatch"),
            ("F107.final", "read", "word", "listening", "feature mismatch"),
            ("F111.pre", "read", "word", "pretend", "feature mismatch"),
            ("F114.fulLy", "read", "word", "evenly", "feature mismatch"),
            ("F117.doubleS", "read", "word", "omission", "feature mismatch"),
            ("F118.cial", "read", "word", "essential", "feature mismatch"),
            ("F089.join", "read", "parts", ["sun", "set"], "parts"),
            ("F109.one", "meaning", "options", ["bike's"] * 3, "choices"),
            ("F109.one", "meaning", "answer", "birds'", "answer"),
            ("F124.said", "read", "word", "some", "different word"),
        ]
        for key, direction, field, invalid, error in cases:
            with self.subTest(key=key, field=field):
                focus = copy.deepcopy(self.checks["focus"])
                focus["routes"][key]["forms"]["A"][direction][-1][field] = invalid
                with self.assertRaisesRegex(ValueError, error):
                    known = {code for group in ("words", "letters", "oral") for code in self.checks[group]}
                    echo_course.validate_focus(focus, known, self.checks["words"])

    def test_keep_observation_cards_available_and_separate(self):
        cards = self.checks["focus"]["review_cards"]
        card = cards.pop("F120")
        with self.assertRaisesRegex(ValueError, "Missing observation card"):
            echo_course.validate(self.course, self.checks)
        cards["F120"] = card
        card["teach"] += " Use transport."
        with self.assertRaisesRegex(ValueError, "F120 observation card leaks"):
            echo_course.validate(self.course, self.checks)

    def test_mixed_visits_preserve_pattern_and_word_practice_contracts(self):
        focus = self.checks["focus"]
        grouped = echo_course.validate_mixed(focus["mixed"])
        self.assertEqual(len(grouped), 173)
        for key in grouped:
            kind = "application" if key in echo_course.APPLICATION_WORDS else "pattern"
            self.assertEqual(focus["routes"][key]["kind"], kind, key)
        self.assertEqual(len(focus["review_cards"]), 42)
        for key, wrong in [("F007.all", "F007.i"), ("F030.end", "F030.icking"),
                           ("F032.end", "F031.tch")]:
            with self.subTest(key=key):
                test = copy.deepcopy(focus["mixed"])
                test[key]["A"][0] = wrong
                with self.assertRaisesRegex(ValueError, "mixed membership"):
                    echo_course.validate_mixed(test)

    def test_keep_context_complete_and_link_the_specific_ending(self):
        routes = self.checks["focus"]["routes"]
        route = routes["F039.ture"]
        route["related"] = "F039"
        with self.assertRaisesRegex(ValueError, "related lesson"):
            echo_course.validate(self.course, self.checks)
        route["related"] = "F119"
        item = routes["F048.roles"]["forms"]["A"]["read"][0]
        original = item["lines"]
        for bad in [original[:1], [original[0]] * 2, [original[0], "Read the map."]]:
            item["lines"] = bad
            with self.assertRaisesRegex(ValueError, "learner context"):
                echo_course.validate(self.course, self.checks)
        item["lines"] = original
        routes["F034.soft"]["forms"]["B"]["read"][0]["lines"] = ["A private key"]
        with self.assertRaisesRegex(ValueError, "unexpected learner context"):
            echo_course.validate(self.course, self.checks)

    def test_reserved_base_and_models_must_keep_each_other_hidden(self):
        for part in ("teach", "transfer", "base"):
            with self.subTest(part=part):
                entry = self.checks["focus"]["routes"]["F077.steak"]
                original = copy.deepcopy(entry)
                if part == "base":
                    first, later = entry["forms"]["A"], entry["forms"]["B"]
                    first["spell"], later["spell"] = later["spell"], first["spell"]
                else:
                    entry[part] += " Give a daybreak example."
                with self.assertRaisesRegex(ValueError, "reserved family"):
                    echo_course.validate(self.course, self.checks)
                self.checks["focus"]["routes"]["F077.steak"] = original

    def test_missing_family_and_recall_prompts_report_the_route(self):
        for key in ["F077.break", "F075.laugh"]:
            with self.subTest(key=key):
                bank = copy.deepcopy(self.checks)
                bank["focus"]["routes"][key]["forms"]["A"]["spell"].clear()
                with self.assertRaisesRegex(ValueError, key + " prompt count"):
                    echo_course.validate(self.course, bank)

    def test_context_and_recall_are_separate_from_mixed_checks(self):
        focus = self.checks["focus"]
        survey = focus["routes"]["F052.ey"]["forms"]["A"]["read"][0]["lines"]
        last = survey.pop()
        with self.assertRaisesRegex(ValueError, "learner context"):
            echo_course.validate(self.course, self.checks)
        survey.append(last)
        forms = focus["routes"]["F075.bough"]["forms"]
        forms["B"]["spell"][0]["cue"] = forms["A"]["spell"][0]["cue"]
        with self.assertRaisesRegex(ValueError, "recall context"):
            echo_course.validate(self.course, self.checks)
        for group, record in focus["mixed"].items():
            for key in record["A"]:
                self.assertNotEqual(focus["routes"][key]["kind"], "recall", group)

    def test_review_key_preserves_the_right_vowel_and_word_meaning(self):
        cases = [
            ("F087.family", "A", "read", "focus_part", ["c", "o", "mposition"], "review spelling"),
            ("F087.endE", "A", "read", "focus_part", ["s", "e", "ven"], "review spelling"),
            ("F087.family", "B", "spell", "after", "Compare photos.", "review question"),
            ("F085.hear", "A", "read", "after", "Point to the place.", "review question"),
            ("F085.bear", "A", "read", "lines", ["Please tear it."], "learner context"),
            ("F096.le", "A", "read", "focus_part", ["an", "kle", ""], "review spelling"),
            ("F096.al", "A", "read", "after", "Give a clue.", "unexpected question"),
            ("F096.al", "A", "read", "source_word", "mental", "unexpected source word"),
            ("F105.drop", "A", "spell", "source_word", "hid", "source word"),
            ("F106.plural", "A", "spell", "source_word", "penni", "source word"),
            ("F106.ie", "B", "read", "after", "Compare with lie. Keep the final letters.", "review question"),
            ("F107.final", "A", "spell", "focus_part", ["forget", "t", "ing"], "review spelling"),
            ("F111.sub", "A", "read", "focus_part", ["sub", "zero", ""], "review spelling"),
            ("F114.fulLy", "A", "spell", "focus_part", ["cheerful", "ly", ""], "review spelling"),
            ("F117.mit", "A", "spell", "source_word", "submiss", "source word"),
            ("F118.tial", "A", "spell", "source_word", "resident", "source word"),
            ("F118.choices", "B", "read", "lines", ["A field of grass."], "learner context"),
        ]
        for key, form, direction, field, value, error in cases:
            with self.subTest(key=key, field=field):
                bank = copy.deepcopy(self.checks)
                bank["focus"]["routes"][key]["forms"][form][direction][0][field] = value
                with self.assertRaisesRegex(ValueError, error):
                    echo_course.validate(self.course, bank)

    def test_review_prompts_rebuild_the_word_and_protect_earlier_checks(self):
        routes = self.checks["focus"]["routes"]
        for key, route in routes.items():
            if key.split(".")[0] in echo_course.REVIEW_LESSONS or key in echo_course.WORD_CHANGES:
                for form in route["forms"].values():
                    for items in form.values():
                        for item in items:
                            self.assertEqual("".join(item["focus_part"]), item["word"])
        routes["F087.family"]["forms"]["B"]["read"][0]["after"] += " Use grieve."
        with self.assertRaisesRegex(ValueError, "Focused prompt in a teaching card"):
            echo_course.validate(self.course, self.checks)

    def test_word_change_guide_separates_paired_checks_from_word_practice(self):
        guide = (echo_course.DOC / "focused-checks.md").read_text(encoding="utf-8")
        section = guide.split("### Word changes and affixes")[1].split("###")[0]
        listed = {}
        for row in section.splitlines():
            if not row.startswith("| F"):
                continue
            _, lesson, paired, practice, _ = row.split("|")
            for column, kind in [(paired, "pattern"), (practice, "application")]:
                for part in re.findall(r"`(\w+)`", column):
                    key = lesson.split()[0] + "." + part
                    self.assertNotIn(key, listed)
                    listed[key] = kind
        routes = self.checks["focus"]["routes"]
        self.assertEqual(listed, {key: routes[key]["kind"] for key in echo_course.WORD_CHANGES})

    def test_mixed_word_changes_need_fresh_bases_across_both_forms(self):
        focus = self.checks["focus"]
        self.assertEqual(len(echo_course.WORD_CHANGES), 41)
        for key in echo_course.WORD_CHANGES:
            route = focus["routes"][key]
            items = [p for form in route["forms"].values() for prompts in form.values() for p in prompts]
            self.assertEqual(len({p["source_word"] for p in items}), len(items), key)
        focus["routes"]["F106.vowelS"]["forms"]["B"]["read"][0]["source_word"] = "penny"
        with self.assertRaisesRegex(ValueError, "repeated source penny"):
            echo_course.validate_mixed_cues(focus)

    def test_limit_practice_to_the_intended_word(self):
        focus = self.checks["focus"]
        for key, words in echo_course.APPLICATION_WORDS.items():
            entry = focus["routes"][key]
            self.assertEqual(entry["kind"], "application")
            self.assertEqual({items[0]["word"] for f in entry["forms"].values()
                              for items in f.values()}, words)
        focus["routes"]["F031.exception"]["forms"]["B"]["spell"].append({"word": "rich"})
        with self.assertRaisesRegex(ValueError, "prompt count"):
            echo_course.validate(self.course, self.checks)

    def test_mixed_cues_must_not_reveal_follow_ups(self):
        for direction in ["spell", "read"]:
            with self.subTest(direction=direction):
                focus = copy.deepcopy(self.checks["focus"])
                item = focus["routes"]["F048.roles"]["forms"]["B"][direction][0]
                if direction == "spell":
                    item["cue"] = "please excuse the delay"
                else:
                    item["lines"][0] = "Please close the gate."
                with self.assertRaisesRegex(ValueError, "F048.final.B mixed cue reveals .*please"):
                    echo_course.validate_mixed_cues(focus)

    def test_reject_spoken_ownership_and_taught_prompts(self):
        routes = self.checks["focus"]["routes"]
        form = routes["F109.many"]["forms"]["B"]
        form["read"] = form.pop("meaning")
        with self.assertRaisesRegex(ValueError, "directions"):
            echo_course.validate(self.course, self.checks)
        form["meaning"] = form.pop("read")
        routes["F073.aw"]["transfer"] += " Model flaw."
        with self.assertRaisesRegex(ValueError, "teaching card"):
            echo_course.validate(self.course, self.checks)

    def test_secondary_keys_and_pairs(self):
        focus = self.checks["focus"]
        terms, examples = echo_course.validate_secondary(focus["secondary"], focus["review_cards"])
        self.assertEqual(len(terms), 168)
        self.assertFalse(terms & examples)
        cases = [
            ("F120.port", "cue", "an unrelated noun", "context"),
            ("F121.tele", "read", ["biography"], "word part"),
            ("F122.ity", "read", ["active"], "reading terms"),
            ("F122.ity", "read", ["active", "activate"], "suffix"),
            ("F123.family", "answer", "", "private key"),
            ("F123.family", "read", ["economy", "economy"], "distinct pilot terms"),
            ("F120.fieldPort", "build", "", "private key"),
            ("F121.fieldMicro", "example", "", "private key"),
            ("F121.fieldBio", "read", ["micrographs"], "word part"),
            ("F123.fieldShift", "read", ["symbolic", "symbol"], "transfer comparison"),
            ("F122.fieldSteady", "read", ["impure", "equality"], "transfer comparison"),
        ]
        for key, field, invalid, why in cases:
            with self.subTest(key=key, field=field):
                cards = copy.deepcopy(focus["secondary"])
                cards[key]["forms"]["A"][field] = invalid
                with self.assertRaisesRegex(ValueError, why):
                    echo_course.validate_secondary(cards, focus["review_cards"])

    def test_private_reading_keys_follow_the_display(self):
        focus = self.checks["focus"]
        forms = [r for c in focus["secondary"].values() for r in c["forms"].values()]
        self.assertEqual(sum("reading_parts" in r for r in forms), 40)
        self.assertEqual(sum("reading_beats" in r for r in forms), 12)
        cases = [
            ("F120.port", "A", "reading_parts", ["p", "ort", "er"], "isolated reading span"),
            ("F121.hydro", "B", "reading_parts", ["", "hydro", "plane"], "isolated reading span"),
            ("F122.fieldShift", "B", "reading_beats", [1, 3], "displayed stress order"),
            ("F123.family", "A", "reading_beats", [3, 2], "displayed stress order"),
            ("F123.fieldSteady", "A", "reading_beats", [True, 1], "displayed stress order"),
            ("F121.geo", "B", "reading_beats", [1, 1], "private key"),
        ]
        for key, form, field, value, reason in cases:
            with self.subTest(key=key, form=form, field=field):
                cards = copy.deepcopy(focus["secondary"])
                cards[key]["forms"][form][field] = value
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate_secondary(cards, focus["review_cards"])

    def test_subject_links_and_private_keys(self):
        for route, field, value, reason in [
            ("F120.carry", "focus_part", ["ex", "por", "ting"], "review spelling"),
            ("F121.life", "after", "Discuss Earth and a map with the learner.", "root comparison"),
            ("F122.shift", "stress", [1, 1], "stress pair"),
            ("F122.steady", "source_word", "dens", "stress pair"),
            ("F123.shift", "lines", ["atomic · atom"], "unmarked pair"),
            ("F123.steady", "after", "The main beat moves to the last syllable.", "beat reference"),
        ]:
            with self.subTest(route=route):
                bank = copy.deepcopy(self.checks)
                bank["focus"]["routes"][route]["forms"]["A"]["read"][0][field] = value
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate(self.course, bank)
        self.checks["focus"]["routes"]["F120.carry"]["transfer_card"] = "F120.fieldDict"
        with self.assertRaisesRegex(ValueError, "transfer link"):
            echo_course.validate(self.course, self.checks)

    def test_reserve_transfer_items_across_forms_and_directions(self):
        for field, text, reason in [
            ("cue", "Note the word portage.", "dictation gives later word"),
            ("passage", "We read about a supporter.", "passage repeats isolated"),
            ("example", "Use the word exporting.", "transfer cue reveals"),
            ("question", "Which is the prospectus?", "transfer cue reveals"),
        ]:
            with self.subTest(field=field, text=text):
                bank = copy.deepcopy(self.checks)
                bank["focus"]["secondary"]["F120.fieldPort"]["forms"]["A"][field] += " " + text
                with self.assertRaisesRegex(ValueError, reason):
                    echo_course.validate(self.course, bank)

    def test_game_data_matches_validated_authoring_pair(self):
        for name in echo_course.DATA_FILES:
            self.assertEqual((echo_course.DOC / name).read_bytes(),
                             (echo_course.GAME_DATA / name).read_bytes(), name)

    def test_detect_leaked_item(self):
        self.checks["words"]["F003"]["B"]["read"][0] = self.course["lessons"][0]["read"]
        with self.assertRaisesRegex(ValueError, "F003"):
            echo_course.validate(self.course, self.checks)

    def test_reject_cycles(self):
        self.course["lessons"][0]["review"] = "F001"
        with self.assertRaisesRegex(ValueError, "F001"):
            echo_course.validate(self.course, self.checks)

    def test_detect_unrelated_dictation_context(self):
        self.checks["words"]["F050"]["A"]["spell"][0]["context"] = "unrelated word"
        with self.assertRaisesRegex(ValueError, "F050"):
            echo_course.validate(self.course, self.checks)

    def test_build_offline_helper(self):
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / "helper.html"
            with patch("sys.argv", ["echo_course.py", "--html", str(target)]):
                echo_course.main()
            html = target.read_text(encoding="utf-8")
            embedded = html.partition("const payload=")[2].partition(";\nif(payload")[0]
            self.assertEqual(json.loads(embedded), [self.course, self.checks])
            self.assertNotIn("/*COURSE_DATA*/", html)
