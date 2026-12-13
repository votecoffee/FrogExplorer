extends SceneTree

var game:Node3D
var pilot:FrogPilot
var controls:ExplorerControls
var checks=[]
var failures=[]
var measurements={}

func _initialize():
 run.call_deferred()

func check(ok:bool,label:String):
 checks.append({"test":label,"passed":ok})
 if not ok:failures.append(label)
 print(("PASS " if ok else "FAIL ")+label)

func step(ticks:int):
 for i in ticks:await physics_frame

func hold(move:Vector2,aux:=Vector2.ZERO):
 controls.remote_move=move
 controls.remote_aux=aux
 controls.velocity_until=0
 controls.remote_until=Time.get_ticks_msec()/1000.0+12

func enter(size:=1.0):
 controls.neutralize()
 pilot._apply_size(size)
 pilot.reset_position(Vector3(0.0,-.15*size,0.0))
 await step(80)

func clip_phase()->float:
 if pilot.player.current_animation!="Swim":return -1.0
 return pilot.player.current_animation_position/pilot.player.current_animation_length

func in_glide()->bool:
 var phase := clip_phase()
 return pilot.mode=="SWIM" and phase>=FrogPilot.SWIM_GLIDE_PHASE-.001 and phase<=FrogPilot.SWIM_GLIDE_END_PHASE+.001

func measured_stroke(ticks:int)->Dictionary:
 var before=pilot.position
 var phase=pilot.swim_phase
 await step(ticks)
 var distance=pilot.position.distance_to(before)
 return {"cycles":pilot.swim_phase-phase,"distance":distance}

func check_roster():
 for index in FrogPilot.SPECIES.size():
  pilot.select_species(index)
  await enter()
  var name=FrogPilot.SPECIES[index].name
  check(in_glide(),name+" settles in the extended glide pose when still")
  var chest := pilot.skeleton.find_bone("DEF-spine.002")
  if chest>=0:
   var water := pilot.woodland.water_level_at(pilot.global_position.x,pilot.global_position.z)
   var height := pilot.skeleton.to_global(pilot.skeleton.get_bone_global_pose(chest).origin).y
   check(height<=water+.012 and height>=water-.065,name+" glides with its chest at the surface")
  hold(Vector2.UP)
  await step(18)
  var foot=pilot.skeleton.find_bone("DEF-foot.L")
  var before=pilot.skeleton.get_bone_global_pose(foot).origin
  var fast=await measured_stroke(18)
  check(fast.cycles>.25 and absf(fast.cycles-fast.distance/FrogPilot.SWIM_CYCLE_DISTANCE)<.002
   and absf(clip_phase()-fposmod(pilot.swim_phase,1.0))<.001
   and pilot.skeleton.get_bone_global_pose(foot).origin.distance_to(before)>.004,
   name+" advances the actual swim clip in proportion to distance")
  hold(Vector2.UP*.35)
  await step(15)
  var slow=await measured_stroke(18)
  var partial_cadence := maxf(slow.distance/FrogPilot.SWIM_CYCLE_DISTANCE,FrogPilot.SWIM_MIN_CYCLES_PER_SECOND*18.0/60.0)
  check(slow.cycles<fast.cycles and absf(slow.cycles-partial_cadence)<.015,
   name+" has a slower but continuous partial-stick stroke")
  measurements[FrogPilot.SPECIES[index].file]={"full":fast,"partial":slow}

func check_coast():
 await enter()
 hold(Vector2.UP)
 await step(30)
 var before=pilot.position
 hold(Vector2.ZERO)
 await step(18)
 var first_distance=pilot.position.distance_to(before)
 var speed=pilot.velocity.length()
 check(in_glide() and first_distance>.10 and first_distance<.18 and speed>.18 and speed<.36,
  "Releasing the stick extends the legs while the frog coasts and loses speed")
 await step(72)
 var stopped=pilot.position
 check(pilot.position.distance_to(before)<.25 and pilot.velocity.length()<.021,
  "Water drag brings the unpowered frog to rest")
 await step(20)
 check(in_glide() and pilot.position.distance_to(stopped)<.005,
  "A resting frog holds its glide pose without repeating strokes")
 measurements["coast"]={"first_18_ticks_m":first_distance,"total_m":stopped.distance_to(before)}

func check_stroke_finish():
 await enter()
 hold(Vector2.UP*.22)
 var knee := pilot.skeleton.find_bone("DEF-shin.L")
 var hip := pilot.skeleton.find_bone("DEF-thigh.L")
 var ankle := pilot.skeleton.find_bone("DEF-foot.L")
 var shortest := INF
 var longest := 0.0
 var previous: float = pilot.swim_phase
 var advanced := true
 for tick in 105:
  await physics_frame
  var thigh := pilot.skeleton.get_bone_global_pose(hip).origin
  var shin := pilot.skeleton.get_bone_global_pose(knee).origin
  var foot := pilot.skeleton.get_bone_global_pose(ankle).origin
  var angle := (thigh-shin).angle_to(foot-shin)
  shortest=minf(shortest,angle)
  longest=maxf(longest,angle)
  advanced=advanced and pilot.swim_phase>=previous
  previous=pilot.swim_phase
 check(advanced and longest-shortest>.52,"Gentle input visibly folds and extends the hind leg")
 # Release during recovery, when the next glide is beyond the cycle seam.
 pilot._sample_swim(2.76)
 hold(Vector2.ZERO)
 previous=pilot.swim_phase
 advanced=true
 for tick in 20:
  await physics_frame
  advanced=advanced and pilot.swim_phase>=previous
  previous=pilot.swim_phase
 var finished: float = pilot.swim_phase
 await step(20)
 check(advanced and finished>=3.41 and in_glide() and is_equal_approx(finished,pilot.swim_phase),
  "Release completes the partial stroke forward then holds a quiet glide")

func check_depth_and_strafe():
 await enter()
 pilot.position.y=-.28
 pilot.velocity=Vector3.ZERO
 hold(Vector2.ZERO,Vector2.DOWN)
 await step(14)
 var depth=pilot.position.y
 var dive=await measured_stroke(18)
 check(pilot.position.y<depth-.10 and absf(dive.cycles-dive.distance/FrogPilot.SWIM_CYCLE_DISTANCE)<.003,
  "Right-stick dive advances the stroke without any horizontal input")
 hold(Vector2.ZERO,Vector2.UP)
 for tick in range(35):
  await physics_frame
  if pilot.velocity.y>.18:break
 depth=pilot.position.y
 var rise=await measured_stroke(16)
 check(pilot.position.y>depth+.06 and rise.cycles>.10
  and absf(rise.cycles-rise.distance/FrogPilot.SWIM_CYCLE_DISTANCE)<.003,
  "An active rise also advances the stroke with vertical travel")
 await step(90)
 check(in_glide() and absf(pilot.position.y+.06)<.02,"Holding up at the waterline settles into glide")
 pilot.position.y=-.45
 pilot.velocity=Vector3.ZERO
 hold(Vector2.ZERO)
 await step(45)
 check(in_glide() and pilot.position.y>-.36,"Passive return toward the waterline holds the glide pose")

 await enter(.5)
 var heading=pilot.heading
 hold(Vector2.ZERO,Vector2.RIGHT)
 await step(18)
 var strafe=await measured_stroke(18)
 check(strafe.distance>.09 and absf(strafe.cycles-strafe.distance/(.5*FrogPilot.SWIM_CYCLE_DISTANCE))<.003
  and absf(angle_difference(heading,pilot.heading))<.001,
  "Half-size strafing scales stroke distance and preserves heading")

 await enter()
 pilot.position.y=-.21
 pilot.velocity=Vector3.ZERO
 hold(Vector2.UP,Vector2.DOWN)
 await step(20)
 var at=pilot.position
 var diagonal=await measured_stroke(15)
 check(pilot.position.y<at.y-.12 and pilot.position.z<at.z-.14
  and absf(diagonal.cycles-diagonal.distance/FrogPilot.SWIM_CYCLE_DISTANCE)<.003,
  "Combined forward and dive input uses one stroke count for the diagonal distance")
 measurements["depth_and_strafe"]={"dive":dive,"rise":rise,"half_size_strafe":strafe,"diagonal":diagonal}

func measure_surface_rise(size:float,ros:=false)->Dictionary:
 await enter(size)
 pilot.position.y=-.40*size
 pilot.velocity=Vector3.ZERO
 if not ros:hold(Vector2.ZERO,Vector2.UP)
 var highest=pilot.position.y
 var peak_speed=0.0
 var peak_braking=0.0
 var near_surface_speed=0.0
 for tick in 155:
  if ros and tick%12==0:controls.accept_remote({"kind":"velocity","vertical":.7,"ttl":.5})
  var previous=pilot.velocity.y
  await physics_frame
  peak_speed=maxf(peak_speed,pilot.velocity.y)
  peak_braking=maxf(peak_braking,previous-pilot.velocity.y)
  highest=maxf(highest,pilot.position.y)
  if pilot.position.y>=-.10*size:near_surface_speed=maxf(near_surface_speed,pilot.velocity.y)
 return {"highest_y_m":highest,"peak_speed_mps":peak_speed,"peak_braking_mps_per_tick":peak_braking,
  "near_surface_speed_mps":near_surface_speed,"settled_height_m":pilot.position.y}

func check_surface_control():
 var rises={}
 for size in [.5,1.0,2.0]:
  var result=await measure_surface_rise(size)
  rises[str(size)]=result
  check(pilot.mode=="SWIM" and result.peak_speed_mps>.53*size and result.near_surface_speed_mps<.25*size
   and result.peak_braking_mps_per_tick<.037*size,"A held rise eases off its cruise speed at %.1fx"%size)
  check(result.highest_y_m<=-.0599*size and absf(result.settled_height_m+.06*size)<.002*size,
   "Holding up settles below the waterline without overshoot at %.1fx"%size)
 var ros_rise=await measure_surface_rise(.5,true)
 check(ros_rise.peak_speed_mps>.38 and ros_rise.peak_braking_mps_per_tick<.024
  and ros_rise.highest_y_m<=-.0599*.5 and absf(ros_rise.settled_height_m+.06*.5)<.002,
  "A faster ROS rise command at half size also brakes within the distance to the surface")
 rises["ros_half_size"]=ros_rise
 measurements["surface_rise"]=rises

 await enter()
 pilot.position.y=-.48
 pilot.velocity=Vector3.ZERO
 var highest=pilot.position.y
 for tick in range(240):
  await physics_frame
  highest=maxf(highest,pilot.position.y)
 check(highest<=-.0798 and absf(pilot.position.y+.08)<.003 and in_glide(),
  "Passive buoyancy converges on the deeper float height without a kick or overshoot")
 measurements["passive_surface_height_m"]=pilot.position.y

func check_swim_pitch():
 await enter()
 var camera=game.camera_rig
 camera.view_mode=2
 camera.initialized=false
 pilot.position.y=-.24
 pilot.velocity=Vector3.ZERO
 hold(Vector2.ZERO,Vector2.DOWN)
 await step(28)
 var dive_pitch=pilot.visual_root.basis.z.y
 check(dive_pitch<-.20 and dive_pitch>=-sin(FrogPilot.SWIM_PITCH_LIMIT)-.001,
  "Diving tilts the frog down while staying within the pitch limit")
 hold(Vector2.ZERO,Vector2.UP)
 var rise_pitch=0.0
 for tick in range(60):
  await physics_frame
  rise_pitch=maxf(rise_pitch,pilot.visual_root.basis.z.y)
 check(rise_pitch>.20 and rise_pitch<=sin(FrogPilot.SWIM_PITCH_LIMIT)+.001,
  "Ascent pitches the frog upward only once it is actually rising")
 check(absf(camera.global_basis.z.y)<.005 and camera.global_basis.y.dot(Vector3.UP)>.99,
  "The first-person camera keeps its horizon while the body pitches")
 hold(Vector2.ZERO)
 await step(32)
 check(pilot.visual_root.basis.y.dot(Vector3.UP)>.999 and in_glide(),"Passive floating levels the frog into its glide pose")
 measurements["pitch"]={"dive_forward_y":dive_pitch,"rise_forward_y":rise_pitch}
 camera.view_mode=0
 camera.initialized=false

func check_depth_stop():
 await enter()
 pilot.position.y=-.83
 pilot.velocity=Vector3.ZERO
 hold(Vector2.ZERO,Vector2.DOWN)
 await step(94)
 var bed_height=pilot.position.y
 await step(20)
 check(pilot.is_on_floor() and bed_height<-1.0 and absf(pilot.position.y-bed_height)<.002
  and absf(pilot.visual_root.basis.z.y)<.005 and in_glide(),
  "Holding dive against the pond bed levels the frog and stops the kick")
 hold(Vector2.ZERO)
 pilot.reset_position()
 check(pilot.mode=="LAND" and is_zero_approx(pilot.swim_pitch) and pilot.visual_root.basis.y.dot(Vector3.UP)>.999
  and is_zero_approx(pilot.model.position.y), "Resetting onto the bank clears the swim tilt and model offset")

func check_water_jumps():
 var rows={}
 for size in [.5,1.0,2.0]:
  await enter(size)
  # Leave enough deep water in the direction of the jump at double size.
  pilot.position=Vector3(-.70,-.40*size,0.0)
  pilot.velocity=Vector3.ZERO
  var start=pilot.position
  var events=[]
  var collect=func(kind:String,_details:Dictionary):
   if kind=="jump":events.append(pilot.position.y)
  pilot.event_occurred.connect(collect)
  pilot.request_action("jump")
  check(pilot.swim_jump_pending and pilot.mode=="SWIM" and pilot.position==start and events.is_empty(),
   "A submerged jump starts a swim ascent without moving instantly at %.1fx"%size)
  hold(Vector2.RIGHT*.35)
  var max_step=0.0
  var launch_tick=-1
  for tick in range(145):
   var before=pilot.position.y
   await physics_frame
   max_step=maxf(max_step,absf(pilot.position.y-before))
   if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT:
    launch_tick=tick+1
    break
  check(launch_tick>18 and events.size()==1 and pilot.mode=="LAND" and not pilot.swim_jump_pending
   and pilot.position.y>=-.091*size and pilot.position.y<=-.058*size
   and max_step<.011*size and pilot.position.x>start.x+.06*size,
   "The frog can steer during the ascent and launches once at the waterline at %.1fx"%size)
  var apex=pilot.position.y
  hold(Vector2.ZERO)
  for tick in range(115):
   await physics_frame
   apex=maxf(apex,pilot.position.y)
   if pilot.mode=="SWIM":break
  check(apex>.35*size and pilot.mode=="SWIM" and events.size()==1,
   "The leap clears the water and returns to swimming at %.1fx"%size)
  var entry_depth=-pilot.position.y
  var peak_depth=entry_depth
  var touched_bed=false
  for tick in 72:
   await physics_frame
   peak_depth=maxf(peak_depth,-pilot.position.y)
   touched_bed=touched_bed or pilot.is_on_floor()
  var recovering_depth=-pilot.position.y
  check(not touched_bed and pilot.mode=="SWIM" and peak_depth>entry_depth+.045*size
   and peak_depth<.49*size and recovering_depth<peak_depth-.065*size,
   "Water brakes the descending frog into a short dip and buoyant recovery at %.1fx"%size)
  rows[str(size)]={"launch_tick":launch_tick,"launch_height_m":events[0] if events.size()==1 else null,
   "maximum_ascent_step_m":max_step,"apex_m":apex,"landing_entry_depth_m":entry_depth,
   "landing_peak_depth_m":peak_depth,"landing_depth_after_72_ticks_m":recovering_depth,
   "landing_touched_bed":touched_bed}
  pilot.event_occurred.disconnect(collect)
 measurements["water_jumps"]=rows

 await enter()
 pilot.position.y=-.08
 pilot.velocity=Vector3.ZERO
 var level=pilot.position.y
 pilot.request_action("jump")
 check(pilot.position.y==level and pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT and not pilot.swim_jump_pending,
  "A frog already at the surface jumps immediately without a height snap")

 await enter()
 pilot.position.y=-.5
 pilot.request_action("jump")
 await step(10)
 var was_pending=pilot.swim_jump_pending
 pilot.request_action("jump")
 await step(72)
 check(was_pending and not pilot.swim_jump_pending and pilot.mode=="SWIM" and pilot.position.y<0.0
  and pilot.jump_phase==FrogPilot.JumpPhase.NONE,"Pressing jump again cancels the queued takeoff")
 pilot.position.y=-.5
 pilot.request_action("jump")
 pilot.reset_position()
 check(not pilot.swim_jump_pending and pilot.mode=="LAND","Reset clears the queued water jump")

 await enter(.5)
 var dive_start=pilot.position.y
 for tick in 48:
  if tick%12==0:controls.accept_remote({"kind":"velocity","vertical":-.7,"ttl":.5})
  await physics_frame
 var commanded_dive=dive_start-pilot.position.y
 check(pilot.mode=="SWIM" and pilot.velocity.y<-.68 and commanded_dive>.28,
  "A ROS dive command can still exceed the standard gamepad dive speed")
 measurements["water_jumps"]["commanded_dive"]={"speed_mps":-pilot.velocity.y,"distance_m":commanded_dive}

func check_blocked_water_jump():
 await enter()
 pilot.position.y=-.8
 pilot.velocity=Vector3.ZERO
 var ceiling=StaticBody3D.new()
 ceiling.position=Vector3(0,-.36,0)
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(2,.08,2)
 collision.shape=box
 ceiling.add_child(collision)
 game.add_child(ceiling)
 await step(3)
 pilot.request_action("jump")
 await step(108)
 check(pilot.mode=="SWIM" and not pilot.swim_jump_pending and pilot.position.y<-.64
  and pilot.jump_phase==FrogPilot.JumpPhase.NONE,"An overhead obstruction stops the ascent and cancels takeoff")
 game.remove_child(ceiling)
 ceiling.queue_free()
 await step(28)
 check(pilot.mode=="SWIM" and not pilot.swim_jump_pending and pilot.jump_phase==FrogPilot.JumpPhase.NONE,
  "Removing the obstruction does not revive an expired takeoff")
 pilot.request_action("jump")
 for tick in range(145):
  await physics_frame
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT:break
 check(pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT,"A new jump can ascend after the obstruction clears")

func prepare_bank(size:float,bank:Vector2):
 controls.neutralize()
 pilot._apply_size(size)
 var y=game.woodland.ground_height(bank.x,bank.y)
 pilot.reset_position(Vector3(bank.x,y+.04*size,bank.y))
 await step(32)

func cross_bank(move:Vector2,target_mode:String)->Dictionary:
 var modes=[pilot.mode]
 var grounded_wade=false
 var transition=""
 var max_y_step=0.0
 hold(move)
 for tick in 480:
  var before=pilot.position.y
  await physics_frame
  max_y_step=maxf(max_y_step,absf(pilot.position.y-before))
  if pilot.mode!=modes[-1]:
   modes.append(pilot.mode)
   if pilot.mode=="WADE":
    grounded_wade=pilot.is_on_floor()
    if pilot.current_clip=="Shore_Exit":transition=pilot.current_clip
  if pilot.mode==target_mode:break
 return {"modes":modes,"grounded_wade":grounded_wade,"max_y_step_m":max_y_step,
  "exit_clip_on_wade":transition,"last_clip":pilot.current_clip}

func check_bank_round_trip(size:float,bank:Vector2,inward:Vector2,label:String):
 await prepare_bank(size,bank)
 var enter_bank=await cross_bank(inward,"SWIM")
 check(enter_bank.modes==["LAND","WADE","SWIM"] and enter_bank.grounded_wade
  and enter_bank.last_clip=="Water_Entry" and enter_bank.max_y_step_m<.035*size,
  label+" walks and wades into swimming without a height jump")
 await step(45)
 var exit_bank=await cross_bank(-inward,"LAND")
 check(exit_bank.modes==["SWIM","WADE","LAND"] and exit_bank.grounded_wade
  and exit_bank.exit_clip_on_wade=="Shore_Exit" and exit_bank.max_y_step_m<.035*size,
  label+" finds footing, wades, and walks out")
 measurements[label]={"into_pond":enter_bank,"onto_bank":exit_bank}

func check_banks():
 for index in FrogPilot.SPECIES.size():
  pilot.select_species(index)
  await check_bank_round_trip(1.0,Vector2(3.75,0.0),Vector2.LEFT,FrogPilot.SPECIES[index].name)
 await check_bank_round_trip(.5,Vector2(0.0,3.05),Vector2.UP,"Half size on the north bank")
 await check_bank_round_trip(2.0,Vector2(3.75,0.0),Vector2.LEFT,"Double size on the east bank")
 var previous_character: int=pilot.character_index()
 for index in FrogPilot.Wildlife.ROSTER.size():
  if FrogPilot.Wildlife.ROSTER[index].id==&"Muskrat":
   pilot._mount_wildlife(index)
   break
 await check_bank_round_trip(1.0,Vector2(3.75,0.0),Vector2.LEFT,"Muskrat")
 await step(20)
 check(pilot.animal_avatar.muskrat_swim_blend==0.0,"The muskrat puts its forepaws back down on shore")
 pilot.select_character(previous_character)
 await enter()
 pilot.position=game.woodland.spawn_point+Vector3.UP*.40
 pilot.velocity=Vector3.ZERO
 await step(6)
 check(not pilot.is_on_floor() and pilot.current_clip!="Shore_Exit" and pilot.shore_exit_pending
  and pilot.position.y<game.woodland.spawn_point.y+.39,
  "A swimmer leaving the water without footing falls toward the bank before playing the exit")
 await step(23)
 check(pilot.is_on_floor() and pilot.current_clip=="Shore_Exit" and not pilot.shore_exit_pending,
  "The deferred shore-exit clip plays once the feet touch down")

func check_woodland_log():
 var log=game.woodland.get_node("FallenLog")
 await prepare_bank(1.0,Vector2(log.position.x,log.position.z+.56))
 hold(Vector2.UP)
 await step(95)
 var before_jump=pilot.position
 await step(18)
 check(pilot.mode=="LAND" and pilot.is_on_floor() and pilot.position.z>log.position.z+.12
  and pilot.position.distance_to(before_jump)<.025,"The south-bank log stops a grounded approach at its visible hull")
 pilot.request_action("jump")
 var highest=pilot.position.y
 for tick in 75:
  await physics_frame
  highest=maxf(highest,pilot.position.y)
 check(pilot.position.z<log.position.z-.15 and highest>log.position.y+.18,
  "A jump clears the log and reaches the pond side")

 controls.neutralize()
 pilot.reset_position(log.position+Vector3.UP*.57)
 await step(44)
 var at=pilot.global_position
 check(supported_by(log)
  and at.y>game.woodland.ground_height(at.x,at.z)+.10,"The log's visible top supports a landing")
 measurements["south_log"]={"ground_approach_z_m":before_jump.z,"jump_apex_m":highest,"supported_y_m":at.y}

func check_west_bank_features():
 var shelf=WoodlandWorld.WEST_SHELF_CENTER
 await check_bank_round_trip(1.0,Vector2(-3.75,shelf.y),Vector2.RIGHT,"West shelf route")
 controls.neutralize()
 pilot.reset_position(Vector3(shelf.x,.08,shelf.y))
 await step(55)
 check(pilot.mode=="WADE" and pilot.is_on_floor() and absf(pilot.position.y+WoodlandWorld.WEST_SHELF_DEPTH)<.015,
  "The shallow west shelf supports wading at its displayed water depth")

 var rock=game.woodland.get_node("BankBoulder")
 pilot.reset_position(Vector3(rock.position.x+.85,-.18,rock.position.z))
 await step(75)
 var start=pilot.position.x
 hold(Vector2.LEFT)
 await step(94)
 var stopped=pilot.position
 await step(24)
 check(pilot.mode=="SWIM" and pilot.is_on_wall() and stopped.x<start-.18
  and stopped.x>rock.position.x+.21 and pilot.position.distance_to(stopped)<.03,
  "The boulder blocks a direct swim approach without triggering a shore exit")
 hold(Vector2.UP)
 await step(86)
 var clear_side=pilot.position.z
 var exit_bank=await cross_bank(Vector2.LEFT,"LAND")
 check(clear_side<rock.position.z-.55 and pilot.mode=="LAND" and pilot.is_on_floor()
  and pilot.position.x<rock.position.x-.15 and exit_bank.max_y_step_m<.04,
  "Steering around the boulder reaches walkable shore without a jump in height")
 measurements["west_boulder"]={"blocked_x_m":stopped.x,"detour_z_m":clear_side,"detour_exit_x_m":pilot.position.x}

func check_wading_footfalls():
 var world=game.woodland as WoodlandWorld
 var shelf=WoodlandWorld.WEST_SHELF_CENTER
 var record=game.party.record_for(game)
 controls.neutralize()
 pilot.select_species(4)
 pilot.arrive_at_default_size(Vector3(shelf.x-.27,.08,shelf.y))
 await step(80)
 var still=pilot.mode=="WADE" and pilot.current_clip=="Living_Idle"
 var sequence=pilot.wade_step
 var initial_voice=world.next_pond_splash_voice
 await step(24)
 still=still and pilot.wade_step==sequence and world.next_pond_splash_voice==initial_voice

 var frames:Array[Dictionary]=[]
 var aligned_rings=0
 var loudest_tap=-INF
 var sounds_match=true
 hold(Vector2.RIGHT)
 for tick in 85:
  await physics_frame
  if pilot.wade_step==sequence:continue
  sequence=pilot.wade_step
  frames.append(game.party.lan._snapshot(record))
  var voice_index=posmod(world.next_pond_splash_voice-1,world.pond_splash_voices.size())
  var voice=world.pond_splash_voices[voice_index]
  sounds_match=sounds_match and voice.stream==WoodlandWorld.POND_PLIP and voice.playing
  loudest_tap=maxf(loudest_tap,voice.volume_db)
  for point in pilot.wade_footfalls:
   var local=world.to_local(point)
   var center=Vector2(local.x,local.z)
   var planted=pilot.foot_plant.limbs.any(func(limb):
    return limb.planted and Vector2(limb.anchor.x,limb.anchor.z).distance_to(Vector2(point.x,point.z))<.002)
   var ripple=world.pond_ripples.any(func(ring):
    return is_equal_approx(ring.strength,.25) and ring.center.distance_to(center)<.002)
   if planted and ripple:aligned_rings+=1
 check(frames.size()>=3 and aligned_rings>=4 and sounds_match and loudest_tap<=-16.0,
  "Wading plays quiet taps and makes ripples under the planted toes")

 controls.neutralize()
 await step(40)
 sequence=pilot.wade_step
 initial_voice=world.next_pond_splash_voice
 await step(35)
 check(still and pilot.wade_step==sequence and world.next_pond_splash_voice==initial_voice,
  "Standing in the shallows leaves the planted feet quiet")

 var remote_ok=false
 if frames.size()>=2:
  var remote=game.party.add_record(42,0,false)
  remote.slot.pilot.set_physics_process(false)
  var lan=game.party.lan
  initial_voice=world.next_pond_splash_voice
  var first=frames[0]
  var second=frames[1]
  first.key=remote.key
  second.key=remote.key
  lan._apply(remote,first,1.0/30.0)
  var no_past_step=world.next_pond_splash_voice==initial_voice
  lan._apply(remote,second,1.0/30.0)
  var new_voice=world.next_pond_splash_voice
  lan._apply(remote,second,1.0/30.0)
  remote_ok=(no_past_step and new_voice==(initial_voice+1)%WoodlandWorld.POND_SPLASH_VOICES
   and world.next_pond_splash_voice==new_voice)
  game.party.remove_record(remote.key)
 check(remote_ok,"LAN replicas play each new wading footfall once")
 var dry=world.lily_fly_pad.global_position+Vector3.UP*.01
 check(not world.wading_footfalls(PackedVector3Array([dry]),1.0),
  "A footfall on the dry top of the lily pad stays quiet")
 measurements["wading_footfalls"]={"beats":frames.size(),"aligned_toe_ripples":aligned_rings,
  "tap_volume_db":loudest_tap,"replica_once":remote_ok}

func supported_by(surface:MeshInstance3D)->bool:
 if not pilot.is_on_floor():return false
 var at=pilot.global_position
 var query=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.04,at-Vector3.UP*.20,1,[pilot.get_rid()])
 var hit=pilot.get_world_3d().direct_space_state.intersect_ray(query)
 return not hit.is_empty() and hit.collider.get_parent()==surface

func swim_to_ledge(size:float,center:Vector3):
 controls.neutralize()
 pilot._apply_size(size)
 pilot.reset_position(Vector3(center.x,-.15*size,center.z+.96))
 await step(24)
 hold(Vector2.UP,Vector2.UP)
 await step(185)

func jump_at_ledge()->float:
 pilot.request_action("jump")
 var apex=pilot.position.y
 for tick in 95:
  await physics_frame
  apex=maxf(apex,pilot.position.y)
  if pilot.jump_phase==FrogPilot.JumpPhase.LANDING or (tick>12 and pilot.mode=="SWIM"):break
 return apex

func check_woodland_ledge():
 var ledge=game.woodland.get_node("BankLedge") as MeshInstance3D
 var center=ledge.position
 var results={}
 for index in FrogPilot.SPECIES.size():
  pilot.select_species(index)
  var name=FrogPilot.SPECIES[index].name
  await swim_to_ledge(1.0,center)
  var wall_position=pilot.position
  await step(18)
  check(pilot.mode=="SWIM" and pilot.is_on_wall() and not pilot.is_on_floor()
   and pilot.position.y<0.0 and pilot.position.distance_to(wall_position)<.02,
   name+" cannot swim up the steep rock face")
  var apex=await jump_at_ledge()
  check(apex>.35 and pilot.mode=="LAND" and pilot.jump_phase==FrogPilot.JumpPhase.LANDING
   and supported_by(ledge),name+" jumps from the water and lands on the visible ledge")
  results[FrogPilot.SPECIES[index].file]={"approach_y_m":wall_position.y,"jump_apex_m":apex,"landing_y_m":pilot.position.y}

 await step(83)
 check(pilot.mode=="LAND" and pilot.is_on_floor() and not supported_by(ledge) and pilot.position.z<center.z-.52,
  "Continuing forward from the ledge reaches dry ground on the upper bank")

 await swim_to_ledge(.5,center)
 var apex=await jump_at_ledge()
 await step(16)
 check(pilot.mode=="LAND" and supported_by(ledge),"A half-size frog can also land on the ledge")
 results["half_size"]={"jump_apex_m":apex,"landing_y_m":pilot.position.y}
 var back_to_water=await cross_bank(Vector2.DOWN,"SWIM")
 check(pilot.mode=="SWIM" and pilot.current_clip=="Water_Entry" and pilot.position.z>center.z+.35,
  "Walking off the pond side of the ledge returns to swimming")

 await swim_to_ledge(2.0,center)
 var large_apex=await jump_at_ledge()
 check(large_apex>.70 and pilot.mode=="LAND" and pilot.is_on_floor() and pilot.position.z<center.z,
  "A double-size frog can jump past the steep face onto the upper bank")

 await swim_to_ledge(.25,center)
 var small_apex=await jump_at_ledge()
 await step(28)
 check(small_apex>.06 and small_apex<.20 and pilot.mode=="SWIM" and pilot.position.z>center.z+.43,
  "A quarter-size jump falls back into the pond below the ledge")
 hold(Vector2.RIGHT)
 await step(410)
 var detour_x=pilot.position.x
 var exit_bank=await cross_bank(Vector2.UP,"LAND")
 check(detour_x>center.x+.75 and exit_bank.modes==["SWIM","WADE","LAND"]
  and exit_bank.grounded_wade and pilot.is_on_floor(),
  "A quarter-size frog can swim around the ledge and wade out on the gentler bank")
 results["double_size_apex_m"]=large_apex
 results["quarter_size"]={"jump_apex_m":small_apex,"detour_x_m":detour_x,"exit":exit_bank}
 measurements["northwest_ledge"]=results

func check_shallow_shelf():
 var shelf=StaticBody3D.new()
 shelf.position=Vector3(0,-.11,0)
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(1.25,.12,1.25)
 collision.shape=box
 shelf.add_child(collision)
 game.add_child(shelf)
 controls.neutralize()
 pilot.reset_position(Vector3(0,0,0))
 await step(50)
 check(pilot.mode=="WADE" and pilot.is_on_floor() and pilot.current_clip=="Living_Idle"
  and game.hud.state_label.text.begins_with("Wading"),"A shallow submerged shelf supports wading and a grounded idle")
 game.rides.request("CAR")
 check(not game.rides.active() and "dry ground" in game.rides.last_notice,
  "The car cannot spawn on the submerged shelf")
 game.remove_child(shelf)
 shelf.queue_free()

func set_camera_depth(camera:ExplorerCamera,eye_height:float,ticks:int):
 camera.global_position=Vector3(0,eye_height,0)
 for tick in ticks:camera._update_waterline(1.0/60.0)

func wait_for_ambience_update():
 # The ambience reads the primary camera during _process, after the process_frame signal.
 await process_frame
 await process_frame

func check_waterline():
 var primary:ExplorerCamera=game.camera_rig
 primary.set_process(false)
 set_camera_depth(primary,.08,20)
 var dry_fog=primary.environment.fog_density
 var dry_sky := primary.environment.fog_sky_affect
 var dry_aerial := primary.environment.fog_aerial_perspective
 var dry_scatter := primary.environment.fog_sun_scatter
 set_camera_depth(primary,-.32,1)
 var first_fog=primary.environment.fog_density
 check(first_fog>dry_fog and first_fog<dry_fog+.025,"Crossing below the surface starts a gradual fog transition")
 set_camera_depth(primary,-.08,20)
 var middle_fog=primary.environment.fog_density
 check(absf(primary.water_blend-.5)<.001 and absf(middle_fog-lerpf(dry_fog,ExplorerCamera.WATER_FOG_DENSITY,.5))<.001,
  "The camera has an intermediate fog density halfway through the surface layer")
 set_camera_depth(primary,-.32,20)
 var underwater_fog=primary.environment.fog_density
 check(is_equal_approx(primary.environment.fog_sky_affect,1.0),"Underwater fog obscures the sky")
 check(dry_aerial>0.0 and dry_scatter>0.0 and is_zero_approx(primary.environment.fog_aerial_perspective)
  and is_zero_approx(primary.environment.fog_sun_scatter),
  "Sky-colored haze and sunlight scattering fade out below the surface")
 set_camera_depth(primary,.08,1)
 check(is_equal_approx(underwater_fog,ExplorerCamera.WATER_FOG_DENSITY)
  and primary.environment.fog_density>dry_fog and primary.environment.fog_density<underwater_fog
  and primary.environment.fog_aerial_perspective>0.0 and primary.environment.fog_aerial_perspective<dry_aerial
  and primary.environment.fog_sun_scatter>0.0 and primary.environment.fog_sun_scatter<dry_scatter,
  "Surfacing fades back from the full underwater fog")

 pilot.position=Vector3(0,-.60,0)
 pilot.velocity=Vector3.ZERO
 primary.view_mode=2
 primary.initialized=false
 for tick in 20:primary._process(1.0/60.0)
 check(primary.global_position.y<-.16 and is_equal_approx(primary.water_blend,1.0),
  "The first-person camera sees underwater fog while its eyes are submerged")
 primary.view_mode=0
 primary.initialized=false
 for tick in 20:primary._process(1.0/60.0)
 check(primary.global_position.y>0.0 and is_zero_approx(primary.water_blend),
  "An overhead camera stays clear over the same submerged frog")
 measurements["waterline_fog"]={"dry":dry_fog,"first_submerged_tick":first_fog,"half_depth":middle_fog,"fully_submerged":underwater_fog}

 pilot.reset_position()
 if game.party.local_records()[0].device<0:game.party.join_local(41)
 game.party.join_local(42)
 var locals=game.party.local_records()
 if locals.size()!=2:
  check(false,"A second local view joins for the waterline checks")
  primary.set_process(true)
  return
 var second:ExplorerCamera=locals[1].slot.camera_rig
 primary.set_process(false)
 second.set_process(false)
 set_camera_depth(primary,.08,20)
 set_camera_depth(second,-.32,20)
 await wait_for_ambience_update()
 check(primary.environment!=second.environment and primary.environment!=game.woodland.environment
  and is_zero_approx(primary.water_blend) and is_equal_approx(second.water_blend,1.0)
  and is_equal_approx(game.woodland.environment.fog_density,dry_fog)
  and is_equal_approx(primary.environment.fog_sky_affect,dry_sky)
  and is_equal_approx(primary.environment.fog_aerial_perspective,dry_aerial)
  and is_zero_approx(second.environment.fog_aerial_perspective)
  and is_equal_approx(second.environment.fog_sky_affect,1.0)
  and is_equal_approx(game.woodland.environment.fog_sky_affect,dry_sky),
  "Each split-screen camera applies its own underwater fog to the sky")

 var bus=AudioServer.get_bus_index(game.POND_AMBIENCE_BUS)
 var filter:AudioEffectLowPassFilter=game.ambience_filter
 check(bus>0 and game.ambience.bus==game.POND_AMBIENCE_BUS and filter!=null,
  "The pond ambience loads its dedicated low-pass bus from the installed project")
 if filter:
  check(not AudioServer.is_bus_effect_enabled(bus,0) and is_equal_approx(game.ambience.volume_db,game.AMBIENCE_DRY_DB),
   "Submerging Player 2 does not muffle the shared sound while Player 1 is above water")
  set_camera_depth(primary,-.08,20)
  await wait_for_ambience_update()
  var middle_cutoff=filter.cutoff_hz
  check(AudioServer.is_bus_effect_enabled(bus,0) and middle_cutoff>game.AMBIENCE_WET_CUTOFF
   and middle_cutoff<game.AMBIENCE_DRY_CUTOFF and is_equal_approx(game.ambience.volume_db,-22.0),
   "The pond ambience is partly filtered at intermediate camera depth")
  set_camera_depth(primary,-.32,20)
  await wait_for_ambience_update()
  check(is_equal_approx(filter.cutoff_hz,game.AMBIENCE_WET_CUTOFF)
   and is_equal_approx(game.ambience.volume_db,game.AMBIENCE_WET_DB),
   "Player 1's fully submerged camera uses the quieter underwater mix")
  measurements["pond_audio"]={"half_depth_cutoff_hz":middle_cutoff,"submerged_cutoff_hz":filter.cutoff_hz,
   "submerged_volume_db":game.ambience.volume_db}
  set_camera_depth(primary,.08,1)
  await wait_for_ambience_update()
  check(game.ambience.volume_db>game.AMBIENCE_WET_DB and game.ambience.volume_db<game.AMBIENCE_DRY_DB
   and AudioServer.is_bus_effect_enabled(bus,0),"The sound starts to clear gradually as Player 1 surfaces")
  set_camera_depth(primary,.08,20)
  await wait_for_ambience_update()
  check(is_equal_approx(game.ambience.volume_db,game.AMBIENCE_DRY_DB) and not AudioServer.is_bus_effect_enabled(bus,0),
   "Above water, the pond loop returns to its dry level and bypasses the filter")
  set_camera_depth(primary,-.32,20)
  await wait_for_ambience_update()

 var dry=ExplorerActivityWorld.new()
 game.add_child(dry)
 dry.activate()
 primary.woodland=dry
 primary._update_waterline(1.0/60.0)
 game.set_pond_ambience(false)
 check(is_zero_approx(primary.water_blend) and is_equal_approx(primary.environment.fog_density,dry.dry_fog_density)
  and (not filter or not AudioServer.is_bus_effect_enabled(bus,0)) and not game.pond_ambience_active,
  "Switching to a dry world clears the previous pond's fog and audio filter")
 primary.woodland=game.woodland
 set_camera_depth(primary,.08,20)
 game.set_pond_ambience(true)
 game.remove_child(dry)
 dry.queue_free()
 game.party.remove_record(locals[1].key)

func check_obstruction():
 await enter()
 var wall=StaticBody3D.new()
 wall.position=pilot.position+Vector3(0.0,0.0,-.65)
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(3,3,.10)
 collision.shape=box
 wall.add_child(collision)
 game.add_child(wall)
 await step(3)
 hold(Vector2.UP)
 await step(85)
 var stopped=pilot.position
 await step(24)
 check(pilot.is_on_wall() and stopped.z<-.35 and pilot.position.distance_to(stopped)<.005 and in_glide(),
  "Held input against an obstacle stops the strokes when the frog stops moving")
 game.remove_child(wall)
 wall.queue_free()
 var phase=pilot.swim_phase
 await step(20)
 check(pilot.swim_phase-phase>.15 and pilot.position.z<stopped.z-.10,"Strokes resume when the obstacle clears")

func check_replica():
 await enter()
 pilot.position.y=-.45
 pilot._sample_swim(.97)
 pilot.request_action("jump")
 var lan=game.party.lan
 var local=game.party.record_for(game)
 var remote=game.party.add_record(42,0,false)
 var replica=remote.slot.pilot
 replica.set_physics_process(false)
 remote.needs_warp=true
 pilot.swim_kick_power=.65
 var first=lan._snapshot(local)
 lan._apply(remote,first,1.0/60.0)
 check(first.clip_rate==0.0 and is_equal_approx(float(first.swim_phase),.97)
  and is_equal_approx(float(replica.swim_phase),.97) and is_equal_approx(replica.swim_kick_power,.65),
  "LAN snapshots preserve the authoritative swim phase and power")
 check(replica.swim_jump_pending,"The LAN replica receives the pending swim jump state")
 pilot.request_action("jump")
 pilot._sample_swim(1.64)
 var second=lan._snapshot(local)
 lan._apply(remote,second,1.0/60.0)
 check(replica.swim_phase>1.0 and replica.swim_phase<1.64,
  "A LAN replica advances across the stroke seam even after a skipped update")
 check(not replica.swim_jump_pending,"The LAN replica clears the pending state on cancellation")
 pilot._sample_swim(1.0+FrogPilot.SWIM_GLIDE_PHASE)
 pilot.swim_kick_power=0.0
 var glide=lan._snapshot(local)
 for tick in 60:
  lan._apply(remote,glide,1.0/60.0)
  await process_frame
 var time=replica.player.current_animation_position
 await step(18)
 check(absf(time/replica.player.current_animation_length-FrogPilot.SWIM_GLIDE_PHASE)<.001
  and absf(replica.player.current_animation_position-time)<.001 and is_zero_approx(replica.swim_kick_power),
  "An unpowered replica settles and holds the same extended pose")
 var previous_character: int=pilot.character_index()
 for index in FrogPilot.Wildlife.ROSTER.size():
  if FrogPilot.Wildlife.ROSTER[index].id==&"Duck":
   pilot.select_character(FrogPilot.SPECIES.size()+index)
   break
 pilot.swim_dabble=.92
 remote.needs_warp=true
 lan._apply(remote,lan._snapshot(local),1.0/60.0)
 check(replica.character_index()==pilot.character_index() and replica.animal_avatar.surface_swimmer()
  and is_equal_approx(replica.swim_dabble,.92),"A LAN replica receives the mallard's dabbling pose")
 pilot.swim_dabble=0.0
 var upright=lan._snapshot(local)
 for tick in 30:lan._apply(remote,upright,1.0/60.0)
 check(not upright.has("swim_dabble") and replica.swim_dabble<.005,"The LAN mallard settles upright when the input ends")
 pilot.select_character(previous_character)
 game.party.remove_record(remote.key)

func read_ros_depth()->float:
 # Capture the actual published state without touching the installed bridge's ports.
 var receiver=PacketPeerUDP.new()
 if receiver.bind(0,"127.0.0.1")!=OK:return INF
 var endpoint=ExplorerRosLink.new()
 endpoint.input=controls
 endpoint.transmit.set_dest_address("127.0.0.1",receiver.get_local_port())
 endpoint.publish(.05,pilot,game.camera_rig,game.clock)
 for i in 12:
  if receiver.get_available_packet_count()>0:break
  await process_frame
 var packet=JSON.parse_string(receiver.get_packet().get_string_from_utf8()) if receiver.get_available_packet_count()>0 else null
 endpoint.free()
 receiver.close()
 return float(packet.get("depth",INF)) if packet is Dictionary else INF

func check_water_elevation():
 var world=game.woodland as WoodlandWorld
 var original=world.position
 var surface=4.75
 world.position=original+Vector3.UP*surface
 controls.neutralize()
 pilot._apply_size(1.0)
 pilot.reset_position(Vector3(0,surface-.18,0))
 await step(80)
 var float_y=pilot.position.y
 check(is_equal_approx(world.water_level_at(0,0),surface) and pilot.mode=="SWIM"
  and absf(float_y-(surface-.08))<.015 and in_glide(),
  "The frog floats below the raised pond surface")
 var displayed=game.hud.state_label.text
 var expected_depth=surface-float_y
 var ros_depth=await read_ros_depth()
 check(displayed.contains("%.2f m deep"%expected_depth) and absf(ros_depth-expected_depth)<.004,
  "The HUD and published ROS state agree on the raised pond depth")

 hold(Vector2.ZERO,Vector2.DOWN)
 await step(42)
 var dived=pilot.position.y
 check(dived<float_y-.23 and pilot.mode=="SWIM","Dive input increases depth in the raised pond")
 hold(Vector2.ZERO,Vector2.UP)
 await step(120)
 check(absf(pilot.position.y-(surface-.06))<.015 and in_glide(),
  "Held rise brakes just below the raised surface")

 hold(Vector2.ZERO,Vector2.DOWN)
 await step(39)
 var jump_start=pilot.position.y
 controls.neutralize()
 pilot.request_action("jump")
 var queued=pilot.swim_jump_pending
 var launch_height=jump_start
 for tick in 170:
  await physics_frame
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT:
   launch_height=pilot.position.y
   break
 check(queued and pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT and launch_height>jump_start+.15
  and launch_height>=surface-.092 and launch_height<=surface-.055,
  "A queued dive jump launches at the raised waterline")
 var apex=pilot.position.y
 for tick in 110:
  await physics_frame
  apex=maxf(apex,pilot.position.y)
  if pilot.mode=="SWIM" and not pilot.swim_jump_pending:break
 check(apex>surface+.35 and pilot.mode=="SWIM","A raised-pond leap clears the surface and returns to swimming")

 var camera=game.camera_rig
 camera.set_process(false)
 set_camera_depth(camera,surface-.32,20)
 await step(3)
 var wet_blend=camera.water_blend
 var wet_audio=game.ambience_water_blend
 set_camera_depth(camera,surface+.08,20)
 await step(3)
 check(is_equal_approx(wet_blend,1.0) and is_equal_approx(wet_audio,1.0)
  and is_zero_approx(camera.water_blend) and is_zero_approx(game.ambience_water_blend),
  "The raised pond triggers fog and muffles the ambience only below its surface")
 camera.set_process(true)
 camera.initialized=false

 world.position=original+Vector3.DOWN*3.0
 await step(6)
 pilot.reset_position(world.to_global(world.spawn_point))
 await step(45)
 var dry_y=pilot.position.y
 var dry_grounded=pilot.is_on_floor()
 var dry_mode=pilot.mode
 var dry_depth=await read_ros_depth()
 check(dry_mode=="LAND" and dry_grounded and dry_y<-2 and is_zero_approx(dry_depth),
  "Dry ground below zero elevation reports zero swim depth")
 pilot.reset_position(Vector3(0,-3.18,0))
 await step(75)
 var lowered=pilot.position.y
 check(pilot.mode=="SWIM" and absf(lowered+3.08)<.015 and in_glide(),
  "The frog also floats at the local surface of a pond below zero elevation")

 measurements["water_elevation"]={"raised_surface_m":surface,"raised_float_y_m":float_y,
  "raised_dive_y_m":dived,"raised_launch_y_m":launch_height,"raised_apex_y_m":apex,
  "raised_ros_depth_m":ros_depth,"raised_hud_state":displayed,"wet_camera_blend":wet_blend,
  "dry_below_zero_ros_depth_m":dry_depth,"dry_y_m":dry_y,"dry_mode":dry_mode,"dry_grounded":dry_grounded,
  "lowered_surface_m":-3.0,"lowered_float_y_m":lowered}
 world.position=original
 pilot.reset_position()
 await step(8)

func check_pond_ripples():
 var world=game.woodland as WoodlandWorld
 pilot.select_species(4)
 await enter()
 await step(80)
 check(world.pond_ripples.is_empty() and world.pond_spray.visible_instance_count==0,
  "A frog floating still leaves the pond surface calm")
 hold(Vector2.UP)
 for tick in 100:
  await physics_frame
  if not world.pond_ripples.is_empty():break
 var kick_phase=clip_phase()
 var full_rings=world.pond_ripples.duplicate(true)
 var toe_error=INF
 var full_strength=0.0
 var both_behind=false
 if full_rings.size()==2:
  toe_error=0.0
  both_behind=true
  for index in 2:
   var toe=world.to_local(pilot.swim_wake_feet()[index])
   var center:Vector2=full_rings[index].center
   toe_error=maxf(toe_error,center.distance_to(Vector2(toe.x,toe.z)))
   var offset=world.to_global(Vector3(center.x,0,center.y))-pilot.global_position
   both_behind=both_behind and offset.dot(pilot.forward())<-.05
  full_strength=full_rings[0].strength
 check(full_rings.size()==2 and both_behind and toe_error<.075 and full_strength>.38
  and absf(kick_phase-WoodlandWorld.POND_SWIM_KICK_PHASE)<.04,
  "A powered surface kick sends paired ripples from the hind-toe sweep")

 for tick in 60:
  await physics_frame
  if clip_phase()>.94:break
 var release_phase=pilot.swim_phase
 hold(Vector2.ZERO)
 await step(25)
 var crossed_kick=floori(pilot.swim_phase-WoodlandWorld.POND_SWIM_KICK_PHASE)>floori(release_phase-WoodlandWorld.POND_SWIM_KICK_PHASE)
 var trail_only=world.pond_ripples.size()==2 and world.pond_ripples.front().age>.60
 await step(72)
 check(crossed_kick and trail_only and world.pond_ripples.is_empty(),
  "Coasting through the kick phase keeps the old wake fading without another pulse")

 await enter()
 hold(Vector2.UP*.35)
 for tick in 180:
  await physics_frame
  if not world.pond_ripples.is_empty():break
 var partial_strength=world.pond_ripples.front().strength if world.pond_ripples.size()==2 else 0.0
 check(partial_strength>.18 and partial_strength<full_strength-.075,
  "Partial-stick swimming produces a weaker pair of kick ripples")
 measurements["swim_wake"]={"kick_phase":kick_phase,"full_strength":full_strength,
  "partial_strength":partial_strength,"maximum_toe_offset_m":toe_error,"glide_left_trail_only":trail_only}

 hold(Vector2.ZERO,Vector2.DOWN)
 await step(82)
 hold(Vector2.RIGHT,Vector2.DOWN*.35)
 await step(44)
 check(pilot.mode=="SWIM" and pilot.position.y<-.30 and world.pond_ripples.is_empty() and world.pond_spray.visible_instance_count==0,
  "Swimming at depth leaves no surface trail or spray")

 await enter()
 var splash_voice=world.pond_splash_voices[world.next_pond_splash_voice]
 pilot.request_action("jump")
 var impact:Dictionary={}
 for tick in 115:
  await physics_frame
  if world.pond_ripples.is_empty():continue
  impact=world.pond_ripples.front()
  break
 var count=world.pond_material.get_shader_parameter("pond_ripple_count")
 var splash_drops=world.pond_spray.visible_instance_count
 var splash_volume=splash_voice.volume_db
 var splash_started=splash_voice.playing
 var sound_position=Vector2(splash_voice.position.x,splash_voice.position.z)
 var height_gain=0.0
 var outward_travel=0.0
 var first=Vector4.ZERO
 var expanded=Vector4.ZERO
 if count==1:
  first=world.pond_material.get_shader_parameter("pond_ripples")[0]
  var first_drop:Vector3=world.pond_droplets.front().position if splash_drops>0 else Vector3.ZERO
  await step(6)
  if splash_drops>0 and not world.pond_droplets.is_empty():
   var moved:Vector3=world.pond_droplets.front().position-first_drop
   height_gain=moved.y
   outward_travel=Vector2(moved.x,moved.z).length()
  await step(20)
  expanded=world.pond_material.get_shader_parameter("pond_ripples")[0]
 check(not impact.is_empty() and impact.strength>.84 and is_equal_approx(impact.strength,first.w)
  and expanded.z>first.z+.15 and expanded.w<first.w,
  "A frog reentering the pond sends an expanding, fading ring through the water material")
 check(splash_drops>=10 and height_gain>.06 and outward_travel>.035,
  "A swimming jump sends droplets rising and spreading from the point of entry")
 check(not impact.is_empty() and splash_started and splash_voice.stream==WoodlandWorld.POND_SPLASH
  and splash_volume>-4.0 and sound_position.distance_to(impact.center)<.002
  and splash_voice.bus==game.POND_AMBIENCE_BUS and splash_voice.max_distance>0.0,
  "A strong splash plays at the point of entry through the pond audio bus")
 await step(80)
 check(world.pond_ripples.is_empty() and world.pond_material.get_shader_parameter("pond_ripple_count")==0,
  "The water material clears the ripple after it fades")
 check(world.pond_spray.visible_instance_count==0 and world.pond_droplets.is_empty(),
  "The splash mesh clears after every droplet returns to the pond")
 measurements["pond_ripples"]={"initial_radius_m":first.z,"later_radius_m":expanded.z,
  "initial_strength":first.w,"later_strength":expanded.w,"splash_droplets":splash_drops,
  "droplet_rise_m":height_gain,"droplet_outward_travel_m":outward_travel,
  "splash_sample":splash_voice.stream.resource_path.get_file() if splash_voice.stream else "",
  "splash_volume_db":splash_volume,"splash_position_m":splash_voice.position}
 var first_voice=world.next_pond_splash_voice
 for i in 9:
  world._emit_pond_splash(Vector3((i-4)*.1,0,0),1.0,1.0)
 await step(2)
 var peak_spray=world.pond_spray.visible_instance_count
 await step(42)
 check(peak_spray==WoodlandWorld.POND_DROPLET_LIMIT and world.pond_spray.visible_instance_count==0,
  "Overlapping splashes share a bounded spray mesh and clear after landing")
 check(world.pond_splash_voices.size()==WoodlandWorld.POND_SPLASH_VOICES
  and world.next_pond_splash_voice==(first_voice+9)%WoodlandWorld.POND_SPLASH_VOICES,
  "Overlapping splashes reuse a fixed number of positional audio players")
 measurements["pond_ripples"]["peak_visible_droplets"]=peak_spray

func check_lily_pad_landing():
 var world=game.woodland as WoodlandWorld
 var leaf=world.lily_fly_pad
 var center=leaf.global_position
 var surface=center.y+leaf.get_aabb().end.y
 var water=world.water_level_at(center.x,center.z)
 var lake_side=Vector2(-center.x,-center.z).normalized()
 var outward=Vector3(lake_side.x,0,lake_side.y)
 var near_edge=center+outward*.23
 var hit=world.ground_hit(near_edge+Vector3.UP*.20,water-.05,1,[pilot.get_rid()])
 check(not hit.is_empty() and hit.collider.get_parent()==leaf and hit.normal.y>.99
  and absf(hit.position.y-surface)<.002 and surface>water,
  "The western lily pad has a walkable top above the pond")

 controls.neutralize()
 pilot.select_species(4)
 var start=center+outward*.71
 start.y=water-.20
 pilot.arrive_at_default_size(start)
 pilot.heading=atan2(-outward.x,-outward.z)
 await step(75)
 var was_swimming=in_glide()
 controls.pending.append("jump")
 var launched=false
 var apex=pilot.position.y
 for tick in 65:
  await physics_frame
  launched=launched or pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT
  apex=maxf(apex,pilot.position.y)
  if launched and pilot.is_on_floor():break
 var touchdown=pilot.position
 check(was_swimming and launched and apex>surface+.25 and supported_by(leaf),
  "A surface jump from nearby water lands on the western lily pad")

 var pad_sprayed=false
 for tick in 42:
  await physics_frame
  pad_sprayed=pad_sprayed or world.pond_spray.visible_instance_count>0
 var settled=pilot.position
 check(not pad_sprayed and world.pond_ripples.any(func(ring):return is_equal_approx(ring.strength,.52)),
  "Landing on the lily pad makes a ring without water droplets")
 check(pilot.mode=="LAND" and pilot.is_on_floor() and absf(settled.y-surface)<.006
  and Vector2(settled.x-center.x,settled.z-center.z).length()<.24 and pilot.current_clip=="Living_Idle",
  "The frog settles into its idle pose on the leaf")
 hold(lake_side)
 var plip_voice=world.pond_splash_voices[world.next_pond_splash_voice]
 var plip_started=false
 var step_drops=0
 var step_ripple_strength=0.0
 var step_ripple_scale=0.0
 for tick in 100:
  await physics_frame
  if step_drops==0 and world.pond_spray.visible_instance_count>0:
   step_drops=world.pond_spray.visible_instance_count
   step_ripple_strength=world.pond_ripples.back().strength
   step_ripple_scale=world.pond_ripples.back().scale
   plip_started=plip_voice.playing
  if pilot.mode=="SWIM":break
 check(step_drops>=4 and step_drops<=7 and step_ripple_strength>.38 and step_ripple_strength<.64 and step_ripple_scale<.95,
  "Stepping off the pad sends fewer droplets and a smaller ring than a jump")
 check(plip_started and plip_voice.stream==WoodlandWorld.POND_PLIP and plip_voice.volume_db<-8.0 and plip_voice.pitch_scale>1.0,
  "Stepping off the pad plays the quieter, higher-pitched plip")
 var water_entry=pilot.mode=="SWIM" and pilot.current_clip=="Water_Entry"
 hold(Vector2.ZERO)
 var entry_depth=water-pilot.position.y
 var peak_depth=entry_depth
 var touched_bed=false
 for tick in 100:
  await physics_frame
  peak_depth=maxf(peak_depth,water-pilot.position.y)
  touched_bed=touched_bed or pilot.is_on_floor()
 var recovery_depth=water-pilot.position.y
 check(water_entry and in_glide() and not touched_bed and peak_depth>entry_depth
  and peak_depth<.30 and recovery_depth<.16,
  "Stepping off the leaf produces a shallow dip and a return to gliding")
 measurements["lily_pad_landing"]={"leaf_top_m":surface,"jump_apex_m":apex,
  "touchdown_m":touchdown,"settled_m":settled,"departure_m":pilot.position,
  "departure_entry_depth_m":entry_depth,"departure_peak_depth_m":peak_depth,
  "departure_depth_after_100_ticks_m":recovery_depth,"departure_touched_bed":touched_bed,
  "departure_splash_droplets":step_drops,"departure_ripple_strength":step_ripple_strength,
  "departure_ripple_scale":step_ripple_scale,"departure_sound_db":plip_voice.volume_db,
  "departure_sound_sample":plip_voice.stream.resource_path.get_file() if plip_voice.stream else ""}

func check_lily_pad_fly():
 var world=game.woodland as WoodlandWorld
 var node=world.get_node_or_null("LilyPadFly") as Node3D
 var fly_index=-1
 for index in world.flies.size():
  if world.flies[index].node==node:fly_index=index;break
 check(world.lily_fly_pad!=null and fly_index>=0,"A real western lily pad has a fly that can land on it")
 if world.lily_fly_pad==null or fly_index<0:return
 var fly=world.flies[fly_index]
 var landing:Vector3=fly.landing
 var leaf=world.lily_fly_pad
 var leaf_top=leaf.position.y+leaf.get_aabb().end.y
 var cycle_start=world.elapsed-fposmod(world.elapsed+float(fly.phase),WoodlandWorld.LILY_FLY_CYCLE)
 var touchdown=cycle_start+WoodlandWorld.LILY_FLY_CYCLE
 var last=Vector3.ZERO
 var largest_step=0.0
 var lower_limit=INF
 for tick in 33:
  world.draw_flies(touchdown-.48+tick/60.0)
  if tick>0:largest_step=maxf(largest_step,node.position.distance_to(last))
  last=node.position
  lower_limit=minf(lower_limit,node.position.y)
 var resting=node.position
 world.draw_flies(touchdown+.60)
 var held=node.position.is_equal_approx(resting)
 var folded=absf(fly.left_wing.rotation.y)>.40 and absf(fly.right_wing.rotation.y)>.40 and absf(fly.left_wing.rotation.z)<.001
 check(held and folded and resting.distance_to(landing)<.001 and absf(resting.y-leaf_top-.009)<.001
  and lower_limit>=leaf_top and largest_step<.040,"The fly settles onto the leaf smoothly and holds its wings folded")

 var takeoff=touchdown+WoodlandWorld.LILY_FLY_REST
 world.draw_flies(takeoff+WoodlandWorld.LILY_FLY_TRANSITION+.04)
 var rise=node.position.y-resting.y
 var airborne=rise>.10 and absf(fly.left_wing.rotation.y)<.001
 check(airborne,"The lily-pad fly leaves the leaf and resumes its flight pose")
 world.draw_flies(world.elapsed)

 controls.neutralize()
 pilot.select_species(4)
 var lake_side=Vector2(-landing.x,-landing.z).normalized()
 var start=leaf.position+Vector3(lake_side.x,0,lake_side.y)*.72
 var bed=world.ground_height(start.x,start.z)
 start.y=maxf(bed+.035,world.water_level_at(start.x,start.z)-.21)
 pilot.arrive_at_default_size(start)
 pilot.heading=atan2(-lake_side.x,-lake_side.y)
 await step(100)
 var was_swimming=pilot.mode=="SWIM"
 var previous_elapsed=world.elapsed
 world.elapsed=previous_elapsed-fposmod(previous_elapsed+float(fly.phase),WoodlandWorld.LILY_FLY_CYCLE)+WoodlandWorld.LILY_FLY_CYCLE+.15
 var rest_time=world.elapsed
 world.draw_flies(rest_time)
 await step(3)
 var target_in_range=pilot.fly_target()==fly_index and game.marker.visible
 var tongue_distance=pilot._tongue_origin().distance_to(node.global_position)
 var previous_score=pilot.flies_caught
 controls.pending.append("catch_fly")
 await step(40)
 var caught=pilot.flies_caught==previous_score+1 and fly.respawn>0.0 and not node.visible
 check(was_swimming and target_in_range and caught and pilot.mode=="SWIM",
  "The frog can catch the resting lily-pad fly from the water")
 measurements["lily_pad_fly"]={"leaf_top_m":leaf_top,"resting_position_m":resting,"landing_step_max_m":largest_step,
  "takeoff_rise_m":rise,"swimming":was_swimming,"mouth_to_fly_m":tongue_distance,"selected":target_in_range,"caught":caught}
 world.elapsed=previous_elapsed+world.elapsed-rest_time
 world.draw_flies(world.elapsed)

func run():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 pilot=game.pilot
 controls=game.controls
 controls.hardware_enabled=false
 controls.keyboard_enabled=false
 game.camera_rig.view_mode=0
 await check_roster()
 await check_coast()
 await check_stroke_finish()
 await check_depth_and_strafe()
 await check_surface_control()
 await check_swim_pitch()
 await check_depth_stop()
 await check_water_jumps()
 await check_blocked_water_jump()
 await check_banks()
 await check_woodland_log()
 await check_west_bank_features()
 await check_wading_footfalls()
 await check_woodland_ledge()
 await check_obstruction()
 await check_replica()
 await check_shallow_shelf()
 await check_waterline()
 await check_water_elevation()
 await check_pond_ripples()
 await check_lily_pad_landing()
 await check_lily_pad_fly()
 controls.neutralize()
 var report={"checks":checks,"failures":failures,"measurements":measurements,
  "scope":"Windows headless physics and injected input in Woodland Pond"}
 var file=FileAccess.open("res://../state/swim_smoke.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(report,"\t")+"\n")
 file.close()
 print("SWIM_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
