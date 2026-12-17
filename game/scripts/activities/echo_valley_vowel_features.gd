@abstract
extends "res://scripts/activities/echo_valley_feature_visits.gd"
## Each vowel bank supplies its reviewed spans, fields and item-specific rules.
const MODES_BY_CODE := {"p":"pair","w":"word","x":"context","l":"label","c":"compare"}

static func protects_families(catalog: RefCounted, entry: Dictionary) -> bool:
 var text := JSON.stringify(entry).to_lower()
 for root: String in catalog.EA_FAMILY_ROOTS:
  if root in text:
   return false
 return true

static func _valid_span(catalog: RefCounted, policy: Array, item: Variant, index: int) -> bool:
 if not item is Dictionary or not catalog._has_text(item,["word","cue"]):
  return false
 var span: Variant = item.get("part")
 if not span is Array or span.size() != 3 or not span.all(func(s: Variant) -> bool: return s is String):
  return false
 if "".join(span) != item.word or "%s[%s]%s" % span != policy[2].split(" ")[index]:
  return false
 var task_id: String = policy[0]
 if task_id != "label" and item.word not in catalog.tokens(item.cue):
  return false
 return true

static func _valid_card(catalog: RefCounted, key: String, card: Variant, policy: Array,
 labels: Dictionary, after: Dictionary, validate: Callable) -> bool:
 if not card is Dictionary or not catalog._has_text(card,["title","watch"]) or not protects_families(catalog,card):
  return false
 if card.get("task") != policy[0] or card.get("after") != after.get(key) or card.has("after") != after.has(key):
  return false
 var expected := {}
 var fields := {}
 for i in 2:
  var code: String = policy[1][i]
  var direction: String = ["read","spell"][i]
  if code != "-":
   expected[direction] = MODES_BY_CODE[code]
   fields[direction] = labels[card.task][direction]
 if card.get("modes") != expected or card.get("fields") != fields or not card.get("forms") is Dictionary:
  return false
 if card.forms.size() != 2:
  return false
 var index := 0
 for form: String in ["A","B"]:
  var pair: Variant = card.forms.get(form)
  if not pair is Array or pair.size() != 2:
   return false
  for item: Variant in pair:
   if not _valid_span(catalog,policy,item,index) or not validate.call(catalog,key,item,index):
    return false
   index += 1
 return true

static func index_features(catalog: RefCounted, section: Variant, features: Dictionary, labels: Dictionary,
 after: Dictionary, validate: Callable, guides: Dictionary, entries: Dictionary) -> void:
 if not section is Dictionary or not section.get("cards") is Dictionary or not section.get("lessons") is Dictionary:
  return
 for key: String in features:
  var id := key.get_slice(".",0)
  var guide: Variant = section.lessons.get(id)
  if not catalog.lessons.has(id) or not guide is Dictionary or not catalog._has_text(guide,["title","model","together","repair","line","transfer"]):
   continue
  var card: Variant = section.cards.get(key)
  if not protects_families(catalog,guide) or not _valid_card(catalog,key,card,features[key],labels,after,validate):
   continue
  guides[id] = guide
  entries[key] = card
  var texts := [guide.line]
  for pair: Array in card.forms.values():
   for item: Dictionary in pair:
    texts.append(item.get("line",item.word))
    if item.has("base"):
     texts.append(item.base)
    if item.has("related"):
     texts.append(item.related.word)
  for text: String in texts:
   for word: String in catalog.tokens(text):
    catalog.probe_words[word] = true

func parts(visit: Dictionary) -> Array:
 return cards[visit.key].fields[visit.direction]

func _changed(visit: Dictionary, labels: Array, changed: int) -> String:
 if labels[changed].begins_with("Other "):
  return "Check the surrounding letters separately"
 return super(visit,labels,changed)
