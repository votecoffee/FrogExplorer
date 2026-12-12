extends CanvasLayer

const Guide = preload("res://scripts/woodland_field_guide.gd")
const GOLD := Color("#f1cf8a")
const INK := Color("#e7eee3")
const MUTED := Color("#b4cec0")
const SCROLL_STEP := 48

var owner_slot: Node3D
var was_paused := false
var species: Array[String] = []
var selected := 0
var bundled := {}
var additions := {}
var card: PanelContainer
var previous: Button
var next: Button
var counter: Label
var heading: Label
var subtitle: Label
var scroll: ScrollContainer
var content: VBoxContainer

func _ready() -> void:
 layer = 21
 hide()
 var dim := ColorRect.new()
 dim.color = Color("#071513c9")
 add_child(dim)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center := CenterContainer.new()
 add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 card = PanelContainer.new()
 center.add_child(card)
 var surface := StyleBoxFlat.new()
 surface.bg_color = Color("#162c27")
 surface.border_color = Color("#658876")
 surface.set_border_width_all(1)
 surface.set_corner_radius_all(14)
 surface.set_content_margin_all(20.0)
 card.add_theme_stylebox_override("panel", surface)
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation", 9)
 card.add_child(layout)
 var header := HBoxContainer.new()
 layout.add_child(header)
 _label(header,"Field Guide",28,GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _button(header,"Close",close)
 layout.add_child(HSeparator.new())
 var nav := HBoxContainer.new()
 layout.add_child(nav)
 previous = _button(nav,"‹ Previous",_step.bind(-1))
 counter = _label(nav,"",16,MUTED)
 counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 next = _button(nav,"Next ›",_step.bind(1))
 heading = _label(layout,"",34,INK)
 subtitle = _label(layout,"",17,MUTED)
 scroll = ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 layout.add_child(scroll)
 content = VBoxContainer.new()
 content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation", 9)
 scroll.add_child(content)
 layout.add_child(HSeparator.new())
 _label(layout,"Left / Right to browse · Up / Down to scroll · Esc / B to close",15,MUTED)
 get_viewport().size_changed.connect(_fit)
 _fit()

func _fit() -> void:
 var view := get_viewport().get_visible_rect().size
 card.custom_minimum_size.x = minf(740.0,maxf(320.0,view.x-40.0))
 scroll.custom_minimum_size.y = clampf(view.y-310.0,128.0,425.0)

func open(slot: Node3D, nearby: Array[String]) -> void:
 owner_slot = slot
 owner_slot.tree_exiting.connect(close,CONNECT_ONE_SHOT)
 was_paused = slot.pilot.paused
 slot.pilot.paused = true
 slot.controls.neutralize()
 species = nearby
 selected = 0
 bundled = Guide.read_catalog(Guide.CATALOG)
 additions = Guide.read_catalog(Guide.LOCAL_FOLDER+"entries.json")
 show()
 _show_entry()

func close() -> void:
 hide()
 if is_instance_valid(owner_slot):
  if owner_slot.tree_exiting.is_connected(close):
   owner_slot.tree_exiting.disconnect(close)
  owner_slot.pilot.paused = was_paused
  owner_slot.controls.neutralize()
 owner_slot = null

func _show_entry() -> void:
 for child in content.get_children():
  content.remove_child(child)
  child.queue_free()
 scroll.scroll_vertical = 0
 var common := species[selected]
 var base := _entry(bundled, common)
 var extra := _entry(additions, common)
 var scientific := _text(extra,"scientific_name")
 if scientific.is_empty():
  scientific = _text(base,"scientific_name")
 heading.text = common
 subtitle.text = Guide.category(common)
 if not scientific.is_empty():
  subtitle.text += "  ·  "+scientific
 counter.text = "%d of %d nearby" % [selected+1,species.size()]
 previous.disabled = selected==0
 next.disabled = selected==species.size()-1
 _show_blocks(base,false)
 _show_blocks(extra,true)
 if content.get_child_count()==0:
  _label(content,"No field notes yet.",20,MUTED)

func _show_blocks(entry: Dictionary, local: bool) -> void:
 var blocks: Variant = entry.get("content")
 if blocks is Array:
  for block in blocks:
   if block is Dictionary:
    _show_block(block,local)

func _show_block(block: Dictionary, local: bool) -> void:
 var title := _text(block,"title")
 var body := _text(block,"text")
 match _text(block,"type"):
  "text":
   if not title.is_empty():
    _label(content,title,20,GOLD)
   if not body.is_empty():
    _label(content,body,19,INK)
  "photo":
   var image := Guide.photo_texture(_text(block,"file"),local)
   if image==null:
    return
   var photo := TextureRect.new()
   photo.texture = image
   photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
   photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   photo.custom_minimum_size.y = 218
   photo.tooltip_text = body
   content.add_child(photo)
   var credit := _text(block,"credit")
   var license_name := _text(block,"license")
   var caption := " · ".join([body,credit,license_name].filter(func(part: String) -> bool:
    return not part.is_empty()))
   if not caption.is_empty():
    _label(content,caption,15,MUTED)
   _link(_text(block,"url"),"Photo source")
  "link":
   _link(_text(block,"url"),title)

func _link(url: String, title: String) -> void:
 if not url.begins_with("https://") or title.is_empty():
  return
 var link := LinkButton.new()
 link.text = title
 link.tooltip_text = url
 link.focus_mode = Control.FOCUS_NONE
 link.add_theme_color_override("font_color",GOLD)
 link.pressed.connect(func(): OS.shell_open(url))
 content.add_child(link)

func _entry(catalog: Dictionary, name_key: String) -> Dictionary:
 var entry: Variant = catalog.get(name_key)
 return entry if entry is Dictionary else {}

func _text(data: Dictionary, key: String) -> String:
 var value: Variant = data.get(key)
 return value.strip_edges() if value is String else ""

func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
 var label := Label.new()
 label.text = value
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.add_theme_font_size_override("font_size",font_size)
 label.add_theme_color_override("font_color",color)
 parent.add_child(label)
 return label

func _button(parent: Control, value: String, action: Callable) -> Button:
 var button := Button.new()
 button.text = value
 button.custom_minimum_size = Vector2(108,36)
 button.focus_mode = Control.FOCUS_NONE
 button.pressed.connect(action)
 parent.add_child(button)
 return button

func _step(offset: int) -> void:
 var index := clampi(selected+offset,0,species.size()-1)
 if index!=selected:
  selected = index
  _show_entry()

func _input(event: InputEvent) -> void:
 if not visible or not is_instance_valid(owner_slot):
  return
 if event is InputEventKey and owner_slot.controls.keyboard_enabled:
  get_viewport().set_input_as_handled()
  if not event.pressed:
   return
  match event.physical_keycode:
   KEY_ESCAPE,KEY_O:
    if not event.echo:close()
   KEY_LEFT: _step(-1)
   KEY_RIGHT: _step(1)
   KEY_UP: scroll.scroll_vertical -= SCROLL_STEP
   KEY_DOWN: scroll.scroll_vertical += SCROLL_STEP
   KEY_PAGEUP: scroll.scroll_vertical -= int(scroll.size.y)
   KEY_PAGEDOWN: scroll.scroll_vertical += int(scroll.size.y)
 elif event is InputEventJoypadButton and event.device==owner_slot.controls.device:
  get_viewport().set_input_as_handled()
  if not event.pressed:
   return
  match event.button_index:
   JOY_BUTTON_B,JOY_BUTTON_START: close()
   JOY_BUTTON_DPAD_LEFT: _step(-1)
   JOY_BUTTON_DPAD_RIGHT: _step(1)
   JOY_BUTTON_DPAD_UP: scroll.scroll_vertical -= SCROLL_STEP
   JOY_BUTTON_DPAD_DOWN: scroll.scroll_vertical += SCROLL_STEP
