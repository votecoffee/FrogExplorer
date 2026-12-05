extends SkeletonModifier3D
## Ground contacts for the original red-eyed model's authored Slow_Walk.

const TIP_CLEARANCE_M = .0087
const FULL_CORRECTION_M = .055
const MAX_CORRECTION_M = .10

class Limb:
 var upper:int
 var joint:int
 var end:int
 var tip:int
 var phase_offset:float
 var planted=false
 var anchor=Vector3.ZERO
 var weight=0.0

var limbs:Array[Limb]=[]
var body_scale=1.0

func bind_rig(rig:Skeleton3D)->bool:
 for side in [".L",".R"]:
  var phase=0.0 if side==".L" else .5
  _bind_limb(rig,["DEF-upper_arm","DEF-forearm","DEF-hand","Digit_hand_3"+side+"_tip"],side,phase)
  _bind_limb(rig,["DEF-thigh","DEF-shin","DEF-tarsus","Digit_foot_3"+side+"_tip"],side,.5-phase)
 return limbs.size()==4

func _bind_limb(rig:Skeleton3D,names:Array[String],side:String,phase:float):
 var limb=Limb.new()
 limb.upper=rig.find_bone(names[0]+side)
 limb.joint=rig.find_bone(names[1]+side)
 limb.end=rig.find_bone(names[2]+side)
 limb.tip=rig.find_bone(names[3])
 if mini(mini(limb.upper,limb.joint),mini(limb.end,limb.tip))<0:return
 limb.phase_offset=phase
 limbs.append(limb)

func clear():
 for limb in limbs:
  limb.planted=false
  limb.weight=0.0

func sample_ground(pilot:CharacterBody3D,phase:float,size:float,delta:float):
 body_scale=size
 var rig=get_skeleton()
 var space=pilot.get_world_3d().direct_space_state
 for limb in limbs:
  var step=fposmod(phase+limb.phase_offset,1.0)
  if step<.5:
   limb.planted=false
   limb.weight=0.0
   continue
  if not limb.planted:
   var tip=rig.to_global(rig.get_bone_global_pose(limb.tip).origin)
   var query=PhysicsRayQueryParameters3D.create(tip+Vector3.UP*.065*size,
    tip-Vector3.UP*.085*size,pilot.collision_mask,[pilot.get_rid()])
   var floor_hit=space.intersect_ray(query)
   if floor_hit.is_empty() or floor_hit.normal.dot(Vector3.UP)<.65:continue
   limb.anchor=floor_hit.position+Vector3.UP*TIP_CLEARANCE_M*size
   limb.planted=true
  var envelope=smoothstep(.5,.57,step)*(1.0-smoothstep(.93,1.0,step))
  limb.weight=move_toward(limb.weight,envelope,delta*24.0)

func _process_modification_with_delta(_delta:float):
 var rig=get_skeleton()
 for limb in limbs:
  if not limb.planted or limb.weight<=0.0:continue
  _place_limb(rig,limb)

func _place_limb(rig:Skeleton3D,limb:Limb):
 var upper=rig.get_bone_global_pose(limb.upper)
 var joint=rig.get_bone_global_pose(limb.joint)
 var end=rig.get_bone_global_pose(limb.end)
 var tip=rig.get_bone_global_pose(limb.tip).origin
 var offset=rig.to_local(limb.anchor)-tip
 var correction=rig.to_global(tip).distance_to(limb.anchor)/body_scale
 var weight=limb.weight*(1.0-smoothstep(FULL_CORRECTION_M,MAX_CORRECTION_M,correction))
 if weight<=0.0:return
 var first=joint.origin-upper.origin
 var second=end.origin-joint.origin
 var first_length=first.length()
 var second_length=second.length()
 var reach=end.origin+offset*weight-upper.origin
 if reach.length_squared()<.00000001:return
 var axis=reach.normalized()
 # Keep the knee or elbow on the animated side of the limb.
 var pole=first-axis*first.dot(axis)
 if pole.length_squared()<.00000001:return
 var distance=clampf(reach.length(),absf(first_length-second_length)+.00005,
  first_length+second_length-.00005)
 var along=(first_length*first_length-second_length*second_length+distance*distance)/(2.0*distance)
 var bend=sqrt(maxf(0.0,first_length*first_length-along*along))
 var new_first=axis*along+pole.normalized()*bend
 var new_second=axis*distance-new_first
 upper.basis=Basis(Quaternion(first.normalized(),new_first.normalized()))*upper.basis
 joint.basis=Basis(Quaternion(second.normalized(),new_second.normalized()))*joint.basis
 joint.origin=upper.origin+new_first
 end.origin=joint.origin+new_second
 # The ankle and palm keep their authored orientation in skeleton space.
 rig.set_bone_global_pose(limb.upper,upper)
 rig.set_bone_global_pose(limb.joint,joint)
 rig.set_bone_global_pose(limb.end,end)
