extends "res://scripts/activities/echo_valley_feature_view.gd"
const Consonants = preload("res://scripts/activities/echo_valley_consonants.gd")

func _init() -> void:
 section = "consonants"
 caption = "Consonants and spelling choices"
 prefix = "course_consonant_"
 plan_heading = "Chosen consonant practice"

func _more_features(id: String) -> void:
 if id == "F040" and direction == "spell":
  _label("Switch to reading to compare the two meanings of wind.")
 if id in Consonants.MIX:
  _button("Mix four vowels after teaching",_mix)

func _examples() -> Array:
 var examples := []
 for item: Dictionary in bank.items(visit):
  if item.has("isolate"):
   examples.append([item.word,"Try the opening in %s and the ending in %s." % item.isolate])
 return examples

func _additional_displays(displays: Array) -> void:
 if displays.size() > 1:
  _label("Compare one edge at a time. Try another word with both edges later.")
  for i in 2:
   _label("Turn %d · %s" % [i + 1,visit.pair[i]],21)
   _button("Try this opening alone · %d" % [i + 1], _show_practice.bind(displays[1 + 2*i]))
   _button("Try this ending alone · %d" % [i + 1], _show_practice.bind(displays[2 + 2*i]))

func _mix() -> void:
 _begin("mix","Guided vowel mix","Other features")
 _label("Use after teaching all four endings. Point to one word at a time, ask for the vowel and ending, then change the order. Keep local pronunciations open. These words become familiar for future visits.")
 _button("Show practice words", _display.bind(Consonants.MIX[lesson],_mix)).grab_focus()
