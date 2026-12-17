extends RefCounted
## One saved visit per letter action or word pair. No scores or placement.
const ACTIONS := {"sound":"Give the sound", "listen":"Choose by sound", "find":"Find by name",
 "pair":"Match cases", "name":"Name the letter", "form":"Form from memory", "segment":"Separate final sounds"}
const SOUND_FOILS := {"c":"to","k":"th","g":"bd","j":"ti","z":"mt","s":"mt"}
const DIRECTIONS := {"read":"Reading","spell":"Spelling"}
const SEVEN := ["m","a","s","t","i","p","n"]
const VOWELS := {"F002":"a","F003":"i","F004":"o","F005":"u","F006":"e"}
const MODES := ["Open","Speech","Point or gaze","Communication aid","Paper","Tiles or keyboard","Mixed"]
const MARKS := {"ok":"Observed independently","target":"Target difficulty","other":"Other feature",
 "help":"With support","access":"Access or motor barrier","unfamiliar":"Unfamiliar spoken word",
 "unclear":"Unclear or language difference","skip":"Skipped"}
const TEXT_LIMIT := 160

var letters: Dictionary
var words: Dictionary
var histories := {"read":[],"spell":[]}
var choices: Array[String] = []
var visits: Array[Dictionary] = []
var unavailable: Array[Dictionary] = []
var _session := {}
var _next_id := 1

func _init(letter_cards: Dictionary, word_cards: Dictionary) -> void:
 letters = letter_cards
 words = word_cards

static func mapping(key: String) -> String:
 return "qu" if key == "LQ" else key[1].to_lower()

static func valid_letter(key: String, card: Variant) -> bool:
 if key.length() != 2 or key[0] != "L" or key[1] < "A" or key[1] > "Z" or not card is Dictionary:
  return false
 for field: String in ["foils","model","lower","upper","apply"]:
  if not card.get(field) is String or card[field].strip_edges().is_empty():
   return false
 var ch := key[1].to_lower()
 var foils: String = card.foils
 if foils.length() != 2 or ch in foils or foils[0] == foils[1] or not _lowercase(foils):
  return false
 var anchors: Variant = card.get("anchors")
 if not anchors is Array or anchors.size() != 2 or anchors[0] == anchors[1]:
  return false
 for anchor: Variant in anchors:
  if not anchor is String or not _lowercase(anchor):
   return false
  if ch in ["o","e"]:
   if anchor.length() < 3 or anchor[1] != ch:
    return false
  elif not (anchor.ends_with("x") if ch == "x" else anchor.begins_with(mapping(key))):
   return false
 return true

static func _lowercase(text: String) -> bool:
 for ch: String in text:
  if ch < "a" or ch > "z":
   return false
 return not text.is_empty()

static func valid_word(key: String, word: String, direction: String) -> bool:
 if key == "F008":
  return word in ["quit","quip","quiz","quid"] if direction == "read" else word in ["quick","quack","quill","quilt"]
 if word.length() != 3:
  return false
 if key == "F010":
  return word[0] == "y" and word[1] in "aeiu" and word[2] in "kmnpst"
 if key == "F001":
  return word[0] in "mstpn" and word[1] in "ai" and word[2] in "mstpn"
 return VOWELS.get(key) == word[1] and word[0] in "bdfghjlmnprstvw" and word[2] in "bdfglmnprst" and word.left(2) not in ["gi","ge"]

func title(key: String) -> String:
 return key + " · " + (words[key].title if words.has(key) else key[1] + " / " + key[1].to_lower())

func letter_task(key: String, form: String, action: String, casing: String) -> Dictionary:
 if not letters.has(key) or form not in ["A","B"] or not ACTIONS.has(action) or casing not in ["lower","upper"]:
  return {}
 if action == "segment" and (key != "LX" or casing != "lower"):
  return {}
 var card: Dictionary = letters[key]
 var ch := key[1].to_lower()
 var caps := casing == "upper"
 var letter := key[1] if caps else ch
 var opposite := ch if caps else key[1]
 var tag := casing + "case"
 var index := int(form == "B")
 var anchor: String = card.anchors[index]
 var position := {"x":"last two sounds","q":"first two sounds","o":"middle vowel","e":"middle vowel"}.get(ch, "first sound") as String
 # Slot depends on the original course order, even if another card is invalid.
 var slot: int = (card.order + index + int(caps) + int(action == "pair")) % 3
 var options: Array = Array((ch + str(card.foils)).split(""))
 options.insert(slot, options.pop_front())
 var sounds: Array = ["qu","gu","pu"] if ch == "q" else Array((ch + str(SOUND_FOILS.get(ch, card.foils))).split(""))
 sounds.insert((slot + 1) % 3, sounds.pop_front())
 var choices := "   ".join(options)
 var sound_choices := "   ".join(sounds)
 var target := mapping(key)
 if caps:
  choices = choices.to_upper()
  sound_choices = sound_choices.to_upper()
  target = target.to_upper()
 var prompts := {
  "find":["Say the name of %s. Ask for the %s letter by pointing or gaze." % [ch,tag], choices,
   "Look for %s. Record how the choice was made." % letter],
  "listen":["Say %s naturally. Ask which choice shows the %s in that word. Accept pointing or gaze." % [anchor,position], sound_choices,
   "Look for %s. Keep this selection separate from producing a sound or spelling. Leave unfamiliar examples or alternatives open." % target],
  "pair":["Which letter matches the one above?", opposite + "\n" + choices,
   "Match %s to %s. A visual match alone leaves the sound open." % [opposite,letter]],
  "sound":["Ask for %s for this print." % ("the two sounds" if ch in ["q","x"] else "a sound"), target,
   "Listen for the %s in %s. Keep another valid reading open. If you give the example, record support." % [position,anchor]],
  "name":["Ask for the letter name.",letter,"Accept a familiar local name for %s. Record a sound response separately." % letter],
  "form":["Name %s and request its %s form on blank paper. Hide the model." % [ch,tag],"",
   "Describe the formation. If movement limits the response, try selection separately."],
  "segment":["Say %s. Ask for the sounds after the vowel in order. Offer two unmarked objects only after the attempt." % anchor,"",
   "Listen for /k/ then /s/. Counting alone leaves their identity open."]
 }
 var task: Array = prompts[action]
 return {"title":ACTIONS[action] + ("" if action == "segment" else " · " + tag),"ask":task[0],"board":task[1],"note":task[2]}

func pair(key: String, form: String, direction: String) -> Array:
 if not words.has(key) or form not in ["A","B"] or not DIRECTIONS.has(direction):
  return []
 var items: Array = words[key].forms[form][direction]
 return items.duplicate() if direction == "read" else items.map(func(item: Dictionary) -> String: return item.word)

func missing(key: String, items: Array, history: Array) -> Array:
 var required: Array = Array("".join(items).split(""))
 match key:
  "F001": required = SEVEN
  "F008": required = ["qu"]
  "F010": required = ["y"]
 var gaps := []
 for ch: String in required:
  if ch not in history and ch not in gaps:
   gaps.append(ch)
 return gaps

func too_soon(key: String, form: String, today: String) -> bool:
 if form == "B":
  for visit: Dictionary in visits:
   if visit.key == key and visit.form == "A":
    for row: Dictionary in visit.rows:
     if _opened(row) and row.get("day",visit.day) >= today:
      return true
 return false

static func _opened(row: Dictionary) -> bool:
 return row.get("opened", false)

func _revision(key: String) -> String:
 var source: Variant = letters.get(key,words.get(key))
 return JSON.stringify(source).sha256_text() if source != null else ""

func _new_visit(key: String, form: String) -> Dictionary:
 var visit := {"id":_next_id,"day":Time.get_date_string_from_system(),"key":key,"revision":_revision(key),
  "form":form,"turn":0,"rows":[{}]}
 visits.append(visit)
 _next_id += 1
 return visit

func start_letter(key: String, form: String, action: String, casing: String) -> Dictionary:
 if letter_task(key, form, action, casing).is_empty():
  return {}
 var visit := _new_visit(key, form)
 visit.action = action
 visit.casing = casing
 return visit

func start_words(key: String, form: String, direction: String, confirmed: bool, exposures: Dictionary) -> Dictionary:
 var items := pair(key, form, direction)
 if items.is_empty():
  return {}
 var known: Array = histories[direction].duplicate()
 var gaps := missing(key, items, known)
 var seen := items.filter(func(word: String) -> bool: return exposures.has(word))
 var early := too_soon(key, form, Time.get_date_string_from_system())
 if confirmed and (not gaps.is_empty() or not seen.is_empty() or early):
  return {}
 var visit := _new_visit(key, form)
 visit.merge({"direction":direction,"pair":items,"history":known,"missing":gaps,"seen":seen,
  "fresh":confirmed,"rows":[{},{}]}, true)
 return visit

func task(visit: Dictionary) -> Dictionary:
 if not visit.has("direction"):
  return letter_task(visit.key, visit.form, visit.action, visit.casing)
 var card: Dictionary = words[visit.key]
 var word: String = visit.pair[visit.turn]
 var reading: bool = visit.direction == "read"
 var ask := "Show just this word and ask the learner to read it."
 if not reading:
  var cue: String = card.forms[visit.form].spell[visit.turn].cue
  ask = "Say %s, then “%s”, then %s again. " % [word,cue,word]
  ask += {"F008":"Ask for the first two letters only.","F010":"Ask for the first letter only."}.get(visit.key,"Ask the learner to spell it.")
 return {"title":"%s · %d of 2" % [DIRECTIONS[visit.direction], visit.turn + 1],"ask":ask,
  "board":word if reading else "","note":card.watch}

func present(visit: Dictionary, course: RefCounted) -> void:
 var row: Dictionary = visit.rows[visit.turn]
 if _opened(row):
  return
 if visit.has("direction"):
  var word: String = visit.pair[visit.turn]
  row.replay = course.exposures.has(word)
  course.record_exposure(word)
 row.opened = true
 row.day = Time.get_date_string_from_system()

func outcome(visit: Dictionary, exposures: Dictionary) -> String:
 if not visit.has("direction"):
  return "Letter observation"
 if not visit.fresh:
  return "Rehearsal only"
 for i in 2:
  var row: Dictionary = visit.rows[i]
  if row.get("replay",false) or (not _opened(row) and exposures.has(visit.pair[i])):
   return "Rehearsal only"
 if not complete(visit):
  return "Partial visit"
 if visit.rows[0].mark == visit.rows[1].mark:
  if visit.rows[0].mark == "target":
   return "Try focused practice"
  if visit.rows[0].mark == "ok":
   return "Observed twice"
 return "Leave open"

static func complete(visit: Dictionary) -> bool:
 return visit.rows.all(func(row: Dictionary) -> bool: return row.has("mark"))

func note(visit: Dictionary, turn: int) -> String:
 return _session.get(visit.id, {}).get(turn, visit.rows[turn].get("note",""))

func edit(visit: Dictionary, text: String, mode: String) -> void:
 if not _session.has(visit.id):
  _session[visit.id] = {}
 _session[visit.id][visit.turn] = text.left(TEXT_LIMIT)
 var row: Dictionary = visit.rows[visit.turn]
 if mode in MODES and mode != "Open":
  row.mode = mode
 else:
  row.erase("mode")

func copy_text(visit: Dictionary) -> void:
 var text := note(visit, visit.turn)
 if text.strip_edges().is_empty():
  visit.rows[visit.turn].erase("note")
 else:
  visit.rows[visit.turn].note = text

func snapshot() -> Dictionary:
 var records := visits
 if not unavailable.is_empty():
  records = visits + unavailable
  records.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.id < b.id)
 return {"histories":histories,"visits":records,"choices":choices}

func _history(value: Variant) -> Array:
 var valid := []
 if value is Array:
  for ch: Variant in value:
   if ch is String and (ch == "qu" or (_lowercase(ch) and ch.length() == 1 and ch != "q")) and ch not in valid:
    valid.append(ch)
 return valid

func restore(value: Variant, exposures: Dictionary) -> void:
 histories = {"read":[],"spell":[]}
 visits = []
 unavailable = []
 choices = []
 _session.clear()
 _next_id = 1
 if not value is Dictionary:
  return
 if value.get("histories") is Dictionary:
  for direction: String in DIRECTIONS:
   histories[direction] = _history(value.histories.get(direction))
 if value.get("choices") is Array:
  for key: Variant in value.choices:
   if key is String and (letters.has(key) or words.has(key)) and key not in choices:
    choices.append(key)
 if value.get("visits") is Array:
  for saved: Variant in value.visits:
   var visit := _restore_visit(saved)
   if not visit.is_empty():
    visits.append(visit)
    _next_id = visit.id + 1
    if visit.has("direction"):
     for i in 2:
      if _opened(visit.rows[i]):
       exposures[visit.pair[i]] = true

static func _valid_day(day: Variant) -> bool:
 return day is String and day.length() == 10 and day[4] == "-" and day[7] == "-" and day.replace("-","").is_valid_int()

func _restore_visit(saved: Variant) -> Dictionary:
 if not saved is Dictionary or not saved.get("key") is String or saved.get("form") not in ["A","B"]:
  return {}
 var id: Variant = saved.get("id")
 var turn: Variant = saved.get("turn")
 var day: Variant = saved.get("day")
 var rows: Variant = saved.get("rows")
 if not (id is int or id is float) or id < _next_id or id > 2147483647 or id != int(id) or (
  not (turn is int or turn is float) or (turn != 0 and turn != 1) or not rows is Array):
  return {}
 if not _valid_day(day) or not saved.get("revision") is String or saved.revision.length() != 64:
  return {}
 var key: String = saved.key
 if saved.revision != _revision(key):
  # Keep older evidence intact, but never interpret it using a changed prompt.
  unavailable.append(saved.duplicate(true))
  _next_id = int(id) + 1
  return {}
 var visit := {"key":key,"revision":saved.revision,"form":saved.form,"id":int(id),"day":day,"turn":int(turn),"rows":[]}
 if letters.has(key):
  if rows.size() != 1 or turn != 0 or not saved.get("action") is String or not saved.get("casing") is String or (
   letter_task(key,saved.form,saved.action,saved.casing).is_empty()):
   return {}
  visit.merge({"action":saved.action,"casing":saved.casing})
 elif words.has(key) and saved.get("direction") in DIRECTIONS:
  var items := pair(key,saved.form,saved.direction)
  if rows.size() != 2 or not saved.get("pair") is Array or saved.pair != items:
   return {}
  var known := _history(saved.get("history"))
  var gaps := missing(key,items,known)
  var seen := items.filter(func(word: String) -> bool: return saved.get("seen") is Array and word in saved.seen)
  var fresh: bool = saved.get("fresh") is bool and saved.fresh and gaps.is_empty() and seen.is_empty() and (
   saved.get("history") is Array and known == saved.history and saved.get("seen") is Array and seen == saved.seen)
  visit.merge({"direction":saved.direction,"pair":items,"history":known,"missing":gaps,"seen":seen,"fresh":fresh})
 else:
  return {}
 for row: Variant in rows:
  if not row is Dictionary:
   return {}
  var clean := {}
  if row.get("opened") is bool and row.opened:
   clean.opened = true
   clean.day = row.day if _valid_day(row.get("day")) else day
   if visit.has("direction"):
    clean.replay = not row.get("replay") is bool or row.replay
   if row.get("mark") in MARKS and (visit.has("direction") or row.mark != "unfamiliar"):
    clean.mark = row.mark
  if row.get("mode") in MODES and row.mode != "Open":
   clean.mode = row.mode
  if row.get("note") is String and not row.note.strip_edges().is_empty():
   clean.note = row.note.left(TEXT_LIMIT)
  visit.rows.append(clean)
 if rows.size() == 2 and not visit.rows[0].has("mark") and (turn == 1 or not visit.rows[1].is_empty()):
  return {}
 return visit
