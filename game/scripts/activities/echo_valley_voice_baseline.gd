extends RefCounted
## Keeps a voice-sample visit separate from scored practice.

const SETS := {
 "a":["cat", "bit", "bed", "cup", "hop", "ship", "chip", "thin", "train", "seed", "sunset", "catfish"],
 "b":["cap", "pin", "pen", "mud", "log", "shop", "chop", "thick", "drain", "deep", "backpack", "pigpen"],
}
const VERSION := 1
const SENTENCES := "res://data/echo_valley_voice_sentences.json"

var set_id := ""
var visit_id := ""
var prompts: Array[Dictionary] = []
var turn := 0
var saved_prompts := 0
var saved_current := false
var heard_example := false

static func sentence_sets() -> Dictionary:
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SENTENCES))
 return data if data is Dictionary else {}

static func set_title(id: String) -> String:
 return {"sentence-enrollment":"Sentence enrollment", "sentence-check":"Sentence check"}.get(id, "Set " + id.to_upper())

func begin(id: String, curriculum: RefCounted) -> bool:
 var entries: Array[Dictionary] = []
 if SETS.has(id):
  entries = _word_prompts(id, curriculum)
 else:
  for row: Dictionary in sentence_sets().get(id, []):
   var phones := str(row.expected_ipa).split(" ", false)
   if phones.is_empty():
    return false
   entries.append({"word":row.text, "phones":phones, "voice_key":row.voice_key})
 if entries.is_empty():
  return false
 set_id = id
 visit_id = "%sZ-%d-%d" % [Time.get_datetime_string_from_system(true).replace(":", ""),
  OS.get_process_id(), Time.get_ticks_usec()]
 prompts = entries
 turn = 0
 saved_prompts = 0
 saved_current = false
 heard_example = false
 return true

func _word_prompts(id: String, curriculum: RefCounted) -> Array[Dictionary]:
 var compounds := {}
 var closed_index: int = curriculum.syllable_sets.find_custom(func(lesson: Dictionary) -> bool: return lesson.id == "decode-closed")
 if closed_index >= 0:
  for task: Dictionary in curriculum.questions("syllables", closed_index):
   var phones := PackedStringArray()
   for part: Dictionary in task.syllables:
    phones.append_array(part.phones)
   compounds[task.word] = phones
 var entries: Array[Dictionary] = []
 for word: String in SETS.get(id, []):
  var phones: PackedStringArray = compounds.get(word, curriculum.sounds(word))
  if phones.is_empty():
   return []
  entries.append({"word":word, "phones":phones})
 return entries

func is_sentence() -> bool:
 return active() and current().has("voice_key")

func active() -> bool:
 return turn < prompts.size()

func current() -> Dictionary:
 return prompts[turn]

func advance() -> void:
 if saved_current:
  saved_prompts += 1
 turn += 1
 saved_current = false
 heard_example = false

func context() -> Dictionary:
 return {
  "version":VERSION, "set":set_id, "visit_id":visit_id,
  "prompt_number":turn + 1, "prompt_count":prompts.size(), "heard_example":heard_example,
 }
