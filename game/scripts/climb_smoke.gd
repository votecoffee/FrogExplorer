extends SceneTree

const HEADINGS=16
var game:Node3D
var pilot:FrogPilot
var controls:ExplorerControls
var tree:Dictionary
var camera:ExplorerCamera
var checks=[]
var failures=[]

func _initialize():
 run.call_deferred()

func check(passed:bool,label:String):
 checks.append({"test":label,"passed":passed})
 if not passed:failures.append(label)
 print(("PASS " if passed else "FAIL ")+label)

func step(ticks:int):
 for i in range(ticks):await physics_frame

func hold(move:Vector2,strafe=0.0):
 controls.remote_move=move
 controls.remote_aux=Vector2(strafe,0)
 controls.remote_until=Time.get_ticks_msec()/1000.0+15
 controls.velocity_until=0

func angle_change(from:float)->float:
 return wrapf(pilot.climb_angle-from,-PI,PI)

func clip_phase()->float:
 if pilot.player.current_animation!="Climb":return -1.0
 return pilot.player.current_animation_position/pilot.player.current_animation_length

func phase_change(from:float)->float:
 return wrapf(clip_phase()-from,-.5,.5)

func approach(angle:float,view:int,backwards=false,strength=1.0)->bool:
 var radial=Vector3(sin(angle),0,cos(angle))
 var inward=-radial
 var foot:Vector3=tree.center+radial*(tree.radius+.38)
 foot.y=game.woodland.ground_height(foot.x,foot.z)+.01
 pilot.reset_position(foot)
 camera.view_mode=view
 pilot.heading=atan2(inward.x,inward.z)+(PI if backwards else 0)
 pilot.grab_cooldown=0
 pilot.velocity=inward*pilot.metrics.walk_speed()*strength
 var input=Vector2(inward.x,inward.z) if view==0 else (Vector2.DOWN if backwards else Vector2.UP)
 hold(input*strength)
 for i in range(30):
  await physics_frame
  if pilot.mode=="CLIMB":return true
 return false

func check_approaches():
 for species in FrogPilot.SPECIES.size():
  pilot.select_species(species)
  for view in ExplorerCamera.NAMES.size():
   for heading in HEADINGS:
    var attached=await approach(TAU*heading/HEADINGS,view)
    var height=pilot.position.y
    var angle=pilot.climb_angle
    await step(12)
    check(attached and pilot.mode=="CLIMB" and pilot.position.y-height>.09 and absf(angle_change(angle))<.02,
     "%s / %s / heading %d continues upward with the same held input" %
     [FrogPilot.SPECIES[species].name,ExplorerCamera.NAMES[view],heading])

func check_other_approaches():
 for view in [1,2]:
  var attached=await approach(PI*.5,view,true)
  var height=pilot.position.y
  await step(12)
  check(attached and pilot.mode=="CLIMB" and pilot.position.y-height>.09,
   "%s keeps ascending when a backward approach was held"%ExplorerCamera.NAMES[view])
 var attached=await approach(PI*.5,0,false,.45)
 var height=pilot.position.y
 await step(24)
 var expected=.45*pilot.metrics.climb_speed()*24.0/Engine.physics_ticks_per_second
 check(attached and absf(pilot.position.y-height-expected)<.02,"A partial stick deflection stays proportional after attachment")

 var blocker=StaticBody3D.new()
 blocker.position=tree.center+Vector3(tree.radius+FrogPilot.TRUNK_OFFSET,.48,0)
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(.20,.14,.20)
 collision.shape=box
 blocker.add_child(collision)
 game.add_child(blocker)
 await step(2)
 var attached_with_blocker=await approach(PI*.5,0)
 check(not attached_with_blocker and pilot.mode=="LAND","An obstructed wall pose leaves the frog on the ground")
 game.remove_child(blocker)
 blocker.queue_free()
 await step(8)
 check(pilot.mode=="CLIMB","The same held approach can attach after the obstacle clears")

func check_circling():
 var attached=await approach(PI*.5,0)
 check(attached,"Side approach attaches for the combined-control checks")
 if not attached:return
 await step(3)
 var height=pilot.position.y
 var angle=pilot.climb_angle
 var radius=float(tree.radius)+FrogPilot.TRUNK_OFFSET
 hold(Vector2.LEFT,1.0)
 await step(24)
 var arc=angle_change(angle)*radius
 var rise=pilot.position.y-height
 var distance=Vector2(arc,rise).length()
 var expected=pilot.metrics.climb_speed()*24.0/Engine.physics_ticks_per_second
 check(arc>.1 and rise>.1 and absf(distance-expected)<.025,
  "Holding the side approach while circling uses one surface speed")

 hold(Vector2.ZERO)
 await step(3)
 height=pilot.position.y
 angle=pilot.climb_angle
 hold(Vector2.LEFT)
 await step(18)
 check(angle_change(angle)<-.20 and absf(pilot.position.y-height)<.01,
  "Releasing the approach restores left and right circling")
 hold(Vector2.UP,1.0)
 await step(24)
 check(pilot.position.y-height>.12,"Standard controls ascend and circle together")
 hold(Vector2.UP)
 await step(64)
 check(pilot.position.y-height>2.0*pilot.metrics.height(),"The frog climbs more than two body lengths under continuous input")

 var orbit_ticks=ceili((TAU+.20)*radius/pilot.metrics.climb_speed()*Engine.physics_ticks_per_second)
 for sign in [1.0,-1.0]:
  var total=0.0
  var cycles=0.0
  var old_angle=pilot.climb_angle
  var old_phase=clip_phase()
  height=pilot.position.y
  hold(Vector2.ZERO,sign)
  for i in range(orbit_ticks):
   await physics_frame
   total+=angle_change(old_angle)
   cycles+=phase_change(old_phase)
   old_angle=pilot.climb_angle
   old_phase=clip_phase()
  var offset=pilot.position-Vector3(tree.center.x,pilot.position.y,tree.center.z)
  check(pilot.mode=="CLIMB" and total*sign>=TAU and absf(offset.length()-radius)<.002
   and absf(pilot.position.y-height)<.01,"Full trunk orbit in direction %+d"%int(sign))
  check(absf(cycles-absf(total)*radius/FrogPilot.CLIMB_CYCLE_DISTANCE)<.005,
   "Trunk orbit in direction %+d advances the climb cycle continuously across the angle seam"%int(sign))

 hold(Vector2.DOWN)
 for i in range(120):
  await physics_frame
  if pilot.mode=="LAND":break
 check(pilot.mode=="LAND" and pilot.tree_index==-1,"Descending to the base detaches onto land")
 await step(12)
 check(pilot.is_on_floor(),"The frog settles onto the bank after descending")

func check_detach_and_override():
 var attached=await approach(PI*.5,0)
 if not attached:
  check(false,"The frog can attach again after descent")
  return
 await step(26)
 var height=pilot.position.y
 hold(Vector2.DOWN)
 await step(12)
 check(pilot.mode=="CLIMB" and pilot.position.y<height-.08,
  "A deliberate change of direction takes over without a neutral input")

 height=pilot.position.y
 var angle=pilot.climb_angle
 controls.accept_remote({"kind":"velocity","forward":.3,"strafe":-.2,"ttl":.5})
 await step(12)
 check(pilot.position.y-height>.05 and angle_change(angle)<-.07,
  "ROS velocity still controls ascent and circling in SI units")
 var position=pilot.position
 var outward=Vector3(sin(pilot.climb_angle),0,cos(pilot.climb_angle))
 pilot.request_action("jump")
 await step(14)
 check(pilot.mode=="LAND" and pilot.grab_cooldown>0 and (pilot.position-position).dot(outward)>.12,
  "Jump leaves the trunk outward and prevents an immediate grab")

func check_cadence():
 for species in FrogPilot.SPECIES.size():
  pilot.select_species(species)
  var name=FrogPilot.SPECIES[species].name
  if not await approach(PI*.5,0):
   check(false,"%s attaches for the cadence checks"%name)
   continue
  var distance_per_cycle=FrogPilot.CLIMB_CYCLE_DISTANCE
  var height=pilot.position.y
  var phase=clip_phase()
  var hand=pilot.skeleton.find_bone("DEF-hand.L")
  var hand_origin=pilot.skeleton.get_bone_global_pose(hand).origin
  await step(10)
  var full_step=phase_change(phase)
  check(full_step>.15 and absf(full_step-(pilot.position.y-height)/distance_per_cycle)<.002
   and pilot.skeleton.get_bone_global_pose(hand).origin.distance_to(hand_origin)>.001,
   "%s advances the sampled limb pose in proportion to ascent"%name)
  height=pilot.position.y
  phase=clip_phase()
  hold(Vector2.LEFT*.4)
  await step(10)
  var partial_step=phase_change(phase)
  check(absf(partial_step-full_step*.4)<.003 and absf(partial_step-(pilot.position.y-height)/distance_per_cycle)<.002,
   "%s uses a slower stroke at partial input"%name)

  hold(Vector2.ZERO)
  await step(3)
  phase=clip_phase()
  hand_origin=pilot.skeleton.get_bone_global_pose(hand).origin
  await step(20)
  check(absf(phase_change(phase))<.0001 and pilot.skeleton.get_bone_global_pose(hand).origin.distance_to(hand_origin)<.001,
   "%s holds the climb pose at rest"%name)

  height=pilot.position.y
  hold(Vector2.DOWN)
  await step(8)
  var descent=phase_change(phase)
  check(descent<-.10 and absf(descent-(pilot.position.y-height)/distance_per_cycle)<.002,
   "%s plays the cycle backward on descent"%name)

func check_blocked_cadence():
 if not await approach(PI*.5,0):
  check(false,"The frog attaches for the blocked cadence checks")
  return
 await step(20)
 var blocker=StaticBody3D.new()
 blocker.position=pilot.position+Vector3.UP*.42
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(.3,.10,.3)
 collision.shape=box
 blocker.add_child(collision)
 game.add_child(blocker)
 await step(24)
 var height=pilot.position.y
 var phase=clip_phase()
 await step(20)
 check(pilot.mode=="CLIMB" and absf(pilot.position.y-height)<.001 and absf(phase_change(phase))<.0001,
  "Holding ascent against a collider holds the last valid climb pose")
 game.remove_child(blocker)
 blocker.queue_free()
 await step(8)
 check(pilot.position.y>height+.06 and phase_change(phase)>.10,"Climb strokes resume as soon as the obstacle clears")

 var top:float=tree.center.y+float(tree.height)-.30
 pilot.position.y=top-.10
 await step(15)
 phase=clip_phase()
 await step(20)
 check(absf(pilot.position.y-top)<.001 and absf(phase_change(phase))<.0001,
  "Holding ascent at the trunk top does not cycle the limbs")
 var angle=pilot.climb_angle
 hold(Vector2.UP,1.0)
 await step(10)
 var radius=float(tree.radius)+FrogPilot.TRUNK_OFFSET
 var expected=angle_change(angle)*radius/FrogPilot.CLIMB_CYCLE_DISTANCE
 check(expected>.10 and absf(phase_change(phase)-expected)<.002 and absf(pilot.position.y-top)<.001,
  "Circling at the top counts arc travel without adding blocked ascent")

 hold(Vector2.ZERO)
 await step(4)
 var resized=pilot.try_resize(.5)
 var before_resize_stride=clip_phase()
 height=pilot.position.y
 hold(Vector2.DOWN)
 await step(10)
 var scaled_descent=(pilot.position.y-height)/(FrogPilot.CLIMB_CYCLE_DISTANCE*.5)
 check(resized and absf(phase_change(before_resize_stride)-scaled_descent)<.002,
  "Shrinking while attached scales climb stride length with frog size")

 hold(Vector2.ZERO)
 await step(4)
 phase=clip_phase()
 pilot.request_action("croak")
 check(pilot.current_clip=="Croak" and pilot.action_timer>0,"A frog can croak while attached to the trunk")
 await step(ceili(pilot.action_timer*Engine.physics_ticks_per_second)+4)
 check(pilot.mode=="CLIMB" and clip_phase()>=0.0 and absf(phase_change(phase))<.0001,
  "After a croak the frog resumes its held climb pose")

func check_replica_cadence():
 # Feed the same snapshots the LAN client applies after receiving state.
 pilot.set_physics_process(false)
 var lan=game.party.lan
 var record=game.party.record_for(game)
 var snapshot=lan._snapshot(record)
 var duration=pilot.player.get_animation("Climb").length
 check(snapshot.mode=="CLIMB" and snapshot.clip=="Climb" and snapshot.clip_rate==0.0
  and is_equal_approx(float(snapshot.climb_phase),pilot.climb_phase)
  and absf(float(snapshot.clip_time)/duration-clip_phase())<.0001,
  "LAN snapshots carry the authoritative sampled climb pose")
 snapshot.climb_phase=.98
 record.needs_warp=true
 lan._apply(record,snapshot,1.0/60.0)
 var phase=clip_phase()
 snapshot.climb_phase=1.03
 lan._apply(record,snapshot,1.0/60.0)
 var forward_step=phase_change(phase)
 phase=clip_phase()
 snapshot.climb_phase=.95
 lan._apply(record,snapshot,1.0/60.0)
 check(forward_step>0.0 and forward_step<.05 and phase_change(phase)<0.0 and phase_change(phase)>-.08,
  "LAN climb replicas interpolate across the cycle seam in both directions")
 phase=pilot.climb_phase
 snapshot.climb_phase=1.70
 lan._apply(record,snapshot,1.0/60.0)
 check(pilot.climb_phase>phase,"A LAN climb snapshot more than half a cycle ahead still advances the stroke")
 snapshot.climb_phase=.95
 for i in range(60):
  lan._apply(record,snapshot,1.0/60.0)
  await process_frame
 var settled=clip_phase()
 await step(20)
 check(absf(settled-.95)<.001 and absf(phase_change(settled))<.0001,
  "A LAN climb replica holds the last received pose between snapshots")

func run():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 pilot=game.pilot
 controls=game.controls
 camera=game.camera_rig
 tree=game.woodland.trees[0]
 controls.hardware_enabled=false
 controls.keyboard_enabled=false
 await step(10)
 await check_approaches()
 await check_other_approaches()
 await check_circling()
 await check_detach_and_override()
 await check_cadence()
 await check_blocked_cadence()
 controls.neutralize()
 if pilot.mode=="CLIMB":await check_replica_cadence()
 var report={"checks":checks,"failures":failures,"scope":"Windows headless physics and injected controls"}
 var file=FileAccess.open("res://../state/climb_smoke.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(report,"\t")+"\n")
 file.close()
 print("CLIMB_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
