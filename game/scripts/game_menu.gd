extends CanvasLayer

signal action_chosen(slot: Node3D, action: String)

const MAIN := ["resume", "travel", "players", "next_frog", "next_camera", "rides", "field_guide", "place_map", "more", "controls"]
const TRAVEL := ["travel_menu", "travel_favorites", "travel_recent", "travel_activities", "travel_random", "travel_home"]
const TRAVEL_FILTERS := {
 "travel_menu":ExplorerTravelMenu.BrowseFilter.ALL,
 "travel_favorites":ExplorerTravelMenu.BrowseFilter.FAVORITES,
 "travel_recent":ExplorerTravelMenu.BrowseFilter.RECENT,
 "travel_activities":ExplorerTravelMenu.BrowseFilter.ACTIVITIES,
}
const RIDES := ["ride_balloon", "ride_car", "ride_exit", "toggle_trigger_mode", "reset_size"]
const MORE := ["species_labels", "speech_recordings", "reset", "mute", "multiplayer", "debug"]
const SPECIES_LABELS := ["species_labels_timed", "species_labels_always", "species_labels_off"]
const SPEECH_RECORDINGS := ["speech_recordings_off", "speech_recordings_on"]
const ACTIONS := {
 "resume":["Resume", "", ""],
 "controls":["Controls", "F1", ""],
 "players":["Players & saves", "P", ""],
 "field_guide":["Field Guide", "O", "Start → Field Guide"],
 "reveal_species":["Reveal nearby species labels", "F6", ""],
 "species_labels":["Species labels", "", ""],
 "speech_recordings":["Speech recordings", "", ""],
 "place_map":["Current map", "U / Click minimap", "Start → Current map"],
 "next_frog":["Characters", "Tab / Q", "LB"],
 "travel":["Travel", "", ""],
 "travel_menu":["Browse places", "N", "R3"],
 "travel_favorites":["Favorites", "", ""],
 "travel_recent":["Recent destinations", "", ""],
 "travel_activities":["Activities", "", ""],
 "next_camera":["Change camera", "C", "RB"],
 "rides":["Rides & size", "", ""],
 "more":["More actions", "", ""],
 "activity":["Open or restart activity", "F5", "A"],
 "ride_balloon":["Helium balloon", "1", "LT in ride mode"],
 "ride_car":["Convertible", "2", "RT in ride mode"],
 "ride_exit":["Land or dismount", "3", ""],
 "toggle_trigger_mode":["Switch size / ride triggers", "F3", "L3"],
 "reset_size":["Return to 1× size", "0", ""],
 "travel_random":["Random destination", "T", "Back"],
 "travel_home":["Return to Woodland Pond", "H", ""],
 "travel_cancel":["Cancel this trip", "Esc / T", "Start / Back"],
 "reset":["Recover here", "R", ""],
 "mute":["Mute sound", "M", ""],
 "multiplayer":["Multiplayer", "F4", ""],
 "debug":["Map coverage & input details", "F2", ""],
}
const GUIDE := {
 "Move and explore":[
  ["Move, steer, or climb", "WASD / Arrows", "Left stick / D-pad"],
  ["Strafe or circle a trunk", "J / L or Z / E", "Right stick left / right"],
  ["Swim depth or change altitude", "I / K or PgUp / PgDn", "Right stick up / down"],
  "next_frog", "next_camera", "field_guide", "reveal_species", "reset",
 ],
 "Play":[
  ["Jump, take off, or jump out of a ride", "Space / X", "X"],
  ["Feed or catch a fly", "F / Y", "Y"],
  ["Croak or react", "V", "A"],
  ["Silly motion or gesture", "G / B", "B"],
  "activity",
 ],
 "Rides and size":[
  ["Grow / shrink", "+ / −", "LT / RT in size mode"],
  "toggle_trigger_mode", "ride_balloon", "ride_car", "ride_exit", "reset_size",
 ],
 "Travel and menus":[
  "travel_menu", "travel_random", "travel_home", "travel_cancel", "place_map", "players",
  ["Open game menu", "Esc", "Start"],
  "controls", "multiplayer", "mute", "debug",
 ],
}
const PRACTICE := {
 "crossing":["Lily Pad Crossing", [
  ["Move along the dock", "WASD / Arrows", "Left stick / D-pad"],
  ["Hop", "Space / X", "X"], ["Replay word", "F / Y", "Y"], ["Back to the dock", "R", ""],
  ["Leave practice", "F5", "A"],
 ]],
 "forge":["Word Forge", [
  ["Walk over tiles", "WASD / Arrows", "Left stick / D-pad"],
  ["Replay word", "F / Y", "Y"], ["Undo tile", "B / G", "B"], ["Back to the start", "R", ""],
  ["Leave practice", "F5", "A"],
 ]],
 "story":["Story Trail", [
  ["Walk past posts", "WASD / Arrows", "Left stick / D-pad"],
  ["Hear story", "F / Y", "Y"], ["Hint", "B / G", "B"], ["Return to path", "R", ""],
  ["Leave practice", "F5", "A"],
 ]],
}
const GOLD := Color("#f1cf8a")
const MUTED := Color("#b4cec0")
const INK := Color("#e7eee3")
const PANEL_WIDTH := 740
const SCROLL_STEP := 46

var game: Node3D
var owner_slot: Node3D
var was_paused := false
var screen := ""
var direct_guide := false
var title: Label
var scroll: ScrollContainer
var rows: VBoxContainer
var guide_header: HBoxContainer
var back: Button
var footer: Label

func _ready() -> void:
 layer = 20
 hide()
 var dim := ColorRect.new()
 dim.color = Color("#071513c9")
 add_child(dim)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center := CenterContainer.new()
 add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var panel := PanelContainer.new()
 panel.custom_minimum_size.x = PANEL_WIDTH
 panel.add_theme_stylebox_override("panel", _surface("#162c27", "#658876", 24))
 center.add_child(panel)
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation", 12)
 panel.add_child(layout)
 var header := HBoxContainer.new()
 layout.add_child(header)
 title = _label(header, "", 29, GOLD)
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 back = Button.new()
 back.custom_minimum_size = Vector2(86, 38)
 back.pressed.connect(_back)
 header.add_child(back)
 _separator(layout)
 guide_header = HBoxContainer.new()
 layout.add_child(guide_header)
 _guide_columns(guide_header, ["Action", "Keyboard", "Gamepad"], GOLD)
 scroll = ScrollContainer.new()
 scroll.name = "MenuScroll"
 scroll.custom_minimum_size.y = 415
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus = true
 layout.add_child(scroll)
 rows = VBoxContainer.new()
 rows.name = "MenuRows"
 rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 rows.add_theme_constant_override("separation", 5)
 scroll.add_child(rows)
 _separator(layout)
 footer = _label(layout, "", 15, MUTED)

func open(slot: Node3D, guide_only: bool, travel_action := "") -> void:
 owner_slot = slot
 owner_slot.tree_exiting.connect(close, CONNECT_ONE_SHOT)
 was_paused = slot.pilot.paused
 slot.pilot.paused = true
 slot.controls.neutralize()
 direct_guide = guide_only
 show()
 if travel_action.is_empty():
  _show_screen("controls" if guide_only else "menu")
 else:
  _show_screen("travel", travel_action)

func close() -> void:
 hide()
 if is_instance_valid(owner_slot):
  if owner_slot.tree_exiting.is_connected(close):
   owner_slot.tree_exiting.disconnect(close)
  owner_slot.pilot.paused = was_paused
  owner_slot.controls.neutralize()
 owner_slot = null

func _show_screen(next: String, preferred_action := "") -> void:
 screen = next
 for child in rows.get_children():
  rows.remove_child(child)
  child.queue_free()
 var at_root := screen == "menu" or (screen == "controls" and direct_guide)
 back.text = "Close" if at_root else "Back"
 guide_header.visible = screen == "controls"
 if screen == "controls":
  title.text = "Controls"
  footer.text = "Arrows / D-pad or mouse wheel to scroll · Page Up / Down to jump"
  _guide()
  back.grab_focus()
 else:
  footer.text = "Arrows / D-pad to move · Enter / A to select · Esc / B to go back"
  title.text = {"menu":"Game menu", "travel":"Travel", "rides":"Rides & size", "more":"More actions",
   "species_labels":"Species labels", "speech_recordings":"Speech recordings"}[screen]
  var actions: Array = {"menu":MAIN, "travel":TRAVEL, "rides":RIDES, "more":MORE,
   "species_labels":SPECIES_LABELS, "speech_recordings":SPEECH_RECORDINGS}[screen].duplicate()
  if screen == "speech_recordings":
   var help := _label(rows, "For this player, save accepted Echo Valley takes and their lesson context in Recordings in the program folder. Turning this off stops new saves.", 17, MUTED)
   help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  if screen == "travel" and game.menu_action_available(owner_slot, "travel_cancel"):
   actions.push_front("travel_cancel")
  var first: Button
  for action: String in actions:
   var button := _action_button(action)
   if not button.disabled and (first == null or action == preferred_action):
    first = button
  if first != null:
   first.grab_focus()
  else:
   back.grab_focus()
 scroll.set_deferred("scroll_vertical", 0)

func _action_entry(action: String) -> Array:
 if action == "speech_recordings" or action in SPEECH_RECORDINGS:
  var saving: bool = game.activities.echo.save_recordings
  if action == "speech_recordings":
   return ["Speech recordings", "On" if saving else "Off", ""]
  var enabled := action == "speech_recordings_on"
  return ["On" if enabled else "Off", "Selected" if enabled == saving else "", ""]
 if action in SPECIES_LABELS:
  var mode := action.trim_prefix("species_labels_")
  var caption: String = ExplorerHUD.SpeciesLabels.MODE_NAMES[ExplorerHUD.SpeciesLabels.MODES.find(mode)]
  return [caption, "Selected" if game.hud.species_labels.mode == mode else "", ""]
 var entry: Array = ACTIONS[action]
 if action == "ride_balloon":
  return [owner_slot.rides.air_action_label(), entry[1], entry[2]]
 return entry

func _action_button(action: String) -> Button:
 var entry := _action_entry(action)
 var caption: String = entry[0]
 if action == "mute" and AudioServer.is_bus_mute(0):
  caption = "Unmute sound"
 var keyboard: String = entry[1]
 var pad: String = entry[2]
 var keys := pad if keyboard.is_empty() else keyboard
 if not pad.is_empty() and not keyboard.is_empty():
  keys = "%s  ·  %s" % [keyboard, pad]
 var button := Button.new()
 button.name = action
 button.accessibility_name = caption
 button.accessibility_description = keys
 button.custom_minimum_size.y = 42
 button.disabled = not game.menu_action_available(owner_slot, action)
 button.pressed.connect(_activate.bind(action))
 button.add_theme_stylebox_override("normal", _surface("#203933", "#203933", 0))
 button.add_theme_stylebox_override("hover", _surface("#2d4e42", "#6c8f7c", 0))
 button.add_theme_stylebox_override("pressed", _surface("#34594b", "#698e79", 0))
 button.add_theme_stylebox_override("disabled", _surface("#1c312b", "#1c312b", 0))
 var focus := _surface("#00000000", "#f1cf8a", 0, 2)
 focus.draw_center = false
 button.add_theme_stylebox_override("focus", focus)
 rows.add_child(button)
 var layout := HBoxContainer.new()
 layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
 button.add_child(layout)
 layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 layout.offset_left = 13
 layout.offset_right = -13
 _label(layout, caption, 18, MUTED.darkened(.22) if button.disabled else INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _label(layout, keys, 15, MUTED if not button.disabled else MUTED.darkened(.22))
 return button

func _guide() -> void:
 var context: String = owner_slot.hud.world_practice_controls
 if PRACTICE.has(context):
  _guide_section(PRACTICE[context][0], PRACTICE[context][1])
 for section: String in GUIDE:
  _guide_section(section, GUIDE[section])

func _guide_section(section: String, items: Array) -> void:
 var label := _label(rows, section, 19, GOLD)
 label.custom_minimum_size.y = 32
 for item: Variant in items:
  var row := HBoxContainer.new()
  row.custom_minimum_size.y = 28
  rows.add_child(row)
  _guide_columns(row, _action_entry(item) if item is String else item, INK)

func _guide_columns(row: HBoxContainer, entry: Array, color: Color) -> void:
 _label(row, entry[0], 16, color).size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _label(row, entry[1], 15, color).custom_minimum_size.x = 176
 _label(row, entry[2], 15, color).custom_minimum_size.x = 166

func _label(parent: Control, caption: String, points: int, color: Color) -> Label:
 var label := Label.new()
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.text = caption
 label.add_theme_font_size_override("font_size", points)
 label.add_theme_color_override("font_color", color)
 parent.add_child(label)
 return label

func _separator(parent: Control) -> void:
 parent.add_child(HSeparator.new())

func _surface(fill: String, border: String, margin: int, width := 1) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = Color(fill)
 style.border_color = Color(border)
 style.set_border_width_all(width)
 style.set_corner_radius_all(8)
 style.content_margin_left = margin
 style.content_margin_right = margin
 style.content_margin_top = margin
 style.content_margin_bottom = margin
 return style

func _activate(action: String) -> void:
 if action in SPECIES_LABELS:
  action_chosen.emit(owner_slot, action)
  _show_screen("species_labels", action)
 elif action in SPEECH_RECORDINGS:
  action_chosen.emit(owner_slot, action)
  _show_screen("speech_recordings", action)
 elif action in ["controls", "travel", "rides", "more", "species_labels", "speech_recordings"]:
  _show_screen(action)
 elif action == "resume":
  close()
 else:
  var slot := owner_slot
  close()
  action_chosen.emit(slot, action)

func _back() -> void:
 if screen == "menu" or (screen == "controls" and direct_guide):
  close()
 elif screen == "species_labels":
  _show_screen("more", "species_labels")
 elif screen == "speech_recordings":
  _show_screen("more", "speech_recordings")
 else:
  _show_screen("menu")

func _input(event: InputEvent) -> void:
 if not visible or not is_instance_valid(owner_slot):
  return
 if event is InputEventKey:
  if not owner_slot.controls.keyboard_enabled or not event.pressed:
   return
  if event.physical_keycode in [KEY_ESCAPE, KEY_F1] and not event.echo:
   get_viewport().set_input_as_handled()
   if event.physical_keycode == KEY_ESCAPE or screen == "controls":
    _back()
   else:
    _show_screen("controls")
  elif screen == "controls":
   var page := int(scroll.size.y) - SCROLL_STEP
   var steps := {KEY_UP:-SCROLL_STEP, KEY_DOWN:SCROLL_STEP, KEY_PAGEUP:-page, KEY_PAGEDOWN:page,
    KEY_HOME:-int(scroll.get_v_scroll_bar().max_value), KEY_END:int(scroll.get_v_scroll_bar().max_value)}
   if steps.has(event.physical_keycode):
    get_viewport().set_input_as_handled()
    scroll.scroll_vertical += int(steps[event.physical_keycode])
 elif event is InputEventJoypadButton and event.device == owner_slot.controls.device:
  get_viewport().set_input_as_handled()
  if not event.pressed:
   return
  var focus := get_viewport().gui_get_focus_owner()
  match event.button_index:
   JOY_BUTTON_START: close()
   JOY_BUTTON_B: _back()
   JOY_BUTTON_A:
    if focus is Button and not focus.disabled:
     focus.pressed.emit()
   JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
    var up: bool = event.button_index == JOY_BUTTON_DPAD_UP
    if screen == "controls":
     scroll.scroll_vertical += -SCROLL_STEP if up else SCROLL_STEP
    elif focus != null:
     var neighbor := focus.find_valid_focus_neighbor(SIDE_TOP if up else SIDE_BOTTOM)
     if neighbor != null:
      neighbor.grab_focus()
