extends RefCounted

const State = preload("res://scripts/activities/echo_valley_course_state.gd")

var panel: Control
var return_to_course: Callable
var return_from_practice: Callable
var return_to_visit: Callable
var card_id := ""

func show_menu() -> void:
 return_to_visit = Callable()
 _begin("menu", "Subject vocabulary", "Word Study Course")
 var state: State = panel.journal.course
 if not state.secondary_draft.is_empty():
  _button("Resume subject vocabulary · Form " + state.secondary_draft.form, _show_step).grab_focus()
  _button("Discard this unfinished visit", _confirm_discard)
  return
 panel._label(panel.body, "Helper, choose a word family for reading and paper spelling.", 21)
 var parent := ""
 var selection: Button
 var first: Button
 for id: String in state.catalog.secondary_cards:
  var lesson := id.get_slice(".", 0)
  if lesson != parent:
   panel._label(panel.body, state.catalog.title(lesson), 19, panel.MINT)
   parent = lesson
  var button := _button(state.catalog.secondary_cards[id].title, _show_card.bind(id))
  if first == null:
   first = button
  if id == card_id:
   selection = button
 if selection != null:
  _focus_card(selection)
 elif first != null:
  first.grab_focus()

func _focus_card(button: Button) -> void:
 await panel.get_tree().process_frame
 if not is_instance_valid(button) or not button.is_inside_tree():
  return
 button.grab_focus()
 var scroll := panel.body.get_parent() as ScrollContainer
 scroll.ensure_control_visible(button)

func back() -> void:
 match panel.mode:
  "course_secondary_menu": return_to_course.call()
  "course_secondary_practice": return_from_practice.call()
  "course_secondary_observations": _pause_observations()
  _: _leave_visit()

func open_transfer(id: String, form: String, back_to: Callable) -> void:
 var state: State = panel.journal.course
 var draft := state.secondary_draft
 if not draft.is_empty() and (draft.id != id or draft.form != form):
  return
 return_to_visit = back_to
 if draft.is_empty():
  _start(id, form, not state.secondary_result(id, form).is_empty())
  if state.secondary_draft.is_empty():
   return_to_visit = Callable()
 else:
  _show_step()

func _leave_visit() -> void:
 if return_to_visit.is_valid():
  var back_to := return_to_visit
  return_to_visit = Callable()
  back_to.call()
 else:
  show_menu()

func _show_card(id: String) -> void:
 card_id = id
 var state: State = panel.journal.course
 var card: Dictionary = state.catalog.secondary_cards[id]
 _begin("setup", card.title, "Subject vocabulary")
 panel._label(panel.body, "Try one form with a helper. Use the other form on a different day.", 21)
 _button("Start Form A", _start.bind(id, "A")).grab_focus()
 _button("Start Form B", _start.bind(id, "B"))
 for form: String in State.Catalog.FORMS:
  var result := state.secondary_result(id, form)
  if not result.is_empty():
   _button("Review Form %s observations · %s" % [form, result.day], _start.bind(id, form, true))
 _button("Open guided practice", show_practice.bind(id, _show_card.bind(id)))

func _start(id: String, form: String, edit := false) -> void:
 var state: State = panel.journal.course
 if state.start_secondary(id, form, edit):
  if panel.journal.save() == OK:
   _show_step()
  else:
   state.secondary_draft = {}
   panel.footer.text = "The visit could not be saved. Try again."

func _show_step() -> void:
 var state: State = panel.journal.course
 var draft := state.secondary_draft
 card_id = draft.id
 var form: Dictionary = state.catalog.secondary_cards[card_id].forms[draft.form]
 match draft.step:
  "dictation":
   _begin("visit", "Paper spelling · Form " + draft.form, "Save and pause")
   panel._label(panel.body, "Helper, turn the screen toward yourself. Say the word, the phrase, and the word again.", 21)
   var seen: Array = ([form.word, form.term] + form.read).filter(func(word: String) -> bool: return state.exposures.has(word))
   if not seen.is_empty():
    panel._label(panel.body, "Some words on this form have appeared before. Check what the reader remembers seeing.", 17, panel.MINT)
   var prompt: Label = panel._label(panel.body, "%s\n%s" % [form.word, form.cue], 26, panel.GOLD)
   prompt.hide()
   _button("Show dictation privately", _reveal_text.bind(prompt)).grab_focus()
   _button("Show reading words", _advance)
  "words":
   _begin("visit", "Read aloud", "Save and pause")
   for word: String in form.read:
    panel._label(panel.body, word, 39, panel.GOLD)
   panel._record_course_print(" ".join(form.read))
   _button("Show passage", _advance).grab_focus()
  "passage":
   _begin("visit", "Read the passage", "Save and pause")
   panel._label(panel.body, form.passage, 28)
   panel._record_course_print(form.passage)
   _button("Return to helper", _advance).grab_focus()
  "observations":
   _begin("cover", "Pause here", "Save and pause")
   panel._label(panel.body, "Helper, turn the screen toward yourself before opening your notes.", 21)
   _button("Open private observations", _show_observations).grab_focus()

func _advance() -> void:
 var state: State = panel.journal.course
 var previous: String = state.secondary_draft.step
 if state.advance_secondary():
  if panel.journal.save() == OK:
   _show_step()
  else:
   state.secondary_draft.step = previous
   panel.footer.text = "The visit could not be saved. Try again."

func _reveal_text(label: Label) -> void:
 label.show()
 panel._record_course_print(label.text)

func _add_reading_key(reference: Dictionary, words: Array) -> void:
 if not reference.has("reading_parts") and not reference.has("reading_beats"):
  return
 var key := VBoxContainer.new()
 key.name = "SubjectReadingKey"
 key.hide()
 var toggle := Button.new()
 toggle.text = "Show reading key privately"
 toggle.custom_minimum_size.y = 43
 toggle.pressed.connect(func() -> void:
  key.visible = not key.visible
  toggle.text = "Hide reading key" if key.visible else "Show reading key privately")
 panel.body.add_child(toggle)
 panel.body.add_child(key)
 if reference.has("reading_parts"):
  var parts: Array = reference.reading_parts
  var word := RichTextLabel.new()
  word.fit_content = true
  word.scroll_active = false
  word.add_theme_font_size_override("normal_font_size", 24)
  word.add_text(parts[0])
  word.push_color(panel.GOLD)
  word.push_underline()
  word.add_text(parts[1])
  word.pop()
  word.pop()
  word.add_text(parts[2])
  key.add_child(word)
  panel._label(key, "Listen for %s and the rest of the word separately. The underline marks letters. Sounds can cross its edges." % parts[1], 18)
 else:
  for index: int in words.size():
   panel._label(key, "%d · %s · main beat %d" % [index + 1, words[index], reference.reading_beats[index]], 21, panel.GOLD)
  panel._label(key, "Count from one in each word. Accept local pronunciation. Record reading and stress separately.", 18)

func _show_observations() -> void:
 var state: State = panel.journal.course
 var draft := state.secondary_draft
 var item: Dictionary = state.catalog.secondary_cards[draft.id].forms[draft.form]
 _begin("observations", "Private observations · Form " + draft.form, "Save and pause")
 panel._label(panel.body, "Ask after reading", 19, panel.MINT)
 panel._label(panel.body, item.question, 23)
 var key: Label = panel._label(panel.body, "%s\n%s" % [item.answer, item.note], 19, panel.GOLD)
 key.hide()
 _button("Show answer privately", _reveal_text.bind(key)).grab_focus()
 var reference := state.catalog.secondary_reference(draft.id, draft.form)
 if reference.has("build"):
  panel._label(panel.body, "Build a related word · optional", 19, panel.MINT)
  panel._label(panel.body, reference.build, 21)
  var example: Label = panel._label(panel.body, reference.example, 19, panel.GOLD)
  example.hide()
  _button("Show a possible response privately", _reveal_text.bind(example))
 _add_reading_key(reference, item.read)
 var record := state.secondary_result(draft.id, draft.form)
 var notes: Dictionary = draft.get("notes", record.get("notes", {}))
 panel._label(panel.body, "Original response · optional, without names or personal details", 17)
 var response := LineEdit.new()
 response.name = "SubjectVocabularyResponse"
 response.max_length = 120
 response.custom_minimum_size.y = 42
 response.text = notes.get("response", "")
 panel.body.add_child(response)
 panel._label(panel.body, "Leave unasked areas open. Record any support given.", 17, panel.MINT)
 var domains := state.secondary_domains(draft.id, draft.form)
 for domain: String in domains:
  panel._label(panel.body, domains[domain], 19)
  var picker := OptionButton.new()
  picker.name = "SubjectVocabulary_" + domain
  picker.accessibility_name = domains[domain]
  picker.custom_minimum_size.y = 42
  for mark: String in State.SECONDARY_MARKS:
   picker.add_item(mark)
  picker.select(State.SECONDARY_MARKS.find(notes.get(domain, "Open")))
  panel.body.add_child(picker)
 _button("Save observations", _save_observations)

func _entered_notes() -> Dictionary:
 var state: State = panel.journal.course
 var draft := state.secondary_draft
 var response: LineEdit = panel.body.get_node("SubjectVocabularyResponse")
 var notes := {"response":response.text}
 for domain: String in state.secondary_domains(draft.id, draft.form):
  var picker: OptionButton = panel.body.get_node("SubjectVocabulary_" + domain)
  notes[domain] = picker.get_item_text(picker.selected)
 return state.secondary_notes(notes, draft.id, draft.form)

func _pause_observations() -> void:
 var state: State = panel.journal.course
 var previous := state.secondary_draft.duplicate()
 state.secondary_draft.notes = _entered_notes()
 if panel.journal.save() == OK:
  _leave_visit()
 else:
  state.secondary_draft = previous
  panel.footer.text = "The visit could not be saved. Try again."

func _save_observations() -> void:
 var state: State = panel.journal.course
 var previous := state.secondary_draft.duplicate()
 var record_key: String = previous.id + "." + previous.form
 var old_result := state.secondary_result(previous.id, previous.form)
 if not state.finish_secondary(_entered_notes()):
  return
 if panel.journal.save() == OK:
  if return_to_visit.is_valid():
   _leave_visit()
  else:
   _show_card(previous.id)
  panel.footer.text = "Observations saved."
 else:
  state.secondary_draft = previous
  if old_result.is_empty():
   state.secondary_records.erase(record_key)
  else:
   state.secondary_records[record_key] = old_result
  panel.footer.text = "Observations could not be saved. Try again."

func show_practice(id: String, back_to: Callable) -> void:
 return_from_practice = back_to
 var state: State = panel.journal.course
 var card: Dictionary = state.catalog.secondary_cards[id]
 _begin("practice", card.title, "Back")
 panel._label(panel.body, "Practice together", 20, panel.GOLD)
 panel._label(panel.body, card.teach, 22)
 panel._label(panel.body, "Try it in context", 20, panel.GOLD)
 panel._label(panel.body, card.transfer, 22)
 var saved := id in state.secondary_goals
 var pin := _button("Saved in My Course Plan" if saved else "Choose this family for My Course Plan",
  _pin_goal.bind(id, back_to))
 pin.disabled = saved
 panel.back_button.grab_focus()
 panel._record_course_print(card.teach + " " + card.transfer)

func _pin_goal(id: String, back_to: Callable) -> void:
 var state: State = panel.journal.course
 var order := state.practice_order.duplicate()
 if state.add_secondary_goal(id):
  if panel.journal.save() == OK:
   show_practice(id, back_to)
  else:
   state.secondary_goals.erase(id)
   state.practice_order = order
   panel.footer.text = "The practice choice could not be saved. Try again."

func _confirm_discard() -> void:
 _begin("discard", "Discard the unfinished visit?", "Subject vocabulary")
 _button("Keep this visit", show_menu).grab_focus()
 _button("Discard this visit", _discard)

func _discard() -> void:
 var state: State = panel.journal.course
 var draft := state.secondary_draft
 state.secondary_draft = {}
 if panel.journal.save() == OK:
  show_menu()
 else:
  state.secondary_draft = draft
  panel.footer.text = "The visit could not be discarded. Try again."

func _begin(screen: String, title: String, back_label: String) -> void:
 panel._begin_screen("course_secondary_" + screen, title)
 panel.back_button.text = back_label

func _button(title: String, action: Callable) -> Button:
 return panel._button(panel.body, title, action)
