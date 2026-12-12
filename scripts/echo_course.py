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
    return f"{len(groups)} groups, {len(known)} teaching targets, {len(targets)} core words, {len(novel)} invented words, 55 contrasts"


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
