extends SceneTree

const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Speech = preload("res://scripts/activities/echo_valley_pronunciation.gd")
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
 create_timer(275.0).timeout.connect(func() -> void:
  push_error("Speech feedback test timed out")
  quit(1)
 )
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

 var panel := CoursePanel.new()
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
 panel._analysis_finished({"error":"Analysis timed out."})
 _check("OpenPronounce heard" in panel.analysis_summary.text and panel.analysis_practice.visible,
  "A comparison timeout keeps both the usable result and its practice action")
 _press(panel, "Practice this sound")
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word == original_word,
  "The practice action returns to the same guided word")
 _press(panel, "Record this word")
 panel._back()
 _check(panel.mode == "speak" and panel.round_questions[panel.cursor].word == original_word,
  "Back returns to the same guided word")

 if "--with-models" in OS.get_cmdline_user_args():
  await _check_models(panel)
 _check(panel.journal.fireflies == fireflies and panel.journal.recent_rounds == history, "Local speech feedback leaves scoring alone")
 panel.free()
 print("ECHO_SPEECH_FEEDBACK ", JSON.stringify({"checks":checks, "failures":failures}))
 quit(0 if failures.is_empty() else 1)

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
 panel.analyze_after_capture = true
 panel.microphone._begin(clip, true)
 _check(panel.record_and_analyze.text == "Stop and analyze", "Combined capture has an explicit stop control")
 await create_timer(maxf(clip.get_length() + 0.16, 0.45)).timeout
 _press(panel, "Stop and analyze")
 _check(panel.microphone.recording != null and panel.pronunciation.busy(), "Only an accepted recording starts the local worker")
 var deadline := Time.get_ticks_msec() + 132000
 while panel.pronunciation.busy() and Time.get_ticks_msec() < deadline:
  await process_frame
 _check("Model heard" in panel.analysis_summary.text and panel.analysis_practice.visible,
  "Real worker output reaches the game and opens guided practice: " + panel.analysis_summary.text)
 var recording: AudioStreamWAV = panel.microphone.recording
 var report: String = panel.analysis_summary.text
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
  and panel.analysis_summary.text == report and panel.analysis_practice.visible,
  "A silent retake preserves the successful take and its feedback")
 panel.analysis_engines.select(2)
 _press(panel, "Analyze")
 deadline = Time.get_ticks_msec() + 132000
 var wait_for_pasketti := "--require-pasketti" in OS.get_cmdline_user_args()
 while panel.pronunciation.busy() and Time.get_ticks_msec() < deadline:
  if not wait_for_pasketti and not panel.analysis_preview.is_empty():
   _press(panel, "Cancel analysis")
   break
  await process_frame
 _check("OpenPronounce heard" in panel.analysis_summary.text and panel.analysis_practice.visible
  and not panel.pronunciation.busy(),
  "The first real result still offers practice after comparison completes or is canceled: " + panel.analysis_summary.text)
 if wait_for_pasketti:
  _check("Pasketti Phonetic heard" in panel.analysis_summary.text,
   "Both real recognizers returned results: " + panel.analysis_summary.text)
