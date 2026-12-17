extends "res://scripts/activities/echo_valley_feature_visits.gd"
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

func parts(visit: Dictionary) -> Array:
 return cards[visit.key].loci

func task(visit: Dictionary) -> Dictionary:
 var prompt := super(visit)
 if visit.key.begins_with("F025."):
  prompt.note += " After the attempt ask for the opening sounds in order."
 return prompt

func _changed(visit: Dictionary, labels: Array, changed: int) -> String:
 if visit.key.begins_with("F040.") and changed != 0:
  return "Check the ending separately"
 return super(visit,labels,changed)
