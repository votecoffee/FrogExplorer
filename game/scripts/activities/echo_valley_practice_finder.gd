extends RefCounted

const Catalog = preload("res://scripts/activities/echo_valley_course_catalog.gd")
const PAGE_SIZE := 12
const KINDS := {
 "lesson":"Word lesson", "guided":"Guided card", "focus":"Focused skill", "subject":"Subject vocabulary",
}

var panel: Control
var open_entry: Callable
var query := ""
var chapter := ""
var page := 0
var selected := ""
var entries: Array[Dictionary] = []
var term_pattern := RegEx.create_from_string("[a-z0-9]+(?:'[a-z]+)?")
var chapters: OptionButton
var results: VBoxContainer
var first_result: Button

func show(reset := false) -> void:
 if reset:
  query = ""
  chapter = ""
  page = 0
  selected = ""
 var catalog: Catalog = panel.journal.course.catalog
 _build_entries(catalog)
 panel._begin_screen("course_find_practice", "Find practice")
 panel.back_button.text = "Word Study Course"
 var search := LineEdit.new()
 search.name = "CoursePracticeQuery"
 search.placeholder_text = "Search a skill or lesson ID"
 search.max_length = 100
 search.custom_minimum_size.y = 43
 search.text = query
 panel.body.add_child(search)
 chapters = OptionButton.new()
 chapters.name = "CoursePracticeChapter"
 chapters.custom_minimum_size.y = 43
 chapters.add_item("All chapters")
 chapters.set_item_metadata(0, "")
 for group: Dictionary in catalog.chapters:
  chapters.add_item(group.name)
  var index := chapters.item_count - 1
  chapters.set_item_metadata(index, group.id)
  if group.id == chapter:
   chapters.select(index)
 panel.body.add_child(chapters)
 search.focus_neighbor_bottom = search.get_path_to(chapters)
 chapters.focus_neighbor_top = chapters.get_path_to(search)
 results = VBoxContainer.new()
 results.name = "CoursePracticeResults"
 results.add_theme_constant_override("separation", 7)
 panel.body.add_child(results)
 search.text_changed.connect(_search_changed)
 search.text_submitted.connect(func(_text: String) -> void:
  if is_instance_valid(first_result):
   first_result.grab_focus())
 chapters.item_selected.connect(_chapter_changed)
 _render_results()
 if selected.is_empty():
  search.grab_focus()

func _build_entries(catalog: Catalog) -> void:
 entries.clear()
 var chapter_names := {}
 for group: Dictionary in catalog.chapters:
  chapter_names[group.id] = group.name
 for id: String in catalog.lessons:
  var lesson: Dictionary = catalog.lessons[id]
  _add_entry("lesson", id, lesson.title, lesson, chapter_names, catalog)
  if catalog.review_cards.has(id):
   _add_entry("guided", id, catalog.review_cards[id].get("title", lesson.title), lesson, chapter_names, catalog)
 for id: String in catalog.focused_checks:
  _add_entry("focus", id, catalog.title(id), catalog.lessons[id.get_slice(".", 0)], chapter_names, catalog)
 for id: String in catalog.secondary_cards:
  _add_entry("subject", id, catalog.secondary_cards[id].title, catalog.lessons[id.get_slice(".", 0)], chapter_names, catalog)

func _add_entry(kind: String, id: String, title: String, lesson: Dictionary, chapter_names: Dictionary, catalog: Catalog) -> void:
 var metadata: Array[String] = [title, id, lesson.title, chapter_names[lesson.chapter], KINDS[kind],
  catalog.group_names.get(lesson.get("group", ""), "")]
 if lesson.chapter == "08":
  metadata.append("r-controlled vowels")
 entries.append({"kind":kind,"id":id,"key":kind + ":" + id,"title":title,"chapter":lesson.chapter,
  "title_terms":_terms(title), "terms":_terms(" ".join(metadata))})

func _terms(value: String) -> Array[String]:
 var words: Array[String] = []
 for match_word in term_pattern.search_all(Catalog.normalize_word(value)):
  words.append(match_word.get_string())
 return words

func _matches(needles: Array[String], words: Array) -> bool:
 return needles.all(func(needle: String) -> bool:
  var stem := needle.trim_suffix("s") if needle.length() > 4 else needle
  return words.any(func(word: String) -> bool:
   return word == needle or (stem.length() > 2 and word.begins_with(stem))))

func _matches_in_order() -> Array[Dictionary]:
 var exact: Array[Dictionary] = []
 var named: Array[Dictionary] = []
 var related: Array[Dictionary] = []
 var needles := _terms(query)
 var identifier := query.strip_edges().to_lower()
 for entry: Dictionary in entries:
  if not chapter.is_empty() and entry.chapter != chapter:
   continue
  if not _matches(needles, entry.terms):
   continue
  if entry.id.to_lower() == identifier:
   exact.append(entry)
  elif _matches(needles, entry.title_terms):
   named.append(entry)
  else:
   related.append(entry)
 if "." in identifier and not exact.is_empty():
  return exact
 return exact + named + related

func _search_changed(text: String) -> void:
 query = text
 _reset_page()

func _chapter_changed(_index: int) -> void:
 chapter = chapters.get_selected_metadata()
 _reset_page()

func _reset_page() -> void:
 page = 0
 selected = ""
 _render_results()
 var scroll := panel.body.get_parent() as ScrollContainer
 scroll.scroll_vertical = 0

func _render_results() -> void:
 for child: Node in results.get_children():
  results.remove_child(child)
  child.queue_free()
 first_result = null
 chapters.focus_neighbor_bottom = NodePath("")
 var matches := _matches_in_order()
 if matches.is_empty():
  panel._label(results, "No matching skills. Try a shorter spelling or another chapter.", 19, panel.MINT)
  return
 var first := page * PAGE_SIZE
 var last := mini(first + PAGE_SIZE, matches.size())
 panel._label(results, "Showing %d–%d of %d" % [first + 1, last, matches.size()], 17, panel.MINT)
 var previous: Control = chapters
 var restore_button: Button
 for entry: Dictionary in matches.slice(first, last):
  var label := "%s · %s" % [entry.title, KINDS[entry.kind]]
  var button: Button = panel._button(results, label, _open.bind(entry))
  if first_result == null:
   first_result = button
  if selected == entry.key:
   restore_button = button
  _link_vertical(previous, button)
  previous = button
 if page > 0:
  var earlier: Button = panel._button(results, "Previous results", _change_page.bind(-1))
  _link_vertical(previous, earlier)
  previous = earlier
 if last < matches.size():
  var later: Button = panel._button(results, "Next results", _change_page.bind(1))
  _link_vertical(previous, later)
 if restore_button != null:
  _focus_result(restore_button)

func _change_page(step: int) -> void:
 page += step
 selected = ""
 _render_results()
 _focus_result(first_result)

func _link_vertical(above: Control, below: Control) -> void:
 above.focus_neighbor_bottom = above.get_path_to(below)
 below.focus_neighbor_top = below.get_path_to(above)

func _focus_result(button: Button) -> void:
 await panel.get_tree().process_frame
 if not is_instance_valid(button) or not button.is_inside_tree():
  return
 button.grab_focus()
 var scroll := panel.body.get_parent() as ScrollContainer
 scroll.ensure_control_visible(button)

func _open(entry: Dictionary) -> void:
 selected = entry.key
 open_entry.call(entry.kind, entry.id)
