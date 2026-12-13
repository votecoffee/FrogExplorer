"""Audit the Spelling Bee and build an offline caller's sheet."""
import argparse
import json
from pathlib import Path
import random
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
PATTERN_WORDS = 12  # Three rounds of four, or six draws of two per side.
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


def sentence_parts(line):
    """Preserve capital letters in the two marked words and keep punctuation outside."""
    parts = re.split(r"\[([A-Za-z]+(?:'[A-Za-z]*)?)\]", line)
    require(len(parts) == 5 and line.endswith((".", "?", "!")) and line == line.strip()
            and not re.search(r"[\[\]{}_\n\r]", "".join(parts[::2]))
            and not re.search(r"[A-Za-z']\[|\][A-Za-z']|\]\[", line)
            and not any(root in line.lower() for root in families.RESERVED),
            "Invalid two-word sentence " + line)
    return parts


def validate_contrasts(levels, alternatives):
    """Check both versions of every possible four-word comparison."""
    models = set()
    sentence_words = set()
    sentences = set()
    for level in levels:
        prompts = {w: c for s in level["skills"] for w, c in s["items"]}
        groups = {}
        for skill in level["skills"]:
            for group in skill["patterns"]:
                members = frozenset(prompts.keys() & set(group["words"]))
                groups.update(dict.fromkeys(members, members))
        contrasts = level.get("contrasts")
        require(isinstance(contrasts, list) and contrasts, "Missing contrasts in " + level["id"])
        combinations, titles, covered = set(), set(), set()
        for item in contrasts:
            require(isinstance(item, dict), "Invalid contrast in " + level["id"])
            anchors = item.get("anchors")
            require(isinstance(anchors, list) and len(anchors) == 2
                    and all(isinstance(w, str) and w in groups for w in anchors),
                    "Need two library anchors in " + level["id"])
            sides = frozenset(groups[w] for w in anchors)
            require(len(sides) == 2 and sides not in combinations, "Repeated or identical patterns in " + level["id"])
            title, explain, model = (item.get(k) for k in ("title", "explain", "model"))
            require(all(isinstance(t, str) and t.strip() for t in (title, explain, model))
                    and title not in titles and model not in models and model.endswith((".", "?", "!"))
                    and not any(r in " ".join((title, explain, model)).lower() for r in families.RESERVED),
                    "Invalid contrast feedback in " + level["id"])
            require(set(anchors) <= set(re.findall(r"[a-z]+(?:'[a-z]*)?", model.lower())),
                    "Missing anchor in " + title)
            combinations.add(sides)
            titles.add(title)
            models.add(model)
            pool = frozenset.union(*sides)
            covered.update(pool)
            lines = item.get("sentences")
            require(isinstance(lines, list) and len(lines) == 2 and all(isinstance(s, str) for s in lines),
                    "Need two sentences in " + title)
            for line in lines:
                parts = sentence_parts(line)
                targets = {w.lower() for w in parts[1::2]}
                require(len(targets) == 2 and all(len(side & targets) == 1 for side in sides)
                        and targets.isdisjoint(anchors), "Wrong sentence targets in " + title)
                require(targets.isdisjoint(sentence_words), "Repeated sentence target in " + title)
                context = " ".join(parts[::2]).lower()
                require(pool.isdisjoint(re.findall(r"[a-z]+(?:'[a-z]*)?", context)),
                        "Visible comparison word in " + title)
                sentences.add("".join(parts))
                sentence_words.update(targets)
            for word in pool:
                for clue in (prompts[word], alternatives[word]):
                    text = clue.replace("{word}", " ").lower()
                    shown = pool.intersection(re.findall(r"[a-z]+(?:'[a-z]*)?", text))
                    require(not shown, f"Contrast clue for {word} shows another target {sorted(shown)}")
        require(covered == prompts.keys(), "Missing pattern comparison in " + level["id"])
    require(sentences.isdisjoint(models), "Reused comparison model")
    return len(models)


def validate(bank):
    require(bank["version"] == 1 and bank["levels"], "Invalid spelling bee bank")
    blocked = families.protected_words()
    ids = QUICK | {"my-review", "due-words", "related-words", "pattern-round", "mix", "contrast"}
    targets, prompts, links = set(), set(), set()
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
                require(len(members.intersection(words)) >= PATTERN_WORDS, "Need twelve library examples in " + title)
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
    contrasts = validate_contrasts(bank["levels"], alternatives)
    return {"levels": levels, "skills": skills, "library": len(targets), "recorded": len(recorded),
            "combined": len(targets | recorded), "lessons": len(links), "protected": len(blocked),
            "pairs": pairs, "review_sentences": len(alternatives), "patterns": pattern_count,
            "contrasts": contrasts, "sentence_practice": contrasts * 2, "sentence_targets": contrasts * 4}


def pattern_cards(bank):
    """Select three disjoint rounds per group. Exclude quick-only anchors."""
    for level in bank["levels"]:
        for skill in level["skills"]:
            primary = dict(skill["items"])
            for group in skill["patterns"]:
                pool = [w for w in group["words"] if w in primary]
                random.Random(skill["id"] + "/" + group["title"]).shuffle(pool)
                rounds = []
                for start in range(0, PATTERN_WORDS, 4):
                    clues = bank["review_sentences"] if start == 4 else primary
                    rounds.append([(w, clues[w].replace("{word}", w)) for w in pool[start:start+4]])
                yield level, skill, group, rounds


def build_patterns(bank, destination):
    report = validate(bank)
    require(destination.suffix.lower() == ".txt", "Choose a text file for pattern cards")
    lines = ["ECHO VALLEY   /   ONE PATTERN", "",
             f"{report['patterns']} patterns   ·   {report['patterns'] * 3} short rounds   ·   Caller’s copy", "",
             "Keep this sheet facing you. Try one set of four per visit.",
             "Say the word, read its sentence and repeat the word. For a new writer, share one word.",
             "Mark I for independent, H for helped, S for skipped and R for revisit.",
             "After the round, compare two spellings and invite a new sentence.",
             "Where more examples are available, use them for a later visit.",
             "P numbers refer to these pattern cards only. The mixed and sentence cards have separate numbers.",
             "These practice words can appear in other activities. Use separate materials for assessment."]
    for n, (level, skill, group, rounds) in enumerate(pattern_cards(bank), 1):
        lines.extend(["", "═" * 78, f"P{n:03d}   {group['title']}",
                      f"{level['title']}   /   {skill['title']}   ·   {level['band']}"])
        for i, batch in enumerate(rounds, 1):
            lines.extend(["", f"Round {i}   Date __________   Independent ___ / 4   Support __________________"])
            lines.extend(f" [  ]  {word:20}  {sentence}" for word, sentence in batch)
        seen = {word for batch in rounds for word, _ in batch}
        extra = [(w, c) for w, c in skill["items"] if w in group["words"] and w not in seen]
        if extra:
            lines.extend(["", "More practice"])
            lines.extend(f" [  ]  {word:20}  {clue.replace('{word}', word)}" for word, clue in extra)
        lines.extend(["", skill["tip"], group["write"], "Notes    " + "_" * 68])
    destination.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))


def comparison_cards(bank):
    """Make six reproducible rounds with both model words in the first round."""
    for level in bank["levels"]:
        prompts = {w: c for s in level["skills"] for w, c in s["items"]}
        groups = {w: group for s in level["skills"] for group in s["patterns"] for w in group["words"]}
        for entry in level["contrasts"]:
            rng = random.Random(" ".join(entry["anchors"]))
            held = {w.lower() for line in entry["sentences"] for w in sentence_parts(line)[1::2]}
            sides = []
            for anchor in entry["anchors"]:
                pool = [w for w in groups[anchor]["words"] if w != anchor and w in prompts]
                # Keep the four sentence targets out of at least the first five printed rounds.
                rng.shuffle(pool)
                pool.sort(key=held.__contains__)
                sides.append([anchor, *pool[:PATTERN_WORDS - 1]])
            rounds = []
            for i in range(PATTERN_WORDS // 2):
                context = prompts if i % 2 == 0 else bank["review_sentences"]
                batch = [(word, context[word].replace("{word}", word), side)
                         for side, words in enumerate(sides) for word in words[2*i:2*i+2]]
                rng.shuffle(batch)
                rounds.append(batch)
            yield level, entry, [groups[a]["title"] for a in entry["anchors"]], rounds


def build_cards(bank, destination):
    report = validate(bank)
    require(destination.suffix.lower() == ".txt", "Choose a text file for comparison cards")
    index = ["ECHO VALLEY   /   MIX TWO PATTERNS", "",
             f"{report['contrasts']} comparisons   ·   {6 * report['contrasts']} short rounds   ·   Caller’s copy", "",
             "Keep this page facing you. Give one round at a time. Do not announce the groups.",
             "Say each word, read its sentence and repeat the word. A helper may write for a young learner.",
             "Mark I for independent, H for helped or R for revisit. Note a skip separately.",
             "After the round, use the key to count independent spellings for each group.",
             "For sentence practice use the matching card number before round six, which can reuse its words.",
             "Read the model together, cover it and invite a new sentence using both patterns.",
             "Use the same words only for practice. Choose independent material for placement.", "",
             "CONTENTS"]
    pages = []
    previous = None
    for number, (level, entry, sides, rounds) in enumerate(comparison_cards(bank), 1):
        heading = f"{number:03d}   {entry['title']}"
        if level["id"] != previous:
            index.extend(["", level["title"] + "   ·   " + level["band"]])
            previous = level["id"]
        index.append(heading)
        pages.extend(["", "═" * 78, heading, level["title"] + "   ·   " + level["band"],
                      f"A   {sides[0]}      /      B   {sides[1]}"])
        for i, batch in enumerate(rounds, 1):
            pages.extend(["", f"Round {i}   Date _____________    Independent   A ___ / 2    B ___ / 2"])
            for word, sentence, side in batch:
                pages.append(f" [  ]  {word:20}  {sentence}")
            pages.append(" Key in order    " + "   ".join("AB"[side] for _, _, side in batch))
        pages.extend(["", "After spelling    " + entry["model"], entry["explain"],
                      "New sentence or notes    ______________________________________________"])
    destination.write_bytes(("\n".join(index + pages) + "\n").encode("utf-8"))


def build_sentences(bank, destination):
    report = validate(bank)
    require(destination.suffix.lower() == ".txt", "Choose a text file for sentence cards")
    lines = ["ECHO VALLEY   /   SENTENCE PRACTICE", "",
             f"{report['contrasts']} cards   ·   {report['sentence_practice']} sentences   ·   Caller’s copy", "",
             "Find the number on the matching comparison card. Try A now and B on a later visit.",
             "Keep this page facing you. Say the whole sentence, pause and repeat it naturally.",
             "Ask for the whole sentence on paper, or read the frame aloud and ask for the two spellings.",
             "For a beginning learner, write together or stop after one word. Record help separately.",
             "If the learner reads the sentence first, mark Read and cover instead of Dictation.",
             "Check each spelling separately. Discuss meaning, capitalization and punctuation afterward.",
             "The first five printed rounds on the matching card leave these four words for later.",
             "Other practice may have shown them. Keep these results separate from placement."]
    for number, (level, entry, labels, _) in enumerate(comparison_cards(bank), 1):
        lines.extend(["", "═" * 78, f"{number:03d}   {entry['title']}", level["title"] + "   ·   " + level["band"]])
        sides = {w: labels[i] for i, a in enumerate(entry["anchors"]) for s in level["skills"]
                 for g in s["patterns"] if a in g["words"] for w in g["words"]}
        for letter, line in zip("AB", entry["sentences"]):
            parts = sentence_parts(line)
            lines.extend(["", f"Sentence {letter}   Date __________    [ ] Dictation   [ ] Read and cover   [ ] Together",
                          "".join(parts), "Frame    " + "____".join(parts[::2])])
            for i, word in enumerate(parts[1::2], 1):
                lines.append(f" {i}   {word}   ·   {sides[word.lower()]}   [ ] Correct   [ ] Helped   [ ] Revisit")
        lines.extend(["", "Compare after both attempts    " + entry["model"], entry["explain"],
                      "Invite a new sentence with one word from each group. Note any support.",
                      "Notes    __________________________________________________________________"])
    destination.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))


def build_html(bank, destination, *, start_sentences=False):
    validate(bank)
    html = TEMPLATE.read_text(encoding="utf-8")
    require(destination.suffix.lower() == ".html" and destination.resolve() != TEMPLATE.resolve()
            and html.count("/*BANK*/null") == 1 and html.count("/*REVIEW*/null") == 1,
            "Choose a separate HTML destination")
    data = json.dumps(bank["levels"], ensure_ascii=False).replace("<", "\\u003c")
    review = json.dumps(bank["review_sentences"], ensure_ascii=False).replace("<", "\\u003c")
    page = html.replace("/*BANK*/null", data).replace("/*REVIEW*/null", review)
    if start_sentences:
        require(page.count('data-start="caller"') == 1, "Missing caller start screen")
        page = page.replace('data-start="caller"', 'data-start="sentences"')
    destination.write_bytes(page.encode("utf-8"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--html", type=Path, help="Build a standalone caller's sheet")
    parser.add_argument("--start-sentences", action="store_true", help="Open the HTML in sentence practice")
    parser.add_argument("--patterns", type=Path, help="Build three printable rounds per pattern (.txt)")
    parser.add_argument("--cards", type=Path, help="Build six printable rounds per comparison (.txt)")
    parser.add_argument("--sentences", type=Path, help="Build paired sentence practice cards (.txt)")
    args = parser.parse_args()
    if args.start_sentences and not args.html:
        parser.error("--start-sentences requires --html")
    outputs = [p.resolve() for p in (args.cards, args.sentences, args.patterns) if p]
    if len(set(outputs)) != len(outputs):
        parser.error("Choose different files for patterns, comparisons and sentences")
    bank = read_json(BANK)
    report = validate(bank)
    print({k: (len(v) if isinstance(v, dict) else v) for k, v in report.items()})
    if args.html:
        build_html(bank, args.html, start_sentences=args.start_sentences)
    if args.patterns:
        build_patterns(bank, args.patterns)
    if args.cards:
        build_cards(bank, args.cards)
    if args.sentences:
        build_sentences(bank, args.sentences)
