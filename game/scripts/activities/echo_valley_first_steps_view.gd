extends "res://scripts/activities/echo_valley_pair_view.gd"
const Steps = preload("res://scripts/activities/echo_valley_first_steps.gd")

var steps: Steps:
 get: return panel.journal.course.first_steps

func _init() -> void:
 section = "first_steps"
 caption = "Letters and first words"
 prefix = "course_first_"
 plan_heading = "Chosen letter and word practice"

func _menu() -> void:
 _begin("menu", caption + " · Form " + form, "Word Study Course")
 _label("Private · Choose one action or a short pair. Try a word first with an experienced reader. Pause at any time. No score or automatic placement.")
 var first := _resume_button()
 var switch := _button("Use Form " + _other(), _switch_form)
 if not steps.letters.is_empty():
  _button("One letter at a time", _alphabet)
 if not steps.words.is_empty():
  _label("Choose the direction first. Use only mappings already familiar in that direction. Reserve B for another day.", 18)
  for route: String in Steps.DIRECTIONS:
   _button(Steps.DIRECTIONS[route] + " history · " + str(steps.histories[route].size()) + " familiar", _mappings.bind(route))
  _label("%s · Form %s" % [Steps.DIRECTIONS[direction],form],22)
  _button("Switch to " + ("spelling" if direction == "read" else "reading"), _switch_direction)
  for key: String in steps.words:
   _button(steps.title(key), _preview.bind(key))
 (first if first != null else switch).grab_focus()

func _grid() -> GridContainer:
 var grid := GridContainer.new()
 grid.columns = 5
 grid.layout_direction = Control.LAYOUT_DIRECTION_LTR
 panel.body.add_child(grid)
 return grid

func _mappings(route: String) -> void:
 direction = route
 _begin("mappings", Steps.DIRECTIONS[direction] + " history")
 _label("Use prior evidence. Leave uncertain letters off. Use short vowels, hard c and g, quiet s, initial y and the pair qu. Changes affect future visits only.")
 var grid := _grid()
 for key: String in steps.letters:
  var ch := Steps.mapping(key)
  var button: Button = panel._button(grid,ch,_edit.bind(ch))
  button.name = "Mapping_" + ch
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  button.toggle_mode = true
 _refresh_mappings()
 _button("Include first seven · m a s t i p n", _edit.bind("seven"))
 _button("Include all familiar mappings", _edit.bind("all"))
 _button("Clear this list", _edit.bind("clear"))
 _button("Review " + Steps.DIRECTIONS[direction].to_lower() + " pairs", _menu)
 if grid.get_child_count() > 0:
  grid.get_child(0).grab_focus()
 else:
  panel.back_button.grab_focus()

func _refresh_mappings() -> void:
 for key: String in steps.letters:
  var ch := Steps.mapping(key)
  var known: bool = ch in steps.histories[direction]
  var button: Button = panel.body.find_child("Mapping_" + ch,true,false)
  button.set_pressed_no_signal(known)
  button.text = ch + ("  ✓" if known else "")
  button.accessibility_name = ch + (" · familiar" if known else " · open")

func _edit(value: String) -> void:
 var previous: Array = steps.histories[direction].duplicate()
 var known: Array = steps.histories[direction]
 if value == "clear":
  known.clear()
 elif value in ["seven","all"]:
  for key: String in steps.letters:
   var ch := Steps.mapping(key)
   if (value == "all" or ch in Steps.SEVEN) and ch not in known:
    known.append(ch)
 elif value in known:
  known.erase(value)
 else:
  known.append(value)
 if not _save():
  steps.histories[direction] = previous
 _refresh_mappings()

func _alphabet() -> void:
 _begin("alphabet","One letter at a time · Form " + form)
 _label("Try the sound before giving the name or example. A second case or a new anchor can repeat the same letter.")
 var grid := _grid()
 for key: String in steps.letters:
  var button: Button = panel._button(grid,key[1] + " / " + key[1].to_lower(),_letter.bind(key))
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  button.name = "Letter_" + key
 grid.get_child(0).grab_focus()

func _letter(key: String) -> void:
 _begin("letter", steps.title(key) + " · Form " + form)
 _label("Choose one task. Accept familiar pronunciations, pointing, gaze or a communication aid. Keep naming, sound, matching and handwriting separate.")
 var first: Button
 for casing: String in ["lower","upper"]:
  _label(casing.capitalize() + "case",22)
  for action: String in Steps.ACTIONS:
   if action == "segment":
    continue
   var button := _button(Steps.ACTIONS[action], _start_letter.bind(key,action,casing))
   button.name = "Task_" + action + "_" + casing
   if first == null:
    first = button
 if key == "LX":
  _button(Steps.ACTIONS.segment, _start_letter.bind(key,"segment","lower"))
 _teaching(key, _letter.bind(key))
 first.grab_focus()

func _start_letter(key: String, action: String, casing: String) -> void:
 _start(steps.start_letter(key,form,action,casing))

func _preview(key: String) -> void:
 _begin("preview", "%s · %s · Form %s" % [key,Steps.DIRECTIONS[direction],form])
 var pair := steps.pair(key,form,direction)
 var known: Array = steps.histories[direction]
 var missing := steps.missing(key,pair,known)
 var seen := pair.filter(func(word: String) -> bool: return panel.journal.course.exposures.has(word))
 var early := steps.too_soon(key,form,Time.get_date_string_from_system())
 _label(steps.words[key].title,22)
 _label(steps.words[key].watch)
 _label("Private pair · " + " / ".join(pair),23)
 _label("Confirm both words are familiar in speech and unused in print, teaching and testing. Check paper, other devices and earlier activities. If unsure, choose practice. Dictate before showing print.")
 if key == "F008":
  _label("A quip is a short witty remark. A quid can mean a British pound. Leave unfamiliar vocabulary open.")
 if form == "B":
  _label("Form A was used today or has a later date. Save B for another day." if early else "Confirm today is a later visit before using B.")
 if not missing.is_empty():
  _label("Check these mappings first · " + " ".join(missing))
 if not seen.is_empty():
  _label("Already encountered · " + " / ".join(seen))
 var fresh: Button
 if missing.is_empty() and seen.is_empty() and not early:
  fresh = _button("Later day, both unused · begin" if form == "B" else "Both unused · begin", _start_words.bind(key,true))
 var practice := _button("Practice or prior exposure", _start_words.bind(key,false))
 _button("Edit " + Steps.DIRECTIONS[direction].to_lower() + " history", _mappings.bind(direction))
 _button("Review Form " + _other(), _other_preview.bind(key))
 _teaching(key, _preview.bind(key))
 (fresh if fresh != null else practice).grab_focus()

func _summary() -> void:
 if visit.has("direction"):
  _label(Steps.DIRECTIONS[direction] + " history at start · " + (" ".join(visit.history) if not visit.history.is_empty() else "Open"))
  if not visit.missing.is_empty():
   _label("Missing at start · " + " ".join(visit.missing))
  if not visit.seen.is_empty():
   _label("Previously seen · " + " / ".join(visit.seen))
  if not visit.fresh:
   _label("Began as practice.")
  elif _outcome() == "Try focused practice":
   _label("Both attempts showed difficulty with this feature. Review the attempts, model one example and try a new one together.")
  elif _outcome() == "Observed twice":
   _label("This applies to this pair only. Try another context on a later day.")
  elif _outcome() == "Leave open":
   _label("Check the response method, language and other features before deciding what to practice.")
 else:
  _label(steps.task(visit).title)

func _model(key: String, refresh: Callable) -> void:
 return_from_model = refresh
 _begin("model", steps.title(key), "Return to helper")
 var parts: Array
 if steps.words.has(key):
  var word: Dictionary = steps.words[key]
  parts = [["Show one",word.model],["Try together",word.together],["If support helps",word.repair],
   ["Read together",word.line],["Use it",word.transfer]]
 else:
  var letter: Dictionary = steps.letters[key]
  parts = [["Listen together"," · ".join(letter.anchors)],["Show one",letter.model],
   ["Lowercase",letter.lower],["Uppercase",letter.upper],["Use it",letter.apply]]
 var examples := PackedStringArray()
 for part: Array in parts:
  _label(part[0],22)
  _label(part[1])
  examples.append(part[1])
 panel._record_course_print(" ".join(examples))
 _button("Return to helper",refresh).grab_focus()
