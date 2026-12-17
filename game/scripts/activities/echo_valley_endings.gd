extends "res://scripts/activities/echo_valley_sentence_visits.gd"
## Track the whole inflected word separately from any earlier encounter
## with its base. The mixed reading and dictation sets have distinct words.
const INFLECTION := {"read":["Base in the word","Spoken ending","Base recovered"],"spell":["Base spelling","Added letters","Base recovered"]}
const DOUBLING := {"read":["Whole word","Original base","Reason for spelling"],"spell":["Original base","Consonant choice","Suffix letters"]}
const CONTRACTION := {"read":["Short form","Two full words","Missing letters"],"spell":["Two full words","Letters retained","Apostrophe position"]}
const SOUNDS := {"s":"/s/","z":"/z/","i":"Extra beat with s","t":"/t/","d":"/d/","e":"Extra beat with ed"}
# Reviewed tasks, direction codes and private spans in A then B order.
# The private keys are sounds, Double/Keep decisions or contextual expansions.
const FEATURES := {
 "F097.nouns":["pluralS","pp","bunk[s] mitt[s] quilt[s] flute[s]","ssss",INFLECTION],
 "F097.verbs":["verbS","pp","trot[s] peek[s] poke[s] scoot[s]","ssss",INFLECTION],
 "F098.nouns":["pluralZ","pp","web[s] barn[s] rib[s] bud[s]","zzzz",INFLECTION],
 "F098.verbs":["verbZ","pp","gleam[s] swirl[s] heal[s] fling[s]","zzzz",INFLECTION],
 "F099.nouns":["pluralES","pp","porch[es] finch[es] trench[es] wrench[es]","iiii",INFLECTION],
 "F099.verbs":["verbES","pp","fetch[es] hiss[es] munch[es] pitch[es]","iiii",INFLECTION],
 "F099.finalE":["finalE","pp","cage[s] blaze[s] hinge[s] gaze[s]","iiii",INFLECTION],
 "F099.buzz":["baseZ","cc","fizz[es] doze[s] whizz[es] squeeze[s]","iiii",INFLECTION],
 "F099.review":["mixedS","c-","stomp[s] reel[s] glance[s] hose[s] tart[s] stare[s]","sziisz",INFLECTION],
 "F099.dictate":["dictS","-c","ladder[s] stash[es] sift[s] tilt[s] horn[s] stitch[es]","zisszi",INFLECTION],
 "F100.stops":["pastStop","pp","peck[ed] wink[ed] perk[ed] mock[ed]","tttt",INFLECTION],
 "F100.hush":["pastHush","pp","slosh[ed] pinch[ed] swish[ed] hatch[ed]","tttt",INFLECTION],
 "F101.voice":["pastVoice","pp","bang[ed] frown[ed] growl[ed] drill[ed]","dddd",INFLECTION],
 "F101.vowel":["pastVowel","pp","coo[ed] stew[ed] moo[ed] crow[ed]","dddd",INFLECTION],
 "F102.afterT":["extraT","pp","pant[ed] hint[ed] grant[ed] grunt[ed]","eeee",INFLECTION],
 "F102.afterD":["extraD","pp","bound[ed] board[ed] ground[ed] tend[ed]","eeee",INFLECTION],
 "F102.review":["mixedEd","c-","pluck[ed] seed[ed] plow[ed] churn[ed] hush[ed] sprint[ed]","teddte",INFLECTION],
 "F102.dictate":["dictEd","-c","dent[ed] roar[ed] whisk[ed] squeak[ed] squint[ed] bray[ed]","edtted",INFLECTION],
 "F104.double":["double","cp","tag[g]ing mop[p]ing log[g]ing dip[p]ing","DDDD",DOUBLING],
 "F104.keep":["teamKeep","cp","beep[]ing hoot[]ing leap[]ing haul[]ing","KKKK",DOUBLING],
 "F104.group":["groupKeep","cp","hand[]ing slump[]ing slant[]ing pound[]ing","KKKK",DOUBLING],
 "F104.x":["keepX","cp","wax[]ing flex[]ing tax[]ing fax[]ing","KKKK",DOUBLING],
 "F104.w":["keepW","cp","mow[]ing brew[]ing bow[]ing tow[]ing","KKKK",DOUBLING],
 "F104.y":["keepY","cp","toy[]ing spy[]ing fray[]ing pry[]ing","KKKK",DOUBLING],
 "F104.past":["pastChange","cc","dab[b]ed clamp[]ed droop[]ed swap[p]ed","DKKD",DOUBLING],
 "F108.not":["negative","xx","didn[']t hasn[']t isn[']t hadn[']t","did not|has not|is not|had not",CONTRACTION],
 "F108.future":["future","xx","we[']ll she[']ll they[']ll you[']ll","we will|she will|they will|you will",CONTRACTION],
 "F108.have":["perfect","xx","we[']ve they[']ve you[']ve could[']ve","we have|they have|you have|could have",CONTRACTION],
 "F108.meaning":["meaning","xx","he[']s she[']s that[']s who[']s","he is|she has|that has|who is",CONTRACTION],
}

func _init(catalog: RefCounted) -> void:
 super(catalog,catalog.ending_lessons,catalog.ending_cards)

static func index_bank(catalog: RefCounted, section: Variant) -> void:
 index_sentences(catalog,section,"endings",FEATURES,_valid_ending,catalog.ending_lessons,catalog.ending_cards,true)

static func _valid_ending(_catalog_data: RefCounted, _reserved_words: Dictionary, rule: Array, item: Dictionary, index: int) -> bool:
 var fields: Dictionary = rule[4]
 var part: Array = item.part
 var clue: String = rule[3].get_slice("|",index) if fields == CONTRACTION else rule[3][index]
 if fields == CONTRACTION:
  return item.get("full") == clue and item.get("omitted") is String and (
   part[0] + item.omitted + part[2] == clue.replace(" ",""))
 if item.get("stem") != part[0]:
  return false
 if fields == DOUBLING:
  return item.get("change") == ("Double" if clue == "D" else "Keep")
 return item.get("sound") == SOUNDS[clue]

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
