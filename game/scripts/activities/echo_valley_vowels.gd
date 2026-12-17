extends "res://scripts/activities/echo_valley_feature_visits.gd"
## A single printed form serves both directions. Pin the reviewed spans and
## direction policies so an invalid optional card cannot change the decision.
const MODES_BY_CODE := {"p":"pair","w":"word","x":"context","l":"label","c":"compare"}
const AFTER := {"F044.short":"F044.long","F045.meaning":"F045.switch"}
const SENTENCES := ["F044.short","F051.says","F054.compare","F062.row"]
const DETAILS := {
 "reason":["Reason given","Explained independently","Pointed to the clue","Different explanation","Explained with help","Unclear","Skipped"],
 "glide":["Local pronunciation","Glide heard","No separate glide","Joined to opening","Other familiar reading","Unclear"],
 "medial":["Vowels in speech","Separate beats","Joined in speech","Other familiar reading","Unclear"],
 "variant":["Local vowel","As expected locally","Another familiar vowel","Unfamiliar word","Unclear"],
}
const FIELDS := {
 "frame":{"read":["Vowel sound","Other sounds"],"spell":["Written vowel","Final e","Other letters"]},
 "reason":{"read":["Vowel sound","Other sounds"]},
 "meaning":{"spell":["Word meaning","Exact spelling"],"read":["Vowel sound","Meaning"]},
 "glide":{"read":["Vowel sound","Other sounds"],"spell":["Vowel spelling","Other letters"]},
 "soft":{"read":["Final consonant","Vowel sound"],"spell":["Consonant spelling","Final e"]},
 "suffix":{"read":["Base sound","Suffix sound"],"spell":["Base letters","Keep or drop e","Suffix"]},
 "team":{"read":["Vowel sound","Other sounds"],"spell":["Vowel spelling","Other letters"]},
 "choice":{"spell":["Spelling choice","Other letters"]},
 "base":{"read":["Base vowel","Ending"],"spell":["Base spelling","Ending"]},
 "medial":{"read":["Vowel as spoken","Other sounds"],"spell":["Written i","Other letters"]},
 "label":{"read":["Vowel sound","Other sounds"]},
 "variant":{"read":["Vowel as spoken","Meaning"],"spell":["Vowel spelling","Other letters"]},
}
# Task, reading/spelling policies, then A1 A2 B1 B2. Brackets are private.
const FEATURES := {
 "F043.long":["frame","pp","g[ate] s[afe] b[ake] l[ake]"],
 "F043.switch":["reason","c-","m[a]d m[ade] r[ate] r[a]t"],
 "F043.jobs":["reason","c-","s[ave] h[ave] gl[ove] w[ave]"],
 "F044.long":["frame","pp","r[ide] h[ike] f[ine] l[ime]"],
 "F044.switch":["reason","c-","p[i]n p[ine] r[ipe] r[i]p"],
 "F044.short":["reason","c-","g[ive] l[ive] act[ive] nat[ive]"],
 "F045.switch":["reason","c-","n[o]t n[ote] c[ode] c[o]d"],
 "F045.long":["frame","pp","h[ome] b[one] r[ope] p[ole]"],
 "F045.meaning":["meaning","-w","r[ode] s[ole] h[ole] r[ose]"],
 "F046.glide":["glide","ww","c[ube] m[ule] c[ute] m[ute]"],
 "F046.plain":["glide","ww","r[ude] r[ule] fl[ute] pr[une]"],
 "F046.local":["glide","ww","t[une] t[ube] d[une] d[uke]"],
 "F047.one":["frame","ww","th[eme] th[ese] g[ene] sch[eme]"],
 "F047.two":["frame","ww","athl[ete] concr[ete] compl[ete] trap[eze]"],
 "F049.ce":["soft","pw","fa[ce] ri[ce] di[ce] la[ce]"],
 "F049.ge":["soft","pw","pa[ge] ca[ge] hu[ge] sta[ge]"],
 "F049.suffix":["suffix","cc","notic[e]able notic[ing] chang[ing] chang[e]able"],
 "F050.inside":["team","pw","p[ai]d t[ai]l m[ai]l r[ai]l"],
 "F050.choice":["choice","-c","s[ai]l b[ay] w[ay] p[ai]n"],
 "F051.end":["team","pw","d[ay] l[ay] h[ay] r[ay]"],
 "F051.base":["base","cc","pl[ay] pl[ay]ing st[ay] st[ay]ing"],
 "F051.says":["meaning","c-","s[ay]s p[ay]s spr[ay]s s[ay]s"],
 "F053.inside":["team","pw","f[ee]t s[ee]d d[ee]p p[ee]l"],
 "F053.choice":["choice","-c","m[ee]t m[ea]t w[ea]k w[ee]k"],
 "F054.inside":["team","pw","l[ea]f t[ea]m b[ea]n h[ea]t"],
 "F054.compare":["meaning","c-","s[ea]t h[ea]d br[ea]d l[ea]n"],
 "F057.medial":["medial","ww","rad[i]o med[i]a pat[i]o aud[i]o"],
 "F057.variable":["medial","ww","p[i]ano rad[i]ant stad[i]um champ[i]on"],
 "F058.final":["team","ww","h[igh] s[igh] th[igh] n[igh]"],
 "F058.beforeT":["team","pw","l[igh]t n[igh]t m[igh]t t[igh]t"],
 "F058.sign":["label","l-","z[igh] v[igh]t f[igh] j[igh]t"],
 "F060.one":["team","ww","g[y]m m[y]th l[y]nx s[y]nc"],
 "F060.longer":["team","ww","s[y]mbol s[y]stem cr[y]stal l[y]ric"],
 "F061.inside":["team","pw","g[oa]t b[oa]t s[oa]p r[oa]d"],
 "F061.choice":["choice","-c","l[oa]d gl[ow] sl[ow] t[oa]d"],
 "F062.one":["team","pw","sn[ow] gr[ow] bl[ow] fl[ow]"],
 "F062.two":["team","pw","wind[ow] shad[ow] yell[ow] pill[ow]"],
 "F062.row":["meaning","x-","r[ow] r[ow] r[ow] r[ow]"],
 "F064.glide":["glide","ww","h[u]man m[u]sic p[u]pil c[u]bic"],
 "F064.local":["glide","ww","t[u]lip d[u]ty t[u]tor t[u]na"],
 "F065.ue":["glide","ww","bl[ue] tr[ue] gl[ue] cl[ue]"],
 "F065.ew":["glide","ww","gr[ew] fl[ew] dr[ew] bl[ew]"],
 "F065.choice":["choice","-c","d[ue] d[ew] f[ew] c[ue]"],
 "F066.moon":["team","pw","m[oo]n f[oo]d b[oo]t s[oo]n"],
 "F066.local":["variant","ww","r[oo]f r[oo]m r[oo]t h[oo]f"],
 "F066.compare":["meaning","c-","p[oo]l t[oo]k sh[oo]k sp[oo]n"],
 "F068.book":["team","pw","b[oo]k w[oo]d g[oo]d c[oo]k"],
 "F068.other":["team","ww","p[u]t f[u]ll p[u]sh b[u]sh"],
 "F068.blood":["variant","ww","bl[oo]d fl[oo]d bl[oo]dstream fl[oo]dplain"],
}

static func protects_families(catalog: RefCounted, entry: Dictionary) -> bool:
 var text := JSON.stringify(entry).to_lower()
 for root: String in catalog.EA_FAMILY_ROOTS:
  if root in text:
   return false
 return true

static func _valid_item(catalog: RefCounted, key: String, item: Variant, index: int) -> bool:
 if not item is Dictionary or not catalog._has_text(item,["word","cue"]):
  return false
 var span: Variant = item.get("part")
 if not span is Array or span.size() != 3 or not span.all(func(s: Variant) -> bool: return s is String):
  return false
 if "".join(span) != item.word or "%s[%s]%s" % span != FEATURES[key][2].split(" ")[index]:
  return false
 var task_id: String = FEATURES[key][0]
 if task_id != "label" and item.word not in catalog.tokens(item.cue):
  return false
 if key in SENTENCES:
  if item.get("line") != item.cue or item.cue.split(" ").size() < 3:
   return false
 elif item.has("line"):
  return false
 if task_id == "reason" and not catalog._has_text(item,["explain"]):
  return false
 if task_id == "label" or key == "F062.row":
  if not catalog._has_text(item,["meaning"]):
   return false
  if task_id == "label" and ("Pretend" not in item.meaning or ("final t" in item.meaning) != item.word.ends_with("t")):
   return false
  if key == "F062.row" and not item.meaning.ends_with("go" if index in [0,3] else "cow"):
   return false
 if task_id in ["base","suffix"]:
  var bases := ["play","stay"] if task_id == "base" else ["notice","change"]
  if item.get("base") != bases[0 if index < 2 else 1]:
   return false
 var allowed := ["word","cue","part"]
 if key in SENTENCES:
  allowed.append("line")
 if task_id == "label" or key == "F062.row":
  allowed.append("meaning")
 if task_id == "reason":
  allowed.append("explain")
 if task_id in ["base","suffix"]:
  allowed.append("base")
 return item.size() == allowed.size()

static func _valid_card(catalog: RefCounted, key: String, card: Variant) -> bool:
 if not card is Dictionary or not catalog._has_text(card,["title","watch"]) or not protects_families(catalog,card):
  return false
 if card.get("task") != FEATURES[key][0] or card.get("after") != AFTER.get(key) or card.has("after") != AFTER.has(key):
  return false
 var expected := {}
 var fields := {}
 for i in 2:
  var code: String = FEATURES[key][1][i]
  var direction: String = ["read","spell"][i]
  if code != "-":
   expected[direction] = MODES_BY_CODE[code]
   fields[direction] = FIELDS[card.task][direction]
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
   if not _valid_item(catalog,key,item,index):
    return false
   index += 1
 return true

static func index_bank(catalog: RefCounted, section: Variant) -> void:
 if not section is Dictionary or not section.get("cards") is Dictionary or not section.get("lessons") is Dictionary:
  return
 for key: String in FEATURES:
  var id := key.get_slice(".",0)
  var guide: Variant = section.lessons.get(id)
  if not catalog.lessons.has(id) or not guide is Dictionary or not catalog._has_text(guide,["title","model","together","repair","line","transfer"]):
   continue
  var card: Variant = section.cards.get(key)
  if not protects_families(catalog,guide) or not _valid_card(catalog,key,card):
   continue
  catalog.vowel_lessons[id] = guide
  catalog.vowel_cards[key] = card
  var texts := [guide.line]
  for pair: Array in card.forms.values():
   for item: Dictionary in pair:
    texts.append(item.get("line",item.word))
  for text: String in texts:
   for word: String in catalog.tokens(text):
    catalog.probe_words[word] = true

func parts(visit: Dictionary) -> Array:
 return cards[visit.key].fields[visit.direction]

func detail_options(visit: Dictionary) -> Array:
 return DETAILS.get(cards[visit.key].task,[]) if visit.direction == "read" else []

func task(visit: Dictionary) -> Dictionary:
 var prompt := super(visit)
 if visit.direction == "read" and cards[visit.key].task == "medial":
  prompt.note += " Leave written i open until a separate spelling attempt."
 if visit.kind == "label":
  prompt.ask = "Say this is a pretend sign. Show the label and ask for a possible reading."
 if visit.direction == "read" and cards[visit.key].task == "reason":
  prompt.note += " After reading, ask what helped. Accept pointing. Give explanations after both turns."
 return prompt

func _changed(visit: Dictionary, labels: Array, changed: int) -> String:
 if labels[changed].begins_with("Other "):
  return "Check the surrounding letters separately"
 if cards[visit.key].task == "soft" and changed != 0:
  return "Check the vowel separately"
 return super(visit,labels,changed)

func _independent_reading(previous: Dictionary, required: String) -> bool:
 if previous.key != required or previous.direction != "read" or not previous.fresh:
  return false
 for row: Dictionary in previous.rows:
  if row.get("mark") != "ok" or row.get("replay",true) or row.get("parts",[]).size() != parts(previous).size():
   return false
  if not row.parts.all(func(part: String) -> bool: return part == "Observed"):
   return false
 return true

func reading_source(key: String, external := false) -> String:
 if not AFTER.has(key):
  return ""
 var required: String = AFTER[key]
 for previous: Dictionary in visits:
  if _independent_reading(previous,required):
   return "%s · reading visit %d" % [required,previous.id]
 return required + " · helper confirmed earlier record" if external else ""

func source_valid(visit: Dictionary) -> bool:
 if not AFTER.has(visit.key):
  return true
 var required: String = AFTER[visit.key]
 var source: String = visit.get("source","")
 if source == required + " · helper confirmed earlier record":
  return true
 for previous: Dictionary in visits:
  if previous.id >= visit.id:
   break
  if source == "%s · reading visit %d" % [required,previous.id]:
   return _independent_reading(previous,required)
 return false

func outcome(visit: Dictionary, exposures: Dictionary) -> String:
 if not source_valid(visit):
  return "Rehearsal only"
 return super(visit,exposures)

func _restore_details(visit: Dictionary, saved: Dictionary) -> bool:
 if not super(visit,saved):
  return false
 if AFTER.has(visit.key) and saved.get("source") is String:
  visit.source = saved.source
  if not source_valid(visit):
   visit.erase("source")
 return true
