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
 return pilot.mode=="SWIM" and absf(clip_phase()-FrogPilot.SWIM_GLIDE_PHASE)<.001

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
  check(slow.cycles>.05 and absf(slow.cycles-fast.cycles*.35)<.015,
   name+" kicks proportionally slower at partial stick")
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
 pilot._sample_swim(.97)
 var lan=game.party.lan
 var local=game.party.record_for(game)
 var remote=game.party.add_record(42,0,false)
 var replica=remote.slot.pilot
 replica.set_physics_process(false)
 remote.needs_warp=true
 var first=lan._snapshot(local)
 lan._apply(remote,first,1.0/60.0)
 check(first.clip_rate==0.0 and is_equal_approx(float(first.swim_phase),.97)
  and is_equal_approx(float(replica.swim_phase),.97),"LAN snapshots preserve the authoritative swim phase")
 pilot._sample_swim(1.64)
 var second=lan._snapshot(local)
 lan._apply(remote,second,1.0/60.0)
 check(replica.swim_phase>1.0 and replica.swim_phase<1.64,
  "A LAN replica advances across the stroke seam even after a skipped update")
 pilot._sample_swim(1.0+FrogPilot.SWIM_GLIDE_PHASE)
 var glide=lan._snapshot(local)
 for tick in 60:
  lan._apply(remote,glide,1.0/60.0)
  await process_frame
 var time=replica.player.current_animation_position
 await step(18)
 check(absf(time/replica.player.current_animation_length-FrogPilot.SWIM_GLIDE_PHASE)<.001
  and absf(replica.player.current_animation_position-time)<.001,
  "An unpowered replica settles and holds the same extended pose")
 game.party.remove_record(remote.key)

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
 await check_depth_and_strafe()
 await check_obstruction()
 await check_replica()
 controls.neutralize()
 var report={"checks":checks,"failures":failures,"measurements":measurements,
  "scope":"Windows headless physics and injected input in Woodland Pond"}
 var file=FileAccess.open("res://../state/swim_smoke.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(report,"\t")+"\n")
 file.close()
 print("SWIM_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
