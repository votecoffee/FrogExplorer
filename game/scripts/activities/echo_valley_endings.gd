extends "res://scripts/activities/echo_valley_feature_visits.gd"
## Track the whole inflected word separately from any earlier encounter
## with its base. The mixed reading and dictation sets have distinct words.
const Vowels = preload("res://scripts/activities/echo_valley_vowel_features.gd")
const INFLECTION := {"read":["Base in the word","Spoken ending","Base recovered"],"spell":["Base spelling","Added letters","Base recovered"]}
const DOUBLING := {"read":["Whole word","Original base","Reason for spelling"],"spell":["Original base","Consonant choice","Suffix letters"]}
const CONTRACTION := {"read":["Short form","Two full words","Missing letters"],"spell":["Two full words","Letters retained","Apostrophe position"]}
const SOUNDS := {"s":"/s/","z":"/z/","i":"Extra beat with s","t":"/t/","d":"/d/","e":"Extra beat with ed"}
# Reviewed tasks, direction codes and private spans in A then B order.
# Last column gives sounds, Double/Keep decisions or contextual expansions.
const FEATURES := {
 "F097.nouns":["pluralS","pp","bunk[s] mitt[s] quilt[s] flute[s]","ssss"],
 "F097.verbs":["verbS","pp","trot[s] peek[s] poke[s] scoot[s]","ssss"],
 "F098.nouns":["pluralZ","pp","web[s] barn[s] rib[s] bud[s]","zzzz"],
 "F098.verbs":["verbZ","pp","gleam[s] swirl[s] heal[s] fling[s]","zzzz"],
 "F099.nouns":["pluralES","pp","porch[es] finch[es] trench[es] wrench[es]","iiii"],
 "F099.verbs":["verbES","pp","fetch[es] hiss[es] munch[es] pitch[es]","iiii"],
 "F099.finalE":["finalE","pp","cage[s] blaze[s] hinge[s] gaze[s]","iiii"],
 "F099.buzz":["baseZ","cc","fizz[es] doze[s] whizz[es] squeeze[s]","iiii"],
 "F099.review":["mixedS","c-","stomp[s] reel[s] glance[s] hose[s] tart[s] stare[s]","sziisz"],
 "F099.dictate":["dictS","-c","ladder[s] stash[es] sift[s] tilt[s] horn[s] stitch[es]","zisszi"],
 "F100.stops":["pastStop","pp","peck[ed] wink[ed] perk[ed] mock[ed]","tttt"],
 "F100.hush":["pastHush","pp","slosh[ed] pinch[ed] swish[ed] hatch[ed]","tttt"],
 "F101.voice":["pastVoice","pp","bang[ed] frown[ed] growl[ed] drill[ed]","dddd"],
 "F101.vowel":["pastVowel","pp","coo[ed] stew[ed] moo[ed] crow[ed]","dddd"],
 "F102.afterT":["extraT","pp","pant[ed] hint[ed] grant[ed] grunt[ed]","eeee"],
 "F102.afterD":["extraD","pp","bound[ed] board[ed] ground[ed] tend[ed]","eeee"],
 "F102.review":["mixedEd","c-","pluck[ed] seed[ed] plow[ed] churn[ed] hush[ed] sprint[ed]","teddte"],
 "F102.dictate":["dictEd","-c","dent[ed] roar[ed] whisk[ed] squeak[ed] squint[ed] bray[ed]","edtted"],
 "F104.double":["double","cp","tag[g]ing mop[p]ing log[g]ing dip[p]ing","DDDD"],
 "F104.keep":["teamKeep","cp","beep[]ing hoot[]ing leap[]ing haul[]ing","KKKK"],
 "F104.group":["groupKeep","cp","hand[]ing slump[]ing slant[]ing pound[]ing","KKKK"],
 "F104.x":["keepX","cp","wax[]ing flex[]ing tax[]ing fax[]ing","KKKK"],
 "F104.w":["keepW","cp","mow[]ing brew[]ing bow[]ing tow[]ing","KKKK"],
 "F104.y":["keepY","cp","toy[]ing spy[]ing fray[]ing pry[]ing","KKKK"],
 "F104.past":["pastChange","cc","dab[b]ed clamp[]ed droop[]ed swap[p]ed","DKKD"],
 "F108.not":["negative","xx","didn[']t hasn[']t isn[']t hadn[']t","did not|has not|is not|had not"],
 "F108.future":["future","xx","we[']ll she[']ll they[']ll you[']ll","we will|she will|they will|you will"],
 "F108.have":["perfect","xx","we[']ve they[']ve you[']ve could[']ve","we have|they have|you have|could have"],
 "F108.meaning":["meaning","xx","he[']s she[']s that[']s who[']s","he is|she has|that has|who is"],
}

var _catalog: RefCounted
static var _protected := _reviewed_words()

func _init(catalog: RefCounted) -> void:
 super(catalog.ending_lessons,catalog.ending_cards)
 _catalog = catalog

static func _reviewed_words() -> Dictionary:
 var words := {}
 for key: String in FEATURES:
  for span: String in FEATURES[key][2].split(" "):
   words[span.replace("[","").replace("]","")] = true
   if not key.begins_with("F108."):
    words[span.get_slice("[",0)] = true
 return words

static func _isolated(catalog: RefCounted, text: String, target := "") -> bool:
 var count := 0
 for word: String in catalog.tokens(text):
  if word == target:
   count += 1
  elif _protected.has(word):
   return false
 return count == (0 if target.is_empty() else 1)

static func _valid_item(catalog: RefCounted, item: Variant, fields: Dictionary, span: String, clue: String) -> bool:
 if not item is Dictionary or item.size() != 5 or not catalog._has_text(item,["word","line"]):
  return false
 var part: Variant = item.get("part")
 if not part is Array or part.size() != 3 or not part.all(func(p: Variant) -> bool: return p is String):
  return false
 if "".join(part) != item.word or "%s[%s]%s" % part != span:
  return false
 var line: String = item.line
 if item.word not in line or not _isolated(catalog,line,item.word) or not (line.ends_with(".") or line.ends_with("?")):
  return false
 for symbol: String in ["[","]","<",">","/","|","*"]:
  if symbol in line:
   return false
 if fields == CONTRACTION:
  return item.get("full") == clue and item.get("omitted") is String and (
   part[0] + item.omitted + part[2] == clue.replace(" ",""))
 if item.get("stem") != part[0]:
  return false
 if fields == DOUBLING:
  return item.get("change") == ("Double" if clue == "D" else "Keep")
 return item.get("sound") == SOUNDS[clue]

static func _valid_card(catalog: RefCounted, key: String, card: Variant) -> bool:
 var rule: Array = FEATURES[key]
 if not card is Dictionary or not catalog._has_text(card,["title","watch"]) or not Vowels.protects_families(catalog,card):
  return false
 if card.get("task") != rule[0] or card.has("after") or not card.get("forms") is Dictionary or card.forms.size() != 2:
  return false
 var fields := CONTRACTION if key.begins_with("F108.") else (DOUBLING if key.begins_with("F104.") else INFLECTION)
 var modes := {}
 var labels := {}
 for i in 2:
  var direction: String = ["read","spell"][i]
  var code: String = rule[1][i]
  if code != "-":
   modes[direction] = Vowels.MODES_BY_CODE[code]
   labels[direction] = fields[direction]
 if card.get("modes") != modes or card.get("fields") != labels:
  return false
 var spans: PackedStringArray = rule[2].split(" ")
 var index := 0
 for form: String in ["A","B"]:
  var rows: Variant = card.forms.get(form)
  if not rows is Array or rows.size() * 2 != spans.size():
   return false
  for item: Variant in rows:
   var clue: String = rule[3].get_slice("|",index) if fields == CONTRACTION else rule[3][index]
   if not _valid_item(catalog,item,fields,spans[index],clue):
    return false
   index += 1
 return true

static func index_bank(catalog: RefCounted, section: Variant) -> void:
 if not section is Dictionary or not section.get("lessons") is Dictionary or not section.get("cards") is Dictionary:
  return
 var filtered := {"lessons":{},"cards":{}}
 for key: String in FEATURES:
  var id := key.get_slice(".",0)
  var guide: Variant = section.lessons.get(id)
  if not catalog.lessons.has(id) or not guide is Dictionary or not catalog._has_text(guide,["title","model","together","repair","line","transfer"]):
   continue
  if not Vowels.protects_families(catalog,guide) or not _isolated(catalog,JSON.stringify(guide)):
   continue
  var card: Variant = section.cards.get(key)
  if not _valid_card(catalog,key,card):
   continue
  filtered.lessons[id] = guide
  filtered.cards[key] = card
  for rows: Array in card.forms.values():
   for item: Dictionary in rows:
    if item.has("stem"):
     catalog.probe_words[item.stem] = true
    for word: String in catalog.tokens(item.line):
     catalog.probe_words[word] = true
  for word: String in catalog.tokens(guide.line):
   catalog.probe_words[word] = true
 catalog.ending_lessons.merge(filtered.lessons)
 catalog.ending_cards.merge(filtered.cards)
 catalog._index_vowel_practice(filtered,"endings")

func parts(visit: Dictionary) -> Array:
 return cards[visit.key].fields[visit.direction]

func row_options(visit: Dictionary) -> Dictionary:
 if visit.key.begins_with("F108."):
  return {"ending":["Reconstruction","Restored independently","Changed letters","Changed position","With help","Keyboard barrier","Unclear"]}
 if visit.key.begins_with("F104."):
  return {"ending":["Reason for the choice","Explained","Pointed to the spelling","Different reason","With help","Unclear"]}
 if visit.direction == "read":
  return {"ending":["Ending heard","/s/","/z/","/t/","/d/","Extra beat","Ending not heard","Local variant","Unclear"]}
 return {"ending":["Base after spelling","Recovered","Different base","With help","Unclear"]}

func task(visit: Dictionary) -> Dictionary:
 var item: Dictionary = items(visit)[visit.turn]
 var reading: bool = visit.direction == "read"
 var ask := "Show only the sentence. Wait for the first reading, then ask for "
 ask += "the two full words." if item.has("full") else "the base without its ending."
 var note: String = cards[visit.key].watch
 if item.has("full"):
  note += " Full form · %s · Missing letters · %s" % [item.full,item.omitted]
  if not reading:
   ask = "Say “%s” Ask for the short form of “%s” in this sentence. Keep print hidden." % [item.line.replace(item.word,item.full),item.full]
 else:
  note += " Base · " + item.stem + " · "
  note += "%s before %s" % [item.change,item.part[2]] if item.has("change") else "Add %s · %s" % [item.part[1],item.sound]
  if not reading:
   ask = "Say %s, then “%s” Repeat %s. Ask for the whole spelling before asking for the base." % [item.word,item.line,item.word]
 return {"title":"%s · %d of %d" % [visit.direction.capitalize(),visit.turn + 1,visit.rows.size()],
  "ask":ask,"note":note,"board":item.line if reading else ""}

func _expose(visit: Dictionary, course: RefCounted, _word: String) -> void:
 var item: Dictionary = items(visit)[visit.turn]
 if item.has("stem"):
  visit.rows[visit.turn].knownStem = course.exposures.has(item.stem)
 course.record_exposure(item.line)

func _restore_visit(saved: Variant) -> Dictionary:
 var visit := super(saved)
 if not visit.is_empty():
  for i in visit.rows.size():
   var row: Dictionary = visit.rows[i]
   if _opened(row) and items(visit)[i].has("stem") and saved.rows[i].get("knownStem") is bool:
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

func _result(visit: Dictionary) -> String:
 if visit.kind == "pair":
  for i in visit.rows.size():
   var row: Dictionary = visit.rows[i]
   var choice: String = row.get("ending","")
   if choice in ["Local variant","Unclear","With help"]:
    return "Leave open"
   var item: Dictionary = items(visit)[i]
   if choice.is_empty() or not item.has("sound"):
    continue
   var reading: bool = visit.direction == "read"
   var expected: String = item.sound if reading else "Recovered"
   if expected.begins_with("Extra beat"):
    expected = "Extra beat"
   var marks: Array = row.get("parts",[])
   if marks.size() == 3:
    var mark: String = marks[1 if reading else 2]
    if (mark == "Observed" and choice != expected) or (mark == "Changed" and choice == expected):
     return "Leave open"
 return super(visit)
