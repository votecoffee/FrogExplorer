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
VISITS = DOC / "spelling-visits.js"
CHECKS = GAME_DATA / "spelling_checks.json"
STARTS = GAME_DATA / "spelling_starts.json"
START_PANEL = DOC / "spelling-starts.js"
CHECK_PANEL = DOC / "spelling-checks.js"
LESSONS = GAME_DATA / "spelling_lessons.json"
LESSON_PANEL = DOC / "spelling-lessons.js"
PRACTICE_PANEL = DOC / "spelling-practice.js"
ROUND_SIZE = 8
SKILL_ROUNDS = 3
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
    "contractions": "(?:n't|'s)$", "more-contractions": "'", "possession": "'s?$",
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


def visible_words(clue):
    """Compare complete words, including contractions and plural possessives."""
    text = clue.replace("{word}", " ").replace("’", "'").lower()
    return set(re.findall(r"[a-z]+(?:'[a-z]*)?", text))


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
            require(set(anchors) <= visible_words(model),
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
                require(pool.isdisjoint(visible_words(context)),
                        "Visible comparison word in " + title)
                sentences.add("".join(parts))
                sentence_words.update(targets)
            for word in pool:
                for clue in (prompts[word], alternatives[word]):
                    shown = pool.intersection(visible_words(clue))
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
        require(word not in visible_words(sentence), "Answer in clue for " + word)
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
            require(skills[code] >= ROUND_SIZE * SKILL_ROUNDS, "Need three rounds in " + code)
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
    # A live draw can mix any eight skills, independently of the printed visits.
    for level in bank["levels"]:
        owners = {w: skill["id"] for skill in level["skills"] for w, _ in skill["items"]}
        starter = level.get("starter")
        require(isinstance(starter, dict) and all(isinstance(starter.get(k), str) and starter[k].strip()
                for k in ("title", "after")), "Need a starter title and follow-up in " + level["id"])
        words = starter.get("words")
        require(isinstance(words, list) and len(words) == ROUND_SIZE
                and all(isinstance(w, str) and w in owners for w in words) and len(set(words)) == ROUND_SIZE
                and 2 <= len({owners[w] for w in words}) <= 3, "Invalid starter words in " + level["id"])
        for skill in level["skills"]:
            members = {word for word, _ in skill["items"]}
            for word, primary in skill["items"]:
                for clue in (primary, alternatives[word]):
                    shown = owners.keys() & visible_words(clue)
                    require(members.isdisjoint(shown), "Skill clue shows another answer for " + word)
                    require(not shown, f"Mixed level clue for {word} shows another target {sorted(shown)}")
                    if skill["id"] == "contractions" and word.endswith("'s"):
                        require("{word} not " in clue, "Expected contracted is followed by not for " + word)
    return {"levels": levels, "skills": skills, "library": len(targets), "recorded": len(recorded),
            "combined": len(targets | recorded), "lessons": len(links), "protected": len(blocked),
            "pairs": pairs, "review_sentences": len(alternatives), "patterns": pattern_count,
            "contrasts": contrasts, "sentence_practice": contrasts * 2, "sentence_targets": contrasts * 4}


def skill_batches(skill):
    """Balance practice groups and give members of a correction pair different visits."""
    rng = random.Random(skill["id"])
    rows = dict(skill["items"])
    pools = []
    for group in skill["patterns"]:
        pool = [w for w in group["words"] if w in rows]
        rng.shuffle(pool)
        pools.append(pool)
    # The fixed mixed visits have room for 24 words per skill. Add focused
    # visits for longer skills so every spelling still has a printed turn.
    mixed_slots = ROUND_SIZE * SKILL_ROUNDS
    rounds = max(SKILL_ROUNDS, (len(rows) - mixed_slots + ROUND_SIZE - 1) // ROUND_SIZE)
    count = rounds * ROUND_SIZE
    require(all(len(pool) >= len(range(i, count, len(pools))) for i, pool in enumerate(pools)),
            "Insufficient words for balanced visits in " + skill["id"])
    # Deal continuously across visits so a three-group skill rotates the extra slots.
    plan = [pools[i % len(pools)].pop() for i in range(count)]
    partners = {w: other for a, b in skill.get("pairs", []) for w, other in ((a, b), (b, a))}
    for i, word in enumerate(plan):
        start = i // ROUND_SIZE * ROUND_SIZE
        batch = plan[start:start+ROUND_SIZE]
        if partners.get(word) not in batch:
            continue
        # Keep the group counts unchanged. The moved word's partner stays in this batch.
        swap = next((j for j in range(i % len(pools), len(plan), len(pools))
                     if j // ROUND_SIZE != i // ROUND_SIZE and partners.get(plan[j]) not in batch), None)
        require(swap is not None, "Cannot separate correction pair for " + word)
        plan[i], plan[swap] = plan[swap], word
    batches = []
    for i in range(0, len(plan), ROUND_SIZE):
        batch = plan[i:i+ROUND_SIZE]
        rng.shuffle(batch)
        batches.append([(word, rows[word]) for word in batch])
    return batches


def level_batches(level, alternatives):
    """Use all remaining words first, then revisit the skill sheets in new contexts."""
    count = ROUND_SIZE * SKILL_ROUNDS
    rows = [[] for _ in range(count)]

    # Validation rules out answer leaks across the whole level before scheduling.
    for skill in level["skills"]:
        practiced = [w for batch in skill_batches(skill) for w, _ in batch]
        remaining = [(w, c) for w, c in skill["items"] if w not in practiced]
        require(len(remaining) <= count, "More mixed visits needed for " + skill["id"])
        column = remaining + [(w, alternatives[w]) for w in practiced[:count-len(remaining)]]
        for row, (word, clue) in zip(rows, column):
            row.append((word, clue, skill["id"]))
    rng = random.Random(level["id"])
    for row in rows:
        rng.shuffle(row)
    return rows


def visit_positions(level, batches):
    """Index the mixed answer slots by skill, retaining the level's column order."""
    skills = [s["id"] for s in level["skills"]]
    for batch in batches:
        positions = {key: i for i, (_, _, key) in enumerate(batch, 1)}
        require(len(batch) == len(skills) and positions.keys() == set(skills),
                "Need one item per skill on each mixed visit in " + level["id"])
        yield [positions[key] for key in skills]


def build_visits(bank, destination):
    report = validate(bank)
    require(destination.suffix.lower() == ".txt", "Choose a text file for skill visits")
    numbers = {key: f"S{i:03d}" for i, key in enumerate(report["skills"], 1)}
    lines = ["ECHO VALLEY   /   EIGHT WORDS AT A TIME", "",
             "Use one short visit at a time. Read the word, read the sentence, then repeat the word.",
             "Try fewer words or write together as needed. Keep this key facing the helper.",
             "Mark I for independent, H for helped, S for skipped or R for revisit.",
             "Use the S cards for one skill or the M visits for one word from each skill.",
             "A mixed visit can revisit an earlier skill word in a different sentence.",
             "Use the records at the end to follow each skill across the fixed mixed visits.",
             "Follow the key after each mix to find a skill to practice. Keep placement separate.", ""]
    for n, level in enumerate(bank["levels"], 1):
        ids = [numbers[s["id"]] for s in level["skills"]]
        lines.append(f"{ids[0]} to {ids[-1]}    M{n:02d}    {level['title']}    {level['band']}")

    def visit(i, batch):
        lines.extend(["", f"Visit {i:02d}   Date __________    Independent ___ / 8    Support _______________"])
        for word, clue, *_ in batch:
            lines.append(f" [  ]  {word:20}  {clue.replace('{word}', word)}")

    for level in bank["levels"]:
        for skill in level["skills"]:
            lines.extend(["", "═" * 78, f"{numbers[skill['id']]}   {skill['title']}", level["title"]])
            for i, batch in enumerate(skill_batches(skill), 1):
                visit(i, batch)
            lines.extend(["", "After spelling    " + skill["tip"],
                          "Ask for a new sentence. Note the learner’s explanation and any help."])
    records = []
    for n, level in enumerate(bank["levels"], 1):
        lines.extend(["", "═" * 78, f"M{n:02d}   {level['title']}    /    Mixed visits"])
        lines.extend(f"{numbers[s['id']]}   {s['title']}" for s in level["skills"])
        batches = level_batches(level, bank["review_sentences"])
        for i, batch in enumerate(batches, 1):
            visit(i, batch)
            lines.append(" Skill key in order    " + "   ".join(numbers[k] for _, _, k in batch))
        records.extend(["", "═" * 78, f"M{n:02d}   {level['title']}    /    Mixed visit record",
                        "Use only with the matching fixed visits. Each number is a word position, 1 to 8.",
                        "Mark I for independent, H for helped, S for skipped or R for revisit.", ""])
        records.extend(f"{numbers[s['id']]}   {s['title']}" for s in level["skills"])
        records.extend(["", "Visit   Date      " + "   ".join(numbers[s["id"]] for s in level["skills"])])
        for i, positions in enumerate(visit_positions(level, batches), 1):
            records.append(f"  {i:02d}    ______    " + "   ".join(f"{slot} __" for slot in positions))
        records.extend(["", "Skill to practice ______   Spelling observed ______________________________",
                        "Support used ___________   New example to try later ______________________",
                        "Leave untried items blank. Keep these notes separate from placement."])
    lines.extend(records)
    destination.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))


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


def focus_word(marked, key):
    require(isinstance(marked, str) and "[" in marked
            and re.fullmatch(r"(?:[a-z']|\[[a-z']+\])+", marked), "Invalid focus marks in " + key)
    return marked.replace("[", "").replace("]", "")


def check_cards(bank, records):
    """Bind each pair of helper checks to the matching P card in printed order."""
    groups = [(level, skill, group) for level in bank["levels"]
              for skill in level["skills"] for group in skill["patterns"]]
    require(isinstance(records, list) and len(records) == len(groups), "Need two checks per pattern")
    seen = set()
    cards = []
    for i, ((level, skill, group), row) in enumerate(zip(groups, records), 1):
        key = f"P{i:03d}"
        require(isinstance(row, dict) and set(row) == {"skill", "pattern", "focus", "a", "b"}
                and row["skill"] == skill["id"] and row["pattern"] == group["title"],
                "Wrong check for " + key)
        require(isinstance(row["focus"], str) and row["focus"].strip()
                and not any(root in row["focus"].lower() for root in families.RESERVED),
                "Missing or reserved focus in " + key)
        primary = dict(skill["items"])
        forms = []
        for form, clues in (("a", primary), ("b", bank["review_sentences"])):
            require(isinstance(row[form], list) and len(row[form]) == 3, "Need three words in " + key)
            items = []
            for marked in row[form]:
                word = focus_word(marked, key)
                require(word in group["words"] and word in primary and word not in seen,
                        "Repeated or misplaced check word in " + key)
                seen.add(word)
                items.append((word, marked, clues[word]))
            forms.append(items)
        answers = {w for form in forms for w, _, _ in form}
        notes = " ".join([skill["title"], skill["tip"], group["title"], row["focus"]])
        require(not visible_words(notes) & answers, "Check answer in heading or teaching note for " + key)
        require(all(not visible_words(clue) & answers for form in forms for _, _, clue in form),
                "Check answer in sentence for " + key)
        cards.append((key, level, skill, group, row["focus"], forms))
    return cards


def build_checks(bank, destination):
    validate(bank)
    require(destination.suffix.lower() == ".txt", "Choose a text file for pattern checks")
    lines = ["ECHO VALLEY   /   SPELLING BEE   /   PATTERN CHECKS", "",
             "Keep the key facing the helper. Say the word, read its sentence and say the word again.",
             "Try one to three words in A. Use B on a later visit. Brackets show the focus letters.",
             "W  Whole word unaided     F  Only the focus confirmed unaided     R  Revisit the focus",
             "H  Help given             S  Skipped                           Leave untried words blank.",
             "Practice words may be familiar. Keep these marks separate from placement."]
    for key, level, skill, group, focus, forms in check_cards(bank, read_json(CHECKS)):
        lines += ["", "=" * 78, key + "    " + group["title"], level["title"] + "   /   " + skill["title"],
                  "Lessons    " + ", ".join(skill["lessons"]), focus]
        for name, items in zip("AB", forms):
            lines += ["", name + "    Date ______________"]
            lines += [f" [  ]  {marked:25}  {clue.replace('{word}', word)}" for word, marked, clue in items]
        lines += ["", "After spelling    " + group["write"], "Notes    " + "_" * 68]
    destination.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))


def lesson_cards(bank, records, checks):
    """Pair the helper's model, guided word and independent try with each A/B key."""
    cards = check_cards(bank, checks)
    require(isinstance(records, list) and len(records) == len(cards), "Need one lesson per pattern")
    titles = {r["id"]: r["title"] for r in read_json(DOC / "course.json")["lessons"]}
    used = {w for *_, forms in cards for items in forms for w, _, _ in items}
    lessons = []
    for (key, level, skill, group, _, forms), record in zip(cards, records):
        require(isinstance(record, dict) and set(record) == {"skill", "pattern", "lesson", "teach", "examples", "clue"}
                and record["skill"] == skill["id"] and record["pattern"] == group["title"],
                "Wrong lesson for " + key)
        link, move, examples = record["lesson"], record["teach"], record["examples"]
        require(link in skill["lessons"] and link in titles and link != "F077", "Invalid course link in " + key)
        require(isinstance(move, str) and move.strip() and not any(r in move.lower() for r in families.RESERVED),
                "Missing or reserved teaching prompt in " + key)
        require(isinstance(examples, list) and len(examples) == 3, "Need three lesson words in " + key)
        primary = dict(skill["items"])
        answers = {w for items in forms for w, _, _ in items}
        partners = {x: y for a, b in skill.get("pairs", []) for x, y in ((a, b), (b, a))}
        words = [focus_word(marked, key) for marked in examples]
        for word in words:
            require(word in group["words"] and word in primary and word not in used
                    and partners.get(word) not in answers, "Repeated, paired or misplaced lesson word in " + key)
            used.add(word)
        last = words[-1]
        clue = record["clue"]
        require(isinstance(clue, str) and clue.strip() and not any(r in clue.lower() for r in families.RESERVED)
                and not visible_words(clue) & (answers | set(words)), "Missing or revealing meaning clue in " + key)
        require(not answers & visible_words(move)
                and not set(words[1:]) & visible_words(move + " " + group["title"])
                and all(last not in w and w not in last and partners.get(w) != last for w in words[:2]),
                "Compared word or answer in lesson prompt for " + key)
        require(all(not visible_words(primary[w]) & (answers | set(words)) for w in words),
                "Lesson or check answer in sentence for " + key)
        lessons.append({**record, "key": key, "level": level["id"], "title": titles[link]})
    return lessons


def build_lessons(bank, destination):
    validate(bank)
    require(destination.suffix.lower() == ".txt", "Choose a text file for pattern lessons")
    lessons = lesson_cards(bank, read_json(LESSONS), read_json(CHECKS))
    primary = {w: clue for level in bank["levels"] for skill in level["skills"] for w, clue in skill["items"]}
    lines = ["ECHO VALLEY   /   SPELLING BEE   /   PATTERN LESSONS", "",
             "Keep the key facing the helper. Brackets mark the focus. Show only the word you are teaching.",
             "Model the first spelling. Work together on the second. Cover both and dictate the third.",
             "Use the complete sentence between repetitions of the target. Stop after one word if needed.",
             "If the focus was right, compare the other letters first. Give less help on a later attempt.",
             "Use the matching P check on another day. All examples are practice words."]
    for row in lessons:
        lines += ["", "=" * 78, row["key"] + "    " + row["pattern"],
                  "Course connection    " + row["lesson"] + "    " + row["title"], row["teach"], ""]
        for label, marked in zip(("Show", "Together", "Try alone"), row["examples"]):
            word = focus_word(marked, row["key"])
            lines.append(f" {label:10}  {marked:24}  " + primary[word].replace("{word}", word))
        lines += ["", "Meaning clue    " + row["clue"],
                  "Use one word in a new sentence. A helper can write it down.",
                  "Next visit    " + "_" * 60]
    destination.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))


def practice_sets(bank, cards, lessons):
    """Use the remaining library words in order. Split a last four as two pairs."""
    primary = {word: frame for level in bank["levels"] for skill in level["skills"]
               for word, frame in skill["items"]}
    used = set()
    practice = {}
    require(len(cards) == len(lessons), "Practice needs all checks and lessons")
    for (key, _, _, group, _, forms), lesson in zip(cards, lessons):
        require(lesson["key"] == key, "Wrong practice lesson for " + key)
        checks = {word for form in forms for word, _, _ in form}
        models = {focus_word(marked, key) for marked in lesson["examples"]}
        words = [w for w in group["words"] if w in primary and w not in checks | models]
        require(len(words) >= 3, "Need three more practice words in " + key)
        protected = checks | set(words)
        for word in words:
            require(word not in used, "Repeated practice word in " + key)
            used.add(word)
            for frame in (primary[word], bank["review_sentences"].get(word)):
                require(isinstance(frame, str) and frame.count("{word}") == 1
                        and not visible_words(frame) & protected, "Revealing practice sentence in " + key)
        batches = []
        while words:
            size = 2 if len(words) == 4 else 3
            batches.append(words[:size])
            words = words[size:]
        practice[key] = batches
    return practice


def build_practice(bank, destination):
    validate(bank)
    require(destination.suffix.lower() == ".txt", "Choose a text file for more practice")
    checks = read_json(CHECKS)
    cards = check_cards(bank, checks)
    lessons = lesson_cards(bank, read_json(LESSONS), checks)
    practice = practice_sets(bank, cards, lessons)
    lines = ["ECHO VALLEY   /   SPELLING BEE   /   MORE PRACTICE", "",
             "Helper copy. Keep the spellings covered. Choose the P number from the teaching plan.",
             "Say the word, read a sentence and repeat the word. Use the second sentence if needed.",
             "Try one word or one short set. Accept a pause. Compare the spelling, cover it and retry.",
             "Choose a different set next time if one is available. Save the pattern checks for another day.",
             "These are practice examples. They may also appear in regular rounds.", ""]
    for key, level, skill, group, _, _ in cards:
        primary = dict(skill["items"])
        lines += ["=" * 78, key + "    " + group["title"], level["title"] + "    /    " + skill["title"],
                  "After spelling    " + group["write"]]
        for number, batch in enumerate(practice[key], 1):
            lines += ["", f" Set {number} of {len(practice[key])}"]
            for word in batch:
                lines += ["  " + word, "    " + primary[word].replace("{word}", word),
                          "    " + bank["review_sentences"][word].replace("{word}", word)]
        if key == "P126":
            lines += ["", " Another day    Say the full form. Ask for the contraction in dialogue.",
                      "  You must have heard the thunder.    must've",
                      "  How have the seedlings grown since Monday?    how've",
                      "  There have been three bus delays this week.    there've",
                      " Ask which letters the apostrophe replaces. Try a new sentence aloud.",
                      " These are the same spellings in new sentences. Accept the full forms too."]
        lines += ["", " Next visit    " + "_" * 60, ""]
    destination.write_bytes(("\n".join(lines)).encode("utf-8"))


def validate_starts(bank, cards, guide):
    """Bind a short list to valid P cards without creating another check bank."""
    def strings(row, names):
        return isinstance(row, dict) and all(isinstance(row.get(k), str) and row[k].strip() for k in names)

    require(isinstance(guide, dict) and set(guide) == {"play", "settings", "levels", "actions"},
            "Invalid starting guide")
    play, settings, levels, actions = (guide[k] for k in ("play", "settings", "levels", "actions"))
    require(isinstance(play, list) and len(play) == 4
            and all(strings(row, ("title", "invite", "later")) and set(row) == {"title", "invite", "later"}
                    for row in play), "Preschool needs four unscored invitations")
    require(isinstance(actions, dict) and set(actions) == {"open", "again", "repeat", "mixed",
                                                         "part", "help", "whole", "skip"}
            and all(strings(item, ("title", "note")) for item in actions.values()), "Invalid starting advice")
    require(isinstance(settings, list) and len(settings) == 5
            and isinstance(levels, list) and len(levels) == len(bank["levels"]), "Missing starting routes")
    by_key = {key: (level["id"], skill["id"], forms) for key, level, skill, _, _, forms in cards}
    bands = {"early": 2, "basic": 4, "upper": 6, "middle": 4, "secondary": 4}
    for n, route in enumerate(settings + levels):
        require(strings(route, ("id", "coach")) and isinstance(route.get("patterns"), list), "Invalid route")
        keys = route["patterns"]
        require(all(isinstance(key, str) and key in by_key for key in keys)
                and len(keys) == len(set(keys)), "Unknown or duplicate starting pattern")
        if n < len(settings):
            require(strings(route, ("title", "band")) and route["id"] == list(bands)[n]
                    and len(keys) == bands[route["id"]], "Invalid starter for " + route["id"])
        else:
            level = bank["levels"][n - len(settings)]
            require(route["id"] == level["id"] and [by_key[k][:2] for k in keys] ==
                    [(level["id"], s["id"]) for s in level["skills"]], "Need one pattern per skill in " + level["id"])
        answers = {word for key in keys for form in by_key[key][2] for word, _, _ in form}
        require(not visible_words(route["coach"]) & answers, "Starting prompt names an answer in " + route["id"])
    return guide


def build_html(bank, destination, *, start_sentences=False, start_guide=False, start_practice=False):
    require(sum((start_sentences, start_guide, start_practice)) <= 1, "Choose one start screen")
    validate(bank)
    html = TEMPLATE.read_text(encoding="utf-8")
    checks = read_json(CHECKS)
    lessons = lesson_cards(bank, read_json(LESSONS), checks)
    cards = check_cards(bank, checks)
    starts = validate_starts(bank, cards, read_json(STARTS))
    practice = practice_sets(bank, cards, lessons)
    visits = "\n".join(path.read_text(encoding="utf-8")
                       for path in (CHECK_PANEL, LESSON_PANEL, START_PANEL, PRACTICE_PANEL, VISITS))
    require(html.count("/*PRACTICE*/null") == 1, "Need one practice library")
    html = html.replace("/*PRACTICE*/null", json.dumps(practice, ensure_ascii=False).replace("<", "\\u003c"))
    require(html.count("/*STARTS*/null") == 1, "Need a starting guide")
    html = html.replace("/*STARTS*/null", json.dumps(starts, ensure_ascii=False).replace("<", "\\u003c"))
    require(html.count("/*LESSONS*/null") == 1, "Need a pattern lesson library")
    html = html.replace("/*LESSONS*/null", json.dumps(lessons, ensure_ascii=False).replace("<", "\\u003c"))
    require(html.count("/*CHECKS*/null") == 1, "Need a pattern check library")
    html = html.replace("/*CHECKS*/null", json.dumps(checks, ensure_ascii=False).replace("<", "\\u003c"))
    require(html.count("/*GUIDED_VISITS*/") == 1 and "</script" not in visits.lower(),
            "Need one guided visits script")
    html = html.replace("/*GUIDED_VISITS*/", visits)
    require(destination.suffix.lower() == ".html" and destination.resolve() != TEMPLATE.resolve()
            and all(html.count(marker) == 1 for marker in ("/*BANK*/null", "/*REVIEW*/null", "/*QUICK*/null")),
            "Choose a separate HTML destination")
    data = json.dumps(bank["levels"], ensure_ascii=False).replace("<", "\\u003c")
    review = json.dumps(bank["review_sentences"], ensure_ascii=False).replace("<", "\\u003c")
    library = {w for level in bank["levels"] for skill in level["skills"] for w, _ in skill["items"]}
    extra = {w: c for w, c in quick_rows() if w not in library}
    quick = json.dumps(extra, ensure_ascii=False).replace("<", "\\u003c")
    page = html.replace("/*BANK*/null", data).replace("/*REVIEW*/null", review).replace("/*QUICK*/null", quick)
    if start_sentences or start_guide or start_practice:
        require(page.count('data-start="caller"') == 1, "Missing caller start screen")
        screen = "practice" if start_practice else "guide" if start_guide else "sentences"
        page = page.replace('data-start="caller"', f'data-start="{screen}"')
    destination.write_bytes(page.encode("utf-8"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--html", type=Path, help="Build a standalone caller's sheet")
    start = parser.add_mutually_exclusive_group()
    start.add_argument("--start-sentences", action="store_true", help="Open the HTML in sentence practice")
    start.add_argument("--start-guide", action="store_true", help="Open the HTML in the helper's starting guide")
    start.add_argument("--start-practice", action="store_true", help="Open the HTML in more practice")
    parser.add_argument("--practice", type=Path, help="Build more practice sets with both sentences (.txt)")
    parser.add_argument("--patterns", type=Path, help="Build three printable rounds per pattern (.txt)")
    parser.add_argument("--checks", type=Path, help="Build paired spelling pattern checks (.txt)")
    parser.add_argument("--lessons", type=Path, help="Build three teaching examples per pattern (.txt)")
    parser.add_argument("--visits", type=Path, help="Build eight-word skill and mixed visits (.txt)")
    parser.add_argument("--cards", type=Path, help="Build six printable rounds per comparison (.txt)")
    parser.add_argument("--sentences", type=Path, help="Build paired sentence practice cards (.txt)")
    args = parser.parse_args()
    if args.start_sentences and not args.html:
        parser.error("--start-sentences requires --html")
    if args.start_guide and not args.html:
        parser.error("--start-guide requires --html")
    if args.start_practice and not args.html:
        parser.error("--start-practice requires --html")
    outputs = [p.resolve() for p in (args.cards, args.sentences, args.patterns, args.visits,
                                     args.checks, args.lessons, args.practice) if p]
    if len(set(outputs)) != len(outputs):
        parser.error("Choose different files for each text export")
    bank = read_json(BANK)
    report = validate(bank)
    print({k: (len(v) if isinstance(v, dict) else v) for k, v in report.items()})
    if args.html:
        build_html(bank, args.html, start_sentences=args.start_sentences, start_guide=args.start_guide,
                   start_practice=args.start_practice)
    if args.practice:
        build_practice(bank, args.practice)
    if args.patterns:
        build_patterns(bank, args.patterns)
    if args.checks:
        build_checks(bank, args.checks)
    if args.lessons:
        build_lessons(bank, args.lessons)
    if args.visits:
        build_visits(bank, args.visits)
    if args.cards:
        build_cards(bank, args.cards)
    if args.sentences:
        build_sentences(bank, args.sentences)
