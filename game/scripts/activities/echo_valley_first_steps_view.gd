extends RefCounted
## Only the helper can advance a visit or record a response. Learner cards
## contain the exact print for one turn and return through a neutral cover.
const Steps = preload("res://scripts/activities/echo_valley_first_steps.gd")
const TITLE := "Letters and first words"

var panel: Control
var steps: Steps:
 get: return panel.journal.course.first_steps
var form := "A"
var direction := "read"
var visit := {}
var return_from_model: Callable

func _begin(screen: String, title: String, back_label := TITLE) -> void:
 panel._begin_screen("course_first_" + screen, title)
 panel.back_button.text = back_label

func _label(text: String, size := 19) -> Label:
 return panel._label(panel.body,text,size)

func _button(title: String, action: Callable) -> Button:
 return panel._button(panel.body,title,action)

func _save() -> bool:
 if panel.journal.save() == OK:
  return true
 panel.footer.text = "Could not save. Keep the screen private and try again."
 return false

func back() -> void:
 match panel.mode:
  "course_first_board": _cover()
  "course_first_helper": _pause()
  "course_first_menu", "course_first_cover", "course_first_entry": panel.course_view.show_home()
  "course_first_choices", "course_first_plan": panel.course_view._show_plan()
  "course_first_record": _history()
  "course_first_model": return_from_model.call()
  _: _menu()

func enter() -> void:
 form = "A"
 direction = "read"
 visit = {}
 _begin("entry", TITLE, "Word Study Course")
 _label("Hand the screen to the helper.", 22)
 _button("Open with helper", _menu).grab_focus()

func _menu() -> void:
 _begin("menu", TITLE + " · Form " + form, "Word Study Course")
 _label("Private · Choose one action or a short pair. Try a word first with an experienced reader. Pause at any time. No score or automatic placement.")
 var first: Button
 for i in range(steps.visits.size() - 1, -1, -1):
  var previous: Dictionary = steps.visits[i]
  if not Steps.complete(previous):
   first = _button("Resume visit %d · %s · Form %s" % [previous.id,previous.key,previous.form], _record.bind(previous))
   break
 if not steps.visits.is_empty():
  _button("Visit notes and corrections", _history)
 if not steps.unavailable.is_empty():
  _label("Saved visits using an unavailable card version · %d. Those records are preserved without new advice." % steps.unavailable.size())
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

func _other() -> String:
 return "B" if form == "A" else "A"

func _switch_form() -> void:
 form = _other()
 _menu()

func _switch_direction() -> void:
 direction = "spell" if direction == "read" else "read"
 _menu()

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

func _other_preview(key: String) -> void:
 form = _other()
 _preview(key)

func _start_words(key: String, confirmed: bool) -> void:
 var next := steps.start_words(key,form,direction,confirmed,panel.journal.course.exposures)
 if next.is_empty():
  _preview(key)
  return
 _start(next)

func _start(next: Dictionary) -> void:
 if next.is_empty():
  return
 if not _save():
  steps.visits.pop_back()
  return
 visit = next
 _helper()

func _helper() -> void:
 var row: Dictionary = visit.rows[visit.turn]
 var task := steps.task(visit)
 var correcting := row.has("mark")
 if visit.get("direction") == "spell" and not row.get("opened",false):
  if not _save_presentation():
   _record(visit)
   panel.footer.text = "Could not save. Resume the dictation after checking storage."
   return
 _begin("helper","%s · Form %s · %s" % [visit.key,visit.form,task.title],"Save and pause")
 _label("Private · " + steps.title(visit.key),21)
 var focus: Control
 if correcting:
  _label("Correct this record only. The original turn counts once. Current observation · " + Steps.MARKS[row.mark])
 else:
  _label(task.ask,23)
  if visit.get("direction") == "read":
   _label("Helper word · " + visit.pair[visit.turn])
  if not task.board.is_empty():
   focus = _button("Show learner card", _board)
  else:
   _label("Keep this screen out of view. Use a blank surface or the learner’s usual response method.")
   focus = _button("Cover screen", _cover)
 _label(task.note)
 if _outcome() == "Rehearsal only":
  _label("Rehearsal only · Check history, familiarity and prior exposure.")
 _label("Record the first attempt. Use With support after giving a clue. Keep access and language differences open. Give the model after checking.",17)
 _label("First response and any cue · omit personal details")
 var entry := LineEdit.new()
 entry.name = "FirstResponse"
 entry.max_length = Steps.TEXT_LIMIT
 entry.accessibility_name = "First response and any cue"
 entry.custom_minimum_size.y = 44
 entry.text = steps.note(visit,visit.turn)
 panel.body.add_child(entry)
 _label("Response mode")
 var picker := OptionButton.new()
 picker.name = "FirstMode"
 picker.accessibility_name = "Response mode"
 picker.custom_minimum_size.y = 44
 for option: String in Steps.MODES:
  picker.add_item(option)
 picker.select(Steps.MODES.find(row.get("mode","Open")))
 panel.body.add_child(picker)
 _label("Typed text stays in this session unless saved explicitly. Clear it and save again to remove stored text. Response mode and marks save with the visit.",17)
 _button("Save private text for this turn", _save_text)
 _label("Correct observation" if correcting else "Record one observation",22)
 for mark: String in Steps.MARKS:
  if mark != "unfamiliar" or visit.has("direction"):
   _button(Steps.MARKS[mark], _mark.bind(mark))
 _button("Save and pause", _pause)
 (focus if focus != null else entry).grab_focus()

func _collect() -> void:
 var mode: OptionButton = panel.body.get_node("FirstMode")
 steps.edit(visit,panel.body.get_node("FirstResponse").text,mode.get_item_text(mode.selected))

func _save_text() -> void:
 _collect()
 var previous: Dictionary = visit.rows[visit.turn].duplicate()
 steps.copy_text(visit)
 if _save():
  panel.footer.text = "Private response updated on this device."
 else:
  visit.rows[visit.turn] = previous

func _pause() -> void:
 _collect()
 if _save():
  _menu()

func _mark(mark: String) -> void:
 _collect()
 if _save_presentation(mark):
  _record(visit)

func _save_presentation(mark := "") -> bool:
 # A failed write keeps the learner card closed. Restore the same exposure
 # state so a retry cannot invalidate an unused word or a concurrent check.
 var state = panel.journal.course
 var previous: Dictionary = visit.rows[visit.turn].duplicate()
 var word: String = visit.pair[visit.turn] if visit.has("direction") else ""
 var seen: bool = state.exposures.has(word)
 var recall: Variant = state.recall_exposure_days.get(word)
 var shown: Dictionary = state.draft.get("shown",{}).duplicate()
 steps.present(visit,state)
 if not mark.is_empty():
  visit.rows[visit.turn].mark = mark
 if _save():
  return true
 visit.rows[visit.turn] = previous
 if not seen:
  state.exposures.erase(word)
 if recall != null:
  state.recall_exposure_days[word] = recall
 else:
  state.recall_exposure_days.erase(word)
 if state.draft.has("shown"):
  state.draft.shown = shown
 return false

func _board() -> void:
 _collect()
 var text: String = steps.task(visit).board
 if text.is_empty():
  return
 if not _save_presentation():
  return
 _begin("board","Your turn","Back to helper")
 var card := _label(text,54)
 card.name = "FirstCard"
 card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 card.text_direction = Control.TEXT_DIRECTION_LTR
 card.autowrap_mode = TextServer.AUTOWRAP_OFF
 _button("Back to helper", _cover).grab_focus()

func _cover() -> void:
 if panel.mode == "course_first_helper":
  _collect()
  if not _save():
   return
 _begin("cover","Pause here","Word Study Course")
 _label("Hand the screen to the helper.",22)
 _button("Resume with helper", _helper).grab_focus()

func _history() -> void:
 _begin("history","Private visit notes")
 var first: Button
 for i in range(steps.visits.size() - 1, -1, -1):
  var previous: Dictionary = steps.visits[i]
  var name: String = Steps.DIRECTIONS[previous.direction] if previous.has("direction") else steps.task(previous).title
  var button := _button("%s · %s · %s · %s · #%d" % [previous.day,previous.key,previous.form,name,previous.id], _record.bind(previous))
  if first == null:
   first = button
 if first != null:
  first.grab_focus()

func _outcome() -> String:
 return steps.outcome(visit,panel.journal.course.exposures)

func _record(previous: Dictionary) -> void:
 visit = previous
 form = visit.form
 direction = visit.get("direction",direction)
 _begin("record", "Private visit %d · Form %s" % [visit.id,form], "Visit notes")
 _label(visit.day + " · " + steps.title(visit.key),22)
 _label(_outcome(),23)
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
 var next: Button
 for i in visit.rows.size():
  var row: Dictionary = visit.rows[i]
  var heading := "Response"
  if visit.has("direction"):
   heading = "Turn %d · %s" % [i + 1, visit.pair[i] if row.get("opened",false) else "Not presented"]
  _label(heading + (" · Prior exposure" if row.get("replay",false) else ""),21)
  _label(Steps.MARKS.get(row.get("mark"),"Open") + " · " + row.get("mode","Open"))
  var response := steps.note(visit,i)
  if not response.is_empty():
   _label("First response · " + response)
  if row.has("mark"):
   _button("Correct turn %d" % [i + 1], _turn.bind(i))
  elif i == 0 or visit.rows[0].has("mark"):
   next = _button("Continue turn %d" % [i + 1], _turn.bind(i))
 var finish := _button("Pause or finish", _menu)
 if Steps.complete(visit):
  _teaching(visit.key,_record.bind(visit))
 (next if next != null else finish).grab_focus()

func _turn(index: int) -> void:
 if index > 0 and not visit.rows[0].has("mark"):
  return
 visit.turn = index
 _helper()

func _teaching(key: String, refresh: Callable) -> void:
 _label("After checking · Opening these examples records possible exposure.",18)
 _button("Model and practice", _model.bind(key, refresh))
 _choice(key,refresh)

func _choice(key: String, refresh: Callable) -> void:
 _button("Remove practice choice" if key in steps.choices else "Choose this practice", _toggle.bind(key,refresh))

func _toggle(key: String, refresh: Callable) -> void:
 var previous := steps.choices.duplicate()
 if key in steps.choices:
  steps.choices.erase(key)
 else:
  steps.choices.append(key)
 if _save():
  refresh.call()
 else:
  steps.choices = previous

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

func show_choices() -> void:
 _begin("plan",TITLE,"My Course Plan")
 _label("Hand the screen to the helper.",22)
 _button("Open chosen practice",_choices).grab_focus()

func _choices() -> void:
 _begin("choices","Chosen letter and word practice","My Course Plan")
 _label("Reserve unused words before opening examples. Opening an example records possible exposure.")
 for key: String in steps.choices:
  _button(steps.title(key),_model.bind(key,_choices))
  _choice(key,_choices)
 if steps.choices.is_empty():
  _label("Choose practice from Letters and first words.")
 panel.back_button.grab_focus()
