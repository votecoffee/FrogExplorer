extends RefCounted
## The same eight legs carry the player on land and hold the resident on silk.
const Fit := preload("res://scripts/woodland_orb_spider_mesh.gd")
const Gait := preload("res://scripts/woodland_arthropod_gait.gd")
const Silk := preload("res://scripts/woodland_orb_web.gd")
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")

const SOURCE := Fit.SOURCE
const FEED_TIME := .99
const PLAYER_LEAD := Sounds.ORB_PLUCK_LEAD

var visual: MeshInstance3D
var gait: Gait
var voice: Sounds
var coat: ShaderMaterial
var clock := 0.
var previous_x := 0.
var direction := 1.
var web_state: StringName
var shake := 0.
var web_anchor := Vector2.ZERO
var leg := -1
var lock := 0.
var displacement := Vector3.ZERO
var contact_at := Vector3.ZERO
var palps := 0.
var thread: MeshInstance3D
var tug_voice: AudioStreamPlayer3D
var prior_tug := INF


func bind(model: MeshInstance3D, legs: Gait, emitter: Sounds = null) -> void:
 visual = model
 gait = legs
 coat = gait.coat
 voice = emitter
 if voice:
  var scale := visual.scale.x
  var bounds := visual.mesh.get_aabb()
  visual.basis = Basis(Vector3.RIGHT,PI*.5).scaled(Vector3.ONE*scale)
  visual.position = Vector3(0.,bounds.get_center().z*scale,Silk.PLANE-Fit.SOLE*scale)
 else:
  thread = MeshInstance3D.new()
  thread.name = "TuggedSilk"
  thread.mesh = ImmediateMesh.new()
  thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var material := StandardMaterial3D.new()
  material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
  material.albedo_color = Color(.84,.88,.86,.61)
  thread.material_override = material
  visual.add_child(thread)
  tug_voice = AudioStreamPlayer3D.new()
  tug_voice.name = "SilkContact"
  tug_voice.stream = Sounds._synthesize(SOURCE)
  tug_voice.volume_db = -34.
  tug_voice.pitch_scale = .86
  tug_voice.max_distance = 1.7
  tug_voice.unit_size = .19
  visual.add_child(tug_voice)


func on_web(delta: float, body: Node3D, silk: ShaderMaterial, activity: StringName) -> void:
 clock += delta
 var dx := body.position.x-previous_x
 previous_x = body.position.x
 if absf(dx)>.00001:direction = signf(dx)
 gait.advance(delta,absf(dx),true,clock)
 var checking := activity==&"checking_web"
 var alerted := activity==&"alert"
 var changed := activity!=web_state
 var plucking := (checking or alerted) and changed
 web_state = activity
 var strength := 1. if alerted else .48
 if alerted and changed:voice.wait = 0.
 var started := voice.advance_event(delta,body.is_visible_in_tree(),plucking,strength)
 if started:
  shake = strength
  leg = 0 if alerted else 4
  var tip := body.transform*visual.transform*foot(leg)
  web_anchor = Silk.closest_spoke(Vector2(tip.x,tip.y))
 var age := voice.elapsed
 var bend := shake*.019*sin(TAU*8.*age)*exp(-age*9.8) if is_finite(age) else 0.
 var pull := shake*.006*sin(TAU*8.*age)*exp(-age*13.) if is_finite(age) else 0.
 silk.set_shader_parameter(&"hub_shift",bend)
 silk.set_shader_parameter(&"strand_point",web_anchor)
 silk.set_shader_parameter(&"strand_pull",pull)
 body.position.z = bend*(1.-smoothstep(0.,.25,absf(body.position.x)))
 lock = 1.-smoothstep(.094,.235,age) if is_finite(age) else 0.
 if lock>0.:
  var target := Vector3(web_anchor.x,web_anchor.y,Silk.PLANE+bend*Silk.spoke_weight(web_anchor)+pull)
  contact_at = body.get_parent_node_3d().to_global(target)
  displacement = (visual.to_local(contact_at)-foot(leg))*lock
  voice.global_position = contact_at
 else:
  leg = -1
  displacement = Vector3.ZERO
 palps = .16*sin(clock*5.5)*float(checking)
 _write_pose(direction)


func sample(delta: float, distance: float, planted: bool, cue_age: float, tug_age: float, meal: float) -> void:
 clock += delta
 gait.advance(delta,distance,planted,clock)
 var pluck := planted and is_finite(cue_age)
 var tug := planted and is_finite(tug_age)
 var age := (cue_age-PLAYER_LEAD) if pluck else (tug_age-.36 if tug else INF)
 leg = 4 if pluck else (0 if tug else -1)
 var reach := smoothstep(-.22,0.,age)*(1.-smoothstep(.081,.221,age))
 var pull := smoothstep(-.011,.049,age)*(1.-smoothstep(.049,.174,age))
 lock = reach*(1.-gait.moving)
 var side := 1. if leg>=4 else -1.
 displacement = Vector3(.09*side*reach,.13*pull,.169*reach-.198*pull)*lock
 var closure := smoothstep(.06,.26,meal)*(1.-smoothstep(.66,FEED_TIME,meal)) if planted else 0.
 palps = closure*(.72+.28*sin(29.*meal))*(1.-gait.moving)
 _write_pose(0.)
 _draw_thread()
 if tug and prior_tug<.36 and tug_age>=.36 and lock>.5 and visual.is_visible_in_tree():
  tug_voice.position = foot(leg)+displacement
  tug_voice.play()
 prior_tug = tug_age


func foot(index: int) -> Vector3:
 var tip: Vector3 = Fit.LEGS[index%4][2]
 tip.x *= 1. if index>=4 else -1.
 return tip


func _write_pose(web_axis: float) -> void:
 coat.set_shader_parameter(&"orb_foot",leg)
 coat.set_shader_parameter(&"orb_displacement",displacement)
 coat.set_shader_parameter(&"orb_action",Vector3(web_axis,lock,palps))


func _draw_thread() -> void:
 var mesh := thread.mesh as ImmediateMesh
 mesh.clear_surfaces()
 if lock<=.025 or leg<0:return
 var toe := foot(leg)+displacement
 var start := foot(leg)+Vector3(-.33 if leg<4 else .33,-.008,.65)
 var end := foot(leg)+Vector3(.48 if leg<4 else -.48,-.008,-.69)
 mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
 mesh.surface_add_vertex(start)
 mesh.surface_add_vertex(toe)
 mesh.surface_add_vertex(end)
 mesh.surface_end()
