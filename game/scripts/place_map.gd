extends CanvasLayer

const View = preload("res://scripts/place_map_view.gd")
const Wetlands = WoodlandWorld.WoodlandWetlands
const Expansion = WoodlandWorld.WoodlandExpansion
const Landforms = WoodlandWorld.WoodlandLandforms
const HabitatOverlay = preload("res://scripts/woodland_map_overlay.gd")
const MAP_KEY := KEY_U
const CAPTURE_SIZE := 704
const LOAD_TIMEOUT := 60000
const WOODLAND_MINIMAP_SPAN := 112.0
const WOODLAND_LANDMARKS := {
 Vector2.ZERO:"Vernal Pond",
 Expansion.OAK_POINT+Vector2(2.6,0):"Great Oak",
 Wetlands.MARSH:"Woodland Marsh",
 Wetlands.REED_BED:"Dense Reed Bed",
 Wetlands.SWAMP:"Maple Swamp",
 Wetlands.Bog.CENTER:"Sphagnum Bog",
 Vector2(26.7,-6.8):"Woodland Creek",
 Expansion.LAKE_CENTER:"Woodland Lake",
 Landforms.OVERLOOK:"Ridge Overlook",
 Landforms.BARRIER_BEACH:"Barrier Beach",
 Landforms.BAY_CENTER:"Barrier Bay",
 Vector2(154,-92):"Lake Ontario",
}
const WETLAND_STOPS := [
 {"name":"Woodland Marsh", "landing":Wetlands.MARSH, "look":Wetlands.CHANNEL},
 {"name":"Dense Reed Bed", "landing":Wetlands.REED_LOOKOUT, "look":Wetlands.REED_BED},
 {"name":"Maple Swamp", "landing":Wetlands.SWAMP, "look":Vector2(14.66,-33.83)},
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
var nearby_view := false
var panel: PanelContainer
var title: Label
var instructions: Label
var aim_label: Label
var legend_title: Label
var zoom_button: Button
var jump_button: Button
var legend: VBoxContainer
var legend_rows: VBoxContainer
var habitat_overlay: HabitatOverlay
var wetland_row: HBoxContainer
var wetland_buttons: Array[Button] = []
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
 zoom_button = Button.new()
 zoom_button.custom_minimum_size = Vector2(115,34)
 zoom_button.focus_mode = Control.FOCUS_NONE
 zoom_button.pressed.connect(_toggle_zoom)
 header.add_child(zoom_button)
 zoom_button.hide()
 var back := Button.new()
 back.text = "Close"
 back.custom_minimum_size = Vector2(86, 34)
 back.focus_mode = Control.FOCUS_NONE
 back.pressed.connect(close)
 header.add_child(back)
 wetland_row = HBoxContainer.new()
 wetland_row.hide()
 layout.add_child(wetland_row)
 for index in WETLAND_STOPS.size():
  var button := Button.new()
  button.text = WETLAND_STOPS[index].name
  button.focus_mode = Control.FOCUS_NONE
  button.toggle_mode = true
  button.custom_minimum_size.y = 34
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
  button.pressed.connect(_visit_wetland.bind(index))
  wetland_row.add_child(button)
  wetland_buttons.append(button)
 var body := HBoxContainer.new()
 body.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_theme_constant_override("separation", 12)
 layout.add_child(body)
 large_map = View.new()
 large_map.name = "DestinationMap"
 large_map.expanded = true
 large_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 large_map.gui_input.connect(_map_gui)
 body.add_child(large_map)
 _build_legend(body)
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

func _build_legend(parent: Control) -> void:
 legend = VBoxContainer.new()
 legend.custom_minimum_size.x = 198
 legend.add_theme_constant_override("separation", 7)
 parent.add_child(legend)
 legend_title = game.hud.label("Habitats", 17, Color("#f0d698"))
 legend.add_child(legend_title)
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 legend.add_child(scroll)
 legend_rows = VBoxContainer.new()
 legend_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 legend_rows.add_theme_constant_override("separation", 5)
 scroll.add_child(legend_rows)
 legend.hide()

func _set_legend() -> void:
 legend.visible = habitat_overlay != null
 zoom_button.visible = legend.visible
 for row in legend_rows.get_children():
  legend_rows.remove_child(row)
  row.queue_free()
 if habitat_overlay == null:
  return
 for id in habitat_overlay.habitat_ids:
  var row := HBoxContainer.new()
  row.name = id
  row.add_theme_constant_override("separation", 7)
  legend_rows.add_child(row)
  var chip := ColorRect.new()
  chip.color = HabitatOverlay.color_for(id)
  chip.custom_minimum_size = Vector2(11,11)
  chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
  row.add_child(chip)
  var name := HabitatOverlay.title_for(id)
  var label = game.hud.label(name, 13, Color("#e2ecdc"))
  label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
  label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  label.tooltip_text = name
  row.add_child(label)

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
 thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
 thumbnail.size_flags_vertical = Control.SIZE_EXPAND_FILL
 layout.add_child(thumbnail)
 minimaps.append({"button":mini, "view":thumbnail, "slot":slot, "caption":caption})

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
 var frame := get_viewport().get_visible_rect().size
 var height := minf(690, frame.y - 36)
 var aspect := 1.0
 if is_instance_valid(world):
  aspect = world.travel_bounds.size.x / world.travel_bounds.size.y
 var key_width := legend.custom_minimum_size.x + 12.0 if legend.visible else 0.0
 var width := minf(frame.x - 36, clampf((height - 114) * aspect + 48, 480, 920) + key_width)
 panel.offset_left = -width * .5
 panel.offset_right = width * .5
 panel.offset_top = -height * .5
 panel.offset_bottom = height * .5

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
 wetland_row.visible = game.travel.current_id == "home_woodland_pond" and world.wildlife_habitats != null
 large_map.set_landmarks(WOODLAND_LANDMARKS if wetland_row.visible else {})
 habitat_overlay = HabitatOverlay.new(world.wildlife_habitats, world.travel_bounds) if wetland_row.visible else null
 _set_legend()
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
  habitat_overlay.build_slice(world.wildlife_habitats)
  legend_title.text = "Habitats" if habitat_overlay.texture != null else "Drawing habitats…"
 for index in range(minimaps.size() - 1, -1, -1):
  var entry := minimaps[index]
  if not is_instance_valid(entry.button) or not is_instance_valid(entry.slot):
   minimaps.remove_at(index)
  elif entry.button.is_visible_in_tree():
   _set_view(entry.view, entry.slot)
   _set_minimap_caption(entry.caption, entry.slot)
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
 var span := WOODLAND_MINIMAP_SPAN if habitat_overlay != null and (not view.expanded or nearby_view) else 0.0
 view.atlas = habitat_overlay if overlay != null and view.expanded else null
 view.set_view(world.travel_bounds, scenery, _actor_point(slot), slot.pilot.heading, overlay, span)

func _set_minimap_caption(caption: Label, slot: Node3D) -> void:
 var id: StringName = slot.hud.habitat_id if habitat_overlay != null else &""
 var name := HabitatOverlay.title_for(id) if not id.is_empty() else "Map"
 var text := name + (" · U" if slot == game else "")
 if caption.text != text:
  caption.text = text
  caption.add_theme_color_override("font_color", HabitatOverlay.color_for(id))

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
 title.text = str(game.travel.place(game.travel.current_id).name)
 nearby_view = habitat_overlay != null
 var here := _actor_point(slot)
 large_map.center_on(here)
 _set_view(large_map, slot)
 _aim(here, -1, "", false)
 _refresh_zoom_label()
 show()
 if capture_view != null:
  _capture()

func close() -> void:
 if not visible:
  return
 jump_token += 1
 pending = false
 hide()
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

func _refresh_zoom_label() -> void:
 zoom_button.text = "Whole map" if nearby_view else "Nearby view"

func _toggle_zoom() -> void:
 if pending or habitat_overlay == null or not is_instance_valid(owner_slot):
  return
 nearby_view = not nearby_view
 if nearby_view:
  large_map.center_on(target if target_selected else _actor_point(owner_slot))
 _set_view(large_map, owner_slot)
 _refresh_zoom_label()

func _aim(next: Vector2, stop := -1, landmark := "", selected := true) -> void:
 wetland_index = stop
 target_selected = selected
 for index in wetland_buttons.size():
  wetland_buttons[index].set_pressed_no_signal(index == stop)
 var interior := world.travel_bounds.grow(-.001)
 target = next.clamp(interior.position, interior.end)
 if nearby_view and not large_map.visible_bounds().has_point(target):
  large_map.center_on(target)
 large_map.set_target(target if selected else null)
 var restriction := _restriction()
 jump_button.disabled = not selected or not restriction.is_empty()
 if not selected:
  aim_label.text = "Select a landing spot"
 else:
  var description: String = WETLAND_STOPS[stop].name if stop >= 0 else landmark
  if habitat_overlay != null:
   var habitat := HabitatOverlay.title_for(world.wildlife_habitats.region_at(target))
   if description.is_empty() or description == habitat:
    description = habitat
   else:
    description += " · " + habitat
  aim_label.text = "%s · %d m away" % [
   "Selected point" if description.is_empty() else description, roundi(_actor_point(owner_slot).distance_to(target))]
 instructions.text = restriction
 if instructions.text.is_empty():
  instructions.text = "Click a spot or use the arrows / D-pad to select. Enter / A confirms the jump."
  if habitat_overlay != null:
   instructions.text += "\nZ / Y changes map scale. Tab / LB / RB selects a wetland."

func _confirm_jump() -> void:
 if target_selected:
  _jump(target)

func _cycle_wetlands(direction: int) -> void:
 if pending or not wetland_row.visible:
  return
 var index := wetland_index + direction
 if wetland_index < 0:
  index = 0 if direction > 0 else WETLAND_STOPS.size() - 1
 index = posmod(index, WETLAND_STOPS.size())
 _aim(WETLAND_STOPS[index].landing, index)

func _visit_wetland(index: int) -> void:
 if pending or not wetland_row.visible:
  wetland_buttons[index].set_pressed_no_signal(index == wetland_index)
  return
 _aim(WETLAND_STOPS[index].landing, index)

func _move_target(direction: Vector2) -> void:
 if pending:
  return
 var extent := large_map.visible_bounds().size
 var step := minf(extent.x, extent.y) * .025
 _aim(target + direction * step)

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
   KEY_Z:
    if not event.echo and is_instance_valid(owner_slot) and owner_slot.controls.keyboard_enabled:
     _toggle_zoom()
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
  elif event.button_index == JOY_BUTTON_Y:
   _toggle_zoom()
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
  var label := large_map.place_title(pin)
  for index in WETLAND_STOPS.size():
   if WETLAND_STOPS[index].name == label:
    _aim(WETLAND_STOPS[index].landing, index)
    return
  _aim(pin, -1, label)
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
