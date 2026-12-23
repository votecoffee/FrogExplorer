class_name ExplorerCamera
extends Camera3D

const NAMES=["Overhead","Behind the frog","First person"]
const CLIMB_TURN_RATE=10.0
const WATER_FOG_DEPTH=.16
const WATER_FADE_TIME=.24
const WATER_FOG_DENSITY=.22
const WATER_FOG_COLOR=Color(.06,.25,.22)
const BOG_FOG_DENSITY=.58
const BOG_FOG_COLOR=Color(.32,.18,.080)
var pilot:FrogPilot
var woodland:WoodlandWorld
var view_mode=0
var initialized=false
var view_index=-1
var shared_views=false
var environment_world:WoodlandWorld
var water_blend=0.0
var tannin_blend=0.0
var eye_facing=Quaternion.IDENTITY
var eye_climbing=false
var eye_turning=false

func _ready():
 fov=57;near=.025;far=65;current=true

func cycle():
 view_mode=(view_mode+1)%3;initialized=false

func planar_forward():
 if view_mode==0:return Vector3.FORWARD
 if pilot:return pilot.forward()
 return Vector3.FORWARD

func _eye_basis(delta:float)->Basis:
 var aim=pilot.facing_basis().get_rotation_quaternion()
 var climbing=pilot.mode=="CLIMB"
 if not initialized:eye_turning=false
 elif climbing!=eye_climbing:eye_turning=true
 eye_climbing=climbing
 if eye_turning:
  var remaining=eye_facing.angle_to(aim)
  var step=delta*CLIMB_TURN_RATE
  if remaining>step and remaining>.00001:
   eye_facing=eye_facing.slerp(aim,step/remaining)
   return Basis(eye_facing)
  eye_turning=false
 eye_facing=aim
 return Basis(eye_facing)

func _update_waterline(delta:float):
 if environment_world!=woodland:
  environment_world=woodland
  environment=null
  water_blend=0.0
  tannin_blend=0.0
 if not environment:
  if not woodland.environment:return
  # Each viewport can cross the surface independently in the same world.
  environment=woodland.environment.duplicate()
  environment.fog_density=woodland.dry_fog_density
  environment.fog_light_color=woodland.dry_fog_color
 var depth=woodland.water_depth_at(global_position)
 var immersion=smoothstep(0.0,WATER_FOG_DEPTH,depth) if depth>0.0 else 0.0
 var next=move_toward(water_blend,immersion,delta/WATER_FADE_TIME)
 var water_tannin := woodland.water_tannin_at(global_position) if depth>0.0 else 0.0
 var next_tannin := move_toward(tannin_blend,water_tannin,delta/WATER_FADE_TIME)
 if next==water_blend and next_tannin==tannin_blend:return
 water_blend=next
 tannin_blend=next_tannin
 var underwater_density := lerpf(WATER_FOG_DENSITY,BOG_FOG_DENSITY,tannin_blend)
 var underwater_color := WATER_FOG_COLOR.lerp(BOG_FOG_COLOR,tannin_blend)
 environment.fog_density=lerpf(woodland.dry_fog_density,underwater_density,water_blend)
 environment.fog_light_color=woodland.dry_fog_color.lerp(underwater_color,water_blend)
 environment.fog_aerial_perspective=woodland.environment.fog_aerial_perspective*(1.0-water_blend)
 environment.fog_sun_scatter=woodland.environment.fog_sun_scatter*(1.0-water_blend)
 environment.fog_sky_affect=lerpf(woodland.environment.fog_sky_affect,1.0,water_blend)

func _process(delta):
 if not pilot:return
 var size=pilot.metrics.factor
 near=.025*size
 var target=pilot.visual_root.global_position+Vector3(0,.18*size,0)
 var ride=pilot.rides if pilot.rides and pilot.rides.active() and pilot.rides.kind!="COAST" else null
 if ride:target=ride.camera_target()
 var goal=Vector3.ZERO
 var up=Vector3.UP
 if view_mode==0:
  var offset := woodland.overhead_view_offset if woodland else Vector3(0, 5.2, 2)
  goal=target+(Vector3(0,5.0,4.5) if ride and ride.kind in ["BALLOON","PARACHUTE"] else offset)*size
 elif view_mode==1:
  var forward=pilot.facing_basis().z.normalized()
  if ride:goal=target-forward*(4.0*size)+Vector3.UP*(1.1*size)
  elif pilot.mode=="CLIMB":goal=target+pilot.facing_basis().y*(2.0*size)+Vector3.UP*(.6*size)
  else:goal=target-forward*(2.0*size)+Vector3.UP*(.95*size)
 else:
  var aim=_eye_basis(delta)
  var forward=aim.z;up=aim.y
  goal=pilot.eye_position()+forward*(.07*size);target=goal+forward*(3*size)
  if absf(forward.dot(up))>.98:up=Vector3.FORWARD
 if pilot.model:
  pilot.show_player_visual(shared_views or view_mode!=2)
  cull_mask=((1<<16)-1)|(1<<(16+maxi(0,view_index))) if shared_views else 1048575
  if shared_views and view_mode==2:cull_mask &= ~pilot.render_layer
 if not initialized or view_mode==2:global_position=goal;initialized=true
 else:global_position=global_position.lerp(goal,1-exp(-delta*6))
 if global_position.distance_to(target)>.01:look_at(target,up)
 if woodland:
  far=maxf(woodland.camera_far,65*size)
  for i in range(woodland.trees.size()):
   var tree=woodland.trees[i]
   var distance=Vector2(tree.center.x-pilot.position.x,tree.center.z-pilot.position.z).length()
   var cutaway=(view_mode==0 and distance<2.8*size) or (pilot.mode=="CLIMB" and pilot.tree_index==i)
   for canopy in tree.canopy:
    if shared_views:
     canopy.visible=true
     if cutaway:canopy.layers &= ~(1<<(16+view_index))
     else:canopy.layers |= 1<<(16+view_index)
    else:canopy.visible=not cutaway
  _update_waterline(delta)
