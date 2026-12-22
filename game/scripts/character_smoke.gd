extends SceneTree

const CallPlayback := preload("res://scripts/call_playback_smoke.gd")

var checks: Array[Dictionary] = []
var failures: Array[String] = []
var game: Node3D

func _initialize() -> void:
 run.call_deferred()

func check(condition: bool, description: String) -> void:
 checks.append({"test":description,"passed":condition})
 if not condition:failures.append(description)
 print(("PASS " if condition else "FAIL ")+description)

func key(code: Key, pressed := true) -> void:
 var event := InputEventKey.new()
 event.physical_keycode=code
 event.keycode=code
 event.pressed=pressed
 Input.parse_input_event(event)

func wait(seconds: float) -> void:
 await create_timer(seconds).timeout

func run() -> void:
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 await wait(.25)
 var pilot: FrogPilot = game.pilot
 var picker: CanvasLayer = game.character_picker
 key(KEY_TAB);key(KEY_TAB,false)
 await wait(.1)
 check(picker.visible and pilot.character_index()==0 and pilot.paused,"Tab opens the grid on the active character without switching it")
 for row in 4:
  key(KEY_DOWN);key(KEY_DOWN,false)
  await process_frame
 await wait(.08)
 var choice: int = picker.choices[picker.selected]
 check(choice>=FrogPilot.SPECIES.size(),"Arrow navigation reaches an approved wildlife card")
 key(KEY_ENTER);key(KEY_ENTER,false)
 await wait(.12)
 check(not picker.visible and not pilot.paused and pilot.character_index()==choice and pilot.animal_avatar!=null,
  "Enter applies the highlighted animal and resumes play")
 key(KEY_Q);key(KEY_Q,false)
 await wait(.08)
 key(KEY_RIGHT);key(KEY_RIGHT,false)
 key(KEY_ESCAPE);key(KEY_ESCAPE,false)
 await wait(.08)
 check(not picker.visible and pilot.character_index()==choice,"Esc closes the picker with the current character selected")
 var seen := {}
 var qualified := [&"WhiteTailedDeer",&"EasternCottontail",&"BankSquirrel",&"Chipmunk",&"Opossum",&"PaintedTurtle",&"Chickadee",&"Duck",&"Goose",&"BeltedKingfisher",&"GoldenRetriever",&"Dragonfly",FrogPilot.Wildlife.Bumblebee.EASTERN,FrogPilot.Wildlife.Bumblebee.TRICOLORED,FrogPilot.Wildlife.Strider.ID,FrogPilot.Wildlife.Jewelwing.ID,FrogPilot.Wildlife.Pillbug.ID,FrogPilot.Wildlife.Lake.CRAYFISH_ID]
 for entry: Dictionary in FrogPilot.Wildlife.ROSTER:
  if entry.has("source") and FrogPilot.Wildlife.Catalog.available(entry.source):
   qualified.append(entry.id)
 check(picker.choices.size()==FrogPilot.SPECIES.size()+qualified.size(),
  "The picker contains the motion-library frogs and the qualified wildlife")
 for offset in FrogPilot.Wildlife.ROSTER.size():
  var index := FrogPilot.SPECIES.size()+offset
  var species: StringName = FrogPilot.Wildlife.ROSTER[offset].id
  seen[species] = index
  var key_id := FrogPilot.character_key(index)
  check(FrogPilot.character_for_key(key_id)==index,"The roster preserves the saved ID for "+str(species))
  if species not in qualified:
   var previous := pilot.character_index()
   game.choose_character(game,index)
   pilot.select_character(index)
   check(pilot.character_index()==previous and index not in picker.choices and not FrogPilot.character_playable(index),
    "The picker and selection APIs reject "+str(species))
   continue
  game.choose_character(game,index)
  await process_frame
  var avatar := pilot.animal_avatar
  var mesh_count := avatar.animal.find_children("*","MeshInstance3D",true,false).size() if avatar and avatar.animal else 0
  var ready := pilot.character_index()==index and avatar!=null and avatar.animal.visible and not pilot.model.visible and mesh_count>0
  if not ready:
   print("CHARACTER expected=%d active=%d avatar=%s frog_visible=%s meshes=%d" %
    [index,pilot.character_index(),str(avatar!=null and avatar.animal.visible),str(pilot.model.visible),mesh_count])
  check(ready,
   "Playable model loads for "+FrogPilot.character_label(index))
  if species in [&"PaintedTurtle",&"Opossum"]:
   var path := "SkinnedPaintedTurtle" if species==&"PaintedTurtle" else "ImportedBody/SkinnedOpossum"
   var visual := avatar.animal.get_node_or_null(path) as MeshInstance3D if ready else null
   check(visual!=null and visual.mesh!=null and visual.skin!=null and visual.get_node_or_null(visual.skeleton) is Skeleton3D,
    "Bundled Mint mesh and skeleton load for "+FrogPilot.character_label(index))
  check(pilot.sound.stream!=null and pilot.sound.stream.get_length()>=.20,
   "An audible A / V call is available for "+str(species))
 for id: StringName in [&"GoldenRetriever",&"Opossum",&"PaintedTurtle"]:check_hillside(id)
 check_food_sites(pilot)
 await check_foraging(pilot,seen)
 game.choose_character(game,seen[&"GoldenRetriever"])
 await check_retriever(pilot)
 for grazer: StringName in [&"WhiteTailedDeer",&"EasternCottontail"]:
  check_grazer_ground(grazer)
  check_grazer_pace(grazer)
  await check_grazer(pilot,seen[grazer])
 await check_grazer_shore(pilot,seen[&"WhiteTailedDeer"])
 await check_grazer_shore(pilot,seen[&"EasternCottontail"])
 game.choose_character(game,seen[&"Opossum"])
 check_ground_stride(&"Opossum")
 await check_opossum_ground_steps(pilot,pilot.animal_avatar)
 await check_opossum(pilot)
 game.choose_character(game,seen[&"PaintedTurtle"])
 check_ground_stride(&"PaintedTurtle")
 await check_turtle_land(pilot)
 await check_turtle_steps(pilot)
 await check_turtle_shore(pilot)
 await check_turtle_bank_handoff(pilot)
 await check_turtle_basking_stone(pilot)
 await check_turtle_bed_rest(pilot)
 await check_turtle_reverse(pilot)
 await check_turtle_quick_dive(pilot)
 await check_turtle_pondweed(pilot)
 pilot.position=Vector3(0,-.30,0)
 pilot.velocity=Vector3.ZERO
 await wait(.22)
 check(pilot.mode=="SWIM","The turtle enters swimming in the pond")
 var turtle := pilot.animal_avatar
 key(KEY_G);key(KEY_G,false)
 await wait(.08)
 check(pilot.mode=="SWIM" and not (pilot.action_name=="Wildlife_Play" and pilot.action_timer>0.)
  and turtle.turtle_bask==0.,"A swimming turtle does not start the land bask")
 var dive_start := pilot.position.y
 var cycle_start: float = pilot.swim_phase
 key(KEY_K)
 await wait(.62)
 key(KEY_K,false)
 check(pilot.position.y<dive_start-.17 and pilot.swim_phase>cycle_start+.35 and turtle.paddle_effort>.35,
  "The painted turtle dives under depth input and strokes with its legs")
 var bottom := pilot.position.y
 var water := pilot.woodland
 var breaths := 0
 var matched_surface := false
 var framed_breath := false
 key(KEY_I)
 for tick in 63:
  var voice: int = water.next_pond_splash_voice
  await physics_frame
  if not turtle.turtle_surface_touch.is_finite():continue
  var nose := turtle.turtle_surface_touch
  var waterline := water.water_level_at(nose.x,nose.z)
  var jaw: Node3D = turtle.animal.get_meta("jaw")
  breaths += 1
  framed_breath = framed_breath or (turtle.animal.global_position.y<waterline-.035 and absf(jaw.rotation.x)<.02)
  matched_surface = matched_surface or (
   nose.y>=waterline and nose.y<waterline+.028 and water.next_pond_splash_voice!=voice and
   water.pond_splash_voices[voice].playing)
 key(KEY_I,false)
 check(pilot.position.y>bottom+.13 and pilot.mode=="SWIM","The painted turtle can swim back toward the surface")
 check(breaths==1 and framed_breath and matched_surface,
  "The turtle sounds one water contact as its closed beak clears the pond and its shell stays low")
 var repeated := false
 for tick in 55:
  await physics_frame
  repeated = repeated or turtle.turtle_surface_touch.is_finite()
 check(not repeated and turtle.turtle_breath_lift<=.001,"The turtle settles back into its float after surfacing")
 pilot._mount_wildlife(seen[&"Muskrat"]-FrogPilot.SPECIES.size())
 await check_muskrat(pilot)
 for id in [&"Chickadee",&"Duck",&"Goose"]:
  game.choose_character(game,seen[id])
  await check_bird_actions(pilot,id)
 game.choose_character(game,seen[&"Chickadee"])
 var pond := pilot.woodland.water_level_at(0.0,0.0)
 pilot.reset_position(Vector3(0,pond-.18,0))
 await wait(.18)
 check(pilot.mode=="FLY" and pilot.velocity.y>0.0,"The chickadee takes off when it reaches deep water")
 pilot.reset_position()
 await wait(.12)
 var ground := pilot.position.y
 check(not game.rides.enabled, "Bird flight starts in the default size control profile")
 key(KEY_1);key(KEY_1,false)
 key(KEY_I)
 await wait(.46)
 key(KEY_I,false)
 check(pilot.mode=="FLY" and pilot.position.y>ground+.20,"A bird takes flight and gains altitude with the flight controls")
 check(not game.rides.active() and game.rides.body==null and pilot.collision_layer==pilot.actor_layer and
  not game.rides.enabled, "The air shortcut launches native flight with normal collision and size triggers")
 # Use open air to measure flight without interference from starting-pond scenery.
 pilot.position.y=ground+7.0
 key(KEY_W)
 await wait(.52)
 key(KEY_W,false)
 var powered_speed := Vector2(pilot.velocity.x,pilot.velocity.z).length()
 var glide_start := pilot.position
 await wait(.32)
 var glide_speed := Vector2(pilot.velocity.x,pilot.velocity.z).length()
 check(powered_speed>1.4 and glide_speed>powered_speed*.62 and glide_speed<powered_speed and
  pilot.position.distance_to(glide_start)>.28 and pilot.bird_flight.pose.z<.35,
  "Releasing movement retains forward glide with lighter wingbeats")
 key(KEY_A)
 await wait(.18)
 key(KEY_A,false)
 check(absf(pilot.bird_flight.pose.x)>.12 and absf(pilot.animal_avatar.animal.rotation.z)>.09,
  "A directional change banks the rendered bird")
 key(KEY_X);key(KEY_X,false)
 await wait(.24)
 check(pilot.mode=="FLY" and pilot.bird_flight.approaching and pilot.velocity.y<-.45,
  "The flight button starts a controlled descent")
 key(KEY_1);key(KEY_1,false)
 await wait(.12)
 check(pilot.mode=="FLY" and not pilot.bird_flight.approaching and pilot.bird_flight.launch_remaining==0.0 and
  not game.rides.active(), "The air shortcut cancels an approach without restarting the launch")
 pilot.reset_position()
 await wait(.14)
 game.open_game_menu(game)
 game.game_menu._show_screen("rides")
 var takeoff: Button = game.game_menu.rows.get_node("ride_balloon")
 check(takeoff.accessibility_name=="Take off","The bird's rides menu offers Take off")
 takeoff.pressed.emit()
 await wait(.12)
 check(not game.game_menu.visible and pilot.mode=="FLY" and not game.rides.active(),
  "Selecting Take off in the menu makes the bird fly")
 pilot.reset_position()
 await wait(.14)
 key(KEY_F3);key(KEY_F3,false)
 var controls: ExplorerControls = game.controls
 var device: int = controls.device
 controls.device=42
 var trigger := InputEventJoypadMotion.new()
 trigger.device=42
 trigger.axis=JOY_AXIS_TRIGGER_LEFT
 Input.parse_input_event(trigger)
 await wait(.08)
 trigger.axis_value=1.0
 Input.parse_input_event(trigger)
 await wait(.14)
 check(game.rides.enabled and pilot.mode=="FLY" and game.rides.body==null,
  "LT in ride mode takes off without attaching a vehicle")
 trigger.axis_value=0.0
 Input.parse_input_event(trigger)
 controls.device=device
 key(KEY_F3);key(KEY_F3,false)
 pilot.reset_position()
 await wait(.14)
 key(KEY_X);key(KEY_X,false)
 await wait(.43)
 key(KEY_X);key(KEY_X,false)
 await wait(.30)
 check(pilot.bird_flight.pose.w>.12,"The bird flares as it nears the ground")
 await wait(1.60)
 check(pilot.mode=="LAND" and pilot.is_on_floor() and not pilot.bird_flight.approaching,
  "The approach ends when the bird touches dry ground")
 game.choose_character(game,seen[&"Duck"])
 var surface := pilot.woodland.water_level_at(0.0,0.0)
 pilot.position=Vector3(0,surface+.40,0)
 pilot.velocity=Vector3.ZERO
 key(KEY_X);key(KEY_X,false)
 await wait(.56)
 key(KEY_X);key(KEY_X,false)
 await wait(2.50)
 check(pilot.mode=="SWIM","The mallard transitions to swimming after landing on open water")
 await check_waterfowl(pilot,surface)
 game.choose_character(game,seen[&"Goose"])
 await check_waterfowl(pilot,surface)
 var flight_profiles := FrogPilot.BirdFlight.TUNING
 var birds := [&"Chickadee",&"Duck",&"Goose",&"GreatBlueHeron",&"Woodpecker",&"BeltedKingfisher"]
 check(flight_profiles.has_all(birds) and flight_profiles[&"Goose"].cruise>flight_profiles[&"Chickadee"].cruise and
  flight_profiles[&"GreatBlueHeron"].beat<flight_profiles[&"Woodpecker"].beat,
  "The available and developmental bird rigs have separate flight tuning")
 game.camera_rig.view_mode=2
 await wait(.1)
 check(not pilot.animal_avatar.visible and not pilot.model.visible,"First person hides the active wildlife model and the frog rig")
 game.camera_rig.view_mode=0
 await process_frame
 game.choose_character(game,0)
 check(pilot.character_index()==0 and pilot.model.visible and pilot.animal_avatar==null,
  "Selecting a frog restores the original model and its controls")
 var path := ProjectSettings.globalize_path("res://../state/character_smoke.json")
 DirAccess.make_dir_recursive_absolute(path.get_base_dir())
 FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}, " "))
 await game.shutdown(0 if failures.is_empty() else 1)

func check_grazer(pilot: FrogPilot, index: int) -> void:
 game.choose_character(game,index)
 var avatar := pilot.animal_avatar
 if not avatar or not avatar.grazer:
  check(false,"A fitted grazer is available through the normal picker")
  return
 var driver := avatar.grazer
 var deer := driver.deer
 var label := pilot.character_name()
 var rig := avatar.rig
 var controls := FrogPilot.Wildlife.controls_summary(pilot.wildlife_index)
 check(controls.contains(avatar.controls.call) and controls.contains(avatar.controls.feed)
  and controls.contains(avatar.controls.gestures[0][2]),label+" shows its alarm, food and gesture in the picker")
 pilot.reset_position()
 await wait(.25)
 var start := pilot.position
 key(KEY_W)
 var high := 0.
 var low := INF
 var active := false
 for i in 47:
  await physics_frame
  var height: float = rig.legs[0].hoof.global_position.y-pilot.position.y if deer else avatar.animal.position.y
  high = maxf(high,height)
  low = minf(low,height)
  active = active or driver.effort>.75
 key(KEY_W,false)
 check(pilot.position.distance_to(start)>.08 and active and high-low>.027,label+" walks or hops under keyboard control")
 await wait(.64)
 check(driver.effort<.001 and absf(avatar.animal.position.y)<.002,label+" settles on the bank after stopping")
 # Face inland for a dry leap.
 pilot.reset_position()
 pilot.heading = 0.
 pilot.visual_root.basis = Basis.IDENTITY
 await wait(.25)
 start = pilot.position
 key(KEY_SPACE);key(KEY_SPACE,false)
 var leap := false
 var replicated := false
 var landed := false
 for i in 86:
  await physics_frame
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT and pilot.position.y-start.y>.12:
   if deer:leap = leap or avatar.animal.to_local(rig.legs[0].hoof.global_position).y>.28
   else:leap = leap or rig.hindlegs[0].foot.rotation.x<-.65
   if not replicated:
    var state: Dictionary = game.party.lan._snapshot(game.party.record_for(game))
    replicated = state.character==index and state.get("wildlife_jump",Vector2.ZERO)==Vector2(pilot.jump_pose,1.)
  if leap and pilot.jump_phase==FrogPilot.JumpPhase.NONE and pilot.is_on_floor():
   landed = true
   break
 check(leap and landed,label+" changes leg posture during a physical leap and returns to ground")
 check(replicated,label+" sends the airborne pose and player slot in a LAN snapshot")
 pilot.reset_position()
 await wait(.25)
 var call := CallPlayback.new(pilot.sound)
 key(KEY_V);key(KEY_V,false)
 await wait(.10)
 var sounding := call.played() and pilot.action_name=="Wildlife_Call"
 var foot_up: bool = rig.hindlegs[0].upper.position.y>rig.hindlegs[0].base.y+.012 if not deer else false
 await wait(.145)
 if deer:foot_up = avatar.animal.to_local(rig.legs[0].hoof.global_position).y>.12
 else:foot_up = foot_up and rig.hindlegs[0].upper.position.y<rig.hindlegs[0].base.y+.002
 check(sounding and foot_up,label+" pairs the alarm sound with a foot lift and strike")
 await wait(.70)
 key(KEY_G);key(KEY_G,false)
 await wait(.38)
 var signaling: bool = rig.tail.rotation.x<.30 if deer else absf(rig.ears[0].rotation.y)>.25
 check(pilot.action_name==avatar.controls.gestures[0][0] and signaling and absf(rig.neck.rotation.y)>.3,
  label+" turns to scan the surroundings with a species-specific signal")
 await wait(1.16)
 check(pilot.action_timer<=0. and driver.rig.alert<.01,label+" recovers from the alert pose")
 var pond: float = pilot.woodland.water_level_at(0.,0.)
 pilot.reset_position(Vector3(0.,pond-.37,0.))
 await wait(.60)
 key(KEY_W);key(KEY_K)
 await wait(.48)
 key(KEY_W,false);key(KEY_K,false)
 var muzzle: Vector3 = rig.head.to_global(rig.muzzle)
 check(pilot.mode=="SWIM" and avatar.paddle_effort>.25 and avatar.paddle_tips().size()==2
  and avatar.camera_eye().y>pond and muzzle.y>pond,label+" paddles at the surface and keeps its nose above water")
 pilot.reset_position()
 await wait(.25)
 check(pilot.mode=="LAND" and not avatar.swim_view and avatar.paddle_effort==0.,label+" resumes land movement on the bank")


func check_grazer_shore(pilot: FrogPilot, index: int) -> void:
 game.choose_character(game,index)
 var avatar := pilot.animal_avatar
 var grazer := avatar.grazer
 var deer := grazer.deer
 var label := "The doe" if deer else "The cottontail"
 var foot_marker: Node3D = avatar.rig.legs[0].hoof if deer else avatar.rig.forelegs[0].toe
 var muzzle: Vector3 = avatar.rig.muzzle
 var controls: ExplorerControls = game.controls
 var world := pilot.woodland
 var bank := Vector3(3.68 if deer else 3.52,0.,-.06)
 bank.y = world.ground_height(bank.x,bank.z)+.014
 pilot.reset_position(bank)
 pilot.heading = -PI*.5
 pilot.visual_root.basis = Basis(Vector3.UP,pilot.heading)
 await wait(.18)
 var previous_mode: String = pilot.mode
 var previous_offset := avatar.animal.global_position.y-pilot.global_position.y
 var previous_foot := foot_marker.global_position-pilot.global_position
 var entry := false
 var exit := false
 var entry_lead := false
 var exit_lead := false
 var step_jump := 0.
 var body_jump := 0.
 var lowest := INF
 var highest_float := 0.
 var floated := 0
 var recovered := false
 var speed := .58 if deer else .43
 var turn_at := 224 if deer else 152
 for tick in (450 if deer else 330):
  # Back up along the approach to test a bank exit while the head still
  # faces the pond. Both crossings use the real player capsule and slope.
  controls.remote_velocity = Vector4(speed if tick<turn_at else -speed,0.,0.,0.)
  controls.velocity_until = Time.get_ticks_msec()/1000.+1.
  await physics_frame
  var offset := avatar.animal.global_position.y-pilot.global_position.y
  var foot := foot_marker.global_position-pilot.global_position
  var nose: float = avatar.rig.head.to_global(muzzle).y
  if pilot.mode in ["SWIM","WADE"]:lowest = minf(lowest,nose)
  if pilot.mode=="SWIM":
   entry = entry or previous_mode=="WADE"
   entry_lead = entry_lead or grazer.fore_float>grazer.hind_float+.14
   if grazer.hind_float>.999:
    highest_float = maxf(highest_float,nose)
    floated += 1
  elif entry:
   exit = exit or (previous_mode=="SWIM" and pilot.mode=="WADE")
   var toe := foot_marker.global_position
   var floor_gap: float = toe.y-world.ground_height(toe.x,toe.z)
   var bank_contact := floor_gap>=-.009 and floor_gap<.059
   exit_lead = exit_lead or (grazer.fore_float+.14<grazer.hind_float and (deer or bank_contact))
   var walking: bool = grazer.stance[0].is_finite() if deer else grazer.effort>.35
   recovered = recovered or (exit and pilot.mode=="LAND" and pilot.is_on_floor() and grazer.hind_float==0.
    and walking and not avatar.swim_view)
  if previous_mode!=pilot.mode:
   body_jump=maxf(body_jump,absf(offset-previous_offset))
   step_jump=maxf(step_jump,foot.distance_to(previous_foot))
  previous_mode=pilot.mode
  previous_offset=offset
  previous_foot=foot
 controls.neutralize()
 check(entry and exit and body_jump<.030 and step_jump<.060,
  "%s enters and leaves the water without snapping (body %.3f m, front foot %.3f m)"%[label,body_jump,step_jump])
 check(entry_lead and exit_lead and recovered,label+" transfers support through the forelegs first at both shore transitions")
 check(floated>90 and lowest>.003 and highest_float<.09,
  "%s crosses the shallows and floats with its muzzle out of the water (minimum %.3f m, afloat peak %.3f m)"%[label,lowest,highest_float])
 pilot.reset_position()


func check_grazer_ground(id: StringName) -> void:
 var avatar := FrogPilot.Wildlife.new()
 avatar.configure(FrogPilot.Wildlife.ROSTER.find_custom(func(entry):return entry.id==id))
 root.add_child(avatar)
 var normal := Vector3(-.15,1.,.21).normalized()
 var grade := func(point: Vector3, _size: float) -> Dictionary:
  return {"position":point-Vector3.UP*(point.dot(normal)/normal.y),"normal":normal}
 var aligned := true
 var planted := 0
 var slip := 0.
 for size: float in [.5,1.,2.]:
  avatar.scale = Vector3.ONE*size
  for direction: Vector3 in [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD]:
   avatar.release_footholds()
   avatar.position = Vector3.ZERO
   var previous := {}
   var velocity := direction.slide(normal)*.76
   for frame in 80:
    avatar.position += velocity*(size/60.)
    avatar.animate(1./60.,velocity,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,grade)
    aligned = aligned and avatar.ground_mount.global_basis.orthonormalized().y.dot(normal)>.999
    if not avatar.grazer.deer:continue
    for i in 4:
     var leg: Dictionary = avatar.rig.legs[i]
     if avatar.grazer.swinging[i]:
      previous.erase(i)
      continue
     var point: Vector3 = leg.hoof.global_position
     if previous.has(i):
      slip = maxf(slip,point.distance_to(previous[i])/size)
      planted += 1
     previous[i] = point
 check(aligned,str(id)+" follows slopes moving forward, backward and sideways at three sizes")
 if avatar.grazer.deer:
  check(planted>1300 and slip<.002,"Deer hold each hoof still during stance (maximum slip %.4f m)"%slip)
 avatar.free()


func check_grazer_pace(id: StringName) -> void:
 var avatar := FrogPilot.Wildlife.new()
 avatar.configure(FrogPilot.Wildlife.ROSTER.find_custom(func(entry):return entry.id==id))
 root.add_child(avatar)
 var grazer := avatar.grazer
 var floor_hit := func(point: Vector3, _size: float) -> Dictionary:
  return {"position":Vector3(point.x,0.,point.z),"normal":Vector3.UP}
 var slow_diagonals := 0
 var fast_diagonals := 0
 var heights := Vector2.ZERO
 var footfalls := Vector2i.ZERO
 var max_slip := 0.
 var previous := {}
 var prior_step := Vector3.INF
 for pace in 2:
  var speed := .32 if pace==0 else (.962 if grazer.deer else .816)
  for frame in 135:
   var motion := Vector3.BACK*speed
   avatar.position += motion/60.
   avatar.animate(1./60.,motion,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,floor_hit)
   var step := grazer.land_step.position
   if step.distance_to(prior_step)>.001 and prior_step.is_finite():footfalls[pace] += 1
   prior_step = step
   if grazer.deer:
    var swing := grazer.swinging
    for i in 4:
     var point: Vector3 = avatar.rig.legs[i].hoof.global_position
     if swing[i]:previous.erase(i)
     else:
      if previous.has(i):max_slip = maxf(max_slip,point.distance_to(previous[i]))
      previous[i] = point
    if frame<45:continue
    var diagonal := swing==[true,false,false,true] or swing==[false,true,true,false]
    if diagonal:
     if pace==0:slow_diagonals += 1
     else:fast_diagonals += 1
   elif frame>=45:
    heights[pace] = maxf(heights[pace],avatar.animal.position.y)
 var label := FrogPilot.Wildlife.display_name(FrogPilot.Wildlife.ROSTER.find_custom(func(entry):return entry.id==id))
 if grazer.deer:
  check(fast_diagonals>=76 and slow_diagonals<35 and max_slip<.002,
   "The doe switches from walking to diagonal trotting without hoof sliding (%.4f m)"%max_slip)
 else:
  check(heights.x>.027 and heights.y>2.*heights.x,
   "The cottontail trades low hops for higher bounds (%.3f / %.3f m)"%[heights.x,heights.y])
 var sample: AudioStreamWAV = grazer.land_step.stream
 check(sample.get_length()>.08 and sample.data.count(0)<sample.data.size() and footfalls.x>=4 and footfalls.y>=4,
  label+" triggers audible footfalls at both paces")
 var final_step := grazer.land_step.position
 for frame in 30:
  avatar.animate(1./60.,Vector3.ZERO,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,floor_hit)
  avatar.animate(1./60.,Vector3.BACK,"SWIM",false,"",0.,Vector4.ZERO,Vector3(frame/12.,.8,0.))
 check(grazer.land_step.position==final_step,label+" suppresses dry footfalls at rest and in water")
 avatar.free()


func check_food_sites(pilot: FrogPilot) -> void:
 var world := pilot.woodland
 var forage := world.forage
 var reachable := 0
 var exclude: Array[RID] = [pilot.get_rid()]
 for kind: StringName in forage.by_species:
  var floating: bool = forage.floating(kind)
  for index: int in forage.by_species[kind]:
   var point := forage.sites[index].global_position
   if floating!=(world.ground_height(point.x,point.z)<0.):continue
   # Require a clear approach at normal size, including the real scenery.
   for step in 12:
    var heading := Vector3.BACK.rotated(Vector3.UP,TAU*step/12.)
    var origin := point-heading*float(forage.REACH[kind])
    var height: float = world.ground_height(origin.x,origin.z)
    if (floating and height>-.16) or (not floating and height<0.):continue
    origin.y = -.09 if floating else height
    if kind==forage.TURTLE_PONDWEED:
     origin.y = point.y-.04
     if origin.y<height+.035:continue
    if forage.nearest(kind,origin,heading,1.,world.tongue_path_clear,exclude)==index:
     reachable += 1
     break
 check(reachable>0 and reachable==forage.sites.size(),
  "All %d food portions have an unobstructed approach in the correct habitat"%forage.sites.size())


func bed_food_approach(pilot: FrogPilot, diet: StringName, portions: Array, reach: float) -> Dictionary:
 var world := pilot.woodland
 var forage := world.forage
 var size: float = pilot.metrics.factor
 var entry: float = pilot.animal_avatar.swim_tuning.entry_depth
 var exclude: Array[RID] = [pilot.get_rid()]
 for index: int in portions:
  for step in 24:
   var angle := TAU*step/24.
   var heading := Vector3.BACK.rotated(Vector3.UP,angle)
   var start: Vector3 = forage.sites[index].global_position-heading*reach*size
   start.y = world.ground_height(start.x,start.z)+.015
   if world.water_depth_at(start)<entry*size:continue
   if forage.nearest(diet,start,heading,size,world.tongue_path_clear,exclude,reach)==index:
    return {"index":index,"start":start,"angle":angle}
 return {}

func check_foraging(pilot: FrogPilot, seen: Dictionary) -> void:
 var forage := pilot.woodland.forage
 var flies: int = pilot.flies_caught
 for kind: StringName in FrogPilot.Wildlife.CONTROLS:
  game.choose_character(game,seen[kind])
  var diet: StringName = pilot.animal_avatar.controls.get("diet",kind)
  if FrogPilot.Wildlife.AERIAL_HUNTS.has(kind):
   check(pilot.food_target()==-1 and pilot.food_score().begins_with("Flying insects"),
    "%s tracks aerial prey separately from ground forage"%kind)
   continue
  if diet==&"":
   check(pilot.food_target()==-1 and pilot.food_score().is_empty(),
    "%s uses its dedicated feeding action without a forage target or score"%kind)
   continue
  var portions: Array = forage.by_species.get(diet,[])
  if portions.is_empty():
   check(false,"%s has a reachable food portion for %s"%[kind,diet])
   continue
  var index: int = portions[0]
  var site := forage.sites[index]
  var water := forage.floating(diet)
  var dog := pilot.animal_avatar.animal as FrogPilot.Wildlife.Retriever
  var reach: float = pilot.animal_avatar.controls.get("reach",0.)
  if reach<=0.:reach = forage.REACH[diet]
  var start: Vector3 = site.global_position+Vector3.FORWARD*(reach*pilot.metrics.factor)
  if kind==&"PaintedTurtle":start.x+=.053
  if kind==&"Opossum":start.x+=.048
  if dog:start.x+=.065
  start.y = -.09 if water else pilot.woodland.ground_height(start.x,start.z)+.01
  var angle := 0.
  if pilot.animal_avatar.swim_tuning.get("bed_walk",false):
   var approach := bed_food_approach(pilot,diet,portions,reach)
   if approach.is_empty():
    check(false,"%s has a reachable food portion from the pond bed"%kind)
    continue
   index=approach.index
   site=forage.sites[index]
   start=approach.start
   angle=approach.angle
  pilot.reset_position(start)
  pilot.heading = angle
  pilot.visual_root.basis = Basis(Vector3.UP,angle)
  # Let the swimmer settle at its surface draft or on the bottom.
  await wait(1.25 if water else .35)
  var found: bool = pilot.food_target()==index and game.marker.visible and pilot.fly_target()==-1
  var wrong := &"Goose" if water else &"Duck"
  check(found and not forage.eat(wrong,index) and pilot.food_score().contains(forage.FOOD[diet]),
   "%s finds only its own food with the feed prompt"%kind)
  var paws := PackedVector3Array()
  if dog:
   for leg in dog.legs:paws.append(leg.paw.global_position)
  key(KEY_F);key(KEY_F,false)
  await wait(.10)
  var waiting := site.visible and pilot.food_index==index
  if pilot.animal_avatar.grazer:
   var rig := pilot.animal_avatar.rig
   await wait(.42*float(pilot.animal_avatar.controls.feed_time)-.10)
   var tip := .088 if pilot.animal_avatar.grazer.deer else .056
   var gap: float = rig.head.to_global(rig.muzzle).distance_to(site.to_global(Vector3.UP*tip))
   check(site.visible and gap<.033,"%s reaches the leaves before taking a bite (%.3f m)"%[kind,gap])
  elif kind==&"PaintedTurtle":
   var avatar := pilot.animal_avatar
   var target := site.to_global(FrogPilot.Wildlife.DUCKWEED_FROND)
   var jaw: Node3D = avatar.animal.get_meta("jaw")
   var opened := false
   while site.visible and pilot.action_timer>0.:
    opened = opened or jaw.rotation.x<-.19
    await physics_frame
   var gap := avatar.turtle_beak_position().distance_to(target)
   check(opened and not site.visible and gap<.026,
    "The turtle reaches a duckweed frond from one side before taking it (%.3f m)"%gap)
   var closed := false
   var gulp := false
   for tick in 13:
    await physics_frame
    closed = closed or jaw.rotation.x>-.035
    var throat := avatar.animal.get_meta("throat",null) as Node3D
    gulp = gulp or (avatar.turtle_swallow and (not throat or throat.position.y<-.005))
   check(closed and gulp,"The turtle closes its beak and swallows after a successful bite")
  elif kind==&"Opossum":
   var avatar := pilot.animal_avatar
   var target := site.to_global(FrogPilot.Wildlife.OPOSSUM_BERRY)
   var jaw: Node3D = avatar.rig.jaw
   var opened := false
   while site.visible and pilot.action_timer>0.:
    opened = opened or jaw.rotation.x<-.14
    await physics_frame
   var gap := avatar.opossum_mouth_position().distance_to(target)
   check(opened and not site.visible and gap<.022,
    "The opossum reaches a berry to one side before picking it up (%.3f m)"%gap)
   var beats := 0
   var was_open := false
   for tick in 25:
    await physics_frame
    var chewing := avatar.opossum_chewing and jaw.rotation.x<-.054
    if chewing and not was_open:beats+=1
    was_open=chewing
   check(beats>=2,"The opossum chews the berry after picking it up")
  elif dog:
   var opened := false
   var reach_shape_peak := 0.
   while site.visible and pilot.action_timer>0.:
    opened = opened or dog.jaw.rotation.x<-.12
    reach_shape_peak = maxf(reach_shape_peak,dog.coat.get_blend_shape_value(0))
    await physics_frame
   var lip := dog.head.to_global(Vector3(-.012,.009,-.247))
   var gap := lip.distance_to(site.to_global(dog.BISCUIT_CENTER))
   var slip := 0.
   for paw in paws.size():slip=maxf(slip,paws[paw].distance_to(dog.legs[paw].paw.global_position))
   check(opened and not site.visible and gap<.024 and slip<.012,
    "The retriever holds its footing and reaches a biscuit to one side (%.3f m gap, %.3f m paw travel)"%[gap,slip])
   var muzzle := (lip-dog.head.global_position).normalized()
   check(muzzle.y<-.64 and dog.body.rotation.x>-.36,
    "The retriever bends its neck and tips its muzzle down while keeping its shoulders up")
   var low := dog.head.global_position.y
   var beats := 0
   var was_open := false
   for tick in 27:
    await physics_frame
    var chewing := dog.biscuit_taken and dog.jaw.rotation.x<-.052
    if chewing and not was_open:beats+=1
    was_open=chewing
   check(beats>=2 and dog.head.global_position.y-low>.09,
    "The retriever raises its head and chews after taking the biscuit")
   check(reach_shape_peak>.85 and dog.coat.get_blend_shape_value(0)<.04,
    "The retriever eases the neck into its biscuit reach and releases the correction as it raises its head")
  await wait(.88 if kind==&"GoldenRetriever" else float(pilot.animal_avatar.controls.get("feed_time",.44)))
  check(waiting and not site.visible and not forage.eat(diet,index) and pilot.meals.get(kind,0)==1
   and pilot.flies_caught==flies and pilot.food_target()==-1,
   "%s takes one portion at the bite without taking a fly"%kind)
  var consumed := forage.timers.duplicate()
  forage.advance(forage.REGROW+.1)
  var returned := site.visible
  forage.sync(consumed)
  check(returned and not site.visible,"%s food regrows and follows the host's timer"%kind)
  forage.advance(forage.REGROW+.1)
  key(KEY_F);key(KEY_F,false)
  await wait(.08)
  pilot.heading = angle+PI
  await wait(.88 if kind==&"GoldenRetriever" else float(pilot.animal_avatar.controls.get("feed_time",.48)))
  check(site.visible and pilot.meals.get(kind,0)==1,"Turning away before contact cancels the %s bite"%kind)
  if dog:
   pilot.reset_position(start)
   pilot.heading=0.
   pilot.visual_root.basis=Basis.IDENTITY
   await wait(.24)
   dog.idle_seconds=5.65
   await wait(.90)
   var seated := dog.sit_blend>.92
   key(KEY_F);key(KEY_F,false)
   var feeding_started := false
   var stood_before_bite := false
   for tick in 115:
    await physics_frame
    if pilot.action_name!="Wildlife_Biscuit":continue
    feeding_started = feeding_started or pilot.action_timer>0.
    if not feeding_started:continue
    if dog.sit_blend<=.01 and site.visible:stood_before_bite=true
    if pilot.action_timer<=0.:break
   check(seated and stood_before_bite and not site.visible and pilot.meals.get(kind,0)==2,
    "The retriever stands up before lowering its head to take a biscuit")
  if kind==&"PaintedTurtle":
   pilot.reset_position(Vector3(start.x,-.31,start.z))
   pilot.heading=0.
   pilot.visual_root.basis=Basis.IDENTITY
   await wait(.12)
   var too_deep := pilot.mode=="SWIM" and pilot.food_target()==-1
   key(KEY_F);key(KEY_F,false)
   await wait(.46)
   check(too_deep and site.visible and pilot.meals.get(kind,0)==1,
    "The turtle has to reach the surface before it can take floating duckweed")
 pilot.reset_position()
 game.choose_character(game,0)
 check(pilot.food_score()=="Flies caught  %02d"%flies and pilot.food_target()==-1,
  "Switching back to a frog restores the independent fly score")


func observe_wildlife_call(pilot: FrogPilot, pose := Callable()) -> bool:
 var cue := CallPlayback.new(pilot.sound)
 var length := cue.stream.get_length() if cue.stream else 0.
 var duration := float(pilot.animal_avatar.controls.get("call_time",maxf(.45,length)))
 var seen := false
 key(KEY_V);key(KEY_V,false)
 # Sample the pose through the physics window. Audio may start or finish
 # on a render frame before the next physics sample.
 for tick in ceili((duration+.18)*Engine.physics_ticks_per_second):
  await physics_frame
  if pilot.action_name=="Wildlife_Call" and pilot.action_timer>0.:
   seen = seen or not pose.is_valid() or pose.call()
  elif seen and cue.observed():
   break
 return cue.played() and seen

func check_bird_actions(pilot: FrogPilot, id: StringName) -> void:
 pilot.reset_position()
 await wait(.18)
 var avatar := pilot.animal_avatar
 var head: Node3D = avatar.rig.head
 check(await observe_wildlife_call(pilot),"V plays the call for "+str(id))
 key(KEY_F);key(KEY_F,false)
 await wait(.16)
 var lowered: bool = head.rotation.x<-.55 if id==&"Chickadee" else avatar.rig.neck.rotation.x<-1.
 check(pilot.action_name=="Wildlife_Feed" and lowered,"F lowers the bill to forage for "+str(id))
 await wait(.33)
 key(KEY_G);key(KEY_G,false)
 await wait(.28)
 var changed := absf(head.rotation.z-float(avatar.pivots[head].rotation.z))>.25
 if id!=&"Chickadee":
  var wing: Node3D = avatar.wings[0]
  var rest: Vector3 = avatar.pivots[wing].rotation
  changed = wing.rotation.distance_to(rest)>.25
 check(changed,"G plays the specific gesture for "+str(id))
 await wait(.92)

func check_ground_stride(id: StringName) -> void:
 var avatar := FrogPilot.Wildlife.new()
 avatar.configure(FrogPilot.Wildlife.ROSTER.find_custom(func(entry):return entry.id==id))
 root.add_child(avatar)
 var floor_hit := func(point: Vector3, _size: float) -> Dictionary:
  return {"position":Vector3(point.x,0,point.z),"normal":Vector3.UP}
 var supports := 0
 var holds := 0
 var recovered := {}
 var stride := avatar.ground_stride
 var turtle := id==&"PaintedTurtle"
 for direction: Vector3 in [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD]:
  avatar.release_footholds()
  var velocity := direction*(.296 if turtle else .63)
  for tick in 75:
   avatar.position += velocity/60.0
   avatar.animate(1.0/60,velocity,"LAND",false,"",0,Vector4.ZERO,Vector3.ZERO,floor_hit)
   for leg in stride.legs:
    var point: Vector3 = leg.palm.global_position
    if leg.stance and leg.contact.is_finite():
     supports += 1
     if point.distance_to(leg.contact)<.002:holds+=1
    elif point.y>leg.height*avatar.animal.scale.y+.009:
     recovered[leg.palm]=true
 check(supports>420 and holds>.90*supports,"%s holds ground contacts walking forward, sideways and backwards"%id)
 check(recovered.size()==4,"%s lifts each foot during recovery"%id)
 for tick in 155:
  avatar.animate(1.0/60,Vector3.ZERO,"LAND",false,"",0,Vector4.ZERO,Vector3.ZERO,floor_hit)
 check(avatar.idle_look.length()>.11,"%s looks around or samples a scent after stopping"%id)
 if id==&"Opossum":
  var ear_led := false
  var looked := false
  var quiet_pad: Vector3 = avatar.ground_stride.legs[0].palm.global_position
  var drift := 0.
  for tick in 413:
   avatar.animate(1.0/60,Vector3.ZERO,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,floor_hit)
   var near: Vector3 = avatar.opossum_ear_pose[1]
   var far: Vector3 = avatar.opossum_ear_pose[0]
   var yaw := absf(avatar.idle_look.y)
   ear_led = ear_led or (near.y<-.17 and absf(far.y)<.05 and yaw<.045)
   looked = looked or (yaw>.19 and near.y<-.19 and far.y<-.11)
   drift = maxf(drift,quiet_pad.distance_to(avatar.ground_stride.legs[0].palm.global_position))
  check(ear_led and looked and drift<.005,"One opossum ear turns before the glance while the paws stay planted")
 avatar.animate(.1,Vector3.FORWARD,"SWIM",false,"",0,Vector4.ZERO,Vector3(.3,1,0))
 check(stride.legs.all(func(leg):return not leg.contact.is_finite()),"%s releases all footholds on entering water"%id)
 var draft := float(avatar.swim_tuning.draft)
 avatar.position.y = -draft
 avatar.animate(.40,Vector3.ZERO,"SWIM",false,"",0)
 var nose: Vector3
 if turtle:
  var skull: Node3D = avatar.animal.get_meta("skull")
  nose = skull.to_global(Vector3(0,.003,-.044))
 else:
  var head: Node3D = avatar.rig.head
  nose = head.to_global(Vector3(0,-.069,-.16) if avatar.rig.has("skeleton") else Vector3(0,-.029,-.146))
 check(avatar.camera_eye().y>.025 and nose.y>0 and avatar.animal.global_position.y<-.06,
  "%s floats with its muzzle and first-person view above the water"%id)
 if turtle:
  avatar.position.y -= .15
  check(avatar.camera_eye().y<-.06,"The turtle's first-person view follows it underwater")
  check_turtle_turns(avatar)
  check_turtle_tuck(avatar)
 avatar.free()

func check_turtle_tuck(avatar: FrogPilot.Wildlife) -> void:
 var turtle := avatar.animal
 var mesh := turtle.get_node_or_null("SkinnedPaintedTurtle") as MeshInstance3D
 if not mesh:return
 var rig := mesh.get_node(mesh.skeleton) as Skeleton3D
 var arrays := mesh.mesh.surface_get_arrays(0)
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var neck := PackedInt32Array()
 for i in points.size():
  if absf(points[i].x)<.014 and points[i].z<-.155:neck.append(i)
 avatar.release_footholds()
 avatar.transform = Transform3D.IDENTITY
 var duration := float(avatar.controls.call_time)
 var low := INF
 var high := -INF
 var retracted := false
 var peeked := false
 var braced := false
 var skull: Node3D = turtle.get_meta("skull")
 for tick in ceili(duration*60.)+1:
  var remaining := maxf(0.,duration-tick/60.)
  avatar.animate(1./60.,Vector3.ZERO,"LAND",false,"Wildlife_Shell",remaining)
  var folded := true
  var planted := true
  for leg in avatar.ground_stride.legs:
   var wrist := turtle.to_local(leg.palm.global_position)
   folded = folded and absf(wrist.x)<.08 and absf(wrist.z)<.12 and wrist.y>.022
   planted = planted and absf(wrist.x)>.09 and wrist.y<.019
  var nose := turtle.to_local(skull.to_global(Vector3(0,0,-.043)))
  if folded and nose.z>-.14 and avatar.camera_eye().z<.16*turtle.scale.x:retracted=true
  if retracted and folded and nose.z<-.16 and absf(nose.x)>.01:peeked=true
  if peeked and planted and turtle.position.y<avatar.resting_y-.003:braced=true
  # Measure skin on the underside of the throat and along the top seam.
  # The head pivot alone cannot detect either kind of intersection.
  var bones: Array[Transform3D] = []
  for b in rig.get_bone_count():
   bones.append(rig.get_bone_global_pose(b)*rig.get_bone_global_rest(b).affine_inverse())
  for i in neck:
   var height := turtle.position.y/turtle.scale.y
   for k in range(i*4,i*4+4):
    height += (bones[arrays[Mesh.ARRAY_BONES][k]]*points[i]).y*arrays[Mesh.ARRAY_WEIGHTS][k]
   low = minf(low,height)
   if folded and points[i].z>-.181:high = maxf(high,height)
 check(retracted and peeked and braced,"The turtle draws its eyes and feet inside, peeks out, then braces before standing")
 check(low>.003 and high<.068 and is_finite(low) and is_finite(high),
  "The folded neck stays between the shell rim and the ground")
 avatar.animate(1./60.,Vector3.ZERO,"LAND",false,"Wildlife_Shell",duration-.4)
 avatar.animate(1./60.,Vector3.ZERO,"SWIM",false,"",0.)
 check(turtle.get_meta("throat").position.is_zero_approx() and turtle.get_meta("nape").position.is_zero_approx(),
  "Entering water releases the turtle's neck folds")

func check_turtle_turns(avatar: FrogPilot.Wildlife) -> void:
 var turtle := avatar.animal
 var neck: Node3D = turtle.get_meta("head")
 var rest := neck.rotation.x
 for speed: float in [0.,.5]:
  for sign_turn: float in [-1.,1.]:
   avatar.release_footholds()
   var held := true
   var lowest := Vector4(INF,INF,INF,INF)
   var highest := Vector4(-INF,-INF,-INF,-INF)
   var initial := PackedVector3Array()
   var roll := 0.
   for tick in 68:
    avatar.rotation.y -= sign_turn*.045
    var swim := Vector3(float(tick)/39.,.94,0.) if speed>0. else Vector3.ZERO
    avatar.animate(1./60,avatar.basis.z*speed,"SWIM",false,"",0,Vector4.ZERO,swim,Callable(),0.,0.,.27)
    if tick<25:continue
    roll += turtle.rotation.z
    for index in 4:
     var leg: Dictionary = avatar.ground_stride.legs[index]
     var palm := turtle.to_local(leg.palm.global_position)
     if tick==25:initial.append(palm)
     if leg.side==sign_turn and (not leg.hind or speed==0.):
      held = held and palm.distance_to(initial[index])<.002 and leg.palm.rotation.x<-.55
     lowest[index] = minf(lowest[index],palm.z)
     highest[index] = maxf(highest[index],palm.z)
   var reach := highest-lowest
   var outside := 0 if sign_turn>0. else 2
   var direction := "right" if sign_turn>0. else "left"
   var outside_rows := reach[outside]>.025 and reach[outside+1]>.022
   if speed>0.:
    var inside_hind := 3-outside
    check(held and outside_rows and reach[inside_hind]>.022 and absf(roll/43.)<.014,
     "The turtle holds the inside forefoot and rows with both hindfeet and the outside forefoot in a level %s turn"%direction)
   else:
    check(held and outside_rows,
     "The turtle braces the inside feet and rows with the outside feet in a stationary %s pivot"%direction)
 for tick in 24:
  avatar.animate(1./60,avatar.basis.z*.27,"SWIM",false,"",0,Vector4.ZERO,Vector3.ZERO,Callable(),0.,0.,.27)
 var limbs: Array = turtle.get_meta("legs")
 check(avatar.paddle_effort<.01 and neck.rotation.x<rest-.045 and limbs[1].rotation.y>.47 and limbs[3].rotation.y<-.47,
  "The turtle levels its head underwater and trails both hind feet during a glide")
 check_turtle_webbing(avatar)

func turtle_web_opening(palm: Node3D) -> float:
 var toes: Array = palm.get_meta("web_joints",[])
 if toes.size()!=2:return 0.
 return .5*signf(palm.position.x)*(toes[1].rotation.y-toes[0].rotation.y)

func check_turtle_webbing(avatar: FrogPilot.Wildlife) -> void:
 var paddles: Array = avatar.animal.get_meta("paddles")
 var low := Vector2(INF,INF)
 var high := Vector2(-INF,-INF)
 var alternating := false
 avatar.release_footholds()
 avatar.rotation.y = 0.
 for tick in 94:
  var swim := Vector3(float(tick)/46.,.98,0.)
  avatar.animate(1./60,avatar.basis.z*.51,"SWIM",false,"",0.,Vector4.ZERO,swim,Callable(),0.,0.,.23)
  if tick<25:continue
  var opening := Vector2(turtle_web_opening(paddles[1]),turtle_web_opening(paddles[3]))
  low = low.min(opening)
  high = high.max(opening)
  alternating = alternating or (opening.x>.20 and opening.y<-.12)
 check(high.x>.30 and high.y>.30 and low.x<-.17 and low.y<-.17 and alternating,
  "The hind toes spread on the push and fold on the return, alternating between feet")
 for tick in 23:
  avatar.animate(1./60,Vector3.ZERO,"LAND",false,"",0.)
 check(absf(turtle_web_opening(paddles[1]))<.001 and absf(turtle_web_opening(paddles[3]))<.001,
  "Both hind webs relax into their standing pose after the bank transition")

func check_hillside(id: StringName) -> void:
 var avatar := FrogPilot.Wildlife.new()
 avatar.configure(FrogPilot.Wildlife.ROSTER.find_custom(func(entry):return entry.id==id))
 root.add_child(avatar)
 var dog := id==&"GoldenRetriever"
 var turtle := id==&"PaintedTurtle"
 var pads: Array = avatar.animal.legs if dog else avatar.ground_stride.legs
 var plastron := INF
 if turtle:
  # Sample the underside between the girdles, away from the tucked feet.
  for mesh in avatar.animal.get_children():
   if not mesh is MeshInstance3D:continue
   var points: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   for point in points:
    var local: Vector3 = mesh.transform*point
    if absf(local.x)<.082 and absf(local.z)<.09:plastron=minf(plastron,local.y)
 var normal := Vector3(-.16,1.,.24).normalized()
 var walking := true
 var aligned := true
 var planted := true
 var supported := true
 var neutral := true
 var lifted := true
 var prior_tip := Vector3.INF
 for factor in [.5,1.,2.]:
  var origin := Vector3(2.,.72+factor*1.12,-.6)
  var floor_hit := func(point: Vector3, _size: float) -> Dictionary:
   var at := point-Vector3.UP*((point-origin).dot(normal)/normal.y)
   return {"position":at,"normal":normal}
  avatar.scale=Vector3.ONE*factor
  avatar.position=origin+Vector3.UP*.007*factor
  avatar.rotation.y=.84
  avatar.release_footholds()
  for tick in 8:
   avatar.animate(1./60,Vector3.ZERO,"LAND",false,"",0,Vector4.ZERO,Vector3.ZERO,floor_hit)
  var support := avatar.ground_mount
  var size := avatar.animal.global_basis.x.length()
  aligned = aligned and support.global_basis.y.normalized().dot(normal)>.9999 and absf((support.global_position-origin).dot(normal))<.0001
  var grip := 0
  for leg in pads:
   var wrist: Vector3 = leg.paw.global_position if dog else leg.palm.global_position
   var pad_height: float = .032 if dog else leg.height
   var gap := (wrist-origin).dot(normal)/size-pad_height
   if absf(gap)<.006:grip+=1
  planted = planted and grip==4
  var head_y := 0.
  if turtle:head_y=avatar.animal.to_local(avatar.animal.get_meta("skull").global_position).y
  if dog:avatar.animal.idle_seconds=5.51
  for tick in 65:
   avatar.animate(1./60,Vector3.ZERO,"LAND",false,"" if dog else "Wildlife_Play",
    0. if dog else float(avatar.controls.gestures[0][1])-tick/60.,Vector4.ZERO,Vector3.ZERO,floor_hit)
  if dog:
   var hip: Vector3 = avatar.animal.pelvis.global_position
   var tail: Vector3 = avatar.animal.tail_tip.global_position
   supported = supported and (hip-origin).dot(normal)/size<.18 and absf((tail-origin).dot(normal)/size-.065)<.025
  elif turtle:
   var skull: Node3D = avatar.animal.get_meta("skull")
   var shell := (avatar.animal.global_position-origin).dot(normal)/size+plastron
   lifted = lifted and avatar.animal.to_local(skull.global_position).y>head_y+.020
   for index in [1,3]:
    var foot: Node3D = pads[index].palm
    lifted = lifted and (foot.global_position-origin).dot(normal)/size>.011
   supported = supported and absf(shell)<.002 and avatar.animal.global_basis.y.normalized().dot(normal)>.995
  else:
   var body: Node3D = avatar.rig.body
   supported = supported and absf((body.global_position-origin).dot(normal)/size-.095)<.009
   var tip: Vector3 = avatar.rig.tail_links[-1].global_position
   var relative := support.to_local(tip)
   supported = supported and absf((tip-origin).dot(normal)/size-.01)<.008
   if prior_tip.is_finite():supported = supported and relative.distance_to(prior_tip)<.001
   prior_tip = relative
  avatar.release_footholds()
  var travel := Vector3(sin(avatar.rotation.y),0,cos(avatar.rotation.y))*(.21 if turtle else .53)
  travel.y = -travel.dot(normal)/normal.y
  var samples := 0
  var held := 0
  for tick in 96:
   avatar.position+=travel*(factor/60.)
   avatar.animate(1./60,travel,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,floor_hit)
   for leg in pads:
    var contact: Vector3 = leg.contact
    if not contact.is_finite():continue
    samples+=1
    var planted_foot: Node3D = leg.paw if dog else leg.palm
    if planted_foot.global_position.distance_to(contact)<.004*size:held+=1
  # The retriever eases out of a planted paw during toe-off.
  walking = walking and samples>200 and held>samples*(.85 if dog else .95)
  var land_angle := support.quaternion.angle_to(Quaternion.IDENTITY)
  avatar.animate(1./60,Vector3.ZERO,"SWIM",false,"",0)
  # The animal blends the bank angle out over its first strokes.
  var entry_angle := support.quaternion.angle_to(Quaternion.IDENTITY)
  neutral = neutral and entry_angle>.05 and entry_angle<land_angle
  for tick in 32:avatar.animate(1./60,Vector3.ZERO,"SWIM",false,"",0)
  neutral = neutral and support.basis.y.dot(Vector3.UP)>.99999 and absf(support.position.y)<.0001
 check(aligned and planted,"%s aligns all four feet with an elevated bank at three sizes"%id)
 check(supported and lifted,"%s keeps the resting pose relative to the ground across size and altitude changes"%id)
 check(walking,"%s holds footholds while crossing the bank at all three sizes"%id)
 check(neutral,"%s releases the bank angle on entering water"%id)
 if id==&"Opossum":
  check_curl_clearance(avatar)
  check_bark_reversal(avatar)
 avatar.free()

func check_curl_clearance(avatar: FrogPilot.Wildlife) -> void:
 var rig: Dictionary = avatar.rig
 var imported := rig.has("skeleton")
 var jaw_point := Vector3(0,-.017,-.112) if imported else Vector3(0,-.036,-.115)
 var lowest := INF
 var bend := 0.
 var rotation_step := 0.
 var poses: Array[Quaternion] = []
 var braced := 0
 # The jaw can clear the soil while the opposite ear is buried. Check
 # the weighted vertices of the lower ear on the actual imported mesh.
 var ear := PackedInt32Array()
 var skin: Array = rig.mesh.mesh.surface_get_arrays(0) if imported else []
 if imported:
  var points: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
  for i in points.size():
   if points[i].x<-.045 and points[i].y>.050 and points[i].z<-.228:ear.append(i)
 var clearance := INF
 var nose_height := INF
 avatar.release_footholds()
 for tick in 61:
  var playing := tick>0 and tick<=32
  avatar.animate(1./60,Vector3.ZERO,"LAND",false,"Wildlife_Play" if playing else "",
   2.5-tick/60. if playing else 0.)
  if tick>32 and avatar.opossum_roll>.18 and avatar.opossum_roll<.46:
   var fore: Dictionary = avatar.ground_stride.legs[2]
   var local := avatar.ground_mount.to_local(fore.palm.global_position)/avatar.animal.scale.x
   var target := Vector3(-fore.rest.x,fore.height,-fore.rest.z)
   if local.distance_to(target)<.005 and absf(rig.jaw.rotation.x)<.06:braced+=1
  if imported:
   var skeleton: Skeleton3D = rig.skeleton
   var into_ground := avatar.ground_mount.global_transform.affine_inverse()*skeleton.global_transform
   var bones: Array[Transform3D] = []
   for bone in skeleton.get_bone_count():
    bones.append(into_ground*skeleton.get_bone_global_pose(bone)*skeleton.get_bone_global_rest(bone).affine_inverse())
   for i in ear:
    var height := 0.
    for k in range(i*4,i*4+4):
     height += (bones[skin[Mesh.ARRAY_BONES][k]]*skin[Mesh.ARRAY_VERTEX][i]).y*skin[Mesh.ARRAY_WEIGHTS][k]
    clearance = minf(clearance,height/avatar.animal.scale.x)
   if tick==32:
    var nose: Vector3 = rig.head.to_global(Vector3(0,-.069,-.16))
    nose_height = avatar.ground_mount.to_local(nose).y/avatar.animal.scale.x
  var chin: Vector3 = rig.jaw.to_global(jaw_point)
  lowest = minf(lowest,avatar.to_local(chin).y)
  var origin: Vector3 = rig.tail.global_position
  var previous := Vector3.ZERO
  for index in rig.tail_links.size():
   var joint: Node3D = rig.tail_links[index]
   var pose := joint.get_parent_node_3d().global_basis.orthonormalized().get_rotation_quaternion()
   if tick==0:poses.append(pose)
   rotation_step = maxf(rotation_step,pose.angle_to(poses[index]))
   poses[index] = pose
   var direction := joint.global_position-origin
   if previous!=Vector3.ZERO:bend=maxf(bend,previous.angle_to(direction))
   origin=joint.global_position
   previous=direction
 if imported:
  check(clearance>-.002 and clearance<.010 and nose_height>.024 and nose_height<.060,
   "The opossum settles its muzzle beside the paws without burying the lower ear")
 check(braced>=3,"The opossum closes its jaw and braces a forepaw before raising the haunches")
 check(lowest>.005,"The opossum's chin clears the ground throughout the roll and recovery")
 var max_bend := .35 if imported else .90
 check(bend<max_bend and rotation_step<.60,"The tail curls without reversing or twisting abruptly during recovery")

func check_bark_reversal(avatar: FrogPilot.Wildlife) -> void:
 # Stop on the same stroke each time, then back down a cylindrical trunk.
 # The supporting claws should stay hooked as the head looks around.
 avatar.release_footholds()
 avatar.scale = Vector3.ONE
 avatar.rotation = Vector3(-PI*.5,0,0)
 avatar.position = Vector3(0,1.,-.34)
 var bark := func(point: Vector3) -> Dictionary:
  var normal := point.slide(Vector3.UP).normalized()
  return {"position":normal*.34+Vector3.UP*point.y,"normal":normal,"grip":1.,"base_y":0.}
 var cycle := 0.
 var largest := 0.
 var size := avatar.animal.scale.x
 var before := Vector3.ZERO
 var looked := false
 var held := true
 for tick in 120:
  var velocity := Vector3.UP*(.32 if tick<64 else 0. if tick<91 else -.31)
  var previous := PackedVector3Array()
  for leg in avatar.ground_stride.legs:previous.append(leg.palm.global_position)
  avatar.position += velocity/60.
  cycle += velocity.y/(60.*.46)
  avatar.animate(1./60.,velocity,"CLIMB",false,"",0.,Vector4.ZERO,Vector3.ZERO,bark,0.,cycle)
  var nose: Vector3 = avatar.rig.head.to_global(Vector3(0,-.069,-.16))
  if tick==75:before = nose
  if tick==90:looked = nose.distance_to(before)>.03*size
  if tick<75:continue
  for index in 4:
   var leg: Dictionary = avatar.ground_stride.legs[index]
   var step := previous[index].distance_to(leg.palm.global_position)/size
   largest = maxf(largest,step)
   if tick<=90:held = held and step<.001 and leg.knuckles.rotation.x<-.35
 check(held and looked,"The opossum looks around while holding the trunk with all four sets of claws")
 check(largest<.055,"Reversing down the tree continues the stroke without jumping across a paw span")

 # Reverse partway through a pivot. The same feet should take the load
 # again without snapping to the start of an unrelated climbing stride.
 var stride := avatar.ground_stride
 var frame := avatar.basis
 var angle := 0.
 var previous := PackedVector3Array()
 for leg in stride.legs:previous.append(leg.palm.global_position)
 for tick in 92:
  var speed := -.30 if tick<34 else .30
  if not stride.turn_on_trunk(1./60.,speed,true):
   avatar.position.y += speed/60.
   cycle += speed/(60.*.46)
  angle = maxf(angle,stride.trunk_angle())
  avatar.basis = frame*Basis(Vector3.UP,stride.trunk_angle())
  avatar.animate(1./60.,Vector3.ZERO,"CLIMB",false,"",0.,Vector4.ZERO,Vector3.ZERO,bark,0.,cycle)
  for index in 4:
   var at: Vector3 = stride.legs[index].palm.global_position
   largest = maxf(largest,previous[index].distance_to(at)/size)
   previous[index] = at
 check(angle>.60 and stride.turn_time<0. and not stride.facing_down and largest<.055,
  "Reversing mid-turn recovers the previous grips and resumes climbing without a paw jump")

func check_turtle_steps(pilot: FrogPilot) -> void:
 var avatar := pilot.animal_avatar
 var controls: ExplorerControls = game.controls
 var world := pilot.woodland
 var shelf := WoodlandWorld.WEST_SHELF_CENTER
 var starts := [Vector3(9.62,0,5.93),Vector3(shelf.x-.20,0,shelf.y),Vector3(0,-.09,0)]
 for stage in starts.size():
  var origin: Vector3 = starts[stage]
  if stage<2:origin.y=world.ground_height(origin.x,origin.z)+.017
  controls.neutralize()
  pilot.reset_position(origin)
  pilot.heading=PI*.5
  pilot.visual_root.basis=Basis(Vector3.UP,pilot.heading)
  await wait(.35)
  var heard := {}
  var correct := true
  var landed := PackedVector3Array()
  for voice in avatar.turtle_step_voices:landed.append(voice.global_position)
  var speed := .50 if stage==0 else .30
  for tick in (76 if stage!=1 else 110):
   controls.remote_velocity=Vector4(speed,0.,0.,0.)
   controls.velocity_until=Time.get_ticks_msec()/1000.+1.
   await physics_frame
   for i in avatar.turtle_step_voices.size():
    var voice := avatar.turtle_step_voices[i]
    if landed[i]==voice.global_position:continue
    landed[i]=voice.global_position
    var leg := avatar.ground_stride.legs[i]
    if stage<2:
     var wet := voice.stream==WoodlandWorld.POND_PLIP
     var surface := world.water_level_at(landed[i].x,landed[i].z)
     correct = correct and leg.stance and wet==(stage==1)
     if wet:correct = correct and absf(landed[i].y-surface)<.002 and pilot.mode=="WADE"
     else:correct = correct and leg.contact.is_finite() and landed[i].distance_to(leg.contact)<.023 and pilot.mode=="LAND"
    heard[i] = heard.get(i,false) or voice.playing
  controls.neutralize()
  if stage==0:
   check(correct and heard.size()==4 and heard.values().all(func(playing):return playing),
    "All four turtle feet make dry taps at their planted contacts")
   await wait(.30)
   for i in avatar.turtle_step_voices.size():landed[i]=avatar.turtle_step_voices[i].global_position
   await wait(.25)
   check(avatar.turtle_step_voices.all(func(voice):return not voice.playing) and
    landed==PackedVector3Array(avatar.turtle_step_voices.map(func(voice):return voice.global_position)),
    "The turtle stays quiet after its feet settle")
  elif stage==1:
   check(correct and heard.values().has(true),"Turtle steps in the shallows make small taps at the water surface")
  else:
   check(heard.is_empty() and pilot.mode=="SWIM","The swimming turtle makes no ground contact sounds")
 pilot.reset_position()


func check_turtle_shore(pilot: FrogPilot) -> void:
 var avatar := pilot.animal_avatar
 var controls: ExplorerControls = game.controls
 var skull: Node3D = avatar.animal.get_meta("skull")
 var start := Vector3(3.68,0,-.06)
 start.y=pilot.woodland.ground_height(start.x,start.z)+.014
 pilot.reset_position(start)
 pilot.heading=-PI*.5
 pilot.visual_root.basis=Basis(Vector3.UP,pilot.heading)
 await wait(.18)
 var floats := false
 var rows := false
 var early := false
 var lowest := INF
 var exit := false
 for tick in 300:
  controls.remote_velocity=Vector4(.38 if tick<127 else -.38,0,0,0)
  controls.velocity_until=Time.get_ticks_msec()/1000.+1.
  await physics_frame
  var depth: float = pilot.woodland.water_depth_at(pilot.position)
  if not floats and pilot.mode=="WADE":
   early = early or (avatar.paddle_effort>.35 and depth<.070)
   lowest = minf(lowest,skull.to_global(Vector3(0,.003,-.044)).y)
  if pilot.mode=="SWIM":
   if not floats:floats=depth<.102
   if pilot.action_name=="Water_Entry" and pilot.action_timer>.20:
    rows = rows or pilot.swim_phase>.10
  if floats and pilot.mode=="LAND" and pilot.is_on_floor():
   exit=avatar.ground_stride.legs.any(func(leg):return leg.contact.is_finite())
   if exit:break
 controls.velocity_until=0.
 controls.remote_velocity=Vector4.ZERO
 check(early and is_finite(lowest) and lowest>0.,"The turtle begins paddling with its nose clear of the shallows")
 check(floats and rows,"The shell floats at its own draft and the first stroke powers the entry")
 check(exit,"The turtle plants its feet on the bank as the water recedes")
 # At the same swimming depth, compare the lily stand on the east bank
 # with open water on the southeast side of the pond.
 pilot.reset_position(Vector3(2.366,-.102,-.698))
 pilot.heading=-PI*.375
 await wait(.45)
 var draft := pilot.position.y
 check(avatar.lily_dip>.94 and skull.to_global(Vector3(0,.003,-.044)).y<0.,
  "The turtle slips its head below the floating leaves")
 pilot.position=Vector3(1.852,draft,1.314)
 pilot.velocity=Vector3.ZERO
 await wait(.50)
 check(avatar.lily_dip<.05 and skull.to_global(Vector3(0,.003,-.044)).y>0. and absf(draft-pilot.position.y)<.015,
  "The turtle lifts its nose in open water without changing the player's depth")
 pilot.reset_position()

func check_turtle_bank_handoff(pilot: FrogPilot) -> void:
 var avatar := pilot.animal_avatar
 var skull: Node3D = avatar.animal.get_meta("skull")
 var controls: ExplorerControls = game.controls
 pilot.reset_position(Vector3(2.68,-.085,-.06))
 pilot.heading=PI*.5
 pilot.visual_root.basis=Basis(Vector3.UP,pilot.heading)
 await wait(.4)
 var prior_mode := ""
 var prior_shell := Vector3.ZERO
 var prior_pads := PackedVector3Array()
 var largest_shell := 0.
 var largest_paw := 0.
 var lowest_wrist_clearance := INF
 var exit_tick := -1
 var front_plant := -1
 var rear_plant := -1
 var clears_bank := false
 for tick in 150:
  controls.remote_velocity=Vector4(.38,0.,0.,0.)
  controls.velocity_until=Time.get_ticks_msec()/1000.+1.
  await physics_frame
  var shell := avatar.animal.global_position-pilot.global_position
  var pads := PackedVector3Array()
  if prior_mode=="SWIM" and pilot.mode=="WADE":exit_tick=tick
  for leg in avatar.ground_stride.legs:
   var pad: Vector3 = leg.palm.global_position
   var local := pad-pilot.global_position
   if pilot.mode in ["SWIM","WADE"]:
    var bed: float = pilot.woodland.ground_height(pad.x,pad.z)
    lowest_wrist_clearance = minf(lowest_wrist_clearance,pad.y-bed)
   if exit_tick>=0:
    largest_paw=maxf(largest_paw,local.distance_to(prior_pads[pads.size()]))
    if leg.contact.is_finite() and pad.distance_to(leg.contact)<.008:
     if leg.hind and rear_plant<0:rear_plant=tick
     if not leg.hind and front_plant<0:front_plant=tick
   pads.append(local)
  if exit_tick>=0:
   largest_shell=maxf(largest_shell,shell.distance_to(prior_shell))
   if pilot.mode=="LAND":
    clears_bank=skull.to_global(Vector3(0,.003,-.044)).y>0.
    break
  prior_shell=shell
  prior_pads=pads
  prior_mode=pilot.mode
 controls.neutralize()
 check(exit_tick>=0 and largest_shell<.012 and largest_paw<.040,
  "The turtle's shell and feet transition continuously from swimming to wading")
 check(front_plant>=0 and rear_plant>front_plant and clears_bank,
  "The turtle gets its forefeet onto the bank while the hindfeet finish paddling")
 check(lowest_wrist_clearance>=-.003 and lowest_wrist_clearance<.014,
  "The turtle's lowest wrist skims the pond bed on approach (clearance %.3f m)"%lowest_wrist_clearance)
 pilot.reset_position()

func check_turtle_basking_stone(pilot: FrogPilot) -> void:
 var world := pilot.woodland
 var turtle := pilot.animal_avatar
 var rock := world.get_node("BaskingStone") as MeshInstance3D
 var collider := rock.get_child(0)
 var direction := rock.global_basis.z.normalized()
 var center := rock.global_position
 var toe := center-direction*.55
 var water := world.water_level_at(toe.x,toe.z)
 var edge := world.ground_hit(toe+Vector3.UP*.32,toe.y-.40,1,[pilot.get_rid()])
 var crown := world.ground_hit(center+Vector3.UP*.29,center.y-.34,1,[pilot.get_rid()])
 var resident: Vector3 = world.wildlife.to_global(world.wildlife._bask_home)
 check(not edge.is_empty() and not crown.is_empty() and edge.collider==collider and crown.collider==collider and (
  edge.position.y<water-.045 and crown.position.y>water+.070 and crown.normal.y>.88
  and absf(crown.position.y-resident.y)<.003),
  "The basking stone has a solid submerged approach and a dry crown at the resident's perch")
 var climbed := true
 var used_forefeet := true
 var held_bask := true
 var largest_step := 0.
 var returned := false
 for size: float in [.75,1.,1.3]:
  pilot.reset_position()
  if not pilot.try_resize(size):
   climbed = false
   continue
  var start := center-direction*.85+rock.global_basis.x*(.10*(size-1.))
  start.y = water-.086*size
  pilot.reset_position(start)
  pilot.heading = atan2(direction.x,direction.z)
  pilot.visual_root.basis = Basis(Vector3.UP,pilot.heading)
  await wait(.39)
  var from_water: bool = pilot.mode=="SWIM"
  var front_contact := -1
  var rear_contact := -1
  var prior := turtle.animal.global_position
  var reached := false
  for tick in 327:
   pilot.controls.remote_velocity = Vector4(.39*size,0.,0.,0.)
   pilot.controls.velocity_until = Time.get_ticks_msec()/1000.+1.
   await physics_frame
   var pose := turtle.animal.global_position
   largest_step = maxf(largest_step,pose.distance_to(prior)/size)
   prior = pose
   for leg in turtle.ground_stride.legs:
    var pad: Vector3 = leg.palm.global_position
    var touch := world.ground_hit(pad+Vector3.UP*.11*size,pad.y-.15*size,1,[pilot.get_rid()])
    if touch.is_empty() or touch.collider!=collider:continue
    var clearance: float = (pad-touch.position).dot(touch.normal)/size
    if clearance<-.004 or clearance>.016:continue
    if leg.hind and rear_contact<0:rear_contact = tick
    if not leg.hind and front_contact<0 and pilot.mode=="SWIM":front_contact = tick
   if pilot.mode=="LAND" and pilot.is_on_floor() and (pilot.position-center).dot(direction)>.014:
    reached = pilot.position.y>water+.071 and pilot.jump_phase==FrogPilot.JumpPhase.NONE
    break
  pilot.controls.neutralize()
  climbed = climbed and from_water and reached
  used_forefeet = used_forefeet and front_contact>=0 and rear_contact>front_contact+4
  await wait(.36)
  key(KEY_G);key(KEY_G,false)
  await wait(.94)
  var rest := pilot.position
  held_bask = held_bask and turtle.turtle_bask>.98 and pilot.is_on_floor() and rest.y>water+.066
  key(KEY_G);key(KEY_G,false)
  await wait(.51)
  held_bask = held_bask and turtle.turtle_bask<=.005 and pilot.position.distance_to(rest)<.004
  if is_equal_approx(size,1.):
   for tick in 258:
    pilot.controls.remote_velocity = Vector4(-.38,0.,0.,0.)
    pilot.controls.velocity_until = Time.get_ticks_msec()/1000.+1.
    await physics_frame
    if pilot.mode=="SWIM" and pilot.position.y<water-.050:
     returned = true
     break
   pilot.controls.neutralize()
 check(climbed and largest_step<.024,
  "A turtle can swim up the basking stone at three sizes without jumping (%.3f m largest shell step)"%largest_step)
 check(used_forefeet,"The forefeet reach the stone before the hind feet leave the water")
 check(held_bask,"Basking and standing up both work on the exposed stone")
 check(returned,"The turtle can leave the stone and resume swimming")
 pilot.reset_position()
 pilot.try_resize(1.)
 pilot.reset_position()


func check_turtle_bed_rest(pilot: FrogPilot) -> void:
 var world := pilot.woodland
 var turtle := pilot.animal_avatar
 var center := world.to_global(Vector3(.49,0.,.16))
 var surface := world.water_level_at(center.x,center.z)
 var settled := true
 var feet_supported := true
 var held := true
 var woke := true
 var ignored_at_surface := false
 var largest_step := 0.
 for size: float in [.75,1.,1.30]:
  pilot.reset_position()
  if not pilot.try_resize(size):
   settled = false
   continue
  var start := Vector3(center.x,surface-.085*size,center.z)
  pilot.reset_position(start)
  await wait(.88)
  if is_equal_approx(size,1.):
   key(KEY_G);key(KEY_G,false)
   await wait(.11)
   ignored_at_surface = pilot.mode=="SWIM" and pilot.action_name!="Wildlife_BedRest"
  for tick in 370:
   pilot.controls.remote_velocity = Vector4(0.,0.,-.46*size,0.)
   pilot.controls.velocity_until = Time.get_ticks_msec()/1000.+1.
   await physics_frame
   if pilot._turtle_bed_gap(size)<.152:break
  pilot.controls.neutralize()
  var approach := pilot.global_position.y
  key(KEY_G);key(KEY_G,false)
  var previous := turtle.animal.global_position
  for tick in 154:
   await physics_frame
   var shell := turtle.animal.global_position
   largest_step = maxf(largest_step,shell.distance_to(previous)/size)
   previous = shell
   if turtle.turtle_bed_rest>=.998:break
  var landed: bool = pilot.mode=="SWIM" and pilot.is_on_floor() and turtle.turtle_bed_rest>=.998
  settled = settled and landed and approach-pilot.global_position.y>.035*size
  var plastron := turtle.animal.to_global(Vector3.UP*(-turtle.plastron_y/turtle.animal.scale.y))
  var hit := pilot._animal_floor(plastron,size)
  feet_supported = feet_supported and not hit.is_empty() and absf((plastron-hit.position).dot(hit.normal))/size<.024
  for leg in turtle.ground_stride.legs:
   var pad: Vector3 = leg.palm.global_position
   var support := pilot._animal_floor(pad,size)
   var height: float = INF if support.is_empty() else (pad-support.position).dot(support.normal)/size
   feet_supported = feet_supported and absf(height-leg.height)<.023
  var skull: Node3D = turtle.animal.get_meta("skull")
  var first := skull.global_position
  var bottom := pilot.global_position
  var quiet := true
  for tick in 71:
   await physics_frame
   quiet = quiet and not turtle.turtle_surface_touch.is_finite() and turtle.paddle_effort<.012
  held = held and quiet and turtle.turtle_bed_rest>=.998 and bottom.distance_to(pilot.global_position)<.005*size
  held = held and first.distance_to(skull.global_position)<.007*size
  if size<1.:
   key(KEY_G);key(KEY_G,false)
  var rose := false
  for tick in 98:
   if size>=1.:
    pilot.controls.remote_velocity = Vector4(0.,0.,.31*size,0.) if size>1. else Vector4(.23*size,0.,0.,0.)
    pilot.controls.velocity_until = Time.get_ticks_msec()/1000.+1.
   await physics_frame
   if pilot.global_position.y>bottom.y+.053*size and turtle.turtle_bed_rest<=.001 and pilot.mode=="SWIM":
    rose = true
    break
  pilot.controls.neutralize()
  woke = woke and landed and rose
 check(ignored_at_surface,"B/G keeps the turtle afloat when it is away from the bed")
 check(settled and largest_step<.021,
  "A submerged painted turtle sinks to the bed smoothly at three sizes (%.3f m largest shell step)"%largest_step)
 check(feet_supported,"The painted turtle rests its lower shell and four feet on the pond bed")
 check(held,"The turtle stays still on the bed without paddling or making a surface ripple")
 check(woke,"B/G, forward input and ascent each release the underwater rest")
 pilot.reset_position()
 pilot.try_resize(1.)
 pilot.reset_position()


func check_turtle_reverse(pilot: FrogPilot) -> void:
 var avatar := pilot.animal_avatar
 var controls: ExplorerControls = game.controls
 pilot.reset_position(Vector3(-.8,-.089,-.35))
 pilot.heading=0.
 pilot.visual_root.basis=Basis.IDENTITY
 await wait(.4)
 var previous := Vector2.ZERO
 var paired_advance := 0.
 var start := Vector3.INF
 var diagonal := Vector3.INF
 var paired_turn := false
 var finishes_turn := false
 for tick in 137:
  var speed := .36 if tick<47 or tick>=113 else -.30
  var yaw := -1.84 if tick>=81 and tick<113 else 0.
  controls.remote_velocity=Vector4(speed,0,0,yaw)
  controls.velocity_until=Time.get_ticks_msec()/1000.+1.
  await physics_frame
  var pads := PackedFloat32Array()
  for leg in avatar.ground_stride.legs:
   pads.append(avatar.animal.to_local(leg.palm.global_position).z)
  var heels := Vector2(pads[1],pads[3])
  if tick>=47 and tick<81 and pilot.velocity.dot(pilot.forward())>.025 and absf(heels.x-heels.y)<.004:
   paired_advance+=maxf(0.,minf(previous.x-heels.x,previous.y-heels.y))
  previous = heels
  if tick<81 or tick>=113:continue
  var phase := fposmod(avatar.turtle_reverse_cycle,1.)
  var wrists := Vector3(pads[2],pads[1],pads[3])
  if phase>=.22 and phase<.26:start=wrists
  if phase>=.40 and phase<.45 and start.is_finite():
   paired_turn=paired_turn or (wrists.x-start.x>.018 and start.y-wrists.y>.025 and absf(wrists.z-start.z)<.016)
   diagonal=wrists
  if phase>=.68 and phase<.75 and diagonal.is_finite():
   finishes_turn=finishes_turn or wrists.z-diagonal.z>.025
 controls.neutralize()
 check(paired_advance>.023,"Both turtle hindfeet sweep forward together while the body is still braking (%.3f m)"%paired_advance)
 check(paired_turn and finishes_turn,
  "The turtle backs around a turn with a diagonal pull followed by the outside hindfoot")
 check(pilot.mode=="SWIM" and pilot.velocity.dot(pilot.forward())>.28 and avatar.turtle_reverse_swim<.02,
  "The turtle resumes its forward stroke after backing around a turn")
 pilot.reset_position()

func check_turtle_quick_dive(pilot: FrogPilot) -> void:
 var turtle := pilot.animal_avatar
 var skull: Node3D = turtle.animal.get_meta("skull")
 var paddles: Array = turtle.animal.get_meta("paddles")
 var water := pilot.woodland
 pilot.reset_position(Vector3(-.8,-.089,-.35))
 pilot.heading=0.
 pilot.visual_root.basis=Basis.IDENTITY
 await wait(.55)
 var start := pilot.position
 var heading: Vector3 = pilot.forward()
 var deepest := start.y
 var lowest_nose := skull.to_global(FrogPilot.Wildlife.TURTLE_NOSTRILS).y
 var pitched := false
 var opened_webs := false
 var splash_count := 0
 var audible := false
 var ripple := false
 key(KEY_SPACE);key(KEY_SPACE,false)
 for tick in 47:
  var voice: int = water.next_pond_splash_voice
  await physics_frame
  deepest=minf(pilot.position.y,deepest)
  lowest_nose=minf(lowest_nose,skull.to_global(FrogPilot.Wildlife.TURTLE_NOSTRILS).y)
  pitched=pitched or turtle.animal.rotation.x<-.24
  opened_webs=opened_webs or (paddles[1].rotation.x<-.65 and paddles[3].rotation.x<-.65
   and turtle_web_opening(paddles[1])>.22 and turtle_web_opening(paddles[3])>.22)
  if turtle.turtle_dive_touch.is_finite():
   splash_count+=1
   var center := water.to_local(turtle.turtle_dive_touch)
   for ring in water.pond_ripples:
    ripple=ripple or (ring.center.distance_to(Vector2(center.x,center.z))<.002 and is_equal_approx(ring.strength,.50))
   audible=audible or (water.next_pond_splash_voice!=voice and water.pond_splash_voices[voice].playing)
 check(pitched and opened_webs and lowest_nose<-.11,
  "The quick dive tips the shell, brings the nose under and opens both hind webs on the kick")
 var descent := start.y-deepest
 var glide := (pilot.position-start).dot(heading)
 check(pilot.mode=="SWIM" and descent>.12 and glide>.06,
  "Space from the surface carries the turtle forward and down (%.3f m glide, %.3f m dive)"%[glide,descent])
 check(splash_count==1 and audible and ripple,"The turtle makes one audible ripple as the nose slips beneath the surface")
 key(KEY_SPACE);key(KEY_SPACE,false)
 await physics_frame
 await physics_frame
 check(pilot.action_timer<=0.,"Space below the surface leaves normal depth controls active")
 pilot.reset_position()

func check_turtle_pondweed(pilot: FrogPilot) -> void:
 var avatar := pilot.animal_avatar
 var water := pilot.woodland
 var forage := water.forage
 var index: int = forage.by_species[forage.TURTLE_PONDWEED][0]
 var shoot := forage.sites[index]
 var target: Vector3 = shoot.global_position
 var start: Vector3 = target-Vector3.BACK*float(forage.REACH[forage.TURTLE_PONDWEED])*pilot.metrics.factor
 start.x+=.036
 start.y = -.085
 pilot.reset_position(start)
 pilot.heading=0.
 pilot.visual_root.basis=Basis.IDENTITY
 await wait(.28)
 var from_surface := pilot.food_target()!=index
 key(KEY_K)
 for tick in 100:
  await physics_frame
  if pilot.position.y<=target.y-.044:break
 key(KEY_K,false)
 var found := pilot.food_target()==index and pilot.food_score().contains("Pondweed shoots")
 check(from_surface and found and pilot.mode=="SWIM",
  "Pondweed becomes a food target only when the turtle dives to the submerged shoots")
 var kind := &"PaintedTurtle"
 var count: int = pilot.meals.get(kind,0)
 var cue := CallPlayback.new(avatar.turtle_crop_voice)
 var start_depth := pilot.position.y
 var drift := 0.
 var lowest_gap := INF
 var gaped := false
 var gulp := false
 key(KEY_F);key(KEY_F,false)
 for tick in 38:
  await physics_frame
  if pilot.action_timer>0.:drift=maxf(drift,absf(pilot.position.y-start_depth))
  if shoot.visible:
   lowest_gap=minf(lowest_gap,avatar.turtle_beak_position().distance_to(target))
   gaped=gaped or avatar.animal.get_meta("jaw").rotation.x<-.19
  gulp=gulp or avatar.turtle_swallow
 check(gaped and lowest_gap<.031 and drift<.032,
  "The turtle sculls at the same depth and reaches the leaf with its beak (%.3f m clearance, %.3f m depth change)"%[lowest_gap,drift])
 check(gulp and cue.played() and not shoot.visible and (shoot.get_parent() as MeshInstance3D).visible
  and pilot.meals.get(kind,0)==count+1,
  "A submerged bite plays one leaf clip and removes just the tender tips, leaving the stems")
 forage.advance(forage.REGROW)
 check(shoot.visible,"The submerged shoots regrow through the shared food timer")
 start.y=start_depth
 pilot.reset_position(start)
 pilot.heading=0.
 pilot.visual_root.basis=Basis.IDENTITY
 for tick in 3:await physics_frame
 key(KEY_F);key(KEY_F,false)
 await wait(.14)
 var reached_for_food := pilot.food_index==index
 pilot.heading=PI
 await wait(.35)
 check(reached_for_food and shoot.visible and pilot.meals.get(kind,0)==count+1,
  "Turning the turtle away before the underwater bite leaves the leaf on its stem")
 pilot.reset_position()

func check_turtle_land(pilot: FrogPilot) -> void:
 pilot.reset_position()
 await wait(.20)
 var turtle := pilot.animal_avatar
 var neck: Node3D = turtle.rig.head
 var jaw: Node3D = turtle.animal.get_meta("jaw")
 var paddles: Array = turtle.animal.get_meta("paddles")
 var neck_rest := neck.position
 key(KEY_W)
 var bends_wrist := false
 for tick in 46:
  await physics_frame
  for paddle: Node3D in paddles:
   bends_wrist = bends_wrist or paddle.rotation.x>.10
 key(KEY_W,false)
 await wait(.32)
 check(bends_wrist and pilot.mode=="LAND","The turtle crawls with jointed feet on land")
 key(KEY_SPACE);key(KEY_SPACE,false)
 await wait(.21)
 check(neck.position.z>neck_rest.z+.08 and pilot.jump_phase==FrogPilot.JumpPhase.NONE,
  "Space tucks the turtle under its shell on land")
 # The shell action and brief beak strike advance on physics ticks. A
 # rendered frame can span the entire open part of the strike under load.
 for tick in ceili(float(turtle.controls.call_time)*60.):
  if pilot.action_timer<=0.:break
  await physics_frame
 key(KEY_F);key(KEY_F,false)
 var reached := false
 var snapped := false
 for tick in 36:
  await physics_frame
  if pilot.action_name!="Wildlife_Feed":continue
  if jaw.rotation.x<-.12 and neck.position.z<neck_rest.z-.008:reached=true
  if reached and jaw.rotation.x>-.01:snapped=true
 check(snapped,"The turtle reaches and snaps its beak on F")
 var resting_shell := turtle.animal.position.y
 var rear: Node3D = paddles[1]
 var back_at_rest := turtle.animal.to_local(rear.global_position).z
 var fore_at_rest: Vector3 = paddles[0].global_position
 key(KEY_G);key(KEY_G,false)
 var braced := false
 var reached_back := false
 var lifted := false
 var looked_left := false
 var looked_right := false
 var timer_elapsed := ceili(FrogPilot.Wildlife.TURTLE_BASK_TIME*60.)
 var still_after_timer := 0
 var settled_neck := false
 var scanned_again := false
 var resting_position := pilot.position
 for tick in ceili((FrogPilot.Wildlife.TURTLE_BASK_SCAN_CYCLE+1.55)*60.):
  await physics_frame
  var extension := turtle.animal.to_local(rear.global_position).z-back_at_rest
  if extension<.003 and turtle.animal.position.y<resting_shell-.003:braced=true
  if extension>.024:
   reached_back = reached_back or (braced and fore_at_rest.distance_to(paddles[0].global_position)<.005)
   lifted = lifted or (neck.position.z<neck_rest.z-.014 and neck.rotation.x>.30)
   if tick<timer_elapsed:
    looked_left = looked_left or neck.rotation.y>.09
    looked_right = looked_right or neck.rotation.y<-.09
   elif turtle.turtle_bask>.99 and fore_at_rest.distance_to(paddles[0].global_position)<.005:
    still_after_timer += 1
    settled_neck = settled_neck or (neck.position.z>neck_rest.z-.012 and neck.rotation.x<.28)
    scanned_again = scanned_again or (settled_neck and neck.rotation.y>.09)
 check(lifted and reached_back,"The turtle rests on its shell and braces the forefeet before stretching back to bask")
 check(looked_left and looked_right,"The basking turtle lifts its neck and scans both sides")
 check(still_after_timer>415 and pilot.position.distance_to(resting_position)<.004
  and is_equal_approx(pilot.action_timer,FrogPilot.Wildlife.TURTLE_BASK_HOLD),
  "The turtle stays in its planted bask after the previous time limit (%.1f seconds beyond it)"%[still_after_timer/60.])
 check(settled_neck and scanned_again,"The basking turtle relaxes its neck and resumes slow glances")
 var left_claw := CallPlayback.new(turtle.turtle_step_voices[1])
 var right_claw := CallPlayback.new(turtle.turtle_step_voices[3])
 key(KEY_G);key(KEY_G,false)
 var contact_events := 0
 for tick in 35:
  await physics_frame
  if (turtle.turtle_touchdowns & 0b1010)==0b1010:contact_events += 1
 check(absf(turtle.animal.position.y-resting_shell)<.002 and
  absf(turtle.animal.to_local(rear.global_position).z-back_at_rest)<.005,
  "The turtle brings the feet back under the rim and stands after basking")
 check(contact_events==1 and left_claw.played() and right_claw.played(),
  "Both hind claws sound once as the turtle replants its feet")
 await check_turtle_bask_interruptions(pilot)
 pilot.reset_position()
 await wait(.20)
 key(KEY_V);key(KEY_V,false)
 await wait(.42)
 var origin := pilot.position
 var skull: Node3D = turtle.animal.get_meta("skull")
 var previous := skull.global_position
 var largest := 0.
 var planted := false
 var stopped := true
 key(KEY_W)
 for tick in 42:
  await physics_frame
  largest = maxf(largest,previous.distance_to(skull.global_position)/turtle.animal.global_basis.x.length())
  previous = skull.global_position
  if absf(turtle.animal.to_local(paddles[0].global_position).x)>.09:planted=true
  if not planted and pilot.position.distance_to(origin)>.004:stopped=false
 key(KEY_W,false)
 check(stopped and planted and largest<.025 and pilot.position.distance_to(origin)>.01,
  "Moving during a hiss brings the feet down before travel without popping the head forward")
 pilot.reset_position()

func check_turtle_bask_interruptions(pilot: FrogPilot) -> void:
 var turtle := pilot.animal_avatar
 var planted_before_step := true
 var resumed := true
 var largest := 0.
 for hold in [28,58]:
  pilot.reset_position()
  await wait(.20)
  key(KEY_G);key(KEY_G,false)
  for tick in hold:await physics_frame
  var origin := pilot.position
  var supported := false
  var prior := PackedVector3Array()
  for leg in turtle.ground_stride.legs:prior.append(leg.palm.global_position)
  planted_before_step = planted_before_step and turtle.turtle_bask>.34
  key(KEY_W)
  for tick in 42:
   await physics_frame
   var delta := pilot.position-origin
   if Vector2(delta.x,delta.z).length()>.004:
    planted_before_step = planted_before_step and supported
    break
   supported = supported or (turtle.turtle_bask<=.02 and turtle.ground_stride.legs.all(func(leg):
    return leg.contact.is_finite() and leg.palm.global_position.distance_to(leg.contact)<.008))
   for i in prior.size():
    var pad: Vector3 = turtle.ground_stride.legs[i].palm.global_position
    largest=maxf(largest,pad.distance_to(prior[i]))
    prior[i]=pad
  key(KEY_W,false)
  resumed = resumed and pilot.position.distance_to(origin)>.004
 check(planted_before_step and resumed and largest<.024,
  "Movement ends a partial or full bask after the feet replant (%.3f m largest foot movement per tick)"%largest)
 pilot.reset_position()
 await wait(.20)
 key(KEY_G);key(KEY_G,false)
 await wait(.84)
 var was_basking := turtle.turtle_bask>.98
 key(KEY_G);key(KEY_G,false)
 await wait(.55)
 check(was_basking and turtle.turtle_bask==0. and pilot.action_timer<=0.,
  "Pressing G again brings a basking turtle back onto its feet")

func bridging_bark(possum: FrogPilot.Wildlife) -> bool:
 if possum.ground_stride.transfer.is_empty():return false
 var front := false
 var back := false
 for leg in possum.ground_stride.legs:
  var point: Vector3 = leg.palm.global_position
  if possum.ground_stride.transfer.headfirst:
   if leg.hind:back = back or point.distance_to(leg.lower)<.010
   else:front = front or point.distance_to(leg.first)<.010
  elif leg.hind:back = back or point.distance_to(leg.soil)<.010
  else:front = front or point.distance_to(leg.bark)<.015
 return front and back

func check_opossum_ground_steps(pilot: FrogPilot, possum: FrogPilot.Wildlife) -> void:
 var world := pilot.woodland
 var start := Vector3(11.64,0.,6.37)
 start.y = world.ground_height(start.x,start.z)+.013
 pilot.reset_position(start)
 pilot.heading=0.
 pilot.visual_root.basis=Basis.IDENTITY
 await wait(.24)
 var prints := PackedVector3Array([Vector3.INF,Vector3.INF])
 var sounded := []
 for voice in possum.opossum_step_voices:sounded.append(CallPlayback.new(voice))
 var cue_count := 0
 var close_pairs := 0
 var paired_distances := Vector2.ZERO
 var walking_ahead: Vector3 = pilot.forward()
 var cross_track := walking_ahead.cross(Vector3.UP)
 for tick in 188:
  pilot.controls.remote_velocity=Vector4(.33,0.,0.,0.)
  pilot.controls.velocity_until=Time.get_ticks_msec()/1000.+1.
  await physics_frame
  for index in possum.ground_stride.legs.size():
   if (possum.opossum_touchdowns & (1<<index))==0:continue
   var leg: Dictionary = possum.ground_stride.legs[index]
   var contact: Vector3 = leg.contact
   if not contact.is_finite():continue
   var sole: Vector3 = contact-leg.normal*(leg.height*possum.animal.global_basis.x.length())
   if possum.opossum_step_voices[index].global_position.distance_to(sole)<.002:cue_count+=1
   if not leg.hind:prints[index/2]=contact
   elif prints[index/2].is_finite():
    var offset := contact-prints[index/2]
    var behind := -offset.dot(walking_ahead)
    var beside := absf(offset.dot(cross_track))
    if behind>.016 and behind<.053 and beside>.011 and beside<.031:
     close_pairs+=1
     paired_distances+=Vector2(behind,beside)
 pilot.controls.neutralize()
 var average := paired_distances/maxi(close_pairs,1)
 check(close_pairs>=4,
  "The opossum plants hind paws just behind and outside its fore tracks (%.3f m back, %.3f m aside)"%[average.x,average.y])
 var voices := 0
 for cue in sounded:
  if cue.played():voices+=1
 var sample := possum.opossum_step_voices[0].stream as AudioStreamWAV
 check(voices==4 and cue_count>=11 and sample.data.count(0)<sample.data.size(),
  "The deliberate walk sounds all four paws at their planted ground positions")
 await wait(.36)
 var quiet := true
 for tick in 24:
  await physics_frame
  quiet=quiet and possum.opossum_touchdowns==0 and possum.opossum_step_voices.all(func(v):return not v.playing)
 check(quiet,"Resting paws do not retrigger a step sound")

func check_opossum(pilot: FrogPilot) -> void:
 pilot.reset_position()
 await wait(.20)
 var possum := pilot.animal_avatar
 var jaw: Node3D = possum.rig.jaw
 var tongue: MeshInstance3D = possum.rig.tongue
 var chest: Node3D = possum.rig.body
 var standing := chest.position.y
 var paws := PackedVector3Array()
 for paw: Node3D in possum.rig.paws:paws.append(paw.global_position)
 var display := func() -> bool:
  if jaw.rotation.x>-.48 or chest.position.y>standing-.014 or tongue.visible:return false
  if minf(possum.opossum_ear_pose[0].x,possum.opossum_ear_pose[1].x)<.24:return false
  for i in paws.size():
   if paws[i].distance_to(possum.rig.paws[i].global_position)>.006:return false
  return true
 check(await observe_wildlife_call(pilot,display),"The audible hiss moves the opossum's jaw and folds both ears back over planted paws")
 check(absf(jaw.rotation.x)<.02 and absf(chest.position.y-standing)<.006 and possum.opossum_ear_pose[1].length()<.08,
  "The opossum raises its ears and releases the crouch after hissing")
 await check_opossum_sniff(pilot,possum)
 var grounded_paw: Node3D = possum.ground_stride.legs[0].palm
 var first_support := grounded_paw.global_position
 var drop := CallPlayback.new(possum.opossum_drop_voice)
 key(KEY_G);key(KEY_G,false)
 var supported_frames := 0
 var brace_slip := 0.
 for tick in 11:
  await physics_frame
  if possum.opossum_roll>0. and possum.opossum_roll<=.17:
   var slip := grounded_paw.global_position.distance_to(first_support)
   brace_slip = maxf(brace_slip,slip)
   if slip<.008:supported_frames += 1
 check(possum.opossum_roll>.12 and absf(possum.animal.rotation.z)<1.,
  "The opossum folds the lower legs before rolling onto its flank")
 check(supported_frames>=3,"The opossum leaves its low forepaw planted as the shoulder tips (%.3f m drift)"%brace_slip)
 await wait(.48)
 var body: Node3D = possum.rig.body
 var chin: Vector3 = body.to_local(possum.rig.head.to_global(Vector3(0,-.036,-.14)))
 var folded := true
 for foot: Node3D in possum.rig.paws:
  folded = folded and absf(body.to_local(foot.global_position).z)<.075
 check(absf(possum.animal.rotation.z)>1.55 and possum.to_local(body.global_position).y<.078,
  "The opossum settles onto its side at ribcage height")
 check(folded and chin.z>-.16 and chin.y<-.14 and jaw.rotation.x<-.29
  and possum.rig.spine[0].rotation.x<-.35 and possum.rig.spine[1].rotation.x>.35,
  "Playing dead curls the spine, muzzle and four paws inward with a loose jaw")
 check(drop.played() and jaw.rotation.x<-.29,"The flank makes a leaf rustle as the opossum settles")
 var tongue_tip := tongue.transform*Vector3(0,-.006,-.042)
 var lowest_tongue := INF
 var tongue_vertices: PackedVector3Array = tongue.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for point in tongue_vertices:
  var height := possum.ground_mount.to_local(tongue.to_global(point)).y/possum.animal.scale.y
  lowest_tongue = minf(lowest_tongue,height)
 check(tongue.visible and tongue_tip.z<-.126 and lowest_tongue>.002,
  "The tongue extends past the lowered jaw and clears the ground (%.3f m)"%lowest_tongue)
 var cheek: Vector3 = possum.rig.head.global_position
 var resting := true
 for tick in 108:
  await physics_frame
  resting = resting and possum.opossum_roll>=.99 and possum.rig.head.global_position.distance_to(cheek)<.003
 check(resting and not possum.opossum_drop_voice.playing,"The opossum lies still and quiet on its flank")
 key(KEY_W)
 var retracted_on_side := false
 for tick in 12:
  await physics_frame
  retracted_on_side = retracted_on_side or (not tongue.visible and absf(possum.animal.rotation.z)>1.55)
 check(retracted_on_side,"The opossum retracts its tongue before pushing up from its flank")
 check(possum.opossum_roll>0. and possum.opossum_roll<.9,"The opossum uncoils in stages when interrupted")
 await wait(.30)
 key(KEY_W,false)
 check(absf(possum.animal.rotation.z)<.1,"Movement brings the opossum back onto its feet")
 await check_opossum_groom(pilot,possum)
 await check_opossum_bedding(pilot,possum)
 pilot.reset_position()
 await wait(.20)
 var interrupted_drop := CallPlayback.new(possum.opossum_drop_voice)
 key(KEY_G);key(KEY_G,false)
 for tick in 10:await physics_frame
 var began_tipping := possum.opossum_roll>.12 and possum.opossum_roll<.48
 key(KEY_G);key(KEY_G,false)
 await wait(.47)
 var premature_contact := interrupted_drop.played()
 check(began_tipping and possum.opossum_roll==0. and not premature_contact and not tongue.visible,
  "Pressing G again reverses an unfinished drop without a contact sound")
 key(KEY_SPACE);key(KEY_SPACE,false)
 var fore: Node3D = possum.rig.legs[0]
 var tucked := false
 var landed := false
 for tick in 50:
  await physics_frame
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT:
   tucked = tucked or fore.rotation.x>.12
  if pilot.jump_phase==FrogPilot.JumpPhase.LANDING:
   landed = landed or possum.rig.body.position.y<possum.pivots[possum.rig.body].position.y-.012
 check(tucked and landed,"The opossum tucks its front legs in a hop and braces on landing")

 var tree: Dictionary = game.woodland.trees[0]
 var foot: Vector3 = tree.center+Vector3.RIGHT*(tree.radius+.38)
 foot.y=game.woodland.ground_height(foot.x,foot.z)+.01
 pilot.reset_position(foot)
 pilot.grab_cooldown=0.
 pilot.heading=-PI*.5
 pilot.visual_root.basis=Basis(Vector3.UP,pilot.heading)
 pilot.velocity=Vector3.LEFT*pilot.metrics.walk_speed()
 var controls: ExplorerControls = game.controls
 controls.remote_move=Vector2.LEFT
 controls.remote_aux=Vector2.ZERO
 controls.remote_until=Time.get_ticks_msec()/1000.0+3.0
 controls.velocity_until=0
 for tick in 50:
  await physics_frame
  if pilot.mode=="CLIMB":break
 var pushing := false
 var tip: Node3D = possum.rig.tail_links[-1]
 var last_tip := tip.global_position
 var longest_step := 0.
 var lowest_link := INF
 for tick in 36:
  if possum.ground_stride.transfer.is_empty():break
  pushing = pushing or bridging_bark(possum)
  longest_step = maxf(longest_step,tip.global_position.distance_to(last_tip))
  last_tip = tip.global_position
  for link: Node3D in possum.rig.tail_links:
   lowest_link = minf(lowest_link,link.global_position.y-possum.ground_stride.base_y)
  controls.remote_until=Time.get_ticks_msec()/1000.0+1.0
  await physics_frame
 check(pushing,"The opossum grips the trunk before the hind feet leave the ground")
 var phase_before := float(pilot.climb_phase)
 var paw: Node3D = possum.rig.paws[0]
 var paw_before := paw.rotation
 # Stop at a consistent stride phase with a high forepaw grip on descent.
 for tick in 17:
  controls.remote_until=Time.get_ticks_msec()/1000.0+1.0
  await physics_frame
 check(pilot.mode=="CLIMB" and absf(pilot.climb_phase-phase_before)>.03
  and paw.rotation.distance_to(paw_before)>.015,"The opossum cycles its grasping paws as it climbs")
 var loaded := 0
 var planted := 0
 var lifts := {}
 var opened := {}
 var extended := {}
 var curled := {}
 var toe_clearance := Vector2(INF,-INF)
 var grip_voices := possum.opossum_grip_voices
 var grip_positions := PackedVector3Array()
 for voice in grip_voices:grip_positions.append(voice.global_position)
 var heard_grips := {}
 var aligned_grips := true
 for tick in 48:
  # Keep the injected command alive even if rendering runs behind physics.
  controls.remote_until=Time.get_ticks_msec()/1000.0+1.0
  await physics_frame
  for index in possum.ground_stride.legs.size():
   var leg := possum.ground_stride.legs[index]
   var wrist: Vector3 = leg.palm.global_position
   var voice := grip_voices[index]
   if grip_positions[index]!=voice.global_position:
    grip_positions[index]=voice.global_position
    heard_grips[index]=heard_grips.get(index,false) or voice.playing
    var bark := WoodlandWorld.bark_point(tree,voice.global_position,0.)
    aligned_grips = aligned_grips and leg.contact.is_finite() and bark.distance_to(voice.global_position)<.003
   if leg.contact.is_finite():
    loaded+=1
    if wrist.distance_to(leg.contact)<.004:planted+=1
    if leg.thumb_tip:
     var pad: Vector3 = leg.thumb_pad.global_position
     var surface := pilot._opossum_bark(pad)
     var gap: float = (pad-surface.position).dot(surface.normal)/possum.animal.global_basis.x.length()
     toe_clearance.x = minf(toe_clearance.x,gap)
     toe_clearance.y = maxf(toe_clearance.y,gap)
     if leg.thumb_tip.rotation.z*leg.side>.16:curled[index]=true
   else:
    lifts[leg.palm]=true
    if leg.thumb and leg.thumb.rotation.y*leg.side>.12 and leg.knuckles.rotation.x>-.20:opened[leg.thumb]=true
    if leg.thumb_tip and leg.thumb_tip.rotation.z*leg.side<-.15:extended[index]=true
 if loaded<=105 or planted<=.9*loaded or lifts.size()!=4:
  print("Climbing support samples ",planted," of ",loaded,", distinct paws lifted ",lifts.size())
 check(loaded>105 and planted>.9*loaded and lifts.size()==4,
  "All four climbing paws alternate between a fixed bark grip and a reaching stroke")
 check(aligned_grips and heard_grips.size()==4 and heard_grips.values().all(func(heard):return heard),
  "Each opossum paw scratches at its own contact on the trunk")
 check(extended.size()==2 and curled.size()==2 and toe_clearance.x>=.0015 and toe_clearance.y<.009,
  "Both hind toe tips extend on reach and curl to the bark during grip (%.3f to %.3f m clearance)"%
  [toe_clearance.x,toe_clearance.y])
 controls.remote_move=Vector2.ZERO
 controls.remote_until=0
 await wait(.22)
 var attached := 0
 for paw_node: Node3D in possum.rig.paws:
  var at := paw_node.global_position
  var bark := WoodlandWorld.bark_point(tree,at,0.)
  var separation: float = at.distance_to(bark)/(pilot.metrics.factor*possum.animal.scale.x)
  if separation>.007 and separation<.035:attached+=1
 check(attached==4,"The resting opossum grips the actual trunk with all four pads")
 var links: Array = possum.rig.tail_links
 var end: Vector3 = links[-1].global_position
 var nearest := INF
 for link: Node3D in links:
  var bark := pilot._opossum_bark(link.global_position)
  nearest = minf(nearest,(link.global_position-bark.position).dot(bark.normal)/possum.animal.global_basis.x.length())
 var around := end.distance_to(WoodlandWorld.bark_point(tree,end,0.))/possum.animal.global_basis.x.length()
 check(nearest>.004 and around<.052 and end.y>links[-2].global_position.y,
  "The climbing opossum hooks the tail beside the trunk without passing through it")
 var closed := true
 for leg in possum.ground_stride.legs:
  closed = closed and leg.digits.rotation.x<-.05 and leg.knuckles.rotation.x<-.35
  if leg.thumb:closed = closed and leg.thumb.rotation.y*leg.side<-.32
 check(opened.size()==2 and closed,"Both opposing toes open during reach and close around the bark on contact")
 var trunk_hiss := func() -> bool:
  if pilot.mode!="CLIMB" or jaw.rotation.x>-.48:return false
  return possum.ground_stride.legs.all(func(leg):
   return leg.contact.is_finite() and leg.palm.global_position.distance_to(leg.contact)<.004)
 for index in grip_voices.size():grip_positions[index]=grip_voices[index].global_position
 check(await observe_wildlife_call(pilot,trunk_hiss),"The opossum hisses from the trunk while keeping all four grips")
 check(grip_voices.all(func(voice):return not voice.playing) and
  grip_positions==PackedVector3Array(grip_voices.map(func(voice):return voice.global_position)),
  "Resting bark grips stay quiet")

 var landing := false
 var clearance := INF
 var nose_height := INF
 var muzzle := Vector3(0,-.069,-.16) if possum.rig.has("skeleton") else Vector3(0,-.029,-.146)
 var stride := possum.ground_stride
 var pivot_ticks := 0
 var least_grips := 4
 var headfirst := false
 var axis: Vector3 = tree.basis.y
 var eyes := ExplorerCamera.new()
 eyes.pilot = pilot
 var previous_view := eyes._eye_basis(1./60.).get_rotation_quaternion()
 eyes.initialized = true
 var view_step := 0.
 var descent_taps := 0
 var descent_height := WoodlandWorld.trunk_local_point(tree,pilot.position).y
 # Resume frame-to-frame sampling after the climb and stationary checks.
 last_tip = tip.global_position
 controls.remote_velocity=Vector4(-.30,0,0,0)
 for tick in 300:
  controls.velocity_until=Time.get_ticks_msec()/1000.+1.
  await physics_frame
  var view := eyes._eye_basis(1./60.)
  var current_view := view.get_rotation_quaternion()
  view_step = maxf(view_step,previous_view.angle_to(current_view))
  previous_view = current_view
  if pilot.mode=="CLIMB":
   for index in grip_voices.size():
    if grip_positions[index]!=grip_voices[index].global_position:
     grip_positions[index]=grip_voices[index].global_position
     descent_taps += 1
   if stride.turn_time>=0.:
    pivot_ticks+=1
    var grips := 0
    for leg in stride.legs:
     if leg.contact.is_finite() and leg.palm.global_position.distance_to(leg.contact)<.004:grips+=1
    least_grips = mini(least_grips,grips)
   if stride.facing_down and view.z.dot(axis)<-.95:
    headfirst = headfirst or tip.global_position.y>possum.rig.head.global_position.y
  if not stride.transfer.is_empty() or pilot.mode=="CLIMB":
   longest_step = maxf(longest_step,tip.global_position.distance_to(last_tip))
   for link: Node3D in possum.rig.tail_links:
    lowest_link = minf(lowest_link,link.global_position.y-stride.base_y)
  if pilot.mode=="LAND":
   landing = landing or bridging_bark(possum)
   var nose: Vector3 = possum.rig.head.to_global(muzzle)
   var surface_point := WoodlandWorld.bark_point(tree,nose,0.)
   clearance=minf(clearance,(nose-surface_point).dot(tree.basis.x))
   nose_height=minf(nose_height,nose.y-game.woodland.ground_height(nose.x,nose.z))
   if stride.transfer.is_empty():break
  last_tip = tip.global_position
 controls.remote_velocity=Vector4.ZERO
 controls.velocity_until=0.
 eyes.free()
 check(headfirst and view_step<.18,"The first-person view turns down the trunk and levels out without a sudden flip")
 check(pivot_ticks>50 and least_grips>=2 and headfirst,
  "The opossum keeps at least two pads planted while turning to descend headfirst (start %.3f m, %d pivot ticks)"%
  [descent_height,pivot_ticks])
 check(descent_taps>=4,"The opossum sounds new grips through the turn and descent")
 check(landing and pilot.mode=="LAND" and stride.transfer.is_empty() and pilot.forward().dot(tree.basis.x)>.9,
  "Forepaws land before the hind feet release the bark and the opossum steps away from the tree")
 check(clearance>.002 and nose_height>.005 and is_finite(clearance),
  "The muzzle clears both the bark and the ground through the landing")
 var model_scale := possum.animal.global_basis.x.length()
 longest_step /= model_scale
 lowest_link /= model_scale
 if longest_step>=.10 or lowest_link<=.003:
  print("Tail movement per tick ",longest_step," minimum clearance ",lowest_link)
 check(longest_step<.10 and lowest_link>.003 and is_finite(lowest_link),
  "The tail sweeps clear of the soil without whipping forward when changing between ground and trunk")

 pilot.reset_position()
 var surface := pilot.woodland.water_level_at(0,0)
 pilot.position=Vector3(0,surface-.20,0)
 pilot.velocity=Vector3.ZERO
 key(KEY_W);key(KEY_K)
 await wait(.79)
 key(KEY_W,false);key(KEY_K,false)
 check(pilot.mode=="SWIM" and pilot.position.y>surface-.17 and possum.paddle_effort>.25
  and possum.paddle_tips().size()==2,"The opossum paddles at the surface with its nose raised")
 await check_opossum_scull(pilot,possum)
 await check_opossum_shore(pilot,possum)
 pilot.reset_position()


func check_opossum_sniff(pilot: FrogPilot, possum: FrogPilot.Wildlife) -> void:
 var head: Node3D = possum.rig.head
 var jaw: Node3D = possum.rig.jaw
 var muzzle := possum._opossum_mouth()+Vector3(0,.021,-.004)
 var voice := possum.opossum_sniff_voice
 var paws := PackedVector3Array()
 for paw: Node3D in possum.rig.paws:paws.append(paw.global_position)
 var feet_slip := 0.
 var closest := INF
 var left := INF
 var right := -INF
 var shut := true
 var first := CallPlayback.new(voice)
 var second: CallPlayback
 var heard_first := false
 key(KEY_F);key(KEY_F,false)
 for tick in 86:
  await physics_frame
  var elapsed := possum.opossum_sniff_time
  if elapsed>=.60 and second==null:
   heard_first=first.played() and is_equal_approx(voice.pitch_scale,1.06)
   second=CallPlayback.new(voice)
  if possum.opossum_sniff<=.88:continue
  var tip := head.to_global(muzzle)
  var floor := pilot._animal_floor(tip,head.global_basis.y.length())
  if not floor.is_empty():closest=minf(closest,tip.y-floor.position.y)
  var side := possum.animal.to_local(tip).x
  left=minf(left,side)
  right=maxf(right,side)
  shut=shut and absf(jaw.rotation.x)<.015 and pilot.food_index<0
  for i in paws.size():
   feet_slip=maxf(feet_slip,paws[i].distance_to(possum.rig.paws[i].global_position))
 check(closest>.004 and closest<.056 and right-left>.048 and shut,
  "F without berries sweeps a closed muzzle above the forest floor (%.3f m clearance, %.3f m sweep)"%[closest,right-left])
 check(feet_slip<.012 and possum.opossum_sniff<=.001,
  "The opossum plants all four feet and raises its head after sniffing (%.3f m drift)"%feet_slip)
 var breath := voice.stream as AudioStreamWAV
 var encoded := breath.data
 var peak := 0
 for i in range(0,encoded.size(),2):peak=maxi(peak,absi(encoded.decode_s16(i)))
 check(heard_first and second!=null and second.played() and is_equal_approx(voice.pitch_scale,.95) and peak>300,
  "The opossum starts two distinct breaths with nonzero audio during the sniff")
 var early := CallPlayback.new(voice)
 var origin := pilot.position
 key(KEY_F);key(KEY_F,false)
 await wait(.17)
 key(KEY_W)
 await wait(.24)
 key(KEY_W,false)
 check(pilot.position.distance_to(origin)>.018 and possum.opossum_sniff<=.001 and not early.played(),
  "Moving cuts short the sniff before the first breath and resumes the ground stride")
 pilot.reset_position()
 await wait(.22)

func check_opossum_groom(pilot: FrogPilot, possum: FrogPilot.Wildlife) -> void:
 pilot.reset_position()
 await wait(.23)
 var origin := pilot.position
 var pads := PackedVector3Array()
 for leg in possum.ground_stride.legs:pads.append(leg.palm.global_position)
 key(KEY_G);key(KEY_G,false)
 var brushes := 0
 var sounding := false
 var left := false
 var right := false
 var planted := true
 var gesture := false
 for tick in 195:
  await physics_frame
  gesture = gesture or pilot.action_name=="Wildlife_Groom"
  var voice := possum.opossum_groom_voice.playing
  if voice and not sounding:brushes += 1
  sounding = voice
  var left_up: bool = possum.ground_stride.legs[0].palm.global_position.y>pads[0].y+.055
  var right_up: bool = possum.ground_stride.legs[2].palm.global_position.y>pads[2].y+.055
  left = left or left_up
  right = right or right_up
  var support := 0
  for index in pads.size():
   var leg := possum.ground_stride.legs[index]
   if leg.stance and leg.palm.global_position.distance_to(pads[index])<.012:support += 1
  if left_up or right_up:planted = planted and support>=3
 check(gesture and left and right and brushes==2 and planted,
  "The opossum grooms with both forepaws in turn and sounds two face wipes")
 check(possum.opossum_groom<=.001 and pilot.position.distance_to(origin)<.006 and
  possum.ground_stride.legs.all(func(leg):return leg.stance),
  "The opossum settles back onto all four paws after grooming")


func check_opossum_bedding(pilot: FrogPilot, possum: FrogPilot.Wildlife) -> void:
 pilot.reset_position()
 await wait(.26)
 var nest := possum.opossum_bedding
 var bundle := nest.bundle
 var voice := CallPlayback.new(nest.voice)
 var origin := pilot.position
 var lifted := false
 var used_forepaw := false
 var used_hindpaw := false
 var settled_paws := false
 var fore: Node3D = possum.ground_stride.legs[0].palm
 var hind: Node3D = possum.ground_stride.legs[1].palm
 key(KEY_G);key(KEY_G,false)
 for tick in 117:
  await physics_frame
  if not bundle.visible:continue
  var age: float = nest.age
  if age>.42 and age<.57:
   lifted = lifted or bundle.global_position.distance_to(possum.opossum_mouth_position())<.043
  if age>.72 and age<.93:
   used_forepaw = used_forepaw or (not possum.ground_stride.legs[0].stance and (
    bundle.global_position.distance_to(fore.global_position)<.055))
  if age>1.05 and age<1.25:
   used_hindpaw = used_hindpaw or (not possum.ground_stride.legs[1].stance and (
    bundle.global_position.distance_to(hind.global_position)<.052))
  if age>=1.62:settled_paws = possum.ground_stride.legs.all(func(leg):return leg.stance)
 check(lifted and used_forepaw and used_hindpaw and voice.played(),
  "The opossum lifts audible leaf bedding and passes it from its mouth to its front and hind paws")
 var tail: Node3D = possum.rig.tail
 var tip: Node3D = possum.rig.tail_links.back()
 var anchor: Node3D = possum.rig.tail_links[floori(possum.rig.tail_links.size()*.56)]
 check(settled_paws and pilot.position.distance_to(origin)<.007 and (
  possum.animal.to_local(tip.global_position).z<possum.animal.to_local(anchor.global_position).z-.014) and (
  bundle.global_position.distance_to(nest.carry_point())<.019) and is_equal_approx(pilot.action_timer,nest.CARRY_TIMER),
  "The tail loops around the bundle while the paws return to the ground")
 var worst_grip := 0.
 var started := bundle.global_position
 for tick in 60:
  pilot.controls.remote_velocity=Vector4(0.,.31,0.,0.)
  pilot.controls.velocity_until=Time.get_ticks_msec()/1000.+1.
  await physics_frame
  worst_grip = maxf(worst_grip,bundle.global_position.distance_to(nest.carry_point()))
 pilot.controls.neutralize()
 await wait(.27)
 check(pilot.mode=="LAND" and pilot.position.distance_to(origin)>.19 and bundle.global_position.distance_to(started)>.17
  and bundle.visible and nest.tail_weight>.99 and worst_grip<.026,
  "The opossum walks with its bundle held tightly in the tail (%.3f m largest offset)"%worst_grip)
 var released := CallPlayback.new(nest.voice)
 var before := bundle.global_position
 key(KEY_G);key(KEY_G,false)
 await wait(.36)
 var ground := bundle.global_position
 var hit: Dictionary = pilot.woodland.ground_hit(ground+Vector3.UP*.15,ground.y-.20,1,[pilot.get_rid()])
 var still := true
 for tick in 21:
  pilot.controls.remote_velocity=Vector4(0.,.28,0.,0.)
  pilot.controls.velocity_until=Time.get_ticks_msec()/1000.+1.
  await physics_frame
  still = still and bundle.global_position.distance_to(ground)<.002
 pilot.controls.neutralize()
 check(not nest.active and nest.tail_weight<=.01 and bundle.visible and still and not hit.is_empty()
  and ground.y-hit.position.y<.045 and before.y>=ground.y and released.played(),
  "Releasing the bundle unwraps the tail and leaves the leaves on the ground with a rustle")
 pilot.reset_position()
 check(not bundle.visible and not nest.active,"Recovery clears the cosmetic bedding bundle")
 await wait(.22)
 var next_gesture := possum.gesture_index
 possum.gesture_index = 2
 key(KEY_G);key(KEY_G,false)
 await wait(.20)
 var ground_start := bundle.global_position
 key(KEY_G);key(KEY_G,false)
 await wait(.32)
 check(pilot.action_timer<=0. and nest.tail_weight<=.001 and not nest.voice.playing
  and bundle.global_position.distance_to(ground_start)<.009,
  "Cancelling before pickup leaves the leaves on the ground without a pickup rustle")
 possum.gesture_index = next_gesture
 pilot.reset_position()


func check_opossum_scull(pilot: FrogPilot, possum: FrogPilot.Wildlife) -> void:
 var surface := pilot.woodland.water_level_at(0.,0.)
 pilot.reset_position(Vector3(0.,surface-.12,0.))
 pilot.heading = 0.
 pilot.visual_root.basis = Basis.IDENTITY
 await wait(.45)
 var links: Array = possum.rig.tail_links
 var tip: Node3D = links.back()
 var inner: Node3D = links[floori(links.size()*.25)]
 var voice := possum.opossum_paddle_voice
 var playback := CallPlayback.new(voice)
 var prior_sound := voice.global_position
 var left := false
 var right := false
 var root_range := Vector2(INF,-INF)
 var tip_range := Vector2(INF,-INF)
 var shallowest_tip := -INF
 var phase_lag := false
 var initial_tip: float = possum.rig.tail.to_local(tip.global_position).x
 for tick in 135:
  pilot.controls.remote_velocity=Vector4(.55,0.,0.,0.)
  pilot.controls.velocity_until=Time.get_ticks_msec()/1000.+2.
  await physics_frame
  if tick<26:continue
  var root: Node3D = possum.rig.tail
  var inner_x: float = root.to_local(inner.global_position).x
  var tip_x: float = root.to_local(tip.global_position).x
  root_range = Vector2(minf(root_range.x,inner_x),maxf(root_range.y,inner_x))
  tip_range = Vector2(minf(tip_range.x,tip_x),maxf(tip_range.y,tip_x))
  phase_lag = phase_lag or (inner_x>.005 and tip_x<-.022) or (inner_x<-.005 and tip_x>.022)
  shallowest_tip = maxf(shallowest_tip,tip.global_position.y)
  if voice.global_position.distance_squared_to(prior_sound)>.000001:
   var offset := possum.animal.to_local(voice.global_position)
   left = left or offset.x<-.017
   right = right or offset.x>.017
   prior_sound = voice.global_position
 var sweep := tip_range.y-tip_range.x
 var inner_sweep := root_range.y-root_range.x
 check(pilot.mode=="SWIM" and sweep>.125 and sweep>3.*inner_sweep and phase_lag and shallowest_tip<surface-.017,
  "The opossum sweeps its submerged tail, with the tip following the root (%.3f m tip, %.3f m near the base)"%[sweep,inner_sweep])
 var stream := voice.stream as AudioStreamWAV
 check(left and right and playback.played() and stream.data.count(0)<stream.data.size(),
  "Alternating forepaw pushes produce audible water contacts")
 pilot.controls.neutralize()
 await wait(.82)
 var still := voice.global_position
 for tick in 37:await physics_frame
 var stopped_tip: float = possum.rig.tail.to_local(tip.global_position).x
 check(still.distance_to(voice.global_position)<.0001 and not voice.playing and absf(stopped_tip-initial_tip)<.03,
  "Releasing swim input settles the tail and ends the stroke sounds")


func check_opossum_shore(pilot: FrogPilot, possum: FrogPilot.Wildlife) -> void:
 var world: WoodlandWorld = pilot.woodland
 var largest_torso_step := 0.
 var largest_paw_step := 0.
 var lowest_nose := INF
 var caught_bank := false
 var landed := false
 var started_stroke := false
 var wet_contact := false
 var swim_silent := true
 var reach := [Vector2(INF,-INF),Vector2(INF,-INF),Vector2(INF,-INF),Vector2(INF,-INF)]
 for entering: bool in [true,false]:
  var start := Vector3(3.65 if entering else 2.55,0.,-.06)
  start.y = world.ground_height(start.x,start.z)+.013 if entering else -.12
  pilot.reset_position(start)
  pilot.heading = -PI*.5 if entering else PI*.5
  pilot.visual_root.basis = Basis(Vector3.UP,pilot.heading)
  for tick in 22:await physics_frame
  var last_torso := Vector3.INF
  var last_pads := PackedVector3Array()
  var last_mode: String = pilot.mode
  for tick in 185:
   pilot.controls.remote_velocity = Vector4(.48,0.,0.,0.)
   pilot.controls.velocity_until = Time.get_ticks_msec()/1000.+2.
   var splash_slot: int = world.next_pond_splash_voice
   await physics_frame
   if pilot.mode=="SWIM" and last_mode=="SWIM":
    swim_silent=swim_silent and possum.opossum_touchdowns==0
   var origin := pilot.global_position
   var torso: Vector3 = possum.rig.body.global_position-origin
   var pads := PackedVector3Array()
   var wet: bool = pilot.mode!="LAND" or last_mode!="LAND"
   if wet and last_torso.is_finite():largest_torso_step = maxf(largest_torso_step,torso.distance_to(last_torso))
   if pilot.mode!="LAND":
    var nose: Vector3 = possum.rig.head.to_global(Vector3(0.,-.025,-.12))
    lowest_nose = minf(lowest_nose,nose.y-world.water_level_at(origin.x,origin.z))
   if entering and pilot.mode=="SWIM":
    started_stroke = started_stroke or (possum.opossum_front_float-possum.opossum_rear_float>.08 and possum.paddle_effort>.25)
   for i in possum.ground_stride.legs.size():
    var leg: Dictionary = possum.ground_stride.legs[i]
    var point: Vector3 = leg.palm.global_position
    if (possum.opossum_touchdowns & (1<<i))!=0 and world.next_pond_splash_voice!=splash_slot:
     var voice: AudioStreamPlayer3D = world.pond_splash_voices[splash_slot]
     var pad := Vector2(point.x,point.z)
     var rippled := Vector2(voice.global_position.x,voice.global_position.z)
     wet_contact=wet_contact or pad.distance_to(rippled)<.025
    pads.append(point-origin)
    if wet and not last_pads.is_empty():largest_paw_step = maxf(largest_paw_step,pads[i].distance_to(last_pads[i]))
    if entering and possum.opossum_rear_float>=.99 and possum.paddle_effort>.4:
     var z := possum.animal.to_local(point).z
     reach[i] = Vector2(minf(reach[i].x,z),maxf(reach[i].y,z))
    if not entering and not leg.hind and pilot.mode=="WADE" and possum.opossum_rear_float-possum.opossum_front_float>.08:
     caught_bank = caught_bank or (leg.contact.is_finite() and point.distance_to(leg.contact)<.015)
   last_torso = torso
   last_pads = pads
   last_mode = pilot.mode
  pilot.controls.neutralize()
  if not entering:landed = pilot.mode=="LAND" and possum.opossum_rear_float<=0.
 check(largest_torso_step<.045 and largest_paw_step<.055,
  "The opossum blends wading and swimming (torso %.3f m, paw %.3f m)"%[largest_torso_step,largest_paw_step])
 check(lowest_nose>.006 and is_finite(lowest_nose),
  "The opossum keeps its nose above the surface through both crossings (minimum %.3f m)"%lowest_nose)
 check(started_stroke and reach.all(func(interval: Vector2):return interval.y-interval.x>.055),
  "The opossum starts paddling on entry and rows with all four paws")
 check(caught_bank and landed,"The opossum plants a forepaw on the bank while the hindquarters still float")
 check(wet_contact and swim_silent,"Planted paws splash in the shallows without adding footsteps during swimming")


func check_retriever(pilot: FrogPilot) -> void:
 pilot.reset_position()
 await wait(.23)
 var avatar := pilot.animal_avatar
 var dog := avatar.animal as FrogPilot.Wildlife.Retriever
 check(dog!=null and dog.legs.size()==4 and dog.ears.size()==2 and pilot.sound.stream!=null,
  "The retriever loads its four articulated legs, drop ears and bark")
 if not dog:return
 var skeleton := dog.limb_skeleton
 var carpus := skeleton.find_bone("LeftCarpus")
 var hock := skeleton.find_bone("RightHock")
 check(dog.coat.skin!=null and dog.coat.skin.get_bind_count()==skeleton.get_bone_count()
  and carpus>=0 and hock>=0 and skeleton.get_bone_name(skeleton.get_bone_parent(carpus))=="LeftForearm"
  and skeleton.get_bone_name(skeleton.get_bone_parent(hock))=="RightTibia"
  and skeleton.get_bone_parent(skeleton.find_bone("RightFemur"))==skeleton.find_bone("Pelvis")
  and skeleton.get_bone_parent(skeleton.find_bone("LeftHumerus"))==skeleton.find_bone("LeftScapula")
  and skeleton.get_bone_parent(skeleton.find_bone("RightHumerus"))==skeleton.find_bone("RightScapula"),
  "The retriever skin follows articulated shoulder blades, wrists, hocks and pelvis")
 check_retriever_face_seams(dog)
 var start := pilot.position
 var initial_gait := dog.gait
 var holds_foot := false
 var blades_counter_rotate := false
 var left_blade := skeleton.find_bone("LeftScapula")
 var right_blade := skeleton.find_bone("RightScapula")
 var previous_paws := PackedVector3Array()
 for leg in dog.legs:previous_paws.append(leg.paw.global_position)
 var previous_position := pilot.global_position
 var step_cues: Array[CallPlayback] = []
 for leg in dog.legs:step_cues.append(CallPlayback.new(leg.footfall))
 key(KEY_W)
 for tick in 48:
  await physics_frame
  var left_pitch := skeleton.get_bone_pose_rotation(left_blade).get_euler().x
  var right_pitch := skeleton.get_bone_pose_rotation(right_blade).get_euler().x
  blades_counter_rotate = blades_counter_rotate or minf(left_pitch,right_pitch)<-.035 and maxf(left_pitch,right_pitch)>.035
  for index in dog.legs.size():
   var leg: Dictionary = dog.legs[index]
   var paw: Vector3 = leg.paw.global_position
   if leg.contact.is_finite() and paw.distance_to(leg.contact)<.004:
    holds_foot = holds_foot or (paw.distance_to(previous_paws[index])<.0006 and
     pilot.global_position.distance_to(previous_position)>.002)
   previous_paws[index]=paw
  previous_position = pilot.global_position
 key(KEY_W,false)
 var sounded_steps := 0
 for i in step_cues.size():
  if step_cues[i].played():sounded_steps += 1
 check(sounded_steps>=2,"The retriever sounds footfalls on more than one paw during a walk")
 check(pilot.position.distance_to(start)>.13 and not is_equal_approx(dog.gait,initial_gait),
  "The retriever moves and cycles its gait with the normal movement controls")
 check(holds_foot,"A retriever paw holds its world position while the body moves through stance")
 check(blades_counter_rotate,"The shoulder blades glide in opposite directions during the stride")
 check_retriever_footfalls(dog)
 check_retriever_transfer()
 await check_retriever_back_up(pilot,dog)
 pilot.reset_position()
 await wait(.23)
 check(await observe_wildlife_call(pilot,func():return dog.jaw.rotation.x<-.20),
  "V triggers the retriever's bark and opens its jaw")
 await wait(.06)
 await check_retriever_sniff(pilot,dog)
 key(KEY_G);key(KEY_G,false)
 await wait(.30)
 check(dog.body.rotation.x<-.23,"G lowers the retriever's chest in a play bow")
 await wait(.64)
 key(KEY_G);key(KEY_G,false)
 await wait(.86)
 check(pilot.action_name=="Wildlife_Sit" and dog.sit_blend>.90 and dog.body.rotation.x>.48,
  "The next G lowers the retriever into a distinct sit")
 key(KEY_W)
 await wait(.22)
 key(KEY_W,false)
 check(pilot.action_name!="Wildlife_Sit" and dog.sit_blend<.8,"Moving interrupts the requested sit")
 await check_retriever_down(pilot,dog)
 await check_retriever_scratch(pilot,dog)
 await check_retriever_bound(pilot,dog)
 pilot.reset_position()
 var dry := pilot.position
 var surface := pilot.woodland.water_level_at(0,0)
 pilot.position=Vector3(0,surface-.20,0)
 pilot.velocity=Vector3.ZERO
 key(KEY_K);key(KEY_W)
 await wait(.72)
 key(KEY_K,false);key(KEY_W,false)
 check(pilot.mode=="SWIM" and pilot.position.y>surface-.16 and dog.paddling>.35 and avatar.paddle_tips().size()==2,
  "The retriever paddles at the surface with its forepaws")
 check(avatar.camera_eye().y>surface and dog.head.global_position.y>surface and dog.loin.global_position.y<surface,
  "The swimming retriever shows its head above the surface with the torso submerged")
 pilot.position=dry
 pilot.velocity=Vector3.ZERO
 var shakes := false
 var coat_sound := CallPlayback.new(dog.shake_voice)
 var shake_pads := PackedVector3Array()
 var slip := 0.
 var sprays := {}
 for tick in 84:
  await physics_frame
  if dog.shake_remaining<=0.:continue
  shakes = shakes or absf(dog.head.rotation.z)>.19
  if shake_pads.is_empty():
   for leg in dog.legs:shake_pads.append(leg.paw.global_position)
  for index in dog.legs.size():
   slip = maxf(slip,shake_pads[index].distance_to(dog.legs[index].paw.global_position))
  for index in dog.shake_spray.size():
   if not sprays.has(index) and dog.shake_spray[index].emitting:sprays[index]=tick
 check(shakes and slip<.018,"The retriever shakes after swimming with all four paws planted (%.3f m drift)"%slip)
 check(coat_sound.played() and sprays.size()==4 and sprays.get(0,84)<sprays.get(3,-1),
  "The retriever plays the wet shake sound and throws four bursts from head to back")
 # Wait for the full weight transfer after landing and shaking off.
 for tick in 375:
  await physics_frame
  if dog.sit_blend>=1.:break
 var hip := dog.to_local(dog.pelvis.global_position)
 var skull := dog.to_local(dog.head.global_position)
 var plume := dog.to_local(dog.tail_tip.global_position)
 check(dog.sit_blend>.95 and hip.y<.18 and skull.y>.64 and plume.y<.091,
  "The retriever sits on its haunches with its chest high and plume down")
 for side in ["Left","Right"]:
  var knee := skeleton.get_bone_global_pose(skeleton.find_bone(side+"Tibia")).origin
  var heel := skeleton.get_bone_global_pose(skeleton.find_bone(side+"Hock")).origin
  var elbow := skeleton.get_bone_global_pose(skeleton.find_bone(side+"Forearm")).origin
  var wrist := skeleton.get_bone_global_pose(skeleton.find_bone(side+"Carpus")).origin
  check(heel.y<.077 and knee.z<heel.z-.05 and knee.y>heel.y+.075,
   "%s hind leg folds with knee forward and hock near ground"%side)
  check(elbow.y>wrist.y+.14 and absf(elbow.z-wrist.z)<.06,
   "%s forearm supports the seated chest above the wrist"%side)
 var pads := PackedVector3Array()
 for leg in dog.legs:pads.append(leg.paw.global_position)
 check(absf(dog.to_local(pads[0]).z-dog.to_local(pads[1]).z)<.025,"The seated retriever squares its forepaws under the chest")
 key(KEY_V);key(KEY_V,false)
 var barked := false
 var seated := true
 var supported_tail := true
 for tick in 32:
  await physics_frame
  barked = barked or dog.jaw.rotation.x<-.22
  seated = seated and dog.sit_blend>.98 and not dog.rising
  supported_tail = supported_tail and absf(dog.to_local(dog.tail_tip.global_position).y-plume.y)<.005
  for index in 4:
   seated = seated and pads[index].distance_to(dog.legs[index].paw.global_position)<.005
 check(barked and seated,"The retriever can bark from a sit without moving its supporting paws")
 check(supported_tail,"The seated retriever's tail stays on the ground through a bark")
 var support: Vector3 = dog.legs[0].paw.global_position
 var rear_pad: Vector3 = dog.legs[3].paw.global_position
 key(KEY_W)
 var shift := false
 for tick in 13:
  await physics_frame
  if dog.neck.rotation.x<-.064 and dog.rising:
   shift = shift or (dog.legs[0].paw.global_position.distance_to(support)<.007 and
    dog.legs[3].paw.global_position.distance_to(rear_pad)<.007)
 check(shift,"The retriever leans into the rise before lifting its supporting diagonal")
 check(dog.sit_blend>.15 and dog.sit_blend<.85,"The retriever shifts forward and extends the hind legs in stages")
 await wait(.30)
 key(KEY_W,false)
 check(dog.sit_blend<.05,"The retriever rises promptly when movement resumes")
 await check_retriever_shore(pilot,dog)
 await check_retriever_paddle(pilot,dog)
 await check_retriever_drink(pilot,dog)
 await check_retriever_yawn(pilot,dog)

func check_retriever_face_seams(dog: FrogPilot.Wildlife.Retriever) -> void:
 var source := dog.COAT.instantiate()
 var model := source as MeshInstance3D
 if not model:model = source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var original := model.mesh.surface_get_arrays(0)
 var bind := dog.coat.mesh.surface_get_arrays(0)
 var raw: PackedVector3Array = original[Mesh.ARRAY_VERTEX]
 var joined: PackedVector3Array = bind[Mesh.ARRAY_VERTEX]
 var bones: PackedInt32Array = bind[Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = bind[Mesh.ARRAY_WEIGHTS]
 var copies := {}
 var facial_pairs := 0
 var coat_pairs := 0
 var moves_together := true
 for index in raw.size():
  # Leave aside points that were already coincident in the source scan.
  if raw[index].distance_squared_to(joined[index])<.000015*.000015:continue
  if not dog.FaceSeams._coat_region(raw[index]):continue
  var point := joined[index]
  if not copies.has(point):
   copies[point] = index
   continue
  var other: int = copies[point]
  if raw[index].distance_squared_to(raw[other])<.00003*.00003:continue
  if raw[index].y>.50 and raw[index].z<-.216:
   facial_pairs += 1
  else:
   coat_pairs += 1
  moves_together = moves_together and bones.slice(index*8,index*8+8)==bones.slice(other*8,other*8+8)
  moves_together = moves_together and weights.slice(index*8,index*8+8)==weights.slice(other*8,other*8+8)
 source.free()
 check(facial_pairs>300 and coat_pairs>400 and moves_together,
  "The retriever's repaired seams stay joined under skinning (%d face pairs, %d upper coat pairs)"%[facial_pairs,coat_pairs])

func check_retriever_yawn(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 pilot.reset_position()
 await wait(.24)
 # Advance to just before the normal idle threshold while the paws settle.
 dog.idle_seconds = dog.YAWN_DELAY-1.18
 for tick in 64:await physics_frame
 var breath := CallPlayback.new(dog.yawn_voice)
 var pads := PackedVector3Array()
 for leg in dog.legs:pads.append(leg.paw.global_position)
 var chest := dog.body.position.y
 var rise := 0.
 var drift := 0.
 var wide := false
 var seated := true
 var breath_started := false
 for tick in 115:
  await physics_frame
  rise = maxf(rise,dog.body.position.y-chest)
  seated = seated and dog.sit_blend>=.98
  if not breath_started and breath.observed() and dog.yawn_open>.10 and dog.yawn_elapsed<.8:
   breath_started = breath.played()
  if dog.yawn_open>.90:
   var muzzle := (dog.head.to_global(dog.SNIFF_NOSE)-dog.head.global_position).normalized()
   wide = wide or (dog.jaw.rotation.x<-.40 and muzzle.y<.35)
  for index in pads.size():drift=maxf(drift,pads[index].distance_to(dog.legs[index].paw.global_position))
 check(wide and seated and rise>.006 and drift<.008 and dog.yawn_open==0.,
  "The seated retriever breathes in, opens its jaw and settles again without shifting its paws (%.3f m drift)"%drift)
 var pcm := (dog.yawn_voice.stream as AudioStreamWAV).data
 var peak := 0
 for offset in range(0,pcm.size(),2):peak=maxi(peak,absi(pcm.decode_s16(offset)))
 check(breath_started and peak>1000 and not dog.yawn_voice.playing,
  "One audible breath follows the retriever's yawn and ends as the jaw closes")
 dog.idle_seconds = dog.YAWN_DELAY-.12
 for tick in 44:await physics_frame
 var was_open := dog.yawn_open>.65
 var origin := pilot.global_position
 key(KEY_W)
 for tick in 34:await physics_frame
 key(KEY_W,false)
 check(was_open and dog.yawn_open==0. and not dog.yawn_voice.playing and pilot.global_position.distance_to(origin)>.025,
  "Movement cuts short the yawn and takes the retriever straight into its rise and walk")
 pilot.reset_position()
 await wait(.24)
 dog.idle_seconds = dog.YAWN_DELAY-1.18
 for tick in 115:await physics_frame
 was_open = dog.yawn_open>.65
 var barked := await observe_wildlife_call(pilot,func():return dog.jaw.rotation.x<-.20)
 check(was_open and barked and dog.yawn_elapsed<0. and not dog.yawn_voice.playing and dog.sit_blend>.98,
  "Barking takes over the jaw and sound during a yawn while the retriever keeps its seat")


func check_retriever_sniff(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 var voice := dog.sniff_voice
 var scale := dog.global_basis.y.length()
 var height := dog.head.to_global(dog.SNIFF_NOSE).y
 var pads := PackedVector3Array()
 for leg in dog.legs:pads.append(leg.paw.global_position)
 var clearance := Vector2(INF,-INF)
 var horizontal := Vector2(INF,-INF)
 var slip := 0.
 var searches := false
 var jaw_shut := true
 var supported := true
 var breaths := 0
 var pitch := voice.pitch_scale
 var meals := int(pilot.meals.get(&"GoldenRetriever",0))
 key(KEY_F);key(KEY_F,false)
 for tick in 122:
  await physics_frame
  if voice.playing and not is_equal_approx(pitch,voice.pitch_scale):
   breaths += 1
   pitch = voice.pitch_scale
  if dog.sniff_blend<.98:continue
  searches = searches or pilot.action_name=="Wildlife_Sniff"
  var tip := dog.head.to_global(dog.SNIFF_NOSE)
  var floor := pilot._animal_floor(tip,scale)
  if not floor.is_empty():
   var gap: float = (tip.y-floor.position.y)/scale
   clearance.x = minf(clearance.x,gap)
   clearance.y = maxf(clearance.y,gap)
  var side := dog.to_local(tip).x
  horizontal.x = minf(horizontal.x,side)
  horizontal.y = maxf(horizontal.y,side)
  for i in pads.size():
   slip = maxf(slip,pads[i].distance_to(dog.legs[i].paw.global_position))
   supported = supported and dog.legs[i].stance
  jaw_shut = jaw_shut and absf(dog.jaw.rotation.x)<.015
 check(searches and jaw_shut and clearance.x>.016 and clearance.y<.12 and horizontal.y-horizontal.x>.13,
  "F on dry ground sweeps the retriever's closed muzzle above the trail (%.3f to %.3f m clearance, %.3f m sweep)"%
  [clearance.x,clearance.y,horizontal.y-horizontal.x])
 check(supported and slip<.018 and dog.sniff_blend==0. and absf(dog.head.to_global(dog.SNIFF_NOSE).y-height)<.035,
  "The retriever plants all four paws and raises its head again (%.3f m paw drift)"%slip)
 check(int(pilot.meals.get(&"GoldenRetriever",0))==meals and pilot.food_index<0,
  "Searching an empty patch leaves the biscuit score unchanged")
 var samples := (voice.stream as AudioStreamWAV).data
 var peak := 0
 for i in range(0,samples.size(),2):peak=maxi(peak,absi(samples.decode_s16(i)))
 check(breaths==dog.SNIFF_BEATS.size() and peak>1000,
  "The retriever sounds five distinct nasal breaths during the ground sweep (%d played)"%breaths)
 var interrupted := CallPlayback.new(voice)
 var origin := pilot.global_position
 key(KEY_F);key(KEY_F,false)
 for tick in 8:await physics_frame
 key(KEY_W)
 for tick in 22:await physics_frame
 key(KEY_W,false)
 check(pilot.global_position.distance_to(origin)>.024 and dog.sniff_blend==0. and not interrupted.played(),
  "Moving interrupts the sniff before the first breath and resumes the walk")
 pilot.reset_position()
 await wait(.22)


func check_retriever_back_up(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 pilot.reset_position()
 var original_view: int = pilot.camera_rig.view_mode
 pilot.camera_rig.view_mode = 1
 await wait(.27)
 var origin := pilot.position
 var ahead: Vector3 = pilot.forward()
 var heading: float = pilot.heading
 var counted := 0
 var supported := 0
 var fastest := 0.
 var yaw_drift := 0.
 var slip := 0.
 var peaks := PackedFloat32Array([0.,0.,0.,0.])
 var prior_contacts := PackedVector3Array([Vector3.INF,Vector3.INF,Vector3.INF,Vector3.INF])
 var prior_paws := PackedVector3Array([Vector3.INF,Vector3.INF,Vector3.INF,Vector3.INF])
 var cues: Array[CallPlayback] = []
 for leg in dog.legs:cues.append(CallPlayback.new(leg.footfall))
 key(KEY_S)
 for tick in 113:
  await physics_frame
  if tick<26:continue
  counted += 1
  fastest = maxf(fastest,-pilot.velocity.dot(ahead))
  yaw_drift = maxf(yaw_drift,absf(angle_difference(heading,pilot.heading)))
  if dog.legs.filter(func(leg):return leg.stance and leg.contact.is_finite()).size()>=3:supported+=1
  for index in dog.legs.size():
   var leg: Dictionary = dog.legs[index]
   var paw: Node3D = leg.paw
   if leg.contact.is_finite() and prior_contacts[index].is_equal_approx(leg.contact):
    slip = maxf(slip,prior_paws[index].distance_to(paw.global_position))
   if not leg.stance:peaks[index] = maxf(peaks[index],paw.position.y-leg.rest.y)
   prior_contacts[index]=leg.contact
   prior_paws[index]=paw.global_position
 key(KEY_S,false)
 var left_side := cues[0].played() and cues[2].played()
 var right_side := cues[1].played() and cues[3].played()
 check(pilot.mode=="LAND" and (pilot.position-origin).dot(ahead)<-.52 and yaw_drift<.02 and (
  fastest>.39 and fastest<=FrogPilot.Wildlife.Retriever.BACKWARD_WALK_SPEED+.015 and dog.backing>.90 and dog.trot_blend<.05),
  "The retriever backs up slowly without turning around (%.3f m/s)"%fastest)
 check(supported>=floori(.68*counted) and slip<.006 and left_side and right_side,
  "The backward walk keeps three paws down on most ticks and sounds all four contacts (%.3f m slip)"%slip)
 check(minf(peaks[2],peaks[3])>maxf(peaks[0],peaks[1])+.006,
  "The hind paws clear the ground higher than the forepaws when backing up")
 key(KEY_W)
 var largest := 0.
 for tick in 103:
  await physics_frame
  # Observe the paw handoff across zero speed, then let the normal
  # acceleration ramp carry the dog all the way to a trot.
  if tick>=50:continue
  for index in dog.legs.size():
   var point: Vector3 = dog.legs[index].paw.global_position
   largest = maxf(largest,point.distance_to(prior_paws[index]))
   prior_paws[index]=point
 key(KEY_W,false)
 var forward_speed := pilot.velocity.dot(ahead)
 check(largest<.046 and forward_speed>.78 and dog.trot_blend>.70 and dog.backing<.02,
  "The dog brakes out of reverse and trots forward (%.3f m largest paw step, %.3f m/s forward)"%[largest,forward_speed])
 await wait(.40)
 check(dog.legs.all(func(leg):return leg.stance and leg.contact.is_finite()),
  "Stopping leaves all four retriever paws planted")
 pilot.camera_rig.view_mode = original_view
 pilot.reset_position()


func check_retriever_shore(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 var world: WoodlandWorld = pilot.woodland
 var torso_step := 0.
 var paw_step := 0.
 var muzzle_gap := INF
 var started_stroke := false
 var held_bank := false
 var returned_to_land := false
 for entering: bool in [true,false]:
  var from := Vector3(3.79 if entering else 2.22,0.,-.06)
  from.y = world.ground_height(from.x,from.z)+.014 if entering else -.09
  pilot.reset_position(from)
  pilot.heading = -PI*.5 if entering else PI*.5
  pilot.visual_root.basis = Basis(Vector3.UP,pilot.heading)
  for tick in 21:await physics_frame
  var previous_body := Vector3.INF
  var previous_origin := Vector3.INF
  var previous_paws := PackedVector3Array()
  var prior_mode: String = pilot.mode
  for tick in 180:
   pilot.controls.remote_velocity = Vector4(.54,0.,0.,0.)
   pilot.controls.velocity_until = Time.get_ticks_msec()/1000.+2.
   await physics_frame
   var torso := dog.body.global_position-pilot.global_position
   var wet: bool = pilot.mode!="LAND" or prior_mode!="LAND"
   var paws := PackedVector3Array()
   for leg: Dictionary in dog.legs:paws.append(leg.paw.global_position)
   if wet and previous_body.is_finite():
    torso_step = maxf(torso_step,torso.distance_to(previous_body))
    for index in paws.size():
     var drift := (paws[index]-pilot.global_position)-(previous_paws[index]-previous_origin)
     paw_step = maxf(paw_step,drift.length())
   if pilot.mode in ["WADE","SWIM"]:
    var muzzle := dog.head.to_global(Vector3(0.,-.032,-.127))
    muzzle_gap = minf(muzzle_gap,muzzle.y-world.water_level_at(pilot.position.x,pilot.position.z))
   if entering and pilot.mode=="SWIM":
    started_stroke = started_stroke or (dog.fore_float-dog.hind_float>.11 and dog.paddling>.20)
   if not entering and dog.hind_float-dog.fore_float>.09 and pilot.mode=="WADE" and not previous_paws.is_empty():
    for index in 2:
     var leg: Dictionary = dog.legs[index]
     held_bank = held_bank or (leg.contact.is_finite() and paws[index].distance_to(leg.contact)<.020
      and paws[index].distance_to(previous_paws[index])<.012)
   previous_body = torso
   previous_origin = pilot.global_position
   previous_paws = paws
   prior_mode = pilot.mode
  pilot.controls.neutralize()
  if not entering:returned_to_land = pilot.mode=="LAND" and dog.hind_float<=0.
 check(torso_step<.055 and paw_step<.065,
  "The retriever blends between wade and swim (torso %.3f m, paw %.3f m)"%[torso_step,paw_step])
 check(muzzle_gap>.005,"The retriever keeps its muzzle clear through both crossings (minimum %.3f m)"%muzzle_gap)
 check(started_stroke,"The retriever starts the front paddle while the hindquarters still have support")
 check(held_bank and returned_to_land,"The retriever braces a forepaw on the bank before the hind legs regain support")


func check_retriever_paddle(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 var world := pilot.woodland
 var surface := world.water_level_at(0.,0.)
 var start := Vector3(0.,surface-.091,0.)
 pilot.reset_position(start)
 pilot.heading=0.
 pilot.visual_root.basis=Basis.IDENTITY
 await wait(.42)
 var origin := pilot.position
 var initial_phase: float = pilot.swim_phase
 var fore := Vector2(INF,-INF)
 var nose := INF
 for tick in 74:
  await physics_frame
  var paw: Node3D = dog.legs[0].paw
  fore=Vector2(minf(fore.x,paw.position.z),maxf(fore.y,paw.position.z))
  nose=minf(nose,dog.head.to_global(Vector3(0.,-.032,-.127)).y-surface)
 var drift := Vector2(pilot.position.x-origin.x,pilot.position.z-origin.z).length()
 check(pilot.mode=="SWIM" and fore.y-fore.x>.050 and pilot.swim_phase>initial_phase+.85 and drift<.018 and nose>.005,
  "The stopped retriever treads quietly with its nose above water (%.3f m paw travel, %.3f m drift)"%[fore.y-fore.x,drift])
 var recover_roll := 0.
 var power_roll := 0.
 var wash := CallPlayback.new(dog.paddle_voice)
 var heard_while_swimming := false
 var asymmetric := true
 var narrowest_difference := INF
 for turn in [-1.90,1.90]:
  pilot.reset_position(start)
  pilot.heading=0.
  pilot.visual_root.basis=Basis.IDENTITY
  await wait(.36)
  var range_left := Vector2(INF,-INF)
  var range_right := Vector2(INF,-INF)
  for tick in 112:
   pilot.controls.remote_velocity=Vector4(.48,0.,0.,turn)
   pilot.controls.velocity_until=Time.get_ticks_msec()/1000.+1.
   await physics_frame
   if tick<27:continue
   var left: Node3D = dog.legs[0].paw
   var right: Node3D = dog.legs[1].paw
   var phase := dog._stroke_phase(dog.legs[0])
   if phase<.31:power_roll=maxf(power_roll,absf(left.basis.x.y))
   if phase>.57 and phase<.81:recover_roll=maxf(recover_roll,absf(left.basis.x.y))
   range_left=Vector2(minf(range_left.x,left.position.z),maxf(range_left.y,left.position.z))
   range_right=Vector2(minf(range_right.x,right.position.z),maxf(range_right.y,right.position.z))
   heard_while_swimming=heard_while_swimming or wash.observed()
  pilot.controls.neutralize()
  var advantage := signf(turn)*((range_right.y-range_right.x)-(range_left.y-range_left.x))
  asymmetric=asymmetric and pilot.mode=="SWIM" and advantage>.033
  narrowest_difference=minf(narrowest_difference,advantage)
 check(asymmetric,"The retriever lengthens its outside forepaw stroke in both turns (minimum %.3f m)"%narrowest_difference)
 check(recover_roll>power_roll+.11,"The retriever rolls the forepaw edgewise during recovery")
 var wave := dog.paddle_voice.stream as AudioStreamWAV
 check(heard_while_swimming and wash.played() and wave.data.count(0)<wave.data.size(),
  "A powered stroke plays a soft water rush from the forepaw")
 pilot.reset_position()


func check_retriever_drink(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 var world := pilot.woodland
 var start := Vector3(3.63,0.,0.)
 start.y = world.ground_height(start.x,start.z)+.024
 pilot.reset_position(start)
 pilot.heading = -PI*.5
 pilot.visual_root.basis = Basis(Vector3.UP,pilot.heading)
 await wait(.34)
 var prompt := pilot.food_score().contains("Drink  F / Y")
 var meals: int = pilot.meals.get(&"GoldenRetriever",0)
 var pads := PackedVector3Array()
 for leg in dog.legs:pads.append(leg.paw.global_position)
 var laps := 0
 var sound_count := 0
 var stable := true
 var water_contact := true
 key(KEY_F);key(KEY_F,false)
 for tick in 174:
  var voice: int = world.next_pond_splash_voice
  await physics_frame
  if dog.drink_blend>.01:
   for index in pads.size():
    stable = stable and pads[index].distance_to(dog.legs[index].paw.global_position)<.012
  if not dog.lap_contact.is_finite():continue
  laps += 1
  var point := dog.lap_contact
  var surface := world.water_level_at(point.x,point.z)
  var lip := dog.biscuit_mouth_position().y-surface
  water_contact = water_contact and absf(point.y-surface)<.009 and lip>.010 and lip<.056
  if voice!=world.next_pond_splash_voice and world.pond_splash_voices[voice].playing:sound_count += 1
 check(prompt and laps>=6 and laps==sound_count and stable and water_contact,
  "The retriever keeps its paws still and sounds each tongue contact while drinking")
 check(dog.drink_blend<=.001 and pilot.meals.get(&"GoldenRetriever",0)==meals and pilot.food_target()==-1,
  "Drinking leaves the biscuit score unchanged and the retriever raises its head")
 key(KEY_F);key(KEY_F,false)
 await wait(.20)
 var raising := dog.drink_blend>.24
 var origin := pilot.position
 var moved := false
 var dragged := false
 var extra_lap := false
 key(KEY_W)
 for tick in 48:
  await physics_frame
  extra_lap = extra_lap or dog.lap_contact.is_finite()
  var motion := pilot.position-origin
  if Vector2(motion.x,motion.z).length()>.008:
   moved = true
   dragged = dragged or dog.drink_blend>0.
 key(KEY_W,false)
 check(raising and moved and not dragged and not extra_lap,
  "Movement ends drinking and the retriever lifts its muzzle before stepping")


func check_retriever_down(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 pilot.reset_position()
 await wait(.23)
 var origin := pilot.position
 var upright := dog.body.position.y
 key(KEY_G);key(KEY_G,false)
 var sounded := false
 for tick in 65:
  await physics_frame
  for leg in dog.legs:sounded = sounded or leg.footfall.playing
 check(pilot.action_name=="Wildlife_Down" and dog.down_blend>=.999 and dog.body.position.y<upright-.22
  and dog.head.global_position.y>dog.body.global_position.y,
  "The third G lowers the retriever to rest on its chest with its head up")
 var settled := PackedVector3Array()
 var folded := true
 for leg in dog.legs:
  var paw: Vector3 = leg.paw.position
  if leg.rear:
   folded = folded and paw.z<leg.rest.z-.055
  else:
   var elbow := dog.limb_skeleton.get_bone_global_pose(leg.bone+1).origin
   folded = folded and elbow.y<.14 and paw.z<elbow.z-.12
  settled.append(leg.paw.global_position)
 check(folded and sounded,"The retriever reaches with low elbows, tucks its hind paws and sounds contact")
 await wait(1.05)
 var chin := dog.head.to_global(dog.REST_CHIN)
 var size := dog.global_basis.y.length()
 var floor_hit := pilot._animal_floor(chin,size)
 var clearance: float = INF if floor_hit.is_empty() else (chin-floor_hit.position).dot(floor_hit.normal)/size
 var local_chin := dog.to_local(chin)
 var left: Vector3 = dog.legs[0].paw.position
 var right: Vector3 = dog.legs[1].paw.position
 check(dog.chin_blend>.98 and clearance>.002 and clearance<.016 and absf(dog.jaw.rotation.x)<.025
  and local_chin.x>left.x+.035 and local_chin.x<right.x-.035,
  "The retriever settles its closed jaw between the forepaws (%.3f m clearance)"%clearance)
 check(absf(dog.ruff_control.rotation.x)+.025<absf(dog.neck.rotation.x),
  "The coat at the withers bends less than the neck during the chin rest")
 await wait(dog.DOWN_DURATION)
 var planted := dog.down_blend>=.999 and pilot.position.distance_to(origin)<.006
 for index in settled.size():
  planted = planted and settled[index].distance_to(dog.legs[index].paw.global_position)<.003
 check(planted and dog.chin_blend>=.999 and chin.distance_to(dog.head.to_global(dog.REST_CHIN))<.004,
  "The retriever holds its chin and four planted paws after the previous rest time limit")
 key(KEY_W)
 var walked := false
 var dragged := false
 var head_led := false
 for tick in 75:
  await physics_frame
  head_led = head_led or (dog.down_blend>.98 and dog.chin_blend<.12
   and dog.head.to_global(dog.REST_CHIN).y>chin.y+.17*size)
  if pilot.position.distance_to(origin)>.007:
   dragged = dragged or dog.down_blend>0.
   walked = true
 key(KEY_W,false)
 check(head_led,"The retriever lifts its chin with its chest still low before rising")
 check(walked and not dragged and dog.down_blend<=0.,"The retriever stands before taking a step out of the rest")
 pilot.reset_position()
 pilot.animal_avatar.gesture_index = 2
 await wait(.20)
 key(KEY_G);key(KEY_G,false)
 await wait(2.17)
 var was_resting: bool = dog.chin_blend>.98
 var still := pilot.position
 key(KEY_G);key(KEY_G,false)
 await wait(1.17)
 check(was_resting and dog.chin_blend<=0. and dog.down_blend<=0. and pilot.position.distance_to(still)<.005,
  "Pressing G during the chin rest brings the retriever up in place")


func check_retriever_scratch(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 pilot.reset_position()
 await wait(.24)
 var hind: Node3D = dog.legs[2].paw
 var supports := PackedVector3Array()
 var drift := 0.
 var lifted := false
 var timed_rubs := 0
 var worst_contact := 0.
 var audio := CallPlayback.new(dog.scratch_voice)
 var pitch := dog.scratch_voice.pitch_scale
 key(KEY_G);key(KEY_G,false)
 for tick in 210:
  await physics_frame
  if dog.scratch_blend>.98:
   lifted = lifted or (dog.sit_blend>=.98 and not dog.legs[2].stance and hind.position.y>.28)
   if supports.is_empty():
    for index in [0,1,3]:supports.append(dog.legs[index].paw.global_position)
   for index in supports.size():
    var pad: Node3D = dog.legs[[0,1,3][index]].paw
    drift=maxf(drift,pad.global_position.distance_to(supports[index]))
  if not is_equal_approx(pitch,dog.scratch_voice.pitch_scale):
   pitch=dog.scratch_voice.pitch_scale
   timed_rubs+=1
   var claw := hind.to_global(Vector3(0,-.014,-.048))
   worst_contact=maxf(worst_contact,claw.distance_to(dog.ears[0].global_position))
 check(lifted and drift<.012 and dog.scratch_blend<=0. and dog.legs[2].stance,
  "The retriever raises one hind paw from a sit, keeps three pads planted, and replants (%.3f m drift)"%drift)
 var samples := (dog.scratch_voice.stream as AudioStreamWAV).data
 var peak := 0
 for i in range(0,samples.size(),2):peak=maxi(peak,absi(samples.decode_s16(i)))
 check(timed_rubs==dog.SCRATCH_COUNT and audio.played() and peak>300 and worst_contact<.13,
  "Five claw contacts below the ear start the coat brush cue (%.3f m from the ear)"%worst_contact)
 pilot.reset_position()
 pilot.animal_avatar.gesture_index=3
 await wait(.19)
 var early := CallPlayback.new(dog.scratch_voice)
 var start := pilot.position
 key(KEY_G);key(KEY_G,false)
 for tick in 65:
  await physics_frame
  if dog.scratch_blend>.53:break
 var interrupted := dog.scratch_blend>.50
 key(KEY_W)
 for tick in 58:
  await physics_frame
  if pilot.position.distance_to(start)>.020:
   interrupted=interrupted and dog.scratch_blend<=0. and hind.position.y<.125
   break
 key(KEY_W,false)
 check(interrupted and pilot.position.distance_to(start)>.020 and not early.played(),
  "Movement cuts the scratch short and keeps the dog still until the hind paw is back down")

func check_retriever_bound(pilot: FrogPilot, dog: FrogPilot.Wildlife.Retriever) -> void:
 var start := Vector3(0.,0.,5.4)
 start.y = pilot.woodland.ground_height(start.x,start.z)+.025
 pilot.reset_position(start)
 pilot.heading = PI
 pilot.visual_root.basis = Basis(Vector3.UP,PI)
 await wait(.22)
 var ground := pilot.global_position.y
 var height := 0.0
 var standing_launch_speed := 0.0
 var loaded := false
 var launched := false
 var tucked := false
 var reached := false
 var fore_first := false
 var absorbed := false
 var max_stretch := 0.0
 var contacts: Array[int] = [-1,-1,-1,-1]
 var sounded := 0
 var silent_in_flight := true
 var landing_audio: Array[CallPlayback] = []
 for leg in dog.legs:landing_audio.append(CallPlayback.new(leg.footfall))
 var skeleton := dog.limb_skeleton
 key(KEY_SPACE);key(KEY_SPACE,false)
 for tick in 68:
  await physics_frame
  var fore: Dictionary = dog.legs[0]
  var hind: Dictionary = dog.legs[2]
  for leg in dog.legs:
   for segment in range(1,4):
    var index: int = leg.bone+segment
    var bind_length := skeleton.get_bone_rest(index).origin.length()
    var posed_length := skeleton.get_bone_pose_position(index).length()
    max_stretch = maxf(max_stretch,absf(posed_length-bind_length))
  height = maxf(height,pilot.global_position.y-ground)
  match pilot.jump_phase:
   FrogPilot.JumpPhase.CROUCH:
    loaded = loaded or (dog.body.position.y<.474 and fore.contact.is_finite() and hind.contact.is_finite())
   FrogPilot.JumpPhase.FLIGHT:
    silent_in_flight = silent_in_flight and not landing_audio.any(func(cue):return cue.observed())
    if standing_launch_speed==0.0:standing_launch_speed=Vector2(pilot.velocity.x,pilot.velocity.z).length()
    launched = launched or (dog.body.rotation.x>.19 and hind.paw.position.z>hind.rest.z+.063)
    tucked = tucked or (absf(pilot.velocity.y)<.48 and fore.paw.position.y>fore.rest.y+.145)
    reached = reached or (pilot.velocity.y<-1.48 and fore.paw.position.z<fore.rest.z-.070
     and hind.paw.position.y-fore.paw.position.y>.05)
   FrogPilot.JumpPhase.LANDING:
    fore_first = fore_first or (fore.contact.is_finite() and not hind.stance)
    absorbed = absorbed or (dog.body.position.y<.48 and fore.contact.is_finite())
    for index in dog.legs.size():
     var leg: Dictionary = dog.legs[index]
     if contacts[index]<0 and leg.contact.is_finite():
      contacts[index] = tick
      if leg.footfall.global_position.is_equal_approx(leg.contact) and landing_audio[index].observed():
       sounded += 1
 check(max_stretch<.001,"The retriever keeps all leg segments at bind length through the jump and landing")
 check(loaded and launched,"The retriever loads its planted paws and pushes off with its hind legs")
 check(height>.19 and height<.38 and tucked and reached,
  "The retriever follows a low bound, tucks near the apex and reaches on descent")
 check(fore_first and absorbed and pilot.jump_phase==FrogPilot.JumpPhase.NONE,
  "The forepaws make contact first and the shoulders settle before the retriever resumes its gait")
 var fore_gap := absi(contacts[0]-contacts[1])
 check(contacts.min()>=0 and fore_gap>=2 and fore_gap<=5 and
  maxi(contacts[0],contacts[1])<mini(contacts[2],contacts[3]) and contacts[2]!=contacts[3],
  "The retriever lands one forepaw at a time, then steps through with its hind paws")
 var all_landed := true
 for cue in landing_audio:all_landed = cue.played() and all_landed
 check(silent_in_flight and sounded==4 and all_landed,
  "The retriever's four landing sounds start at the corresponding paw contacts")
 pilot.reset_position(start)
 pilot.heading = PI
 pilot.visual_root.basis = Basis(Vector3.UP,PI)
 await wait(.17)
 key(KEY_W)
 await wait(.87)
 key(KEY_SPACE);key(KEY_SPACE,false)
 var running_launch_speed := 0.0
 for tick in 15:
  await physics_frame
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT:
   running_launch_speed=Vector2(pilot.velocity.x,pilot.velocity.z).length()
   break
 key(KEY_W,false)
 check(running_launch_speed>standing_launch_speed+.26,
  "A running retriever carries its approach speed into takeoff")

func check_retriever_transfer() -> void:
 var dog := FrogPilot.Wildlife.Retriever.new()
 root.add_child(dog)
 dog.build_model()
 var skeleton := dog.limb_skeleton
 var floor_probe := func(point: Vector3, _scale: float) -> Dictionary:
  return {"position":point.slide(Vector3.UP),"normal":Vector3.UP}
 var knee_clearance := INF
 var supports := 4
 var largest_step := 0.
 var level := true
 for speed in [.25,.73]:
  dog.release_footholds()
  dog.position = Vector3.ZERO
  dog.idle_seconds = 4.66
  var velocity := 0.
  for tick in 160:
   var moving := tick>=118
   if moving:
    dog.idle_seconds = 0.
    velocity = move_toward(velocity,speed*(1.-smoothstep(.23,.97,dog.sit_blend)),2.5/(.66*60.))
   var pads := PackedVector3Array()
   for leg in dog.legs:pads.append(leg.paw.global_position)
   dog.position.z -= velocity/60.
   dog.pose(1./60.,Vector3.FORWARD*velocity,false,false,"",0.,Vector3.ZERO,floor_probe)
   if dog.sit_blend>0.:
    for index in [2,3]:
     var femur: int = dog.legs[index].bone
     var knee := skeleton.get_bone_global_pose(femur+1).origin
     var hock := skeleton.get_bone_global_pose(femur+2).origin
     knee_clearance = minf(knee_clearance,knee.y-hock.y)
   if dog.sit_blend>=1. and dog.idle_seconds<6.75:
    # Measure the source nose direction after skinning, including the
    # pitch of the chest and the original sideways pose of the head.
    var skull := skeleton.find_bone("Skull")
    var skin := skeleton.get_bone_global_pose(skull).basis*skeleton.get_bone_global_rest(skull).basis.inverse()
    var muzzle := skin*Vector3(-.225,0,-.207).normalized()
    level = level and muzzle.dot(Vector3.FORWARD)>.98 and absf(muzzle.y)<.10
   if dog.rising:
    supports = mini(supports,dog.legs.filter(func(leg):return leg.stance and leg.contact.is_finite()).size())
   if moving:
    for index in 4:
     largest_step = maxf(largest_step,pads[index].distance_to(dog.legs[index].paw.global_position))
 check(level,"The seated retriever looks forward with a level muzzle before turning to listen")
 check(knee_clearance>.01,"Both knees stay above the hocks on the way down and back up")
 check(supports>=2,"At least two paws support the rise into a walk or trot")
 check(largest_step<.075,"The retriever steps out of a sit without snapping a paw into the new gait")
 check_retriever_bow(dog,floor_probe)
 check_retriever_plume(dog)
 check_retriever_gait_changes(dog,floor_probe)
 dog.free()

func check_retriever_gait_changes(dog: FrogPilot.Wildlife.Retriever, floor_probe: Callable) -> void:
 # Translate the rig over a plane so each paw's world position can be
 # measured across changes of gait, including a stop during recovery.
 dog.scale = Vector3.ONE*.66
 var slip := 0.
 var largest_step := 0.
 var support := 4
 var settled := true
 var closest := Vector2(INF,INF)
 for quick_stop in [false,true]:
  for phase in [0.,.25,.50,.75]:
   dog.release_footholds()
   dog.gait = TAU*phase
   dog.position = Vector3.ZERO
   var speed := 0.
   for tick in 340:
    var goal := .89
    if quick_stop:
     if tick<10 or tick>=240 or (tick>=85 and tick<105):goal = 0.
    else:
     if tick<10 or tick>=298:goal = 0.
     elif tick<90 or tick>=222:goal = .31
    var previous := PackedVector3Array()
    var loaded: Array[bool] = []
    for leg in dog.legs:
     previous.append(leg.paw.global_position)
     loaded.append(leg.stance and leg.contact.is_finite())
    speed = move_toward(speed,goal,(3.5 if tick<222 else 2.6)/60.)
    dog.position.z -= speed/60.
    dog.pose(1./60.,Vector3.FORWARD*speed,false,false,"",0.,Vector3.ZERO,floor_probe)
    var pads := 0
    for index in 4:
     var leg: Dictionary = dog.legs[index]
     var distance := previous[index].distance_to(leg.paw.global_position)
     if tick>=10:largest_step = maxf(largest_step,distance)
     if leg.stance and leg.contact.is_finite():
      pads += 1
      if loaded[index]:slip = maxf(slip,distance)
    if tick>=10:support = mini(support,pads)
    if tick==339:settled = settled and pads==4
    if tick>=160 and tick<220:
     for side in 2:
      var hind: Vector3 = dog.legs[side+2].paw.position
      var fore: Vector3 = dog.legs[side].paw.position
      closest[side] = minf(closest[side],hind.z-fore.z)
 check(slip<.004 and support>=2,"The retriever keeps weight on planted paws while changing speed")
 check(largest_step<.075 and settled,"The retriever finishes braking steps without snapping a paw on restart")
 check(minf(closest.x,closest.y)>.08 and maxf(closest.x,closest.y)<.18,
  "At a trot each hind paw reaches close behind the departing forepaw without crossing it")

func check_retriever_bow(dog: FrogPilot.Wildlife.Retriever, floor_probe: Callable) -> void:
 var skeleton := dog.limb_skeleton
 var planted := true
 var extended := true
 var low := true
 var recovered := true
 for seated in [false,true]:
  dog.release_footholds()
  dog.position = Vector3.ZERO
  if seated:dog.idle_seconds = 5.6
  for tick in 60:
   dog.pose(1./60.,Vector3.ZERO,false,false,"",0.,Vector3.ZERO,floor_probe)
  var deepest := INF
  for tick in 60:
   var remaining := maxf(0.,dog.PLAY_DURATION-tick/60.)
   dog.pose(1./60.,Vector3.ZERO,false,false,"Wildlife_Play" if remaining>0. else "",remaining,Vector3.ZERO,floor_probe)
   var shoulder := skeleton.get_bone_global_pose(dog.legs[0].bone).origin
   deepest = minf(deepest,shoulder.y)
   # A seated dog must step back under its pelvis before it can bow.
   if not seated or shoulder.y<.34:
    for index in [2,3]:
     var rear: Dictionary = dog.legs[index]
     planted = planted and rear.stance and rear.paw.position.distance_to(rear.rest)<.003
   if seated or tick<18 or tick>38:continue
   var skull := skeleton.get_bone_global_pose(dog.SKULL)
   low = low and skull.origin.y<.30 and skull.basis.z.dot(Vector3.BACK)>.98
   low = low and dog.tail_tip.global_position.y>dog.tail.global_position.y+.055
   for index in [0,1]:
    var fore: Dictionary = dog.legs[index]
    var elbow := skeleton.get_bone_global_pose(fore.bone+1).origin
    var wrist := skeleton.get_bone_global_pose(fore.bone+2).origin
    low = low and elbow.y<.093 and absf(elbow.y-wrist.y)<.047 and elbow.z-wrist.z>.145
    var pad: Vector3 = fore.paw.position
    extended = extended and fore.stance and pad.z<-.395 and absf(pad.x)>.136 and absf(pad.y-dog.PAW_HEIGHT)<.002
  low = low and deepest<.26
  for leg in dog.legs:
   recovered = recovered and leg.stance and leg.paw.position.distance_to(leg.rest)<.003
 check(planted,"The retriever keeps both hind feet planted as the chest drops and rises")
 check(extended,"The forepaws reach forward and stay spread on the ground through the bow")
 check(low,"The retriever bows from standing or sitting with low elbows, eyes forward and a raised tail")
 check(recovered,"All four paws return to the standing stance after the bow")
 var stepping := true
 for tick in 48:
  var speed := .42 if tick>=18 else 0.
  dog.position.z -= speed/60.
  dog.pose(1./60.,Vector3.FORWARD*speed,false,false,"Wildlife_Play",dog.PLAY_DURATION-tick/60.,Vector3.ZERO,floor_probe)
  if tick>=34:
   stepping = stepping and (dog.legs[0].stance or dog.legs[1].stance) and absf(dog.body.rotation.x)<.05
 check(stepping,"Walking out of a play bow restores forepaw support before the gesture timer ends")

func check_retriever_plume(dog: FrogPilot.Wildlife.Retriever) -> void:
 # A level tail bone alone can hide a hovering or buried fringe. Sample the
 # skinned underside from the middle of the brush through the tapered end.
 var coat := dog.coat.mesh
 var stride := 8 if coat.surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
 var mesh := coat.surface_get_arrays(0)
 var vertices: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
 var joints: PackedInt32Array = mesh[Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = mesh[Mesh.ARRAY_WEIGHTS]
 var fringe := PackedInt32Array()
 for i in vertices.size():
  if vertices[i].z>.50 and vertices[i].y>.36:fringe.append(i)
 var skeleton := dog.limb_skeleton
 var clearance := INF
 var nearest := PackedFloat32Array([INF,INF,INF])
 var left := INF
 var right := -INF
 var extended := true
 dog.release_footholds()
 for tick in 144:
  var seated := tick<60
  var speed := 0. if seated else .9*(1.-smoothstep(.23,.97,dog.sit_blend))
  dog.pose(1./60.,Vector3.FORWARD*speed,false,false,"Wildlife_Sit" if seated else "",
   dog.SIT_DURATION-tick/60. if seated else 0.,Vector3.ZERO)
  if tick>=96:
   var plume := dog.tail_tip.global_position-dog.tail.global_position
   left = minf(left,plume.x)
   right = maxf(right,plume.x)
   extended = extended and plume.z>.29 and absf(plume.y)<.10
  if tick>90 or tick%4!=0:continue
  var skin: Array[Transform3D] = []
  for bone in skeleton.get_bone_count():
   skin.append(skeleton.get_bone_global_pose(bone)*skeleton.get_bone_global_rest(bone).affine_inverse())
  for i in fringe:
   var height := 0.
   for k in range(i*stride,(i+1)*stride):
    height += (skin[joints[k]]*vertices[i]).y*weights[k]
   clearance = minf(clearance,height)
   if tick==56:
    var part := clampi(floori((vertices[i].z-.50)/.10),0,2)
    nearest[part] = minf(nearest[part],height)
 check(clearance>-.005 and maxf(nearest[0],maxf(nearest[1],nearest[2]))<.019,
  "The retriever's feathering settles along the floor in a requested sit and clears it on the rise")
 check(extended and right-left>.13,"The tail sweeps behind the trotting retriever without curling over the back")

func check_retriever_footfalls(dog: FrogPilot.Wildlife.Retriever) -> void:
 var forward := -dog.global_basis.z.normalized()
 var touchdowns: Array[int] = []
 var previous: Array[bool] = [true,true,true,true]
 for tick in 160:
  dog.pose(1.0/60.0,forward*.26,false,false,"",0.0,Vector3.ZERO)
  for index in dog.legs.size():
   var stance: bool = dog.legs[index].stance
   if tick>30 and stance and not previous[index]:touchdowns.append(index)
   previous[index] = stance
 var start := touchdowns.find(2)
 check(start>=0 and touchdowns.slice(start,start+4)==[2,0,3,1],
  "The walk lands left hind, left fore, right hind, and right fore in sequence")
 for tick in 35:
  dog.pose(1.0/60.0,forward*.88,false,false,"",0.0,Vector3.ZERO)
 var paired := true
 var stance_changes := 0
 var left_planted: bool = dog.legs[0].stance
 # Observe two full cycles regardless of the phase left by the preceding walk.
 for tick in 122:
  dog.pose(1.0/60.0,forward*.88,false,false,"",0.0,Vector3.ZERO)
  paired = paired and dog.legs[0].stance==dog.legs[3].stance and dog.legs[1].stance==dog.legs[2].stance
  if dog.legs[0].stance!=left_planted:stance_changes+=1
  left_planted = dog.legs[0].stance
 check(paired and stance_changes>=4,"The trot alternates synchronized diagonal paw pairs")
 var original := dog.quaternion
 var raised := false
 for tick in 24:
  dog.rotate_y(.036)
  dog.pose(1.0/60.0,Vector3.ZERO,false,false,"",0.0,Vector3.ZERO)
  raised = raised or dog.legs.any(func(leg):return leg.paw.position.y>leg.rest.y+.009)
 dog.quaternion = original
 dog.release_footholds()
 check(raised,"Turning in place lifts and repositions the paws without forward input")
 for tick in 160:
  dog.pose(1.0/60.0,forward*.90,false,false,"",0.0,Vector3.ZERO)
 var carried := dog.tail.rotation.x
 var breaths := 0
 var previous_breath := dog.pant_phase
 for tick in 32:
  dog.pose(1.0/60.0,Vector3.ZERO,false,false,"",0.0,Vector3.ZERO)
  if dog.pant_phase<previous_breath and dog.pant_voice.playing:breaths+=1
  previous_breath = dog.pant_phase
 check(dog.jaw.rotation.x<-.036 and dog.tail.rotation.x>carried+.38,
  "After a trot the retriever pants while lowering its tail")
 check(breaths>=2,"The retriever sounds each breath with the panting cycle")
 var early_breath := Vector2(dog.pant_voice.pitch_scale,dog.pant_voice.volume_db)
 var actions_interrupt := true
 for action in ["Wildlife_Call","Wildlife_Sniff","Wildlife_Biscuit"]:
  dog.pose(1.0/60.0,Vector3.ZERO,false,false,action,.35,Vector3.ZERO)
  actions_interrupt = actions_interrupt and not dog.pant_voice.playing
  dog.pose(1.0/60.0,Vector3.ZERO,false,false,"",0.,Vector3.ZERO)
  actions_interrupt = actions_interrupt and dog.pant_voice.playing
 check(actions_interrupt,"Panting makes room for barking, sniffing and feeding, then resumes during recovery")
 for tick in 254:
  dog.pose(1.0/60.0,Vector3.ZERO,false,false,"",0.0,Vector3.ZERO)
 var late_breath := Vector2(dog.pant_voice.pitch_scale,dog.pant_voice.volume_db)
 check(late_breath.x<early_breath.x-.15 and late_breath.y<early_breath.y-6.,
  "Recovery breaths grow slower and softer (pitch %.2f to %.2f, level %.1f to %.1f dB)"%
  [early_breath.x,late_breath.x,early_breath.y,late_breath.y])
 for tick in 310:
  dog.pose(1.0/60.0,Vector3.ZERO,false,false,"",0.0,Vector3.ZERO)
 check(is_zero_approx(dog.exertion) and absf(dog.jaw.rotation.x)<.005 and not dog.pant_voice.playing
  and dog.legs[2].paw.position.z<.14,
  "The retriever settles its breathing and folds its hind legs forward into a sit")
 var interrupted := true
 for ticks in [10,23,36]:
  dog.release_footholds()
  dog.idle_seconds=5.51
  for tick in ticks:dog.pose(1./60,Vector3.ZERO,false,false,"",0.,Vector3.ZERO)
  var before := PackedVector3Array()
  for leg in dog.legs:before.append(leg.paw.position)
  dog.pose(1./60,forward*.16,false,false,"",0.,Vector3.ZERO)
  for index in dog.legs.size():
   interrupted = interrupted and before[index].distance_to(dog.legs[index].paw.position)<.018
  for tick in 30:dog.pose(1./60,forward*.16,false,false,"",0.,Vector3.ZERO)
  interrupted = interrupted and not dog.rising and dog.sit_blend==0.
 check(interrupted,"A movement request partway into a sit preserves the retriever's current paw positions")
 dog.release_footholds()

func check_muskrat(pilot: FrogPilot) -> void:
 var rat := pilot.animal_avatar
 var surface := pilot.woodland.water_level_at(0.0,0.0)
 var draft := float(rat.swim_tuning.draft)
 pilot.reset_position(Vector3(0,surface-.17,0))
 await wait(.95)
 var head: Node3D = rat.rig.head
 var nose: Node3D = rat.rig.nose
 check(pilot.mode=="SWIM" and absf(pilot.position.y-(surface-draft))<.029 and nose.global_position.y>surface,
  "The muskrat floats with its nose clear of the surface")
 key(KEY_W)
 await wait(.60)
 var left_hind: Node3D = rat.feet[1]
 var right_hind: Node3D = rat.feet[3]
 var forepaw: Node3D = rat.feet[0]
 var stroke := absf(left_hind.rotation.x-right_hind.rotation.x)
 await wait(.08)
 stroke=maxf(stroke,absf(left_hind.rotation.x-right_hind.rotation.x))
 key(KEY_W,false)
 var powered := Vector2(pilot.velocity.x,pilot.velocity.z).length()
 check(powered>.96 and forepaw.rotation.x>.93 and stroke>.62,
  "The muskrat accelerates with alternating hind strokes and tucked forepaws")
 var coast_start: float=pilot.swim_phase
 await wait(.25)
 var glide := Vector2(pilot.velocity.x,pilot.velocity.z).length()
 check(glide>powered*.50 and glide<powered*.82 and absf(pilot.swim_phase-coast_start)<.07,
  "The muskrat coasts while its hind feet relax")
 # Sample the rudder during the turn. Once the head has swung around
 # and velocity lines up with the body, the tail straightens again.
 var tail: Node3D = rat.rig.tail
 var deflection := 0.
 key(KEY_D)
 for tick in 12:
  await physics_frame
  deflection = maxf(deflection,absf(tail.rotation.y))
 key(KEY_D,false)
 check(deflection>.15,"The muskrat trails its rudder-like tail into a turn")
 check_alternating_wakes(pilot,draft)
 pilot.reset_position(Vector3(0,surface-.17,0))
 await wait(.76)
 key(KEY_K)
 await wait(.67)
 key(KEY_K,false)
 var bottom := pilot.position.y
 check(bottom<surface-.31 and pilot.swim_pitch>.1 and rat.paddle_effort>.43,
  "Depth-down makes the muskrat dive and pitch forward while paddling")
 key(KEY_I)
 await wait(1.53)
 key(KEY_I,false)
 check(pilot.mode=="SWIM" and pilot.position.y>bottom+.19 and head.to_global(Vector3(0,.03,-.07)).y>surface-.02,
  "Depth-up brings the muskrat back to the surface")

func check_waterfowl(pilot: FrogPilot, surface: float) -> void:
 var name := pilot.character_name()
 var bird := pilot.animal_avatar
 pilot.position=Vector3(0,surface-.17,0)
 pilot.velocity=Vector3.ZERO
 await wait(.65)
 var draft := float(bird.swim_tuning.draft)
 var bill: Node3D = bird.rig.head.get_node("BillTip")
 check(pilot.mode=="SWIM" and absf(pilot.position.y-(surface-draft))<.035 and bill.global_position.y>surface,
  name+" settles onto the surface with the bill above water")
 key(KEY_W)
 await wait(.66)
 var first: Node3D = bird.feet[0]
 var second: Node3D = bird.feet[1]
 var sweep := absf(first.position.z-second.position.z)
 await wait(.08)
 sweep=maxf(sweep,absf(first.position.z-second.position.z))
 key(KEY_W,false)
 var speed := Vector2(pilot.velocity.x,pilot.velocity.z).length()
 check(speed>.73 and bird.paddle_effort>.55 and sweep>.02,
  name+" accelerates and alternates its paddles")
 var phase: float = pilot.swim_phase
 await wait(.24)
 var glide := Vector2(pilot.velocity.x,pilot.velocity.z).length()
 check(glide>speed*.50 and glide<speed*.87 and absf(pilot.swim_phase-phase)<.07,
  name+" coasts without another power stroke when movement is released")
 check_alternating_wakes(pilot,draft)
 key(KEY_K)
 await wait(.50)
 key(KEY_K,false)
 check(pilot.swim_dabble>.87 and bill.global_position.y<surface-.05 and absf(pilot.position.y-(surface-draft))<.035,
  name+" tips its bill underwater while the body stays afloat")
 await wait(.30)
 check(pilot.swim_dabble<.08 and bill.global_position.y>surface,name+" returns upright when depth-down is released")

func check_alternating_wakes(pilot: FrogPilot, draft: float) -> void:
 # Check the two half-cycle wake events at a stable surface position.
 pilot.woodland.pond_ripples.clear()
 pilot.swim_kick_power=.8
 pilot.swim_phase=.23
 pilot.woodland._swim_wake_step(pilot,draft,.21)
 var first_wakes: int = pilot.woodland.pond_ripples.size()
 pilot.swim_phase=.73
 pilot.woodland._swim_wake_step(pilot,draft,.71)
 var ripples: Array = pilot.woodland.pond_ripples
 check(first_wakes==1 and ripples.size()==2 and ripples[0].center.distance_to(ripples[1].center)>.07,
  pilot.character_name()+" generates alternating wakes at the two feet")
