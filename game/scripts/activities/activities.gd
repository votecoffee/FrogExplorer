extends CanvasLayer

const Course = preload("res://scripts/activities/course_run.gd")
const Editor = preload("res://scripts/activities/garden_editor.gd")
const Progress = preload("res://scripts/activities/activity_progress.gd")
const EchoPanel = preload("res://scripts/activities/echo_valley_panel.gd")
const EchoOutpost = preload("res://scripts/activities/echo_valley_world.gd")
const CIRCUIT_LAPS = 2
var game: Node3D
var current: ExplorerActivityWorld
var panel: PanelContainer
var title: Label
var stats: Label
var split_status: Label
var guide: Label
var arrow: Label
var garden: PanelContainer
var echo: Control
var saved_pause := false
var course := Course.new()
var racer: CharacterBody3D
var race_record := ""
var race_label := ""
var progress := Progress.new()
var reference: Array = []
var starting := false
var start_token := 0
var note := ""
var world_practice: Node3D
var practice_kind := ""
var practice_topic: Dictionary = {}
var practice_view := 0
var practice_offset := Vector3.ZERO
var practice_reward := 0
var lit_crystals: Array[String] = []
var held_doorway := ""

func _ready() -> void:
 layer = 6
 panel = game.hud.panel()
 panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 panel.position = Vector2(0, 20)
 panel.offset_left = 360
 panel.offset_right = -350
 panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(panel)
 var list := VBoxContainer.new()
 list.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel.add_child(list)
 title = game.hud.label("", 20, Color("#ffe4a3"))
 stats = game.hud.label("", 16)
 split_status = game.hud.label("", 15)
 split_status.hide()
 guide = game.hud.label("", 14, Color("#c4dbcc"))
 arrow = game.hud.label("", 18, Color("#ffe4a3"))
 for label in [title, stats, split_status, guide, arrow]:
  label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  label.mouse_filter = Control.MOUSE_FILTER_IGNORE
  list.add_child(label)
 panel.hide()
 if game.travel.persist_history:
  progress.load_from(game.travel.save_root.path_join(Progress.DIRECTORY.get_file()))
 garden = Editor.new()
 garden.hud = game.hud
 garden.progress = progress
 garden.add_theme_stylebox_override("panel", panel.get_theme_stylebox("panel"))
 garden.dismissed.connect(_close_editor)
 add_child(garden)
 echo = EchoPanel.new()
 echo.recording_slot = game.player_slot
 echo.dismissed.connect(_close_editor)
 echo.beacon_changed.connect(_set_beacon)
 echo.world_practice_requested.connect(_start_world_practice)
 echo.practice_completed.connect(_refresh_crystals)
 add_child(echo)
 if game.travel.persist_history:
  echo.journal.load_from(game.travel.save_root.path_join(echo.Journal.SAVE_PATH.get_file()))
 game.travel.changed.connect(_travel_changed)

func flush_progress() -> void:
 garden.flush_draft()
 echo.close()
 _stop_world_practice()

func editor_open() -> bool:
 return (garden != null and garden.visible) or (echo != null and echo.visible)

func allows_map_jump() -> bool:
 return world_practice == null and not starting and (course.finished or course.next_gate() < 0)

func map_target_unlocked(point: Vector2) -> bool:
 if not is_instance_valid(current) or current.activity != "echo_valley":
  return true
 return current.echo_lookout.map_target_unlocked(point)

func _travel_changed() -> void:
 var next := game.woodland as ExplorerActivityWorld
 if next == current:
  return
 if garden.visible:
  garden._close()
 echo.close()
 _stop_world_practice()
 current = next
 held_doorway = ""
 start_token += 1
 starting = false
 racer = null
 course = Course.new()
 _clear_comparison()
 note = ""
 garden.enter_place(current if is_instance_valid(current) and current.activity == "lily_code_garden" else null)
 panel.visible = is_instance_valid(current)
 if is_instance_valid(current):
  title.text = str(game.travel.place(game.travel.current_id).name)
  var phonics := current.activity == "echo_valley"
  panel.offset_left = 587 if phonics else 360
  panel.offset_right = -356 if phonics else -350
  panel.offset_top = 20
  panel.offset_bottom = 126 if phonics else 154
  match current.activity:
   "lily_code_garden": guide.text = "A / F5 opens the code editor"
   "echo_valley":
    current.echo_crossing.completed.connect(_world_practice_finished)
    current.echo_forge.completed.connect(_world_practice_finished)
    current.echo_story_walk.completed.connect(_world_practice_finished)
    current.echo_story_walk.print_shown.connect(echo._record_course_print)
    var beacon: String = echo.journal.beacon
    _set_beacon(Color(echo.Journal.SHOP[beacon].color) if echo.Journal.SHOP.has(beacon) else EchoOutpost.DEFAULT_BEACON)
    _refresh_crystals()
   _: guide.text = "A / F5 starts or restarts · N / R3 opens Places"
  _update_panel()

func _set_beacon(color: Color) -> void:
 if is_instance_valid(current) and current.echo_beacon != null:
  current.echo_beacon.emission = color
  current.echo_beacon.albedo_color = color.lightened(.30)

func _refresh_crystals() -> void:
 if not is_instance_valid(current) or current.activity != "echo_valley":
  return
 lit_crystals = echo.lit_crystals()
 EchoOutpost.set_crystals(current, lit_crystals)

func _close_editor() -> void:
 game.pilot.paused = saved_pause
 game.controls.neutralize()

func handle_action(action: String) -> bool:
 if world_practice != null and (action in ["catch_fly", "reset", "croak", "activity"]
  or (practice_kind in ["forge", "story"] and action == "silly")):
  if game.pilot.paused or game.travel.busy:
   return true
  match action:
   "catch_fly": world_practice.replay()
   "silly":
    if practice_kind == "story":
     world_practice.hint()
    else:
     world_practice.undo()
   "reset":
    world_practice.reset_player()
    game.controls.neutralize()
   _:
    var finished: bool = world_practice.finished
    var review: Array[String] = []
    if finished and practice_kind == "story":
     review = world_practice.report_review_steps
    var story_id: String = practice_topic.get("id", "")
    _stop_world_practice()
    if not finished:
     game.pilot.arrive_at_default_size(current.spawn_point)
    _open_echo("arcade")
    if not review.is_empty():
     echo.review_report(story_id, review)
  return true
 if not is_instance_valid(current) or action not in ["croak", "activity"]:
  return false
 if game.pilot.paused or game.travel.busy or starting:
  return true
 if current.activity == "lily_code_garden":
  if game.rides.active():
   game.hud.toast("Step off your ride before opening the code editor.")
   return true
  saved_pause = game.pilot.paused
  game.pilot.paused = true
  game.controls.neutralize()
  garden.open()
 elif current.activity == "echo_valley":
  if game.rides.active():
   game.hud.toast("Step off your ride before opening Echo Valley.")
   return true
  if current.echo_lookout.cup_in_reach(game.pilot.global_position):
   _celebrate_lookout()
  else:
   _open_echo(EchoOutpost.nearest(game.pilot.global_position))
 else:
  start_course()
 return true

func _open_echo(station: String, via_entrance := false) -> void:
 held_doorway = EchoOutpost.doorway_at(game.pilot.global_position, held_doorway)
 saved_pause = game.pilot.paused
 game.pilot.paused = true
 game.controls.neutralize()
 echo.open_station(station, via_entrance)

func _check_echo_doorway() -> void:
 var station := EchoOutpost.doorway_at(game.pilot.global_position, held_doorway)
 if station == held_doorway:
  return
 # Keep the entrance held until the player backs away, including while menus are open.
 held_doorway = station
 if not station.is_empty() and _walking_echo_outpost():
  _open_echo(station, true)

func _walking_echo_outpost() -> bool:
 return not (game.pilot.paused or game.pilot.mode != "LAND" or world_practice != null
  or game.rides.active() or game.travel.busy or game.quitting or editor_open() or game.travel_menu.visible
  or game.game_menu.visible or game.player_menu.visible or game.character_picker.visible
  or game.field_guide_popup.visible or game.party.menu.visible)

func _check_lookout_reward() -> void:
 if echo.journal.lookout_celebrated or not current.echo_lookout.cup_in_reach(game.pilot.global_position):
  return
 if _walking_echo_outpost():
  _celebrate_lookout()

func _celebrate_lookout() -> void:
 current.echo_lookout.play_celebration()
 if not echo.journal.lookout_celebrated:
  echo.journal.lookout_celebrated = true
  if echo.journal.save() != OK:
   game.hud.toast("Lookout visit could not be saved.")

func _start_world_practice(kind: String, index: int) -> void:
 if not is_instance_valid(current) or current.activity != "echo_valley" or game.travel.busy:
  return
 var activity: Node3D
 match kind:
  "crossing": activity = current.echo_crossing
  "forge": activity = current.echo_forge
  "story": activity = current.echo_story_walk
  _: return
 var questions: Array[Dictionary] = echo.curriculum.questions(kind, index)
 var topic: Dictionary = echo.curriculum.stories[index] if kind == "story" else echo.curriculum.lessons[index]
 var supported: bool = activity.supports(questions, topic) if kind == "story" else activity.supports(questions)
 if not supported:
  echo._play_arcade(kind, index, true)
  return
 echo.close()
 world_practice = activity
 practice_kind = kind
 practice_topic = topic
 practice_reward = 0
 practice_view = game.camera_rig.view_mode
 practice_offset = current.overhead_view_offset
 current.overhead_view_offset = activity.VIEW_OFFSET
 game.camera_rig.view_mode = 0
 game.camera_rig.initialized = false
 activity.voice.slower = echo.journal.slower_voice
 if kind == "story":
  activity.begin(game.pilot, questions, topic)
 else:
  activity.begin(game.pilot, questions)
 game.hud.set_world_practice_controls(kind)
 game.controls.neutralize()
 game.controls.resize_wait_for_release = true

func _stop_world_practice() -> void:
 if world_practice == null:
  return
 if is_instance_valid(world_practice) and is_instance_valid(current):
  world_practice.stop()
  current.overhead_view_offset = practice_offset
 world_practice = null
 practice_kind = ""
 game.hud.set_world_practice_controls("")
 game.camera_rig.view_mode = practice_view
 game.camera_rig.initialized = false

func _world_practice_finished(total: int, independent: int) -> void:
 practice_reward = echo.journal.finish(practice_topic.id, practice_kind, total, independent, total,
  int(Time.get_unix_time_from_system()), true)
 var saved: bool = echo.journal.save() == OK
 var previously_lit := lit_crystals
 _refresh_crystals()
 if not saved:
  game.hud.toast("Practice progress could not be saved.")
  return
 if lit_crystals.size() == echo.Journal.CRYSTALS.size() and lit_crystals.size() > previously_lit.size():
  game.hud.toast("North footbridge restored. Your cup is at Lantern Lookout!")
  return
 for crystal: Dictionary in echo.Journal.CRYSTALS:
  if crystal.id in lit_crystals and crystal.id not in previously_lit:
   game.hud.toast("%s crystal lit" % crystal.title)

func start_course() -> void:
 start_token += 1
 var token := start_token
 starting = true
 racer = null
 note = ""
 course = Course.new()
 _clear_comparison()
 game.rides.clear_for_travel()
 game.pilot.arrive_at_default_size(current.spawn_point)
 game.controls.neutralize()
 game.camera_rig.view_mode = 1
 game.camera_rig.initialized = false
 await get_tree().physics_frame
 await get_tree().physics_frame
 await get_tree().physics_frame
 if token != start_token:
  return
 starting = false
 if game.travel.busy or not is_instance_valid(current):
  return
 var car := current.activity == "car_circuit"
 game.rides.request("CAR" if car else "BALLOON")
 if game.rides.active():
  racer = game.rides.body
 elif not car and game.pilot.mode == "FLY":
  racer = game.pilot
 else:
  note = "Could not start. A / F5 retries."
  return
 race_record = _course_record()
 race_label = _course_label()
 course.setup(current.gates, CIRCUIT_LAPS if car else 0, racer.position)
 reference = progress.comparison(race_record, course.layout, course.checkpoint_count)
 current.mark_gate(course.next_gate())

func _course_record() -> String:
 if current.activity == "balloon_rings" and game.pilot.can_fly():
  return Progress.cloudring_bird_id(game.pilot.animal_avatar.profile.id)
 return current.activity

func _course_label() -> String:
 if current.activity == "car_circuit":
  return "Convertible"
 return game.pilot.character_name() if game.pilot.can_fly() else "Balloon"

func _physics_process(delta: float) -> void:
 if is_instance_valid(current) and current.activity == "echo_valley":
  _check_echo_doorway()
  _check_lookout_reward()
 if world_practice != null:
  if game.rides.active():
   _stop_world_practice()
  elif not game.travel.busy and not game.travel_menu.visible:
   world_practice.tick()
  return
 if not is_instance_valid(current) or course.next_gate() < 0 or game.pilot.paused:
  return
 var native_flight: bool = is_instance_valid(racer) and racer == game.pilot
 var changed_bird := native_flight and race_record != _course_record()
 var changed_size: bool = native_flight and not is_equal_approx(game.pilot.metrics.factor, FrogBodyMetrics.DEFAULT_FACTOR)
 var still_racing: bool = is_instance_valid(racer) and (
  game.pilot.mode == "FLY" if native_flight else racer == game.rides.body)
 if changed_bird or changed_size or not still_racing:
  course.order.clear()
  _clear_comparison()
  note = "Run ended. A / F5 restarts."
  if changed_bird:
   note = "Bird changed. A / F5 restarts."
  elif changed_size:
   note = "Size changed. A / F5 restarts."
  current.mark_gate(0)
  return
 if course.advance(racer.position, delta):
  current.mark_gate(course.next_gate())
  _show_split()
  if course.finished:
   var prior: float = progress.best.get(race_record, INF)
   if progress.record_run(race_record, course.elapsed, course.layout, course.splits) != OK:
    game.hud.toast("Could not save activity progress.")
   if progress.best.get(race_record, INF) < prior:
    note = "New personal best"
   game._event("course_finished", {"place_id":game.travel.current_id, "seconds":course.elapsed, "best_seconds":progress.best.get(race_record, course.elapsed)})

func _clear_comparison() -> void:
 reference = []
 split_status.hide()

func _show_split() -> void:
 var count := course.splits.size()
 if count == 0 or reference.is_empty():
  return
 var difference := course.splits[-1] - float(reference[count - 1]) / 1000.0
 var result := "on pace"
 var color := Color("#c4dbcc")
 if difference < -.005:
  result = "%.2f s ahead" % -difference
  color = Color("#c2f4ad")
 elif difference > .005:
  result = "%.2f s behind" % difference
  color = Color("#f9cf8a")
 var checkpoint := "Ring" if current.activity == "balloon_rings" else "Split"
 split_status.text = "%s %d · %s" % [checkpoint, count, result]
 split_status.add_theme_color_override("font_color", color)
 split_status.show()

func _process(_delta: float) -> void:
 if is_instance_valid(current):
  _update_panel()

func _update_panel() -> void:
 arrow.text = ""
 if current.activity == "lily_code_garden":
  stats.text = "Program Pondbot to water and gather lilies."
  return
 if current.activity == "echo_valley":
  if world_practice != null:
   _update_world_practice()
   return
  title.text = str(game.travel.place(game.travel.current_id).name)
  var station := EchoOutpost.nearest(game.pilot.global_position)
  stats.text = "Crystal Garden · %d of %d lit" % [lit_crystals.size(), echo.Journal.CRYSTALS.size()]
  if current.echo_lookout.cup_in_reach(game.pilot.global_position):
   guide.text = "Lantern Lookout Cup · A / F5 plays the fireworks"
  elif station.is_empty() and current.echo_lookout.trophy.visible and not echo.journal.lookout_celebrated:
   guide.text = "Cross the north footbridge to your Lantern Lookout Cup"
  elif station.is_empty():
   guide.text = "A / F5 opens the outpost menu"
  elif EchoOutpost.STATIONS.has(station) and station != held_doorway:
   guide.text = "Approach the %s entrance" % EchoOutpost.station_title(station)
  else:
   guide.text = "A / F5 opens %s" % EchoOutpost.station_title(station)
  return
 var car := current.activity == "car_circuit"
 var index := course.next_gate()
 var returning := not car and index >= 0 and course.returning_to_entry
 var entry := course.ring_entry_point() if returning else Vector3.ZERO
 if not car:
  current.show_ring_entry(returning, entry)
 if course.finished:
  stats.text = "Finished · %.2f s · %s best %.2f s" % [course.elapsed, race_label, progress.best.get(race_record, course.elapsed)]
  if not note.is_empty():
   stats.text += "\n" + note
  return
 if index < 0:
  stats.text = note if not note.is_empty() else "Two timed laps with ordered gates." if car else "%s · Eight rings · Right stick for altitude and strafe." % _course_label()
  var record := _course_record()
  if progress.best.has(record):
   stats.text += "\n%s best · %.2f s" % [_course_label(), progress.best[record]]
  return
 var gate: Dictionary = current.gates[index]
 var target: Vector3 = entry if returning else gate.center
 var difference := target - racer.position if is_instance_valid(racer) else Vector3.ZERO
 var next := "Gate %d / %d" % [index, current.gates.size() - 1] if car and index != 0 else "Start / finish" if car else "Ring %d / %d" % [index + 1, current.gates.size()]
 var lap := "Lap %d / %d · " % [mini(CIRCUIT_LAPS, 1 + int(maxi(0, course.cursor - 1) / current.gates.size())), CIRCUIT_LAPS] if car and course.timed else ""
 var distance := "%.0f m" % difference.length()
 stats.text = "%s%s · %s · %.2f s" % [lap, next, "Entry point " + distance if returning else distance, course.elapsed]
 if not car:
  stats.text = race_label + " · " + stats.text
  arrow.text = _flight_directions(difference)
  if returning:
   arrow.text = "Missed ring · Return to the entry side\n" + arrow.text

func _flight_directions(difference: Vector3) -> String:
 var altitude := "Level"
 if difference.y >= 1.0:
  altitude = "Climb %.0f m" % difference.y
 elif difference.y <= -1.0:
  altitude = "Descend %.0f m" % absf(difference.y)
 var front: Vector3 = game.camera_rig.planar_forward()
 var direction := Vector2(difference.dot(front.cross(Vector3.UP)), difference.dot(front))
 if direction.length() <= 1.0:
  return altitude
 var sector := posmod(roundi(atan2(direction.x, direction.y) * 4.0 / PI), 8)
 var bearing: String = ["↑ Ahead", "↗ Ahead right", "→ Right", "↘ Behind right", "↓ Behind", "↙ Behind left", "← Left", "↖ Ahead left"][sector]
 return "%s · %s" % [bearing, altitude]

func _update_world_practice() -> void:
 title.text = echo.TITLES[practice_kind]
 if world_practice.finished:
  stats.text = "Round complete · %d of %d first try" % [world_practice.independent, world_practice.tasks.size()]
  var review: bool = practice_kind == "story" and not world_practice.report_review_steps.is_empty()
  guide.text = "F5 / A reviews the report" if review else "F5 / A returns to Practice Arcade"
  if practice_reward > 0:
   arrow.text = "+%d fireflies" % practice_reward
 elif practice_kind == "story":
  if world_practice.reading_complete():
   stats.text = "%s · Question %d of %d" % [practice_topic.title, world_practice.cursor + 1, world_practice.tasks.size()]
  else:
   stats.text = "%s · Signs %d of %d" % [practice_topic.title, world_practice.seen.size(), world_practice.signs.size()]
  guide.text = "F / Y hear story · B hint · F5 / A leave"
  arrow.text = world_practice.text_for_hud()
 else:
  stats.text = "%s · Word %d of %d" % [practice_topic.title, world_practice.cursor + 1, world_practice.tasks.size()]
  guide.text = "F / Y replay · B undo · F5 / A leave" if practice_kind == "forge" else "F / Y replay · Space / X hop · F5 / A leave"
  var status: String = "Unmute with M to hear the word." if AudioServer.is_bus_mute(0) else world_practice.status
  arrow.text = "%s\n%s" % [world_practice.draft_text(), status] if practice_kind == "forge" else status
