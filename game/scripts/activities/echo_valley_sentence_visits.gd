@abstract
extends "res://scripts/activities/echo_valley_feature_visits.gd"
## A sentence is presented in either direction. Store earlier familiarity
## with its related word before recording any words in that sentence.
const Vowels = preload("res://scripts/activities/echo_valley_vowel_features.gd")
var _catalog: RefCounted

func _init(catalog: RefCounted, guides: Dictionary, features: Dictionary) -> void:
 super(guides,features)
 _catalog = catalog

static func _related(item: Dictionary) -> String:
 return item.get("stem",item.get("link",""))

static func _reserved(features: Dictionary, reserve_bases: bool) -> Dictionary:
 var words := {}
 for rule: Array in features.values():
  for span: String in rule[2].split(" "):
   words[span.replace("[","").replace("]","")] = true
   if reserve_bases and "[']" not in span:
    words[span.get_slice("[",0)] = true
 return words

static func isolated(catalog: RefCounted, reserved: Dictionary, text: String, target := "") -> bool:
 var count := 0
 for word: String in catalog.tokens(text):
  if word == target:
   count += 1
  elif reserved.has(word):
   return false
 return count == (0 if target.is_empty() else 1)

static func _valid_item(catalog: RefCounted, reserved: Dictionary, item: Variant, span: String) -> bool:
 if not item is Dictionary or item.size() != 5 or not catalog._has_text(item,["word","line"]):
  return false
 var part: Variant = item.get("part")
 if not part is Array or part.size() != 3 or not part.all(func(p: Variant) -> bool: return p is String):
  return false
 if "".join(part) != item.word or "%s[%s]%s" % part != span:
  return false
 var line: String = item.line
 if item.word not in line or not isolated(catalog,reserved,line,item.word) or not (line.ends_with(".") or line.ends_with("?")):
  return false
 for symbol: String in ["[","]","<",">","/","|","*"]:
  if symbol in line:
   return false
 return true

# Rules specify task, direction codes, marked spellings, private keys and
# observation labels. Each section checks its own private keys.
static func _valid_card(catalog: RefCounted, reserved: Dictionary, rule: Array, card: Variant, validate: Callable) -> bool:
 if not card is Dictionary or not catalog._has_text(card,["title","watch"]) or not Vowels.protects_families(catalog,card):
  return false
 if card.get("task") != rule[0] or card.has("after") or not card.get("forms") is Dictionary or card.forms.size() != 2:
  return false
 var modes := {}
 var labels := {}
 for i in 2:
  var direction: String = ["read","spell"][i]
  var code: String = rule[1][i]
  if code != "-":
   modes[direction] = Vowels.MODES_BY_CODE[code]
   labels[direction] = rule[4][direction]
 if card.get("modes") != modes or card.get("fields") != labels:
  return false
 var spans: PackedStringArray = rule[2].split(" ")
 var index := 0
 for form: String in ["A","B"]:
  var rows: Variant = card.forms.get(form)
  if not rows is Array or rows.size() * 2 != spans.size():
   return false
  for item: Variant in rows:
   if not _valid_item(catalog,reserved,item,spans[index]) or not validate.call(catalog,reserved,rule,item,index):
    return false
   index += 1
 return true

static func index_sentences(catalog: RefCounted, section: Variant, source: String, features: Dictionary,
 validate: Callable, guides: Dictionary, entries: Dictionary, reserve_bases := false) -> void:
 if not section is Dictionary or not section.get("lessons") is Dictionary or not section.get("cards") is Dictionary:
  return
 var filtered := {"lessons":{},"cards":{}}
 var reserved := _reserved(features,reserve_bases)
 for key: String in features:
  var id := key.get_slice(".",0)
  var guide: Variant = section.lessons.get(id)
  if not catalog.lessons.has(id) or not guide is Dictionary or not catalog._has_text(guide,["title","model","together","repair","line","transfer"]):
   continue
  if not Vowels.protects_families(catalog,guide) or not isolated(catalog,reserved,JSON.stringify(guide)):
   continue
  var card: Variant = section.cards.get(key)
  if not _valid_card(catalog,reserved,features[key],card,validate):
   continue
  filtered.lessons[id] = guide
  filtered.cards[key] = card
  for rows: Array in card.forms.values():
   for item: Dictionary in rows:
    var related := _related(item)
    if not related.is_empty():
     catalog.probe_words[related] = true
    for word: String in catalog.tokens(item.line):
     catalog.probe_words[word] = true
  for word: String in catalog.tokens(guide.line):
   catalog.probe_words[word] = true
 guides.merge(filtered.lessons)
 entries.merge(filtered.cards)
 catalog._index_vowel_practice(filtered,source)

func parts(visit: Dictionary) -> Array:
 return cards[visit.key].fields[visit.direction]

func _expose(visit: Dictionary, course: RefCounted, _word: String) -> void:
 var item: Dictionary = items(visit)[visit.turn]
 var related := _related(item)
 if not related.is_empty():
  visit.rows[visit.turn].knownStem = course.exposures.has(related)
 course.record_exposure(item.line)

func _restore_visit(saved: Variant) -> Dictionary:
 var visit := super(saved)
 if not visit.is_empty():
  for i in visit.rows.size():
   var row: Dictionary = visit.rows[i]
   if _opened(row) and not _related(items(visit)[i]).is_empty() and saved.rows[i].get("knownStem") is bool:
    row.knownStem = saved.rows[i].knownStem
 return visit

func restore(value: Variant, exposures: Dictionary) -> void:
 super(value,exposures)
 for visit: Dictionary in visits:
  for i in visit.rows.size():
   if _opened(visit.rows[i]):
    for word: String in _catalog.tokens(stimulus(visit,i)):
     exposures[word] = true

func outcome(visit: Dictionary, exposures: Dictionary) -> String:
 if visit.kind == "context":
  return "Context practice only" if complete(visit) else "Partial visit · context practice only"
 return super(visit,exposures)
