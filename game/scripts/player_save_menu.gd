extends CanvasLayer

signal chosen(slot: int)
signal canceled

const Saves = preload("res://scripts/player_saves.gd")
const NAVIGATION := {
 JOY_BUTTON_DPAD_UP:SIDE_TOP, JOY_BUTTON_DPAD_DOWN:SIDE_BOTTOM,
 JOY_BUTTON_DPAD_LEFT:SIDE_LEFT, JOY_BUTTON_DPAD_RIGHT:SIDE_RIGHT
}

var saves: Saves
var active_slot := 0
var device := -1
var body: VBoxContainer
var form := false
var reopen_slot := 0
var message: Label

func _ready() -> void:
 layer = 12
 hide()
 var dim := ColorRect.new()
 dim.color = Color("#091a19dc")
 add_child(dim)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center := CenterContainer.new()
 add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var panel := PanelContainer.new()
 panel.custom_minimum_size.x = 460
 var background := StyleBoxFlat.new()
 background.bg_color = Color("#192e2b")
 background.border_color = Color("#6d9984")
 background.set_border_width_all(1)
 background.set_corner_radius_all(12)
 background.content_margin_left = 24
 background.content_margin_right = 24
 background.content_margin_top = 20
 background.content_margin_bottom = 20
 panel.add_theme_stylebox_override("panel", background)
 center.add_child(panel)
 body = VBoxContainer.new()
 body.add_theme_constant_override("separation", 10)
 panel.add_child(body)

func open(current := 0, controller := -1) -> void:
 active_slot = current
 device = controller
 show()
 _list(current)

func _screen(heading: String) -> void:
 for child in body.get_children():
  body.remove_child(child)
  child.queue_free()
 _label(heading, 28, Color("#f0cf8e"))

func _list(focus_slot: int) -> void:
 form = false
 _screen("Who’s playing?" if active_slot == 0 else "Players & saves")
 if active_slot > 0:
  _label("Switching players returns you to Woodland Pond.")
 var used := saves.slots()
 var primary: Button
 for slot in used:
  var row := HBoxContainer.new()
  row.add_theme_constant_override("separation", 8)
  body.add_child(row)
  var label := saves.title(slot)
  if slot == active_slot:
   label += " · Playing"
  var play := _button(row, label, _pick.bind(slot))
  play.alignment = HORIZONTAL_ALIGNMENT_LEFT
  play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  var rename_button := _button(row, "Rename", _edit.bind(slot, false))
  rename_button.tooltip_text = "Rename %s" % saves.title(slot)
  if primary == null or slot == focus_slot:
   primary = play
 for slot in range(2, Saves.SLOT_COUNT + 1):
  if slot not in used:
   _button(body, "Add player", _edit.bind(slot, true))
   break
 if active_slot > 0:
  _button(body, "Keep playing", _back)
 message = _label("", 16, Color("#ffd19b"))
 message.hide()
 primary.grab_focus()

func _edit(slot: int, creating: bool) -> void:
 form = true
 reopen_slot = slot if not creating else active_slot
 _screen("Add player" if creating else "Rename player")
 _label("Use a nickname or leave it blank for Player %d." % slot)
 var field := LineEdit.new()
 field.placeholder_text = "Nickname"
 field.max_length = Saves.MAX_NAME_LENGTH
 field.text = "" if creating else saves.nickname(slot)
 field.custom_minimum_size.y = 40
 body.add_child(field)
 var save := _button(body, "Create player" if creating else "Save nickname", _save.bind(slot, field, creating))
 field.text_submitted.connect(func(_text: String) -> void: _save(slot, field, creating))
 _button(body, "Back", _back)
 message = _label("", 16, Color("#ffd19b"))
 message.hide()
 save.grab_focus()

func _save(slot: int, field: LineEdit, creating: bool) -> void:
 var label := field.text.strip_edges()
 var result := saves.create(slot, label) if creating else saves.rename(slot, label)
 if result != OK:
  show_error("Couldn’t save the player. Try again.")
  return
 _list(slot)

func _label(text: String, points := 17, color := Color("#dfebe5")) -> Label:
 var label := Label.new()
 label.text = text
 label.add_theme_font_size_override("font_size", points)
 label.add_theme_color_override("font_color", color)
 body.add_child(label)
 return label

func _button(parent: Control, text: String, action: Callable) -> Button:
 var button := Button.new()
 button.text = text
 button.custom_minimum_size.y = 40
 button.add_theme_font_size_override("font_size", 18)
 parent.add_child(button)
 button.pressed.connect(action)
 return button

func _pick(slot: int) -> void:
 if slot == active_slot:
  _back()
 else:
  chosen.emit(slot)

func show_error(text: String) -> void:
 message.text = text
 message.show()

func _back() -> void:
 if form:
  _list(reopen_slot)
 elif active_slot > 0:
  hide()
  canceled.emit()

func _input(event: InputEvent) -> void:
 if not visible:
  return
 if event.is_action_pressed("ui_cancel") and event is InputEventKey:
  get_viewport().set_input_as_handled()
  _back()
 elif event is InputEventJoypadButton:
  get_viewport().set_input_as_handled()
  if not event.pressed or (device >= 0 and event.device != device):
   return
  var focus := get_viewport().gui_get_focus_owner()
  if event.button_index == JOY_BUTTON_B:
   _back()
  elif event.button_index == JOY_BUTTON_A and focus is Button:
   focus.pressed.emit()
  elif focus != null and event.button_index in NAVIGATION:
   var neighbor := focus.find_valid_focus_neighbor(NAVIGATION[event.button_index])
   if neighbor != null:
    neighbor.grab_focus()
