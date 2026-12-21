extends SceneTree

const HEADINGS=16
const WEST_BANK_NEIGHBOR=WoodlandWorld.UPPER_PERCH_TREE
var game:Node3D
var pilot:FrogPilot
var controls:ExplorerControls
var tree:Dictionary
var camera:ExplorerCamera
var checks=[]
var failures=[]
var bark_coverage={}
var bark_errors=[]
var bark_digit_errors:Array[float]=[]
var bark_hind_rotations:Dictionary={}
var bark_hind_approach_clearances:Dictionary={}
var outer_hind_toe_clearances:Array[float]=[]
var minimum_outer_hind_toe_base_clearance=INF
var minimum_outer_hind_toe_surface_clearance=INF
var bark_measurements={}
var grab_position_change=0.0
var grab_rotation_change=0.0
var transition_measurements={}
var resize_measurements={}
var taper_measurements={}
var lean_measurements={}
var transfer_measurements={}
var perch_measurements={}
var tongue_measurements={}
var mouth_anchor_measurements={}
var flight_measurements={}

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
  var origin=pilot.visual_root.global_position
  var rotation=pilot.visual_root.quaternion
  await physics_frame
  if pilot.mode=="CLIMB":
   grab_position_change=pilot.visual_root.global_position.distance_to(origin)
   grab_rotation_change=pilot.visual_root.quaternion.angle_to(rotation)
   return true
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

func trunk_distance()->float:
 return Vector2(pilot.position.x-tree.center.x,pilot.position.z-tree.center.z).length()

func check_tapered_trunk():
 var center:Vector3=tree.center
 var biggest_gap=0.0
 var rays=0
 for height in [.3,float(tree.height)-.35]:
  for heading in 8:
   var angle=(heading+.5)*TAU/8
   var radial=Vector3(sin(angle),0,cos(angle))
   var at=center+Vector3.UP*height
   var outside=at+radial*(tree.radius+.30)
   var query=PhysicsRayQueryParameters3D.create(outside,at,1,[pilot.get_rid()])
   var hit=pilot.get_world_3d().direct_space_state.intersect_ray(query)
   if hit.is_empty():continue
   var bark=WoodlandWorld.bark_point(tree,outside,0.0)
   biggest_gap=maxf(biggest_gap,hit.position.distance_to(bark))
   rays+=1
 check(rays==16 and biggest_gap<.0025,"Trunk collision follows the visible bark at both heights")

 if not await approach(PI*.5,0):
  check(false,"Frog attaches for the tapered ascent")
  return
 var initial_radius=trunk_distance()
 var initial_y=pilot.position.y
 await step(205)
 var y=pilot.position.y
 var final_radius=trunk_distance()
 check(pilot.mode=="CLIMB" and y>initial_y+1.8 and final_radius<initial_radius-.024,
  "Continuing upward carries the frog inward along the narrowing trunk")
 taper_measurements={"largest_collision_gap_m":biggest_gap,"rays":rays,
  "start_radius_m":initial_radius,"upper_radius_m":final_radius,"ascent_m":y-initial_y}

func check_circling():
 var attached=await approach(PI*.5,0)
 check(attached,"Side approach attaches for the combined-control checks")
 if not attached:return
 await step(3)
 var height=pilot.position.y
 var angle=pilot.climb_angle
 var radius=trunk_distance()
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

 radius=trunk_distance()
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
  check(absf(cycles-absf(total)*radius/pilot._climb_cycle_distance())<.005,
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
  var distance_per_cycle=pilot._climb_cycle_distance()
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
 var radius=trunk_distance()
 var expected=angle_change(angle)*radius/pilot._climb_cycle_distance()
 check(expected>.10 and absf(phase_change(phase)-expected)<.002 and absf(pilot.position.y-top)<.001,
  "Circling at the top counts arc travel without adding blocked ascent")

 hold(Vector2.ZERO)
 await step(4)
 var resized=pilot.try_resize(.5)
 var before_resize_stride=clip_phase()
 height=pilot.position.y
 hold(Vector2.DOWN)
 await step(10)
 var scaled_descent=(pilot.position.y-height)/(pilot._climb_cycle_distance()*.5)
 check(resized and absf(phase_change(before_resize_stride)-scaled_descent)<.002,
  "Shrinking while attached scales climb stride length with frog size")

 hold(Vector2.ZERO)
 await step(4)
 phase=clip_phase()
 # This test observes the animation. Avoid leaving a one-shot WAV in the headless mixer.
 pilot.sound.stream=null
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
 snapshot.visual_offset=Vector3(.05,0,.08)
 snapshot.climb_grip=.40
 record.needs_warp=true
 lan._apply(record,snapshot,1.0/60.0)
 check(pilot.visual_root.position.is_equal_approx(snapshot.visual_offset)
  and (not pilot.foot_plant or pilot.foot_plant.bark_root<0 or is_equal_approx(pilot.foot_plant.bark_grip,.40)),
  "LAN snapshots reproduce the transitional body offset and bark grip")
 snapshot.erase("visual_offset")
 snapshot.climb_grip=1.0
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
 check(pilot.visual_root.position.length()<.001,"The replicated body eases back to its normal offset")
 if pilot.foot_plant and pilot.foot_plant.bark_root>=0:
  check(not pilot.foot_plant.bark_tree.is_empty() and pilot.foot_plant.limbs.any(func(limb):return limb.planted),
   FrogPilot.SPECIES[pilot.species].name+" LAN replica also plants feet on the shared trunk")
  var bark_offset=pilot.bark_pose_offset()
  var attached_origin=pilot.visual_root.global_position+bark_offset
  snapshot.mode="LAND";snapshot.tree_index=-1;snapshot.clip="Hop";snapshot.clip_time=0.0
  snapshot.visual_offset=bark_offset
  lan._apply(record,snapshot,1.0/60.0)
  check(bark_offset.length()>.05 and pilot.foot_plant.bark_tree.is_empty()
   and pilot.visual_root.global_position.distance_to(attached_origin)<.003,
   "A LAN dismount preserves the rendered origin while releasing the grip")

func bark_radial_clearance(point:Vector3)->float:
 var local=WoodlandWorld.trunk_local_point(tree,point)
 var outward:Vector3=tree.basis*Vector3(local.x,0.0,local.z).normalized()
 return (point-WoodlandWorld.bark_point(tree,point,0.0)).dot(outward)/pilot.metrics.factor

func sample_bark_contacts():
 var rig=pilot.skeleton
 var plant=pilot.foot_plant
 for limb in plant.limbs:
  var phase=fposmod(pilot.climb_phase+limb.phase_offset,1.0)
  if limb.planted and limb.outer_hind_toe and phase>=.52 and phase<=.86:
   var stance:Dictionary=bark_hind_rotations.get_or_add(limb.end,{})
   # Multiple skeleton evaluations can share a gait phase. Keep the final pose for that sample.
   stance[pilot.climb_phase]=rig.get_bone_global_pose(limb.end).basis.orthonormalized().get_rotation_quaternion()
  if limb.planted and limb.outer_hind_toe and phase>=.86 and phase<=.95:
   var toe=rig.get_bone_global_pose(limb.outer_hind_toe.base_joint)
   var surface=rig.to_global(toe*limb.outer_hind_toe.base_surface_offset)
   var approach:Dictionary=bark_hind_approach_clearances.get_or_add(limb.end,{})
   approach[pilot.climb_phase]=bark_radial_clearance(surface)
  if not limb.planted or phase<.54 or phase>.88:continue
  var tip=rig.to_global(rig.get_bone_global_pose(limb.bark_tip).origin)
  var size=pilot.metrics.factor
  bark_errors.append(tip.distance_to(limb.anchor)/size)
  bark_coverage[limb.bark_tip]=bark_coverage.get(limb.bark_tip,0)+1
  if phase>.82:continue
  for digit in limb.grip_digits:
   var pad=rig.to_global(rig.get_bone_global_pose(digit.tip).origin)
   var clearance=bark_radial_clearance(pad)
   bark_digit_errors.append(absf(clearance-plant.bark_profile.clearance))
   if digit==limb.outer_hind_toe:
    outer_hind_toe_clearances.append(clearance)
    var toe=rig.get_bone_global_pose(digit.base_joint)
    var base=rig.to_global(toe.origin)
    var surface=rig.to_global(toe*digit.base_surface_offset)
    minimum_outer_hind_toe_base_clearance=minf(minimum_outer_hind_toe_base_clearance,bark_radial_clearance(base))
    minimum_outer_hind_toe_surface_clearance=minf(minimum_outer_hind_toe_surface_clearance,bark_radial_clearance(surface))

func maximum_bark_hind_turn()->float:
 var maximum=0.0
 for stance:Dictionary in bark_hind_rotations.values():
  var previous_phase=INF
  var previous_pose=Quaternion.IDENTITY
  for phase:float in stance:
   var pose:Quaternion=stance[phase]
   # Skip the interval between planted strokes.
   if absf(phase-previous_phase)<.1:
    maximum=maxf(maximum,previous_pose.angle_to(pose))
   previous_phase=phase
   previous_pose=pose
 return rad_to_deg(maximum)

func measure_bark_traverse(move:Vector2,strafe:float,height:float)->Dictionary:
 hold(Vector2.ZERO)
 await step(2)
 pilot.foot_plant.clear()
 pilot.climb_angle=PI-.055
 pilot.position=pilot._trunk_position(tree,pilot.climb_angle,height,pilot.metrics.factor)
 pilot._sample_climb(0.0)
 hold(move,strafe)
 await step(46)
 bark_coverage.clear()
 bark_errors.clear()
 bark_digit_errors.clear()
 outer_hind_toe_clearances.clear()
 bark_hind_rotations.clear()
 bark_hind_approach_clearances.clear()
 minimum_outer_hind_toe_base_clearance=INF
 minimum_outer_hind_toe_surface_clearance=INF
 pilot.skeleton.skeleton_updated.connect(sample_bark_contacts)
 await step(99)
 pilot.skeleton.skeleton_updated.disconnect(sample_bark_contacts)
 var sum:float=bark_digit_errors.reduce(func(total,value):return total+value,0.0)
 var approach_clearance=INF
 for samples:Dictionary in bark_hind_approach_clearances.values():
  approach_clearance=minf(approach_clearance,samples.values().min())
 return {"tips_sampled":bark_coverage.size(),"max_normalized_anchor_error_m":bark_errors.max() if not bark_errors.is_empty() else INF,
  "mean_normalized_outer_pad_error_m":sum/maxi(1,bark_digit_errors.size()),"outer_pad_samples":bark_digit_errors.size(),
  "minimum_outer_hind_toe_clearance_m":outer_hind_toe_clearances.min() if not outer_hind_toe_clearances.is_empty() else null,
  "minimum_outer_hind_toe_base_clearance_m":minimum_outer_hind_toe_base_clearance if is_finite(minimum_outer_hind_toe_base_clearance) else null,
  "minimum_outer_hind_toe_surface_clearance_m":minimum_outer_hind_toe_surface_clearance if is_finite(minimum_outer_hind_toe_surface_clearance) else null,
  "minimum_outer_hind_approach_clearance_m":approach_clearance if is_finite(approach_clearance) else null,
  "maximum_hind_stance_turn_degrees":maximum_bark_hind_turn()}

func check_bark_traverse(label:String,move:Vector2,strafe:float,height:float,anchor_limit:float=.027):
 var species:Dictionary=FrogPilot.SPECIES[pilot.species]
 var plant=pilot.foot_plant
 var profile:Dictionary=plant.bark_profile
 var baseline:Dictionary
 var distal_only:Dictionary
 var unrolled:Dictionary
 var without_ankle_roll:Dictionary
 if label=="ascent":
  plant.bark_profile=profile.duplicate()
  plant.bark_profile.trunk_digit_bend_degrees=Vector2.ZERO
  baseline=await measure_bark_traverse(move,strafe,height)
  if profile.has("trunk_outer_toe_base_degrees"):
   plant.bark_profile=profile.duplicate()
   plant.bark_profile.trunk_outer_toe_base_degrees=0.0
   plant.bark_profile.trunk_hind_roll_degrees=0.0
   distal_only=await measure_bark_traverse(move,strafe,height)
 var reverse=move.y>0.0
 var roll_key="trunk_reverse_hind_roll_degrees" if reverse else "trunk_hind_roll_degrees"
 if (label=="ascent" or reverse) and profile.has(roll_key):
  plant.bark_profile=profile.duplicate()
  plant.bark_profile[roll_key]=0.0
  unrolled=await measure_bark_traverse(move,strafe,height)
 if reverse and profile.has("trunk_reverse_ankle_roll_degrees"):
  plant.bark_profile=profile.duplicate()
  plant.bark_profile.trunk_reverse_ankle_roll_degrees=0.0
  without_ankle_roll=await measure_bark_traverse(move,strafe,height)
 plant.bark_profile=profile
 var result=await measure_bark_traverse(move,strafe,height)
 bark_measurements[species.file+" / "+label]=result
 check(pilot.mode=="CLIMB" and result.tips_sampled==4 and result.max_normalized_anchor_error_m<anchor_limit,
  species.name+" holds all four pad targets in turn during "+label)
 if not baseline.is_empty():
  result.uncorrected_outer_pad_error_m=baseline.mean_normalized_outer_pad_error_m
  check(result.outer_pad_samples>0 and baseline.outer_pad_samples>0
   and result.mean_normalized_outer_pad_error_m<.8*baseline.mean_normalized_outer_pad_error_m,
   species.name+" adjusts its outer pads to the bark during ascent")
 if not distal_only.is_empty():
  var before=distal_only.minimum_outer_hind_toe_clearance_m
  var after=result.minimum_outer_hind_toe_clearance_m
  result.distal_only_outer_hind_toe_clearance_m=before
  check(before!=null and after!=null and after>=minf(0.0,.5*before),
   species.name+" improves bark clearance at the outer hind toes during ascent")
 if not unrolled.is_empty():
  var before=unrolled.minimum_outer_hind_toe_clearance_m
  var after=result.minimum_outer_hind_toe_clearance_m
  result.unrolled_outer_hind_toe_clearance_m=before
  var clearance_fraction=.50 if reverse else .75
  check(before!=null and after!=null and after>=minf(0.0,clearance_fraction*before)-.0001
   and result.max_normalized_anchor_error_m<=unrolled.max_normalized_anchor_error_m+.002,
   species.name+" improves outer hind toe clearance while preserving center footholds during "+label)
  if reverse:
   var base_before=unrolled.minimum_outer_hind_toe_base_clearance_m
   var base_after=result.minimum_outer_hind_toe_base_clearance_m
   result.unrolled_outer_hind_toe_base_clearance_m=base_before
   check(base_before!=null and base_after!=null and base_after>=minf(0.0,.86*base_before)-.0001,
    species.name+" lifts the outer hind toe bases away from the bark during "+label)
 if not without_ankle_roll.is_empty():
  var base_before=without_ankle_roll.minimum_outer_hind_toe_base_clearance_m
  var base_after=result.minimum_outer_hind_toe_base_clearance_m
  var tip_before=without_ankle_roll.minimum_outer_hind_toe_clearance_m
  var tip_after=result.minimum_outer_hind_toe_clearance_m
  result.unpivoted_outer_hind_toe_base_clearance_m=base_before
  result.unpivoted_outer_hind_toe_clearance_m=tip_before
  check(base_before!=null and base_after!=null and base_after>=minf(0.0,base_before+.003)
   and tip_before!=null and tip_after!=null and tip_after>=minf(0.0,tip_before)-.0001
   and result.max_normalized_anchor_error_m<=without_ankle_roll.max_normalized_anchor_error_m+.002,
   species.name+" rolls the outside of the foot away from the bark around its planted pad during "+label)
  check(base_after!=null and base_after>=-.001,
   species.name+" brings the fifth-toe base to the bark surface during "+label)
  var surface:Variant=result.minimum_outer_hind_toe_surface_clearance_m
  check(surface!=null and surface>=-.004,
   species.name+" limits bark overlap at the rounded outer toe surface during "+label)
  var approach:Variant=result.minimum_outer_hind_approach_clearance_m
  check(approach!=null and approach>=-.001,
   species.name+" keeps the outer toe clear as the hind foot settles during "+label)
  var ankle_turn:float=result.maximum_hind_stance_turn_degrees
  check(ankle_turn>0.0 and ankle_turn<70.0,
   species.name+" limits the ankle turn between planted poses during "+label)

func check_bark_contact():
 if "--starter-models" in OS.get_cmdline_user_args():return
 pilot.select_species(4)
 if not await approach(PI*.5,0):
  check(false,"The red-eyed tree frog attaches for the bark placement checks")
  return
 if not pilot.foot_plant or pilot.foot_plant.bark_root<0:
  check(false,"The red-eyed tree frog uses its four-limb bark placement rig")
  return
 await check_bark_traverse("ascent",Vector2.UP,0.0,.65,.002)
 await check_bark_traverse("descent",Vector2.DOWN,0.0,2.4,.002)
 await check_bark_traverse("circling across the angular seam",Vector2.ZERO,1.0,1.4)
 hold(Vector2.ZERO)
 await step(3)
 var planted={}
 for limb in pilot.foot_plant.limbs:
  if limb.planted:planted[limb.tip]=limb.anchor
 await step(24)
 check(planted.size()>=2 and pilot.foot_plant.limbs.all(func(limb):
  return not planted.has(limb.tip) or (limb.planted and planted[limb.tip].is_equal_approx(limb.anchor))),
  "Pausing on a trunk keeps the existing world-space pad anchors")
 var eye=pilot.eye_position()
 var rig=pilot.skeleton
 await rig.skeleton_updated
 var left=rig.get_bone_global_pose(rig.find_bone("FX_eye.L")).origin
 var right=rig.get_bone_global_pose(rig.find_bone("FX_eye.R")).origin
 check(eye.distance_to(rig.to_global((left+right)*.5))<.005,
  "The first-person eye origin follows the red-eyed frog's corrected bark pose")
 await physics_frame
 var resized=pilot.try_resize(.5)
 check(resized and pilot.foot_plant.bark_tree.is_empty(),"Resizing clears the old pad anchors")
 await check_bark_traverse("a half-size diagonal climb",Vector2.UP,1.0,1.4)
 var plant=pilot.foot_plant
 pilot.select_species(3)
 await step(4)
 check(pilot.mode=="CLIMB" and not is_instance_valid(plant) and not pilot.foot_plant.bark_tree.is_empty(),
  "Switching frogs while attached releases the old anchors and binds White’s bark rig")
 pilot.select_species(4)
 await step(10)
 hold(Vector2.ZERO)
 pilot.request_action("jump")
 check(pilot.mode=="LAND" and pilot.foot_plant.bark_tree.is_empty(),
  "A jump off the trunk releases the bark contacts immediately")
 pilot._apply_size(1.0)

func prepare_red_bark_contact(tree_index:int,height:float,size:float=1.25):
 pilot.select_species(4)
 pilot.reset_position()
 pilot._apply_size(size)
 pilot.mode="CLIMB"
 pilot.tree_index=tree_index
 pilot.climb_pose_time=FrogPilot.CLIMB_POSE_TIME
 pilot.climb_angle=PI-.055
 pilot.position=pilot._trunk_position(tree,pilot.climb_angle,height,pilot.metrics.factor)
 pilot._sample_climb(0.0)
 hold(Vector2.ZERO)
 await step(10)

func end_red_bark_contact():
 pilot._leave_tree()
 pilot._apply_size(1.0)
 pilot.reset_position()

func check_wide_bark_contact():
 if "--starter-models" in OS.get_cmdline_user_args():return
 var saved_tree=tree
 var world:WoodlandWorld=game.woodland
 var cylinder=CylinderMesh.new()
 cylinder.height=5.0
 cylinder.bottom_radius=.48
 cylinder.top_radius=cylinder.bottom_radius*WoodlandWorld.TRUNK_TOP_RATIO
 cylinder.radial_segments=WoodlandWorld.TRUNK_SIDES
 var basis=Basis(Vector3.RIGHT,-.14)
 var base:Vector3=tree.center+Vector3.UP*12.0
 var bark=StaticBody3D.new()
 var collision=CollisionShape3D.new()
 collision.shape=cylinder.create_convex_shape()
 bark.add_child(collision)
 world.add_child(bark)
 bark.global_transform=Transform3D(basis,base+basis.y*cylinder.height*.5)
 tree={"center":base,"basis":basis,"radius":cylinder.bottom_radius,"height":cylinder.height-.45,
  "bark_height":cylinder.height,"canopy":[],"collider":bark}
 world.trees.append(tree)
 await prepare_red_bark_contact(world.trees.size()-1,1.4)
 await check_bark_traverse("a rightward traverse on a broad leaning trunk",Vector2.ZERO,1.0,1.4,.001)
 await check_bark_traverse("a leftward traverse on a broad leaning trunk",Vector2.ZERO,-1.0,1.4,.001)
 end_red_bark_contact()
 world.trees.pop_back()
 world.remove_child(bark)
 bark.queue_free()
 tree=saved_tree

func check_great_oak_bark_contact():
 if "--starter-models" in OS.get_cmdline_user_args():return
 var world:WoodlandWorld=game.woodland
 var oak=world.get_node_or_null("GreatOak") as Node3D
 var index=world.trees.find_custom(func(candidate):return oak and candidate.center.is_equal_approx(oak.global_position))
 check(index>=0,"The Great Oak registers a climbable trunk")
 if index<0:return
 var saved_tree=tree
 tree=world.trees[index]
 await prepare_red_bark_contact(index,1.4)
 check(is_equal_approx(pilot._climb_cycle_distance(),.33),"The red-eyed tree frog shortens its step on the Great Oak")
 await check_bark_traverse("a rightward traverse on the Great Oak",Vector2.ZERO,1.0,1.4,.006)
 await check_bark_traverse("a leftward traverse on the Great Oak",Vector2.ZERO,-1.0,1.4,.006)
 await prepare_red_bark_contact(index,1.4,.66)
 await check_bark_traverse("a small-frog rightward traverse on the Great Oak",Vector2.ZERO,1.0,1.4,.001)
 await check_bark_traverse("a small-frog leftward traverse on the Great Oak",Vector2.ZERO,-1.0,1.4,.001)
 end_red_bark_contact()
 tree=saved_tree

func check_white_bark_contact():
 if "--starter-models" in OS.get_cmdline_user_args():return
 pilot.select_species(3)
 if not await approach(PI*.5,0):
  check(false,"White’s tree frog attaches for the bark placement checks")
  return
 check(pilot._climb_cycle_distance()<FrogPilot.CLIMB_CYCLE_DISTANCE,
  "White’s tree frog uses a shorter climbing stroke")
 await check_bark_traverse("ascent",Vector2.UP,0.0,.65)
 await check_bark_traverse("descent",Vector2.DOWN,0.0,2.4)
 await check_bark_traverse("diagonal descent",Vector2.DOWN,.65,3.4,.012)
 await check_bark_traverse("left diagonal descent",Vector2.DOWN,-.65,3.4,.012)
 await check_bark_traverse("circling across the angular seam",Vector2.ZERO,1.0,1.4)
 await check_white_touchdown_reversal()

func check_white_touchdown_reversal():
 hold(Vector2.ZERO)
 await step(2)
 var plant=pilot.foot_plant
 plant.clear()
 pilot.climb_angle=PI-.055
 pilot.position=pilot._trunk_position(tree,pilot.climb_angle,3.1,pilot.metrics.factor)
 pilot._sample_climb(0.0)
 hold(Vector2.DOWN)
 await step(25)
 var hind=plant.limbs[1]
 for frame in range(32):
  if hind.bark_approach_weight>.9:break
  await step(1)
 var lift=hind.bark_approach_weight
 hold(Vector2.UP)
 await step(2)
 check(lift>.9 and hind.bark_approach_weight>.15 and hind.bark_approach_weight<lift,
  "White’s tree frog eases a raised hind foot down when the climb reverses")
 await step(8)
 check(is_zero_approx(hind.bark_approach_weight),
  "The descent lift has fully released during sustained ascent")

func check_climb_pose_transition():
 pilot.select_species(4)
 if not await approach(PI*.5,2):
  check(false,"First-person approach attaches for the transition checks")
  return
 var target=pilot.facing_basis()*pilot.climb_correction
 var initial_turn=pilot.visual_root.quaternion.angle_to(target.get_rotation_quaternion())
 check(grab_position_change<.03 and grab_rotation_change<.10 and initial_turn>.5
  and pilot.visual_root.position.length()>.05,"Grabbing preserves the rendered origin and starts the body turn from the ground pose")

 var max_camera_step=0.0
 var max_camera_travel=0.0
 var max_body_step=0.0
 # Drive one camera update per physics tick so render timing cannot mask a snap.
 camera.set_process(false)
 for tick in range(26):
  var old_eye=camera.eye_facing
  var old_eye_position=camera.global_position
  var old_body=pilot.visual_root.quaternion
  await physics_frame
  camera._process(1.0/60.0)
  max_camera_step=maxf(max_camera_step,old_eye.angle_to(camera.eye_facing))
  max_camera_travel=maxf(max_camera_travel,old_eye_position.distance_to(camera.global_position))
  max_body_step=maxf(max_body_step,old_body.angle_to(pilot.visual_root.quaternion))
 var camera_gap=camera.eye_facing.angle_to(pilot.facing_basis().get_rotation_quaternion())
 check(max_camera_step<.20 and max_camera_travel<.14 and camera_gap<.01,
  "The first-person view moves and turns into the climb without a single-frame snap")
 check(max_body_step<.40 and pilot.visual_root.position.length()<.001
  and pilot.visual_root.quaternion.angle_to(target.get_rotation_quaternion())<.01,
  "The body completes the turn while the collider continues climbing")

 hold(Vector2.ZERO)
 await step(4)
 var origin=pilot.visual_root.global_position
 if pilot.foot_plant:origin+=pilot.foot_plant.bark_body_delta*pilot.foot_plant.bark_blend
 var body_rotation=pilot.visual_root.quaternion
 var outward=pilot.facing_basis().y
 pilot.request_action("jump")
 check(pilot.mode=="LAND" and pilot.forward().dot(outward)>.99 and pilot.velocity.dot(outward)>1.0
  and pilot.visual_root.global_position.distance_to(origin)<.003,
  "Jumping releases support immediately while preserving the visible origin and facing outward")
 max_camera_step=0.0
 for tick in range(25):
  var old_eye=camera.eye_facing
  await physics_frame
  camera._process(1.0/60.0)
  max_camera_step=maxf(max_camera_step,old_eye.angle_to(camera.eye_facing))
 check(max_camera_step<.20 and pilot.visual_root.position.length()<.001
  and body_rotation.angle_to(pilot.visual_root.quaternion)>.5,
  "The jump completes the body and camera turn back toward level flight")
 camera.set_process(true)
 camera.initialized=false
 transition_measurements={"grab_origin_step_m":grab_position_change,"grab_body_step_rad":grab_rotation_change,
  "max_body_step_while_grabbing_rad":max_body_step,"max_eye_step_after_jump_rad":max_camera_step,
  "max_eye_position_step_entering_climb_m":max_camera_travel}

func check_base_pose_transition():
 if not await approach(PI*.5,1):
  check(false,"Behind-camera approach attaches for the step-off check")
  return
 await step(20)
 hold(Vector2.ZERO,1.0)
 await step(20)
 hold(Vector2.DOWN)
 var detached=false
 for tick in range(120):
  var old_rotation=pilot.visual_root.quaternion
  await physics_frame
  if pilot.mode=="CLIMB":continue
  detached=true
  var outward=Vector3(sin(pilot.climb_angle),0.0,cos(pilot.climb_angle))
  check(pilot.mode=="LAND" and pilot.forward().dot(outward)<-.99 and pilot.grab_cooldown>0
   and old_rotation.angle_to(pilot.visual_root.quaternion)<.10,
   "Stepping off after circling blends the body turn and keeps the frog facing the trunk")
  break
 if not detached:check(false,"The frog stepped off after circling and descending")
 await step(20)
 check(pilot.is_on_floor() and pilot.visual_root.position.length()<.001
  and pilot.visual_root.basis.y.dot(Vector3.UP)>.99,"The frog settles into a level ground pose after stepping off")

func check_interrupted_climb_turn():
 if not await approach(PI*.5,0):
  check(false,"The frog attaches for the interrupted turn check")
  return
 hold(Vector2.ZERO)
 var origin=pilot.visual_root.global_position
 pilot.request_action("jump")
 check(pilot.mode=="LAND" and pilot.visual_root.global_position.distance_to(origin)<.003,
  "Jumping during the initial turn starts from the current rendered pose")
 await step(15)
 check(pilot.visual_root.position.length()<.001,"An interrupted grab does not leave a persistent model offset")
 if not await approach(PI*.5,0):
  check(false,"The frog attaches for the reset check")
  return
 pilot.reset_position()
 hold(Vector2.ZERO)
 check(pilot.mode=="LAND" and pilot.tree_index==-1 and pilot.visual_root.position.is_zero_approx()
  and pilot.climb_pose_time==FrogPilot.CLIMB_POSE_TIME,"Reset during a grab clears its body turn and model offset")

func check_resize_at_trunk_ends():
 if not await approach(PI*.5,0):
  check(false,"The frog attaches for the trunk-end resize checks")
  return
 hold(Vector2.ZERO)
 await step(12)
 for end in ["base","top"]:
  var near_base=end=="base"
  var height:float=.21 if near_base else tree.height-.39
  pilot.position=pilot._trunk_position(tree,pilot.climb_angle,height,pilot.metrics.factor)
  await step(4)
  var anchor=pilot.position.y
  var angle=pilot.climb_angle
  var input={"kind":"size","factor":2.0}
  controls.accept_remote(input)
  await step(14)
  var size=pilot.metrics.factor
  var vertical_shift=pilot.position.y-anchor
  check(pilot.mode=="CLIMB" and absf(vertical_shift)<.002 and absf(angle_change(angle))<.001
   and size>1.25 and size<1.33 and pilot.resize_blocked,
   "Growing near the trunk "+end+" stops at clearance without sliding the frog vertically")
  controls.accept_remote({"kind":"size","factor":1.0})
  await step(8)
  check(is_equal_approx(pilot.metrics.factor,1.0) and absf(pilot.position.y-anchor)<.002,
   "Shrinking near the trunk "+end+" preserves the attachment height")
  hold(Vector2.UP if near_base else Vector2.DOWN)
  await step(42)
  hold(Vector2.ZERO)
  await step(4)
  var moved_height=pilot.position.y
  controls.accept_remote(input)
  await step(12)
  check(pilot.mode=="CLIMB" and is_equal_approx(pilot.metrics.factor,2.0) and not pilot.resize_blocked
   and absf(pilot.position.y-moved_height)<.002,
   "Moving away from the trunk "+end+" allows the requested size")
  resize_measurements[end]={"limited_size":size,"vertical_shift_m":vertical_shift,
   "clearance_travel_m":absf(moved_height-anchor),"size_after_moving":pilot.metrics.factor}
  controls.accept_remote({"kind":"size","factor":1.0})
  await step(6)

func check_leaning_tree():
 var upright=tree
 tree=game.woodland.trees[1]
 var basis:Basis=tree.get("basis",Basis.IDENTITY)
 var axis=basis.y
 var base:Vector3=tree.center
 var lean=rad_to_deg(axis.angle_to(Vector3.UP))
 check(lean>8.0 and lean<12.0,"The west-bank tree has a ten-degree lean")
 var plane=base+axis*(tree.height-.35)
 var gap=0.0
 var ray_count=0
 for heading in 4:
  var angle=heading*TAU/4
  var radial=basis*Vector3(sin(angle),0.0,cos(angle))
  var outside=plane+radial*(tree.radius+.3)
  var ray=PhysicsRayQueryParameters3D.create(outside,plane,1,[pilot.get_rid()])
  var hit=pilot.get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.is_empty():continue
  gap=maxf(gap,hit.position.distance_to(WoodlandWorld.bark_point(tree,outside,0.0)))
  ray_count+=1
 check(ray_count==4 and gap<.0025,"Collision also matches the bark high on the leaning trunk")
 pilot.select_species(4)
 for view in ExplorerCamera.NAMES.size():
  for heading in 4:
   var attached=await approach(float(heading)*TAU/4,view)
   var at=pilot.position
   var from=pilot.climb_angle
   await step(20)
   check(attached and pilot.mode=="CLIMB" and pilot.tree_index==1
    and (pilot.position-at).dot(axis)>.15 and absf(angle_change(from))<.01,
    "The leaning tree accepts a held approach in %s, heading %d"%[ExplorerCamera.NAMES[view],heading])

 if await approach(PI*.5,0):
  var lower=pilot.position
  await step(140)
  var upper=pilot.position
  var rise=(upper-lower).dot(axis)
  var horizontal=Vector2(upper.x-lower.x,upper.z-lower.z).length()
  check(pilot.mode=="CLIMB" and rise>1.3 and horizontal>.15
   and pilot.facing_basis().z.dot(axis)>.999,"Ascent and the frog's pose follow the tilted trunk axis")
  hold(Vector2.ZERO)
  await step(4)
  var grip_height=(pilot.position-base).dot(axis)
  var grew=pilot.try_resize(1.35)
  await step(6)
  var resize_drift=absf((pilot.position-base).dot(axis)-grip_height)
  check(grew and pilot.mode=="CLIMB" and resize_drift<.002,
   "Growth on the leaning tree holds the grip height along its axis")
  pilot.try_resize(1.0)
  hold(Vector2.ZERO,1.0)
  # Let the feet complete the transition to the lateral stroke before measuring stance contacts.
  await step(46)
  var before_orbit=(pilot.position-base).dot(axis)
  var previous_angle=pilot.climb_angle
  var real_turn=0.0
  var hung_clear=true
  bark_coverage.clear()
  bark_errors.clear()
  pilot.skeleton.skeleton_updated.connect(sample_bark_contacts)
  for tick in 285:
   await physics_frame
   real_turn+=angle_change(previous_angle)
   previous_angle=pilot.climb_angle
   hung_clear=hung_clear and pilot.mode=="CLIMB"
  pilot.skeleton.skeleton_updated.disconnect(sample_bark_contacts)
  var drift=absf((pilot.position-base).dot(axis)-before_orbit)
  check(hung_clear and real_turn>=TAU and drift<.012,
   "A full orbit of the leaning tree holds its height along the bark")
  var max_error=bark_errors.max() if not bark_errors.is_empty() else INF
  check(bark_coverage.size()==4 and max_error<.035,
   "The red-eyed tree frog places all four pads while circling the leaning tree")
  var from=pilot.position
  var outward:Vector3=pilot.facing_basis().y
  outward.y=0.0
  outward=outward.normalized()
  hold(Vector2.ZERO)
  pilot.request_action("jump")
  await step(14)
  var away=(pilot.position-from).dot(outward)
  check(pilot.mode=="LAND" and away>.14 and pilot.forward().dot(outward)>.995,
   "A jump from the leaning bark travels away from its surface")
  lean_measurements={"tilt_deg":lean,"largest_collision_gap_m":gap,"resize_drift_m":resize_drift,
   "rise_m":rise,"horizontal_travel_m":horizontal,
   "orbit_radians":real_turn,"orbit_axis_drift_m":drift,"max_pad_error_m":max_error,"jump_away_m":away}
 else:check(false,"The frog attaches for the leaning-tree orbit")
 tree=upright

func prepare_transfer(source:int,target:int,view:int)->Vector3:
 tree=game.woodland.trees[source]
 var direction:Vector3=game.woodland.trees[target].center-tree.center
 direction.y=0.0
 direction=direction.normalized()
 if not await approach(atan2(direction.x,direction.z),view):return Vector3.ZERO
 await step(126)
 return direction if pilot.mode=="CLIMB" and pilot.tree_index==source else Vector3.ZERO

func check_tree_transfers():
 var original=tree
 for scenario in [[21,22,0],[21,22,1],[21,22,2],[22,21,0]]:
  var source:int=scenario[0]
  var target:int=scenario[1]
  var view:int=scenario[2]
  var direction=await prepare_transfer(source,target,view)
  var label="%d to %d in %s"%[source,target,ExplorerCamera.NAMES[view]]
  if direction.is_zero_approx():
   check(false,"Frog reaches the launch side of trunk "+label)
   continue
  var launch=pilot.position
  pilot.request_action("jump")
  hold(Vector2(direction.x,direction.z) if view==0 else Vector2.UP)
  var airborne=pilot.mode=="LAND" and pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT
  var air_ticks=0
  var touched_ground=false
  var capture_step=INF
  for tick in 85:
   var previous=pilot.position
   await physics_frame
   air_ticks=tick+1
   touched_ground=touched_ground or pilot.is_on_floor() or pilot.jump_phase==FrogPilot.JumpPhase.LANDING
   if pilot.mode=="CLIMB":
    capture_step=pilot.position.distance_to(previous)
    break
  var caught_at=pilot.position
  var caught=pilot.mode=="CLIMB" and pilot.tree_index==target and not touched_ground
  check(airborne and caught and air_ticks>16 and capture_step<.085 and pilot.jump_phase==FrogPilot.JumpPhase.NONE,
   "Jump catches the next trunk in midair, "+label)
  await step(20)
  check(caught and pilot.mode=="CLIMB" and pilot.tree_index==target and pilot.position.y>caught_at.y+.17,
   "Continuing to hold the approach climbs the new trunk, "+label)
  transfer_measurements[label]={"air_ticks":air_ticks,"caught_midair":caught,
   "touched_ground":touched_ground,"capture_step_m":capture_step,
   "horizontal_distance_m":Vector2(caught_at.x-launch.x,caught_at.z-launch.z).length(),
   "height_after_capture_m":pilot.position.y-caught_at.y}

 var direction=await prepare_transfer(21,22,0)
 var touched=false
 if not direction.is_zero_approx():
  pilot.request_action("jump")
  controls.neutralize()
  for tick in 85:
   await physics_frame
   for i in pilot.get_slide_collision_count():
    var hit=pilot.get_slide_collision(i)
    if hit.get_normal().dot(direction)<-.75:touched=true
 check(touched and pilot.mode!="CLIMB","Contact with the next trunk needs held movement to catch it")
 transfer_measurements["released_input"]={"touched_trunk":touched,"mode":pilot.mode}
 tree=original

func on_perch(perch:MeshInstance3D)->bool:
 if not pilot.is_on_floor():return false
 var point=pilot.global_position
 var world=game.woodland as WoodlandWorld
 var hit=world.ground_hit(point+Vector3.UP*.06,point.y-.18,1,[pilot.get_rid()])
 return not hit.is_empty() and hit.collider.get_parent()==perch

func walk_to_perch_tip(perch:MeshInstance3D,foot:Vector3)->bool:
 controls.neutralize()
 pilot.arrive_at_default_size(foot+Vector3.UP*.05)
 await step(18)
 var axis=perch.global_basis.y
 var direction=Vector2(axis.x,axis.z).normalized()
 var half_length=(perch.mesh as CylinderMesh).height*.5
 var tip=perch.to_global(Vector3(0,half_length,0))
 hold(direction)
 for tick in 240:
  await physics_frame
  if not on_perch(perch):return false
  if Vector2(pilot.position.x-tip.x,pilot.position.z-tip.z).dot(direction)>=-.075:return true
 return false

func jump_from_perch(perch:MeshInstance3D,foot:Vector3,release_approach:bool)->Dictionary:
 if not await walk_to_perch_tip(perch,foot):return {}
 var target_index=WEST_BANK_NEIGHBOR
 var target_center:Vector3=game.woodland.trees[target_index].center
 var approach=Vector2(target_center.x-pilot.position.x,target_center.z-pilot.position.z).normalized()
 hold(approach)
 await step(4)
 var launch=pilot.position
 pilot.request_action("jump")
 var source=pilot.jump_source_tree
 var caught=false
 var released=false
 var touched_trunk=false
 var air_ticks=0
 for tick in 105:
  await physics_frame
  for slide in pilot.get_slide_collision_count():
   var hit=pilot.get_slide_collision(slide)
   if game.woodland.tree_index_for_collider(hit.get_collider())==target_index:touched_trunk=true
  if pilot.mode=="CLIMB":
   caught=pilot.tree_index==target_index
   break
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT:
   air_ticks+=1
   var gap=Vector2(target_center.x-pilot.position.x,target_center.z-pilot.position.z).length()
   if release_approach and not released and gap<.48:
    controls.neutralize()
    released=true
  elif air_ticks>0:break
 var arrival=pilot.position
 await step(20)
 return {"launch_tree":source,"caught":caught,"released":released,"touched_trunk":touched_trunk,
  "air_ticks":air_ticks,"horizontal_m":Vector2(arrival.x-launch.x,arrival.z-launch.z).length(),
  "rise_after_grab_m":pilot.position.y-arrival.y}

func ground_jump_at_neighbor()->bool:
 var target_index=WEST_BANK_NEIGHBOR
 var center:Vector3=game.woodland.trees[target_index].center
 var start=center+Vector3.RIGHT*.80
 start.y=game.woodland.ground_height(start.x,start.z)+.035
 controls.neutralize()
 pilot.arrive_at_default_size(start)
 await step(25)
 pilot.heading=-PI*.5
 hold(Vector2.LEFT)
 pilot.request_action("jump")
 if pilot.jump_phase!=FrogPilot.JumpPhase.CROUCH or pilot.jump_source_tree>=0:return false
 for tick in 58:
  await physics_frame
  if pilot.mode=="CLIMB":return false
  if pilot.jump_phase!=FrogPilot.JumpPhase.FLIGHT:continue
  for slide in pilot.get_slide_collision_count():
   var hit=pilot.get_slide_collision(slide)
   if game.woodland.tree_index_for_collider(hit.get_collider())==target_index:return true
 return false

func check_upper_perch(lower_foot:Vector3)->Dictionary:
 var world=game.woodland as WoodlandWorld
 var upper=world.get_node_or_null("ClimbableTree_14/UpperWestBankBranch") as MeshInstance3D
 var reached_tree=pilot.mode=="CLIMB" and pilot.tree_index==WEST_BANK_NEIGHBOR
 check(upper!=null and reached_tree,"The branch transfer reaches the tree with the upper perch")
 if upper==null or not reached_tree:return {}
 var upper_tree=world.trees[WEST_BANK_NEIGHBOR]
 var entry=WoodlandWorld.trunk_point(upper_tree,upper_tree.perch.entry)
 var floor=world.ground_hit(entry+Vector3.UP*.35,entry.y,1,[pilot.get_rid()])
 if floor.is_empty() or floor.collider.get_parent()!=upper:
  check(false,"The upper perch has a reachable walkable crown")
  return {}
 var climb_start=pilot.position.y
 var branch_height:float=floor.position.y
 hold(Vector2.UP)
 for tick in 130:
  if pilot.position.y>branch_height+.10:break
  await physics_frame
 var reached_height=pilot.position.y
 var local_entry:Vector3=upper_tree.perch.entry
 var bearing=atan2(local_entry.x,local_entry.z)
 for tick in 110:
  var angle=angle_difference(pilot.climb_angle,bearing)
  if absf(angle)<.05:break
  hold(Vector2.ZERO,signf(angle)*.6)
  await physics_frame
 check(pilot.mode=="CLIMB" and pilot.tree_index==WEST_BANK_NEIGHBOR and reached_height>branch_height+.10
  and absf(angle_difference(pilot.climb_angle,bearing))<.05,"Climbing and circling reaches the bark above the upper perch")

 hold(Vector2.DOWN)
 for tick in 100:
  await physics_frame
  if pilot.mode!="CLIMB":break
 await step(30)
 var landed=on_perch(upper) and pilot.mode=="LAND" and pilot.jump_phase==FrogPilot.JumpPhase.NONE
 var landed_at=pilot.position
 check(landed and landed_at.y>lower_foot.y+.50,"Climbing down lands on the higher branch without returning to the floor")
 var axis=upper.global_basis.y
 hold(Vector2(axis.x,axis.z).normalized())
 await step(105)
 var walked=Vector2(pilot.position.x-landed_at.x,pilot.position.z-landed_at.z).length()
 var walking_on_branch=on_perch(upper) and pilot.current_clip=="Slow_Walk"
 check(landed and walking_on_branch and walked>.60,"The upper branch supports a walk along its crown")
 var fly=await check_upper_perch_fly(world,upper)
 return {"branch_height_m":branch_height,"height_gain_m":landed_at.y-lower_foot.y,"landed":landed,
  "rise_on_trunk_m":reached_height-climb_start,"walked_m":walked,"walking_on_branch":walking_on_branch,"fly":fly}

func check_upper_perch_fly(world:WoodlandWorld,upper:MeshInstance3D)->Dictionary:
 controls.neutralize()
 await step(20)
 var fly_node=world.get_node_or_null("UpperPerchFly") as Node3D
 var fly_index=-1
 for index in world.flies.size():
  if world.flies[index].node==fly_node:fly_index=index;break
 check(fly_index>=0,"The upper perch has a fly in the same roster as the pond flies")
 if fly_index<0:return {}
 var fly=world.flies[fly_index]
 var range_m=pilot.metrics.tongue_range()
 var distance_m=pilot.eye_position().distance_to(fly_node.global_position)
 var target=pilot.fly_target()
 var below=fly_node.global_position
 below.y=world.ground_height(below.x,below.z)+.30
 check(world.nearest_fly(below,range_m)!=fly_index and target==fly_index and on_perch(upper)
  and game.marker.visible and game.marker.global_position.distance_to(fly_node.global_position)<.15,
  "An ordinary-size frog can target the canopy fly from the branch while the forest floor is out of range")
 var before=pilot.flies_caught
 var carried_frames=0
 var first_tongue_tick=0
 var impact_tick=0
 var jaw=pilot.skeleton.find_bone("FX-jaw")
 var closed_jaw=pilot.skeleton.get_bone_pose_rotation(jaw)
 var release_gape=0.0
 var impact_gape=0.0
 var longest_distance=0.0
 var shortest_distance=INF
 var tip_error=0.0
 var mouth_error=0.0
 var carried_after_contact=true
 var carried_snapshot={}
 var lan=game.party.lan
 var record=game.party.record_for(game)
 controls.pending.append("catch_fly")
 for tick in 47:
  await physics_frame
  if pilot.tongue.visible and first_tongue_tick==0:
   first_tongue_tick=tick+1
   release_gape=pilot.skeleton.get_bone_pose_rotation(jaw).angle_to(closed_jaw)
  if pilot.flies_caught>before and impact_tick==0:
   impact_tick=tick+1
   impact_gape=pilot.skeleton.get_bone_pose_rotation(jaw).angle_to(closed_jaw)
  if not pilot.carried_fly.visible:continue
  carried_frames+=1
  var prey=pilot.carried_fly.global_position
  var distance=prey.distance_to(pilot.tongue.to_global(Vector3.DOWN*.5))
  longest_distance=maxf(longest_distance,distance)
  shortest_distance=minf(shortest_distance,distance)
  tip_error=maxf(tip_error,prey.distance_to(pilot.tongue.to_global(Vector3.UP*.5)))
  mouth_error=maxf(mouth_error,pilot.tongue.to_global(Vector3.DOWN*.5).distance_to(pilot._tongue_origin()))
  carried_after_contact=carried_after_contact and pilot.flies_caught==before+1 and not fly_node.visible
  if carried_snapshot.is_empty():carried_snapshot=lan._snapshot(record)
 var scored=pilot.flies_caught==before+1
 var hidden=fly.respawn>0 and not fly_node.visible
 check(scored and hidden and not game.marker.visible and on_perch(upper),
  "The usual tongue action catches the canopy fly and increases the score once")
 var reached_mouth=carried_frames>=8 and carried_after_contact and longest_distance>.12 and shortest_distance<.045
 reached_mouth=reached_mouth and tip_error<.002 and not pilot.carried_fly.visible and not pilot.tongue.visible
 check(reached_mouth,"The captured fly stays on the tongue tip and disappears at the mouth")
 check(reached_mouth and mouth_error<.020,"The drawn tongue starts at the moving mouth during the perch catch")
 check(first_tongue_tick>=5 and first_tongue_tick<12 and impact_tick>=19 and impact_tick<=22 and release_gape>.20 and impact_gape>.28,
  "The mouth winds up before the tongue appears and the catch still lands in about one third of a second")
 var replica_ok=check_carried_fly_replica(lan,record,carried_snapshot)
 var wait_ticks=0
 for tick in 350:
  if fly.respawn<=0 and fly_node.visible:break
  await physics_frame
  wait_ticks=tick+1
 await step(2)
 var nearby=pilot.fly_target()==fly_index
 var near_home=fly_node.position.distance_to(fly.home)<.25
 var respawned=wait_ticks>200 and fly_node.visible and nearby and near_home and game.marker.visible
 check(respawned and pilot.flies_caught==before+1,"The fly respawns near the upper branch and can be targeted again")
 return {"distance_from_frog_m":distance_m,"scored_once":scored,"hidden_after_catch":hidden,
  "respawned_at_perch":respawned,"remaining_cooldown_ticks":wait_ticks,"carried_frames":carried_frames,
  "max_tip_error_m":tip_error,"max_mouth_anchor_error_m":mouth_error,"closest_to_mouth_m":shortest_distance,"reached_mouth":reached_mouth,
  "replica_ok":replica_ok,"first_tongue_tick":first_tongue_tick,"impact_tick":impact_tick,
  "release_gape_rad":release_gape,"impact_gape_rad":impact_gape}

func check_carried_fly_replica(lan,record:Dictionary,carried_snapshot:Dictionary)->bool:
 if not carried_snapshot.get("tongue_fly",false):
  check(false,"LAN snapshots attach the fly to the tongue and hide it after swallowing")
  return false
 var after=lan._snapshot(record)
 var original_layer=pilot.collision_layer
 var original_mask=pilot.collision_mask
 var original_warp=record.get("needs_warp",true)
 record.needs_warp=true
 lan._apply(record,carried_snapshot,1.0/60.0)
 var carries=pilot.carried_fly.visible and pilot.tongue.visible
 carries=carries and pilot.carried_fly.global_position.is_equal_approx(pilot.tongue.to_global(Vector3.UP*.5))
 carries=carries and is_zero_approx(float(carried_snapshot.clip_rate))
 carries=carries and is_equal_approx(pilot.player.current_animation_position,float(carried_snapshot.clip_time))
 record.needs_warp=true
 lan._apply(record,after,1.0/60.0)
 pilot.collision_layer=original_layer;pilot.collision_mask=original_mask;record.needs_warp=original_warp
 var replicated=carries and not pilot.carried_fly.visible and not after.has("tongue_fly")
 check(replicated,"LAN snapshots attach the fly to the tongue and hide it after swallowing")
 return replicated

func check_perch_transfers(perch:MeshInstance3D,foot:Vector3):
 var held=await jump_from_perch(perch,foot,false)
 check(held.get("launch_tree")==1 and held.get("caught",false) and held.get("touched_trunk",false) and held.get("air_ticks",0)>16,
  "Jumping from the branch reaches the neighboring trunk before landing")
 check(held.get("caught",false) and pilot.mode=="CLIMB" and held.get("rise_after_grab_m",0.0)>.13,
  "Holding the jump direction keeps the frog climbing from the branch transfer")
 var upper=await check_upper_perch(foot)
 var released=await jump_from_perch(perch,foot,true)
 check(released.get("launch_tree")==1 and released.get("released",false) and released.get("touched_trunk",false) and not released.get("caught",false),
  "Releasing movement before contact prevents a grab from the branch")
 var ground_jump=await ground_jump_at_neighbor()
 check(ground_jump,"A jump from the forest floor meets the same trunk without an airborne grab")
 return {"held":held,"released":released,"ground_jump_preserved":ground_jump,"upper_perch":upper}

func check_perch_return(perch:MeshInstance3D):
 var size=pilot.metrics.factor
 var label="%.2fx frog"%size
 var started_on_perch=on_perch(perch)
 var start=pilot.position
 var lowest=start.y
 var attachment_step=0.0
 hold(Vector2.RIGHT)
 for tick in 180:
  var previous=pilot.position
  await physics_frame
  lowest=minf(lowest,pilot.position.y)
  if pilot.mode=="CLIMB":
   attachment_step=previous.distance_to(pilot.position)
   break
 var contact=pilot.position
 var attached=pilot.mode=="CLIMB" and pilot.tree_index==1
 await step(20)
 var rise=pilot.position.y-contact.y
 var drop=start.y-lowest
 check(started_on_perch and attached and drop<.14*size and attachment_step<.075*size,
  "Walking back from the branch reaches the bark smoothly, "+label)
 check(attached and pilot.mode=="CLIMB" and pilot.current_clip=="Climb" and rise>.05*size,
  "The same held movement climbs above the perch, "+label)
 return {"started_on_perch":started_on_perch,"attached":attached,"drop_m":drop,"attachment_step_m":attachment_step,"rise_m":rise}

func check_perch_descent(perch:MeshInstance3D,velocity_command:=false):
 var size=pilot.metrics.factor
 var label="%.2fx frog"%size
 var start=pilot.position
 if velocity_command:
  controls.neutralize()
  controls.remote_velocity=Vector4(-pilot.metrics.climb_speed(),0,0,0)
  controls.velocity_until=Time.get_ticks_msec()/1000.0+15.0
  label+=" under velocity control"
 else:hold(Vector2.DOWN)
 var exited=false
 var visual_step=INF
 for tick in 80:
  var old_visual=pilot.visual_root.global_position+pilot.bark_pose_offset()
  await physics_frame
  if pilot.mode!="CLIMB":
   visual_step=old_visual.distance_to(pilot.visual_root.global_position)
   exited=true
   break
 var placed=pilot.position
 await step(30)
 var held_drift=pilot.position.distance_to(placed)
 var landed=exited and on_perch(perch) and pilot.mode=="LAND"
 check(landed and pilot.jump_phase==FrogPilot.JumpPhase.NONE and placed.y<start.y and visual_step<.05*size,
  "Climbing down steps onto the branch without a jump, "+label)
 check(landed and held_drift<.045*size and pilot.current_clip=="Living_Idle",
  "Holding the descent input keeps the frog on the branch, "+label)
 hold(Vector2.LEFT)
 await step(40)
 var walked=placed.x-pilot.position.x
 check(landed and on_perch(perch) and pilot.current_clip=="Slow_Walk" and walked>.10*size,
  "Steering outward walks along the branch after descending, "+label)
 return {"landed":landed,"descent_m":start.y-placed.y,"visual_step_m":visual_step,
  "held_drift_m":held_drift,"walked_m":walked}

func check_branch_perch():
 var perch=game.woodland.get_node_or_null("ClimbableTree_01/WestBankBranch") as MeshInstance3D
 check(perch!=null,"The leaning tree on the west bank has a branch perch")
 if perch==null:return
 var midpoint=perch.global_position
 var world=game.woodland as WoodlandWorld
 var hit=world.ground_hit(midpoint+Vector3.UP*.65,midpoint.y-.3,1,[pilot.get_rid()])
 var surface_ok=not hit.is_empty() and hit.collider.get_parent()==perch and hit.normal.y>.65
 check(surface_ok,"The visible branch has a walkable crown")
 if not surface_ok:return
 var original=tree
 tree=game.woodland.trees[1]
 pilot.select_species(4)
 if not await approach(-PI*.5,0):
  check(false,"The frog attaches below the branch perch")
  tree=original
  return
 var launch_height:float=hit.position.y-.24
 for tick in 340:
  if pilot.position.y>=launch_height:break
  await physics_frame
 var launch=pilot.position
 pilot.request_action("jump")
 hold(Vector2.LEFT)
 var apex=launch.y
 var landing_tick=0
 for tick in 115:
  await physics_frame
  apex=maxf(apex,pilot.position.y)
  if on_perch(perch):
   landing_tick=tick+1
   break
 check(landing_tick>14 and apex>hit.position.y+.055 and pilot.jump_phase==FrogPilot.JumpPhase.LANDING,
  "A jump from the leaning trunk lands on the branch perch")
 var landed=pilot.position
 await step(24)
 var walked=pilot.position
 check(landing_tick>0 and on_perch(perch) and pilot.current_clip=="Slow_Walk" and walked.x<landed.x-.16,
  "The frog can walk outward after landing on the branch")
 if landing_tick==0:
  controls.neutralize()
  tree=original
  return

 var returns={"default":await check_perch_return(perch)}
 var descents={"default":await check_perch_descent(perch)}
 var jumps=await check_perch_transfers(perch,walked)
 for factor in [.75,1.25]:
  controls.neutralize()
  pilot.arrive_at_default_size(walked+Vector3.UP*.05)
  await step(24)
  check(pilot.try_resize(factor),"The perch has space for a %.2fx frog"%factor)
  await step(60)
  returns["%.2fx"%factor]=await check_perch_return(perch)
  descents["%.2fx"%factor]=await check_perch_descent(perch,factor>1.0)

 controls.neutralize()
 pilot.arrive_at_default_size(walked+Vector3.UP*.05)
 await step(18)
 hold(Vector2.UP)
 await step(8)
 pilot.request_action("jump")
 var left_branch=false
 for tick in 115:
  await physics_frame
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT and not pilot.is_on_floor():left_branch=true
  if left_branch and pilot.is_on_floor():break
 check(left_branch and pilot.is_on_floor() and pilot.mode=="LAND" and pilot.position.y<landed.y-1.2,
  "A sideways hop from the branch lands on the woodland floor")
 var ground_landing_y=pilot.position.y
 if await approach(PI*.5,0):
  await step(300)
  var opposite_start=pilot.position
  hold(Vector2.DOWN)
  await step(64)
  check(opposite_start.y>hit.position.y and pilot.position.y<hit.position.y-.25 and pilot.mode=="CLIMB" and pilot.tree_index==1,
   "The frog can descend past branch height on the opposite side of the trunk")
 else:check(false,"The frog can descend past branch height on the opposite side of the trunk")
 perch_measurements={"branch_midpoint_y_m":hit.position.y,"launch_y_m":launch.y,"apex_y_m":apex,
  "branch_landing_tick":landing_tick,"walked_outward_m":landed.x-walked.x,
  "branch_landing_y_m":landed.y,"ground_landing_y_m":ground_landing_y,"return_to_trunk":returns,"descend_to_perch":descents,"jumps_to_neighbor":jumps}
 controls.neutralize()
 tree=original

func check_tree_frog_perch_grip():
 if "--starter-models" in OS.get_cmdline_user_args():return
 var perch=game.woodland.get_node("ClimbableTree_01/WestBankBranch") as MeshInstance3D
 var world=game.woodland as WoodlandWorld
 var branch:StaticBody3D=world.trees[1].perch.collider
 var branch_mesh=perch.mesh as CylinderMesh
 var to_branch=perch.global_transform.affine_inverse()
 var center=perch.global_position+Vector3.RIGHT*.35
 var hit=world.ground_hit(center+Vector3.UP*.70,center.y-.40,1,[pilot.get_rid()])
 if hit.is_empty() or hit.collider!=branch:
  check(false,"The branch grip checks have a walkable perch")
  return
 camera.view_mode=0
 for species in [3,4]:
  pilot.select_species(species)
  var name:String=FrogPilot.SPECIES[species].name
  hold(Vector2.ZERO)
  pilot.arrive_at_default_size(hit.position+Vector3.UP*.055)
  pilot.heading=-PI*.5
  await step(42)
  var rig=pilot.skeleton
  var plant=pilot.foot_plant
  var placed:Dictionary
  var outer_pads:Dictionary
  var measure=func():
   for limb in plant.limbs:
    if not limb.planted or limb.branch!=branch or limb.weight<.8:continue
    var pad=rig.global_transform*rig.get_bone_global_pose(limb.bark_tip)
    var normal=(pad.basis*limb.bark_pad_up).normalized()
    if pad.origin.distance_to(limb.anchor)<.025 and normal.dot(limb.branch_normal)>.87:
     placed[limb.bark_tip]=true
    if plant.standing:
     for digit in limb.grip_digits:
      var point=to_branch*rig.to_global(rig.get_bone_global_pose(digit.tip).origin)
      var gap=FrogPilot.FootPlant.branch_pad_gap(point,branch_mesh)
      if absf(gap-float(plant.bark_profile.clearance))<.004:outer_pads[digit.tip]=true
  rig.skeleton_updated.connect(measure)
  await step(3)
  check(on_perch(perch) and plant.limbs.all(func(limb):return limb.planted and limb.branch==branch)
   and placed.size()>=3,name+" settles its pads around the branch crown")
  check(outer_pads.size()>=(11 if species==3 else 12),
   name+" seats its outer pads along the curve of the branch")
  placed.clear()
  hold(Vector2.LEFT*.55)
  await step(100)
  rig.skeleton_updated.disconnect(measure)
  check(on_perch(perch) and pilot.current_clip=="Slow_Walk" and placed.size()==4,
   name+" rotates and plants all four pads in turn while walking on a branch")
  pilot.request_action("jump")
  check(plant.limbs.all(func(limb):return limb.branch==null),name+" releases its branch contacts on takeoff")
 controls.neutralize()

func check_tongue_anchors():
 controls.neutralize()
 pilot.reset_position()
 pilot.set_physics_process(false)
 var previous_species=pilot.species
 for species in FrogPilot.SPECIES.size():
  pilot.select_species(species)
  var file:String=FrogPilot.SPECIES[species].file
  var skel=pilot.skeleton
  var starter=pilot.model.get_meta("starter_model",false)
  if not starter:
   var tongue_mesh_names=["FrogTongue"]
   if file in ["bullfrog","whites"]:tongue_mesh_names=["StrikeTongue","TongueRoot"]
   elif file=="red_eye_original":tongue_mesh_names=["Articulated tongue"]
   var hidden=true
   for mesh_name in tongue_mesh_names:
    var authored_tongue=pilot.model.find_child(mesh_name,true,false) as MeshInstance3D
    hidden=hidden and authored_tongue!=null and not authored_tongue.is_visible_in_tree()
   check(hidden,"Only the aimed tongue can render during a catch for "+file)
  var reference_name="Tongue" if file=="red_eye_original" else "FX_tongue_1"
  if starter:reference_name="FX-jaw"
  var joint=skel.find_bone(reference_name)
  check(joint>=0 and pilot.tongue_anchor_bone==joint,"The mouth anchor binds to the authored feeding joint for "+file)
  if joint<0:continue
  var offset=Vector3(0,.003,.020) if starter else Vector3.ZERO
  pilot.player.play("Catch_Fly_Swallow")
  pilot.player.advance(0)
  var initial=pilot._tongue_origin()
  var travel=0.0
  var error=0.0
  for fraction in [.12,.28,.44]:
   pilot.player.seek(pilot.player.current_animation_length*fraction,true)
   var actual=pilot._tongue_origin()
   var expected=skel.to_global(skel.get_bone_global_pose(joint)*offset)
   error=maxf(error,expected.distance_to(actual))
   travel=maxf(travel,initial.distance_to(actual))
  check(error<.001 and travel>.004,"The tongue origin follows the animated jaw for "+file)
  var timing=check_feeding_pose_timing(file)
  mouth_anchor_measurements[file]={"joint":reference_name,"movement_m":travel,"max_error_m":error,"feeding_timing":timing}
 pilot.select_species(previous_species)
 pilot.set_physics_process(true)

func check_feeding_pose_timing(file:String)->Dictionary:
 var skel=pilot.skeleton
 var jaw=skel.find_bone("FX_jaw")
 if jaw<0:jaw=skel.find_bone("FX-jaw")
 if jaw<0:
  check(false,"The feeding pose follows the open jaw through release, impact and return for "+file)
  return {}
 pilot._sample_feed_pose(0.0)
 pilot.player.advance(.06)
 pilot.player.seek(0.0,true,true)
 var closed=skel.get_bone_pose_rotation(jaw)
 var gap=[]
 var pose_time=[]
 for elapsed in [.10,FrogPilot.TONGUE_IMPACT_TIME,.57]:
  pilot._sample_feed_pose(elapsed)
  gap.append(skel.get_bone_pose_rotation(jaw).angle_to(closed))
  pose_time.append(pilot.player.current_animation_position)
 var last_strike_pose=pilot.player.current_animation_position
 pilot._sample_feed_pose(pilot.feed_duration-.02)
 var finishes_swallow=pilot.player.current_animation_position>last_strike_pose
 check(gap[0]>.20 and gap[1]>.28 and gap[2]>.20 and finishes_swallow and pose_time[0]<pose_time[1] and pose_time[1]<pose_time[2],
  "The feeding pose follows the open jaw through release, impact and return for "+file)
 return {"jaw_angles_rad":gap,"clip_times_s":pose_time,"finishes_swallow":finishes_swallow}

func check_climbing_mouth_anchor():
 pilot.select_species(4)
 if not await approach(0.0,0):
  check(false,"The original red-eyed frog's mouth anchor follows its bark-aligned rig")
  return
 await step(55)
 controls.neutralize()
 await step(4)
 var skel=pilot.skeleton
 var joint=skel.find_bone("Tongue")
 var error=INF
 if joint>=0:
  var expected=skel.to_global(skel.get_bone_global_pose(joint).origin)+pilot.bark_pose_offset()
  error=pilot._tongue_origin().distance_to(expected)
 check(error<.001 and pilot.mode=="CLIMB","The original red-eyed frog's mouth anchor follows its bark-aligned rig")
 mouth_anchor_measurements["climbing_error_m"]=error

func measure_fly_flight(world:WoodlandWorld,fly:Dictionary)->Dictionary:
 var saved_time=world.elapsed
 var node:Node3D=fly.node
 var last=node.position
 var previous_left=0.0
 var peak_wing_motion=0.0
 var wing_symmetry_error=0.0
 var max_bank=0.0
 var envelope_error=0.0
 var min_speed=INF
 var max_speed=0.0
 var oriented_samples=0
 var heading_samples=0
 for tick in range(241):
  world.elapsed=saved_time+tick/60.0
  world._process(0)
  var offset:Vector3=(node.position-fly.home).abs()-WoodlandWorld.FLY_ORBIT
  envelope_error=maxf(envelope_error,maxf(offset.x,maxf(offset.y,offset.z)))
  var displacement=node.position-last
  if tick>0:
   var speed=displacement.length()*60.0
   min_speed=minf(min_speed,speed)
   max_speed=maxf(max_speed,speed)
   var planar_step=Vector2(displacement.x,displacement.z)
   if planar_step.length()>.0012:
    heading_samples+=1
    var forward=node.basis.z
    if Vector2(forward.x,forward.z).normalized().dot(planar_step.normalized())>.94:
     oriented_samples+=1
  last=node.position
  max_bank=maxf(max_bank,absf(node.rotation.z))
  var left:float=fly.left_wing.rotation.z
  var right:float=fly.right_wing.rotation.z
  if tick>0:peak_wing_motion=maxf(peak_wing_motion,absf(left-previous_left))
  wing_symmetry_error=maxf(wing_symmetry_error,absf(left+right))
  previous_left=left
 var sample_time=world.elapsed
 var expected=node.transform
 world.elapsed+=.393
 world._process(0)
 world.elapsed=sample_time
 world._process(0)
 var same_pose=node.transform.is_equal_approx(expected) and is_equal_approx(previous_left,float(fly.left_wing.rotation.z))
 world.elapsed=saved_time
 world._process(0)
 return {"min_speed_mps":min_speed,"max_speed_mps":max_speed,"heading_match":float(oriented_samples)/maxi(1,heading_samples),
  "max_bank_rad":max_bank,"peak_wing_motion_rad":peak_wing_motion,"wing_symmetry_error_rad":wing_symmetry_error,
  "envelope_error_m":envelope_error,"same_pose_at_same_time":same_pose}

func check_fly_flight():
 var world=game.woodland as WoodlandWorld
 var canopy=world.get_node_or_null("UpperPerchFly")
 var pond=world.flies[0].node
 for fly in world.flies:
  var node:Node3D=fly.node
  if node!=pond and node!=canopy:continue
  var label="pond" if node==pond else "upper perch"
  var proof=measure_fly_flight(world,fly)
  check(proof.envelope_error_m<.001 and proof.max_speed_mps>2.0*proof.min_speed_mps,
   "The "+label+" fly darts and slows within its home area")
  check(proof.heading_match>.95 and proof.max_bank_rad>.13,
   "The "+label+" fly faces its travel and banks through turns")
  check(proof.peak_wing_motion_rad>.65 and proof.wing_symmetry_error_rad<.001 and proof.same_pose_at_same_time,
   "The "+label+" fly flaps mirrored wings and reproduces its pose from the shared clock")
  flight_measurements[label]=proof

func check_obstructed_catches():
 var world=game.woodland as WoodlandWorld
 controls.neutralize()
 pilot.reset_position()
 await step(20)
 var origin=pilot._tongue_origin()
 var saved_flies=world.flies
 var was_processing=world.is_processing()
 world.set_process(false)
 var fixture=Node3D.new()
 world.add_child(fixture)
 var close_fly=Node3D.new()
 fixture.add_child(close_fly)
 close_fly.global_position=origin+Vector3.FORWARD*.73
 var other_fly=Node3D.new()
 fixture.add_child(other_fly)
 other_fly.global_position=origin+Vector3(-.52,0,-.82)
 var test_flies:Array[Dictionary]=[{"node":close_fly,"respawn":0.0},{"node":other_fly,"respawn":0.0}]
 world.flies=test_flies
 var blocker=StaticBody3D.new()
 fixture.add_child(blocker)
 blocker.global_position=origin+Vector3.FORWARD*.43
 var collision=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=Vector3(.25,.50,.06)
 collision.shape=box
 blocker.add_child(collision)

 await step(4)
 var farther_target=pilot.fly_target()==1 and game.marker.visible
 check(farther_target,"The catch prompt skips an obstructed fly in favor of a reachable fly")
 test_flies[1].respawn=1.0
 await step(3)
 var prompt_hidden=pilot.fly_target()<0 and not game.marker.visible
 var score=pilot.flies_caught
 controls.pending.append("catch_fly")
 await step(27)
 var blocked=prompt_hidden and pilot.flies_caught==score and not pilot.tongue.visible and test_flies[0].respawn==0.0
 check(blocked,"A solid obstacle hides the only target and prevents a catch")

 blocker.collision_layer=0
 for tick in 180:
  if pilot.action_timer<=0.0:break
  await physics_frame
 await step(2)
 var clear_prompt=pilot.fly_target()==0 and game.marker.visible
 controls.pending.append("catch_fly")
 await step(8)
 var extension_started=pilot.catch_timer>0.0 and pilot.tongue.visible
 blocker.collision_layer=1
 await step(26)
 var interrupted=clear_prompt and extension_started and pilot.catch_index<0 and pilot.flies_caught==score
 interrupted=interrupted and not pilot.tongue.visible and not pilot.carried_fly.visible and test_flies[0].respawn==0.0
 check(interrupted,"An obstacle entering the tongue path cancels a catch mid-strike")

 blocker.collision_layer=0
 for tick in 180:
  if pilot.action_timer<=0.0:break
  await physics_frame
 await step(2)
 controls.pending.append("catch_fly")
 await step(8)
 var reaching_fly=pilot.catch_timer>0.0 and pilot.tongue.visible
 close_fly.global_position=origin+Vector3.FORWARD*1.65
 await step(26)
 var escaped=reaching_fly and pilot.catch_index<0 and pilot.flies_caught==score and test_flies[0].respawn==0.0
 check(escaped,"A fly that leaves tongue range mid-strike remains uncaught")
 tongue_measurements={"farther_target":farther_target,"blocked":blocked,"interrupted":interrupted,"escaped":escaped}
 world.flies=saved_flies
 world.set_process(was_processing)
 fixture.queue_free()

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
 await check_tapered_trunk()
 await check_detach_and_override()
 await check_cadence()
 await check_bark_contact()
 await check_wide_bark_contact()
 await check_great_oak_bark_contact()
 await check_white_bark_contact()
 await check_climb_pose_transition()
 await check_base_pose_transition()
 await check_interrupted_climb_turn()
 await check_resize_at_trunk_ends()
 await check_leaning_tree()
 await check_tree_transfers()
 await check_branch_perch()
 await check_tree_frog_perch_grip()
 await check_fly_flight()
 await check_obstructed_catches()
 await check_tongue_anchors()
 await check_climbing_mouth_anchor()
 await check_blocked_cadence()
 controls.neutralize()
 if pilot.mode=="CLIMB":await check_replica_cadence()
 var report={"checks":checks,"failures":failures,"bark_measurements":bark_measurements,"climb_transitions":transition_measurements,"trunk_end_resize":resize_measurements,"trunk_taper":taper_measurements,"leaning_trunk":lean_measurements,"tree_transfers":transfer_measurements,"branch_perch":perch_measurements,"tongue_obstacles":tongue_measurements,"mouth_anchors":mouth_anchor_measurements,"fly_flight":flight_measurements,
  "scope":"Windows headless physics and injected controls"}
 var file=FileAccess.open("res://../state/climb_smoke.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(report,"\t")+"\n")
 file.close()
 print("CLIMB_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
