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
 controls.neutralize()
 var file=FileAccess.open("res://../state/gait_smoke.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"checks":checks,"failures":failures,"measurements":measurements,
  "scope":"Windows headless native animation and physics. Skeletal markers are estimates of foot travel."},"\t")+"\n")
 file.close()
 print("GAIT_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
