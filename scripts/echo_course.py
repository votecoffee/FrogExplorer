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


# A mixed visit orders focused checks. Word-specific applications remain practice only.
MIXED_GROUPS = {
    "F120.roots": "carry look say pull build",
    "F121.forms": "distance small water life earth",
    "F122.stress": "shift steady",
    "F123.stress": "shift steady",
    "F103.actions": "ing en material",
    "F103.roles": "compare person est",
    "F105.finalE": "drop keep special",
    "F105.soft": "softC softG",
    "F106.number": "plural vowelS",
    "F106.time": "past vowelEd",
    "F106.ing": "keepIng ie",
    "F107.stress": "one final weak region",
    "F111.meaning": "dis pre non sub trans",
    "F114.letters": "ful less fulLy",
    "F114.jobs": "ly ness ment",
    "F117.nouns": "voiced quiet doubleS mit",
    "F118.endings": "cian cial tial choices",
    "F079.orOre": "or ore",
    "F079.alternatives": "oar oor our",
    "F080.afterW": "war wor",
    "F083.spellings": "ur ear",
    "F085.near": "ear eer ere",
    "F086.stress": "ire ure longIre variants",
    "F087.position": "initialA initialU endA",
    "F087.spelling": "endO endE endI",
    "F087.stress": "middle family",
    "F096.endings": "el al le",
    "F052.longA": "eigh ey ei",
    "F055.final": "y ey",
    "F056.longE": "ie cei other",
    "F059.base": "ie y uy",
    "F059.endings": "yChange keepIE",
    "F063.longO": "oe ou",
    "F063.endings": "plural verb",
    "F067.vowel": "ui ou o oe",
    "F074.position": "w qu al",
    "F075.endings": "aught ought",
    "F077.families": "break great steak",
    "F007.all": "a e i o u", "F009.common": "final voiced",
    "F024.w": "tw sw st", "F024.s": "sn sp sm", "F024.k": "sc sk",
    "F030.end": "ck kTeam kConsonant", "F031.end": "tch chTeam chConsonant",
    "F032.end": "dge geVowel geConsonant",
    "F034.g": "hard soft exception gu",
    "F036.silent": "mb gn stle",
    "F036.letters": "bt lk sten quietS quietL",
    "F037.sounds": "ch sh k",
    "F038.gh": "igh g f quiet",
    "F039.endings": "voiced ture variants",
    "F041.ll": "all oll doll full dull",
    "F042.first": "firstA firstI firstO firstE firstU",
    "F042.position": "one lastU",
    "F048.final": "ve short s z roles",
}
APPLICATION_WORDS = {
    "F122.shift": {"rigidity", "equality", "popularity", "solidity"},
    "F122.steady": {"immensity", "density", "sincerity", "absurdity"},
    "F123.shift": {"poetic", "atomic", "climatic", "historic"},
    "F123.steady": {"seasonal", "global", "national", "functional"},
    "F103.material": {"wooden", "silken", "golden", "earthen"},
    "F105.softC": {"noticeable", "traceable", "replaceable", "enforceable"},
    "F105.softG": {"manageable", "changeable", "exchangeable", "knowledgeable"},
    "F105.special": {"dyeing", "singeing", "canoeing", "hoeing"},
    "F106.ie": {"tying", "lying", "dying", "vying"},
    "F107.region": {"traveling", "canceled", "labeled", "modeling"},
    "F111.bound": {"translate", "pretend", "subject", "disturb"},
    "F117.voiced": {"decision", "exclusion", "confusion", "persuasion"},
    "F117.quiet": {"extension", "suspension", "expansion", "comprehension"},
    "F117.mit": {"submission", "transmission", "omission", "emission"},
    "F118.choices": {"provincial", "spatial", "initial", "artificial"},
    "F079.oar": {"roar", "boar", "oar", "soar"},
    "F079.oor": {"door", "flooring", "floor", "indoor"},
    "F079.our": {"four", "course", "pour", "court"},
    "F080.war": {"warm", "ward", "warn", "warp"},
    "F080.wor": {"worm", "worth", "work", "word"},
    "F083.ear": {"earn", "earth", "pearl", "search"},
    "F085.ear": {"beard", "fear", "clear", "near"},
    "F085.eer": {"deer", "veer", "steer", "sheer"},
    "F085.ere": {"mere", "sphere", "sincere", "severe"},
    "F085.bear": {"pear", "tear", "bear", "wear"},
    "F086.ire": {"hire", "fire", "wire", "tire"},
    "F086.longIre": {"admire", "expire", "require", "retire"},
    "F086.ure": {"cure", "secure", "pure", "endure"},
    "F086.variants": {"sure", "mature", "assure", "brochure"},
    "F087.initialU": {"supply", "suppose", "suggest", "support"},
    "F087.middle": {"melody", "company", "capital", "enemy"},
    "F087.endO": {"wagon", "dragon", "ribbon", "cotton"},
    "F087.endE": {"problem", "seven", "open", "chicken"},
    "F087.endI": {"pencil", "robin", "cabin", "fossil"},
    "F087.family": {"competition", "composition", "photography", "definition"},
    "F052.eigh": {"sleigh", "freight", "weight", "neigh"},
    "F052.ey": {"obey", "survey", "prey", "convey"},
    "F052.ei": {"beige", "reign", "veil", "rein"},
    "F056.cei": {"receipt", "perceive", "deceive", "conceit"},
    "F056.other": {"protein", "neither", "caffeine", "either"},
    "F059.ie": {"pie", "tie", "lie", "die"},
    "F059.uy": {"buy", "guys", "guy", "buying"},
    "F059.yChange": {"flies", "tries", "cries", "replies"},
    "F059.keepIE": {"pies", "ties", "dies", "lies"},
    "F063.oe": {"hoe", "foe", "doe", "woe"},
    "F063.plural": {"tomatoes", "heroes", "potatoes", "torpedoes"},
    "F063.verb": {"goes", "echoes", "vetoes", "undergoes"},
    "F063.ou": {"boulder", "shoulder", "poultry", "soul"},
    "F067.ui": {"juice", "cruise", "bruise", "suit"},
    "F067.ou": {"soup", "route", "group", "troupe"},
    "F067.o": {"move", "prove", "lose", "who"},
    "F067.oe": {"shoe", "canoes", "canoe", "shoes"},
    "F074.qu": {"squad", "squat", "quantity", "qualify"},
    "F074.al": {"salt", "bald", "halt", "almost"},
    "F075.aught": {"taught", "daughter", "naughty", "caught"},
    "F075.ought": {"brought", "thought", "fought", "sought"},
    "F077.break": {"break", "breaking", "daybreak", "breaks"},
    "F077.great": {"great", "greater", "greatest", "greatly"},
    "F077.steak": {"steak", "steakhouse", "steaks", "beefsteak"},
    "F009.initial": {"xenon", "xylem", "xylitol", "xylophone"},
    "F030.ic": {"clinic", "comic", "fabric", "topic"},
    "F030.icking": {"mimicking", "picnicking", "frolicking", "panicking"},
    "F031.exception": {"rich", "much", "such", "which"},
    "F034.gu": {"guitar", "guild", "guilt", "guinea"},
    "F036.bt": {"debt", "subtle", "doubt", "debtor"},
    "F036.lk": {"chalk", "stalk", "yolk", "folk"},
    "F036.sten": {"fasten", "glisten", "moisten", "hasten"},
    "F036.quietS": {"island", "aisle", "isle", "debris"},
    "F036.quietL": {"calm", "palm", "calf", "half"},
    "F038.g": {"gherkin", "ghoul", "ghastly", "ghost"},
    "F038.f": {"cough", "tough", "rough", "laugh"},
    "F038.quiet": {"dough", "through", "bought", "though"},
    "F039.variants": {"treasure", "version", "measure", "leisure"},
    "F041.oll": {"toll", "scroll", "stroll", "poll"},
    "F041.doll": {"doll", "dollar", "dollhouse", "pollen"},
    "F041.full": {"pull", "bull", "full", "bulldog"},
    "F041.dull": {"dull", "hull", "gull", "lull"},
    "F042.one": {"hi", "she", "go", "he"},
    "F042.lastU": {"menu", "tofu", "emu", "guru"},
    "F048.short": {"glove", "love", "shove", "dove"},
    "F048.roles": {"house", "use", "excuse", "close"},
}

# Identical spellings can represent different sounds or syllable structures. Pin each
# selected set independently of form order so a replacement needs an explicit review.
CONTEXT_PATTERNS = {
    "F120.carry": "exported exporting imported importing porters reporter transportable transported",
    "F120.look": "inspecting prospecting prospective respectful retrospective spectacles spectacular spectators",
    "F120.say": "contradictory dictated dictating diction predictor predicts unpredictable verdict",
    "F120.pull": "attracts contraction distracted distraction extracting retraction subtraction traction",
    "F120.build": "constructed constructive destructive infrastructure instructed instructor restructure structured",
    "F121.distance": "telecommute telegraphic telemedicine telephones teleprompter telescopic televised teleworker",
    "F121.small": "microclimate microcomputer microgram microgravity microplastic microprocessor microsecond microwave",
    "F121.water": "hydrofoil hydrograph hydrologist hydroponic hydrosphere hydrostatic hydrotherapy hydrothermal",
    "F121.life": "biochemistry biodegradable bioenergy biofuel biographical biome biophysics biotechnology",
    "F121.earth": "geocentric geochemistry geolocation geologic geologists geometric geophysics geosphere",
    "F103.ing": "cooking folding jumping painting planting resting shouting waiting",
    "F103.compare": "colder deeper faster higher louder older shorter sweeter",
    "F103.person": "builder climber farmer gardener owner painter printer singer",
    "F103.est": "coolest freshest kindest longest sharpest softest thickest wildest",
    "F103.en": "blacken dampen darken harden sharpen shorten sweeten weaken",
    "F105.drop": "diving hiding hiking riding saving sliding smiling trading",
    "F105.keep": "careless homeless hopeless lifeless nameless shameless tireless useless",
    "F106.plural": "babies bunnies cherries factories fairies hobbies libraries pennies",
    "F106.past": "applied buried copied hurried married studied tried worried",
    "F106.vowelS": "boys holidays jerseys journeys keys rays trays valleys",
    "F106.vowelEd": "annoyed delayed displayed employed enjoyed played prayed sprayed",
    "F106.keepIng": "applying burying copying hurrying replying studying trying worrying",
    "F107.one": "chatting clapping dropping fitting hugging planning running tapping",
    "F107.final": "committing controlling forgetting permitting referring regretting submitting upsetting",
    "F107.weak": "answering entering gathering happening limiting listening visiting wondering",
    "F111.dis": "disallow disappear disapprove disconnect dishonest disloyal disrespect distrust",
    "F111.pre": "precook prejudge preorder preschool preselect pretest preview prewash",
    "F111.non": "nondairy nonfat nonliving nonmember nonprofit nonsmoker nontoxic nonviolent",
    "F111.sub": "subclass subdivide subheading submarine subsection subset subsoil subzero",
    "F111.trans": "transatlantic transcontinental transform transnational transoceanic transpacific transplant transpolar",
    "F114.ful": "colorful harmful joyful painful peaceful powerful wasteful wonderful",
    "F114.less": "endless faultless mindless motionless restless sleepless speechless weightless",
    "F114.ly": "evenly firmly gladly loudly neatly proudly quietly smoothly",
    "F114.ness": "fairness fitness freshness illness kindness politeness softness weakness",
    "F114.ment": "enjoyment equipment improvement investment payment shipment statement treatment",
    "F114.fulLy": "beautifully cheerfully faithfully gracefully helpfully hopefully playfully truthfully",
    "F117.doubleS": "compression confession depression discussion impression obsession possession progression",
    "F118.cian": "electrician magician mathematician optician pediatrician politician statistician technician",
    "F118.cial": "beneficial commercial facial financial glacial judicial official racial",
    "F118.tial": "confidential consequential differential essential influential presidential residential substantial",
    "F079.or": "cork fork horn porch snort stork torch torn",
    "F079.ore": "bore chore core pore score swore tore wore",
    "F083.ur": "blur burn churn fur nurse slurp spur turf",
    "F087.initialA": "admit afloat agree ahead alive arrive aside awake",
    "F087.endA": "comma drama panda pizza sofa villa yoga zebra",
    "F096.el": "angel barrel funnel gravel level nickel panel shovel",
    "F096.al": "dental formal medal mental petal postal signal verbal",
    "F096.le": "ankle candle handle marble pickle puddle puzzle sparkle",
    "F055.y": "bumpy dusty empty fuzzy itchy misty rusty sandy",
    "F055.ey": "alley barley chimney donkey hockey kidney monkey turkey",
    "F056.ie": "achieve belief chief grieve niece piece shriek thief",
    "F059.y": "fly fry pry shy sly spry spy sty",
    "F074.w": "wad waddle waffle wallet wand wander want wasp",
    "F034.hard": "gallop game gas goal golf gown gulch gulp",
    "F034.soft": "general generous genie gentle genuine gerbil gesture ginger",
    "F034.exception": "gear geese giddy gift giggle gills girder girl",
    "F036.mb": "comb crumb limb numb plumb thumb tomb womb",
    "F036.stle": "bristle bustle castle jostle nestle rustle thistle trestle",
    "F036.gn": "align assign benign campaign feign foreign malign resign",
    "F037.ch": "cheer chest chick chill chime chin chip chop",
    "F037.k": "chameleon character chemist chlorine choir choral chrome chronic",
    "F037.sh": "chalet champagne chandelier chaperone charade chateau chic chute",
    "F038.igh": "bright flight knight right sigh slight thigh tight",
    "F039.voiced": "collision conclusion division erosion explosion fusion invasion occasion",
    "F039.ture": "capture creature fracture future lecture mixture sculpture texture",
    "F041.all": "call fall gall hall mall squall stall wall",
    "F042.firstA": "agent apron bacon favor lady major navy vacant",
    "F042.firstE": "decent fever legal meter recent secret sequence veto",
    "F042.firstI": "fiber item pilot private tidy tiger timer title",
    "F042.firstO": "bonus frozen moment over photo pony soda total",
    "F042.firstU": "cubic duty humid pupil ruby student tuna tutor",
    "F048.ve": "brave cave drive five grove hive pave wave",
    "F048.s": "case crease goose lease loose moose pulse rinse",
    "F048.z": "cheese hose noise nose please rise tease wise",
}

# Contextual applications show an unmarked sentence, never the helper cue.
CONTEXT_LINES = {
    "equality": 1, "solidity": 1, "density": 1, "absurdity": 1,
    "atomic": 1, "historic": 1, "global": 1, "functional": 1,
    "singeing": 1, "hoeing": 1, "lying": 1, "vying": 1, "canceled": 1, "modeling": 1,
    "pretend": 1, "disturb": 1, "exclusion": 1, "persuasion": 1, "spatial": 1, "artificial": 1,
    "dollar": 1, "bull": 1, "hull": 1, "dove": 1, "use": 2, "close": 2,
    "survey": 2, "reign": 1, "rein": 1, "neither": 1, "either": 1, "die": 1,
    "tries": 1, "replies": 1, "ties": 1, "lies": 1, "echoes": 1, "undergoes": 1,
    "route": 1, "troupe": 1,
    "boar": 1, "soar": 1, "course": 1, "ward": 1, "warp": 1, "tear": 2, "wear": 1,
    "sheer": 1, "tire": 1, "mature": 1, "brochure": 1,
}
RELATED_LESSONS = {
    "F103.person": "F114", "F105.keep": "F114", "F105.softC": "F115", "F105.softG": "F115",
    "F105.special": "F106", "F106.ie": "F105", "F107.one": "F104", "F107.final": "F087",
    "F111.bound": "F120", "F114.fulLy": "F103", "F117.voiced": "F039", "F117.doubleS": "F116",
    "F118.tial": "F123",
    "F039.ture": "F119", "F052.ei": "F077", "F055.ey": "F052", "F059.yChange": "F106",
    "F059.keepIE": "F106", "F063.ou": "F042", "F074.al": "F041",
    "F083.ear": "F085", "F085.bear": "F083", "F086.ure": "F119",
    "F087.family": "F123", "F096.le": "F095",
}
EXTRA_RECALL = {
    "F067": "youth",
    "F075": "through rough though cough bough dough thorough borough plough laugh",
    "F085": "hear here",
}

# The fieldbook reveals these spelling spans only when reviewing a recorded attempt.
REVIEW_LESSONS = {"F079", "F080", "F083", "F085", "F086", "F087", "F096"}
REVIEW_PARTS = {"bear": "ear", "hear": "ear", "here": "ere", "longIre": "ire", "variants": "ure"}
WEAK_VOWELS = {
    "melody": (3, "o"), "company": (4, "a"), "capital": (3, "i"), "enemy": (2, "e"),
    "competition": (4, "e"), "composition": (4, "o"), "photography": (2, "o"), "definition": (3, "i"),
}
AFTER_WORDS = {
    "competition": "compete", "composition": "compose", "photography": "photograph",
    "definition": "define", "here": "place", "hear": "sound",
}


# Source words and highlights belong to the private review after an attempt.
# These rules describe only the approved words in this bank.
WORD_CHANGES = {
    "F103.ing": ("add", "ing"),
    "F103.compare": ("add", "er"),
    "F103.person": ("add", "er"),
    "F103.est": ("add", "est"),
    "F103.en": ("add", "en"),
    "F103.material": ("add", "en"),
    "F114.ful": ("add", "ful"),
    "F114.less": ("add", "less"),
    "F114.ly": ("add", "ly"),
    "F114.ness": ("add", "ness"),
    "F114.ment": ("add", "ment"),
    "F114.fulLy": ("add", "ly"),
    "F117.doubleS": ("add", "ion"),
    "F105.drop": ("drop", "ing"),
    "F105.keep": ("keepE", "less"),
    "F105.softC": ("keepE", "able"),
    "F105.softG": ("keepE", "able"),
    "F105.special": ("keepE", "ing"),
    "F106.plural": ("changeY", "es"),
    "F106.past": ("changeY", "ed"),
    "F106.vowelS": ("vowelY", "s"),
    "F106.vowelEd": ("vowelY", "ed"),
    "F106.keepIng": ("keepY", "ing"),
    "F106.ie": ("ie", "ing"),
    "F107.one": ("double", "ing"),
    "F107.final": ("double", "ing"),
    "F107.weak": ("single", "ing"),
    "F107.region": ("regional", "variant"),
    "F111.dis": ("prefix", "dis"),
    "F111.pre": ("prefix", "pre"),
    "F111.non": ("prefix", "non"),
    "F111.sub": ("prefix", "sub"),
    "F111.trans": ("prefix", "trans"),
    "F111.bound": ("relative", "start"),
    "F117.voiced": ("relative", "sion"),
    "F118.cian": ("relative", "cian"),
    "F118.cial": ("relative", "cial"),
    "F118.tial": ("relative", "tial"),
    "F118.choices": ("relative", "final"),
    "F117.quiet": ("nd", "sion"),
    "F117.mit": ("mit", "ssion"),
}
WORD_RELATIVES = {
    "translate": "translation", "pretend": "pretending", "subject": "subjects", "disturb": "disturbing",
    "decision": "decide", "exclusion": "exclude", "confusion": "confuse", "persuasion": "persuade",
    "magician": "magic", "electrician": "electric", "technician": "technical", "statistician": "statistics",
    "optician": "optics", "mathematician": "mathematics", "politician": "politics", "pediatrician": "pediatrics",
    "official": "office", "commercial": "commerce", "beneficial": "benefit", "financial": "finance",
    "facial": "face", "judicial": "judge", "racial": "race", "glacial": "glacier",
    "residential": "residence", "confidential": "confidence", "influential": "influence",
    "substantial": "substance", "presidential": "president", "essential": "essence",
    "consequential": "consequence", "differential": "difference",
    "provincial": "province", "spatial": "space", "initial": "initiate", "artificial": "artifice",
}


def comparison_parts(key, word):
    """Return the base or related word and the precise written span to discuss."""
    change, ending = WORD_CHANGES[key]
    if change == "prefix":
        return word[len(ending):], ["", ending, word[len(ending):]]
    if ending == "start":
        part = next(p for p in ("trans", "pre", "sub", "dis") if word.startswith(p))
        return WORD_RELATIVES[word], ["", part, word[len(part):]]
    if ending == "variant":
        ending = "ing" if word.endswith("ing") else "ed"
    if ending == "final":
        ending = word[-4:]
    stem = word[:-len(ending)]
    if change == "relative":
        return WORD_RELATIVES[word], [stem, ending, ""]
    if change in {"keepE", "keepY", "vowelY", "single", "regional"}:
        n = 2 if change == "vowelY" else 1
        return stem, [stem[:-n], stem[-n:], ending]
    if change == "drop":
        return stem + "e", [stem, ending, ""]
    if change in {"changeY", "ie"}:
        return stem[:-1] + ("y" if change == "changeY" else "ie"), [stem[:-1], stem[-1:], ending]
    if change == "double":
        return stem[:-1], [stem[:-2], stem[-2:], ending]
    if change in {"nd", "mit"}:
        return stem + ("d" if change == "nd" else "t"), [stem, ending, ""]
    if key == "F114.fulLy":
        return stem, [stem[:-1], "ll", "y"]
    if key == "F117.doubleS":
        return stem, [stem[:-2], "ssion", ""]
    return stem, [stem, ending, ""]


# The transfer cards have their own IDs and observations, separate from paired marks.
SUBJECT_LINKS = {
    "F120.carry": ("port", "F120.fieldPort"),
    "F120.look": ("spect", "F120.fieldSpect"),
    "F120.say": ("dict", "F120.fieldDict"),
    "F120.pull": ("tract", "F120.fieldTract"),
    "F120.build": ("struct", "F120.fieldStruct"),
    "F121.distance": ("tele", "F121.fieldTele"),
    "F121.small": ("micro", "F121.fieldMicro"),
    "F121.water": ("hydro", "F121.fieldHydro"),
    "F121.life": ("bio", "F121.fieldBio"),
    "F121.earth": ("geo", "F121.fieldGeo"),
    "F122.shift": ("ity", "F122.fieldShift"),
    "F122.steady": ("ity", "F122.fieldSteady"),
    "F123.shift": ("ic", "F123.fieldShift"),
    "F123.steady": ("al", "F123.fieldSteady"),
}
TRANSFER_PARTS = {card: part for part, card in SUBJECT_LINKS.values()}
# A then B. Each reference follows the displayed order, even when the derivative comes first.
SUBJECT_BEATS = {
    "F122.ity": (("active activity", [1, 2]), ("stable stability", [1, 2])),
    "F123.family": (("economy economic", [2, 3]), ("academy academic", [2, 3])),
    "F122.fieldShift": (("neutral neutrality", [1, 2]), ("practicality practical", [3, 1])),
    "F122.fieldSteady": (("impure impurity", [2, 2]), ("serenity serene", [2, 2])),
    "F123.fieldShift": (("symbol symbolic", [1, 2]), ("ironic irony", [2, 1])),
    "F123.fieldSteady": (("orbit orbital", [1, 1]), ("logical logic", [1, 1])),
}
# One-based main beats in source/derived order, independent of presentation order.
STRESS_PAIRS = {
    "rigidity": ("rigid", 1, 2),
    "equality": ("equal", 1, 2),
    "popularity": ("popular", 1, 3),
    "solidity": ("solid", 1, 2),
    "immensity": ("immense", 2, 2),
    "density": ("dense", 1, 1),
    "sincerity": ("sincere", 2, 2),
    "absurdity": ("absurd", 2, 2),
    "poetic": ("poet", 1, 2),
    "atomic": ("atom", 1, 2),
    "climatic": ("climate", 1, 2),
    "historic": ("history", 1, 2),
    "seasonal": ("season", 1, 1),
    "global": ("globe", 1, 1),
    "national": ("nation", 1, 1),
    "functional": ("function", 1, 1),
}


def validate_subject_review(key, item, form, direction):
    part = SUBJECT_LINKS[key][0]
    word = item["word"]
    index = word.rfind(part)
    require(index >= 0 and item.get("focus_part") == [word[:index], part, word[index + len(part):]],
            key + " review spelling")
    after = item.get("after")
    require(isinstance(after, str) and len(after.split()) >= 7, key + " review question")
    if key not in APPLICATION_WORDS:
        require(part in tokens(after) and "source_word" not in item and "stress" not in item,
                key + " root comparison")
        return
    source, first, second = STRESS_PAIRS[word]
    require(item.get("source_word") == source and item.get("stress") == [first, second]
            and (first != second) == key.endswith(".shift"), key + " stress pair")
    require(after.startswith(f"Compare with {source}. A common main beat is {first} in {source} "
                             f"and {second} in {word}."), key + " beat reference")
    if direction == "read":
        pair = [source, word] if form == "A" else [word, source]
        require(item.get("lines") == [" · ".join(pair)], key + " unmarked pair")


def validate_review(key, item, form, direction):
    """Check the exact span and the comparison that follows an attempt."""
    if key in SUBJECT_LINKS:
        validate_subject_review(key, item, form, direction)
        return
    require("stress" not in item, key + " unexpected stress pair")
    if key in WORD_CHANGES:
        source, parts = comparison_parts(key, item["word"])
        require(item.get("source_word") == source, key + " source word")
        require(item.get("focus_part") == parts and "".join(parts) == item["word"], key + " review spelling")
        require(isinstance(item.get("after"), str) and item["after"].startswith(f"Compare with {source}. ")
                and len(item["after"].split()) >= 7, key + " review question")
        return
    require("source_word" not in item, key + " unexpected source word")
    parent, feature = key.split(".")
    if parent not in REVIEW_LESSONS:
        require("focus_part" not in item and "after" not in item, key + " unexpected review")
        return
    word = item["word"]
    if parent != "F087":
        part = REVIEW_PARTS.get(feature, feature)
        index = word.find(part)
    elif feature in {"middle", "family"}:
        index, part = WEAK_VOWELS[word]
    else:
        part = feature[-1].lower()
        index = word.rfind(part) if feature.startswith("end") else word.find(part)
    require(index >= 0 and item.get("focus_part") == [word[:index], part, word[index + len(part):]],
            key + " review spelling")
    if word in AFTER_WORDS:
        require(isinstance(item.get("after"), str) and AFTER_WORDS[word] in tokens(item["after"]),
                key + " review question")
    else:
        require("after" not in item, key + " unexpected question")


def validate_mixed(groups):
    require(set(groups) == set(MIXED_GROUPS), "Missing mixed visit")
    members = set()
    for group, record in groups.items():
        expected = {group.split(".")[0] + "." + part for part in MIXED_GROUPS[group].split()}
        require(set(record) == {"title", "A", "B"} and isinstance(record["title"], str)
                and record["title"].strip(), group + " mixed visit")
        for f in "AB":
            items = record[f]
            require(isinstance(items, list) and len(items) == len(expected)
                    and set(items) == expected, group + " mixed membership")
        require(record["A"] != record["B"], group + " vary the order")
        require(not members & expected, group + " duplicate visit membership")
        members.update(expected)
    return members


def matches_pattern(key, word):
    """Check the printed feature. A helper still judges the actual reading or spelling."""
    if key in CONTEXT_PATTERNS:
        return word in CONTEXT_PATTERNS[key].split()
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


def validate_mixed_cues(focus):
    """An earlier phrase or learner sentence must not supply another target on that form."""
    for group, order in focus["mixed"].items():
        sources = set()
        for form in "AB":
            entries = [focus["routes"][key] for key in order[form]]
            paired = {item["word"] for entry in entries if entry["kind"] == "pattern"
                      for prompts in entry["forms"][form].values() for item in prompts}
            for entry in entries:
                for direction, prompts in entry["forms"][form].items():
                    for item in prompts:
                        if "source_word" in item:
                            source = item["source_word"]
                            require(source not in sources, f"{group} repeated source {source}")
                            sources.add(source)
                        text = item["cue"] if direction == "spell" else " ".join(item.get("lines", []))
                        leaked = (tokens(text.replace("’", "'")) - {item["word"]}) & paired
                        require(not leaked, f"{group}.{form} mixed cue reveals {sorted(leaked)}")


def validate_secondary(cards, review_cards):
    """Keep the older-reader pilot separate from pattern suggestions and single-word recall."""
    expected = {"F120": "port spect dict tract struct", "F121": "tele micro hydro bio geo",
                "F122": "ity", "F123": "family"}
    pilot = {p + "." + k for p, parts in expected.items() for k in parts.split()}
    require(set(cards) == pilot | set(TRANSFER_PARTS)
            and set(expected) <= set(review_cards), "Secondary pilot inventory")
    reserved_terms, examples = set(), set()
    for key, card in cards.items():
        parent, feature = key.split(".")
        require(all(isinstance(card.get(k), str) and card[k].strip()
                    for k in ("title", "teach", "transfer")) and set(card["forms"]) == {"A", "B"}, key)
        examples.update(tokens(card["teach"] + " " + card["transfer"]))
        for form, record in card["forms"].items():
            fields = {"word", "cue", "note", "term", "passage", "question", "answer"}
            if key in TRANSFER_PARTS:
                fields.update({"build", "example"})
            reference = "reading_beats" if key in SUBJECT_BEATS else "reading_parts"
            require(set(record) == fields | {"read", reference} and
                    all(isinstance(record[k], str) and record[k].strip() for k in fields), key + " private key")
            word, term, reading = record["word"], record["term"], record["read"]
            require(isinstance(reading, list) and len(reading) == (2 if parent in {"F122", "F123"} else 1),
                    key + " reading terms")
            require(word in tokens(record["cue"]) and term in tokens(record["passage"])
                    and record["question"].endswith("?"), key + " context")
            if parent in {"F120", "F121"}:
                part = TRANSFER_PARTS.get(key, feature)
                require(all(part in w for w in [word, term, *reading]), key + " word part")
            if parent == "F122":
                noun = reading[0] if key in TRANSFER_PARTS and form == "B" else reading[1]
                require(all(w.endswith("ity") for w in [word, term, noun]), key + " suffix")
            for w in [word, term, *reading]:
                require(isinstance(w, str) and re.fullmatch("[a-z]+", w) and w not in reserved_terms,
                        key + " distinct pilot terms")
                reserved_terms.add(w)
            if reference == "reading_parts":
                before, target, after = reading[0].partition(part)
                require(record[reference] == [before, target, after] and target == part and reading[0] != part,
                        key + " isolated reading span")
            else:
                beats = record[reference]
                words, expected_beats = SUBJECT_BEATS[key]["AB".index(form)]
                require(reading == words.split(), key + " transfer comparison")
                require(isinstance(beats, list) and all(type(n) is int for n in beats)
                        and beats == expected_beats, key + " displayed stress order")
    require(not reserved_terms & examples, "Secondary prompt in a pilot teaching example")
    return reserved_terms, examples


def validate_transfer(focus, independent, focused_words, core, teaching):
    """A learner can visit the secondary material before or after the focused checks."""
    require(focus["secondary"].keys().isdisjoint(focus["routes"]), "Shared goal ID")
    forms = {key + "." + form: record for key in TRANSFER_PARTS
             for form, record in focus["secondary"][key]["forms"].items()}
    targets = {key: {r["word"], r["term"], *r["read"]} for key, r in forms.items()}
    reserved = set().union(*targets.values())
    original = {p if isinstance(p, str) else p["word"] for lesson in core.values()
                for form in lesson.values() for prompts in form.values() for p in prompts}
    require(not reserved & (original | focused_words | teaching), "Transfer target already in use")
    for key, record in forms.items():
        text = tokens(" ".join(v for v in record.values() if isinstance(v, str)))
        require(not text & (independent | (reserved - targets[key])), key + " transfer cue reveals another check")
        require(not tokens(record["passage"]) & {record["word"], *record["read"]},
                key + " passage repeats isolated task")
        require(not tokens(record["cue"]) & {record["term"], *record["read"]},
                key + " dictation gives later word")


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
    expected_keys.update({parent + "." + word: "recall" for parent, words in EXTRA_RECALL.items()
                          for word in words.split()})
    members = validate_mixed(focus["mixed"])
    expected_keys.update(dict.fromkeys(members - APPLICATION_WORDS.keys(), "pattern"))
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
        related = RELATED_LESSONS.get(key)
        require(entry.get("transfer_card") == SUBJECT_LINKS.get(key, (None, None))[1], key + " transfer link")
        require(entry.get("related") == related and (not related or related in known), key + " related lesson")
        require(all(isinstance(entry[k], str) and entry[k].strip()
                    for k in ("title", "teach", "transfer", "criterion")), key)
        examples.update(tokens((entry["teach"] + " " + entry["transfer"]).replace("’", "'")))
        for letter, form in entry["forms"].items():
            require(set(form) == kinds[kind], key + " directions")
            for direction, prompts in form.items():
                require(len(prompts) == (1 if kind in {"recall", "application"} else 2), key + " prompt count")
                for item in prompts:
                    word, cue = item["word"], item["cue"]
                    require(isinstance(word, str) and word.strip() and isinstance(cue, str) and cue.strip(), key)
                    if kind == "application" and word in CONTEXT_LINES:
                        lines = item.get("lines")
                        require(direction == "read" and isinstance(lines, list)
                                and len(lines) == len(set(lines)) == CONTEXT_LINES[word]
                                and all(isinstance(line, str) and word in tokens(line) for line in lines),
                                key + " learner context")
                    else:
                        require("lines" not in item, key + " unexpected learner context")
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
                    validate_review(key, item, letter, direction)
                    if "after" in item:
                        examples.update(tokens(item["after"]))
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
        if parent == "F077":
            # The helper can withhold one family, then sample its bare base once.
            sample = entry["forms"]["A"]["spell"][0]
            models = (entry["teach"] + " " + entry["transfer"]).lower()
            roots = set(MIXED_GROUPS["F077.families"].split())
            require(sample["word"] == feature and feature in tokens(models) and
                    not any(root in models for root in roots - {feature}), key + " reserved family")
        if kind == "recall":
            require(entry["forms"]["A"]["spell"][0]["cue"] != entry["forms"]["B"]["spell"][0]["cue"],
                    key + " recall context")
    # Applications deliberately revisit taught words and never generate placement evidence.
    independent = distinct - set().union(*APPLICATION_WORDS.values())
    leaked = examples & independent
    require(not leaked, f"Focused prompt in a teaching card {sorted(leaked)}")
    terms, secondary_examples = validate_secondary(focus["secondary"], cards)
    require(not independent & (terms | secondary_examples), "Secondary material repeats a focused check")
    validate_transfer(focus, independent, distinct, core, examples)
    validate_mixed_cues(focus)


# These are separate invitations, never evidence for a reading or spelling mark.
PLAY_SKILLS = {
    "O01": "detail order", "O02": "print start next return", "O03": "two three",
    "O04": "joinTwo splitTwo joinThree splitThree", "O05": "choose make",
    "O06": "join split cluster", "O07": "match first", "O08": "last middle",
    "O09": "two three cluster", "O10": "two three cluster", "O11": "add remove",
    "O12": "start middle end",
}
PLAY_MATCHES = {
    "O05.choose": {"cat": "hat", "bee": "key", "moon": "spoon", "clock": "sock"},
    "O07.match": {"moon": "mouse", "sun": "sock", "leaf": "lion", "fish": "fox"},
}


def validate_play_item(key, item):
    """Check the restricted word frames used here, without inferring speech from arbitrary print."""
    parent, task = key.split(".")
    fields = {"ask", "note"}
    require(isinstance(item, dict) and all(isinstance(item.get(f), str) and item[f].strip()
                                           for f in fields), key + " invitation")
    if parent == "O02" or key in PLAY_MATCHES:
        if parent == "O02":
            fields.update({"lines", "picture"})
            lines = item.get("lines")
            require(isinstance(lines, list) and len(lines) == 2 and all(
                isinstance(line, str) and len(line.split()) == 3 and "\n" not in line
                and len(line) <= 17 for line in lines), key + " two printed lines")
            pictures = [item.get("picture")]
        else:
            fields.update({"anchor", "match", "pictures"})
            pictures = item.get("pictures")
            require(isinstance(pictures, list) and len(pictures) == 2, key + " picture choices")
        require(all(isinstance(p, dict) and set(p) == {"name", "symbol"}
                    and all(isinstance(s, str) and s.strip() for s in p.values()) for p in pictures),
                key + " picture")
        if key in PLAY_MATCHES:
            names = [p["name"] for p in pictures]
            index = item.get("match")
            require(type(index) is int and index in (0, 1) and len(set(names)) == 2
                    and pictures[0]["symbol"] != pictures[1]["symbol"]
                    and PLAY_MATCHES[key].get(item.get("anchor")) == names[index]
                    and item["note"].startswith(names[index] + ".")
                    and names == [w for w in re.findall("[a-z]+", item["ask"].lower()) if w in names],
                    key + " picture key")
    if parent in {"O03", "O04", "O06", "O09", "O10"}:
        fields.add("units")
        units = item.get("units")
        size = 2 if parent == "O06" or task.lower().endswith("two") else 4 if task == "cluster" else 3
        require(isinstance(units, list) and len(units) == size
                and all(isinstance(s, str) and s.strip() for s in units), key + " unit count")
        if parent == "O03":
            require(" ".join(units) + "." in item["ask"], key + " spoken phrase")
        if parent in {"O04", "O06"}:
            require("".join(units) in item["ask"] and item["note"].startswith("".join(units) + " · "),
                    key + " spoken chunks")
        if parent == "O06":
            require(len(units[0]) == (2 if task == "cluster" else 1)
                    and units[1][0] in "aeiou", key + " onset")
    if parent in {"O09", "O10", "O11", "O12"}:
        fields.add("tiles")
        tiles = item.get("tiles")
        require(isinstance(tiles, list) and 2 <= len(tiles) <= 4
                and all(isinstance(s, str) and re.fullmatch("[a-z]", s) for s in tiles), key + " tile set")
        word = "".join(tiles)

        def sound(s):
            return "short " + s if s in "aeiou" else s

        if parent in {"O09", "O10"}:
            require(units == [sound(s) for s in tiles] and item["note"].startswith(word + " · ")
                    and (" · ".join(units) if parent == "O09" else word) in item["ask"],
                    key + " sound sequence")
            if task == "cluster":
                require(bool(re.fullmatch("[^aeiou]{2}[aeiou][^aeiou]" if parent == "O09"
                                          else "[^aeiou][aeiou][^aeiou]{2}", word)), key + " cluster position")
        else:
            fields.add("start")
            start = item.get("start")
            require(isinstance(start, str) and re.fullmatch("[a-z]{3,5}", start)
                    and item["ask"].startswith(f"Say {start}.") and item["note"].startswith(word + "."),
                    key + " change prompt")
            if parent == "O11":
                require((word == "s" + start if task == "add" else start == "s" + word),
                        key + " change direction")
            else:
                i = ["start", "middle", "end"].index(task)
                require(len(start) == len(word) == 3 and word[i] != start[i]
                        and word == start[:i] + word[i] + start[i+1:]
                        and item["ask"].endswith(f"sound {sound(word[i])}. What word now?"),
                        key + " substitution position")
    require(set(item) == fields, key + " unexpected play field")


def validate_play(focus):
    cards = focus.get("play_cards")
    expected = {k + "." + task for k, tasks in PLAY_SKILLS.items() for task in tasks.split()}
    require(isinstance(cards, dict) and set(cards) == expected, "Play card inventory")
    text_fields = {"title", "watch", "prepare", "model", "together", "repair", "transfer", "older"}
    for key, card in cards.items():
        require(set(card) == text_fields | {"forms"} and all(isinstance(card[k], str) and card[k].strip()
                for k in text_fields) and set(card["forms"]) == {"A", "B"}, key + " play card")
        distinct = set()
        for letter, pair in card["forms"].items():
            require(isinstance(pair, list) and len(pair) == 2, key + " play pair")
            for i, item in enumerate(pair):
                validate_play_item(key, item)
                if key.startswith("O08."):
                    source = focus["routes"][key]["forms"][letter]["play"][i]
                    require(item == {"ask": source["word"], "note": source["cue"]}, key + " original position")
                signature = (item["ask"], tuple(item.get("lines", [])))
                require(signature not in distinct, key + " repeated play invitation")
                distinct.add(signature)
            if key in PLAY_MATCHES:
                require({item["match"] for item in pair} == {0, 1}, key + " vary picture order")
            if key.startswith(("O09.", "O10.")):
                require(sum(x != y for x, y in zip(pair[0]["units"], pair[1]["units"])) == 1,
                        key + " change one sound")


FIRST_VOWELS = {"F002": "a", "F003": "i", "F004": "o", "F005": "u", "F006": "e"}
FIRST_SEVEN = "mastipn"


def validate_first_steps(steps):
    """Bound the first word sample to its intended letter set and feature."""
    require(isinstance(steps, dict) and set(steps) == {"letters", "words"}, "First steps")
    letters = steps["letters"]
    require(set(letters) == {"L" + chr(i) for i in range(65, 91)}, "Letter inventory")
    for key, card in letters.items():
        ch = key[1].lower()
        require(set(card) == {"foils", "anchors", "model", "apply", "lower", "upper"}
                and all(isinstance(card[k], str) and card[k].strip() for k in card if k != "anchors"),
                key + " letter guidance")
        require(re.fullmatch("[a-z]{2}", card["foils"]) and len(set(ch + card["foils"])) == 3,
                key + " letter choices")
        anchors = card["anchors"]
        require(isinstance(anchors, list) and len(anchors) == 2 and all(
            isinstance(w, str) and re.fullmatch("[a-z]+", w)
            and (w.endswith(ch) if ch == "x" else w[1:2] == "o" if ch == "o"
                 else w[1:2] == "e" if ch == "e" else w.startswith("qu" if ch == "q" else ch))
            for w in anchors) and anchors[0] != anchors[1], key + " anchor position")
    cards = steps["words"]
    require(set(cards) == set(FIRST_VOWELS) | {"F001", "F008", "F010"}, "First word inventory")
    fields = {"title", "watch", "model", "together", "repair", "line", "transfer"}
    used = set()
    for key, card in cards.items():
        require(set(card) == fields | {"forms"} and all(isinstance(card[k], str)
                and card[k].strip() for k in fields) and set(card["forms"]) == {"A", "B"},
                key + " word guidance")
        for form in card["forms"].values():
            require(set(form) == {"spell", "read"} and all(isinstance(pair, list)
                    and len(pair) == 2 for pair in form.values()), key + " two per direction")
            for item in form["spell"]:
                require(isinstance(item, dict) and set(item) == {"word", "cue"}
                        and isinstance(item["cue"], str) and item["word"] in re.findall(
                            "[a-z]+", item["cue"].lower()), key + " dictated context")
            for direction, pair in form.items():
                items = [x["word"] for x in pair] if direction == "spell" else pair
                for word in items:
                    require(isinstance(word, str) and word not in used, key + " reused word")
                    used.add(word)
                    if key == "F008":
                        require(re.fullmatch("qui[dptz]" if direction == "read"
                                             else "qu(?:ick|ack|ill|ilt)", word), key + " initial qu")
                    elif key == "F010":
                        require(re.fullmatch("y[aeiu][kmnpst]", word), key + " initial y")
                    else:
                        require(re.fullmatch("[bdfghjlmnprstvw][aeiou][bdfglmnprst]", word)
                                and not word.startswith(("gi", "ge")), key + " plain frame")
                        if key == "F001":
                            require(set(word) <= set(FIRST_SEVEN), key + " first seven only")
                        else:
                            require(word[1] == FIRST_VOWELS[key], key + " target vowel")
                if key == "F001":
                    require({w[1] for w in items} == {"a", "i"}, key + " both vowels")
                if key in FIRST_VOWELS:
                    require(items[0][::2] != items[1][::2], key + " change frame")
        if key == "F001":
            require(set(re.sub("[^a-z]", "", card["line"].lower())) <= set(FIRST_SEVEN),
                    key + " first line")
        teaching = set(re.findall("[a-z]+", " ".join(card[k] for k in fields - {"title", "watch"}).lower()))
        reserve = card["forms"]["B"]
        require(teaching.isdisjoint(reserve["read"] + [item["word"] for item in reserve["spell"]]),
                key + " keep later words out of instruction")


# Keys identify a specific position or comparison. A word memory never becomes a
# pattern recommendation merely because two examples use the same letters.
CONSONANT_FEATURES = {
    "F011": "voice air", "F012": "ff ll single", "F013": "ss zz single",
    "F014": "start end", "F015": "start middle end", "F017": "start end",
    "F018": "wh h", "F019": "start end", "F020": "ang ing ong ung",
    "F021": "ank ink onk unk", "F022": "bl cl pl sl fl gl",
    "F023": "br cr gr pr fr dr tr", "F025": "spr str scr spl squ thr",
    "F026": "ft ld lf lk lt mp nd", "F027": "nt pt sk sp st", "F028": "open close",
    "F029": "c k exception", "F033": "hard e i y", "F035": "kn wr gn",
    "F040": "old olt ost ild ind wind",
}
CONSONANT_MEMORY = {
    "F011.voice", "F012.single", "F013.single", "F015.end", "F018.h", "F028.open",
    "F028.close", "F029.exception", "F035.gn", "F040.ost", "F040.ild",
}


def consonant_modes(key):
    if key == "F040.wind":
        return {"read": "context"}
    if key in CONSONANT_MEMORY:
        return {"read": "word", "spell": "word"}
    if key.startswith("F029."):
        return {"read": "word", "spell": "pair"}
    word_only = key.startswith(("F011.", "F015.", "F018.", "F019.", "F033.", "F035.", "F040."))
    return {"read": "pair", "spell": "word" if word_only or key == "F017.end" else "pair"}


def consonant_match(key, word):
    lesson, feature = key.split(".")
    special = {
        "F011.voice": ("s$", {"is", "his", "has", "as"}),
        "F011.air": ("s$", {"us", "gas", "yes", "bus"}),
        "F012.single": ("[fl]$", {"if", "chef", "pal", "gal"}),
        "F013.single": ("[sz]$", {"quiz", "fez", "thus", "plus"}),
        "F014.start": ("^th", {"thin", "thud", "thank", "thump"}),
        "F014.end": ("th$", {"moth", "math", "path", "bath"}),
        "F015.start": ("^th", {"this", "that", "then", "them"}),
        "F015.middle": ("(?<=[a-z])th(?=[aeiou])", {"father", "brother", "other", "weather"}),
        "F015.end": ("th(?=e?$)", {"bathe", "smooth", "soothe", "clothe"}),
        "F018.wh": ("^wh", {"when", "whip", "whiz", "wham"}),
        "F018.h": ("^wh", {"who", "whose", "whom", "whoever"}),
        "F026.lk": ("lk$", {"milk", "silk", "bulk", "sulk"}),
        "F028.open": ("^pl", {"plant", "plump", "plank", "plink"}),
        "F028.close": ("nt$", {"print", "slant", "front", "grunt"}),
        "F029.exception": ("^k", {"kangaroo", "kayak", "koala", "karate"}),
        "F040.ost": ("ost$", {"most", "post", "lost", "cost"}),
        "F040.ild": ("ild$", {"mild", "wild", "gild", "child"}),
        "F040.wind": ("^wind$", {"wind"}),
    }
    if key in special:
        expression, allowed = special[key]
        return re.search(expression, word) if word in allowed else None
    if lesson in {"F017", "F019"}:
        group = "ch" if lesson == "F017" else "ph"
        return re.search("^" + group if feature == "start" else group + "$", word)
    if lesson == "F029":
        return re.match("c(?=[aou])" if feature == "c" else "k(?=[ei])", word)
    if lesson == "F033":
        after = "[aou]" if feature == "hard" else feature
        return re.match("c(?=" + after + ")", word)
    if lesson in {"F022", "F023", "F025", "F035"}:
        return re.match(feature + "(?=[aeiou])", word)
    return re.search(feature + "$", word)


def consonant_loci(key):
    lesson, feature = key.split(".")
    if lesson in {"F022", "F023", "F025", "F026", "F027"}:
        third = ["Third in group"] if lesson == "F025" and feature != "thr" else []
        return ["First in group", "Second in group"] + third
    if key == "F040.wind":
        return ["Vowel", "Meaning"]
    return {
        "F019": ["Sound", "Exact letters"], "F020": ["Vowel", "Nasal ending"],
        "F021": ["Vowel", "Nasal sound", "Last k"], "F028": ["Opening group", "Ending group"],
        "F040": ["Vowel", "Ending"],
    }.get(lesson, [])


def validate_consonants(section):
    require(isinstance(section, dict) and set(section) == {"lessons", "cards"}, "Consonant bank")
    lessons, cards = section["lessons"], section["cards"]
    require(set(lessons) == set(CONSONANT_FEATURES), "Consonant lessons")
    expected = {k + "." + x for k, parts in CONSONANT_FEATURES.items() for x in parts.split()}
    require(set(cards) == expected, "Consonant features")
    for code, lesson in lessons.items():
        require(set(lesson) == {"title", "model", "together", "repair", "line", "transfer"}
                and all(isinstance(t, str) and t.strip() for t in lesson.values()), code + " teaching")
    used = set()
    for key, card in cards.items():
        code = key.split(".")[0]
        require(set(card) == {"title", "watch", "modes", "loci", "forms"}
                and all(isinstance(card[k], str) and card[k].strip() for k in ("title", "watch"))
                and card["modes"] == consonant_modes(key) and set(card["forms"]) == {"A", "B"},
                key + " directions")
        require(card["loci"] == consonant_loci(key), key + " observation positions")
        teaching = tokens(" ".join(lessons[code].values()).replace("’", "'"))
        for form, items in card["forms"].items():
            require(isinstance(items, list) and len(items) == 2, key + " pair")
            for i, item in enumerate(items):
                fields = {"word", "cue", "part"}
                word = item.get("word")
                require(isinstance(word, str) and re.fullmatch("[a-z]+", word)
                        and isinstance(item.get("cue"), str) and word in tokens(item["cue"]), key + " cue")
                require(key == "F040.wind" or word not in used, key + " duplicate " + word)
                used.add(word)
                match = consonant_match(key, word)
                require(match and item.get("part") == [word[:match.start()], match.group(), word[match.end():]],
                        key + " private target")
                if key in {"F011.voice", "F040.wind"}:
                    fields.add("line")
                    require(item.get("line") == item["cue"] and len(item["line"].split()) >= 3,
                            key + " context")
                if key == "F040.wind":
                    fields.add("meaning")
                    air = (form == "A") == (i == 0)
                    ending = "pinned" if air else "lined"
                    require(item.get("meaning", "").endswith(ending)
                            and ("A cold" in item["line"] or "shook" in item["line"]) == air,
                            key + " meaning")
                elif form == "B":
                    require(word not in teaching, key + " later word in teaching")
                if code == "F028":
                    fields.update({"edges", "isolate"})
                    require(item.get("edges") == [word[:2], word[-2:]] and len(item.get("isolate", [])) == 2,
                            key + " both edges")
                    first, last = item["isolate"]
                    require(first.startswith(word[:2]) and last.endswith(word[-2:])
                            and first[2] in "aeiou" and last[-3] in "aeiou"
                            and first != word and last != word, key + " isolated comparisons")
                require(set(item) == fields, key + " unexpected field")


# Each group has an independent reading / spelling policy. A dash omits a direction.
VOWEL_GROUPS = {
    ("frame", "pp"): "F043.long F044.long F045.long",
    ("frame", "ww"): "F047.one F047.two",
    ("reason", "c-"): "F043.switch F043.jobs F044.switch F044.short F045.switch",
    ("meaning", "-w"): "F045.meaning",
    ("meaning", "c-"): "F051.says F054.compare F066.compare",
    ("meaning", "x-"): "F062.row",
    ("glide", "ww"): "F046.glide F046.plain F046.local F064.glide F064.local F065.ue F065.ew",
    ("soft", "pw"): "F049.ce F049.ge",
    ("suffix", "cc"): "F049.suffix",
    ("team", "pw"): ("F050.inside F051.end F053.inside F054.inside F058.beforeT "
                     "F061.inside F062.one F062.two F066.moon F068.book"),
    ("team", "ww"): "F058.final F060.one F060.longer F068.other",
    ("choice", "-c"): "F050.choice F053.choice F061.choice F065.choice",
    ("base", "cc"): "F051.base",
    ("medial", "ww"): "F057.medial F057.variable",
    ("label", "l-"): "F058.sign",
    ("variant", "ww"): "F066.local F068.blood",
}
VOWEL_MODES = {"p": "pair", "w": "word", "c": "compare", "x": "context", "l": "label"}
VOWEL_RULES = {
    "F043.long": "[a-z]a[a-z]e", "F044.long": "[a-z]i[a-z]e", "F045.long": "[a-z]o[a-z]e",
    "F049.ce": "[a-z]+ce", "F049.ge": "[a-z]+ge",
    "F050.inside": "[a-z]ai[a-z]", "F051.end": "[a-z]ay",
    "F053.inside": "[a-z]ee[a-z]", "F054.inside": "[a-z]ea[a-z]",
    "F057.medial": "[a-z]+i[ao]", "F057.variable": "[a-z]+i[aou][a-z]*",
    "F058.final": "[a-z]+igh", "F058.beforeT": "[a-z]ight",
    "F061.inside": "[a-z]oa[a-z]", "F062.one": "[a-z]{2}ow",
    "F065.ue": "[a-z]{2}ue", "F065.ew": "[a-z]{2}ew",
    "F066.moon": "[a-z]oo[a-z]", "F068.book": "[a-z]oo[a-z]",
}
VOWEL_REVIEWED = {
    "F043.jobs": "save have glove wave", "F044.short": "give live active native",
    "F045.meaning": "rode sole hole rose", "F046.glide": "cube mule cute mute",
    "F046.plain": "rude rule flute prune", "F046.local": "tune tube dune duke",
    "F047.one": "theme these gene scheme", "F047.two": "athlete concrete complete trapeze",
    "F049.suffix": "noticeable noticing changing changeable", "F051.base": "play playing stay staying",
    "F051.says": "says pays sprays says", "F054.compare": "seat head bread lean",
    "F058.sign": "zigh vight figh jight", "F060.one": "gym myth lynx sync",
    "F060.longer": "symbol system crystal lyric", "F062.two": "window shadow yellow pillow",
    "F062.row": "row row row row", "F064.glide": "human music pupil cubic",
    "F064.local": "tulip duty tutor tuna", "F066.moon": "moon food boot soon",
    "F066.local": "roof room root hoof", "F066.compare": "pool took shook spoon",
    "F068.book": "book wood good cook", "F068.other": "put full push bush",
    "F068.blood": "blood flood bloodstream floodplain",
}
VOWEL_CHOICES = {"F050": ("ai", "ay"), "F053": ("ee", "ea"), "F061": ("oa", "ow"), "F065": ("ue", "ew")}
VOWEL_AFTER = {"F044.short": "F044.long", "F045.meaning": "F045.switch"}
VOWEL_LINES = {"F044.short", "F051.says", "F054.compare", "F062.row"}


def validate_vowel_item(key, task, item, index):
    code = key[:4]
    fields = {"word", "cue", "part"}
    word, cue, part = item.get("word"), item.get("cue"), item.get("part")
    require(isinstance(word, str) and re.fullmatch("[a-z]+", word) and isinstance(cue, str)
            and cue.strip() and (task == "label" or word in tokens(cue)), key + " cue")
    require(isinstance(part, list) and len(part) == 3 and all(isinstance(s, str) for s in part)
            and part[1] and "".join(part) == word, key + " focus spelling")
    if key in VOWEL_RULES:
        require(re.fullmatch(VOWEL_RULES[key], word), key + " word frame")
    if key in VOWEL_REVIEWED:
        require(word == VOWEL_REVIEWED[key].split()[index], key + " reviewed example")
    if task == "choice":
        team = VOWEL_CHOICES[code][int(index in (1, 2))]
        require(part[1] == team and (not part[2] if team in {"ay", "ow", "ue", "ew"} else part[2]),
                key + " mixed spelling position")
    if code == "F057":
        require(part[1] == "i" and part[2][:1] in {"a", "o", "u"}, key + " written medial i")
    if task == "reason":
        fields.add("explain")
        reason = item.get("explain")
        require(isinstance(reason, str) and reason.strip(), key + " explanation")
        if key.endswith(".switch"):
            require(("long" in reason) == word.endswith("e"), key + " explanation mismatch")
        if key == "F044.short":
            require("long" not in reason and "follows v" in reason, key + " short i exception")
    if key in VOWEL_LINES:
        fields.add("line")
        require(item.get("line") == cue and len(cue.split()) >= 3, key + " sentence")
    if task == "label" or key == "F062.row":
        fields.add("meaning")
        meaning = item.get("meaning", "")
        if task == "label":
            require("Pretend" in meaning and ("final t" in meaning) == word.endswith("t"), key + " label")
        else:
            line = index in (0, 3)
            require(meaning.endswith("go" if line else "cow") and ("row" in cue)
                    and (("front" in cue or "beans" in cue) == line), key + " meaning")
    if task in {"base", "suffix"}:
        fields.add("base")
        expected = (("play", "stay") if task == "base" else ("notice", "change"))[index // 2]
        require(item.get("base") == expected, key + " base")
    require(set(item) == fields, key + " unexpected field")


# Each row follows the two turns in A, then the two turns in B. The brackets
# protect the focus span even where the same sound has several spellings.
ALTERNATIVE_GROUPS = {
    ("team", "pw"): "F069.inside F070.final F071.inside F071.ends F072.one F076.short",
    ("edge", "ww"): "F069.end F081.final",
    ("team", "ww"): "F069.frame F070.more F071.other F072.longer F076.longer",
    ("retained", "cc"): "F070.retained",
    ("position", "c-"): "F070.place",
    ("choice", "-c"): "F070.choice F071.choice F082.erIr F082.irUr F082.urEr",
    ("team", "c-"): "F072.compare F076.compare",
    ("sense", "x-"): "F072.bow",
    ("tense", "x-"): "F076.read",
    ("rhotic", "ww"): "F078.simple F078.afterW F081.strong F082.simple F082.cluster",
    ("rhotic", "c-"): "F078.switch",
    ("stress", "ww"): "F081.weak",
    ("grammar", "x-"): "F081.perfect",
    ("family", "ww"): "F084.air F084.are F084.ear",
}
ALTERNATIVE_FRAMES = {
    "F069.inside": "b[oi]l f[oi]l j[oi]n c[oi]l",
    "F069.end": "v[oi]ce n[oi]se p[oi]se ch[oi]ce",
    "F069.frame": "p[oi]nt sp[oi]l j[oi]nt m[oi]st",
    "F070.final": "b[oy] j[oy] c[oy] s[oy]",
    "F070.more": "enj[oy] ann[oy] empl[oy] destr[oy]",
    "F070.retained": "t[oy]s enj[oy]ing ann[oy]ed b[oy]s",
    "F070.place": "c[oi]n t[oy] dec[oy] [oi]l",
    "F070.choice": "s[oi]l pl[oy] conv[oy] av[oi]d",
    "F071.inside": "[ou]t l[ou]d p[ou]t sh[ou]t",
    "F071.ends": "c[ou]nt s[ou]nd f[ou]nd r[ou]nd",
    "F071.other": "s[ou]p gr[ou]p y[ou]th y[ou]",
    "F071.choice": "m[ou]th d[ow]n cr[ow]n sc[ou]t",
    "F072.one": "c[ow] n[ow] h[ow] v[ow]",
    "F072.longer": "t[ow]nship br[ow]nie c[ow]bell p[ow]der",
    "F072.compare": "sn[ow] br[ow]n cl[ow]n gr[ow]",
    "F072.bow": "b[ow] b[ow] b[ow] b[ow]",
    "F076.short": "h[ea]d d[ea]d d[ea]f m[ea]nt",
    "F076.longer": "r[ea]dy st[ea]dy f[ea]ther w[ea]ther",
    "F076.compare": "br[ea]d b[ea]d ch[ea]p br[ea]th",
    "F076.read": "r[ea]d r[ea]d r[ea]d r[ea]d",
    "F078.simple": "p[ar]k c[ar]d b[ar]k d[ar]k",
    "F078.switch": "c[a]t c[ar]t h[ar]d h[a]d",
    "F078.afterW": "w[ar]m w[ar]n w[ar]d w[ar]t",
    "F081.strong": "f[er]n h[er] t[er]m p[er]ch",
    "F081.final": "s[er]ve n[er]ve sw[er]ve cons[er]ve",
    "F081.weak": "help[er] farm[er] paint[er] teach[er]",
    "F081.perfect": "p[er]fect p[er]fect p[er]fect p[er]fect",
    "F082.simple": "b[ir]d d[ir]t f[ir]m g[ir]l",
    "F082.cluster": "sk[ir]t tw[ir]l st[ir] sm[ir]k",
    "F082.erIr": "g[er]m sh[ir]t th[ir]d v[er]b",
    "F082.irUr": "f[ir]st b[ur]n c[ur]l b[ir]th",
    "F082.urEr": "t[ur]n st[er]n h[er]d h[ur]t",
    "F084.air": "p[air] ch[air] st[air] f[air]",
    "F084.are": "c[are] sh[are] sc[are] b[are]",
    "F084.ear": "b[ear] p[ear] w[ear] sw[ear]",
}
CONTEXT_KEYS = {
    "sense": (("dancers", "ribbon", "parcel", "heads"), ("bend", "knot"), ("cow", "snow")),
    "tense": (("every day", "yesterday", "last night", "each night"),
              ("present", "completed"), ("seed", "bed")),
    "grammar": (("fit", "practice", "design", "hike"), ("description", "action"),
                ("first beat", "second beat")),
}


def validate_alternative_item(key, task, item, index):
    word, part, cue = item.get("word"), item.get("part"), item.get("cue")
    require(isinstance(word, str) and isinstance(cue, str) and word in tokens(cue), key + " cue")
    require(isinstance(part, list) and len(part) == 3 and all(isinstance(v, str) for v in part)
            and "".join(part) == word and "{}[{}]{}".format(*part) == ALTERNATIVE_FRAMES[key].split()[index],
            key + " reviewed spelling and position")
    fields = {"word", "part", "cue"}
    if task in CONTEXT_KEYS:
        fields.update(("line", "meaning"))
        clues, senses, endings = CONTEXT_KEYS[task]
        sense = int(index in (1, 2))
        meaning = item.get("meaning")
        require(item.get("line") == cue and clues[index] in cue.lower()
                and re.findall("[a-z]+", cue.lower()).count(word) == 1
                and isinstance(meaning, str) and senses[sense] in meaning and meaning.endswith(endings[sense]),
                key + " context key")
    if task == "retained":
        fields.add("base")
        require(item.get("base") == part[0] + part[1] and part[2] in ("s", "ed", "ing"), key + " retained base")
    if task == "position":
        fields.add("explain")
        expected = "At the end of the base." if word.endswith("oy") else "Before the last consonant."
        require(item.get("explain") == expected, key + " position clue")
    if task == "family" and index % 2 == 0:
        fields.add("related")
        related = item.get("related")
        require(isinstance(related, dict) and set(related) == {"word", "cue"} and related["word"] == word + "s"
                and isinstance(related["cue"], str) and related["word"] in tokens(related["cue"]),
                key + " related spelling")
    require(set(item) == fields, key + " unexpected field")


def validate_alternatives(bank, roots, earlier_labels):
    validate_pair_bank(bank, roots, earlier_labels, ALTERNATIVE_GROUPS, validate_alternative_item,
                       {("F072.bow", "bow"), ("F076.read", "read"), ("F081.perfect", "perfect")})
    cards = bank["cards"]
    later = {x["word"] for v in cards.values() for x in v["forms"]["B"]}
    seen = {x["word"] for v in cards.values() for form in v["forms"].values() for x in form}
    for key, card in cards.items():
        if card["task"] == "rhotic" and "spell" in card["fields"]:
            require(card["fields"]["spell"] == ["Vowel letter", "Written r", "Other letters"], key + " written r")
        for pair in card["forms"].values():
            for item in pair:
                require(not (tokens(item["cue"]) & later - {item["word"]}), key + " later word in cue")
                if "related" in item:
                    word = item["related"]["word"]
                    require(word not in seen and word not in earlier_labels, key + " repeated relative")
                    seen.add(word)
                    require(not tokens(item["related"]["cue"]) & later, key + " later word in related cue")


def validate_vowels(bank, roots, earlier_labels):
    validate_pair_bank(bank, roots, earlier_labels, VOWEL_GROUPS, validate_vowel_item,
                       {("F062.row", "row"), ("F051.says", "says")})


SYLLABLE_GROUPS = {
    ("compound", "pp"): "F088.closed F088.final",
    ("single", "pw"): "F088.single",
    ("divide", "cw"): "F090.open F090.closed F090.switch",
    ("firstE", "pp"): "F091.early",
    ("lastE", "pp"): "F091.late F091.other",
    ("apart", "cw"): "F092.ia F092.more",
    ("team", "pw"): "F093.ee F093.ea",
    ("contrast", "cc"): "F093.compare",
    ("strong", "pp"): "F094.ar F094.or",
    ("weak", "pw"): "F094.weak",
    ("beforeLe", "cw"): "F094.beforeLe",
    ("ending", "pp"): "F095.cluster",
    ("double", "cc"): "F095.double",
    ("endingMix", "cw"): "F095.el F095.al",
}
SYLLABLE_FRAMES = {
    "F088.closed": "[flat]bed [hand]bell [log]jam [ink]pot",
    "F088.final": "fish[bone] sun[shade] mud[slide] back[stroke]",
    "F088.single": "[can]did [rus]tic [fran]tic [splen]did",
    "F090.open": "[lo]tus [ro]dent [ha]ven [wa]fer",
    "F090.closed": "[med]ic [mim]ic [rel]ic [ton]ic",
    "F090.switch": "[ra]zor [sat]in [gav]el [ti]dal",
    "F091.early": "[rose]bud [side]step [home]sick [gate]post",
    "F091.late": "ign[ite] coll[ide] conf[ide] subs[ide]",
    "F091.other": "prov[oke] disp[ose] encl[ose] dev[ote]",
    "F092.ia": "b[ia]s tr[ia]d v[ia]l v[ia]duct",
    "F092.more": "cam[eo] met[eo]r rod[eo] calc[iu]m",
    "F093.ee": "sp[ee]dy sh[ee]pish br[ee]zy st[ee]ple",
    "F093.ea": "b[ea]ker cr[ea]my sn[ea]ky l[ea]ky",
    "F093.compare": "w[ea]ver p[eo]ny her[oi]c st[ea]mer",
    "F094.ar": "h[ar]pist b[ar]ter t[ar]dy m[ar]lin",
    "F094.or": "h[or]net f[or]tress d[or]mant v[or]tex",
    "F094.weak": "blend[er] pitch[er] skipp[er] glid[er]",
    "F094.beforeLe": "h[ur]dle g[ar]gle g[ur]gle c[ur]dle",
    "F095.cluster": "crin[kle] fum[ble] dim[ple] trem[ble]",
    "F095.double": "br[i]dle f[i]ddle gr[i]ddle [i]dle",
    "F095.el": "wobb[le] weas[el] bush[el] grumb[le]",
    "F095.al": "lad[le] spin[al] flor[al] nob[le]",
}
REPORT_WORDS = {
    "F088": ("sandbank", "hotplate"),
    "F090": ("miner", "nylon"),
    "F091": ("recline", "trombone"),
    "F092": ("diode", "reunion"),
    "F093": ("fleecy", "squeaky"),
    "F094": ("carver", "portal"),
    "F095": ("huddle", "rubble"),
}


def validate_syllable_item(key, task, item, index):
    require(isinstance(item, dict) and set(item) == {"word", "part", "cue"}, key + " word record")
    word, part = item["word"], item["part"]
    require(isinstance(part, list) and len(part) == 3 and all(isinstance(s, str) for s in part)
            and "".join(part) == word and "{}[{}]{}".format(*part) == SYLLABLE_FRAMES[key].split()[index],
            key + " reviewed spelling and position")
    require(isinstance(item["cue"], str) and word in tokens(item["cue"]), key + " dictation cue")


def validate_syllables(bank, roots, earlier_labels):
    require(isinstance(bank, dict) and set(bank) == {"lessons", "cards", "reports"}, "Syllable bank")
    validate_pair_bank({k: bank[k] for k in ("lessons", "cards")}, roots, earlier_labels,
                       SYLLABLE_GROUPS, validate_syllable_item, set())
    reports = bank["reports"]
    require(set(reports) == set(bank["lessons"]) == set(REPORT_WORDS), "Report inventory")
    targets = {item["word"] for card in bank["cards"].values()
               for pair in card["forms"].values() for item in pair}
    for code, forms in reports.items():
        require(set(forms) == {"A", "B"}, code + " report forms")
        for form, word in zip("AB", REPORT_WORDS[code]):
            report = forms[form]
            require(set(report) == {"word", "line", "question", "key"} and
                    all(isinstance(s, str) and s.strip() for s in report.values())
                    and report["word"] == word and word not in targets | earlier_labels,
                    code + " transfer word")
            require(report["question"].endswith("?") and report["line"].count(".") >= 2
                    and not any(c in report["line"] for c in "[]<>/|*")
                    and word in tokens(report["line"]), code + " plain report")
            targets.add(word)
    # No other prompt, including a report, may give away an answer in this set.
    for code, lesson in bank["lessons"].items():
        require(not tokens(" ".join(lesson.values())) & targets, code + " prompt in instruction")
        for report in reports[code].values():
            material = " ".join(report[k] for k in ("line", "question", "key"))
            require(tokens(material) & targets == {report["word"]} and
                    re.findall("[a-z]+", material.lower()).count(report["word"]) == 1
                    and not any(root in material.lower() for root in roots), code + " report disclosure")
    for key, card in bank["cards"].items():
        for pair in card["forms"].values():
            for item in pair:
                require(tokens(item["cue"]) & targets == {item["word"]}, key + " cue disclosure")
        if card["task"] in ("firstE", "lastE"):
            require(card["fields"]["spell"][0].endswith("and e") and
                    card["fields"]["read"][1].endswith("part"), key + " separate missing part")
        if card["task"] == "double":
            require("Consonant count" in card["fields"]["spell"], key + " doubling")


# Pin the reviewed word order. The two three-way reviews per lesson have
# independent reading and dictation sets. Contractions reuse familiar spellings.
ENDING_CARDS = {
    "F097.nouns": ("pluralS", "pp", "bunks mitts quilts flutes"),
    "F097.verbs": ("verbS", "pp", "trots peeks pokes scoots"),
    "F098.nouns": ("pluralZ", "pp", "webs barns ribs buds"),
    "F098.verbs": ("verbZ", "pp", "gleams swirls heals flings"),
    "F099.nouns": ("pluralES", "pp", "porches finches trenches wrenches"),
    "F099.verbs": ("verbES", "pp", "fetches hisses munches pitches"),
    "F099.finalE": ("finalE", "pp", "cages blazes hinges gazes"),
    "F099.buzz": ("baseZ", "cc", "fizzes dozes whizzes squeezes"),
    "F099.review": ("mixedS", "c-", "stomps reels glances hoses tarts stares"),
    "F099.dictate": ("dictS", "-c", "ladders stashes sifts tilts horns stitches"),
    "F100.stops": ("pastStop", "pp", "pecked winked perked mocked"),
    "F100.hush": ("pastHush", "pp", "sloshed pinched swished hatched"),
    "F101.voice": ("pastVoice", "pp", "banged frowned growled drilled"),
    "F101.vowel": ("pastVowel", "pp", "cooed stewed mooed crowed"),
    "F102.afterT": ("extraT", "pp", "panted hinted granted grunted"),
    "F102.afterD": ("extraD", "pp", "bounded boarded grounded tended"),
    "F102.review": ("mixedEd", "c-", "plucked seeded plowed churned hushed sprinted"),
    "F102.dictate": ("dictEd", "-c", "dented roared whisked squeaked squinted brayed"),
    "F104.double": ("double", "cp", "tagging mopping logging dipping"),
    "F104.keep": ("teamKeep", "cp", "beeping hooting leaping hauling"),
    "F104.group": ("groupKeep", "cp", "handing slumping slanting pounding"),
    "F104.x": ("keepX", "cp", "waxing flexing taxing faxing"),
    "F104.w": ("keepW", "cp", "mowing brewing bowing towing"),
    "F104.y": ("keepY", "cp", "toying spying fraying prying"),
    "F104.past": ("pastChange", "cc", "dabbed clamped drooped swapped"),
    "F108.not": ("negative", "xx", "didn't hasn't isn't hadn't"),
    "F108.future": ("future", "xx", "we'll she'll they'll you'll"),
    "F108.have": ("perfect", "xx", "we've they've you've could've"),
    "F108.meaning": ("meaning", "xx", "he's she's that's who's"),
}
ENDING_EXPANSIONS = {
    "F108.not": ("did not", "has not", "is not", "had not"),
    "F108.future": ("we will", "she will", "they will", "you will"),
    "F108.have": ("we have", "they have", "you have", "could have"),
    "F108.meaning": ("he is", "she has", "that has", "who is"),
}
ENDING_MIXES = {"F099.review": "sziisz", "F099.dictate": "zisszi",
                "F102.review": "teddte", "F102.dictate": "edtted"}
ENDING_SOUNDS = {"s": "/s/", "z": "/z/", "i": "Extra beat with s",
                 "t": "/t/", "d": "/d/", "e": "Extra beat with ed"}


def validate_ending_item(key, task, item, index):
    word = ENDING_CARDS[key][2].split()[index]
    require(isinstance(item, dict) and item.get("word") == word, key + " reviewed ending")
    fields = {"word", "part", "line"}
    code = key[:4]
    if code == "F108":
        full = ENDING_EXPANSIONS[key][index]
        left, right = word.split("'")
        missing = full.replace(" ", "")[len(left):-len(right)]
        require(set(item) == fields | {"full", "omitted"} and item["full"] == full
                and item["omitted"] == missing and left + missing + right == full.replace(" ", "")
                and item["part"] == [left, "'", right], key + " contraction expansion")
    elif code == "F104":
        suffix = "ed" if task == "pastChange" else "ing"
        double = task == "double" or word in {"dabbed", "swapped"}
        stem = word[:-len(suffix) - int(double)]
        require(set(item) == fields | {"stem", "change"} and item["stem"] == stem
                and item["part"] == [stem, stem[-1] if double else "", suffix]
                and item["change"] == ("Double" if double else "Keep"), key + " consonant choice")
    else:
        regular = {"F097": "s", "F098": "z", "F099": "i", "F100": "t", "F101": "d", "F102": "e"}
        sound = ENDING_MIXES[key][index] if key in ENDING_MIXES else regular[code]
        suffix = "ed" if sound in "tde" else "s"
        if task in {"pluralES", "verbES"} or word in {"fizzes", "whizzes", "stashes", "stitches"}:
            suffix = "es"
        stem = word[:-len(suffix)]
        require(set(item) == fields | {"stem", "sound"} and item["stem"] == stem
                and item["part"] == [stem, suffix, ""] and item["sound"] == ENDING_SOUNDS[sound],
                key + " base and ending")
    require("".join(item["part"]) == word, key + " reconstructed word")
    line = item["line"]
    require(isinstance(line, str) and line.endswith((".", "?")) and line[0].isupper()
            and not any(c in line for c in "[]<>/|*") and word in tokens(line), key + " unmarked sentence")


def validate_endings(bank, roots, earlier_labels):
    groups = {(task, directions): key for key, (task, directions, _) in ENDING_CARDS.items()}
    validate_pair_bank(bank, roots, earlier_labels, groups, validate_ending_item, set(), ENDING_MIXES)
    items = [x for card in bank["cards"].values() for form in card["forms"].values() for x in form]
    targets = {x["word"] for x in items}
    stems = {x["stem"] for x in items if "stem" in x}
    require(len(stems) == 108 and not stems & targets, "Separate bases for inflection and transfer")
    protected = stems | targets
    for code, lesson in bank["lessons"].items():
        require(not tokens(" ".join(lesson.values()).replace("’", "'")) & protected,
                code + " ending in instruction")
    for key, card in bank["cards"].items():
        for form in card["forms"].values():
            for item in form:
                text = item["line"].lower().replace("’", "'")
                require(tokens(text) & protected == {item["word"]}
                        and re.findall(r"[a-z]+(?:[-'][a-z]+)*", text).count(item["word"]) == 1,
                        key + " ending disclosed in sentence")


# Brackets mark a spelling to inspect, which need not be a morpheme.
# The independent family key names a related word, or '-' for no useful link.
DERIVATION_CARDS = {
    "F110.re": ("pp", "[re]seal [re]wash [re]send [re]wrap", "seal wash send wrap"),
    "F110.un": ("pp", "[un]clasp [un]bend [un]curl [un]screw", "clasp bend curl screw"),
    "F110.mis": ("pp", "[mis]name [mis]dial [mis]report [mis]route", "name dial report route"),
    "F110.join": ("cc", "[mis]state [mis]spend [mis]speak [mis]shape", "state spend speak shape"),
    "F110.look": ("cc", "[re]type [re]sin [mis]ery [mis]cast", "type - - cast"),
    "F110.apply": ("cc", "[re]scan [un]ripe [mis]align [re]weigh", "scan ripe align weigh"),
    "F112.in": ("pp", "[in]exact [in]edible [in]frequent [in]animate", "exact edible frequent animate"),
    "F112.im": ("pp", "[im]modest [im]plausible [im]material [im]permanent", "modest plausible material permanent"),
    "F112.il": ("pp", "[il]legible [il]liquid [il]legitimate [il]liberal", "legible liquid legitimate liberal"),
    "F112.ir": ("pp", "[ir]reversible [ir]replaceable [ir]reparable [ir]refutable", "reversible replaceable reparable refutable"),
    "F112.look": ("cc", "[in]let [ir]is [im]pulse [in]come", "- - - -"),
    "F112.bridge": ("xx", "[il]legal [ir]regular [il]logical [ir]responsible", "legal regular logical responsible"),
    "F112.apply": ("cc", "[in]elastic [im]perceptible [ir]reducible [in]efficient", "elastic perceptible reducible efficient"),
    "F113.inter": ("pp", "[inter]school [inter]regional [inter]faith [inter]county", "school regional faith county"),
    "F113.over": ("pp", "[over]feed [over]pack [over]water [over]book", "feed pack water book"),
    "F113.under": ("pp", "[under]count [under]charge [under]use [under]spend", "count charge use spend"),
    "F113.super": ("cc", "[super]fast [super]highway [super]strong [super]heavy", "fast highway strong heavy"),
    "F113.apply": ("cc", "[inter]stellar [over]graze [under]powered [super]heated", "stellar graze powered heated"),
    "F115.able": ("pp", "drink[able] fold[able] climb[able] bend[able]", "drink fold climb bend"),
    "F115.ible": ("cw", "digest[ible] combust[ible] express[ible] exhaust[ible]", "digest combust express exhaust"),
    "F115.ous": ("pp", "thunder[ous] venom[ous] riot[ous] odor[ous]", "thunder venom riot odor"),
    "F115.ive": ("cw", "prevent[ive] restrict[ive] connect[ive] instinct[ive]", "prevent restrict connect instinct"),
    "F115.apply": ("cc", "breath[able] reproduc[ible] gase[ous] elect[ive]", "breathe reproduce gas elect"),
    "F116.ion": ("pp", "inject[ion] evict[ion] depict[ion] disrupt[ion]", "inject evict depict disrupt"),
    "F116.ation": ("cc", "vibr[ation] hesit[ation] imit[ation] renov[ation]", "vibrate hesitate imitate renovate"),
    "F116.mix": ("cc", "interrup[tion] seclu[sion] transfu[sion] abstrac[tion]", "interrupt seclude transfuse abstract"),
    "F116.apply": ("cc", "refrac[tion] implo[sion] inci[sion] excav[ation]", "refract implode incise excavate"),
    "F119.plural": ("pp", "lec[ture]s frac[ture]s tex[ture]s punc[ture]s", "lecture fracture texture puncture"),
    "F119.past": ("pp", "cap[ture]d nur[ture]d pic[ture]d rup[ture]d", "capture nurture picture rupture"),
    "F119.rhythm": ("xx", "tempera[ture] furni[ture] litera[ture] minia[ture]", "- furnish literary miniaturize"),
    "F119.family": ("xx", "na[tur]al struc[tur]al cul[tur]al architec[tur]al", "nature structure culture architecture"),
    "F119.apply": ("cc", "portrai[ture] monocul[ture] arma[ture]s sculp[ture]s", "portrait culture armature sculpture"),
}


def validate_derivation_item(key, task, item, index):
    _, frames, links = DERIVATION_CARDS[key]
    require(isinstance(item, dict) and set(item) == {"word", "part", "line", "link", "gloss"},
            key + " word record")
    word, part = item["word"], item["part"]
    require(isinstance(part, list) and len(part) == 3 and all(isinstance(s, str) for s in part)
            and "".join(part) == word and "{}[{}]{}".format(*part) == frames.split()[index],
            key + " reviewed spelling")
    require((item["link"] or "-") == links.split()[index] and isinstance(item["link"], str)
            and item["link"] != "-", key + " family key")
    line, gloss = item["line"], item["gloss"]
    require(isinstance(gloss, str) and gloss.strip() and word not in tokens(gloss),
            key + " meaning key")
    require(isinstance(line, str) and line.endswith((".", "?")) and line[0].isupper()
            and not any(c in line for c in "[]<>/|*")
            and len(re.findall(r"[.?]", line)) == (2 if key.endswith(".apply") else 1)
            and re.findall(r"[a-z]+(?:[-'][a-z]+)*", line.lower()).count(word) == 1,
            key + " plain sentence")


def validate_derivation(bank, roots, earlier_labels):
    groups = {(key, mode): key for key, (mode, _, _) in DERIVATION_CARDS.items()}
    validate_pair_bank(bank, roots, earlier_labels, groups, validate_derivation_item, set())
    items = [item for card in bank["cards"].values() for form in card["forms"].values() for item in form]
    targets = {item["word"] for item in items}
    for code, lesson in bank["lessons"].items():
        require(not tokens(" ".join(lesson.values())) & targets, code + " target in teaching")
    for item in items:
        require(tokens(item["line"]) & targets == {item["word"]} and item["link"] not in targets
                and not tokens(item["gloss"]) & targets, item["word"] + " disclosed another target")


def validate_pair_bank(bank, roots, earlier_labels, groups, validate_item, repeats, triples=()):
    require(isinstance(bank, dict) and set(bank) == {"lessons", "cards"}, "Vowel bank")
    expected = {key: spec for spec, group in groups.items() for key in group.split()}
    lessons, cards = bank["lessons"], bank["cards"]
    require(set(lessons) == {k[:4] for k in expected} and set(cards) == set(expected), "Vowel inventory")
    material = json.dumps(bank, ensure_ascii=False).lower()
    require(all(root not in material for root in roots), "Reserved ea family in vowel bank")
    taught = set()
    for code, lesson in lessons.items():
        require(set(lesson) == {"title", "model", "together", "repair", "line", "transfer"}
                and all(isinstance(t, str) and t.strip() for t in lesson.values()), code + " teaching")
        taught.update(tokens(" ".join(lesson.values()).replace("’", "'")))
    used = set()
    for key, card in cards.items():
        task, policy = expected[key]
        modes = {d: VOWEL_MODES[m] for d, m in zip(("read", "spell"), policy) if m != "-"}
        require(card.get("task") == task and card.get("modes") == modes and set(card["forms"]) == {"A", "B"}
                and all(isinstance(card.get(k), str) and card[k].strip() for k in ("title", "watch")),
                key + " directions")
        require(set(card["fields"]) == set(modes) and all(isinstance(names, list) and 2 <= len(names) <= 3
                and len(names) == len(set(names)) and all(isinstance(n, str) and n for n in names)
                for names in card["fields"].values()), key + " observations")
        require(card.get("after") == VOWEL_AFTER.get(key), key + " reading link")
        for form in "AB":
            pair = card["forms"][form]
            size = 3 if key in triples else 2
            require(isinstance(pair, list) and len(pair) == size, key + " form")
            for i, item in enumerate(pair):
                validate_item(key, task, item, i + (size if form == "B" else 0))
                word = item["word"]
                require(word not in earlier_labels, key + " repeated earlier invented label")
                require(word not in used or (key, word) in repeats,
                        key + " repeated prompt")
                used.add(word)
                require(form != "B" or word not in taught, key + " later word in teaching")
                if "related" in item:
                    require(item["related"]["word"] not in taught, key + " relative in teaching")
            if task == "reason" and key.endswith(".switch"):
                short, long = sorted(x["word"] for x in pair)
                vowel = {"F043": "a", "F044": "i", "F045": "o"}[key[:4]]
                require(len(short) == 3 and short[1] == vowel and long == short + "e", key + " minimal pair")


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
    validate_play(focus)
    validate_first_steps(focus.get("first_steps"))
    validate_consonants(focus.get("consonants"))
    validate_vowels(focus.get("vowels"), MIXED_GROUPS["F077.families"].split(), novel)
    validate_alternatives(focus.get("alternatives"), MIXED_GROUPS["F077.families"].split(), novel)
    validate_syllables(focus.get("syllables"), MIXED_GROUPS["F077.families"].split(), novel)
    validate_endings(focus.get("endings"), MIXED_GROUPS["F077.families"].split(), novel)
    validate_derivation(focus.get("derivation"), MIXED_GROUPS["F077.families"].split(), novel)
    return (f"{len(groups)} groups, {len(known)} teaching targets, {len(targets)} core words, "
            f"{len(novel)} invented words, 55 contrasts, {len(focus['routes'])} focused checks, "
            f"{len(focus['review_cards'])} observation cards, {len(focus['mixed'])} mixed visits, "
            f"{len(focus['secondary'])} secondary pilot cards, {len(focus['play_cards'])} play cards, "
            f"{len(focus['first_steps']['letters'])} letter cards, "
            f"{len(focus['first_steps']['words'])} first word cards, "
            f"{len(focus['consonants']['cards'])} consonant and vowel-context cards, "
            f"{len(focus['vowels']['cards'])} vowel cards, "
            f"{len(focus['alternatives']['cards'])} alternating vowel and r cards, "
            f"{len(focus['syllables']['cards'])} longer-word cards, "
            f"{len(focus['endings']['cards'])} ending cards, "
            f"{len(focus['derivation']['cards'])} derivation cards")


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
