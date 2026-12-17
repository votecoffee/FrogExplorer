extends CanvasLayer

const Guide = preload("res://scripts/woodland_field_guide.gd")
const GOLD := Color("#f1cf8a")
const INK := Color("#e7eee3")
const MUTED := Color("#b4cec0")
const SCROLL_STEP := 48

var owner_slot: Node3D
var was_paused := false
var species: Array[String] = []
var nearby_species: Array[String] = []
var all_species: Array[String] = []
var noted_species: Array[String] = []
var selected := 0
var bundled := {}
var additions := {}
var card: PanelContainer
var nearby_button: Button
var all_button: Button
var notes_button: Button
var hunt_button: Button
var new_hunt_button: Button
var instructions: Label
var hunt_view := false
var species_list: ItemList
var count: Label
var track_button: Button
var track_status: Label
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
 nearby_button = _button(nav,"Nearby",_show_list.bind(false))
 all_button = _button(nav,"All species",_show_list.bind(true))
 notes_button = _button(nav,"With notes",_show_list.bind(true,true))
 hunt_button = _button(nav,"Scavenger hunt",_open_hunt)
 hunt_button.toggle_mode = true
 new_hunt_button = _button(nav,"New round",_start_hunt)
 new_hunt_button.hide()
 nearby_button.toggle_mode = true
 all_button.toggle_mode = true
 notes_button.toggle_mode = true
 count = _label(nav,"",16,MUTED)
 count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 var body := HBoxContainer.new()
 body.add_theme_constant_override("separation",16)
 layout.add_child(body)
 species_list = ItemList.new()
 species_list.focus_mode = Control.FOCUS_NONE
 species_list.auto_height = false
 species_list.add_theme_font_size_override("font_size",17)
 species_list.add_theme_color_override("font_selected_color",GOLD)
 var highlight := StyleBoxFlat.new()
 highlight.bg_color = Color("#36584a")
 highlight.set_corner_radius_all(4)
 species_list.add_theme_stylebox_override("selected",highlight)
 species_list.add_theme_stylebox_override("selected_focus",highlight)
 species_list.item_selected.connect(_select)
 species_list.resized.connect(species_list.ensure_current_is_visible)
 body.add_child(species_list)
 var details := VBoxContainer.new()
 details.add_theme_constant_override("separation",8)
 details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 body.add_child(details)
 heading = _label(details,"",30,INK)
 subtitle = _label(details,"",17,MUTED)
 var tracking := HBoxContainer.new()
 tracking.add_theme_constant_override("separation",10)
 details.add_child(tracking)
 track_button = _button(tracking,"Track species",_toggle_tracking)
 track_status = _label(tracking,"",15,MUTED)
 track_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 track_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 scroll = ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 details.add_child(scroll)
 content = VBoxContainer.new()
 content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation", 9)
 scroll.add_child(content)
 layout.add_child(HSeparator.new())
 instructions = _label(layout,"",15,MUTED)
 instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 get_viewport().size_changed.connect(_fit)
 _fit()

func _fit() -> void:
 var view := get_viewport().get_visible_rect().size
 card.custom_minimum_size.x = minf(960.0,maxf(440.0,view.x-40.0))
 species_list.custom_minimum_size.x = clampf(view.x*.23,150.0,250.0)
 scroll.custom_minimum_size.y = clampf(view.y-354.0,128.0,415.0)

func open(slot: Node3D, nearby: Array[String], subject := "") -> void:
 owner_slot = slot
 owner_slot.tree_exiting.connect(close,CONNECT_ONE_SHOT)
 was_paused = slot.pilot.paused
 slot.pilot.paused = true
 slot.controls.neutralize()
 nearby_species = nearby
 species.clear()
 selected = 0
 bundled = Guide.read_catalog(Guide.CATALOG)
 additions = Guide.read_catalog(Guide.LOCAL_FOLDER+"entries.json")
 all_species = Guide.all_species()
 noted_species = all_species.filter(func(common: String) -> bool:
  return _has_notes(_entry(bundled,common)) or _has_notes(_entry(additions,common)))
 show()
 var tracked: String = slot.hud.tracked_species
 var initial := subject if not subject.is_empty() else tracked
 _show_list(nearby_species.is_empty() or (not initial.is_empty() and not nearby_species.has(initial)),false,initial)

func close() -> void:
 hide()
 if is_instance_valid(owner_slot):
  if owner_slot.tree_exiting.is_connected(close):
   owner_slot.tree_exiting.disconnect(close)
  owner_slot.pilot.paused = was_paused
  owner_slot.controls.neutralize()
 owner_slot = null

func _show_list(show_all: bool, with_notes := false, initial := "") -> void:
 hunt_view = false
 hunt_button.set_pressed_no_signal(false)
 hunt_button.disabled = owner_slot.pilot.woodland.wildlife_habitats==null
 new_hunt_button.hide()
 instructions.text = "Tab / LB  Lists  ·  ← →  Species  ·  ↑ ↓  Notes  ·  Enter / A  Track  ·  Esc / B  Close"
 if not hunt_button.disabled:instructions.text += "  ·  H / Y  Hunt"
 var common := initial
 if common.is_empty() and not species.is_empty():
  common = species[selected]
 if common.is_empty():
  common = owner_slot.hud.tracked_species
 if with_notes:
  species = noted_species.duplicate()
 else:
  species = all_species.duplicate() if show_all else nearby_species.duplicate()
 nearby_button.disabled = nearby_species.is_empty()
 notes_button.disabled = noted_species.is_empty()
 nearby_button.set_pressed_no_signal(not show_all)
 all_button.set_pressed_no_signal(show_all and not with_notes)
 notes_button.set_pressed_no_signal(with_notes)
 count.text = "%d species" % species.size() if show_all else "%d nearby" % species.size()
 species_list.clear()
 for name_key in species:
  species_list.add_item(name_key)
 species_list.force_update_list_size()
 _select(maxi(0,species.find(common)))

func _open_hunt() -> void:
 if hunt_button.disabled:return
 if hunt_view:
  _show_list(nearby_species.is_empty())
  return
 _show_hunt()

func _show_hunt() -> void:
 hunt_view = true
 nearby_button.set_pressed_no_signal(false)
 all_button.set_pressed_no_signal(false)
 notes_button.set_pressed_no_signal(false)
 hunt_button.set_pressed_no_signal(true)
 var hunt: ExplorerHUD.Hunt = owner_slot.hud.hunt
 species = hunt.targets.duplicate()
 species_list.clear()
 for common in species:
  species_list.add_item(("✓  " if hunt.found.has(common) else "○  ")+common)
 new_hunt_button.visible = hunt.complete()
 instructions.text = "← →  Targets  ·  ↑ ↓  Notes  ·  Enter / A  Track or start  ·  H / Y  Guide  ·  Esc / B  Close"
 if hunt.complete():instructions.text += "  ·  R / X  New round"
 if species.is_empty():
  selected = 0
  count.text = ""
  _clear_details()
  heading.text = "Scavenger hunt"
  subtitle.text = "Get close to six species to find them."
  _label(content,"Each round picks two plants, two insects, and two other animals from Woodland Pond. Use the Field Guide’s tracking arrow to help find them.",18,INK)
  track_button.text = "Start hunt"
  track_button.disabled = false
  track_status.text = ""
 else:
  count.text = "Complete" if hunt.complete() else "%d / %d found" % [hunt.found.size(),species.size()]
  _select(maxi(0,species.find(owner_slot.hud.tracked_species)))

func _start_hunt() -> void:
 var hunt: ExplorerHUD.Hunt = owner_slot.hud.hunt
 if not hunt.targets.is_empty() and not hunt.complete():return
 if not hunt.start(owner_slot.pilot.woodland.field_guide):
  track_status.text = "Look around Woodland Pond first, then try again."
  return
 _show_hunt()

func _select(index: int) -> void:
 if index<0 or index>=species.size():return
 selected = index
 species_list.select(index)
 species_list.ensure_current_is_visible()
 _show_entry()

func _clear_details() -> void:
 for child in content.get_children():
  content.remove_child(child)
  child.queue_free()
 scroll.scroll_vertical = 0

func _show_entry() -> void:
 _clear_details()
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
 var index = owner_slot.pilot.woodland.field_guide
 var tracking_current: bool = owner_slot.hud.tracked_species==common
 var available: bool = index!=null and index.has_subject(common)
 track_button.disabled = not tracking_current and not available
 track_button.text = "Stop tracking" if tracking_current else "Track species"
 if tracking_current:
  track_status.text = "Tracking this species"
 elif available:
  track_status.text = "Found on this map"
 else:
  track_status.text = "No match on this map"
 if hunt_view and owner_slot.hud.hunt.found.has(common):
  track_status.text = "Found"
  if not tracking_current:track_button.disabled = true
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

func _has_notes(entry: Dictionary) -> bool:
 var blocks: Variant = entry.get("content")
 if blocks is Array:
  for block in blocks:
   if block is Dictionary:
    match _text(block,"type"):
     "text":
      if not _text(block,"text").is_empty() or not _text(block,"title").is_empty():return true
     "photo":
      if not _text(block,"file").is_empty():return true
     "link":
      if _text(block,"url").begins_with("https://") and not _text(block,"title").is_empty():return true
 return false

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

func _toggle_tracking() -> void:
 if track_button.disabled:
  return
 if hunt_view and species.is_empty():
  _start_hunt()
  return
 var common := species[selected]
 owner_slot.hud.track_species("" if owner_slot.hud.tracked_species==common else common)
 close()

func _switch_list() -> void:
 if hunt_view or nearby_button.button_pressed:
  _show_list(true)
 elif all_button.button_pressed and not notes_button.disabled:
  _show_list(true,true)
 elif not nearby_button.disabled:
  _show_list(false)
 else:
  _show_list(true)

func _step(offset: int) -> void:
 var index := clampi(selected+offset,0,species.size()-1)
 if index!=selected:
  _select(index)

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
   KEY_TAB:
    if not event.echo:_switch_list()
   KEY_H:
    if not event.echo:_open_hunt()
   KEY_R:
    if not event.echo and new_hunt_button.visible:_start_hunt()
   KEY_ENTER,KEY_KP_ENTER:
    if not event.echo:_toggle_tracking()
   KEY_HOME: _select(0)
   KEY_END: _select(species.size()-1)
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
   JOY_BUTTON_LEFT_SHOULDER: _switch_list()
   JOY_BUTTON_A: _toggle_tracking()
   JOY_BUTTON_Y: _open_hunt()
   JOY_BUTTON_X:
    if new_hunt_button.visible:_start_hunt()
   JOY_BUTTON_DPAD_LEFT: _step(-1)
   JOY_BUTTON_DPAD_RIGHT: _step(1)
   JOY_BUTTON_DPAD_UP: scroll.scroll_vertical -= SCROLL_STEP
   JOY_BUTTON_DPAD_DOWN: scroll.scroll_vertical += SCROLL_STEP
