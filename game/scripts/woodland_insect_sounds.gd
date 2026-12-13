extends AudioStreamPlayer3D

const PROFILES := {
 "house-cricket":{"volume":-24.0,"reach":8.0,"interval":Vector2(2.8,6.2)},
 "cicada":{"volume":-23.0,"reach":12.0,"interval":Vector2(4.2,9.0)},
 "honey-bee":{"volume":-27.0,"reach":5.5,"interval":Vector2.ZERO},
}
const RATE := 24000

static var streams: Dictionary[String,AudioStreamWAV] = {}

var source: String
var level := 0.0
var full_volume := 0.0
var wait := 0.0
var rng := RandomNumberGenerator.new()


func configure(profile: String, seed_value: int) -> void:
 source = profile
 if not streams.has(source):
  streams[source] = _synthesize(source)
 stream = streams[source]
 rng.seed = seed_value
 var settings: Dictionary = PROFILES[source]
 full_volume = float(settings.volume)
 volume_db = -73.0
 unit_size = .75 if source=="honey-bee" else 1.25
 max_distance = settings.reach
 _schedule()


func advance(delta: float, allowed: bool, effort := 0.0) -> void:
 wait -= delta
 if source=="honey-bee":
  pitch_scale = move_toward(pitch_scale,1.0+.12*effort,delta*.36)
 if not playing and allowed and wait<=0.0:
  play()
  _schedule()
 level = move_toward(level,1.0 if allowed and playing else 0.0,delta*12.5)
 volume_db = maxf(-73.0,full_volume+linear_to_db(maxf(.0005,level)))
 if not allowed and level<=0.0 and playing:
  stop()


func _schedule() -> void:
 var interval: Vector2 = PROFILES[source].interval
 wait = rng.randf_range(interval.x,interval.y)


static func _synthesize(source: String) -> AudioStreamWAV:
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = RATE
 var count := RATE
 if source=="honey-bee":
  wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
  wave.loop_end = count
 elif source=="cicada":
  count = roundi(RATE*1.48)
 else:
  count = roundi(RATE*.60)
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var random := RandomNumberGenerator.new()
 random.seed = hash(source)
 for index in count:
  var time := float(index)/RATE
  var amplitude := 0.0
  match source:
   "honey-bee":
    var phase := TAU*(230.0*time+.033*sin(TAU*4.0*time))
    amplitude = (.30*sin(phase)+.12*sin(2.0*phase)+.052*sin(3.0*phase))*(.82+.18*cos(TAU*3.0*time))
   "house-cricket":
    var within_chirp := fmod(time,.212)
    var pulse := fmod(within_chirp,.024)
    if within_chirp<.072:
     var envelope := smoothstep(0.0,.0025,pulse)*(1.0-smoothstep(.011,.018,pulse))
     amplitude = envelope*(.43*sin(TAU*4800.0*pulse)+.037*sin(TAU*9600.0*pulse))
   "cicada":
    var swell := smoothstep(.03,.37,time)*(1.0-smoothstep(.94,1.46,time))
    var pulse := pow(.5+.5*cos(TAU*(64.0*time+8.0*time*time)),1.65)
    var resonant := .28*sin(TAU*4080.0*time)+.14*sin(TAU*4235.0*time)+.087*sin(TAU*4710.0*time)
    amplitude = swell*pulse*(resonant+.16*random.randf_range(-1.0,1.0))
  pcm.encode_s16(index*2,roundi(amplitude*32767.0))
 wave.data = pcm
 return wave
