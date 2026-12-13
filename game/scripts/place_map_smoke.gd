extends SceneTree

const Lookout = preload("res://scripts/activities/echo_valley_lookout.gd")
var game: Node3D
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 _run.call_deferred()

func _check(value: bool, message: String) -> void:
 checks += 1
 print(("PASS " if value else "FAIL ") + message)
 if not value:
  failures.append(message)

func _key(code: Key) -> void:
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

func _click(control: Control, local: Vector2) -> void:
 var pixel := control.get_global_transform_with_canvas() * local
 var motion := InputEventMouseMotion.new()
 motion.position = pixel
 motion.global_position = pixel
 root.push_input(motion, true)
 await process_frame
 for pressed in [true, false]:
  var event := InputEventMouseButton.new()
  event.button_index = MOUSE_BUTTON_LEFT
  event.position = pixel
  event.global_position = pixel
  event.pressed = pressed
  root.push_input(event, true)
  await process_frame

func _click_spot(point: Vector2) -> void:
 var map: Control = game.place_map.large_map
 await _click(map, map.map_pixel(point))

func _wait_for_jump(ms := 40000) -> void:
 var deadline := Time.get_ticks_msec() + ms
 while game.place_map.pending and Time.get_ticks_msec() < deadline:
  await process_frame
 await physics_frame

func _visit(id: String) -> bool:
 game.travel.request(id)
 var deadline := Time.get_ticks_msec() + 45000
 while game.travel.busy and Time.get_ticks_msec() < deadline:
  await process_frame
 await physics_frame
 return game.travel.current_id == id and not game.travel.busy

func _at(slot: Node3D) -> Vector2:
 return Vector2(slot.pilot.position.x, slot.pilot.position.z)

func _run() -> void:
 game = load("res://main.tscn").instantiate()
 root.add_child(game)
 for frame in 4:
  await process_frame
 await physics_frame
 var map = game.place_map
 var mini := game.hud.get_node_or_null("OpenDestinationMap") as Button
 _check(is_instance_valid(mini) and mini.is_visible_in_tree(), "Woodland Pond has a visible minimap button")
 if not is_instance_valid(mini):
  await _finish()
  return
 await _click(mini, mini.size * .5)
 _check(map.visible and map.owner_slot == game and game.pilot.paused, "Clicking the minimap opens the full map and holds the player")
 if not map.visible:
  await _finish()
  return
 _check(map.large_map.landmarks.get(Vector2.ZERO)=="Vernal Pond"
  and map.large_map.landmarks.values().has("Woodland Lake")
  and map.large_map.landmarks.values().has("Lake Ontario"),"The full map names the three water features separately")
 var marker: Vector2 = map.large_map.point
 _check(marker.distance_to(_at(game)) < .01, "The marker tracks the current frog")
 var dry := Vector2(6, 2)
 var translated: Variant = map.large_map.position_on_map(map.large_map.map_pixel(dry))
 _check(translated is Vector2 and dry.distance_to(translated) < .01, "Map projection round trips the horizontal coordinates")
 var original := _at(game)
 await _click(map.large_map, Vector2(1, 1))
 _check(map.visible and _at(game).distance_to(original) < .08, "Clicking the border leaves the frog in place")
 var factor: float = game.pilot.metrics.factor
 var epoch: int = game.travel.map_epoch
 await _click_spot(dry)
 await _wait_for_jump()
 _check(not map.visible and _at(game).distance_to(dry) < 1.75 and not game.pilot.paused,
  "A mouse click jumps to nearby clear ground and closes the map")
 _check(game.travel.map_epoch == epoch and is_equal_approx(game.pilot.metrics.factor, factor),
  "A local map jump preserves the place and the current size")

 await _key(KEY_U)
 var before: Vector2 = map.target
 await _key(KEY_LEFT)
 _check(map.visible and map.target.x < before.x, "U opens the map and an arrow key aims the cursor")
 await _key(KEY_ESCAPE)
 _check(not map.visible and not game.pilot.paused, "Escape closes the map and restores movement")
 await _key(KEY_U)
 await _click_spot(Vector2.ZERO)
 await _wait_for_jump()
 for frame in 15:
  await physics_frame
 _check(not map.visible and _at(game).length() < .75 and game.pilot.mode == "SWIM",
  "A jump to the pond lands at the water surface and enters swimming")

 if await _visit("echo_valley"):
  await _key(KEY_U)
  _check(map.large_map.landmarks.is_empty(),"Woodland labels are cleared on other destination maps")
  var cup := Vector2(Lookout.CUP_POSITION.x, Lookout.CUP_POSITION.z)
  await _click_spot(cup)
  await physics_frame
  _check(map.visible and not map.pending and "Restore the north footbridge" in map.instructions.text,
   "Map jumps respect the unrepaired Lantern Lookout crossing")
  await _key(KEY_ESCAPE)
 else:
  _check(false, "Visit Echo Valley for the locked crossing check")

 if await _visit("holland_downtown") and game.woodland is TiledMeshWorld:
  var city := game.woodland as TiledMeshWorld
  var far := Vector2(320, 320)
  city.set_process(false)
  await _key(KEY_U)
  original = _at(game)
  await _click_spot(far)
  await physics_frame
  _check(map.pending and _at(game).distance_to(original) < .2, "A streamed jump waits for collision before moving")
  await _key(KEY_ESCAPE)
  city.set_process(true)
  await physics_frame
  _check(not map.visible and not map.pending and _at(game).distance_to(original) < .2,
   "Cancelling a pending tile load leaves the frog at its original position")
  await _key(KEY_U)
  await _click_spot(far)
  await _wait_for_jump()
  _check(not map.visible and _at(game).distance_to(far) < 2.5,
   "A distant click loads playable terrain and lands on the tiled city")
 else:
  _check(false, "Visit the bundled tiled Holland map")

 if await _visit("home_woodland_pond"):
  _check(_at(game).distance_to(WoodlandWorld.POND_START)<.12
   and absf(angle_difference(game.pilot.heading,atan2(-WoodlandWorld.POND_START.x,-WoodlandWorld.POND_START.y)))<.02,
   "Return to Woodland Pond arrives on the same bank facing the pool")
  game.party.join_local(41)
  game.party.join_local(42)
  if game.party.panels.size() == 2:
   var second: Dictionary = game.party.panels[1]
   var slot: Node3D = second.record.slot
   var second_map := second.container.get_node_or_null("OpenDestinationMap") as Button
   if is_instance_valid(second_map):
    await _click(second_map, second_map.size * .5)
    _check(map.visible and map.owner_slot == slot, "The second split-screen minimap opens for Player 2")
    original = _at(game)
    await _click_spot(dry)
    await _wait_for_jump()
    _check(_at(slot).distance_to(dry) < 1.75 and _at(game).distance_to(original) < .2,
     "A split-screen jump moves only the player who opened the map")
   else:
    _check(false, "Player 2 has a minimap")
  else:
   _check(false, "Split-screen view starts for two controllers")
 else:
  _check(false, "Can return to Woodland Pond")
 await _finish()

func _finish() -> void:
 print("PLACE_MAP_SMOKE " + JSON.stringify({"checks":checks,"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
