extends SceneTree
## Verify through the real Places menu and activity popup with an isolated save.

const Journal := preload("res://scripts/activities/echo_valley_progress.gd")
const Curriculum := preload("res://scripts/activities/echo_valley_lessons.gd")
const Microphone := preload("res://scripts/activities/echo_valley_microphone.gd")
const Outpost := preload("res://scripts/activities/echo_valley_world.gd")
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

func key(code: Key) -> void:
 var event := InputEventKey.new()
 event.keycode = code
 event.physical_keycode = code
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
 check(find_button(panel, "Play my recording").disabled and panel.visible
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
 click(panel, "Next word")
 check(mic.recording == null and mic.playback.stream == null and meter.value == Microphone.METER_FLOOR_DB,
  "Changing the word clears the take, its player and the input meter")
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
 if "--echo-model-smoke" in OS.get_cmdline_user_args():
  await check_pronunciation_model(panel, mic, analysis)
 panel.close()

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
 var deadline := Time.get_ticks_msec() + 65000
 while panel.pronunciation.busy() and Time.get_ticks_msec() < deadline:
  await process_frame
 if comparing:
  check("Pasketti Phonetic heard  /" in analysis.text and "OpenPronounce heard  /" in analysis.text,
   "Both offline recognizers return sounds from the same take: " + analysis.text.replace("\n", " | "))
 else:
  check("Expected  /" in analysis.text and "Model heard  /" in analysis.text,
   "The real offline model returns sounds to the Speech Lab: " + analysis.text.get_slice("\n", 1))
 check(panel.journal.fireflies == fireflies, "Model feedback leaves learning rewards independent")
 click(panel, "Analyze")
 click(panel, "Next word")
 check(not panel.pronunciation.busy() and " heard  /" not in analysis.text and mic.recording == null,
  "Changing words cancels the worker and clears the model result and take")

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
 check(curriculum.lessons.size() == 10, "Ten original starter lessons are available")
 var good_audio := true
 var valid_words := true
 for lesson: Dictionary in curriculum.lessons:
  var words: Array = [lesson.example, lesson.probe[0]]
  for row: Array in lesson.practice:
   valid_words = valid_words and "".join(row[2]) == row[0] and row[0] != row[1]
   words.append(row[0])
  for word: String in words:
   var stream := load(Curriculum.audio_path(word)) as AudioStreamWAV
   good_audio = good_audio and stream != null and stream.get_length() > .18
 check(valid_words, "Tile groups spell each practice word and every contrast is distinct")
 check(good_audio, "Reference audio is imported for every example, practice word and placement prompt")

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
 panel.open_station("lesson")
 click(panel, "Check where to start")
 click(panel, "Skip")
 while panel.cursor < panel.round_questions.size():
  drive_answer(panel)
 check(panel.journal.placement == 0 and panel.journal.fireflies == 0, "Placement suggests the first gap without changing the balance")
 var due: int = panel.journal.record("short-a").due
 var currency: int = panel.journal.fireflies
 check(panel.journal.finish("short-a", "review", 3, 3, 3, due - 1) == 0, "Early review carries no bonus")
 check(panel.journal.finish("short-a", "review", 3, 3, 3, due) == 30 and panel.journal.fireflies == currency + 30
  and int(panel.journal.record("short-a").due) == due + 3 * 86400, "A due independent review earns a bonus and schedules a longer interval")
 panel.open_station("arcade")
 click(panel, "Lily Pad Crossing")
 check(panel.mode == "crossing" and panel.round_questions[0].kind == "listen", "Lily Pad Crossing uses the shared listening exercises")
 for i in range(3):
  drive_answer(panel)
 check(panel.journal.fireflies == 40, "The arcade awards its first completed crossing")
 panel.open_station("arcade")
 click(panel, "Word Forge")
 check(panel.mode == "forge" and panel.round_questions[0].kind == "build", "Word Forge uses the shared tile exercises")
 await check_speech(panel)

 var porch: Vector3 = Outpost.STATIONS.shop.at
 game.pilot.global_position = porch - porch.normalized() * 2.8 + Vector3.UP * .06
 await key(KEY_F5)
 check(panel.mode == "shop", "A station's porch opens the matching panel directly")
 panel.close()
 await key(KEY_H)
 check(await arrive("home_woodland_pond"), "Home travel returns from Echo Valley")
 reload = Journal.new()
 reload.load_from(path)
 check(reload.beacon == "amber" and reload.fireflies == 40 and reload.record("short-a").completed, "Progress, rewards and currency survive a fresh save load")
 print("ECHO_VALLEY_SMOKE " + JSON.stringify({"checks":checks, "failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
