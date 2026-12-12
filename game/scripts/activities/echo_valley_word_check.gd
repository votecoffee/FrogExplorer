extends RefCounted

const MARKS := {
 "I":"Independent",
 "H":"Target needed help",
 "O":"Different difficulty",
 "S":"Skip",
}
# Dictation comes before reading. Assessment-only words stay out of practice banks.
const ROUTES := {
 "ai-spelling":{"title":"Spelling · AI vowel team", "spell":true, "activity":"dictation", "topic":"long-a-ai",
  "key":"Check whether the word uses ai together for long A. A different mistake with ai intact is a different difficulty."},
 "closed-spelling":{"title":"Spelling · Two closed syllables", "spell":true, "activity":"", "topic":"",
  "key":"Check that both parts stay in order. A spelling slip unrelated to the two parts is a different difficulty."},
 "ai-reading":{"title":"Reading · AI vowel team", "spell":false, "activity":"decode", "topic":"long-a-ai",
  "key":"Listen for long A in the made-up word. Allow a reasonable pronunciation and the reader’s accent."},
 "closed-reading":{"title":"Reading · Two closed syllables", "spell":false, "activity":"syllables", "topic":"decode-closed",
  "key":"Listen for both parts in order and blended as one word."},
}

const FORMS := {
 "A":{
  "ai-spelling":[["trail", "The trail ends at the creek."], ["claim", "Who will claim the lost pack?"]],
  "closed-spelling":[["hilltop", "We took a photo from the hilltop."], ["dustpan", "Tip the sand out of the dustpan."]],
  "ai-reading":[["faip", "Rhymes with tape."], ["naib", "Rhymes with babe."]],
  "closed-reading":[["catnap", ""], ["bathtub", ""]],
 },
 "B":{
  "ai-spelling":[["grain", "A grain of sand got inside the lens."], ["snail", "A snail crossed the wet rock."]],
  "closed-spelling":[["sandpit", "The prints led to the sandpit."], ["bedrock", "There is solid bedrock under the soil."]],
  "ai-reading":[["zaim", "Rhymes with game."], ["laip", "Rhymes with tape."]],
  "closed-reading":[["gumdrop", ""], ["nutshell", ""]],
 },
}

var used_forms: Array[String] = []
var draft: Dictionary = {}
var observations: Dictionary = {}

func start(form: String) -> bool:
 if not FORMS.has(form) or not draft.is_empty():
  return false
 draft = {"form":form, "rehearsal":form in used_forms, "marks":{}}
 if form not in used_forms:
  used_forms.append(form)
 return true

func next_prompt() -> Dictionary:
 if draft.is_empty():
  return {}
 var form: String = draft.form
 for id: String in ROUTES:
  var marks: Array = draft.marks.get(id, [])
  if marks.is_empty() or (marks.size() == 1 and marks[0] == "H"):
   var pair: Array = FORMS[form][id][marks.size()]
   return {"route":id, "word":pair[0], "helper":pair[1], "follow_up":not marks.is_empty()}
 return {}

func mark(code: String) -> bool:
 var item := next_prompt()
 if item.is_empty() or not MARKS.has(code):
  return false
 var marks: Array = draft.marks.get(item.route, [])
 marks.append(code)
 draft.marks[item.route] = marks
 return true

func finish(at: int) -> bool:
 if draft.is_empty() or not next_prompt().is_empty():
  return false
 var saved := false
 if not draft.rehearsal:
  for id: String in ROUTES:
   var marks: Array = draft.marks[id]
   # A skipped or unrelated attempt leaves earlier evidence for this route intact.
   if marks[0] == "S" or ((marks[0] == "O" or marks == ["H", "S"]) and observations.has(id)):
    continue
   var prior: Dictionary = observations.get(id, {})
   observations[id] = {"form":draft.form, "marks":marks.duplicate(), "at":at,
    "improvement":prior.get("marks") == ["H", "H"] and marks[0] == "I"}
   saved = true
 draft.clear()
 return saved

func snapshot() -> Dictionary:
 return {"version":1, "used_forms":used_forms, "draft":draft, "observations":observations}

func restore(raw: Variant) -> void:
 used_forms.clear()
 draft.clear()
 observations.clear()
 if not raw is Dictionary or raw.get("version") != 1:
  return
 if raw.get("used_forms") is Array:
  for form: Variant in raw.used_forms:
   if form is String and FORMS.has(form) and form not in used_forms:
    used_forms.append(form)
 var saved_draft: Variant = raw.get("draft")
 if saved_draft is Dictionary and FORMS.has(saved_draft.get("form")):
  var form: String = saved_draft.form
  draft = {"form":form, "rehearsal":saved_draft.get("rehearsal", false) == true, "marks":{}}
  if form not in used_forms:
   used_forms.append(form)
  if saved_draft.get("marks") is Dictionary:
   for id: String in ROUTES:
    var marks := _read_marks(saved_draft.marks.get(id))
    if not marks.is_empty():
     draft.marks[id] = marks
 if raw.get("observations") is Dictionary:
  for id: String in ROUTES:
   var entry: Variant = raw.observations.get(id)
   if not entry is Dictionary or not FORMS.has(entry.get("form")):
    continue
   var marks := _read_marks(entry.get("marks"))
   var at: Variant = entry.get("at")
   if marks.is_empty() or (marks == ["H"]) or marks[0] == "S" or not (at is float or at is int):
    continue
   observations[id] = {"form":entry.form, "marks":marks, "at":int(at), "improvement":entry.get("improvement", false) == true}
   if entry.form not in used_forms:
    used_forms.append(entry.form)

func _read_marks(raw: Variant) -> Array:
 if not raw is Array or raw.is_empty() or raw.size() > 2:
  return []
 for code: Variant in raw:
  if code not in MARKS:
   return []
 if raw.size() == 2 and raw[0] != "H":
  return []
 return raw.duplicate()
