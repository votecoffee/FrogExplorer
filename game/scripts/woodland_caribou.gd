extends Node3D

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const LENGTH := 2.18
const STRIDE := .82
const CONTACT_OFFSETS := [0.0,.23,.5,.73]

static var hoof_stream: AudioStreamWAV

var visual: MeshInstance3D
var coat: ShaderMaterial
var last_position: Vector3
var gait_phase := 0.0
var walking := 0.0
var idle_seconds := 0.0
var next_pitch := .96

@onready var hoof: AudioStreamPlayer3D = $Hoofstep


func _ready() -> void:
 visual = Models.add(self,"caribou",LENGTH,Models.SOURCE_FORWARD,Vector3(.5,0,.5),Models.CARIBOU)
 if visual==null:
  set_process(false)
  return
 coat = visual.material_override as ShaderMaterial
 last_position = global_position
 if hoof_stream==null:
  hoof_stream = _make_hoof_stream()
 hoof.stream = hoof_stream


func _process(delta: float) -> void:
 var shift := global_position-last_position
 last_position = global_position
 var distance := Vector2(shift.x,shift.z).length()
 # Large position changes are placement or recovery, not footfalls.
 var taking_steps := distance>delta*.055 and distance<STRIDE*.57
 var previous_phase := gait_phase
 if taking_steps:
  gait_phase += distance/STRIDE
  for offset: float in CONTACT_OFFSETS:
   if floorf(gait_phase+offset)>floorf(previous_phase+offset):
    hoof.pitch_scale = next_pitch
    next_pitch = 2.02-next_pitch
    hoof.play()
 gait_phase = fposmod(gait_phase,1.0)
 walking = move_toward(walking,1.0 if taking_steps else 0.0,delta*6.0)
 idle_seconds += delta
 coat.set_shader_parameter(&"idle_time",idle_seconds)
 Models.pose(visual,gait_phase,walking)


static func _make_hoof_stream() -> AudioStreamWAV:
 var sound := AudioStreamWAV.new()
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate = 24000
 var samples := PackedByteArray()
 var count := roundi(sound.mix_rate*.14)
 samples.resize(count*2)
 var random := RandomNumberGenerator.new()
 random.seed = 3814
 var previous_noise := 0.0
 var soil := 0.0
 for sample in count:
  var time := float(sample)/sound.mix_rate
  var noise := random.randf_range(-1.0,1.0)
  soil = lerpf(soil,noise,.23)
  var thud := .44*sin(TAU*(81.0-83.0*time)*time)*exp(-time*65.0)
  var click := .12*(noise-previous_noise)*exp(-time*190.0)
  var grit := soil*.24*exp(-time*42.0)
  var envelope := (1.0-exp(-time*990.0))*(1.0-smoothstep(.10,.14,time))
  samples.encode_s16(sample*2,roundi(32767.0*envelope*(thud+click+grit)))
  previous_noise = noise
 sound.data = samples
 return sound
