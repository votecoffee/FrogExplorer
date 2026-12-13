"""Audit the Spelling Bee and build an offline caller's sheet."""
import argparse
import json
from pathlib import Path
import re

if __package__:
    from . import echo_word_families as families
    from .echo_course import DOC, GAME_DATA, read_json, require
else:
    import echo_word_families as families
    from echo_course import DOC, GAME_DATA, read_json, require

BANK = GAME_DATA / "spelling_bee.json"
TEMPLATE = DOC / "spelling-bee.html"
ROUND_SIZE = 8
QUICK = {"warmup", "vowels", "longer"}
PAIR_LEVELS = {"sound-pairs", "ending-pairs", "academic-pairs"}
# These are spelling checks. The sentence and pronunciation still need editorial review.
PATTERNS = {
    "sh": "sh", "ch": "ch", "wh": "^wh", "th": "th", "ng": "ng$", "nk": "nk",
    "double-end": r"(ff|ll|ss|zz)$", "quxy": "qu|x|^y", "c-k": "^[ck]",
    "k-ck": "k$", "ch-tch": "ch$", "ge-dge": "ge$", "soft-cg": "[cg][eiy]",
    "magic-a": "a.e$", "magic-i": "i.e$", "magic-o": "o.e$", "other-e": "e$",
    "ai-ay": "ai|ay", "ee-ea": "ee|ea", "oa-ow": "oa|ow|oe", "long-i": "igh|ie|y",
    "two-oo": "oo", "oi-oy": "oi|oy", "ou-ow": "ou|ow", "war-wor": "w[ao]r",
    "er": "er", "ir": "ir", "ur-ear": "ur|ear", "ire-ure": "ire|ure",
    "ea-ough": "ea|augh|ough", "kn-wr": "^(kn|wr)", "gh": "gh", "ie-ei": "ie|ei",
    "ph-ch": "ph|ch", "y-vowel": "y", "consonant-le": "[^aeiou]le$", "el-al": "[ea]l$",
    "quiet-s": "s$", "buzz-s": "s$", "extra-es": "es$", "ed-t": "ed$", "ed-d": "ed$",
    "ed-extra": "ed$", "double": r"([a-z])\1ing$", "drop-e": "ing$",
    "contractions": "n't$", "more-contractions": "'", "possession": "'s?$",
    "re-un-mis": "^(re|un|mis)", "prefix-r": "^(over|under|inter)", "negative": "^(un|in|im)",
    "tion": "tion$", "sion": "sion$", "stress-ity": "ity$", "cian": "(cian|cial|tial)$",
    "ture": "ture$", "light-writing": "photo|graph", "scope-phone": "scope|phon",
    "pair-ion": "t(ion)?$", "pair-ation": "at(e|ion)$",
    "pair-y": "i(es|ed)$", "pair-y-degree": "i(er|est)$", "pair-degree": "(er|est)$",
    "pair-ically": "ic(ally)?$", "pair-doubled": r"([a-z])\1(ed|ing)$",
}

# Ordered comparisons where the two spellings have a predictable relationship.
PAIR_FORMS = {
    "pair-plurals": lambda a: (a + "s",),
    "pair-es": lambda a: (a + "es",),
    "pair-base": lambda a: (a + "ing",),
    "pair-doubled": lambda a: (a[:-2] + "ing",),
    "pair-silent-e": lambda a: (a[:-2] + "ing",),
    "pair-y": lambda a: (a[:-1] + "d",),
    "pair-degree": lambda a: (a[:-1] + "st",),
    "pair-y-degree": lambda a: (a[:-1] + "st",),
    "pair-ion": lambda a: (a + "ion",),
    "pair-ation": lambda a: (a[:-1] + "ion",),
    "pair-ment": lambda a: (a + "ment",),
    "pair-ness": lambda a: (a + "ness",),
    "pair-ically": lambda a: (a + "ally",),
    "pair-agent": lambda a: (a + "er", a + "or"),
    "pair-mis": lambda a: ("mis" + a,),
}


def quick_rows():
    path = GAME_DATA.parents[1] / "scripts/activities/echo_valley_spelling_bee.gd"
    text = path.read_text(encoding="utf-8").partition("const SETS :=")[2].partition("var panel:")[0]
    return re.findall(r'\["([^"]+)","([^"]+)"\]', text)


def validate(bank):
    require(bank["version"] == 1 and bank["levels"], "Invalid spelling bee bank")
    blocked = families.protected_words()
    targets, prompts, ids, links = set(), set(), QUICK | {"my-review", "due-words", "related-words", "pattern-round"}, set()
    pairs = 0
    levels, skills = {}, {}

    def check_row(word, sentence, location):
        require(families.WORD.fullmatch(word) and 2 <= len(word) <= 24 and len(set(word)) > 1,
                f"Unsupported spelling in {location} / {word}")
        require(word not in blocked and not any(root in word for root in families.RESERVED),
                f"Reserved target in {location} / {word}")
        require(sentence.count("{word}") == 1 and sentence.endswith((".", "?", "!"))
                and not any(c in sentence.replace("{word}", "") for c in "{}_@"),
                f"Invalid blank for {word}")
        visible = sentence.replace("{word}", " ").lower()
        require(word not in re.findall(r"[a-z]+(?:'[a-z]*)?", visible), "Answer in clue for " + word)
        require(not any(root in visible for root in families.RESERVED), "Reserved comparison in clue for " + word)

    def register(entry):
        key = entry["id"]
        require(key not in ids and families.ID.fullmatch(key) and entry["title"].strip(), "Invalid ID or title " + key)
        ids.add(key)
        return key

    for level in bank["levels"]:
        key = register(level)
        require(level["band"].strip() and len(level["skills"]) == ROUND_SIZE, "Need eight skills in " + key)
        start = len(targets)
        for skill in level["skills"]:
            code = register(skill)
            require(skill["tip"].strip() and skill["lessons"] and len(set(skill["lessons"])) == len(skill["lessons"]),
                    "Missing tip or lesson links in " + code)
            links.update(skill["lessons"])
            skills[code] = len(skill["items"])
            require(skills[code] >= ROUND_SIZE * 2 + 2, "Need two rounds and two extra targets in " + code)
            for word, sentence in skill["items"]:
                check_row(word, sentence, code)
                require(word not in targets and sentence not in prompts, "Repeated target or clue for " + word)
                if code in PATTERNS:
                    require(re.search(PATTERNS[code], word), f"Wrong pattern in {code} / {word}")
                targets.add(word)
                prompts.add(sentence)
            members = {w for w, _ in skill["items"]}
            paired = set()
            for pair in skill.get("pairs", []):
                require(isinstance(pair, list) and len(pair) == 2 and all(isinstance(w, str) for w in pair)
                        and pair[0] != pair[1] and set(pair) <= members and not paired.intersection(pair),
                        "Invalid comparison in " + code)
                if code in PAIR_FORMS:
                    require(pair[1] in PAIR_FORMS[code](pair[0]), "Mismatched forms in " + code)
                paired.update(pair)
                pairs += 1
            if key in PAIR_LEVELS:
                require(paired == members, "Incomplete comparisons in " + code)
        levels[key] = len(targets) - start
    require(links == {r["id"] for r in read_json(DOC / "course.json")["lessons"]} - {"F077"},
            "Lesson links or assessment reserve changed")
    require(PATTERNS.keys() <= skills.keys() and PAIR_LEVELS <= levels.keys(), "Missing guarded skill")
    recorded = set()
    for word, sentence in quick_rows():
        check_row(word, sentence, "quick rounds")
        require(word not in recorded, "Repeated quick target " + word)
        require((GAME_DATA.parents[1] / "assets/audio/echo_valley" / (word + ".wav")).is_file(),
                "Missing recording for " + word)
        recorded.add(word)
    require(len(recorded) == 36, "Recheck recorded quick sets")
    assigned = set()
    pattern_count = 0
    for level in bank["levels"]:
        for skill in level["skills"]:
            members = {w for w, _ in skill["items"]}
            patterns = skill.get("patterns")
            require(isinstance(patterns, list) and patterns, "Missing patterns in " + skill["id"])
            titles = set()
            for group in patterns:
                require(isinstance(group, dict), "Invalid pattern in " + skill["id"])
                title, task, words = (group.get(k) for k in ("title", "write", "words"))
                require(isinstance(title, str) and title.strip() and title not in titles
                        and isinstance(task, str) and task.strip()
                        and not any(root in (title + " " + task).lower() for root in families.RESERVED),
                        "Invalid writing prompt in " + skill["id"])
                titles.add(title)
                require(isinstance(words, list) and all(isinstance(w, str) for w in words)
                        and len(words) == len(set(words)) and assigned.isdisjoint(words)
                        and set(words) <= members | (recorded - targets),
                        "Unknown, repeated or misplaced pattern word in " + title)
                require(len(members.intersection(words)) >= ROUND_SIZE, "Need eight library examples in " + title)
                if "root" in group:
                    root = group["root"]
                    require(root in words and all(root in word for word in words),
                            "Incorrect shared root in " + title)
                assigned.update(words)
                pattern_count += 1
    require(assigned == targets | recorded, "Every spelling needs a related practice group")
    alternatives = bank.get("review_sentences")
    require(isinstance(alternatives, dict) and set(alternatives) == targets | recorded,
            "Need exactly one review sentence for every library and quick spelling")
    prompts.update(sentence for _, sentence in quick_rows())
    for word, sentence in alternatives.items():
        require(isinstance(sentence, str), "Missing review sentence for " + word)
        check_row(word, sentence, "spaced review")
        require(sentence not in prompts, "Repeated review clue for " + word)
        prompts.add(sentence)
    return {"levels": levels, "skills": skills, "library": len(targets), "recorded": len(recorded),
            "combined": len(targets | recorded), "lessons": len(links), "protected": len(blocked),
            "pairs": pairs, "review_sentences": len(alternatives), "patterns": pattern_count}


def build_html(bank, destination):
    validate(bank)
    html = TEMPLATE.read_text(encoding="utf-8")
    require(destination.suffix.lower() == ".html" and destination.resolve() != TEMPLATE.resolve()
            and html.count("/*BANK*/null") == 1 and html.count("/*REVIEW*/null") == 1,
            "Choose a separate HTML destination")
    data = json.dumps(bank["levels"], ensure_ascii=False).replace("<", "\\u003c")
    review = json.dumps(bank["review_sentences"], ensure_ascii=False).replace("<", "\\u003c")
    page = html.replace("/*BANK*/null", data).replace("/*REVIEW*/null", review)
    destination.write_bytes(page.encode("utf-8"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--html", type=Path, help="Build a standalone caller's sheet")
    args = parser.parse_args()
    bank = read_json(BANK)
    report = validate(bank)
    print({k: (len(v) if isinstance(v, dict) else v) for k, v in report.items()})
    if args.html:
        build_html(bank, args.html)
