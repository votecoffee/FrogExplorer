extends RefCounted

const Play = preload("res://scripts/activities/echo_valley_play.gd")
const FirstSteps = preload("res://scripts/activities/echo_valley_first_steps.gd")
const Endings = preload("res://scripts/activities/echo_valley_endings.gd")
const Derivation = preload("res://scripts/activities/echo_valley_derivation.gd")
const Syllables = preload("res://scripts/activities/echo_valley_syllables.gd")
const Alternatives = preload("res://scripts/activities/echo_valley_alternatives.gd")
const Vowels = preload("res://scripts/activities/echo_valley_vowels.gd")
const Consonants = preload("res://scripts/activities/echo_valley_consonants.gd")
const ROOT := "res://data/echo_course/"
const PILOT_LESSONS := ["F050", "F089"]
const FORMS := ["A", "B"]
const DIRECTIONS := ["spell", "read"]
const OWNERSHIP_DIRECTIONS := ["spell", "meaning"]
const CHECK_DIRECTIONS := ["spell", "read", "meaning"]
const EA_FAMILY_ROOTS := ["break", "great", "steak"]
# A beat is meaningful only for its word. Guard against a swapped or stale
# helper key even when both numbers look plausible (including reversed B pairs).
const SECONDARY_BEATS := {
 "F122.ity":[["active activity", 1, 2], ["stable stability", 1, 2]],
 "F122.fieldShift":[["neutral neutrality", 1, 2], ["practicality practical", 3, 1]],
 "F122.fieldSteady":[["impure impurity", 2, 2], ["serenity serene", 2, 2]],
 "F123.family":[["economy economic", 2, 3], ["academy academic", 2, 3]],
 "F123.fieldShift":[["symbol symbolic", 1, 2], ["ironic irony", 2, 1]],
 "F123.fieldSteady":[["orbit orbital", 1, 1], ["logical logic", 1, 1]],
}

var chapters: Array[Dictionary] = []
var group_names: Dictionary = {}
var lessons: Dictionary = {}
var checks: Dictionary = {}
var focused_checks: Dictionary = {}
var mixed_visits: Dictionary = {}
var secondary_cards: Dictionary = {}
var play_cards: Dictionary = {}
var play_titles: Dictionary = {}
var first_letters: Dictionary = {}
var first_words: Dictionary = {}
var syllable_lessons: Dictionary = {}
var syllable_cards: Dictionary = {}
var syllable_reports: Dictionary = {}
var ending_lessons: Dictionary = {}
var derivation_lessons: Dictionary = {}
var ending_cards: Dictionary = {}
var derivation_cards: Dictionary = {}
var alternative_lessons: Dictionary = {}
var alternative_cards: Dictionary = {}
var oi_labels: Dictionary = {}
var vowel_lessons: Dictionary = {}
var vowel_cards: Dictionary = {}
var consonant_lessons: Dictionary = {}
var consonant_cards: Dictionary = {}
var review_cards: Dictionary = {}
var observation_lessons: Dictionary = {}
var ea_families: Dictionary = {}
var probe_words: Dictionary = {}
var recall_words: Dictionary = {}
var comparison_families: Dictionary = {}
var error := ""
static var _words := RegEx.create_from_string("[a-z]+(?:[-'][a-z]+)*'?")

func _init() -> void:
 load_pair(_read_json(ROOT + "course.json"), _read_json(ROOT + "checks.json"))

func _read_json(path: String) -> Variant:
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null:
  return null
 var json := JSON.new()
 return json.data if json.parse(file.get_as_text()) == OK else null

func load_pair(course: Variant, bank: Variant) -> bool:
 chapters.clear()
 group_names.clear()
 lessons.clear()
 checks.clear()
 focused_checks.clear()
 mixed_visits.clear()
 secondary_cards.clear()
 play_cards.clear()
 play_titles.clear()
 first_letters.clear()
 first_words.clear()
 syllable_lessons.clear()
 syllable_cards.clear()
 syllable_reports.clear()
 ending_lessons.clear()
 derivation_lessons.clear()
 ending_cards.clear()
 derivation_cards.clear()
 alternative_lessons.clear()
 alternative_cards.clear()
 oi_labels.clear()
 vowel_lessons.clear()
 vowel_cards.clear()
 consonant_lessons.clear()
 consonant_cards.clear()
 review_cards.clear()
 observation_lessons.clear()
 ea_families.clear()
 probe_words.clear()
 recall_words.clear()
 comparison_families.clear()
 error = "The Word Study Course data could not be opened."
 if not course is Dictionary or not bank is Dictionary or course.get("version") != 1 or bank.get("version") != 1:
  return false
 if not course.get("chapters") is Array or not course.get("lessons") is Array or not bank.get("words") is Dictionary:
  return false
 if course.get("groups") is Dictionary:
  for id: Variant in course.groups:
   var group: Variant = course.groups[id]
   if id is String and group is Dictionary and _has_text(group, ["name"]):
    group_names[id] = group.name
 var chapter_ids := {}
 for chapter in course.chapters:
  if not chapter is Dictionary or not _has_text(chapter, ["id", "name"]) or chapter_ids.has(chapter.id):
   return false
  chapter_ids[chapter.id] = true
  chapters.append(chapter)
 for lesson in course.lessons:
  if not lesson is Dictionary or not _has_text(lesson, ["id", "chapter", "title", "model", "read", "spell", "sentence"]):
   return false
  if lessons.has(lesson.id) or not chapter_ids.has(lesson.chapter) or not lesson.get("guide") is Array or lesson.guide.size() != 2:
   return false
  if not _words_pair(lesson.guide):
   return false
  lessons[lesson.id] = lesson
 for id: String in lessons:
  if not _index_forms(id, bank.words.get(id)):
   error = "The course prompts for %s could not be opened." % id
   return false
 if chapters.is_empty() or not PILOT_LESSONS.all(func(id: String) -> bool: return checks.has(id)):
  return false
 _index_focused_checks(bank.get("focus"))
 _index_oi_labels(bank.get("novel"))
 _index_play(course.get("oral"), bank.get("focus"))
 _index_first_steps(course.get("letters"), bank.get("focus"))
 Consonants.index_bank(self,bank.get("focus"))
 error = ""
 return true

func _index_first_steps(alphabet: Variant, focus: Variant) -> void:
 if not focus is Dictionary or focus.get("version") != 1 or not focus.get("first_steps") is Dictionary:
  return
 var steps: Dictionary = focus.first_steps
 if alphabet is Array and steps.get("letters") is Dictionary:
  for i in alphabet.size():
   var entry: Variant = alphabet[i]
   if not entry is Dictionary or not entry.get("id") is String:
    continue
   var key: String = entry.id
   var card: Variant = steps.letters.get(key)
   if FirstSteps.valid_letter(key,card) and entry.get("print") == FirstSteps.mapping(key):
    first_letters[key] = card.duplicate()
    first_letters[key].order = i
 if not steps.get("words") is Dictionary:
  return
 var reserved := {}
 for key: Variant in steps.words:
  if not key is String or not lessons.has(key):
   continue
  var card: Variant = steps.words[key]
  var items := _first_targets(key,card)
  if items.size() == 8 and not items.any(func(word: String) -> bool: return reserved.has(word)):
   first_words[key] = card
   for word: String in items:
    reserved[word] = true
    probe_words[word] = true

func _first_targets(key: String, card: Variant) -> Array:
 if not card is Dictionary or not _has_text(card, ["title","watch","model","together","repair","line","transfer"]) or not card.get("forms") is Dictionary:
  return []
 var items := []
 for form: String in FORMS:
  var prompts: Variant = card.forms.get(form)
  if not prompts is Dictionary:
   return []
  for direction: String in DIRECTIONS:
   var pair: Variant = prompts.get(direction)
   if not pair is Array or pair.size() != 2:
    return []
   for item: Variant in pair:
    var word: Variant = item
    if direction == "spell":
     if not item is Dictionary or not _has_text(item,["word","cue"]) or item.word not in tokens(item.cue):
      return []
     word = item.word
    if not word is String or not FirstSteps.valid_word(key,word,direction) or word in items:
     return []
    items.append(word)
   var a: String = items[-2]
   var b: String = items[-1]
   if (key == "F001" and a[1] == b[1]) or (key in FirstSteps.VOWELS and a.erase(1,1) == b.erase(1,1)):
    return []
 return items

func _index_play(oral: Variant, focus: Variant) -> void:
 if not oral is Array or not focus is Dictionary or focus.get("version") != 1 or not focus.get("play_cards") is Dictionary:
  return
 for lesson: Variant in oral:
  if lesson is Dictionary and _has_text(lesson, ["id","name"]) and Play.TASKS.has(lesson.id):
   play_titles[lesson.id] = lesson.name
 for key: Variant in focus.play_cards:
  if not key is String or not play_titles.has(key.get_slice(".", 0)):
   continue
  var card: Variant = focus.play_cards[key]
  if not Play.valid_card(key, card):
   continue
  play_cards[key] = card
  for form: String in FORMS:
   for item: Dictionary in card.forms[form]:
    if Play.board_for(key) == "page":
     for word: String in tokens(" ".join(item.lines)):
      probe_words[word] = true
    if Play.has_letters(key):
     probe_words["".join(item.tiles)] = true
     if key.get_slice(".", 0) in ["O11","O12"]:
      probe_words[item.start] = true

func has_check(id: String) -> bool:
 return checks.has(id) or focused_checks.has(id)

func is_join(id: String) -> bool:
 return focused_checks.get(id, {}).get("kind") == "join"

func is_ownership(id: String) -> bool:
 return focused_checks.get(id, {}).get("kind") == "ownership"

func is_application(id: String) -> bool:
 return focused_checks.get(id, {}).get("kind") == "application"

func is_recall(id: String) -> bool:
 return focused_checks.get(id, {}).get("kind") == "recall"

func prompt_count(id: String) -> int:
 return 1 if is_application(id) or is_recall(id) else 2

func title(id: String) -> String:
 var entry: Dictionary = focused_checks[id] if focused_checks.has(id) else lessons[id]
 return entry.title

func prompt(lesson: String, form: String, direction: String, index: int) -> Dictionary:
 if focused_checks.has(lesson):
  var focus: Dictionary = focused_checks[lesson].forms[form][direction][index]
  var key := "focus.1.%s.%s.%s.%d" % [lesson, form, direction, index]
  var prompt_data := {"id":key,"lesson":lesson,"direction":direction,"index":index,"word":focus.word,
   "context":focus.cue,"parts":focus.get("parts", []),"options":focus.get("options", []),
   "answer":focus.get("answer", ""),"lines":focus.get("lines", [])}
  prompt_data.merge(review_details(focus))
  return prompt_data
 var item: Variant = checks[lesson][form][direction][index]
 var id := "course.1.%s.%s.%s.%d" % [lesson, form, direction, index]
 if direction == "spell":
  return {"id":id,"lesson":lesson,"direction":direction,"index":index,"word":item.word,"context":item.context}
 return {"id":id,"lesson":lesson,"direction":direction,"index":index,"word":item,"context":""}

static func review_details(item: Dictionary) -> Dictionary:
 var parts: Variant = item.get("focus_part")
 var word: Variant = item.get("word")
 if not word is String or not parts is Array or parts.size() != 3 or not parts.all(func(part: Variant) -> bool:
  return part is String):
  return {}
 if parts[1].strip_edges().is_empty() or "".join(parts) != word:
  return {}
 var review := {"focus_part":parts.duplicate()}
 var after: Variant = item.get("after")
 if after is String and not after.strip_edges().is_empty():
  review.after = after
  var source: Variant = item.get("source_word")
  if source is String and source != normalize_word(word) and _words.search_all(normalize_word(after)).any(
   func(match_word: RegExMatch) -> bool: return match_word.get_string() == source):
   review.source_word = source
 return review

static func normalize_word(value: String) -> String:
 return value.to_lower().replace("’", "'").replace("‘", "'")

func tokens(value: String) -> Array:
 var text := normalize_word(value)
 var words: Array[String] = []
 for match_word in _words.search_all(text):
  var word := match_word.get_string()
  if word.ends_with("'") and (not word.ends_with("s'") or (match_word.get_start() > 0 and text[match_word.get_start() - 1] == "'")):
   word = word.trim_suffix("'")
  words.append(word)
 return words

func directions_for(lesson: String) -> Array:
 if is_ownership(lesson):
  return OWNERSHIP_DIRECTIONS
 if lesson == "F109":
  return ["spell"]
 return DIRECTIONS

func _index_forms(id: String, data: Variant) -> bool:
 if not data is Dictionary:
  return false
 for form: String in FORMS:
  var items: Variant = data.get(form)
  if not items is Dictionary or not _words_pair(items.get("read")):
   return false
  if not items.get("spell") is Array or items.spell.size() != 2:
   return false
  for reading: String in items.read:
   probe_words[reading.to_lower()] = true
  for spelling in items.spell:
   if not spelling is Dictionary or not _has_text(spelling, ["word", "context"]):
    return false
   probe_words[spelling.word.to_lower()] = true
 checks[id] = data
 return true

func _index_focused_checks(section: Variant) -> void:
 if not section is Dictionary or section.get("version") != 1:
  return
 _index_review_cards(section.get("review_cards"), section.get("review_only"))
 _index_vowel_practice(section.get("vowels"),"vowels")
 _index_vowel_practice(section.get("alternatives"),"alternatives")
 Syllables.index_bank(self,section.get("syllables"))
 Endings.index_bank(self,section.get("endings"))
 Derivation.index_bank(self,section.get("derivation"))
 Alternatives.index_bank(self,section.get("alternatives"))
 Vowels.index_bank(self,section.get("vowels"))
 if not section.get("routes") is Dictionary:
  return
 for key: Variant in section.routes:
  var entry: Variant = section.routes[key]
  if not key is String or key.count(".") != 1 or not lessons.has(key.get_slice(".", 0)) or key.ends_with("."):
   continue
  if not entry is Dictionary or entry.get("kind") not in ["pattern", "join", "ownership", "application", "recall"]:
   continue
  if not _has_text(entry, ["title","teach","transfer","criterion"]) or not entry.get("forms") is Dictionary:
   continue
  var bank := _focused_words(entry.forms, entry.kind)
  if not bank.is_empty():
   focused_checks[key] = entry
   probe_words.merge(bank)
   if entry.kind == "recall":
    recall_words.merge(bank)
   elif entry.kind in ["pattern", "application"]:
    _index_comparisons(entry.forms)
 _index_mixed_visits(section.get("mixed"))
 _index_secondary_cards(section.get("secondary"))
 _index_ea_families()

func _index_comparisons(forms: Dictionary) -> void:
 for form: String in FORMS:
  for direction: String in DIRECTIONS:
   for item: Dictionary in forms[form][direction]:
    var detail := review_details(item)
    if not detail.has("source_word"):
     continue
    var source: String = detail.source_word
    if not comparison_families.has(source):
     comparison_families[source] = {}
     comparison_families[source][source] = true
    comparison_families[source][normalize_word(item.word)] = true
    probe_words[source] = true

func _index_ea_families() -> void:
 var families := {}
 for root: String in EA_FAMILY_ROOTS:
  var entry: Dictionary = focused_checks.get("F077." + root, {})
  if entry.get("kind") != "application":
   return
  var item: Dictionary = entry.forms.A.spell[0]
  if item.word != root:
   return
  var examples := tokens(entry.teach + " " + entry.transfer)
  for sibling: String in EA_FAMILY_ROOTS:
   if sibling != root and examples.any(func(word: String) -> bool: return sibling in word):
    return
  families[root] = {"word":root,"cue":item.cue,"teach":entry.teach,"transfer":entry.transfer}
 ea_families = families

func _index_review_cards(entries: Variant, review_only: Variant) -> void:
 if review_only is Array:
  for id: Variant in review_only:
   if id is String and lessons.has(id):
    observation_lessons[id] = true
 if not entries is Dictionary:
  return
 for id: Variant in entries:
  if not id is String or not lessons.has(id):
   continue
  observation_lessons[id] = true
  var card: Variant = entries[id]
  if card is Dictionary and _has_text(card, ["look", "teach", "apply"]):
   review_cards[id] = card

func _index_oi_labels(novel: Variant) -> void:
 if not novel is Dictionary or not novel.get("F069") is Dictionary:
  return
 # Only the reviewed labels are eligible. The old B list includes a real word.
 var allowed := {"A":{"foin":"coin","zoil":"oil"},"B":{"loint":"point"}}
 for form: String in FORMS:
  var entries: Variant = novel.F069.get(form)
  if not entries is Array:
   continue
  var accepted := []
  for item: Variant in entries:
   if item is Dictionary and _has_text(item,["word","anchor"]) and allowed[form].get(item.word) == item.anchor:
    var label := {"word":item.word,"anchor":item.anchor}
    if label not in accepted:
     accepted.append(label)
     probe_words[item.word] = true
  if not accepted.is_empty():
   oi_labels[form] = accepted

func _index_vowel_practice(section: Variant, source: String) -> void:
 if not section is Dictionary or not section.get("lessons") is Dictionary:
  return
 for id: Variant in section.lessons:
  var entry: Variant = section.lessons[id]
  if not id is String or not lessons.has(id) or review_cards.has(id) or not entry is Dictionary:
   continue
  if _has_text(entry, ["title","model","together","repair","line","transfer"]) and Vowels.protects_families(self,entry):
   review_cards[id] = {"source":source,"title":entry.title,"line":entry.line,"look":entry.model,
    "teach":entry.together,"repair":entry.repair,"apply":entry.transfer}
 # Retain earlier exposure history even if an optional check is unavailable.
 if not section.get("cards") is Dictionary:
  return
 for entry: Variant in section.cards.values():
  if not entry is Dictionary or not entry.get("forms") is Dictionary:
   continue
  for form: String in FORMS:
   var items: Variant = entry.forms.get(form)
   if items is Array:
    for item: Variant in items:
     if item is Dictionary and _has_text(item, ["word"]):
      probe_words[normalize_word(item.word)] = true

func _index_secondary_cards(entries: Variant) -> void:
 if not entries is Dictionary:
  return
 for id: Variant in entries:
  if not id is String or id.count(".") != 1 or id.ends_with(".") or not lessons.has(id.get_slice(".", 0)):
   continue
  var card: Variant = entries[id]
  if not card is Dictionary or not _has_text(card, ["title", "teach", "transfer"]) or not card.get("forms") is Dictionary:
   continue
  if not FORMS.all(func(form: String) -> bool: return _valid_secondary_form(card.forms.get(form))):
   continue
  secondary_cards[id] = card
  for form: String in FORMS:
   var item: Dictionary = card.forms[form]
   for word: String in [item.word, item.term] + item.read:
    probe_words[word] = true

func _valid_secondary_form(item: Variant) -> bool:
 if not item is Dictionary or not _has_text(item, ["word", "cue", "note", "term", "passage", "question", "answer"]):
  return false
 if not item.get("read") is Array or item.read.is_empty() or item.read.size() > 2:
  return false
 return item.word in tokens(item.cue) and item.term in tokens(item.passage) and (
  ([item.word, item.term] + item.read).all(func(word: Variant) -> bool:
   return word is String and tokens(word) == [word]))

func transfer_card(id: String, form: String) -> String:
 var entry: Dictionary = focused_checks.get(id, {})
 var link: Variant = entry.get("transfer_card")
 if form not in FORMS or not link is String or not secondary_cards.has(link):
  return ""
 # Use only an explicit link. Reject a pilot card or a sibling family even
 # when the destination exists and shares the same parent lesson.
 var parent := id.get_slice(".", 0)
 var family := ""
 if parent in ["F120", "F121"]:
  var detail := review_details(entry.forms[form].read[0])
  if detail.is_empty():
   return ""
  family = detail.focus_part[1]
 elif parent in ["F122", "F123"]:
  family = id.get_slice(".", 1)
 if family.is_empty() or link != parent + ".field" + family.capitalize():
  return ""
 return link

func focused_pair(id: String, form: String, turn: Dictionary) -> Array:
 if id.get_slice(".", 0) not in ["F122", "F123"] or form not in FORMS or not is_application(id):
  return []
 var item: Dictionary = focused_checks[id].forms[form].read[0]
 var source: Variant = item.get("source_word")
 var beats: Variant = item.get("stress")
 if not source is String or source != turn.get("source_word") or item.word != turn.get("word") or (
  item.get("after") != turn.get("after") or turn.get("id") != prompt(id, form, "read", 0).id):
  return []
 if not beats is Array or beats.size() != 2 or not beats.all(func(beat: Variant) -> bool:
  return (beat is int or beat is float) and beat >= 1 and beat == floor(beat)):
  return []
 if beats[0] > source.length() or beats[1] > item.word.length() or (beats[0] != beats[1]) != id.ends_with(".shift"):
  return []
 # Focused checks store base first. Subject cards already store display order.
 var words := [source, item.word] if form == "A" else [item.word, source]
 if item.get("lines") != [" · ".join(words)] or turn.get("lines") != item.lines:
  return []
 var first := 0 if form == "A" else 1
 return [{"word":words[0],"beat":beats[first]}, {"word":words[1],"beat":beats[1 - first]}]

func secondary_reference(id: String, form: String) -> Dictionary:
 if not secondary_cards.has(id) or form not in FORMS:
  return {}
 var item: Dictionary = secondary_cards[id].forms[form]
 var reference := {}
 var family := id.get_slice(".", 1)
 if family.begins_with("field") and _has_text(item, ["build", "example"]):
  reference.build = item.build
  reference.example = item.example
 var parts: Variant = item.get("reading_parts")
 var beats: Variant = item.get("reading_beats")
 if id.get_slice(".", 0) in ["F120", "F121"] and item.read.size() == 1 and parts is Array and parts.size() == 3:
  var target := family.trim_prefix("field").to_lower()
  if parts.all(func(part: Variant) -> bool: return part is String) and parts[1] == target and not target.is_empty() and (
   item.read[0] != target and "".join(parts) == item.read[0]):
   reference.reading_parts = parts
 elif SECONDARY_BEATS.has(id) and item.read.size() == 2 and beats is Array and beats.size() == 2:
  var expected: Array = SECONDARY_BEATS[id][FORMS.find(form)]
  if beats.all(func(beat: Variant) -> bool: return beat is int or beat is float) and (
   " ".join(item.read) == expected[0] and beats[0] == expected[1] and beats[1] == expected[2]):
   reference.reading_beats = beats
 return reference

func _index_mixed_visits(entries: Variant) -> void:
 if not entries is Dictionary:
  return
 for key: Variant in entries:
  var entry: Variant = entries[key]
  if key is String and not key.is_empty() and entry is Dictionary and _has_text(entry, ["title"]):
   if FORMS.all(func(form: String) -> bool: return valid_mixed_order(entry.get(form))):
    mixed_visits[key] = entry

func valid_mixed_order(order: Variant) -> bool:
 return order is Array and not order.is_empty() and order.all(func(id: Variant) -> bool:
  return id is String and order.count(id) == 1 and focused_checks.get(id, {}).get("kind") in ["pattern", "application"])

func _focused_words(forms: Dictionary, kind: String) -> Dictionary:
 var targets := {}
 var words := {}
 var routes := OWNERSHIP_DIRECTIONS if kind == "ownership" else DIRECTIONS
 var recall := kind == "recall"
 var count := 1 if kind == "application" or recall else 2
 for form: String in FORMS:
  var directions: Variant = forms.get(form)
  if not directions is Dictionary:
   return {}
  for direction: String in routes:
   var prompts: Variant = directions.get(direction)
   if not prompts is Array or prompts.size() != count:
    return {}
   for item: Variant in prompts:
    if not item is Dictionary or not _has_text(item, ["word","cue"]):
     return {}
    if direction == "meaning" and not _valid_written_choice(item):
     return {}
    var word := normalize_word(item.answer if direction == "meaning" else item.word)
    if tokens(word) != [word] or (not targets.is_empty() and targets.has(word) != recall):
     return {}
    if item.has("lines"):
     if kind != "application" or direction != "read" or not _valid_context_lines(item.lines, word):
      return {}
    if kind == "join":
     var parts: Variant = item.get("parts")
     if not _words_pair(parts) or "".join(parts) != item.word:
      return {}
    targets[word] = true
    words[word] = true
    if direction == "meaning":
     for option: String in item.options:
      words[normalize_word(option)] = true
 return words

func _valid_context_lines(lines: Variant, word: String) -> bool:
 return lines is Array and not lines.is_empty() and lines.all(func(line: Variant) -> bool:
  return line is String and not line.strip_edges().is_empty()) and word in tokens(" ".join(lines))

func _valid_written_choice(item: Dictionary) -> bool:
 if item.word.count("___") != 1 or not item.get("answer") is String or not item.get("options") is Array or item.options.size() != 3:
  return false
 var distinct := {}
 for option: Variant in item.options:
  if not option is String:
   return false
  var word := normalize_word(option)
  if tokens(word) != [word] or distinct.has(word):
   return false
  distinct[word] = true
 return distinct.has(normalize_word(item.answer))

func _has_text(row: Dictionary, keys: Array) -> bool:
 return keys.all(func(key: String) -> bool: return row.get(key) is String and not row[key].strip_edges().is_empty())

func _words_pair(value: Variant) -> bool:
 return value is Array and value.size() == 2 and value.all(func(word: Variant) -> bool:
  return word is String and not word.strip_edges().is_empty())
