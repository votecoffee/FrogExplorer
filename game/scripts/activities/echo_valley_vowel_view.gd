extends "res://scripts/activities/echo_valley_feature_view.gd"
const FOLLOW_UP := {
 "F044.long":[["F044.short","Compare the exceptions"]],
 "F045.switch":[["F045.meaning","Try spelling by meaning"]],
 "F049.suffix":[["F105.softC","Keep e before able · c"],["F105.softG","Keep e before able · g"],["F105.drop","Drop e before ing"]],
 "F050.inside":[["F050.choice","Dictate ai and ay"]],
 "F053.inside":[["F053.choice","Dictate ee and ea"]],
 "F054.inside":[["F054.compare","Compare two readings of ea"]],
 "F061.inside":[["F061.choice","Dictate oa and ow"]],
 "F064.local":[["F065.choice","Dictate ue and ew"]],
 "F066.moon":[["F066.compare","Compare two oo vowels"]],
 "F068.book":[["F068.other","Check another spelling"],["F068.blood","Check other oo words"]],
}

func _init() -> void:
 section = "vowels"
 caption = "Long vowels and final e checks"
 prefix = "course_vowel_"
 plan_heading = "Chosen vowel practice"

func _more_features(id: String) -> void:
 var other := "spell" if direction == "read" else "read"
 if bank.cards.keys().any(func(key: String) -> bool:
  return key.get_slice(".",0) == id and bank.cards[key].modes.has(other)):
  _button("Switch to " + Visits.DIRECTIONS[other].to_lower(), _change_direction.bind(other))
 if id == "F054":
  _reservation()

func _change_direction(other: String) -> void:
 direction = other
 _features(lesson)

func _reservation() -> void:
 if not panel.journal.course.catalog.ea_families.is_empty():
  _label("Keep the separate ea family covered until its own visit.")
  _button("Review ea reservation",panel.course_view.ea_family.show_menu)

func _summary() -> void:
 super()
 if bank.cards[visit.key].has("after") and visit.fresh and not bank.source_valid(visit):
  _label("The earlier reading no longer qualifies. Recheck both readings before another independent attempt.")

func _after_visit() -> void:
 super()
 for link: Array in FOLLOW_UP.get(visit.key,[]):
  if bank.cards.has(link[0]):
   _button(link[1],_open_feature.bind(link[0]))
  elif panel.journal.course.catalog.focused_checks.has(link[0]) and panel.journal.course.draft.is_empty():
   _button(link[1],panel.course_view._choose_form.bind([link[0]],"course_focused"))
 if visit.key.begins_with("F054."):
  _reservation()

func _examples() -> Array:
 var examples := []
 for item: Dictionary in bank.items(visit):
  if item.has("explain"):
   examples.append([item.word,item.explain])
  if item.has("base"):
   examples.append([item.word,"Base · " + item.base])
 if bank.cards[visit.key].task == "choice":
  examples.append(["Compare after covering both words","Ask about position or meaning. Keep each exact spelling separate."])
 return examples
