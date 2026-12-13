extends VBoxContainer

signal submitted(text: String)

var entry: LineEdit
var check: Button
var letters: Button
var keyboard: GridContainer
var erase: Button
var submit_label := "Check spelling"
var allow_apostrophe := false

func _ready() -> void:
 add_theme_constant_override("separation", 10)
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 12)
 add_child(row)
 entry = LineEdit.new()
 entry.name = "SpellingEntry"
 entry.placeholder_text = "Type the word here"
 entry.virtual_keyboard_enabled = false
 entry.keep_editing_on_text_submit = true
 entry.max_length = 24
 entry.size_flags_horizontal = SIZE_EXPAND_FILL
 entry.add_theme_font_size_override("font_size", 24)
 entry.custom_minimum_size.y = 52
 row.add_child(entry)
 check = _button(row, submit_label, _submit)
 letters = _button(row, "Letters  ·  X", toggle_keyboard)
 keyboard = GridContainer.new()
 keyboard.name = "LetterKeyboard"
 keyboard.columns = 7 if allow_apostrophe else 9
 keyboard.add_theme_constant_override("h_separation", 6)
 keyboard.add_theme_constant_override("v_separation", 6)
 add_child(keyboard)
 var alphabet := "abcdefghijklmnopqrstuvwxyz'" if allow_apostrophe else "abcdefghijklmnopqrstuvwxyz"
 for letter in alphabet:
  var key := _button(keyboard, letter, _append.bind(letter))
  key.size_flags_horizontal = SIZE_EXPAND_FILL
 erase = _button(keyboard, "Erase", _erase)
 erase.size_flags_horizontal = SIZE_EXPAND_FILL
 keyboard.hide()
 entry.text_changed.connect(func(_value: String) -> void: _refresh())
 entry.text_submitted.connect(func(_value: String) -> void: _submit())
 _refresh()
 entry.grab_focus()

func _button(parent: Control, label: String, action: Callable) -> Button:
 var button := Button.new()
 button.text = label
 button.pressed.connect(action)
 parent.add_child(button)
 return button

func toggle_keyboard() -> void:
 keyboard.visible = not keyboard.visible
 if keyboard.visible:
  var first: Button = keyboard.get_child(0)
  first.grab_focus()
 else:
  focus_for_retry()

func focus_for_retry() -> void:
 if not keyboard.visible:
  entry.grab_focus()
  entry.caret_column = entry.text.length()

func _refresh() -> void:
 check.disabled = entry.text.strip_edges().is_empty()
 erase.disabled = entry.text.is_empty()

func _append(letter: String) -> void:
 entry.text += letter
 _refresh()

func _erase() -> void:
 entry.text = entry.text.left(-1)
 _refresh()
 if erase.disabled:
  var first: Button = keyboard.get_child(0)
  first.grab_focus()

func _submit() -> void:
 if not check.disabled:
  var value := entry.text.strip_edges().to_lower()
  if allow_apostrophe:
   value = value.replace("’", "'").replace("‘", "'")
  submitted.emit(value)
