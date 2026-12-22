extends SceneTree

const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const StoryWalk = preload("res://scripts/activities/echo_valley_story_walk.gd")

class ArcadePanel extends CoursePanel:
 var simulate_speech := false
 var spoken := ""

 func _speak_reference(text: String, fallback_word: String, exact := false) -> bool:
  if simulate_speech:
   spoken = text
   return true
  return super._speak_reference(text, fallback_word, exact)

var panel: ArcadePanel
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 _run.call_deferred()

func _check(passed: bool, reason: String) -> void:
 checks += 1
 if not passed:
  failures.append(reason)

func _press(prefix: String, exact := false) -> void:
 for button: Button in panel.body.find_children("*","Button",true,false):
  if button.is_visible_in_tree() and (button.text == prefix if exact else button.text.begins_with(prefix)):
   button.pressed.emit()
   return
 _check(false,"Missing action " + prefix)

func _labels() -> Array:
 return panel.body.find_children("*","Label",true,false).filter(
  func(label: Label) -> bool: return label.is_visible_in_tree()
 ).map(func(label: Label) -> String: return label.text)

func _run() -> void:
 panel = ArcadePanel.new()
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
 _check_dictation_routes()
 _check_workshop()
 _check_word_choices()
 _check_subject_reports()
 _check_subject_spelling()
 print("ECHO_ARCADE_CURRICULUM ",JSON.stringify({"checks":checks,"failures":failures}))
 panel.free()
 quit(0 if failures.is_empty() else 1)

func _check_dictation_routes() -> void:
 var topics := panel.curriculum.longer_spelling_topics().filter(func(topic: Dictionary) -> bool:
  return topic.unit == "Longer-word spelling")
 _check(topics.size() == 5, "Five spelling rounds match the reading strategies")
 for topic: Dictionary in topics:
  panel._arcade_levels("dictation")
  _check("Longer-word spelling" in _labels(), "Spelling menu groups the longer-word sets")
  _press(topic.title)
  _check(panel.mode == "longer_dictation" and panel.round_questions.size() == 4, "Four dictation turns")
  var first: Dictionary = panel.round_questions[0]
  _check(first.sentence in _labels() and "___" in first.sentence and first.word not in " ".join(_labels()),
   "The written prompt keeps the answer covered")
  _check(first.speech.begins_with(first.word + ". ") and first.speech.ends_with(" " + first.word + ".")
   and "___" not in first.speech and "F6 / Y" in panel.listen.text, "Replay reads the word, completed context and word")
  var replays: Array[bool] = []
  var replay_button := panel.listen
  replay_button.pressed.connect(func() -> void: replays.append(true))
  var key := InputEventKey.new()
  key.pressed = true
  key.physical_keycode = KEY_F6
  panel._input(key)
  panel._gamepad(JOY_BUTTON_Y)
  _check(replays.size() == 2, "F6 and controller Y both replay the prompt")

  _press("Hint")
  _check(first.hint == panel.feedback.text and first.word not in " ".join(_labels()),
   "An optional spelling hint keeps the target covered")
  _submit_dictation(first.word)
  _check(panel.sort_sentence.text == first.sentence.replace("___",first.word)
   and first.syllables[0].word in _labels(), "Feedback completes the sentence and shows the two spelling parts")
  _press("Continue")
  _submit_dictation("zzz")
  _press("Show spelling")
  _press("Continue")
  _submit_dictation(panel.round_questions[2].word)
  _press("Continue")
  _press("Skip")

  var record := panel.journal.record(topic.id)
  var history: Dictionary = panel.journal.recent_rounds.front()
  var row := CoursePanel.PracticeExport._total_row("longer_spelling",topic,record)
  _check(record.dictation_total == 4 and record.dictation_independent == 1
   and history.topic == topic.id and history.activity == "dictation" and history.correct == 2
   and row[9] == "4" and row[10] == "1", "Practice, history and CSV distinguish help from first tries")
  if topic.index == topics[0].index:
   _check_dictation_retry(topic, record)
 _check(panel.journal.placement == -1 and not "spelling" in panel.lit_crystals(),
  "Partial dictation does not change placement or light the spelling crystal")

 var first_topic: Dictionary = topics[0]
 panel._play_arcade("syllables",first_topic.index,true)
 for turn in 4:
  _press("Read it · Continue")
 _press("Spell different words with this pattern")
 _check(panel.mode == "longer_dictation" and panel.selected == first_topic.index,
  "A reading result opens the matching fresh spelling set")
 for turn in 4:
  _submit_dictation(panel.round_questions[turn].word)
  _press("Continue")
 _check("spelling" in panel.lit_crystals() and panel.journal.fireflies == 10,
  "A complete spelling round counts for the existing crystal and first reward")
 _check(panel.dictation_to_retry.is_empty(), "A fully independent round has no retry")
 _press("Choose another spelling set")
 _check(panel.mode == "arcade_levels" and "Longer-word spelling" in _labels(),
  "Results return to the Word Dictation sets")

func _check_dictation_retry(topic: Dictionary, original_record: Dictionary) -> void:
 var saved := original_record.duplicate(true)
 var recent := panel.journal.recent_rounds.duplicate(true)
 var funds := panel.journal.fireflies
 var original := panel.round_questions.duplicate()
 var events: Array[bool] = []
 var completed := func() -> void: events.append(true)
 panel.practice_completed.connect(completed)
 _press("Retry 3 words", true)
 _check(panel.is_dictation_retry and panel.round_questions == [original[0], original[1], original[3]],
  "Retry includes the hinted, revealed and skipped words in their original order")
 _check(panel.section_title.text.begins_with("Spelling retry") and original[0].word not in " ".join(_labels()),
  "Retry starts with the printed spelling covered")
 _submit_dictation(original[0].word)
 _press("Continue")
 _press("Skip")
 _submit_dictation(original[3].word)
 _press("Continue")
 _check("2 of 3 spelled on the first try without hints" in _labels(), "Retry reports its own first tries")
 _press("Retry 1 word", true)
 _check(panel.round_questions == [original[1]], "The next retry keeps only the word that still needed work")
 _submit_dictation(original[1].word)
 _press("Continue")
 _check(panel.dictation_to_retry.is_empty() and "Retry complete" in _labels(),
  "An independent answer clears the remaining retry")
 _check(panel.journal.recent_rounds == recent and panel.journal.record(topic.id) == saved
  and panel.journal.fireflies == funds and events.is_empty(),
  "Repeated retries preserve the original record and grant no duplicate rewards or completions")
 panel.practice_completed.disconnect(completed)
 _press("Try the full set", true)
 _check(not panel.is_dictation_retry and panel.round_questions.size() == 4,
  "Returning to the full set starts a regular round")

func _submit_dictation(word: String) -> void:
 panel.dictation_input.entry.text = word
 panel.dictation_input.entry.text_changed.emit(word)
 panel.dictation_input.check.pressed.emit()

func _check_workshop() -> void:
 var sets := panel.curriculum.workshop_sets
 _check(sets.size() == 4, "Workshop includes four curriculum skills")
 for index in sets.size():
  var section: Dictionary = sets[index]
  panel._arcade_levels("word_workshop")
  _press(section.title)
  _check(panel.mode == "word_workshop" and panel.round_questions.size() == 4, "Open the selected workshop")
  for turn in panel.round_questions.size():
   var task: Dictionary = panel.round_questions[turn]
   _check(task.part_prompt in _labels() and task.sentence in _labels()
    and task.word not in " ".join(_labels()) and task.word not in task.speech,
    "Base, affix and sentence are available before the word is shown")
   if index == 1 and turn == 1:
    _press("Hint")
    _submit_dictation("zzz")
    _press("Show spelling")
   else:
    _submit_dictation(task.word)
   _check(task.explain in _labels() and panel.sort_sentence.text == task.sentence.replace("___",task.word),
    "Feedback explains the spelling change in context")
   _press("Continue")
  var result: Dictionary = panel.journal.recent_rounds.front()
  var solved := 3 if index == 1 else 4
  _check(result.topic == section.id and result.activity == "word_workshop"
   and result.correct == solved and result.first_try == solved,
   "Workshop history records independent solutions separately from revealed answers")
  var history: Array[Dictionary] = [result]
  var rows := CoursePanel.PracticeExport._round_rows(history, {section.id:section.title})
  _check(rows.size() == 2 and rows[1][2] == section.id, "Workshop practice is included in CSV history")
  _press("Continue Word Workshop")
  _check(panel.selected == index if index == 1 else panel.selected == (index+1)%sets.size(),
   "Continue retries unfinished patterns and advances from solved sets")

func _check_word_choices() -> void:
 var sets := panel.curriculum.word_choice_sets
 _check(sets.size() == 4, "Four word-choice sets match the course")
 panel.open_station("arcade")
 _press("Word Choices")
 _check(panel.mode == "word_choices" and panel.selected == 0, "Word Choices starts from the Practice Arcade")
 for index in sets.size():
  var section: Dictionary = sets[index]
  panel._arcade_levels("word_choices")
  _press(section.title)
  _check(panel.selected == index and panel.round_questions.size() == 4, "Open the requested word family set")
  for turn in panel.round_questions.size():
   var task: Dictionary = panel.round_questions[turn]
   _check(task.sentence in _labels() and "___" in task.sentence and task.choices.size() == 3,
    "The sentence has a blank and offers three related spellings")
   _check("blank" in task.speech and ", ".join(task.choices) in task.speech,
    "Read-aloud announces the sentence and choices as displayed")
   if index == 1 and turn == 0:
    _press("Hint")
    _check(panel.feedback.text == task.hint and panel.sort_sentence.text == task.sentence,
     "A hint points to the context without filling the blank")
    var distractor: String = task.choices.filter(func(choice: String) -> bool: return choice != task.word).front()
    _press(distractor,true)
    _check(not panel.revealed and panel.correct == 0, "A wrong choice allows a retry without revealing the answer")
   if index == 2 and turn == 0:
    panel.simulate_speech = true
    panel._gamepad(JOY_BUTTON_Y)
    panel.simulate_speech = false
    _check(panel.spoken == task.speech and panel.assisted,
     "Controller read-aloud submits the masked prompt and counts as support")
   _press(task.word,true)
   _check(panel.sort_sentence.text == task.sentence.replace("___",task.word) and panel.feedback.text == task.explain,
    "A correct choice fills the blank and explains its role")
   _press("Continue")
  var history: Array[Dictionary] = [panel.journal.recent_rounds.front()]
  var row: Dictionary = history[0]
  var independent := 3 if index in [1,2] else 4
  var csv := CoursePanel.PracticeExport._round_rows(history,{section.id:section.title})
  _check(row.activity == "word_choices" and row.topic == section.id and row.correct == 4
   and row.first_try == independent and csv.size() == 2 and csv[1][7] == str(independent),
   "History and CSV record context success and first tries")
  _press("Continue Word Choices")
  _check(panel.selected == (index+1)%sets.size(), "Continue advances after all four sentences are solved")

func _check_subject_reports() -> void:
 var reports := panel.curriculum.stories.filter(func(story: Dictionary) -> bool:
  return story.has("meaning_term") and not story.has("follow_up_for"))
 var follow_ups := panel.curriculum.stories.filter(func(story: Dictionary) -> bool: return story.has("follow_up_for"))
 _check(reports.size() == 4 and follow_ups.size() == 4, "Each subject report has a new practice passage")
 var completions: Array[bool] = []
 panel.practice_completed.connect(func() -> void: completions.append(true))
 panel._play_arcade("word_choices",0)
 for task in panel.round_questions:
  _press(task.word,true)
  _press("Continue")
 _press("Try a subject field report")
 _check(panel.mode == "story" and panel.curriculum.stories[panel.selected].id == reports[0].id,
  "Word Choices results open the first available subject report")
 _check(completions.size() == 1,"Only the completed Word Choices round signals completion")

 for report: Dictionary in reports:
  panel._arcade_levels("story",true)
  _press(report.title,true)
  _check("Line 1 · " + str(report.sentences[0]) in _labels(), "Subject reports display numbered lines")
  _check(CoursePanel.Curriculum.story_speech(report).begins_with("Line 1. ")
   and "Line 4. " in CoursePanel.Curriculum.story_speech(report),"Read-aloud preserves the line references")
  _press("Answer questions")
  _check(panel.round_questions.size() == 2 and panel.round_questions[0].report_step == "meaning"
   and panel.round_questions[1].report_step == "clue","The report asks about meaning before evidence")
  var meaning: Dictionary = panel.round_questions[0]
  var clue: Dictionary = panel.round_questions[1]
  var evidence: int = clue.evidence[0]
  _press(meaning.word,true)
  _check(panel.story_lines[evidence].get_theme_color("font_color") != CoursePanel.GOLD
   and panel.feedback.text != meaning.evidence_text,"Meaning feedback keeps the evidence line unmarked")
  _press("Continue")
  _press("Hint")
  _check(panel.story_lines[evidence].get_theme_color("font_color") != CoursePanel.GOLD,
   "The evidence hint provides guidance without highlighting the answer")
  _press(clue.word,true)
  _check(panel.story_lines[evidence].get_theme_color("font_color") == CoursePanel.GOLD
   and panel.feedback.text == clue.evidence_text,"The correct line is highlighted and explained after the evidence choice")
  _press("Continue")
  var result: Dictionary = panel.journal.recent_rounds.front()
  _check(result.topic == report.id and result.correct == 2 and result.first_try == 1,
   "Passage history distinguishes independent meaning from a supported clue")
  _check_story_walk(report,panel.round_questions)
  var before := panel.journal.recent_rounds.duplicate(true)
  var funds := panel.journal.fireflies
  _press("Review the evidence", true)
  _check(panel.mode == "story_review" and panel.round_questions.size() == 1
   and panel.round_questions[0].report_step == "clue", "Evidence review skips the independent meaning step")
  _check(panel.story_lines[evidence].get_theme_color("font_color") != CoursePanel.GOLD,
   "A reviewed clue is covered again until the player chooses a line")
  _press(clue.word, true)
  _press("Continue")
  _check("Report review complete" in _labels() and panel.journal.recent_rounds == before
   and panel.journal.fireflies == funds, "Review leaves the original result and balance alone")
  _press("Try a new report")
  var follow_up: Dictionary = panel.curriculum.stories[panel.selected]
  _check(follow_up.get("follow_up_for") == report.id and follow_up.course_lesson == report.course_lesson,
   "Review offers new practice for the exact same course skill")
  _check("Line 1 · " + str(follow_up.sentences[0]) in _labels() and clue.evidence_text not in _labels(),
   "The follow-up opens with its new passage and keeps the earlier answer covered")
  _press("Answer questions")
  _check(panel.round_questions.size() == 2 and panel.round_questions[1].evidence != clue.evidence,
   "Follow-up asks for different evidence")
  _check_story_walk(follow_up, panel.round_questions)
 _check(completions.size() == 1+reports.size(),"Only original reports emit practice completion")
 var report := reports[0] as Dictionary
 var index := CoursePanel.Journal.lesson_index(panel.curriculum.stories, report.id)
 panel._read_story(index)
 panel.simulate_speech = true
 _press("Hear story")
 _press("Answer questions")
 for task: Dictionary in panel.round_questions:
  _press(task.word, true)
  _press("Continue")
 _check(panel.report_review_steps.is_empty(), "Read-aloud alone does not recommend a review")
 _press("Try a new report")
 _check(panel.curriculum.stories[panel.selected].get("follow_up_for") == report.id,
  "The original result also offers same-skill practice")
 panel.simulate_speech = false
 panel._read_story(index)
 _press("Answer questions")
 var meaning := panel.round_questions[0]
 var wrong: String = meaning.choices[0] if meaning.choices[0] != meaning.word else meaning.choices[1]
 _press(wrong, true)
 _check(panel.feedback.text == meaning.hint, "The first miss receives the report's contextual hint")
 _press(meaning.word, true)
 _press("Continue")
 _press("Skip")
 _press("Review meaning and evidence", true)
 _check(panel.mode == "story_review" and panel.round_questions.map(
  func(task: Dictionary) -> String: return task.report_step) == ["meaning", "clue"],
  "A miss and a skip are revisited in report order")
 _press(meaning.word, true)
 _press("Continue")
 _check(panel.round_questions[panel.cursor].report_step == "clue",
  "Two-step review moves from meaning to evidence")
 panel._back()
 _check(panel.mode == "arcade_levels", "Back leaves review for the Story Trail list")
 _check("Field reports · more practice" in _labels(), "Follow-ups appear in their own level group")
 var extra := follow_ups.back() as Dictionary
 _press(extra.title, true)
 _press("Answer questions")
 _check(panel.round_questions[0].word == "Extremely large", "The new context uses the numerical sense of astronomical")
 for task: Dictionary in panel.round_questions:
  _press(task.word, true)
  _press("Continue")
 _check(panel.journal.recent_rounds.front().topic == extra.id, "The alternate passage keeps its own result")
 _press("Read next story")
 _check(not panel.curriculum.stories[panel.selected].has("follow_up_for"),
  "Automatic Story Trail rotation keeps the primary progression")
 panel._play_subject_report()
 _check(panel.curriculum.stories[panel.selected].has("meaning_term")
  and not panel.curriculum.stories[panel.selected].has("follow_up_for"),
  "The Word Choices shortcut continues through the primary subject reports")

func _check_subject_spelling() -> void:
 var topics := panel.curriculum.longer_spelling_topics().filter(func(topic: Dictionary) -> bool:
  return topic.unit == "Subject word families")
 _check(topics.size() == 4, "Each subject has a three-word dictation set")
 panel._arcade_levels("dictation")
 _check("Subject word families" in _labels(), "The new group is available in the ordinary dictation menu")
 var placed := panel.journal.placement
 for topic: Dictionary in topics:
  var course: Dictionary = panel.curriculum.longer_spelling_sets[topic.index]
  var original := panel.curriculum.stories.find_custom(func(story: Dictionary) -> bool:
   return not story.has("follow_up_for") and story.get("course_lesson") == course.course_lesson)
  var story_id: String = panel.curriculum.stories[original].id
  var start := panel.curriculum.stories.find_custom(func(story: Dictionary) -> bool:
   return story.get("follow_up_for") == story_id)
  panel._read_story(start)
  _press("Answer questions")
  var review: bool = course.course_lesson == "F122"
  if review:
   _press("Hint")
  for task: Dictionary in panel.round_questions:
   _press(task.word, true)
   _press("Continue")
  if review:
   _press("Review the meaning", true)
   _press(panel.round_questions[0].word, true)
   _press("Continue")
  _press("Spell related words", true)
  _check(panel.mode == "longer_dictation" and panel.selected == topic.index and panel.round_questions.size() == 3,
   "A new field report or its review links to the matching spelling set")
  var first := panel.round_questions[0]
  _check(first.sentence in _labels() and first.word not in " ".join(_labels()) and first.explain not in _labels(),
   "The print and explanation keep the answer covered")
  panel.simulate_speech = true
  _press("Hear word and sentence")
  _check(panel.spoken == first.speech and "___" not in panel.spoken,
   "The system voice prompt gives the word and its sentence")
  panel.simulate_speech = false
  _submit_dictation(first.word)
  _check(first.explain in _labels() and first.syllables[0].word in _labels(),
   "Feedback explains the relationship and shows the written parts")
  _press("Continue")
  _submit_dictation("zzz")
  var corrected: bool = course.course_lesson == "F120"
  if corrected:
   _submit_dictation(panel.round_questions[1].word)
  else:
   _press("Show spelling")
  _press("Continue")
  _press("Hint")
  _submit_dictation(panel.round_questions[2].word)
  _press("Continue")
  var history: Dictionary = panel.journal.recent_rounds.front()
  var row := CoursePanel.PracticeExport._total_row("longer_spelling", topic, panel.journal.record(topic.id))
  _check(history.activity == "dictation" and history.topic == topic.id and history.correct == (3 if corrected else 2)
   and history.first_try == 1 and row[9] == "3" and row[10] == "1",
   "Subject spelling, hints and reveals have their own practice and export totals")
  var full_set := panel.round_questions.duplicate()
  _press("Retry 2 words", true)
  _check(panel.is_dictation_retry and panel.round_questions == [full_set[1], full_set[2]],
   "Hearing the dictation prompt alone does not add a word to the subject retry")
  _check(full_set[1].explain not in _labels() and full_set[1].word not in " ".join(_labels()),
   "Subject retry covers the previous teaching explanation and spelling")
  for task: Dictionary in panel.round_questions:
   _submit_dictation(task.word)
   _press("Continue")
  _check(panel.journal.recent_rounds.front() == history and panel.dictation_to_retry.is_empty(),
   "Subject retry results do not replace the original practice")
  _press("Read a related report", true)
  _check(panel.curriculum.stories[panel.selected].id == story_id, "The spelling result returns to its own subject")
 _check(panel.journal.placement == placed, "Subject dictation leaves placement in the assessment system")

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
 if report.has("meaning_term"):
  var next_sign := Label3D.new()
  trail.add_child(next_sign)
  trail.next_sign = next_sign
  trail.running = true
  trail._answer(questions[0].choices.find(questions[0].word))
  _check(trail.clue_signs.is_empty() and trail.feedback != questions[0].evidence_text,
   "The world trail also keeps the clue covered after a meaning choice")
  trail.cursor = 1
  trail.answered = false
  trail._show_question()
  trail.hint()
  _check(trail.clue_signs.is_empty(),"The world hint leaves the candidate posts unmarked")
  trail._answer(questions[1].choices.find(questions[1].word))
  _check(trail.clue_signs == Array(questions[1].evidence) and trail.feedback == questions[1].evidence_text,
   "Choosing the correct line marks its post and explains the evidence")
  trail.voice = StoryWalk.Voice.new()
  trail.add_child(trail.voice)
  trail._advance()
  _check(trail.finished and trail.report_review_steps == ["clue"],
   "Finishing the world trail carries the supported step into review")
 trail.free()
