extends RefCounted
## Helper review of local baseline audio and export for the offline benchmark.

const Recordings = preload("res://scripts/activities/echo_valley_recordings.gd")
const Baseline = preload("res://scripts/activities/echo_valley_voice_baseline.gd")
const MAX_IPA_LENGTH := 160
const MAX_WAV_BYTES := 7 * 1024 * 1024
const TRAINER := "res://scripts/activities/echo_valley_voice_training.py"
const PROFILE := "voice-profile.json"
const PROFILE_PREFERENCE := "voice-profile-preference.json"
const MIN_ENROLLMENT := 16
const MIN_CHECK := 6
const TRAINING_TIMEOUT_MS := 15 * 60 * 1000
const REVIEW_NAMES := {
 "match":"Matches the prompt", "transcribed":"Heard sounds saved", "excluded":"Excluded",
}

var panel: Control
var visits: Dictionary = {}
var visit_id := ""
var take_index := 0
var review_slot := -1
var guide_return := ""
var guide_queue: Array[Dictionary] = []
var training_pid := -1

func open() -> void:
 _load_player_visits()
 _show_visits()

func _load_player_visits() -> void:
 review_slot = panel.recording_slot
 visits = _read_visits(review_slot)

func back() -> void:
 match panel.mode:
  "voice_baseline_take":
   if guide_return.is_empty():
    _show_visit(visit_id)
   else:
    _leave_guide()
  "voice_baseline_review_visit": _show_visits()
  "voice_baseline_training":
   cancel_training()
   panel._voice_baseline_menu()
  _: panel._voice_baseline_menu()

static func active_profile(slot: int) -> String:
 var folder := Recordings.slot_directory(slot)
 var profile := folder.path_join(PROFILE)
 if folder.is_empty() or not FileAccess.file_exists(profile) or _read_json(folder.path_join(PROFILE_PREFERENCE)).get("disabled", false):
  return ""
 return profile

func _training_visit(set_id: String, minimum: int) -> Dictionary:
 var ids := visits.keys()
 ids.sort()
 ids.reverse()
 var latest := {}
 var with_enough_takes := {}
 for id: String in ids:
  var takes: Array = visits[id]
  if takes[0].voice_baseline["set"] != set_id:
   continue
  var rows := _reviewed_rows(takes)
  var choice := {"id":id, "rows":rows, "captured":str(takes[0].captured_at_utc).replace("T", " ")}
  if rows.size() >= minimum:
   return choice
  if with_enough_takes.is_empty() and _open_prompt_count(takes) >= minimum:
   with_enough_takes = choice
  if latest.is_empty():
   latest = choice
 return with_enough_takes if not with_enough_takes.is_empty() else latest

static func _open_prompt_count(takes: Array) -> int:
 var prompts := {}
 for take: Dictionary in takes:
  if take.review.get("status") != "excluded":
   prompts[int(take.voice_baseline.prompt_number)] = true
 return prompts.size()

func train_menu(message := "") -> void:
 guide_return = ""
 guide_queue.clear()
 _load_player_visits()
 _screen("voice_baseline_training", "Train my voice", "Voice Baseline")
 if not message.is_empty():
  panel._label(panel.body, message, 18, panel.MINT)
 var folder := Recordings.slot_directory(panel.recording_slot)
 var has_profile := not folder.is_empty() and FileAccess.file_exists(folder.path_join(PROFILE))
 if has_profile:
  var enabled := not active_profile(panel.recording_slot).is_empty()
  panel._button(panel.body, "Use the shared voice" if enabled else "Use my trained voice", _set_profile_enabled.bind(not enabled))
 panel._label(panel.body, "OpenPronounce trains locally from reviewed enrollment takes. A separate check decides whether to use the result.", 18)
 var enrollment := _training_visit("sentence-enrollment", MIN_ENROLLMENT)
 var check := _training_visit("sentence-check", MIN_CHECK)
 var counts := [
  enrollment.get("rows", []).size(), MIN_ENROLLMENT, check.get("rows", []).size(), MIN_CHECK,
 ]
 panel._label(panel.body, "%d / %d minimum enrollment samples reviewed\n%d / %d minimum check samples reviewed" % counts, 17)
 if not enrollment.is_empty():
  panel._label(panel.body, "Enrollment visit · " + str(enrollment.captured), 15, panel.MINT)
 if not check.is_empty():
  panel._label(panel.body, "Check visit · " + str(check.captured), 15, panel.MINT)
 var configured: bool = "openpronounce" in panel.pronunciation.engines() and FileAccess.file_exists(ProjectSettings.globalize_path(TRAINER))
 if not configured:
  panel._label(panel.body, "The local OpenPronounce setup is needed for voice training.", 17, panel.MINT)
 var start: Button = panel._button(panel.body, "Start training", _start_training.bind(enrollment, check))
 start.disabled = not configured or counts[0] < MIN_ENROLLMENT or counts[2] < MIN_CHECK
 var ids := PackedStringArray()
 for choice: Dictionary in [enrollment, check]:
  if not choice.is_empty():
   ids.append(choice.id)
 var guided: Button = panel._button(panel.body, "Review training samples", _start_guide.bind(ids, "training"))
 guided.disabled = ids.is_empty()
 var review: Button = panel._button(panel.body, "Review saved samples", open)
 if not start.disabled:
  start.grab_focus()
 else:
  (review if guided.disabled else guided).grab_focus()

func _set_profile_enabled(enabled: bool) -> void:
 var folder := Recordings.slot_directory(panel.recording_slot)
 if folder.is_empty():
  return
 var error := Recordings.write_json(folder.path_join(PROFILE_PREFERENCE), {"disabled":not enabled})
 var message := "Using your trained voice." if enabled else "Using the shared voice."
 train_menu(message if error == OK else "Couldn’t save your voice preference.")

func _start_training(enrollment: Dictionary, check: Dictionary) -> void:
 if training_pid != -1 or panel.mode != "voice_baseline_training" or enrollment.is_empty() or check.is_empty():
  return
 if panel.recording_slot != review_slot:
  train_menu()
  return
 var slot: int = panel.recording_slot
 var root := Recordings.slot_directory(slot)
 if root.is_empty():
  return
 var profile_path := root.path_join(PROFILE)
 var original_profile := FileAccess.get_sha256(profile_path) if FileAccess.file_exists(profile_path) else ""
 var directory := root.path_join(".voice-training-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
 var request := directory.path_join("request.json")
 if DirAccess.make_dir_absolute(directory) != OK or Recordings.write_json(request, {
  "enrollment_visit":enrollment.id, "check_visit":check.id, "enrollment":enrollment.rows, "check":check.rows,
 }) != OK:
  train_menu("Couldn’t save the training request to Recordings.")
  return
 var args := PackedStringArray(["-I", "-B", "-u", ProjectSettings.globalize_path(TRAINER),
  OS.get_environment("FROG_SPEECH_OPENPRONOUNCE_MODEL"), request])
 var pid := OS.create_process(OS.get_environment("FROG_SPEECH_PYTHON"), args)
 if pid == -1:
  train_menu("Couldn’t start the local training process.")
  return
 training_pid = pid
 _screen("voice_baseline_training", "Train my voice", "Cancel training")
 var status: Label = panel._label(panel.body, "Starting local training…", 18)
 panel.back_button.grab_focus()
 var deadline := Time.get_ticks_msec() + TRAINING_TIMEOUT_MS
 var status_path := directory.path_join("status.json")
 while training_pid == pid and OS.is_process_running(pid):
  await panel.get_tree().create_timer(0.4).timeout
  if training_pid != pid:
   return
  if not panel.visible or panel.recording_slot != slot:
   cancel_training()
   return
  var update := _read_json(status_path)
  if update.has("message"):
   status.text = str(update.message)
  if Time.get_ticks_msec() >= deadline:
   cancel_training()
   train_menu("Training timed out. Your existing voice settings are still available.")
   return
 training_pid = -1
 if not panel.visible or panel.recording_slot != slot:
  return
 var result := _read_json(status_path)
 var current_profile := FileAccess.get_sha256(profile_path) if FileAccess.file_exists(profile_path) else ""
 if current_profile != original_profile:
  train_menu("This player's trained voice changed while the run was open. The latest saved voice is still available.")
  return
 _finish_training(root, directory, result)

func cancel_training() -> void:
 if training_pid != -1 and OS.is_process_running(training_pid):
  OS.kill(training_pid)
 training_pid = -1

func _finish_training(root: String, directory: String, result: Dictionary) -> void:
 match result.get("status"):
  "approved":
   var candidate := _read_json(directory.path_join("candidate.json"))
   if candidate.get("version") != 1 or Recordings.write_json(root.path_join(PROFILE), candidate) != OK:
    train_menu("The new voice passed the check, but saving it failed.")
    return
   var state := "The trained voice is ready." if not active_profile(panel.recording_slot).is_empty() else "Choose Use my trained voice to enable it."
   train_menu("%s Check errors: %d before and %d after." % [state, result.errors_before, result.errors_after])
  "no_gain":
   train_menu("The check found no reliable improvement. Your current voice stays active. Check errors: %d before and %d after." %
    [result.errors_before, result.errors_after])
  _:
   train_menu(str(result.get("message", "Training ended before producing a result. Check the local speech setup.")))

func _screen(mode: String, title: String, back_caption: String) -> void:
 var was_arcade: bool = panel.from_arcade
 panel._begin_screen(mode, title)
 panel.from_arcade = was_arcade
 panel.back_button.text = back_caption

func _show_visits() -> void:
 guide_return = ""
 guide_queue.clear()
 _screen("voice_baseline_reviews", "Review saved samples", "Voice Baseline")
 if visits.is_empty():
  panel._label(panel.body, "This player has no saved Voice Baseline samples yet.", 18, panel.MINT)
  panel.back_button.grab_focus()
  return
 panel._label(panel.body, "Choose a visit to listen to its takes and record what was actually said.", 18)
 var ids := visits.keys()
 ids.sort()
 ids.reverse()
 var preferred: String = visit_id if visits.has(visit_id) else ids[0]
 for id: String in ids:
  var takes: Array = visits[id]
  var caption := "%s · %s · %d %s" % [
   Baseline.set_title(takes[0].voice_baseline["set"]), str(takes[0].captured_at_utc).replace("T", " "),
   takes.size(), "take" if takes.size() == 1 else "takes"]
  var button: Button = panel._button(panel.body, caption, _show_visit.bind(id))
  if id == preferred:
   button.grab_focus()

func _show_visit(id: String, message := "") -> void:
 guide_return = ""
 guide_queue.clear()
 if visit_id != id:
  take_index = 0
 visit_id = id
 _screen("voice_baseline_review_visit", "Review " + Baseline.set_title(visits[id][0].voice_baseline["set"]), "Saved visits")
 if not message.is_empty():
  panel._label(panel.body, message, 18, panel.MINT)
 panel._button(panel.body, "Review remaining takes", _start_guide.bind(PackedStringArray([id]), "visit"))
 var rows := _benchmark_rows()
 var export: Button = panel._button(panel.body, "Export benchmark · %d reviewed" % rows.size(), _export)
 export.disabled = rows.is_empty()
 var counts := {}
 var takes: Array = visits[id]
 for index in takes.size():
  var take: Dictionary = takes[index]
  var prompt := int(take.voice_baseline.prompt_number)
  counts[prompt] = int(counts.get(prompt, 0)) + 1
  var caption := "%s · %s %d · Take %d · %s" % [
   take.prompt_text, "Sentence" if take.has("prompt_sentence") else "Word",
   prompt, counts[prompt], REVIEW_NAMES.get(take.review.get("status", ""), "Unreviewed")]
  var button: Button = panel._button(panel.body, caption, _show_take.bind(index))
  if index == take_index:
   button.grab_focus()

func _start_guide(ids: PackedStringArray, return_to: String) -> void:
 _load_player_visits()
 guide_queue.clear()
 guide_return = return_to
 for id in ids:
  var takes: Array = visits.get(id, [])
  var reviewed := {}
  var good_ids := {}
  for row in _reviewed_rows(takes, true):
   good_ids[row.id] = true
  for take: Dictionary in takes:
   if good_ids.has(take.take_id):
    reviewed[int(take.voice_baseline.prompt_number)] = true
  for index in takes.size():
   var take: Dictionary = takes[index]
   var prompt := int(take.voice_baseline.prompt_number)
   if not reviewed.has(prompt) and take.review.get("status", "") in ["", "unreviewed"]:
    guide_queue.append({"visit":id, "index":index, "prompt":prompt})
 _show_next_guided()

func _show_next_guided() -> void:
 if panel.recording_slot != review_slot:
  open()
  return
 if guide_queue.is_empty():
  _leave_guide("No more takes in this review pass.")
  return
 var entry := guide_queue[0]
 visit_id = entry.visit
 _show_take(entry.index)

func _advance_guide(skip_prompt: bool) -> void:
 var current: Dictionary = guide_queue.pop_front()
 if skip_prompt:
  while not guide_queue.is_empty() and guide_queue[0].visit == current.visit and guide_queue[0].prompt == current.prompt:
   guide_queue.pop_front()
 _show_next_guided()

func _leave_guide(message := "") -> void:
 if guide_return == "training":
  train_menu(message)
 elif visits.has(visit_id):
  _show_visit(visit_id, message)
 else:
  open()

func _show_take(index: int, message := "") -> void:
 take_index = index
 var take: Dictionary = visits[visit_id][take_index]
 var guided := not guide_return.is_empty()
 var destination := "Train my voice" if guide_return == "training" else "Visit"
 _screen("voice_baseline_take", "Review recorded samples" if guided else "Review this take", destination)
 if guided:
  var prompt_type := "Sentence" if take.has("prompt_sentence") else "Word"
  var prompt := int(take.voice_baseline.prompt_number)
  panel._label(panel.body, "%s · %s %d" % [Baseline.set_title(take.voice_baseline["set"]),
   prompt_type, prompt], 17, panel.MINT)
  var alternatives: Array = visits[visit_id].filter(func(item: Dictionary) -> bool:
   return int(item.voice_baseline.prompt_number) == prompt)
  if alternatives.size() > 1:
   panel._label(panel.body, "Take %d of %d" % [alternatives.find(take) + 1, alternatives.size()], 15, panel.MINT)
 panel._label(panel.body, str(take.prompt_text), 30 if take.has("prompt_sentence") else 34, panel.GOLD)
 var heard_example: bool = take.voice_baseline.get("heard_example", false) == true
 panel._label(panel.body, "Prompt sounds /%s/ · Example %s before recording" % [
  take.expected_ipa, "played" if heard_example else "unplayed"], 17, panel.MINT)
 panel._label(panel.body, REVIEW_NAMES.get(take.review.get("status", ""), "Unreviewed"), 18, panel.MINT)
 if not message.is_empty():
  panel._label(panel.body, message, 18, panel.MINT)
 var clip := _load_audio(take)
 if clip == null:
  panel._label(panel.body, "This recording couldn’t be opened.", 18)
  if guided:
   panel._button(panel.body, "Exclude take", _mark.bind("excluded", ""))
   var later: Button = panel._button(panel.body, "Review later", _advance_guide.bind(true))
   later.grab_focus()
  else:
   panel.back_button.grab_focus()
  return
 panel.listen = panel._button(panel.body, "Play take · L / Y", panel._play_pair_item.bind(clip))
 panel.listen.grab_focus()
 panel._label(panel.body, "Listen before choosing. If the sounds differ, enter the IPA you heard or exclude an uncertain take.", 17)
 var actions: HBoxContainer = panel._row(panel.body)
 panel._button(actions, "Matches prompt", _mark.bind("match", str(take.expected_ipa)))
 panel._button(actions, "Exclude take", _mark.bind("excluded", ""))
 if guided:
  panel._button(actions, "Review later", _advance_guide.bind(true))
 else:
  panel._button(actions, "Clear review", _mark.bind("unreviewed", ""))
 var entry := LineEdit.new()
 entry.name = "BaselineHeardSounds"
 entry.max_length = MAX_IPA_LENGTH
 entry.placeholder_text = "Heard sounds in IPA"
 if take.review.get("status", "") == "transcribed":
  entry.text = take.review.heard_ipa
 panel.body.add_child(entry)
 var submit := func() -> void:
  var heard := entry.text.strip_edges().trim_prefix("/").trim_suffix("/").strip_edges()
  if not _is_phone_sequence(heard):
   entry.grab_focus()
   return
  _mark("transcribed", heard)
 var save: Button = panel._button(panel.body, "Save heard sounds", submit)
 save.disabled = not _is_phone_sequence(entry.text.strip_edges())
 entry.text_changed.connect(func(text: String) -> void: save.disabled = not _is_phone_sequence(text.strip_edges()))
 entry.text_submitted.connect(func(_text: String) -> void: submit.call())

func _mark(status: String, heard: String) -> void:
 if panel.recording_slot != review_slot:
  open()
  return
 var take: Dictionary = visits[visit_id][take_index]
 var path: String = take.wav.get_base_dir().path_join("review.json")
 var note := {"version":1, "status":status, "heard_ipa":heard,
  "reviewed_at_utc":Time.get_datetime_string_from_system(true) + "Z"}
 var result := Recordings.write_json(path, note)
 if result == OK:
  take.review = note
  if not guide_return.is_empty():
   _advance_guide(status != "excluded")
   return
 _show_take(take_index, "Review saved." if result == OK else "Couldn’t save this review.")

func _benchmark_rows(check_audio := false) -> Array[Dictionary]:
 return _reviewed_rows(visits[visit_id], check_audio)

static func _reviewed_rows(takes: Array, check_audio := false) -> Array[Dictionary]:
 var rows: Array[Dictionary] = []
 var included := {}
 for take: Dictionary in takes:
  var prompt := int(take.voice_baseline.prompt_number)
  if included.has(prompt) or take.review.get("status") not in ["match", "transcribed"]:
   continue
  var heard := str(take.review.get("heard_ipa", ""))
  if not _is_phone_sequence(heard) or (check_audio and _load_audio(take) == null):
   continue
  included[prompt] = true
  rows.append({
   "id":take.take_id, "group":"voice-baseline-%s" % take.voice_baseline["set"],
   "wav":str(take.take_id).path_join("audio.wav"), "expected":heard,
  })
 return rows

func _export() -> void:
 if panel.recording_slot != review_slot:
  open()
  return
 var rows := _benchmark_rows(true)
 if rows.is_empty():
  _show_visit(visit_id, "Review at least one playable take to export.")
  return
 var filename := "benchmark-%s-%d-%d.json" % [visit_id, OS.get_process_id(), Time.get_ticks_usec()]
 var folder := Recordings.slot_directory(panel.recording_slot)
 var error := Recordings.write_json(folder.path_join(filename), rows)
 _show_visit(visit_id, "Saved %d reviewed to %s." % [rows.size(), folder.path_join(filename)] if error == OK
  else "Couldn’t save the benchmark manifest.")

static func _read_visits(slot: int) -> Dictionary:
 var result := {}
 var folder := Recordings.slot_directory(slot)
 if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
  return result
 var directory := DirAccess.open(folder)
 if directory == null:
  return result
 var sentence_sets := Baseline.sentence_sets()
 for name: String in directory.get_directories():
  if name.ends_with(".part") or directory.is_link(name):
   continue
  var take_path := folder.path_join(name)
  var data := _read_json(take_path.path_join("context.json"))
  if data.get("version") != 1 or data.get("player_slot") != slot or data.get("take_id") != name:
   continue
  var context: Variant = data.get("voice_baseline")
  if not context is Dictionary or context.get("version") != Baseline.VERSION:
   continue
  var id := str(context.get("visit_id", ""))
  var set_id := str(context.get("set", ""))
  var sentence := sentence_sets.has(set_id)
  var choices: Array = sentence_sets[set_id] if sentence else Baseline.SETS.get(set_id, [])
  var number: Variant = context.get("prompt_number")
  if not id.is_valid_filename() or id.length() > 80 or not (number is int or number is float):
   continue
  var prompt := int(number)
  if number != prompt or prompt < 1 or prompt > choices.size():
   continue
  var text: String = choices[prompt - 1].text if sentence else choices[prompt - 1]
  if data.get("prompt_sentence" if sentence else "prompt_word") != text:
   continue
  data.prompt_text = text
  if not _is_phone_sequence(str(data.get("expected_ipa", ""))) or not data.get("captured_at_utc") is String:
   continue
  data.wav = take_path.path_join("audio.wav")
  if not FileAccess.file_exists(data.wav):
   continue
  data.review = _read_json(take_path.path_join("review.json"))
  if data.review.get("version") != 1:
   data.review = {}
  if not result.has(id):
   result[id] = []
  if result[id].is_empty() or result[id][0].voice_baseline["set"] == context["set"]:
   result[id].append(data)
 for takes: Array in result.values():
  takes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
   var left := int(a.voice_baseline.prompt_number)
   var right := int(b.voice_baseline.prompt_number)
   if left != right:
    return left < right
   return str(a.take_id).rsplit("-", true, 1)[-1].to_int() < str(b.take_id).rsplit("-", true, 1)[-1].to_int()
  )
 return result

static func _read_json(path: String) -> Dictionary:
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null or file.get_length() > 65536:
  return {}
 var data: Variant = JSON.parse_string(file.get_as_text())
 return data if data is Dictionary else {}

static func _load_audio(take: Dictionary) -> AudioStreamWAV:
 var file := FileAccess.open(take.wav, FileAccess.READ)
 if file == null or file.get_length() < 44 or file.get_length() > MAX_WAV_BYTES:
  return null
 file.close()
 return AudioStreamWAV.load_from_file(take.wav)

static func _is_phone_sequence(value: String) -> bool:
 var content := value.trim_prefix("/").trim_suffix("/").strip_edges()
 return not content.is_empty() and value.length() <= MAX_IPA_LENGTH and "?" not in content and "\n" not in content
