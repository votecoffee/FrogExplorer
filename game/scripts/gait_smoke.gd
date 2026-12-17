extends SceneTree

const CLIPS=["Slow_Walk","Turn_Left","Turn_Right","Big_Jump"]
const LEGACY_MARKERS=["DEF-f_toe.L","DEF-f_toe.R","DEF-r_toe.L","DEF-r_toe.R"]
const ORIGINAL_MARKERS=["Digit_hand_3.L","Digit_hand_3.R","Digit_foot_3.L","Digit_foot_3.R"]
const SAMPLE_HZ=90
var game:Node3D
var pilot:FrogPilot
var controls:ExplorerControls
var checks=[]
var failures=[]
var measurements={}
var contact_errors:Array[float]=[]
var contact_counts:Dictionary={}
var min_toe_gap=INF
var min_planted_feet=4

func _initialize():
 run.call_deferred()

func check(ok:bool,label:String):
 checks.append({"test":label,"passed":ok})
 if not ok:failures.append(label)
 print(("PASS " if ok else "FAIL ")+label)

func step(ticks:int):
 for i in range(ticks):await physics_frame

func hold(move:Vector2):
 controls.remote_move=move
 controls.remote_until=Time.get_ticks_msec()/1000.0+10

func median(values:Array[float])->float:
 values.sort()
 var middle=values.size()>>1
 return values[middle] if values.size()%2 else (values[middle-1]+values[middle])*.5

func sample_clip(clip:String,bones:Array[int])->Dictionary:
 var length=pilot.player.get_animation(clip).length
 var count=ceili(length*SAMPLE_HZ)
 var tracks=[]
 for i in bones.size():tracks.append([])
 pilot.player.play(clip,0.0)
 for frame in range(count):
  pilot.player.seek(frame*length/count,true,true)
  for i in bones.size():
   var pose=pilot.skeleton.get_bone_global_pose(bones[i])
   tracks[i].append(pilot.to_local(pilot.skeleton.to_global(pose.origin)))
 return {"duration_s":length,"dt":length/count,"tracks":tracks}

func walking_stroke(track:Array,dt:float)->Dictionary:
 var low=INF;var high=-INF
 for p in track:
  low=minf(low,p.y);high=maxf(high,p.y)
 var cutoff=low+maxf(.006,(high-low)*.30)
 var run=0;var best=0;var end=0
 for i in range(2*track.size()):
  var a=track[i%track.size()]
  var b=track[(i+1)%track.size()]
  if (a.y+b.y)*.5<=cutoff and a.z-b.z>.015*dt:
   run+=1
   if run>best and run<=track.size():best=run;end=i+1
  else:run=0
 if best==0:return {}
 var speeds:Array[float]=[]
 for i in range(end-best,end):
  speeds.append((track[i%track.size()].z-track[(i+1)%track.size()].z)/dt)
 return {"start_s":(end-best)%track.size()*dt,"duration_s":best*dt,
  "rearward_m":track[(end-best)%track.size()].z-track[end%track.size()].z,"median_speed_mps":median(speeds)}

func measure(species:int):
 pilot.select_species(species)
 pilot.visual_root.basis=Basis.IDENTITY
 var id=FrogPilot.SPECIES[species].file
 var names=ORIGINAL_MARKERS if id=="red_eye_original" else LEGACY_MARKERS
 var bones:Array[int]=[]
 for name in names:bones.append(pilot.skeleton.find_bone(name))
 var found=bones.all(func(bone):return bone>=0)
 check(found,id+" has the expected forefoot and hindfoot markers")
 if not found:return
 var measured={}
 for clip in CLIPS:
  var samples=sample_clip(clip,bones)
  var span:float=0
  var strokes={}
  for i in names.size():
   var low=INF;var high=-INF
   for p in samples.tracks[i]:
    low=minf(low,p.y);high=maxf(high,p.y)
   span=maxf(span,high-low)
   if clip=="Slow_Walk":strokes[names[i]]=walking_stroke(samples.tracks[i],samples.dt)
  measured[clip]={"duration_s":samples.duration_s,"max_marker_lift_span_m":span}
  if clip=="Slow_Walk":
   measured[clip]["strokes"]=strokes
   var usable=strokes.values().all(func(stroke):return not stroke.is_empty())
   check(usable,id+" exposes four low rearward walk strokes")
   if usable:
    var speeds:Array[float]=[]
    for stroke in strokes.values():speeds.append(stroke.median_speed_mps)
    measured[clip]["median_marker_speed_mps"]=median(speeds)
 measurements[id]=measured

func check_movement():
 pilot.select_species(4)
 pilot.paused=false
 game.camera_rig.view_mode=1
 for size in [1.0,.5,2.0]:
  controls.neutralize()
  pilot.reset_position()
  if not pilot.try_resize(size):
   check(false,"Clear walking test at %.1fx"%size)
   continue
  await step(12)
  hold(Vector2.UP)
  await step(64)
  var speed=absf(pilot.get_real_velocity().dot(pilot.forward()))
  var inferred=pilot.player.speed_scale*pilot.walk_reference_speed*size
  check(pilot.current_clip=="Slow_Walk" and inferred>0 and absf(speed-inferred)<.035*size,
   "The authored stride follows real forward speed at %.1fx"%size)

 controls.neutralize()
 pilot.try_resize(1.0)
 pilot.reset_position()
 await step(12)
 hold(Vector2.DOWN)
 await step(64)
 var before=pilot.player.current_animation_position
 await step(6)
 var length=pilot.player.get_animation("Slow_Walk").length
 var phase=wrapf(pilot.player.current_animation_position-before,-length*.5,length*.5)
 check(pilot.current_clip=="Slow_Walk" and pilot.get_real_velocity().dot(pilot.forward())<-.40
  and pilot.player.speed_scale<0 and phase<-.08,"Backing up reverses the actual walk phase")

 controls.neutralize()
 pilot.reset_position()
 var blocker=StaticBody3D.new()
 blocker.position=pilot.position+pilot.forward()*.32+Vector3.UP*.4
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(.8,1.6,.08)
 collision.shape=box
 blocker.add_child(collision)
 game.add_child(blocker)
 await step(12)
 hold(Vector2.UP)
 await step(72)
 check(pilot.is_on_floor() and pilot.get_real_velocity().length()<.02 and pilot.current_clip=="Living_Idle",
  "Holding forward against a wall settles the feet")
 game.remove_child(blocker)
 blocker.queue_free()
 await step(48)
 check(pilot.current_clip=="Slow_Walk" and pilot.get_real_velocity().dot(pilot.forward())>.40,
  "The same held movement resumes the walk when the wall clears")

func check_turning():
 controls.neutralize()
 pilot.try_resize(1.0)
 var results={}
 for species in FrogPilot.SPECIES.size():
  pilot.select_species(species)
  var reversed=species!=4 and not pilot.model.get_meta("starter_model",false)
  var name=FrogPilot.SPECIES[species].name
  var turns=[]
  for view in [1,2]:
   game.camera_rig.view_mode=view
   controls.neutralize()
   pilot.reset_position()
   await step(8)
   var origin=pilot.position
   var correct=true
   for side in [-1.0,1.0]:
    var from_yaw=pilot.heading
    hold(Vector2(side,0))
    await step(20)
    var yaw=angle_difference(from_yaw,pilot.heading)
    var expected="Turn_Left" if (side<0.0)!=reversed else "Turn_Right"
    var rate=pilot.player.speed_scale
    correct=correct and pilot.current_clip==expected and -side*yaw>.55 and rate>0.0
    turns.append({"camera":ExplorerCamera.NAMES[view],"clip":pilot.current_clip,
     "yaw_deg":rad_to_deg(yaw),"rate":rate})
   var planar_drift=Vector2(pilot.position.x-origin.x,pilot.position.z-origin.z).length()
   check(correct and planar_drift<.005,name+" steps both ways in "+ExplorerCamera.NAMES[view])
  results[FrogPilot.SPECIES[species].file]=turns
 measurements["pivot_turns"]=results

 # Use the original rig for the playback, transitions and ROS yaw checks.
 pilot.select_species(4)
 game.camera_rig.view_mode=1
 controls.neutralize()
 pilot.reset_position()
 await step(12)
 hold(Vector2(.35,0))
 await step(20)
 var partial_rate=pilot.player.speed_scale
 hold(Vector2.RIGHT)
 await step(12)
 var full_rate=pilot.player.speed_scale
 check(pilot.current_clip=="Turn_Right" and absf(partial_rate/full_rate-.35)<.025,
  "Partial steering plays a slower step cycle")
 var length=pilot.player.current_animation_length
 var phase_before=pilot.player.current_animation_position/length
 var yaw_before=pilot.heading
 await step(82)
 var phase_advanced=pilot.player.current_animation_position/length-phase_before
 var expected_phase=absf(angle_difference(yaw_before,pilot.heading))/FrogPilot.TURN_CYCLE_ANGLE
 check(pilot.current_clip=="Turn_Right" and expected_phase>2.0
  and absf(wrapf(phase_advanced-expected_phase,-.5,.5))<.08,
  "Held steering repeats steps across multiple turns in proportion to yaw")
 controls.neutralize()
 yaw_before=pilot.heading
 await step(10)
 check(pilot.current_clip=="Living_Idle" and absf(angle_difference(yaw_before,pilot.heading))<.005,
  "Releasing steering stops rotation and returns to living idle")
 hold(Vector2(.45,-.89))
 await step(35)
 check(pilot.current_clip=="Slow_Walk","Translating while steering uses the walk cycle")

 controls.neutralize()
 game.camera_rig.view_mode=0
 pilot.reset_position()
 await step(10)
 for i in range(20):
  controls.accept_remote({"kind":"velocity","yaw":.6,"ttl":.5})
  await physics_frame
 check(pilot.current_clip=="Turn_Left" and pilot.get_real_velocity().length()<.02,
  "ROS yaw alone uses a ground turn even in the overhead view")
 controls.neutralize()
 game.camera_rig.view_mode=1
 pilot.reset_position()
 await step(12)

func sample_contacts():
 var rig=pilot.skeleton
 var plant=pilot.foot_plant
 if plant.cycle_distance>0.0 or plant.standing:
  var planted_feet=0
  for limb in plant.limbs:
   if limb.planted:planted_feet+=1
  min_planted_feet=mini(min_planted_feet,planted_feet)
  for i in [0,2]:
   var fore=rig.to_global(rig.get_bone_global_pose(plant.limbs[i].tip).origin)
   var hind=rig.to_global(rig.get_bone_global_pose(plant.limbs[i+1].tip).origin)
   var gap=Vector2(fore.x-hind.x,fore.z-hind.z).length()/pilot.metrics.factor
   min_toe_gap=minf(min_toe_gap,gap)
 for limb in plant.limbs:
  if not limb.planted or limb.weight<.99:continue
  var tip=rig.to_global(rig.get_bone_global_pose(limb.tip).origin)
  contact_errors.append(tip.distance_to(limb.anchor)/pilot.metrics.factor)
  var name=rig.get_bone_name(limb.tip)
  contact_counts[name]=contact_counts.get(name,0)+1

func contact_run(board:StaticBody3D,move:Vector2,strafe:float,apply:bool)->Dictionary:
 controls.neutralize()
 pilot.reset_position(board.position+Vector3.UP*.15)
 pilot.foot_plant.active=apply
 await step(15)
 controls.remote_aux=Vector2(strafe,0)
 hold(move)
 await step(66)
 return await sample_contact_frames(95)

func sample_contact_frames(ticks:int)->Dictionary:
 contact_errors.clear()
 contact_counts.clear()
 min_toe_gap=INF
 min_planted_feet=4
 pilot.skeleton.skeleton_updated.connect(sample_contacts)
 await step(ticks)
 pilot.skeleton.skeleton_updated.disconnect(sample_contacts)
 var middle=median(contact_errors) if not contact_errors.is_empty() else INF
 var motion=pilot.get_real_velocity()
 var result={"samples":contact_counts.duplicate(),"median_error_m":middle,
  "max_error_m":contact_errors.max() if not contact_errors.is_empty() else INF,
  "speed_mps":Vector2(motion.x,motion.z).length()}
 if pilot.foot_plant.cycle_distance>0.0 or pilot.foot_plant.standing:
  result.min_toe_gap_m=min_toe_gap
  result.min_planted_feet=min_planted_feet
 return result

func check_planting():
 controls.neutralize()
 pilot.try_resize(1.0)
 var board=StaticBody3D.new()
 board.position=pilot.woodland.spawn_point+Vector3.UP*1.5
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(5,.2,5)
 collision.shape=box
 board.add_child(collision)
 game.add_child(board)
 for scenario in [["forward with slight strafe",Vector2.UP,.16,0.0],
   ["backward on a 9-degree slope",Vector2.DOWN,0.0,9.0]]:
  board.rotation_degrees.x=scenario[3]
  var unmodified=await contact_run(board,scenario[1],scenario[2],false)
  var planted=await contact_run(board,scenario[1],scenario[2],true)
  measurements["plant_"+scenario[0]]={"authored":unmodified,"planted":planted}
  check(unmodified.samples.size()==4 and planted.samples.size()==4 and planted.samples.values().min()>=10,
   "All four feet use their stance phase "+scenario[0])
  check(planted.median_error_m<.004 and planted.median_error_m<unmodified.median_error_m*.30,
   "Planting reduces median toe drift "+scenario[0])
 check(pilot.foot_plant.limbs.any(func(limb):return limb.planted),"Walking holds a world contact before resizing")
 var resized=pilot.try_resize(1.5)
 check(resized and pilot.foot_plant.limbs.all(func(limb):return not limb.planted),
  "Resizing clears the old foot targets")
 hold(Vector2.DOWN)
 for i in range(60):
  if pilot.foot_plant.limbs.any(func(limb):return limb.planted):break
  await physics_frame
 check(pilot.foot_plant.limbs.any(func(limb):return limb.planted),"Walking reacquires foot targets after resizing")
 pilot.request_action("jump")
 check(pilot.action_name=="Big_Jump" and pilot.foot_plant.limbs.all(func(limb):return not limb.planted),
  "Jumping releases every stance target")
 var frog_name=FrogPilot.SPECIES[4].name
 measurements["red_eye_original_walking_resize"]=await check_walk_resize(board,frog_name)
 var standing_flat=await check_standing_resize(board,frog_name,0.0)
 var standing_slope=await check_standing_resize(board,frog_name,7.0)
 var idle_phase=pilot.player.current_animation_position
 await step(13)
 check(pilot.foot_plant.standing and pilot.current_clip=="Living_Idle"
  and absf(pilot.player.current_animation_position-idle_phase)>.10,
  "The red-eyed tree frog keeps breathing while its standing contacts hold")
 var party=game.party
 var replica=party.add_record(42,0,false)
 replica.slot.pilot.set_physics_process(false)
 party.lan._apply(replica,party.lan._snapshot(party.record_for(game)),1.0/30.0)
 var remote_plant=replica.slot.pilot.foot_plant
 check(remote_plant.standing and remote_plant.limbs.all(func(limb):return limb.planted),
  "A LAN snapshot reproduces the standing red-eyed tree frog's contacts")
 party.remove_record(replica.key)
 measurements["red_eye_original_standing_resize"]={"flat":standing_flat,"slope":standing_slope,
  "large_shrink":await check_standing_reseat(board,frog_name),
  "large_shrink_downhill":await check_standing_reseat(board,frog_name,-7.0)}
 var original=pilot.foot_plant
 pilot.select_species(0)
 check(pilot.foot_plant!=null and pilot.foot_plant!=original
  and pilot.foot_plant.limbs.all(func(limb):return not limb.planted),
  "Switching rigs starts with fresh contact targets")
 board.queue_free()

func sample_ground_resize(amount:float,ticks:=42)->Dictionary:
 controls.remote_size_axis=amount
 controls.size_until=Time.get_ticks_msec()/1000.0+8
 var plant=pilot.foot_plant
 var weakest_blend=1.0
 var consecutive_contacts=0
 var previous_contacts=0
 var initial_size=pilot.metrics.factor
 contact_errors.clear()
 contact_counts.clear()
 min_planted_feet=4
 pilot.skeleton.skeleton_updated.connect(sample_contacts)
 for tick in ticks:
  var anchors={}
  for limb in plant.limbs:
   if limb.planted:anchors[limb.tip]=limb.anchor
  await physics_frame
  weakest_blend=minf(weakest_blend,plant.stride_blend)
  for limb in plant.limbs:
   if not anchors.has(limb.tip):continue
   previous_contacts+=1
   if limb.planted and limb.anchor.distance_to(anchors[limb.tip])<.001:
    consecutive_contacts+=1
 pilot.skeleton.skeleton_updated.disconnect(sample_contacts)
 var median_error=median(contact_errors) if not contact_errors.is_empty() else INF
 return {"from_size":initial_size,"to_size":pilot.metrics.factor,"minimum_stride_blend":weakest_blend,
  "retained_contact_rate":float(consecutive_contacts)/maxi(previous_contacts,1),
  "toe_samples":contact_errors.size(),"median_normalized_toe_error_m":median_error,
  "minimum_planted_feet":min_planted_feet}

func check_walk_resize(board:StaticBody3D,frog_name:String)->Dictionary:
 controls.neutralize()
 pilot.reset_position(board.position+Vector3.UP*.15)
 pilot.try_resize(1.0)
 board.rotation_degrees.x=0.0
 await step(16)
 hold(Vector2.UP)
 await step(66)
 var growth=await sample_ground_resize(1.0)
 var shrink=await sample_ground_resize(-1.0)
 var procedural=pilot.foot_plant.cycle_distance>0.0
 check(growth.to_size>growth.from_size*1.50 and (not procedural or growth.minimum_stride_blend>.95)
  and growth.retained_contact_rate>.75,frog_name+" continues its planted stride while growing")
 check(shrink.to_size<shrink.from_size*.69 and (not procedural or shrink.minimum_stride_blend>.95)
  and shrink.retained_contact_rate>.75,frog_name+" continues its planted stride while shrinking")
 if not procedural:
  check(growth.toe_samples>15 and growth.median_normalized_toe_error_m<.012,
   frog_name+" keeps its animated toes near the growth contacts")
  check(shrink.toe_samples>15 and shrink.median_normalized_toe_error_m<.012,
   frog_name+" keeps its animated toes near the shrink contacts")
 controls.neutralize()
 return {"grow":growth,"shrink":shrink}

func check_standing_resize(board:StaticBody3D,frog_name:String,slope:float)->Dictionary:
 controls.neutralize()
 board.rotation_degrees.x=slope
 pilot.reset_position(board.position+Vector3.UP*.15)
 pilot.try_resize(1.0)
 await step(40)
 var origin=pilot.position
 var growth=await sample_ground_resize(1.0)
 var shrink=await sample_ground_resize(-1.0)
 controls.neutralize()
 var label="on level ground" if slope==0.0 else "on a slope"
 check(growth.to_size>1.50 and growth.minimum_stride_blend>.95 and growth.minimum_planted_feet==4
  and growth.retained_contact_rate>.85 and growth.median_normalized_toe_error_m<.009,
  frog_name+" holds its standing contacts while growing "+label)
 check(absf(shrink.to_size-1.0)<.03 and shrink.minimum_stride_blend>.95 and shrink.minimum_planted_feet==4
  and shrink.retained_contact_rate>.85 and shrink.median_normalized_toe_error_m<.009,
  frog_name+" holds its standing contacts while shrinking "+label)
 check(pilot.is_on_floor() and pilot.foot_plant.standing and pilot.position.distance_to(origin)<.02,
  frog_name+" stays grounded in the same spot throughout resizing "+label)
 return {"grow":growth,"shrink":shrink}

func check_standing_reseat(board:StaticBody3D,frog_name:String,slope:=0.0)->Dictionary:
 controls.neutralize()
 board.rotation_degrees.x=slope
 pilot.reset_position(board.position+Vector3.UP*.15)
 pilot.try_resize(2.0)
 await step(45)
 var plant=pilot.foot_plant
 var old_contacts=plant.limbs.map(func(limb):return limb.anchor)
 var shrink=await sample_ground_resize(-1.0,150)
 controls.neutralize()
 await step(20)
 var changed=0
 for i in plant.limbs.size():
  if plant.limbs[i].anchor.distance_to(old_contacts[i])>.05:changed+=1
 var held=await sample_contact_frames(24)
 var surface=" on level ground" if slope==0.0 else " on a %.0f-degree slope" % absf(slope)
 check(shrink.to_size<.39 and plant.standing and changed>=2 and pilot.is_on_floor()
  and held.min_planted_feet==4 and held.max_error_m<.008,
  frog_name+" reseats its feet within reach during a large standing shrink"+surface)
 return {"shrink":shrink,"feet_reseated":changed,"final_contacts":held}

func check_procedural_stride(species:int):
 controls.neutralize()
 pilot.select_species(species)
 var frog_name=FrogPilot.SPECIES[species].name
 pilot.try_resize(1.0)
 var board=StaticBody3D.new()
 board.position=pilot.woodland.spawn_point+Vector3.UP*1.5
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(8,.2,8)
 collision.shape=box;board.add_child(collision)
 game.add_child(board)
 var results={}
 for scenario in [["forward",Vector2.UP,0.0,1.0],["reverse on a slope",Vector2.DOWN,7.0,1.0],
   ["at double size",Vector2.UP,0.0,2.0]]:
  controls.neutralize()
  pilot.reset_position(board.position+Vector3.UP*.15)
  pilot.try_resize(scenario[3])
  board.rotation_degrees.x=scenario[2]
  var planted=await contact_run(board,scenario[1],0.0,true)
  results[scenario[0]]=planted
  check(planted.speed_mps>.48*scenario[3] and planted.samples.size()==4 and planted.samples.values().min()>=12,
   frog_name+" uses all four feet at normal crawl speed "+scenario[0])
  check(planted.median_error_m<.004 and planted.max_error_m<.008,
   frog_name+" holds stance contacts "+scenario[0])
  check(planted.min_toe_gap_m>.025,
   frog_name+" keeps its forefoot and hindfoot markers apart "+scenario[0])
  if species in [1,5]:
   check(planted.min_planted_feet>=3,frog_name+" keeps three feet planted "+scenario[0])
 measurements[FrogPilot.SPECIES[species].file+"_stride"]=results
 var party=game.party
 var replica=party.add_record(42,0,false)
 replica.slot.pilot.set_physics_process(false)
 var frame=party.lan._snapshot(party.record_for(game))
 var duration=pilot.player.current_animation_length
 var stance_start=pilot.foot_plant.stance_start
 frame.clip_time=stance_start*duration
 party.lan._apply(replica,frame,1.0/30.0)
 var remote_plant=replica.slot.pilot.foot_plant
 var forward_toe=remote_plant.limbs[0].stride_target.z
 frame.clip_time=.99*duration
 party.lan._apply(replica,frame,1.0/30.0)
 var stance_sweep=pilot.foot_plant.cycle_distance*(1.0-stance_start)
 check(remote_plant.stride_playing and absf(forward_toe-remote_plant.limbs[0].stride_target.z)>.97*stance_sweep,
  "LAN snapshots reproduce the "+frog_name+" stride")
 controls.neutralize()
 var walking_anchors={}
 for tick in range(36):
  if pilot.current_clip=="Slow_Walk":
   walking_anchors.clear()
   for i in pilot.foot_plant.limbs.size():
    if pilot.foot_plant.limbs[i].planted:walking_anchors[i]=pilot.foot_plant.limbs[i].anchor
  await physics_frame
 var retained=walking_anchors.keys().any(func(i):
  return pilot.foot_plant.limbs[i].planted and pilot.foot_plant.limbs[i].anchor.is_equal_approx(walking_anchors[i]))
 check(retained and pilot.current_clip=="Living_Idle" and pilot.foot_plant.standing,
  frog_name+" retains a planted foot as it settles from walking")
 var standing_flat=await sample_contact_frames(24)
 check(standing_flat.min_planted_feet==4 and standing_flat.max_error_m<.008,
  frog_name+" holds all feet while standing at double size")
 party.lan._apply(replica,party.lan._snapshot(party.record_for(game)),1.0/30.0)
 check(remote_plant.standing and remote_plant.limbs.all(func(limb):return limb.planted),
  "LAN snapshots reproduce the standing "+frog_name)
 party.remove_record(replica.key)
 board.rotation_degrees.x=7.0
 pilot.reset_position(board.position+Vector3.UP*.15)
 pilot.try_resize(1.0)
 await step(36)
 var standing_slope=await sample_contact_frames(24)
 check(standing_slope.min_planted_feet==4 and standing_slope.max_error_m<.008,
  frog_name+" finds all four standing contacts on a slope")
 results["standing_flat"]=standing_flat
 results["standing_slope"]=standing_slope
 results["walking_resize"]=await check_walk_resize(board,frog_name)
 results["standing_resize_flat"]=await check_standing_resize(board,frog_name,0.0)
 results["standing_resize_slope"]=await check_standing_resize(board,frog_name,7.0)
 if species==2:results["standing_reseat"]=await check_standing_reseat(board,frog_name)
 board.queue_free()

func check_jump_timing():
 controls.neutralize()
 pilot.try_resize(1.0)
 var board=StaticBody3D.new()
 board.position=pilot.woodland.spawn_point+Vector3.UP*1.8
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(5,.2,5)
 collision.shape=box
 board.add_child(collision)
 game.add_child(board)
 var results={}
 for species in FrogPilot.SPECIES.size():
  pilot.select_species(species)
  pilot.reset_position(board.position+Vector3.UP*.15)
  await step(16)
  var start=pilot.position
  var rig=pilot.skeleton
  var torso=rig.find_bone("DEF-spine.003" if species==4 else "DEF-spine")
  var idle_torso_y=pilot.to_local(rig.to_global(rig.get_bone_global_pose(torso).origin)).y
  pilot.request_action("jump")
  var crouched=pilot.jump_phase==FrogPilot.JumpPhase.CROUCH and pilot.is_on_floor()
  var ticks=0
  while pilot.is_on_floor() and ticks<10:
   await physics_frame
   ticks+=1
  var name=FrogPilot.SPECIES[species].name
  check(crouched and ticks>=3 and ticks<=6 and pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT,
   name+" crouches on the ground before pushing off")
  var max_height=0.0
  var torso_lift=0.0
  var airborne_pose=true
  var frames=0
  while not pilot.is_on_floor() and frames<72:
   airborne_pose=airborne_pose and pilot.current_clip=="Big_Jump" and pilot.jump_pose<=FrogPilot.JUMP_BRACE_POSE
   max_height=maxf(max_height,pilot.position.y-start.y)
   var torso_y=pilot.to_local(rig.to_global(rig.get_bone_global_pose(torso).origin)).y
   torso_lift=maxf(torso_lift,torso_y-idle_torso_y)
   await physics_frame
   frames+=1
  check(airborne_pose and frames>20 and max_height>.42 and pilot.is_on_floor()
   and pilot.jump_phase==FrogPilot.JumpPhase.LANDING,name+" begins recovery on actual ground contact")
  check(torso_lift<.04,name+" uses the physical trajectory without extra rig lift")
  await step(13)
  check(pilot.current_clip=="Living_Idle",name+" blends back to idle after contact")
  results[FrogPilot.SPECIES[species].file]={"windup_frames":ticks,"flight_frames":frames,"height_m":max_height,
   "max_rig_lift_m":torso_lift}

 pilot.select_species(4)
 pilot.reset_position(board.position+Vector3.UP*.15)
 await step(16)
 pilot.request_action("jump")
 await step(12)
 board.queue_free()
 var stayed_in_flight=true
 for i in range(43):
  await physics_frame
  stayed_in_flight=stayed_in_flight and pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT and pilot.current_clip=="Big_Jump"
 var past_nominal=pilot.action_timer<=0 and not pilot.is_on_floor()
 var descent=pilot.velocity.y
 pilot.request_action("jump")
 check(stayed_in_flight and past_nominal and pilot.velocity.y==descent,
  "A long drop keeps the airborne pose and cannot add a second launch")
 var wait_frames=0
 while not pilot.is_on_floor() and wait_frames<55:
  await physics_frame
  wait_frames+=1
 check(pilot.is_on_floor() and pilot.jump_phase==FrogPilot.JumpPhase.LANDING,
  "The low surface triggers recovery when the frog reaches it")
 measurements["jump_timing"]=results

func check_jump_snapshots():
 var source=game.party.record_for(game)
 var remote=game.party.add_record(42,0,false)
 remote.slot.pilot.set_physics_process(false)
 var lan=game.party.lan
 pilot._sample_jump(.31)
 var first=lan._snapshot(source)
 remote.needs_warp=true
 lan._apply(remote,first,1.0/30.0)
 pilot._sample_jump(.35)
 var second=lan._snapshot(source)
 lan._apply(remote,second,1.0/30.0)
 var replica=remote.slot.pilot
 check(first.clip_rate==0.0 and second.clip_rate==0.0 and replica.sampling_jump
  and absf(replica.player.current_animation_position-second.clip_time)<.001,
  "Remote frogs apply small authoritative jump pose updates")
 game.party.remove_record(remote.key)

func run():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 pilot=game.pilot
 controls=game.controls
 pilot.paused=true
 controls.hardware_enabled=false
 controls.keyboard_enabled=false
 for species in FrogPilot.SPECIES.size():
  measure(species)
  await process_frame
 var authored=measurements.get("red_eye_original",{}).get("Slow_Walk",{}).get("median_marker_speed_mps",0.0)
 pilot.select_species(4)
 check(absf(authored-pilot.walk_reference_speed)<.007,"The red-eyed frog cadence agrees with native marker samples")
 await check_movement()
 await check_turning()
 await check_planting()
 await check_procedural_stride(0)
 await check_procedural_stride(2)
 await check_procedural_stride(3)
 await check_procedural_stride(1)
 await check_procedural_stride(5)
 await check_jump_timing()
 check_jump_snapshots()
 controls.neutralize()
 var file=FileAccess.open("res://../state/gait_smoke.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":checks,"failures":failures,"measurements":measurements,
  "scope":"Windows headless native animation and physics. Skeletal markers are estimates of foot travel."},"\t")+"\n")
 file.close()
 print("GAIT_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
