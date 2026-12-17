extends "res://scripts/activities/echo_valley_sentence_visits.gd"
## Familiarity and pronunciation qualify evidence about a spelling feature.
## Meaning and the relationship to another word are recorded independently.
const OPENING := {"read":["Opening","Rest of word"],"spell":["Opening letters","Remaining letters"]}
const ADJECTIVE := {"read":["Final part","Earlier part"],"spell":["Adjective ending","Earlier letters"]}
const ION := {"read":["Ending in speech","Earlier part"],"spell":["Added ion","Verb including final t"]}
const NOUN := {"read":["Ending in speech","Earlier part"],"spell":["Noun ending","Earlier letters"]}
const INFLECTED := {"read":["Sound of ture","Earlier part","Added sound"],"spell":["Letters ture","Earlier letters","Added letter"]}
const FINAL_PATTERN := {"read":["Ending in speech","Earlier part"],"spell":["Final pattern","Earlier letters"]}
const DETAILS := {
 "familiarity":["Spoken familiarity","Known word","Unfamiliar word","Unsure"],
 "interpretation":["Meaning in this text","Explained","Different meaning","Explained with help","Unclear","Skipped"],
 "familyLink":["Family connection","Related word given","No useful split","Different connection","With help","Unclear","Skipped"],
}
const PRONUNCIATION := ["Pronunciation","Familiar reading","Local variation","Changed sounds","Unclear"]
# A1, A2, B1, B2. The middle span can cross a morpheme boundary.
# A dash denotes a target with no required shorter word.
const FEATURES := {
 "F110.re":["F110.re","pp","[re]seal [re]wash [re]send [re]wrap","seal wash send wrap",OPENING],
 "F110.un":["F110.un","pp","[un]clasp [un]bend [un]curl [un]screw","clasp bend curl screw",OPENING],
 "F110.mis":["F110.mis","pp","[mis]name [mis]dial [mis]report [mis]route","name dial report route",OPENING],
 "F110.join":["F110.join","cc","[mis]state [mis]spend [mis]speak [mis]shape","state spend speak shape",OPENING],
 "F110.look":["F110.look","cc","[re]type [re]sin [mis]ery [mis]cast","type - - cast",OPENING],
 "F110.apply":["F110.apply","cc","[re]scan [un]ripe [mis]align [re]weigh","scan ripe align weigh",OPENING],
 "F112.in":["F112.in","pp","[in]exact [in]edible [in]frequent [in]animate","exact edible frequent animate",OPENING],
 "F112.im":["F112.im","pp","[im]modest [im]plausible [im]material [im]permanent","modest plausible material permanent",OPENING],
 "F112.il":["F112.il","pp","[il]legible [il]liquid [il]legitimate [il]liberal","legible liquid legitimate liberal",OPENING],
 "F112.ir":["F112.ir","pp","[ir]reversible [ir]replaceable [ir]reparable [ir]refutable","reversible replaceable reparable refutable",OPENING],
 "F112.look":["F112.look","cc","[in]let [ir]is [im]pulse [in]come","- - - -",OPENING],
 "F112.bridge":["F112.bridge","xx","[il]legal [ir]regular [il]logical [ir]responsible","legal regular logical responsible",OPENING],
 "F112.apply":["F112.apply","cc","[in]elastic [im]perceptible [ir]reducible [in]efficient","elastic perceptible reducible efficient",OPENING],
 "F113.inter":["F113.inter","pp","[inter]school [inter]regional [inter]faith [inter]county","school regional faith county",OPENING],
 "F113.over":["F113.over","pp","[over]feed [over]pack [over]water [over]book","feed pack water book",OPENING],
 "F113.under":["F113.under","pp","[under]count [under]charge [under]use [under]spend","count charge use spend",OPENING],
 "F113.super":["F113.super","cc","[super]fast [super]highway [super]strong [super]heavy","fast highway strong heavy",OPENING],
 "F113.apply":["F113.apply","cc","[inter]stellar [over]graze [under]powered [super]heated","stellar graze powered heated",OPENING],
 "F115.able":["F115.able","pp","drink[able] fold[able] climb[able] bend[able]","drink fold climb bend",ADJECTIVE],
 "F115.ible":["F115.ible","cw","digest[ible] combust[ible] express[ible] exhaust[ible]","digest combust express exhaust",ADJECTIVE],
 "F115.ous":["F115.ous","pp","thunder[ous] venom[ous] riot[ous] odor[ous]","thunder venom riot odor",ADJECTIVE],
 "F115.ive":["F115.ive","cw","prevent[ive] restrict[ive] connect[ive] instinct[ive]","prevent restrict connect instinct",ADJECTIVE],
 "F115.apply":["F115.apply","cc","breath[able] reproduc[ible] gase[ous] elect[ive]","breathe reproduce gas elect",ADJECTIVE],
 "F116.ion":["F116.ion","pp","inject[ion] evict[ion] depict[ion] disrupt[ion]","inject evict depict disrupt",ION],
 "F116.ation":["F116.ation","cc","vibr[ation] hesit[ation] imit[ation] renov[ation]","vibrate hesitate imitate renovate",NOUN],
 "F116.mix":["F116.mix","cc","interrup[tion] seclu[sion] transfu[sion] abstrac[tion]","interrupt seclude transfuse abstract",NOUN],
 "F116.apply":["F116.apply","cc","refrac[tion] implo[sion] inci[sion] excav[ation]","refract implode incise excavate",NOUN],
 "F119.plural":["F119.plural","pp","lec[ture]s frac[ture]s tex[ture]s punc[ture]s","lecture fracture texture puncture",INFLECTED],
 "F119.past":["F119.past","pp","cap[ture]d nur[ture]d pic[ture]d rup[ture]d","capture nurture picture rupture",INFLECTED],
 "F119.rhythm":["F119.rhythm","xx","tempera[ture] furni[ture] litera[ture] minia[ture]","- furnish literary miniaturize",FINAL_PATTERN],
 "F119.family":["F119.family","xx","na[tur]al struc[tur]al cul[tur]al architec[tur]al","nature structure culture architecture",FINAL_PATTERN],
 "F119.apply":["F119.apply","cc","portrai[ture] monocul[ture] arma[ture]s sculp[ture]s","portrait culture armature sculpture",FINAL_PATTERN],
}

func _init(catalog: RefCounted) -> void:
 super(catalog,catalog.derivation_lessons,catalog.derivation_cards)

static func index_bank(catalog: RefCounted, section: Variant) -> void:
 index_sentences(catalog,section,"derivation",FEATURES,_valid_family,catalog.derivation_lessons,catalog.derivation_cards)

static func _valid_family(catalog: RefCounted, reserved: Dictionary, rule: Array, item: Dictionary, index: int) -> bool:
 var link: String = rule[3].get_slice(" ",index)
 if item.get("link") != ("" if link == "-" else link) or reserved.has(item.link):
  return false
 var line: String = item.line
 var sentences := 2 if rule[0].ends_with(".apply") else 1
 return line[0] == line[0].to_upper() and line.count(".") + line.count("?") == sentences and (
  catalog._has_text(item,["gloss"]) and isolated(catalog,reserved,item.gloss))

func row_options(visit: Dictionary) -> Dictionary:
 var fields := DETAILS.duplicate()
 if visit.direction == "read":
  fields.rhythm = PRONUNCIATION
 return fields

func task(visit: Dictionary) -> Dictionary:
 var item: Dictionary = items(visit)[visit.turn]
 var reading: bool = visit.direction == "read"
 var ask := "Show the unmarked text. Wait for the first reading. Then ask what the word means here and whether a related word helps."
 if not reading:
  ask = "Say %s, then “%s” Repeat %s. Ask for the whole spelling. Keep the screen hidden." % [item.word,item.line,item.word]
 var related: String = "No shorter family word required" if item.link.is_empty() else "Related word · " + item.link
 var note := "%s Check the letters %s. %s. One meaning · %s." % [cards[visit.key].watch,item.part[1],related,item.gloss]
 return {"title":"%s · %d of 2" % [visit.direction.capitalize(),visit.turn + 1],
  "ask":ask,"note":note,"board":item.line if reading else ""}

func _result(visit: Dictionary) -> String:
 if visit.kind == "pair":
  for row: Dictionary in visit.rows:
   if row.get("familiarity") != "Known word":
    return "Leave open"
   var speech: String = row.get("rhythm","")
   if speech in ["Local variation","Unclear"] or (speech == "Changed sounds" and row.mark == "ok"):
    return "Leave open"
 return super(visit)
