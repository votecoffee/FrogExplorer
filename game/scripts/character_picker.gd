extends CanvasLayer

var game: Node3D
var owner_slot: Node3D
var was_paused := false
var selected := 0
var backdrop: Control
var panel: PanelContainer
var title: Label
var summary: Label
var footer: Label
var scroll: ScrollContainer
var grid: GridContainer
var buttons: Array[Button] = []
var choices: Array[int]
var preview: SubViewportContainer
var preview_stage: Node3D
var preview_index := -1
var preview_pending := false
var stick := Vector2.ZERO
var held_direction := Vector2i.ZERO
var repeat_after := 0.0

func _ready() -> void:
 layer = 28
 hide()
 backdrop = ColorRect.new()
 backdrop.color = Color(.016,.032,.045,.69)
 add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel = game.hud.panel()
 add_child(panel)
 var shell := VBoxContainer.new()
 shell.add_theme_constant_override("separation",12)
 panel.add_child(shell)
 title = game.hud.label("Choose a character",26)
 shell.add_child(title)
 var columns := HBoxContainer.new()
 columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
 columns.add_theme_constant_override("separation",16)
 shell.add_child(columns)
 scroll = ScrollContainer.new()
 scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 columns.add_child(scroll)
 grid = GridContainer.new()
 grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 grid.add_theme_constant_override("h_separation",6)
 grid.add_theme_constant_override("v_separation",6)
 scroll.add_child(grid)
 _build_preview(columns)
 summary = game.hud.label("",16,Color("#c8dfbd"))
 summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 shell.add_child(summary)
 footer = game.hud.label("",14,Color("#aac4c0"))
 footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 shell.add_child(footer)
 choices=FrogPilot.playable_character_indices()
 for index in choices:
  var item := Button.new()
  item.text = "%s\n%s" % [FrogPilot.character_label(index),_group(index)]
  item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  item.custom_minimum_size = Vector2(76,66)
  item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  item.focus_mode = Control.FOCUS_NONE
  item.toggle_mode = true
  item.add_theme_stylebox_override("normal",_card(Color("#173431"),Color("#34514a")))
  item.add_theme_stylebox_override("hover",_card(Color("#26534c"),Color("#84ac84")))
  item.add_theme_stylebox_override("pressed",_card(Color("#36684f"),Color("#d2e9a1")))
  item.add_theme_color_override("font_color",Color("#e5ecdf"))
  item.add_theme_color_override("font_pressed_color",Color("#ffffff"))
  item.pressed.connect(_choose.bind(index))
  grid.add_child(item)
  buttons.append(item)
 _layout()
 get_viewport().size_changed.connect(_layout)

func _card(fill: Color, outline: Color) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color=fill
 style.border_color=outline
 style.set_border_width_all(1)
 style.set_corner_radius_all(8)
 style.content_margin_left=6
 style.content_margin_right=6
 return style

func _build_preview(parent: Control) -> void:
 preview=SubViewportContainer.new()
 preview.stretch=true
 preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
 preview.custom_minimum_size=Vector2(244,190)
 parent.add_child(preview)
 var viewport := SubViewport.new()
 viewport.size=Vector2i(244,190)
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
 preview.add_child(viewport)
 preview_stage=Node3D.new()
 viewport.add_child(preview_stage)
 var environment := WorldEnvironment.new()
 environment.environment=Environment.new()
 environment.environment.background_mode=Environment.BG_COLOR
 environment.environment.background_color=Color("#142824")
 environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_color=Color("#dfeee0")
 environment.environment.ambient_light_energy=.68
 viewport.add_child(environment)
 var sunlight := DirectionalLight3D.new()
 sunlight.rotation_degrees=Vector3(-47,-29,0)
 sunlight.light_energy=1.15
 viewport.add_child(sunlight)
 var camera := Camera3D.new()
 camera.position=Vector3(.83,.48,1.19)
 camera.fov=36
 camera.near=.04
 viewport.add_child(camera)
 camera.look_at(Vector3(0,.18,0))
 camera.make_current()

func _layout() -> void:
 var available := get_viewport().get_visible_rect().size
 var extent := Vector2(minf(1000,available.x-30),minf(475,available.y-28))
 panel.position=(available-extent)*.5
 panel.size=extent
 preview.visible=available.x>=960
 grid.columns=4 if available.x>=760 else (3 if available.x>=520 else 2)
 _queue_preview()
 if visible:_highlight()

func open(slot: Node3D) -> void:
 if visible:return
 owner_slot=slot
 was_paused=slot.pilot.paused
 slot.pilot.paused=true
 slot.controls.neutralize()
 selected=maxi(0,choices.find(slot.pilot.character_index()))
 stick=Vector2.ZERO
 held_direction=Vector2i.ZERO
 footer.text="D-pad / left stick   •   A select   •   B / LB back" if slot.controls.device>=0 else "Arrow keys   •   Enter select   •   Esc / Tab back"
 if slot!=game:footer.text="Player %d   •   %s" % [game.party.record_for(slot).index+1,footer.text]
 show()
 _highlight()

func close() -> void:
 hide()
 if is_instance_valid(owner_slot):
  owner_slot.pilot.paused=was_paused
  owner_slot.controls.neutralize()
  owner_slot.controls.resize_wait_for_release=true
 owner_slot=null
 held_direction=Vector2i.ZERO
 _update_preview()

func _group(index: int) -> String:
 if index<FrogPilot.SPECIES.size():return "Amphibian"
 return FrogPilot.Wildlife.ROSTER[index-FrogPilot.SPECIES.size()].group

func _highlight() -> void:
 for index in buttons.size():
  buttons[index].set_pressed_no_signal(index==selected)
 var choice := choices[selected]
 var details := "X / Space   Jump    ·    A / V   Call    ·    Y / F   Catch a fly    ·    B / G   Silly motion"
 if choice>=FrogPilot.SPECIES.size():details=FrogPilot.Wildlife.controls_summary(choice-FrogPilot.SPECIES.size())
 summary.text=details
 _reveal_selection.call_deferred()
 _queue_preview()

func _reveal_selection() -> void:
 await get_tree().process_frame
 if visible:scroll.ensure_control_visible(buttons[selected])

func _queue_preview() -> void:
 if preview_pending:return
 preview_pending=true
 _update_preview.call_deferred()

func _update_preview() -> void:
 preview_pending=false
 var wanted := choices[selected] if visible and preview.visible and DisplayServer.get_name()!="headless" else -1
 if wanted==preview_index:return
 preview_index=wanted
 for child in preview_stage.get_children():
  preview_stage.remove_child(child)
  child.queue_free()
 if wanted<0:return
 if wanted<FrogPilot.SPECIES.size():
  var model := FrogPilot.frog_model(wanted)
  model.scale=Vector3.ONE*2.8
  preview_stage.add_child(model)
  var player := model.find_children("*","AnimationPlayer",true,false)
  if not player.is_empty():
   player[0].play("Living_Idle")
   player[0].advance(0)
 else:
  var model := FrogPilot.Wildlife.new()
  model.configure(wanted-FrogPilot.SPECIES.size())
  preview_stage.add_child(model)
  if model.imported or model.rodent:
   var bounds := model._mesh_bounds(model.animal,model.animal.transform)
   var scale_factor := .74/maxf(.01,bounds.size[bounds.size.max_axis_index()])
   model.scale = Vector3.ONE*scale_factor
   model.position = Vector3(0,.18,0)-bounds.get_center()*scale_factor

func _choose(index: int) -> void:
 if not visible or not is_instance_valid(owner_slot):return
 var slot := owner_slot
 close()
 game.choose_character(slot,index)

func _navigate(direction: Vector2i) -> void:
 var row := floori(float(selected)/grid.columns)
 if direction.y!=0:
  var next_row := clampi(row+direction.y,0,ceili(float(buttons.size())/grid.columns)-1)
  selected=mini(next_row*grid.columns+selected%grid.columns,buttons.size()-1)
 else:
  var start := row*grid.columns
  var across := mini(grid.columns,buttons.size()-start)
  selected=start+posmod(selected-start+direction.x,across)
 _highlight()

func _stick_step(direction: Vector2i) -> void:
 if direction==held_direction:return
 held_direction=direction
 repeat_after=.35
 if direction!=Vector2i.ZERO:_navigate(direction)

func _process(delta: float) -> void:
 if not visible:return
 if not is_instance_valid(owner_slot):
  close()
  return
 if held_direction==Vector2i.ZERO:return
 repeat_after-=delta
 if repeat_after<=0:
  repeat_after=.13
  _navigate(held_direction)

func _input(event: InputEvent) -> void:
 if not visible or not is_instance_valid(owner_slot):return
 if event is InputEventKey and owner_slot.controls.keyboard_enabled:
  if not event.pressed:return
  var key: int = event.physical_keycode if event.physical_keycode!=0 else event.keycode
  match key:
   KEY_LEFT:_navigate(Vector2i.LEFT)
   KEY_RIGHT:_navigate(Vector2i.RIGHT)
   KEY_UP:_navigate(Vector2i.UP)
   KEY_DOWN:_navigate(Vector2i.DOWN)
   KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
    if not event.echo:_choose(choices[selected])
   KEY_ESCAPE, KEY_TAB, KEY_Q:
    if not event.echo:close()
   _:return
  get_viewport().set_input_as_handled()
 elif event is InputEventJoypadButton and event.device==owner_slot.controls.device:
  var direction := Vector2i.ZERO
  match event.button_index:
   JOY_BUTTON_DPAD_LEFT:direction=Vector2i.LEFT
   JOY_BUTTON_DPAD_RIGHT:direction=Vector2i.RIGHT
   JOY_BUTTON_DPAD_UP:direction=Vector2i.UP
   JOY_BUTTON_DPAD_DOWN:direction=Vector2i.DOWN
   JOY_BUTTON_A:
    if event.pressed:_choose(choices[selected])
   JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER:
    if event.pressed:close()
   _:return
  if direction!=Vector2i.ZERO:
   if event.pressed:_stick_step(direction)
   elif direction==held_direction:_stick_step(Vector2i.ZERO)
  get_viewport().set_input_as_handled()
 elif event is InputEventJoypadMotion and event.device==owner_slot.controls.device and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
  stick[event.axis]=event.axis_value
  var direction := Vector2i.ZERO
  if absf(stick.x)>.5 and absf(stick.x)>absf(stick.y):direction=Vector2i(int(signf(stick.x)),0)
  elif absf(stick.y)>.5:direction=Vector2i(0,int(signf(stick.y)))
  _stick_step(direction)
  get_viewport().set_input_as_handled()
