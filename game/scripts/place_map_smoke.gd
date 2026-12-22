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

func _click_jump() -> void:
 var button: Button = game.place_map.jump_button
 await _click(button, button.size * .5)

func _wait_for_jump(ms := 40000) -> void:
 var deadline := Time.get_ticks_msec() + ms
 while game.place_map.pending and Time.get_ticks_msec() < deadline:
  await process_frame
 await physics_frame

func _visit(id: String) -> bool:
 game.travel.request(id)
 var deadline := Time.get_ticks_msec() + 90000
 while game.travel.busy and Time.get_ticks_msec() < deadline:
  await process_frame
 await physics_frame
 return game.travel.current_id == id and not game.travel.busy

func _at(slot: Node3D) -> Vector2:
 return Vector2(slot.pilot.position.x, slot.pilot.position.z)

func _pad(button: JoyButton) -> void:
 var event := InputEventJoypadButton.new()
 event.device = game.controls.device
 event.button_index = button
 event.pressed = true
 root.push_input(event)
 await process_frame

func _legend_names(legend: ItemList) -> Dictionary:
 var labels := {}
 for index in legend.item_count:
  labels[legend.get_item_text(index)] = index
 return labels

func _click_legend(name: String) -> void:
 var legend: ItemList = game.place_map.legend
 var index: int = _legend_names(legend)[name]
 legend.select(index)
 legend.ensure_current_is_visible()
 await process_frame
 await process_frame
 var scroll := legend.get_v_scroll_bar().value
 await _click(legend, legend.get_item_rect(index).get_center()-Vector2(0,scroll))

func _check_habitat_map() -> void:
 const Wetlands = WoodlandWorld.WoodlandWetlands
 const Landforms = WoodlandWorld.WoodlandLandforms
 var map = game.place_map
 var deadline := Time.get_ticks_msec() + 45000
 while map.habitat_overlay.texture == null and Time.get_ticks_msec() < deadline:
  await process_frame
 await process_frame
 var mini = map.minimaps[0].view
 var view = map.large_map
 var overlay: Texture2D = map.habitat_overlay.texture
 _check(overlay != null and map.large_map.habitat_layer == overlay and mini.habitat_layer == overlay,
  "The minimap and the full map share the built habitat boundaries")
 var bounds: Rect2 = game.woodland.travel_bounds
 _check(view.bounds == bounds and mini.bounds == bounds and not view.map_rect().is_equal_approx(mini.map_rect()),
  "The overhead map and HUD thumbnail share the whole landscape at their display sizes")
 var anchors: Dictionary = map.habitat_overlay.anchors
 var all_inside: bool = anchors.size() == map.habitat_overlay.habitat_ids.size()
 var labels := _legend_names(map.legend)
 var palette := {}
 var matching_swatches := true
 for anchor: Vector2 in anchors:
  var id: StringName = anchors[anchor]
  all_inside = all_inside and map.HabitatOverlay.habitat_at(game.woodland.wildlife_habitats,anchor)==id
  var ink: Color = map.HabitatOverlay.color_for(id)
  palette[ink] = true
  var name: String = map.HabitatOverlay.title_for(id)
  if labels.has(name):
   var icon: Image = map.legend.get_item_icon(labels[name]).get_image()
   matching_swatches = matching_swatches and icon.get_pixel(8,8).is_equal_approx(ink)
  else:
   matching_swatches = false
 var expected_names: Array = map.habitat_overlay.habitat_ids.map(func(id: StringName) -> String: return map.HabitatOverlay.title_for(id))
 var controls: Array = map.panel.find_children("*","Button",true,false).filter(
  func(button: Button) -> bool: return button.is_visible_in_tree())
 _check(labels.has_all(expected_names) and matching_swatches and all_inside and palette.size()==expected_names.size()
  and not map.legend_panel.get_global_rect().intersects(view.get_global_rect()) and controls.size()==2,
  "All %d areas have matching legend swatches off the map and no wetland shortcut buttons" % expected_names.size())
 var before: Rect2 = view.map_rect()
 await _key(KEY_Z)
 await _pad(JOY_BUTTON_Y)
 _check(view.bounds == bounds and view.map_rect().is_equal_approx(before) and _legend_names(map.legend)==labels,
  "The former zoom inputs leave the single overhead map and its legend in place")
 var local_point: Vector2 = bounds.get_center() + Vector2(12.0,5.0)
 var round_trip: Variant = mini.position_on_map(mini.map_pixel(local_point))
 _check(round_trip is Vector2 and local_point.distance_to(round_trip) < .01,
  "The shared map extent keeps thumbnail and world coordinates aligned")
 var mountain: Vector2 = view.map_pixel(Landforms.MOUNTAIN_CENTER)
 var shore: Vector2 = view.map_pixel(Vector2(bounds.end.x-.05,0))
 _check(view.shoreline_north and mini.shoreline_north and shore.y<before.position.y+1.0
  and mountain.x>before.get_center().x and mountain.y<before.get_center().y,
  "Both Woodland maps show Lake Ontario across the top and the Adirondacks in the northeast")
 _check(labels.has("Signed trail") and view.trails == map.Trails.routes() and mini.trails == view.trails
  and [map.Trails.WETLAND_LOOP,map.Trails.CONNECTORS.bog_overlook,
   Landforms.MOUNTAIN_LAKE_PATH,map.Trails.CONNECTORS.mountain_cove,
   Landforms.OAK_OPENING_PATH,map.Trails.CONNECTORS.mountain_meadow,
   map.Trails.CONNECTORS.north_shore].all(func(path: Array) -> bool: return view.trails.has(path)),
  "The overhead map and thumbnail draw the wetland loop, bog overlook, mountain lake, oak opening and north shore routes")
 var profiles: Dictionary = map.HabitatDetails.PROFILES.data
 var complete := true
 for id: StringName in map.habitat_overlay.habitat_ids:
  var profile: Dictionary = profiles.get(String(id),{})
  complete = complete and not str(profile.get("description","")).is_empty() and not str(profile.get("reference","")).is_empty()
 _check(complete,"Every habitat on the map has a description and regional reference")
 var start := _at(game)
 await _click_legend("Marl Fen")
 _check(map.details.habitat_name.text=="Marl Fen"
  and "Bergen Swamp" in map.details.section_labels.reference.text
  and "turtlehead" in map.details.section_labels.plants.text
  and "Baltimore checkerspot" in map.details.section_labels.insects.text
  and not map.details.section_labels.animals.get_parent().visible
  and not map.details.get_global_rect().intersects(view.get_global_rect())
  and not map.details.get_global_rect().intersects(map.legend_panel.get_global_rect())
  and map.target_selected and start.distance_to(_at(game))<.05,
  "Selecting Marl Fen opens its profile beside the map and previews the landing without moving the frog")
 await _click_legend("Sphagnum Bog")
 _check(map.details.habitat_name.text=="Sphagnum Bog"
  and "Moss Lake Preserve" in map.details.section_labels.reference.text
  and map.target.distance_to(map.Trails.BOG_VIEWING_SPOT)<.02,
  "Selecting Sphagnum Bog describes the habitat and aims at the boardwalk overlook")
 await _click_legend("Gorge Falls")
 var falls := WoodlandWorld.WoodlandExpansion.Gorge.FALLS_OVERLOOK
 _check(map.details.habitat_name.text=="Gorge Falls" and "Taughannock" in map.details.section_labels.reference.text
  and map.target.distance_to(falls)<.02,"The landmark entry describes Gorge Falls and aims at its rim overlook")
 await _click_legend("Adirondack Fire Tower")
 _check(map.details.habitat_name.text=="Adirondack Fire Tower"
  and "Goodnow Mountain" in map.details.section_labels.reference.text
  and map.target.distance_to(Landforms.FIRE_TOWER_TRAIL)<.02,
  "The Fire Tower legend entry describes the lookout and selects the stair approach")
 await _click_legend("Adirondack Ledges")
 _check(map.details.habitat_name.text=="Adirondack Ledges"
  and "Map lichen" in map.details.section_labels.plants.text
  and map.target.distance_to(Landforms.OVERLOOK)<.02,
  "The Adirondack Ledges profile points to the overlook and introduces map lichen")
 await _click_legend("Adirondack Mountain Lake")
 _check(map.details.habitat_name.text=="Adirondack Mountain Lake"
  and "common green darner" in map.details.section_labels.insects.text
  and "pipewort" in map.details.section_labels.plants.text
  and "Watershield" in map.details.section_labels.plants.text
  and "mountain woodsorrel" in map.details.section_labels.plants.text
  and "nurse log" in map.details.section_labels.plants.text
  and map.target.distance_to(Landforms.MOUNTAIN_COVE_LANDING)<.02 and not map.jump_button.disabled,
  "The Mountain Lake profile describes its aquatic plants and shore woodland and selects the dry cove approach")
 await _click_legend("Adirondack Meadow")
 _check(map.details.habitat_name.text=="Adirondack Meadow"
  and "bumble bee" in map.details.section_labels.insects.text
  and "bottlebrush grass" in map.details.section_labels.plants.text
  and map.target.distance_to(Landforms.MEADOW_LOOKOUT)<.02 and not map.jump_button.disabled,
  "The Adirondack Meadow profile selects the marked lookout and introduces its woodland-edge grass and pollinator")
 map._inspect(null)
 map._layout_popup(Vector2(640,420))
 await process_frame
 await process_frame
 var scrollbar: VScrollBar = map.legend.get_v_scroll_bar()
 _check(_legend_names(map.legend)==labels and scrollbar.max_value>scrollbar.page
  and not map.legend_panel.get_global_rect().intersects(view.get_global_rect()),
  "The compact popup scrolls the full legend alongside the unobstructed map")
 var compact_map: Rect2 = view.map_rect()
 await _click_legend("Woodland Marsh")
 _check(map.details.is_visible_in_tree() and not map.legend_panel.visible and map.details.back_button.is_visible_in_tree()
  and map.details.habitat_name.text=="Woodland Marsh"
  and "Red-winged blackbirds" in map.details.section_labels.animals.text
  and view.map_rect().is_equal_approx(compact_map),"On a compact map, the habitat profile shares the legend column")
 await _click(map.details.back_button,map.details.back_button.size*.5)
 _check(map.legend_panel.is_visible_in_tree() and not map.details.visible and map.target.distance_to(Wetlands.MARSH)<.02,
  "Back to legend restores the list and preserves the selected landing")
 map._resize_popup()
 await process_frame
 var marsh: Vector2 = Wetlands.MARSH
 map._aim(marsh)
 _check("Woodland Marsh" in map.aim_label.text, "The cursor names the marsh using its gameplay habitat")
 _check(view.landmarks.size()==3 and view.landmarks.get(Landforms.FIRE_TOWER_TRAIL)=="Adirondack Fire Tower"
  and view.landmark_at(view.map_pixel(Wetlands.REED_BED))==null,
  "The map pins the three landmarks and identifies the reed bed by its habitat color")
 if overlay != null:
  var bitmap := overlay.get_image()
  if bitmap != null:
   var area: Rect2 = game.woodland.travel_bounds
   var pixel := Vector2i((marsh - area.position) / area.size * Vector2(bitmap.get_size()))
   var fill := bitmap.get_pixelv(pixel)
   var marsh_color: Color = map.HabitatOverlay.color_for(&"woodland_marsh")
   _check(fill.a>.72 and absf(fill.g-marsh_color.g)<.01 and absf(fill.r-marsh_color.r)<.01,
    "The marsh fill stays legible over the aerial view")
   var outline := false
   for delta in range(1, 16):
    var color := bitmap.get_pixelv(pixel + Vector2i(delta, 0))
    if color.a>.94 and color.r>fill.r+.12:
     outline = true
     break
   _check(outline, "The marsh has a distinct outline at its boundary")
   var reed_pixel := Vector2i((Wetlands.REED_BED-area.position)/area.size*Vector2(bitmap.get_size()))
   var reed: Color = bitmap.get_pixelv(reed_pixel)
   var reed_color: Color = map.HabitatOverlay.color_for(map.HabitatOverlay.REED_BED)
   _check(absf(reed.g-reed_color.g)<.06 and reed.r>reed_color.r-.02,
    "The reed patch uses its own legend color on the habitat layer")
  else:
   _check(false, "Godot provides the habitat texture pixels for inspection")

func _check_wetland_stops() -> void:
 const Wetlands = WoodlandWorld.WoodlandWetlands
 var map = game.place_map
 var world: WoodlandWorld = game.woodland
 var wetland_nodes := world.get_node("WoodlandExpansion/WoodlandWetlands")
 var beds: Dictionary = wetland_nodes.planting_layout()[&"DenseReedBed"]
 await _key(KEY_U)
 var start := _at(game)
 await _click_legend("Woodland Marsh")
 _check(map.target_selected and map.visible and start.distance_to(_at(game)) < .05,
  "Choosing Woodland Marsh in the legend previews its landing")
 await _click_jump()
 await _wait_for_jump()
 _check(not map.visible and _at(game).distance_to(Wetlands.MARSH) < .8
  and world.wildlife_habitats.region_at(_at(game)) == &"woodland_marsh",
  "Confirming Woodland Marsh lands in the open marsh")

 await _key(KEY_U)
 await _key(KEY_TAB)
 await _key(KEY_TAB)
 _check(map.wetland_index==1 and map.target.distance_to(Wetlands.REED_LOOKOUT) < .01,
  "Tab selects the named reed-bed stop and aims the map")
 await _key(KEY_ENTER)
 await _wait_for_jump()
 for frame in 8:
  await process_frame
 var toward_reeds := Wetlands.REED_BED - _at(game)
 _check(not map.visible and _at(game).distance_to(Wetlands.REED_LOOKOUT) < .55
  and not is_finite(world.water_level_at(_at(game).x, _at(game).y))
  and absf(angle_difference(game.pilot.heading, atan2(toward_reeds.x,toward_reeds.y))) < .04,
  "The reed-bed jump lands on the dry overlook facing the reeds")
 var in_view := 0
 var stem_count := 0
 for species: StringName in beds:
  for stem: Transform3D in beds[species]:
   stem_count += 1
   if game.camera_rig.is_position_in_frustum(wetland_nodes.to_global(stem.origin) + Vector3.UP * .45):
    in_view += 1
 _check(stem_count >= 49 and in_view >= 30,
  "The overhead camera frames %d of %d reed plants from the overlook" % [in_view, stem_count])

 await _key(KEY_U)
 await _pad(JOY_BUTTON_LEFT_SHOULDER)
 _check(map.wetland_index==2 and map.target.distance_to(Wetlands.SWAMP) < .01,
  "The left bumper selects the last waypoint from the start")
 await _pad(JOY_BUTTON_RIGHT_SHOULDER)
 _check(map.wetland_index==0, "The right bumper wraps to the first wetland")
 await _pad(JOY_BUTTON_LEFT_SHOULDER)
 await _pad(JOY_BUTTON_A)
 await _wait_for_jump()
 _check(not map.visible and _at(game).distance_to(Wetlands.SWAMP) < .8
  and world.wildlife_habitats.region_at(_at(game)) == &"maple_swamp",
  "The gamepad jumps directly to Maple Swamp")

 await _key(KEY_U)
 await _click_legend("Dense Reed Bed")
 _check(map.visible and map.target_selected and map.target.distance_to(Wetlands.REED_LOOKOUT) < .02,
  "The Dense Reed Bed legend entry selects its overlook")
 await _click_spot(Wetlands.REED_BED)
 _check(map.target.distance_to(Wetlands.REED_LOOKOUT)<.02,"Clicking the small reed patch selects the dry overlook")
 await _click_jump()
 await _wait_for_jump()
 _check(not map.visible and _at(game).distance_to(Wetlands.REED_LOOKOUT) < .55,
  "Confirming the reed-bed landing jumps to its overlook")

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
 var legend_names := _legend_names(map.legend)
 _check(legend_names.has_all(["Vernal Pond","Woodland Lake","Lake Ontario Shore"]),
  "The legend names the three water features separately")
 var falls_pin := WoodlandWorld.WoodlandExpansion.Gorge.FALLS_OVERLOOK
 _check(map.large_map.landmarks.get(falls_pin)=="Gorge Falls" and legend_names.has("Gorge Falls"),
  "Gorge Falls has a landmark pin and a name in the legend")
 var initial_names: Array = map.habitat_overlay.habitat_ids.map(func(id: StringName) -> String: return map.HabitatOverlay.title_for(id))
 _check(legend_names.has_all(initial_names),
  "Every habitat is named in the legend on the first open")
 var start := _at(game)
 await _key(KEY_ENTER)
 _check(map.visible and map.jump_button.disabled and start.distance_to(_at(game)) < .05,
  "Opening the map does not queue a jump")
 await _check_habitat_map()
 var marker: Vector2 = map.large_map.point
 _check(marker.distance_to(_at(game)) < .01, "The marker tracks the current frog")
 var dry := Vector2(8, 14)
 for candidate: Vector2 in [Vector2(8,14),Vector2(-9,14),Vector2(9,8),Vector2(-8,9),Vector2(-21,18),Vector2(8,32)]:
  if map.large_map.landmark_at(map.large_map.map_pixel(candidate)) == null:
   var landing := FrogPlacement.from_map(game.woodland, candidate, game.pilot.metrics.factor, [game.pilot.get_rid()])
   if not landing.is_empty():
    dry = candidate
    break
 var translated: Variant = map.large_map.position_on_map(map.large_map.map_pixel(dry))
 _check(translated is Vector2 and dry.distance_to(translated) < .01, "Map projection round trips the horizontal coordinates")
 var original := _at(game)
 await _click(map.large_map, Vector2(1, 1))
 _check(map.visible and _at(game).distance_to(original) < .08, "Clicking the border leaves the frog in place")
 var factor: float = game.pilot.metrics.factor
 var epoch: int = game.travel.map_epoch
 await _click_spot(dry)
 _check(map.visible and map.target_selected and not map.jump_button.disabled
  and map.target.distance_to(dry) < .03 and _at(game).distance_to(original) < .05,
  "A map click previews the exact selected ground without moving the frog")
 await _click_jump()
 await _wait_for_jump()
 _check(not map.visible and _at(game).distance_to(dry) < 1.75 and not game.pilot.paused,
  "Jump here lands on the selected clear ground and closes the map")
 _check(game.travel.map_epoch == epoch and is_equal_approx(game.pilot.metrics.factor, factor),
  "A local map jump preserves the place and the current size")

 await _key(KEY_U)
 var before: Vector2 = map.large_map.map_pixel(map.target)
 await _key(KEY_LEFT)
 _check(map.visible and map.large_map.map_pixel(map.target).x < before.x,
  "U opens the map and the left arrow moves the cursor left on screen")
 await _key(KEY_ESCAPE)
 _check(not map.visible and not game.pilot.paused, "Escape closes the map and restores movement")
 await _key(KEY_U)
 await _click_spot(Vector2.ZERO)
 await _key(KEY_ENTER)
 await _wait_for_jump()
 for frame in 15:
  await physics_frame
 _check(not map.visible and _at(game).length() < .75 and game.pilot.mode == "SWIM",
  "A jump to the pond lands at the water surface and enters swimming")

 await _check_wetland_stops()

 if await _visit("echo_valley"):
  await _key(KEY_U)
  _check(map.large_map.landmarks.is_empty() and not map.legend_panel.visible and not map.details.visible and map.legend.item_count==0
   and map.large_map.habitat_layer == null and map.large_map.trails.is_empty(),
   "Woodland legend, habitats and trails are cleared on other destinations")
  var cup := Vector2(Lookout.CUP_POSITION.x, Lookout.CUP_POSITION.z)
  await _click_spot(cup)
  await _key(KEY_ENTER)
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
  await _key(KEY_ENTER)
  await physics_frame
  _check(map.pending and _at(game).distance_to(original) < .2, "A streamed jump waits for collision before moving")
  await _key(KEY_ESCAPE)
  city.set_process(true)
  await physics_frame
  _check(not map.visible and not map.pending and _at(game).distance_to(original) < .2,
   "Cancelling a pending tile load leaves the frog at its original position")
  await _key(KEY_U)
  await _click_spot(far)
  await _key(KEY_ENTER)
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
    await _click_jump()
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
