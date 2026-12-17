extends "res://scripts/activities/echo_valley_pair_visits.gd"
## Both directions share the same two items. A feature may be a comparison
## in one direction and word-specific evidence in the other.
const KINDS := {"pair":"Matched feature","word":"Individual words only","context":"Meaning in context"}
const MIX := {"F020":"song · sang · sung · sing","F021":"pink · sunk · bank · honk"}
const FEATURES := {
 "F011":"voice air","F012":"ff ll single","F013":"ss zz single","F014":"start end","F015":"start middle end",
 "F017":"start end","F018":"wh h","F019":"start end","F020":"ang ing ong ung","F021":"ank ink onk unk",
 "F022":"bl cl pl sl fl gl","F023":"br cr gr pr fr dr tr","F025":"spr str scr spl squ thr",
 "F026":"ft ld lf lk lt mp nd","F027":"nt pt sk sp st","F028":"open close","F029":"c k exception",
 "F033":"hard e i y","F035":"kn wr gn","F040":"old olt ost ild ind wind",
}
const SINGLE := ["F011.voice","F012.single","F013.single","F015.end","F018.h","F028.open","F028.close",
 "F029.exception","F035.gn","F040.ost","F040.ild"]

var lessons: Dictionary
var cards: Dictionary

func _init(guides: Dictionary, features: Dictionary) -> void:
 lessons = guides
 cards = features

static func _modes(key: String, lesson: String) -> Dictionary:
 if key == "F040.wind":
  return {"read":"context"}
 if key in SINGLE:
  return {"read":"word","spell":"word"}
 if lesson == "F029":
  return {"read":"word","spell":"pair"}
 var memory := lesson in ["F011","F015","F018","F019","F033","F035","F040"] or key == "F017.end"
 return {"read":"pair","spell":"word" if memory else "pair"}

static func _loci(key: String, lesson: String) -> Array:
 match lesson:
  "F019": return ["Sound","Exact letters"]
  "F020": return ["Vowel","Nasal ending"]
  "F021": return ["Vowel","Nasal sound","Last k"]
  "F022","F023","F025","F026","F027":
   var slots := ["First in group","Second in group"]
   if lesson == "F025" and key != "F025.thr":
    slots.append("Third in group")
   return slots
  "F028": return ["Opening group","Ending group"]
  "F040": return ["Vowel","Meaning" if key == "F040.wind" else "Ending"]
 return []

static func _focus_matches(lesson: String, feature: String, part: Array) -> bool:
 var start: bool = part[0] == ""
 var end: bool = part[2] == ""
 var target: String = part[1]
 match lesson:
  "F011": return end and target == "s"
  "F012","F013":
   if feature == "single":
    return end and target in (["f","l"] if lesson == "F012" else ["s","z"])
  "F014","F015","F017","F019":
   if target != {"F014":"th","F015":"th","F017":"ch","F019":"ph"}[lesson]:
    return false
   if feature == "middle":
    return not start and not end
   if feature == "start":
    return start
   return end or (lesson == "F015" and part[2] == "e")
  "F018": return start and target == "wh"
  "F022","F023","F025","F035": return start and target == feature
  "F028": return (start and target == "pl") if feature == "open" else (end and target == "nt")
  "F029","F033":
   if not start or end:
    return false
   if lesson == "F033":
    return target == "c" and part[2][0] in ("aou" if feature == "hard" else feature)
   if feature == "exception":
    return target == "k"
   return target == feature and part[2][0] in ("aou" if feature == "c" else "ei")
 return end and target == feature

static func _valid_item(key: String, item: Variant, form: String, index: int, catalog: RefCounted) -> bool:
 if not item is Dictionary or not catalog._has_text(item,["word","cue"]):
  return false
 var word: String = item.word
 var part: Variant = item.get("part")
 if not _letters(word) or word not in catalog.tokens(item.cue) or not part is Array or part.size() != 3 or (
  not part.all(func(text: Variant) -> bool: return text is String) or "".join(part) != word):
  return false
 var lesson := key.get_slice(".",0)
 if not _focus_matches(lesson,key.get_slice(".",1),part):
  return false
 if key == "F011.voice" and word not in ["is","his","has","as"]:
  return false
 if key in ["F011.voice","F040.wind"]:
  if not item.get("line") is String or item.line != item.cue or catalog.tokens(item.line).size() < 3:
   return false
 elif item.has("line"):
  return false
 if key == "F040.wind":
  var air := (form == "A") == (index == 0)
  return word == "wind" and not item.has("isolate") and not item.has("edges") and item.get("meaning") is String and item.meaning.ends_with("pinned" if air else "lined") and (
   ("A cold" in item.line or "shook" in item.line) == air)
 if item.has("meaning"):
  return false
 if lesson != "F028":
  return not item.has("edges") and not item.has("isolate")
 var isolated: Variant = item.get("isolate")
 if not item.get("edges") is Array or item.edges != [word.left(2),word.right(2)] or (
  not isolated is Array or isolated.size() != 2 or word in isolated):
  return false
 for example: Variant in isolated:
  if not example is String or example.length() < 3 or not _letters(example):
   return false
 return isolated[0].begins_with(item.edges[0]) and isolated[1].ends_with(item.edges[1]) and (
  isolated[0][2] in "aeiou" and isolated[1][-3] in "aeiou")

static func _letters(word: String) -> bool:
 for ch: String in word:
  if ch < "a" or ch > "z":
   return false
 return not word.is_empty()

static func _targets(key: String, card: Variant, catalog: RefCounted) -> Array:
 var lesson := key.get_slice(".",0)
 if not card is Dictionary or not catalog._has_text(card,["title","watch"]) or not card.get("forms") is Dictionary or card.forms.size() != 2:
  return []
 if not card.get("modes") is Dictionary or card.modes != _modes(key,lesson) or (
  not card.get("loci") is Array or card.loci != _loci(key,lesson)):
  return []
 var targets := []
 for form: String in ["A","B"]:
  var items: Variant = card.forms.get(form)
  if not items is Array or items.size() != 2:
   return []
  for i in 2:
   var item: Variant = items[i]
   if not _valid_item(key,item,form,i,catalog) or (item.word in targets and key != "F040.wind"):
    return []
   targets.append(item.word)
 return targets

static func index_bank(catalog: RefCounted, focus: Variant) -> void:
 if not focus is Dictionary or focus.get("version") != 1 or not focus.get("consonants") is Dictionary:
  return
 var bank: Dictionary = focus.consonants
 if not bank.get("cards") is Dictionary or not bank.get("lessons") is Dictionary:
  return
 var used := {}
 for id: String in FEATURES:
  var guide: Variant = bank.lessons.get(id)
  if not catalog.lessons.has(id) or not guide is Dictionary or not catalog._has_text(guide,["title","model","together","repair","line","transfer"]):
   continue
  for feature: String in FEATURES[id].split(" "):
   var key := id + "." + feature
   var card: Variant = bank.cards.get(key)
   var targets := _targets(key,card,catalog)
   if targets.is_empty() or targets.any(func(word: String) -> bool: return used.has(word)):
    continue
   catalog.consonant_lessons[id] = guide
   catalog.consonant_cards[key] = card
   for word: String in targets:
    used[word] = true
   var texts := [guide.line,MIX.get(id,"")]
   for pair: Array in card.forms.values():
    for item: Dictionary in pair:
     texts.append(item.get("line",item.word))
     texts.append_array(item.get("isolate",[]))
   for text: String in texts:
    for word: String in catalog.tokens(text):
     catalog.probe_words[word] = true

func title(key: String) -> String:
 return key + " · " + cards[key].title

func _revision(key: String) -> String:
 if not cards.has(key):
  return ""
 return JSON.stringify([cards[key],lessons[key.get_slice(".",0)]]).sha256_text()

func items(visit: Dictionary) -> Array:
 return cards[visit.key].forms[visit.form]

func parts(visit: Dictionary) -> Array:
 return cards[visit.key].loci

func stimulus(visit: Dictionary, index: int) -> String:
 var item: Dictionary = items(visit)[index]
 return item.get("line",item.word)

func _words(key: String, form: String) -> Array:
 return cards[key].forms[form].map(func(item: Dictionary) -> String: return item.word)

func seen_words(key: String, form: String, exposures: Dictionary) -> Array:
 var seen := []
 for word: String in _words(key,form):
  if exposures.has(word) and word not in seen:
   seen.append(word)
 return seen

func start_words(key: String, form: String, direction: String, confirmed: bool, exposures: Dictionary) -> Dictionary:
 if not cards.has(key) or form not in ["A","B"] or not cards[key].modes.has(direction):
  return {}
 var kind: String = cards[key].modes[direction]
 var seen := seen_words(key,form,exposures)
 if confirmed and (kind == "context" or not seen.is_empty() or too_soon(key,form,Time.get_date_string_from_system())):
  return {}
 var visit := _new_visit(key,form)
 visit.merge({"direction":direction,"kind":kind,"pair":_words(key,form),"seen":seen,"fresh":confirmed,
  "rows":[{},{}],"shown":[]},true)
 return visit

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
 if visit.key.begins_with("F025."):
  note += " After the attempt ask for the opening sounds in order."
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
 if visit.key.begins_with("F040.") and changed != 0:
  return "Check the ending separately"
 return "Try focused practice · " + labels[changed]

func practice_texts(visit: Dictionary) -> Array:
 var texts := [lessons[visit.key.get_slice(".",0)].line]
 for item: Dictionary in items(visit):
  texts.append_array(item.get("isolate",[]))
 return texts

func _restore_details(visit: Dictionary, saved: Dictionary) -> bool:
 if saved.rows.size() != 2 or not cards.has(visit.key) or not cards[visit.key].modes.has(saved.get("direction")):
  return false
 var kind: String = cards[visit.key].modes[saved.direction]
 var pair := _words(visit.key,visit.form)
 if saved.get("kind") != kind or not saved.get("pair") is Array or saved.pair != pair:
  return false
 var seen := []
 if saved.get("seen") is Array:
  for word: String in pair:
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
