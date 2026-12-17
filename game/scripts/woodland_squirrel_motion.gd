extends RefCounted
const Fit := preload("res://scripts/woodland_squirrel_mesh.gd")
const Gait := preload("res://scripts/woodland_canid_gait.gd")
const PawAudio := preload("res://scripts/playable_grazer.gd")
const Mammals := preload("res://scripts/woodland_mammal_calls.gd")
const Birds := preload("res://scripts/woodland_bird_calls.gd")
const Songs := preload("res://scripts/woodland_hopping_bird_calls.gd")
const Crop := preload("res://scripts/woodland_ground_bird_motion.gd")

const STEP := Vector4(0.0,.50,.72,.22)
const FOX_CHATTER := {
 "syllables":[[0.,.046,1010,1510,890],[.074,.047,1330,1660,978],[.160,.082,1210,1450,735]],
 "harmonics":Vector4(.43,.22,.086,.035),"roughness":.54,"bright_noise":true,"flutter":24.,
}

static var leaves: AudioStreamWAV
static var shell: AudioStreamWAV
static var scale_tick: AudioStreamWAV
var visual: MeshInstance3D
var coat: ShaderMaterial
var fit: Dictionary
var source: String
var model_scale := 1.
var phase := 0.
var speed_blend := 0.
var gait_blend := 0.
var walking := 0.
var contact_mask := 0
var stance := STEP
var reach := Vector4.ZERO
var lift := Vector4.ZERO
var tail := Vector2.ZERO
var eyes := 0.
var clock := 0.
var airborne := 0.
var braced := 0.
var stride_voices: Array[AudioStreamPlayer3D] = []
var next_voice := 0
var bite_voice: AudioStreamPlayer3D
var previous_bite := -1
var snack_ticks := 0


func bind(model: MeshInstance3D, live: bool = false) -> void:
 visual = model
 source = visual.get_meta(&"source_model")
 fit = Fit.FITS[source]
 model_scale = model.basis.x.length()
 coat = visual.material_override as ShaderMaterial
 coat.set_shader_parameter(&"squirrel_fit",true)
 coat.set_shader_parameter(&"squirrel_rump",fit.rump)
 if live:return
 if leaves==null:leaves = PawAudio._footfall(false)
 if shell==null:shell = Birds.synthesize(Mammals.PROFILES[Fit.FOX],hash(Fit.FOX))
 if scale_tick==null:scale_tick = Crop._make_seed_click()
 for i in 2:
  stride_voices.append(_voice("SquirrelPaw"+str(i+1),leaves,-38.,2.6,.38))
 bite_voice = _voice("SquirrelFoodContact",shell if source==Fit.FOX else scale_tick,-33.,2.1,.35)
 if source==Fit.RED:bite_voice.pitch_scale = 1.25


func perch(delta: float, alert: float, cue: float) -> void:
 clock += delta
 var amplitude := .39*cue+.16*absf(alert)
 var quiver := sin(clock*(15. if source==Fit.RED else 10.))
 tail = Vector2(.12*amplitude*quiver,.22*alert+.43*amplitude*quiver)
 eyes = 0.
 _paint(Vector2.ZERO)


func player(delta: float, distance: float, planted: bool, climb: bool, jump: Vector2,
  meal: float, gesture: float, cue_age: float, paddle: Vector2) -> void:
 clock += delta
 var speed := distance/maxf(delta*model_scale,.001)
 var meal_hold := meal>.035
 var ready := smoothstep(.024,.70,speed) if planted else 0.
 var launch := smoothstep(.09,.64,jump.x) if jump.y>0. else 0.
 var walk_goal := maxf(ready,launch)
 if climb:walk_goal = 1.
 if paddle.y>=0.:walk_goal = 1.
 if meal_hold and planted:walk_goal *= 1.-smoothstep(.08,.31,meal)
 if gesture>.0:walk_goal *= 1.-.83*gesture*(1.-ready)
 walking = move_toward(walking,walk_goal,delta*(9.8 if walk_goal>walking else 7.9))
 var cadence: Vector2 = fit.cadence
 gait_blend = move_toward(gait_blend,smoothstep(cadence.x,cadence.y,speed) if planted else 0.,delta*6.2)
 speed_blend = move_toward(speed_blend,ready,delta*12.)
 var stride: Vector2 = fit.stride
 var length := lerpf(stride.x,stride.y,gait_blend)
 var increment := minf(.29,distance/maxf(length*model_scale,.001)) if planted else 0.
 var old_phase := phase
 var old_stance := stance
 var bound: Vector4 = fit.run
 stance = STEP.lerp(bound,gait_blend)
 phase = fposmod(phase+increment,1.)
 contact_mask = 0
 var duty := lerpf(.70,.44,gait_blend)
 airborne = sin(PI*clampf((jump.x-.20)/.70,0.,1.))*jump.y
 braced = smoothstep(.50,.88,jump.x) if jump.y>0. else 0.
 for leg in 4:
  var front := leg<2
  var step := fposmod(phase-stance[leg],1.)
  var history := fposmod(old_stance[leg]-old_phase,1.)
  var path := Gait.paw(step,duty,length,lerpf(.103,.233,gait_blend))*speed_blend
  if increment>.0001 and walking>.68 and speed_blend>.50 and history<=increment+old_stance[leg]-stance[leg]:
   contact_mask |= 1<<leg
  if jump.y>0.:
   var advance := smoothstep(.21,.61,jump.x)*(1.-smoothstep(.83,1.,jump.x))
   path.x = .38*advance if front else -.24*airborne+.13*braced
   path.y = .259*airborne*(1.-.74*braced) if front else .205*airborne+.104*braced
  if paddle.y>=0.:
   var stroke := TAU*(paddle.x-.50*float(leg%2)-(.27 if not front else .0))
   path = Vector3(.22*sin(stroke),.12+.18*maxf(0.,cos(stroke)),0.)*maxf(.22,paddle.y)
  reach[leg] = path.x
  lift[leg] = path.y
 var sequence: Array = FOX_CHATTER.syllables if source==Fit.FOX else Mammals.PROFILES[Fit.RED].syllables
 var voiced := Songs.note_accent(sequence,cue_age) if is_finite(cue_age) else 0.
 var pulse := sin(TAU*phase-1.27)*speed_blend
 var wavering := sin(clock*(16.8 if source==Fit.RED else 11.2))
 eyes = (.31 if source==Fit.FOX else .17)*gesture*sin(clock*5.5)
 tail = Vector2(.09*pulse+.23*airborne-.17*braced+.072*gesture*wavering,
  .128*pulse+.27*gesture*wavering+.17*voiced*wavering)
 _paint(Vector2(.045*pulse+.080*airborne-.030*braced,voiced))
 if contact_mask!=0 and visual.is_visible_in_tree():
  for leg in 4:
   if (contact_mask&(1<<leg))==0:continue
   var emitter := stride_voices[next_voice]
   next_voice = 1-next_voice
   emitter.global_position = visual.to_global(paw(leg))
   emitter.pitch_scale = (1.22 if source==Fit.RED else 1.02)*lerpf(.97,1.17,gait_blend)
   emitter.volume_db = lerpf(-41.,-33.,gait_blend)
   emitter.play()


func food_contact(node: Node3D, bite: int, audible: bool) -> void:
 if audible and visual.is_visible_in_tree() and previous_bite>=0 and bite!=previous_bite and bite%2==0:
  bite_voice.position = node.position
  bite_voice.play()
  snack_ticks += 1
 previous_bite = bite


func paw(index: int) -> Vector3:
 var point: Vector3 = fit.land_front if index<2 else fit.land_hind
 point.x *= -1. if index%2==0 else 1.
 return Vector3(point.x,float(fit.floor)+lift[index],point.z+reach[index])


func _paint(accent: Vector2) -> void:
 coat.set_shader_parameter(&"squirrel_status",Vector4(walking,eyes,accent.x,accent.y))
 coat.set_shader_parameter(&"squirrel_reach",reach)
 coat.set_shader_parameter(&"squirrel_lift",lift)
 coat.set_shader_parameter(&"squirrel_tail",tail)


func _voice(label: String, stream: AudioStreamWAV, gain: float, hearing: float, unit: float) -> AudioStreamPlayer3D:
 var emitter := AudioStreamPlayer3D.new()
 emitter.name = label
 emitter.stream = stream
 emitter.volume_db = gain
 emitter.max_distance = hearing
 emitter.unit_size = unit
 visual.add_child(emitter)
 return emitter
