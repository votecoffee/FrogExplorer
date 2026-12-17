@abstract
extends "res://scripts/activities/echo_valley_pair_view.gd"
const Bank = preload("res://scripts/activities/echo_valley_feature_visits.gd")

var bank: Bank:
 get: return panel.journal.course[section]
var lesson := ""
var return_from_display: Callable

func back() -> void:
 match panel.mode.trim_prefix(prefix):
  "preview", "mix": _features(lesson)
  "practice":
   _collect_transfer()
   _record(visit)
  "display": _practice_cover()
  "handoff": panel.course_view.show_home()
  _: super()

func _instructions() -> String:
 return "Private · Choose a lesson and one feature. Reserve the other form for a later day. Reading and spelling share the same words. No score or automatic placement."

func _menu() -> void:
 _begin("menu",caption,"Word Study Course")
 _label(_instructions())
 var resume := _resume_button()
 _label("%s · Form %s" % [Visits.DIRECTIONS[direction],form],22)
 var switch := _button("Switch to " + ("spelling" if direction == "read" else "reading"), _switch_direction)
 _button("Use Form " + _other(), _switch_form)
 for id: String in bank.lessons:
  _button(id + " · " + bank.lessons[id].title, _features.bind(id))
 (switch if resume == null else resume).grab_focus()

func _features(id: String) -> void:
 lesson = id
 _begin("features",id + " · " + bank.lessons[id].title)
 _label("%s · Form %s" % [Visits.DIRECTIONS[direction],form],22)
 var first: Button
 for key: String in bank.cards:
  if key.get_slice(".",0) != id or not bank.cards[key].modes.has(direction):
   continue
  var kind: String = bank.cards[key].modes[direction]
  var button := _button(bank.cards[key].title + " · " + Bank.KINDS[kind], _preview.bind(key))
  button.name = "Feature_" + key.replace(".","_")
  if first == null:
   first = button
 _more_features(id)
 _button("All lessons", _menu)
 (first if first != null else panel.back_button).grab_focus()

func _more_features(_id: String) -> void:
 pass

func _preview(key: String) -> void:
 _preview_pair(key,false)

func _preview_help(kind: String, _count: int) -> void:
 if kind == "label":
  _label("Use these pretend signs only if the learner has not seen them before. Accept a plausible blend.")
 else:
  _label("Confirm that both spoken words are familiar. Check earlier activities, paper and other devices. Choose practice if either word has been shown or tested or you need to supply a word, vowel or meaning.")

func _context_action() -> String:
 return "Read in context" if direction == "read" else "Rebuild in context"

func _preview_pair(key: String, external: bool) -> void:
 var card: Dictionary = bank.cards[key]
 var kind: String = card.modes[direction]
 _begin("preview","%s · %s · Form %s" % [key, Visits.DIRECTIONS[direction],form],"Other features")
 _label(card.title + " · " + Bank.KINDS[kind],22)
 var source := bank.reading_source(key,external)
 if card.has("after") and source.is_empty():
  _label("First check %s. Look for two independent readings with all other sounds intact." % card.after)
  if bank.cards.has(card.after):
   _button("Check the reading first",_open_feature.bind(card.after,form)).grab_focus()
  var earlier := _button("I verified both readings on an earlier record",_preview_pair.bind(key,true))
  if not bank.cards.has(card.after):
   earlier.grab_focus()
  _button("Guided practice only",_start_words.bind(key,false))
  return
 if not source.is_empty():
  _label("Reading evidence · " + source)
 _label(card.watch)
 var pair := PackedStringArray()
 for item: Dictionary in card.forms[form]:
  pair.append(item.get("line",item.word))
 _label("Private preview · " + " / ".join(pair),22)
 _preview_help(kind,pair.size())
 var seen := bank.seen_words(key,form,panel.journal.course.exposures)
 var early := bank.too_soon(key,form,Time.get_date_string_from_system())
 if form == "B":
  _label("Keep B for another day. This player has an A attempt dated today or later." if early else "Confirm this is a later visit before using B.")
 if not seen.is_empty():
  _label("Earlier encounter · " + " / ".join(seen))
 var start: Button
 if kind == "context":
  start = _button(_context_action(),_start_words.bind(key,false))
 else:
  if kind == "word":
   _label("Keep each observation with its word. Choose practice voluntarily.")
  if seen.is_empty() and not early:
   var label := "All three unused · begin" if pair.size() == 3 else "Both unused · begin"
   if form == "B":
    label = "Later day, " + label.to_lower()
   start = _button(label,_start_feature.bind(key,true,external))
  var practice := _button("Practice or prior exposure",_start_feature.bind(key,false,external))
  if start == null:
   start = practice
 _button("Review Form " + _other(),_swap_pair.bind(key,external))
 _button("Other features",_features.bind(lesson))
 _choice(key,_preview_pair.bind(key,external))
 start.grab_focus()

func _swap_pair(key: String, external: bool) -> void:
 form = _other()
 _preview_pair(key,external)

func _start_feature(key: String, confirmed: bool, external: bool) -> void:
 var next := bank.begin_feature(key,form,direction,confirmed,panel.journal.course.exposures,external)
 if next.is_empty():
  _preview(key)
  return
 _start(next)

func _open_feature(key: String, selected := "A") -> void:
 lesson = key.get_slice(".",0)
 form = selected
 direction = "read" if bank.cards[key].modes.has("read") else "spell"
 _preview(key)

func _summary() -> void:
 lesson = visit.key.get_slice(".",0)
 _label(Visits.DIRECTIONS[direction] + " · " + Bank.KINDS[visit.kind])
 if visit.has("source"):
  _label("Reading evidence · " + visit.source)
 if not visit.seen.is_empty():
  _label("Earlier encounter · " + " / ".join(visit.seen))
 match _outcome():
  "Rehearsal only": _label("Use these examples for teaching. Reserve different words for another day.")
  "Observed twice": _label("Both attempts were independent. Check the feature in a new setting later.")
  "Leave open": _label("Review differences in the parts, help given, language and access before choosing practice.")
  "Check the ending separately", "Check the surrounding letters separately": _label("Keep the vowel decision open.")
  "Check the vowel separately": _label("Keep the final consonant decision open.")
  "Compare separately", "Invented labels only": _label("Keep each example separate. Choose practice only if helpful.")
  "Individual words only": _label("Keep the observations word by word. Avoid generalizing from these examples.")
  "Meaning in context": _label("Keep the vowel and the meaning separate. The same spelling occurs twice.")
  _:
   if _outcome().begins_with("Try focused practice"):
    _label("The same feature changed twice without help. Check the two responses before choosing a short activity.")

func _after_visit() -> void:
 _button("Model, repair and transfer",_practice)
 _choice(visit.key,_record.bind(visit))
 if not visit.shown.is_empty():
  _label("Practice displays · " + " / ".join(visit.shown))
 var text := bank.transfer(visit)
 if not text.is_empty():
  _label("Practice response and support · " + text)

func _instruction(key: String, examples: Array) -> void:
 var guide: Dictionary = bank.lessons[key.get_slice(".",0)]
 var guidance := [["Private focus",bank.cards[key].watch],["Show one",guide.model],
  ["Try together",guide.together],["If support helps",guide.repair]]
 guidance.append_array(examples)
 guidance.append_array([["Read together",guide.line],["Use it",guide.transfer]])
 var print_text := PackedStringArray()
 for part: Array in guidance:
  _label(part[0],21)
  _label(part[1])
  print_text.append(part[1])
 panel._record_course_print(" ".join(print_text))

func _model(key: String, refresh: Callable) -> void:
 return_from_model = refresh
 _begin("model",bank.title(key),"Chosen practice")
 _instruction(key,[])
 _button("Return to choices",refresh).grab_focus()

func _practice() -> void:
 if not Visits.complete(visit):
  return
 _begin("practice","Practice · " + bank.title(visit.key),"Visit notes")
 _label("Private · These examples count as possible exposure. Keep help and later attempts separate from each first response.")
 _instruction(visit.key,_examples())
 var displays := bank.practice_texts(visit)
 _button("Show the transfer line",_show_practice.bind(displays[0])).grab_focus()
 _additional_displays(displays)
 _label("Practice response and support · omit personal details")
 var entry := LineEdit.new()
 entry.name = "TransferResponse"
 entry.accessibility_name = "Practice response and support"
 entry.text = bank.transfer(visit)
 entry.max_length = Visits.TEXT_LIMIT
 entry.custom_minimum_size.y = 44
 panel.body.add_child(entry)
 _label("This text stays in this session unless saved explicitly. Clear and save again to remove it.",17)
 _button("Save private practice text",_save_transfer)
 _button("Return to visit", back)

func _collect_transfer() -> void:
 bank.edit_transfer(visit,panel.body.get_node("TransferResponse").text)

func _save_transfer() -> void:
 _collect_transfer()
 var previous: String = visit.get("transfer","")
 var text := bank.transfer(visit)
 if text.strip_edges().is_empty():
  visit.erase("transfer")
 else:
  visit.transfer = text
 if _save():
  panel.footer.text = "Private practice response updated on this device."
 elif previous.is_empty():
  visit.erase("transfer")
 else:
  visit.transfer = previous

func _show_practice(text: String) -> void:
 if not Visits.complete(visit) or text not in bank.practice_texts(visit):
  return
 _collect_transfer()
 var previous: Array = visit.shown.duplicate()
 if text not in visit.shown:
  visit.shown.append(text)
 if not _display(text,_practice):
  visit.shown = previous

func _examples() -> Array:
 return []

func _additional_displays(_displays: Array) -> void:
 pass

func _display(text: String, refresh: Callable, title := "Read together") -> bool:
 var state = panel.journal.course
 var checkpoint: Dictionary = state.print_checkpoint()
 state.record_exposure(text)
 if not _save():
  state.restore_print_checkpoint(checkpoint)
  return false
 return_from_display = refresh
 _begin("display",title,"Back to helper")
 _print_card(text)
 _button("Back to helper",_practice_cover).grab_focus()
 return true

func _practice_cover() -> void:
 _begin("handoff","Pause here","Word Study Course")
 _label("Hand the screen to the helper.",22)
 _button("Resume with helper",return_from_display).grab_focus()
