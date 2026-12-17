extends "res://scripts/activities/echo_valley_vowel_feature_view.gd"
const Alternatives = preload("res://scripts/activities/echo_valley_alternatives.gd")
const FOLLOW_UP := {
 "F069.inside":[["F070.place","Locate oi and oy"]],
 "F070.place":[["F070.choice","Dictate oi and oy"]],
 "F070.final":[["F070.retained","Check the base under an ending"]],
 "F071.inside":[["F071.other","Try another ou sound"],["F071.choice","Dictate ou and ow"]],
 "F071.other":[["F067.ou","Visit the F067 ou check"]],
 "F072.one":[["F072.longer","Try longer words"],["F072.bow","Compare two sentences"]],
 "F076.short":[["F076.read","Compare tense in D31"]],
 "F078.simple":[["F078.switch","Compare short a and ar"],["F078.afterW","Check ar after w"]],
 "F081.strong":[["F081.weak","Try an unstressed ending"],["F081.perfect","Compare two stress patterns"]],
 "F082.simple":[["F082.cluster","Check initial blends"],["F082.erIr","Dictate er and ir"]],
 "F082.erIr":[["F082.irUr","Dictate ir and ur"],["F082.urEr","Dictate ur and er"]],
 "F082.irUr":[["F083.ur","Visit the F083 ur check"]],
}

var alternatives: Alternatives:
 get: return panel.journal.course.alternatives

func _init() -> void:
 section = "alternatives"
 caption = "Alternating vowels and r checks"
 prefix = "course_alternative_"
 plan_heading = "Chosen alternating vowel practice"

func back() -> void:
 match panel.mode.trim_prefix(prefix):
  "relative": _finish_relative()
  "labels": _features("F069")
  _: super()

func _more_features(id: String) -> void:
 super(id)
 if id == "F069" and direction == "read" and panel.journal.course.catalog.oi_labels.has(form):
  _button("Optional made-up labels",_labels_preview)
 if id == "F076":
  _label("D31 uses two sentences for time and pronunciation. The same spelling works for both readings.")
 if direction == "spell" and id in ["F072","F076","F081"]:
  _label("Switch to reading for the sentence comparison.")

func _labels_preview() -> void:
 _begin("labels","F069 · Form " + form,"Other features")
 _label("Private · Tell the reader each label is made up. Accept a plausible reading. Use these for discussion only.")
 for item: Dictionary in panel.journal.course.catalog.oi_labels[form]:
  _label("Helper comparison · " + item.anchor)
  _button("Show label · " + item.word,_display.bind(item.word,_labels_preview))
 panel.back_button.grab_focus()

func _summary() -> void:
 super()
 if visit.has("relative"):
  var obs: Dictionary = visit.relative
  _label("Related spelling · " + obs.word + (" · Earlier encounter" if obs.replay else ""),21)
  _label("Base · %s    Ending · %s" % [obs.base,obs.ending])
  if not visit.rows[1].get("opened",false):
   _button("Review related spelling",_relative)
 elif alternatives.can_offer_relative(visit):
  _label("Optional · Try a related spelling before turn two. Keep the first response covered. You can go straight to the second word.")
  _button("Dictate a related word",_open_relative)

func _open_relative() -> void:
 var state = panel.journal.course
 var checkpoint: Dictionary = state.print_checkpoint()
 if not alternatives.open_relative(visit,state):
  return
 if not _save():
  visit.erase("relative")
  state.restore_print_checkpoint(checkpoint)
  return
 _relative()

func _relative() -> void:
 var item: Dictionary = bank.items(visit)[0].related
 _begin("relative","Private · Related spelling","Save and return")
 _label("Keep the screen covered. Say %s, then “%s”. Repeat the word." % [item.word,item.cue],23)
 if visit.relative.replay:
  _label("Earlier encounter · Rehearsal only")
 _button("Cover screen",_finish_relative.bind(true))
 _label("Record the base separately from the ending. This example stays outside the two main observations.")
 var first := _picker("base","Base in related spelling",Alternatives.BASE_OPTIONS)
 _picker("ending","Ending in related spelling",Visits.PART_OPTIONS)
 _button("Save and return to visit",_finish_relative)
 first.grab_focus()

func _picker(field: String, title: String, options: Array) -> OptionButton:
 _label(title)
 var picker := OptionButton.new()
 picker.name = "Related_" + field
 picker.accessibility_name = title
 picker.custom_minimum_size.y = 44
 for option: String in options:
  picker.add_item(option)
 picker.select(options.find(visit.relative[field]))
 panel.body.add_child(picker)
 return picker

func _finish_relative(cover := false) -> void:
 var before: Dictionary = visit.relative.duplicate()
 for field: String in ["base","ending"]:
  var picker: OptionButton = panel.body.get_node("Related_" + field)
  visit.relative[field] = picker.get_item_text(picker.selected)
 if not _save():
  visit.relative = before
  return
 if cover:
  return_from_display = _relative
  _practice_cover()
 else:
  _record(visit)

func _after_visit() -> void:
 super()
 _follow_up(FOLLOW_UP.get(visit.key,[]))
