"""Build two independent clue sheets and a separate comparison copy for More practice."""
import argparse
import hashlib
import json
from pathlib import Path

if __package__:
    from . import echo_spelling_bee as bee
else:
    import echo_spelling_bee as bee

TEMPLATE = bee.DOC / "clue-review.html"
NAMES = ("Echo-Valley-Clues-Compare.html", "Echo-Valley-Clues-Helper-1.html",
         "Echo-Valley-Clues-Helper-2.html")


def fingerprint(value):
    source = json.dumps(value, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    return hashlib.sha256(source.encode("utf-8")).hexdigest()


def packets(bank):
    """Preserve Bee assignments. Hide level, spelling pattern and position from helpers."""
    bee.validate(bank)
    checks = bee.read_json(bee.CHECKS)
    cards = bee.check_cards(bank, checks)
    lessons = bee.lesson_cards(bank, bee.read_json(bee.LESSONS), checks)
    practice = bee.practice_sets(bank, cards, lessons)
    # Neutral codes stay put when a sentence changes. Changing any material invalidates
    # the edition so a revised clue cannot silently inherit a previous judgment.
    codes = {key: f"C{i:03}" for i, key in enumerate(sorted(practice, key=fingerprint), 1)}
    result = []
    for key, level, skill, group, _, _ in cards:
        first = dict(skill["items"])
        items = []
        for batch, words in enumerate(practice[key], 1):
            for position, word in enumerate(words, 1):
                frames = [first[word], bank["review_sentences"][word]]
                count = len(word.replace("'", ""))
                hint = f"Starts with {word[0]} · {count} letters"
                if "'" in word:
                    hint += " and an apostrophe"
                items.append({"target": word, "batch": batch, "position": position, "hint": hint,
                              "lines": [f.replace("{word}", "____") for f in frames]})
        # Readers see the whole packet, unlike the caller's individual sets.
        visible = set().union(*(bee.visible_words(line) for item in items for line in item["lines"]))
        bee.require(not visible.intersection(item["target"] for item in items),
                    "Clues disclose an answer in " + key)
        items.sort(key=lambda entry: fingerprint([key, entry["batch"], entry["position"]]))
        for i, item in enumerate(items, 1):
            item["id"] = f"{codes[key]}-{i:02}"
        result.append({"code": codes[key], "pattern": key, "title": group["title"],
                       "level": level["title"], "items": items})
    return result


def edition_for(pages, role):
    bee.require(role in (0, 1, 2), "Unknown role")
    if not role:
        cards = pages
    else:
        # Construct a separate public payload by allowlist. There is no hidden answer
        # map, learner record, lesson text or check key in either helper download.
        cards = []
        for page in sorted(pages, key=lambda p: p["code"]):
            items = [{field: item[field] for field in ("id", "hint", "lines")} for item in page["items"]]
            cards.append({"code": page["code"], "items": items if role == 1 else items[::-1]})
    return {"edition": fingerprint(pages)[:20], "role": role, "cards": cards}


def build(bank, folder):
    pages = packets(bank)
    template = TEMPLATE.read_text(encoding="utf-8")
    marker = "/*CLUE_DATA*/null"
    bee.require(template.count(marker) == 1, "Missing clue template placeholder")
    folder.mkdir(parents=True, exist_ok=True)
    for role, name in enumerate(NAMES):
        payload = json.dumps(edition_for(pages, role), ensure_ascii=False, separators=(",", ":"))
        html = template.replace(marker, payload.replace("<", "\\u003c"))
        (folder / name).write_text(html, encoding="utf-8", newline="\n")
    return pages


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="Output folder for the three standalone HTML files")
    args = parser.parse_args()
    pages = build(bee.read_json(bee.BANK), args.folder)
    print(f"{len(pages)} packets, {sum(len(p['items']) for p in pages)} prompts, "
          f"edition {fingerprint(pages)[:20]}")
