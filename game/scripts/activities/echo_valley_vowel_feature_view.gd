@abstract
extends "res://scripts/activities/echo_valley_feature_view.gd"

func _more_features(id: String) -> void:
 var other := "spell" if direction == "read" else "read"
 if bank.cards.keys().any(func(key: String) -> bool:
  return key.get_slice(".",0) == id and bank.cards[key].modes.has(other)):
  _button("Switch to " + Visits.DIRECTIONS[other].to_lower(), _change_direction.bind(other))
 if id in ["F054","F076"]:
  _reservation()

func _change_direction(other: String) -> void:
 direction = other
 _features(lesson)

func _reservation() -> void:
 if not panel.journal.course.catalog.ea_families.is_empty():
  _label("Keep the separate ea family covered until its own visit.")
  _button("Review ea reservation",panel.course_view.ea_family.show_menu)

func _follow_up(links: Array) -> void:
 for link: Array in links:
  var state = panel.journal.course
  if bank.cards.has(link[0]):
   _button(link[1],_open_feature.bind(link[0]))
  elif state.catalog.alternative_cards.has(link[0]):
   _button(link[1],panel.course_view.alternatives._open_feature.bind(link[0]))
  elif state.catalog.focused_checks.has(link[0]) and state.draft.is_empty():
   var parent := "course_applications" if state.catalog.is_application(link[0]) else "course_focused"
   _button(link[1],panel.course_view._choose_form.bind([link[0]],parent))
 if visit.key.get_slice(".",0) in ["F054","F076"]:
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
