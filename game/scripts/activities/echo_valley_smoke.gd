extends SceneTree
## Verify through the real Places menu and activity popup with an isolated save.

const Journal := preload("res://scripts/activities/echo_valley_progress.gd")
const Curriculum := preload("res://scripts/activities/echo_valley_lessons.gd")
const PracticeExport := preload("res://scripts/activities/echo_valley_export.gd")
const Microphone := preload("res://scripts/activities/echo_valley_microphone.gd")
const Outpost := preload("res://scripts/activities/echo_valley_world.gd")
const Lookout := preload("res://scripts/activities/echo_valley_lookout.gd")
var checks := 0
var failures: Array[String] = []
var game: Node3D

func _initialize() -> void:
 run.call_deferred()

func check(value: bool, message: String) -> void:
 checks += 1
 print(("PASS " if value else "FAIL ") + message)
 if not value:
  failures.append(message)

func key(code: Key, character := "") -> void:
 var event := InputEventKey.new()
 event.keycode = code
 event.physical_keycode = code
 if not character.is_empty():
  event.unicode = character.unicode_at(0)
 event.pressed = true
 Input.parse_input_event(event)
 event = event.duplicate()
 event.pressed = false
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame

func pad(button_index: JoyButton) -> void:
 var event := InputEventJoypadButton.new()
 event.button_index = button_index
 event.pressed = true
 Input.parse_input_event(event)
 event = event.duplicate()
 event.pressed = false
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame

func hold_key(code: Key, held: bool) -> void:
 var event := InputEventKey.new()
 event.keycode = code
 event.physical_keycode = code
 event.pressed = held
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func find_button(panel: Control, text: String) -> Button:
 for button: Button in panel.body.find_children("*", "Button", true, false):
  if button.text.begins_with(text):
   return button
 return null

func click(panel: Control, text: String) -> void:
 var button := find_button(panel, text)
 check(button != null and not button.disabled, "Can select " + text)
 if button != null and not button.disabled:
  button.pressed.emit()

func choose_arcade_levels(panel: Control, game_title: String, in_panel := false) -> void:
 click(panel, "Choose a level or set")
 click(panel, game_title)
 if in_panel:
  var format := find_button(panel, "Play in the panel")
  if format != null:
   format.button_pressed = true

func drive_answer(panel: Control, wrong_first := false) -> void:
 var task: Dictionary = panel.round_questions[panel.cursor]
 if task.kind == "listen":
  if wrong_first:
   for choice: String in task.choices:
    if choice != task.word:
     click(panel, choice)
     check(panel.assisted and panel.cursor == 0, "A miss leaves the exercise open and marks it as assisted")
  click(panel, task.word)
 else:
  var chosen: Array[int] = []
  for tile: String in task.tiles:
   for index in task.choices.size():
    if task.choices[index] == tile and index not in chosen:
     var button: Button = panel.tile_bar.get_child(index)
     button.pressed.emit()
     chosen.append(index)
     break
  check(not panel.check_word.disabled, "A full tile bank enables Check word")
  click(panel, "Check word")
 if panel.mode != "placement":
  click(panel, "Continue")

func arrive(id: String) -> bool:
 var limit := Time.get_ticks_msec() + 15000
 while Time.get_ticks_msec() < limit and game.travel.busy:
  await process_frame
 return game.travel.current_id == id

func test_signal(amplitude: float) -> AudioStreamWAV:
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = 16000
 var raw := PackedByteArray()
 raw.resize(wave.mix_rate * 2)
 for sample in wave.mix_rate:
  raw.encode_s16(sample * 2, roundi(amplitude * sin(TAU * 220.0 * sample / wave.mix_rate) * 32767))
 wave.data = raw
 return wave

func check_sound_box_data(curriculum) -> void:
 var playable := 0
 var consistent := true
 var exercises := {}
 for index in curriculum.lessons.size():
  var tasks: Array[Dictionary] = curriculum.questions("segment", index)
  for task in tasks:
   playable += 1
   consistent = consistent and task.phones.size() == task.spelling.size()
   consistent = consistent and "".join(task.spelling) + str(task.silent) == task.word
   exercises[task.word] = task
 check(playable == 48 and consistent, "All 48 sound-box prompts map each phoneme to one spelling group")
 check(exercises.get("shop", {}).get("spelling") == ["sh", "o", "p"]
  and exercises.get("thick", {}).get("spelling") == ["th", "i", "ck"],
  "SH, TH and CK use one box per sound")
 check(exercises.get("flag", {}).get("spelling") == ["f", "l", "a", "g"]
  and exercises.get("cape", {}).get("phones") == PackedStringArray(["k", "eɪ", "p"]),
  "Blends split into separate consonants and the long vowel takes one box")

func check_speaking_data(curriculum) -> void:
 var expected := [
  ["æ", "æ", "æ"], ["ɪ", "ɪ", "ɪ"], ["ɑ", "ɑ", "ɑ"], ["ʌ", "ʌ", "ʌ"], ["ɛ", "ɛ", "ɛ"],
  ["ʃ", "ʃ", "ʃ"], ["tʃ", "tʃ", "tʃ"], ["θ", "θ", "θ"], ["f l", "s l", "f ɹ"],
  ["eɪ", "oʊ", "aɪ"], ["eɪ", "eɪ", "eɪ"], ["eɪ", "eɪ", "eɪ"], ["oʊ", "oʊ", "oʊ"], ["oʊ", "oʊ", "oʊ"],
  ["i", "i", "i"], ["i", "i", "i"]
 ]
 var valid := true
 for index in curriculum.lessons.size():
  var tasks: Array[Dictionary] = curriculum.questions("speak", index)
  var sounds: Array[String] = []
  for task in tasks:
   var targets: PackedStringArray = []
   for group: int in task.focus:
    if group >= 0 and group < task.phones.size():
     targets.append(task.phones[group])
   sounds.append(" ".join(targets))
   valid = valid and not str(task.cue).is_empty() and ResourceLoader.exists(Curriculum.audio_path(task.word))
  valid = valid and sounds == expected[index]
 check(valid, "All 48 speaking prompts have recordings, cues, and the intended target sounds")

func saved_progress_outside_course(path: String) -> Dictionary:
 var progress: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 progress.erase("course_v1")
 return progress

func check_sound_practice(panel: Control, path: String) -> void:
 var saved_progress := saved_progress_outside_course(path)
 var practiced: int = panel.journal.recent_rounds.size()
 var fireflies: int = panel.journal.fireflies
 panel.open_station("lesson")
 var chooser: OptionButton = panel.body.find_children("*", "OptionButton", true, false).front()
 chooser.select(9)
 chooser.item_selected.emit(9)
 click(panel, "Open lesson")
 click(panel, "Say the sound")
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.mode == "speak" and panel.section_title.text.ends_with("Silent E")
  and panel.back_button.text == "Lesson"
  and labels.any(func(label: Label) -> bool: return label.text == "e · silent" and label.autowrap_mode == TextServer.AUTOWRAP_OFF)
  and labels.any(func(label: Label) -> bool: return label.text == "/eɪ/"),
  "Sound practice highlights the long vowel and shows the silent e separately")
 await key(KEY_L)
 check(panel.audio_reference.stream.resource_path.ends_with("/cape.wav"), "Keyboard L plays the current reference")
 click(panel, "Next word")
 await pad(JOY_BUTTON_Y)
 check(panel.audio_reference.stream.resource_path.ends_with("/hope.wav"), "Gamepad Y plays the next word's reference")
 click(panel, "Next word")
 click(panel, "Finish practice")
 check(find_button(panel, "Back to lesson") != null and panel.microphone.recording == null
  and practiced == panel.journal.recent_rounds.size() and fireflies == panel.journal.fireflies
  and saved_progress_outside_course(path) == saved_progress,
  "Finishing spoken practice uses no recording and preserves saved scores and round history")
 await key(KEY_ENTER)
 check(panel.mode == "lesson" and panel.section_title.text.ends_with("Silent E"), "Sound practice returns to the same lesson")
 panel._introduction(8)
 click(panel, "Say the sound")
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "/f/")
  and labels.any(func(label: Label) -> bool: return label.text == "/l/"),
  "Initial blends show both consonants as separate target sounds")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "lesson" and panel.section_title.text.ends_with("Initial blends"),
  "Gamepad B leaves a speaking prompt for its own lesson")

func check_crystal_rules(curriculum) -> void:
 var sample := Journal.new()
 sample.finish("short-a", "dictation", 2, 2, 3, 100)
 sample.finish("story-sams-cap", "story", 1, 1, 2, 100)
 check(sample.lit_crystals(curriculum.lessons, curriculum.stories).is_empty(),
  "Partial spelling and one story answer leave the crystals dormant")
 sample.finish("short-a", "forge", 3, 2, 3, 100)
 sample.finish("story-the-splash", "story", 1, 0, 2, 100)
 check(sample.lit_crystals(curriculum.lessons, curriculum.stories) == ["spelling", "reading"]
  and sample.fireflies == 10, "Word Forge and correct answers across two stories unlock without extra currency")

func check_placement_data(curriculum) -> void:
 var prompts: Array[Dictionary] = curriculum.questions("placement", 0)
 var practice := {}
 for lesson: Dictionary in curriculum.lessons:
  practice[lesson.example] = true
  for row: Array in lesson.practice:
   practice[row[0]] = true
 var targets := {}
 var valid := true
 for task in prompts:
  var unique := {}
  for choice: String in task.choices:
   unique[choice] = true
  valid = valid and unique.size() == 3 and task.word in unique and task.word not in practice
  targets[task.word] = true
 check(valid and prompts.size() == 30 and targets.size() == 30,
  "Placement uses thirty distinct targets apart from lesson examples and exercises")
 var isolated := Journal.new()
 var results := {}
 for lesson: Dictionary in curriculum.starter_lessons:
  results[lesson.id] = {"matched":2, "missed":0, "skipped":0}
 isolated.finish_placement(curriculum.starter_lessons, results)
 check(isolated.placement == 10, "Two matches per starter pattern preserve the original all-matched result")
 results["short-a"] = {"matched":0, "missed":0, "skipped":3}
 isolated.finish_placement(curriculum.starter_lessons, results)
 check(isolated.placement == -1, "Skips alone yield no placement recommendation")

func miss_placement_word(panel: Control) -> void:
 var task: Dictionary = panel.round_questions[panel.cursor]
 for choice: String in task.choices:
  if choice != task.word:
   click(panel, choice)
   return

func check_listening_check(panel: Control) -> void:
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Start listening check")
 await key(KEY_L)
 check(panel.audio_reference.stream.resource_path.ends_with("/hat.wav")
  and not panel.section_title.text.contains("Short A") and find_button(panel, "Hint") == null,
  "The listening check plays a word before showing any pattern name or hint")
 drive_answer(panel)
 await pad(JOY_BUTTON_Y)
 check(panel.audio_reference.stream.resource_path.ends_with("/ham.wav"), "Gamepad Y plays the new second reference word")
 miss_placement_word(panel)
 check(panel.round_questions[panel.cursor].word == "tan", "A split pair asks the third word for the same pattern")
 drive_answer(panel)
 miss_placement_word(panel)
 miss_placement_word(panel)
 check(panel.round_questions[panel.cursor].word == "cot", "Two misses advance with no third word")
 click(panel, "Skip")
 drive_answer(panel)
 check(panel.round_questions[panel.cursor].word == "dog", "A skip leaves room to try a third word")
 click(panel, "Skip")
 var answered := 0
 while panel.cursor < panel.round_questions.size() and answered < 22:
  drive_answer(panel)
  answered += 1
 var results: Dictionary = panel.journal.placement_results
 check(answered == 14 and panel.journal.placement == 1 and panel.journal.fireflies == 0,
  "Two matches advance early and the first double miss suggests Short I without awarding fireflies")
 check(results.get("short-a") == {"matched":2, "missed":1, "skipped":0}
  and results.get("short-i") == {"matched":0, "missed":2, "skipped":0}
  and results.get("short-o") == {"matched":1, "missed":0, "skipped":2},
  "The completed check records matches, misses and skips separately")
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return "Start with Short I" in label.text)
  and labels.any(func(label: Label) -> bool: return label.text == "More answers needed"),
  "The results show the recommendation and distinguish incomplete patterns")
 click(panel, "Browse lessons")
 var suggested := find_button(panel, "Suggested lesson · Short I")
 check(suggested != null and suggested.has_focus(),
  "The Learning Center promotes the listening check suggestion when no review is due")
 click(panel, "Latest listening check results")
 click(panel, "Open suggested lesson")
 check(panel.section_title.text.ends_with("Short I"), "The saved-results shortcut opens the recommended lesson")
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Start listening check")
 click(panel, "Skip")
 await key(KEY_ESCAPE)
 check(panel.journal.placement_results == results and panel.journal.placement == 1,
  "Leaving a retake midway keeps the previous completed result")

func check_vowel_teams(panel: Control) -> void:
 var saved: RefCounted = panel.journal
 var journal := Journal.new()
 journal.placement = 10
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Suggested lesson · AI vowel team")
 click(panel, "Listen · rain")
 check(panel.audio_reference.stream.resource_path.ends_with("/rain.wav"), "AI opens with a bundled long-A example")
 click(panel, "Start lesson")
 for i in range(3):
  drive_answer(panel)
 check(journal.record("long-a-ai").get("completed", false) and journal.review_schedule(panel.curriculum.lessons).size() == 1,
  "The vowel-team lesson completes and schedules a follow-up review")
 panel.open_station("lesson")
 click(panel, "Suggested lesson · AY vowel team")
 var ay: Array[Dictionary] = panel.curriculum.questions("segment", 11)
 check(ay[0].spelling == ["d", "ay"] and ay[0].phones == PackedStringArray(["d", "eɪ"]),
  "The AY vowel team takes one sound box at the end of day")
 click(panel, "Read Rain at the Bay")
 check(panel.story_lines.size() == 4 and not panel.audio_reference.playing,
  "The AY lesson links to the story before playing narration or asking questions")
 click(panel, "Hear story")
 check(panel.audio_reference.stream.resource_path.ends_with("/story-rain-at-the-bay.wav"), "The mixed AI and AY passage has read-aloud audio")
 click(panel, "Answer questions")
 for answer in ["To the shed", "The rain let up"]:
  click(panel, answer)
  click(panel, "Continue")
 check(journal.record("story-rain-at-the-bay").get("correct", 0) == 2,
  "Answering the two comprehension questions records the new story separately")
 panel.journal = saved

func check_vowel_sort(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var journal := Journal.new()
 var sort_save := path + ".sort"
 journal.load_from(sort_save)
 journal.set_practice_goal("long-a-ai", "dictation", 1)
 panel.journal = journal
 panel.open_station("arcade")
 click(panel, "Vowel Team Sort")
 var tasks: Array[Dictionary] = panel.round_questions
 var word_teams := {"paint":"AI", "train":"AI", "stain":"AI", "drain":"AI",
  "stay":"AY", "day":"AY", "say":"AY", "pay":"AY"}
 var valid := tasks.size() == word_teams.size()
 for task: Dictionary in tasks:
  valid = valid and word_teams.get(task.word) == task.answer and "".join(task.spelling) == task.word
  valid = valid and ResourceLoader.exists(Curriculum.audio_path(task.word))
  word_teams.erase(task.word)
 check(valid and word_teams.is_empty(), "A mixed sort has eight distinct words with correct teams and bundled audio")
 var first: Dictionary = tasks[0]
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(not labels.any(func(label: Label) -> bool: return label.text.to_lower().contains(first.word)),
  "The prompt keeps the written word out of the listening choice")
 await pad(JOY_BUTTON_Y)
 check(panel.audio_reference.stream.resource_path == Curriculum.audio_path(first.word), "Gamepad Y plays the current sort word")
 click(panel, "Hint")
 check(panel.assisted and panel.feedback.text.contains("after long A?") and not panel.revealed,
  "The sort hint points to sound position while keeping the answer hidden")
 click(panel, "AY" if first.answer == "AI" else "AI")
 check(panel.cursor == 0 and not panel.revealed and panel.correct == 0, "A missed sort can be retried on the same word")
 find_button(panel, first.answer).grab_focus()
 await pad(JOY_BUTTON_A)
 labels = panel.body.find_children("*", "Label", true, false)
 check(panel.revealed and panel.independent == 0
  and labels.any(func(label: Label) -> bool: return label.text == first.team)
  and labels.any(func(label: Label) -> bool: return label.text == "/eɪ/"),
  "A correct retry reveals the team's spelling and long A without counting as first try")
 click(panel, "Continue")
 click(panel, "Skip")
 for index in range(2, tasks.size()):
  click(panel, tasks[index].answer)
  click(panel, "Continue")
 var record := journal.record("sort-long-a")
 check(record.total == 8 and record.correct == 7 and record.independent == 6 and journal.fireflies == 0
  and journal.record("long-a-ai").is_empty() and journal.practice_goal.completed == 0,
  "A finished sort tracks successes, skips and first tries separately from lesson rewards and goals")
 var reload := Journal.new()
 reload.load_from(sort_save)
 check(reload.record("sort-long-a") == JSON.parse_string(JSON.stringify(record))
  and reload.recent_rounds.size() == 1 and reload.recent_rounds[0].activity == "sort",
  "The scored sort and its history survive opening the saved journal")
 var result := PracticeExport.write(sort_save + "-exports", panel.curriculum, reload, 1760000000)
 check(result.error == OK, "The sort is available for CSV export")
 if result.error == OK:
  var totals := read_csv(str(result.path).path_join(PracticeExport.TOTALS_FILE))
  var rounds := read_csv(str(result.path).path_join(PracticeExport.ROUNDS_FILE))
  check(totals.any(func(row: PackedStringArray) -> bool:
   return row.slice(0, 7) == PackedStringArray(["sort", "sort-long-a", "AI or AY", "", "8", "7", "6"]))
   and rounds.size() == 2
   and rounds[1].slice(1, 8) == PackedStringArray(["sort", "sort-long-a", "AI or AY", "panel", "8", "7", "6"]),
   "Both CSVs identify the mixed activity with the same totals")
 click(panel, "Back to Practice Arcade")
 check(panel.mode == "arcade", "Finishing from the Arcade offers a return to the Arcade")
 panel._introduction(11)
 click(panel, "Vowel Team Sort · AI or AY")
 var hash := FileAccess.get_sha256(sort_save)
 click(panel, "Skip")
 await key(KEY_ESCAPE)
 check(panel.section_title.text.ends_with("AY vowel team") and FileAccess.get_sha256(sort_save) == hash,
  "Leaving a partial sort returns to the originating lesson with the save untouched")
 panel.journal = saved

func check_long_o(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var journal := Journal.new()
 var sort_save := path + ".sort"
 journal.load_from(sort_save)
 var long_a := journal.record("sort-long-a").duplicate(true)
 panel.journal = journal
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Vowel Team Sort")
 check(find_button(panel, "AI or AY") != null and find_button(panel, "OA or OW") != null,
  "The manual sort picker offers both long-A and long-O sets")
 var ow: int = panel.curriculum.lessons.find_custom(func(lesson: Dictionary) -> bool: return lesson.id == "long-o-ow")
 panel._introduction(ow)
 click(panel, "Vowel Team Sort · OA or OW")
 var words := {"coat":"OA", "goat":"OA", "soap":"OA", "float":"OA", "low":"OW", "show":"OW", "mow":"OW", "slow":"OW"}
 var tasks: Array[Dictionary] = panel.round_questions
 var valid := tasks.size() == words.size()
 for task: Dictionary in tasks:
  valid = valid and task.choices == ["OA", "OW"] and words.get(task.word) == task.answer
  valid = valid and ResourceLoader.exists(Curriculum.audio_path(task.word))
  words.erase(task.word)
 check(valid and words.is_empty(), "The long-O sort has eight distinct words, including float and slow, with bundled audio")
 for task: Dictionary in tasks:
  click(panel, task.answer)
  if task.word == "slow":
   var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
   check(panel.feedback.text == "The word ends with long O."
    and labels.any(func(label: Label) -> bool: return label.text == "/oʊ/"),
    "The OW reveal highlights long O and explains its position")
  click(panel, "Continue")
 var reload := Journal.new()
 reload.load_from(sort_save)
 check(not long_a.is_empty() and reload.record("sort-long-a") == long_a
  and int(reload.record("sort-long-o").get("independent", 0)) == 8
  and reload.recent_rounds[0].topic == "sort-long-o" and reload.recent_rounds[1].topic == "sort-long-a",
  "Both sorts retain separate progress and history in the same journal")
 click(panel, "Back to lesson")
 check(panel.section_title.text.ends_with("OW vowel team"), "The long-O sort returns to the originating OW lesson")
 click(panel, "Read A Goat in the Snow")
 check(panel.story_lines.size() == 4 and not panel.audio_reference.playing,
  "The long-O passage opens with reading time before narration")
 click(panel, "Hear story")
 check(panel.audio_reference.stream.resource_path.ends_with("/story-a-goat-in-the-snow.wav"),
  "The long-O passage plays its own bundled narration")
 click(panel, "Answer questions")
 for answer in ["A coat", "To the shed"]:
  click(panel, answer)
  click(panel, "Continue")
 check(journal.record("story-a-goat-in-the-snow").get("correct", 0) == 2,
  "The two new story questions record comprehension practice")
 panel.journal = saved

func check_long_e(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var journal := Journal.new()
 var sort_save := path + ".sort"
 journal.load_from(sort_save)
 var long_a := journal.record("sort-long-a").duplicate(true)
 var long_o := journal.record("sort-long-o").duplicate(true)
 panel.journal = journal
 var lesson_index: int = panel.curriculum.lessons.find_custom(func(lesson: Dictionary) -> bool: return lesson.id == "long-e-ee")
 panel._introduction(lesson_index)
 click(panel, "Vowel Team Sort · EE or EA")
 var tasks: Array[Dictionary] = panel.round_questions
 var words := {"sea":"see", "see":"see", "meat":"meet", "meet":"meet", "week":"week", "weak":"week", "heel":"heel", "heal":"heel"}
 var valid := tasks.size() == words.size()
 for task: Dictionary in tasks:
  valid = valid and task.audio == words.get(task.word) and task.sentence.count("___") == 1
  valid = valid and task.choices.size() == 2 and task.word in task.choices and task.team in task.spelling
  valid = valid and ResourceLoader.exists(Curriculum.audio_path(task.audio))
  words.erase(task.word)
 check(valid and words.is_empty(), "Eight sentence prompts use four shared homophone recordings")
 for task: Dictionary in tasks:
  if task.word == "sea":
   await key(KEY_L)
   check(panel.sort_sentence.text == "The ship sailed out to the ___."
    and panel.audio_reference.stream.resource_path.ends_with("/see.wav"),
    "The missing word uses the same spoken reference as its contrast")
   click(panel, "Hint")
   check(panel.feedback.text == "Pick the word for a large body of water." and not panel.revealed,
    "The hint helps with meaning before a spelling is selected")
   click(panel, "see")
   check(not panel.revealed and panel.sort_sentence.text.ends_with("___.") and panel.feedback.text.contains("Read the sentence"),
    "Choosing the other homophone keeps the blank available for a retry")
  click(panel, task.word)
  if task.word == "sea":
   var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
   check(panel.sort_sentence.text == "The ship sailed out to the sea."
    and labels.any(func(label: Label) -> bool: return label.text == "/i/"),
    "The correct answer completes the sentence and marks the long-E spelling")
  click(panel, "Continue")
 var reload := Journal.new()
 reload.load_from(sort_save)
 check(reload.record("sort-long-a") == long_a and reload.record("sort-long-o") == long_o
  and int(reload.record("sort-long-e").get("independent", 0)) == 7 and reload.recent_rounds[0].topic == "sort-long-e",
  "The new round stores a separate first-try result without merging the older sorts")
 click(panel, "Back to lesson")
 click(panel, "Read Seeds by the Stream")
 check(panel.story_lines.size() == 4 and not panel.audio_reference.playing, "The long-E story is ready to read before narration")
 click(panel, "Hear story")
 check(panel.audio_reference.stream.resource_path.ends_with("/story-seeds-by-the-stream.wav"), "The long-E story has bundled narration")
 click(panel, "Answer questions")
 for answer in ["On a flat rock", "One seed"]:
  click(panel, answer)
  click(panel, "Continue")
 check(journal.record("story-seeds-by-the-stream").get("correct", 0) == 2, "The new story saves both comprehension answers")
 panel.journal = saved

func check_review_schedule(panel: Control) -> void:
 var saved: RefCounted = panel.journal
 var lessons: Array = panel.curriculum.lessons
 var starter_count: int = panel.curriculum.starter_lessons.size()
 var journal := Journal.new()
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Review schedule")
 check(panel.mode == "schedule" and panel.back_button.has_focus(),
  "An empty schedule focuses the return control")
 await key(KEY_ESCAPE)
 check(panel.mode == "lesson", "Escape returns from the schedule to the Learning Center")
 var now := int(Time.get_unix_time_from_system())
 journal.placement = 9
 journal.skills["silent-e"] = {"completed":true}
 check(journal.next_lesson(lessons, starter_count) == 0,
  "Finishing the final recommended lesson returns to the earliest unfinished lesson")
 journal.placement = 10
 check(journal.next_lesson(lessons, starter_count) == starter_count,
  "An original all-matched result advances to the first extension lesson")
 journal.placement = 2
 journal.skills["short-a"] = {"completed":true, "due":now - 600}
 journal.skills["short-i"] = {"completed":true, "due":now - 86400}
 journal.skills["short-o"] = {"completed":true, "due":now + 43200}
 journal.skills["short-u"] = {"completed":true, "due":now - 600}
 journal.checkpoint = {"lesson":"short-e", "cursor":1, "correct":1, "independent":1}
 panel.open_station("lesson")
 var resume := find_button(panel, "Resume Short E")
 check(resume != null and resume.has_focus(), "A paused lesson takes priority over due reviews")
 journal.checkpoint.clear()
 panel.open_station("lesson")
 var primary := find_button(panel, "Review due · Short I")
 check(primary != null and primary.has_focus() and journal.suggested(lessons, starter_count, now) == 1,
  "The oldest due review takes priority regardless of lesson order")
 click(panel, "Review schedule")
 await process_frame
 var oldest := find_button(panel, "Review Short I")
 var second := find_button(panel, "Review Short A")
 var third := find_button(panel, "Review Short U")
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(oldest != null and second != null and third != null and oldest.has_focus()
  and oldest.get_index() < second.get_index() and second.get_index() < third.get_index(),
  "Due reviews are listed oldest first and ties follow the lesson sequence")
 check(find_button(panel, "Review Short O") == null
  and labels.any(func(label: Label) -> bool: return label.text == "Short O · Within a day"),
  "Future reviews appear separately with their wait time")
 await pad(JOY_BUTTON_DPAD_DOWN)
 check(second != null and second.has_focus(), "The D-pad can select a different due review")
 await pad(JOY_BUTTON_DPAD_UP)
 await pad(JOY_BUTTON_A)
 check(panel.mode == "review" and panel.selected == 1, "Gamepad A starts the chosen review")
 for i in range(3):
  drive_answer(panel)
 check(journal.fireflies == 30 and int(journal.record("short-i").due) >= now + 3 * 86400,
  "Finishing the oldest review keeps the existing bonus and advances its due date")
 await key(KEY_ENTER)
 var remaining := find_button(panel, "Review Short A")
 check(panel.mode == "schedule" and find_button(panel, "Review Short I") == null
  and remaining != null and remaining.has_focus(), "The review result returns to the next due pattern")
 panel.journal = saved
 panel.open_station()
 click(panel, "Progress")
 click(panel, "Review schedule")
 check(panel.mode == "schedule", "Progress links to the schedule")
 panel.open_station()

func check_sound_counting(panel: Control) -> void:
 var spelling: Dictionary = panel.journal.placement_results.duplicate(true)
 var rounds: int = panel.journal.recent_rounds.size()
 var fireflies: int = panel.journal.fireflies
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Sound counting check")
 click(panel, "Start sound counting")
 var prompts: Array[Dictionary] = panel.round_questions
 var lengths := {}
 var words := {}
 var available := true
 for task in prompts:
  var count: int = task.phones.size()
  lengths[count] = int(lengths.get(count, 0)) + 1
  words[task.word] = true
  available = available and ResourceLoader.exists(Curriculum.audio_path(task.word))
 check(prompts.size() == 12 and words.size() == 12 and lengths == {2:2, 3:2, 4:4, 5:4} and available,
  "The check uses twelve audio words with a mix of two, three, four and five sounds")
 if prompts.is_empty():
  return
 var first: String = prompts[0].word
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(not labels.any(func(label: Label) -> bool: return label.text == first)
  and find_button(panel, "Hint") == null and panel.sound_count == 0,
  "The check starts with an empty board and keeps the spelling and training hints hidden")
 await key(KEY_L)
 check(panel.audio_reference.stream.resource_path.ends_with("/%s.wav" % first), "L plays the first counting word")
 await pad(JOY_BUTTON_Y)
 check(panel.audio_reference.playing and panel.cursor == 0, "Y replays the word without submitting")
 await pad(JOY_BUTTON_X)
 await key(KEY_SPACE)
 check(panel.sound_count == 2, "X and Space each mark one sound")
 click(panel, "Undo sound")
 check(panel.sound_count == 1, "Undo removes a sound before submission")
 click(panel, "Undo sound")
 var advances := true
 for index in prompts.size():
  var task := prompts[index]
  var word: String = task.word
  if word in ["up", "hope"]:
   find_button(panel, "Skip").pressed.emit()
  else:
   var count: int = task.phones.size()
   if word in ["at", "stamp"]:
    count -= 1
   for i in range(count):
    find_button(panel, "Add sound").pressed.emit()
   find_button(panel, "Check sounds").pressed.emit()
  advances = advances and panel.cursor == index + 1 and not panel.revealed
 check(advances, "Every answer or skip advances without marking answers during the check")
 var results: Array[Dictionary] = panel.journal.sound_count_results.duplicate(true)
 check(results.size() == 12 and results.count({"word":"at", "lesson":"short-a", "marked":1, "expected":2}) == 1
  and results.count({"word":"up", "lesson":"short-u", "marked":-1, "expected":2}) == 1,
  "The completed result stores the marked count, expected count and skips separately")
 check(panel.journal.recent_rounds.size() == rounds and panel.journal.fireflies == fireflies
  and panel.journal.placement_results == spelling,
  "Counting leaves practice history, fireflies and listening placement intact")
 click(panel, "Review word counts")
 labels = panel.body.find_children("*", "Label", true, false)
 check(panel.mode == "sound_check_words" and labels.any(func(label: Label) -> bool: return label.text == "You marked")
  and labels.any(func(label: Label) -> bool: return label.text == "stamp")
  and labels.any(func(label: Label) -> bool: return label.text == "Skipped"),
  "The word review shows actual counts and skips after the check")
 await key(KEY_ESCAPE)
 click(panel, "Practice Sound Boxes · Short A")
 check(panel.mode == "segment" and panel.selected == 0, "The shortest missed word links to its Sound Boxes practice")
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Latest sound counting results")
 click(panel, "Try again")
 click(panel, "Start sound counting")
 click(panel, "Skip")
 await key(KEY_ESCAPE)
 check(panel.journal.sound_count_results.size() == 12 and panel.journal.sound_count_results == results,
  "Leaving a retake early keeps the previous completed sound check")

func check_spelling_sample(panel: Control) -> void:
 var sound_counts: Array[Dictionary] = panel.journal.sound_count_results.duplicate(true)
 var placements: Dictionary = panel.journal.placement_results.duplicate(true)
 var rounds: int = panel.journal.recent_rounds.size()
 var fireflies: int = panel.journal.fireflies
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Spelling check")
 click(panel, "Start spelling check")
 var prompts: Array[Dictionary] = panel.round_questions
 var patterns := {}
 var words := {}
 var available := true
 for task in prompts:
  patterns[task.lesson] = true
  words[task.word] = true
  available = available and ResourceLoader.exists(Curriculum.audio_path(task.word))
 check(prompts.size() == 12 and words.size() == 12 and patterns.size() == 10 and available,
  "The spelling check samples all ten patterns with twelve distinct recordings")
 if prompts.is_empty():
  return
 var first: String = prompts[0].word
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.dictation_input.entry.text.is_empty() and panel.dictation_input.check.disabled
  and find_button(panel, "Hint") == null and find_button(panel, "Show spelling") == null
  and not labels.any(func(label: Label) -> bool: return label.text == first),
  "Spelling starts with a blank entry and keeps the target and hints hidden")
 await key(KEY_F6)
 check(panel.audio_reference.stream.resource_path.ends_with("/%s.wav" % first), "F6 plays the current spelling reference")
 await key(KEY_L, "l")
 check(panel.dictation_input.entry.text == "l", "L types the letter during the spelling check")
 await pad(JOY_BUTTON_Y)
 check(panel.dictation_input.entry.text == "l" and panel.cursor == 0
  and panel.audio_reference.stream.resource_path.ends_with("/%s.wav" % first), "Gamepad Y replays without changing the draft")
 await key(KEY_BACKSPACE)
 await pad(JOY_BUTTON_X)
 await pad(JOY_BUTTON_A)
 check(panel.dictation_input.keyboard.visible and panel.dictation_input.entry.text == "a",
  "Gamepad X opens the alphabet and A enters the selected letter")
 await pad(JOY_BUTTON_X)
 await key(KEY_BACKSPACE)
 check(panel.dictation_input.entry.text.is_empty(), "Closing the alphabet puts the text cursor after the entered letter")
 var advanced := true
 for position in prompts.size():
  var word: String = prompts[position].word
  if word in ["fun", "spin"]:
   find_button(panel, "Skip").pressed.emit()
  elif word == "lid":
   for letter in "LID":
    await key(letter.unicode_at(0), letter)
   await key(KEY_ENTER)
  else:
   var attempt: String = {"hat":"het", "dime":"dim"}.get(word, word)
   panel.dictation_input.entry.text = attempt
   panel.dictation_input.entry.text_changed.emit(attempt)
   panel.dictation_input.check.pressed.emit()
  advanced = advanced and panel.cursor == position + 1 and not panel.revealed
 check(advanced, "Submitting or skipping advances without per-word feedback")
 var results: Array[Dictionary] = panel.journal.spelling_check_results.duplicate(true)
 check(results.size() == 12 and results.has({"word":"lid", "lesson":"short-i", "attempt":"lid"})
  and results.has({"word":"hat", "lesson":"short-a", "attempt":"het"})
  and results.has({"word":"fun", "lesson":"short-u", "attempt":""}),
  "The journal saves normalized typed attempts, misses and skips")
 check(panel.journal.recent_rounds.size() == rounds and panel.journal.fireflies == fireflies
  and panel.journal.sound_count_results == sound_counts and panel.journal.placement_results == placements,
  "The spelling check preserves practice totals and the two existing checks")
 click(panel, "Review spellings")
 labels = panel.body.find_children("*", "Label", true, false)
 check(panel.mode == "spelling_check_words" and labels.any(func(label: Label) -> bool: return label.text == "het")
  and labels.any(func(label: Label) -> bool: return label.text == "hat")
  and labels.any(func(label: Label) -> bool: return label.text == "Skipped"),
  "The review shows the expected and typed spelling with skips listed separately")
 await key(KEY_ESCAPE)
 click(panel, "Practice Word Dictation · Short A")
 check(panel.mode == "dictation" and panel.selected == 0,
  "The results link to Word Dictation for the first pattern with a miss")
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Latest spelling check results")
 click(panel, "Try again")
 click(panel, "Start spelling check")
 click(panel, "Skip")
 await key(KEY_ESCAPE)
 check(panel.journal.spelling_check_results == results,
  "An abandoned spelling retake preserves the latest completed check")

func check_practice_plan(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var snapshot := FileAccess.get_sha256(path)
 var sample := Journal.new()
 panel.journal = sample
 panel.open_station("lesson")
 click(panel, "Practice plan")
 var start := find_button(panel, "Start listening check")
 check(panel.mode == "plan" and start != null and start.has_focus()
  and find_button(panel, "Take sound counting check") != null and find_button(panel, "Take spelling check") != null,
  "The plan offers each check before results exist and focuses the first action")
 await key(KEY_ENTER)
 check(panel.mode == "placement" and panel.cursor == 0, "The focused plan action starts listening")
 sample.placement = 1
 panel.open_station("lesson")
 click(panel, "Practice plan")
 check(find_button(panel, "Open Short I lesson") != null, "An earlier recommendation-only save still links to its lesson")
 var all_matched := {}
 for lesson: Dictionary in panel.curriculum.starter_lessons:
  all_matched[lesson.id] = {"matched":2, "missed":0, "skipped":0}
 sample.finish_placement(panel.curriculum.starter_lessons, all_matched)
 sample.sound_count_results.append({"word":"up", "lesson":"short-u", "marked":-1, "expected":2})
 sample.spelling_check_results.append({"word":"lid", "lesson":"short-i", "attempt":"lid"})
 panel.open_station("lesson")
 click(panel, "Practice plan")
 check(find_button(panel, "Listening results") != null and find_button(panel, "Retake sound counting check") != null
  and find_button(panel, "Spelling results") != null and find_button(panel, "Sound Boxes ·") == null,
  "Matched or skipped results lead back to their check without suggesting a missed pattern")

 panel.journal = saved
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Practice plan")
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "Short I had 2 missed words in the listening check.")
  and labels.any(func(label: Label) -> bool: return label.text == "You marked 1 in “at”. It has 2 sounds.")
  and labels.any(func(label: Label) -> bool: return label.text == "You entered “het” for “hat”."),
  "The three recommendations show their own saved evidence")
 click(panel, "Open Short I lesson")
 check(panel.mode == "lesson" and panel.section_title.text.ends_with("Short I"),
  "The listening row opens the suggested lesson")
 panel.open_station("lesson")
 click(panel, "Practice plan")
 click(panel, "Sound Boxes · Short A")
 check(panel.mode == "segment" and panel.selected == 0, "The counting row starts the suggested Sound Boxes round")
 panel.open_station("lesson")
 click(panel, "Practice plan")
 click(panel, "Word Dictation · Short A")
 check(panel.mode == "dictation" and panel.selected == 0, "The spelling row starts the suggested Word Dictation round")
 panel.open_station("lesson")
 click(panel, "Practice plan")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "lesson" and FileAccess.get_sha256(path) == snapshot,
  "Leaving the plan returns to the Learning Center and the check results stay untouched")

func check_study_focus(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".study-focus"
 var file := FileAccess.open(fixture, FileAccess.WRITE)
 var spelling := [{"word":"hat", "lesson":"short-a", "attempt":"het"}]
 file.store_string(JSON.stringify({"version":1, "spelling_check_results":spelling}))
 file.close()
 var journal := Journal.new()
 journal.load_from(fixture)
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Focus")
 check(journal.study_focus.is_empty() and find_button(panel, "Try two-syllable words") != null
  and find_button(panel, "Take spelling check") != null,
  "An older save offers direct longer-word practice and the existing spelling check")
 click(panel, "Add spelling check target · Short A")
 check(journal.study_focus == [{"activity":"dictation", "topic":"short-a"}],
  "The saved spelling check can pin its suggested practice target")
 click(panel, "Choose focus areas")
 var mode_menu: OptionButton = panel.body.get_node("StudyActivity")
 mode_menu.grab_focus()
 await pad(JOY_BUTTON_DPAD_RIGHT)
 await pad(JOY_BUTTON_DPAD_RIGHT)
 var topics: OptionButton = panel.body.get_node("StudyTopic")
 check(mode_menu.get_item_text(mode_menu.selected) == "Decode made-up words"
  and topics.item_count == panel.curriculum.lessons.size(),
  "Gamepad selection changes the activity and replaces the word-set picker")
 select_study_topic(topics, "initial-blends")
 click(panel, "Add to focus")
 click(panel, "Add to focus")
 check(journal.study_focus.size() == 2 and "already in Word Study Focus" in panel.footer.text,
  "Adding the same activity and topic twice keeps a single target")
 mode_menu = panel.body.get_node("StudyActivity")
 mode_menu.select(0)
 mode_menu.item_selected.emit(0)
 topics = panel.body.get_node("StudyTopic")
 select_study_topic(topics, "decode-prefix-ing")
 click(panel, "Add to focus")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 check(reopened.study_focus.size() == 3 and reopened.spelling_check_results == spelling,
  "Reloading keeps all three selected targets and the earlier spelling result")
 panel.journal = reopened
 panel.open_station("lesson")
 var focus := find_button(panel, "Word Study Focus · 3 selected")
 check(focus != null and focus.has_focus(), "Saved selections focus Word Study in the Learning Center")
 await key(KEY_ENTER)
 click(panel, "Read longer words · Prefixes + -ing")
 check(panel.mode == "syllables" and panel.section_title.text.ends_with("Prefixes + -ing")
  and panel.back_button.text == "Word Study Focus",
  "The selected longer-word set starts directly from Word Study Focus")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "study", "Back returns to the selected study targets")
 click(panel, "Decode made-up words · Initial blends")
 check(panel.mode == "decode" and panel.selected == Journal.lesson_index(panel.curriculum.lessons, "initial-blends"),
  "Decoding starts on the requested spelling pattern")
 for index in panel.round_questions.size():
  click(panel, "Skip")
 click(panel, "Back to Word Study Focus")
 click(panel, "Spell from audio · Short A")
 check(panel.mode == "dictation" and panel.round_questions[0].kind == "dictation",
  "The spelling target opens the chosen Word Dictation round")
 await key(KEY_ESCAPE)
 click(panel, "Choose focus areas")
 click(panel, "Remove")
 reopened.load_from(fixture)
 check(reopened.study_focus.size() == 2 and reopened.study_focus[0].activity == "decode",
  "Removing one selection keeps the other saved targets")
 panel.journal = saved
 panel.open_station("lesson")

func select_study_topic(topics: OptionButton, id: String) -> void:
 for index in topics.item_count:
  if topics.get_item_metadata(index) == id:
   topics.select(index)
   return

func check_word_study_check(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".word-check"
 var journal := Journal.new()
 journal.load_from(fixture)
 journal.fireflies = 9
 journal.placement = 2
 journal.add_study_focus("decode", "initial-blends")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Check")
 click(panel, "Start Form A")
 var has_word := func(word: String) -> bool:
  for label: Label in panel.body.find_children("*", "Label", true, false):
   if word in label.text:
    return true
  return false
 check(not has_word.call("trail") and find_button(panel, "Independent").disabled,
  "Dictation keeps the word private until the helper reveals it")
 await pad(JOY_BUTTON_A)
 check(has_word.call("trail") and not find_button(panel, "Independent").disabled,
  "The controller reveals a word and sentence for the helper")
 click(panel, "Target needed help")
 check(journal.word_check.next_prompt().word == "claim" and not has_word.call("claim"),
  "Target help offers a fresh word in the same spelling pattern")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 check(panel.mode == "word_check" and reopened.word_check.draft.marks == {"ai-spelling":["H"]},
  "Pause keeps the draft and no completed check is recorded")
 click(panel, "Resume Form A")
 for attempt in 3:
  click(panel, "Show helper word")
  click(panel, "Target needed help")
 check(has_word.call("faip") and not has_word.call("Rhymes"),
  "Reading starts after dictation with the prompt visible and the helper note private")
 click(panel, "Independent")
 click(panel, "Target needed help")
 click(panel, "Target needed help")
 check(panel.mode == "word_check_results" and reopened.word_check.draft.is_empty(),
  "The completed check closes the draft and shows results")
 var results := reopened.word_check.observations.duplicate(true)
 check(results["ai-spelling"].marks == ["H", "H"] and results["ai-reading"].marks == ["I"]
  and results["closed-reading"].marks == ["H", "H"] and results["closed-spelling"].marks == ["H", "H"],
  "The check keeps reading and spelling observations separate")
 check(panel.body.get_node_or_null("Pin_ai_reading") == null and panel.body.get_node_or_null("Pin_ai_spelling") != null
  and reopened.study_focus == [{"activity":"decode","topic":"initial-blends"}],
  "Only repeated difficulty suggests a target and family selections stay in place")
 click(panel, "Open longer-word spelling practice on paper")
 check(panel.mode == "word_check_paper" and has_word.call("pigpen"), "Longer-word spelling opens its helper-led paper activity")
 await key(KEY_ESCAPE)
 panel.body.get_node("Pin_closed_reading").pressed.emit()
 check(reopened.study_focus.has({"activity":"syllables","topic":"decode-closed"}) and reopened.study_focus.size() == 2
  and panel.body.get_node("Pin_closed_reading").disabled and reopened.fireflies == 9 and reopened.placement == 2,
  "Pinning one suggested route leaves earlier focus, rewards, and starter placement intact")

 var retry := Journal.new()
 retry.load_from(fixture)
 check(retry.word_check.observations == results and retry.study_focus.size() == 2,
  "Completed observations and selected focus areas reopen from disk")
 retry.word_check.start("B")
 for code in ["S", "S", "H", "I", "S"]:
  retry.word_check.mark(code)
 retry.word_check.finish(12345)
 check(retry.word_check.observations["ai-spelling"] == results["ai-spelling"]
  and retry.word_check.observations["ai-reading"].marks == ["H", "I"],
  "A skipped retake preserves earlier evidence and mixed results do not inherit old marks")
 panel.journal = reopened
 click(panel, "Open Word Study Focus")
 click(panel, "Read longer words · Two closed syllables")
 check(panel.mode == "syllables" and panel.selected == Journal.lesson_index(panel.curriculum.syllable_sets, "decode-closed"),
  "The pinned route starts the exact longer-word practice set")
 panel.open_station("lesson")
 click(panel, "Word Study Check")
 click(panel, "Start Form B")
 click(panel, "Skip")
 await key(KEY_ESCAPE)
 click(panel, "Discard unfinished check")
 click(panel, "Discard this check")
 check(reopened.word_check.draft.is_empty() and reopened.word_check.observations == results
  and find_button(panel, "Rehearse Form B") != null,
  "Discarding a retake preserves saved results and marks that form as seen")
 click(panel, "Rehearse Form B")
 for i in 4:
  click(panel, "Skip")
 check(panel.mode == "word_check_results" and has_word.call("Rehearsal complete")
  and reopened.word_check.observations == results,
  "Repeating a used form with skips keeps all prior observations")

 panel.journal = saved
 panel.open_station("lesson")

func comparison_cells(panel: Control, key: String) -> Array:
 var tables: Array[Node] = panel.body.find_children("*", "GridContainer", false, false)
 if tables.is_empty():
  return []
 var cells := tables[0].get_children().map(func(label: Label) -> String: return label.text)
 var index := cells.find(key)
 return cells.slice(index + 1, index + 3) if index > 0 else []

func check_word_study_course(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".course"
 var journal := Journal.new()
 journal.load_from(fixture)
 journal.fireflies = 12
 journal.add_study_focus("decode", "initial-blends")
 var state := journal.course
 check(state.available() and state.catalog.lessons.size() == 125 and state.catalog.chapters.size() == 12
  and state.catalog.checks.size() == 125, "The packaged course opens every lesson and both check forms")
 var text := func(value: String) -> bool:
  for label: Label in panel.body.find_children("*", "Label", true, false):
   if value in label.text:
    return true
  return false
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Browse word lessons")
 var chapter_name := ""
 for chapter: Dictionary in state.catalog.chapters:
  if chapter.id == "09":
   chapter_name = chapter.name
 click(panel, chapter_name)
 click(panel, "Two closed parts")
 check(text.call("rabbit") and text.call("basket"), "The exact noncompound lesson shows its model and guided words")
 click(panel, "Try spelling with a helper")
 check(not text.call("muffin"), "A course practice word stays hidden until the helper reveals it")
 click(panel, "Show helper word")
 check(text.call("muffin"), "The helper can dictate the actual longer word")
 click(panel, "Read a sentence")
 check(text.call("A rabbit hid in the basket"), "The lesson carries the pattern into a sentence")

 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Choose a course check")
 click(panel, "Check ai and two closed parts")
 click(panel, "Start course Form A")
 check(not text.call("paid") and not state.exposures.has("paid"), "Opening Form A neither displays nor consumes a hidden word")
 await pad(JOY_BUTTON_A)
 check(text.call("paid the fee") and state.exposures.has("paid"), "Revealing the dictation word reserves the specific item")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.next_prompt().word == "paid" and not state.rehearsal(state.next_prompt()),
  "A saved reservation resumes as the same first presentation")
 click(panel, "Resume course check")
 for code: String in ["H","H"]:
  click(panel, "Show helper word")
  click(panel, state.MARKS[code])
 check(panel.mode == "course_check_break", "Two spelling difficulties offer a break before the next word")
 click(panel, "Continue check")
 click(panel, "Show helper word")
 click(panel, state.MARKS["I"])
 check(text.call("main") and not text.call("Look for ai"), "The reading prompt appears after dictation without the private key")
 for code: String in ["I","H","H"]:
  click(panel, state.MARKS[code])
 check(state.observations["F050.spell"].marks == ["H","H"] and state.observations["F089.read"].marks == ["H","H"]
  and panel.body.get_node_or_null("CourseGoal_F050_read") == null
  and panel.body.get_node_or_null("CourseGoal_F089_spell") == null, "Only the two confirmed directions produce course suggestions")
 check(state.goals.is_empty() and reopened.study_focus.size() == 1 and reopened.fireflies == 12,
  "The course check leaves selection, legacy focus, and fireflies to their existing controls")
 reopened.path = fixture.path_join("blocked.json")
 panel.body.get_node("CourseGoal_F089_read").pressed.emit()
 check(state.goals.is_empty() and "could not be saved" in panel.footer.text,
  "A failed pin leaves the course suggestion available")
 reopened.path = fixture
 panel.body.get_node("CourseGoal_F089_read").pressed.emit()
 panel.body.get_node("CourseFocus_F050_spell").pressed.emit()
 check(state.goals == ["F089.read"] and reopened.study_focus.has({"activity":"dictation","topic":"long-a-ai"}),
  "The exact longer-word course goal and the optional AI dictation target save separately")
 click(panel, "Open My Course Plan")
 click(panel, "Two closed parts · Reading")
 check(text.call("plastic") and not text.call("backpack"), "The plan opens the actual noncompound reading practice")
 var completed := state.observations.duplicate(true)
 var restored := Journal.new()
 restored.load_from(fixture)
 var saved_course := restored.course
 check(saved_course.goals == ["F089.read"] and saved_course.observations == completed
  and restored.word_check.observations.is_empty(), "Course progress reopens beside the original pilot fields")
 check(saved_course.start("A", ["F050"]) and saved_course.present() and saved_course.rehearsal(saved_course.next_prompt()),
  "A previously presented item is marked as rehearsal in a later attempt")
 for code: String in ["I","S"]:
  saved_course.mark(code)
 saved_course.finish(12345)
 check(saved_course.observations == completed and saved_course.start("A", ["F089"]),
  "Rehearsal preserves evidence and other items remain available")
 saved_course.draft = {}
 saved_course.record_exposure("Try a metal NAIL.")
 saved_course.start("B", ["F050"])
 saved_course.present()
 check(saved_course.rehearsal(saved_course.next_prompt()), "A course word surfaced outside the check is marked as rehearsal")
 restored.course.restore({"version":9,"goals":["F089.read"]})
 panel.journal = restored
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 check(text.call("different version") and panel.journal.fireflies == 12 and restored.course.snapshot().version == 9,
  "An unsupported course section stays intact while legacy progress remains usable")
 panel.journal = saved
 panel.open_station("lesson")

func check_targeted_course_session(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".course-targeted"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 check(not state.start("A", ["F109"], ["read"])
  and not state.start("A", ["F061", "F061"])
  and not state.start("A", ["F050", "F061", "F109"]), "The journal rejects unsupported, duplicate and oversized checks")
 state.start("A", ["F050"])
 var old_save: Dictionary = state.snapshot().duplicate(true)
 old_save.draft.erase("directions")
 state.restore(old_save)
 check(state.draft.get("directions") == ["spell", "read"] and state.next_prompt().get("word") == "paid",
  "A course check from the earlier save resumes with both directions")
 state.draft = {}
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Choose a course check")
 check(find_button(panel, "Continue with selected patterns").disabled, "At least one pattern is needed")
 var chapters: OptionButton = panel.body.get_node("CheckChapter")
 chapters.select(4)
 chapters.grab_focus()
 await pad(JOY_BUTTON_DPAD_RIGHT)
 check(chapters.selected == 5, "The gamepad changes the check chapter")
 select_study_topic(panel.body.get_node("CheckPattern"), "F061")
 click(panel, "Add pattern")
 chapters = panel.body.get_node("CheckChapter")
 chapters.select(9)
 chapters.item_selected.emit(9)
 select_study_topic(panel.body.get_node("CheckPattern"), "F109")
 click(panel, "Add pattern")
 check(find_button(panel, "Add pattern").disabled, "The picker caps a session at two patterns")
 for button: Button in panel.body.find_children("*", "Button", true, false):
  if button.tooltip_text == "Remove Possession or plural":
   button.pressed.emit()
   break
 check(not find_button(panel, "Add pattern").disabled, "Removing a pattern frees a selection")
 select_study_topic(panel.body.get_node("CheckPattern"), "F109")
 click(panel, "Add pattern")
 click(panel, "Continue with selected patterns")
 await key(KEY_ESCAPE)
 check(find_button(panel, "Add pattern").disabled, "Backing out of the form keeps both selected patterns")
 click(panel, "Continue with selected patterns")
 var modes: OptionButton = panel.body.get_node("CheckDirections")
 modes.grab_focus()
 await pad(JOY_BUTTON_DPAD_RIGHT)
 check(modes.get_selected_metadata() == ["read"], "A gamepad can switch the check to reading only")
 click(panel, "Start course Form B")
 check(state.draft.get("lessons") == ["F061", "F109"] and state.next_prompt().get("direction") == "read"
  and find_button(panel, "Show helper word") == null, "The reading-only form begins without a dictation prompt")
 click(panel, state.MARKS["H"])
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.draft.get("directions") == ["read"] and state.next_prompt().get("index") == 1,
  "A reading-only check resumes on its saved follow-up")
 click(panel, "Resume course check")
 click(panel, state.MARKS["H"])
 check(state.observations.keys() == ["F061.read"] and state.goals.is_empty() and state.draft.is_empty()
  and panel.body.get_node_or_null("CourseFocus_F061_read") == null,
  "The mixed reading session records only the eligible observation without choosing practice")
 click(panel, "Choose practice for My Course Plan")
 check(state.goals == ["F061.read"], "A helper can explicitly select practice for the new observation")
 await key(KEY_ESCAPE)
 click(panel, "Saved course check results")
 click(panel, "Oa")
 check(panel.body.get_node_or_null("CourseGoal_F061_read") != null
  and panel.body.get_node_or_null("CourseGoal_F061_spell") == null, "Saved results reopen the sampled directions")
 check(state.start("A", ["F109"], ["spell"]) and state.next_prompt().get("word") == "cat's"
  and state.record_exposure("one cat’s tail") and state.present() and state.rehearsal(state.next_prompt()),
  "Possessive punctuation is sampled in spelling and smart apostrophes count toward rehearsal")
 panel.journal = saved
 panel.open_station("lesson")

func check_course_print_history(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".course-print"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 check(state.start("A", ["F044"], ["read"]) and state.present() and state.mark("I") and state.finish(125),
  "A previous fresh reading remains available for comparison")
 var previous: Dictionary = state.observations.duplicate(true)
 panel.journal = journal
 panel.open_station("lesson")
 state.start("B", ["F044"], ["read"])
 click(panel, "Word Study Course")
 click(panel, "Resume course check")
 check(state.next_prompt().get("word") == "line" and not state.rehearsal(state.next_prompt()),
  "An unseen word is fresh when the check first presents it")
 await key(KEY_ESCAPE)
 panel._arcade_levels("story", true)
 check(not state.exposures.has("gust"), "Browsing stories leaves unopened text out of the word history")
 click(panel, "The Kite at the Lake")
 check(state.exposures.has("gust") and state.rehearsal(state.next_prompt()),
  "Printed story words include a word already reserved by the paused check")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.exposures.has("gust") and state.rehearsal(state.next_prompt()),
  "Reopening the journal preserves both printed words and the reservation's rehearsal status")
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Resume course check")
 var notice := func(text: String) -> bool:
  for label: Label in panel.body.find_children("*", "Label", true, false):
   if text in label.text:
    return true
  return false
 check(notice.call("This word has appeared before"), "The resumed prompt tells the helper that the word is rehearsal")
 click(panel, state.MARKS["H"])
 click(panel, state.MARKS["H"])
 check(state.observations == previous and notice.call("Rehearsal words count as practice"),
  "Rehearsal preserves the earlier observation and explains the result")

 panel._start_round("crossing", panel._lesson_index("short-o"))
 check(state.exposures.has("pat") and not state.exposures.has("leg"),
  "A printed distractor counts while an option from a later exercise stays unexposed")

 var dictation: Array[Dictionary] = [{"kind":"dictation", "lesson":panel._lesson_index("long-a-ai"),
  "word":"paint", "spelling":["p","ai","n","t"], "phones":PackedStringArray(["p","eɪ","n","t"]), "silent":""}]
 panel._begin_round("dictation", dictation)
 click(panel, "Listen")
 check(panel.audio_reference.playing and not state.exposures.has("paint"),
  "Playing an audio-only sample keeps the spelling out of print history")
 panel.dictation_input.entry.text = "nine"
 panel.dictation_input.submitted.emit("nine")
 click(panel, "Show spelling")
 check(state.exposures.has("paint") and not state.exposures.has("nine"),
  "Revealing the expected spelling records it without recording the learner's typed attempt")
 panel.journal = saved
 panel.open_station("lesson")

func check_focused_pattern_course(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".focused-pattern"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var ids := ["F016.initial","F016.final","F073.aw","F073.au"]
 var loaded := ids.all(func(id: String) -> bool: return state.catalog.focused_checks.has(id))
 check(loaded, "The bundled bank has separate focused checks for both sh positions and vowel spellings")
 if not loaded:
  return
 for id: String in ids:
  check(state.catalog.prompt(id, "A", "spell", 0).id.begins_with("focus.1." + id),
   "The focused item has a versioned identity for " + id)
 state.start("A", ["F073"], ["read"])
 state.present()
 state.mark("I")
 state.finish(123)
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Focused checks")
 click(panel, "The vowel spelling au")
 var text := func(value: String) -> bool:
  for label: Label in panel.body.find_children("*", "Label", true, false):
   if value in label.text:
    return true
  return false
 click(panel, "Open this practice with a helper")
 check(text.call("between consonants") and text.call("The sauce is hot"), "The exact focus has its own model and transfer")
 await key(KEY_ESCAPE)
 var modes: OptionButton = panel.body.get_node("CheckDirections")
 modes.select(1)
 click(panel, "Start course Form B")
 check(text.call("daunt") and not text.call("local vowel mergers"),
  "The check shows the au item and keeps its criterion in the private helper note")
 click(panel, "Show helper note")
 check(text.call("local vowel mergers"), "The helper can open the criterion for the exact vowel team")
 click(panel, state.MARKS["H"])
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.next_prompt().get("id") == "focus.1.F073.au.B.read.1" and state.next_prompt().get("word") == "fraud",
  "Resuming retains the exact team, direction, form and follow-up")
 click(panel, "Resume course check")
 click(panel, state.MARKS["H"])
 check(state.observations.has("F073.read") and state.observations["F073.au.read"].marks == ["H","H"]
  and not state.observations.has("F073.aw.read") and state.goals.is_empty(),
  "Two words in au establish an observation specific to that team and direction")
 click(panel, "Choose practice for My Course Plan")
 var saved_result := Journal.new()
 saved_result.load_from(fixture)
 var course := saved_result.course
 var restored_visits: Array = course.focused_visits.get("F073.au.read", [])
 check(course.goals == ["F073.au.read"] and course.observations == state.observations
  and restored_visits.size() == 1 and restored_visits[0].form == "B"
  and restored_visits[0].items.map(func(item: Dictionary) -> String: return item.word) == ["daunt","fraud"],
  "The focused goal and visit survive restart alongside the broader observation")
 click(panel, "View focused visits")
 check(text.call("Form B") and text.call("Target needed help / Target needed help"),
  "Visit history keeps the form and both helper marks")
 await key(KEY_ESCAPE)
 click(panel, "Open My Course Plan")
 click(panel, "The vowel spelling au · Reading")
 check(text.call("Build launch from parts") and not text.call("Box aw"),
  "The saved target opens the matching practice card")
 check(course.start("A", ["F073.au"], ["read"]) and course.present() and course.mark("O"),
  "The other form can make a separate visit for the same direction")
 course.finish(124)
 var visits: Array = course.focused_visits["F073.au.read"]
 check(visits.size() == 2 and visits[0].form == "B" and visits[1].form == "A" and visits[1].items[0].mark == "O"
  and course.observations["F073.au.read"].form == "B",
  "A later unrelated difficulty keeps both visits and the earlier focused observation")
 panel.journal = saved
 panel.open_station("lesson")

func check_focused_menu_navigation(panel: Control, applications := false) -> void:
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Word applications" if applications else "Focused checks")
 await process_frame
 var scroll := panel.body.get_parent() as ScrollContainer
 var entries: Array[Node] = panel.body.find_children("*", "Button", false, false)
 var catalog = panel.journal.course.catalog
 var count: int = catalog.focused_checks.keys().filter(func(id: String) -> bool:
  return not catalog.is_recall(id) and catalog.is_application(id) == applications).size()
 var title := "word applications" if applications else "focused checks"
 check(entries.size() >= (22 if applications else 29) and entries.size() == count,
  "The game lists all published %s" % title)
 if entries.size() < 2:
  return
 var visited: Array[Node] = [panel.get_viewport().gui_get_focus_owner()]
 for index in range(1, entries.size()):
  await pad(JOY_BUTTON_DPAD_DOWN)
  visited.append(panel.get_viewport().gui_get_focus_owner())
 check(visited == entries and scroll.scroll_vertical > 0, "The D-pad visits all %d %s and scrolls" % [entries.size(), title])
 var last_title: String = entries.back().text
 var preceding_title: String = entries[entries.size() - 2].text
 await pad(JOY_BUTTON_A)
 check(panel.mode == "course_form" and find_button(panel, "Start course Form A") != null,
  "The last off-screen entry opens the form from the controller")
 await pad(JOY_BUTTON_B)
 var focus := panel.get_viewport().gui_get_focus_owner() as Button
 var mode := "course_applications" if applications else "course_focused"
 check(panel.mode == mode and focus != null and focus.text == last_title and scroll.scroll_vertical > 0,
  "Back restores the chosen entry and brings it back into view")
 await key(KEY_UP)
 focus = panel.get_viewport().gui_get_focus_owner() as Button
 check(focus != null and focus.text == preceding_title, "Keyboard arrows can continue from the restored check")
 panel.open_station("lesson")

func check_joining_course(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".focused-joining"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F089.join"
 check(state.catalog.is_join(id), "The bundled joining check is indexed with its part-specific protocol")
 if not state.catalog.is_join(id):
  return
 var invalid := state.Catalog.new()
 var course_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 bank.focus.routes[id].forms.A.read[0].parts = ["pic", "net"]
 check(invalid.load_pair(course_data, bank) and not invalid.has_check(id) and invalid.has_check("F089"),
  "A mismatched part pair disables only the joining route")
 var text := func(value: String) -> bool:
  for label: Label in panel.body.find_children("*", "Label", true, false):
   if value in label.text:
    return true
  return false
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Focused checks")
 click(panel, "Join two closed written parts")
 var options: OptionButton = panel.body.get_node("CheckDirections")
 options.select(1)
 click(panel, "Start course Form A")
 var part_mark := str(state.JOIN_MARKS["C"])
 var join_mark := str(state.JOIN_MARKS["H"])
 check(text.call("picnic") and not text.call("pic · nic") and find_button(panel, part_mark).disabled
  and not state.mark("C"), "The learner sees the whole word first and a part mark needs a part check")
 click(panel, "Check parts privately")
 check(text.call("pic · nic") and not find_button(panel, part_mark).disabled,
  "The helper gets the two written parts after the first attempt")
 click(panel, part_mark)
 check(state.draft.is_empty() and not state.observations.has(id + ".read")
  and find_button(panel, "Choose practice for My Course Plan") == null and text.call("Try each part on its own"),
  "A component difficulty completes that direction with a part review and no joining suggestion")
 click(panel, "View focused visits")
 check(text.call(part_mark) and state.focused_visits[id + ".read"][0].items[0].parts_checked,
  "Visit history keeps the component mark and the checked-parts flag")
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Focused checks")
 click(panel, "Join two closed written parts")
 options = panel.body.get_node("CheckDirections")
 options.select(2)
 click(panel, "Start course Form B")
 check(not text.call("insect") and not state.check_parts(), "Spelling starts with the word and its parts hidden")
 click(panel, "Show helper word")
 check(text.call("insect") and not text.call("in · sect") and not state.mark("H"),
  "Revealing the whole dictation word does not reveal the parts or enable a joining mark")
 click(panel, "Check parts privately")
 check(text.call("in · sect") and text.call("spelling covered"), "The helper gets the separate dictation parts")
 click(panel, join_mark)
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.next_prompt().get("id") == "focus.1.F089.join.B.spell.1"
  and state.draft.get("checked_parts", {}).has("focus.1.F089.join.B.spell.0"),
  "Restart preserves the valid follow-up and its first part check")
 click(panel, "Resume course check")
 check(not text.call("helmet"), "A resumed dictation follow-up keeps the new word private")
 click(panel, "Show helper word")
 click(panel, "Check parts privately")
 click(panel, join_mark)
 check(state.observations[id + ".spell"].marks == ["H","H"]
  and panel.body.get_node_or_null("CourseGoal_F089_join_spell") != null
  and panel.body.get_node_or_null("CourseGoal_F089_join_read") == null,
  "Two distinct words support a joining suggestion only for the sampled direction")
 click(panel, "Choose practice for My Course Plan")
 click(panel, "Open My Course Plan")
 click(panel, "Join two closed written parts · Spelling")
 check(text.call("keep both parts in order") and text.call("Dictate muffin"),
  "The selected joining goal opens the matching practice")
 check(state.start("A", [id], ["spell"]) and state.present() and state.check_parts() and state.mark("H")
  and state.present() and state.check_parts() and state.mark("C"), "A second example can reveal an uncertain component")
 state.finish(1234)
 var visits: Array = state.focused_visits[id + ".spell"]
 check(visits.size() == 2 and visits[1].items[1].mark == "C"
  and state.observations[id + ".spell"].form == "B" and state.goals == [id + ".spell"],
  "The mixed visit preserves the earlier observation and chosen practice")
 panel.journal = saved
 panel.open_station("lesson")

func check_ownership_course(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".ownership"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F109.many"
 var ids := ["F109.plural","F109.one",id]
 var loaded := ids.all(func(key: String) -> bool: return state.catalog.is_ownership(key))
 check(loaded and not state.start("A", [id], ["read"]),
  "All three ownership routes are available with written choice and dictation")
 if not loaded:
  return
 check(state.catalog.tokens("the horses’ tails and ‘horses’") == ["the","horses'","tails","and","horses"],
  "The same normalization handles printed possessives and quoted plurals")
 var text := func(value: String) -> bool:
  for label: Label in panel.body.find_children("*", "Label", true, false):
   if value in label.text:
    return true
  return false
 var mark_meaning := str(state.OWNERSHIP_MARKS["M"])
 var mark_spelling := str(state.OWNERSHIP_MARKS["H"])
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Focused checks")
 click(panel, "Several owners, regular plural")
 var options: OptionButton = panel.body.get_node("CheckDirections")
 options.select(1)
 click(panel, "Start course Form A")
 check(text.call("Both ___ tails moved.") and not text.call("More than one horse")
  and find_button(panel, "Show helper key").disabled and state.exposures.has_all(["horses","horses'","horse's"]),
  "The sentence presents all three alternatives and keeps the helper key covered")
 click(panel, "horses")
 check(not text.call("Written answer") and find_button(panel, mark_spelling).disabled,
  "Choosing a written form does not show the answer or score it")
 click(panel, "Show helper key")
 click(panel, mark_meaning)
 var route := id + ".meaning"
 var first: Dictionary = state.focused_visits[route][0].items[0]
 check(text.call("Meaning unclear") and state.draft.is_empty() and state.observations.is_empty()
  and first.mark == "M" and first.options.size() == 3 and first.choice == "horses",
  "Unclear meaning is saved as a separate observation of the visit")

 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Focused checks")
 click(panel, "Several owners, regular plural")
 options = panel.body.get_node("CheckDirections")
 options.select(1)
 click(panel, "Start course Form B")
 click(panel, "shop's")
 click(panel, "Show helper key")
 check(not state.mark("H"), "A written error requires separate confirmation of number and ownership")
 click(panel, "Confirm number and ownership")
 click(panel, mark_spelling)
 click(panel, "divers")
 click(panel, "Show helper key")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 var follow := state.next_prompt()
 check(follow.get("id") == "focus.1.F109.many.B.meaning.1" and state.written_choice(follow) == "divers"
  and state.ownership_key_opened(follow) and not state.choose_written_option("divers'"),
  "Restart preserves the exact written selection and its private review state")
 click(panel, "Resume course check")
 check(not text.call("Written answer") and find_button(panel, "divers'").disabled,
  "The resumed choice keeps the key covered and preserves the first response")
 click(panel, "Show helper key")
 click(panel, "Confirm number and ownership")
 click(panel, mark_spelling)
 check(state.observations[route].marks == ["H","H"] and state.focused_visits[route].size() == 2
  and panel.body.get_node_or_null("CourseGoal_F109_many_meaning") != null and state.goals.is_empty(),
  "Two written errors with clear meaning suggest practice for the exact ownership form")
 click(panel, "Choose practice for My Course Plan")
 click(panel, "Open My Course Plan")
 click(panel, "Several owners, regular plural · Written choice")
 check(text.call("pigs’ bowls"), "The written-choice goal opens the matching ownership practice")

 check(state.start("A", ["F109.one"], ["spell"]), "Single-owner spelling uses its own paper dictation")
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Resume course check")
 check(not text.call("cat's") and find_button(panel, mark_meaning).disabled,
  "Dictation keeps its target and response controls covered until the helper reveals it")
 click(panel, "Show helper word")
 check(text.call("one cat's tail") and find_button(panel, mark_spelling).disabled,
  "Dictation shows the target privately and waits for the meaning check")
 click(panel, mark_meaning)
 check(state.focused_visits["F109.one.spell"][0].items[0].word == "cat's"
  and not state.observations.has("F109.one.spell"), "The paper visit keeps the noun and unclear meaning separate")

 check(state.start("A", ["F109.plural"], ["meaning"]) and state.present()
  and state.choose_written_option("frogs") and state.open_ownership_key(state.next_prompt())
  and state.confirm_ownership_meaning() and not state.mark("H") and state.mark("I") and state.finish(1234),
  "An independently correct written choice can be recorded after meaning is confirmed")
 panel.journal = saved
 panel.open_station("lesson")

func check_word_applications(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".word-application"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F048.roles"
 var count := state.catalog.focused_checks.keys().filter(func(key: String) -> bool: return state.catalog.is_application(key)).size()
 check(count >= 22 and state.catalog.is_application(id), "The published single-example word applications load")
 if not state.catalog.is_application(id):
  return
 var invalid := state.Catalog.new()
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 bank.focus.routes[id].forms.B.read[0].lines = ["This sentence omits the target."]
 check(invalid.load_pair(course, bank) and not invalid.has_check(id) and invalid.has_check("F041.dull"),
  "An invalid contextual passage disables only the affected application")

 var labels := func() -> Array:
  return panel.body.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Word applications")
 check(panel.mode == "course_applications" and panel.body.find_children("*", "Button", false, false).size() == count,
  "The Word applications menu lists the single-example activities separately")
 click(panel, "The same se word in two contexts")
 var modes: OptionButton = panel.body.get_node("CheckDirections")
 modes.select(1)
 click(panel, "Start course Form B")
 var lines := ["Will you close the gate?", "The gate is close to the road."]
 var words: Array = labels.call()
 var cue: String = state.next_prompt().context
 check(words.find(lines[0]) >= 0 and words.find(lines[1]) == words.find(lines[0]) + 1
  and "close" not in words and cue not in words, "The reader sees both unmarked lines in order and the helper note stays private")
 check(state.exposures.has_all(["close","gate"]) and not state.rehearsal(state.next_prompt()),
  "Displaying the passage records its target and other course words as exposure")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.next_prompt().get("id") == "focus.1.F048.roles.B.read.0" and state.exposures.has("gate")
  and not state.rehearsal(state.next_prompt()), "Restart preserves the contextual turn and its original exposure status")
 click(panel, "Resume course check")
 click(panel, "Show helper note")
 check(cue in labels.call(), "The helper can reveal the pronunciation contrast on request")
 click(panel, "Word needs practice")
 var key_id := id + ".read"
 var visit: Dictionary = state.focused_visits[key_id][0]
 check(state.draft.is_empty() and not state.observations.has(key_id) and state.goals.is_empty()
  and visit.items.size() == 1 and visit.items[0].mark == "H" and visit.items[0].lines == lines,
  "A difficulty ends the one-item visit without a follow-up or an assigned goal")
 click(panel, "Open guided practice")
 check("Try it in context" in labels.call(), "The word application links to its guided practice")
 await key(KEY_ESCAPE)
 click(panel, "Keep this activity in My Course Plan")
 var final_save := Journal.new()
 final_save.load_from(fixture)
 check(final_save.course.goals == [key_id] and final_save.course.focused_visits[key_id].size() == 1,
  "The exact reading activity and visit survive restart after a voluntary choice")

 check(state.start("A", ["F043"], ["spell"]) and state.present()
  and state.next_prompt().word == "gate" and state.rehearsal(state.next_prompt()),
  "A word printed in the passage is rehearsal when later prompted by a different lesson")
 state.mark("I")
 state.finish(1234)
 check(state.start("A", ["F030.ic"]) and state.present() and state.mark("H")
  and state.next_prompt().get("direction") == "read" and state.next_prompt().get("index") == 0,
  "In a two-direction application, a spelling difficulty advances to the first reading item")
 panel.journal = saved
 panel.open_station("lesson")

func check_word_recall(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".word-recall"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F124.said"
 var route := id + ".spell"
 var historical_day := "2000-01-01"
 var catalog = state.catalog
 var ids: Array = catalog.focused_checks.keys().filter(func(key_id: String) -> bool: return catalog.is_recall(key_id))
 check(ids.size() >= 25 and id in ids and "F075.through" in ids,
  "The word recall catalog includes the irregular word lists and vowel examples")
 if id not in ids:
  return
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 var invalid := state.Catalog.new()
 bank.focus.routes[id].forms.B.read[0].word = "say"
 check(invalid.load_pair(course, bank) and not invalid.has_check(id) and invalid.has_check("F125.friend"),
  "Changing the word across forms excludes only the invalid recall activity")
 check(not state.start("A", [id], ["spell"]) and not state.start_recall(id, "A", "meaning")
  and not state.start_recall(id, "B", "spell", true), "Recall requires its one-direction setup and a prior sample for Form B")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Word recall")
 check(panel.mode == "course_recall" and panel.body.find_children("*", "Button", false, false).size() == ids.size(),
  "Word recall lists its own authored activities")
 click(panel, catalog.title(id))
 var picker: OptionButton = panel.body.get_node("RecallDirections")
 await pad(JOY_BUTTON_DPAD_RIGHT)
 check(picker.get_selected_metadata() == ["spell"] and find_button(panel, "Later-day recall").disabled,
  "The D-pad selects paper spelling and Form B remains disabled before Form A")
 await pad(JOY_BUTTON_DPAD_DOWN)
 await pad(JOY_BUTTON_A)
 var initial := state.next_prompt()
 var label_text := func() -> Array:
  return panel.body.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
 check(initial.get("word") == "said" and initial.get("direction") == "spell" and "said" not in label_text.call(),
  "Form A starts with one spelling word and the helper key is covered")
 click(panel, "Show helper word")
 click(panel, "Independent")
 var first: Dictionary = state.focused_visits.get(route, [{}])[0]
 check(state.draft.is_empty() and state.observations.is_empty() and state.goals.is_empty() and first.get("form") == "A"
  and first.get("day") == Time.get_date_string_from_system() and not state.start_recall(id, "B", "spell", true),
  "A first sample saves one dated visit without a second word, suggested goal, or same-day Form B")
 if first.is_empty():
  panel.journal = saved
  return
 first.day = historical_day
 state.recall_exposure_days.said = historical_day
 check(state.earlier_recall_day(id, "spell") == historical_day and state.earlier_recall_day(id, "read").is_empty()
  and not state.start_recall(id, "B", "spell"), "A dated sample qualifies only the matching direction and requires confirmation")
 panel.course_view.show_home()
 click(panel, "Word recall")
 click(panel, catalog.title(id))
 check(find_button(panel, "Later-day recall").disabled, "The current direction has no earlier reading sample")
 await pad(JOY_BUTTON_DPAD_RIGHT)
 click(panel, "Later-day recall")
 check(panel.mode == "course_recall_confirm" and state.draft.is_empty(), "Form B setup waits for the helper to confirm")
 await key(KEY_ESCAPE)
 check(panel.mode == "course_recall_form" and not find_button(panel, "Later-day recall").disabled,
  "Back from confirmation restores the spelling direction")
 click(panel, "Later-day recall")
 click(panel, "Confirm later day and start Form B")
 click(panel, "Show helper word")
 check(state.draft.get("earlier_sample_day") == historical_day and not state.rehearsal(state.next_prompt()),
  "The earlier sample is linked and the same planned word can be recalled without a rehearsal mark")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.draft.get("earlier_sample_day") == historical_day and state.next_prompt().get("id") == "focus.1.F124.said.B.spell.0"
  and not state.rehearsal(state.next_prompt()), "Restart preserves the later visit, exact prompt, and presentation status")
 click(panel, "Resume course check")
 click(panel, "Show helper word")
 click(panel, "Word needs practice")
 var visits: Array = state.focused_visits[route]
 check(visits.size() == 2 and visits[1].earlier_sample_day == historical_day and visits[1].items[0].mark == "H"
  and state.draft.is_empty() and state.observations.is_empty() and state.goals.is_empty(),
  "Later difficulty ends the visit without a follow-up or an automatic practice choice")
 click(panel, "View focused visits")
 check(label_text.call().any(func(value: String) -> bool: return value.contains("Form A · " + historical_day))
  and label_text.call().any(func(value: String) -> bool: return value.contains("Form B · ")),
  "Reading the visit history shows both dates for the exact word and direction")
 await key(KEY_ESCAPE)
 click(panel, "Keep this activity in My Course Plan")
 check(state.goals == [route] and Journal.new().course.earlier_recall_day(id, "spell").is_empty(),
  "Practice is an explicit choice, and another player has no earlier sample")
 check(state.start_recall(id, "B", "spell", true) and state.present() and state.rehearsal(state.next_prompt())
  and state.mark("R"), "A repeated word today is rehearsal and the helper can flag a cued attempt")
 state.finish(1234)
 check(state.focused_visits[route].back().items[0].rehearsal, "Rehearsal is saved with the exact visit")
 var through := "F075.through"
 check(state.record_exposure("The frog jumped through the ring.") and state.start_recall(through, "A", "read")
  and state.present() and state.rehearsal(state.next_prompt()), "Other course text can make a same-day recall rehearsal")
 panel.journal = saved
 panel.open_station("lesson")

func check_private_word_review(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".word-review"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F073.au"
 var route := id + ".read"
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 var comparison_word := state.catalog.prompt("F050", "A", "read", 0).word as String
 var after := "Compare with " + comparison_word + " after recording."
 var prompts: Array = bank.focus.routes[id].forms.B.read
 prompts[0].focus_part = ["d", "au", "nt"]
 prompts[0].after = after
 prompts[1].focus_part = ["fr", "au", "d"]
 check(state.catalog.load_pair(course, bank) and state.Catalog.review_details(
  {"word":"daunt","focus_part":["d","ae","nt"], "after":after}).is_empty(),
  "The optional review data must reconstruct the recorded word")
 check(state.review_fields("F087.middle", "read") == ["pronunciation", "stress", "meaning"]
  and state.review_fields("F087.middle", "spell") == ["spelling", "meaning"],
  "Review distinguishes spelling from pronunciation and adds stress to the relevant reading skills")
 panel.journal = journal
 panel.open_station("lesson")
 check(state.start("B", [id], ["read"]), "A reviewed pattern keeps the normal setup")
 click(panel, "Word Study Course")
 click(panel, "Resume course check")
 var captions := func() -> Array:
  return panel.body.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
 check("daunt" in captions.call() and after not in captions.call() and panel.body.find_children("*", "RichTextLabel").is_empty()
  and not state.exposures.has(comparison_word), "The learner sees the plain word before any review")
 click(panel, "Show helper note")
 check(after not in captions.call() and panel.body.find_children("*", "RichTextLabel").is_empty(),
  "The first-pass helper key keeps the post-response comparison covered")
 click(panel, "Target needed help")
 check("fraud" in captions.call() and after not in captions.call(), "The follow-up starts before the first turn is reviewed")
 click(panel, "Skip")
 click(panel, "View focused visits")
 check(find_button(panel, "Review turn 1 privately") != null and find_button(panel, "Review turn 2 privately") == null,
  "A completed answer offers private review and a skipped turn offers none")
 click(panel, "Review turn 1 privately")
 check(panel.mode == "course_turn_review" and "daunt" not in captions.call() and after not in captions.call(),
  "The review opens with the word and comparison covered")
 var response: LineEdit = panel.body.get_node("CourseReviewResponse")
 response.grab_focus()
 await key(KEY_L, "l")
 check(response.text == "l", "The activity replay shortcut leaves typed letters in the response field")
 response.text = "dont"
 var vowel: OptionButton = panel.body.get_node("Review_pronunciation")
 vowel.grab_focus()
 await pad(JOY_BUTTON_DPAD_RIGHT)
 await pad(JOY_BUTTON_DPAD_RIGHT)
 var meaning: OptionButton = panel.body.get_node("Review_meaning")
 meaning.select(2)
 click(panel, "Save review notes")
 check(vowel.get_item_text(vowel.selected) == "Local variant", "The D-pad can record a pronunciation separately")
 check(not state.exposures.has(comparison_word), "Saving notes keeps the comparison unexposed")
 click(panel, "Show word and comparison")
 var highlighted: RichTextLabel = panel.body.find_child("CourseReviewWord", true, false)
 check(highlighted != null and highlighted.get_parsed_text() == "daunt" and after in captions.call()
  and state.exposures.has(comparison_word), "Revealing the private comparison shows the exact word and registers the new text")
 check(state.observations[route].marks == ["H","S"] and state.goals.is_empty(),
  "Review preserves the original observations and voluntary practice")
 await pad(JOY_BUTTON_B)
 var focus := panel.get_viewport().gui_get_focus_owner() as Button
 check(panel.mode == "course_focus_visits" and focus != null and focus.text == "Review turn 1 privately",
  "Returning from review restores focus to the same saved turn")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 var visits: Array = reopened.course.focused_visits.get(route, [])
 var noted := reopened.course.review_turn(visits[0], 0) if not visits.is_empty() else {}
 check(noted.get("review_notes") == {"response":"dont", "pronunciation":"Local variant", "meaning":"Check meaning"}
  and noted.get("focus_part") == ["d","au","nt"] and noted.get("mark") == "H",
  "Reload preserves the exact spelling segment and only the selected notes with the original mark")
 check(Journal.new().course.focused_visits.is_empty(), "Another player begins without these private notes")
 panel.journal = saved
 panel.open_station("lesson")

func check_subject_vocabulary(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".subject-vocabulary"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F123.family"
 check(state.catalog.secondary_cards.size() >= 12 and state.catalog.secondary_cards.has(id),
  "The subject vocabulary menu has the authored roots, stress and word families")
 if not state.catalog.secondary_cards.has(id):
  return
 var card: Dictionary = state.catalog.secondary_cards[id]
 var form: Dictionary = card.forms.A
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 bank.focus.secondary[id].forms.B.passage = "The focus term is missing."
 var invalid := state.Catalog.new()
 check(invalid.load_pair(course, bank) and not invalid.secondary_cards.has(id)
  and invalid.secondary_cards.has("F120.port") and invalid.has_check("F050"),
  "A malformed subject vocabulary form leaves other cards and course checks available")
 state.start("A", ["F050"], ["spell"])
 state.add_goal("F050", "read")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Subject vocabulary")
 check(panel.body.find_children("*", "Button", false, false).size() == state.catalog.secondary_cards.size(),
  "All twelve subjects are visible in the browser")
 click(panel, card.title)
 click(panel, "Start Form A")
 var visible_text := func() -> Array:
  return panel.body.find_children("*", "Label", true, false).filter(
   func(label: Label) -> bool: return label.visible).map(func(label: Label) -> String: return label.text)
 var dictation: String = form.word + "\n" + form.cue
 check(dictation not in visible_text.call() and not state.exposures.has(form.word),
  "The dictation key starts covered")
 await pad(JOY_BUTTON_A)
 check(dictation in visible_text.call() and state.exposures.has(form.word),
  "The helper can reveal dictation with the controller")
 click(panel, "Show reading words")
 check(visible_text.call() == form.read and state.exposures.has_all(form.read),
  "The learner sees only the unmarked isolated words")
 click(panel, "Show passage")
 check(visible_text.call() == [form.passage] and state.exposures.has(form.term),
  "The learner sees only the unmarked passage")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.secondary_draft == {"id":id,"form":"A","step":"passage"} and state.next_prompt().lesson == "F050",
  "Reload resumes the subject passage and preserves the separate course check")
 click(panel, "Resume subject vocabulary")
 check(visible_text.call() == [form.passage], "The saved passage resumes without a helper key")
 click(panel, "Return to helper")
 check(form.question not in visible_text.call() and panel.mode == "course_secondary_cover",
  "Returning from the passage puts a cover screen before helper observations")
 click(panel, "Open private observations")
 var key_text: String = form.answer + "\n" + form.note
 check(form.question in visible_text.call() and key_text not in visible_text.call(),
  "The helper can ask the meaning question with its key covered")
 click(panel, "Show answer privately")
 check(key_text in visible_text.call(), "The answer and discussion cue can be revealed privately")
 var response: LineEdit = panel.body.get_node("SubjectVocabularyResponse")
 response.grab_focus()
 await key(KEY_L, "l")
 check(response.text == "l", "Typing in a response works with the replay shortcut assigned to L")
 response.text = "related word"
 var spelling: OptionButton = panel.body.get_node("SubjectVocabulary_spelling")
 spelling.grab_focus()
 await pad(JOY_BUTTON_DPAD_RIGHT)
 (panel.body.get_node("SubjectVocabulary_stress") as OptionButton).select(3)
 (panel.body.get_node("SubjectVocabulary_meaning") as OptionButton).select(2)
 await pad(JOY_BUTTON_B)
 var paused := Journal.new()
 paused.load_from(fixture)
 panel.journal = paused
 state = paused.course
 check(state.secondary_result(id, "A").is_empty() and state.secondary_draft.get("notes", {}).get("response") == "related word",
  "Pause preserves the observations in the draft before a result is saved")
 click(panel, "Resume subject vocabulary")
 click(panel, "Open private observations")
 check((panel.body.get_node("SubjectVocabulary_meaning") as OptionButton).selected == 2
  and key_text not in visible_text.call(), "Resuming a partial record restores choices and covers the helper answer")
 click(panel, "Save observations")
 var first := state.secondary_result(id, "A")
 check(first.get("notes") == {"spelling":"Independent","stress":"Uncertain","meaning":"Needed support","response":"related word"}
  and state.secondary_result(id, "B").is_empty() and state.secondary_draft.is_empty(),
  "Only the selected observations are stored on Form A")
 check(state.observations.is_empty() and state.secondary_goals.is_empty() and state.goals == ["F050.read"],
  "Subject vocabulary saves no score or automatic practice assignment")
 click(panel, "Review Form A observations")
 click(panel, "Open private observations")
 check((panel.body.get_node("SubjectVocabulary_stress") as OptionButton).selected == 3,
  "Reopening Form A shows the saved stress observation")
 (panel.body.get_node("SubjectVocabulary_stress") as OptionButton).select(0)
 click(panel, "Save observations")
 click(panel, "Open guided practice")
 click(panel, "Choose this family for My Course Plan")
 var final_save := Journal.new()
 final_save.load_from(fixture)
 check(final_save.course.secondary_goals == [id] and final_save.course.goals == ["F050.read"]
  and not final_save.course.secondary_result(id,"A").notes.has("stress")
  and Journal.new().course.secondary_records.is_empty(),
  "Edits and the voluntary family choice survive reload without reaching a different player")
 panel.course_view.show_home()
 click(panel, "My Course Plan")
 click(panel, card.title)
 check(card.teach in visible_text.call() and card.transfer in visible_text.call(),
  "My Course Plan opens the saved family’s guided practice")
 await key(KEY_ESCAPE)
 var family_remove: Button = panel.body.find_child("PracticeRemove_subject_F123_family", true, false)
 family_remove.pressed.emit()
 check(state.secondary_goals.is_empty() and state.goals == ["F050.read"],
  "Removing the family keeps existing course practice choices")
 panel.journal = saved
 panel.open_station("lesson")

func check_guided_vowel_practice(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".guided-vowel-practice"
 var journal := Journal.new()
 journal.load_from(fixture)
 panel.journal = journal
 var state := journal.course
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Long vowels & final e")
 check(panel.mode == "course_guided_menu" and panel.body.find_children("*", "Button", false, false).size() == 19,
  "Long vowels and final e opens all 19 vowel practice cards")
 var ea: Dictionary = state.catalog.review_cards.get("F054", {})
 var final_e: Dictionary = state.catalog.review_cards.get("F044", {})
 if ea.is_empty() or final_e.is_empty():
  panel.journal = saved
  return
 click(panel, ea.title)
 var text := func(value: String) -> bool:
  return panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
   return value in label.text)
 check(text.call(ea.line) and not text.call(ea.look) and state.exposures.has("team"),
  "The learner sees the reading line first and its visible words count as practice")
 await key(KEY_ESCAPE)
 click(panel, final_e.title)
 click(panel, "Show helper notes")
 check(text.call(final_e.repair) and not state.exposures.has("give"),
  "Opening private helper notes leaves unshared examples out of exposure history")
 click(panel, "Record all examples as shared")
 check(state.exposures.has("give") and state.draft.is_empty() and state.observations.is_empty(),
  "Sharing examples records exposure without creating assessment marks")
 click(panel, "Keep guided practice in My Course Plan")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 check(reopened.course.goals.has("F044.guided") and reopened.course.exposures.has("give") and
  reopened.course.exposures.has("team") and Journal.new().course.goals.is_empty(),
  "Vowel practice and exposure reopen for the active player")
 panel.journal = reopened
 panel.course_view.show_home()
 click(panel, "My Course Plan")
 click(panel, final_e.title)
 check(text.call(final_e.line) and not text.call(final_e.repair),
  "Reopening a saved practice card starts on the learner sentence")
 panel.journal = saved

func check_guided_course_practice(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".guided-course-practice"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F121"
 var guided_goal := id + ".guided"
 var count: int = state.catalog.review_cards.size()
 check(count >= 42 and state.catalog.review_cards.has(id),
  "The course loads all published guided practice cards")
 if not state.catalog.review_cards.has(id):
  return
 var card: Dictionary = state.catalog.review_cards[id]
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 bank.focus.review_cards[id].teach = ""
 bank.focus.erase("routes")
 var invalid := state.Catalog.new()
 check(invalid.load_pair(course, bank) and not invalid.review_cards.has(id) and invalid.observation_lessons.has(id)
  and invalid.review_cards.has("F123") and invalid.has_check("F050"),
  "Guided cards survive missing focused routes and a malformed card keeps its broad observation policy")
 check(state.add_goal(id, "read") and state.add_goal("F109", "read") and not state.add_goal("F001", "guided")
  and not state.add_goal("F096.le", "guided"), "Guided choices are recorded only for known teaching cards")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Guided practice")
 check(panel.mode == "course_guided_menu" and panel.body.find_children("*", "Button", false, false).size() == count,
  "The game lists every guided card independently of course checks")
 click(panel, state.catalog.title("F123"))
 check(state.draft.is_empty() and state.observations.is_empty() and panel.mode == "course_guided_card",
  "A helper can open a teaching card without a check or recorded difficulty")
 await key(KEY_ESCAPE)
 await key(KEY_ESCAPE)
 check(state.start("A", [id], ["read"]), "The original broad sample remains available")
 panel.course_view.show_home()
 click(panel, "Resume course check")
 var text := func(value: String) -> bool:
  return panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
   return value in label.text)
 check(text.call("geometry") and not text.call(card.look) and not state.exposures.has("writing"),
  "Neither the learner view nor the browser exposed the selected card ahead of the sample")
 click(panel, "Show helper note")
 check(text.call(card.look) and not text.call(card.teach), "The observation cue is private and the model waits until practice")
 click(panel, "Word needed help")
 click(panel, "Word needed help")
 check(state.observations[id + ".read"].marks == ["H","H"] and text.call("Lesson observation")
  and find_button(panel, "Choose practice for My Course Plan") == null and guided_goal not in state.goals,
  "Two difficulties stay a lesson observation without an inferred practice suggestion")
 click(panel, "Open guided practice")
 check(text.call(card.look) and text.call(card.teach) and text.call(card.apply) and state.exposures.has("writing"),
  "Opening guided practice shows the observation cue, model and application and records exposure")
 click(panel, "Keep guided practice in My Course Plan")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "course_results", "Back from the card returns to the completed check")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.goals == [id + ".read", "F109.read", guided_goal] and state.exposures.has("writing")
  and Journal.new().course.goals.is_empty(),
  "The voluntary card, earlier reading goals and new exposure survive reload in this player only")
 panel.course_view.show_home()
 click(panel, "My Course Plan")
 click(panel, "Guided practice")
 check(panel.mode == "course_guided_card" and text.call(card.teach), "My Course Plan reopens the exact guided card")
 await key(KEY_ESCAPE)
 var remove: Button = panel.body.find_child("PracticeRemove_F121_guided", true, false)
 remove.pressed.emit()
 check(state.goals == [id + ".read", "F109.read"], "Removing the card keeps previously chosen reading goals")
 check(state.start("A", ["F096.le"], ["read"]), "A narrower check from a reviewed lesson still starts independently")
 panel.course_view.show_home()
 click(panel, "Resume course check")
 click(panel, "Target needed help")
 click(panel, "Target needed help")
 check(state.observations["F096.le.read"].marks == ["H","H"] and find_button(panel, "Choose practice for My Course Plan") != null,
  "An exact spelling check can still offer its own specific practice")
 panel.journal = saved
 panel.open_station("lesson")

func check_reserved_ea_family(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".ea-family"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 check(state.catalog.ea_families.size() == 3, "The published ea spelling families are available to reserve")
 if state.catalog.ea_families.size() != 3:
  return
 var invalid := state.Catalog.new()
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 bank.focus.routes["F077.steak"].transfer += " Try daybreak."
 check(invalid.load_pair(course, bank) and invalid.ea_families.is_empty() and invalid.has_check("F077.steak"),
  "If a sibling model contains a reserved family, ordinary word practice remains available")
 var legacy := Journal.new()
 legacy.course.restore({"version":1,"exposures":["outbreak"]})
 check(legacy.course.ea_exposures.get("break") == "outbreak" and not legacy.course.can_reserve_ea("break"),
  "A former save’s recorded compound blocks reservation")
 check(state.record_exposure("The stonebreakers stopped for lunch.") and state.ea_exposures.get("break") == "stonebreakers"
  and state.can_reserve_ea("great"), "Words outside the prompt bank can still appear in family history")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Reserve an ea family")
 check(find_button(panel, "Reserve the break") == null and find_button(panel, "Reserve the great") != null,
  "The private browser offers only families without a recorded encounter")
 click(panel, "Reserve the steak")
 var labels := func() -> Array:
  return panel.body.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
 var preview := "\n".join(labels.call())
 check("break" in preview and "great" in preview and "steak" not in preview
  and state.ea_exposures.has("great") and not state.ea_exposures.has("steak"), "The teaching screen presents only the two siblings")
 check(find_button(panel, "Sample reading").disabled and find_button(panel, "Sample spelling").disabled
  and not state.start_ea("steak", "spell", false), "A helper must explicitly confirm teaching and earlier history")
 await pad(JOY_BUTTON_A)
 await pad(JOY_BUTTON_DPAD_DOWN)
 var selection := panel.get_viewport().gui_get_focus_owner() as Button
 check(selection != null and selection.text == "Sample spelling", "The D-pad can choose paper spelling after confirming the models")
 await pad(JOY_BUTTON_A)
 check(not state.ea_draft.shown and not state.ea_exposures.has("steak") and labels.call().size() == 1
  and find_button(panel, "Independent").disabled, "Starting the sample keeps the spelling covered and leaves it unconsumed")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 click(panel, "Resume ea sample")
 check(state.ea_draft == {"root":"steak","direction":"spell","shown":false,"rehearsal":false}
  and "steak" not in labels.call(), "Reload resumes the exact unshown spelling sample")
 await pad(JOY_BUTTON_A)
 check(state.ea_draft.shown and state.ea_exposures.get("steak") == "steak"
  and "steak" in labels.call() and state.catalog.ea_families.steak.cue in labels.call(),
  "Opening the private key stores the encounter and shows the original spelling prompt")
 await pad(JOY_BUTTON_B)
 var shown_save := Journal.new()
 shown_save.load_from(fixture)
 panel.journal = shown_save
 state = shown_save.course
 click(panel, "Resume ea sample")
 check(state.ea_draft.shown and not state.ea_draft.rehearsal and "steak" not in labels.call(),
  "A shown sample resumes with its original flag and the spelling covered again")
 click(panel, "Show helper word")
 click(panel, "Word needed help")
 var result: Dictionary = state.ea_observations.get("steak", {})
 check(result.get("form") == "Base" and result.get("direction") == "spell" and result.get("mark") == "H"
  and result.get("rehearsal") == false and state.ea_draft.is_empty(), "The single mark ends the sample as a Base observation")
 check(state.observations.is_empty() and state.focused_visits.is_empty() and state.goals.is_empty()
  and not state.start_ea("steak", "read", true), "A Base observation leaves ordinary course results alone and uses both directions")
 check(state.start("A", ["F077.steak"], ["read"]) and state.next_prompt().word == "steakhouse",
  "Ordinary application practice remains available after the reserved sample")
 var reader := Journal.new()
 reader.load_from(fixture + ".reader")
 panel.journal = reader
 state = reader.course
 check(state.can_reserve_ea("break") and state.ea_observations.is_empty(), "A different player has their own exposure history")
 panel.course_view.show_home()
 click(panel, "Reserve an ea family")
 click(panel, "Reserve the break")
 click(panel, "Confirm earlier history and these two models")
 click(panel, "Sample reading")
 check(labels.call() == ["break"] and state.ea_draft.shown, "Reading shows exactly the bare word with no helper phrase")
 click(panel, "Already seen or supplied")
 check(state.ea_observations.get("break", {}).get("rehearsal") == true and labels.call().any(
  func(label: String) -> bool: return label.contains("Rehearsal")), "A supported attempt is kept as rehearsal")
 var before_open := Journal.new().course
 check(before_open.start_ea("break", "spell", true) and before_open.finish_ea("S") and before_open.can_reserve_ea("break"),
  "Skipping before opening leaves the family available")
 before_open.start_ea("break", "spell", true)
 before_open.record_exposure("daybreak")
 check(not before_open.present_ea() and not before_open.ea_draft.shown,
  "A matching exposure during a pause blocks the unshown target")
 var after_open := Journal.new().course
 after_open.start_ea("steak", "read", true)
 after_open.present_ea()
 after_open.ea_draft = {}
 after_open.restore(JSON.parse_string(JSON.stringify(after_open.snapshot())))
 check(after_open.ea_observations.is_empty() and not after_open.can_reserve_ea("steak"),
  "Discarding an opened sample keeps the reservation used after restart")
 panel.journal = saved
 panel.open_station("lesson")

func check_practice_finder(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".practice-finder"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Find practice")
 var query: LineEdit = panel.body.get_node("CoursePracticeQuery")
 await key(KEY_L, "l")
 check(query.text == "l", "The finder accepts normal typing with the replay shortcut assigned to L")
 var set_query := func(value: String) -> void:
  var search: LineEdit = panel.body.get_node("CoursePracticeQuery")
  search.text = value
  search.text_changed.emit(value)
 var entries := func() -> Array:
  return panel.body.get_node("CoursePracticeResults").find_children("*", "Button", false, false)
 set_query.call("daunt")
 check(entries.call().is_empty() and state.exposures.is_empty(), "A private check word cannot be looked up in the teaching browser")
 set_query.call("r-controlled")
 check(not entries.call().is_empty(), "A term used in assessment reports finds the matching vowel chapter")
 var id := "F073.au"
 var title := state.catalog.title(id) + " · Focused skill"
 set_query.call("AU")
 check(find_button(panel, title) != null, "A two-letter skill search finds the exact spelling")
 set_query.call("  F073.AU  ")
 check(entries.call().size() == 1 and find_button(panel, title) != null and state.exposures.is_empty(),
  "An exact route ID finds the teaching skill without exposing a test word")
 query.grab_focus()
 await key(KEY_ENTER)
 check(panel.get_viewport().gui_get_focus_owner() == find_button(panel, title), "Enter moves from the query to the result")
 await pad(JOY_BUTTON_A)
 check(panel.mode == "course_focus_practice" and state.draft.is_empty(), "A found skill opens directly to practice")
 click(panel, "Keep spelling in My Course Plan")
 check(state.goals == [id + ".spell"] and state.observations.is_empty(), "A family can select one direction without conducting a check")
 await pad(JOY_BUTTON_B)
 query = panel.body.get_node("CoursePracticeQuery")
 var active := panel.get_viewport().gui_get_focus_owner() as Button
 check(query.text == "  F073.AU  " and active != null and active.text == title,
  "Back restores the entered query and focus on the same result")
 set_query.call("F109.one")
 click(panel, state.catalog.title("F109.one") + " · Focused skill")
 check(find_button(panel, "Keep written choice") != null and find_button(panel, "Keep reading") == null,
  "Written-choice practice is labeled according to its supported direction")
 await key(KEY_ESCAPE)
 set_query.call("F121")
 var lesson := state.catalog.title("F121")
 click(panel, lesson + " · Guided card")
 check(panel.mode == "course_guided_card", "A broad guided card opens from its lesson ID")
 await key(KEY_ESCAPE)
 click(panel, lesson + " · Word lesson")
 check(panel.mode == "course_lesson", "The same skill can open its word lesson")
 await key(KEY_ESCAPE)
 set_query.call("F121.tele")
 var subject: Dictionary = state.catalog.secondary_cards["F121.tele"]
 click(panel, subject.title + " · Subject vocabulary")
 check(panel.mode == "course_secondary_practice", "A subject-vocabulary result opens its guided family")
 click(panel, "Choose this family for My Course Plan")
 await key(KEY_ESCAPE)
 check((panel.body.get_node("CoursePracticeQuery") as LineEdit).text == "F121.tele",
  "Back from a vocabulary card restores the shared finder")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 check(reopened.course.goals == [id + ".spell"] and reopened.course.secondary_goals == ["F121.tele"]
  and Journal.new().course.goals.is_empty(), "Practice selections survive reload and stay in the active player's slot")
 panel.course_view.show_home()
 click(panel, "My Course Plan")
 check(find_button(panel, state.catalog.title(id) + " · Spelling") != null and find_button(panel, subject.title) != null,
  "The plan lists the exact spelling target and the selected subject family")
 await key(KEY_ESCAPE)
 click(panel, "Find practice")
 query = panel.body.get_node("CoursePracticeQuery")
 check(query.text.is_empty() and find_button(panel, "Next results") != null, "A new lookup starts with the first page of the course")
 await pad(JOY_BUTTON_DPAD_DOWN)
 var picker: OptionButton = panel.body.get_node("CoursePracticeChapter")
 check(panel.get_viewport().gui_get_focus_owner() == picker, "The D-pad moves from search to chapter browsing")
 await pad(JOY_BUTTON_DPAD_RIGHT)
 check(picker.get_selected_metadata() == state.catalog.chapters[0].id, "Chapter selection works without typing")
 var first_page: Array = entries.call()
 var first_title: String = first_page[0].text if not first_page.is_empty() else ""
 if find_button(panel, "Next results") != null:
  click(panel, "Next results")
  await process_frame
  check(not entries.call().is_empty() and entries.call()[0].text != first_title and find_button(panel, "Previous results") != null,
   "The selected chapter can be browsed across pages")
 panel.journal = saved
 panel.open_station("lesson")

func check_prioritized_course_plan(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".prioritized-plan"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var choices := ["F073.au.read", "F073.au.spell", "F096.le.spell", "F073.aw.read"]
 var subject := "subject:F121.tele"
 state.restore({"version":1,"goals":choices,"secondary":{"goals":["F121.tele"]}})
 var keys := func() -> Array:
  return state.practice_units().map(func(unit: Dictionary) -> String: return unit.key)
 var units := state.practice_units()
 check(keys.call() == ["F073.au","F096.le","F073.aw",subject] and units[0].tasks == choices.slice(0, 2),
  "Earlier flat selections group by exact skill, retaining both directions and the subject choice")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "My Course Plan")
 var labels: Array = panel.body.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
 check("Up next" in labels and "Saved for later" in labels and state.catalog.title("F073.au") in labels
  and find_button(panel, "Reading") != null and find_button(panel, "Spelling") != null,
  "The plan shows two upcoming skills and gives grouped directions their own actions")
 click(panel, "Spelling")
 check(panel.mode == "course_focus_practice" and panel.section_title.text.ends_with("· Spelling"),
  "The grouped spelling button opens the exact spelling practice")
 await key(KEY_ESCAPE)
 var original_focus := panel.get_viewport().gui_get_focus_owner() as Button
 check(original_focus != null and original_focus.text == "Reading",
  "Back restores focus to the same skill in the plan")
 var promote: Button = panel.body.find_child("PracticeNext_subject_F121_tele", true, false)
 promote.grab_focus()
 await pad(JOY_BUTTON_A)
 var focus := panel.get_viewport().gui_get_focus_owner() as Button
 check(keys.call() == [subject,"F073.au","F096.le","F073.aw"] and focus != null
  and focus.text == state.catalog.secondary_cards["F121.tele"].title,
  "Selecting Practice next promotes a saved subject family and focuses its activity")
 var defer: Button = panel.body.find_child("PracticeLater_F073_au", true, false)
 defer.pressed.emit()
 check(keys.call() == [subject,"F096.le","F073.aw","F073.au"] and state.goals == choices
  and state.secondary_goals == ["F121.tele"], "Moving a skill to later keeps all selected tasks")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 var reopened_keys := reopened.course.practice_units().map(func(unit: Dictionary) -> String: return unit.key)
 check(reopened_keys == keys.call() and Journal.new().course.practice_units().is_empty(),
  "The custom order survives restart in this slot only")
 var repaired := Journal.new()
 var old: Dictionary = JSON.parse_string(JSON.stringify(reopened.course.snapshot()))
 old.practice_order = ["missing",subject,subject,"F073.aw"]
 repaired.course.restore(old)
 check(repaired.course.practice_order == [subject,"F073.aw","F073.au","F096.le"],
  "Unavailable and duplicate order entries are filtered while other choices remain")
 var read_remove: Button = panel.body.find_child("PracticeRemove_F073_au_read", true, false)
 read_remove.pressed.emit()
 check(keys.call().back() == "F073.au" and state.practice_units().back().tasks == ["F073.au.spell"],
  "Removing one direction leaves the other in its saved position")
 var spell_remove: Button = panel.body.find_child("PracticeRemove_F073_au_spell", true, false)
 spell_remove.pressed.emit()
 check(keys.call() == [subject,"F096.le","F073.aw"] and "F073.au" not in state.practice_order,
  "Removing the last direction drops that skill from the order")
 var new_plan := Journal.new().course
 new_plan.add_secondary_goal("F121.tele")
 new_plan.add_secondary_goal("F120.port")
 new_plan.add_goal("F050", "spell")
 new_plan.add_goal("F050", "read")
 check(new_plan.practice_order == [subject,"subject:F120.port","F050"] and new_plan.practice_units().back().tasks.size() == 2,
  "New choices join the end of the queue and a second direction stays with its skill")
 panel.journal = saved
 panel.open_station("lesson")

func check_word_building_review(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".word-building-review"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F106.plural"
 check(state.catalog.has_check(id) and state.catalog.comparison_families.has("hurry"),
  "The published word-building routes include shared-source metadata")
 if not state.catalog.has_check(id) or not state.catalog.comparison_families.has("hurry"):
  return
 check(state.review_fields("F107.region", "spell", "travel") == ["spelling","base_word","spelling_change","stress","meaning"]
  and state.review_fields("F111.bound", "read", "pretending") == ["pronunciation","related_word","affix_meaning","meaning"]
  and state.review_fields("F118.cian", "read", "technical") == ["pronunciation","related_word","meaning"],
  "The review fields distinguish base and related forms, spelling change, stress and affix meaning")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Focused checks")
 click(panel, state.catalog.title(id))
 var modes: OptionButton = panel.body.get_node("CheckDirections")
 modes.select(1)
 modes.item_selected.emit(1)
 click(panel, "Start course Form A")
 var labels := func() -> String:
  return "\n".join(panel.body.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
 check(state.next_prompt().word == "bunnies" and "bunny" not in labels.call(), "The reader sees bunnies with its base covered")
 click(panel, "Show helper note")
 check("bunny" not in labels.call() and not state.exposures.has("bunny"), "The first-attempt key also keeps the comparison covered")
 click(panel, "Target needed help")
 check(state.next_prompt().word == "fairies" and "fairy" not in labels.call(), "The fresh follow-up keeps its own base covered")
 click(panel, "Target needed help")
 var route := id + ".read"
 check(state.observations[route].marks == ["H","H"] and panel.body.has_node("CourseGoal_F106_plural_read")
  and not panel.body.has_node("CourseGoal_F106_plural_spell") and state.goals.is_empty(),
  "The two target marks support a voluntary reading choice only")
 click(panel, "View focused visits")
 click(panel, "Review turn 1 privately")
 var base: OptionButton = panel.body.get_node("Review_base_word")
 check("Ask for the base word from memory" in labels.call() and "bunny" not in labels.call()
  and not panel.body.has_node("Review_spelling_change"), "The helper can record base recovery before revealing the comparison")
 base.grab_focus()
 await pad(JOY_BUTTON_DPAD_RIGHT)
 click(panel, "Save review notes")
 check(not state.exposures.has("bunny"), "Saving a note does not expose the comparison")
 click(panel, "Show word and comparison")
 var item: Dictionary = state.catalog.prompt(id, "A", "read", 0)
 var word: RichTextLabel = panel.body.find_child("CourseReviewWord", true, false)
 check(word != null and word.get_parsed_text() == "bunnies" and item.after in labels.call() and state.exposures.has("bunny"),
  "Deliberate reveal shows the full comparison and records the base as encountered")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 var first: Dictionary = reopened.course.focused_visits[route][0].items[0]
 check(first.source_word == "bunny" and first.focus_part == ["bunn","i","es"] and first.review_notes == {"base_word":"Recovered"}
  and reopened.course.observations[route].marks == ["H","H"] and reopened.course.goals.is_empty(),
  "Reload keeps the authored comparison, independent recovery note and original observation")
 var related := "F106.keepIng"
 check(state.record_exposure("hurried") and state.has_related_exposure(state.catalog.prompt(related,"A","read",1)),
  "A target shown in another route counts as a shared-source encounter")
 panel.course_view.show_home()
 click(panel, "Mixed visits")
 click(panel, "Final y or ie before ing")
 var history: Label = panel.body.get_node("CourseComparisonHistory")
 check("Form A · Reading · A related word already appeared" in history.text and "hurry" not in history.text
  and "hurried" not in history.text, "Mixed setup shows a nonrevealing advisory in the selected direction")
 modes = panel.body.get_node("MixedDirections")
 modes.select(1)
 modes.item_selected.emit(1)
 check("Reading" not in history.text, "Changing direction refreshes the history notice")
 panel.course_view.show_home()
 click(panel, "Focused checks")
 click(panel, state.catalog.title(related))
 history = panel.body.get_node("CourseComparisonHistory")
 check("Form A · Reading · A related word already appeared" in history.text and "hurry" not in history.text,
  "Individual setup also distinguishes related exposure without naming the source")
 modes = panel.body.get_node("CheckDirections")
 modes.select(1)
 modes.item_selected.emit(1)
 click(panel, "Start course Form A")
 click(panel, "Target needed help")
 check(state.next_prompt().word == "hurrying" and not state.rehearsal(state.next_prompt()),
  "Seeing hurried earlier does not count the new target as rehearsal")
 click(panel, "Show helper note")
 check("A related word appeared earlier" in labels.call() and "hurry." not in labels.call() and "Compare with" not in labels.call(),
  "The private key warns about support while keeping the comparison covered")
 click(panel, "Independent")
 check(state.observations[related + ".read"].marks == ["H","I"]
  and state.comparison_history([related], "A", "read").exact, "The unaided result is kept and its exact use is now known")
 check(state.start("A", [related], ["read"]) and state.present() and state.rehearsal(state.next_prompt()),
  "Repeating the same presented word uses the existing rehearsal rule")
 panel.journal = saved
 panel.open_station("lesson")

func check_mixed_course_visits(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".mixed-course"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var group := "F048.final"
 var order := ["F048.roles","F048.z","F048.ve","F048.s","F048.short"]
 check(state.catalog.mixed_visits.size() >= 18 and state.catalog.mixed_visits.get(group, {}).get("B") == order
  and not state.start("B", order, ["read"]) and not state.start_mixed(group, "B", "meaning"),
  "The authored mixed browser has its own one-direction session path")
 if not state.catalog.mixed_visits.has(group):
  return
 var invalid := state.Catalog.new()
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "course.json"))
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json"))
 bank.focus.mixed[group].A = ["F048.roles","F048.roles"]
 check(invalid.load_pair(course, bank) and not invalid.mixed_visits.has(group) and invalid.has_check("F048.roles"),
  "A duplicate in a mixed sequence disables that visit while preserving its individual checks")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Mixed visits")
 click(panel, "Final ve and se")
 var modes: OptionButton = panel.body.get_node("MixedDirections")
 check(modes.get_selected_metadata() == ["read"] and modes.get_item_metadata(1) == ["spell"],
  "Mixed visits offer reading or paper spelling as separate choices")
 click(panel, "Start mixed Form B")
 check("1 of 5" in panel.section_title.text and state.next_prompt().get("lesson") == order[0]
  and find_button(panel, "Finish with completed checks") == null,
  "The visit opens on the first authored item before any completed checks")
 click(panel, "Word needs practice")
 check("2 of 5" in panel.section_title.text and state.next_prompt().get("word") == "tease",
  "A word application advances directly to the next pattern in order")
 click(panel, state.MARKS["H"])
 check(panel.mode == "course_check_break" and state.next_prompt().get("word") == "please"
  and not state.shown(state.next_prompt()),
  "Two consecutive difficulties cover the next mixed follow-up")
 await key(KEY_ESCAPE)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.mixed_group() == group and state.draft.lessons == order
  and state.completed_mixed_checks() == ["F048.roles"]
  and state.next_prompt().get("id") == "focus.1.F048.z.B.read.1" and state.needs_break(),
  "Restart preserves the authored order, completed checks and exact pending follow-up")
 var snapshot: Dictionary = state.snapshot().duplicate(true)
 var newer := journal.course
 newer.catalog.mixed_visits[group].B = order.duplicate()
 newer.catalog.mixed_visits[group].B.reverse()
 newer.restore(snapshot)
 check(newer.next_prompt().get("id") == "focus.1.F048.z.B.read.1",
  "A changed menu order still resumes the saved order")
 click(panel, "Resume course check")
 check(panel.mode == "course_check_break", "A resumed mixed visit still offers the break")
 click(panel, "Continue check")
 check("2 of 5" in panel.section_title.text and state.shown(state.next_prompt()),
  "Continuing uncovers the pending mixed follow-up at the same visit position")
 click(panel, state.MARKS["H"])
 check("3 of 5" in panel.section_title.text and state.next_prompt().get("word") == "brave",
  "Finishing a pattern advances to the next authored check")
 click(panel, "Finish with completed checks")
 check(state.draft.is_empty() and state.observations.keys() == ["F048.z.read"]
  and state.focused_visits.keys() == ["F048.roles.read","F048.z.read"]
  and state.focused_visits["F048.roles.read"][0].mixed_group == group,
  "Ending early saves completed checks individually and leaves later checks open")
 check(panel.body.get_node_or_null("CourseGoal_F048_z_read") != null
  and panel.body.get_node_or_null("CourseGoal_F048_roles_read") == null and state.goals.is_empty(),
  "Only the confirmed paired pattern offers a suggestion, with family choice")
 click(panel, "Choose practice for My Course Plan")
 check(state.goals == ["F048.z.read"], "Mixed visits keep the selected skill and direction in My Course Plan")

 check(state.start_mixed("F042.position", "B", "read") and state.present() and state.next_prompt().word == "guru"
  and state.mark("H") and state.next_prompt().word == "he" and state.present() and state.mark("I")
  and state.next_prompt().is_empty(), "An all-application visit finishes after one item per check")
 state.finish(120)
 check(state.observations.keys() == ["F048.z.read"] and state.focused_visits.has("F042.lastU.read")
  and state.focused_visits.has("F042.one.read"), "An all-application visit adds activity history alongside pattern evidence")
 check(state.start_mixed("F007.all", "A", "read") and state.present() and state.mark("I") and state.present()
  and state.mark("H"), "A mixed vowel visit can pause during its second check")
 state.finish(121, true)
 check(state.focused_visits.has("F007.a.read") and not state.focused_visits.has("F007.i.read"),
  "Ending during a follow-up preserves completed work and leaves the incomplete check open")
 panel.journal = saved
 panel.open_station("lesson")

func check_short_course_session(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".short-course-session"
 var journal := Journal.new()
 journal.load_from(fixture)
 var state := journal.course
 var id := "F073.au"
 var read_route := id + ".read"
 var spell_route := id + ".spell"
 check(state.start("A", [id], ["read"]) and state.present() and state.mark("I") and state.finish(101),
  "A prior completed reading observation is available")
 var earlier: Dictionary = state.observations[read_route].duplicate(true)
 check(state.start("B", [id]) and not state.finish(102, true) and state.draft.form == "B",
  "The session needs a completed direction before it can finish early")
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Resume course check")
 for index in 2:
  click(panel, "Show helper word")
  click(panel, state.MARKS["H"])
 var pending := state.next_prompt()
 check(panel.mode == "course_check_break" and pending.direction == "read" and not state.shown(pending)
  and not state.exposures.has(pending.word) and state.completed_checks().keys() == [id]
  and state.completed_checks()[id] == ["spell"],
  "The break keeps the next reading word unseen and counts only completed spelling")
 await pad(JOY_BUTTON_B)
 var reopened := Journal.new()
 reopened.load_from(fixture)
 panel.journal = reopened
 state = reopened.course
 check(state.needs_break() and state.next_prompt().id == pending.id and not state.shown(state.next_prompt()),
  "The break and covered word both survive reopening the player journal")
 click(panel, "Resume course check")
 check(panel.mode == "course_check_break", "Resuming offers the same break before revealing the word")
 click(panel, "Finish with completed checks")
 var labels: Array = panel.body.find_children("*", "Label", true, false)
 var reading_title := state.catalog.title(id) + " · Reading"
 check(state.draft.is_empty() and state.observations[spell_route].marks == ["H","H"]
  and state.observations[read_route] == earlier and not state.exposures.has(pending.word)
  and not labels.any(func(label: Label) -> bool: return label.text == reading_title),
  "Ending early saves the finished spelling direction and excludes the unfinished reading direction from these results")
 var prior: Dictionary = state.observations[spell_route].duplicate(true)
 check(state.start("A", ["F073.aw",id], ["spell"]) and state.present() and state.mark("I")
  and state.present() and state.mark("H") and state.completed_checks() == {"F073.aw":["spell"]},
  "A completed skill can be saved while another skill awaits its follow-up")
 state.finish(103, true)
 check(state.observations[spell_route] == prior and state.observations.has("F073.aw.spell"),
  "An unfinished follow-up does not replace a previous completed result")
 var practice := Journal.new().course
 practice.record_exposure(practice.catalog.prompt(id, "A", "spell", 0).word)
 check(practice.start("A", [id]) and practice.present() and practice.mark("H")
  and practice.present() and practice.mark("H") and not practice.needs_break(),
  "A rehearsed response is kept separate from two fresh difficulties")
 panel.journal = saved
 panel.open_station("lesson")

func check_attempt_comparison(panel: Control, path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := path + ".comparison"
 var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 for key_name in ["previous_placement_results", "previous_sound_count_results", "previous_spelling_check_results"]:
  legacy.erase(key_name)
 var file := FileAccess.open(fixture, FileAccess.WRITE)
 file.store_string(JSON.stringify(legacy))
 file.close()
 var journal := Journal.new()
 journal.load_from(fixture)
 panel.journal = journal
 panel.open_station("lesson")
 click(panel, "Latest listening check results")
 check(find_button(panel, "Compare attempts") == null, "An older save with one listening result has no comparison yet")
 click(panel, "Try again")
 click(panel, "Start listening check")
 for i in panel.curriculum.starter_lessons.size() * 2:
  drive_answer(panel)
 click(panel, "Compare attempts")
 check(panel.mode == "listening_comparison" and comparison_cells(panel, "Short I") == ["Practice", "Matched twice"]
  and comparison_cells(panel, "Short O") == ["More answers needed", "Matched twice"],
  "The listening comparison pairs adaptive outcomes and keeps unanswered patterns distinct")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "placement" and find_button(panel, "Compare attempts") != null,
  "Gamepad B returns to the latest listening result")

 panel._start_round("sound_check", 0)
 var counts: Array[Dictionary] = panel.round_questions
 for task: Dictionary in counts:
  for i in task.phones.size():
   find_button(panel, "Add sound").pressed.emit()
  find_button(panel, "Check sounds").pressed.emit()
 var after_counting := FileAccess.get_sha256(fixture)
 click(panel, "Compare attempts")
 check(comparison_cells(panel, "at") == ["Missed", "Correct"] and comparison_cells(panel, "up") == ["Skipped", "Correct"],
  "Sound counting aligns shuffled words and distinguishes a recovered miss from a skip")
 await key(KEY_ESCAPE)
 click(panel, "Try again")
 click(panel, "Start sound counting")
 click(panel, "Skip")
 await key(KEY_ESCAPE)
 check(FileAccess.get_sha256(fixture) == after_counting, "Viewing results and leaving a partial retake do not rewrite them")

 panel._start_round("spelling_check", 0)
 var spellings: Array[Dictionary] = panel.round_questions
 for task: Dictionary in spellings:
  if task.word == "lid":
   click(panel, "Skip")
  else:
   panel.dictation_input.entry.text = task.word
   panel.dictation_input.entry.text_changed.emit(task.word)
   panel.dictation_input.check.pressed.emit()
 click(panel, "Compare attempts")
 check(comparison_cells(panel, "hat") == ["Missed", "Correct"] and comparison_cells(panel, "lid") == ["Correct", "Skipped"],
  "Spelling compares identical words, including a word that was skipped on the latest attempt")
 var reload := Journal.new()
 reload.load_from(fixture)
 check(reload.previous_placement_results == saved.placement_results
  and reload.previous_sound_count_results == saved.sound_count_results
  and reload.previous_spelling_check_results == saved.spelling_check_results
  and reload.placement_results == journal.placement_results and reload.sound_count_results == journal.sound_count_results
  and reload.spelling_check_results == journal.spelling_check_results,
  "Reload preserves all six completed results after an abandoned retake")
 var last := reload.spelling_check_results.duplicate(true)
 reload.finish_spelling_check([{"word":"new", "lesson":"short-e", "attempt":"new"}])
 panel.journal = reload
 panel._spelling_check_summary()
 click(panel, "Compare attempts")
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(reload.previous_spelling_check_results == last
  and labels.any(func(label: Label) -> bool: return label.text == "These attempts have no shared words."),
  "A third completion retains only the last two and unshared words do not produce misleading comparisons")
 panel.journal = saved

func check_goal_rules() -> void:
 var journal := Journal.new()
 journal.finish("short-a", "crossing", 3, 3, 3, 1)
 journal.set_practice_goal("short-a", "crossing", 1)
 check(journal.practice_goal.completed == 0, "Starting a new goal counts rounds completed after it was set")
 journal.finish("short-i", "crossing", 3, 3, 3, 2)
 journal.finish("short-a", "forge", 3, 3, 3, 3)
 journal.finish("short-a", "crossing", 2, 2, 3, 4)
 check(journal.practice_goal.completed == 0, "A different pattern, activity or an unsolved prompt does not advance the goal")
 var reward := journal.fireflies
 journal.finish("short-a", "crossing", 3, 0, 3, 5)
 journal.finish("short-a", "crossing", 3, 3, 3, 6)
 check(journal.practice_goal.completed == 1 and journal.fireflies == reward,
  "Assisted solutions reach the target, capped at the chosen round count")

func check_goal_setup(panel: Control) -> void:
 panel.open_station()
 click(panel, "Progress")
 click(panel, "Practice goal")
 var pattern: OptionButton = panel.body.find_child("GoalPattern", true, false)
 var rounds: OptionButton = panel.body.find_child("GoalRounds", true, false)
 check(panel.mode == "goal_setup" and pattern != null and rounds != null, "Practice goal opens the setup form")
 if pattern == null or rounds == null:
  return
 pattern.select(0)
 rounds.grab_focus()
 await pad(JOY_BUTTON_DPAD_LEFT)
 check(rounds.get_selected_id() == 2, "The gamepad changes the target from three rounds to two")
 click(panel, "Save goal")
 check(panel.mode == "goal" and panel.journal.practice_goal == {
  "topic":"short-a", "activity":"crossing", "target":2, "completed":0},
  "Saving the goal remembers its selected pattern, activity and target")
 await key(KEY_ENTER)
 check(panel.mode == "crossing" and panel.selected == 0, "The goal shortcut opens the exact pattern and activity")

func check_goal_removal(panel: Control) -> void:
 panel.open_station()
 click(panel, "Progress")
 click(panel, "Practice goal")
 click(panel, "Set a new goal")
 await key(KEY_ESCAPE)
 check(panel.mode == "goal" and panel.journal.practice_goal.get("completed", 0) == 2,
  "Backing out of goal setup preserves the existing completed goal")
 click(panel, "Remove goal")
 check(panel.mode == "journal" and panel.journal.practice_goal.is_empty(), "Remove goal clears the optional goal")

func check_history_storage(path: String) -> void:
 var legacy_path := path + ".legacy"
 if FileAccess.file_exists(legacy_path):
  check(false, "The legacy fixture must use a fresh test path")
  return
 var file := FileAccess.open(legacy_path, FileAccess.WRITE)
 check(file != null, "Can write an earlier-format journal fixture")
 if file == null:
  return
 file.store_string(JSON.stringify({"version":1, "fireflies":40,
  "skills":{"short-a":{"total":9, "independent":7, "completed":true}}}))
 file.close()
 var journal := Journal.new()
 journal.load_from(legacy_path)
 check(journal.fireflies == 40 and journal.record("short-a").total == 9 and journal.recent_rounds.is_empty()
  and journal.practice_goal.is_empty(),
  "An older journal retains its totals and starts with no dated rounds")
 for index in range(52):
  journal.finish("short-a", "crossing", 2, 1, 3, 10000 + index)
 check(journal.recent_rounds.size() == 50 and journal.recent_rounds.front().finished_at == 10051
  and journal.recent_rounds.back().finished_at == 10002 and journal.record("short-a").total == 165,
  "History retains the newest fifty rounds and leaves lifetime totals intact")

func check_practice_history(panel: Control) -> void:
 var history: Array[Dictionary] = panel.journal.recent_rounds
 var decoded := history.any(func(item: Dictionary) -> bool:
  return item.topic == "decode-closed-silent-e" and item.get("references", 0) == 1 and not item.has("first_try"))
 var panel_crossing := history.any(func(item: Dictionary) -> bool:
  return item.activity == "crossing" and not item.in_world and item.first_try == 3)
 var world_crossing := history.any(func(item: Dictionary) -> bool:
  return item.activity == "crossing" and item.in_world and item.first_try == 2)
 check(decoded and panel_crossing and world_crossing,
  "The journal distinguishes panel and course rounds and separates reference playback from scores")
 panel.open_station()
 click(panel, "Progress")
 var button := find_button(panel, "Recent practice")
 check(button != null and button.has_focus(), "Recent practice is reachable directly from Progress")
 await key(KEY_ENTER)
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.mode == "history" and labels[0].text.begins_with("Rounds 1–5 of ")
  and labels.any(func(label: Label) -> bool: return label.text == "Story Walk · The Stuck Sled"),
  "History opens with the five newest rounds and names the most recent outpost story")
 await pad(JOY_BUTTON_A)
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels[0].text.begins_with("Rounds 6–10 of "), "Gamepad A advances to older rounds")
 await pad(JOY_BUTTON_DPAD_LEFT)
 await pad(JOY_BUTTON_A)
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels[0].text.begins_with("Rounds 1–5 of "), "Gamepad navigation returns to the newest rounds")
 await key(KEY_ESCAPE)
 check(panel.mode == "journal", "Returning from history restores the Progress screen")

func read_csv(path: String) -> Array[PackedStringArray]:
 var rows: Array[PackedStringArray] = []
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null:
  return rows
 if file.get_buffer(3) != PackedByteArray([0xef, 0xbb, 0xbf]):
  return rows
 while file.get_position() < file.get_length():
  rows.append(file.get_csv_line())
 return rows

func check_csv_export(panel: Control, path: String) -> void:
 var parent := path.get_base_dir().path_join("echo-valley-exports")
 var save_hash := FileAccess.get_sha256(path)
 click(panel, "Export CSVs")
 await key(KEY_ENTER)
 var folders := DirAccess.get_directories_at(parent)
 var open_folder := find_button(panel, "Open export folder")
 check(panel.mode == "export" and open_folder != null and open_folder.has_focus() and folders.size() == 1,
  "Saving from Progress creates a dated snapshot and exposes the export folder action")
 if folders.size() != 1:
  return
 var folder := parent.path_join(folders[0])
 var totals_path := folder.path_join(PracticeExport.TOTALS_FILE)
 var totals := read_csv(totals_path)
 var rounds := read_csv(folder.path_join(PracticeExport.ROUNDS_FILE))
 var topic_count := 0
 for group: Array in panel.curriculum.topic_groups().values():
  topic_count += group.size()
 check(totals.size() == topic_count + 1 and totals.all(func(row: PackedStringArray) -> bool: return row.size() == 13),
  "The UTF-8 totals CSV includes every pattern, story and syllable set with a fixed-width schema")
 check(totals.any(func(row: PackedStringArray) -> bool:
  return row.size() == 13 and row[1] == "short-a" and row[3] == "true" and row[12].ends_with("Z")),
  "Totals include completed lessons and their UTC review date")
 check(rounds.size() == panel.journal.recent_rounds.size() + 1
  and rounds.all(func(row: PackedStringArray) -> bool: return row.size() == 9)
  and rounds.size() > 1 and rounds[1].size() == 9 and rounds[1][2] == "story-the-stuck-sled"
  and rounds[1][4] == "outpost" and rounds[1][7] == "1",
  "Recent rounds export in order with the correct route and first-try count")
 check(rounds.any(func(row: PackedStringArray) -> bool:
  return (row.size() == 9 and row[2] == "decode-closed-silent-e" and row[6].is_empty()
   and row[7].is_empty() and row[8] == "1")),
  "Decode Trail exports reference playback with empty score fields")
 var totals_hash := FileAccess.get_sha256(totals_path)
 click(panel, "Save another copy")
 var copies := DirAccess.get_directories_at(parent)
 check(copies.size() == 2 and FileAccess.get_sha256(totals_path) == totals_hash
  and FileAccess.get_sha256(path) == save_hash, "A repeated export keeps the prior snapshot and the journal intact")
 var failed := PracticeExport.write(path, panel.curriculum, panel.journal, 1760000000)
 check(failed.error != OK and FileAccess.get_sha256(path) == save_hash, "An obstructed export path leaves the existing file intact")
 await key(KEY_ESCAPE)
 check(panel.mode == "journal", "Escape returns to Progress from export")

func check_crystal_lights(expected: Array[String], message: String) -> void:
 var all_match: bool = game.woodland.echo_crystals.size() == Journal.CRYSTALS.size()
 for crystal: Dictionary in Journal.CRYSTALS:
  var entry: Dictionary = game.woodland.echo_crystals[crystal.id]
  var active: bool = crystal.id in expected
  all_match = all_match and entry.light.visible == active and entry.material.emission_enabled == active
 check(all_match and game.woodland.echo_crystal_ring.emission_enabled == (expected.size() == Journal.CRYSTALS.size()),
  message)

func check_crystal_board(panel: Control) -> void:
 panel.close()
 game.pilot.reset_position(Outpost.CRYSTAL_ENTRANCE + Vector3.UP * .04)
 await key(KEY_F5)
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.visible and panel.mode == "crystals" and game.pilot.paused
  and labels.any(func(label: Label) -> bool: return label.text == "3 of 3 crystals lit")
  and labels.filter(func(label: Label) -> bool: return label.text == "Lit" and label.autowrap_mode == TextServer.AUTOWRAP_OFF).size() == 3
  and labels.any(func(label: Label) -> bool: return "Story Trail questions" in label.text),
  "F5 at the garden opens its board with milestone counts and goals")
 check(labels.any(func(label: Label) -> bool: return "North footbridge restored" in label.text),
  "The crystal board identifies the restored route")
 click(panel, "Open Practice Arcade")
 check(panel.mode == "arcade", "The crystal board offers a shortcut back to practice")

func check_bridge_shape(restored: bool, message: String) -> void:
 await physics_frame
 await process_frame
 var lookout: Node3D = game.woodland.echo_lookout
 var exclude: Array[RID] = [game.pilot.get_rid()]
 var hit: Dictionary = game.woodland.ground_hit(Lookout.SPAN_CENTER + Vector3.UP, -.5, 1, exclude)
 var height := Lookout.DECK_HEIGHT if restored else 0.0
 check(lookout.span.visible == restored and lookout.missing_span.visible != restored
  and lookout.span_collision.disabled != restored and lookout.trophy.visible == restored
  and not hit.is_empty() and absf(hit.position.y - height) < .04,
  message)

func check_lookout_walk(panel: Control) -> void:
 panel.close()
 game.camera_rig.view_mode = 0
 game.pilot.reset_position(Lookout.RAMP_ENTRY + Vector3(0, .04, .08))
 var lookout: Node3D = game.woodland.echo_lookout
 var saw_fireworks := false
 var walked_span := false
 hold_key(KEY_W, true)
 for frame in 1220:
  var point: Vector3 = game.pilot.position
  if is_instance_valid(lookout.celebration):
   saw_fireworks = saw_fireworks or not lookout.celebration.find_children("*", "CPUParticles3D", false, false).is_empty()
  if point.z < Lookout.SPAN_NEAR - .35 and point.z > Lookout.SPAN_FAR + .35 and game.pilot.is_on_floor():
   walked_span = walked_span or absf(point.y - Lookout.DECK_HEIGHT) < .06
  if point.z <= Lookout.READING_BENCH.z + .3 and Outpost.nearest(point) == "lookout":
   break
  await physics_frame
 hold_key(KEY_W, false)
 check(walked_span and Outpost.nearest(game.pilot.position) == "lookout",
  "Normal keyboard movement climbs the ramp and crosses the restored span to Lantern Lookout")
 check(saw_fireworks and panel.journal.lookout_celebrated and not game.pilot.paused,
  "Walking across to the earned cup starts fireworks while movement stays active")
 var below := Vector3(Lookout.READING_BENCH.x, .04, Lookout.READING_BENCH.z)
 check(Outpost.nearest(below) != "lookout", "Standing beneath the raised deck stays outside the reading bench interaction")
 check(not lookout.cup_in_reach(Vector3(Lookout.CUP_POSITION.x, .04, Lookout.CUP_POSITION.z)),
  "The trophy requires approaching on the deck")
 await key(KEY_F5)
 check(panel.visible and panel.mode == "story" and find_button(panel, "Answer questions") != null,
  "F5 at the lookout bench opens a recommended story directly")

func check_lookout_revisit(panel: Control) -> void:
 var lookout: Node3D = game.woodland.echo_lookout
 game.pilot.reset_position(Lookout.CUP_POSITION + Vector3(-.5, .04, 0))
 await physics_frame
 await physics_frame
 check(panel.journal.lookout_celebrated and lookout.trophy.visible and not is_instance_valid(lookout.celebration),
  "A completed save retains the cup and remembers the show across travel and reload")
 check(not Journal.new().lookout_celebrated, "Another player starts with an unviewed lookout celebration")
 var device: int = game.controls.device
 game.controls.device = 0
 await pad(JOY_BUTTON_A)
 game.controls.device = device
 var show: Node3D = lookout.celebration
 var chime: AudioStreamPlayer = show.get_child(0) if is_instance_valid(show) else null
 check(is_instance_valid(show) and not panel.visible and is_instance_valid(chime)
  and chime.stream.get_length() > 1.0, "Gamepad A by the trophy replays the fireworks and chime")
 await key(KEY_F5)
 check(is_instance_valid(show) and lookout.celebration == show, "Repeated replay input leaves the current celebration running")
 var deadline := Time.get_ticks_msec() + 6500
 while is_instance_valid(show) and Time.get_ticks_msec() < deadline:
  await process_frame
 check(not is_instance_valid(show) and lookout.trophy.visible, "The show cleans up its effects and leaves the cup on display")
 await key(KEY_F5)
 check(is_instance_valid(lookout.celebration) and not panel.visible, "F5 by the trophy can start a fresh replay")
 game.pilot.reset_position(game.woodland.spawn_point)

func finish_sound_boxes(panel: Control) -> void:
 for position in range(panel.cursor, panel.round_questions.size()):
  if panel.mode != "segment" or panel.cursor != position:
   return
  var phones: PackedStringArray = panel.round_questions[position].phones
  for sound in phones:
   find_button(panel, "Add sound").pressed.emit()
  click(panel, "Check sounds")
  click(panel, "Continue")

func check_sound_pair_guide(panel: Control) -> void:
 var save_path: String = panel.journal.path
 var before := saved_progress_outside_course(save_path)
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Sound Pairs")
 check(find_button(panel, "thin / pin") != null
  and find_button(panel, "bat / bit") != null
  and find_button(panel, "cat / cap") != null,
  "The Sound Pairs menu offers a guide for each sound position")
 find_button(panel, "cat / cap").grab_focus()
 await pad(JOY_BUTTON_A)
 check(panel.mode == "pair_guide" and "Last sound" in panel.section_title.text
  and panel.body.get_node_or_null("SoundPairComparison") != null,
  "Gamepad A opens the selected comparison before practice")
 await pad(JOY_BUTTON_Y)
 check(panel.listen.text == "Stop · cat" and panel.audio_reference.stream.resource_path == Curriculum.audio_path("cat"),
  "Gamepad Y plays the first word of the guide")
 var deadline := Time.get_ticks_msec() + 3800
 while panel.listen.text == "Stop · cat" and Time.get_ticks_msec() < deadline:
  await process_frame
 check(panel.listen.text == "Stop · cap" and panel.audio_reference.stream.resource_path == Curriculum.audio_path("cap"),
  "The guide plays the second word automatically")
 while panel.listen.text == "Stop · cap" and Time.get_ticks_msec() < deadline:
  await process_frame
 check(panel.listen.text.begins_with("Hear both words") and panel.audio_reference.stream == null,
  "Finishing a guide replay restores its button and releases the audio")
 await key(KEY_L)
 click(panel, "Hear cap")
 check(panel.listen.text.begins_with("Hear both words") and panel.paired_button == null
  and panel.audio_reference.stream.resource_path == Curriculum.audio_path("cap"),
  "Playing one word interrupts the keyboard-triggered pair replay")
 await key(KEY_L)
 click(panel, "Practice this pair")
 var targets: Array[String] = []
 for task: Dictionary in panel.round_questions:
  targets.append(task.word)
 targets.sort()
 check(panel.mode == "pairs" and targets == ["cap", "cat"] and "Last sound" in panel.section_title.text
  and panel.paired_button == null and not panel.audio_reference.playing,
  "Practice starts one prompt per selected word and cancels the guide replay")
 for index in panel.round_questions.size():
  click(panel, panel.round_questions[index].word)
  click(panel, "Continue")
 check(panel.correct == 2 and panel.independent == 2 and saved_progress_outside_course(save_path) == before,
  "A focused practice round tallies its two answers")
 click(panel, "Back to pair guide")
 check(panel.mode == "pair_guide" and "Last sound" in panel.section_title.text,
  "Finishing focused practice returns to the corresponding guide")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "pair_menu", "Gamepad Back returns from the guide to the Sound Pairs menu")
 click(panel, "team / teen")
 var guide_text: Array[String] = []
 for label: Label in panel.body.find_children("*", "Label", true, false):
  guide_text.append(label.text)
 check("The letters ea and ee spell the same middle sound here." in guide_text,
  "The team and teen guide explains the different spellings of the shared vowel")
 await pad(JOY_BUTTON_B)

func check_sound_pair_positions(panel: Control) -> void:
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Sound Pairs")
 for position: String in Curriculum.SOUND_PAIR_POSITIONS:
  var button := find_button(panel, "Practice %s sounds" % position)
  button.grab_focus()
  await pad(JOY_BUTTON_A)
  var pairs: Dictionary = {}
  var valid := true
  for task: Dictionary in panel.round_questions:
   pairs[task.pair_index] = true
   valid = valid and task.position == position
  check(panel.mode == "pairs" and valid and pairs.size() == 2 and panel.round_questions.size() == 4
   and ("%s sounds" % position.capitalize()) in panel.section_title.text,
   "The %s-sound round uses two contrasts and four prompts" % position)
  if position == "middle":
   var words: Array = panel.round_questions.map(func(task: Dictionary) -> String: return task.word)
   words.sort()
   for index in panel.round_questions.size():
    click(panel, panel.round_questions[index].word)
    click(panel, "Continue")
   click(panel, "Play again")
   var repeated: Array = panel.round_questions.map(func(task: Dictionary) -> String: return task.word)
   repeated.sort()
   check(repeated == words and panel.correct == 0 and "Middle sounds" in panel.section_title.text,
    "Playing the middle-sound round again keeps the same four words")
  await pad(JOY_BUTTON_B)
  check(panel.mode == "pair_menu", "Back from a position round returns to Sound Pairs")

func check_sound_pairs(panel: Control) -> void:
 var save_path: String = panel.journal.path
 var before := saved_progress_outside_course(save_path)
 panel.open_station("arcade")
 click(panel, "Sound Pairs")
 var heard_words: Array[String] = []
 var positions := {"first":0, "middle":0, "last":0}
 var valid := true
 for task: Dictionary in panel.round_questions:
  valid = valid and task.word not in heard_words
  heard_words.append(task.word)
  positions[task.position] += 1
  var left: Dictionary = task.pair_words[0]
  var right: Dictionary = task.pair_words[1]
  valid = valid and left.phones.size() == left.spelling.size() and right.phones.size() == right.spelling.size()
  for index in left.phones.size():
   valid = valid and ((left.phones[index] != right.phones[index]) == (index == task.contrast))
  valid = valid and ResourceLoader.exists(Curriculum.audio_path(task.word))
 check(valid and heard_words.size() == 12 and positions == {"first":4, "middle":4, "last":4},
  "The mixed round prompts each of the twelve words once, with one changed sound per pair")
 var task: Dictionary = panel.round_questions[0]
 var other: String = task.choices[1] if task.choices[0] == task.word else task.choices[0]
 await key(KEY_L)
 check(panel.audio_reference.stream.resource_path == Curriculum.audio_path(task.word)
  and panel.body.get_node_or_null("SoundPairComparison") == null,
  "Keyboard replay plays the prompt without showing the sound comparison")
 click(panel, "Hint")
 check(panel.feedback.text == "Listen for the %s sound." % task.position and not panel.revealed,
  "A hint names the sound position and keeps the answer open")
 find_button(panel, other).grab_focus()
 await pad(JOY_BUTTON_A)
 check(panel.cursor == 0 and not panel.revealed and panel.body.get_node_or_null("SoundPairComparison") == null,
  "A wrong gamepad choice allows another listen before the answer is shown")
 find_button(panel, task.word).grab_focus()
 await key(KEY_ENTER)
 var comparison := panel.body.get_node_or_null("SoundPairComparison") as HBoxContainer
 var prompt := panel.body.get_node_or_null("SoundPairPrompt") as Label
 check(comparison != null and panel.revealed and panel.correct == 1 and panel.independent == 0
  and prompt != null and prompt.text == "Compare the two words."
  and panel.feedback.text == "You heard %s. The %s sound changes." % [task.word, task.position],
  "A correct keyboard choice opens the comparison and counts earlier help")
 if comparison != null:
  var highlights: Array[String] = []
  for label: Label in comparison.find_children("*", "Label", true, false):
   if label.get_theme_color("font_color") == Color("#f1c682"):
    highlights.append(label.text)
  check(highlights == [task.pair_words[0].spelling[task.contrast], task.pair_words[1].spelling[task.contrast]],
   "The side-by-side comparison highlights only the changed spellings")
 click(panel, "Hear " + other)
 check(panel.audio_reference.stream.resource_path == Curriculum.audio_path(other),
  "Each word can be played on its own after answering")
 await pad(JOY_BUTTON_Y)
 check(panel.audio_reference.stream.resource_path == Curriculum.audio_path(task.word),
  "Gamepad replay still plays the question word after hearing the other word")
 click(panel, "Continue")
 click(panel, "Skip")
 for index in range(2, panel.round_questions.size()):
  click(panel, panel.round_questions[index].word)
  click(panel, "Continue")
 var summary: Array[String] = []
 for label: Label in panel.body.find_children("*", "Label", true, false):
  summary.append(label.text)
 check("Sound Pairs complete" in summary and "11 of 12 matched · 10 on the first try without hints" in summary
  and saved_progress_outside_course(save_path) == before,
  "Skipping and using hints update the round tally and preserve saved scores")
 click(panel, "Play again")
 check(panel.mode == "pairs" and panel.cursor == 0 and panel.correct == 0,
  "Playing again starts a fresh round")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "arcade" and not panel.audio_reference.playing,
  "Gamepad Back returns from one-click mixed practice to the Arcade")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "", "Gamepad Back opens the outpost menu from the Arcade")

func check_sound_pair_review(panel: Control) -> void:
 var save_path: String = panel.journal.path
 var before := saved_progress_outside_course(save_path)
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Sound Pairs")
 click(panel, "Start mixed round")
 for index in panel.round_questions.size():
  var word: String = panel.round_questions[index].word
  if word == "thin":
   click(panel, "Skip")
   continue
  if word == "cap":
   click(panel, "cat")
  elif word == "cat":
   click(panel, "Hint")
  click(panel, word)
  click(panel, "Continue")
 var review := find_button(panel, "Review 2 pairs")
 check(review != null and review.has_focus() and panel.pairs_to_review == [0, 2],
  "A miss, a hint and a skip flag each affected pair once")
 await pad(JOY_BUTTON_A)
 var targets: Array = panel.round_questions.map(func(task: Dictionary) -> String: return task.word)
 targets.sort()
 check(targets == ["cap", "cat", "pin", "thin"] and "Review" in panel.section_title.text
  and panel.correct == 0 and panel.independent == 0,
  "Gamepad A starts a fresh review with both words from each flagged pair")
 for index in panel.round_questions.size():
  var word: String = panel.round_questions[index].word
  if word == "pin":
   click(panel, "Skip")
  else:
   click(panel, word)
   click(panel, "Continue")
 check(find_button(panel, "Review 1 pair") != null and panel.pairs_to_review == [0],
  "A review keeps only pairs that needed help in that round")
 click(panel, "Review 1 pair")
 targets = panel.round_questions.map(func(task: Dictionary) -> String: return task.word)
 targets.sort()
 check(targets == ["pin", "thin"], "The narrowed review repeats just the remaining contrast")
 for index in panel.round_questions.size():
  click(panel, panel.round_questions[index].word)
  click(panel, "Continue")
 check(panel.correct == 2 and panel.independent == 2 and find_button(panel, "Review 1 pair") == null
  and saved_progress_outside_course(save_path) == before,
  "An independent review clears the follow-up action and preserves saved scores")
 click(panel, "Play again")
 check(panel.round_questions.size() == 2 and panel.correct == 0,
  "Playing again uses the same review set with a fresh tally")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "pair_menu", "Back from a mixed-round review opens the Sound Pairs menu")
 click(panel, "cat / cap")
 click(panel, "Practice this pair")
 click(panel, "Skip")
 click(panel, "Skip")
 click(panel, "Review 1 pair")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "pair_guide" and "Last sound" in panel.section_title.text,
  "Back from a focused review returns to the original pair guide")

func check_sound_boxes(panel: Control) -> void:
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Sound Boxes")
 click(panel, "Silent E")
 check(panel.mode == "segment" and panel.sound_boxes.get_child_count() == 0 and find_button(panel, "Check sounds").disabled,
  "Sound Boxes starts with the goal and an empty board")
 click(panel, "Listen")
 check(panel.audio_reference.stream.resource_path.ends_with("/cape.wav"), "Sound Boxes plays the whole example word")
 await key(KEY_SPACE)
 await pad(JOY_BUTTON_X)
 check(panel.sound_count == 2 and panel.sound_boxes.get_child_count() == 2 and game.pilot.paused,
  "Space and gamepad X each add one sound box within the activity")
 click(panel, "Add sound")
 click(panel, "Add sound")
 click(panel, "Check sounds")
 check(panel.cursor == 0 and panel.assisted and not panel.revealed and panel.sound_boxes.get_child_count() == 4
  and "cape" not in panel.feedback.text, "Four taps for cape invite a retry without revealing its spelling")
 click(panel, "Hint")
 check("Count only sounds" in panel.feedback.text and "cape" not in panel.feedback.text,
  "The hint gives a listening clue without revealing the target")
 click(panel, "Undo sound")
 click(panel, "Check sounds")
 var labels := ""
 for label: Label in panel.sound_boxes.find_children("*", "Label", true, false):
  labels += label.text + " "
 check(panel.revealed and panel.sound_count == 3 and "e · silent" in labels and "/eɪ/" in labels,
  "Three taps reveal the long vowel and display silent E outside the sound boxes")
 click(panel, "Continue")
 finish_sound_boxes(panel)
 var stats: Dictionary = panel.journal.record("silent-e")
 check(stats.get("segment_total") == 3 and stats.get("segment_independent") == 2 and panel.journal.fireflies == 50,
  "Sound Boxes saves assisted and independent practice and awards its first completed round")
 panel._start_round("segment", panel.selected)
 finish_sound_boxes(panel)
 check(panel.journal.fireflies == 50, "Repeating a completed sound-box round leaves its one-time reward intact")
 panel.open_station()
 click(panel, "Progress")
 var details: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(details.any(func(label: Label) -> bool: return "Sound Boxes · 5 of 6 first try" in label.text),
  "The progress journal shows sound-box accuracy separately")

func check_dictation(panel: Control) -> void:
 var playable := 0
 var complete := true
 for index in panel.curriculum.lessons.size():
  var words: Array[Dictionary] = panel.curriculum.questions("dictation", index)
  complete = complete and words.size() == 3
  for task in words:
   playable += 1
   complete = complete and task.kind == "dictation" and ResourceLoader.exists(Curriculum.audio_path(task.word))
   var hint_words: PackedStringArray = task.hint.to_lower().replace(".", "").replace(",", "").split(" ")
   complete = complete and task.word not in hint_words and not task.has("choices")
 check(playable == 48 and complete, "All sixteen patterns have three playable dictation prompts with answer-free hints")
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Word Dictation")
 click(panel, "Short I")
 var entry: LineEdit = panel.dictation_input.entry
 check(panel.mode == "dictation" and entry.text.is_empty() and entry.has_focus() and panel.dictation_input.check.disabled
  and not panel.dictation_input.keyboard.visible and not panel.reveal_spelling.visible,
  "Dictation starts with an empty focused entry and hides the spelling")
 await key(KEY_F6)
 check(panel.audio_reference.stream.resource_path.ends_with("/pin.wav"), "F6 plays dictation audio during text entry")
 await key(KEY_P, "p")
 await key(KEY_E, "e")
 await key(KEY_N, "n")
 await key(KEY_ENTER)
 check(panel.cursor == 0 and panel.assisted and not panel.revealed and entry.text == "pen"
  and panel.reveal_spelling.visible and "pin" not in panel.feedback.text,
  "A misspelling preserves the draft and offers a retry or an explicit reveal")
 click(panel, "Hint")
 check("middle vowel" in panel.feedback.text and "sit" in panel.feedback.text and "pin" not in panel.feedback.text,
  "Short-vowel help uses a different example word")
 entry.select_all()
 await key(KEY_P, "P")
 await key(KEY_I, "I")
 await key(KEY_N, "N")
 await key(KEY_ENTER)
 check(panel.revealed and panel.correct == 1 and panel.independent == 0, "Enter accepts uppercase spelling and records the retry")
 click(panel, "Continue")
 await pad(JOY_BUTTON_Y)
 check(panel.audio_reference.stream.resource_path.ends_with("/bit.wav"), "Gamepad Y plays dictation audio")
 await pad(JOY_BUTTON_X)
 var keyboard: GridContainer = panel.dictation_input.keyboard
 check(keyboard.visible and keyboard.get_child_count() == 27 and game.pilot.paused,
  "Gamepad X opens the full alphabet and erase key in the paused activity")
 await pad(JOY_BUTTON_DPAD_RIGHT)
 await pad(JOY_BUTTON_A)
 check(panel.dictation_input.entry.text == "b", "D-pad and A type a letter with the on-screen keyboard")
 panel.dictation_input.erase.grab_focus()
 await pad(JOY_BUTTON_A)
 check(panel.dictation_input.entry.text.is_empty() and panel.dictation_input.check.disabled,
  "Gamepad erase clears the draft and disables empty submission")
 for letter in "bit":
  var letter_button: Button = keyboard.get_child(letter.unicode_at(0) - "a".unicode_at(0))
  letter_button.grab_focus()
  await pad(JOY_BUTTON_A)
 panel.dictation_input.check.grab_focus()
 await pad(JOY_BUTTON_A)
 check(panel.revealed and panel.independent == 1, "Gamepad spelling submits successfully")
 await pad(JOY_BUTTON_A)
 await key(KEY_L, "l")
 check(panel.dictation_input.entry.text == "l", "L types a letter during dictation")
 await key(KEY_I, "i")
 await key(KEY_P, "p")
 await key(KEY_ENTER)
 click(panel, "Continue")
 var stats: Dictionary = panel.journal.record("short-i")
 check(stats.get("dictation_total") == 3 and stats.get("dictation_independent") == 2 and panel.journal.fireflies == 60,
  "A completed dictation round saves its own first-try count and awards ten fireflies")
 panel._start_round("dictation", panel.selected)
 await key(KEY_B, "b")
 await key(KEY_ENTER)
 click(panel, "Show spelling")
 check(panel.revealed and panel.correct == 0 and "pin" in panel.feedback.text, "Requesting the spelling gives feedback without scoring a correct answer")
 click(panel, "Continue")
 click(panel, "Skip")
 click(panel, "Skip")
 check(panel.journal.fireflies == 60, "Revealed and skipped words earn no additional rewards")
 panel.open_station()
 click(panel, "Progress")
 var details: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(details.any(func(label: Label) -> bool: return "Word Dictation · 2 of 6 first try" in label.text),
  "The progress journal reports dictation practice separately")

func check_decoding(panel: Control) -> void:
 var unique := {}
 var valid := true
 for lesson_index in panel.curriculum.lessons.size():
  var tasks: Array[Dictionary] = panel.curriculum.questions("decode", lesson_index)
  valid = valid and tasks.size() == 2
  for task in tasks:
   valid = valid and "".join(task.spelling) + str(task.silent) == task.word
   valid = valid and task.phones.size() == task.spelling.size() and task.kind == "decode"
   valid = valid and panel.curriculum.sounds(task.word).is_empty()
   valid = valid and ResourceLoader.exists(Curriculum.audio_path(task.word))
   unique[task.word] = true
 check(valid and unique.size() == 32, "All sixteen patterns include two decoding prompts with distinct bundled clips")
 panel.open_station("arcade")
 var score: Dictionary = panel.journal.record("silent-e").duplicate()
 choose_arcade_levels(panel, "Decode Trail")
 click(panel, "Silent E")
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.mode == "decode" and not panel.revealed and not panel.audio_reference.playing
  and labels.any(func(label: Label) -> bool: return label.text == "fime")
  and not labels.any(func(label: Label) -> bool: return label.text == "/aɪ/"),
  "Decode Trail presents the printed word before any audio or phonetic answer")
 click(panel, "Show letter groups")
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "e · silent")
  and not labels.any(func(label: Label) -> bool: return label.text == "/aɪ/")
  and not panel.audio_reference.playing and panel.decode_compared == 0,
  "The optional group hint keeps the reference and phonemes hidden")
 await key(KEY_L)
 labels = panel.body.find_children("*", "Label", true, false)
 check(panel.revealed and panel.audio_reference.stream.resource_path.ends_with("/fime.wav")
  and labels.any(func(label: Label) -> bool: return label.text == "/aɪ/")
  and panel.decode_compared == 1,
  "Keyboard L plays the reference and shows how the sound groups map to the printed word")
 await pad(JOY_BUTTON_Y)
 check(panel.audio_reference.stream.resource_path.ends_with("/fime.wav") and panel.decode_compared == 1,
  "Gamepad Y replays the reference without counting a second review")
 await pad(JOY_BUTTON_A)
 check(panel.cursor == 1 and not panel.revealed and not panel.audio_reference.playing,
  "Gamepad A advances to a fresh word with the audio hidden")
 click(panel, "Skip")
 var updated: Dictionary = panel.journal.record("silent-e")
 check(updated.get("decode_compared") == 1 and updated.independent == score.independent
  and updated.total == score.total and panel.journal.fireflies == 60,
  "A decoding round saves reference use without awarding points or changing scored practice")
 panel.open_station()
 click(panel, "Progress")
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "Decode Trail · 1 reference opened"),
  "The progress journal shows decoding practice separately")

func check_two_syllables(panel: Control) -> void:
 var unique := {}
 var valid := true
 for set_index in range(2):
  var tasks: Array[Dictionary] = panel.curriculum.questions("syllables", set_index)
  valid = valid and tasks.size() == 6
  for task in tasks:
   var joined := ""
   valid = valid and task.syllables.size() == 2
   for part: Dictionary in task.syllables:
    valid = valid and "".join(part.spelling) + str(part.silent) == part.word
    valid = valid and part.phones.size() == part.spelling.size()
    joined += part.word
   valid = valid and joined == task.word and ResourceLoader.exists(Curriculum.audio_path(task.word))
   unique[task.word] = true
 check(valid and unique.size() == 12, "Both syllable sets have six distinct compounds with aligned sounds and audio")

 panel.open_station("arcade")
 choose_arcade_levels(panel, "Decode Trail")
 await process_frame
 find_button(panel, "Two closed syllables").grab_focus()
 await pad(JOY_BUTTON_DPAD_RIGHT)
 await pad(JOY_BUTTON_A)
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.mode == "syllables" and panel.selected == 1 and not panel.revealed and not panel.audio_reference.playing
  and labels.any(func(label: Label) -> bool: return label.text == "cupcake")
  and not labels.any(func(label: Label) -> bool: return label.text == "cake"),
  "The gamepad selects the silent-E set and displays the whole word first")
 click(panel, "Show syllables")
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "cup")
  and labels.any(func(label: Label) -> bool: return label.text == "cake")
  and not labels.any(func(label: Label) -> bool: return label.text == "/eɪ/")
  and not panel.audio_reference.playing and panel.decode_compared == 0,
  "The syllable hint divides the word visually and keeps the audio and sounds hidden")
 await pad(JOY_BUTTON_Y)
 labels = panel.body.find_children("*", "Label", true, false)
 check(panel.revealed and panel.decode_compared == 1 and panel.audio_reference.stream.resource_path.ends_with("/cupcake.wav")
  and labels.any(func(label: Label) -> bool: return label.text == "/ʌ/")
  and labels.any(func(label: Label) -> bool: return label.text == "/eɪ/")
  and labels.any(func(label: Label) -> bool: return label.text == "e · silent"),
  "The reference plays the compound and shows each syllable's vowel and the silent E")
 await key(KEY_L)
 check(panel.decode_compared == 1 and panel.audio_reference.stream.resource_path.ends_with("/cupcake.wav"),
  "Keyboard replay leaves the two-syllable review count unchanged")
 await pad(JOY_BUTTON_A)
 for position in range(1, 6):
  check(not panel.revealed and panel.cursor == position, "Advances to a new two-syllable word before revealing it")
  click(panel, "Skip")
 check(panel.journal.record("decode-closed-silent-e").get("decode_compared") == 1
  and panel.journal.record("decode-closed").is_empty()
  and panel.journal.record("silent-e").decode_compared == 1 and panel.journal.fireflies == 60,
  "The closed-plus-silent-E set records one reviewed word independently of lesson accuracy and rewards")
 click(panel, "Choose another set")
 click(panel, "Two closed syllables")
 check(panel.round_questions[0].word == "sunset" and panel.cursor == 0 and not panel.revealed,
  "The round summary returns directly to the two-syllable set picker")
 panel.open_station()
 click(panel, "Progress")
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "Closed + silent E · 1 reference opened"),
  "The progress journal shows reference use by syllable set")

func check_three_syllables(panel: Control) -> void:
 var set_index: int = panel.curriculum.syllable_sets.find_custom(func(course: Dictionary) -> bool:
  return course.id == "decode-prefix-ing")
 check(set_index >= 0, "The prefix and -ing set is in the curriculum")
 if set_index < 0:
  return
 var tasks: Array[Dictionary] = panel.curriculum.questions("syllables", set_index)
 var words := {}
 var valid := tasks.size() == 8
 for task in tasks:
  var parts: Array[Dictionary] = task.syllables
  if parts.size() != 3:
   valid = false
   continue
  valid = valid and parts[0].role == "Prefix" and parts[0].word in ["un", "re"]
  valid = valid and parts[1].role == "Base word" and parts[2].role == "Suffix" and parts[2].word == "ing"
  valid = valid and parts[2].phones == PackedStringArray(["ɪ", "ŋ"])
  valid = valid and task.word == parts[0].word + parts[1].word + parts[2].word
  valid = valid and ResourceLoader.exists(Curriculum.audio_path(task.word))
  words[task.word] = true
 check(valid and words.size() == 8, "All eight longer words have distinct references and three labeled parts")
 var fireflies: int = panel.journal.fireflies
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Decode Trail")
 check(find_button(panel, "Two closed syllables") != null and find_button(panel, "Prefixes + -ing") != null,
  "The manual Decode Trail picker groups both levels in one place")
 click(panel, "Prefixes + -ing")
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.selected == set_index and not panel.revealed and not panel.audio_reference.playing
  and labels.any(func(label: Label) -> bool: return label.text == "unpacking")
  and not labels.any(func(label: Label) -> bool: return label.text == "pack"),
  "The first prompt offers the whole word before the hint and audio")
 click(panel, "Show syllables")
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "Base word")
  and labels.any(func(label: Label) -> bool: return label.text == "pack")
  and not panel.audio_reference.playing and panel.decode_compared == 0,
  "The hint labels the word parts while leaving the reference available")
 await pad(JOY_BUTTON_Y)
 labels = panel.body.find_children("*", "Label", true, false)
 check(panel.revealed and panel.decode_compared == 1 and panel.audio_reference.stream.resource_path.ends_with("/unpacking.wav")
  and labels.any(func(label: Label) -> bool: return label.text == "/ŋ/"),
  "The whole-word reference reveals the sound groups, including the ng digraph")
 click(panel, "Next word")
 for i in range(1, tasks.size()):
  click(panel, "Skip")
 check(panel.journal.record("decode-prefix-ing").get("decode_compared") == 1 and panel.journal.fireflies == fireflies,
  "The new set records reference use separately from scores and rewards")
 click(panel, "Choose another set")
 check(panel.mode == "arcade_levels" and find_button(panel, "Prefixes + -ing") != null,
  "The round returns to the grouped Decode Trail picker")

func check_story_trail(panel: Control) -> void:
 var valid := true
 for index in range(4):
  var story: Dictionary = panel.curriculum.stories[index]
  var tasks: Array[Dictionary] = panel.curriculum.questions("story", index)
  valid = valid and story.sentences.size() == 4 and tasks.size() == 2
  valid = valid and ResourceLoader.exists(Curriculum.audio_path(story.id))
  for task in tasks:
   valid = valid and task.kind == "story" and task.choices.size() == 3 and task.word in task.choices
   valid = (valid and task.evidence.size() == 1
    and task.evidence[0] in range(story.sentences.size()) and task.word not in task.hint)
 check(valid, "All four stories have reference audio, two questions, valid supporting lines and answer-free hints")

 panel.open_station("arcade")
 choose_arcade_levels(panel, "Story Trail", true)
 find_button(panel, "Sam's Cap").grab_focus()
 await pad(JOY_BUTTON_A)
 var labels: Array[Node] = panel.body.find_children("*", "Label", true, false)
 check(panel.mode == "story" and labels.any(func(label: Label) -> bool: return label.text == "Sam has a red cap.")
  and not labels.any(func(label: Label) -> bool: return label.text == "Who sits on the cap?")
  and not panel.audio_reference.playing,
  "Gamepad A opens a passage with no question or audio before the learner is ready")
 await pad(JOY_BUTTON_A)
 click(panel, "A dog")
 check(not panel.revealed and panel.cursor == 0 and panel.assisted and "A cat" not in panel.feedback.text,
  "A wrong answer invites rereading without revealing the answer")
 click(panel, "Hint")
 check("second sentence" in panel.feedback.text and "A cat" not in panel.feedback.text,
  "The hint points back to the supporting sentence without quoting it")
 click(panel, "A cat")
 check(panel.revealed and "A cat sits on the cap." in panel.feedback.text and panel.independent == 0,
  "The correct answer reveals the supporting text and records assisted practice")
 await pad(JOY_BUTTON_A)
 click(panel, "Red")
 check(panel.revealed and panel.independent == 1 and "Sam has a red cap." in panel.feedback.text,
  "A fresh question can still be answered independently")
 click(panel, "Continue")
 var record: Dictionary = panel.journal.record("story-sams-cap")
 check(record.get("total") == 2 and record.get("correct") == 2 and record.get("independent") == 1
  and panel.journal.fireflies == 60, "Story questions save separate practice without affecting fireflies")

 click(panel, "Choose another story")
 click(panel, "The Splash")
 await key(KEY_L)
 check(panel.story_audio_used and panel.audio_reference.stream.resource_path.ends_with("/story-the-splash.wav"),
  "Keyboard L plays the selected story aloud")
 click(panel, "Answer questions")
 await pad(JOY_BUTTON_Y)
 check(panel.assisted and panel.audio_reference.stream.resource_path.ends_with("/story-the-splash.wav"),
  "Gamepad Y replays the passage and counts audio as help")
 click(panel, "A fish")
 click(panel, "Continue")
 check(panel.assisted and panel.independent == 0, "Hearing the passage applies to later questions in the same round")
 click(panel, "Skip")
 panel.open_station()
 click(panel, "Progress")
 labels = panel.body.find_children("*", "Label", true, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "Sam's Cap · 1 of 2 story questions first try"),
  "Story comprehension appears independently in the progress journal")

func steer_to_pad(crossing: Node3D, choice: int) -> float:
 var pad: Label3D = crossing.pads[crossing.cursor][choice]
 var target := pad.global_position.x
 var move := KEY_A if target < game.pilot.position.x else KEY_D
 hold_key(move, true)
 for frame in 110:
  if absf(game.pilot.position.x - target) < .04:
   break
  await physics_frame
 hold_key(move, false)
 for frame in 10:
  await physics_frame
 hold_key(KEY_W, true)
 for frame in 13:
  await physics_frame
 await key(KEY_SPACE)
 var highest: float = game.pilot.position.y
 var prior_cursor: int = crossing.cursor
 var prior_status: String = crossing.status
 for frame in 65:
  highest = maxf(highest, game.pilot.position.y)
  if crossing.cursor != prior_cursor or crossing.status != prior_status:
   break
  await physics_frame
 hold_key(KEY_W, false)
 return highest

func check_world_crossing(panel: Control) -> void:
 panel.close()
 var initial_offset: Vector3 = game.woodland.overhead_view_offset
 game.camera_rig.view_mode = 1
 panel.open_station("arcade")
 var prior: Dictionary = panel.journal.record("short-a").duplicate()
 choose_arcade_levels(panel, "Lily Pad Crossing")
 click(panel, "Short A")
 var crossing: Node3D = game.woodland.echo_crossing
 check(crossing.running and not panel.visible and not game.pilot.paused
  and game.camera_rig.view_mode == 0 and crossing.pads[0][0].visible and not crossing.pads[1][0].visible
  and not crossing.sign.visible and game.hud.world_practice_controls == "crossing",
  "The world crossing closes the menu, focuses the camera and labels the first pair of pads")
 for frame in 8:
  await physics_frame
 await key(KEY_F)
 check(crossing.voice.stream.resource_path.ends_with("/map.wav") and crossing.cursor == 0,
  "F replays the shared listening word without submitting a choice")
 var device: int = game.controls.device
 game.controls.device = 0
 crossing.voice.stop()
 await pad(JOY_BUTTON_Y)
 game.controls.device = device
 check(crossing.voice.playing and crossing.cursor == 0, "Gamepad Y replays the same word in the world")
 var correct_pad: int = crossing.tasks[0].choices.find(crossing.tasks[0].word)
 var wrong_height := await steer_to_pad(crossing, 1 - correct_pad)
 check(wrong_height > .45 and crossing.retried and crossing.cursor == 0
  and crossing.pads[0][1 - correct_pad].modulate == crossing.RETRY_COLOR,
  "A physical hop onto the wrong pad marks a retry and returns the frog to its dock")
 for frame in 8:
  await physics_frame
 var right_height := await steer_to_pad(crossing, correct_pad)
 check(right_height > .45 and crossing.cursor == 1 and crossing.independent == 0
  and crossing.pads[1][0].visible and crossing.voice.stream.resource_path.ends_with("/bat.wav"),
  "A physical hop onto the matching pad unlocks the next row and plays its word")
 for frame in 8:
  await physics_frame
 game.pilot.reset_position(crossing.to_global(Vector3(0, .04, -crossing.ROW_DISTANCE)))
 for frame in 8:
  await physics_frame
 check(crossing.cursor == 1 and not crossing.retried and "Back on the dock" in crossing.status,
  "Dropping between the pads returns to the checkpoint without grading the word")
 for row in range(1, 3):
  if crossing.cursor != row:
   break
  var choice: int = crossing.tasks[row].choices.find(crossing.tasks[row].word)
  var label: Label3D = crossing.pads[row][choice]
  game.pilot.reset_position(label.global_position - Vector3.UP * .32)
  for frame in 16:
   await physics_frame
 var progress: Dictionary = panel.journal.record("short-a")
 check(crossing.finished and crossing.independent == 2 and progress.total == prior.total + 3
  and progress.independent == prior.independent + 2 and panel.journal.fireflies == 60,
  "Finishing the physical crossing records the three words and shares the panel's one-time prize")
 await key(KEY_F5)
 check(panel.visible and panel.mode == "arcade" and not crossing.running
  and game.camera_rig.view_mode == 1 and game.woodland.overhead_view_offset == initial_offset
  and game.hud.world_practice_controls.is_empty(),
  "F5 returns to the Practice Arcade and restores the former camera view")

func step_on_forge(forge: Node3D, target: Vector2) -> void:
 game.pilot.reset_position(forge.to_global(Vector3(target.x, .04, target.y)))
 for frame in 10:
  await physics_frame

func collect_forge_groups(forge: Node3D, groups: Array) -> void:
 for group: String in groups:
  var task: Dictionary = forge.tasks[forge.cursor]
  var index: int = task.choices.find(group)
  await step_on_forge(forge, forge.STONES[index])

func check_world_forge(panel: Control) -> void:
 var forge: Node3D = game.woodland.echo_forge
 var supported := true
 for index in panel.curriculum.lessons.size():
  supported = supported and forge.supports(panel.curriculum.questions("forge", index))
 check(supported, "The Forge courtyard supports all sixteen lesson tile banks")
 panel.open_station("arcade")
 var prior_total := int(panel.journal.record("short-a").total)
 choose_arcade_levels(panel, "Word Forge")
 click(panel, "Short A")
 check(forge.running and not panel.visible and not game.pilot.paused and game.camera_rig.view_mode == 0
  and forge.voice.stream.resource_path.ends_with("/map.wav")
  and game.hud.world_practice_controls == "forge",
  "World Word Forge opens the tile court with the spoken word and contextual controls")
 await key(KEY_F)
 check(forge.voice.playing and forge.draft.is_empty(), "Replaying the word leaves the tile draft empty")
 hold_key(KEY_W, true)
 for frame in 155:
  if not forge.draft.is_empty():
   break
  await physics_frame
 hold_key(KEY_W, false)
 check(forge.draft == [1] and forge.stones[1].material_override == forge.used,
  "Normal keyboard movement collects the letter group when the frog steps onto it")
 var device: int = game.controls.device
 game.controls.device = 0
 await pad(JOY_BUTTON_B)
 game.controls.device = device
 check(forge.draft.is_empty() and forge.stones[1].material_override == forge.ready_tile
  and forge.previous_stone == 1, "Gamepad B returns the last tile without recollecting it underfoot")
 await step_on_forge(forge, forge.CHECK_STONE)
 check(forge.cursor == 0 and not forge.retried and "empty slots" in forge.status,
  "An early check asks the player to fill the slots")
 var task: Dictionary = forge.tasks[0]
 await collect_forge_groups(forge, [task.tiles[0], task.tiles[2], task.tiles[1]])
 await step_on_forge(forge, forge.CHECK_STONE)
 check(forge.cursor == 0 and forge.retried and forge.draft.size() == 3 and "Undo" in forge.status,
  "An incorrect spelling keeps the full draft for revision")
 await key(KEY_B)
 await key(KEY_B)
 await collect_forge_groups(forge, task.tiles.slice(1))
 await step_on_forge(forge, forge.CHECK_STONE)
 check(forge.cursor == 1 and forge.draft.is_empty() and forge.independent == 0
  and forge.voice.stream.resource_path.ends_with("/bat.wav"),
  "Checking a revised spelling advances the round without first-try credit")
 for index in range(1, 3):
  if forge.cursor != index:
   break
  await collect_forge_groups(forge, forge.tasks[index].tiles)
  await step_on_forge(forge, forge.CHECK_STONE)
 var progress: Dictionary = panel.journal.record("short-a")
 check(forge.finished and forge.independent == 2 and progress.get("forge") and progress.total == prior_total + 3
  and panel.journal.fireflies == 70, "A completed world Forge round saves practice and awards its first prize")
 await key(KEY_F5)
 check(panel.visible and panel.mode == "arcade" and not forge.running and game.hud.world_practice_controls.is_empty(),
  "F5 closes the physical Forge and restores the regular controls")
 choose_arcade_levels(panel, "Word Forge", true)
 click(panel, "Short A")
 for index in range(3):
  drive_answer(panel)
 check(panel.journal.fireflies == 70 and panel.journal.record("short-a").total == prior_total + 6,
  "The panel and courtyard share a per-pattern completion prize and practice record")

func walk_step(trail: Node3D, x: float, z: float) -> void:
 game.pilot.reset_position(trail.to_global(Vector3(x, .04, z)))
 for frame in 9:
  await physics_frame

func select_story_answer(trail: Node3D, answer: String) -> int:
 var task: Dictionary = trail.tasks[trail.cursor]
 var index: int = task.choices.find(answer)
 await walk_step(trail, trail.ANSWER_X[index], trail.ANSWER_Z)
 return index

func check_story_walk(panel: Control) -> void:
 var trail: Node3D = game.woodland.echo_story_walk
 var supported := true
 for index in panel.curriculum.stories.size():
  supported = supported and trail.supports(panel.curriculum.questions("story", index), panel.curriculum.stories[index])
 check(supported, "All stories fit the numbered trail and answer clearing")
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Story Trail")
 click(panel, "The Stuck Sled")
 check(trail.running and not panel.visible and not game.pilot.paused and not trail.voice.playing
  and game.hud.world_practice_controls == "story" and not trail.choices[0].visible,
  "Starting a Story Walk returns to the world without revealing answers or playing narration")
 hold_key(KEY_W, true)
 for frame in 130:
  if trail.sign_index == 0:
   break
  await physics_frame
 hold_key(KEY_W, false)
 check(trail.seen == [0] and "Glen has a red sled." in trail.text_for_hud(),
  "Normal movement past the first post displays the first sentence")
 await walk_step(trail, 0, trail.ANSWER_Z)
 check(not trail.reading_complete() and not trail.answered and not trail.choices[0].visible,
  "Walking into the clearing early leaves the answer stones closed")
 for index in range(1, 4):
  await walk_step(trail, 0, trail.SIGN_Z[index])
 check(trail.reading_complete() and trail.choices[0].visible and trail.seen.size() == 4,
  "Passing all four posts opens the clearing's first question")
 await walk_step(trail, 0, trail.SIGN_Z[1])
 check(trail.seen.size() == 4 and "The sled gets stuck in mud." in trail.text_for_hud(),
  "Returning to a post displays the same sentence without incrementing the visit count")
 var device: int = game.controls.device
 game.controls.device = 0
 await pad(JOY_BUTTON_B)
 game.controls.device = device
 check(trail.clue_signs == [1] and trail.signs[1].modulate == trail.CLUE and "second sentence" in trail.feedback,
  "Gamepad B points to the supporting post before grading")
 await key(KEY_R)
 check(trail.reading_complete() and trail.clue_signs == [1] and not trail.answered,
  "Recovering to the clearing preserves the visited posts and the hint")
 var wrong := await select_story_answer(trail, "Grass")
 check(not trail.answered and trail.cursor == 0 and trail.markers[wrong].material_override == trail.wrong_marker,
  "A wrong answer leaves the question open for rereading")
 var right := await select_story_answer(trail, "Mud")
 check(trail.answered and trail.next_sign.visible and trail.markers[right].material_override == trail.right_marker
  and "The sled gets stuck in mud." in trail.feedback and trail.independent == 0,
  "A matching answer shows its supporting sentence and opens Continue")
 await walk_step(trail, 0, trail.CONTINUE_Z)
 check(trail.cursor == 1 and not trail.answered and not trail.next_sign.visible and trail.reading_complete(),
  "Continue opens the next question and keeps the previously read story available")
 await select_story_answer(trail, "Fran")
 await key(KEY_F)
 check(trail.answered and trail.heard_story and trail.voice.stream.resource_path.ends_with("/story-the-stuck-sled.wav"),
  "The reference narration can be replayed after answering")
 await walk_step(trail, 0, trail.CONTINUE_Z)
 var practice: Dictionary = panel.journal.record("story-the-stuck-sled")
 check(trail.finished and trail.independent == 1 and practice.get("correct") == 2 and practice.get("independent") == 1
  and panel.journal.fireflies == 70,
  "Finishing the walk saves comprehension in the existing story journal")
 await key(KEY_F5)
 check(panel.visible and panel.mode == "arcade" and not trail.running and game.hud.world_practice_controls.is_empty(),
  "Leaving the trail restores normal exploration and returns to the arcade")

func check_kite_story(panel: Control) -> void:
 var id := "story-the-kite-at-the-lake"
 var trail: Node3D = game.woodland.echo_story_walk
 var fireflies: int = panel.journal.fireflies
 var voice := load(Curriculum.audio_path(id)) as AudioStreamWAV
 check(voice != null and voice.get_length() > 20, "The longer story includes its read-aloud recording")
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Story Trail", true)
 click(panel, "The Kite at the Lake")
 check(panel.story_lines.size() == 8 and not panel.audio_reference.playing,
  "The reading panel opens the eight-sentence story before questions and narration")
 click(panel, "Answer questions")
 click(panel, "Hint")
 check(not panel.revealed and panel.assisted and panel.story_lines[4].get_theme_color("font_color") == panel.GOLD
  and panel.story_lines[6].get_theme_color("font_color") == panel.GOLD
  and panel.story_lines[2].get_theme_color("font_color") != panel.GOLD,
  "The first hint highlights both supporting sentences while the question stays open")
 click(panel, "Reach the kite")
 check(panel.revealed and "highlighted clues" in panel.feedback.text and panel.story_lines[4].get_theme_color("font_color") == panel.GOLD
  and panel.story_lines[6].get_theme_color("font_color") == panel.GOLD,
  "The answer asks the reader to explain the connection between both highlighted clues")
 click(panel, "Continue")
 click(panel, "The line")
 click(panel, "Continue")
 click(panel, "Kite drops")
 click(panel, "Continue")
 var progress: Dictionary = panel.journal.record(id)
 check(progress.get("total") == 3 and progress.get("correct") == 3 and progress.get("independent") == 2,
  "The panel saves all three questions and distinguishes independent answers")

 panel.open_station("arcade")
 choose_arcade_levels(panel, "Story Trail")
 click(panel, "The Kite at the Lake")
 await walk_step(trail, 0, trail.SIGN_Z[0])
 check(trail.lines_per_post == 2 and trail.seen == [0]
  and "hike to the lake" in trail.text_for_hud() and "rise in the wind" in trail.text_for_hud(),
  "The first post displays both opening sentences")
 for index in range(1, trail.SIGN_Z.size()):
  await walk_step(trail, 0, trail.SIGN_Z[index])
 check(trail.reading_complete() and trail.choices[0].visible, "The four reading stops unlock the longer story questions")
 var device: int = game.controls.device
 game.controls.device = 0
 await pad(JOY_BUTTON_B)
 game.controls.device = device
 check(trail.clue_signs == [2, 3] and trail.signs[2].modulate == trail.CLUE and trail.signs[3].modulate == trail.CLUE,
  "Gamepad B marks both posts containing clues")
 await select_story_answer(trail, "Reach the kite")
 check("too high" in trail.feedback and "pulls the branch down" in trail.feedback,
  "The Story Walk result links the two supporting excerpts")
 await walk_step(trail, 0, trail.CONTINUE_Z)
 await select_story_answer(trail, "The line")
 await walk_step(trail, 0, trail.CONTINUE_Z)
 trail.hint()
 check(trail.clue_signs == [1], "Two clue sentences on the same post highlight that post once")
 await select_story_answer(trail, "Kite drops")
 await key(KEY_F)
 check(trail.voice.playing and trail.voice.stream.resource_path.ends_with("/story-the-kite-at-the-lake.wav"),
  "The 3D route can replay the longer narration")
 await walk_step(trail, 0, trail.CONTINUE_Z)
 progress = panel.journal.record(id)
 check(trail.finished and progress.get("total") == 6 and progress.get("correct") == 6
  and progress.get("independent") == 3 and panel.journal.fireflies == fireflies,
  "Panel and walk answers share one story journal with no extra fireflies")
 await key(KEY_F5)

func check_speech(panel: Control) -> void:
 panel.open_station("speech")
 var picker: OptionButton = panel.body.find_child("MicrophoneDevice", true, false)
 var word: Label = panel.body.find_child("SpeechWord", true, false)
 var guide: Label = panel.body.find_child("SpeechSoundGuide", true, false)
 var status: Label = panel.body.find_child("MicrophoneStatus", true, false)
 var meter: ProgressBar = panel.body.find_child("MicrophoneLevel", true, false)
 var first := word.text
 check(picker.item_count > 0 and picker.get_item_metadata(0) == Microphone.DEFAULT_DEVICE,
  "Speech Lab offers the system-default microphone")
 panel.microphone.preferred_device = "Disconnected test microphone"
 click(panel, "Refresh")
 check(picker.selected == 0 and "unavailable" in status.text,
  "Refreshing falls back to the system default when the chosen microphone is disconnected")
 click(panel, "Sound guide")
 check(guide.is_visible_in_tree() and guide.text == panel.curriculum.lessons[panel.selected].rule, "The sound guide provides a clue for the selected pattern")
 click(panel, "Next word")
 check(word.text != first, "Speech practice can cycle through words for the selected pattern")
 click(panel, "Hear example")
 check(panel.audio_reference.stream.resource_path.ends_with("/" + word.text + ".wav"),
  "Reference playback follows the current word")
 panel.audio_reference.stop()
 click(panel, "Record")
 check(find_button(panel, "Play my recording").disabled and find_button(panel, "Hear both").disabled and panel.visible
  and "unavailable" in status.text and AudioServer.get_bus_index(Microphone.BUS) == -1,
  "Practice remains usable when the microphone is unavailable")

 # Feed a synthetic signal through the same AudioEffectCapture and record path.
 var mic: Node = panel.microphone
 mic._begin(test_signal(0.25), false)
 check(picker.disabled and find_button(panel, "Record").disabled,
  "A microphone check locks the input selector and record button")
 # The audio thread and GUI update independently, especially in a warm headless launch.
 var meter_deadline := Time.get_ticks_msec() + 1500
 while meter.value <= -18 and Time.get_ticks_msec() < meter_deadline:
  await process_frame
 check(meter.value > -18, "The meter displays the input peak from the audio thread")
 click(panel, "Stop check")
 check("looks good" in status.text and mic.recording == null and AudioServer.get_bus_index(Microphone.BUS) == -1,
  "A level check releases its input bus and does not keep audio")
 mic._begin(test_signal(0.0), true)
 await create_timer(0.36).timeout
 click(panel, "Stop recording")
 check("No clear input" in status.text and find_button(panel, "Play my recording").disabled,
  "Silent input leaves playback disabled and gives a useful diagnostic")
 mic._begin(test_signal(0.035), true)
 await create_timer(0.42).timeout
 click(panel, "Stop recording")
 check("quiet" in status.text and mic.recording != null and not find_button(panel, "Play my recording").disabled,
  "An audible quiet clip remains available for self-review")
 click(panel, "Play my recording")
 check(mic.playback.stream == mic.recording, "Playback uses the captured clip")
 await check_speech_playback(panel, mic, word.text)
 await check_speech_retakes(panel, mic, status)
 click(panel, "Hear both takes")
 click(panel, "Next word")
 check(mic.recording == null and mic.previous_recording == null and mic.playback.stream == null
  and meter.value == Microphone.METER_FLOOR_DB and panel.audio_reference.stream == null
  and find_button(panel, "Hear both").disabled and not panel.hear_both_takes.visible,
  "Changing the word stops paired playback and clears both takes, the player and the input meter")
 mic._begin(test_signal(1.0), false)
 await create_timer(0.4).timeout
 click(panel, "Stop check")
 check("clipped" in status.text and mic.recording == null, "Full-scale input shows the clipping diagnostic")
 mic._begin(test_signal(0.25), true)
 panel.close()
 check(mic.operation.is_empty() and mic.recording == null and AudioServer.get_bus_index(Microphone.BUS) == -1,
  "Leaving the Speech Lab stops an active capture and clears its audio")
 panel.open_station("speech")
 var analysis: Label = panel.body.find_child("PronunciationResult", true, false)
 check("Expected  /" in analysis.text, "Speech Lab shows an IPA reference before recording")
 check(find_button(panel, "Analyze").disabled, "Analysis requires a recording even when the backend is present")
 check(not panel.take_analysis_button.visible, "Analysis of both takes requires an earlier recording")
 if "--echo-model-smoke" in OS.get_cmdline_user_args():
  await check_pronunciation_model(panel, mic, analysis)
 panel.close()

func check_speech_playback(panel: Control, mic: Node, word: String) -> void:
 var paired := find_button(panel, "Hear both")
 var take: AudioStreamWAV = mic.recording
 check(paired != null and not paired.disabled, "A recorded take enables paired playback")
 paired.grab_focus()
 await pad(JOY_BUTTON_A)
 check(paired.text == "Stop · Example" and panel.audio_reference.stream.resource_path == Curriculum.audio_path(word)
  and mic.playback.stream == null, "Gamepad A starts the example first and stops overlapping solo playback")
 var deadline := Time.get_ticks_msec() + 4000
 while paired.text == "Stop · Example" and Time.get_ticks_msec() < deadline:
  await process_frame
 check(paired.text == "Stop · Your take" and panel.audio_reference.stream == take,
  "Paired playback advances to the recorded take after the example finishes")
 while paired.text != "Hear both" and Time.get_ticks_msec() < deadline:
  await process_frame
 check(paired.text == "Hear both" and panel.audio_reference.stream == null and mic.recording == take,
  "Finishing the pair releases the playback stream and keeps the take ready to replay")
 click(panel, "Hear both")
 click(panel, "Stop · Example")
 check(paired.text == "Hear both" and panel.audio_reference.stream == null and mic.recording == take,
  "Stopping a pair keeps the recording and clears the playback state")

func check_speech_retakes(panel: Control, mic: Node, status: Label) -> void:
 var first: AudioStreamWAV = mic.recording
 check(not panel.hear_both_takes.visible and mic.previous_recording == null,
  "Comparing takes requires two recordings of the word")
 mic._begin(test_signal(0.18), true)
 check(panel.hear_both.disabled, "Starting another capture disables playback until the take finishes")
 await create_timer(.42).timeout
 click(panel, "Stop recording")
 var second: AudioStreamWAV = mic.recording
 check(first != second and mic.previous_recording == first and panel.hear_both_takes.is_visible_in_tree(),
  "A usable second recording keeps the first for comparison")
 click(panel, "Hear both takes")
 check(panel.hear_both_takes.text == "Stop · Earlier take" and panel.audio_reference.stream == first,
  "Comparing takes plays the earlier recording first")
 var deadline := Time.get_ticks_msec() + 4000
 while panel.hear_both_takes.text == "Stop · Earlier take" and Time.get_ticks_msec() < deadline:
  await process_frame
 check(panel.hear_both_takes.text == "Stop · Latest take" and panel.audio_reference.stream == second,
  "The latest recording follows the earlier one")
 click(panel, "Hear both")
 check(panel.hear_both_takes.text == "Hear both takes" and panel.hear_both.text == "Stop · Example",
  "Switching to the example and latest take stops the take-to-take playback")
 mic._begin(test_signal(0.0), true)
 await create_timer(.36).timeout
 click(panel, "Stop recording")
 check(mic.recording == second and mic.previous_recording == first and not panel.hear_both_takes.disabled
  and "Your last take is still available" in status.text,
  "A silent retry keeps both recordings and reports that the last take is available")
 mic._begin(test_signal(.18), true)
 await create_timer(.09).timeout
 click(panel, "Stop recording")
 check(mic.recording == second and mic.previous_recording == first and "Recording was too short" in status.text,
  "A short retry keeps both recordings and reports its duration problem")
 mic._begin(test_signal(.27), true)
 await create_timer(.42).timeout
 click(panel, "Stop recording")
 check(mic.recording != null and mic.recording != second and mic.previous_recording == second,
  "A third usable recording rolls the comparison forward to the latest two takes")

func check_pronunciation_model(panel: Control, mic: Node, analysis: Label) -> void:
 if not panel.pronunciation.available():
  check(false, "The explicitly requested model smoke has a local model and Python")
  return
 var word: Label = panel.body.find_child("SpeechWord", true, false)
 var example := load(Curriculum.audio_path(word.text)) as AudioStreamWAV
 mic._begin(example, true)
 await create_timer(example.get_length() + .35).timeout
 click(panel, "Stop recording")
 if mic.recording == null:
  check(false, "The reference voice produced a valid in-memory take")
  return
 var fireflies: int = panel.journal.fireflies
 var models: OptionButton = panel.body.find_child("PronunciationBackend", true, false)
 var comparing: bool = "compare" in panel.pronunciation.engines()
 if comparing:
  var index := models.item_count - 1
  check(models.get_item_metadata(index) == "compare" and not models.disabled,
   "The two installed recognizers offer a shared-take comparison")
  models.select(index)
  models.item_selected.emit(index)
 click(panel, "Analyze")
 var started := Time.get_ticks_msec()
 var deadline := started + 65000
 var first_result_ms := -1
 while panel.pronunciation.busy() and Time.get_ticks_msec() < deadline:
  if first_result_ms == -1 and "Waiting for Pasketti Phonetic" in analysis.text:
   first_result_ms = Time.get_ticks_msec() - started
  await process_frame
 if comparing:
  check(first_result_ms >= 0, "The compact result is visible during comparison (%d ms, both finished in %d ms)" % [
   first_result_ms, Time.get_ticks_msec() - started])
  check("Pasketti Phonetic heard  /" in analysis.text and "OpenPronounce heard  /" in analysis.text,
   "Both offline recognizers return sounds from the same take: " + analysis.text.replace("\n", " | "))
  var take: AudioStreamWAV = mic.recording
  click(panel, "Analyze")
  var preview_deadline := Time.get_ticks_msec() + 15000
  while panel.pronunciation.busy() and "Waiting for Pasketti Phonetic" not in analysis.text and Time.get_ticks_msec() < preview_deadline:
   await process_frame
  click(panel, "Cancel analysis")
  check(not panel.pronunciation.busy() and mic.recording == take
   and "OpenPronounce heard  /" in analysis.text and "Analysis canceled" in analysis.text,
   "Canceling after the compact result keeps its phones and the same recording")
 else:
  check("Expected  /" in analysis.text and "Model heard  /" in analysis.text,
   "The real offline model returns sounds to the Speech Lab: " + analysis.text.get_slice("\n", 1))
 await check_take_analysis(panel, mic, analysis, models, word.text)
 check(panel.journal.fireflies == fireflies, "Model feedback leaves learning rewards independent")
 click(panel, "Analyze both takes")
 click(panel, "Next word")
 await process_frame
 check(not panel.pronunciation.busy() and " heard  /" not in analysis.text and mic.recording == null
  and mic.previous_recording == null and not panel.take_analysis_button.visible,
  "Changing words cancels the worker and clears both takes and their feedback")

func check_take_analysis(panel: Control, mic: Node, analysis: Label, models: OptionButton, word: String) -> void:
 var earlier: AudioStreamWAV = mic.recording
 var other_word := "goat" if word != "goat" else "ship"
 var other_example := load(Curriculum.audio_path(other_word)) as AudioStreamWAV
 mic._begin(other_example, true)
 await create_timer(other_example.get_length() + .35).timeout
 click(panel, "Stop recording")
 var latest: AudioStreamWAV = mic.recording
 check(latest != earlier and mic.previous_recording == earlier and panel.take_analysis_button.visible,
  "The two injected recordings enable take comparison")
 if models.get_selected_metadata() == "compare":
  check(panel.take_analysis_button.disabled, "Comparing two takes requires choosing one recognizer")
 var backend := "openpronounce" if "openpronounce" in panel.pronunciation.engines() else "pasketti"
 for index in models.item_count:
  if models.get_item_metadata(index) == backend:
   models.select(index)
   models.item_selected.emit(index)
   break
 var label := str(models.get_item_text(models.selected))
 var started: int = panel.pronunciation.run_number
 var cancel_when_ready := func(_result: Dictionary) -> void:
  check(panel.pronunciation.busy() and panel.pronunciation.run_number == started + 1
   and "Earlier take heard  /" in analysis.text and "Listening to the latest take" in analysis.text,
   "The original worker publishes the earlier result before finishing")
  click(panel, "Cancel analysis")
 panel.pronunciation.partial_result.connect(cancel_when_ready, CONNECT_ONE_SHOT)
 click(panel, "Analyze both takes")
 check(panel.pronunciation.busy() and "Listening to the earlier take" in analysis.text
  and panel.take_analysis_button.disabled, "Take analysis starts with the earlier recording")
 var deadline := Time.get_ticks_msec() + 65000
 while panel.pronunciation.busy() and Time.get_ticks_msec() < deadline:
  await process_frame
 if panel.pronunciation.partial_result.is_connected(cancel_when_ready):
  panel.pronunciation.partial_result.disconnect(cancel_when_ready)
 check(not panel.pronunciation.busy() and "Earlier take heard  /" in analysis.text and "Analysis canceled" in analysis.text
  and mic.previous_recording == earlier and mic.recording == latest,
  "Canceling after the first result keeps that feedback and both recordings")
 started = panel.pronunciation.run_number
 click(panel, "Analyze both takes")
 deadline = Time.get_ticks_msec() + 125000
 while panel.pronunciation.busy() and Time.get_ticks_msec() < deadline:
  await process_frame
 var earlier_phones := analysis.text.get_slice("\n", 2).get_slice("/", 1)
 var latest_phones := analysis.text.get_slice("\n", 3).get_slice("/", 1)
 check(not panel.pronunciation.busy() and not panel.take_analysis_button.disabled and panel.pronunciation.run_number == started + 1
  and analysis.text.get_slice("\n", 1) == label and "Earlier take heard  /" in analysis.text
  and "Latest take heard  /" in analysis.text and earlier_phones != latest_phones
  and mic.previous_recording == earlier and mic.recording == latest,
  "One worker reports the two different takes in order: " + analysis.text.replace("\n", " | "))

func check_automatic_arcade(panel: Control) -> void:
 var saved: RefCounted = panel.journal
 var journal := Journal.new()
 panel.journal = journal
 panel.open_station("arcade")
 check(find_button(panel, "Lily Pad Crossing") != null and find_button(panel, "Decode Trail") != null and
  find_button(panel, "Choose a level or set") != null and
  panel.body.find_children("*", "OptionButton", true, false).is_empty(),
  "The Arcade opens with game choices and leaves level selection in a separate menu")
 journal.set_practice_goal("short-i", "dictation", 1)
 click(panel, "Word Dictation")
 check(panel.mode == "dictation" and panel.round_questions[0].word == "pin",
  "One click starts dictation at the level selected by the active practice goal")
 journal.add_study_focus("syllables", "decode-prefix-ing")
 panel.open_station("arcade")
 click(panel, "Decode Trail")
 check(panel.mode == "syllables" and panel.round_questions[0].word == "unpacking",
  "Decode Trail automatically honors an explicitly chosen longer-word focus")
 journal.finish("sort-long-a", "sort", 8, 8, 8, 1)
 panel.open_station("arcade")
 click(panel, "Vowel Team Sort")
 check(panel.mode == "sort" and panel.round_questions[0].choices == ["OA", "OW"],
  "Completing one sort automatically offers the next vowel set")
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Sound Boxes")
 var labels: Array[Node] = panel.body.find_children("*", "Label", false, false)
 check(labels.any(func(label: Label) -> bool: return label.text == "Short vowels") and
  labels.any(func(label: Label) -> bool: return label.text == "Digraphs") and
  find_button(panel, "Silent E") != null, "The optional list groups levels by their teaching units")
 panel._back()
 check(panel.mode == "arcade_game_picker", "Back from levels returns to the manual game picker")
 click(panel, "Lily Pad Crossing")
 var play_in_panel := find_button(panel, "Play in the panel")
 play_in_panel.grab_focus()
 await pad(JOY_BUTTON_A)
 check(play_in_panel.button_pressed, "Controller A toggles the manual panel option")
 click(panel, "Short A")
 check(panel.mode == "crossing" and game.activities.world_practice == null,
  "Choosing a level after the panel toggle starts the in-panel version")
 panel.journal = saved

func check_automatic_doors(panel: Control) -> void:
 panel.close()
 game.camera_rig.view_mode = 0
 var bee_door := Outpost.doorway_center("spelling_bee")
 var regions_ok := true
 for id: String in Outpost.STATIONS:
  var door := Outpost.doorway_center(id)
  regions_ok = regions_ok and Outpost.doorway_at(door) == id and Outpost.doorway_at(door + Vector3.UP).is_empty()
 check(regions_ok and Outpost.doorway_at(Outpost.CRYSTAL_ENTRANCE).is_empty(),
  "Building doors have their own entrances, away from the garden path and overhead flight")

 game.pilot.reset_position(bee_door + Vector3(1.3, .04, -.2))
 for frame in 4:
  await physics_frame
 check(not panel.visible and Outpost.nearest(game.pilot.global_position) == "spelling_bee",
  "Passing beside a pavilion in the wider station area does not enter it")

 game.pilot.reset_position(bee_door + Vector3(0, .04, -1.8))
 for frame in 4:
  await physics_frame
 hold_key(KEY_S, true)
 for frame in 140:
  if panel.visible:
   break
  await physics_frame
 hold_key(KEY_S, false)
 check(panel.visible and panel.mode == "spelling_bee" and game.pilot.paused and panel.back_button.text == "Step outside",
  "Walking through the pavilion entrance opens the Spelling Bee without an action key")

 await key(KEY_ESCAPE)
 for frame in 8:
  await physics_frame
 check(not panel.visible and not game.pilot.paused, "Closing at a doorway gives movement back without reopening the panel")
 game.pilot.reset_position(bee_door + Vector3(0, .04, -1.25))
 await physics_frame
 await physics_frame
 game.pilot.reset_position(bee_door + Vector3.UP * .04)
 await physics_frame
 await physics_frame
 check(not panel.visible, "Stepping just outside the entry radius keeps the doorway held")
 game.pilot.reset_position(bee_door + Vector3(0, .04, -1.8))
 await physics_frame
 await physics_frame
 game.pilot.reset_position(bee_door + Vector3.UP * .04)
 await physics_frame
 await physics_frame
 check(panel.visible and panel.mode == "spelling_bee", "Leaving the porch and returning opens it again")

 panel.close()
 game.pilot.reset_position(Vector3(0, .04, 4.2))
 await physics_frame
 await physics_frame
 game.open_game_menu(game)
 var shop := Outpost.doorway_center("shop") + Vector3.UP * .04
 game.pilot.reset_position(shop)
 await physics_frame
 await physics_frame
 check(game.game_menu.visible and not panel.visible, "Doorways do not steal focus from the game menu")
 game.game_menu.close()
 await physics_frame
 await physics_frame
 check(not panel.visible, "Dismissing a menu inside a doorway does not unexpectedly open a station")
 game.pilot.reset_position(Vector3(0, .04, 4.2))
 await physics_frame
 await physics_frame
 game.pilot.reset_position(shop)
 await physics_frame
 await physics_frame
 check(panel.visible and panel.mode == "shop", "The Reward Shop entrance opens the shop directly")
 panel.close()

 for station in ["arcade", "speech", "lesson"]:
  game.pilot.reset_position(Outpost.doorway_center(station) + Vector3.UP * .04)
  await physics_frame
  await physics_frame
  check(panel.visible and panel.mode == station and panel.back_button.text == "Step outside",
   "%s opens directly from its entrance" % Outpost.station_title(station))
  if station != "lesson":
   await pad(JOY_BUTTON_B)
 click(panel, "Open lesson")
 check(panel.visible and panel.back_button.text == "Learning Center",
  "A lesson reached through the Learning Center has its own Back destination")
 await key(KEY_ESCAPE)
 check(panel.visible and panel.back_button.text == "Step outside", "Back from the lesson returns to the station menu")
 await pad(JOY_BUTTON_B)
 check(not panel.visible and not game.pilot.paused, "Gamepad B steps outside from the station's main screen")

func check_spelling_bee(panel: Control, save_path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := save_path + ".bee"
 var journal := Journal.new()
 journal.load_from(fixture)
 check(journal.spelling_bee_best.is_empty(), "An empty player save starts without Spelling Bee records")
 panel.close()
 panel.journal = journal
 var porch: Vector3 = Outpost.STATIONS.spelling_bee.at
 game.pilot.global_position = porch - porch.normalized() * 2.8 + Vector3.UP * .06
 await key(KEY_F5)
 check(panel.visible and panel.mode == "spelling_bee" and game.pilot.paused and
  game.woodland.has_node("SpellingBeePavilion"), "The pavilion entrance opens Spelling Bee and pauses the explorer")
 if panel.mode != "spelling_bee":
  panel.journal = saved
  return
 check(find_button(panel, "Vowel patterns") == null, "The bee starts with Play and keeps the level list optional")
 click(panel, "Choose a level or skill")
 click(panel, "Vowel patterns")
 var bee = panel.spelling_bee
 var expected: String = bee.items[0][0]
 var unique: Dictionary = {}
 for item: Array in bee.items:
  unique[item[0]] = true
 check(bee.items.size() == 8 and unique.size() == 8 and panel.dictation_input.entry.text.is_empty(),
  "A round presents eight different words and starts with an empty spelling field")
 var audio_ok := true
 for set_data: Dictionary in Journal.Bee.SETS.values():
  for row: Array in set_data.items:
   audio_ok = audio_ok and ResourceLoader.exists(Curriculum.audio_path(row[0]), "AudioStream") and row[1].count("{word}") == 1
 check(audio_ok, "Every bee word has fallback audio and a sentence with a single blank")
 await key(KEY_F6)
 check(panel.audio_reference.stream != null and panel.audio_reference.stream.resource_path == Curriculum.audio_path(expected),
  "F6 replays the word through the bundled fallback in headless mode")
 click(panel, "Use in a sentence")
 var clue: String = str(bee.items[0][1]).replace("{word}", "____")
 check(panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
  return label.visible and label.text == clue), "Sentence help leaves a blank in place of the spelling")
 await pad(JOY_BUTTON_X)
 check(panel.dictation_input.keyboard.visible, "X opens the alphabet in Spelling Bee")
 var letter: Button = panel.dictation_input.keyboard.get_child(expected.unicode_at(0) - "a".unicode_at(0))
 letter.grab_focus()
 await pad(JOY_BUTTON_A)
 await key(KEY_ESCAPE)
 check(panel.mode == "spelling_bee" and journal.spelling_bee_best.is_empty(), "Pausing practice does not write an incomplete score")
 click(panel, "Resume round")
 check(panel.dictation_input.entry.text == expected.left(1) and bee.items[0][0] == expected,
  "Resuming keeps the same word and in-progress spelling")
 panel.dictation_input.entry.clear()
 for character in expected.to_upper():
  await key(character.unicode_at(0), character)
 await key(KEY_ENTER)
 check(bee.answers.size() == 1 and bee.answers[0].correct, "Enter submits a spelling and accepts uppercase")
 await key(KEY_Z, "z")
 await key(KEY_ENTER)
 for index in range(2, 8):
  click(panel, "Skip word")
 check(panel.mode == "bee_results" and journal.spelling_bee_best == {"vowels":1} and bee.answers.size() == 8 and
  panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
   return label.text.ends_with("You entered z")), "Results distinguish misses and skips and save the first-try score")
 var reopened := Journal.new()
 reopened.load_from(fixture)
 check(reopened.spelling_bee_best == {"vowels":1} and reopened.spelling_check_results.is_empty() and
  reopened.course.observations.is_empty() and reopened.fireflies == 0,
  "The bee best survives a reload without changing assessment or rewards")
 click(panel, "New round")
 for index in 8:
  click(panel, "Skip word")
 check(journal.spelling_bee_best == {"vowels":1}, "A lower score cannot overwrite a personal best")
 click(panel, "New round")
 check(bee.set_id == "vowels" and journal.spelling_bee_level.is_empty(),
  "A manually chosen recording set offers the same difficulty for another round")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(find_button(panel, "Start round") != null and find_button(panel, "Resume round") == null,
  "Another player opens the bee without the first player's score or round")
 click(panel, "Choose a level")
 check(find_button(panel, "Warm-up") != null and find_button(panel, "Vowel patterns").text == "Vowel patterns" and
  find_button(panel, "Longer words") != null, "Manual bee choices are listed together by level")
 panel.close()
 panel.journal = saved

func check_voice_speed(panel: Control, save_path: String) -> void:
 var saved: RefCounted = panel.journal
 var fixture := save_path + ".voice"
 var journal := Journal.new()
 journal.load_from(fixture)
 panel.journal = journal
 panel.open_station("spelling_bee")
 check(panel.voice_speed_button.text == "Voice · Standard", "The default voice speed is standard")
 click(panel, "Choose a level or skill")
 click(panel, "Vowel patterns")
 var prompt: Array = panel.spelling_bee.items[0]
 var entry: LineEdit = panel.dictation_input.entry
 entry.text = "tr"
 panel.voice_speed_button.grab_focus()
 await pad(JOY_BUTTON_A)
 check(journal.slower_voice and panel.voice_speed_button.text == "Voice · Slower" and entry.text == "tr" and
  panel.spelling_bee.items[0] == prompt and panel.spelling_bee.answers.is_empty(),
  "Controller toggles voice speed without restarting the spelling prompt")
 await key(KEY_F6)
 check(panel.audio_reference.slower and panel.audio_reference.stream != null and panel.audio_reference.pitch_scale == 1.0,
  "Panel sends the selected speed to the voice and preserves the recorded fallback pitch")
 var reloaded := Journal.new()
 reloaded.load_from(fixture)
 check(reloaded.slower_voice and reloaded.spelling_bee_best.is_empty() and reloaded.bee_bank.review.is_empty(),
  "The journal reloads the speech preference independently of spelling scores and review")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(panel.voice_speed_button.text == "Voice · Standard", "Another player starts at standard speed")
 panel.journal = reloaded
 for kind: String in ["crossing", "forge", "story"]:
  game.activities._start_world_practice(kind, 0)
  var activity: Variant = game.activities.world_practice
  check(activity != null and activity.voice.slower, "The outdoor %s activity uses the player's speech preference" % kind)
  game.activities._stop_world_practice()
 panel.open_station("spelling_bee")
 check(panel.voice_speed_button.text == "Voice · Slower", "Returning to the original player restores the setting")
 panel.voice_speed_button.grab_focus()
 await key(KEY_ENTER)
 reloaded.load_from(fixture)
 check(not reloaded.slower_voice and panel.voice_speed_button.text == "Voice · Standard",
  "Keyboard can switch back to standard and save the choice")
 panel.close()
 panel.journal = saved

func run() -> void:
 if not "--test-session" in OS.get_cmdline_user_args() or not OS.has_environment("ECHO_VALLEY_TEST_SAVE"):
  push_error("Use --test-session and set ECHO_VALLEY_TEST_SAVE to a disposable file.")
  quit(2)
  return
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 if FileAccess.file_exists(path):
  push_error("The Echo Valley smoke save must not exist.")
  quit(2)
  return
 var curriculum := Curriculum.new()
 check_sound_box_data(curriculum)
 check_speaking_data(curriculum)
 check(curriculum.starter_lessons.size() == 10 and curriculum.lessons.size() == 16,
  "The original ten starter lessons and six vowel-team lessons are available")
 var good_audio := true
 var valid_words := true
 for lesson: Dictionary in curriculum.lessons:
  var words: Array = [lesson.example]
  for probe: Array in lesson.get("probes", []):
   words.append(probe[0])
  for row: Array in lesson.practice:
   valid_words = valid_words and "".join(row[2]) == row[0] and row[0] != row[1]
   words.append(row[0])
  for word: String in words:
   var stream := load(Curriculum.audio_path(word)) as AudioStreamWAV
   good_audio = good_audio and stream != null and stream.get_length() > .18
 check(valid_words, "Tile groups spell each practice word and every contrast is distinct")
 check(good_audio, "Reference audio is imported for every example, practice word and placement prompt")
 check_crystal_rules(curriculum)
 check_placement_data(curriculum)
 check_goal_rules()
 check_history_storage(path)

 game = load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 await key(KEY_N)
 var menu: ExplorerTravelMenu = game.travel_menu
 check(menu.visible, "N opens Places")
 menu._set_filter(3)
 check("echo_valley" in menu.destinations, "Echo Valley appears in the Activities filter")
 check(game.travel.random_candidates().all(func(item: Dictionary) -> bool: return item.id != "echo_valley"),
  "Random travel excludes Echo Valley")
 var index := menu.destinations.find("echo_valley")
 if index < 0:
  await game.shutdown(1)
  return
 menu.selected = index
 await key(KEY_ENTER)
 if not await arrive("echo_valley"):
  check(false, "Places can travel to Echo Valley")
  await game.shutdown(1)
  return
 check(game.woodland.streaming_state().mode == "procedural_activity", "Echo Valley loads its bundled 3D outpost")
 check_crystal_lights([], "The new outpost starts with three dormant crystals and an unlit ring")
 await check_bridge_shape(false, "An unrepaired bridge leaves a visible, non-walkable span gap")
 var panel: Control = game.activities.echo
 panel.journal.load_from(path)
 await key(KEY_F5)
 check(panel.visible and game.pilot.paused and panel.mode == "", "F5 opens the station menu and pauses frog movement")
 await key(KEY_ENTER)
 check(panel.mode == "lesson", "Focused station opens using Enter")
 click(panel, "Open lesson")
 click(panel, "Listen")
 check(panel.audio_reference.stream != null, "Listen selects the bundled spoken example")
 click(panel, "Start lesson")
 drive_answer(panel, true)
 check(panel.cursor == 1 and panel.independent == 0, "A corrected answer advances without first-try credit")
 await key(KEY_ESCAPE)
 check(panel.mode == "" and panel.visible, "Escape returns to the outpost menu")
 await pad(JOY_BUTTON_B)
 check(not panel.visible and not game.pilot.paused, "Gamepad B closes the outpost and gives back movement")
 var reload := Journal.new()
 reload.load_from(path)
 check(reload.checkpoint.get("cursor") == 1 and reload.checkpoint.get("correct") == 1, "Lesson checkpoint survives reloading")
 panel.journal = reload
 await key(KEY_F5)
 await pad(JOY_BUTTON_DPAD_DOWN)
 check(find_button(panel, "Practice Arcade").has_focus(), "D-pad moves between station choices")
 await pad(JOY_BUTTON_DPAD_UP)
 await pad(JOY_BUTTON_A)
 check(panel.mode == "lesson", "Gamepad A opens the focused station")
 click(panel, "Resume Short A")
 check(panel.cursor == 1 and panel.round_questions[panel.cursor].kind == "build", "Resuming starts at the saved tile exercise")
 drive_answer(panel)
 click(panel, "Hint")
 drive_answer(panel)
 check(panel.journal.fireflies == 50 and panel.journal.checkpoint.is_empty() and panel.journal.record("short-a").independent == 1,
  "Completing the lesson awards fireflies and separates hints and retries from first-try answers")
 panel._start_round("lesson", 0)
 for i in range(3):
  drive_answer(panel)
 check(panel.journal.fireflies == 50, "Replaying a lesson cannot award its completion twice")

 panel.open_station("shop")
 click(panel, "Amber beacons")
 check(panel.journal.fireflies == 0 and panel.journal.beacon == "amber" and game.woodland.echo_beacon.emission == Color("#ffd17e"),
  "A purchased beacon changes the outpost lights")
 await check_listening_check(panel)
 await check_sound_counting(panel)
 await check_spelling_sample(panel)
 await check_practice_plan(panel, path)
 await check_study_focus(panel, path)
 await check_word_study_check(panel, path)
 await check_word_study_course(panel, path)
 await check_targeted_course_session(panel, path)
 await check_course_print_history(panel, path)
 await check_focused_pattern_course(panel, path)
 await check_joining_course(panel, path)
 await check_ownership_course(panel, path)
 await check_word_applications(panel, path)
 await check_word_recall(panel, path)
 await check_private_word_review(panel, path)
 await check_word_building_review(panel, path)
 await check_short_course_session(panel, path)
 await check_subject_vocabulary(panel, path)
 await check_guided_course_practice(panel, path)
 await check_guided_vowel_practice(panel, path)
 await check_reserved_ea_family(panel, path)
 await check_practice_finder(panel, path)
 await check_prioritized_course_plan(panel, path)
 await check_mixed_course_visits(panel, path)
 await check_focused_menu_navigation(panel)
 await check_focused_menu_navigation(panel, true)
 await check_attempt_comparison(panel, path)
 check_vowel_teams(panel)
 await check_vowel_sort(panel, path)
 check_long_o(panel, path)
 await check_long_e(panel, path)
 check(panel.journal.recent_rounds.size() == 2, "Only the two finished lessons appear after the listening check")
 await check_review_schedule(panel)
 var due: int = panel.journal.record("short-a").due
 var currency: int = panel.journal.fireflies
 check(panel.journal.finish("short-a", "review", 3, 3, 3, due - 1) == 0, "Early review carries no bonus")
 check(panel.journal.finish("short-a", "review", 3, 3, 3, due) == 30 and panel.journal.fireflies == currency + 30
  and int(panel.journal.record("short-a").due) == due + 3 * 86400, "A due independent review earns a bonus and schedules a longer interval")
 await check_goal_setup(panel)
 await check_sound_pair_guide(panel)
 await check_sound_pair_positions(panel)
 await check_sound_pairs(panel)
 await check_sound_pair_review(panel)
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Lily Pad Crossing", true)
 click(panel, "Short A")
 check(panel.mode == "crossing" and panel.round_questions[0].kind == "listen", "Lily Pad Crossing uses the shared listening exercises")
 for i in range(3):
  drive_answer(panel)
 check(panel.journal.fireflies == 40, "The arcade awards its first completed crossing")
 check(panel.journal.practice_goal.get("completed", 0) == 1, "One matching panel round advances the practice goal")
 panel.open_station("lesson")
 check(find_button(panel, "Practice goal · 1 of 2 rounds") != null, "The Learning Center shows progress toward the goal")
 check_crystal_lights(["listening"], "Completing a panel crossing lights only the Listening crystal")
 await check_sound_practice(panel, path)
 panel.open_station("arcade")
 choose_arcade_levels(panel, "Word Forge", true)
 click(panel, "Short A")
 check(panel.mode == "forge" and panel.round_questions[0].kind == "build", "Word Forge uses the shared tile exercises")
 await check_sound_boxes(panel)
 await check_dictation(panel)
 check_crystal_lights(["listening", "spelling"], "Completing dictation lights Spelling while Reading stays dormant")
 await check_bridge_shape(false, "Two lit crystals leave the north footbridge unrepaired")
 await check_decoding(panel)
 await check_two_syllables(panel)
 await check_three_syllables(panel)
 await check_story_trail(panel)
 await check_kite_story(panel)
 check_crystal_lights(["listening", "spelling", "reading"], "Two correct story answers light Reading and the garden ring")
 await check_bridge_shape(true, "Lighting the final crystal builds a visible, solid span at deck height")
 await check_speech(panel)
 await check_world_crossing(panel)
 check(panel.journal.practice_goal.get("completed", 0) == 2, "The matching outpost round completes the same goal")
 await check_world_forge(panel)
 await check_story_walk(panel)
 await check_practice_history(panel)
 await check_csv_export(panel, path)
 await check_crystal_board(panel)
 await check_lookout_walk(panel)
 panel.close()

 var porch: Vector3 = Outpost.STATIONS.shop.at
 game.pilot.global_position = porch - porch.normalized() * 2.8 + Vector3.UP * .06
 await key(KEY_F5)
 check(panel.mode == "shop", "A station's porch opens the matching panel directly")
 panel.open_station("arcade")
 click(panel, "Lily Pad Crossing")
 check(game.activities.practice_kind == "crossing" and not panel.visible, "One click opens the physical Lily Pad Crossing directly")
 await key(KEY_H)
 check(await arrive("home_woodland_pond"), "Home travel returns from Echo Valley")
 check(game.activities.world_practice == null, "Travel away releases an unfinished crossing")
 var finished_count: int = panel.journal.recent_rounds.size()
 reload = Journal.new()
 reload.load_from(path)
 check(reload.beacon == "amber" and reload.fireflies == 70 and reload.record("short-a").completed
  and reload.record("short-a").get("forge")
  and reload.record("silent-e").segment_total == 6 and reload.record("silent-e").decode_compared == 1
  and reload.record("short-i").dictation_total == 6 and reload.record("decode-closed-silent-e").get("decode_compared") == 1
  and reload.record("decode-prefix-ing").get("decode_compared") == 1
  and reload.record("story-sams-cap").get("independent") == 1
  and reload.record("story-the-stuck-sled").get("correct") == 2
  and reload.record("story-the-kite-at-the-lake").get("correct") == 6
  and reload.placement == 1 and reload.placement_results.get("short-o", {}).get("skipped") == 2,
  "Progress, rewards and currency survive a fresh save load")
 check(reload.sound_count_results.size() == 12 and reload.sound_count_results == panel.journal.sound_count_results,
  "A fresh save load restores every count and skip from the sound check")
 check(reload.spelling_check_results.size() == 12 and reload.spelling_check_results == panel.journal.spelling_check_results,
  "A fresh save load restores spelling check attempts and skips")
 check(reload.recent_rounds.size() == finished_count and reload.recent_rounds.size() > 10
  and reload.recent_rounds.front().topic == "story-the-stuck-sled"
  and reload.recent_rounds.front().in_world,
  "Recent rounds survive reload in completion order with the outpost route recorded")
 check(reload.practice_goal == panel.journal.practice_goal and reload.practice_goal.get("completed", 0) == 2,
  "Goal selection and completion survive reloading the journal")
 panel.journal = reload
 game.travel.request("echo_valley")
 if await arrive("echo_valley"):
  check_crystal_lights(["listening", "spelling", "reading"], "A freshly loaded save lights a newly built garden on arrival")
  check(game.woodland.echo_beacon.emission == Color("#ffd17e"), "The garden lights preserve the equipped reward-shop beacon")
  await check_bridge_shape(true, "The saved crystal goals restore the bridge after traveling away and back")
  await check_lookout_revisit(panel)
  await check_goal_removal(panel)
  await check_automatic_arcade(panel)
  await check_automatic_doors(panel)
  await check_spelling_bee(panel, path)
  await check_voice_speed(panel, path)
 else:
  check(false, "Can return to Echo Valley after reloading the save")
 print("ECHO_VALLEY_SMOKE " + JSON.stringify({"checks":checks, "failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
