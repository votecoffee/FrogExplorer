extends RefCounted
## Shared play is observational. A visit has two independent invitations.
## Only an explicit helper action copies session text into a saved row.

const OPTIONS := {
 "mode":["Open", "Speech", "Point or gaze", "Gesture or action", "Communication aid", "Mixed"],
 "help":["Open", "Without an added cue", "Repeated prompt", "Choice supplied", "Modeled together", "Unclear", "Skipped"],
}
const MATERIALS := {"page":"Two-line page", "pictures":"Picture pair", "counters":"Blank counters", "letters":"Letter practice"}
const TEXT_LIMIT := 160
const TEXT_FIELDS := ["first", "later"]
const TASKS := {
 "O01":["detail","order"], "O02":["print","start","next","return"], "O03":["two","three"],
 "O04":["joinTwo","splitTwo","joinThree","splitThree"], "O05":["choose","make"],
 "O06":["join","split","cluster"], "O07":["match","first"], "O08":["last","middle"],
 "O09":["two","three","cluster"], "O10":["two","three","cluster"],
 "O11":["add","remove"], "O12":["start","middle","end"],
}

var cards: Dictionary
var draft := {}
var visits: Array[Dictionary] = []
var choices: Array[String] = []
var _session := {}
var _next_id := 1

func _init(bank: Dictionary) -> void:
 cards = bank

static func _text(row: Variant, fields: Array) -> bool:
 return row is Dictionary and fields.all(func(field: String) -> bool:
  return row.get(field) is String and not row[field].strip_edges().is_empty())

static func valid_card(key: String, card: Variant) -> bool:
 var lesson := key.get_slice(".", 0)
 if key.count(".") != 1 or key.get_slice(".", 1) not in TASKS.get(lesson, []):
  return false
 if not _text(card, ["title","prepare","older","watch","model","together","repair","transfer"]) or not card.get("forms") is Dictionary:
  return false
 for form: String in ["A","B"]:
  var pair: Variant = card.forms.get(form)
  if not pair is Array or pair.size() != 2:
   return false
  for item: Variant in pair:
   if not _valid_item(key, lesson, item):
    return false
 return true

static func _valid_item(key: String, lesson: String, item: Variant) -> bool:
 if not _text(item, ["ask","note"]):
  return false
 if lesson == "O02":
  var lines: Variant = item.get("lines")
  return _picture(item.get("picture")) and lines is Array and lines.size() == 2 and lines.all(func(line: Variant) -> bool:
   return line is String and line.length() <= 17 and line.split(" ", false).size() == 3 and "\n" not in line and "\r" not in line)
 if key in ["O05.choose","O07.match"]:
  var pair: Variant = item.get("pictures")
  var index: Variant = item.get("match")
  return _text(item, ["anchor"]) and pair is Array and pair.size() == 2 and _picture(pair[0]) and _picture(pair[1]) and (
   pair[0].name != pair[1].name and pair[0].symbol != pair[1].symbol and (index is int or index is float)
   and (index == 0 or index == 1) and item.note.begins_with(pair[int(index)].name + "."))
 if lesson in ["O03","O04","O06","O09","O10"]:
  var units: Variant = item.get("units")
  if not units is Array or not units.all(func(unit: Variant) -> bool: return unit is String and not unit.strip_edges().is_empty()):
   return false
  var count := 2 if lesson == "O06" or key.to_lower().ends_with("two") else (4 if key.ends_with("cluster") else 3)
  if units.size() != count:
   return false
 if lesson in ["O09","O10","O11","O12"]:
  var tiles: Variant = item.get("tiles")
  if not tiles is Array or tiles.size() < 2 or tiles.size() > 4 or not tiles.all(func(tile: Variant) -> bool:
   return tile is String and tile.length() == 1 and tile >= "a" and tile <= "z"):
   return false
  var word := "".join(tiles)
  if lesson in ["O09","O10"]:
   return tiles.size() == item.units.size() and item.note.begins_with(word + " · ")
  if not _text(item, ["start"]) or not item.note.begins_with(word + "."):
   return false
  var start: String = item.start
  if lesson == "O11":
   return word == "s" + start if key == "O11.add" else start == "s" + word
  var pos: int = TASKS.O12.find(key.get_slice(".", 1))
  return start.length() == 3 and word.length() == 3 and start != word and start.erase(pos, 1) == word.erase(pos, 1) and (
   start[pos] >= "a" and start[pos] <= "z")
 return true

static func _picture(value: Variant) -> bool:
 return _text(value, ["name","symbol"]) and value.symbol.length() <= 4

static func board_for(key: String) -> String:
 if key.begins_with("O01."):
  return ""
 if key.begins_with("O02."):
  return "page"
 return "pictures" if key in ["O05.choose","O07.match"] else "counters"

static func has_letters(key: String) -> bool:
 return key.get_slice(".", 0) in ["O09","O10","O11","O12"]

func start(key: String, form: String) -> bool:
 if not draft.is_empty() or not cards.has(key) or form not in ["A","B"]:
  return false
 draft = {"id":_next_id, "day":Time.get_date_string_from_system(), "key":key, "form":form, "turn":0, "rows":[{},{}]}
 _next_id += 1
 return true

func item() -> Dictionary:
 return cards[draft.key].forms[draft.form][draft.turn]

func row() -> Dictionary:
 return draft.rows[draft.turn]

func note(visit: Dictionary, turn: int, field: String) -> String:
 var edits: Array = _session.get(visit.id, [{},{}])
 return edits[turn].get(field, visit.rows[turn].get(field, ""))

func edit_text(field: String, text: String) -> void:
 if draft.is_empty() or field not in TEXT_FIELDS:
  return
 if not _session.has(draft.id):
  _session[draft.id] = [{},{}]
 _session[draft.id][draft.turn][field] = text.left(TEXT_LIMIT)

func copy_private_text() -> void:
 for turn in 2:
  for field: String in TEXT_FIELDS:
   var text := note(draft, turn, field)
   if text.strip_edges().is_empty():
    draft.rows[turn].erase(field)
   else:
    draft.rows[turn][field] = text

func set_option(field: String, value: String) -> void:
 if draft.is_empty() or value not in OPTIONS.get(field, []):
  return
 if value == "Open":
  row().erase(field)
 else:
  row()[field] = value

func opened(material: String) -> void:
 if draft.is_empty() or not _allowed(draft.key, material):
  return
 var shown: Array = row().get("shown", [])
 if material not in shown:
  shown.append(material)
  row().shown = shown

func _allowed(key: String, material: String) -> bool:
 return not material.is_empty() and (material == board_for(key) or (material == "letters" and has_letters(key)))

func snapshot() -> Dictionary:
 return {"draft":draft,"visits":visits,"choices":choices}

func restore(value: Variant) -> void:
 draft = {}
 visits = []
 choices = []
 _session.clear()
 _next_id = 1
 if not value is Dictionary:
  return
 if value.get("choices") is Array:
  for key: Variant in value.choices:
   if key is String and cards.has(key) and key not in choices:
    choices.append(key)
 if value.get("visits") is Array:
  for saved: Variant in value.visits:
   var visit := _restore_visit(saved)
   if not visit.is_empty():
    visits.append(visit)
 draft = _restore_visit(value.get("draft"))

func _restore_visit(saved: Variant) -> Dictionary:
 if not saved is Dictionary or not cards.has(saved.get("key")) or saved.get("form") not in ["A","B"]:
  return {}
 var id: Variant = saved.get("id")
 var turn: Variant = saved.get("turn")
 var rows: Variant = saved.get("rows")
 if not (id is int or id is float) or id < _next_id or id > 2147483647 or id != int(id) or (
  not (turn is int or turn is float) or (turn != 0 and turn != 1) or not rows is Array or rows.size() != 2):
  return {}
 if not saved.get("day") is String or saved.day.length() != 10 or not saved.day.replace("-", "").is_valid_int():
  return {}
 var clean := {"id":int(id),"day":saved.day,"key":saved.key,"form":saved.form,"turn":int(turn),"rows":[{},{}]}
 for i in 2:
  if not rows[i] is Dictionary:
   continue
  var target: Dictionary = clean.rows[i]
  for field: String in OPTIONS:
   var option: Variant = rows[i].get(field)
   if option is String and option != "Open" and option in OPTIONS[field]:
    target[field] = option
  for field: String in TEXT_FIELDS:
   if rows[i].get(field) is String and not rows[i][field].strip_edges().is_empty():
    target[field] = rows[i][field].left(TEXT_LIMIT)
  if rows[i].get("shown") is Array:
   var shown := []
   for material: Variant in rows[i].shown:
    if material is String and _allowed(saved.key, material) and material not in shown:
     shown.append(material)
   if not shown.is_empty():
    target.shown = shown
 _next_id = int(id) + 1
 return clean
