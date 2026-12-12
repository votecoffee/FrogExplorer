class_name ExplorerHUD
extends CanvasLayer

var place_label:Label
var travel_label:Label
var credit_logos:HBoxContainer
var credit_layer:CanvasLayer
var credit_text:Label
var credit_place=""
var species_label:Label
var state_label:Label
var size_label:Label
var score_label:Label
var connection_label:Label
var notice_label:Label
var debug_label:Label
var coverage_panel:PanelContainer
var coverage_map:CoverageMap
var help:PanelContainer
var gamepad_legend:PanelContainer
var trigger_legend:Label
var keyboard_legend:Label
var world_practice_controls := ""
const KEYBOARD_CONTROLS := "KEYBOARD\nWASD / arrows  Move / climb\nSpace / X  Jump / flight\nF / Y  Feed    V  React\nB / G  Play    Tab / Q  Characters\nC  Camera    J / L  Strafe / circle tree\nI / K  Swim / fly up and down\n+ / -  Grow / shrink    0  Normal size\nF3  Trigger mode    1  Balloon    2  Car\nSpace / X  Jump out    3  Controlled exit\nR  Recover here    H  Return to pond\nT  Travel / cancel    N  Places    M  Mute\nP  Players    F2  Map / input details\nEsc / F1  Help / pause    F4  Multiplayer"
var open_players:Callable
var player_button:Button
const CROSSING_CONTROLS := "CROSSING\nWASD / arrows  Move along dock\nSpace / X  Hop\nF / Y  Replay word\nR  Back to dock    F5  Leave course\nEsc  Pause"
const FORGE_CONTROLS := "WORD FORGE\nWASD / arrows  Walk over tiles\nF / Y  Replay word    B  Undo tile\nR  Back to start    F5  Leave\nEsc  Pause"
const STORY_CONTROLS := "STORY TRAIL\nWASD / arrows  Walk past posts\nF / Y  Hear story    B  Hint\nR  Return to path    F5  Leave\nEsc  Pause"
var encounter_label: Label
var encountered_species := {}
var encounter_remaining := 0.0
var encounter_scan := 0.0
const ENCOUNTER_DURATION := 3.0
var toast_time=0.0
var debug_enabled=false
var coverage_enabled=false

class CoverageMap extends Control:
 const MAPPED=Color(.32,.49,.48)
 const READY=Color(.59,.85,.45)
 const BLOCKED=Color(.96,.43,.34)
 const LEGEND=[["Mapped",MAPPED],["Ground ready",READY],["Blocked",BLOCKED]]
 const REDRAW_INTERVAL=.1

 var world:TiledMeshWorld
 var cell_bounds:Rect2i
 var marker_cell=Vector2.ZERO
 var elapsed=0.0

 func update_map(delta:float,incoming:TiledMeshWorld,point:Vector3):
  if world!=incoming:
   world=incoming
   var low:Vector2i=world.tiles.keys()[0]
   var high=low
   for cell:Vector2i in world.tiles:
    low=low.min(cell)
    high=high.max(cell)
   cell_bounds=Rect2i(low,high-low+Vector2i.ONE)
   elapsed=REDRAW_INTERVAL
  marker_cell=Vector2(point.x,point.z)/float(world.manifest.tile_size)
  elapsed+=delta
  if elapsed>=REDRAW_INTERVAL:
   elapsed=0.0
   queue_redraw()

 func cell_color(cell:Vector2i)->Color:
  if world.failed_lods.get(cell,{}).has(0):return BLOCKED
  if world._ready_cell(cell):return READY
  return MAPPED

 func _draw():
  if not is_instance_valid(world) or not world.is_inside_tree():return
  var extent=Vector2(cell_bounds.size)
  var inner=size-Vector2(16,16)
  var tile_width=minf(inner.x/extent.x,inner.y/extent.y)
  var origin=(size-extent*tile_width)*.5
  var first=Vector2(cell_bounds.position)
  var gutter=minf(.8,tile_width*.12)
  draw_rect(Rect2(Vector2.ZERO,size),Color(.027,.065,.072))
  for cell:Vector2i in world.tiles:
   var top_left=origin+(Vector2(cell)-first)*tile_width
   draw_rect(Rect2(top_left,Vector2.ONE*tile_width).grow(-gutter*.5),cell_color(cell))
  var marker=(origin+(marker_cell-first)*tile_width).clamp(Vector2(6,6),size-Vector2(6,6))
  draw_circle(marker,5.0,Color(.027,.065,.072))
  draw_circle(marker,3.5,Color.WHITE)

func label(text,size=18,color=Color(.9,.94,.83)):
 var n=Label.new();n.text=text;n.add_theme_font_size_override("font_size",size);n.add_theme_color_override("font_color",color);return n

func panel():
 var n=PanelContainer.new();var style=StyleBoxFlat.new();style.bg_color=Color(.025,.08,.065,.88);style.corner_radius_top_left=14;style.corner_radius_top_right=14;style.corner_radius_bottom_left=14;style.corner_radius_bottom_right=14;style.content_margin_left=18;style.content_margin_right=18;style.content_margin_top=12;style.content_margin_bottom=12;n.add_theme_stylebox_override("panel",style);return n

func _ready():
 var root=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(root)
 var brand=panel();brand.position=Vector2(22,20);root.add_child(brand);var box=VBoxContainer.new();brand.add_child(box)
 box.add_child(label("F R O G  E X P L O R E R",23,Color(.89,.93,.65)))
 place_label=label("Woodland pond",16,Color(.65,.77,.64));box.add_child(place_label)
 if open_players.is_valid():
  player_button=Button.new()
  player_button.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
  player_button.focus_mode=Control.FOCUS_NONE
  player_button.tooltip_text="Players & saves"
  player_button.pressed.connect(open_players)
  box.add_child(player_button)
 travel_label=label("",13,Color(.88,.86,.66));box.add_child(travel_label)
 travel_label.custom_minimum_size.x=520;travel_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 # Keep required source artwork visible even when split-screen hides this HUD.
 credit_layer=CanvasLayer.new();credit_layer.layer=4;credit_layer.visible=false;get_parent().add_child.call_deferred(credit_layer)
 var credits=panel();credits.position=Vector2(22,130);credit_layer.add_child(credits);var credits_box=VBoxContainer.new();credits.add_child(credits_box)
 credit_text=label("",12);credit_text.custom_minimum_size.x=460;credit_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;credits_box.add_child(credit_text)
 credit_logos=HBoxContainer.new();credit_logos.add_theme_constant_override("separation",16);credits_box.add_child(credit_logos)
 var status=panel();status.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);status.position=Vector2(-345,20);status.custom_minimum_size=Vector2(323,105);root.add_child(status)
 var stack=VBoxContainer.new();status.add_child(stack);species_label=label("",20);state_label=label("",15);score_label=label("",15,Color(.88,.79,.42));stack.add_child(species_label);stack.add_child(state_label);size_label=label("",15,Color(.73,.87,.88));stack.add_child(size_label);stack.add_child(score_label)
 coverage_panel=panel();coverage_panel.visible=false;coverage_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.add_child(coverage_panel)
 coverage_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 coverage_panel.offset_left=-258;coverage_panel.offset_right=-22;coverage_panel.offset_top=176
 status.resized.connect(func():coverage_panel.position.y=status.position.y+status.size.y+8)
 var coverage_box=VBoxContainer.new();coverage_box.mouse_filter=Control.MOUSE_FILTER_IGNORE;coverage_panel.add_child(coverage_box)
 coverage_box.add_child(label("Map coverage · ● You",14))
 coverage_map=CoverageMap.new();coverage_map.custom_minimum_size=Vector2(200,160);coverage_map.mouse_filter=Control.MOUSE_FILTER_IGNORE
 coverage_box.add_child(coverage_map)
 var coverage_legend=HBoxContainer.new();coverage_legend.mouse_filter=Control.MOUSE_FILTER_IGNORE
 coverage_legend.add_theme_constant_override("separation",8);coverage_box.add_child(coverage_legend)
 for item in CoverageMap.LEGEND:coverage_legend.add_child(label(item[0],13,item[1]))
 gamepad_legend=panel();gamepad_legend.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT);gamepad_legend.position=Vector2(22,-148);gamepad_legend.visible=false;root.add_child(gamepad_legend)
 var cb=VBoxContainer.new();gamepad_legend.add_child(cb);cb.add_child(label("Gamepad:  X  Jump / flight    Y  Feed    A  React    B  Play",17));cb.add_child(label("LB  Characters    RB  Camera    Left stick  Move    Right stick  Strafe / altitude",14,Color(.68,.79,.68)))
 trigger_legend=label("",14,Color(.68,.79,.68));cb.add_child(trigger_legend)
 cb.add_child(label("L3  Trigger mode    Back  Travel    R3  Places / map    Start  Help",14,Color(.68,.79,.68)))
 cb.add_child(label("Extra controller: Start to join    F4: multiplayer",14,Color(.68,.79,.68)))
 keyboard_legend=label("",15)
 keyboard_legend.name="KeyboardLegend";keyboard_legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;keyboard_legend.mouse_filter=Control.MOUSE_FILTER_IGNORE;keyboard_legend.visible=false
 keyboard_legend.add_theme_color_override("font_outline_color",Color(.015,.025,.02,.95));keyboard_legend.add_theme_constant_override("outline_size",4)
 keyboard_legend.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 root.add_child(keyboard_legend)
 set_world_practice_controls("")
 connection_label=label("",13,Color(.64,.75,.65));connection_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);connection_label.position=Vector2(-330,-35);root.add_child(connection_label)
 notice_label=label("",18,Color(.95,.92,.64));notice_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);notice_label.position=Vector2(-260,-160);notice_label.size=Vector2(520,32);notice_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;root.add_child(notice_label)
 encounter_label = make_encounter_label(root)
 debug_label=label("",13);debug_label.position=Vector2(24,150);debug_label.visible=false;root.add_child(debug_label)
 help=panel();help.set_anchors_and_offsets_preset(Control.PRESET_CENTER);help.position=Vector2(-370,-310);help.custom_minimum_size=Vector2(740,620);help.visible=false;root.add_child(help)
 var hb=VBoxContainer.new();hb.add_theme_constant_override("separation",8);help.add_child(hb)
 hb.add_child(label("WELCOME TO THE WOODLAND POND",24,Color(.93,.92,.66)))
 hb.add_child(label("Move into a tree trunk to grab it automatically.",18))
 hb.add_child(label("Climbing: left stick up / down, right stick sideways.",17))
 hb.add_child(label("Swimming: right stick up / down changes depth.",17))
 hb.add_child(label("Mallard and goose: hold right stick down / K to dabble.",17))
 hb.add_child(label("X jumps from land, out of water, or away from a tree.",17))
 hb.add_child(label("LB opens characters. D-pad or left stick to browse, A to select. RB cycles views.",17))
 hb.add_child(label("Hold LT to grow; RT to shrink. Speed follows size.",17))
 hb.add_child(label("L3 / F3: size or ride triggers. LT balloon; RT convertible.",17))
 hb.add_child(label("Balloon: right stick up/down altitude, left/right strafe.",17))
 hb.add_child(label("X / Space: jump out    3: controlled exit    1 / 2: balloon / car.",17))
 hb.add_child(label("Keyboard",20,Color(.93,.92,.66)))
 hb.add_child(label("WASD / arrows: move / climb    Space / X: jump",17))
 hb.add_child(label("F / Y: catch a fly    V: croak    B / G: silly",17))
 hb.add_child(label("Tab / Q: characters    Arrows and Enter to choose    C: camera",17))
 hb.add_child(label("J / L or Z / E: strafe    I / K or PgUp / PgDn: swim",17))
 hb.add_child(label("Hold + / -: grow / shrink    0: normal size",17))
 hb.add_child(label("R: recover here    H: home pond    M: mute    F2: map / input details",17))
 hb.add_child(label("Back / T: random travel    R3 / N: places    Esc: cancel travel",16))
 hb.add_child(label("Esc / F1 / Start: resume",18,Color(.93,.92,.66)))
 hb.add_child(label("Extra controller: Start joins    F4: split screen / LAN options",16))

func toast(text):
 notice_label.text=text;toast_time=3.5

func make_encounter_label(parent: Control) -> Label:
 var caption := Label.new()
 caption.name = "WildlifeEncounter"
 caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 caption.add_theme_font_size_override("font_size",21)
 caption.add_theme_color_override("font_color",Color("#f8f2db"))
 caption.add_theme_color_override("font_outline_color",Color("#101c16"))
 caption.add_theme_constant_override("outline_size",8)
 parent.add_child(caption)
 caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 caption.offset_left = -168
 caption.offset_right = 168
 caption.offset_top = -70
 caption.offset_bottom = -40
 caption.hide()
 return caption

func update_encounter(delta: float, pilot: FrogPilot, can_observe: bool) -> void:
 encounter_remaining = maxf(0.0,encounter_remaining-delta)
 if encounter_remaining>0.0:
  return
 if encounter_label.visible:
  clear_encounter()
  return
 if not can_observe or pilot.woodland.field_guide==null:
  return
 encounter_scan -= delta
 if encounter_scan>0.0:
  return
 encounter_scan = .12
 var world := pilot.woodland
 var frog := world.to_local(pilot.global_position)
 var radius := clampf(.66+.45*sqrt(pilot.metrics.factor),.75,1.55)
 var species := world.field_guide.nearest(frog,world.global_position,radius,encountered_species)
 if species.is_empty():
  return
 encountered_species[species] = true
 encounter_label.text = species
 encounter_label.show()
 encounter_remaining = ENCOUNTER_DURATION

func clear_encounter() -> void:
 encounter_label.hide()
 encounter_label.text = ""
 encounter_remaining = 0.0
 encounter_scan = 0.0

func toggle_diagnostics():
 debug_enabled=not debug_enabled
 coverage_enabled=debug_enabled

func supports_coverage(world:WoodlandWorld)->bool:
 return visible and world is TiledMeshWorld

func _exit_tree():
 if is_instance_valid(credit_layer):credit_layer.queue_free()

func set_world_practice_controls(kind: String) -> void:
 world_practice_controls=kind
 match kind:
  "crossing":keyboard_legend.text=CROSSING_CONTROLS
  "forge":keyboard_legend.text=FORGE_CONTROLS
  "story":keyboard_legend.text=STORY_CONTROLS
  _:keyboard_legend.text=KEYBOARD_CONTROLS
 var legend_size:=keyboard_legend.get_combined_minimum_size()
 keyboard_legend.offset_left=-22-legend_size.x;keyboard_legend.offset_right=-22
 keyboard_legend.offset_top=-54-legend_size.y;keyboard_legend.offset_bottom=-54

func update(delta,pilot,camera,controls,link):
 keyboard_legend.visible=controls.device<0
 gamepad_legend.visible=controls.device>=0 and world_practice_controls.is_empty()
 toast_time=maxf(0,toast_time-delta)
 if toast_time==0:notice_label.text=""
 species_label.text=pilot.character_name()
 var mode={"LAND":"On land","WADE":"Wading","CLIMB":"Climbing","FLY":"Flying"}.get(pilot.mode,pilot.mode)
 if pilot.mode=="FLY" and pilot.bird_flight.approaching:mode="Landing · X / Space to cancel"
 if pilot.mode=="SWIM":mode="Swimming · %.2f m deep"%maxf(0,pilot.woodland.water_depth_at(pilot.global_position))
 if pilot.mode=="SWIM" and pilot.animal_avatar and pilot.animal_avatar.surface_swimmer():
  mode="Dabbling" if pilot.swim_dabble>.15 else ("Paddling · K to dabble" if controls.device<0 else "Paddling · Right stick down to dabble")
 if pilot.swim_jump_pending:mode="Rising to jump"
 state_label.text=mode+"\n"+ExplorerCamera.NAMES[camera.view_mode]
 var walk_speed: float=pilot.metrics.walk_speed()*(pilot.animal_avatar.resting_speed() if pilot.animal_avatar else 1.0)
 size_label.text="Size %.2fx  |  Walk %.2f m/s"%[pilot.metrics.factor,walk_speed]
 if pilot.mode in ["FLY","SWIM"]:
  var speed: float = pilot.velocity.length() if pilot.mode=="SWIM" else Vector2(pilot.velocity.x,pilot.velocity.z).length()
  var motion := "Flight" if pilot.mode=="FLY" else "Swim"
  size_label.text="Size %.2fx  |  %s %.2f m/s"%[pilot.metrics.factor,motion,speed]
 if pilot.resize_blocked:size_label.text+="  (blocked)"
 var rides=pilot.rides
 trigger_legend.text="LT  Balloon    RT  Convertible    X  Jump out" if rides and rides.enabled else "LT  Grow    RT  Shrink    Hold both equally to keep size"
 if rides and rides.active():
  var ride_text="Convertible · %.0f km/h"%(absf(rides.speed)*3.6)
  if rides.kind=="BALLOON":ride_text="Helium balloon · %.0f km/h · %.1f m above ground"%[Vector2(rides.body.velocity.x,rides.body.velocity.z).length()*3.6,rides.state().ride_altitude_m]
  elif rides.kind=="PARACHUTE":ride_text="Parachuting · %.0f m/s down · LT balloon · car after landing"%maxf(0,-rides.body.velocity.y)
  elif rides.kind=="COAST":ride_text="Coasting · %.0f km/h"%(rides.speed*3.6)
  state_label.text=ride_text+"\n"+ExplorerCamera.NAMES[camera.view_mode]
  size_label.text="Ride triggers · L3 / F3 switches controls"
 elif rides and rides.enabled:size_label.text+="  |  Ride triggers"
 score_label.text="Flies caught  %02d"%pilot.flies_caught
 connection_label.text=("ROS 2 connected" if link.connected else "Local play · ROS 2 offline")+"  /  "+("Gamepad" if controls.device>=0 else "Keyboard")
 debug_label.visible=debug_enabled
 coverage_panel.visible=coverage_enabled and supports_coverage(pilot.woodland)
 if coverage_panel.visible:
  var actor:Node3D=rides.body if rides and is_instance_valid(rides.body) else pilot
  coverage_map.update_map(delta,pilot.woodland,actor.position)
 if debug_enabled:debug_label.text="%s\nAxes: %s\nButtons: %s\nAnimation: %s  /  %.0f FPS"%[ExplorerGamepadProfile.diagnostics(controls.device_profile),str(controls.raw_axes),str(controls.raw_buttons),pilot.current_clip,Engine.get_frames_per_second()]
 if debug_enabled and pilot.woodland is TiledMeshWorld:
  var stream=pilot.woodland.streaming_state()
  debug_label.text+="\nScenery: %d/%d tiles, %d pending"%[stream.resident,stream.total,stream.pending]
  if stream.unavailable_cells>0:
   debug_label.text+="\nTiles with load errors: %d\n%s"%[stream.unavailable_cells,stream.error]

func update_place(travel:WorldTravel):
 var item=travel.place(travel.current_id)
 place_label.text=str(item.get("name","Woodland pond"))
 travel_label.text=(travel.message+"  %d%%"%int(travel.progress*100)) if travel.busy else str(item.get("attribution",""))
 if not item.get("credit_logos",[]).is_empty() and not travel.busy:travel_label.text=""
 if credit_place!=travel.current_id:
  credit_place=travel.current_id
  for child in credit_logos.get_children():credit_logos.remove_child(child);child.queue_free()
  for path in item.get("credit_logos",[]):
   if not ResourceLoader.exists(str(path)):continue
   var image=TextureRect.new();image.texture=load(str(path));image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.custom_minimum_size=Vector2(140,40);credit_logos.add_child(image)
  credit_text.text=str(item.get("attribution",""));credit_layer.visible=credit_logos.get_child_count()>0
  debug_label.position.y=260 if credit_layer.visible else 150
