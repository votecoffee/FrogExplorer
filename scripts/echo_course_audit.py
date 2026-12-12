"""Report exact-word overlap and selected balance checks for Echo Valley. Read only."""
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "docs/echo-valley"
DATA = ROOT / "game/data"


def words(text):
    return set(re.findall(r"[a-z]+(?:['-][a-z]+)*", text.lower().replace("’", "'")))


def read(path):
    return json.loads(path.read_bytes())


def analyze():
    content = read(DOC / "course.json")
    checks = read(DOC / "checks.json")
    targets = {}
    context = {}
    pools = defaultdict(set)
    cases = []
    for code, forms in checks["words"].items():
        for form, record in forms.items():
            for task, entries in record.items():
                for i, item in enumerate(entries):
                    word = (item if task == "read" else item["word"]).lower()
                    if word in targets:
                        raise ValueError("Duplicate target " + word)
                    targets[word] = f"{code}.{form}.{task}.{i}"
                    if task == "spell":
                        context[word] = words(item["context"]) - {word}
    for row in content["lessons"]:
        pools["practice"] |= words(" ".join([*row["guide"], row["read"], row["spell"], row["sentence"]]))
        pools["model text including instructions"] |= words(row["model"])
    for row in content["chapters"]:
        pools["chapter passages"] |= words(row["passage"])
    for row in content["letters"]:
        pools["letter examples"].update([row["model"], row["guide"]])
    for row in checks["contrasts"]:
        for form in "AB":
            pools["contrast targets"].update([row[form]["spell"], row[form]["read"]])
            if row[form]["spell"] == row[form]["read"]:
                cases.append(row["id"] + "." + form)
    for forms in checks["letters"].values():
        for form in forms.values():
            pools["letter check anchors"].update(form["spell"])
    for row in read(DATA / "echo_valley_stories.json"):
        pools["game story text"] |= words(" ".join(row["sentences"]))
    for row in read(DATA / "echo_valley_lessons.json")["lessons"]:
        for trial in row["practice"]:
            pools["game distractors"].add(trial[1])
        for trial in row.get("probes", []):
            pools["game distractors"].update(trial[1:])
    pools["dictation context excluding own target"] = set().union(*context.values())
    pools["other routes combined"] = set().union(*pools.values())
    lessons = {r["id"]: r for r in content["lessons"]}
    results = {}
    for name, pool in pools.items():
        hits = sorted(pool & targets.keys())
        byform = {form: sum(targets[w].split(".")[1] == form for w in hits) for form in "AB"}
        results[name] = dict(total=len(hits), **byform, hits={w: targets[w] for w in hits})
    # Compare two lesson orders only. Include word practice and sentences, excluding other pools.
    by_id = list(lessons)
    manual = by_id[:7] + ["F010", "F008", "F009"] + by_id[10:32] + by_id[39:49] + by_id[32:39] + by_id[49:]
    orders = {}
    for label, order in [("file", by_id), ("course.md suggested base sequence", manual)]:
        prior, hits = set(), {}
        for code in order:
            lesson = lessons[code]
            for w in prior & targets.keys():
                if targets[w].startswith(code + ".B."):
                    hits[w] = targets[w]
            prior |= words(" ".join([*lesson["guide"], lesson["read"], lesson["spell"], lesson["sentence"]]))
        orders[label] = dict(sorted(hits.items()))
    # These are selected spelling probes. They do not infer sound or correctness from letters.
    contrasts = {}
    for number, pattern in [(37, "ch"), (41, "all"), (48, "se$"), (55, "ey$"), (73, "aw"),
                            (80, "wor"), (83, "ear"), (86, "ire$"), (87, "^a"), (96, "el$"),
                            (105, "ing$"), (109, "'s$")]:
        key = f"F{number:03}"
        contrasts[key + " " + pattern] = {f: [w for w, k in targets.items()
                                                if k.startswith(key + "." + f) and re.search(pattern, w)]
                                            for f in "AB"}
    return {
        "inputs": {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in
                   (DOC / "course.json", DOC / "checks.json", DATA / "echo_valley_lessons.json",
                    DATA / "echo_valley_stories.json")},
        "targets": len(targets), "pools": results, "same_word_in_contrast": cases,
        "B_in_earlier_practice": orders, "selected_literal_spellings": contrasts,
        "invented_label_lessons": sorted(checks["novel"]),
        "note": "Exact matches flag possible exposure only. No player history, timing, pronunciation, family similarity or effectiveness is inferred."
    }


if __name__ == "__main__":
    print(json.dumps(analyze(), indent=2, ensure_ascii=False))
