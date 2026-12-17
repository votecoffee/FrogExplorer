@abstract
extends RefCounted
## Private observations share a visit lifecycle. Sections supply their own
## stimuli, eligibility rules and interpretation of the individual responses.
const DIRECTIONS := {"read":"Reading","spell":"Spelling"}
const MODES := ["Open","Speech","Point or gaze","Communication aid","Paper","Tiles or keyboard","Mixed"]
const MARKS := {"ok":"Observed independently","target":"Target difficulty","other":"Other feature",
 "help":"With support","access":"Access or motor barrier","unfamiliar":"Unfamiliar spoken word",
 "unclear":"Unclear or language difference","skip":"Skipped"}
const PART_OPTIONS := ["Open","Observed","Changed","With support","Unclear"]
const TEXT_LIMIT := 160

var choices: Array[String] = []
var visits: Array[Dictionary] = []
var unavailable: Array[Dictionary] = []
var _session := {}
var _next_id := 1

@abstract func title(key: String) -> String
@abstract func _revision(key: String) -> String
@abstract func start_words(key: String, form: String, direction: String, confirmed: bool, exposures: Dictionary) -> Dictionary
@abstract func task(visit: Dictionary) -> Dictionary
@abstract func _restore_details(visit: Dictionary, saved: Dictionary) -> bool

func parts(_visit: Dictionary) -> Array:
 return []

func detail_options(_visit: Dictionary) -> Array:
 return []

func row_options(visit: Dictionary) -> Dictionary:
 var detail := detail_options(visit)
 return {} if detail.is_empty() else {"detail":detail}

func allow_unfamiliar(visit: Dictionary) -> bool:
 return visit.has("direction") and visit.get("kind") != "label"

func stimulus(visit: Dictionary, index: int) -> String:
 return visit.pair[index]

func too_soon(key: String, form: String, today: String) -> bool:
 if form == "B":
  for visit: Dictionary in visits:
   if visit.key == key and visit.form == "A":
    for row: Dictionary in visit.rows:
     if _opened(row) and row.get("day",visit.day) >= today:
      return true
 return false

static func _opened(row: Dictionary) -> bool:
 return row.get("opened", false)

func _new_visit(key: String, form: String) -> Dictionary:
 var visit := {"id":_next_id,"day":Time.get_date_string_from_system(),"key":key,"revision":_revision(key),
  "form":form,"turn":0,"rows":[{}]}
 visits.append(visit)
 _next_id += 1
 return visit

func word_family(word: String) -> Array:
 return [word]

func _seen(word: String, exposures: Dictionary) -> bool:
 for spelling: String in word_family(word):
  if exposures.has(spelling):
   return true
 return false

func can_turn(visit: Dictionary, index: int) -> bool:
 if index < 0 or index >= visit.rows.size():
  return false
 for earlier in index:
  if not visit.rows[earlier].has("mark"):
   return false
 return true

func _expose(visit: Dictionary, course: RefCounted, word: String) -> void:
 course.record_exposure(stimulus(visit,visit.turn) if visit.direction == "read" else word)

func present(visit: Dictionary, course: RefCounted) -> void:
 if not can_turn(visit,visit.turn):
  return
 var row: Dictionary = visit.rows[visit.turn]
 if _opened(row):
  return
 if visit.has("direction"):
  var word: String = visit.pair[visit.turn]
  row.replay = _seen(word,course.exposures)
  _expose(visit,course,word)
 row.opened = true
 row.day = Time.get_date_string_from_system()

func outcome(visit: Dictionary, exposures: Dictionary) -> String:
 if not visit.has("direction"):
  return "Letter observation"
 if visit.get("kind") == "context":
  return "Meaning in context"
 if not visit.fresh:
  return "Rehearsal only"
 for i in visit.rows.size():
  var row: Dictionary = visit.rows[i]
  if row.get("replay",false) or (not _opened(row) and _seen(visit.pair[i],exposures)):
   return "Rehearsal only"
 if not complete(visit):
  return "Partial visit"
 return _result(visit)

func _result(visit: Dictionary) -> String:
 if visit.rows[0].mark == visit.rows[1].mark:
  if visit.rows[0].mark == "target":
   return "Try focused practice"
  if visit.rows[0].mark == "ok":
   return "Observed twice"
 return "Leave open"

static func complete(visit: Dictionary) -> bool:
 return visit.rows.all(func(row: Dictionary) -> bool: return row.has("mark"))

func note(visit: Dictionary, turn: int) -> String:
 return _session.get(visit.id, {}).get(turn, visit.rows[turn].get("note",""))

func edit(visit: Dictionary, text: String, mode: String) -> void:
 if not _session.has(visit.id):
  _session[visit.id] = {}
 _session[visit.id][visit.turn] = text.left(TEXT_LIMIT)
 var row: Dictionary = visit.rows[visit.turn]
 if mode in MODES and mode != "Open":
  row.mode = mode
 else:
  row.erase("mode")

func copy_text(visit: Dictionary) -> void:
 var text := note(visit, visit.turn)
 if text.strip_edges().is_empty():
  visit.rows[visit.turn].erase("note")
 else:
  visit.rows[visit.turn].note = text

func snapshot() -> Dictionary:
 var records := visits
 if not unavailable.is_empty():
  records = visits + unavailable
  records.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.id < b.id)
 return {"visits":records,"choices":choices}

func restore(value: Variant, exposures: Dictionary) -> void:
 visits = []
 unavailable = []
 choices = []
 _session.clear()
 _next_id = 1
 if not value is Dictionary:
  return
 if value.get("choices") is Array:
  for key: Variant in value.choices:
   if key is String and not _revision(key).is_empty() and key not in choices:
    choices.append(key)
 if value.get("visits") is Array:
  for saved: Variant in value.visits:
   var visit := _restore_visit(saved)
   if not visit.is_empty():
    visits.append(visit)
    _next_id = visit.id + 1
    if visit.has("direction"):
     for i in visit.rows.size():
      if _opened(visit.rows[i]):
       exposures[visit.pair[i]] = true

static func _valid_day(day: Variant) -> bool:
 return day is String and day.length() == 10 and day[4] == "-" and day[7] == "-" and day.replace("-","").is_valid_int()

func _restore_visit(saved: Variant) -> Dictionary:
 if not saved is Dictionary or not saved.get("key") is String or saved.get("form") not in ["A","B"]:
  return {}
 var id: Variant = saved.get("id")
 var turn: Variant = saved.get("turn")
 var day: Variant = saved.get("day")
 var rows: Variant = saved.get("rows")
 if not (id is int or id is float) or id < _next_id or id > 2147483647 or id != int(id) or (
  not rows is Array or rows.size() > 3 or not (turn is int or turn is float) or turn < 0 or turn >= rows.size() or turn != int(turn)):
  return {}
 if not _valid_day(day) or not saved.get("revision") is String or saved.revision.length() != 64:
  return {}
 var key: String = saved.key
 if saved.revision != _revision(key):
  # Keep older evidence intact, but never interpret it using a changed prompt.
  unavailable.append(saved.duplicate(true))
  _next_id = int(id) + 1
  return {}
 var visit := {"key":key,"revision":saved.revision,"form":saved.form,"id":int(id),"day":day,"turn":int(turn),"rows":[]}
 if not _restore_details(visit,saved):
  return {}
 for row: Variant in rows:
  if not row is Dictionary:
   return {}
  var clean := {}
  if row.get("opened") is bool and row.opened:
   clean.opened = true
   clean.day = row.day if _valid_day(row.get("day")) else day
   if visit.has("direction"):
    clean.replay = not row.get("replay") is bool or row.replay
   if row.get("mark") in MARKS and (allow_unfamiliar(visit) or row.mark != "unfamiliar"):
    clean.mark = row.mark
  if row.get("mode") in MODES and row.mode != "Open":
   clean.mode = row.mode
  if row.get("note") is String and not row.note.strip_edges().is_empty():
   clean.note = row.note.left(TEXT_LIMIT)
  var fields := row_options(visit)
  for field: String in fields:
   if fields[field].find(row.get(field)) > 0:
    clean[field] = row[field]
  var labels := parts(visit)
  if not labels.is_empty() and row.get("parts") is Array and row.parts.size() == labels.size():
   var observations := []
   for observation: Variant in row.parts:
    observations.append(observation if observation in PART_OPTIONS else "Open")
   clean.parts = observations
  visit.rows.append(clean)
 if not can_turn(visit,visit.turn):
  return {}
 for i in visit.rows.size():
  if not visit.rows[i].is_empty() and not can_turn(visit,i):
   return {}
 return visit
