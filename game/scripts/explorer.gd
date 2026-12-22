extends Node3D

const POND_AMBIENCE_BUS=WoodlandWorld.POND_AMBIENCE_BUS
const Soundscape = preload("res://scripts/woodland_soundscape.gd")
const HabitatData = preload("res://scripts/woodland_habitats.gd")
const AMBIENCE_DRY_DB=-17.0
const AMBIENCE_WET_DB=-27.0
const AMBIENCE_DRY_CUTOFF=20000.0
const AMBIENCE_WET_CUTOFF=950.0
const PlayerSaves=preload("res://scripts/player_saves.gd")
const PlayerSaveMenu=preload("res://scripts/player_save_menu.gd")
const NEXT_PLAYER_SLOT=&"frog_next_player_slot"

var woodland:WoodlandWorld
var controls:ExplorerControls
var pilot:FrogPilot
var camera_rig:ExplorerCamera
var rides:ExplorerRides
var travel:WorldTravel
var travel_menu:ExplorerTravelMenu
var character_picker:CanvasLayer
var hud:ExplorerHUD
var ros:ExplorerRosLink
var ambience:AudioStreamPlayer
var soundscape: Soundscape
var pond_ambience_active := true
var ambience_bus=-1
var ambience_filter:AudioEffectLowPassFilter
var ambience_water_blend=-1.0
var marker:Label3D
var party:ExplorerParty
var activities:CanvasLayer
const PlaceMap=preload("res://scripts/place_map.gd")
var place_map:PlaceMap
var player_saves:=PlayerSaves.new()
var player_menu:PlayerSaveMenu
var player_slot:=1
var paused_before_player_menu:=false
var saved_player_settings:Dictionary={}
var pending_character_key: String
const Activities=preload("res://scripts/activities/activities.gd")
const CharacterPicker=preload("res://scripts/character_picker.gd")
const GameMenu=preload("res://scripts/game_menu.gd")
var game_menu:GameMenu
const FieldGuidePopup=preload("res://scripts/woodland_field_guide_popup.gd")
var field_guide_popup:FieldGuidePopup
var pending_species_click := {}
var clock=0.0
var pending_events=[]
var quitting=false
var quit_frames=0
var frames=0

func _ready():
 get_tree().auto_accept_quit=false
 player_menu=PlayerSaveMenu.new()
 player_menu.saves=player_saves
 add_child(player_menu)
 var switching:=get_tree().has_meta(NEXT_PLAYER_SLOT)
 if switching:
  player_slot=int(get_tree().get_meta(NEXT_PLAYER_SLOT))
  get_tree().remove_meta(NEXT_PLAYER_SLOT)
 elif WorldTravel.saves_enabled(OS.get_cmdline_user_args()) and player_saves.slots().size()>1:
  player_menu.open()
  player_slot=await player_menu.chosen
  player_menu.hide()
 player_menu.chosen.connect(_switch_player)
 player_menu.canceled.connect(_close_player_menu)
 woodland=WoodlandWorld.new();woodland.name="Woodland";add_child(woodland)
 controls=ExplorerControls.new();add_child(controls)
 ros=ExplorerRosLink.new();ros.input=controls;add_child(ros)
 pilot=FrogPilot.new();pilot.name="Frog";pilot.woodland=woodland;pilot.controls=controls;pilot.event_occurred.connect(_event);add_child(pilot);pilot.reset_position()
 camera_rig=ExplorerCamera.new();camera_rig.pilot=pilot;camera_rig.woodland=woodland;pilot.camera_rig=camera_rig;add_child(camera_rig)
 hud=ExplorerHUD.new();hud.open_players=open_player_menu;hud.open_menu=open_game_menu.bind(self);add_child(hud)
 hud.toast("Vernal Pond • Follow the northeast trail to Woodland Lake.")
 marker=Label3D.new();marker.text="F / Y";marker.font_size=42;marker.pixel_size=.003;marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.modulate=Color(1,.88,.28);marker.outline_size=10;marker.visible=false;add_child(marker)
 ambience=AudioStreamPlayer.new();add_child(ambience)
 ambience_bus=AudioServer.get_bus_index(POND_AMBIENCE_BUS)
 if ambience_bus>=0 and AudioServer.get_bus_effect_count(ambience_bus)>0:
  ambience.bus=POND_AMBIENCE_BUS
  ambience_filter=AudioServer.get_bus_effect(ambience_bus,0) as AudioEffectLowPassFilter
 soundscape=Soundscape.new();add_child(soundscape)
 _update_pond_audio(0.0)
 # The headless audio driver has no output and can retain this looping stream at exit.
 if DisplayServer.get_name() != "headless" and ResourceLoader.exists("res://assets/audio/woodland.wav"):
  ambience.stream=load("res://assets/audio/woodland.wav");ambience.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;ambience.stream.loop_end=int(ambience.stream.get_length()*ambience.stream.mix_rate);ambience.play()
 travel=WorldTravel.new();travel.game=self;travel.save_root=player_saves.folder(player_slot);add_child(travel)
 travel_menu=ExplorerTravelMenu.new();travel_menu.game=self;add_child(travel_menu)
 rides=ExplorerRides.new();rides.game=self;rides.pilot=pilot;rides.controls=controls;pilot.rides=rides;add_child(rides)
 place_map=PlaceMap.new();place_map.game=self;add_child(place_map)
 party=ExplorerParty.new();party.game=self;add_child(party)
 activities=Activities.new();activities.game=self;add_child(activities)
 character_picker=CharacterPicker.new();character_picker.game=self;add_child(character_picker)
 game_menu=GameMenu.new();game_menu.game=self;add_child(game_menu)
 game_menu.action_chosen.connect(_run_menu_action)
 field_guide_popup=FieldGuidePopup.new();add_child(field_guide_popup)
 travel_menu.return_to_travel.connect(func(action:String):open_game_menu(self,false,action))
 _refresh_player_button()
 travel.changed.connect(_refresh_player_button)
 travel.changed.connect(func():
  if travel.busy:field_guide_popup.close())
 if travel.persist_history:
  _apply_player_settings()
  var settings_autosave:=Timer.new()
  settings_autosave.wait_time=.5
  settings_autosave.timeout.connect(_save_player_settings)
  add_child(settings_autosave)
  settings_autosave.start()
 if switching:hud.toast("Now playing as "+player_saves.title(player_slot)+".")
 else:_arguments()

func open_game_menu(slot:Node3D, guide_only:=false, travel_action:="") -> void:
 if quitting or game_menu.visible or player_menu.visible or character_picker.visible:return
 if party.menu.visible or activities.editor_open() or field_guide_popup.visible or place_map.visible:return
 if travel_menu.visible:travel_menu.close()
 game_menu.open(slot,guide_only,travel_action)

func menu_action_available(slot:Node3D, action:String) -> bool:
 if GameMenu.TRAVEL_FILTERS.has(action):return party.can_travel(slot) and not travel.busy
 match action:
  "players":return slot==self and party.records.size()==1 and party.lan.role=="local" and not travel.busy
  "multiplayer","speech_recordings","speech_recordings_on","speech_recordings_off":return slot==self
  "travel_random","travel_home":return party.can_travel(slot) and not travel.busy
  "travel_cancel":return party.can_travel(slot) and travel.busy
  "next_frog":return not travel.busy
  "field_guide":return not travel.busy
  "species_labels":return not travel.busy
  "place_map":return not travel.busy
  _:return true

func _run_menu_action(slot:Node3D, action:String) -> void:
 if not menu_action_available(slot,action):return
 if GameMenu.TRAVEL_FILTERS.has(action):travel_menu.open(GameMenu.TRAVEL_FILTERS[action],action)
 elif action=="place_map":place_map.open(slot)
 elif action=="multiplayer":party.toggle_menu()
 elif action.begins_with("species_labels_"):
  var mode := action.trim_prefix("species_labels_")
  for record in party.local_records():record.slot.hud.species_labels.set_mode(mode)
  _save_player_settings()
 elif action in GameMenu.SPEECH_RECORDINGS:
  var previous: bool = activities.echo.save_recordings
  activities.echo.save_recordings = action == "speech_recordings_on"
  if _save_player_settings()!=OK:
   activities.echo.save_recordings = previous
   hud.toast("Couldn’t save the speech recording setting.")
 else:slot.controls.pending.append(action)

func _can_open_field_guide() -> bool:
 return not (quitting or travel.busy or field_guide_popup.visible or game_menu.visible
  or character_picker.visible or travel_menu.visible or place_map.visible or player_menu.visible
  or party.menu.visible or activities.editor_open())

func open_field_guide(slot: Node3D, species := "") -> void:
 if not _can_open_field_guide():return
 var nearby: Array[String] = []
 if woodland.field_guide!=null:
  var radius := clampf(2.5*sqrt(slot.pilot.metrics.factor),1.5,4.0)
  nearby = woodland.field_guide.nearby(woodland.to_local(slot.pilot.global_position),woodland.global_position,radius)
 field_guide_popup.open(slot,nearby,species)

func _unhandled_input(event: InputEvent) -> void:
 if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT or not event.pressed or not event.double_click:
  return
 if not field_guide_popup or not _can_open_field_guide() or woodland.field_guide==null:
  return
 if party.panels.is_empty():
  pending_species_click = {"slot":self, "point":event.position}
 else:
  for panel in party.panels:
   var surface: Control = panel.container
   var point: Vector2 = surface.get_global_transform_with_canvas().affine_inverse()*event.position
   if Rect2(Vector2.ZERO,surface.size).has_point(point):
    var viewport: SubViewport = panel.viewport
    pending_species_click = {"slot":panel.record.slot, "point":point*Vector2(viewport.size)/surface.size}
    break
 if not pending_species_click.is_empty():get_viewport().set_input_as_handled()

func _open_clicked_species() -> void:
 if pending_species_click.is_empty():return
 var click := pending_species_click
 pending_species_click = {}
 if not is_instance_valid(click.slot) or not _can_open_field_guide():return
 var species := ExplorerHUD.SpeciesLabels.species_at(click.slot.pilot,click.slot.camera_rig,click.point)
 if not species.is_empty():open_field_guide(click.slot,species)

func open_player_menu() -> void:
 if quitting or player_menu.visible or game_menu.visible or field_guide_popup.visible:return
 if character_picker.visible or activities.editor_open() or party.menu.visible or place_map.visible:return
 if travel.busy or party.records.size()!=1 or party.lan.role!="local":
  var message:="Switch players in a local solo session between trips."
  if travel_menu.visible:travel_menu.details.text=message
  else:hud.toast(message)
  return
 if travel_menu.visible:travel_menu.close()
 paused_before_player_menu=pilot.paused
 pilot.paused=true
 controls.neutralize()
 player_menu.open(player_slot,controls.device)

func _close_player_menu() -> void:
 pilot.paused=paused_before_player_menu
 controls.neutralize()
 _refresh_player_button()

func _refresh_player_button() -> void:
 hud.player_button.text=player_saves.title(player_slot)
 hud.player_button.visible=travel.current_id=="home_woodland_pond"

func _switch_player(slot: int) -> void:
 if quitting or not player_saves.exists(slot):return
 activities.flush_progress()
 if activities.progress.flush()!=OK or _save_player_settings()!=OK:
  player_menu.show_error("Couldn’t save this player’s changes. Try again before switching.")
  return
 quitting=true
 _stop_session()
 get_tree().set_meta(NEXT_PLAYER_SLOT,slot)
 if get_tree().reload_current_scene()!=OK:
  get_tree().remove_meta(NEXT_PLAYER_SLOT)
  quitting=false
  player_menu.show_error("Couldn’t switch players. Close and reopen FrogExplorer.")

func _apply_player_settings() -> void:
 var settings:=player_saves.read_settings(player_slot)
 var camera:Variant=settings.get("camera",0)
 if camera is float or camera is int:
  camera_rig.view_mode=int(camera) if camera>=0 and camera<ExplorerCamera.NAMES.size() else 0
 var category:Variant=settings.get("random_travel","any")
 if category in ExplorerTravelMenu.CATEGORIES:travel.category=category
 rides.enabled=settings.get("ride_triggers",false)==true
 controls.vehicle_triggers=rides.enabled
 AudioServer.set_bus_mute(0,settings.get("muted",false)==true)
 hud.debug_enabled=settings.get("diagnostics",false)==true
 hud.coverage_enabled=settings.get("coverage",false)==true
 hud.species_labels.set_mode(str(settings.get("species_labels","timed")))
 activities.echo.save_recordings = settings.get("speech_recordings",false) == true
 hud.clear_encounter()
 var saved_character := str(settings.get("character",""))
 var index := FrogPilot.character_for_key(saved_character)
 pending_character_key=""
 if not FrogPilot.character_playable(index):
  pending_character_key=saved_character
  index=0
 pilot.select_character(index)
 hud.hunt.restore(settings.get("woodland_hunt",{}),woodland.field_guide)
 saved_player_settings=_current_player_settings()

func _current_player_settings() -> Dictionary:
 return {
  "character":pending_character_key if not pending_character_key.is_empty() else FrogPilot.character_key(pilot.character_index()),
  "camera":camera_rig.view_mode,
  "ride_triggers":rides.enabled, "muted":AudioServer.is_bus_mute(0),
  "random_travel":travel.category, "diagnostics":hud.debug_enabled, "coverage":hud.coverage_enabled,
  "woodland_hunt":hud.hunt.snapshot(), "species_labels":hud.species_labels.mode,
  "speech_recordings":activities.echo.save_recordings
 }

func _save_player_settings() -> Error:
 if not travel or not travel.persist_history:return OK
 var settings:=_current_player_settings()
 if settings==saved_player_settings:return OK
 var result:=player_saves.write_settings(player_slot,settings)
 if result==OK:saved_player_settings=settings
 return result

func _arguments():
 var args=OS.get_cmdline_user_args()
 if "--smoke" in args:_smoke.call_deferred()
 if "--travel-smoke" in args:_travel_smoke.call_deferred()
 if "--size-smoke" in args:_size_smoke.call_deferred()
 if "--ride-smoke" in args:_ride_smoke.call_deferred()
 if "--activity-smoke" in args:_activity_smoke.call_deferred()
 for arg in args:
  if arg.begins_with("--place="):travel.request.call_deferred(arg.trim_prefix("--place="))
  if arg.begins_with("--host="):party.lan.host.call_deferred(int(arg.trim_prefix("--host=")),"--lan-test" in args)
  if arg.begins_with("--join="):party.lan.join.call_deferred(arg.trim_prefix("--join="))
 for arg in args:
  if arg.begins_with("--capture="):_capture.call_deferred(arg.trim_prefix("--capture="))
  if arg.begins_with("--tour-capture="):_tour.call_deferred(arg.trim_prefix("--tour-capture="))
  if arg.begins_with("--quit-frames="):quit_frames=int(arg.trim_prefix("--quit-frames="))

func _physics_process(delta):
 if not controls:return
 _open_clicked_species()
 ros.poll();tick_player(self,delta)
 var target=pilot.food_target() if pilot.animal_avatar else pilot.fly_target()
 marker.visible=target>=0
 if marker.visible:
  var item: Node3D = woodland.forage.sites[target] if pilot.animal_avatar else woodland.flies[target].node
  marker.global_position=item.global_position+Vector3.UP*(.10*pilot.metrics.factor)
 marker.pixel_size=.003*pilot.metrics.factor

func tick_player(slot,_delta):
 var input=slot.controls;input.sample()
 if player_menu.visible:
  input.neutralize();return
 if place_map.locks(slot):
  input.neutralize();return
 if game_menu.visible and game_menu.owner_slot==slot:
  input.neutralize();return
 if field_guide_popup.visible and field_guide_popup.owner_slot==slot:
  input.neutralize();return
 if slot==self and activities.editor_open():
  input.neutralize();return
 if slot==self and party and party.menu.visible:
  for action in input.drain():
   if action=="help":party.toggle_menu()
  input.travel_requests.clear();input.size_requests.clear();return
 if character_picker.visible and character_picker.owner_slot==slot:
  input.neutralize();return
 if "controls" in input.pending:
  input.neutralize()
  open_game_menu(slot,true)
  return
 if "help" in input.pending:
  input.neutralize()
  if slot==self and travel_menu.visible:travel_menu.dismiss()
  elif travel.busy and slot==self and party.can_travel(slot):travel.cancel()
  else:open_game_menu(slot)
  return
 if "next_frog" in input.pending:
  input.pending.erase("next_frog")
  var record: Dictionary=party.record_for(slot)
  if not record.is_empty() and record.local and not character_picker.visible and not travel.busy and not field_guide_popup.visible:
   if travel_menu.visible:travel_menu.close()
   character_picker.open(slot)
   return
 if "field_guide" in input.pending:
  input.pending.erase("field_guide")
  var record: Dictionary = party.record_for(slot)
  if not record.is_empty() and record.local:
   open_field_guide(slot)
   if field_guide_popup.owner_slot==slot:return
 if "reveal_species" in input.pending:
  input.pending.erase("reveal_species")
  if _can_open_field_guide() and woodland.field_guide!=null:
   for record in party.local_records():record.slot.hud.species_labels.reveal()
 if party and party.lan.is_client():party.lan.route_local(slot);return
 slot.rides.sample_triggers()
 for id in input.travel_requests:
  if not party or party.can_travel(slot):travel.request(id)
  else:slot.hud.toast("Player 1 chooses travel for the whole group.")
 input.travel_requests.clear()
 for factor in input.size_requests:
  if not slot.pilot.paused:slot.pilot.try_resize(factor)
 input.size_requests.clear()
 for action in input.drain():
  if slot==self and travel_menu.visible and travel_menu.handle_action(action):continue
  if slot==self and activities.handle_action(action):continue
  if slot.rides.handle_action(action):continue
  if action in ["travel_random","travel_home","travel_menu","travel_cancel"] and party and not party.can_travel(slot):slot.hud.toast("Player 1 chooses travel for the whole group.");continue
  match action:
   "travel_random":travel.random_trip()
   "travel_home":
    if travel.busy:travel.cancel()
    travel.request("home_woodland_pond")
   "travel_menu":travel_menu.open()
   "players":
    if slot==self:open_player_menu()
   "travel_cancel":travel.cancel()
   "next_camera":slot.camera_rig.cycle();slot.hud.toast(ExplorerCamera.NAMES[slot.camera_rig.view_mode]);player_event(slot,"camera_switched",{"camera":ExplorerCamera.NAMES[slot.camera_rig.view_mode]})
   "mute":AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
   "debug":slot.hud.toggle_diagnostics()
   _:slot.pilot.request_action(action)

func choose_character(slot, index: int) -> void:
 if travel.busy or not FrogPilot.character_playable(index):return
 var record: Dictionary=party.record_for(slot)
 if record.is_empty() or not record.local:return
 if slot==self:pending_character_key=""
 if party.lan.is_client():party.lan.send_character(slot,index)
 else:slot.pilot.select_character(index)

func _process(delta):
 if not hud:return
 woodland.update_pond_ripples(party.records,delta)
 woodland.update_wildlife_players(party.records)
 _update_pond_audio(camera_rig.water_blend)
 var habitat: Array = HabitatData.PRESENTATION.get(hud.habitat_id,["",&""])
 soundscape.update_bed(habitat[1] if pond_ambience_active else &"")
 clock+=delta
 if woodland.frog_life:woodland.frog_life.pose_at(clock)
 hud.update(delta,pilot,camera_rig,controls,ros);ros.travel_state=travel.state();ros.travel_state.merge(rides.state())
 if party:ros.travel_state.merge(party.state())
 ros.publish(delta,pilot,camera_rig,clock)
 hud.update_place(travel)
 frames+=1
 if quit_frames>0 and frames>=quit_frames:quit_frames=0;shutdown.call_deferred(0)

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:shutdown.call_deferred(0)

func set_pond_ambience(active: bool) -> void:
 pond_ambience_active = active
 _update_pond_audio(0.0)
 if ambience.stream != null:
  ambience.stream_paused = not active

func _update_pond_audio(camera_blend:float):
 var amount=camera_blend if pond_ambience_active else 0.0
 if is_equal_approx(amount,ambience_water_blend):return
 ambience_water_blend=amount
 ambience.volume_db=lerpf(AMBIENCE_DRY_DB,AMBIENCE_WET_DB,amount)
 if not ambience_filter:return
 ambience_filter.cutoff_hz=AMBIENCE_DRY_CUTOFF*pow(AMBIENCE_WET_CUTOFF/AMBIENCE_DRY_CUTOFF,amount)
 var enabled=amount>0.0001
 if AudioServer.is_bus_effect_enabled(ambience_bus,0)!=enabled:
  AudioServer.set_bus_effect_enabled(ambience_bus,0,enabled)

func shutdown(code=0):
 if quitting:return
 quitting=true
 if activities:activities.flush_progress()
 _save_player_settings()
 _stop_session()
 # Give the audio mixer time to release its looping WAV playback.
 await get_tree().create_timer(.15).timeout
 get_tree().quit(code)

func _stop_session() -> void:
 if place_map:place_map.close()
 if game_menu:game_menu.close()
 if field_guide_popup:field_guide_popup.close()
 if character_picker:character_picker.close()
 if party:party.shutdown()
 if rides:rides.clear_for_travel()
 if pilot:
  pilot.paused=true
  if pilot.sound:pilot.sound.stop();pilot.sound.stream=null
 if woodland and woodland.wildlife:
  woodland.wildlife.stop_calls()
 if ambience:
  _update_pond_audio(0.0)
  ambience.stop();ambience.stream=null

func _event(kind,details):
 player_event(self,kind,details)

func player_event(slot,kind,details):
 var target=slot.hud
 if party:
  var record=party.record_for(slot)
  if not record.is_empty():details=details.duplicate();details.player_id=record.key
 if ros:ros.events.append({"event":kind,"data":details})
 if not target:return
 match kind:
  "frog_switched":target.toast(details.species)
  "food_eaten":target.toast("%s eaten  ·  %d"%[details.food,details.count])
  "fly_caught":target.toast("Got it!  %d flies caught."%details.count)
  "climb":target.toast("Climbing · hold your approach to ascend · right stick circles")
  "water_entry":
   var animal: FrogPilot.Wildlife=slot.pilot.animal_avatar
   if animal and animal.surface_swimmer():
    target.toast("On the water · hold K to dabble" if slot.controls.device<0 else "On the water · hold right stick down to dabble")
   else:target.toast("Swimming · right stick up / down to dive or surface")
  "resize_blocked":target.toast(details.reason)
  "silly":target.toast(details.clip.replace("_"," "))

func _capture(path):
 await get_tree().create_timer(3.0).timeout
 await RenderingServer.frame_post_draw
 var image=get_viewport().get_texture().get_image();image.save_png(path)
 print("FROG_CAPTURE "+path)

func _smoke():
 await get_tree().create_timer(.5).timeout
 var script=load("res://scripts/smoke.gd").new();add_child(script);await script.run(self)

func _travel_smoke():
 await get_tree().create_timer(.5).timeout
 var script=load("res://scripts/travel_smoke.gd").new();add_child(script);await script.run(self)

func _size_smoke():
 await get_tree().create_timer(.5).timeout
 var script=load("res://scripts/size_smoke.gd").new();add_child(script);await script.run(self)

func _ride_smoke():
 await get_tree().create_timer(.5).timeout
 var script=load("res://scripts/ride_smoke.gd").new();add_child(script);await script.run(self)

func _activity_smoke():
 await get_tree().create_timer(.3).timeout
 var script=load("res://scripts/activities/activity_smoke.gd").new();add_child(script);await script.run(self)

func _save_view(path):
 await get_tree().create_timer(.8).timeout
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(path)
 print("FROG_CAPTURE "+path)

func _tour(folder):
 DirAccess.make_dir_recursive_absolute(folder)
 await get_tree().create_timer(1.0).timeout
 pilot.select_species(2);pilot.reset_position();camera_rig.view_mode=0;camera_rig.initialized=false
 await _save_view(folder+"/overhead.png")
 camera_rig.view_mode=1;camera_rig.initialized=false
 await _save_view(folder+"/behind.png")
 pilot.request_action("jump")
 await get_tree().create_timer(.24).timeout
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(folder+"/jump.png")
 await get_tree().create_timer(.55).timeout
 pilot.position=Vector3(.5,-.45,.4);pilot.velocity=Vector3.ZERO;camera_rig.view_mode=2;camera_rig.initialized=false
 await _save_view(folder+"/first_person_water.png")
 var tree=woodland.trees[0];pilot.tree_index=0;pilot.mode="CLIMB";pilot.climb_angle=PI;pilot.position.y=tree.center.y+1.2
 camera_rig.view_mode=1;camera_rig.initialized=false
 hud.toast("Climbing · left stick up / down, right stick sideways")
 controls.remote_move=Vector2(0,-.3);controls.remote_aux=Vector2(.25,0);controls.remote_until=Time.get_ticks_msec()/1000.0+1.1
 await _save_view(folder+"/climbing.png")
 controls.remote_until=0;pilot.reset_position();await shutdown()
