extends AudioStreamPlayer3D

const PROFILES := {
 "house-cricket":{"volume":-24.0,"reach":8.0,"interval":Vector2(2.8,6.2),"duration":.60},
 "cicada":{"volume":-23.0,"reach":12.0,"interval":Vector2(4.2,9.0),"duration":1.48},
 "green-grasshopper":{"volume":-28.0,"reach":5.0,"interval":Vector2(2.1,4.7),"duration":.36,"scrape":Vector2(.113,.094)},
 "green-katydid":{"volume":-25.0,"reach":9.0,"interval":Vector2(2.2,5.0),"duration":.56,"scrape":Vector2(.163,.132)},
 "honey-bee":{"volume":-27.0,"reach":5.5,"unit_size":.75,"wing_hz":230.0,"buzz":Vector3(.30,.12,.052),"warble":.033},
 "common-housefly":{"volume":-31.0,"reach":3.5,"unit_size":.51,"wing_hz":180.0,"buzz":Vector3(.21,.19,.094),"warble":.096},
 "aedes-dengue-mosquito":{"volume":-39.0,"reach":1.9,"unit_size":.24,"wing_hz":435.0,"buzz":Vector3(.31,.062,.019),"warble":.026},
}
const RATE := 24000

static var streams: Dictionary[String,AudioStreamWAV] = {}

var source: String
var flight_loop := false
var scrape := Vector2.ZERO
var elapsed := INF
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
 flight_loop = settings.has("wing_hz")
 scrape = settings.get("scrape",Vector2.ZERO)
 full_volume = float(settings.volume)
 volume_db = -73.0
 unit_size = settings.get("unit_size",1.25)
 max_distance = settings.reach
 _schedule()


func advance(delta: float, allowed: bool, effort := 0.0) -> void:
 wait -= delta
 elapsed += delta
 if flight_loop:
  pitch_scale = move_toward(pitch_scale,1.0+.12*effort,delta*.36)
 if not playing and allowed and wait<=0.0:
  elapsed = 0.0
  play()
  _schedule()
 level = move_toward(level,1.0 if allowed and playing else 0.0,delta*12.5)
 volume_db = maxf(-73.0,full_volume+linear_to_db(maxf(.0005,level)))
 if not allowed and level<=0.0 and playing:
  stop()


func scrape_pose() -> float:
 if scrape==Vector2.ZERO or not playing or elapsed>=stream.get_length():
  return 0.0
 var phase := fposmod(elapsed,scrape.x)/scrape.y
 return level*sin(PI*clampf(phase,0.0,1.0))


func _schedule() -> void:
 var interval: Vector2 = PROFILES[source].get("interval",Vector2.ZERO)
 wait = rng.randf_range(interval.x,interval.y)


static func _synthesize(source: String) -> AudioStreamWAV:
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = RATE
 var settings: Dictionary = PROFILES[source]
 var flight := settings.has("wing_hz")
 var scrape_timing: Vector2 = settings.get("scrape",Vector2.ZERO)
 var count := RATE if flight else roundi(RATE*float(settings.duration))
 if flight:
  wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
  wave.loop_end = count
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var random := RandomNumberGenerator.new()
 random.seed = hash(source)
 for index in count:
  var time := float(index)/RATE
  var amplitude := 0.0
  if flight:
   var phase := TAU*(float(settings.wing_hz)*time+float(settings.warble)*sin(TAU*4.0*time))
   var tone: Vector3 = settings.buzz
   amplitude = (tone.x*sin(phase)+tone.y*sin(2.0*phase)+tone.z*sin(3.0*phase))*(.82+.18*cos(TAU*3.0*time))
  else:
   match source:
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
    "green-grasshopper":
     var scrape_time := fmod(time,scrape_timing.x)
     var envelope := smoothstep(0.0,.014,scrape_time)*(1.0-smoothstep(.050,scrape_timing.y,scrape_time))
     var ridges := .43+.57*pow(.5+.5*sin(TAU*179.0*scrape_time),2.0)
     var grit := .13*sin(TAU*2840.0*time)+.12*sin(TAU*3720.0*time)+.29*random.randf_range(-1.0,1.0)
     amplitude = envelope*ridges*grit*(1.0-smoothstep(.29,.355,time))
    "green-katydid":
     var syllable := fmod(time,scrape_timing.x)
     var envelope := smoothstep(.003,.016,syllable)*(1.0-smoothstep(.085,scrape_timing.y,syllable))
     var tooth := pow(.5+.5*sin(TAU*(144.0*syllable-103.0*syllable*syllable)),1.25)
     var resonant := .31*sin(TAU*3610.0*time)+.12*sin(TAU*4540.0*time)+.18*random.randf_range(-1.0,1.0)
     amplitude = envelope*tooth*resonant*(1.0-smoothstep(.48,.555,time))
  pcm.encode_s16(index*2,roundi(amplitude*32767.0))
 wave.data = pcm
 return wave
