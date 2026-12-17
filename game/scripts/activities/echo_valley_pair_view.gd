@abstract
extends RefCounted
## Shared private screens for turn-by-turn, unscored helper visits.
const Guide = preload("res://scripts/activities/echo_valley_visit_guide.gd")
const Visits = preload("res://scripts/activities/echo_valley_pair_visits.gd")

var panel: Control
var section: String
var caption: String
var prefix: String
var plan_heading: String
var records: Visits:
 get: return panel.journal.course[section]
var form := "A"
var direction := "read"
var visit := {}
var return_from_model: Callable

@abstract func _menu() -> void
@abstract func _preview(key: String) -> void
@abstract func _summary() -> void
@abstract func _model(key: String, refresh: Callable) -> void

func _begin(screen: String, title: String, back_label := "") -> void:
 panel._begin_screen(prefix + screen, title)
 panel.back_button.text = caption if back_label.is_empty() else back_label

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
 match panel.mode.trim_prefix(prefix):
  "board": _cover()
  "helper": _pause()
  "menu", "cover", "entry": panel.course_view.show_home()
  "choices", "plan": panel.course_view._show_plan()
  "record": _history()
  "model": return_from_model.call()
  _: _menu()

func enter() -> void:
 form = "A"
 direction = "read"
 visit = {}
 _begin("entry", caption, "Word Study Course")
 _label("Hand the screen to the helper.", 22)
 _button("Open with helper", _menu).grab_focus()

func _resume_button() -> Button:
 var first: Button
 for i in range(records.visits.size() - 1, -1, -1):
  var previous: Dictionary = records.visits[i]
  if not Visits.complete(previous):
   first = _button("Resume visit %d · %s · Form %s" % [previous.id,previous.key,previous.form], _record.bind(previous))
   break
 if not records.visits.is_empty():
  _button("Visit notes and corrections", _history)
 if not records.unavailable.is_empty():
  _label("Saved visits using an unavailable card version · %d. Those records are preserved without new advice." % records.unavailable.size())
 return first

func _other() -> String:
 return "B" if form == "A" else "A"

func _switch_form() -> void:
 form = _other()
 _menu()

func _switch_direction() -> void:
 direction = "spell" if direction == "read" else "read"
 _menu()

func _other_preview(key: String) -> void:
 form = _other()
 _preview(key)

func _start_words(key: String, confirmed: bool) -> void:
 var next := records.start_words(key,form,direction,confirmed,panel.journal.course.exposures)
 if next.is_empty():
  _preview(key)
  return
 _start(next)

func _start(next: Dictionary) -> void:
 if next.is_empty():
  return
 if not _save():
  records.visits.pop_back()
  return
 visit = next
 _helper()

func _helper() -> void:
 if not records.can_turn(visit,visit.turn):
  return
 var row: Dictionary = visit.rows[visit.turn]
 var task := records.task(visit)
 var correcting := row.has("mark")
 if visit.get("direction") == "spell" and not row.get("opened",false):
  if not _save_presentation():
   _record(visit)
   panel.footer.text = "Could not save. Resume the dictation after checking storage."
   return
 _begin("helper","%s · Form %s · %s" % [visit.key,visit.form,task.title],"Save and pause")
 _label("Private · " + records.title(visit.key),21)
 var focus: Control
 if correcting:
  _label("Correct this record only. The original turn counts once. Current observation · " + Visits.MARKS[row.mark])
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
 entry.max_length = Visits.TEXT_LIMIT
 entry.accessibility_name = "First response and any cue"
 entry.custom_minimum_size.y = 44
 entry.text = records.note(visit,visit.turn)
 panel.body.add_child(entry)
 _label("Response mode")
 var picker := OptionButton.new()
 picker.name = "FirstMode"
 picker.accessibility_name = "Response mode"
 picker.custom_minimum_size.y = 44
 for option: String in Visits.MODES:
  picker.add_item(option)
 picker.select(Visits.MODES.find(row.get("mode","Open")))
 panel.body.add_child(picker)
 var parts := records.parts(visit)
 if not parts.is_empty():
  _label("For each part, choose Observed if preserved or Changed if different. Leave uncertain parts open. Then mark the whole attempt.",17)
 for i in parts.size():
  _label(parts[i])
  var part := OptionButton.new()
  part.name = "Part%d" % i
  part.accessibility_name = parts[i]
  part.custom_minimum_size.y = 44
  for option: String in Visits.PART_OPTIONS:
   part.add_item(option)
  part.select(Visits.PART_OPTIONS.find(row.parts[i]) if row.has("parts") else 0)
  panel.body.add_child(part)
 var fields := records.row_options(visit)
 for field: String in fields:
  _observation_picker(field.capitalize(),fields[field],row.get(field,"Open"))
 _label("Typed text stays in this session unless saved explicitly. Clear it and save again to remove stored text. Response mode and observations save with the visit.",17)
 _button("Save private text for this turn", _save_text)
 _label("Correct observation" if correcting else "Record one observation",22)
 for mark: String in Visits.MARKS:
  if mark != "unfamiliar" or records.allow_unfamiliar(visit):
   _button(Visits.MARKS[mark], _mark.bind(mark))
 _button("Save and pause", _pause)
 (focus if focus != null else entry).grab_focus()

func _observation_picker(control_name: String, options: Array, selected: String) -> OptionButton:
 _label(options[0] + " · separate observation")
 var picker := OptionButton.new()
 picker.name = control_name
 picker.accessibility_name = options[0]
 picker.custom_minimum_size.y = 44
 picker.add_item("Open")
 for option: String in options.slice(1):
  picker.add_item(option)
 picker.select(maxi(0,options.find(selected)))
 panel.body.add_child(picker)
 return picker

func _read_observation(control_name: String, field: String, row: Dictionary) -> void:
 var picker: OptionButton = panel.body.get_node(control_name)
 if picker.selected == 0:
  row.erase(field)
 else:
  row[field] = picker.get_item_text(picker.selected)

func _collect() -> void:
 var mode: OptionButton = panel.body.get_node("FirstMode")
 records.edit(visit,panel.body.get_node("FirstResponse").text,mode.get_item_text(mode.selected))
 for field: String in records.row_options(visit):
  _read_observation(field.capitalize(),field,visit.rows[visit.turn])
 var observed := []
 for i in records.parts(visit).size():
  var part: OptionButton = panel.body.get_node("Part%d" % i)
  observed.append(part.get_item_text(part.selected))
 if not observed.is_empty():
  visit.rows[visit.turn].parts = observed

func _save_text() -> void:
 _collect()
 var previous: Dictionary = visit.rows[visit.turn].duplicate()
 records.copy_text(visit)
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
 if not records.can_turn(visit,visit.turn):
  return false
 # A failed write keeps the learner card closed. Restore the same exposure
 # state so a retry cannot invalidate an unused word or a concurrent check.
 var state = panel.journal.course
 var previous: Dictionary = visit.rows[visit.turn].duplicate()
 var checkpoint: Dictionary = state.print_checkpoint()
 records.present(visit,state)
 if not mark.is_empty():
  visit.rows[visit.turn].mark = mark
 if _save():
  return true
 visit.rows[visit.turn] = previous
 state.restore_print_checkpoint(checkpoint)
 return false

func _board() -> void:
 _collect()
 var text: String = records.task(visit).board
 if text.is_empty():
  return
 if not _save_presentation():
  return
 _begin("board","Your turn","Back to helper")
 _print_card(text)
 _button("Back to helper", _cover).grab_focus()

func _print_card(text: String) -> void:
 var single := section == "first_steps" or " " not in text
 var card := _label(text,54 if single else 36)
 card.name = "FirstCard"
 card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 card.text_direction = Control.TEXT_DIRECTION_LTR
 if single:
  card.autowrap_mode = TextServer.AUTOWRAP_OFF

func _cover() -> void:
 if panel.mode == prefix + "helper":
  _collect()
  if not _save():
   return
 _begin("cover","Pause here","Word Study Course")
 _label("Hand the screen to the helper.",22)
 _button("Resume with helper", _helper).grab_focus()

func _history() -> void:
 _begin("history","Private visit notes")
 var first: Button
 for i in range(records.visits.size() - 1, -1, -1):
  var previous: Dictionary = records.visits[i]
  var name: String = Visits.DIRECTIONS[previous.direction] if previous.has("direction") else records.task(previous).title
  var button := _button("%s · %s · %s · %s · #%d" % [previous.day,previous.key,previous.form,name,previous.id], _record.bind(previous))
  if first == null:
   first = button
 if first != null:
  first.grab_focus()

func _outcome() -> String:
 return records.outcome(visit,panel.journal.course.exposures)

func _prior_word(_index: int) -> String:
 return "Base encountered earlier · Whole word tracked separately"

func _record(previous: Dictionary) -> void:
 visit = previous
 form = visit.form
 direction = visit.get("direction",direction)
 _begin("record", "Private visit %d · Form %s" % [visit.id,form], "Visit notes")
 _label(visit.day + " · " + records.title(visit.key),22)
 _label(_outcome(),23)
 _summary()
 var next: Button
 for i in visit.rows.size():
  var row: Dictionary = visit.rows[i]
  var heading := "Response"
  if visit.has("direction"):
   heading = "Turn %d · %s" % [i + 1, records.stimulus(visit,i) if row.get("opened",false) else "Not presented"]
  _label(heading + (" · Prior exposure" if row.get("replay",false) else ""),21)
  _label(Visits.MARKS.get(row.get("mark"),"Open") + " · " + row.get("mode","Open"))
  if row.get("knownStem",false):
   _label(_prior_word(i))
  var parts := records.parts(visit)
  if row.has("parts"):
   for part in parts.size():
    _label(parts[part] + " · " + row.parts[part])
  var fields := records.row_options(visit)
  for field: String in fields:
   if row.has(field):
    _label(fields[field][0] + " · " + row[field])
  var response := records.note(visit,i)
  if not response.is_empty():
   _label("First response · " + response)
  if row.has("mark"):
   _button("Correct turn %d" % [i + 1], _turn.bind(i))
  elif records.can_turn(visit,i):
   next = _button("Continue turn %d" % [i + 1], _turn.bind(i))
 var advice := Guide.advice(records,visit,panel.journal.course.exposures)
 if not advice.is_empty():
  _label(advice[0],22)
  _label(advice[1])
 var finish := _button("Pause or finish", _menu)
 if Visits.complete(visit):
  _after_visit()
 (next if next != null else finish).grab_focus()

func _after_visit() -> void:
 _teaching(visit.key,_record.bind(visit))

func _turn(index: int) -> void:
 if not records.can_turn(visit,index):
  return
 visit.turn = index
 _helper()

func _teaching(key: String, refresh: Callable) -> void:
 _label("After checking · Opening these examples records possible exposure.",18)
 _button("Model and practice", _model.bind(key, refresh))
 _choice(key,refresh)

func _choice(key: String, refresh: Callable) -> void:
 _button("Remove practice choice" if key in records.choices else "Choose this practice", _toggle.bind(key,refresh))

func _toggle(key: String, refresh: Callable) -> void:
 var previous := records.choices.duplicate()
 if key in records.choices:
  records.choices.erase(key)
 else:
  records.choices.append(key)
 if _save():
  refresh.call()
 else:
  records.choices = previous

func show_choices() -> void:
 _begin("plan",caption,"My Course Plan")
 _label("Hand the screen to the helper.",22)
 _button("Open chosen practice",_choices).grab_focus()

func _choices() -> void:
 _begin("choices",plan_heading,"My Course Plan")
 _label("Reserve unused words before opening examples. Opening an example records possible exposure.")
 for key: String in records.choices:
  _button(records.title(key),_model.bind(key,_choices))
  _choice(key,_choices)
 if records.choices.is_empty():
  _label("Choose practice from " + caption + ".")
 panel.back_button.grab_focus()
