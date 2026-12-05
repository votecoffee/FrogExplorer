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
 for limb in pilot.foot_plant.limbs:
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
 contact_errors.clear()
 contact_counts.clear()
 pilot.skeleton.skeleton_updated.connect(sample_contacts)
 await step(95)
 pilot.skeleton.skeleton_updated.disconnect(sample_contacts)
 var middle=median(contact_errors) if not contact_errors.is_empty() else INF
 return {"samples":contact_counts.duplicate(),"median_error_m":middle,
  "max_error_m":contact_errors.max() if not contact_errors.is_empty() else INF}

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
 pilot.select_species(2)
 check(pilot.foot_plant==null,"Switching to a legacy rig releases the original rig's targets")
 board.queue_free()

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
 controls.neutralize()
 var file=FileAccess.open("res://../state/gait_smoke.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":checks,"failures":failures,"measurements":measurements,
  "scope":"Windows headless native animation and physics. Skeletal markers are estimates of foot travel."},"\t")+"\n")
 file.close()
 print("GAIT_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
