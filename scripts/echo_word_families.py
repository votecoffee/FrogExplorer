"""Audit optional word-family games against the independent Echo Valley checks."""
from collections import Counter
from pathlib import Path
import argparse
import json
import re

if __package__:
    from .echo_course import DOC, GAME_DATA, read_json
else:
    from echo_course import DOC, GAME_DATA, read_json

BANK = GAME_DATA / "word_families.json"
GAME = GAME_DATA.parent
RESERVED = ("break", "great", "steak")
WORD = re.compile("[a-z]+(?:'[a-z]+|'$)?")
ID = re.compile("[a-z][a-z0-9-]*")
SHARED = {"first-sounds", "last-sounds", "clap", "rhyming"}
ROUND_SIZE = 5


def protected_words():
    """Exact stimuli only. Do not treat every word of an adult instruction as a test."""
    checks = read_json(DOC / "checks.json")
    blocked = set()

    def collect(value, name=""):
        if isinstance(value, dict):
            for key, item in value.items():
                collect(item, key)
        elif isinstance(value, list):
            for item in value:
                collect(item, name)
        elif name in {"word", "spell", "read", "source_word", "term", "base", "answer", "options", "example"}:
            if isinstance(value, str) and WORD.fullmatch(value.lower()):
                blocked.add(value.lower())

    for name in ("letters", "words", "novel", "contrasts"):
        collect(checks[name])
    focus = checks["focus"]
    for route in [*focus["routes"].values(), *focus["secondary"].values(),
                  *focus["first_steps"]["words"].values()]:
        collect(route["forms"])
    for name in ("consonants", "vowels", "alternatives", "syllables"):
        for card in focus[name]["cards"].values():
            collect(card["forms"])
    collect(focus["syllables"]["reports"])
    # F108 is contextual practice with familiar contractions. Reserve the
    # other target forms, while allowing ordinary bases in earlier games.
    for key, card in focus["endings"]["cards"].items():
        if not key.startswith("F108."):
            collect(card["forms"])
    for card in focus["derivation"]["cards"].values():
        if card["modes"]["read"] != "context":
            collect(card["forms"])
    for lesson in read_json(GAME / "echo_valley_lessons.json")["lessons"]:
        blocked.update(row[0] for row in lesson.get("probes", []))
        blocked.update(lesson.get("spelling_check", []))
    collect(read_json(GAME / "echo_valley_sound_check.json"))
    pilot = (GAME.parent / "scripts/activities/echo_valley_word_check.gd").read_text(encoding="utf-8")
    forms = pilot.partition("const FORMS :=")[2].partition("var used_forms")[0]
    blocked.update(re.findall(r'\["([a-z]+)", "', forms))
    return blocked


def ensure(test, message):
    if not test:
        raise ValueError(message)


# Orthographic guards for the single-pattern menus. Pronunciation needs human review.
PATTERNS = {
    "short-a": "a", "short-i": "i", "short-o": "o", "short-u": "u", "short-e": "e",
    "sh": "sh", "ch": "ch", "th": "th", "silent-e": "e$",
    "initial-blends": "^[bcdfghjklmnpqrstvwxyz]{2}", "long-a-ai": "ai", "long-a-ay": "ay",
    "long-o-oa": "oa", "long-o-ow": "ow", "long-e-ee": "ee", "long-e-ea": "ea",
    "qu": "qu", "x": "x", "y-start": "^y", "s-buzz": "s", "double-fl": "ff|ll",
    "double-sz": "ss|zz", "th-voice": "th", "wh": "^wh", "ph": "ph", "ng": "ng",
    "nk": "nk", "soft-c": "c[iey]", "soft-end": "ge|dg", "ch-choice": "ch$",
    "ch-sounds": "ch", "gh": "gh", "all": "all", "v-e": "[vs]e$", "final-y": "y$",
    "ie-e": "ie|ei", "medial-i": "i[aeou]", "igh": "igh", "long-i-y": "ie|y$",
    "short-y": "y", "ue-ew": "ue|ew", "oo-moon": "oo", "oo-book": "oo",
    "oi": "oi", "oy": "oy", "ow": "ow", "ou": "ou", "aw-au": "aw|au",
    "ough": "augh|ough", "ea-short": "ea", "ar": "ar", "or": "or|oar|oor", "war-wor": "w[ao]r",
    "er": "er", "ir": "ir", "ur": "ur|ear", "air": "air|are|ear", "eer": "ear|eer|ere",
    "ire-ure": "ire|ure", "le": "[bcdfghjklmnpqrstvwxyz]le$", "el-al": "[ea]l$",
    "s-quiet": "s$", "s-voice": "s$", "extra-es": "es$", "ed-t": "ed$", "ed-d": "ed$",
    "ed-extra": "ed$", "contractions": "'", "ownership": "'s?$",
    "prefix": "^(re|un|mis)", "tion": "tion$", "sion": "ss?ions?$",
    "cian": "(cian|cial|tial)$", "ture": "ture$",
}


def validate(bank):
    ensure(bank["version"] == 1, "Unknown bank version")
    blocked = protected_words()
    content = read_json(DOC / "course.json")
    patterns = [x["id"] for x in read_json(GAME / "echo_valley_lessons.json")["lessons"]]
    ensure([d["id"] for d in bank["decks"][:len(patterns)]] == patterns, "Game pattern links")
    seen, lessons, counts = Counter(), set(), {}
    lesson_chapters = {lesson["id"]: lesson["chapter"] for lesson in content["lessons"]}
    chapter_words = {chapter["id"]: set() for chapter in content["chapters"]}
    shared, review = set(), set()
    review_groups = 0
    groups = 0
    for deck in bank["decks"]:
        key = deck["id"]
        ensure(ID.fullmatch(key) and key not in counts and deck["title"].strip(), "Deck " + key)
        ensure(deck["lessons"] and len(set(deck["lessons"])) == len(deck["lessons"]), key + " lesson IDs")
        ensure(all(code in lesson_chapters for code in deck["lessons"]), key + " unknown lesson")
        if key in SHARED:
            ensure(deck["lessons"] == ["F001"] and isinstance(deck.get("prompt"), str)
                   and deck["prompt"].strip(), key + " helper prompt")
        else:
            ensure("prompt" not in deck, key + " unexpected helper prompt")
        lessons.update(deck["lessons"])
        labels, pool = set(), set()
        for group in deck["groups"]:
            groups += 1
            label, words = group["label"], group["words"]
            ensure(label and label == label.strip() and label not in labels and len(words) >= ROUND_SIZE,
                   key + " group " + label)
            if key.startswith("review-"):
                ensure(re.fullmatch("Build from -[a-z]+", label) and len(words) >= 2 * ROUND_SIZE,
                       key + " review group " + label)
                ending = label.split("-")[1]
                ensure(all(re.search(ending + r"(?:s|es|ed|ing)?$", w) for w in words),
                       key + " review ending " + label)
                review_groups += 1
            labels.add(label)
            for word in words:
                loc = f"{key} / {label} / {word}"
                ensure(WORD.fullmatch(word) and 2 <= len(word) <= 22 and len(set(word)) > 1, "Spelling " + loc)
                ensure(word not in pool, "Duplicate " + loc)
                ensure(word not in blocked and not any(root in word for root in RESERVED), "Reserved " + loc)
                if key in PATTERNS:
                    ensure(re.search(PATTERNS[key], word), "Pattern " + loc)
                if re.fullmatch(r"-[a-z]+(?: (?:and )?-[a-z]+)*", label):
                    ensure(any(word.endswith(s) for s in re.findall("-([a-z]+)", label)), "Ending " + loc)
                if re.fullmatch("[a-z]+-", label):
                    ensure(word.startswith(label[:-1]), "Beginning " + loc)
                pool.add(word)
                seen[word] += 1
        ensure(len(pool) >= 10 * ROUND_SIZE, key + " needs ten rounds")
        if key in SHARED:
            shared.update(pool)
        if key.startswith("review-"):
            review.update(pool)
        for chapter in {lesson_chapters[code] for code in deck["lessons"]}:
            chapter_words[chapter].update(pool)
        counts[key] = len(pool)
    ensure(SHARED.issubset(counts), "Missing shared play deck")
    ensure(lessons == {x["id"] for x in content["lessons"]} - {"F077"}, "Coverage or reserved lesson changed")
    return {"decks": len(counts), "groups": groups, "unique": len(seen), "entries": sum(seen.values()),
            "protected": len(blocked), "lessons": len(lessons), "game_patterns": {k: counts[k] for k in patterns},
            "shared_unique": len(shared), "review_unique": len(review), "review_groups": review_groups,
            "chapter_unique": {key: len(words) for key, words in chapter_words.items()},
            "deck_sizes": counts}


def build_html(bank, destination):
    report = validate(bank)
    template = (DOC / "word-families.html").read_text(encoding="utf-8")
    content = read_json(DOC / "course.json")
    payload = {"decks": bank["decks"], "patterns": list(report["game_patterns"]),
               "chapters": {c["id"]: c["name"] for c in content["chapters"]},
               "lessons": {x["id"]: x["chapter"] for x in content["lessons"]}, "unique": report["unique"]}
    ensure(destination.suffix.lower() == ".html" and template.count("/*BANK*/null") == 1, "HTML destination")
    ensure(destination.resolve() != (DOC / "word-families.html").resolve(), "Keep the source template")
    data = json.dumps(payload, ensure_ascii=False).replace("<", "\\u003c")
    destination.write_bytes(template.replace("/*BANK*/null", data).encode("utf-8"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--html", type=Path, help="Build a standalone word family game")
    parser.add_argument("--report", type=Path, help="Write a JSON inventory")
    args = parser.parse_args()
    bank = read_json(BANK)
    report = validate(bank)
    print({key: value for key, value in report.items() if key != "deck_sizes"})
    if args.report:
        ensure(args.report.suffix.lower() == ".json" and args.report.resolve() != BANK.resolve(), "JSON destination")
        args.report.write_bytes((json.dumps(report, indent=2) + "\n").encode("utf-8"))
    if args.html:
        build_html(bank, args.html)
