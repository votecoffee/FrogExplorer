extends "res://scripts/activities/echo_valley_feature_view.gd"

func _init() -> void:
 section = "derivation"
 caption = "Prefixes and word families"
 prefix = "course_derivation_"
 plan_heading = "Chosen prefix and suffix practice"

func _instructions() -> String:
 return "Private · Start with a familiar action. Save subject reports for later. Reading and spelling share words. Keep Form B for another day. No scores or automatic placement."

func _menu() -> void:
 super()
 _button("Find a word or lesson",_search)

func _search(query := "") -> void:
 _begin("search","Find a word or lesson",caption)
 _label("Private · Enter a whole word, related word or lesson ID. Searching leaves the learner’s word history unchanged.")
 var entry := LineEdit.new()
 entry.name = "FamilyQuery"
 entry.accessibility_name = "Word or lesson ID"
 entry.max_length = 60
 entry.custom_minimum_size.y = 44
 entry.text = query
 entry.text_submitted.connect(_search)
 panel.body.add_child(entry)
 _button("Search",func(): _search(entry.text.strip_edges()))
 var term := query.strip_edges().to_lower()
 var first: Button
 if not term.is_empty():
  for key: String in bank.cards:
   var card: Dictionary = bank.cards[key]
   for choice: String in ["A","B"]:
    var group: Array = card.forms[choice]
    if term not in [key.to_lower(),key.get_slice(".",0).to_lower()] and not group.any(
     func(item: Dictionary) -> bool: return term == item.word or term == item.link):
     continue
    var label := "%s · Form %s · %s · %s" % [key,choice,Visits.DIRECTIONS[direction],card.title]
    var result := _button(label,_found.bind(key,choice))
    if first == null:
     first = result
  if first == null:
   _label("No match in this section. Try another spelling or a lesson ID.")
 _button("All lessons",_menu)
 (entry if first == null else first).grab_focus()

func _found(key: String, choice: String) -> void:
 form = choice
 lesson = key.get_slice(".",0)
 _preview(key)

func _more_features(_id: String) -> void:
 _label("Use the two-sentence reports after teaching. Check the whole word before asking about the subject.")
 _button("Switch to " + ("spelling" if direction == "read" else "reading"),_change_direction)

func _change_direction() -> void:
 direction = "spell" if direction == "read" else "read"
 _features(lesson)

func _context_action() -> String:
 return "Read in context" if direction == "read" else "Spell in context"

func _preview_help(kind: String, count: int) -> void:
 if kind == "context":
  _label("Context practice only. These words appear elsewhere. Use any reserved original checks first.")
 else:
  super(kind,count)
 _label("Use a familiar spoken word. Ask for the whole response first. Then accept a useful relative, gesture or paraphrase. Keep local speech separate from spelling.")

func _prior_word(index: int) -> String:
 return "Related word seen earlier · " + bank.items(visit)[index].link

func _summary() -> void:
 super()
 if visit.kind == "context":
  _label("Keep these responses as context practice, even on a first visit.")
 elif _outcome() == "Leave open":
  _label("Check spoken familiarity and local pronunciation. If a word is new, teach its meaning and return with a different example.")
 _label("Record help with meaning and family connections separately from the first attempt.")
