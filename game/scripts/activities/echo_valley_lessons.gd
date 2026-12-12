extends RefCounted
## Exercises share this data and answer checking across the outpost's stations.

const LESSON_PATH := "res://data/echo_valley_lessons.json"
const IPA_PATH := "res://data/echo_valley_ipa.json"
const AUDIO_DIR := "res://assets/audio/echo_valley"

var lessons: Array = []
var pronunciations: Dictionary = {}

func _init() -> void:
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LESSON_PATH))
 if data is Dictionary and data.get("lessons") is Array:
  lessons = data.lessons
 var ipa: Variant = JSON.parse_string(FileAccess.get_file_as_string(IPA_PATH))
 if ipa is Dictionary:
  pronunciations = ipa

func listen_question(pair: Array, lesson_index: int) -> Dictionary:
 var choices: Array = [pair[0], pair[1]]
 choices.shuffle()
 return {"kind":"listen", "word":pair[0], "choices":choices, "lesson":lesson_index}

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

func sound_question(row: Array, lesson_index: int, kind := "segment") -> Dictionary:
 var word: String = row[0]
 var phones := sounds(word)
 var spelling: Array = row[2].duplicate()
 var silent: String = lessons[lesson_index].get("silent_final", "")
 if not silent.is_empty() and spelling.back() == silent:
  spelling.pop_back()
 else:
  silent = ""
 if phones.is_empty() or spelling.size() != phones.size():
  return {}
 var hint := "Say the word slowly and listen for each sound in order."
 if not silent.is_empty():
  hint += " Count only sounds you can hear."
 elif lessons[lesson_index].unit == "Digraphs":
  hint += " Listen closely to how the word begins."
 elif lessons[lesson_index].id == "initial-blends":
  hint += " Listen for each consonant before the vowel."
 if kind == "dictation":
  hint = "Say the word slowly and write a letter for each sound."
  if not silent.is_empty():
   hint = "Listen for a long vowel. A silent letter at the end helps mark it."
  elif lessons[lesson_index].unit == "Digraphs":
   hint = "The first sound needs two letters. Say it once before you write it."
  elif lessons[lesson_index].id == "initial-blends":
   hint = "Listen for both consonants before the vowel. Each sound needs its own letter."
  else:
   hint = "Say the word slowly. Listen for the middle vowel, like the one in %s." % lessons[lesson_index].example
 return {"kind":kind, "word":word, "phones":phones, "spelling":spelling,
  "silent":silent, "hint":hint, "lesson":lesson_index}

func questions(mode: String, index: int) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 if mode == "placement":
  for lesson_index in lessons.size():
   result.append(listen_question(lessons[lesson_index].probe, lesson_index))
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
   "segment", "dictation":
    var task := sound_question(row, index, mode)
    if not task.is_empty():
     result.append(task)
 return result

func speech_words(index: int) -> Array[String]:
 var lesson: Dictionary = lessons[index]
 var words: Array[String] = [lesson.example]
 for row: Array in lesson.practice:
  if row[0] not in words:
   words.append(row[0])
 return words

static func audio_path(word: String) -> String:
 return AUDIO_DIR.path_join(word + ".wav")
