extends "res://scripts/activities/echo_valley_vowel_features.gd"
## Whole-word attempts, repairs and optional reading in context have
## separate observations. Only the two isolated rows affect the outcome.
const DETAILS := {
 "divide":["First grouping","Before the middle consonant","After the middle consonant","Read as a whole","Another grouping","Unclear"],
 "apart":["Vowels in speech","Separate beats","Glide or joined beats","Local variant","Unclear"],
 "single":["Second vowel","Full vowel","Reduced vowel","Syllable omitted","Local variant","Unclear"],
 "weak":["Weak ending","Full vowel","Reduced vowel","Syllable omitted","Local variant","Unclear"],
 "variant":["Local vowel","As expected locally","Another familiar vowel","Unfamiliar word","Unclear"],
}
const REPAIR := ["Second attempt","First reading held","Independent repair","Changed after a cue","Still unresolved","No second attempt"]
const REPORT_FIELDS := {
 "reading":["Target in the report","Read independently","Self-corrected","Read with help","Changed or omitted","Unclear","Skipped"],
 "meaning":["Meaning in context","Explained","Explained with help","Different meaning","Unclear","Skipped"],
}
const REPORT_WORDS := {
 "F088":{"A":"sandbank","B":"hotplate"},
 "F090":{"A":"miner","B":"nylon"},
 "F091":{"A":"recline","B":"trombone"},
 "F092":{"A":"diode","B":"reunion"},
 "F093":{"A":"fleecy","B":"squeaky"},
 "F094":{"A":"carver","B":"portal"},
 "F095":{"A":"huddle","B":"rubble"},
}
const FIELDS := {
 "compound":{"read":["First word","Second word","Join"],"spell":["First spelling","Second spelling","Join"]},
 "single":{"read":["First part","Second part","Join"],"spell":["First spelling","Second spelling","Join"]},
 "divide":{"read":["First vowel","Remaining sounds","Whole word"],"spell":["First vowel letters","Other letters"]},
 "firstE":{"read":["First vowel","Second part","Other sounds"],"spell":["First vowel and e","Second part","Other letters"]},
 "lastE":{"read":["Last vowel","First part","Other sounds"],"spell":["Last vowel and e","First part","Other letters"]},
 "apart":{"read":["Word recognized","Vowel sequence","Other sounds"],"spell":["Both vowels present","Vowel order","Other letters"]},
 "team":{"read":["Team sound","Other syllable","Other sounds"],"spell":["Team spelling","Other syllable","Other letters"]},
 "contrast":{"read":["Vowel sequence","Other syllables"],"spell":["Vowel letters","Other letters"]},
 "strong":{"read":["Strong vowel","Weak part","Other sounds"],"spell":["Vowel letter","Written r","Other letters"]},
 "weak":{"read":["Weak ending","Strong part","Other sounds"],"spell":["Vowel letter","Written r","Other letters"]},
 "beforeLe":{"read":["Vowel with r","Final consonant and le","Other sounds"],"spell":["Vowel and written r","Final consonant and le","Other letters"]},
 "ending":{"read":["Final consonant and le","Earlier vowel","Other sounds"],"spell":["Final consonant and le","Earlier vowel","Other letters"]},
 "double":{"read":["Earlier vowel","Final part"],"spell":["Earlier vowel","Consonant count","Final letters"]},
 "endingMix":{"read":["Final part","Earlier part"],"spell":["Final two letters","Other letters"]},
}
# Reviewed positions in A1, A2, B1, B2 order. Brackets stay private.
const FEATURES := {
 "F088.closed":["compound","pp","[flat]bed [hand]bell [log]jam [ink]pot"],
 "F088.final":["compound","pp","fish[bone] sun[shade] mud[slide] back[stroke]"],
 "F088.single":["single","pw","[can]did [rus]tic [fran]tic [splen]did"],
 "F090.open":["divide","cw","[lo]tus [ro]dent [ha]ven [wa]fer"],
 "F090.closed":["divide","cw","[med]ic [mim]ic [rel]ic [ton]ic"],
 "F090.switch":["divide","cw","[ra]zor [sat]in [gav]el [ti]dal"],
 "F091.early":["firstE","pp","[rose]bud [side]step [home]sick [gate]post"],
 "F091.late":["lastE","pp","ign[ite] coll[ide] conf[ide] subs[ide]"],
 "F091.other":["lastE","pp","prov[oke] disp[ose] encl[ose] dev[ote]"],
 "F092.ia":["apart","cw","b[ia]s tr[ia]d v[ia]l v[ia]duct"],
 "F092.more":["apart","cw","cam[eo] met[eo]r rod[eo] calc[iu]m"],
 "F093.ee":["team","pw","sp[ee]dy sh[ee]pish br[ee]zy st[ee]ple"],
 "F093.ea":["team","pw","b[ea]ker cr[ea]my sn[ea]ky l[ea]ky"],
 "F093.compare":["contrast","cc","w[ea]ver p[eo]ny her[oi]c st[ea]mer"],
 "F094.ar":["strong","pp","h[ar]pist b[ar]ter t[ar]dy m[ar]lin"],
 "F094.or":["strong","pp","h[or]net f[or]tress d[or]mant v[or]tex"],
 "F094.weak":["weak","pw","blend[er] pitch[er] skipp[er] glid[er]"],
 "F094.beforeLe":["beforeLe","cw","h[ur]dle g[ar]gle g[ur]gle c[ur]dle"],
 "F095.cluster":["ending","pp","crin[kle] fum[ble] dim[ple] trem[ble]"],
 "F095.double":["double","cc","br[i]dle f[i]ddle gr[i]ddle [i]dle"],
 "F095.el":["endingMix","cw","wobb[le] weas[el] bush[el] grumb[le]"],
 "F095.al":["endingMix","cw","lad[le] spin[al] flor[al] nob[le]"],
}

var _catalog: RefCounted
static var _targets := _reviewed_targets()

func _init(catalog: RefCounted) -> void:
 super(catalog.syllable_lessons,catalog.syllable_cards)
 _catalog = catalog

static func _reviewed_targets() -> Dictionary:
 var targets := {}
 for feature: Array in FEATURES.values():
  for span: String in feature[2].split(" "):
   targets[span.replace("[","").replace("]","")] = true
 for words: Dictionary in REPORT_WORDS.values():
  for word: String in words.values():
   targets[word] = true
 return targets

static func _only_target(catalog: RefCounted, text: String, target := "") -> bool:
 for word: String in catalog.tokens(text):
  if word != target and _targets.has(word):
   return false
 return true

static func _valid_item(catalog: RefCounted, _key: String, item: Dictionary, _index: int) -> bool:
 return item.size() == 3 and _only_target(catalog,item.cue,item.word)

static func _valid_report(catalog: RefCounted, text: Variant, word: String) -> bool:
 if not text is Dictionary or text.size() != 4 or not catalog._has_text(text,["word","line","question","key"]):
  return false
 if text.word != word or not text.question.ends_with("?") or text.line.count(".") < 2 or not protects_families(catalog,text):
  return false
 for symbol: String in ["[","]","<",">","/","|","*"]:
  if symbol in text.line:
   return false
 return catalog.tokens(text.line).count(word) == 1 and _only_target(catalog,text.line,word) and (
  _only_target(catalog,text.question + " " + text.key))

static func index_bank(catalog: RefCounted, section: Variant) -> void:
 if not section is Dictionary or not section.get("lessons") is Dictionary:
  return
 # Keep a faulty optional guide out of both the assessment and practice menus.
 var filtered: Dictionary = section.duplicate()
 filtered.lessons = {}
 for id: String in REPORT_WORDS:
  var guide: Variant = section.lessons.get(id)
  if guide is Dictionary and _only_target(catalog,JSON.stringify(guide)):
   filtered.lessons[id] = guide
 catalog._index_vowel_practice(filtered,"syllables")
 index_features(catalog,filtered,FEATURES,FIELDS,{},_valid_item,catalog.syllable_lessons,catalog.syllable_cards)
 if not section.get("reports") is Dictionary:
  return
 for id: String in catalog.syllable_lessons:
  var forms: Variant = section.reports.get(id)
  if not forms is Dictionary:
   continue
  for form: String in ["A","B"]:
   var text: Variant = forms.get(form)
   if not _valid_report(catalog,text,REPORT_WORDS[id][form]):
    continue
   if not catalog.syllable_reports.has(id):
    catalog.syllable_reports[id] = {}
   catalog.syllable_reports[id][form] = text
   for word: String in catalog.tokens(text.line):
    catalog.probe_words[word] = true

func detail_options(visit: Dictionary) -> Array:
 var task_id: String = cards[visit.key].task
 if task_id in ["strong","beforeLe"]:
  task_id = "variant"
 return DETAILS.get(task_id,[]) if visit.direction == "read" else []

func row_options(visit: Dictionary) -> Dictionary:
 var fields := super(visit)
 if visit.direction == "read" and cards[visit.key].task == "divide":
  fields.repair = REPAIR
 return fields

func task(visit: Dictionary) -> Dictionary:
 var prompt := super(visit)
 if visit.direction == "read":
  prompt.ask = "Show the whole word. Wait for the first attempt before offering help."
  if cards[visit.key].task == "divide":
   prompt.note += " Keep the first grouping even after a repair. Record a change after help separately."
 return prompt

func _changed(visit: Dictionary, labels: Array, changed: int) -> String:
 if visit.key.begins_with("F091.") and changed == 1:
  return "Recheck the missing part before deciding about final e"
 return super(visit,labels,changed)

func report_for(visit: Dictionary) -> Dictionary:
 if visit.get("direction") != "read" or not complete(visit):
  return {}
 var id: String = visit.key.get_slice(".",0)
 var text: Dictionary = _catalog.syllable_reports.get(id,{}).get(visit.form,{})
 if visit.has("report") and visit.report.revision != JSON.stringify(text).sha256_text():
  return {}
 return text

func begin_report(visit: Dictionary, exposures: Dictionary, outside: bool) -> Dictionary:
 var text := report_for(visit)
 if text.is_empty():
  return {}
 if visit.has("report"):
  visit.report.repeated = true
 else:
  visit.report = {"word":text.word,"revision":JSON.stringify(text).sha256_text(),
   "outside":outside,"replay":outside or exposures.has(text.word),"repeated":false}
 return text

func _restore_details(visit: Dictionary, saved: Dictionary) -> bool:
 if not super(visit,saved):
  return false
 var record: Variant = saved.get("report")
 if visit.direction != "read" or not record is Dictionary or not saved.rows.all(func(row: Variant) -> bool:
  return row is Dictionary and row.get("opened") is bool and row.opened and row.get("mark") in MARKS):
  return true
 var id: String = visit.key.get_slice(".",0)
 if record.get("word") != REPORT_WORDS[id][visit.form] or not record.get("revision") is String or record.revision.length() != 64:
  return true
 var outside: bool = record.get("outside") is bool and record.outside
 var clean := {"word":record.word,"revision":record.revision,"outside":outside,
  "replay":outside or not record.get("replay") is bool or record.replay,
  "repeated":not record.get("repeated") is bool or record.repeated}
 for field: String in REPORT_FIELDS:
  if REPORT_FIELDS[field].find(record.get(field)) > 0:
   clean[field] = record[field]
 visit.report = clean
 return true

func restore(value: Variant, exposures: Dictionary) -> void:
 super(value,exposures)
 for visit: Dictionary in visits:
  if visit.has("report"):
   exposures[visit.report.word] = true
   var text := report_for(visit)
   if not text.is_empty():
    for word: String in _catalog.tokens(text.line):
     exposures[word] = true
