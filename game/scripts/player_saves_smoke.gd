extends SceneTree

const Saves = preload("res://scripts/player_saves.gd")
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const Progress = preload("res://scripts/activities/activity_progress.gd")
const Programs = preload("res://scripts/activities/garden_program.gd")
const PLACE := "home_woodland_pond"
const OTHER_PLACE := "echo_valley"
const LAYOUT := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const PUZZLE: String = Programs.PUZZLES[0].id
const TOPIC := "short_a"

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 _run.call_deferred()

func _check(result: bool, description: String) -> void:
 checks += 1
 if not result:
  failures.append(description)

func _frame_after_key(code: Key) -> void:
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

func _frame_after_pad(button: JoyButton) -> void:
 var event := InputEventJoypadButton.new()
 event.button_index = button
 event.pressed = true
 Input.parse_input_event(event)
 event = event.duplicate()
 event.pressed = false
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame

func _button(parent: Node, title: String) -> Button:
 for node in parent.find_children("*", "Button", true, false):
  if node.text == title:
   return node
 return null

func _click(parent: Node, title: String) -> bool:
 var button := _button(parent, title)
 _check(button != null, "Can select " + title)
 if button != null:
  button.pressed.emit()
 return button != null

func _loaded_slot(slot: int) -> bool:
 for i in 120:
  await process_frame
  if current_scene and current_scene.travel and current_scene.player_slot == slot:
   return true
 return false

func _open_players(game: Node) -> bool:
 await _frame_after_key(KEY_N)
 if not game.travel_menu.visible:
  _check(false, "N opens Places")
  return false
 await _frame_after_key(KEY_UP)
 _check(game.travel_menu.destinations[game.travel_menu.selected] == "@players", "Up highlights the Players & saves row")
 await _frame_after_key(KEY_ENTER)
 _check(game.player_menu.visible and game.pilot.paused, "Up from the first destination opens Players & saves")
 return game.player_menu.visible

func _run() -> void:
 var sandbox := OS.get_environment("FROGEXPLORER_TEST_PROFILE_ROOT").replace("\\", "/").trim_suffix("/")
 var save_path := ProjectSettings.globalize_path("user://").replace("\\", "/")
 if sandbox.is_empty() or not save_path.to_lower().begins_with(sandbox.to_lower() + "/") or not DirAccess.get_files_at(save_path).is_empty() or DirAccess.dir_exists_absolute(save_path.path_join(Saves.SLOTS_DIRECTORY)) or DirAccess.dir_exists_absolute(save_path.path_join(Progress.DIRECTORY.get_file())):
  push_error("Run this smoke test with fresh isolated Godot user data and FROGEXPLORER_TEST_PROFILE_ROOT.")
  quit(2)
  return

 var legacy := Journal.new()
 legacy.load_from(Journal.SAVE_PATH)
 legacy.fireflies = 31
 legacy.add_study_focus("dictation", TOPIC)
 legacy.checkpoint = {"topic":TOPIC,"cursor":1}
 legacy.word_check.start("A")
 for code: String in ["H", "H", "I", "I", "I"]:
  legacy.word_check.mark(code)
 legacy.word_check.finish(1000)
 legacy.word_check.start("B")
 legacy.word_check.mark("S")
 legacy.course.start("A", ["F050"])
 legacy.course.present()
 legacy.course.mark("H")
 _check(legacy.save() == OK, "Seed a pre-profile Echo Valley journal")
 var original := FileAccess.get_sha256(Journal.SAVE_PATH)
 var legacy_activities := Progress.new()
 legacy_activities.load_from(Progress.DIRECTORY)
 _check(legacy_activities.edit_draft(PUZZLE, "hop east") == OK, "Seed a pre-profile Lily Code Garden draft")
 _check(legacy_activities.record_run("car_circuit", 30.0, LAYOUT, PackedFloat64Array([14.0, 30.0])) == OK,
  "Seed a pre-profile race record")

 change_scene_to_file("res://main.tscn")
 if not await _loaded_slot(1):
  _check(false, "The existing player starts without a chooser")
  _finish()
  return
 var game := current_scene
 _check(game.activities.echo.journal.fireflies == 31 and game.activities.echo.journal.study_focus.size() == 1,
  "Player 1 sees the original rewards and focus areas")
 _check(game.activities.progress.drafts.get(PUZZLE) == "hop east" and game.activities.progress.best.get("car_circuit") == 30.0,
  "Player 1 sees the original Lily Code Garden draft and race record")
 _check(game.travel.toggle_favorite(PLACE), "Player 1 can star a destination")
 game.travel.history.append(PLACE)
 game.travel._save_history()
 game.choose_character(game, 2)
 _check(game.hud.hunt.targets.is_empty() and game.hud.hunt.start(game.woodland.field_guide),
  "Player 1 can start a scavenger hunt from legacy settings")
 var hunt: ExplorerHUD.Hunt = game.hud.hunt
 hunt.found[hunt.targets[0]] = true
 var saved_hunt := hunt.snapshot()
 await _frame_after_key(KEY_C)
 await _frame_after_key(KEY_F3)
 await _frame_after_key(KEY_M)
 await _frame_after_key(KEY_F2)
 await _frame_after_key(KEY_N)
 game.travel_menu._click(game.travel_menu.destinations.find("@category"))
 await _frame_after_key(KEY_ESCAPE)
 _check(game.hud.player_button.visible and game.hud.player_button.text.begins_with("Player 1"),
  "Woodland Pond shows the current player's switch button")

 if not await _open_players(game):
  _finish()
  return
 await _frame_after_pad(JOY_BUTTON_DPAD_DOWN)
 var add := _button(game.player_menu, "Add player")
 _check(add != null and add.has_focus(), "The controller can focus Add player")
 if not _click(game.player_menu, "Add player"):
  _finish()
  return
 var field := game.player_menu.find_children("*", "LineEdit", true, false)[0] as LineEdit
 field.text = "Newt"
 await _frame_after_pad(JOY_BUTTON_A)
 var second := _button(game.player_menu, "Newt · Slot 2")
 _check(second != null and second.has_focus(), "Creating a slot saves the nickname and focuses the player")
 await _frame_after_pad(JOY_BUTTON_A)
 if not await _loaded_slot(2):
  _check(false, "Selecting the new player starts a new local session")
  _finish()
  return
 game = current_scene
 _check(game.hud.hunt.targets.is_empty(),"A new save slot starts without Player 1's scavenger hunt")
 var other: Journal = game.activities.echo.journal
 _check(other.fireflies == 0 and other.study_focus.is_empty() and other.checkpoint.is_empty(),
  "A new player starts with no Echo Valley progress, focus areas, or checkpoint")
 _check(other.word_check.observations.is_empty() and other.word_check.draft.is_empty(),
  "A new player starts without the first player's completed check or draft")
 _check(other.course.draft.is_empty() and other.course.exposures.is_empty(),
  "A new player starts without the first player's course draft or item exposure")
 _check(game.activities.progress.drafts.is_empty() and game.activities.progress.best.is_empty(),
  "The new slot starts with no Lily Code Garden draft or race record")
 _check(game.travel.favorites.is_empty() and game.travel.history.is_empty(),
  "The new slot starts without the first player's travel favorites or history")
 _check(game.pilot.character_index() == 0 and game.camera_rig.view_mode == 0 and not game.controls.vehicle_triggers
  and not AudioServer.is_bus_mute(0) and game.travel.category == "any"
  and not game.hud.debug_enabled and not game.hud.coverage_enabled, "The second player starts with default game settings")

 other.fireflies = 7
 other.add_study_focus("decode", TOPIC)
 other.word_check.start("A")
 other.word_check.mark("I")
 var written_id := "F109.many"
 _check(other.course.start("A", [written_id], ["meaning"]) and other.course.present()
  and other.course.choose_written_option("horses") and other.course.mark("M"),
  "The second player records an ownership choice and uncertain meaning")
 other.course.finish(100)
 var application_id := "F048.roles"
 _check(other.course.start_mixed("F048.final", "B", "read") and other.course.present()
  and other.course.mark("H") and other.course.completed_mixed_checks() == [application_id],
  "The second player completes the first contextual application of a mixed visit")
 other.course.finish(101, true)
 other.course.start("B", ["F089.join"], ["read"])
 other.course.present()
 _check(other.course.check_parts() and other.save() == OK, "The second journal saves its private part check")
 _check(game.activities.progress.edit_draft(PUZZLE, "hop west") == OK, "The second draft saves")
 _check(game.activities.progress.record_run("car_circuit", 42.0, LAYOUT, PackedFloat64Array([22.0, 42.0])) == OK,
  "The second race record saves")
 var opossum := FrogPilot.character_for_key("wildlife/Opossum")
 _check(FrogPilot.character_playable(opossum), "Playable wildlife have a stable settings ID")
 game.choose_character(game, opossum)
 _check(game.travel.toggle_favorite(OTHER_PLACE), "The second player saves a different favorite")
 game.travel.history.append(OTHER_PLACE)
 game.travel._save_history()
 var export = game.activities.echo
 export.open_station("lesson")
 export._read_story(4)
 export._save_export()
 var export_root: String = ProjectSettings.globalize_path(other.path).get_base_dir().path_join("echo-valley-exports")
 _check(DirAccess.get_directories_at(export_root).size() == 1 and not DirAccess.dir_exists_absolute("user://echo-valley-exports"),
  "The second player's CSV export stays alongside their journal")
 export.close()
 _check(FileAccess.get_sha256(Journal.SAVE_PATH) == original, "The first journal is byte-for-byte unchanged")

 await _frame_after_key(KEY_P)
 _check(game.player_menu.visible and game.pilot.paused, "P opens the player switch directly from Woodland Pond")
 await _frame_after_key(KEY_ESCAPE)
 _check(not game.player_menu.visible and not game.pilot.paused, "Cancel closes the picker and restores movement")
 game.hud.player_button.pressed.emit()
 _check(game.player_menu.visible, "Clicking the active player's name opens the picker")
 if not _click(game.player_menu, "Player 1"):
  _finish()
  return
 if not await _loaded_slot(1):
  _check(false, "Player 1 can switch back during a solo game")
  _finish()
  return
 game = current_scene
 _check(game.activities.echo.journal.fireflies == 31 and game.activities.progress.drafts.get(PUZZLE) == "hop east"
  and game.activities.progress.best.get("car_circuit") == 30.0, "Switching back restores Player 1's own activities")
 var word_check = game.activities.echo.journal.word_check
 _check(word_check.observations["ai-spelling"].marks == ["H", "H"] and word_check.draft.form == "B",
  "Switching back restores the first player's own results and unfinished retake")
 var course = game.activities.echo.journal.course
 _check(course.next_prompt().word == "paint" and course.draft.directions == ["spell", "read"]
  and course.draft.checked_parts.is_empty() and not course.exposures.has("dentist") and not course.exposures.has("gust")
  and not course.exposures.has("horses'") and not course.focused_visits.has(written_id + ".meaning")
  and not course.focused_visits.has(application_id + ".read"),
  "The first player's course draft resumes at their own follow-up")
 _check(game.travel.favorites == [PLACE] and game.travel.history == [PLACE], "Player 1's travel favorites and history return")
 var restored_hunt: Dictionary = game.hud.hunt.snapshot()
 _check(restored_hunt.get("targets")==saved_hunt.targets and saved_hunt.found.all(
  func(target):return target in restored_hunt.get("found",[])),
  "Switching back restores Player 1's checklist and previous finds")
 _check(game.pilot.character_index() == 2 and game.camera_rig.view_mode == 1 and game.controls.vehicle_triggers
  and AudioServer.is_bus_mute(0) and game.travel.category == "city"
  and game.hud.debug_enabled and game.hud.coverage_enabled, "Switching back restores Player 1's character and settings")

 reload_current_scene()
 await scene_changed
 game = current_scene
 _check(game.player_menu.visible and game.travel == null, "With multiple players, launch waits for a choice before opening the world")
 if _click(game.player_menu, "Newt · Slot 2") and await _loaded_slot(2):
  _check(game.activities.echo.journal.fireflies == 7 and game.activities.echo.journal.study_focus == [{"activity":"decode","topic":TOPIC}]
   and game.activities.progress.drafts.get(PUZZLE) == "hop west"
   and game.activities.progress.best.get("car_circuit") == 42.0, "The second player's own records survive independent re-entry")
  word_check = game.activities.echo.journal.word_check
  _check(word_check.draft.marks == {"ai-spelling":["I"]} and word_check.observations.is_empty(),
   "The second player's unfinished Form A is independent of the first player's Form B")
  course = game.activities.echo.journal.course
  _check(course.next_prompt().word == "dentist" and course.draft.directions == ["read"]
   and course.draft.checked_parts.has("focus.1.F089.join.B.read.0")
   and course.exposures.has_all(["dentist","gust","horses'","gate"]) and not course.exposures.has("paid")
   and course.focused_visits[written_id + ".meaning"][0].items[0].choice == "horses"
   and course.focused_visits[application_id + ".read"][0].items[0].word == "close"
   and course.focused_visits[application_id + ".read"][0].mixed_group == "F048.final"
   and not course.focused_visits.has("F048.z.read"),
   "Re-entry restores the second player's drafts and completed part of the mixed visit")
  _check(game.pilot.character_index() == opossum and game.camera_rig.view_mode == 0 and not game.controls.vehicle_triggers
   and not AudioServer.is_bus_mute(0) and game.travel.category == "any"
   and game.travel.favorites == [OTHER_PLACE] and game.travel.history == [OTHER_PLACE], "The second player's character and preferences restore independently")
  var settings: Dictionary = game.player_saves.read_settings(2)
  for grazer in ["wildlife/WhiteTailedDeer","wildlife/EasternCottontail"]:
   settings.character = grazer
   _check(game.player_saves.write_settings(2,settings)==OK,"Save the existing ID for "+grazer)
   game._apply_player_settings()
   _check(game.pilot.character_index()==FrogPilot.character_for_key(grazer) and game.pilot.animal_avatar.grazer!=null,
    "Restore the playable rig for "+grazer)
  var retired := "wildlife/Muskrat"
  settings.character = retired
  _check(game.player_saves.write_settings(2,settings)==OK,"A pre-gate character can exist in a legacy save")
  game._apply_player_settings()
  _check(game.pilot.character_index()==0 and game.pending_character_key==retired,
   "A locked saved character loads the starter frog")
  game.camera_rig.view_mode=1
  game._save_player_settings()
  _check(game.player_saves.read_settings(2).character==retired,"Changing a setting preserves the locked saved preference")
  game.choose_character(game,0)
  game._save_player_settings()
  _check(game.player_saves.read_settings(2).character==FrogPilot.character_key(0),
   "Explicitly selecting the starter replaces the locked saved preference")
 else:
  _check(false, "The second player can be selected at launch")
 _finish()

func _finish() -> void:
 print("PLAYER_SAVES_SMOKE " + JSON.stringify({"checks":checks, "failures":failures}))
 var code := 0 if failures.is_empty() else 1
 if current_scene:
  current_scene.shutdown(code)
 else:
  quit(code)
