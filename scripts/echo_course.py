"""Validate the Echo Valley helper materials and optionally build an offline copy."""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "docs/echo-valley"
GAME_DATA = ROOT / "game/data/echo_course"
DATA_FILES = ("course.json", "checks.json")


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def unique_keys(pairs):
    result = {}
    for k, v in pairs:
        require(k not in result, f"Duplicate key {k}")
        result[k] = v
    return result


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_keys,
                      parse_constant=lambda v: require(False, f"Invalid number {v}"))


def tokens(text):
    return set(re.findall(r"[a-z]+(?:[-'][a-z]+)*", text.lower()))


def reserved():
    game = ROOT / "game/data"
    words = set()
    for row in read_json(game / "echo_valley_lessons.json")["lessons"]:
        words.add(row["example"])
        words.update(item[0] for item in row["practice"] + row.get("probes", []))
        words.update(row.get("spelling_check", []))
    words.update(row["word"] for row in read_json(game / "echo_valley_sound_check.json"))
    for row in read_json(game / "echo_valley_syllables.json"):
        for word in row["words"]:
            words.add("".join("".join(part["letters"]) for part in word))
    for entries in read_json(game / "echo_valley_decode.json").values():
        words.update("".join(w["letters"]) for w in entries)
    pilot = ROOT / "game/scripts/activities/echo_valley_word_check.gd"
    if pilot.is_file():
        forms = pilot.read_text(encoding="utf-8").partition("const FORMS :=")[2].partition("var used_forms")[0]
        words.update(re.findall(r'\["([a-z]+)", "', forms))
    return words


# Every mixed visit is a sequence of existing pattern IDs. The order can vary by form.
MIXED_GROUPS = {
    "F007.all": "a e i o u", "F009.common": "final voiced",
    "F024.w": "tw sw st", "F024.s": "sn sp sm", "F024.k": "sc sk",
    "F030.end": "ck kTeam kConsonant", "F031.end": "tch chTeam chConsonant",
    "F032.end": "dge geVowel geConsonant",
}
APPLICATION_WORDS = {
    "F009.initial": {"xenon", "xylem", "xylitol", "xylophone"},
    "F030.ic": {"clinic", "comic", "fabric", "topic"},
    "F030.icking": {"mimicking", "picnicking", "frolicking", "panicking"},
    "F031.exception": {"rich", "much", "such", "which"},
}


def validate_mixed(groups):
    require(set(groups) == set(MIXED_GROUPS), "Missing mixed visit")
    pattern_keys = set()
    for group, record in groups.items():
        expected = {group.split(".")[0] + "." + part for part in MIXED_GROUPS[group].split()}
        require(set(record) == {"title", "A", "B"} and isinstance(record["title"], str)
                and record["title"].strip(), group + " mixed visit")
        for f in "AB":
            items = record[f]
            require(isinstance(items, list) and len(items) == len(expected)
                    and set(items) == expected, group + " mixed membership")
        require(record["A"] != record["B"], group + " vary the order")
        pattern_keys.update(expected)
    return pattern_keys


def matches_pattern(key, word):
    """Check the printed feature. A helper still judges the actual reading or spelling."""
    parent, feature = key.split(".")
    if parent == "F007":
        return re.fullmatch(r"[b-df-hj-np-tv-z]" + feature + r"[b-df-hj-np-tv-z]", word)
    if parent == "F009":
        if feature == "final":
            return word.endswith("x")
        return word in {"exist", "exhibit", "exert", "exotic", "exempt", "examine", "exhaust", "executive"}
    if parent == "F024":
        return word.startswith(feature) and (feature != "sc" or word[2:3] in {"a", "o", "u"})
    endings = {
        "ck": r"(?<![aeiou])[aeiou]ck", "kTeam": r"[aeiou]{2}k", "kConsonant": r"[lnrs]k",
        "tch": r"(?<![aeiou])[aeiou]tch", "chTeam": r"[aeiou]{2}ch", "chConsonant": r"[lnr]ch",
        "dge": r"(?<![aeiou])[aeiou]dge", "geVowel": r"[aeiou]ge", "geConsonant": r"[lnr]ge",
    }
    if feature in endings:
        return re.search(endings[feature] + "$", word)
    return {"initial": word.startswith("sh"), "final": word.endswith("sh"),
            "aw": "aw" in word, "au": "au" in word}[feature]


def validate_secondary(cards, review_only):
    """Keep the older-reader pilot separate from pattern suggestions and single-word recall."""
    expected = {"F120": "port spect dict tract struct", "F121": "tele micro hydro bio geo",
                "F122": "ity", "F123": "family"}
    require(set(cards) == {p + "." + k for p, parts in expected.items() for k in parts.split()}
            and set(expected) <= set(review_only), "Secondary pilot inventory")
    reserved_terms, examples = set(), set()
    for key, card in cards.items():
        parent, feature = key.split(".")
        require(all(isinstance(card.get(k), str) and card[k].strip()
                    for k in ("title", "teach", "transfer")) and set(card["forms"]) == {"A", "B"}, key)
        examples.update(tokens(card["teach"] + " " + card["transfer"]))
        for record in card["forms"].values():
            fields = {"word", "cue", "note", "term", "passage", "question", "answer"}
            require(set(record) == fields | {"read"} and
                    all(isinstance(record[k], str) and record[k].strip() for k in fields), key + " private key")
            word, term, reading = record["word"], record["term"], record["read"]
            require(isinstance(reading, list) and len(reading) == (2 if parent in {"F122", "F123"} else 1),
                    key + " reading terms")
            require(word in tokens(record["cue"]) and term in tokens(record["passage"])
                    and record["question"].endswith("?"), key + " context")
            if parent in {"F120", "F121"}:
                require(all(feature in w for w in [word, term, *reading]), key + " word part")
            if parent == "F122":
                require(all(w.endswith("ity") for w in [word, term, reading[1]]), key + " suffix")
            for w in [word, term, *reading]:
                require(isinstance(w, str) and re.fullmatch("[a-z]+", w) and w not in reserved_terms,
                        key + " distinct pilot terms")
                reserved_terms.add(w)
    require(not reserved_terms & examples, "Secondary prompt in a pilot teaching example")
    return reserved_terms, examples


def validate_focus(focus, known, core):
    """A focused route has one decision. Its initial and follow-up prompts stay together."""
    require(focus["version"] == 1, "Focused check version")
    kinds = {
        "play": {"play"}, "mapping": {"read", "spell"}, "pattern": {"read", "spell"},
        "join": {"read", "spell"}, "ownership": {"meaning", "spell"}, "recall": {"read", "spell"},
        "application": {"read", "spell"},
    }
    expected = {
        "O08": ("play", "last middle"), "LC": ("mapping", "c"), "LK": ("mapping", "k"),
        "LQ": ("mapping", "qu"), "F016": ("pattern", "initial final"),
        "F073": ("pattern", "aw au"), "F089": ("join", "join"),
        "F109": ("ownership", "one many plural"),
        "F124": ("recall", "said was does have some the is has"),
        "F125": ("recall", "could would should people enough friend"),
    }
    expected_keys = {parent + "." + part: kind for parent, (kind, parts) in expected.items()
                     for part in parts.split()}
    expected_keys.update(dict.fromkeys(validate_mixed(focus["mixed"]), "pattern"))
    expected_keys.update(dict.fromkeys(APPLICATION_WORDS, "application"))
    require(set(focus["routes"]) == set(expected_keys), "Incomplete focused routes")
    held = set(re.findall(r"^\| (O\d\d|L[A-Z]|F\d{3}) \| [^|]+ \| Hold \|",
                          (DOC / "lesson-audit.md").read_text(encoding="utf-8"), re.M))
    deferred = focus["review_only"]
    require(len(held) == 52 and len(deferred) == len(set(deferred)) and
            set(deferred) == held - {k.split(".")[0] for k in expected_keys} and held <= known,
            "Unresolved audit decisions")
    distinct = set()
    option_bases = set()
    examples = set()
    cards = focus["review_cards"]
    require(set(cards) == held - set(expected), "Missing observation card")
    for code, card in cards.items():
        require(set(card) == {"look", "teach", "apply"} and
                all(isinstance(s, str) and s.strip() for s in card.values()), code + " observation card")
        taught = tokens(" ".join(card.values()).replace("’", "'"))
        own = {p if isinstance(p, str) else p["word"] for form in core[code].values()
               for prompts in form.values() for p in prompts}
        require(not taught & own, f"{code} observation card leaks {sorted(taught & own)}")
        examples.update(taught)
    for key, entry in focus["routes"].items():
        parent, feature = key.split(".")
        kind = entry["kind"]
        require(kind == expected_keys[key] and set(entry["forms"]) == {"A", "B"}, key)
        require(all(isinstance(entry[k], str) and entry[k].strip()
                    for k in ("title", "teach", "transfer", "criterion")), key)
        examples.update(tokens((entry["teach"] + " " + entry["transfer"]).replace("’", "'")))
        for form in entry["forms"].values():
            require(set(form) == kinds[kind], key + " directions")
            for direction, prompts in form.items():
                require(len(prompts) == (1 if kind in {"recall", "application"} else 2), key + " prompt count")
                for item in prompts:
                    word, cue = item["word"], item["cue"]
                    require(isinstance(word, str) and word.strip() and isinstance(cue, str) and cue.strip(), key)
                    if direction == "spell" and kind != "mapping":
                        require(word in cue.split(), key + " context")
                    if kind == "play":
                        require(word.startswith(feature.capitalize() + " sound in "), key + " position")
                    if kind == "mapping":
                        require(word.lower() == feature, key + " changed mapping")
                        if direction == "spell":
                            word = item.get("example", "")
                            require(word.startswith(feature) and f"“{word}”" in cue, key + " word context")
                    if kind == "recall":
                        require(word == feature, key + " different word")
                    if kind == "join":
                        require(len(item["parts"]) == 2 and all(item["parts"]) and
                                "".join(item["parts"]) == word, key + " parts")
                    if kind == "pattern":
                        require(matches_pattern(key, word), key + " feature mismatch")
                    if kind == "application":
                        require(word in APPLICATION_WORDS[key], key + " application word")
                    if kind == "ownership":
                        if direction == "meaning":
                            options = item["options"]
                            require(len(set(options)) == len(options) == 3 and
                                    item["answer"] in options and "___" in word, key + " choices")
                            word = item["answer"]
                            base = word.rstrip("'")[:-1].rstrip("'")
                            require(set(options) == {base+"s", base+"'s", base+"s'"}, key + " distractors")
                        ending = {"one": "'s", "many": "s'", "plural": "s"}[feature]
                        require(word.endswith(ending) and (feature != "plural" or "'" not in word), key + " answer")
                        base = word[:-len(ending)]
                        require(base.isalpha() and base not in option_bases, key + " repeated noun")
                        option_bases.add(base)
                    if kind != "recall" and not (kind == "mapping" and direction == "read"):
                        require(word.lower() not in distinct, key + " reused target " + word)
                        distinct.add(word.lower())
    # Applications deliberately revisit taught words and never generate placement evidence.
    independent = distinct - set().union(*APPLICATION_WORDS.values())
    leaked = examples & independent
    require(not leaked, f"Focused prompt in a teaching card {sorted(leaked)}")
    terms, secondary_examples = validate_secondary(focus["secondary"], deferred)
    require(not independent & (terms | secondary_examples), "Secondary material repeats a focused check")


def validate(course, bank):
    require(course["version"] == bank["version"] == 1, "Unsupported course version")
    groups = course["groups"]
    require(set(groups) == {f"{c}{i:02}" for c, n in (("C", 15), ("V", 20), ("W", 11))
                            for i in range(1, n + 1)}, "Group inventory")
    require(sorted(n for g in groups.values() for n in g["references"]) == list(range(1, 121)),
            "Reference inventory")
    known = set()
    for kind, key, expected in (
        ("oral", "oral", {f"O{i:02}" for i in range(1, 13)}),
        ("letters", "letters", {"L" + c for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ"}),
        ("lessons", "words", {f"F{i:03}" for i in range(1, 126)}),
    ):
        ids = [r["id"] for r in course[kind]]
        require(set(ids) == expected == set(bank[key]) and len(ids) == len(expected), kind)
        for code in ids:
            entry = bank[key][code]
            require(set(entry) == {"A", "B"}, code)
            for form in entry.values():
                if key == "oral":
                    require(len(form) == 2 and all(p["prompt"] and p["key"] for p in form), code)
                else:
                    require(len(form["read"]) == len(form["spell"]) == 2, code)
                if key == "letters":
                    require(all(l.upper() == code[-1] for l in form["read"]), code)
                    require(all(w.endswith("x") if code == "LX" else w.startswith(code[-1].lower())
                                for w in form["spell"]), code)
        known.update(ids)
    require(set(bank["starts"]) == {"play", "first", "patterns", "study", "families", "academic"},
            "Entry routes")
    require(set(bank["pilot"]) == {f"{c}{i:02}" for c in "PKBUMH"
                                   for i in range(1, 11 if c == "U" else 5)}, "Pilot crosswalk")
    for name in ("starts", "pilot"):
        for k, route in bank[name].items():
            require(route and set(route) <= known, k)
    require({r["group"] for r in course["lessons"]} == set(groups), "Untaught groups")
    chapters = {c["id"] for c in course["chapters"]}
    require(len(chapters) == len(course["chapters"]) == 12 and
            {r["chapter"] for r in course["lessons"]} == chapters, "Chapters")
    for c in course["chapters"]:
        require(c["evidence"].lower() in c["passage"].lower(), c["id"])
    seen = set()
    prior = set()
    targets = set()
    blocked = reserved()
    for lesson in course["lessons"]:
        code = lesson["id"]
        require(lesson["review"] in seen | set(bank["oral"]) | set(bank["letters"]), code + " review")
        seen.add(code)
        words = [*lesson["guide"], lesson["read"], lesson["spell"], lesson["sentence"]]
        require(len(words) == 5 and all(words) and lesson["model"], code)
        lesson_words = tokens(" ".join(words))
        for letter, form in bank["words"][code].items():
            for cue in form["spell"]:
                require(cue["word"].lower() in tokens(cue["context"]), code + " dictation")
            for word in [q["word"] for q in form["spell"]] + form["read"]:
                w = word.lower()
                require(w and w not in targets | blocked | lesson_words | tokens(lesson["model"]),
                        f"{code} repeated or reserved item {w}")
                require(letter != "B" or w not in prior, f"{code} transfer item taught earlier {w}")
                targets.add(w)
        prior.update(lesson_words)
    require(len(targets) == 1000, "Core word count")
    novel = set()
    for code, forms in bank["novel"].items():
        require(code in seen and set(forms) == {"A", "B"}, code)
        for pair in forms.values():
            require(len(pair) == 2, code)
            for item in pair:
                w = item["word"]
                require(w and item["anchor"] and w not in targets | blocked | novel, w)
                novel.add(w)
    require(len(novel) == 96, "Decoding sample")
    require(len({d["id"] for d in bank["contrasts"]}) == len(bank["contrasts"]) == 55,
            "Contrast IDs")
    for d in bank["contrasts"]:
        for f in "AB":
            cue = d[f]
            require(d["lesson"] in seen and cue["read"] and
                    cue["spell"] in cue["context"].lower().split(), d["id"])
    focus = bank["focus"]
    validate_focus(focus, known, bank["words"])
    return (f"{len(groups)} groups, {len(known)} teaching targets, {len(targets)} core words, "
            f"{len(novel)} invented words, 55 contrasts, {len(focus['routes'])} focused checks, "
            f"{len(focus['review_cards'])} observation cards, {len(focus['mixed'])} mixed visits, "
            f"{len(focus['secondary'])} secondary pilot cards")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--html", type=Path, help="Write a self-contained helper page outside the game")
    parser.add_argument("--sync-game-data", action="store_true",
                        help="Copy the validated authoring pair into the game resource folder")
    args = parser.parse_args()
    course = read_json(DOC / "course.json")
    bank = read_json(DOC / "checks.json")
    print(validate(course, bank))
    if args.sync_game_data:
        GAME_DATA.mkdir(parents=True, exist_ok=True)
        for name in DATA_FILES:
            contents = (DOC / name).read_bytes()
            (GAME_DATA / name).write_bytes(contents)
    if args.html:
        require(args.html.suffix.lower() == ".html", "Use an HTML destination")
        template = (DOC / "helper.html").read_text(encoding="utf-8")
        require(template.count("/*COURSE_DATA*/null") == 1, "Missing insertion point")
        data = json.dumps([course, bank], ensure_ascii=False).replace("<", "\\u003c")
        args.html.write_bytes(template.replace("/*COURSE_DATA*/null", data).encode("utf-8"))


if __name__ == "__main__":
    main()
