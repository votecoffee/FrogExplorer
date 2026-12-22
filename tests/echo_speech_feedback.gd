extends SceneTree

const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Speech = preload("res://scripts/activities/echo_valley_pronunciation.gd")

class ListeningPanel extends CoursePanel:
 var simulate_listening := false
 var heard := ""
 var reference_available := true
 var sentence_fixture: AudioStreamWAV
 var sentence_capture_count := 0

 func _speak_reference(text: String, fallback_word: String, exact := false) -> bool:
  if not simulate_listening:
   return super._speak_reference(text, fallback_word, exact)
  heard = text
  microphone.stop_playback()
  return reference_available

 func _start_sentence_capture() -> void:
  if sentence_fixture == null:
   super._start_sentence_capture()
   return
  sentence_capture_count += 1
  microphone._begin(sentence_fixture, true)

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 _run.call_deferred()

func _check(passed: bool, message: String) -> void:
 checks += 1
 if not passed:
  failures.append(message)

func _press(panel: Control, caption: String) -> void:
 for button: Button in panel.body.find_children("*", "Button", true, false):
  if button.is_visible_in_tree() and not button.disabled and button.text == caption:
   button.pressed.emit()
   return
 _check(false, "Missing enabled action " + caption)

func _run() -> void:
 var uses_models := "--with-models" in OS.get_cmdline_user_args()
 create_timer(600.0 if uses_models else 60.0).timeout.connect(func() -> void:
  push_error("Speech feedback test timed out")
  quit(1)
 )
 _check_progress_deadlines()
 var expected := PackedStringArray(["k", "æ", "t"])
 var alternate := {"heard":"kɛt", "phones":["k", "ɛ", "t"]}
 var reference := {"heard":"kæt", "phones":["k", "æ", "t"]}
 _check("middle sound /æ/" in Speech.practice_cue(expected, [alternate]), "One vowel difference gives a practice cue")
 _check("whole word" in Speech.practice_cue(expected, [alternate], PackedInt32Array([0])),
  "A difference outside the lesson focus gets a general cue")
 _check("different sounds" in Speech.practice_cue(expected, [alternate, reference]), "Disagreeing models avoid a specific cue")
 _check("heard the sounds" in Speech.practice_cue(expected, [reference]), "A match describes what the model heard")
 _check("heard the sounds" in Speech.practice_cue(PackedStringArray(["b", "aɪ", "t"]), [
  {"heard":"baɪt", "phones":["b", "a", "ɪ", "t"]}]), "Different segmentation can still match")
 _check(Speech.practice_cue(expected, [{"error":"No clear speech"}]).is_empty(), "No feedback is assigned to silence")
 _check("whole word" in Speech.practice_cue(expected, [{"heard":"k æ", "phones":["k","æ"]}]),
  "A shorter decode gets a whole-word replay cue")
 var paired_cases := [
  [reference, reference, Speech.TakeComparison.BOTH_EXAMPLE],
  [reference, alternate, Speech.TakeComparison.EARLIER_EXAMPLE],
  [alternate, reference, Speech.TakeComparison.LATEST_EXAMPLE],
  [alternate, alternate, Speech.TakeComparison.SAME_SOUNDS],
  [alternate, {"phones":["g", "æ", "t"]}, Speech.TakeComparison.DIFFERENT_SOUNDS],
  [alternate, {"phones":["?", "æ", "t"]}, Speech.TakeComparison.UNAVAILABLE],
  [{"error":"No clear input"}, reference, Speech.TakeComparison.UNAVAILABLE],
  [reference, {"phones":[]}, Speech.TakeComparison.UNAVAILABLE],
 ]
 for pair: Array in paired_cases:
  _check(Speech.compare_takes(expected, pair[0], pair[1]) == pair[2],
   "Paired observations distinguish matching, changing and unavailable estimates: " + str(pair))
 _check(Speech.compare_takes(PackedStringArray(["b", "aɪ", "t"]), {"phones":["b", "a", "ɪ", "t"]},
  {"phones":["b", "aɪ", "t"]}) == Speech.TakeComparison.BOTH_EXAMPLE, "Pair comparison tolerates equivalent segmentation")

 var panel := ListeningPanel.new()
 panel.journal.path = ""
 root.add_child(panel)
 panel.open_station("lesson")
 panel._start_round("speak", 0)
 var original_word: String = panel.round_questions[panel.cursor].word
 var history := panel.journal.recent_rounds.duplicate(true)
 var fireflies := panel.journal.fireflies
 _press(panel, "Record this word")
 _check(panel.mode == "speech" and panel.analysis_target == original_word, "Guided speaking opens the lab on the current word")
 var feedback := {"heard":"b ɛ t", "phones":["b", "ɛ", "t"], "seconds":1.0}
 panel._analysis_finished(feedback)
 _check("Model heard" in panel.analysis_summary.text and panel.analysis_practice.visible, "The lab offers a playable follow-up to analysis")
 var partial := feedback.duplicate()
 partial["backend"] = "openpronounce"
 panel._analysis_partial(partial)
 panel._analysis_progress("loading", "pasketti")
 _check("OpenPronounce heard" in panel.analysis_summary.text and "Loading Pasketti Phonetic" in panel.analysis_summary.text,
  "Model-loading status keeps the earlier recognizer result visible")
 panel._analysis_finished({"error":"Analysis timed out."})
 _check("OpenPronounce heard" in panel.analysis_summary.text and panel.analysis_practice.visible,
  "A comparison timeout keeps both the usable result and its practice action")
 panel._analysis_finished({"results":[partial, {"backend":"pasketti", "error":"Local model weights are missing."}]})
 _check("OpenPronounce heard" in panel.analysis_summary.text and "Pasketti Phonetic  ·  Local model weights are missing."
  in panel.analysis_summary.text and "whole word" in panel.analysis_summary.text
  and "Listen for the" not in panel.analysis_summary.text and panel.analysis_practice.visible,
  "A comparison with one usable model offers general practice alongside its setup error")
 _press(panel, "Practice this sound")
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word == original_word,
  "The practice action returns to the same guided word")
 _press(panel, "Record this word")
 panel._back()
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word == original_word,
  "Back returns to the same guided word")

 await _check_speaking_feedback_handoff(panel)
 _check_lab_example_practice(panel)
 _check_listening_pair(panel)
 _check_decode_recording(panel)
 await _check_decode_retakes(panel)
 await _check_early_openpronounce_review(panel)
 _check_dictation_speech_return(panel)
 await _check_dictation_retakes(panel)
 await _check_capture_quality(panel)
 if "--with-models" in OS.get_cmdline_user_args():
  await _check_models(panel)
 await _check_recording_archive(panel)
 await _check_voice_baseline(panel)
 await _check_sentence_enrollment(panel)
 _check_training_review(panel)
 _check(panel.journal.fireflies == fireflies and panel.journal.recent_rounds == history, "Local speech feedback leaves scoring alone")
 panel.free()
 print("ECHO_SPEECH_FEEDBACK ", JSON.stringify({"checks":checks, "failures":failures}))
 quit(0 if failures.is_empty() else 1)

func _check_speaking_feedback_handoff(panel: ListeningPanel) -> void:
 panel.open_station("lesson")
 panel._start_round("speak", 0)
 var word: String = panel.round_questions[panel.cursor].word
 var clip := load(CoursePanel.Curriculum.audio_path(word)) as AudioStreamWAV
 _check(clip != null, "The guided speaking word has bundled audio")
 if clip == null:
  return
 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 var earlier: AudioStreamWAV = panel.microphone.recording
 await _record_fixture(panel, clip)
 var latest: AudioStreamWAV = panel.microphone.recording
 var expected: PackedStringArray = panel.round_questions[panel.cursor].phones
 panel._analysis_finished({"results":[
  {"backend":"openpronounce", "heard":" ".join(expected), "phones":Array(expected)},
  {"backend":"pasketti", "heard":"h ɛ d", "phones":["h", "ɛ", "d"]},
 ]})
 var summary: String = panel.analysis_summary.text
 var run: int = panel.pronunciation.run_number
 _check("heard different sounds" in summary and panel.analysis_practice.visible and panel.speech_review_part == -1,
  "Disagreeing recognizers offer listening on the whole guided word")
 _press(panel, "Practice this sound")
 var recap := panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word == word and recap != null
  and "heard different sounds" in recap.text and panel.microphone.recording == latest
  and panel.microphone.previous_recording == earlier and latest != earlier and earlier != null,
  "Sound Practice keeps both recordings and the listening cue for the same authored word")
 _press(panel, "Play my last take")
 _check(panel.microphone.playback.stream == latest, "Sound Practice can replay the take that was analyzed")
 _press(panel, "Record another take")
 _check(panel.analysis_target == word and panel.analysis_summary.text == summary and panel.analysis_practice.visible
  and panel.microphone.playback.stream == null and panel.pronunciation.run_number == run
  and not panel.hear_both_takes.disabled, "The lab reopens with the two takes and full report without another analysis")
 panel._back()
 _press(panel, "Next word")
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word != word
  and panel.microphone.recording == null and panel.microphone.previous_recording == null
  and panel.speech_report.is_empty() and panel.body.get_node_or_null("SpeechFeedbackRecap") == null,
  "Advancing the speaking round discards the earlier word's recordings and feedback")
 var guided_word: String = panel.round_questions[panel.cursor].word
 var mismatch := {"heard":"h ɛ d", "phones":["h", "ɛ", "d"]}
 _press(panel, "Record this word")
 _press(panel, "Next word")
 var new_word: String = panel.analysis_target
 var new_take := load(CoursePanel.Curriculum.audio_path(new_word)) as AudioStreamWAV
 _check(new_word != guided_word and new_take != null, "The lab can choose a different practice word")
 panel.microphone.recording = new_take
 panel._analysis_finished(mismatch)
 panel._back()
 _check(panel.round_questions[panel.cursor].word == guided_word and panel.microphone.recording == null
  and panel.speech_report.is_empty() and panel.body.get_node_or_null("SpeechFeedbackRecap") == null,
  "Back returns to the original sound exercise without carrying a different word's take or cue")
 _press(panel, "Record this word")
 _press(panel, "Next word")
 panel.microphone.recording = new_take
 panel._analysis_finished(mismatch)
 _press(panel, "Practice this sound")
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word == new_word
  and panel.microphone.recording == new_take and panel.body.get_node_or_null("SpeechFeedbackRecap") != null,
  "The practice action follows the analyzed word when it differs from the original exercise")

func _check_lab_example_practice(panel: ListeningPanel) -> void:
 panel.open_station("speech")
 panel._speech(0, "cat")
 _check(not panel.curriculum.questions("speak", 0).any(func(task: Dictionary) -> bool: return task.word == "cat"),
  "The lab example exercises the route for a word outside guided practice")
 var take := load(CoursePanel.Curriculum.audio_path("cat")) as AudioStreamWAV
 panel.microphone.recording = take
 panel._analysis_finished({"backend":"openpronounce", "heard":"f ɛ t", "phones":["f","ɛ","t"]})
 _press(panel, "Practice this sound")
 var recap := panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(take != null and panel.microphone.recording == take and recap != null and "whole word" in recap.text,
  "Standalone lab feedback travels to the single-word practice turn")
 _check(panel.mode == "speak" and panel.round_questions.size() == 1 and panel.round_questions[0].word == "cat"
  and _has_label(panel, "Say the whole word.") and _has_label(panel, "cat")
  and _has_button(panel, "Listen to cat · L / Y") and _has_button(panel, "Finish practice"),
  "Practice from a lab example keeps the exact word and its playback")
 _press(panel, "Record another take")
 _check(panel.mode == "speech" and panel.analysis_target == "cat" and panel.microphone.recording == take,
  "A retake opens on that same example with the prior audio")
 panel._back()
 _press(panel, "Clear recordings")
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word == "cat"
  and panel.microphone.recording == null and panel.speech_report.is_empty()
  and panel.body.get_node_or_null("SpeechFeedbackRecap") == null and _has_button(panel, "Record this word"),
  "Clearing takes removes the recap and keeps the original single-word practice turn")

func _check_recording_archive(panel: ListeningPanel) -> void:
 var previous_root := OS.get_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV)
 var fixture_root := ProjectSettings.globalize_path("user://").path_join("recording-test-%d" % OS.get_process_id())
 DirAccess.make_dir_recursive_absolute(fixture_root)
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, fixture_root)
 panel.open_station("speech")
 panel._speech(0, "cat")
 var clip := load(CoursePanel.Curriculum.audio_path("cat")) as AudioStreamWAV
 var archive_root := fixture_root.path_join("Recordings")
 _check(clip != null and not panel.save_recordings, "Recording storage defaults to off")
 if clip == null:
  OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, previous_root)
  return
 await _record_fixture(panel, clip)
 _check(panel.microphone.recording != null and not DirAccess.dir_exists_absolute(archive_root),
  "An accepted take stays in memory when archiving is off")
 panel.save_recordings = true
 panel.recording_slot = 3
 panel.microphone._finish_take(null, false)
 panel.microphone._begin(clip, false)
 await create_timer(maxf(clip.get_length() + 0.16, 1.1)).timeout
 _press(panel, "Stop check")
 _check(not DirAccess.dir_exists_absolute(archive_root), "Rejected takes and mic checks create no archive")
 await _record_fixture(panel, clip)
 var slot_path := archive_root.path_join("slot-3")
 var takes := DirAccess.get_directories_at(slot_path) if DirAccess.dir_exists_absolute(slot_path) else PackedStringArray()
 _check(takes.size() == 1 and not takes[0].ends_with(".part"), "The accepted take is committed under the active slot")
 if takes.size() == 1:
  var take_path := slot_path.path_join(takes[0])
  var saved := AudioStreamWAV.load_from_file(take_path.path_join("audio.wav"))
  var context: Variant = JSON.parse_string(FileAccess.get_file_as_string(take_path.path_join("context.json")))
  _check(saved != null and saved.data == panel.microphone.recording.data, "The archived WAV keeps the full PCM")
  _check(context is Dictionary and int(context.version) == 1 and int(context.player_slot) == 3
   and context.prompt_word == "cat" and context.expected_ipa == "k æ t"
   and context.lesson_id == panel.curriculum.lessons[0].id and context.activity == "speech"
   and int(context.sample_rate_hz) == panel.microphone.recording.mix_rate and not context.has("heard") and context.captured_at_utc.ends_with("Z"),
   "The saved context keeps the authored prompt separate from model estimates")
  panel._analysis_finished({"backend":"openpronounce", "heard":"h æ t", "phones":["h", "æ", "t"]})
  var files := DirAccess.get_files_at(take_path)
  var assessments := Array(files).filter(func(file: String) -> bool: return file.begins_with("analysis-"))
  _check(assessments.size() == 1, "A completed analysis writes one sidecar beside the same take")
  if assessments.size() == 1:
   var analysis: Variant = JSON.parse_string(FileAccess.get_file_as_string(take_path.path_join(assessments[0])))
   _check(analysis is Dictionary and analysis.result.heard == "h æ t" and analysis.result.backend == "openpronounce",
    "The analysis sidecar preserves the recognizer's actual estimate")
  await _record_fixture(panel, clip)
  var latest_dir: String = panel.microphone.recording.get_meta(CoursePanel.Recordings.TAKE_DIRECTORY_META, "")
  panel.take_analysis_backend = "openpronounce"
  panel._analysis_finished({"takes":[{"backend":"openpronounce", "heard":"h æ t"},
   {"backend":"openpronounce", "heard":"k æ t"}]})
  var latest_files := Array(DirAccess.get_files_at(latest_dir)).filter(func(file: String) -> bool: return file.begins_with("analysis-"))
  var latest_analysis: Variant = JSON.parse_string(FileAccess.get_file_as_string(latest_dir.path_join(latest_files[0]))) if latest_files.size() == 1 else null
  _check(latest_analysis is Dictionary and latest_analysis.take_role == "latest" and latest_analysis.result.heard == "k æ t"
   and DirAccess.get_files_at(take_path).size() == 4, "Comparing two takes associates estimates with the corresponding WAVs")
 panel.save_recordings = false
 await _record_fixture(panel, clip)
 _check(DirAccess.dir_exists_absolute(slot_path) and DirAccess.get_directories_at(slot_path).size() == 2, "Turning archiving off stops saving new takes")
 panel.save_recordings = true
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, fixture_root.path_join("missing"))
 await _record_fixture(panel, clip)
 _check(panel.microphone.recording != null and "Couldn’t save" in panel.recording_notice.text
  and not DirAccess.dir_exists_absolute(fixture_root.path_join("missing")), "An unwritable program location leaves the take available")
 panel.save_recordings = false
 panel.recording_slot = 1
 panel.close()
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, previous_root)

func _check_voice_baseline(panel: ListeningPanel) -> void:
 var word_set := {}
 for id: String in CoursePanel.VoiceBaseline.SETS:
  var visit := CoursePanel.VoiceBaseline.new()
  _check(visit.begin(id, panel.curriculum) and visit.prompts.size() == 12, "Voice Baseline opens all 12 prompts in Set " + id)
  for prompt: Dictionary in visit.prompts:
   _check(not word_set.has(prompt.word) and not prompt.phones.is_empty()
    and ResourceLoader.exists(CoursePanel.Curriculum.audio_path(prompt.word)),
    "Baseline prompt has distinct text and an authored pronunciation and reference: " + str(prompt.word))
   word_set[prompt.word] = true

 var previous_root := OS.get_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV)
 var fixture_root := ProjectSettings.globalize_path("user://").path_join("voice-baseline-%d" % OS.get_process_id())
 DirAccess.make_dir_recursive_absolute(fixture_root)
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, fixture_root)
 panel.open_station("speech")
 _press(panel, "Voice Baseline")
 var options := panel.body.find_children("*", "Button", true, false).filter(func(button: Button) -> bool:
  return button.text.begins_with("Set "))
 _check(panel.mode == "voice_baseline" and options.size() == 2 and options.all(func(button: Button) -> bool: return button.disabled),
  "Baseline collection uses the active slot's existing recording preference")
 panel.save_recordings = true
 panel.recording_slot = 2
 panel._back()
 _press(panel, "Voice Baseline")
 _press(panel, "Set A · 12 words")
 _check(panel.analysis_target == "cat" and _has_label(panel, "Set A · Word 1 of 12")
  and not _has_button(panel, "Analyze") and not _has_button(panel, "Next word")
  and panel.baseline_next.disabled, "The baseline opens a recording prompt with separate sample navigation")

 var clip := load(CoursePanel.Curriculum.audio_path("cat")) as AudioStreamWAV
 if clip != null:
  var visit_a: String = panel.voice_baseline.visit_id
  panel.microphone._finish_take(null, false)
  _check(panel.baseline_next.disabled, "A rejected baseline attempt leaves the prompt open")
  await _record_fixture(panel, clip)
  var folder: String = panel.microphone.recording.get_meta(CoursePanel.Recordings.TAKE_DIRECTORY_META, "")
  var context: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("context.json")))
  _check(context is Dictionary and context.activity == "voice_baseline" and int(context.player_slot) == 2
   and context.prompt_word == "cat" and context.expected_ipa == "k æ t" and context.voice_baseline["set"] == "a"
   and context.voice_baseline.visit_id == visit_a and int(context.voice_baseline.prompt_number) == 1
   and not context.voice_baseline.heard_example and context.selected_recognizer == "",
   "The WAV context identifies the slot, visit, prompt and whether the example was played")
  var original_mute := AudioServer.is_bus_mute(0)
  AudioServer.set_bus_mute(0, false)
  _press(panel, "Hear example")
  AudioServer.set_bus_mute(0, original_mute)
  await _record_fixture(panel, clip)
  var retake_folder: String = panel.microphone.recording.get_meta(CoursePanel.Recordings.TAKE_DIRECTORY_META, "")
  var retake: Variant = JSON.parse_string(FileAccess.get_file_as_string(retake_folder.path_join("context.json")))
  _check(retake_folder != folder and retake is Dictionary and retake.voice_baseline.visit_id == visit_a
   and int(retake.voice_baseline.prompt_number) == 1 and retake.voice_baseline.heard_example,
   "A replayed example is recorded in the next take's context without rewriting the first take")
  _press(panel, "Next sample")
  _check(panel.analysis_target == "bit" and panel.voice_baseline.saved_prompts == 1 and not panel.voice_baseline.heard_example,
   "Two takes of one word count once and the next prompt starts clean")
  for i in 11:
   _press(panel, "Skip word")
  _check(panel.mode == "voice_baseline" and _has_label(panel, "Set A complete. Saved 1 of 12 words to Recordings."),
   "The completion screen distinguishes recorded words and skipped prompts")
  _press(panel, "Set B · 12 words")
  _check(panel.analysis_target == "cap" and panel.voice_baseline.visit_id != visit_a and panel.voice_baseline.saved_prompts == 0,
   "The follow-up starts a separate visit with different words")
  var visit_b: String = panel.voice_baseline.visit_id
  var cap := load(CoursePanel.Curriculum.audio_path("cap")) as AudioStreamWAV
  _check(cap != null, "A second-set recording fixture is available")
  if cap != null:
   await _record_fixture(panel, cap)
  panel._back()
  _check_baseline_review(panel, visit_a, visit_b, folder)
  panel._back()
  _check(panel.mode == "speech" and not panel.voice_baseline.active() and not panel._recording_context(false).has("voice_baseline"),
   "Leaving the baseline restores ordinary speech practice and ordinary archive context")
 panel.save_recordings = false
 panel.recording_slot = 1
 panel.close()
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, previous_root)

func _check_sentence_enrollment(panel: ListeningPanel) -> void:
 var sentences := {}
 for set_id: String in ["sentence-enrollment", "sentence-check"]:
  var visit := CoursePanel.VoiceBaseline.new()
  var count := 32 if set_id == "sentence-enrollment" else 8
  _check(visit.begin(set_id, panel.curriculum) and visit.prompts.size() == count,
   "The enrollment and comparison each have their own complete prompt set")
  for prompt: Dictionary in visit.prompts:
   _check(not sentences.has(prompt.word) and not prompt.phones.is_empty()
    and ResourceLoader.exists("res://assets/audio/echo_valley/" + prompt.voice_key + ".tres", "AudioStream"),
    "Each original sentence has a distinct prompt, reference sounds and offline narration")
   sentences[prompt.word] = true
 var fixture_root := ProjectSettings.globalize_path("user://").path_join("sentence-enrollment-%d" % OS.get_process_id())
 DirAccess.make_dir_recursive_absolute(fixture_root)
 var previous_root := OS.get_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV)
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, fixture_root)
 var previous_mute := AudioServer.is_bus_mute(0)
 AudioServer.set_bus_mute(0, false)
 panel.save_recordings = true
 panel.recording_slot = 3
 panel.simulate_listening = false
 panel.open_station("speech")
 _press(panel, "Voice Baseline")
 _press(panel, "Sentence enrollment · 32 prompts")
 if panel.voice_baseline.is_sentence():
  var prompt := panel.voice_baseline.current()
  var visit_id := panel.voice_baseline.visit_id
  var narration := load("res://assets/audio/echo_valley/" + prompt.voice_key + ".tres") as AudioStreamWAV
  panel.sentence_fixture = load(CoursePanel.Curriculum.audio_path("cat")) as AudioStreamWAV
  await process_frame
  _check(_has_label(panel, prompt.word) and panel.sentence_prompt_pending and panel.audio_reference.playing,
   "The short sentence is shown and narrated on entry using the bundled voice headlessly")
  panel._toggle_microphone(true)
  _check(panel.microphone.operation.is_empty(), "Microphone commands cannot record the narration")
  if narration != null and panel.sentence_fixture != null:
   var deadline := Time.get_ticks_msec() + int((narration.get_length() + 3.0) * 1000)
   while panel.sentence_capture_count == 0 and Time.get_ticks_msec() < deadline:
    await process_frame
   _check(panel.sentence_capture_count == 1 and panel.microphone.operation == "recording"
    and not panel.audio_reference.playing and _has_label(panel, "Recording. Repeat the sentence."),
    "Narration completion arms the sentence capture after a quiet interval")
   await create_timer(panel.sentence_fixture.get_length() + 0.16).timeout
   _press(panel, "Stop recording")
   if panel.microphone.recording != null:
    var take: String = panel.microphone.recording.get_meta(CoursePanel.Recordings.TAKE_DIRECTORY_META, "")
    var context: Variant = JSON.parse_string(FileAccess.get_file_as_string(take.path_join("context.json")))
    _check(context is Dictionary and context.prompt_sentence == prompt.word and not context.has("prompt_word")
     and int(context.player_slot) == 3 and context.voice_baseline.heard_example
     and context.voice_baseline.visit_id == visit_id and not panel.baseline_next.disabled,
     "The accepted repeatback saves under the active player and the sentence visit")
    panel.simulate_listening = true
    _press(panel, "Next sample")
    await process_frame
    _check(panel.voice_baseline.turn == 1 and panel.sentence_prompt_pending and panel.heard == panel.analysis_target,
     "Advancing narrates the next sentence automatically")
    panel.audio_reference.reference_ended.emit(true)
    _press(panel, "Stop prompt")
    await create_timer(0.42).timeout
    _check(panel.microphone.operation.is_empty() and panel.sentence_capture_count == 1,
     "A stop during the post-playback interval invalidates the queued recording")
    panel._back()
    _press(panel, "Review saved samples")
    var review = panel.baseline_review
    _check(review.visits.has(visit_id), "The helper can read the saved sentence enrollment visit")
    if review.visits.has(visit_id):
     review._show_visit(visit_id)
     review._show_take(0)
     _check(_has_label(panel, prompt.word), "Review shows the whole sentence")
     # Marking here exercises the protocol only. The injected cat clip is not a matching sentence.
     _press(panel, "Matches prompt")
     panel._back()
     _press(panel, "Export benchmark · 1 reviewed")
     var slot_path := CoursePanel.Recordings.slot_directory(3)
     var exports := Array(DirAccess.get_files_at(slot_path)).filter(func(name: String) -> bool:
      return name.begins_with("benchmark-" + visit_id))
     _check(exports.size() == 1, "The reviewed visit writes a sentence benchmark manifest")
     if exports.size() == 1:
      var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path.path_join(exports[0])))
      _check(manifest is Array and manifest.size() == 1 and manifest[0].group == "voice-baseline-sentence-enrollment"
       and manifest[0].expected == context.expected_ipa, "Reviewed sentences export in their own benchmark group")
   else:
    _check(false, "The exercise captured a usable fixture")
 else:
  _check(false, "The menu starts sentence enrollment")
 panel.close()
 panel.sentence_fixture = null
 panel.simulate_listening = false
 panel.save_recordings = false
 panel.recording_slot = 1
 AudioServer.set_bus_mute(0, previous_mute)
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, previous_root)

func _save_review_fixture(clip: AudioStreamWAV, visit: RefCounted, turn: int, slot: int) -> String:
 visit.turn = turn
 var prompt: Dictionary = visit.current()
 var error := CoursePanel.Recordings.save_take(clip, slot, {
  "activity":"voice_baseline", "prompt_sentence":prompt.word,
  "expected_ipa":" ".join(prompt.phones), "voice_baseline":visit.context(),
 })
 _check(error == OK, "A local synthetic take was saved for review")
 return str(clip.get_meta(CoursePanel.Recordings.TAKE_DIRECTORY_META, "")) if error == OK else ""

func _check_training_review(panel: ListeningPanel) -> void:
 var fixture_root := ProjectSettings.globalize_path("user://").path_join("guided-review-%d" % OS.get_process_id())
 DirAccess.make_dir_recursive_absolute(fixture_root)
 var previous_root := OS.get_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV)
 var clip := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(CoursePanel.Curriculum.audio_path("cat")))
 _check(clip != null, "Guided review has a PCM fixture")
 if clip == null:
  return
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, fixture_root)
 var enrollment := CoursePanel.VoiceBaseline.new()
 var check := CoursePanel.VoiceBaseline.new()
 enrollment.begin("sentence-enrollment", panel.curriculum)
 check.begin("sentence-check", panel.curriculum)
 var reviewed := _save_review_fixture(clip, enrollment, 0, 4)
 CoursePanel.Recordings.write_json(reviewed.path_join("review.json"), {
  "version":1, "status":"match", "heard_ipa":" ".join(enrollment.current().phones),
 })
 var excluded := _save_review_fixture(clip, enrollment, 1, 4)
 var accepted := _save_review_fixture(clip, enrollment, 1, 4)
 var redundant := _save_review_fixture(clip, enrollment, 1, 4)
 var later := _save_review_fixture(clip, enrollment, 2, 4)
 var later_retake := _save_review_fixture(clip, enrollment, 2, 4)
 var broken := _save_review_fixture(clip, check, 0, 4)
 var invalid_audio := FileAccess.open(broken.path_join("audio.wav"), FileAccess.WRITE)
 if invalid_audio != null:
  invalid_audio.store_buffer("broken".to_utf8_buffer())
  invalid_audio.close()
 var transcribed := _save_review_fixture(clip, check, 0, 4)
 _save_review_fixture(clip, check, 1, 5)

 panel.recording_slot = 4
 panel.open_station("speech")
 _press(panel, "Voice Baseline")
 _press(panel, "Train my voice")
 var review = panel.baseline_review
 _press(panel, "Review training samples")
 _check(_has_label(panel, "Sentence enrollment · Sentence 2") and _has_label(panel, enrollment.prompts[1].word),
  "Guided review starts at the first unreviewed sentence in its visit")
 _press(panel, "Play take · L / Y")
 _check(panel.audio_reference.stream is AudioStreamWAV, "Guided review plays the archived take")
 _press(panel, "Exclude take")
 var excluded_note: Variant = JSON.parse_string(FileAccess.get_file_as_string(excluded.path_join("review.json")))
 _check(_has_label(panel, "Sentence enrollment · Sentence 2") and _has_label(panel, "Take 2 of 3")
  and excluded_note is Dictionary and excluded_note.status == "excluded",
  "Exclusion saves the decision and keeps the next retake on the same sentence")
 # The cat fixture exercises the UI protocol only.
 _press(panel, "Matches prompt")
 _check(_has_label(panel, "Sentence enrollment · Sentence 3") and FileAccess.file_exists(accepted.path_join("review.json"))
  and not FileAccess.file_exists(redundant.path_join("review.json")),
  "A saved review advances to the next sentence and leaves redundant retakes unopened")
 _press(panel, "Review later")
 _check(_has_label(panel, "Sentence check · Sentence 1") and _has_label(panel, "This recording couldn’t be opened.")
  and not _has_button(panel, "Matches prompt"),
  "Deferring a sentence skips its retakes and continues into the separate check")
 _press(panel, "Exclude take")
 var entry := panel.body.get_node_or_null("BaselineHeardSounds") as LineEdit
 _check(entry != null, "A playable check retake can be transcribed")
 if entry != null:
  entry.text = "h ɛ l oʊ"
  entry.text_changed.emit(entry.text)
  _press(panel, "Save heard sounds")
 var confirmed: Variant = JSON.parse_string(FileAccess.get_file_as_string(transcribed.path_join("review.json")))
 _check(panel.mode == "voice_baseline_training" and confirmed is Dictionary and confirmed.heard_ipa == "h ɛ l oʊ"
  and not FileAccess.file_exists(later.path_join("review.json")) and not FileAccess.file_exists(later_retake.path_join("review.json")),
  "The pass saves the actual IPA and leaves deferred audio unreviewed")

 var newer := CoursePanel.VoiceBaseline.new()
 newer.begin("sentence-enrollment", panel.curriculum)
 newer.visit_id = "2030-01-02T100000Z-4-1"
 _save_review_fixture(clip, newer, 0, 4)
 review.train_menu()
 _check(review._training_visit("sentence-enrollment", 3).id == enrollment.visit_id,
  "A newer partial visit does not hide an enrollment with enough takes to review")
 _press(panel, "Review training samples")
 _check(_has_label(panel, "Sentence enrollment · Sentence 1"), "The training entry opens the actual visits shown in the menu")
 panel._back()
 _press(panel, "Review saved samples")
 review._show_visit(enrollment.visit_id)
 _press(panel, "Review remaining takes")
 _check(_has_label(panel, "Sentence enrollment · Sentence 3"), "Reopening an explicit visit resumes its deferred prompt")
 panel.recording_slot = 5
 _press(panel, "Matches prompt")
 _check(panel.mode == "voice_baseline_reviews" and review.visits.size() == 1
  and not FileAccess.file_exists(later.path_join("review.json")), "Changing slots blocks a stale review write")
 panel.close()
 panel.recording_slot = 1
 OS.set_environment(CoursePanel.Recordings.PROGRAM_ROOT_ENV, previous_root)

func _check_baseline_review(panel: ListeningPanel, visit_a: String, visit_b: String, first_take: String) -> void:
 panel.save_recordings = false
 panel.recording_slot = 5
 _press(panel, "Review saved samples")
 _check(panel.mode == "voice_baseline_reviews" and panel.baseline_review.visits.is_empty(),
  "Baseline review lists only the active player's archive")
 panel._back()
 panel.recording_slot = 2
 _press(panel, "Review saved samples")
 var review = panel.baseline_review
 _check(review.visits.size() == 2 and review.visits.has(visit_a) and review.visits.has(visit_b),
  "The helper can review archived visits with recording storage off")
 if not review.visits.has(visit_a) or not review.visits.has(visit_b):
  panel._back()
  return
 var timestamp := str(review.visits[visit_a][0].captured_at_utc).replace("T", " ")
 _press(panel, "Set A · %s · 2 takes" % timestamp)
 _check(panel.mode == "voice_baseline_review_visit" and not _has_button(panel, "Export benchmark · 1 reviewed"),
  "Unreviewed takes start outside the benchmark")
 var export := panel.body.find_children("*", "Button", true, false).filter(func(button: Button) -> bool:
  return button.text.begins_with("Export benchmark"))
 _check(export.size() == 1 and export[0].disabled, "Export waits for a reviewed label")
 _press(panel, "cat · Word 1 · Take 1 · Unreviewed")
 _press(panel, "Play take · L / Y")
 _check(panel.audio_reference.stream is AudioStreamWAV and panel.mode == "voice_baseline_take",
  "The helper can listen to the original archived WAV")
 _press(panel, "Matches prompt")
 var note: Variant = JSON.parse_string(FileAccess.get_file_as_string(first_take.path_join("review.json")))
 _check(note is Dictionary and note.status == "match" and note.heard_ipa == "k æ t",
  "Matching a prompt saves an explicit review beside the take")
 panel._back()
 _press(panel, "cat · Word 1 · Take 2 · Unreviewed")
 var ipa := panel.body.get_node("BaselineHeardSounds") as LineEdit
 ipa.text = "/h æ t/"
 ipa.text_changed.emit(ipa.text)
 _press(panel, "Save heard sounds")
 _check(_has_label(panel, "Heard sounds saved"), "The helper can save actual sounds separately from the prompt")
 panel._back()
 _press(panel, "Export benchmark · 1 reviewed")
 var slot_path := CoursePanel.Recordings.slot_directory(2)
 var paths := Array(DirAccess.get_files_at(slot_path)).filter(func(name: String) -> bool: return name.begins_with("benchmark-"))
 _check(paths.size() == 1, "The game writes a benchmark manifest alongside the archive")
 if paths.size() == 1:
  var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path.path_join(paths[0])))
  _check(manifest is Array and manifest.size() == 1 and manifest[0].group == "voice-baseline-a"
   and manifest[0].expected == "k æ t" and manifest[0].wav == first_take.get_file().path_join("audio.wav"),
   "The export includes the earliest reviewed take of each prompt and a relative WAV path")
 panel._back()
 timestamp = str(review.visits[visit_b][0].captured_at_utc).replace("T", " ")
 _press(panel, "Set B · %s · 1 take" % timestamp)
 _press(panel, "cap · Word 1 · Take 1 · Unreviewed")
 ipa = panel.body.get_node("BaselineHeardSounds") as LineEdit
 ipa.text = "h æ p"
 ipa.text_changed.emit(ipa.text)
 _press(panel, "Save heard sounds")
 panel._back()
 _press(panel, "Export benchmark · 1 reviewed")
 paths = Array(DirAccess.get_files_at(slot_path)).filter(func(name: String) -> bool: return name.begins_with("benchmark-" + visit_b))
 _check(paths.size() == 1, "The separate follow-up visit exports its own manifest")
 if paths.size() == 1:
  var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path.path_join(paths[0])))
  _check(manifest is Array and manifest.size() == 1 and manifest[0].group == "voice-baseline-b"
   and manifest[0].expected == "h æ p", "The benchmark uses reviewed IPA even when it differs from the original prompt")
 _press(panel, "cap · Word 1 · Take 1 · Heard sounds saved")
 _press(panel, "Exclude take")
 panel._back()
 _check(review._benchmark_rows().is_empty(), "Excluding a take removes it from future manifests")
 panel._back()
 panel._back()
 _press(panel, "Review saved samples")
 review._show_visit(visit_a)
 _check(_has_button(panel, "cat · Word 1 · Take 1 · Matches the prompt"), "Reopening the archive reloads saved review marks")
 panel._back()
 panel._back()

func _check_progress_deadlines() -> void:
 var analyzer := Speech.new()
 analyzer.thread = Thread.new()
 analyzer.run_number = 2
 analyzer._publish_progress(1, {"phase":"loading", "backend":"openpronounce"})
 _check(analyzer.expires == 0, "Late progress from a previous job does not renew the deadline")
 analyzer._publish_progress(2, {"phase":"loading", "backend":"openpronounce"})
 var remaining: int = analyzer.expires - Time.get_ticks_msec()
 _check(remaining > Speech.TIMEOUT_MS and remaining <= Speech.MODEL_LOAD_TIMEOUT_MS
  and "Loading OpenPronounce" in analyzer._timeout_status(),
  "A confirmed cold load has its own deadline and timeout explanation")
 analyzer.expires -= 100
 var unchanged: int = analyzer.expires
 analyzer._publish_progress(2, {"phase":"loading", "backend":"openpronounce"})
 _check(analyzer.expires == unchanged, "Duplicate loading messages cannot keep a stalled process alive")
 analyzer._publish_progress(2, {"phase":"decoding", "backend":"openpronounce"})
 remaining = analyzer.expires - Time.get_ticks_msec()
 _check(remaining > Speech.TIMEOUT_MS - 1000 and remaining <= Speech.TIMEOUT_MS
  and "Analysis with OpenPronounce" in analyzer._timeout_status(),
  "Decoding gets a fresh, shorter deadline")
 analyzer._publish_partial(2, {"heard":"k æ t"})
 analyzer._publish_progress(2, {"phase":"decoding", "backend":"openpronounce"})
 _check(analyzer.current_phase == "decoding", "The same model can start decoding a second take after the partial result")
 analyzer.thread = null
 var replies: Array[Dictionary] = []
 analyzer.completed.connect(func(result: Dictionary) -> void: replies.append(result))
 for phase in ["loading", "preparing"]:
  analyzer.thread = Thread.new()
  analyzer.thread.start(func() -> void: pass)
  analyzer.current_backend = "pasketti"
  analyzer.current_phase = phase
  analyzer.expires = Time.get_ticks_msec() - 1
  analyzer._process(0.0)
 _check(replies.size() == 2 and replies[0].get("backend") == "pasketti" and replies[0].get("model_error") == true
  and replies[1].get("model_error") == false,
  "Only a model timeout, rather than a recording preparation timeout, allows another recognizer")
 analyzer.free()

func _check_listening_pair(panel: ListeningPanel) -> void:
 var curriculum := panel.curriculum
 var ai := panel.Journal.lesson_index(curriculum.lessons, "long-a-ai")
 var ay := panel.Journal.lesson_index(curriculum.lessons, "long-a-ay")
 var ow := panel.Journal.lesson_index(curriculum.lessons, "long-o-ow")
 _check(curriculum.speaking_focus(ai, "rain") == PackedInt32Array([1])
  and curriculum.speaking_focus(ai, "train") == PackedInt32Array([2])
  and curriculum.speaking_focus(ay, "play") == PackedInt32Array([2])
  and curriculum.speaking_focus(ay, "day") == PackedInt32Array([1])
  and curriculum.speaking_focus(ow, "snow") == PackedInt32Array([2])
  and curriculum.speaking_focus(ow, "mow") == PackedInt32Array([1]),
  "Vowel team focus follows the phoneme in the current word")
 _check(curriculum.questions("speak", ai)[0].focus == PackedInt32Array([2])
  and curriculum.questions("speak", ow)[0].focus == PackedInt32Array([1]),
  "The guided speaking prompts use the same word-specific focus")
 var silent_e := panel.Journal.lesson_index(curriculum.lessons, "silent-e")
 _check(curriculum.listening_contrast(silent_e, "kite") == PackedStringArray(["bit", "bite"])
  and curriculum.listening_contrast(silent_e, "cape") == PackedStringArray(["cap", "cape"])
  and curriculum.listening_contrast(silent_e, "hope") == PackedStringArray(["hop", "hope"]),
  "Silent E follows the particular long vowel being practiced")
 for index in curriculum.lessons.size():
  var usable := true
  for word: String in curriculum.speech_words(index):
   var pair := curriculum.listening_contrast(index, word)
   usable = usable and pair.size() == 2 and pair[0] != pair[1]
   for label: String in pair:
    usable = usable and ResourceLoader.exists(curriculum.audio_path(label))
  _check(usable, "The listening pair has two playable references for " + str(curriculum.lessons[index].id))

 panel._speech(ai, "rain")
 panel._analysis_finished({"heard":"ɹ ɛ n", "phones":["ɹ","ɛ","n"]})
 var summary: String = panel.analysis_summary.text
 _check("middle sound /eɪ/" in summary and panel.listening_pair_button.visible,
  "Analysis and listening practice both point to long A in rain")
 var take := AudioStreamWAV.new()
 panel.microphone.recording = take
 panel.simulate_listening = true
 _press(panel, "Try a listening pair")
 _press(panel, "Hear cape")
 _check(panel.heard == "cape" and not panel.listening_choices.visible, "Named examples are available before the listening question")

 var original_mute := AudioServer.is_bus_mute(0)
 AudioServer.set_bus_mute(0, true)
 _press(panel, "Hear a mystery word · L / Y")
 _check(not panel.listening_choices.visible and "muted" in panel.listening_feedback.text,
  "A muted game keeps the answer choices covered")
 AudioServer.set_bus_mute(0, false)
 _press(panel, "Hear a mystery word · L / Y")
 var first := panel.listening_target
 var other := "cap" if first == "cape" else "cape"
 _check(panel.listening_choices.visible and panel.heard == first and "Which word" in panel.listening_feedback.text,
  "The mystery word plays before the choices open")
 _press(panel, other)
 _check(not panel.listening_choices.visible and panel.listening_target == first
  and "Listen again" in panel.listening_feedback.text,
  "A miss preserves the mystery word for another listen")
 panel._replay()
 _check(panel.heard == first, "The keyboard and gamepad replay action repeats the same mystery word")
 _press(panel, first)
 _check("You heard " + first in panel.listening_feedback.text and panel.listening_target.is_empty(),
  "A match reveals the reference that played")
 _press(panel, "Hear a mystery word · L / Y")
 _check(panel.heard == other, "Both sides play once before a new pair cycle")
 _press(panel, "Close listening pair")
 _check(not panel.listening_card.visible and panel.microphone.recording == take and panel.analysis_summary.text == summary,
  "Listening practice keeps the current take and analysis in the lab")
 _press(panel, "Try a listening pair")
 _press(panel, "Next word")
 _check(not panel.listening_card.visible and panel.listening_target.is_empty(),
  "Changing the prompt closes the old listening pair")
 AudioServer.set_bus_mute(0, original_mute)
 panel.simulate_listening = false

func _check_decode_recording(panel: ListeningPanel) -> void:
 var index := panel.Journal.lesson_index(panel.curriculum.syllable_sets, "decode-two-closed-parts")
 panel._play_arcade("syllables", index, true)
 var first: Dictionary = panel.round_questions[0]
 _press(panel, "Record this word")
 _check(panel.mode == "speech" and panel.analysis_target == first.word and panel.back_button.text == "Decode Trail",
  "Decode Trail opens a recording on the exact practice word")
 _check(panel._speech_phones() == PackedStringArray(["t", "æ", "b", "l", "ə", "t"])
  and "Expected" not in panel.analysis_summary.text and not panel.listening_pair_button.visible,
  "The lab uses authored sounds without exposing the expected sounds or unrelated pairs before a take")
 _press(panel, "Show syllables")
 panel._back()
 _check(panel.mode == "syllables" and panel.cursor == 0 and panel.decode_compared == 0 and not panel.revealed
  and panel.from_arcade, "Returning from the lab restores the position, group and navigation without adding a reference")
 _check(panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == "tab"),
  "The opened syllables remain visible when returning to the word")

 var beginning := {"heard":"d æ b l ə t", "phones":["d", "æ", "b", "l", "ə", "t"]}
 var ending := {"heard":"t æ b l ə d", "phones":["t", "æ", "b", "l", "ə", "d"]}
 var exact := {"phones":["t", "æ", "b", "l", "ə", "t"]}
 var unknown := {"phones":["?", "æ", "b", "l", "ə", "t"]}
 var reduced := {"phones":["t", "æ", "b", "l", "ɪ", "t"]}
 var two_differences := {"phones":["d", "æ", "b", "l", "ə", "d"]}
 var shifted := {"phones":["d", "æ", "bl", "ə", "t"]}
 var missing_l := {"heard":"t æ b ə t", "phones":["t", "æ", "b", "ə", "t"]}
 _check(Speech.syllable_to_review(first.syllables, [beginning, beginning]) == 0
  and Speech.syllable_to_review(first.syllables, [ending]) == 1, "A clear difference maps to either authored syllable")
 for estimates: Array in [[], [exact], [unknown], [reduced], [two_differences], [shifted],
  [beginning, ending], [beginning, shifted], [beginning, {"error":"No result"}]]:
  _check(Speech.syllable_to_review(first.syllables, estimates) == -1, "Inconclusive estimates get no targeted syllable")
 _check_consonant_gaps(first.syllables)

 _press(panel, "Record this word")
 panel._analysis_finished(beginning)
 _check("Expected  /t æ b l ə t/" in panel.analysis_summary.text and "listening for “tab”" in panel.analysis_summary.text
  and panel.analysis_practice.visible, "The Lab suggests listening to the corresponding part of the reference")
 panel._back()
 _check(not _has_label(panel, "Practice “tab”, then say the whole word."), "Normal Back does not open a targeted review")

 _press(panel, "Record this word")
 panel._analysis_finished({"results":[missing_l, missing_l]})
 _press(panel, "Review “let” in Decode Trail")
 _check(panel.cursor == 0 and panel.decode_compared == 0 and not panel.revealed
  and _has_label(panel, "Practice “let”, then say the whole word."),
  "Both models hearing the same missing consonant opens the right syllable without counting a reference")
 _press(panel, "Record this word")
 var partial := beginning.duplicate()
 partial["backend"] = "openpronounce"
 panel._analysis_partial(partial)
 panel._analysis_finished({"error":"Analysis timed out."})
 _check("whole word" in panel.analysis_summary.text and panel.analysis_practice.text == "Return to Decode Trail",
  "An incomplete comparison keeps the general cue without a targeted review")
 var tentative := {"heard":"d æ b l ? t", "phones":["d", "æ", "b", "l", "?", "t"], "backend":"pasketti"}
 panel._analysis_finished({"results":[partial, tentative]})
 _check("? marks an unclear sound" in panel.analysis_summary.text and "d æ b l ? t" in panel.analysis_summary.text
  and "whole word" in panel.analysis_summary.text and panel.analysis_practice.text == "Return to Decode Trail",
  "An uncertain model shows what it heard without turning another model's clear result into a syllable cue")
 panel._analysis_finished(tentative)
 _check("? marks an unclear sound" in panel.analysis_summary.text and "Play your take" in panel.analysis_summary.text
  and not panel.analysis_practice.visible, "An uncertain single result explains the marker and offers playback without targeted feedback")
 panel._analysis_finished(beginning)
 panel._analysis_finished({"results":[beginning, ending]})
 _check("different sounds" in panel.analysis_summary.text and panel.analysis_practice.text == "Return to Decode Trail",
  "Conflicting results clear a previous targeted review")
 panel._analysis_finished(beginning)
 panel.simulate_listening = true
 var original_mute := AudioServer.is_bus_mute(0)
 AudioServer.set_bus_mute(0, true)
 _press(panel, "Hear example")
 _check(panel.decode_compared == 0 and not panel.revealed, "An inaudible reference does not increase the comparison count")
 AudioServer.set_bus_mute(0, false)
 _press(panel, "Hear example")
 _press(panel, "Hear example")
 _check(panel.heard == first.word and panel.decode_compared == 1,
  "Repeating the lab reference counts once for the original Decode Trail word")
 _press(panel, "Review “tab” in Decode Trail")
 var highlight := panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
  return label.text == "tab" and label.get_theme_color("font_color") == panel.MINT)
 _check(panel.mode == "syllables" and panel.cursor == 0 and panel.revealed and panel.decode_compared == 1 and highlight,
  "Choosing review preserves the open reference and highlights the selected syllable")
 _press(panel, "Next word")
 _check(panel.cursor == 1 and not panel.revealed and panel.decode_compared == 1
  and not _has_label(panel, "Practice “tab”, then say the whole word."),
  "The next word retains the round's previous reference count")
 _press(panel, "Hear and compare  ·  L / Y")
 _press(panel, "Record this word")
 _press(panel, "Hear example")
 panel._back()
 _check(panel.mode == "syllables" and panel.cursor == 1 and panel.revealed and panel.decode_compared == 2,
  "A reference heard before recording stays open and is not counted a second time")
 panel.simulate_listening = false
 AudioServer.set_bus_mute(0, original_mute)

 panel._play_arcade("syllables", 0, true)
 _check(not panel.body.find_children("*", "Button", true, false).any(func(button: Button) -> bool:
  return button.text == "Record this word"), "The earlier syllable and made-up-word rounds keep their existing reference flow")

func _check_consonant_gaps(syllables: Array) -> void:
 var cases := [
  [["t", "æ", "l", "ə", "t"], 0, "one omitted consonant in the first part"],
  [["t", "æ", "b", "ə", "t"], 1, "one omitted consonant in the second part"],
  [["t", "æ", "b", "l", "ɹ", "ə", "t"], 1, "one additional consonant inside the second part"],
  [["t", "æ", "b", "n", "l", "ə", "t"], -1, "an additional consonant between two syllables"],
  [["t", "æ", "b", "b", "l", "ə", "t"], -1, "a repeat that could be attached to either syllable"],
  [["t", "æ", "b", "l", "t"], -1, "an omitted weak vowel"],
  [["t", "æ", "b", "ə", "l", "ə", "t"], -1, "an additional vowel"],
  [["æ", "b", "l", "ə", "t"], -1, "a possibly clipped onset"],
  [["t", "æ", "b", "l", "ə"], -1, "a possibly clipped ending"],
  [["h", "t", "æ", "b", "l", "ə", "t"], -1, "additional speech before the word"],
  [["t", "æ", "b", "l", "ə", "t", "h"], -1, "additional speech after the word"],
  [["t", "ə", "b", "ə", "t"], -1, "a vowel change and a missing consonant"],
  [["t", "æ", "b", "t"], -1, "more than one missing phone"],
 ]
 for row: Array in cases:
  _check(Speech.syllable_to_review(syllables, [{"phones":row[0]}]) == row[1], "Consonant gaps handle " + row[2])

 var repeated := {"phones":["b", "æ", "s", "k", "ə", "t"]}
 _check(Speech.syllable_to_review([{"phones":["b", "æ", "s", "s"]}, {"phones":["k", "ə", "t"]}], [repeated]) == 0
  and Speech.syllable_to_review([{"phones":["b", "æ", "s"]}, {"phones":["s", "k", "ə", "t"]}], [repeated]) == -1,
  "Every plausible skipped repeat must point to the same syllable")
 _check(Speech.syllable_to_review([{"phones":["b", "æ", "tʃ"]}, {"phones":["ə", "t"]}],
  [{"phones":["b", "æ", "t", "ʃ", "ə", "t"]}]) == -1, "Equivalent affricate tokenization does not imply an extra consonant")

func _check_decode_retakes(panel: ListeningPanel) -> void:
 var clip: AudioStreamWAV = load(CoursePanel.Curriculum.audio_path("train"))
 _check(clip != null, "A local WAV is available to exercise the recorder without a live microphone")
 if clip == null:
  return
 var index := panel.Journal.lesson_index(panel.curriculum.syllable_sets, "decode-two-closed-parts")
 panel._play_arcade("syllables", index, true)
 panel.simulate_listening = true
 var original_mute := AudioServer.is_bus_mute(0)
 panel.reference_available = false
 AudioServer.set_bus_mute(0, false)
 _press(panel, "Hear and compare  ·  L / Y")
 _check(panel.decode_compared == 0 and not panel.revealed, "An unavailable Decode Trail example does not count")
 panel.reference_available = true
 AudioServer.set_bus_mute(0, true)
 _press(panel, "Hear and compare  ·  L / Y")
 _check(panel.decode_compared == 0 and not panel.revealed, "A muted Decode Trail example does not count")
 AudioServer.set_bus_mute(0, false)

 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 _check(panel.microphone.recording != null, "The recorder accepts the fixture")
 var beginning := {"heard":"d æ b l ə t", "phones":["d", "æ", "b", "l", "ə", "t"]}
 panel._analysis_finished(beginning)
 panel._back()
 _check(panel.microphone.recording == null and not panel.body.has_node("SpeechFeedbackRecap"),
  "Back from an ordinary visit releases the take and the report")
 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 var first: AudioStreamWAV = panel.microphone.recording
 panel._analysis_finished(beginning)
 var first_report := panel.analysis_summary.text
 var worker_run := panel.pronunciation.run_number
 _press(panel, "Review “tab” in Decode Trail")
 var recap := panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(first != null and panel.microphone.recording == first and panel.decode_compared == 0
   and recap != null and "listening for “tab”" in recap.text,
  "Targeted review carries the accepted take and the listening cue to the original exercise")
 _press(panel, "Play my last take")
 _check(panel.microphone.playback.stream == first and panel.decode_compared == 0,
  "Playback of a take is independent of the example comparison")
 _press(panel, "Hear and compare  ·  L / Y")
 _press(panel, "Hear and compare  ·  L / Y")
 _check(panel.heard == "tablet" and panel.decode_compared == 1, "The whole-word example stays available in review")
 _press(panel, "Record another take")
 _check(panel.microphone.playback.stream == null and panel.microphone.recording == first and not panel.hear_both.disabled
  and panel.body.get_node("SpeechSoundGuide").visible and _has_label(panel, "Practice “tab”, then say the whole word."),
  "The lab reopens on the highlighted part with the original take ready to compare")
 _check(panel.analysis_summary.text == first_report and panel.pronunciation.run_number == worker_run
  and panel.analysis_practice.visible and panel.analysis_practice.text == "Review “tab” in Decode Trail",
  "The original report and syllable review action return without restarting the analyzer")

 await _record_fixture(panel, clip)
 _check(panel.speech_report.is_empty() and not panel.analysis_practice.visible,
  "Accepting a new Decode Trail take clears the old speech report")
 var latest: AudioStreamWAV = panel.microphone.recording
 _check(latest != null and latest != first and panel.microphone.previous_recording == first
  and panel.hear_both_takes.visible and not panel.hear_both_takes.disabled,
  "A successful retake offers both accepted recordings")
 _press(panel, "Hear both takes")
 _check(panel.audio_reference.stream == first and panel.queued_reference == latest,
  "Paired playback uses the two actual takes in order")
 _check_latest_take_feedback(panel, first, latest)
 if "--with-models" in OS.get_cmdline_user_args():
  _check(panel.take_analysis_button.visible and not panel.take_analysis_button.disabled,
   "The existing analysis action accepts both retained recordings")
  _press(panel, "Analyze both takes")
  await _wait_for_analysis(panel)
  _check(panel.analysis_summary.text.begins_with("The model heard")
   and "Earlier take heard" in panel.analysis_summary.text and "Latest take heard" in panel.analysis_summary.text
   and panel.analysis_practice.visible, "Real paired worker results reach the plain-language review for the current word: " + panel.analysis_summary.text)
 _check_pair_report(panel)
 var lab_worker := int(panel.pronunciation.worker.get("pid", -1))
 var idle_deadline := panel.pronunciation.expires
 panel._back()
 if lab_worker > 0:
  _check(panel.pronunciation.worker.get("pid", -1) == lab_worker and OS.is_process_running(lab_worker)
   and panel.pronunciation.expires == idle_deadline and not panel.pronunciation.busy(),
   "Returning to the same Decode Trail word keeps the idle worker and its original deadline")
 _check(panel.cursor == 0 and panel.revealed and panel.decode_compared == 1
  and panel.microphone.recording == latest and panel.microphone.previous_recording == first
  and panel.audio_reference.stream == null and _has_label(panel, "Practice “tab”, then say the whole word."),
  "Returning from the retry preserves review and stops in-progress playback")
 _press(panel, "Record another take")
 _check("Earlier take heard" in panel.analysis_summary.text and "Latest take heard" in panel.analysis_summary.text
  and panel.analysis_practice.visible and panel.analysis_practice.text == "Review “let” in Decode Trail",
  "The last complete comparison survives an interrupted rerun and offers its own syllable")
 _press(panel, "Review “let” in Decode Trail")
 _check(panel.cursor == 0 and _has_label(panel, "Practice “let”, then say the whole word.") and panel.decode_compared == 1,
  "The restored review action switches the highlighted part on the same turn")
 if lab_worker > 0:
  _press(panel, "Record another take")
  var phases: Array[String] = []
  var observe := func(phase: String, backend: String) -> void: phases.append(phase + ":" + backend)
  panel.pronunciation.progress_changed.connect(observe)
  _press(panel, "Analyze both takes")
  await _wait_for_analysis(panel)
  panel.pronunciation.progress_changed.disconnect(observe)
  _check(panel.pronunciation.worker.get("pid", -1) == lab_worker
   and phases == ["preparing:openpronounce", "decoding:openpronounce", "decoding:openpronounce"]
   and "Latest take heard" in panel.analysis_summary.text,
   "Reopening the same Decode Trail word reuses the worker instead of loading the model: " + str(phases))
  panel._back()
 _press(panel, "Next word")
 _check(panel.cursor == 1 and panel.microphone.recording == null and panel.microphone.previous_recording == null
  and not panel.body.has_node("SpeechFeedbackRecap"),
  "Advancing releases both takes and their report before the new word")
 if lab_worker > 0:
  await create_timer(0.15).timeout
  _check(panel.pronunciation.worker.is_empty() and not OS.is_process_running(lab_worker),
   "Advancing from Decode Trail releases the worker")
 panel.simulate_listening = false
 AudioServer.set_bus_mute(0, original_mute)

func _check_early_openpronounce_review(panel: ListeningPanel) -> void:
 var index := panel.Journal.lesson_index(panel.curriculum.syllable_sets, "decode-two-closed-parts")
 panel._play_arcade("syllables", index, true)
 var clip: AudioStreamWAV = load(CoursePanel.Curriculum.audio_path("cat"))
 if clip == null:
  return
 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 var earlier: AudioStreamWAV = panel.microphone.recording
 await _record_fixture(panel, clip)
 var take: AudioStreamWAV = panel.microphone.recording
 _check_interrupted_comparison_review(panel, earlier, take)
 _check_second_opinion_feedback(panel, earlier, take)
 _check_alternate_recognizer_prompt(panel, earlier, take)
 panel._clear_analysis(panel.analysis_target)
 var compare_index := -1
 for index_option in panel.analysis_engines.item_count:
  if panel.analysis_engines.get_item_metadata(index_option) == "compare":
   compare_index = index_option
   break
 if compare_index < 0:
  compare_index = panel.analysis_engines.item_count
  panel.analysis_engines.add_item("Compare both")
  panel.analysis_engines.set_item_metadata(compare_index, "compare")
 panel.analysis_engines.select(compare_index)
 panel._update_analysis_controls()
 var compact_available := panel.openpronounce_index >= 0
 _check(panel.take_analysis_button.visible == compact_available
  and (not compact_available or panel.take_analysis_button.text == "Analyze both with OpenPronounce"),
  "Compare both offers paired analysis when the compact recognizer is available")

 # Feed the panel the same messages the local comparison worker sends.
 var analyzer := panel.pronunciation
 analyzer.thread = Thread.new()
 analyzer.thread.start(func() -> void: pass)
 _check(not panel.use_openpronounce.visible, "The early-result action waits for a clear estimate")
 panel._analysis_partial({"backend":"openpronounce", "heard":"d æ b l ? t", "phones":["d","æ","b","l","?","t"]})
 _check(not panel.use_openpronounce.visible and not panel.analysis_practice.visible,
  "An unclear OpenPronounce estimate does not unlock early practice")
 var first := {"backend":"openpronounce", "heard":"d æ b l ə t", "phones":["d","æ","b","l","ə","t"]}
 panel._analysis_partial(first)
 panel._analysis_progress("loading", "pasketti")
 _check(panel.use_openpronounce.is_visible_in_tree() and "Loading Pasketti Phonetic" in panel.analysis_summary.text
  and panel.analysis_practice.visible and panel.analysis_practice.text == "Return to Decode Trail"
  and panel.speech_review_part == -1 and "whole word" in panel.analysis_summary.text,
  "A usable estimate offers whole-word practice while the second model loads")
 panel.use_openpronounce.grab_focus()
 var had_focus := panel.use_openpronounce.has_focus()
 _press(panel, "Use OpenPronounce result")
 var summary := panel.analysis_summary.text
 _check(not analyzer.busy() and not panel.use_openpronounce.visible and panel.analysis_preview.is_empty()
  and panel.analysis_engines.get_selected_metadata() == "compare",
  "Accepting the early estimate stops analysis and preserves the Compare both selection")
 _check("Using OpenPronounce for this take." in summary and "whole word" in summary
  and panel.analysis_practice.text == "Return to Decode Trail" and panel.speech_review_part == -1
  and (not had_focus or panel.analysis_practice.has_focus()),
  "An accepted early result offers whole-word review and moves focus to the return action")
 _check(panel.microphone.recording == take and panel.microphone.previous_recording == earlier
  and not panel.hear_both_takes.disabled, "Both recordings can still be played after accepting the early result")
 analyzer._publish_final(analyzer.run_number, {"heard":"k æ t", "phones":["k","æ","t"]}, true)
 _check(panel.analysis_summary.text == summary, "A late worker reply cannot replace the accepted report")
 _press(panel, "Return to Decode Trail")
 var recap := panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(take != null and panel.microphone.recording == take and recap != null and "whole word" in recap.text
  and not _has_label(panel, "Practice “tab”, then say the whole word.") and panel.decode_compared == 0,
  "Accepted OpenPronounce feedback reaches the same word without adding a syllable highlight")
 _press(panel, "Record another take")
 _check(panel.analysis_summary.text == summary and panel.analysis_practice.text == "Return to Decode Trail",
  "The accepted report returns without a rerun")

 analyzer.thread = Thread.new()
 analyzer.thread.start(func() -> void: pass)
 panel._analysis_partial(first)
 var second := first.duplicate()
 second["backend"] = "pasketti"
 analyzer._publish_final(analyzer.run_number, {"results":[first, second]}, true)
 _check(not analyzer.busy() and not panel.use_openpronounce.visible
  and panel.analysis_practice.text == "Review “tab” in Decode Trail" and panel.speech_review_part == 0,
  "Waiting for agreement replaces the early whole-word action with the supported syllable review")

 analyzer.thread = Thread.new()
 analyzer.thread.start(func() -> void: pass)
 var new_estimate := {"backend":"openpronounce", "heard":"t æ b l ə t", "phones":["t","æ","b","l","ə","t"]}
 panel._analysis_partial(new_estimate)
 panel._analysis_progress("decoding", "pasketti")
 _check(panel.analysis_practice.visible and "Listening with Pasketti Phonetic" in panel.analysis_summary.text
  and "heard the sounds in this example" in panel.analysis_summary.text,
  "The early whole-word cue stays visible alongside the decoding status")
 _press(panel, "Return to Decode Trail")
 recap = panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(not analyzer.busy() and panel.mode == "syllables" and panel.cursor == 0 and not panel.revealed
  and panel.decode_compared == 0 and recap != null and "heard the sounds in this example" in recap.text
  and panel.microphone.recording == take and panel.microphone.previous_recording == earlier,
  "One press accepts the latest early estimate and returns to the unchanged word with both takes")
 _press(panel, "Record another take")
 _check("Using OpenPronounce for this take." in panel.analysis_summary.text
  and "heard the sounds in this example" in panel.analysis_summary.text,
  "Direct return preserves the newly accepted report")
 analyzer.thread = Thread.new()
 analyzer.thread.start(func() -> void: pass)
 panel._back()
 _check(not analyzer.busy() and panel.microphone.recording == take and panel.body.has_node("SpeechFeedbackRecap"),
  "Returning to the word stops an active analysis and keeps the earlier take and report")
 panel.simulate_listening = true
 var original_mute := AudioServer.is_bus_mute(0)
 AudioServer.set_bus_mute(0, false)
 _press(panel, "Hear and compare  ·  L / Y")
 _press(panel, "Play my last take")
 _press(panel, "Clear recordings")
 _check(panel.cursor == 0 and panel.revealed and panel.decode_compared == 1
  and panel.microphone.recording == null and panel.microphone.playback.stream == null and not panel.body.has_node("SpeechFeedbackRecap")
  and _has_button(panel, "Record this word"),
  "Clearing stops playback, releases the report and leaves the reviewed word and reference open")
 panel.simulate_listening = false
 AudioServer.set_bus_mute(0, original_mute)

func _check_interrupted_comparison_review(panel: ListeningPanel, earlier: AudioStreamWAV, latest: AudioStreamWAV) -> void:
 var estimate := {"backend":"openpronounce", "heard":"d æ b l ə t", "phones":["d","æ","b","l","ə","t"]}
 panel._analysis_partial(estimate)
 panel._analysis_finished({"error":"Loading Pasketti Phonetic timed out."})
 var summary := panel.analysis_summary.text
 _check("OpenPronounce heard" in summary and "timed out" in summary and "whole word" in summary
  and panel.speech_report.get("summary") == summary and panel.speech_review_part == -1
  and panel.analysis_practice.visible and panel.analysis_practice.text == "Return to Decode Trail",
  "A usable estimate survives comparison timeout as whole-word feedback")
 var worker_run := panel.pronunciation.run_number
 _press(panel, "Return to Decode Trail")
 var recap := panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(panel.mode == "syllables" and panel.cursor == 0 and panel.decode_compared == 0 and not panel.revealed
  and recap != null and "whole word" in recap.text and "timed out" not in recap.text
  and not _has_label(panel, "Practice “tab”, then say the whole word.")
  and panel.microphone.previous_recording == earlier and panel.microphone.recording == latest,
  "Whole-word feedback returns to the same Decode Trail turn with both recordings and no new syllable cue")
 _press(panel, "Record another take")
 _check(panel.analysis_summary.text == summary and panel.pronunciation.run_number == worker_run,
  "Reopening the lab restores the partial comparison without rerunning the worker")

 var second := estimate.duplicate()
 second["backend"] = "pasketti"
 panel._analysis_finished({"results":[estimate, second]})
 var confirmed := panel.speech_report.duplicate()
 panel._analysis_partial(estimate)
 panel._analysis_finished({"error":"Analysis canceled."})
 _check(panel.speech_report == confirmed and panel.analysis_summary.text.contains("Previous feedback for this take")
  and panel.analysis_practice.text == "Review “tab” in Decode Trail",
  "A full result replaces the partial cue and survives an interrupted retry")
 panel._clear_analysis(panel.analysis_target)

func _check_second_opinion_feedback(panel: ListeningPanel, earlier: AudioStreamWAV, take: AudioStreamWAV) -> void:
 var available := panel.pasketti_available
 var unclear := {"backend":"openpronounce", "heard":"t æ b l ə ?", "phones":["t","æ","b","l","ə","?"]}
 panel.pasketti_available = false
 panel._analysis_finished(unclear)
 _check(not panel.check_pasketti.visible, "An unclear result offers no second opinion without Pasketti")
 panel.pasketti_available = true
 panel._analysis_finished({"backend":"openpronounce", "error":"No speech sounds detected."})
 _check(not panel.check_pasketti.visible, "No speech does not suggest a second recognizer")
 panel._analysis_finished({"backend":"openpronounce", "heard":"ˈtæ b l ə t", "phones":["ˈtæ","b","l","ə","t"]})
 _check(not panel.check_pasketti.visible, "Equivalent segmentation and stress marks do not prompt a second opinion")
 panel._clear_analysis(panel.analysis_target)
 panel._analysis_finished({"backend":"openpronounce", "heard":"d æ b l ə t", "phones":["d","æ","b","l","ə","t"]})
 _check(panel.check_pasketti.visible and panel.analysis_practice.visible,
  "A clear estimate that differs from the example offers practice and a second opinion")
 panel._clear_analysis(panel.analysis_target)
 panel._analysis_finished(unclear)
 _check(panel.check_pasketti.visible and not panel.check_pasketti.disabled
  and panel.microphone.recording == take and not panel.analysis_practice.visible,
  "An unclear OpenPronounce result can be checked on the same recording")

 panel.analysis_preview = unclear
 panel.checking_with_pasketti = true
 panel._analysis_finished({"error":"Loading Pasketti Phonetic timed out."})
 _check(panel.check_pasketti.visible and "OpenPronounce heard" in panel.analysis_summary.text
  and "Loading Pasketti Phonetic timed out" in panel.analysis_summary.text,
  "A timed-out check retains the original estimate and offers a retry")

 panel.analysis_preview = unclear
 panel.checking_with_pasketti = true
 panel._analysis_finished({"backend":"pasketti", "heard":"t æ b l ə d", "phones":["t","æ","b","l","ə","d"]})
 _check("OpenPronounce heard" in panel.analysis_summary.text and "Pasketti Phonetic heard" in panel.analysis_summary.text
  and "whole word" in panel.analysis_summary.text and panel.speech_review_part == -1
  and panel.analysis_practice.text == "Return to Decode Trail" and not panel.check_pasketti.visible
  and panel.microphone.recording == take and panel.microphone.previous_recording == earlier,
  "One clear estimate offers whole-word review with both results and both original recordings")
 panel.pasketti_available = available
 panel._clear_analysis(panel.analysis_target)

func _check_alternate_recognizer_prompt(panel: ListeningPanel, earlier: AudioStreamWAV, take: AudioStreamWAV) -> void:
 var backend := panel.speech_backend
 var open_index := panel.openpronounce_index
 var failure := {"backend":"pasketti", "error":"Could not run this recognizer.", "model_error":true}
 panel.speech_backend = "pasketti"
 panel.openpronounce_index = -1
 panel._analysis_finished(failure)
 _check(not panel.retry_openpronounce.visible, "The fallback is hidden when OpenPronounce is unavailable")
 # Exercise the availability rule with an injected option index and a recorded take.
 panel.openpronounce_index = maxi(0, open_index)
 panel._analysis_finished({"backend":"pasketti", "error":"No speech sounds detected."})
 _check(not panel.retry_openpronounce.visible, "An unclear or absent utterance is not a setup failure")
 panel._analysis_finished(failure)
 _check(panel.retry_openpronounce.is_visible_in_tree() and panel.retry_openpronounce.text == "Try OpenPronounce"
  and panel.microphone.recording == take, "A Pasketti model error offers a retry on the same take")
 panel.take_analysis_backend = "pasketti"
 panel._analysis_finished({"takes":[failure, {"heard":"k æ t", "phones":["k","æ","t"]}]})
 _check(panel.retry_openpronounce.visible and panel.retry_openpronounce.text == "Analyze both with OpenPronounce"
  and panel.microphone.previous_recording == earlier and panel.microphone.recording == take,
  "A one-sided model failure offers a retry with both recordings")
 panel.speech_backend = "compare"
 panel._analysis_finished(failure)
 _check(not panel.retry_openpronounce.visible, "Compare both does not offer to run the compact recognizer again")
 panel.speech_backend = backend
 panel.openpronounce_index = open_index

func _check_latest_take_feedback(panel: ListeningPanel, first: AudioStreamWAV, latest: AudioStreamWAV) -> void:
 var clear := {"heard":"t æ b l ə d", "phones":["t", "æ", "b", "l", "ə", "d"]}
 var unclear := {"heard":"t æ b l ə ?", "phones":["t", "æ", "b", "l", "ə", "?"]}
 panel.take_analysis_backend = "openpronounce"
 panel._analysis_finished({"takes":[clear, unclear]})
 _check("could not compare" in panel.analysis_summary.text and "Latest take heard" in panel.analysis_summary.text
  and panel.speech_report.is_empty() and not panel.analysis_practice.visible,
  "Only an earlier usable take gives no practice cue for the latest recording")

 panel.take_analysis_backend = "openpronounce"
 panel._analysis_finished({"takes":[unclear, clear]})
 var summary := panel.analysis_summary.text
 _check(summary.begins_with("The model could not compare the two takes.")
  and "Use the latest take for this practice." in summary and "whole word" in summary
  and "? marks an unclear sound" in summary and panel.speech_review_part == -1
  and panel.analysis_practice.visible and panel.analysis_practice.text == "Return to Decode Trail",
  "A clear latest take alone opens whole-word practice without making a comparison or suggesting a syllable")
 var worker_run := panel.pronunciation.run_number
 _press(panel, "Return to Decode Trail")
 var recap := panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(panel.mode == "syllables" and panel.cursor == 0 and panel.decode_compared == 1
  and recap != null and "latest take" in recap.text
  and _has_label(panel, "Practice “tab”, then say the whole word.")
  and panel.microphone.previous_recording == first and panel.microphone.recording == latest,
  "Latest-only feedback follows both recordings back to the same Decode Trail word and keeps its existing review")
 _press(panel, "Record another take")
 _check(panel.analysis_summary.text == summary and panel.analysis_practice.text == "Return to Decode Trail"
  and panel.pronunciation.run_number == worker_run and panel.hear_both_takes.visible,
  "Reopening shows the usable latest-take report without running the analyzer again")
 panel._clear_analysis(panel.analysis_target)

func _check_pair_report(panel: ListeningPanel) -> void:
 var example := {"heard":"t æ b l ə t", "phones":["t", "æ", "b", "l", "ə", "t"]}
 var changed := {"heard":"t æ b l ə d", "phones":["t", "æ", "b", "l", "ə", "d"]}
 var earlier_gap := {"heard":"t æ b ə t", "phones":["t", "æ", "b", "ə", "t"]}
 panel.take_analysis_backend = "openpronounce"
 panel.analysis_button.grab_focus()
 var started_with_focus := panel.analysis_button.has_focus()
 panel._analysis_finished({"takes":[earlier_gap, example]})
 _check(panel.analysis_summary.text.begins_with("The model heard the example sounds in the latest take.")
  and "listen for “let” in each" in panel.analysis_summary.text
  and panel.analysis_practice.text == "Return to Decode Trail"
  and (not started_with_focus or panel.hear_both_takes.has_focus()),
  "A match in the latest take offers comparison playback with no new targeted review")

 panel.take_analysis_backend = "openpronounce"
 panel._analysis_finished({"takes":[example, changed]})
 _check(panel.analysis_summary.text.begins_with("The model heard the example sounds in the earlier take.")
  and "Try listening for “let”" in panel.analysis_summary.text and panel.analysis_practice.text == "Review “let” in Decode Trail",
  "A specific cue belongs to the latest take even when the earlier estimate matched")
 var completed_report := panel.speech_report.duplicate()

 panel.take_analysis_backend = "openpronounce"
 panel._analysis_finished({"takes":[{"heard":"t æ b l ə ?", "phones":["t", "æ", "b", "l", "ə", "?"]}, example]})
 _check(panel.analysis_summary.text.begins_with("The model could not compare the two takes.")
  and "? marks an unclear sound" in panel.analysis_summary.text and panel.speech_report == completed_report,
  "An unclear earlier take blocks an improvement claim and preserves completed feedback")

 panel.take_analysis_backend = "openpronounce"
 panel._analysis_finished({"takes":[example, {"error":"No speech sounds detected."}]})
 _check(panel.analysis_summary.text.begins_with("The model could not compare the two takes.")
  and "No speech sounds detected." in panel.analysis_summary.text
  and "Previous feedback for this take" in panel.analysis_summary.text
  and panel.analysis_summary.text.ends_with(completed_report.summary)
  and panel.analysis_practice.visible and panel.analysis_practice.text == "Review “let” in Decode Trail"
  and panel.speech_report == completed_report and panel.hear_both_takes.visible and not panel.hear_both_takes.disabled,
  "An unavailable latest result shows the error and preserves the prior report, review action and both takes")

 panel.take_analysis_backend = "openpronounce"
 panel._analysis_partial(changed)
 panel._analysis_progress("decoding", "openpronounce")
 _check("Earlier take heard" in panel.analysis_summary.text and "Listening to the latest take" in panel.analysis_summary.text,
  "The earlier take stays visible while the local model decodes the latest take")
 panel._analysis_finished({"error":"Analysis timed out."})
 _check("Earlier take heard" in panel.analysis_summary.text and "Analysis timed out." in panel.analysis_summary.text
  and not panel.analysis_summary.text.begins_with("The model heard") and panel.speech_report == completed_report
  and panel.analysis_summary.text.ends_with(completed_report.summary) and panel.analysis_practice.visible,
  "An interrupted comparison shows the partial result and preserves the previous complete report")

func _check_dictation_speech_return(panel: ListeningPanel) -> void:
 var covered := {"Longer-word spelling":0, "Subject word families":0}
 panel.simulate_listening = true
 var original_mute := AudioServer.is_bus_mute(0)
 AudioServer.set_bus_mute(0, false)
 for topic: Dictionary in panel.curriculum.longer_spelling_topics():
  panel._play_arcade("longer_dictation", topic.index, true)
  for turn in panel.round_questions.size():
   var task: Dictionary = panel.round_questions[turn]
   _check(not _has_button(panel, "Record this word") and not _has_label(panel, task.word),
    "Dictation covers the spelling and speech action until feedback")
   var used_reveal: bool = covered[topic.unit] == 0
   var answer: String = task.word.substr(0, task.word.length() - 1) if used_reveal else task.word
   panel.dictation_input.entry.text = answer
   panel._answer(answer)
   if used_reveal:
    _check(not _has_button(panel, "Record this word"), "A miss keeps the target hidden until the player chooses Show spelling")
    _press(panel, "Show spelling")
   var prior_feedback := panel.feedback.text
   var prior_instruction := panel.section_title.text
   var prior_exposures: Dictionary = panel.journal.course.exposures.duplicate(true)
   var prior_correct := panel.correct
   var prior_independent := panel.independent
   var prior_compared := panel.decode_compared
   _press(panel, "Record this word")
   _check(panel.mode == "speech" and panel.analysis_target == task.word
    and panel._speech_phones() == task.phones and task.phones.size() >= 4
    and panel.back_button.text == "Word Dictation" and not panel.listening_pair_button.visible,
    "Spelling feedback opens the lab on the current word with its authored whole-word reference")
   var sentence: String = task.sentence.replace("___", task.word)
   _press(panel, "Show spelling parts")
   _check(_has_label(panel, task.syllables[0].word) and _has_label(panel, task.explain) and _has_label(panel, sentence),
    "The lab shows written parts, the lesson explanation and the completed sentence")
   _press(panel, "Hear sentence")
   _check(panel.heard == sentence and panel.decode_compared == prior_compared, "The lab reads the completed original sentence without adding a Decode Trail comparison")
   _press(panel, "Hear example")
   _check(panel.heard == task.word and panel.decode_compared == prior_compared, "The word can still be replayed in isolation")
   panel._analysis_finished({"heard":"n", "phones":["n"]})
   _check("whole word" in panel.analysis_summary.text and panel.analysis_practice.text == "Return to Word Dictation",
    "Dictation uses whole-word listening feedback and names the correct return activity")
   if used_reveal:
    _press(panel, "Return to Word Dictation")
   else:
    panel._back()
   _check(panel.mode == "longer_dictation" and panel.cursor == turn and panel.revealed
    and panel.feedback.text == prior_feedback and panel.section_title.text == prior_instruction
    and panel.sort_sentence.text == task.sentence.replace("___", task.word)
    and panel.correct == prior_correct and panel.independent == prior_independent
    and panel.journal.course.exposures == prior_exposures and not panel.body.has_node("SpeechFeedbackRecap"),
    "Returning preserves the revealed spelling, earlier response and progress without recording another exposure")
   if turn + 1 < panel.round_questions.size():
    _press(panel, "Continue")
   covered[topic.unit] += 1
 _check(covered == {"Longer-word spelling":20, "Subject word families":12},
  "All 32 longer-word and subject vocabulary turns offer post-answer speaking practice")
 var retry: Array[Dictionary] = [panel.round_questions.front()]
 panel._start_dictation_retry(retry)
 panel.dictation_input.entry.text = retry[0].word
 panel._answer(retry[0].word)
 _press(panel, "Record this word")
 panel._back()
 _check(panel.is_dictation_retry and panel.section_title.text.begins_with("Spelling retry") and panel.revealed,
  "The speech visit also preserves an unscored spelling retry")
 panel.simulate_listening = false
 AudioServer.set_bus_mute(0, original_mute)

func _check_dictation_retakes(panel: ListeningPanel) -> void:
 var clip: AudioStreamWAV = load(CoursePanel.Curriculum.audio_path("train"))
 _check(clip != null, "A local WAV is available to simulate a spelling retake")
 if clip == null:
  return
 var index := panel.Journal.lesson_index(panel.curriculum.longer_spelling_sets, "subject-micro")
 panel._play_arcade("longer_dictation", index, true)
 var word: String = panel.round_questions[0].word
 panel.dictation_input.entry.text = "microflim"
 panel._answer("microflim")
 _press(panel, "Show spelling")
 var result := panel.feedback.text
 var correct := panel.correct
 var independent := panel.independent
 var exposures: Dictionary = panel.journal.course.exposures.duplicate(true)
 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 var first: AudioStreamWAV = panel.microphone.recording
 var user_backend := ""
 for option in panel.analysis_engines.item_count:
  if panel.analysis_engines.get_item_metadata(option) == "compare":
   panel.analysis_engines.select(option)
   panel.analysis_engines.item_selected.emit(option)
   user_backend = "compare"
   break
 if not user_backend.is_empty():
  panel._back()
  _press(panel, "Record another take")
  _check(panel.analysis_engines.get_selected_metadata() == user_backend and panel.speech_report.is_empty()
   and panel.microphone.recording == first and not panel.pronunciation.busy(),
   "The chosen recognizer survives a return to the same dictation word even without feedback")
 var heard := {"heard":"k æ t", "phones":["k", "æ", "t"]}
 panel._analysis_finished(heard)
 var first_summary := panel.analysis_summary.text
 var first_run := panel.pronunciation.run_number
 _press(panel, "Return to Word Dictation")
 _check(first != null and panel.microphone.recording == first and panel.cursor == 0 and panel.feedback.text == result,
  "The feedback button returns the usable recording to the same spelling result")
 var recap := panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(recap != null and "whole word" in recap.text and "Expected" not in recap.text,
  "Word Dictation shows the listening cue beside the spelling result")
 _press(panel, "Play my last take")
 _check(panel.microphone.playback.stream == first, "The spelling result can replay the recording")
 _press(panel, "Record another take")
 _check(panel.analysis_target == word and panel.microphone.recording == first and panel.microphone.playback.stream == null
  and not panel.hear_both.disabled, "Reopening the lab stops playback and keeps the previous take ready")
 _check(panel.analysis_summary.text == first_summary and panel.analysis_practice.visible
  and panel.pronunciation.run_number == first_run, "Reopening restores the complete analysis and its return action without starting a worker")
 if not user_backend.is_empty():
  _check(panel.analysis_engines.get_selected_metadata() == user_backend, "The selector shows the recognizer choice associated with the retained result")
 await _record_fixture(panel, clip)
 _check("Model heard" not in panel.analysis_summary.text and not panel.analysis_practice.visible
  and panel.speech_report.is_empty(), "A newly accepted take invalidates the last take's analysis")
 panel._analysis_finished({"heard":"", "phones":[]})
 _check("did not identify clear sounds" in panel.analysis_summary.text and "Previous feedback" not in panel.analysis_summary.text
  and not panel.analysis_practice.visible and panel.speech_report.is_empty(),
  "A first analysis without usable phones offers retry guidance without old feedback")
 var latest: AudioStreamWAV = panel.microphone.recording
 _check(latest != null and latest != first and panel.microphone.previous_recording == first
  and not panel.hear_both_takes.disabled, "A retake made after returning to spelling enables paired playback")
 _press(panel, "Hear both takes")
 _check(panel.audio_reference.stream == first and panel.queued_reference == latest, "Word Dictation plays both takes in order")
 var usable_model := heard.duplicate()
 usable_model["backend"] = "pasketti"
 panel._analysis_finished({"results":[usable_model, {"backend":"openpronounce", "heard":"?",
  "phones":["?"]}]})
 _check(panel.analysis_practice.visible and panel.analysis_practice.text == "Return to Word Dictation"
  and not panel.speech_report.is_empty() and "? marks an unclear sound" in panel.analysis_summary.text,
  "One usable recognizer offers a saved whole-word cue when its counterpart is unclear")
 _press(panel, "Return to Word Dictation")
 recap = panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(panel.cursor == 0 and panel.feedback.text == result and recap != null
  and "whole word" in recap.text and panel.microphone.recording == latest,
  "A partial model comparison returns its cue to the same spelling result")
 _press(panel, "Record another take")
 panel._clear_analysis(panel.analysis_target)
 panel.take_analysis_backend = "openpronounce"
 panel._analysis_finished({"takes":[{"error":"No speech sounds detected."}, heard]})
 _check(panel.analysis_practice.visible and panel.analysis_practice.text == "Return to Word Dictation",
  "A clear latest take brings a whole-word cue to the original spelling result")
 _press(panel, "Return to Word Dictation")
 recap = panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(panel.cursor == 0 and panel.feedback.text == result and recap != null
  and "latest take" in recap.text and panel.microphone.recording == latest,
  "Latest-only feedback preserves the spelling response and returns the latest recording")
 _press(panel, "Record another take")
 panel._clear_analysis(panel.analysis_target)
 if "--with-models" in OS.get_cmdline_user_args():
  for option in panel.analysis_engines.item_count:
   if panel.analysis_engines.get_item_metadata(option) == "openpronounce":
    panel.analysis_engines.select(option)
    panel.analysis_engines.item_selected.emit(option)
    break
  _press(panel, "Analyze both takes")
  await _wait_for_analysis(panel)
  _check("Earlier take heard" in panel.analysis_summary.text and "Latest take heard" in panel.analysis_summary.text
   and panel.analysis_practice.visible and panel.analysis_practice.text == "Return to Word Dictation",
   "The local model analyzes both retained recordings and keeps the spelling return action: " + panel.analysis_summary.text)
 else:
  panel.take_analysis_backend = "openpronounce"
  panel._analysis_finished({"takes":[heard, heard]})
 var paired_summary := panel.analysis_summary.text
 var lab_worker := int(panel.pronunciation.worker.get("pid", -1))
 var idle_deadline := panel.pronunciation.expires
 panel._analysis_finished({"error":"Analysis timed out."})
 _check("Analysis timed out." in panel.analysis_summary.text and panel.analysis_summary.text.ends_with(paired_summary)
  and panel.analysis_practice.visible and panel.analysis_practice.text == "Return to Word Dictation",
  "A failed repeat analysis shows the previous report and valid return action beside the error")
 panel._analysis_finished({"results":[{"backend":"openpronounce", "error":"Could not run this recognizer."},
  {"backend":"pasketti", "error":"Local model weights are missing."}]})
 _check("Could not run this recognizer." in panel.analysis_summary.text and "Local model weights are missing." in panel.analysis_summary.text
  and panel.analysis_summary.text.ends_with(paired_summary) and panel.speech_report.summary == paired_summary,
  "An entirely failed model comparison does not overwrite the last report")
 panel._analysis_finished({"heard":"? æ t", "phones":["?", "æ", "t"]})
 _check("did not identify clear sounds" in panel.analysis_summary.text and panel.analysis_summary.text.ends_with(paired_summary)
  and panel.speech_report.summary == paired_summary, "Unclear phones are not saved as a completed result")
 panel._back()
 recap = panel.body.get_node_or_null("SpeechFeedbackRecap") as Label
 _check(recap != null and paired_summary.get_slice("\n", 0) in recap.text and "Analysis timed out." not in recap.text,
  "A failed repeat analysis keeps the most recent completed paired result on the spelling screen")
 _check(panel.cursor == 0 and panel.feedback.text == result and panel.microphone.recording == latest
  and panel.microphone.previous_recording == first and panel.audio_reference.stream == null,
  "Back from the lab preserves both takes and the spelling result while stopping playback")
 if lab_worker > 0:
  _check(panel.pronunciation.worker.get("pid", -1) == lab_worker
   and panel.pronunciation.expires == idle_deadline and not panel.pronunciation.busy(),
   "The same Word Dictation result keeps the idle worker without extending its deadline")

 _press(panel, "Record another take")
 _check(panel.analysis_summary.text == paired_summary and panel.analysis_practice.visible,
  "Reopening after a failed retry restores both take results and the return action")
 if lab_worker > 0:
  _check(panel.pronunciation.worker.get("pid", -1) == lab_worker
   and panel.analysis_engines.get_selected_metadata() == "openpronounce",
   "Reopening the same dictation word keeps the selected recognizer and its worker")
 panel.microphone._begin(clip, true)
 panel._back()
 _check(panel.microphone.operation.is_empty() and panel.microphone.recording == latest
  and panel.microphone.previous_recording == first, "Leaving during a retake discards the unfinished recording")
 _press(panel, "Play my last take")
 _check(panel.microphone.playback.stream == latest, "The last take on spelling review is the latest accepted recording")
 _press(panel, "Clear recordings")
 _check(panel.microphone.recording == null and panel.microphone.previous_recording == null
  and panel.microphone.playback.stream == null and not _has_button(panel, "Play my last take")
  and _has_button(panel, "Record this word") and panel.cursor == 0 and panel.feedback.text == result
  and not panel.body.has_node("SpeechFeedbackRecap"),
  "Clearing recordings also clears speech feedback and keeps the spelling result")
 if lab_worker > 0:
  await create_timer(0.15).timeout
  _check(panel.pronunciation.worker.is_empty() and not OS.is_process_running(lab_worker),
   "Clearing the dictation recordings releases the worker")
 _check(panel.correct == correct and panel.independent == independent and panel.journal.course.exposures == exposures,
  "Recording, replay and clearing do not change scores or exposures")

 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 panel._analysis_finished(heard)
 panel._back()
 _press(panel, "Continue")
 _check(panel.cursor == 1 and panel.microphone.recording == null and panel.microphone.previous_recording == null
  and not _has_button(panel, "Record another take") and panel.speech_report.is_empty(),
  "Continuing releases the clips and feedback before the next prompt")
 var next_word: String = panel.round_questions[1].word
 panel.dictation_input.entry.text = next_word
 panel._answer(next_word)
 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 panel._analysis_finished(heard)
 panel._back()
 panel._back()
 _check(panel.mode == "arcade_levels" and panel.microphone.recording == null and panel.microphone.previous_recording == null
  and panel.speech_report.is_empty(), "Leaving Word Dictation releases retained recordings and feedback")

func _check_capture_quality(panel: ListeningPanel) -> void:
 var clip: AudioStreamWAV = load(CoursePanel.Curriculum.audio_path("cat"))
 if clip == null:
  return
 var index := panel.Journal.lesson_index(panel.curriculum.longer_spelling_sets, "subject-micro")
 panel._play_arcade("longer_dictation", index, true)
 var word: String = panel.round_questions[0].word
 panel.dictation_input.entry.text = word
 panel._answer(word)
 _press(panel, "Record this word")
 await _record_fixture(panel, clip)
 var earlier: AudioStreamWAV = panel.microphone.recording
 await _record_fixture(panel, clip)
 var good: AudioStreamWAV = panel.microphone.recording
 panel._analysis_finished({"heard":"k æ t", "phones":["k", "æ", "t"]})
 var summary := panel.analysis_summary.text
 var worker_run := panel.pronunciation.run_number
 var status := panel.body.get_node("MicrophoneStatus") as Label

 var clipped := _capture_fixture(32767, 0.35)
 panel.analyze_after_capture = true
 panel.microphone._begin(clipped, true)
 await create_timer(0.5).timeout
 panel.microphone._finish()
 _check(earlier != null and good != null and panel.microphone.recording == good
  and panel.microphone.previous_recording == earlier and panel.analysis_summary.text == summary
  and panel.analysis_practice.visible and panel.pronunciation.run_number == worker_run,
  "A clipped retake preserves both good recordings and their report without starting a recognizer")
 _check("Recording clipped" in status.text and "lower its input gain" in status.text and "last take is still available" in status.text,
  "Clipping explains how to retry and confirms the previous take is still playable")

 panel.microphone._begin(clipped, false)
 await create_timer(0.5).timeout
 _press(panel, "Stop check")
 _check("Input clipped" in status.text and panel.microphone.recording == good and panel.analysis_summary.text == summary,
  "Check mic reports clipping without recording over the previous take")

 for offset_only: bool in [true, false]:
  var noise := _input_noise_fixture(offset_only)
  panel.analyze_after_capture = true
  panel.microphone._begin(noise, true)
  await create_timer(noise.get_length() + 0.18).timeout
  panel.microphone._finish()
  _check(panel.microphone.recording == good and panel.microphone.previous_recording == earlier
    and panel.analysis_summary.text == summary and panel.pronunciation.run_number == worker_run,
    "DC offset and scattered clicks cannot replace either playable take or start the model")
  var brief := "Only a brief sound" in status.text
  var no_signal := "No clear input" in status.text
  _check((brief or (offset_only and no_signal)) and "last take is still available" in status.text,
    "An unusable signal gives a recording prompt and confirms the last take is available")

 var room_noise := _background_fixture(false)
 room_noise.loop_end = roundi(room_noise.get_length() * room_noise.mix_rate)
 room_noise.loop_mode = AudioStreamWAV.LOOP_FORWARD
 panel.analyze_after_capture = true
 panel.microphone._begin(room_noise, true)
 await create_timer(1.04).timeout
 panel.microphone._finish()
 _check("background sound" in status.text and panel.microphone.recording == good
  and panel.microphone.previous_recording == earlier and panel.analysis_summary.text == summary
  and panel.pronunciation.run_number == worker_run,
  "Steady room noise keeps both takes and their report without launching a recognizer")
 var over_noise := _background_fixture(true)
 var spoken_levels := CoursePanel.Microphone._measure_recording(over_noise.data, false, over_noise.mix_rate)
 _check(spoken_levels.activity == CoursePanel.Microphone.TakeSignal.SUSTAINED,
  "A quiet word can stand out from a steady background")
 var pure_levels := CoursePanel.Microphone._measure_recording(room_noise.data, false, room_noise.mix_rate)
 _check(pure_levels.activity == CoursePanel.Microphone.TakeSignal.BACKGROUND,
  "Noise at both ends raises the foreground threshold")

 var checks := [
  [_capture_fixture(7000, 0.25), 0.50, "at least a second", false],
  [_capture_fixture(0, 1.08), 1.20, "No clear input", false],
  [_input_noise_fixture(false), 1.20, "Only a brief sound", false],
  [room_noise, 1.20, "background sound", false],
  [_capture_fixture(1050, 0.86, 0.25), 1.20, "Input is quiet", false],
  [_capture_fixture(7000, 0.86, 0.25), 1.20, "Input level looks good", true],
 ]
 var capture_signals: Array[bool] = []
 var on_take := func(accepted: bool) -> void: capture_signals.append(accepted)
 panel.microphone.take_finished.connect(on_take)
 for check: Array in checks:
  panel.microphone._begin(check[0], false)
  if check[3]:
   panel.microphone.set_process(false)
  await create_timer(check[1]).timeout
  if check[3]:
   _check(panel.microphone.monitor.get_discarded_frames() > 0, "The check fixture outruns the live meter buffer")
  _press(panel, "Stop check")
  _check(check[2] in status.text and panel.microphone.operation.is_empty() and panel.microphone.recorder == null
   and panel.microphone.recording == good and panel.microphone.previous_recording == earlier
   and panel.analysis_summary.text == summary and panel.pronunciation.run_number == worker_run,
   "Check mic reports %s and retains the recordings and feedback: %s" % [check[2], status.text])
 panel.microphone.take_finished.disconnect(on_take)
 _check(capture_signals.is_empty(), "Microphone checks never submit a take for analysis")

 var offset_wave := _input_noise_fixture(true)
 var offset_levels := CoursePanel.Microphone._measure_recording(offset_wave.data, false, offset_wave.mix_rate)
 _check(offset_levels.activity == CoursePanel.Microphone.TakeSignal.NONE, "A constant PCM offset counts as silence")

 var quiet_clip := _capture_fixture(1050, 0.35)
 var mono := quiet_clip.data
 var stereo := PackedByteArray()
 stereo.resize(mono.size() * 2)
 for offset in range(0, mono.size(), 2):
  var sample := mono.decode_s16(offset)
  stereo.encode_s16(offset * 2, sample)
  stereo.encode_s16(offset * 2 + 2, -sample)
 var stereo_levels := CoursePanel.Microphone._measure_recording(stereo, true, quiet_clip.mix_rate)
 _check(stereo_levels.activity == CoursePanel.Microphone.TakeSignal.SUSTAINED,
  "Opposite-phase stereo takes are checked without canceling the channels")

 await _record_fixture(panel, quiet_clip)
 var quiet: AudioStreamWAV = panel.microphone.recording
 _check(quiet != null and quiet != good and panel.microphone.previous_recording == good and "Recording is quiet" in status.text,
  "A quiet usable recording is kept with a level cue")

 var late_signal := _capture_fixture(6000, 2.0, 1.5)
 panel.microphone._begin(late_signal, true)
 panel.microphone.set_process(false)
 await create_timer(2.2).timeout
 _check(panel.microphone.monitor.get_discarded_frames() > 0,
  "Fixture filled the meter before producing its clear sound")
 _press(panel, "Stop recording")
 _check(panel.microphone.recording != null and panel.microphone.recording != quiet
  and panel.microphone.previous_recording == quiet and "Recording ready" in status.text,
  "Frames missed by the meter cannot make the recorded WAV falsely appear silent")
 panel.close()

func _capture_fixture(amplitude: int, duration: float, delay := 0.0) -> AudioStreamWAV:
 const RATE := 16000
 var pcm := PackedByteArray()
 var frames := roundi(duration * RATE)
 pcm.resize(frames * 2)
 for frame in range(roundi(delay * RATE), frames):
  pcm.encode_s16(frame * 2, roundi(amplitude * sin(TAU * 220.0 * frame / RATE)))
 var clip := AudioStreamWAV.new()
 clip.format = AudioStreamWAV.FORMAT_16_BITS
 clip.mix_rate = RATE
 clip.data = pcm
 return clip

func _input_noise_fixture(offset_only: bool) -> AudioStreamWAV:
 var clip := _capture_fixture(0, 0.75)
 var pcm := clip.data
 if offset_only:
  for byte_index in range(0, pcm.size(), 2):
   pcm.encode_s16(byte_index, 2400)
 else:
  for start in [1600, 3040, 4480, 5920, 7360, 8800]:
   for frame in range(start, start + 80):
    pcm.encode_s16(frame * 2, roundi(6000 * sin(TAU * 1200.0 * frame / clip.mix_rate)))
 clip.data = pcm
 return clip

func _background_fixture(with_word: bool) -> AudioStreamWAV:
 var clip := _capture_fixture(0, 1.0)
 var rng := RandomNumberGenerator.new()
 rng.seed = 41
 var pcm := clip.data
 for frame in clip.mix_rate:
  var value := rng.randi_range(-460, 460)
  if with_word and frame >= 4800 and frame < 9700:
   value += roundi(700.0 * sin(TAU * 220.0 * frame / clip.mix_rate))
  pcm.encode_s16(frame * 2, value)
 clip.data = pcm
 return clip

func _has_button(panel: Control, caption: String) -> bool:
 return panel.body.find_children("*", "Button", true, false).any(func(button: Button) -> bool:
  return button.is_visible_in_tree() and button.text == caption)

func _record_fixture(panel: ListeningPanel, clip: AudioStreamWAV) -> void:
 panel.microphone._begin(clip, true)
 await create_timer(maxf(clip.get_length() + 0.16, 0.45)).timeout
 _press(panel, "Stop recording")

func _has_label(panel: Control, caption: String) -> bool:
 return panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
  return label.text == caption)

func _check_models(panel: Control) -> void:
 panel.open_station("speech")
 panel._speech(0, "cat")
 _check(panel.pronunciation.engines().size() == 3 and panel.record_and_analyze.visible, "Both configured local models are offered")
 _check(panel.analysis_engines.get_selected_metadata() == "openpronounce", "The compact recognizer is selected when available")
 if not panel.record_and_analyze.visible:
  return
 var clip: AudioStreamWAV = load(CoursePanel.Curriculum.audio_path("cat"))
 _check(clip != null, "Bundled test audio is present")
 if clip == null:
  return
 var phases: Array[String] = []
 var observe := func(phase: String, backend: String) -> void: phases.append(phase + ":" + backend)
 panel.pronunciation.progress_changed.connect(observe)
 panel.analyze_after_capture = true
 panel.microphone._begin(clip, true)
 _check(panel.record_and_analyze.text == "Stop and analyze", "Combined capture has an explicit stop control")
 await create_timer(maxf(clip.get_length() + 0.16, 0.45)).timeout
 _press(panel, "Stop and analyze")
 _check(panel.microphone.recording != null and panel.pronunciation.busy(), "Only an accepted recording starts the local worker")
 await _wait_for_analysis(panel)
 panel.pronunciation.progress_changed.disconnect(observe)
 _check(phases == ["preparing:openpronounce", "loading:openpronounce", "decoding:openpronounce"],
  "A real worker reports preparation, model loading, and decoding in order: " + str(phases))
 var report: String = panel.analysis_summary.text
 var report_action: bool = panel.analysis_practice.visible
 var unclear := "? marks an unclear sound" in report
 _check("Model heard" in report and report_action != unclear,
  "Real worker output reaches the lab and only offers practice for an identifiable result: " + report)
 var recording: AudioStreamWAV = panel.microphone.recording
 var cold_worker := int(panel.pronunciation.worker.get("pid", -1))
 var latest_run: int = panel.pronunciation.run_number
 var silence := AudioStreamWAV.new()
 silence.format = AudioStreamWAV.FORMAT_16_BITS
 silence.mix_rate = 16000
 var samples := PackedByteArray()
 samples.resize(16000)
 silence.data = samples
 panel.analyze_after_capture = true
 panel.microphone._begin(silence, true)
 await create_timer(0.36).timeout
 _press(panel, "Stop and analyze")
 _check(panel.microphone.recording == recording and panel.pronunciation.run_number == latest_run
  and panel.analysis_summary.text == report and panel.analysis_practice.visible == report_action,
  "A silent retake preserves the successful take and its feedback")
 await _record_fixture(panel, clip)
 _check(panel.microphone.recording != recording and panel.microphone.previous_recording == recording,
  "A new usable take is recorded before reusing the recognizer")
 phases.clear()
 panel.pronunciation.progress_changed.connect(observe)
 var started := Time.get_ticks_msec()
 _press(panel, "Analyze")
 await _wait_for_analysis(panel)
 panel.pronunciation.progress_changed.disconnect(observe)
 print("ECHO_WARM_SPEECH ", JSON.stringify({"elapsed_ms": Time.get_ticks_msec() - started, "phases": phases}))
 _check(cold_worker > 0 and panel.pronunciation.worker.get("pid", -1) == cold_worker
  and phases == ["preparing:openpronounce", "decoding:openpronounce"] and "Model heard" in panel.analysis_summary.text,
  "A second recording uses the same worker and decodes without reloading the model: " + str(phases))
 panel.pronunciation.expires = Time.get_ticks_msec() - 1
 await create_timer(0.15).timeout
 _check(panel.pronunciation.worker.is_empty() and not panel.pronunciation.busy()
  and not OS.is_process_running(cold_worker), "The idle deadline releases the recognizer process")
 panel.analysis_engines.select(2)
 panel.analysis_engines.item_selected.emit(2)
 var latest: AudioStreamWAV = panel.microphone.recording
 _press(panel, "Analyze both with OpenPronounce")
 _check(panel.pronunciation.busy() and panel.take_analysis_backend == "openpronounce"
  and panel.speech_backend == "compare" and panel.take_analysis_button.disabled,
  "The two-take shortcut uses one model and keeps Compare both selected")
 await _wait_for_analysis(panel)
 _check("Earlier take heard" in panel.analysis_summary.text and "Latest take heard" in panel.analysis_summary.text
  and "OpenPronounce" in panel.analysis_summary.text and panel.analysis_engines.get_selected_metadata() == "compare"
  and panel.microphone.recording == latest and panel.microphone.previous_recording == recording,
  "The shortcut analyzes both original recordings and leaves single-take comparison ready: " + panel.analysis_summary.text)
 started = Time.get_ticks_msec()
 _press(panel, "Analyze")
 var wait_for_pasketti := "--require-pasketti" in OS.get_cmdline_user_args()
 await _wait_for_analysis(panel, not wait_for_pasketti)
 var cold_comparison_ms := Time.get_ticks_msec() - started
 var has_clear_estimate := false
 for line in panel.analysis_summary.text.split("\n"):
  if line.begins_with("OpenPronounce heard") or line.begins_with("Pasketti Phonetic heard"):
   has_clear_estimate = has_clear_estimate or "? marks an unclear sound" not in line
 _check("OpenPronounce heard" in panel.analysis_summary.text and panel.analysis_practice.visible == has_clear_estimate
  and not panel.pronunciation.busy(),
  "A real comparison shows the first result and only suggests practice with a clear estimate: " + panel.analysis_summary.text)
 var comparison_worker := int(panel.pronunciation.worker.get("pid", -1))
 if wait_for_pasketti:
  var got_pasketti: bool = "Pasketti Phonetic heard" in panel.analysis_summary.text
  _check(got_pasketti, "Both real recognizers returned results: " + panel.analysis_summary.text)
  if got_pasketti:
   phases.clear()
   panel.pronunciation.progress_changed.connect(observe)
   started = Time.get_ticks_msec()
   _press(panel, "Analyze")
   await _wait_for_analysis(panel)
   panel.pronunciation.progress_changed.disconnect(observe)
   print("ECHO_WARM_COMPARISON ", JSON.stringify({"elapsed_ms": Time.get_ticks_msec() - started,
    "cold_ms": cold_comparison_ms, "phases": phases}))
   _check(panel.pronunciation.worker.get("pid", -1) == comparison_worker and
    phases == ["preparing:openpronounce", "decoding:openpronounce", "decoding:pasketti"] and
    "Pasketti Phonetic heard" in panel.analysis_summary.text,
    "Repeat comparison uses both loaded models without another load: " + panel.analysis_summary.text)
 if comparison_worker > 0:
  _press(panel, "Analyze")
  _check(panel.pronunciation.worker.get("pid", -1) == comparison_worker,
   "Compare both also keeps its worker alive for another request")
  _press(panel, "Cancel analysis")
  await create_timer(0.15).timeout
  _check(not panel.pronunciation.busy() and panel.pronunciation.worker.is_empty()
   and not OS.is_process_running(comparison_worker) and panel.microphone.previous_recording == recording,
   "Cancelling a warm request releases the process and retains the recordings")

 var clear_clip: AudioStreamWAV = load(CoursePanel.Curriculum.audio_path("train"))
 _check(clear_clip != null, "A clear fixture is available for the early-result flow")
 if clear_clip == null:
  return
 var previous: AudioStreamWAV = panel.microphone.recording
 await _record_fixture(panel, clear_clip)
 _press(panel, "Analyze")
 while panel.pronunciation.busy() and not panel.use_openpronounce.visible:
  await process_frame
 _check(panel.use_openpronounce.visible and panel.analysis_practice.visible,
  "An actual worker offers a usable compact result and practice before Pasketti finishes: " + panel.analysis_summary.text)
 if panel.use_openpronounce.visible:
  var process := int(panel.pronunciation.worker.get("pid", -1))
  panel.pronunciation._publish_progress(panel.pronunciation.run_number, {"phase":"loading", "backend":"pasketti"})
  panel.pronunciation.expires = Time.get_ticks_msec() - 1
  panel.pronunciation._process(0.0)
  await create_timer(0.15).timeout
  _check(not panel.pronunciation.busy() and not OS.is_process_running(process)
   and panel.microphone.previous_recording == previous and panel.analysis_practice.visible
   and "OpenPronounce heard" in str(panel.speech_report.get("summary", ""))
   and "Loading Pasketti Phonetic timed out." in panel.analysis_summary.text,
   "Timing out the second model keeps a real compact estimate and its practice cue")
 await _check_pasketti_second_opinion(panel)
 await _check_pasketti_retry(panel)

func _check_pasketti_second_opinion(panel: Control) -> void:
 var recording: AudioStreamWAV = panel.microphone.recording
 var previous: AudioStreamWAV = panel.microphone.previous_recording
 panel.analysis_engines.select(panel.openpronounce_index)
 panel.analysis_engines.item_selected.emit(panel.openpronounce_index)
 panel._analysis_finished({"backend":"openpronounce", "heard":"t ɹ ? n", "phones":["t","ɹ","?","n"]})
 _press(panel, "Check with Pasketti")
 _check(panel.pronunciation.busy() and panel.speech_backend == "openpronounce"
  and "OpenPronounce heard" in panel.analysis_summary.text,
  "The Pasketti check keeps the earlier result and preserves the selected recognizer")
 if not panel.pronunciation.busy():
  return
 panel.pronunciation._publish_progress(panel.pronunciation.run_number, {"phase":"loading", "backend":"pasketti"})
 panel.pronunciation.expires = Time.get_ticks_msec() - 1
 panel.pronunciation._process(0.0)
 _check(not panel.pronunciation.busy() and panel.check_pasketti.visible
  and "OpenPronounce heard" in panel.analysis_summary.text and "Loading Pasketti Phonetic timed out" in panel.analysis_summary.text
  and panel.microphone.recording == recording and panel.microphone.previous_recording == previous,
  "The actual check can be interrupted without losing the first estimate or either recording")

func _check_pasketti_retry(panel: Control) -> void:
 var pasketti_index := -1
 for index in panel.analysis_engines.item_count:
  if panel.analysis_engines.get_item_metadata(index) == "pasketti":
   pasketti_index = index
   break
 _check(pasketti_index >= 0 and panel.openpronounce_index >= 0, "Both recognizers are available for a real retry")
 if pasketti_index < 0 or panel.openpronounce_index < 0:
  return
 var recording: AudioStreamWAV = panel.microphone.recording
 var previous: AudioStreamWAV = panel.microphone.previous_recording
 panel.analysis_engines.select(pasketti_index)
 panel.analysis_engines.item_selected.emit(pasketti_index)
 _press(panel, "Analyze both takes")
 _check(panel.pronunciation.busy(), "The real two-take Pasketti request starts")
 if not panel.pronunciation.busy():
  return
 panel.pronunciation._publish_progress(panel.pronunciation.run_number, {"phase":"loading", "backend":"pasketti"})
 panel.pronunciation.expires = Time.get_ticks_msec() - 1
 panel.pronunciation._process(0.0)
 _check(panel.retry_openpronounce.is_visible_in_tree() and "Loading Pasketti" in panel.analysis_summary.text,
  "Expiring a loading Pasketti request exposes the compact retry")
 _press(panel, "Analyze both with OpenPronounce")
 await _wait_for_analysis(panel)
 _check(panel.speech_backend == "openpronounce" and "Earlier take heard" in panel.analysis_summary.text
  and "Latest take heard" in panel.analysis_summary.text and not panel.retry_openpronounce.visible
  and panel.microphone.recording == recording and panel.microphone.previous_recording == previous,
  "The compact worker analyzes the same two takes without another recording: " + panel.analysis_summary.text)

func _wait_for_analysis(panel: Control, cancel_on_preview := false) -> void:
 while panel.pronunciation.busy():
  if cancel_on_preview and not panel.analysis_preview.is_empty():
   _press(panel, "Cancel analysis")
   return
  await process_frame
