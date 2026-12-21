extends CanvasLayer

const View = preload("res://scripts/place_map_view.gd")
const Wetlands = WoodlandWorld.WoodlandWetlands
const Expansion = WoodlandWorld.WoodlandExpansion
const Trails = Expansion.Trails
const HabitatOverlay = preload("res://scripts/woodland_map_overlay.gd")
const HabitatDetails = preload("res://scripts/place_map_habitat_details.gd")
const MAP_KEY := KEY_U
const CAPTURE_SIZE := 704
const LOAD_TIMEOUT := 60000
const LEGEND_WIDTH := 232.0
const WOODLAND_LANDMARKS := {
 Expansion.OAK_POINT+Vector2(2.6,0):"Great Oak",
 Expansion.Gorge.FALLS_OVERLOOK:"Gorge Falls",
 WoodlandWorld.WoodlandLandforms.FIRE_TOWER_TRAIL:"Adirondack Fire Tower",
}
const LANDMARK_PROFILES := {"Great Oak":&"great_oak","Gorge Falls":&"gorge_falls","Adirondack Fire Tower":&"adirondack_fire_tower"}
const WETLAND_STOPS := [
 {"id":&"woodland_marsh", "landing":Wetlands.MARSH, "look":Wetlands.CHANNEL},
 {"id":HabitatOverlay.REED_BED, "landing":Wetlands.REED_LOOKOUT, "look":Wetlands.REED_BED},
 {"id":&"maple_swamp", "landing":Wetlands.SWAMP, "look":Vector2(14.66,-33.83)},
]
const DIRECTIONS := {
 KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN
}
const PAD_DIRECTIONS := {
 JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT,
 JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN
}

var game: Node3D
var owner_slot: Node3D
var world: WoodlandWorld
var large_map: View
var minimaps: Array[Dictionary] = []
var was_paused := false
var pending := false
var jump_token := 0
var target := Vector2.ZERO
var target_selected := false
var panel: PanelContainer
var title: Label
var instructions: Label
var aim_label: Label
var jump_button: Button
var legend_panel: PanelContainer
var legend: ItemList
var details: HabitatDetails
var inspected: Variant
var wide_details := false
var map_routes: Array = []
var habitat_overlay: HabitatOverlay
var wetland_index := -1
var capture_view: SubViewport
var capture_camera: Camera3D
var capture_token := 0
var scenery: Texture2D

func _ready() -> void:
 layer = 22
 _build_popup()
 make_minimap(game, game.hud)
 game.travel.changed.connect(_travel_changed)
 get_viewport().size_changed.connect(_resize_popup)
 if DisplayServer.get_name() != "headless":
  _build_capture()
 hide()

func _build_popup() -> void:
 var dim := ColorRect.new()
 dim.color = Color("#091713de")
 add_child(dim)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel = PanelContainer.new()
 panel.add_theme_stylebox_override("panel", _style(Color("#152824"), true))
 add_child(panel)
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation", 9)
 panel.add_child(layout)
 var header := HBoxContainer.new()
 layout.add_child(header)
 title = game.hud.label("", 25, Color("#f0d698"))
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 header.add_child(title)
 var back := Button.new()
 back.text = "Close"
 back.custom_minimum_size = Vector2(86, 34)
 back.focus_mode = Control.FOCUS_NONE
 back.pressed.connect(close)
 header.add_child(back)
 var body := HBoxContainer.new()
 body.add_theme_constant_override("separation", 12)
 body.size_flags_vertical = Control.SIZE_EXPAND_FILL
 layout.add_child(body)
 large_map = View.new()
 large_map.name = "DestinationMap"
 large_map.expanded = true
 large_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 large_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
 large_map.gui_input.connect(_map_gui)
 body.add_child(large_map)
 _build_legend(body)
 details = HabitatDetails.new()
 details.back_requested.connect(_inspect.bind(null))
 body.add_child(details)
 var landing := HBoxContainer.new()
 landing.add_theme_constant_override("separation", 10)
 layout.add_child(landing)
 aim_label = game.hud.label("", 16, Color("#f0d698"))
 aim_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 aim_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 landing.add_child(aim_label)
 jump_button = Button.new()
 jump_button.text = "Jump here"
 jump_button.custom_minimum_size = Vector2(128,36)
 jump_button.focus_mode = Control.FOCUS_NONE
 jump_button.add_theme_stylebox_override("normal", _style(Color("#f4c775"),false))
 jump_button.add_theme_stylebox_override("hover", _style(Color("#ffdd9b"),false))
 jump_button.add_theme_stylebox_override("pressed", _style(Color("#d4a555"),false))
 for state in ["font_color","font_hover_color","font_pressed_color"]:
  jump_button.add_theme_color_override(state, Color("#211c14"))
 jump_button.pressed.connect(_confirm_jump)
 landing.add_child(jump_button)
 instructions = game.hud.label("", 15, Color("#dce8d9"))
 instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 instructions.custom_minimum_size.y = 40
 layout.add_child(instructions)
 _resize_popup()

func _build_legend(body: HBoxContainer) -> void:
 legend_panel = PanelContainer.new()
 legend_panel.name = "MapLegend"
 legend_panel.hide()
 var background := _style(Color("#10211d"), false)
 background.border_color = Color("#35564b")
 background.set_content_margin_all(8)
 legend_panel.add_theme_stylebox_override("panel", background)
 body.add_child(legend_panel)
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation", 4)
 legend_panel.add_child(layout)
 layout.add_child(game.hud.label("Legend", 17, Color("#f0d698")))
 legend = ItemList.new()
 legend.focus_mode = Control.FOCUS_NONE
 legend.allow_reselect = true
 legend.size_flags_vertical = Control.SIZE_EXPAND_FILL
 legend.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
 legend.add_theme_font_size_override("font_size", 13)
 legend.add_theme_constant_override("h_separation", 8)
 legend.add_theme_constant_override("v_separation", 1)
 legend.item_clicked.connect(_legend_clicked)
 layout.add_child(legend)

func _populate_legend() -> void:
 legend.clear()
 if habitat_overlay == null:
  return
 for id: StringName in habitat_overlay.habitat_ids:
  var item := legend.add_item(HabitatOverlay.title_for(id), _legend_swatch(HabitatOverlay.color_for(id)))
  legend.set_item_metadata(item, id)
 for point: Vector2 in WOODLAND_LANDMARKS:
  var item := legend.add_item(WOODLAND_LANDMARKS[point], _legend_swatch(View.PIN_COLOR, "pin"))
  legend.set_item_metadata(item, point)
 legend.add_item("Signed trail", _legend_swatch(View.TRAIL_COLOR, "trail"), false)

func _legend_swatch(color: Color, symbol := "area") -> ImageTexture:
 var swatch := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
 if symbol=="trail":
  swatch.fill_rect(Rect2i(1, 7, 14, 2), color)
 elif symbol=="pin":
  for y in range(4, 12):
   for x in range(4, 12):
    if Vector2(x,y).distance_squared_to(Vector2(7.5,7.5))<=12.5:
     swatch.set_pixel(x, y, color)
 else:
  swatch.fill_rect(Rect2i(1, 1, 14, 14), color.lightened(.30))
  swatch.fill_rect(Rect2i(2, 2, 12, 12), color)
 return ImageTexture.create_from_image(swatch)

func make_minimap(slot: Node3D, parent: Node, split := false) -> void:
 var mini := Button.new()
 mini.name = "OpenDestinationMap"
 mini.focus_mode = Control.FOCUS_NONE
 mini.tooltip_text = "Open the map of this destination"
 mini.add_theme_stylebox_override("normal", _style(Color("#122622"), false))
 mini.add_theme_stylebox_override("hover", _style(Color("#214138"), false))
 mini.add_theme_stylebox_override("pressed", _style(Color("#19352f"), false))
 parent.add_child(mini)
 mini.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 mini.offset_right = -18 if split else -22
 mini.offset_bottom = -12 if split else -45
 mini.offset_left = mini.offset_right - (132 if split else 184)
 mini.offset_top = mini.offset_bottom - (110 if split else 148)
 mini.pressed.connect(open.bind(slot))
 var layout := VBoxContainer.new()
 layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
 layout.add_theme_constant_override("separation", 2)
 mini.add_child(layout)
 layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 layout.offset_left = 6
 layout.offset_right = -6
 layout.offset_top = 3
 layout.offset_bottom = -5
 var caption := Label.new()
 caption.text = "Map · U" if slot == game else "Map"
 caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
 caption.add_theme_font_size_override("font_size", 14)
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 layout.add_child(caption)
 var thumbnail := View.new()
 thumbnail.set_trails(map_routes)
 thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
 thumbnail.size_flags_vertical = Control.SIZE_EXPAND_FILL
 layout.add_child(thumbnail)
 minimaps.append({"button":mini, "view":thumbnail, "slot":slot})

func _style(color: Color, large: bool) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = color
 style.border_color = Color("#638378")
 style.set_border_width_all(1)
 style.set_corner_radius_all(14 if large else 9)
 style.content_margin_left = 16 if large else 0
 style.content_margin_right = style.content_margin_left
 style.content_margin_top = 12 if large else 0
 style.content_margin_bottom = style.content_margin_top
 return style

func _resize_popup() -> void:
 _layout_popup(get_viewport().get_visible_rect().size)

func _layout_popup(frame: Vector2) -> void:
 var height := minf(690, frame.y - 36)
 var aspect := 1.0
 if is_instance_valid(world):
  aspect = world.travel_bounds.size.x / world.travel_bounds.size.y
 var woodland := habitat_overlay != null
 wide_details = woodland and frame.x>=1100.0
 var key_width := clampf(frame.x*.37,150.0,LEGEND_WIDTH) if woodland else 0.0
 var info_width := 282.0 if wide_details else key_width
 legend_panel.custom_minimum_size.x = key_width
 details.custom_minimum_size.x = info_width
 _sync_side_panels()
 # At compact sizes the profile and key share a column of the same width.
 var side_width := key_width + info_width + 12.0 if wide_details else key_width
 var width := minf(frame.x - 36, clampf((height - 114) * aspect + 48, 480, 920) + side_width)
 panel.offset_left = -width * .5
 panel.offset_right = width * .5
 panel.offset_top = -height * .5
 panel.offset_bottom = height * .5

func _sync_side_panels() -> void:
 var woodland := habitat_overlay != null
 legend_panel.visible = woodland and (wide_details or inspected==null)
 details.visible = woodland and (wide_details or inspected!=null)
 details.back_button.visible = details.visible and not wide_details

func _build_capture() -> void:
 # A single still is shared by the HUD and the popup. It does not render during play.
 capture_view = SubViewport.new()
 capture_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
 capture_view.gui_disable_input = true
 add_child(capture_view)
 capture_camera = Camera3D.new()
 capture_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 capture_camera.rotation.x = -PI / 2.0
 var lighting := Environment.new()
 lighting.background_mode = Environment.BG_COLOR
 lighting.background_color = Color("#0d201f")
 lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 lighting.ambient_light_color = Color("#f2f4e7")
 lighting.ambient_light_energy = .68
 capture_camera.environment = lighting
 capture_view.add_child(capture_camera)
 capture_camera.make_current()

func _select_world() -> void:
 world = game.woodland
 var woodland: bool = game.travel.current_id == "home_woodland_pond" and world.wildlife_habitats != null
 habitat_overlay = HabitatOverlay.new(world.wildlife_habitats, world.travel_bounds) if woodland else null
 large_map.set_landmarks(WOODLAND_LANDMARKS if woodland else {})
 _populate_legend()
 _inspect(null)
 _resize_popup()
 map_routes = Trails.routes() if habitat_overlay != null else []
 large_map.set_trails(map_routes)
 for entry in minimaps:
  if is_instance_valid(entry.view):
   entry.view.set_trails(map_routes)
 scenery = null
 if capture_view == null:
  scenery = _fallback_map()
 else:
  _capture()

func _capture() -> void:
 capture_token += 1
 var ticket := capture_token
 await get_tree().process_frame
 if ticket != capture_token or not is_instance_valid(world) or world != game.woodland:
  return
 var bounds: Rect2 = world.travel_bounds
 var center := bounds.get_center()
 var pixels := CAPTURE_SIZE * bounds.size / maxf(bounds.size.x, bounds.size.y)
 capture_view.size = Vector2i(pixels.round().max(Vector2.ONE * 4.0))
 capture_view.world_3d = world.get_world_3d()
 var altitude := maxf(world.surface_top, world.flight_ceiling) + 8.0
 capture_camera.position = Vector3(center.x, altitude, center.y)
 capture_camera.far = altitude - world.surface_bottom + 20.0
 capture_camera.size = bounds.size.y
 capture_view.render_target_update_mode = SubViewport.UPDATE_ONCE
 await RenderingServer.frame_post_draw
 if ticket == capture_token:
  scenery = capture_view.get_texture()

func _fallback_map() -> ImageTexture:
 var bounds: Rect2 = world.travel_bounds
 var image := Image.create_empty(80, 80, false, Image.FORMAT_RGB8)
 for y in image.get_height():
  for x in image.get_width():
   var point := bounds.position + (Vector2(x, y) + Vector2.ONE * .5) / Vector2(80, 80) * bounds.size
   var color := Color("#516954")
   if world is TiledMeshWorld:
    color = Color("#5c766d") if world.has_map_coverage(point) else Color("#172825")
   elif is_finite(world.water_level_at(point.x, point.y)):
    color = Color("#377389")
   image.set_pixel(x, y, color)
 return ImageTexture.create_from_image(image)

func _process(_delta: float) -> void:
 if not is_instance_valid(world) or world != game.woodland:
  _select_world()
 if habitat_overlay != null and habitat_overlay.texture == null:
  habitat_overlay.build_slice(world.wildlife_habitats,6500 if visible else 3000)
  if visible and habitat_overlay.texture != null:
   _refresh_title()
 for index in range(minimaps.size() - 1, -1, -1):
  var entry := minimaps[index]
  if not is_instance_valid(entry.button) or not is_instance_valid(entry.slot):
   minimaps.remove_at(index)
  elif entry.button.is_visible_in_tree():
   _set_view(entry.view, entry.slot)
 if visible:
  if not is_instance_valid(owner_slot):
   close()
  else:
   _set_view(large_map, owner_slot)

func _actor_point(slot: Node3D) -> Vector2:
 var actor: Node3D = slot.rides.body if slot.rides.active() else slot.pilot
 var position := actor.global_position
 return Vector2(position.x, position.z)

func _set_view(view: View, slot: Node3D) -> void:
 var overlay: Texture2D = habitat_overlay.texture if habitat_overlay != null else null
 view.shoreline_north = habitat_overlay != null
 view.set_view(world.travel_bounds, scenery, _actor_point(slot), slot.pilot.heading, overlay)

func open(slot: Node3D) -> void:
 if visible or not is_instance_valid(slot) or game.quitting or game.travel.busy or game.party == null:
  return
 if game.game_menu.visible or game.player_menu.visible or game.travel_menu.visible or game.party.menu.visible:
  return
 if game.character_picker.visible or game.activities.editor_open() or game.field_guide_popup.visible:
  return
 if world != game.woodland:
  _select_world()
 owner_slot = slot
 was_paused = slot.pilot.paused
 slot.pilot.paused = true
 slot.controls.neutralize()
 _resize_popup()
 _refresh_title()
 var here := _actor_point(slot)
 _set_view(large_map, slot)
 _aim(here, -1, "", false)
 show()
 if capture_view != null:
  _capture()

func close() -> void:
 if not visible:
  return
 jump_token += 1
 pending = false
 hide()
 _inspect(null)
 if is_instance_valid(owner_slot):
  owner_slot.pilot.paused = was_paused
  owner_slot.controls.neutralize()
 owner_slot = null

func locks(slot: Node3D) -> bool:
 return visible and owner_slot == slot

func _travel_changed() -> void:
 if game.travel.busy or world != game.woodland:
  close()

func _restriction() -> String:
 if game.party.lan.is_client():
  return "The host can jump on this map."
 if not game.activities.allows_map_jump():
  return "Finish or leave the activity before jumping."
 return ""

func _refresh_title() -> void:
 var name := str(game.travel.place(game.travel.current_id).name)
 title.text = name + (" · Drawing habitat boundaries…" if habitat_overlay != null and habitat_overlay.texture == null else "")

func _aim(next: Vector2, stop := -1, landmark := "", selected := true, inspect := false) -> void:
 wetland_index = stop
 target_selected = selected
 var interior := world.travel_bounds.grow(-.001)
 target = next.clamp(interior.position, interior.end)
 large_map.set_target(target if selected else null)
 legend.deselect_all()
 var restriction := _restriction()
 jump_button.disabled = not selected or not restriction.is_empty()
 if not selected:
  aim_label.text = "Select a landing spot"
 else:
  var description := landmark
  if habitat_overlay != null:
   var id: StringName = WETLAND_STOPS[stop].id if stop>=0 else HabitatOverlay.habitat_at(world.wildlife_habitats,target)
   if description.is_empty():
    description = HabitatOverlay.title_for(id)
   var key: Variant = next if next in WOODLAND_LANDMARKS else id
   if inspect or wide_details or inspected!=null:
    _inspect(key)
   for item in legend.item_count:
    if is_same(legend.get_item_metadata(item),key):
     legend.select(item)
     break
  aim_label.text = "%s · %d m away" % [
   "Selected point" if description.is_empty() else description, roundi(_actor_point(owner_slot).distance_to(target))]
 instructions.text = restriction
 if instructions.text.is_empty():
  instructions.text = "Click the map or use arrows / D-pad. Enter / A confirms the jump."
  if habitat_overlay != null:
   instructions.text = "Select a habitat in the legend. Arrows / D-pad aim. Enter / A jumps. Tab / LB / RB cycles wetlands."

func _inspect(key: Variant) -> void:
 if is_same(key,inspected):
  return
 inspected = key
 if key is Vector2:
  var heading: String = WOODLAND_LANDMARKS[key]
  details.set_profile(LANDMARK_PROFILES[heading],heading,View.PIN_COLOR)
 elif key is StringName:
  details.set_profile(key,HabitatOverlay.title_for(key),HabitatOverlay.color_for(key))
 else:
  details.set_profile(&"","Habitat details",Color("#f0d698"))
 _sync_side_panels()

func _confirm_jump() -> void:
 if target_selected:
  _jump(target)

func _cycle_wetlands(direction: int) -> void:
 if pending or habitat_overlay == null:
  return
 var index := wetland_index + direction
 if wetland_index < 0:
  index = 0 if direction > 0 else WETLAND_STOPS.size() - 1
 index = posmod(index, WETLAND_STOPS.size())
 _aim(WETLAND_STOPS[index].landing,index,"",true,true)

func _legend_clicked(item: int, _position: Vector2, mouse_button: int) -> void:
 if pending or habitat_overlay == null or mouse_button!=MOUSE_BUTTON_LEFT:
  return
 var key: Variant = legend.get_item_metadata(item)
 if key is Vector2:
  _aim(key,-1,WOODLAND_LANDMARKS[key],true,true)
 elif key is StringName:
  for index in WETLAND_STOPS.size():
   if WETLAND_STOPS[index].id==key:
    _aim(WETLAND_STOPS[index].landing,index,"",true,true)
    return
  var destination: Variant = habitat_overlay.anchors.find_key(key)
  if destination is Vector2:
   _aim(destination,-1,"",true,true)
  else:
   _aim(_actor_point(owner_slot),-1,"",false)
   _inspect(key)

func _move_target(direction: Vector2) -> void:
 if pending:
  return
 var extent := large_map.bounds.size
 var step := minf(extent.x, extent.y) * .025
 _aim(target + large_map.world_direction(direction) * step)

func _input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed:
  if not event.echo and event.physical_keycode == MAP_KEY:
   var was_open := visible
   if was_open: close()
   else: open(game)
   if was_open or visible:
    get_viewport().set_input_as_handled()
   return
  if not visible:
   return
  match event.physical_keycode:
   KEY_ESCAPE: close()
   KEY_TAB:
    if not event.echo and is_instance_valid(owner_slot) and owner_slot.controls.keyboard_enabled:
     _cycle_wetlands(-1 if event.shift_pressed else 1)
   KEY_ENTER, KEY_KP_ENTER:
    if not event.echo and is_instance_valid(owner_slot) and owner_slot.controls.keyboard_enabled:
     _confirm_jump()
   _:
    if DIRECTIONS.has(event.physical_keycode) and is_instance_valid(owner_slot) and owner_slot.controls.keyboard_enabled:
     _move_target(DIRECTIONS[event.physical_keycode])
  get_viewport().set_input_as_handled()
 elif visible and event is InputEventJoypadButton and event.pressed and is_instance_valid(owner_slot) and event.device == owner_slot.controls.device:
  if event.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
   close()
  elif event.button_index == JOY_BUTTON_A:
   _confirm_jump()
  elif event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
   _cycle_wetlands(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
  elif PAD_DIRECTIONS.has(event.button_index):
   _move_target(PAD_DIRECTIONS[event.button_index])
  get_viewport().set_input_as_handled()

func _map_gui(event: InputEvent) -> void:
 if pending or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
  return
 var point: Variant = large_map.position_on_map(event.position)
 if not point is Vector2:
  return
 large_map.accept_event()
 if event.pressed:
  return
 var pin: Variant = large_map.landmark_at(event.position)
 if pin is Vector2:
  _aim(pin, -1, large_map.landmarks[pin])
 elif habitat_overlay != null and Wetlands.reed_bed_contains(point):
  _aim(WETLAND_STOPS[1].landing, 1)
 else:
  _aim(point)

func _jump(point: Vector2) -> void:
 if pending or not visible or not is_instance_valid(owner_slot):
  return
 var restriction := _restriction()
 if not restriction.is_empty():
  instructions.text = restriction
  return
 if not game.activities.map_target_unlocked(point):
  instructions.text = "Restore the north footbridge to jump to Lantern Lookout."
  return
 var pilot: FrogPilot = owner_slot.pilot
 var position := Vector3(point.x, 0, point.y)
 var factor: float = pilot.metrics.factor
 if not FrogPlacement.within_bounds(world, position, factor):
  instructions.text = "Choose a point farther from the edge of the map."
  return
 if world is TiledMeshWorld and not world.has_map_coverage(point):
  instructions.text = "There is no mapped scenery here."
  return

 pending = true
 jump_button.disabled = true
 jump_token += 1
 var ticket := jump_token
 var radius := pilot.metrics.radius() + .08
 var deadline := Time.get_ticks_msec() + LOAD_TIMEOUT
 instructions.text = "Preparing the landing…"
 await get_tree().physics_frame
 while _jump_is_current(ticket) and not world.surface_ready(position, radius):
  instructions.text = "Loading terrain at that spot… Esc or B cancels."
  if world is TiledMeshWorld and world.surface_load_failed(position, radius):
   _jump_failed("This terrain could not load. Choose another spot.")
   return
  if Time.get_ticks_msec() > deadline:
   _jump_failed("Terrain is taking too long to load. Try another spot.")
   return
  await get_tree().physics_frame
 if not _jump_is_current(ticket):
  return
 var spot := _landing_near(point, pilot)
 if spot.is_empty():
  _jump_failed("No clear landing here. Choose another spot.")
  return
 var heading: float = pilot.heading
 if wetland_index >= 0:
  var facing: Vector2 = WETLAND_STOPS[wetland_index].look - Vector2(spot.position.x, spot.position.z)
  heading = atan2(facing.x, facing.y)
 owner_slot.rides.clear_for_travel()
 pilot.reset_position(spot.position)
 pilot.heading = heading
 owner_slot.camera_rig.initialized = false
 owner_slot.controls.resize_wait_for_release = true
 close()

func _jump_failed(message: String) -> void:
 pending = false
 jump_button.disabled = false
 instructions.text = message

func _jump_is_current(ticket: int) -> bool:
 return ticket == jump_token and visible and world == game.woodland and is_instance_valid(owner_slot) and not game.travel.busy

func _landing_near(point: Vector2, pilot: FrogPilot) -> Dictionary:
 var exclude: Array[RID] = [pilot.get_rid()]
 if owner_slot.rides.active():
  exclude.append(owner_slot.rides.body.get_rid())
 var spot := FrogPlacement.from_map(world, point, pilot.metrics.factor, exclude)
 if not spot.is_empty():
  return spot
 var step := maxf(.55, pilot.metrics.radius() + .18)
 for ring: float in [step, step * 2.0]:
  for index in 8:
   var nearby := point + Vector2.from_angle(TAU * index / 8.0) * ring
   if game.activities.map_target_unlocked(nearby):
    spot = FrogPlacement.from_map(world, nearby, pilot.metrics.factor, exclude)
    if not spot.is_empty():
     return spot
 return {}
