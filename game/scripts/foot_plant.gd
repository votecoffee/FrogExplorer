extends SkeletonModifier3D
## Ground and bark contact for the calibrated frog rigs.

const TIP_CLEARANCE_M = .0087
const FULL_CORRECTION_M = .055
const MAX_CORRECTION_M = .10
const LIMB_REACH_MARGIN = .00005
const STANDING_SETTLE_TIME = .18
const BARK_SWING = .44
const BARK_SWING_LIFT = .030
const BARK_WIDE_RADII = Vector2(.60,1.0)
const BARK_ANKLE_ROLL_RADII = Vector2(.44,.64)
const BARK_REVERSE_SOLE_FADE = Vector2(deg_to_rad(140.0),deg_to_rad(175.0))
const BARK_HIND_TURN_SPEED = deg_to_rad(1950.0)
const BARK_HIND_REVERSE_TURN_SPEED = deg_to_rad(4200.0)
const BARK_PROFILES = {
 "whites":{
  "body":Vector2(-.079,-.170),"fore":Vector2(.115,.155),"hind":Vector2(.139,-.012),
  "clearance":.011,"cycle_m":.31,"pad_turn_degrees":48.0,
  "digit_bend_degrees":Vector2(-16.0,30.0),"trunk_digit_bend_degrees":Vector2(-24.0,24.0),
  "trunk_outer_toe_base_degrees":28.0,"trunk_hind_roll_degrees":96.0,
  "trunk_reverse_toe_base_degrees":40.0,"trunk_reverse_hind_roll_degrees":40.0,"trunk_reverse_ankle_roll_degrees":44.0,
  "trunk_reverse_hind_spread_m":.045,"trunk_reverse_hind_approach_m":.034},
 "red_eye_original":{
  "body":Vector2(.016,0.0),"fore":Vector2(.116,.130),"hind":Vector2(.105,-.045),
  "clearance":.016,"cycle_m":.46,"wide_cycle_m":.33,"pad_turn_degrees":28.0,"fore_reach_turn_degrees":24.0,
  "fore_facet_weight":.60,
  "digit_bend_degrees":Vector2(-24.0,32.0),"trunk_digit_bend_degrees":Vector2(-22.0,28.0)},
}
const TOAD_STRIDE = {
 "cycle_m":.15,"max_cycles_per_second":3.6,"stance_start":.25,"hind_phase_lead":.25,
 "fore_offset_m":.024,"hind_offset_m":.035,"fore_lift_m":.018,"hind_lift_m":.024,
 "fore_drop_m":Vector2(.029,-.004),"hind_drop_m":Vector2(.058,.058),"torso_drop_m":.036
}
const STRIDE_PROFILES = {
 "montane":{
  "cycle_m":.18,"max_cycles_per_second":3.1,"stance_start":.45,
  "fore_offset_m":.024,"hind_offset_m":.026,"fore_lift_m":.026,"hind_lift_m":.029,
  "fore_drop_m":Vector2(.076,.048),"hind_drop_m":Vector2(-.004,.010),
  "torso_drop_m":.06,"torso_pitch_degrees":10.0},
 "bullfrog":{
  "cycle_m":.25,"max_cycles_per_second":2.4,"stance_start":.44,
  "fore_offset_m":.04,"hind_offset_m":.04,"fore_lift_m":.023,"hind_lift_m":.028},
 "whites":{
  "cycle_m":.20,"max_cycles_per_second":3.0,"stance_start":.45,
  "fore_offset_m":.012,"hind_offset_m":.032,"fore_lift_m":.026,"hind_lift_m":.036},
 "toad":TOAD_STRIDE,
 "american_toad":TOAD_STRIDE
}

class Finger:
 var palm:int
 var knuckle:int
 var fan_axis:Vector3
 var bend_axis:Vector3
 var gather:float

class GripSurface:
 var height:float
 var sector:float
 var face_radii:Vector2

 func configure(length:float,bottom_radius:float,top_radius:float,sides:int):
  height=length
  sector=TAU/sides
  face_radii=Vector2(bottom_radius,top_radius)*cos(sector*.5)

 func gap(point:Vector3)->float:
  return facet_gap(point,height,sector,face_radii)

 func contact_normal(point:Vector3,edge_width:float)->Vector3:
  var angle=atan2(point.x,point.z)
  var fraction=fposmod(angle/sector,1.0)
  var face=angle+(.5-fraction)*sector
  var edge_angle=atan2(edge_width,Vector2(point.x,point.z).length())
  # Blend through a corner over the width of the contact.
  var near_edge=1.0-smoothstep(0.0,edge_angle,minf(fraction,1.0-fraction)*sector)
  var bearing=lerpf(face,angle,near_edge)
  return Vector3(sin(bearing),(face_radii.x-face_radii.y)/height,cos(bearing)).normalized()

 static func facet_gap(point:Vector3,length:float,facet_radians:float,radii:Vector2)->float:
  var fraction=point.y/length
  if fraction<0.0 or fraction>1.0:return INF
  var angle=(floorf(atan2(point.x,point.z)/facet_radians)+.5)*facet_radians
  return point.x*sin(angle)+point.z*cos(angle)-lerpf(radii.x,radii.y,fraction)

class GripDigit:
 var joint:int
 var tip:int
 var flex_axis:Vector3
 var base_joint=-1
 var base_surface_offset:=Vector3.ZERO

class Limb:
 var upper:int
 var joint:int
 var end:int
 var tip:int
 var joint_skin:=-1
 var end_skin:=-1
 var phase_offset:float
 var planted=false
 var was_swinging=false
 var anchor=Vector3.ZERO
 var weight=0.0
 var home=Vector3.ZERO
 var stride_target=Vector3.ZERO
 var swing_lift=0.0
 var rearward_offset=0.0
 var floor_drop=0.0
 var settle_from=Vector3.ZERO
 var bark_home=Vector2.ZERO
 var bark_step=0
 var bark_reach_turn=0.0
 var branch:StaticBody3D
 var branch_normal=Vector3.UP
 var bark_tip=-1
 var bark_pad_up=Vector3.UP
 var wrist_axis=Vector3.ZERO
 var wrist_flex=0.0
 var swing_clearance=0.0
 var swing_fold=0.0
 var fingers:Array[Finger]=[]
 var grip_digits:Array[GripDigit]=[]
 var outer_hind_toe:GripDigit
 var bark_approach_weight=0.0
 var bark_foot_rotation=Quaternion.IDENTITY
 var has_bark_foot_rotation=false

var limbs:Array[Limb]=[]
var digit_surface=GripSurface.new()
var body_scale=1.0
var stride_frame:Node3D
var stride_blend=0.0
var stride_playing=false
var standing=false
var stand_progress=0.0
var stand_origin=Vector3.ZERO
var stand_branch:StaticBody3D
var reseat_branch=false
var stand_contact_size=1.0
var cycle_distance=0.0
var max_cycles_per_second=0.0
var stance_start=.5
var torso=-1
var torso_drop=0.0
var torso_pitch=0.0
var torso_pitch_axis=Vector3.RIGHT
var bark_root=-1
var bark_profile:Dictionary
var bark_tree:Dictionary
var bark_origin=Vector3.ZERO
var bark_tangent=Vector3.ZERO
var bark_axis=Vector2.UP
var bark_phase=0.0
var bark_reversing=false
var bark_blend=0.0
var bark_cycle_distance=0.0
var bark_body_delta=Vector3.ZERO
var bark_grip=1.0

func bind_rig(rig:Skeleton3D,variant:String)->bool:
 bark_profile=BARK_PROFILES.get(variant,{})
 if not bark_profile.is_empty():bark_root=rig.find_bone("root")
 var profile:Dictionary=STRIDE_PROFILES.get(variant,{})
 if not profile.is_empty():
  cycle_distance=profile.cycle_m
  max_cycles_per_second=profile.max_cycles_per_second
  stance_start=profile.stance_start
  torso_drop=profile.get("torso_drop_m",0.0)
  torso_pitch=deg_to_rad(profile.get("torso_pitch_degrees",0.0))
  if torso_drop>0.0 or torso_pitch!=0.0:
   torso=rig.find_bone("DEF-spine")
   if torso<0:return false
 var hind_lead:float=profile.get("hind_phase_lead",.5)
 var fore_drop:Vector2=profile.get("fore_drop_m",Vector2.ZERO)
 var hind_drop:Vector2=profile.get("hind_drop_m",Vector2.ZERO)
 for side in [".L",".R"]:
  var side_index=0 if side==".L" else 1
  var phase=side_index*.5
  var hind_phase=fposmod(phase+hind_lead,1.0)
  var fore:Limb
  if cycle_distance>0.0:
   fore=_bind_limb(rig,["DEF-upper_arm","DEF-forearm","DEF-hand","DEF-f_toe"+side],
    side,phase,profile.fore_lift_m,profile.fore_offset_m,fore_drop[side_index])
   _bind_limb(rig,["DEF-thigh","DEF-shin","DEF-foot","DEF-r_toe"+side],
    side,hind_phase,profile.hind_lift_m,profile.hind_offset_m,hind_drop[side_index])
  else:
   fore=_bind_limb(rig,["DEF-upper_arm","DEF-forearm","DEF-hand","Digit_hand_3"+side+"_tip"],side,phase)
   _bind_limb(rig,["DEF-thigh","DEF-shin","DEF-tarsus","Digit_foot_3"+side+"_tip"],side,.5-phase)
  if fore and variant in ["whites","red_eye_original"]:_bind_hand(rig,fore,side,variant=="whites")
 if bark_root>=0 and limbs.size()==4:
  _bind_bark_pads(rig,variant=="whites")
 return limbs.size()==4

func _bind_bark_pads(rig:Skeleton3D,white:bool):
 for i in limbs.size():
  var limb=limbs[i]
  var fore=i%2==0
  limb.bark_home=bark_profile.fore if fore else bark_profile.hind
  if fore:limb.bark_reach_turn=deg_to_rad(bark_profile.get("fore_reach_turn_degrees",0.0))
  var side=".L" if i<2 else ".R"
  # The imported rigs name their left and right sides on opposite X axes.
  limb.bark_home.x*=signf(rig.get_bone_global_rest(limb.tip).origin.x)
  limb.bark_tip=limb.tip
  if white:
   var digit="DEF-f_middle.002" if fore else "DEF-r_middle.002"
   var pad=rig.find_bone(digit+side)
   if pad>=0:limb.bark_tip=pad
  var pad_rest=rig.get_bone_global_rest(limb.bark_tip)
  limb.bark_pad_up=(pad_rest.basis.inverse()*Vector3.UP).normalized()
  _bind_grip_digits(rig,limb,side,fore,white)

func _bind_grip_digits(rig:Skeleton3D,limb:Limb,side:String,fore:bool,white:bool):
 if white:
  var group="f" if fore else "r"
  for name in ["index","ring","pinky"]:
   var prefix="DEF-%s_%s" % [group,name]
   var digit=_bind_grip_digit(rig,limb,prefix+".001"+side,prefix+".002"+side)
   if digit and not fore and name=="pinky":_bind_outer_hind_toe(rig,limb,digit,side)
 else:
  var group="hand" if fore else "foot"
  for i in range(1,5 if fore else 6):
   if i==3:continue
   var prefix="Digit_%s_%d%s" % [group,i,side]
   _bind_grip_digit(rig,limb,prefix,prefix+"_tip")

func _bind_grip_digit(rig:Skeleton3D,limb:Limb,joint_name:String,tip_name:String)->GripDigit:
 var joint=rig.find_bone(joint_name)
 var tip=rig.find_bone(tip_name)
 if joint<0 or tip<0 or rig.get_bone_parent(tip)!=joint or tip==limb.bark_tip:return null
 var base=rig.get_bone_global_rest(joint)
 var ray=rig.get_bone_global_rest(tip).origin-base.origin
 var axis=(base.basis.inverse()*ray.cross(Vector3.DOWN)).normalized()
 if axis.is_zero_approx():return null
 var digit=GripDigit.new()
 digit.joint=joint
 digit.tip=tip
 digit.flex_axis=axis
 limb.grip_digits.append(digit)
 return digit

func _bind_outer_hind_toe(rig:Skeleton3D,limb:Limb,digit:GripDigit,side:String):
 var base=rig.find_bone("DEF-r_palm.004"+side)
 if base<0 or rig.get_bone_parent(digit.joint)!=base:return
 var center=limb.bark_tip
 while center>=0:
  if center==base:return
  center=rig.get_bone_parent(center)
 digit.base_joint=base
 var rest=rig.get_bone_global_rest(base)
 # Location of the rounded upper edge on White's fifth-toe mesh in the rest pose.
 var surface=Vector3(-.0002*signf(rest.origin.x),.0024,-.00065)
 digit.base_surface_offset=rest.basis.inverse()*surface
 limb.outer_hind_toe=digit

func climb_cycle_distance(fallback:float,normalized_radius:float=0.0)->float:
 var distance:float=bark_profile.get("cycle_m",fallback)
 var wide_distance:float=bark_profile.get("wide_cycle_m",distance)
 return lerpf(distance,wide_distance,smoothstep(BARK_WIDE_RADII.x,BARK_WIDE_RADII.y,normalized_radius))

func _bind_limb(rig:Skeleton3D,names:Array[String],side:String,phase:float,
 lift:float=0.0,offset:float=0.0,drop:float=0.0)->Limb:
 var limb=Limb.new()
 limb.upper=rig.find_bone(names[0]+side)
 limb.joint=rig.find_bone(names[1]+side)
 limb.end=rig.find_bone(names[2]+side)
 limb.tip=rig.find_bone(names[3])
 if mini(mini(limb.upper,limb.joint),mini(limb.end,limb.tip))<0:return null
 if bark_root>=0:
  var hind=names[1]=="DEF-shin"
  limb.joint_skin=_bind_bend_skin(rig,limb.joint,("DEF-knee_skin" if hind else "DEF-elbow_skin")+side)
  limb.end_skin=_bind_bend_skin(rig,limb.end,("DEF-ankle_skin" if hind else "DEF-wrist_skin")+side)
 limb.phase_offset=phase
 limb.swing_lift=lift
 limb.rearward_offset=offset
 limb.floor_drop=drop
 limbs.append(limb)
 return limb

func _bind_hand(rig:Skeleton3D,limb:Limb,side:String,white:bool):
 var wrist=rig.get_bone_global_rest(limb.end)
 var reach=rig.get_bone_global_rest(limb.tip).origin-wrist.origin
 limb.wrist_axis=(wrist.basis.inverse()*reach.cross(Vector3.DOWN)).normalized()
 limb.wrist_flex=deg_to_rad(16.0 if white else 14.0)
 limb.swing_clearance=.005 if white else .0018
 # The red-eye already gathers its fingers in the authored walk.
 if not white:return
 var heading=Vector3(reach.x,0.0,reach.z).normalized()
 var names=["index","middle","ring","pinky"]
 for i in names.size():
  var palm=rig.find_bone("DEF-f_palm.%03d%s" % [i+1,side])
  var knuckle=rig.find_bone("DEF-f_%s.001%s" % [names[i],side])
  var tip=rig.find_bone("DEF-f_%s.002%s" % [names[i],side])
  if mini(palm,mini(knuckle,tip))<0:continue
  var base=rig.get_bone_global_rest(palm)
  var middle=rig.get_bone_global_rest(knuckle)
  var tip_position=rig.get_bone_global_rest(tip).origin
  var ray=tip_position-wrist.origin
  var fan_angle=heading.signed_angle_to(Vector3(ray.x,0.0,ray.z),Vector3.UP)
  var finger=Finger.new()
  finger.palm=palm
  finger.knuckle=knuckle
  finger.fan_axis=(base.basis.inverse()*Vector3.UP).normalized()
  finger.bend_axis=(middle.basis.inverse()*(tip_position-middle.origin).cross(Vector3.DOWN)).normalized()
  finger.gather=clampf(-.43*fan_angle,-.25,.25)
  limb.fingers.append(finger)

func _bind_bend_skin(rig:Skeleton3D,driver:int,name:String)->int:
 var skin=rig.find_bone(name)
 if skin<0 or rig.get_bone_parent(skin)!=rig.get_bone_parent(driver):return -1
 return skin

func capture_standing_pose(rig:Skeleton3D,frame:Node3D,size:float):
 stride_frame=frame
 if torso_pitch!=0.0:
  torso_pitch_axis=(rig.global_basis.inverse()*frame.global_basis.x).normalized()
 for limb in limbs:
  var point=rig.to_global(rig.get_bone_global_pose(limb.tip).origin)
  limb.home=frame.to_local(point)/size
  limb.home.z-=limb.rearward_offset
  limb.home.y-=limb.floor_drop

func clear(fade_stride:bool=false):
 stride_playing=false
 standing=false
 stand_branch=null
 reseat_branch=false
 bark_tree={}
 bark_blend=0.0
 if not fade_stride:stride_blend=0.0
 for limb in limbs:
  limb.planted=false
  limb.was_swinging=false
  limb.has_bark_foot_rotation=false
  limb.bark_approach_weight=0.0
  limb.branch=null
  limb.weight=0.0
  limb.swing_fold=0.0

func _sample_hand_swing(limb:Limb,step:float):
 if limb.wrist_flex==0.0:return
 var progress=step/stance_start
 # Flex as the hand travels and reopen before the pads reach the ground.
 limb.swing_fold=smoothstep(.12,.39,progress)*(1.0-smoothstep(.53,.88,progress))

func _stride_target(limb:Limb,step:float)->Vector3:
 var half_stride=cycle_distance*(1.0-stance_start)*.5
 var target=limb.home
 if step<stance_start:
  var swing=step/stance_start
  var lift=sin(PI*swing)
  # Match the rearward stance velocity at both ends of the swing.
  var tangent=-cycle_distance*stance_start
  var tangent_weight=swing*(swing-1.0)*(2.0*swing-1.0)
  target.z+=lerpf(-half_stride,half_stride,smoothstep(0.0,1.0,swing))+tangent*tangent_weight
  target.y+=limb.swing_lift*lift*lift
 else:
  target.z+=lerpf(half_stride,-half_stride,(step-stance_start)/(1.0-stance_start))
 return target

func sample_ground(pilot:CharacterBody3D,world:WoodlandWorld,phase:float,size:float,delta:float,
 report_footfalls:=false,branch:StaticBody3D=null)->PackedVector3Array:
 if standing:clear(true)
 var footfalls=PackedVector3Array()
 var resized=not is_equal_approx(body_scale,size)
 body_scale=size
 var rig=get_skeleton()
 stride_playing=cycle_distance>0.0
 for limb in limbs:
  var step=fposmod(phase+limb.phase_offset,1.0)
  _sample_hand_swing(limb,step)
  if stride_playing:limb.stride_target=_stride_target(limb,step)
  if step<stance_start:
   limb.planted=false
   limb.branch=null
   limb.was_swinging=true
   limb.weight=0.0
   continue
  if resized or not limb.planted or limb.branch!=branch:
   var pad=limb.bark_tip if branch else limb.tip
   var tip=rig.to_global(rig.get_bone_global_pose(pad).origin)
   if stride_playing:tip=stride_frame.to_global(limb.stride_target*size)
   # The resized pose can keep its previous anchor while it is still in reach.
   if not limb.planted or limb.branch!=branch or tip.distance_to(limb.anchor)>MAX_CORRECTION_M*size:
    limb.weight=0.0
    var floor_hit=_find_floor(pilot,world,limb,tip,branch)
    var clearance=limb.home.y if stride_playing else TIP_CLEARANCE_M
    _set_floor_contact(limb,floor_hit,clearance,branch)
    if not limb.planted:continue
    if report_footfalls and limb.was_swinging:footfalls.append(floor_hit.position)
    limb.was_swinging=false
  var envelope=smoothstep(stance_start,stance_start+.07,step)*(1.0-smoothstep(.93,1.0,step))
  limb.weight=move_toward(limb.weight,envelope,delta*24.0)
 return footfalls

func _find_floor(pilot:CharacterBody3D,world:WoodlandWorld,limb:Limb,tip:Vector3,branch:StaticBody3D)->Dictionary:
 if branch:return _find_branch_surface(pilot,world,limb,tip,branch)
 var hit=world.ground_hit(tip+Vector3.UP*.065*body_scale,tip.y-.085*body_scale,
  pilot.collision_mask,[pilot.get_rid()])
 return hit if not hit.is_empty() and hit.normal.y>=.65 else {}

func _find_branch_surface(pilot:CharacterBody3D,world:WoodlandWorld,limb:Limb,tip:Vector3,branch:StaticBody3D)->Dictionary:
 # Keep the front-to-back step when it offers a reachable patch of bark.
 var rig=get_skeleton()
 var upper=rig.to_global(rig.get_bone_global_pose(limb.upper).origin)
 var joint=rig.to_global(rig.get_bone_global_pose(limb.joint).origin)
 var wrist=rig.to_global(rig.get_bone_global_pose(limb.end).origin)
 var pad=rig.to_global(rig.get_bone_global_pose(limb.bark_tip).origin)
 var reach_center=upper+pad-wrist
 var span=_limb_reach_limits(upper.distance_to(joint),joint.distance_to(wrist))
 var branch_axis=branch.global_basis.y
 var across=Vector3(branch_axis.z,0.0,-branch_axis.x).normalized()
 var along=Vector3(-across.z,0.0,across.x)
 var lateral=across*(tip-branch.global_position).dot(across)
 var shorter=(reach_center-tip).project(along).limit_length(.09*body_scale)
 var top=pilot.global_position.y+.18*body_scale
 var bottom=pilot.global_position.y-.19*body_scale
 var closest:Dictionary
 var best_error=INF
 for shift:Vector3 in [Vector3.ZERO,shorter,-shorter]:
  for inset:float in [0.0,.26,.51,.75]:
   var probe=tip+shift-lateral*inset
   probe.y=top
   var hit=world.ground_hit(probe,bottom,pilot.collision_mask,[pilot.get_rid()])
   if hit.is_empty() or hit.collider!=branch or hit.normal.y<.65:continue
   var candidate:Vector3=hit.position+hit.normal*float(bark_profile.clearance)*body_scale
   var reach=reach_center.distance_to(candidate)
   var error=absf(reach-clampf(reach,span.x,span.y))
   if error<.002*body_scale:return hit
   if error<best_error:
    best_error=error
    closest=hit
 return closest

func _set_floor_contact(limb:Limb,hit:Dictionary,clearance:float,branch:StaticBody3D):
 limb.planted=not hit.is_empty()
 limb.branch=branch if limb.planted else null
 if not limb.planted:return
 limb.branch_normal=hit.normal if branch else Vector3.UP
 var spacing:float=bark_profile.clearance if branch else clearance
 limb.anchor=hit.position+limb.branch_normal*spacing*body_scale

func sample_standing(pilot:CharacterBody3D,world:WoodlandWorld,size:float,delta:float,use_collision:bool=true,
 branch:StaticBody3D=null):
 if not stride_frame:return
 body_scale=size
 if not standing or stand_branch!=branch or stand_origin.distance_to(pilot.global_position)>.025*size:
  # A transfer can pick its first footholds while the pose still faces the trunk.
  reseat_branch=branch!=null
  _settle_feet(pilot,world,use_collision,branch)
 elif stand_progress>=1.0 and (reseat_branch or not is_equal_approx(stand_contact_size,size)):
  reseat_branch=false
  stand_contact_size=size
  if limbs.any(_standing_contact_needs_reseat):_settle_feet(pilot,world,use_collision,branch,true)
 stand_progress=minf(1.0,stand_progress+delta/STANDING_SETTLE_TIME)

func _standing_contact_needs_reseat(limb:Limb)->bool:
 if not limb.planted:return true
 var offset=limb.anchor-stride_frame.to_global(limb.home*body_scale)
 if Vector2(offset.x,offset.z).length()>MAX_CORRECTION_M*body_scale:return true
 # Rigs with a calibrated torso offset solve the legs after moving the torso.
 if torso>=0:return false
 var rig=get_skeleton()
 var upper=rig.get_bone_global_pose(limb.upper).origin
 var joint=rig.get_bone_global_pose(limb.joint).origin
 var end=rig.get_bone_global_pose(limb.end).origin
 var pad=limb.bark_tip if limb.branch else limb.tip
 var tip=rig.get_bone_global_pose(pad).origin
 var limits=_limb_reach_limits(upper.distance_to(joint),joint.distance_to(end))
 # The pad sits beyond the wrist or ankle, where the two-bone solve ends.
 var reach=upper.distance_to(rig.to_local(limb.anchor)-(tip-end))
 return reach<limits.x or reach>limits.y

func _settle_feet(pilot:CharacterBody3D,world:WoodlandWorld,use_collision:bool,branch:StaticBody3D,reseat:=false):
 var rig=get_skeleton()
 for limb in limbs:
  var neutral=stride_frame.to_global(limb.home*body_scale)
  var pad=limb.bark_tip if branch else limb.tip
  var tip=rig.to_global(rig.get_bone_global_pose(pad).origin)
  var was_walking=stride_playing or (not standing and limb.planted)
  var lift=limb.swing_clearance*limb.swing_fold*rig.global_basis.y
  if stride_playing:tip=tip.lerp(_walk_target(limb)+lift,stride_blend)
  elif standing and limb.planted:tip=_standing_target(limb)
  elif limb.planted:tip=tip.lerp(limb.anchor,_anchor_weight(limb,tip))
  else:tip+=lift
  limb.swing_fold=0.0
  limb.settle_from=tip
  if reseat and not _standing_contact_needs_reseat(limb):continue
  # Keep an existing reachable contact when the frog stops between steps.
  if was_walking and limb.planted and limb.branch==branch and limb.anchor.distance_to(neutral)<.10*body_scale:
   limb.weight=1.0
   continue
  var target=neutral
  if was_walking or (standing and not reseat):
   var planar=Vector3(tip.x-neutral.x,0.0,tip.z-neutral.z)
   target+=planar.limit_length(.08*body_scale)
  if use_collision:
   _set_floor_contact(limb,_find_floor(pilot,world,limb,target,branch),limb.home.y,branch)
  else:
   limb.planted=true
   limb.branch=null
   limb.anchor=target
  limb.weight=1.0 if limb.planted else 0.0
 stand_origin=pilot.global_position
 stand_branch=branch
 stand_contact_size=body_scale
 stand_progress=0.0
 standing=true
 stride_playing=false

func _standing_target(limb:Limb)->Vector3:
 return limb.settle_from.lerp(limb.anchor,smoothstep(0.0,1.0,stand_progress))

func _walk_target(limb:Limb)->Vector3:
 var target=stride_frame.to_global(limb.stride_target*body_scale)
 if not limb.planted:return target
 return target.lerp(limb.anchor,limb.weight if limb.branch else _anchor_weight(limb,target))

func sample_remote_stride(phase:float,size:float):
 if standing:clear(true)
 body_scale=size
 stride_playing=cycle_distance>0.0
 for limb in limbs:
  limb.planted=false
  limb.weight=0.0
  var step=fposmod(phase+limb.phase_offset,1.0)
  _sample_hand_swing(limb,step)
  if stride_playing:limb.stride_target=_stride_target(limb,step)

func sample_bark(tree:Dictionary,origin:Vector3,phase:float,size:float,distance_per_cycle:float,grip:float):
 if bark_root<0:return
 var local=WoodlandWorld.trunk_local_point(tree,origin)
 var up:Vector3=tree.basis.y
 var radial:Vector3=tree.basis*Vector3(local.x,0.0,local.z).normalized()
 var tangent=radial.cross(up)
 if bark_tree.is_empty():
  bark_axis=Vector2(0.0,1.0)
  bark_reversing=false
 elif not is_equal_approx(phase,bark_phase):
  var phase_step=phase-bark_phase
  bark_reversing=phase_step<0.0
  if absf(phase_step)>.5:
   for limb in limbs:
    limb.has_bark_foot_rotation=false
    limb.bark_approach_weight=0.0
  var travel=origin-bark_origin
  var step=Vector2(travel.dot(tangent),travel.dot(up))
  if step.length_squared()>.00000001:
   bark_axis=step.normalized()*signf(phase_step)
 bark_tree=tree
 bark_origin=origin
 var mount:Vector2=bark_profile.body*size
 bark_body_delta=WoodlandWorld.bark_point(tree,origin,mount.x)-origin+up*mount.y
 bark_tangent=tangent
 bark_phase=phase
 body_scale=size
 bark_cycle_distance=distance_per_cycle*size
 bark_grip=grip

func _place_on_bark(rig:Skeleton3D,delta:float):
 bark_blend=move_toward(bark_blend,bark_grip,delta*12.0)
 if bark_blend<=0.0:return
 var body=rig.get_bone_global_pose(bark_root)
 var to_rig=rig.global_basis.inverse()
 body.origin+=to_rig*(bark_body_delta*bark_blend)
 rig.set_bone_global_pose(bark_root,body)
 var up:Vector3=bark_tree.basis.y
 var radial=bark_tangent.cross(-up)
 var half_stride=bark_cycle_distance*(1.0-BARK_SWING)*.5
 var pad_clearance:float=bark_profile.clearance
 var turn_limit=deg_to_rad(bark_profile.pad_turn_degrees)
 var radius:float=bark_tree.radius
 digit_surface.configure(bark_tree.bark_height,radius,radius*WoodlandWorld.TRUNK_TOP_RATIO,WoodlandWorld.TRUNK_SIDES)
 var to_bark=Transform3D(bark_tree.basis,bark_tree.center).inverse()*rig.global_transform
 var digit_limits:Vector2=bark_profile.trunk_digit_bend_degrees*(PI/180.0)
 var toe_base_degrees:float=bark_profile.get("trunk_outer_toe_base_degrees",0.0)
 var hind_roll_degrees:float=bark_profile.get("trunk_hind_roll_degrees",0.0)
 var hind_turn_speed=BARK_HIND_TURN_SPEED
 var ankle_roll_limit=0.0
 if bark_reversing:
  hind_roll_degrees=bark_profile.get("trunk_reverse_hind_roll_degrees",0.0)
  if hind_roll_degrees>0.0:
   toe_base_degrees=bark_profile.get("trunk_reverse_toe_base_degrees",toe_base_degrees)
   hind_turn_speed=BARK_HIND_REVERSE_TURN_SPEED
   var height=WoodlandWorld.trunk_local_point(bark_tree,bark_origin).y
   var normalized_radius=WoodlandWorld.trunk_radius_at(bark_tree,height)/body_scale
   var narrow=1.0-smoothstep(BARK_ANKLE_ROLL_RADII.x,BARK_ANKLE_ROLL_RADII.y,normalized_radius)
   ankle_roll_limit=deg_to_rad(bark_profile.get("trunk_reverse_ankle_roll_degrees",0.0))*narrow
 var toe_base_limit=deg_to_rad(toe_base_degrees)
 var hind_roll_limit=deg_to_rad(hind_roll_degrees)
 var fore_facet_weight:float=bark_profile.get("fore_facet_weight",0.0)
 var reverse_hind_spread:float=bark_profile.get("trunk_reverse_hind_spread_m",0.0)
 var reverse_hind_approach:float=bark_profile.get("trunk_reverse_hind_approach_m",0.0)
 for limb in limbs:
  var phase=bark_phase+limb.phase_offset
  var step=fposmod(phase,1.0)
  var in_stance=step>=BARK_SWING
  var progress=(step-BARK_SWING)/(1.0-BARK_SWING) if in_stance else step/BARK_SWING
  var sweep=lerpf(half_stride,-half_stride,progress) if in_stance else lerpf(-half_stride,half_stride,smoothstep(0.0,1.0,progress))
  var offset=limb.bark_home*body_scale+bark_axis*sweep
  var side=signf(limb.bark_home.x)
  var descending_hind=limb.outer_hind_toe!=null and bark_reversing and reverse_hind_spread>0.0
  # Set the hind footholds farther around the trunk as the descent moves sideways.
  if descending_hind:
   offset.x+=side*body_scale*absf(bark_axis.x)*reverse_hind_spread
  # Keep swing targets on their own side of the torso during a sideways step.
  offset.x=side*maxf(.024*body_scale,offset.x*side)
  var clearance=pad_clearance if in_stance else pad_clearance+BARK_SWING_LIFT*pow(sin(progress*PI),2)
  var target=WoodlandWorld.bark_point(bark_tree,bark_origin+bark_tangent*offset.x+up*offset.y,clearance*body_scale)
  if in_stance:
   var stroke=floori(phase)
   if not limb.planted or limb.bark_step!=stroke:
    limb.anchor=target
    limb.bark_step=stroke
   limb.planted=true
   var hold=smoothstep(0.0,.12,progress)*(1.0-smoothstep(.88,1.0,progress))
   hold*=1.0-smoothstep(FULL_CORRECTION_M,MAX_CORRECTION_M,target.distance_to(limb.anchor)/body_scale)
   target=target.lerp(limb.anchor,hold)
  else:limb.planted=false
  # Follow the curvature with the whole foot, then settle the pad face at contact.
  var settled=smoothstep(0.0,.18,progress)*(1.0-smoothstep(.78,1.0,progress)) if in_stance else 0.0
  var local=WoodlandWorld.trunk_local_point(bark_tree,target)
  var local_normal=Vector3(local.x,0.0,local.z)
  if limb.outer_hind_toe and reverse_hind_approach>0.0:
   if descending_hind:
    # Keep the foot clear across the reverse swing boundary, then follow the landing curve down.
    var approach=smoothstep(.87,.93,step) if in_stance else 1.0-smoothstep(0.0,.16,step)
    limb.bark_approach_weight=minf(approach,limb.bark_approach_weight+delta*30.0)
   else:
    # Lower the raised foot gradually when the climb changes direction.
    limb.bark_approach_weight=move_toward(limb.bark_approach_weight,0.0,delta*18.0)
   target+=bark_tree.basis*local_normal.normalized()*(limb.bark_approach_weight*reverse_hind_approach*body_scale)
  if limb.bark_reach_turn>0.0 and fore_facet_weight>0.0 and settled>0.0:
   var normalized_radius=WoodlandWorld.trunk_radius_at(bark_tree,local.y)/body_scale
   var broad=smoothstep(BARK_WIDE_RADII.x,BARK_WIDE_RADII.y,normalized_radius)
   if broad>0.0:
    var face=digit_surface.contact_normal(local,.018*body_scale)
    local_normal=local_normal.normalized().slerp(face,settled*broad*fore_facet_weight)
  var normal:Vector3=bark_tree.basis*local_normal
  var normal_in_rig=(to_rig*normal).normalized()
  var pad_turn=Quaternion((to_rig*radial).normalized(),normal_in_rig)
  var target_in_rig=rig.to_local(target)
  var rolls_hind_foot=limb.outer_hind_toe!=null and hind_roll_limit>0.0 and not digit_limits.is_zero_approx()
  if in_stance:
   var pad=rig.get_bone_global_pose(limb.bark_tip)
   var authored=pad_turn*(pad.basis*limb.bark_pad_up).normalized()
   var error=authored.angle_to(normal_in_rig)
   if error>.0001:
    var align=Quaternion(authored,normal_in_rig)
    var turn_weight=settled*minf(1.0,turn_limit/error)
    # The shortest sole turn can change direction abruptly near opposite normals.
    if descending_hind:
     turn_weight*=1.0-smoothstep(BARK_REVERSE_SOLE_FADE.x,BARK_REVERSE_SOLE_FADE.y,error)
    var turn=Quaternion.IDENTITY.slerp(align,turn_weight)
    pad_turn=_limit_pad_turn(rig,limb,target_in_rig,pad.origin,pad_turn,turn)
   if limb.bark_reach_turn>0.0 and settled>.001 and bark_blend>=.9999:
    pad_turn=_turn_hand_to_reach(rig,limb,target_in_rig,pad.origin,pad_turn,normal_in_rig,to_bark,settled*limb.bark_reach_turn)
   if rolls_hind_foot and settled>.001:
    pad_turn=_roll_hind_foot_on_bark(rig,limb,target_in_rig,pad_turn,to_bark,settled*hind_roll_limit)
  if rolls_hind_foot and bark_blend>=.9999:
   pad_turn=_smooth_bark_hind_turn(rig,limb,target_in_rig,pad_turn,delta,hind_turn_speed)
   if ankle_roll_limit>0.0 and settled>.001:
    # The reverse stroke enters stance at high phase. Let the pad take weight before lifting the outer edge.
    var ankle_load=settled*(1.0-smoothstep(.82,.88,step))
    pad_turn=_roll_hind_edge_about_ankle(rig,limb,target_in_rig,pad_turn,to_bark,ankle_load*ankle_roll_limit)
  else:limb.has_bark_foot_rotation=false
  _place_limb(rig,limb,target_in_rig,bark_blend,pad_turn,limb.bark_tip)
  if settled>0.0:
   var center=rig.to_global(rig.get_bone_global_pose(limb.bark_tip).origin)
   var contact=1.0-smoothstep(.014,.038,center.distance_to(target)/body_scale)
   var pressure=settled*bark_blend*contact
   _place_surface_digits(rig,limb,to_bark,pressure,digit_limits)
   if limb.outer_hind_toe and toe_base_limit>0.0 and not digit_limits.is_zero_approx():
    _lift_outer_hind_toe(rig,limb.outer_hind_toe,to_bark,pressure,toe_base_limit)

func _turn_hand_to_reach(rig:Skeleton3D,limb:Limb,target:Vector3,pad:Vector3,pad_turn:Quaternion,
 normal:Vector3,to_bark:Transform3D,limit:float)->Quaternion:
 var shoulder=rig.get_bone_global_pose(limb.upper).origin
 var elbow=rig.get_bone_global_pose(limb.joint).origin
 var wrist=rig.get_bone_global_pose(limb.end).origin
 var limits=_limb_reach_limits(shoulder.distance_to(elbow),elbow.distance_to(wrist))
 var maximum=maxf(limits.x,limits.y*.996)
 var contact_ray=target-shoulder
 var offset=pad_turn*(pad-wrist)
 var wrist_ray=contact_ray-offset
 if wrist_ray.length_squared()<=maximum*maximum:return pad_turn
 # Turn in the plane of the bark to bring the wrist closer while the pad stays seated.
 var planar_offset=offset.slide(normal)
 var planar_contact=contact_ray.slide(normal)
 var length_product=planar_offset.length()*planar_contact.length()
 if length_product<.000001:return pad_turn
 # The radial part of the wrist reach stays fixed during the turn.
 var axial=wrist_ray.dot(normal)
 var minimum_cosine=(planar_offset.length_squared()+planar_contact.length_squared()+axial*axial-maximum*maximum)/(2.0*length_product)
 var angle=planar_offset.signed_angle_to(planar_contact,normal)
 var turn=minf(limit,absf(angle)-acos(clampf(minimum_cosine,-1.0,1.0)))
 if turn<=.0001:return pad_turn
 var center=to_bark*target
 for fraction:float in [1.0,.5,.25]:
  var candidate=Quaternion(normal,signf(angle)*turn*fraction)*pad_turn
  if _pad_turn_keeps_contact(rig,limb,center,pad,to_bark.basis,pad_turn,candidate):return candidate
 return pad_turn

func _roll_hind_foot_on_bark(rig:Skeleton3D,limb:Limb,target:Vector3,pad_turn:Quaternion,
 to_bark:Transform3D,limit:float)->Quaternion:
 var pad=rig.get_bone_global_pose(limb.bark_tip)
 var center=to_bark*pad.origin.lerp(target,bark_blend)
 var original=Quaternion.IDENTITY.slerp(pad_turn,bark_blend)
 var outer_root=rig.get_bone_global_pose(limb.outer_hind_toe.base_joint).origin
 var root_ray=to_bark.basis*(original*(outer_root-pad.origin))
 var root_gap=digit_surface.gap(center+root_ray)
 var minimum_gap=0.0 if bark_reversing else -.010*body_scale
 if not is_finite(root_gap) or root_gap>=minimum_gap:return pad_turn
 var outward=Vector3(center.x,0.0,center.z).normalized()
 var pad_face=(pad.basis*limb.bark_pad_up).normalized()
 var face=(to_bark.basis*(original*pad_face)).normalized()
 # The reverse stroke lifts the outer edge around the planted pad.
 var axis=root_ray.cross(outward).normalized() if bark_reversing else face.cross(outward).normalized()
 if axis.is_zero_approx():axis=root_ray.cross(outward).normalized()
 if axis.is_zero_approx():return pad_turn
 var maximum=limit if bark_reversing else minf(limit,face.angle_to(outward))
 var roll=_surface_digit_bend(center,root_ray,axis,root_gap,0.0,Vector2(0.0,maximum))
 var rig_axis=(to_bark.basis.inverse()*axis).normalized()
 var face_before=face.dot(outward)
 for fraction:float in [1.0,.5,.25]:
  var turn=Quaternion(rig_axis,roll*fraction)
  var candidate=_limit_pad_turn(rig,limb,target,pad.origin,pad_turn,turn)
  var rolled=Quaternion.IDENTITY.slerp(candidate,bark_blend)
  if not bark_reversing:
   var raised=to_bark.basis*(rolled*(outer_root-pad.origin))
   var face_after=(to_bark.basis*(rolled*pad_face)).normalized().dot(outward)
   if digit_surface.gap(center+raised)<=root_gap+.001*body_scale or face_after<minf(.82,face_before):continue
  if _pad_turn_keeps_contact(rig,limb,center,pad.origin,to_bark.basis,original,rolled):return candidate
 return pad_turn

func _roll_hind_edge_about_ankle(rig:Skeleton3D,limb:Limb,target:Vector3,pad_turn:Quaternion,
 to_bark:Transform3D,limit:float)->Quaternion:
 if limit<=.0001:return pad_turn
 var pad=rig.get_bone_global_pose(limb.bark_tip).origin
 var ankle=rig.get_bone_global_pose(limb.end).origin
 var digit=limb.outer_hind_toe
 var toe=rig.get_bone_global_pose(digit.base_joint)
 var center=to_bark*target
 var root_ray=to_bark.basis*(pad_turn*(toe.origin-pad))
 var surface_ray=to_bark.basis*(pad_turn*(toe*digit.base_surface_offset-pad))
 var root_gap=digit_surface.gap(center+root_ray)
 var surface_gap=digit_surface.gap(center+surface_ray)
 var root_clearance=.002*body_scale
 var surface_clearance=.00025*body_scale
 var root_needs_roll=is_finite(root_gap) and root_gap<root_clearance
 var surface_needs_roll=is_finite(surface_gap) and surface_gap<surface_clearance
 if not root_needs_roll and not surface_needs_roll:return pad_turn
 # Turning about the ankle-to-pad line leaves both the ankle and the foothold fixed.
 var rig_axis=(pad_turn*(ankle-pad)).normalized()
 var axis=(to_bark.basis*rig_axis).normalized()
 var outward=digit_surface.contact_normal(center,.018*body_scale)
 var direction=1.0 if axis.cross(root_ray).dot(outward)>=0.0 else -1.0
 var limits=Vector2(0.0,limit)
 var roll=0.0
 if root_needs_roll:
  roll=_surface_digit_bend(center,root_ray,axis*direction,root_gap,root_clearance,limits)
 if surface_needs_roll:
  var surface_roll=_surface_digit_bend(center,surface_ray,axis*direction,surface_gap,surface_clearance,limits)
  roll=maxf(roll,surface_roll)
 if roll<=.0001:return pad_turn
 for fraction:float in [1.0,.5,.25]:
  var candidate=Quaternion(rig_axis,direction*roll*fraction)*pad_turn
  if _pad_turn_keeps_contact(rig,limb,center,pad,to_bark.basis,pad_turn,candidate):return candidate
 return pad_turn

func _smooth_bark_hind_turn(rig:Skeleton3D,limb:Limb,target:Vector3,turn:Quaternion,delta:float,speed:float)->Quaternion:
 var ankle=rig.get_bone_global_pose(limb.end).basis.orthonormalized().get_rotation_quaternion()
 var desired=(turn*ankle).normalized()
 var applied=turn
 if limb.has_bark_foot_rotation:
  # Ease the foot frame itself so authored ankle motion cannot snap the roll on release.
  var previous=limb.bark_foot_rotation
  var angle=previous.angle_to(desired)
  var weight=minf(1.0,speed*delta/maxf(angle,.000001))
  if weight<1.0:
   var eased=previous.slerp(desired,weight)
   var pad=rig.get_bone_global_pose(limb.bark_tip).origin
   applied=_limit_pad_turn(rig,limb,target,pad,turn,eased*desired.inverse())
 limb.bark_foot_rotation=(applied*ankle).normalized()
 limb.has_bark_foot_rotation=true
 return applied

func _pad_turn_keeps_contact(rig:Skeleton3D,limb:Limb,center:Vector3,pad:Vector3,
 to_bark:Basis,original:Quaternion,turned:Quaternion)->bool:
 for digit in limb.grip_digits:
  var ray=rig.get_bone_global_pose(digit.tip).origin-pad
  var before=digit_surface.gap(center+to_bark*(original*ray))
  var after=digit_surface.gap(center+to_bark*(turned*ray))
  if after<minf(0.0,before)-.002*body_scale:return false
 return true

func _limit_pad_turn(rig:Skeleton3D,limb:Limb,target:Vector3,pad:Vector3,base:Quaternion,turn:Quaternion)->Quaternion:
 var upper=rig.get_bone_global_pose(limb.upper).origin
 var joint=rig.get_bone_global_pose(limb.joint).origin
 var end=rig.get_bone_global_pose(limb.end).origin
 var limits=_limb_reach_limits(upper.distance_to(joint),joint.distance_to(end))
 var offset=base*(pad-end)
 var original=(target-upper-offset).length()
 var folded=(target-upper-turn*offset).length()
 var original_error=absf(original-clampf(original,limits.x,limits.y))
 if absf(folded-clampf(folded,limits.x,limits.y))<=original_error:return turn*base
 # The arc length bounds how far the rotation can move the wrist target.
 var spare=minf(original-limits.x,limits.y-original)
 var arc=turn.get_angle()*offset.length()
 return Quaternion.IDENTITY.slerp(turn,clampf(spare/maxf(arc,.000001),0.0,1.0))*base

func _process_modification_with_delta(delta:float):
 var rig=get_skeleton()
 if not bark_tree.is_empty():
  _place_on_bark(rig,delta)
  return
 if standing or cycle_distance>0.0:
  stride_blend=move_toward(stride_blend,1.0 if stride_playing or standing else 0.0,delta*12.0)
  if stride_blend<=0.0:return
  if torso>=0:
   var pose=rig.get_bone_global_pose(torso)
   var lowered=rig.to_global(pose.origin)-Vector3.UP*torso_drop*body_scale*stride_blend
   pose.origin=rig.to_local(lowered)
   if torso_pitch!=0.0:
    pose.basis=Basis(torso_pitch_axis,torso_pitch*stride_blend)*pose.basis
   rig.set_bone_global_pose(torso,pose)
  for limb in limbs:
   if standing and not limb.planted:continue
   var target=_standing_target(limb) if standing else _walk_target(limb)
   if limb.planted and limb.branch:
    var pressure=limb.weight
    if standing:pressure=smoothstep(0.0,1.0,stand_progress) if reseat_branch else 1.0
    _place_branch_limb(rig,limb,rig.to_local(target),stride_blend,pressure)
   else:_place_walking_limb(rig,limb,rig.to_local(target),stride_blend)
  return
 for limb in limbs:
  if limb.planted and limb.weight>0.0:
   var target=rig.to_local(limb.anchor)
   if limb.branch:_place_branch_limb(rig,limb,target,limb.weight,limb.weight)
   else:
    var tip=rig.to_global(rig.get_bone_global_pose(limb.tip).origin)
    _place_limb(rig,limb,target,_anchor_weight(limb,tip))
  elif limb.swing_fold>0.0:
   _place_walking_limb(rig,limb,rig.get_bone_global_pose(limb.tip).origin,1.0)

func _place_branch_limb(rig:Skeleton3D,limb:Limb,target:Vector3,weight:float,pressure:float):
 var pad=rig.get_bone_global_pose(limb.bark_tip)
 var normal=(rig.global_basis.inverse()*limb.branch_normal).normalized()
 var authored=(pad.basis*limb.bark_pad_up).normalized()
 var angle=authored.angle_to(normal)
 var turn=Quaternion.IDENTITY
 if angle>.0001:
  var maximum=deg_to_rad(bark_profile.pad_turn_degrees)
  turn=Quaternion.IDENTITY.slerp(Quaternion(authored,normal),pressure*minf(1.0,maximum/angle))
 turn=_limit_pad_turn(rig,limb,target,pad.origin,Quaternion.IDENTITY,turn)
 _place_limb(rig,limb,target,weight,turn,limb.bark_tip)
 _place_branch_digits(rig,limb,weight*pressure)

func _place_branch_digits(rig:Skeleton3D,limb:Limb,pressure:float):
 if pressure<=.001 or not is_instance_valid(limb.branch):return
 var support=limb.branch.get_parent() as MeshInstance3D
 if not support:return
 var mesh=support.mesh as CylinderMesh
 if not mesh:return
 digit_surface.configure(mesh.height,mesh.bottom_radius,mesh.top_radius,mesh.radial_segments)
 var to_branch=support.global_transform.affine_inverse()*rig.global_transform
 to_branch.origin.y+=mesh.height*.5
 var limits:Vector2=bark_profile.digit_bend_degrees*(PI/180.0)
 _place_surface_digits(rig,limb,to_branch,pressure,limits)

func _place_surface_digits(rig:Skeleton3D,limb:Limb,to_surface:Transform3D,pressure:float,limits:Vector2):
 if pressure<=.001 or limits.is_zero_approx():return
 var clearance:float=bark_profile.clearance*body_scale
 for digit in limb.grip_digits:
  var joint=to_surface*rig.get_bone_global_pose(digit.joint)
  var pad=to_surface*rig.get_bone_global_pose(digit.tip).origin
  var ray=pad-joint.origin
  var gap=digit_surface.gap(pad)
  if not is_finite(gap) or absf(clearance-gap)<.0015*body_scale:continue
  var axis=(joint.basis*digit.flex_axis).normalized()
  var bend=_surface_digit_bend(joint.origin,ray,axis,gap,clearance,limits)*pressure
  if is_zero_approx(bend):continue
  var bent_ray=Quaternion(axis,bend)*ray
  var bent_gap=digit_surface.gap(joint.origin+bent_ray)
  if not is_finite(bent_gap) or absf(clearance-bent_gap)>absf(clearance-gap):continue
  var shaft=digit_surface.gap(joint.origin+ray*.5)
  var bent_shaft=digit_surface.gap(joint.origin+bent_ray*.5)
  if bent_shaft<minf(0.0,shaft)-.0005*body_scale:continue
  var authored=rig.get_bone_pose_rotation(digit.joint)
  rig.set_bone_pose_rotation(digit.joint,authored*Quaternion(digit.flex_axis,bend))

func _lift_outer_hind_toe(rig:Skeleton3D,digit:GripDigit,to_bark:Transform3D,pressure:float,limit:float):
 if pressure<=.001:return
 var pad=to_bark*rig.get_bone_global_pose(digit.tip).origin
 var gap=digit_surface.gap(pad)
 var clearance=float(bark_profile.clearance)*.75*body_scale
 if not is_finite(gap) or gap>=clearance:return
 var base=to_bark*rig.get_bone_global_pose(digit.base_joint)
 var ray=pad-base.origin
 # Swing the metatarsal toward the outside of the trunk without twisting the toe.
 var outward=Vector3(pad.x,0.0,pad.z)
 var axis=ray.cross(outward).normalized()
 if axis.is_zero_approx():return
 var fade=1.0-smoothstep(0.0,clearance,gap)
 var bend=_surface_digit_bend(base.origin,ray,axis,gap,clearance,Vector2(0.0,limit))*pressure*fade
 if is_zero_approx(bend):return
 var turn=Quaternion(axis,bend)
 var raised_gap=digit_surface.gap(base.origin+turn*ray)
 if not is_finite(raised_gap) or raised_gap<=gap:return
 var knuckle=to_bark*rig.get_bone_global_pose(digit.joint).origin
 for shaft:Vector3 in [base.origin.lerp(knuckle,.5),knuckle,knuckle.lerp(pad,.5)]:
  var before=digit_surface.gap(shaft)
  var after=digit_surface.gap(base.origin+turn*(shaft-base.origin))
  if after<minf(0.0,before)-.0005*body_scale:return
 var local_axis=(base.basis.inverse()*axis).normalized()
 var authored=rig.get_bone_pose_rotation(digit.base_joint)
 rig.set_bone_pose_rotation(digit.base_joint,authored*Quaternion(local_axis,bend))

static func branch_pad_gap(point:Vector3,mesh:CylinderMesh)->float:
 point.y+=mesh.height*.5
 var sector=TAU/mesh.radial_segments
 var radii=Vector2(mesh.bottom_radius,mesh.top_radius)*cos(sector*.5)
 return GripSurface.facet_gap(point,mesh.height,sector,radii)

func _surface_digit_bend(pivot:Vector3,ray:Vector3,axis:Vector3,
 gap:float,clearance:float,limits:Vector2)->float:
 var direction=signf(clearance-gap)
 var nearest_gap=gap
 var best_angle=0.0
 for limit:float in [limits.x,limits.y]:
  var endpoint=digit_surface.gap(pivot+Quaternion(axis,limit)*ray)
  if not is_finite(endpoint) or (endpoint-nearest_gap)*direction<=0.0:continue
  best_angle=limit
  nearest_gap=endpoint
 if (nearest_gap-clearance)*direction<=0.0:return best_angle
 # Stop at the first pad contact along the authored flexion arc.
 var low=0.0
 var high=best_angle
 for iteration in range(6):
  var angle=(low+high)*.5
  var sample=digit_surface.gap(pivot+Quaternion(axis,angle)*ray)
  if is_finite(sample) and (sample-clearance)*direction<0.0:low=angle
  else:high=angle
 return low if direction<0.0 else high

func _place_walking_limb(rig:Skeleton3D,limb:Limb,target:Vector3,weight:float):
 var turn=Quaternion.IDENTITY
 var fold=limb.swing_fold
 if fold>0.0:
  var hand=rig.get_bone_global_pose(limb.end)
  turn=Quaternion((hand.basis*limb.wrist_axis).normalized(),limb.wrist_flex*fold)
  # Give the folded outer pads clearance around the central foot target.
  target.y+=limb.swing_clearance*fold
  for finger in limb.fingers:
   var palm=rig.get_bone_pose_rotation(finger.palm)
   var knuckle=rig.get_bone_pose_rotation(finger.knuckle)
   rig.set_bone_pose_rotation(finger.palm,palm*Quaternion(finger.fan_axis,finger.gather*fold*weight))
   rig.set_bone_pose_rotation(finger.knuckle,knuckle*Quaternion(finger.bend_axis,.18*fold*weight))
 _place_limb(rig,limb,target,weight,turn)

func _anchor_weight(limb:Limb,tip:Vector3)->float:
 var error=tip.distance_to(limb.anchor)/body_scale
 return limb.weight*(1.0-smoothstep(FULL_CORRECTION_M,MAX_CORRECTION_M,error))

func _limb_reach_limits(first:float,second:float)->Vector2:
 return Vector2(absf(first-second)+LIMB_REACH_MARGIN,first+second-LIMB_REACH_MARGIN)

func _place_limb(rig:Skeleton3D,limb:Limb,target:Vector3,weight:float,pad_turn:=Quaternion.IDENTITY,contact_bone:=-1):
 if weight<=0.0:return
 var upper=rig.get_bone_global_pose(limb.upper)
 var joint=rig.get_bone_global_pose(limb.joint)
 var end=rig.get_bone_global_pose(limb.end)
 var tip=rig.get_bone_global_pose(limb.tip if contact_bone<0 else contact_bone).origin
 var pad_rotation=Quaternion.IDENTITY.slerp(pad_turn,weight)
 var tip_offset=tip-end.origin
 var first=joint.origin-upper.origin
 var second=end.origin-joint.origin
 var first_length=first.length()
 var second_length=second.length()
 var reach=tip.lerp(target,weight)-pad_rotation*tip_offset-upper.origin
 if reach.length_squared()<.00000001:return
 var axis=reach.normalized()
 # Keep the knee or elbow on the animated side of the limb.
 var pole=first-axis*first.dot(axis)
 if pole.length_squared()<.00000001:return
 var limits=_limb_reach_limits(first_length,second_length)
 var distance=clampf(reach.length(),limits.x,limits.y)
 var along=(first_length*first_length-second_length*second_length+distance*distance)/(2.0*distance)
 var bend=sqrt(maxf(0.0,first_length*first_length-along*along))
 var new_first=axis*along+pole.normalized()*bend
 var new_second=axis*distance-new_first
 upper.basis=Basis(Quaternion(first.normalized(),new_first.normalized()))*upper.basis
 joint.basis=Basis(Quaternion(second.normalized(),new_second.normalized()))*joint.basis
 joint.origin=upper.origin+new_first
 end.origin=joint.origin+new_second
 # Apply the requested pad turn after solving the wrist or ankle position.
 end.basis=Basis(pad_rotation)*end.basis
 var old_joint=rig.get_bone_pose_rotation(limb.joint) if limb.joint_skin>=0 else Quaternion.IDENTITY
 var old_end=rig.get_bone_pose_rotation(limb.end) if limb.end_skin>=0 else Quaternion.IDENTITY
 rig.set_bone_global_pose(limb.upper,upper)
 rig.set_bone_global_pose(limb.joint,joint)
 rig.set_bone_global_pose(limb.end,end)
 _update_bend_skin(rig,limb.joint_skin,limb.joint,old_joint)
 _update_bend_skin(rig,limb.end_skin,limb.end,old_end)

func _update_bend_skin(rig:Skeleton3D,skin:int,driver:int,previous_pose:Quaternion):
 if skin<0:return
 var driver_rest=rig.get_bone_rest(driver).basis.orthonormalized().get_rotation_quaternion()
 var skin_rest=rig.get_bone_rest(skin).basis.orthonormalized().get_rotation_quaternion()
 var previous=(driver_rest.inverse()*previous_pose).normalized()
 var solved=(driver_rest.inverse()*rig.get_bone_pose_rotation(driver)).normalized()
 if previous.w<0.:previous=-previous
 # Follow the same half-turn branch as the authored joint through the solve.
 # Slerping both from identity independently can flip the skin at 180 degrees.
 if previous.dot(solved)<0. or solved.w<-.999999:solved=-solved
 var authored_half=_half_rotation(previous)
 var solved_half=_half_rotation(solved)
 var authored=skin_rest.inverse()*rig.get_bone_pose_rotation(skin)
 rig.set_bone_pose_rotation(skin,(skin_rest*solved_half*authored_half.inverse()*authored).normalized())

func _half_rotation(turn:Quaternion)->Quaternion:
 return Quaternion(turn.x,turn.y,turn.z,1.+turn.w).normalized()
