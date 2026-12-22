extends RefCounted
## Helper review of local baseline audio and export for the offline benchmark.

const Recordings = preload("res://scripts/activities/echo_valley_recordings.gd")
const Baseline = preload("res://scripts/activities/echo_valley_voice_baseline.gd")
const MAX_IPA_LENGTH := 160
const MAX_WAV_BYTES := 7 * 1024 * 1024
const REVIEW_NAMES := {
 "match":"Matches the prompt", "transcribed":"Heard sounds saved", "excluded":"Excluded",
}

var panel: Control
var visits: Dictionary = {}
var visit_id := ""
var take_index := 0

func open() -> void:
 visits = _read_visits(panel.recording_slot)
 _show_visits()

func back() -> void:
 match panel.mode:
  "voice_baseline_take": _show_visit(visit_id)
  "voice_baseline_review_visit": _show_visits()
  _: panel._voice_baseline_menu()

func _screen(mode: String, title: String, back_caption: String) -> void:
 var was_arcade: bool = panel.from_arcade
 panel._begin_screen(mode, title)
 panel.from_arcade = was_arcade
 panel.back_button.text = back_caption

func _show_visits() -> void:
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
 if visit_id != id:
  take_index = 0
 visit_id = id
 _screen("voice_baseline_review_visit", "Review " + Baseline.set_title(visits[id][0].voice_baseline["set"]), "Saved visits")
 if not message.is_empty():
  panel._label(panel.body, message, 18, panel.MINT)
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

func _show_take(index: int, message := "") -> void:
 take_index = index
 var take: Dictionary = visits[visit_id][take_index]
 _screen("voice_baseline_take", "Review this take", "Visit")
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
  panel.back_button.grab_focus()
  return
 panel.listen = panel._button(panel.body, "Play take · L / Y", panel._play_pair_item.bind(clip))
 panel.listen.grab_focus()
 panel._label(panel.body, "Listen before choosing. If the sounds differ, enter the IPA you heard or exclude an uncertain take.", 17)
 var actions: HBoxContainer = panel._row(panel.body)
 panel._button(actions, "Matches prompt", _mark.bind("match", str(take.expected_ipa)))
 panel._button(actions, "Exclude take", _mark.bind("excluded", ""))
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
 var take: Dictionary = visits[visit_id][take_index]
 var path: String = take.wav.get_base_dir().path_join("review.json")
 var note := {"version":1, "status":status, "heard_ipa":heard,
  "reviewed_at_utc":Time.get_datetime_string_from_system(true) + "Z"}
 var result := Recordings.write_json(path, note)
 if result == OK:
  take.review = note
 _show_take(take_index, "Review saved." if result == OK else "Couldn’t save this review.")

func _benchmark_rows(check_audio := false) -> Array[Dictionary]:
 var rows: Array[Dictionary] = []
 var included := {}
 for take: Dictionary in visits[visit_id]:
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
 if file == null or file.get_length() > MAX_WAV_BYTES:
  return null
 file.close()
 return AudioStreamWAV.load_from_file(take.wav)

static func _is_phone_sequence(value: String) -> bool:
 var content := value.trim_prefix("/").trim_suffix("/").strip_edges()
 return not content.is_empty() and value.length() <= MAX_IPA_LENGTH and "?" not in content and "\n" not in content
