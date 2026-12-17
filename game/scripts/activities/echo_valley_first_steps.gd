extends "res://scripts/activities/echo_valley_pair_visits.gd"
## One saved visit per letter action or first-word pair.
const ACTIONS := {"sound":"Give the sound", "listen":"Choose by sound", "find":"Find by name",
 "pair":"Match cases", "name":"Name the letter", "form":"Form from memory", "segment":"Separate final sounds"}
const SOUND_FOILS := {"c":"to","k":"th","g":"bd","j":"ti","z":"mt","s":"mt"}
const SEVEN := ["m","a","s","t","i","p","n"]
const VOWELS := {"F002":"a","F003":"i","F004":"o","F005":"u","F006":"e"}

var letters: Dictionary
var words: Dictionary
var histories := {"read":[],"spell":[]}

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

func _revision(key: String) -> String:
 var source: Variant = letters.get(key,words.get(key))
 return JSON.stringify(source).sha256_text() if source != null else ""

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

func snapshot() -> Dictionary:
 var value := super()
 value.histories = histories
 return value

func _history(value: Variant) -> Array:
 var valid := []
 if value is Array:
  for ch: Variant in value:
   if ch is String and (ch == "qu" or (_lowercase(ch) and ch.length() == 1 and ch != "q")) and ch not in valid:
    valid.append(ch)
 return valid

func restore(value: Variant, exposures: Dictionary) -> void:
 histories = {"read":[],"spell":[]}
 super(value,exposures)
 if value is Dictionary and value.get("histories") is Dictionary:
  for direction: String in DIRECTIONS:
   histories[direction] = _history(value.histories.get(direction))

func _restore_details(visit: Dictionary, saved: Dictionary) -> bool:
 var key: String = visit.key
 var rows: Array = saved.rows
 if letters.has(key):
  if rows.size() != 1 or visit.turn != 0 or not saved.get("action") is String or not saved.get("casing") is String or (
   letter_task(key,saved.form,saved.action,saved.casing).is_empty()):
   return false
  visit.merge({"action":saved.action,"casing":saved.casing})
 elif words.has(key) and saved.get("direction") in DIRECTIONS:
  var items := pair(key,saved.form,saved.direction)
  if rows.size() != 2 or not saved.get("pair") is Array or saved.pair != items:
   return false
  var known := _history(saved.get("history"))
  var gaps := missing(key,items,known)
  var seen := items.filter(func(word: String) -> bool: return saved.get("seen") is Array and word in saved.seen)
  var fresh: bool = saved.get("fresh") is bool and saved.fresh and gaps.is_empty() and seen.is_empty() and (
   saved.get("history") is Array and known == saved.history and saved.get("seen") is Array and seen == saved.seen)
  visit.merge({"direction":saved.direction,"pair":items,"history":known,"missing":gaps,"seen":seen,"fresh":fresh})
 else:
  return false
 return true
