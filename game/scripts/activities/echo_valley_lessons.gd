extends RefCounted
## Exercises share this data and answer checking across the outpost's stations.

const LESSON_PATH := "res://data/echo_valley_lessons.json"
const AUDIO_DIR := "res://assets/audio/echo_valley"

var lessons: Array = []

func _init() -> void:
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LESSON_PATH))
 if data is Dictionary and data.get("lessons") is Array:
  lessons = data.lessons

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
