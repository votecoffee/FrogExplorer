extends "echo_vowels.gd"
## Same safety and fieldbook checks for both sentence-based banks.
const Sentences = preload("res://scripts/activities/echo_valley_sentence_visits.gd")

func _compare_sentences(path: String, bank: Sentences, expected_boards: int, expected_outcomes: int) -> void:
 var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 var boards := 0
 var outcomes := 0
 for route: Dictionary in source.routes:
  var name := "%s %s %s" % [route.id,route.f,route.dir]
  var visit := bank.start_words(route.id,route.f,route.dir,route.edge != "context",{})
  check(not visit.is_empty() and visit.kind == route.edge and bank.parts(visit) == route.parts
   and bank.row_options(visit) == route.options,"Same route, fields and observation choices " + name)
  if not failures.is_empty():
   return
  for i in visit.rows.size():
   visit.turn = i
   var task := bank.task(visit)
   var reference: Dictionary = route.tasks[i]
   check(task.ask == reference.ask and task.note == reference.note and task.board == reference.print
    and task.title == reference.title,"Same private and public prompts " + name)
   boards += 1
  var examples: Array = source.mixed if visit.rows.size() == 3 else source.examples[route.parts.size()]
  for i in examples.size():
   visit.rows = examples[i]
   check(bank.outcome(visit,{}) == route.labels[i],"Same judgment %s · example %d" % [name,i])
   if not failures.is_empty():
    return
   outcomes += 1
  for extra: Dictionary in route.extra:
   visit.rows = extra.responses
   check(bank.outcome(visit,{}) == extra.label,"Same observation rule " + name)
   outcomes += 1
 check(boards == expected_boards and outcomes == expected_outcomes,"All forms compared")
 print(tag + "_REFERENCE ",JSON.stringify({"checks":checks,"boards":boards,"outcomes":outcomes,"failures":failures}))

func _guided_menu(bank: Sentences, title: String) -> void:
 panel.course_view.show_home()
 _click(title)
 check(_button(panel.journal.course.syllables.lessons.F090.title) == null,"Teaching menu stays within the selected section")
 for id: String in bank.lessons:
  var guide: Dictionary = bank.lessons[id]
  _click(guide.title)
  check(guide.line in _labels() and guide.model not in _labels(),"Start with the teaching sentence alone " + id)
  _click("Show helper notes")
  check(guide.model in _labels() and guide.repair in _labels() and guide.transfer in _labels(),"Teaching notes " + id)
  panel.course_view.back()
  await process_frame
