extends SceneTree

const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const StoryWalk = preload("res://scripts/activities/echo_valley_story_walk.gd")

var panel: CoursePanel
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 _run.call_deferred()

func _check(passed: bool, reason: String) -> void:
 checks += 1
 if not passed:
  failures.append(reason)

func _press(prefix: String) -> void:
 for button: Button in panel.body.find_children("*","Button",true,false):
  if button.is_visible_in_tree() and button.text.begins_with(prefix):
   button.pressed.emit()
   return
 _check(false,"Missing action " + prefix)

func _labels() -> Array:
 return panel.body.find_children("*","Label",true,false).filter(
  func(label: Label) -> bool: return label.is_visible_in_tree()
 ).map(func(label: Label) -> String: return label.text)

func _run() -> void:
 panel = CoursePanel.new()
 panel.journal.path = ""
 root.add_child(panel)
 panel.open_station("arcade")
 var funds := panel.journal.fireflies
 var routes := 0
 for group: Dictionary in panel.curriculum.syllable_sets:
  if not group.has("course_lesson"):
   continue
  routes += 1
  panel._arcade_levels("decode")
  _check("Longer-word strategies" in _labels(),"Strategy group is available from Decode Trail")
  _press(group.title)
  _check(panel.mode == "syllables" and panel.round_questions.size() == 4,"Four reading turns for " + group.course_lesson)
  _check(group.cue not in _labels(),"The first attempt starts with the whole word")
  _press("Show syllables")
  _check(group.cue in _labels() and panel.round_questions[0].syllables[0].word in _labels(),"Help gives the pattern cue and letter groups")
  for turn in 4:
   _press("Read it · Continue")
  var record: Dictionary = panel.journal.recent_rounds.front()
  _check(record.get("topic") == group.id and record.get("total") == 4 and record.get("references") == 0
   and not record.has("first_try"),"Read-through works without speech and leaves accuracy unscored")
  _press("Read field report")
  var index := CoursePanel.Journal.lesson_index(panel.curriculum.stories,group.application_story)
  var report: Dictionary = panel.curriculum.stories[index]
  _check(panel.mode == "story" and report.sentences[0] in _labels(),"Result opens the linked Story Trail passage")
  _press("Answer questions")
  _check(panel.round_questions.size() == 2,"Report has two evidence-based questions")
  _check_story_walk(report,panel.round_questions)
 _check(routes == 5 and panel.journal.fireflies == funds and panel.journal.placement == -1,
  "Practice does not set check placement or grant mastery rewards")
 print("ECHO_ARCADE_CURRICULUM ",JSON.stringify({"checks":checks,"failures":failures}))
 panel.free()
 quit(0 if failures.is_empty() else 1)

func _check_story_walk(report: Dictionary, questions: Array[Dictionary]) -> void:
 var trail := StoryWalk.new()
 root.add_child(trail)
 _check(trail.supports(questions,report),"Field report also fits the four in-world reading posts")
 trail.story = report
 trail.tasks = questions
 for n in range(4):
  var sign := Label3D.new()
  trail.add_child(sign)
  trail.signs.append(sign)
 for n in range(3):
  var option := Label3D.new()
  var marker := MeshInstance3D.new()
  trail.add_child(option)
  trail.add_child(marker)
  trail.choices.append(option)
  trail.markers.append(marker)
 var exposed: Array[String] = []
 trail.print_shown.connect(func(value: String) -> void: exposed.append(value))
 for z: float in trail.SIGN_Z:
  trail._read_at(Vector3(0,0,z))
  trail._read_at(Vector3(0,0,z))
 _check(exposed.size() == 5 and exposed.slice(0,4) == report.sentences
  and exposed[4] == " ".join(questions[0].choices),"World trail reports each encountered post and visible choices")
 trail._read_at(Vector3(0,0,.5))
 trail.text_for_hud()
 trail.text_for_hud()
 _check(exposed.size() == 6 and exposed[5] == questions[0].prompt,"The question is reported once when the player sees it")
 trail.free()
