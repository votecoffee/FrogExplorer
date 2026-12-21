extends RefCounted
## Exercises share this data and answer checking across the outpost's stations.

const LESSON_PATH := "res://data/echo_valley_lessons.json"
const IPA_PATH := "res://data/echo_valley_ipa.json"
const SOUND_CHECK_PATH := "res://data/echo_valley_sound_check.json"
const DECODE_PATH := "res://data/echo_valley_decode.json"
const SYLLABLES_PATH := "res://data/echo_valley_syllables.json"
const SUBJECT_SPELLING_PATH := "res://data/echo_valley_subject_spelling.json"
const STORIES_PATH := "res://data/echo_valley_stories.json"
const WORKSHOP_PATH := "res://data/echo_valley_workshop.json"
const WORD_CHOICES_PATH := "res://data/echo_valley_word_choices.json"
const AUDIO_DIR := "res://assets/audio/echo_valley"
const MIXED_SOUND_PAIRS := -1
const SOUND_PAIR_POSITIONS := ["first", "middle", "last"]
const SOUND_PAIRS := [
 {"spellings":[["th", "i", "n"], ["p", "i", "n"]], "contrast":0, "position":"first"},
 {"spellings":[["b", "a", "t"], ["b", "i", "t"]], "contrast":1, "position":"middle"},
 {"spellings":[["c", "a", "t"], ["c", "a", "p"]], "contrast":2, "position":"last"},
 {"spellings":[["n", "e", "t"], ["p", "e", "t"]], "contrast":0, "position":"first"},
 {"spellings":[["ch", "i", "p"], ["ch", "o", "p"]], "contrast":1, "position":"middle"},
 {"spellings":[["t", "ea", "m"], ["t", "ee", "n"]], "contrast":2, "position":"last",
  "note":"The letters ea and ee spell the same middle sound here."},
]

var lessons: Array = []
var starter_lessons: Array = []
var sort_sets: Array = []
var pronunciations: Dictionary = {}
var sound_check_words: Array = []
var decode_words: Dictionary = {}
var syllable_sets: Array = []
var longer_spelling_sets: Array = []
var stories: Array = []
var workshop_sets: Array = []
var word_choice_sets: Array = []

func _init() -> void:
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LESSON_PATH))
 if data is Dictionary and data.get("lessons") is Array:
  lessons = data.lessons
  starter_lessons = lessons.slice(0, int(data.get("starter_count", lessons.size())))
  sort_sets = data.get("sort_sets", [])
 var ipa: Variant = JSON.parse_string(FileAccess.get_file_as_string(IPA_PATH))
 if ipa is Dictionary:
  pronunciations = ipa
 var sound_check: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOUND_CHECK_PATH))
 if sound_check is Array:
  sound_check_words = sound_check
 var decoding: Variant = JSON.parse_string(FileAccess.get_file_as_string(DECODE_PATH))
 if decoding is Dictionary:
  decode_words = decoding
 var syllables: Variant = JSON.parse_string(FileAccess.get_file_as_string(SYLLABLES_PATH))
 if syllables is Array:
  syllable_sets = syllables
  longer_spelling_sets = syllable_sets.duplicate()
 var subject_spelling: Variant = JSON.parse_string(FileAccess.get_file_as_string(SUBJECT_SPELLING_PATH))
 if subject_spelling is Array:
  longer_spelling_sets.append_array(subject_spelling)
 var reading: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORIES_PATH))
 if reading is Array:
  stories = reading
 var workshop: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORKSHOP_PATH))
 if workshop is Array:
  workshop_sets = workshop
 var word_choices: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORD_CHOICES_PATH))
 if word_choices is Array:
  word_choice_sets = word_choices

func listen_question(row: Array, lesson_index: int, choice_count := 2) -> Dictionary:
 var choices := row.slice(0, choice_count)
 choices.shuffle()
 return {"kind":"listen", "word":row[0], "choices":choices, "lesson":lesson_index}

func build_question(row: Array, lesson_index: int) -> Dictionary:
 var tiles: Array = row[2].duplicate()
 # Add a tile from the contrast word so the tile bank alone cannot spell the answer.
 for letter in str(row[1]):
  if letter not in str(row[0]):
   tiles.append(letter)
   break
 if tiles.size() == row[2].size():
  tiles.append("z")
 tiles.shuffle()
 if tiles.slice(0, row[2].size()) == row[2]:
  tiles.reverse()
 return {"kind":"build", "word":row[0], "choices":tiles, "tiles":row[2], "lesson":lesson_index}

func sounds(word: String) -> PackedStringArray:
 return str(pronunciations.get(word, "")).split(" ", false)

func speaking_focus(lesson_index: int, word: String) -> PackedInt32Array:
 var guide: Dictionary = lessons[lesson_index].get("speaking", {})
 var focus_sound: String = guide.get("focus_sound", "")
 if focus_sound.is_empty():
  return PackedInt32Array(guide.get("focus", []))
 var position := sounds(word).find(focus_sound)
 return PackedInt32Array([position]) if position >= 0 else PackedInt32Array()

func listening_contrast(lesson_index: int, word: String) -> PackedStringArray:
 var guide: Dictionary = lessons[lesson_index].get("speaking", {})
 var contrasts: Dictionary = guide.get("contrasts", {})
 var phones := sounds(word)
 for index in speaking_focus(lesson_index, word):
  if index < phones.size() and contrasts.has(phones[index]):
   return PackedStringArray(contrasts[phones[index]])
 return PackedStringArray(contrasts.get("default", []))

func sound_pair(index: int) -> Dictionary:
 if index < 0 or index >= SOUND_PAIRS.size():
  return {}
 var pair: Dictionary = SOUND_PAIRS[index]
 var words: Array[Dictionary] = []
 for spelling: Array in pair.spellings:
  var word := "".join(spelling)
  words.append({"word":word, "spelling":spelling, "phones":sounds(word)})
 return {"pair_words":words, "contrast":pair.contrast, "position":pair.position, "note":pair.get("note", "")}

func sound_pair_indices(position: String) -> Array[int]:
 var indices: Array[int] = []
 for index in SOUND_PAIRS.size():
  if SOUND_PAIRS[index].position == position:
   indices.append(index)
 return indices

func sound_pair_questions(indices: Array[int]) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 for pair_index: int in indices:
  var pair := sound_pair(pair_index)
  if pair.is_empty():
   continue
  var choices: Array[String] = [pair.pair_words[0].word, pair.pair_words[1].word]
  for word: String in choices:
   var task := pair.duplicate()
   task.kind = "pairs"
   task.pair_index = pair_index
   task.word = word
   task.choices = choices.duplicate()
   task.choices.shuffle()
   result.append(task)
 result.shuffle()
 return result

func _sound_groups(letters: Array, phones: PackedStringArray, silent: String) -> Dictionary:
 var spelling := letters.duplicate()
 if not silent.is_empty() and spelling.back() == silent:
  spelling.pop_back()
 else:
  silent = ""
 if phones.is_empty() or spelling.size() != phones.size():
  return {}
 return {"word":"".join(letters), "phones":phones, "spelling":spelling, "silent":silent}

func sound_question(row: Array, lesson_index: int, kind: String) -> Dictionary:
 var task := _sound_groups(row[2], sounds(row[0]), lessons[lesson_index].get("silent_final", ""))
 if task.is_empty():
  return task
 var hint := "Say the word slowly and listen for each sound in order."
 if not task.silent.is_empty():
  hint += " Count only sounds you can hear."
 elif lessons[lesson_index].unit == "Digraphs":
  hint += " Listen closely to how the word begins."
 elif lessons[lesson_index].id == "initial-blends":
  hint += " Listen for each consonant before the vowel."
 if kind == "dictation":
  hint = "Say the word slowly and write a letter for each sound."
  if not task.silent.is_empty():
   hint = "Listen for a long vowel. A silent letter at the end helps mark it."
  elif lessons[lesson_index].unit == "Digraphs":
   hint = "The first sound needs two letters. Say it once before you write it."
  elif lessons[lesson_index].id == "initial-blends":
   hint = "Listen for both consonants before the vowel. Each sound needs its own letter."
  else:
   hint = "Say the word slowly. Listen for the middle vowel, like the one in %s." % lessons[lesson_index].example
  hint = lessons[lesson_index].get("dictation_hint", hint)
 task.hint = hint
 task.kind = kind
 task.lesson = lesson_index
 return task

func _syllable_questions(index: int) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 var course: Dictionary = syllable_sets[index]
 var roles: Array = course.get("part_roles", [])
 for parts: Array in course.words:
  var syllables: Array[Dictionary] = []
  var word := ""
  for part_index in parts.size():
   var part: Dictionary = parts[part_index]
   var group := _sound_groups(part.letters, str(part.sounds).split(" ", false), part.get("silent", ""))
   if group.is_empty():
    break
   if part_index < roles.size():
    group.role = roles[part_index]
   syllables.append(group)
   word += group.word
  if syllables.size() > 1 and syllables.size() == parts.size():
   var task := {"kind":"decode", "word":word, "syllables":syllables}
   if course.has("cue"):
    task.cue = course.cue
   result.append(task)
 return result

func longer_spelling_topics() -> Array[Dictionary]:
 var topics: Array[Dictionary] = []
 for index in longer_spelling_sets.size():
  var course: Dictionary = longer_spelling_sets[index]
  if not course.get("dictation", []).is_empty():
   topics.append({"id":longer_spelling_id(index), "title":course.title, "index":index,
    "unit":course.get("unit", "Longer-word spelling")})
 return topics

func longer_spelling_id(index: int) -> String:
 return "spell-" + str(longer_spelling_sets[index].id).trim_prefix("decode-")

func _longer_dictation_questions(index: int) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 var course: Dictionary = longer_spelling_sets[index]
 for prompt: Dictionary in course.get("dictation", []):
  var word := "".join(prompt.parts)
  var sentence: String = prompt.frame.replace("___", word)
  var parts: Array[Dictionary] = []
  for part: String in prompt.parts:
   parts.append({"word":part})
  result.append({"kind":"dictation", "word":word, "sentence":prompt.frame, "syllables":parts,
   "speech":"%s. %s %s." % [word, sentence, word], "hint":course.spelling_cue,
   "explain":prompt.get("explain", course.spelling_cue), "phones":str(prompt.get("practice_sounds", "")).split(" ", false)})
 return result

func _workshop_questions(index: int) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 var course: Dictionary = workshop_sets[index]
 for item: Dictionary in course.items:
  var prefix: bool = item.change == "prefix"
  var parts := "%s- + %s" % [item.affix, item.base] if prefix else "%s + -%s" % [item.base, item.affix]
  var placement := "beginning" if prefix else "end"
  var speech := "Base word, %s. Add %s at the %s. %s" % [
   item.base, item.affix, placement, item.frame.replace("___", "blank")]
  result.append({"kind":"dictation", "word":item.word, "sentence":item.frame, "part_prompt":parts,
   "audio":"", "speech":speech, "hint":course.hint, "explain":item.explain})
 return result

func _word_choice_questions(index: int) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 for item: Dictionary in word_choice_sets[index].items:
  var choices: Array = item.choices.duplicate()
  choices.shuffle()
  var spoken := "%s Choices: %s." % [item.frame.replace("___", "blank"), ", ".join(choices)]
  result.append({"kind":"word_choices", "word":item.answer, "choices":choices,
   "sentence":item.frame, "speech":spoken, "hint":item.hint, "explain":item.explain})
 return result

static func story_line_label(index: int) -> String:
 return "Line %d" % (index + 1)

static func story_speech(story: Dictionary) -> String:
 if not story.has("meaning_term"):
  return " ".join(story.sentences)
 var lines: PackedStringArray = []
 for index in story.sentences.size():
  lines.append("%s. %s" % [story_line_label(index), story.sentences[index]])
 return " ".join(lines)

func _story_clue_question(clue: Dictionary, evidence: PackedInt32Array) -> Dictionary:
 var choices: Array = []
 for index: float in clue.options:
  choices.append(story_line_label(int(index)))
 choices.shuffle()
 return {"kind":"story", "word":story_line_label(evidence[0]), "choices":choices,
  "prompt":clue.prompt, "hint":clue.hint, "evidence":evidence, "evidence_text":clue.explain, "report_step":"clue"}

func _sort_questions(index: int) -> Array[Dictionary]:
 var course: Dictionary = sort_sets[index]
 if course.has("sentences"):
  return _sentence_sort_questions(course)
 var result: Array[Dictionary] = []
 var choices: Array = course.teams.map(func(team: String) -> String: return team.to_upper())
 for lesson: Dictionary in lessons:
  var pattern: Dictionary = lesson.get("sort", {})
  if pattern.get("set") != course.id:
   continue
  var spellings: Array = [pattern.transfer]
  for row: Array in lesson.practice:
   spellings.append(row[2])
  var team: String = pattern.team
  for spelling: Array in spellings:
   result.append({"kind":"sort", "word":"".join(spelling), "spelling":spelling,
    "team":team, "answer":team.to_upper(), "choices":choices})
 result.shuffle()
 return result

func _sentence_sort_questions(course: Dictionary) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 for entry: Dictionary in course.sentences:
  var team_index: int = course.teams.find_custom(func(value: String) -> bool: return value in entry.spelling)
  if team_index < 0:
   continue
  var word := "".join(entry.spelling)
  var choices: Array = [word, entry.contrast]
  choices.shuffle()
  result.append({"kind":"sort", "word":word, "audio":entry.audio, "spelling":entry.spelling,
   "team":course.teams[team_index], "answer":word, "choices":choices, "sentence":entry.sentence, "hint":entry.hint})
 result.shuffle()
 return result

func questions(mode: String, index: int) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 if mode == "sort":
  return _sort_questions(index)
 if mode == "pairs":
  var indices: Array[int] = [index]
  if index == MIXED_SOUND_PAIRS:
   indices.assign(range(SOUND_PAIRS.size()))
  return sound_pair_questions(indices)
 if mode == "spelling_check":
  for lesson_index in starter_lessons.size():
   for word: String in starter_lessons[lesson_index].get("spelling_check", []):
    result.append({"kind":"dictation", "lesson":lesson_index, "word":word})
  result.shuffle()
  return result
 if mode == "sound_check":
  for entry: Dictionary in sound_check_words:
   var lesson := lessons.find_custom(func(row: Dictionary) -> bool: return row.id == entry.lesson)
   var phones := str(entry.get("sounds", pronunciations.get(entry.word, ""))).split(" ", false)
   if lesson >= 0 and not phones.is_empty():
    result.append({"kind":"segment", "lesson":lesson, "word":entry.word, "phones":phones})
  result.shuffle()
  return result
 if mode == "placement":
  for lesson_index in starter_lessons.size():
   var probes: Array = starter_lessons[lesson_index].probes
   for probe_index in probes.size():
    var task := listen_question(probes[probe_index], lesson_index, 3)
    task.probe_index = probe_index
    result.append(task)
  return result
 if mode == "decode":
  for word: Dictionary in decode_words.get(lessons[index].id, []):
   var task := _sound_groups(word.letters, str(word.sounds).split(" ", false), lessons[index].get("silent_final", ""))
   if not task.is_empty():
    task.kind = mode
    task.lesson = index
    result.append(task)
  return result
 if mode == "syllables":
  return _syllable_questions(index)
 if mode == "longer_dictation":
  return _longer_dictation_questions(index)
 if mode == "word_workshop":
  return _workshop_questions(index)
 if mode == "word_choices":
  return _word_choice_questions(index)
 if mode == "story":
  var story: Dictionary = stories[index]
  for question: Dictionary in story.questions:
   var choices: Array = question.choices.duplicate()
   choices.shuffle()
   var evidence := PackedInt32Array(question.evidence if question.evidence is Array else [question.evidence])
   var excerpts: PackedStringArray = []
   for line in evidence:
    if line >= 0 and line < story.sentences.size():
     excerpts.append("“%s”" % story.sentences[line])
   if excerpts.size() != evidence.size() or excerpts.is_empty():
    continue
   var task := {"kind":"story", "word":question.answer, "choices":choices,
    "prompt":question.prompt, "hint":question.hint, "evidence":evidence, "evidence_text":"  ".join(excerpts)}
   if question.has("clue"):
    task.report_step = "meaning"
   result.append(task)
   if question.has("clue"):
    result.append(_story_clue_question(question.clue, evidence))
  return result
 var rows: Array = lessons[index].practice
 for position in rows.size():
  var row: Array = rows[position]
  match mode:
   "lesson":
    result.append(listen_question(row, index) if position != 1 else build_question(row, index))
   "review":
    result.append(build_question(row, index) if position == 1 else listen_question(row, index))
   "crossing":
    result.append(listen_question(row, index))
   "forge":
    result.append(build_question(row, index))
   "speak":
    var guide: Dictionary = lessons[index].get("speaking", {})
    var task := _sound_groups(row[2], sounds(row[0]), lessons[index].get("silent_final", ""))
    var focus := speaking_focus(index, row[0])
    if not task.is_empty() and not focus.is_empty():
     task.merge({"kind":"speak", "lesson":index, "focus":focus, "cue":guide.cue})
     result.append(task)
   "segment", "dictation":
    var task := sound_question(row, index, mode)
    if not task.is_empty():
     result.append(task)
 return result

func topic_groups() -> Dictionary:
 return {"pattern":lessons, "syllable_set":syllable_sets, "story":stories, "sort":sort_sets,
  "longer_spelling":longer_spelling_topics(), "word_workshop":workshop_sets, "word_choices":word_choice_sets}

func speech_words(index: int) -> Array[String]:
 var lesson: Dictionary = lessons[index]
 var words: Array[String] = [lesson.example]
 for row: Array in lesson.practice:
  if row[0] not in words:
   words.append(row[0])
 return words

static func audio_path(word: String) -> String:
 return AUDIO_DIR.path_join(word + ".wav")
