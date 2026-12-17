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


def play_inventory(cards, targets, paired):
    """Separate possible learner print from oral prompts, helper keys and illustrations."""
    groups = defaultdict(list)
    displays = defaultdict(set)
    invitations = pages = pictures = boards = 0
    for key, card in cards.items():
        groups[key.split(".")[0]].append(key)
        for form, items in card["forms"].items():
            for index, item in enumerate(items):
                invitations += 1
                ref = f"{key}.{form}.{index}"
                if "lines" in item:
                    pages += 1
                    for word in words(" ".join(item["lines"])):
                        displays[word].add(ref + ".page")
                if "pictures" in item:
                    pictures += 1
                if "tiles" in item:
                    boards += 1
                    if "start" in item:
                        displays[item["start"]].add(ref + ".start")
                    displays["".join(item["tiles"])].add(ref + ".target")
    return {
        "cards": dict(groups), "invitations": invitations, "two_line_pages": pages,
        "picture_choices": pictures, "letter_boards": boards,
        "possible_print": {word: sorted(refs) for word, refs in sorted(displays.items())},
        "in_core": {w: targets[w] for w in sorted(displays.keys() & targets.keys())},
        "in_paired_checks": {w: paired[w] for w in sorted(displays.keys() & paired.keys())},
    }


def first_inventory(steps, targets, paired, play, pools):
    """Surface prior opportunities to see a proposed word without assuming a learner saw it."""
    locations = {}
    letters = steps["letters"]
    examples = defaultdict(set)
    for key, entry in letters.items():
        for word in words(" ".join([*entry["anchors"], entry["model"], entry["apply"]])):
            examples[word].add(key)
    for key, entry in steps["words"].items():
        for word in words(" ".join(entry[k] for k in ("model", "together", "repair", "line", "transfer"))):
            examples[word].add(key)
        for form, tasks in entry["forms"].items():
            for direction, pair in tasks.items():
                for i, item in enumerate(pair):
                    w = item if direction == "read" else item["word"]
                    if w in locations:
                        raise ValueError("Repeated first word " + w)
                    locations[w] = f"{key}.{form}.{direction}.{i}"
    return {
        "letter_cards": list(letters),
        "word_cards": list(steps["words"]),
        "prompts": locations,
        "in_play_print": {w: play[w] for w in sorted(locations.keys() & play.keys())},
        "in_core": {w: targets[w] for w in sorted(locations.keys() & targets.keys())},
        "in_paired_checks": {w: paired[w] for w in sorted(locations.keys() & paired.keys())},
        "in_first_instruction": {w: sorted(examples[w]) for w in sorted(locations.keys() & examples.keys())},
        "in_earlier_pools": {name: sorted(locations.keys() & pool) for name, pool in pools.items()},
    }


def paired_inventory(bank, targets, paired, play, first, pools):
    """Report possible encounters. A helper still confirms the learner's own history."""
    instruction, prompts, comparisons = defaultdict(set), defaultdict(list), defaultdict(set)
    modes = defaultdict(int)
    for lesson, data in bank["lessons"].items():
        for w in words(" ".join(data.values())):
            instruction[w].add(lesson)
    for key, card in bank["cards"].items():
        for direction, value in card["modes"].items():
            modes[direction + "." + value] += 1
        for form, pair in card["forms"].items():
            for i, item in enumerate(pair):
                ref = f"{key}.{form}.{i}"
                prompts[item["word"]].append(ref)
                for w in words(item.get("line", "")) - {item["word"]}:
                    comparisons[w].add(ref)
                for w in item.get("isolate", []):
                    comparisons[w].add(ref + ".isolate")
    locations = dict(sorted(prompts.items()))
    own = {ref: w for w, refs in locations.items() for ref in refs if ref.split(".")[0] in instruction.get(w, ())}
    return {
        "lessons": list(bank["lessons"]),
        "cards": list(bank["cards"]),
        "by_direction": dict(modes),
        "prompts": locations,
        "in_core": {w: targets[w] for w in locations if w in targets},
        "in_paired_checks": {w: paired[w] for w in locations if w in paired},
        "in_play_print": {w: play[w] for w in locations if w in play},
        "in_first_steps": {w: first[w] for w in locations if w in first},
        "in_instruction": {w: sorted(instruction[w]) for w in locations if w in instruction},
        "in_own_instruction": own,
        "in_other_print_or_comparisons": {w: sorted(comparisons[w]) for w in locations if w in comparisons},
        "in_earlier_pools": {name: sorted(prompts.keys() & pool) for name, pool in pools.items()},
    }


def lesson_coverage(content, focus):
    """Locate every draft by actual lesson ID. Several sections can serve the same lesson."""
    sources = defaultdict(list)
    expected = {row["id"] for section in ("oral", "letters", "lessons") for row in content[section]}
    for section in ("routes", "play_cards"):
        for code in sorted({key.split(".")[0] for key in focus[section]}):
            sources[code].append(section)
    for part in ("letters", "words"):
        for code in focus["first_steps"][part]:
            sources[code].append("first_steps")
    for section in ("consonants", "vowels", "alternatives", "syllables", "endings", "derivation"):
        for code in focus[section]["lessons"]:
            sources[code].append(section)
    return {"lesson_sources": dict(sorted(sources.items())),
            "missing": sorted(expected - sources.keys()), "unknown": sorted(sources.keys() - expected),
            "overlapping": sorted(code for code, groups in sources.items() if len(groups) > 1)}


def derivation_inventory(focus, targets, paired, play, first, pools):
    section = focus["derivation"]
    result = paired_inventory(section, targets, paired, play, first, pools)
    earlier = set().union(*(words(json.dumps(bank, ensure_ascii=False))
                            for name, bank in focus.items() if name != "derivation"))
    links, contexts, reports, background = {}, [], [], {}
    for key, card in section["cards"].items():
        for pair in card["forms"].values():
            for item in pair:
                word = item["word"]
                if card["modes"]["read"] == "context":
                    contexts.append(word)
                if key.endswith(".apply"):
                    reports.append(word)
                if item["link"]:
                    links[word] = item["link"]
                background[word] = sorted((words(item["line"]) - {word}) & targets.keys())
    independent = result["prompts"].keys() - set(contexts)
    result.update(context_only=sorted(contexts), report_targets=sorted(reports),
                  independent=sorted(independent), independent_in_prior_focus=sorted(independent & earlier),
                  family_links=links, links_in_core=sorted(set(links.values()) & targets.keys()),
                  sentence_background_in_core=background)
    return result


def ending_inventory(focus, targets, paired, play, first, pools):
    bank = focus["endings"]
    result = paired_inventory(bank, targets, paired, play, first, pools)
    stems, contexts, sentences = {}, {}, {}
    for key, card in bank["cards"].items():
        for items in card["forms"].values():
            for item in items:
                word = item["word"]
                if "full" in item:
                    contexts[word] = item["full"]
                else:
                    stems[word] = item["stem"]
                sentences[word] = sorted((words(item["line"]) - {word}) & targets.keys())
    prior = set().union(*(words(json.dumps(section, ensure_ascii=False))
                          for key, section in focus.items() if key not in {"endings", "derivation"}))
    result["context_only"] = contexts
    result["new_targets_in_prior_focus"] = sorted(stems.keys() & prior)
    result["familiar_contractions_in_prior_focus"] = sorted(contexts.keys() & prior)
    result["stems"] = stems
    result["stems_in_core"] = sorted(set(stems.values()) & targets.keys())
    result["sentence_background_in_core"] = sentences
    return result


def syllable_inventory(focus, targets, paired, play, first, pools):
    bank = focus["syllables"]
    result = paired_inventory(bank, targets, paired, play, first, pools)
    reports = {r["word"]: code + "." + form for code, forms in bank["reports"].items()
               for form, r in forms.items()}
    all_words = result["prompts"].keys() | reports.keys()
    result["reports"] = reports
    result["all_in_earlier_pools"] = {name: sorted(all_words & pool) for name, pool in pools.items()}
    result["all_in_prior_focus"] = {
        key: sorted(all_words & words(json.dumps(section, ensure_ascii=False)))
        for key, section in focus.items() if key not in {"syllables", "endings", "derivation"}
    }
    result["all_in_instruction"] = sorted(all_words & words(json.dumps(bank["lessons"])))
    result["reports_in_core"] = {w: targets[w] for w in reports if w in targets}
    result["reports_in_paired_checks"] = {w: paired[w] for w in reports if w in paired}
    result["report_text_in_core"] = {
        r["word"]: sorted(words(r["line"]) & targets.keys())
        for forms in bank["reports"].values() for r in forms.values()
    }
    # A familiar component can help with a new compound. Preserve both facts.
    result["compound_parts_in_core"] = {}
    for card in bank["cards"].values():
        if card["task"] == "compound":
            for pair in card["forms"].values():
                for item in pair:
                    result["compound_parts_in_core"][item["word"]] = [
                        part for part in item["part"] if part in targets]
    return result


def focused_overlap(focus, targets, pools):
    """Keep the reviewed 1,000-word baseline separate from the additional practice text."""
    teaching = defaultdict(set)
    review_targets = defaultdict(dict)
    comparisons = defaultdict(dict)
    for key, route in focus["routes"].items():
        for word in words(route["teach"] + " " + route["transfer"]):
            teaching[word].add(key)
        for form, tasks in route["forms"].items():
            for direction, prompts in tasks.items():
                for i, item in enumerate(prompts):
                    if "focus_part" in item:
                        ref = f"{key}.{form}.{direction}.{i}"
                        review_targets[key.split(".")[0]][ref] = item["focus_part"]
                        if "source_word" in item:
                            comparisons[item["source_word"]][ref] = item["word"]
                        for word in words(item.get("after", "")):
                            teaching[word].add(ref)
    for key, card in focus["review_cards"].items():
        for word in words(" ".join(card.values())):
            teaching[word].add(key)
    pilot_terms = {}
    pilot_teaching = set()
    for key, card in focus["secondary"].items():
        pilot_teaching |= words(card["teach"] + " " + card["transfer"])
        for form, record in card["forms"].items():
            for item in [record["word"], *record["read"], record["term"]]:
                pilot_terms[item] = f"{key}.{form}"
    # Keep sentences displayed for word practice distinct from adult-only cues.
    displayed = defaultdict(set)
    for key, route in focus["routes"].items():
        for form, tasks in route["forms"].items():
            for item in tasks.get("read", []):
                for line in item.get("lines", []):
                    for word in words(line):
                        displayed[word].add(f"{key}.{form}.read")
    # Restrict the paired comparison to complete pattern and joining words.
    prompts = {}
    for key, route in focus["routes"].items():
        if route["kind"] not in {"pattern", "join"}:
            continue
        for form, tasks in route["forms"].items():
            for direction, items in tasks.items():
                for i, item in enumerate(items):
                    prompts[item["word"]] = f"{key}.{form}.{direction}.{i}"
    locations = {}
    for word, prompt in sorted(prompts.items()):
        found = [name for name, pool in pools.items()
                 if name != "other routes combined" and word in pool]
        if word in targets or word in displayed or found:
            locations[word] = {"focused": prompt, "core": targets.get(word), "pools": found,
                               "practice_sentences": sorted(displayed.get(word, []))}
    # A word can be an earlier application and a later request for exact recall.
    practice = {}
    for key, route in focus["routes"].items():
        if route["kind"] == "application":
            for form, record in route["forms"].items():
                for direction, items in record.items():
                    practice[items[0]["word"]] = f"{key}.{form}.{direction}"
    recall = {key: practice[key.split(".")[1]] for key, route in focus["routes"].items()
              if route["kind"] == "recall" and key.split(".")[1] in practice}
    families = {}
    for key in focus["mixed"]["F077.families"]["A"]:
        root = key.split(".")[1]
        families[root] = {
            "core": {w: targets[w] for w in sorted(targets) if root in w},
            "cards": {w: sorted(teaching[w]) for w in sorted(teaching) if root in w},
            "applications": {w: practice[w] for w in sorted(practice) if root in w},
            "earlier_pools": {name: sorted(w for w in pool if root in w)
                              for name, pool in pools.items() if name != "other routes combined"
                              and any(root in w for w in pool)},
        }
    linked = {}
    for key, route in focus["routes"].items():
        if "transfer_card" not in route:
            continue
        card = route["transfer_card"]
        records = focus["secondary"][card]["forms"]
        linked[key] = {
            "card": card,
            "forms": {f: {
                "check": {direction: [item["word"] for item in items] for direction, items in tasks.items()},
                "read_together": tasks["read"][0].get("lines", []),
                "transfer_spelling": records[f]["word"],
                "transfer_reading": records[f]["read"],
                "passage_term": records[f]["term"],
            } for f, tasks in route["forms"].items()},
        }
    play = play_inventory(focus["play_cards"], targets, prompts)
    first = first_inventory(focus["first_steps"], targets, prompts, play["possible_print"], pools)
    consonants = paired_inventory(focus["consonants"], targets, prompts, play["possible_print"],
                                   first["prompts"], pools)
    vowels = paired_inventory(focus["vowels"], targets, prompts, play["possible_print"],
                              first["prompts"], pools)
    vowels["in_consonants"] = {w: consonants["prompts"][w] for w in vowels["prompts"]
                                if w in consonants["prompts"]}
    vowels["in_consonant_teaching"] = {
        code: sorted(words(" ".join(lesson.values())) & vowels["prompts"].keys())
        for code, lesson in focus["consonants"]["lessons"].items()
    }
    vowels["later_in_instruction"] = {w: refs for w, refs in vowels["in_instruction"].items()
                                        if any(".B." in x for x in vowels["prompts"][w])}
    # Check the complete extension, including adult-only cues and practice lines.
    material = words(json.dumps(focus["vowels"], ensure_ascii=False))
    vowels["reserved_families"] = {root: sorted(w for w in material if root in w) for root in families}
    vowels["invented_labels"] = sorted(w for w, refs in vowels["prompts"].items()
                                        if any(ref.startswith("F058.sign.") for ref in refs))
    bank = focus["alternatives"]
    alternatives = paired_inventory(bank, targets, prompts, play["possible_print"], first["prompts"], pools)
    for name, earlier in (("consonants", consonants), ("vowels", vowels)):
        alternatives["in_" + name] = {w: earlier["prompts"][w] for w in alternatives["prompts"]
                                       if w in earlier["prompts"]}
        alternatives["in_" + name + "_teaching"] = {
            code: sorted(words(" ".join(lesson.values())) & alternatives["prompts"].keys())
            for code, lesson in focus[name]["lessons"].items()
        }
    alternatives["later_in_instruction"] = {
        w: refs for w, refs in alternatives["in_instruction"].items()
        if any(".B." in x for x in alternatives["prompts"][w])
    }
    material = words(json.dumps(bank, ensure_ascii=False))
    alternatives["reserved_families"] = {root: sorted(w for w in material if root in w) for root in families}
    relatives = {item["related"]["word"]: item["word"] for card in bank["cards"].values()
                 for pair in card["forms"].values() for item in pair if "related" in item}
    alternatives["related_to_base"] = relatives
    alternatives["related_in_core"] = {w: targets[w] for w in relatives if w in targets}
    alternatives["related_in_earlier_pools"] = {k: sorted(relatives.keys() & p) for k, p in pools.items()}
    alternatives["retained_bases"] = {x["word"]: x["base"]
                                       for pair in bank["cards"]["F070.retained"]["forms"].values()
                                       for x in pair}
    return {
        "subject_visit_map": linked,
        "shared_play": play,
        "first_steps": first,
        "consonants": consonants,
        "vowels": vowels,
        "alternatives": alternatives,
        "syllables": syllable_inventory(focus, targets, prompts, play["possible_print"], first["prompts"], pools),
        "endings": ending_inventory(focus, targets, prompts, play["possible_print"], first["prompts"], pools),
        "derivation": derivation_inventory(focus, targets, prompts, play["possible_print"], first["prompts"], pools),
        "private_review_targets": dict(review_targets),
        "comparison_words": dict(sorted(comparisons.items())),
        "shared_comparison_words": sorted(w for w, refs in comparisons.items() if len(refs) > 1),
        "comparison_words_in_core": {w: targets[w] for w in sorted(comparisons.keys() & targets.keys())},
        "recall_also_in_applications": recall,
        "reserved_family_locations": families,
        "pattern_and_join_locations": locations,
        "pattern_and_join_in_practice_sentences": sorted(prompts.keys() & displayed.keys()),
        "still_observation_only": focus["review_only"],
        "secondary_terms": len(pilot_terms),
        "secondary_in_core": {w: targets[w] for w in sorted(pilot_terms.keys() & targets.keys())},
        "secondary_in_pilot_teaching": sorted(pilot_terms.keys() & pilot_teaching),
        "secondary_in_earlier_card_text": sorted(pilot_terms.keys() & teaching.keys()),
        "secondary_in_earlier_pools": sorted(pilot_terms.keys() & pools["other routes combined"]),
        "core_in_card_text": {w: sorted(teaching[w]) for w in sorted(teaching.keys() & targets.keys())},
        "pattern_and_join_count": len(prompts),
        "pattern_and_join_in_card_text": sorted(prompts.keys() & teaching.keys()),
        "pattern_and_join_in_core": {w: targets[w] for w in sorted(prompts.keys() & targets.keys())},
        "pattern_and_join_in_earlier_pools": {
            name: sorted(prompts.keys() & pool) for name, pool in pools.items()
        },
    }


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
        "base_checks_sha256": hashlib.sha256((json.dumps(
            {k: v for k, v in checks.items() if k != "focus"}, indent=2, ensure_ascii=False
        ) + "\n").encode()).hexdigest(),
        "targets": len(targets), "pools": results, "same_word_in_contrast": cases,
        "focus": focused_overlap(checks["focus"], targets, pools),
        "coverage": lesson_coverage(content, checks["focus"]),
        "B_in_earlier_practice": orders, "selected_literal_spellings": contrasts,
        "invented_label_lessons": sorted(checks["novel"]),
        "note": "Exact matches flag possible exposure only. No player history, timing, pronunciation, family similarity or effectiveness is inferred."
    }


if __name__ == "__main__":
    print(json.dumps(analyze(), indent=2, ensure_ascii=False))
