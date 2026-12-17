@abstract
extends "res://scripts/activities/echo_valley_pair_visits.gd"
## The card sets the directions and item count. A feature may be a comparison
## in one direction and word-specific evidence in the other.
const KINDS := {"pair":"Matched feature","word":"Individual words only","context":"Meaning in context",
 "compare":"Compare separately","label":"Invented labels only"}

var lessons: Dictionary
var cards: Dictionary

func _init(guides: Dictionary, features: Dictionary) -> void:
 lessons = guides
 cards = features

func title(key: String) -> String:
 return key + " · " + cards[key].title

func _revision(key: String) -> String:
 if not cards.has(key):
  return ""
 return JSON.stringify([cards[key],lessons[key.get_slice(".",0)]]).sha256_text()

func items(visit: Dictionary) -> Array:
 return cards[visit.key].forms[visit.form]

func stimulus(visit: Dictionary, index: int) -> String:
 var item: Dictionary = items(visit)[index]
 return item.get("line",item.word)

func _words(key: String, form: String) -> Array:
 return cards[key].forms[form].map(func(item: Dictionary) -> String: return item.word)

func _encounter_words(pair: Array) -> Array:
 var words := []
 for target: String in pair:
  words.append_array(word_family(target))
 return words

func seen_words(key: String, form: String, exposures: Dictionary) -> Array:
 var seen := []
 for word: String in _encounter_words(_words(key,form)):
  if exposures.has(word) and word not in seen:
   seen.append(word)
 return seen

func start_words(key: String, form: String, direction: String, confirmed: bool, exposures: Dictionary) -> Dictionary:
 return begin_feature(key,form,direction,confirmed,exposures,false)

func begin_feature(key: String, form: String, direction: String, confirmed: bool, exposures: Dictionary, external: bool) -> Dictionary:
 if not cards.has(key) or form not in ["A","B"] or not cards[key].modes.has(direction):
  return {}
 var kind: String = cards[key].modes[direction]
 var seen := seen_words(key,form,exposures)
 if confirmed and (kind == "context" or not seen.is_empty() or too_soon(key,form,Time.get_date_string_from_system())):
  return {}
 var source := reading_source(key,external)
 if confirmed and cards[key].has("after") and source.is_empty():
  return {}
 var visit := _new_visit(key,form)
 if not source.is_empty():
  visit.source = source
 var pair := _words(key,form)
 visit.merge({"direction":direction,"kind":kind,"pair":pair,"seen":seen,"fresh":confirmed,
  "rows":pair.map(func(_word): return {}),"shown":[]},true)
 return visit

func can_turn(visit: Dictionary, index: int) -> bool:
 return super(visit,index) and cards.has(visit.key) and cards[visit.key].modes.has(visit.get("direction")) and (
  cards[visit.key].forms.has(visit.form) and items(visit).size() == visit.rows.size())

func reading_source(_key: String, _external := false) -> String:
 return ""

func task(visit: Dictionary) -> Dictionary:
 var item: Dictionary = items(visit)[visit.turn]
 var reading: bool = visit.direction == "read"
 var ask := "Show the plain word. Listen before asking the learner to identify any part."
 if not reading:
  ask = "Dictate %s. Say “%s” and repeat the word. Ask for the whole spelling. Keep the screen covered." % [item.word,item.cue]
 elif item.has("line"):
  ask = "Show the plain sentence. Listen to the target in context and ask what it means."
 var note: String = cards[visit.key].watch
 if item.has("meaning"):
  note += " Here the meaning is " + item.meaning + "."
 note += " Helper focus · " + (" / ".join(item.edges) if item.has("edges") else item.part[1])
 return {"title":"%s · %d of 2" % [DIRECTIONS[visit.direction],visit.turn + 1],"ask":ask,
  "board":stimulus(visit,visit.turn) if reading else "","note":note}

func _result(visit: Dictionary) -> String:
 if visit.kind != "pair":
  return KINDS[visit.kind]
 var labels := parts(visit)
 if labels.is_empty():
  return super(visit)
 var left: Array = visit.rows[0].get("parts",[])
 var right: Array = visit.rows[1].get("parts",[])
 if left.size() != labels.size() or left != right:
  return "Leave open"
 var changed := -1
 for i in labels.size():
  if left[i] == "Changed" and changed == -1:
   changed = i
  elif left[i] != "Observed":
   return "Leave open"
 if changed == -1:
  return "Observed twice" if visit.rows[0].mark == "ok" and visit.rows[1].mark == "ok" else "Leave open"
 if visit.rows[0].mark != "target" or visit.rows[1].mark != "target":
  return "Leave open"
 return _changed(visit,labels,changed)

func _changed(_visit: Dictionary, labels: Array, changed: int) -> String:
 return "Try focused practice · " + labels[changed]

func practice_texts(visit: Dictionary) -> Array:
 var texts := [lessons[visit.key.get_slice(".",0)].line]
 for item: Dictionary in items(visit):
  texts.append_array(item.get("isolate",[]))
 return texts

func _restore_details(visit: Dictionary, saved: Dictionary) -> bool:
 if not cards.has(visit.key) or not cards[visit.key].modes.has(saved.get("direction")):
  return false
 var kind: String = cards[visit.key].modes[saved.direction]
 var pair := _words(visit.key,visit.form)
 if saved.rows.size() != pair.size() or saved.get("kind") != kind or not saved.get("pair") is Array or saved.pair != pair:
  return false
 var seen := []
 if saved.get("seen") is Array:
  for word: String in _encounter_words(pair):
   if word in saved.seen and word not in seen:
    seen.append(word)
 var fresh: bool = kind != "context" and saved.get("fresh") is bool and saved.fresh and saved.get("seen") is Array and saved.seen.is_empty()
 visit.merge({"direction":saved.direction,"kind":kind,"pair":pair,"seen":seen,"fresh":fresh,"shown":[]})
 if saved.rows.all(func(row: Variant) -> bool:
  return row is Dictionary and row.get("opened") is bool and row.opened and row.get("mark") in MARKS):
  if saved.get("transfer") is String and not saved.transfer.strip_edges().is_empty():
   visit.transfer = saved.transfer.left(TEXT_LIMIT)
  if saved.get("shown") is Array:
   var allowed := practice_texts(visit)
   for text: Variant in saved.shown:
    if text is String and text in allowed and text not in visit.shown:
     visit.shown.append(text)
 return true

func transfer(visit: Dictionary) -> String:
 return _session.get(visit.id,{}).get("transfer",visit.get("transfer",""))

func edit_transfer(visit: Dictionary, text: String) -> void:
 if not complete(visit):
  return
 if not _session.has(visit.id):
  _session[visit.id] = {}
 _session[visit.id].transfer = text.left(TEXT_LIMIT)
