extends Node3D

const CYAN := Color("#6de3ff")
const AMBER := Color("#ffc677")
const LILAC := Color("#d5a3ff")
const GOLD := Color("#fff0b2")
const BURSTS := [
 [0.0, Vector3(-1.45, 2.05, -.78), CYAN],
 [.42, Vector3(1.58, 2.6, -1.42), AMBER],
 [.48, Vector3(-.55, 3.15, -2.1), LILAC],
 [.9, Vector3(1.55, 2.4, -1.1), CYAN],
 [.18, Vector3(-1.45, 2.7, -.7), LILAC],
 [.16, Vector3(0, 3.05, -1.5), GOLD]
]

static var chime: AudioStreamWAV
var spark_mesh: SphereMesh
var taper: Curve

func play() -> void:
 spark_mesh = SphereMesh.new()
 spark_mesh.radius = .032
 spark_mesh.height = .18
 spark_mesh.radial_segments = 6
 spark_mesh.rings = 3
 taper = Curve.new()
 taper.add_point(Vector2(0, 1))
 taper.add_point(Vector2(.42, .88))
 taper.add_point(Vector2(1, 0))
 var sound := AudioStreamPlayer.new()
 if chime == null:
  chime = _make_chime()
 sound.stream = chime
 sound.volume_db = -13
 add_child(sound)
 sound.play()

 var show_timing := create_tween()
 for cue in BURSTS:
  if cue[0] > 0.0:
   show_timing.tween_interval(cue[0])
  show_timing.tween_callback(_burst.bind(cue[1], cue[2]))
 show_timing.tween_interval(1.7)
 show_timing.tween_callback(queue_free)

func _burst(at: Vector3, tint: Color) -> void:
 var sparks := CPUParticles3D.new()
 sparks.position = at
 sparks.emitting = false
 sparks.amount = 44
 sparks.lifetime = 1.35
 sparks.one_shot = true
 sparks.explosiveness = 1.0
 sparks.spread = 180.0
 sparks.initial_velocity_min = 1.15
 sparks.initial_velocity_max = 2.45
 sparks.gravity = Vector3(0, -2.1, 0)
 sparks.particle_flag_align_y = true
 sparks.scale_amount_curve = taper
 sparks.mesh = spark_mesh
 sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var glow := StandardMaterial3D.new()
 glow.albedo_color = tint
 glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 sparks.material_override = glow
 add_child(sparks)
 sparks.finished.connect(sparks.queue_free)
 sparks.emitting = true

static func _make_chime() -> AudioStreamWAV:
 const SAMPLE_RATE := 22050
 const NOTES := [523.25, 659.25, 783.99, 1046.50, 1318.51]
 const INTERVAL := .15
 const TAIL := .65
 var data := PackedByteArray()
 data.resize(int((TAIL + INTERVAL * (NOTES.size() - 1)) * SAMPLE_RATE) * 2)
 for index in NOTES.size():
  var start := int(index * INTERVAL * SAMPLE_RATE)
  for frame in int(TAIL * SAMPLE_RATE):
   var offset := 2 * (start + frame)
   var time := float(frame) / SAMPLE_RATE
   var envelope := minf(time / .014, 1.0) * pow(1.0 - time / TAIL, 3.0)
   var phase: float = TAU * NOTES[index] * time
   var sample := (sin(phase) + .23 * sin(phase * 2.01)) * envelope
   data.encode_s16(offset, data.decode_s16(offset) + int(sample * 4800))
 var result := AudioStreamWAV.new()
 result.format = AudioStreamWAV.FORMAT_16_BITS
 result.mix_rate = SAMPLE_RATE
 result.data = data
 return result
