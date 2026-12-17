extends RefCounted
## Fit the calling abdomen, six bark contacts and opening wing pairs.
const Fit := preload("res://scripts/woodland_cicada_mesh.gd")
const Gait := preload("res://scripts/woodland_arthropod_gait.gd")
const Insects := preload("res://scripts/woodland_insect_sounds.gd")

const SOURCE := Fit.SOURCE
const FEED_TIME := 1.23
const MOUTH := Vector3(0.,-.209,.899)
const TYMBAL := Vector3(.184,-.068,-.009)

var visual: MeshInstance3D
var coat: ShaderMaterial
var gait: Gait
var panels: Array[Node3D] = []
var rostrum: MeshInstance3D
var thorax := 0.
var call := Vector2.ZERO
var probe := 0.
var opening := 0.
var turn := 0.
var clock := 0.
var emitter: Insects


func bind(model: MeshInstance3D, legs: Gait, voice: Insects = null) -> void:
 visual = model
 coat = legs.coat
 gait = legs
 emitter = voice
 if emitter:
  # Rotate the rig alone to face up the host surface. The scene attachment
  # remains where the map placed it, with the tarsi on its local bark plane.
  var scale := visual.scale.x
  var bounds := visual.mesh.get_aabb()
  visual.basis = Basis(Vector3.RIGHT,-PI*.5).scaled(Vector3.ONE*scale)
  visual.position = Vector3(0.,-bounds.get_center().z*scale,Fit.SOLE*scale)
 else:
  _mount_wings()
 var cone := CylinderMesh.new()
 cone.height = 1.
 cone.top_radius = .022
 cone.bottom_radius = .005
 cone.radial_segments = 7
 var surface := StandardMaterial3D.new()
 surface.albedo_color = Color("#6a583c")
 surface.roughness = .93
 rostrum = MeshInstance3D.new()
 rostrum.name = "CicadaRostrum"
 rostrum.mesh = cone
 rostrum.material_override = surface
 rostrum.hide()
 visual.add_child(rostrum)


func on_bark(delta: float, meal: float, sound_age: float) -> void:
 sample(delta,0.,true,0.,0.,Vector4.ZERO,sound_age,meal,0.)
 emitter.global_position = visual.to_global(TYMBAL+Vector3(0.,.059*call.x,-.019*call.x))


# The paired plates create the buzz. The folded wings stay parked while
# calling. The display follows the abdomen's slower modulating envelope.
func sample(delta: float, distance: float, grounded: bool, flight_weight: float,
  phase: float, flight: Vector4, cue_age: float, meal: float, display: float) -> void:
 clock += delta
 var lift := clampf(flight_weight,0.,1.)
 turn = clampf(flight.x/.37,-1.,1.)
 var bark := grounded and gait.moving<.26
 call = Insects.cicada_pulse(cue_age) if grounded else Vector2.ZERO
 var contact := smoothstep(.103,.312,meal)*(1.-smoothstep(.825,FEED_TIME,meal)) if bark and meal>=0. else 0.
 probe = move_toward(probe,contact,delta*8.3)
 gait.advance(delta,distance,grounded,clock)
 var detached := smoothstep(.06,.66,lift)
 var open_goal := maxf(detached,.62*display)*(1.-.72*call.x)
 opening = move_toward(opening,open_goal,delta*(8.3 if open_goal>opening else 5.1))
 thorax = clampf(.69*call.x+.24*call.y-.27*probe,0.,1.)
 coat.set_shader_parameter(&"cicada_pose",Vector4(thorax,probe,lift,opening))
 _pose_rostrum()
 _pose_wings(phase,lift,flight.w)


func _pose_rostrum() -> void:
 rostrum.visible = probe>.025
 if not rostrum.visible:return
 var root := MOUTH+Vector3(0.,-.029*probe,.018*probe)
 var tip := root.lerp(Vector3(.003,Fit.SOLE,.932),probe)
 var length := root.distance_to(tip)
 var axis := (root-tip).normalized()
 rostrum.transform = Transform3D(Basis(Quaternion(Vector3.UP,axis)).scaled(Vector3(1.,length,1.)),root.lerp(tip,.5))


func _mount_wings() -> void:
 var skin := StandardMaterial3D.new()
 var original := visual.mesh.surface_get_material(0) as StandardMaterial3D
 skin.albedo_texture = original.albedo_texture
 skin.albedo_color = Color(.83,.87,.75,.53)
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 skin.roughness = .91
 for i in 2:
  var side := -1. if i==0 else 1.
  var wing_root := Node3D.new()
  wing_root.name = "LeftWingBase" if i==0 else "RightWingBase"
  wing_root.position = Vector3(side*Fit.HINGE.x,Fit.HINGE.y,Fit.HINGE.z)
  var membrane := Fit.wing(visual.mesh,i)
  for rear in [true,false]:
   var wing := MeshInstance3D.new()
   wing.name = "Hindwing" if rear else "Forewing"
   wing.mesh = membrane
   wing.material_override = skin
   wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if rear:
    wing.rotation.y = .148*side
    wing.position = Vector3(-.018*side,-.036,-.165)
    wing.scale = Vector3(.695,.85,1.15)
   wing_root.add_child(wing)
  wing_root.hide()
  visual.add_child(wing_root)
  panels.append(wing_root)


func _pose_wings(phase: float, lift: float, braking: float) -> void:
 for i in panels.size():
  var side := -1. if i==0 else 1.
  var wing := panels[i]
  wing.visible = opening>.055
  var stroke := .69*sin(phase+.12*turn*side)*lift*(1.-.31*braking)
  wing.rotation = Vector3(.104*cos(phase)*lift,side*(1.40*(1.-opening)+.22*braking-.19*turn),side*(stroke-.12*opening))
  wing.scale = Vector3(lerpf(.36,1.,opening),1.,lerpf(.58,1.,opening))
