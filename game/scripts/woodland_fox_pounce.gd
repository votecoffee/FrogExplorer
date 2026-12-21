extends RefCounted
## Mousing motion uses the fitted ears, tail, and leg joints of red-fox.glb.
const SOURCE := "red-fox"
const LISTEN_TIME := 1.18
const WINDUP := .145
const RISE_SPEED := 3.38
const RANGE := .75
const LANDING_TIME := .23
const SNIFF_TIME := .86
const SAMPLE_RATE := 24000

static var landing_clip: AudioStreamWAV
var model: MeshInstance3D
var coat: ShaderMaterial
var landing_voice: AudioStreamPlayer3D
var leap := Vector4.ZERO
var attention := Vector4.ZERO
var time := 0.


func bind(visual: MeshInstance3D) -> void:
 model = visual
 coat = visual.material_override
 coat.set_shader_parameter("red_fox",true)
 landing_voice = AudioStreamPlayer3D.new()
 landing_voice.name = "FoxPounceLanding"
 landing_voice.stream = _landing_sound()
 landing_voice.position = Vector3(0.,-.70,.41)
 landing_voice.unit_size = .73
 landing_voice.max_distance = 5.
 landing_voice.volume_db = -26.
 visual.add_child(landing_voice)


func sample(delta: float, phase: float, charge: float, settle: float, listen: float, sniff: float) -> void:
 time += delta
 leap = Vector4.ZERO
 if phase>=0.:
  var rise := smoothstep(.02,.24,phase)*(1.-smoothstep(.31,.50,phase))
  var dive := smoothstep(.42,.69,phase)*(1.-smoothstep(.89,1.,phase))
  var fold := smoothstep(.06,.29,phase)*(1.-smoothstep(.46,.67,phase))
  var reach := smoothstep(.49,.74,phase)*(1.-smoothstep(.91,1.,phase))
  var hind := smoothstep(.12,.37,phase)*(1.-smoothstep(.72,1.,phase))
  leap = Vector4(-.34*rise+.51*dive,fold,reach,hind)
 var look := .22*sin(time*4.6)*listen
 var ear := (.64+.30*sin(time*6.9))*listen
 var head := -.085*listen+.30*sniff+.16*charge+.12*settle
 attention = Vector4(head,look,ear,maxf(charge,settle*.72))
 coat.set_shader_parameter("fox_pounce",leap)
 coat.set_shader_parameter("fox_attention",attention)


func landed() -> void:
 if model.is_visible_in_tree():landing_voice.play()


static func _landing_sound() -> AudioStreamWAV:
 if landing_clip:return landing_clip
 var samples := roundi(.183*SAMPLE_RATE)
 var pcm := PackedByteArray()
 pcm.resize(samples*2)
 var random := RandomNumberGenerator.new()
 random.seed = hash("fox-forepaw-impact")
 var litter := 0.
 for i in samples:
  var t := float(i)/SAMPLE_RATE
  var grain := random.randf_range(-1.,1.)
  litter = lerpf(litter,grain,.119)
  var first := smoothstep(0.,.0038,t)*(1.-smoothstep(.013,.079,t))
  var second := smoothstep(.033,.043,t)*(1.-smoothstep(.054,.142,t))
  var thud := sin(TAU*(183.*t-390.*t*t))*.165*first
  var sound := thud+(.66*litter+.21*grain)*(first+.44*second)
  pcm.encode_s16(i*2,roundi(32767.*clampf(sound,-1.,1.)))
 landing_clip = AudioStreamWAV.new()
 landing_clip.format = AudioStreamWAV.FORMAT_16_BITS
 landing_clip.mix_rate = SAMPLE_RATE
 landing_clip.data = pcm
 return landing_clip
