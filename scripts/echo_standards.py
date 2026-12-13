"""Build the private grade planning report from the cited table and current content."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re

if __package__:
    from . import echo_word_families as families
    from .echo_course import DOC, read_json, require
else:
    import echo_word_families as families
    from echo_course import DOC, read_json, require

GUIDE = DOC / "grade-standards.md"
TEMPLATE = DOC / "grade-standards.html"
GRADES = ("PreK", "K", "1", "2", "3", "4", "5", "6", "7", "8", "9–10", "11–12")
SOURCE = re.compile(r"\[([^\]]+)\]\[([a-z0-9-]+)\]")
LINK = re.compile(r"^\[([a-z0-9-]+)\]: (https://\S+)$", re.M)
TOKEN = re.compile(r"[a-z]+(?:[-'][a-z]+)*")


def table(text, start):
    block = text.split("\n" + start + "\n", 1)[1].split("\n\n", 1)[0]
    return [[cell.strip() for cell in line.strip("|").split("|")] for line in block.splitlines()]


def parse_guide(text, ids):
    links = dict(LINK.findall(text))
    for key in SOURCE.findall(text):
        require(key[1] in links, "Missing source " + key[1])

    def sources(cell, ny):
        matches = SOURCE.findall(cell)
        require(matches and not SOURCE.sub("", cell).strip(), "Missing citation in " + cell)
        for _, key in matches:
            doc = "ny" if ny else "cc"
            require(links[key].startswith(links[doc] + "#page="), "Wrong standards source " + key)
        return [{"code": code, "url": links[key]} for code, key in matches]

    rows = []
    for grade, ny, cc, skill, samples, lessons, task in table(text, "| --- | --- | --- | --- | --- | --- | --- |"):
        require(grade in GRADES and skill and task, "Incomplete grade row " + grade)
        require(lessons and set(lessons.split()) <= ids, "Unknown lesson in " + lessons)
        require((cc == "—") == (grade == "PreK"), "Common Core starts in kindergarten")
        examples = []
        for group in [] if samples == "—" else samples.split(" / "):
            origin, *words = group.split()
            require(origin in (("NY",) if grade == "PreK" else ("NY", "CC", "Both")) and words,
                    "Label illustrative examples with their source")
            require(all(TOKEN.fullmatch(w) for w in words), "Use individual spellings in " + group)
            examples.append({"source": origin, "words": words})
        rows.append({"grade": grade, "ny": sources(ny, True), "cc": [] if cc == "—" else sources(cc, False),
                     "skill": skill, "examples": examples, "lessons": lessons.split(), "task": task})
    require(tuple(dict.fromkeys(row["grade"] for row in rows)) == GRADES, "Check grade coverage and order")
    return rows, links


def normalize(word):
    return word.lower().replace("’", "'")


def word_evidence(course, checks, bank, game, sounds):
    """Keep first exposures in text separate from explicit teaching and prompts."""
    evidence = defaultdict(lambda: defaultdict(list))

    def add(word, role, where):
        places = evidence[normalize(word)][role]
        if where not in places:
            places.append(where)

    counts = Counter()
    for item in course["lessons"]:
        for word in item["guide"]:
            add(word, "Guide", item["id"])
        for mode in ("read", "spell"):
            add(item[mode], "Lesson " + mode, item["id"])
        for word in TOKEN.findall(normalize(item["sentence"])):
            add(word, "Sentence", item["id"])
            counts[word] += 1
    for item in course["chapters"]:
        for word in TOKEN.findall(normalize(item["passage"])):
            add(word, "Passage", item["id"])
            counts[word] += 1
    for deck in bank["decks"]:
        for group in deck["groups"]:
            for word in group["words"]:
                add(word, "Practice", deck["id"] + " · " + group["label"])
    for lesson in game["lessons"]:
        for entry in lesson["practice"]:
            add(entry[0], "Original game", lesson["id"])
        for entry in lesson.get("probes", []):
            add(entry[0], "Game probe", lesson["id"])
        for word in lesson.get("spelling_check", []):
            add(word, "Game spell", lesson["id"])
    for row in sounds:
        add(row["word"], "Game sound", row["lesson"])

    def check_forms(key, forms, kind):
        for form in forms.values():
            for mode in ("read", "spell"):
                items = form.get(mode, [])
                for item in [items] if isinstance(items, str) else items:
                    if isinstance(item, dict):
                        if "source_word" in item:
                            add(item["source_word"], "Comparison base", key)
                        item = item["word"]
                    add(item, kind + " " + mode, key)

    for key, forms in checks["words"].items():
        check_forms(key, forms, "Core")
    for key, forms in checks["letters"].items():
        check_forms(key, forms, "Letter")
    for item in checks["contrasts"]:
        check_forms(item["id"], {k: item[k] for k in ("A", "B")}, "Contrast")
    focus = checks["focus"]
    for key, card in focus["first_steps"]["letters"].items():
        for word in card["anchors"]:
            add(word, "Letter anchor", key)
    for key, route in focus["first_steps"]["words"].items():
        check_forms(key, route["forms"], "First steps")
    for key, route in focus["routes"].items():
        check_forms(key, route["forms"], "Recall" if route["kind"] == "recall" else "Focus")
    for key, route in focus["secondary"].items():
        for form in route["forms"].values():
            add(form["word"], "Subject spell", key)
            add(form["term"], "Subject text", key)
            for word in form["read"]:
                add(word, "Subject read", key)
    for section in ("consonants", "vowels", "alternatives"):
        for key, card in focus[section]["cards"].items():
            for form in card["forms"].values():
                for item in form:
                    for mode in card["modes"]:
                        add(item["word"], "Card " + mode, key)
                    if "base" in item:
                        add(item["base"], "Comparison base", key)
    return evidence, counts


def build():
    text = GUIDE.read_text(encoding="utf-8")
    course = read_json(DOC / "course.json")
    titles = {item["id"]: item.get("title") or item.get("name") or item.get("print")
              for section in ("oral", "letters", "lessons") for item in course[section]}
    rows, links = parse_guide(text, titles.keys())
    bank = read_json(families.BANK)
    stats = families.validate(bank)
    protected = families.protected_words()
    evidence, counts = word_evidence(course, read_json(DOC / "checks.json"), bank,
                                     read_json(families.GAME / "echo_valley_lessons.json"),
                                     read_json(families.GAME / "echo_valley_sound_check.json"))
    grades = defaultdict(list)
    for row in rows:
        for group in row["examples"]:
            for word in group["words"]:
                grades[word].append(row["grade"] + " · " + group["source"])
    kindergarten = {}
    for word, sentence, passage, role, note in table(text, "| --- | --- | --- | --- | --- |"):
        for field, first in (("Sentence", sentence), ("Passage", passage)):
            require(first == evidence[word].get(field, ["—"])[0], "Recheck " + field + " for " + word)
        kindergarten[word] = role + " · " + note
    require(set(kindergarten) == {w for w in grades if "K · CC" in grades[w]}, "Recheck RF.K.3c")
    words = []
    for word in sorted(set(grades) | {w for w, n in counts.items() if n >= 2}):
        places = evidence[word]
        state = "Protected" if word in protected else "Practice" if "Practice" in places else "Other"
        words.append({"word": word, "grades": grades.get(word, []), "state": state,
                      "count": counts[word], "places": places, "note": kindergarten.get(word, "")})
    summary = {"rows": len(rows), "examples": len(grades), "bank": stats["unique"],
               "recurring": sum(w["count"] >= 2 for w in words)}
    for state in ("Practice", "Protected", "Other"):
        summary[state] = sum(w["state"] == state and bool(w["grades"]) for w in words)
    return {"summary": summary, "rows": rows, "words": words, "titles": titles, "links": links}


def write(data, path, html):
    suffix = ".html" if html else ".json"
    inputs = {TEMPLATE.resolve(), families.BANK.resolve(), (DOC / "course.json").resolve(),
              (DOC / "checks.json").resolve()}
    require(path.suffix.lower() == suffix and path.resolve() not in inputs
            and families.GAME.resolve() not in path.resolve().parents, "Output destination")
    if html:
        template = TEMPLATE.read_text(encoding="utf-8")
        require(template.count("/*REVIEW*/null") == 1, "Report template")
        payload = json.dumps(data, ensure_ascii=False).replace("<", "\\u003c")
        content = template.replace("/*REVIEW*/null", payload)
    else:
        content = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    path.write_bytes(content.encode("utf-8"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--html", type=Path)
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()
    review = build()
    print(review["summary"])
    if args.html:
        write(review, args.html, True)
    if args.report:
        write(review, args.report, False)
