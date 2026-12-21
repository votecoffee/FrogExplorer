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
var gamepad_legend:PanelContainer
var trigger_legend:Label
var world_practice_controls := ""
var open_players:Callable
var open_menu:Callable
var menu_button:Button
var player_button:Button
var encounter_label: Label
var encountered_species := {}
var encounter_visit := {}
var encounter_remaining := 0.0
var encounter_scan := 0.0
const ENCOUNTER_DURATION := 3.0
const ENCOUNTER_EXIT_MARGIN := .40
const Hunt = preload("res://scripts/woodland_hunt.gd")
const HabitatBanner = preload("res://scripts/woodland_habitat_banner.gd")
const HabitatData = preload("res://scripts/woodland_habitats.gd")
const Celebration = preload("res://scripts/activities/echo_valley_celebration.gd")
const ENTRY_DELAY := .32
const BANNER_DURATION := 3.2
const HUNT_CELEBRATION := 3.6
var hunt := Hunt.new()
var habitat_id := &""
var habitat_pending := &""
var habitat_wait := 0.0
var habitat_time := 0.0
var hunt_scan := 0.0
var celebration_time := 0.0
var habitat_banner: HabitatBanner
var hunt_progress: Label
var hunt_chime: AudioStreamPlayer
const TRACKING_SCAN_INTERVAL := .20
const TRACKING_ARROWS := ["↑","↗","→","↘","↓","↙","←","↖"]
var tracking_label: Label
var tracked_species := ""
var tracking_scan := 0.0
var tracking_position: Variant = null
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

func make_menu_button() -> Button:
 var button := Button.new()
 button.name = "OpenGameMenu"
 button.text = "Menu  ·  Esc"
 button.custom_minimum_size = Vector2(118, 32)
 button.focus_mode = Control.FOCUS_NONE
 button.tooltip_text = "Open the game menu with Esc or Start"
 button.add_theme_font_size_override("font_size", 17)
 for state in ["font_color", "font_hover_color", "font_pressed_color"]:
  button.add_theme_color_override(state, Color("#1b2519"))
 var normal := StyleBoxFlat.new()
 normal.bg_color = Color("#f0cf8e")
 normal.set_corner_radius_all(6)
 var hover := normal.duplicate() as StyleBoxFlat
 hover.bg_color = normal.bg_color.lightened(.20)
 var pressed := normal.duplicate() as StyleBoxFlat
 pressed.bg_color = normal.bg_color.darkened(.14)
 button.add_theme_stylebox_override("normal", normal)
 button.add_theme_stylebox_override("hover", hover)
 button.add_theme_stylebox_override("pressed", pressed)
 button.pressed.connect(open_menu)
 return button

func _ready():
 var root=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(root)
 var brand=panel();brand.position=Vector2(22,20);root.add_child(brand);var box=VBoxContainer.new();brand.add_child(box)
 box.add_child(label("F R O G  E X P L O R E R",23,Color(.89,.93,.65)))
 place_label=label("Woodland pond",16,Color(.65,.77,.64));box.add_child(place_label)
 var links:=HBoxContainer.new()
 box.add_child(links)
 if open_menu.is_valid():
  menu_button=make_menu_button()
  links.add_child(menu_button)
 if open_players.is_valid():
  player_button=Button.new()
  player_button.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
  player_button.focus_mode=Control.FOCUS_NONE
  player_button.tooltip_text="Players & saves"
  player_button.pressed.connect(open_players)
  links.add_child(player_button)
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
 cb.add_child(label("L3  Trigger mode    Back  Travel    R3  Places / map    Start  Menu",14,Color(.68,.79,.68)))
 cb.add_child(label("Extra controller: Start to join    F4: multiplayer",14,Color(.68,.79,.68)))
 connection_label=label("",13,Color(.64,.75,.65));connection_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);connection_label.position=Vector2(-330,-35);root.add_child(connection_label)
 notice_label=label("",18,Color(.95,.92,.64));notice_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);notice_label.position=Vector2(-260,-160);notice_label.size=Vector2(520,32);notice_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;root.add_child(notice_label)
 encounter_label = make_encounter_label(root)
 tracking_label = make_tracking_label(root)
 habitat_banner = make_habitat_banner(root)
 hunt_progress = make_hunt_progress(root)
 hunt_chime = AudioStreamPlayer.new()
 hunt_chime.volume_db = -16.0
 add_child(hunt_chime)
 debug_label=label("",13);debug_label.position=Vector2(24,150);debug_label.visible=false;root.add_child(debug_label)

func toast(text):
 notice_label.text=text;toast_time=3.5

func make_encounter_label(parent: Control, species_notice := true) -> Label:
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
 if species_notice:
  caption.anchor_top = .74
  caption.anchor_bottom = .74
  caption.offset_left = -204
  caption.offset_right = 204
  caption.offset_top = -21
  caption.offset_bottom = 21
  caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
  var background := StyleBoxFlat.new()
  background.bg_color = Color("#15261ef2")
  background.border_color = Color("#adc496")
  background.set_border_width_all(1)
  background.set_corner_radius_all(8)
  background.content_margin_left = 12
  background.content_margin_right = 12
  caption.add_theme_stylebox_override("normal",background)
  caption.add_theme_constant_override("outline_size",3)
 caption.hide()
 return caption

func make_habitat_banner(parent: Control, split := false) -> HabitatBanner:
 var banner := HabitatBanner.new()
 banner.split = split
 parent.add_child(banner)
 return banner

func make_hunt_progress(parent: Control) -> Label:
 var caption := make_encounter_label(parent,false)
 caption.name = "ScavengerHuntProgress"
 caption.add_theme_font_size_override("font_size",16)
 caption.offset_top = -101.0
 caption.offset_bottom = -73.0
 return caption

func update_woodland(delta: float, pilot: FrogPilot, can_observe: bool) -> void:
 var world := pilot.woodland
 var index = world.wildlife_habitats
 if index==null:
  habitat_id = &""
  habitat_pending = &""
  habitat_time = 0.0
  celebration_time = 0.0
  habitat_banner.hide()
  hunt_progress.hide()
  return
 habitat_time = maxf(0.0,habitat_time-delta)
 celebration_time = maxf(0.0,celebration_time-delta)
 var point := world.to_local(pilot.global_position)
 if can_observe:
  var region: StringName = index.region_at(Vector2(point.x,point.z))
  if region!=habitat_pending:
   habitat_pending = region
   habitat_wait = ENTRY_DELAY
  elif region!=habitat_id:
   habitat_wait -= delta
   if habitat_wait<=0.0:
    habitat_id = region
    habitat_time = BANNER_DURATION
  hunt_scan -= delta
  if hunt_scan<=0.0 and not hunt.targets.is_empty() and not hunt.complete():
   hunt_scan = .18
   var radius := clampf(.66+.45*sqrt(pilot.metrics.factor),.75,1.55)
   var noticed := hunt.observe(world.field_guide,point,world.global_position,radius)
   if not noticed.is_empty():
    if tracked_species in noticed:track_species("")
    if hunt.complete():
     celebration_time = HUNT_CELEBRATION
     if DisplayServer.get_name()!="headless":
      if hunt_chime.stream==null:hunt_chime.stream = Celebration._make_chime()
      hunt_chime.play()
    else:
     toast("Found "+", ".join(noticed))
 apply_woodland_banner(habitat_banner)
 hunt_progress.visible = not hunt.targets.is_empty() and not hunt.complete()
 if hunt_progress.visible:
  hunt_progress.text = "Scavenger hunt   %d / %d  ·  Field Guide" % [hunt.found.size(),hunt.targets.size()]

func apply_woodland_banner(banner: HabitatBanner) -> void:
 if celebration_time>0.0:
  banner.show_notice("Scavenger Hunt Complete!",celebration_time,HUNT_CELEBRATION-celebration_time)
 else:
  var details: Array = HabitatData.PRESENTATION.get(habitat_id,["", &""])
  banner.show_notice(details[0],habitat_time,HabitatBanner.BURST_LENGTH)

func update_encounter(delta: float, pilot: FrogPilot, can_observe: bool) -> void:
 var world := pilot.woodland
 if world.field_guide==null:
  clear_encounter()
  return
 if not can_observe:
  encounter_label.hide()
  return
 encounter_remaining = maxf(0.0,encounter_remaining-delta)
 encounter_label.visible = encounter_remaining>0.0
 if not encounter_label.visible:
  encounter_label.text = ""
 encounter_scan -= delta
 if encounter_scan>0.0:
  return
 encounter_scan = .12
 var frog := world.to_local(pilot.global_position)
 frog.y += minf(.20,.11*pilot.metrics.factor)
 var radius := clampf(.96+.56*sqrt(pilot.metrics.factor),1.07,2.20)
 var distances := world.field_guide.near_distances(frog,world.global_position,radius+ENCOUNTER_EXIT_MARGIN)
 # A sighting becomes eligible again once the player has left its wider range.
 for species in encounter_visit.keys():
  if not distances.has(species):
   encounter_visit.erase(species)
 if encounter_remaining>0.0:
  return
 var choice := ""
 var closest := radius*radius
 var new_species := false
 for species: String in distances:
  var gap: float = distances[species]
  if encounter_visit.has(species) or gap>=radius*radius:
   continue
  var fresh := not encountered_species.has(species)
  if (fresh and not new_species) or (fresh==new_species and gap<closest):
   choice = species
   closest = gap
   new_species = fresh
 if choice.is_empty():
  return
 encounter_visit[choice] = true
 encountered_species[choice] = true
 encounter_label.text = choice
 encounter_label.show()
 encounter_remaining = ENCOUNTER_DURATION

func make_tracking_label(parent: Control, split := false) -> Label:
 var caption := make_encounter_label(parent,false)
 caption.name = "WildlifeTracking"
 caption.add_theme_font_size_override("font_size",17 if split else 22)
 caption.add_theme_color_override("font_color",Color("#f1cf8a"))
 caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if split else Control.PRESET_CENTER_TOP)
 caption.offset_left = -150 if split else -235
 caption.offset_right = 150 if split else 235
 caption.offset_top = -112 if split else 148
 caption.offset_bottom = -74 if split else 186
 return caption

func track_species(species: String) -> void:
 tracked_species = species
 tracking_scan = 0.0
 tracking_position = null
 tracking_label.hide()

func update_tracking(delta: float, pilot: FrogPilot, camera: Camera3D) -> void:
 if tracked_species.is_empty():
  return
 var world := pilot.woodland
 tracking_scan -= delta
 if tracking_scan<=0.0:
  tracking_scan = TRACKING_SCAN_INTERVAL
  tracking_position = world.field_guide.nearest_position(tracked_species,pilot.global_position,world) if world.field_guide!=null else null
 if tracking_position is Vector3:
  tracking_label.text = tracking_caption(pilot.global_position,tracking_position,camera.global_basis.x)
 else:
  tracking_label.text = "Looking for "+tracked_species+"…"
 tracking_label.show()

func tracking_caption(point: Vector3, target: Vector3, view_right: Vector3) -> String:
 var offset := target-point
 var distance := offset.length()
 if distance<=1.0:
  return "●  %s  ·  Nearby" % tracked_species
 var flat := Vector3(offset.x,0.0,offset.z)
 var height := absf(offset.y)
 var horizontal := flat.length()
 var elevation := ""
 if horizontal<.5 or (height>1.0 and height>horizontal*.35):
  elevation = "  ·  %d m %s" % [roundi(height),"above" if offset.y>0.0 else "below"]
 var arrow := ""
 if horizontal>=.5:
  var right := Vector3(view_right.x,0.0,view_right.z).normalized()
  var forward := Vector3.UP.cross(right)
  var angle := atan2(flat.dot(right),flat.dot(forward))
  arrow = TRACKING_ARROWS[posmod(roundi(angle/(PI/4.0)),TRACKING_ARROWS.size())]+"  "
 return "%s%s  ·  %d m%s" % [arrow,tracked_species,roundi(distance),elevation]

func clear_encounter() -> void:
 encounter_label.hide()
 encounter_label.text = ""
 encounter_remaining = 0.0
 encounter_scan = 0.0
 encounter_visit.clear()

func toggle_diagnostics():
 debug_enabled=not debug_enabled
 coverage_enabled=debug_enabled

func supports_coverage(world:WoodlandWorld)->bool:
 return visible and world is TiledMeshWorld

func _exit_tree():
 if is_instance_valid(credit_layer):credit_layer.queue_free()

func set_world_practice_controls(kind: String) -> void:
 world_practice_controls=kind

func update(delta,pilot,camera,controls,link):
 gamepad_legend.visible=controls.device>=0 and world_practice_controls.is_empty()
 toast_time=maxf(0,toast_time-delta)
 if toast_time==0:notice_label.text=""
 species_label.text=pilot.character_name()
 var mode={"LAND":"On land","WADE":"Wading","CLIMB":"Climbing","FLY":"Flying"}.get(pilot.mode,pilot.mode)
 if pilot.mode=="FLY" and pilot.bird_flight.approaching:mode="Landing · X / Space to cancel"
 if pilot.mode=="SWIM":mode="Swimming · %.2f m deep"%maxf(0,pilot.woodland.water_depth_at(pilot.global_position))
 if pilot.mode=="SWIM" and pilot.animal_avatar and pilot.animal_avatar.surface_swimmer():
  mode="Dabbling" if pilot.swim_dabble>.15 else ("Paddling · K to dabble" if controls.device<0 else "Paddling · Right stick down to dabble")
 var bed_walk: bool = pilot.mode=="SWIM" and pilot.animal_avatar and pilot.animal_avatar.controls.get("swim")=="bottom"
 if bed_walk:
  mode="Tail flip" if pilot.action_name=="Wildlife_Burst" and pilot.action_timer>0. else "Walking on the lakebed"
 if pilot.swim_jump_pending:mode="Rising to jump"
 state_label.text=mode+"\n"+ExplorerCamera.NAMES[camera.view_mode]
 var walk_speed: float=pilot.metrics.walk_speed()*(pilot.animal_avatar.resting_speed() if pilot.animal_avatar else 1.0)
 size_label.text="Size %.2fx  |  Walk %.2f m/s"%[pilot.metrics.factor,walk_speed]
 if pilot.mode in ["FLY","SWIM"]:
  var speed: float = pilot.velocity.length() if pilot.mode=="SWIM" else Vector2(pilot.velocity.x,pilot.velocity.z).length()
  var motion := "Flight" if pilot.mode=="FLY" else ("Lakebed" if bed_walk else "Swim")
  size_label.text="Size %.2fx  |  %s %.2f m/s"%[pilot.metrics.factor,motion,speed]
 if pilot.resize_blocked:size_label.text+="  (blocked)"
 var rides=pilot.rides
 trigger_legend.text="LT  %s    RT  Convertible" % rides.air_action_label() if rides and rides.enabled else "LT  Grow    RT  Shrink    Hold both equally to keep size"
 if rides and rides.active():
  var ride_text="Convertible · %.0f km/h"%(absf(rides.speed)*3.6)
  if rides.kind=="BALLOON":ride_text="Helium balloon · %.0f km/h · %.1f m above ground"%[Vector2(rides.body.velocity.x,rides.body.velocity.z).length()*3.6,rides.state().ride_altitude_m]
  elif rides.kind=="PARACHUTE":ride_text="Parachuting · %.0f m/s down · LT %s · car after landing"%[maxf(0,-rides.body.velocity.y),rides.air_action_label()]
  elif rides.kind=="COAST":ride_text="Coasting · %.0f km/h"%(rides.speed*3.6)
  state_label.text=ride_text+"\n"+ExplorerCamera.NAMES[camera.view_mode]
  size_label.text="Ride triggers · L3 / F3 switches controls"
 elif rides and rides.enabled:size_label.text+="  |  Ride triggers"
 score_label.text=pilot.food_score()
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
