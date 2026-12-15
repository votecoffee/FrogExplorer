extends RefCounted
## A short, optional sample. Use the helper's latest marks on one form.
const Bank = preload("res://scripts/activities/echo_valley_bee_bank.gd")
const SOURCE := "res://data/echo_course/spelling_starts.json"

var panel: Control
var catalog := {}
var route := {}
var form := "a"

static func action(counts: Dictionary) -> String:
 if counts.miss:
  if counts.focus:
   return "mixed"
  if counts.miss >= 2:
   return "repeat"
  return "again" if counts.untried else "mixed"
 if counts.part:
  return "part"
 if counts.help:
  return "help"
 if counts.whole:
  return "whole"
 return "skip" if counts.skip else "open"

func _text(row: Variant, fields: Array) -> bool:
 if not row is Dictionary:
  return false
 for field: String in fields:
  if not row.get(field) is String or row[field].strip_edges().is_empty():
   return false
 return true

func _valid(data: Variant) -> bool:
 if not data is Dictionary or not data.get("actions") is Dictionary:
  return false
 for code: String in ["open", "again", "repeat", "mixed", "part", "help", "whole", "skip"]:
  if not _text(data.actions.get(code), ["title", "note"]):
   return false
 var levels: Dictionary = panel.journal.bee_bank.levels
 var cards: Dictionary = panel.spelling_bee.checks.book.cards
 if not data.get("play") is Array or data.play.size() != 4 or not data.get("settings") is Array or data.settings.size() != 5:
  return false
 if not data.get("levels") is Array or data.levels.size() != levels.size():
  return false
 for play: Variant in data.play:
  if not _text(play, ["title", "invite", "later"]):
   return false
 var routes: Array = data.settings + data.levels
 for i in routes.size():
  var row: Variant = routes[i]
  if not _text(row, ["id", "coach"]) or not row.get("patterns") is Array or row.patterns.is_empty():
   return false
  var level: int = i - data.settings.size()
  if level < 0:
   if not _text(row, ["band", "title"]):
    return false
  elif row.id != levels.keys()[level] or row.patterns.size() != levels[row.id].skills.size():
   return false
  var seen := {}
  for j in row.patterns.size():
   var key: Variant = row.patterns[j]
   if not key is String or not cards.has(key) or seen.has(key):
    return false
   seen[key] = true
   if level >= 0 and cards[key].lesson.row.skill != levels[row.id].skills[j].id:
    return false
 return true

func open(host: Control) -> void:
 panel = host
 if catalog.is_empty():
  var file := FileAccess.open(SOURCE, FileAccess.READ)
  var data: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
  if not _valid(data):
   panel.footer.text = "Starting guide unavailable. Choose a level or skill to open pattern checks."
   return
  catalog = data
 _menu()

func _cover(text: String) -> String:
 return Bank.cover_spellings(text, panel.spelling_bee.lessons._pending())

func _menu() -> void:
 panel._begin_screen("bee_results", "Find a starting point")
 panel.back_button.text = "Spelling Bee"
 panel._label(panel.body, "For a helper · Keep the screen facing you. Choose a familiar setting or browse by skill. Grade bands are suggestions.", 20)
 panel._label(panel.body, "Try one or two activities. Offer a break after two difficulties or whenever requested. These choices leave placement and scores unchanged.", 18)
 var first: Button = panel._button(panel.body, "Preschool · Story and sound play", _play)
 for item: Dictionary in catalog.settings:
  panel._button(panel.body, _cover(item.band + " · " + item.title), _choose.bind(item))
 panel._button(panel.body, "Browse all levels by skill", _levels)
 first.grab_focus()

func _play(index := 0) -> void:
 panel._begin_screen("bee_start_play", "Story and sound play  /  %d of 4" % (index + 1))
 panel.back_button.text = "Starting guide"
 panel._label(panel.body, "Choose one invitation. Accept gestures or a familiar language. No writing or scoring needed.", 19)
 var item: Dictionary = catalog.play[index]
 panel._label(panel.body, _cover(item.title), 21, panel.GOLD)
 panel._label(panel.body, _cover(item.invite), 19)
 panel._label(panel.body, _cover("Another day · " + item.later), 18, panel.MINT)
 var row: HBoxContainer = panel._row(panel.body)
 panel._button(row, "Next activity", _play.bind((index + 1) % catalog.play.size())).grab_focus()
 panel._button(row, "Previous activity", _play.bind(posmod(index - 1, catalog.play.size())))
 panel._button(panel.body, "Return to starting guide", _menu)

func _levels() -> void:
 panel._begin_screen("bee_start_levels", "Browse by skill")
 panel.back_button.text = "Starting guide"
 panel._label(panel.body, "Each level offers one starting pattern per skill. Choose just one or two.")
 var first: Button
 for item: Dictionary in catalog.levels:
  var level: Dictionary = panel.journal.bee_bank.levels[item.id]
  var button: Button = panel._button(panel.body, _cover(level.title + " · " + level.band), _choose.bind(item))
  if first == null or item == route:
   first = button
 _focus(first)

func _focus(button: Button) -> void:
 button.grab_focus()
 # Wait for the list layout and the screen's initial scroll reset. Rapid
 # navigation can replace the entire list before the next frame.
 await panel.get_tree().process_frame
 if is_instance_valid(button) and button.is_inside_tree() and button.has_focus():
  var scroll := panel.body.get_parent() as ScrollContainer
  scroll.ensure_control_visible(button)

func _choose(item: Dictionary) -> void:
 route = item
 form = "a"
 show_route()

func _switch() -> void:
 form = "b" if form == "a" else "a"
 show_route()

func show_route() -> void:
 var helper = panel.spelling_bee.checks
 var info: Dictionary = route if route.has("band") else panel.journal.bee_bank.levels[route.id]
 panel._begin_screen("bee_start_guide", _cover(info.title) + "  /  Check " + form.to_upper())
 panel.back_button.text = "Starting guide" if route.has("band") else "Browse by skill"
 panel._label(panel.body, _cover(route.coach), 20)
 panel._label(panel.body, "Try one word. Suggestions use this form only. Keep the other form for another day.", 18)
 var first: Button
 for key: String in route.patterns:
  var entry: Dictionary = helper.book.cards[key]
  var counts: Dictionary = helper.book.report(entry[form])
  var caption: String = helper._caption(entry) + " · " + catalog.actions[action(counts)].title
  var button: Button = panel._button(panel.body, caption, helper.start_card.bind(entry))
  if first == null or entry == helper.card:
   first = button
 panel._button(panel.body, "Switch to check " + ("B" if form == "a" else "A"), _switch)
 _focus(first)

func back() -> void:
 if panel.mode == "bee_start_guide" and not route.has("band"):
  _levels()
 else:
  _menu()
