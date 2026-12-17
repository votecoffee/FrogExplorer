extends RefCounted
## Short routes into the existing visits. The planner owns no player data.
const Guide = preload("res://scripts/activities/echo_valley_visit_guide.gd")
const State = preload("res://scripts/activities/echo_valley_course_state.gd")

var panel: Control
var state: State:
 get: return panel.journal.course
var form := "A"
var setting := 0
var from_plan := false

func _begin(screen: String, title: String, back_label := "First visit plan") -> void:
 panel._begin_screen("course_starter_" + screen,title)
 panel.back_button.text = back_label

func _label(text: String, size := 19) -> void:
 panel._label(panel.body,text,size)

func _button(title: String, action: Callable) -> Button:
 var button: Button = panel._button(panel.body,title,action)
 button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 return button

func back() -> void:
 match panel.mode:
  "course_starter_setting": _menu()
  "course_starter_review":
   if from_plan:
    panel.course_view._show_plan()
   else:
    _menu()
  _:
   if from_plan:
    panel.course_view._show_plan()
   else:
    panel.course_view.show_home()

func enter(review := false) -> void:
 from_plan = review
 form = "A"
 _cover(_review if review else _menu)

func _cover(action: Callable) -> void:
 _begin("entry","Pause here","My Course Plan" if from_plan else "Word Study Course")
 _label("Hand the screen to the helper.",22)
 _button("Open with helper",action).grab_focus()

func has_activities() -> bool:
 return Guide.SECTIONS.keys().any(func(key: String): return Guide.available(state,key))

func _menu() -> void:
 from_plan = false
 _begin("menu","Plan a first visit · Form " + form,"Word Study Course")
 _label("Private · Ask what the learner wants to do. Choose one activity from any setting. These age labels stay with the helper.")
 _label("Check spoken familiarity and prior use first. If trying both directions, dictate before showing print and use different words. Stop whenever requested.")
 if form == "B":
  _label("Later visit only. Check paper notes and other devices. Use Form B on another day if the examples are still unused.")
 var first: Button
 for i in Guide.SETTINGS.size():
  var group: Array = Guide.SETTINGS[i]
  if not group[3].any(func(key: String): return Guide.available(state,key)):
   continue
  var button := _button(group[0] + " · " + group[1],_setting.bind(i))
  if first == null:
   first = button
 _button("Later day · Form B" if form == "A" else "Back to Form A",_switch_form)
 if not state.first_steps.letters.is_empty():
  _button("Check letter history",_history)
 if has_records():
  _button("Review first visits",_review)
 _button("All course activities",panel.course_view.show_home)
 (first if first != null else panel.back_button).grab_focus()

func _switch_form() -> void:
 form = "B" if form == "A" else "A"
 _menu()

func _history() -> void:
 var view = panel.course_view.first_steps
 view.form = form
 view.direction = "read"
 view._menu()
 _button("First visit plan",_menu)

func _setting(index: int) -> void:
 setting = index
 var group: Array = Guide.SETTINGS[index]
 _begin("setting","%s · Form %s" % [group[1],form])
 _label(group[2],21)
 var first: Button
 for key: String in group[3]:
  if not Guide.available(state,key):
   continue
  var section: String = Guide.SECTIONS[key]
  var button: Button
  var title: String
  match section:
   "play":
    title = state.play.cards[key].title
    _label(title)
    if state.play.draft.is_empty():
     button = _button("Invite play",_launch.bind(key,""))
    elif state.play.draft.key == key and state.play.draft.form == form:
     button = _button("Resume play",_launch.bind(key,""))
    else:
     _label("A different play visit is paused. Resume or finish it before starting another.")
     button = _button("Go to paused play",panel.course_view.play.show_menu)
   "secondary":
    title = state.catalog.secondary_cards[key].title
    _label(title)
    var draft := state.secondary_draft
    if not draft.is_empty() and (draft.id != key or draft.form != form):
     _label("Another subject visit is paused. Resume or finish it before starting another.")
     button = _button("Go to paused subject",panel.course_view.secondary.show_menu)
    else:
     var label := "Later transfer" if key == "F123.fieldSteady" else "Explore a family"
     if not draft.is_empty():
      label = "Resume subject visit"
     elif not state.secondary_result(key,form).is_empty():
      label = "Review saved observations"
     button = _button(label,_launch.bind(key,""))
   _:
    title = state[section].title(key)
    _label(title)
    if key == "LM":
     button = _button("Choose a letter task",_launch.bind(key,""))
    else:
     button = _button("Read",_launch.bind(key,"read"))
     var spell := _button("Spell",_launch.bind(key,"spell"))
     spell.name = _name(key,"spell")
     spell.accessibility_name = "Spell · " + title
  if not button.text.begins_with("Go to paused"):
   button.accessibility_name = button.text + " · " + title
  button.name = _name(key,"read" if Guide.IDEAS.has(key) else "")
  if first == null:
   first = button
 _button("All settings",_menu)
 (first if first != null else panel.back_button).grab_focus()

func _name(key: String, direction: String) -> String:
 return "Start_" + key.replace(".","_") + ("_" + direction if not direction.is_empty() else "")

func _launch(key: String, direction: String) -> void:
 if form not in ["A","B"] or not Guide.available(state,key):
  return
 if (direction not in ["read","spell"] if Guide.IDEAS.has(key) else not direction.is_empty()):
  return
 var section: String = Guide.SECTIONS[key]
 var view = panel.course_view[section]
 match section:
  "play":
   if state.play.draft.is_empty():
    view._start(key,form)
   elif state.play.draft.key == key and state.play.draft.form == form:
    view._cover()
  "secondary":
   view.open_transfer(key,form,_cover.bind(_menu))
  _:
   view.form = form
   view.direction = direction if not direction.is_empty() else "read"
   view.visit = {}
   if key == "LM":
    view._letter(key)
   else:
    if section != "first_steps":
     view.lesson = key.get_slice(".",0)
    view._preview(key)
   _button("Back to first visit plan",_setting.bind(setting))

func has_records() -> bool:
 if Guide.PLAY_IDEAS.has(state.play.draft.get("key")):
  return true
 for section in ["first_steps","consonants","vowels","syllables","derivation","play"]:
  for visit: Dictionary in state[section].visits:
   if Guide.SECTIONS.get(visit.key) == section:
    return true
 if Guide.SECTIONS.get(state.secondary_draft.get("id")) == "secondary":
  return true
 for key in ["F121.hydro","F123.fieldSteady"]:
  for selected in ["A","B"]:
   if not state.secondary_result(key,selected).is_empty():
    return true
 return false

func _review() -> void:
 _begin("review","Review first visits","My Course Plan" if from_plan else "First visit plan")
 _label("Private · Open one record to review the responses or resume. Suggestions apply to that visit only. Keep any practice you choose.")
 var first: Button
 for section in ["first_steps","consonants","vowels","syllables","derivation","play"]:
  var view = panel.course_view[section]
  var records = state[section]
  for i in range(records.visits.size() - 1,-1,-1):
   var visit: Dictionary = records.visits[i]
   if Guide.SECTIONS.get(visit.key) != section:
    continue
   var result := "Play notes"
   if section != "play":
    result = records.outcome(visit,state.exposures)
   var action: String = visit.get("direction","play").capitalize()
   if visit.key == "LM":
    action = records.task(visit).title
   var title: String = records.cards[visit.key].title if section == "play" else records.title(visit.key).trim_prefix(visit.key + " · ")
   var label := "%s · Form %s · %s · %s · %s · #%d · %s" % [
    visit.key,visit.form,action,title,visit.day,visit.id,result]
   var button := _button(label,view._record.bind(visit))
   if first == null:
    first = button
 if Guide.PLAY_IDEAS.has(state.play.draft.get("key")):
  var resume := _button("Resume paused play · " + state.play.draft.key,panel.course_view.play._cover)
  if first == null:
   first = resume
 for key in ["F121.hydro","F123.fieldSteady"]:
  for selected in ["A","B"]:
   var draft := state.secondary_draft
   var paused: bool = draft.get("id") == key and draft.get("form") == selected
   if not paused and state.secondary_result(key,selected).is_empty():
    continue
   var label := "%s · Form %s · %s" % [key,selected,"Resume subject visit" if paused else "Review observations"]
   label += " · " + state.catalog.secondary_cards[key].title
   if not draft.is_empty() and not paused:
    _label(label + " after the paused visit")
    continue
   var button := _button(label,panel.course_view.secondary.open_transfer.bind(key,selected,_cover.bind(_review)))
   if first == null:
    first = button
 (first if first != null else panel.back_button).grab_focus()
