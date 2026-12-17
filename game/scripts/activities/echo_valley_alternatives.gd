extends "res://scripts/activities/echo_valley_vowel_features.gd"
## Alternating vowels and r. Related words affect familiarity in either
## direction. Only the actual print or dictation enters the exposure log.
const DETAILS := {
 "position":["Team position","Inside the base","End of the base","Pointed without naming","Unclear"],
 "sense":["Meaning selected","A movement","A knot","Other meaning","Unclear"],
 "tense":["Time selected","Present routine","Completed event","Other time","Unclear"],
 "stress":["Stronger beat","First beat","Second beat","Local variant","Unclear"],
 "grammar":["Role selected","A description","An action","Other role","Unclear"],
 "variant":["Local vowel","As expected locally","Another familiar vowel","Unfamiliar word","Unclear"],
}
const BASE_OPTIONS := ["Open","Base retained","Base changed","With support","Unclear","Skipped"]
const FIELDS := {
 "team":{"read":["Vowel sound","Other sounds"],"spell":["Vowel spelling","Other letters"]},
 "edge":{"read":["Vowel sound","Final consonant"],"spell":["Vowel spelling","Consonant and final e"]},
 "retained":{"read":["Base vowel","Ending"],"spell":["Base spelling","Ending"]},
 "position":{"read":["Vowel sound","Position identified"]},
 "choice":{"spell":["Spelling choice","Other letters"]},
 "sense":{"read":["Vowel in context","Meaning"]},
 "tense":{"read":["Vowel in context","Time identified"]},
 "rhotic":{"read":["Local vowel","Other sounds"],"spell":["Vowel letter","Written r","Other letters"]},
 "stress":{"read":["Stress","Ending as spoken"],"spell":["Letters before er","Ending er"]},
 "grammar":{"read":["Stress in context","Meaning"]},
 "family":{"read":["Local vowel","Other sounds"],"spell":["Vowel spelling","Other letters"]},
}
# Task, reading/spelling policies, then A1 A2 B1 B2. Brackets are private.
const FEATURES := {
 "F069.inside":["team","pw","b[oi]l f[oi]l j[oi]n c[oi]l"],
 "F069.end":["edge","ww","v[oi]ce n[oi]se p[oi]se ch[oi]ce"],
 "F069.frame":["team","ww","p[oi]nt sp[oi]l j[oi]nt m[oi]st"],
 "F070.final":["team","pw","b[oy] j[oy] c[oy] s[oy]"],
 "F070.more":["team","ww","enj[oy] ann[oy] empl[oy] destr[oy]"],
 "F070.retained":["retained","cc","t[oy]s enj[oy]ing ann[oy]ed b[oy]s"],
 "F070.place":["position","c-","c[oi]n t[oy] dec[oy] [oi]l"],
 "F070.choice":["choice","-c","s[oi]l pl[oy] conv[oy] av[oi]d"],
 "F071.inside":["team","pw","[ou]t l[ou]d p[ou]t sh[ou]t"],
 "F071.ends":["team","pw","c[ou]nt s[ou]nd f[ou]nd r[ou]nd"],
 "F071.other":["team","ww","s[ou]p gr[ou]p y[ou]th y[ou]"],
 "F071.choice":["choice","-c","m[ou]th d[ow]n cr[ow]n sc[ou]t"],
 "F072.one":["team","pw","c[ow] n[ow] h[ow] v[ow]"],
 "F072.longer":["team","ww","t[ow]nship br[ow]nie c[ow]bell p[ow]der"],
 "F072.compare":["team","c-","sn[ow] br[ow]n cl[ow]n gr[ow]"],
 "F072.bow":["sense","x-","b[ow] b[ow] b[ow] b[ow]"],
 "F076.short":["team","pw","h[ea]d d[ea]d d[ea]f m[ea]nt"],
 "F076.longer":["team","ww","r[ea]dy st[ea]dy f[ea]ther w[ea]ther"],
 "F076.compare":["team","c-","br[ea]d b[ea]d ch[ea]p br[ea]th"],
 "F076.read":["tense","x-","r[ea]d r[ea]d r[ea]d r[ea]d"],
 "F078.simple":["rhotic","ww","p[ar]k c[ar]d b[ar]k d[ar]k"],
 "F078.switch":["rhotic","c-","c[a]t c[ar]t h[ar]d h[a]d"],
 "F078.afterW":["rhotic","ww","w[ar]m w[ar]n w[ar]d w[ar]t"],
 "F081.strong":["rhotic","ww","f[er]n h[er] t[er]m p[er]ch"],
 "F081.final":["edge","ww","s[er]ve n[er]ve sw[er]ve cons[er]ve"],
 "F081.weak":["stress","ww","help[er] farm[er] paint[er] teach[er]"],
 "F081.perfect":["grammar","x-","p[er]fect p[er]fect p[er]fect p[er]fect"],
 "F082.simple":["rhotic","ww","b[ir]d d[ir]t f[ir]m g[ir]l"],
 "F082.cluster":["rhotic","ww","sk[ir]t tw[ir]l st[ir] sm[ir]k"],
 "F082.erIr":["choice","-c","g[er]m sh[ir]t th[ir]d v[er]b"],
 "F082.irUr":["choice","-c","f[ir]st b[ur]n c[ur]l b[ir]th"],
 "F082.urEr":["choice","-c","t[ur]n st[er]n h[er]d h[ur]t"],
 "F084.air":["family","ww","p[air] ch[air] st[air] f[air]"],
 "F084.are":["family","ww","c[are] sh[are] sc[are] b[are]"],
 "F084.ear":["family","ww","b[ear] p[ear] w[ear] sw[ear]"],
}
const CONTEXT := {
 "sense":[["dancers","ribbon","parcel","heads"],["bend","knot"],["cow","snow"]],
 "tense":[["every day","yesterday","last night","each night"],["present","completed"],["seed","bed"]],
 "grammar":[["fit","practice","design","hike"],["description","action"],["first beat","second beat"]],
}
const FAMILIES := [
 ["toy","toys"],["enjoy","enjoying"],["annoy","annoyed"],["boy","boys"],
 ["pair","pairs"],["stair","stairs"],["care","cares"],["scare","scares"],["bear","bears"],["wear","wears"],
]

static func index_bank(catalog: RefCounted, section: Variant) -> void:
 index_features(catalog,section,FEATURES,FIELDS,{},_valid_item,catalog.alternative_lessons,catalog.alternative_cards)

static func _valid_item(catalog: RefCounted, key: String, item: Dictionary, index: int) -> bool:
 var task_id: String = FEATURES[key][0]
 if task_id in CONTEXT:
  var rule: Array = CONTEXT[task_id]
  var sense := 1 if index in [1,2] else 0
  return item.size() == 5 and item.get("line") == item.cue and rule[0][index] in item.line.to_lower() and (
   catalog.tokens(item.line).count(item.word) == 1 and item.get("meaning") is String and
   rule[1][sense] in item.meaning and item.meaning.ends_with(rule[2][sense]))
 if task_id == "position":
  var answer := "At the end of the base." if item.word.ends_with("oy") else "Before the last consonant."
  return item.size() == 4 and item.get("explain") == answer
 if task_id == "retained":
  return item.size() == 4 and item.get("base") == item.part[0] + item.part[1] and [item.base,item.word] in FAMILIES
 if task_id == "family" and index % 2 == 0:
  var relative: Variant = item.get("related")
  return item.size() == 4 and relative is Dictionary and relative.size() == 2 and (
   catalog._has_text(relative,["word","cue"]) and [item.word,relative.word] in FAMILIES and
   relative.word in catalog.tokens(relative.cue))
 return item.size() == 3

func word_family(word: String) -> Array:
 for family: Array in FAMILIES:
  if word in family:
   return family
 return [word]

func detail_options(visit: Dictionary) -> Array:
 var task_id: String = cards[visit.key].task
 if task_id in ["family","rhotic"]:
  task_id = "variant"
 return DETAILS.get(task_id,[]) if visit.direction == "read" else []

func task(visit: Dictionary) -> Dictionary:
 var prompt := super(visit)
 match cards[visit.key].task:
  "position":
   prompt.note += " After reading, ask where the vowel team sits. Accept pointing."
  "rhotic":
   prompt.note += " Accept local speech. Check written r separately by dictation."
  "retained":
   prompt.note += " Wait for both attempts before comparing the base with its ending."
  "family":
   if visit.direction == "spell" and visit.turn == 0:
    prompt.note += " After this attempt you can try a related spelling before the next word."
 return prompt

func can_offer_relative(visit: Dictionary) -> bool:
 return visit.direction == "spell" and visit.turn == 0 and items(visit)[0].has("related") and (
  not visit.has("relative") and not _opened(visit.rows[1]) and _opened(visit.rows[0]) and
  visit.rows[0].get("mark") in ["ok","target","other","help","unfamiliar"])

func open_relative(visit: Dictionary, course: RefCounted) -> bool:
 if not can_offer_relative(visit):
  return false
 var word: String = items(visit)[0].related.word
 # The base has just been dictated. Only an earlier encounter with this
 # exact inflected word counts as replay for the optional observation.
 visit.relative = {"word":word,"replay":course.exposures.has(word),"base":"Open","ending":"Open"}
 course.record_exposure(word)
 return true

func _restore_details(visit: Dictionary, saved: Dictionary) -> bool:
 if not super(visit,saved):
  return false
 var relative: Variant = saved.get("relative")
 if not relative is Dictionary or visit.direction != "spell" or not items(visit)[0].has("related"):
  return true
 var word: String = items(visit)[0].related.word
 var first: Variant = saved.rows[0]
 if relative.get("word") != word or not first is Dictionary or first.get("opened") != true or first.get("mark") not in MARKS:
  return true
 visit.relative = {"word":word,"replay":not relative.get("replay") is bool or relative.replay,
  "base":relative.base if relative.get("base") in BASE_OPTIONS else "Open",
  "ending":relative.ending if relative.get("ending") in PART_OPTIONS else "Open"}
 return true

func restore(value: Variant, exposures: Dictionary) -> void:
 super(value,exposures)
 for visit: Dictionary in visits:
  if visit.has("relative"):
   exposures[visit.relative.word] = true
