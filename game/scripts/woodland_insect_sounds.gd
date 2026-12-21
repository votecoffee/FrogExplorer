extends AudioStreamPlayer3D

const SPIDER_SCRAPE := Vector2(.147,.106)
const ORB_PLUCK_LEAD := .064
const CONTACT_PHRASE_SPACING := .086
const CRICKET_CHIRP_SPACING := .212
const CRICKET_TOOTH_SPACING := .024

const PROFILES := {
 "house-cricket":{"volume":-24.0,"reach":8.0,"interval":Vector2(2.8,6.2),"duration":.60},
 "cicada":{"volume":-23.0,"reach":12.0,"interval":Vector2(4.2,9.0),"duration":1.48},
 "green-grasshopper":{"volume":-28.0,"reach":5.0,"interval":Vector2(2.1,4.7),"duration":.36,"scrape":Vector2(.113,.094)},
 "green-katydid":{"volume":-25.0,"reach":9.0,"interval":Vector2(2.2,5.0),"duration":.56,"scrape":Vector2(.163,.132)},
 "honey-bee":{"volume":-27.0,"reach":5.5,"unit_size":.75,"wing_hz":230.0,"buzz":Vector3(.30,.12,.052),"warble":.033},
 "baltimore-checkerspot-wing":{"volume":-43.0,"reach":1.42,"unit_size":.24,"event":&"wing","duration":.076},
 "ebony-jewelwing-wing":{"volume":-43.0,"reach":1.46,"unit_size":.26,"event":&"wing","duration":.078},
 "green-darner-wing":{"volume":-40.0,"reach":1.85,"unit_size":.28,"wing_hz":61.0,"buzz":Vector3(.20,.096,.037),"warble":.063},
 "bumble-bee-flight":{"volume":-34.0,"reach":2.55,"unit_size":.37,"wing_hz":152.0,"buzz":Vector3(.25,.16,.055),"warble":.055},
 "common-housefly":{"volume":-31.0,"reach":3.5,"unit_size":.51,"wing_hz":180.0,"buzz":Vector3(.21,.19,.094),"warble":.096},
 "housefly-groom":{"volume":-50.0,"reach":.68,"unit_size":.19,"event":&"brush","duration":.059,"texture":Vector3(.24,760,.49)},
 "aedes-dengue-mosquito":{"volume":-39.0,"reach":1.9,"unit_size":.24,"wing_hz":435.0,"buzz":Vector3(.31,.062,.019),"warble":.026},
 "blue-morpho-butterfly":{"volume":-41.0,"reach":1.36,"unit_size":.24,"event":&"wing","duration":.063},
 "swallowtail-butterfly":{"volume":-37.0,"reach":1.45,"unit_size":.26,"event":&"wing","duration":.053},
 "atlas-moth":{"volume":-38.0,"reach":1.55,"unit_size":.27,"event":&"wing","duration":.077},
 "luna-moth":{"volume":-35.0,"reach":1.65,"unit_size":.32,"event":&"wing","duration":.072},
 "wolf-spider":{"volume":-41.0,"reach":.95,"unit_size":.21,"interval":Vector2(8.0,15.0),"duration":.68,"scrape":SPIDER_SCRAPE},
 "crayfish-claws":{"volume":-30.0,"reach":2.4,"unit_size":.31,"duration":.32},
 "crayfish-tail-stroke":{"volume":-33.0,"reach":3.1,"unit_size":.46,"duration":.27},
 "pill-bug-litter":{"volume":-43.0,"reach":1.0,"unit_size":.18,"event":&"step","duration":.091,"contact":Vector3(.22,390.,104.)},
 "water-strider-contact":{"volume":-45.0,"reach":1.35,"unit_size":.18,"event":&"step","duration":.086,"contact":Vector3(.31,720,139)},
 "garden-orb-weaver-spider":{"volume":-43.0,"reach":.78,"unit_size":.18,"event":&"web","duration":.29,"interval":Vector2(.55,.55)},
 "jewel-beetle":{"volume":-46.0,"reach":.70,"unit_size":.16,"event":&"step","duration":.041,"contact":Vector3(.41,738,92)},
 "jewel-beetle-flight":{"volume":-41.0,"reach":1.26,"unit_size":.25,"wing_hz":74.0,"buzz":Vector3(.23,.11,.025),"warble":.071},
 "red-ladybug":{"volume":-49.0,"reach":.54,"unit_size":.14,"event":&"step","duration":.030,"contact":Vector3(.27,972,92)},
 "lady-beetle-flight":{"volume":-44.0,"reach":1.05,"unit_size":.19,"wing_hz":89.0,"buzz":Vector3(.18,.074,.041),"warble":.055},
 "black-garden-ant":{"volume":-53.0,"reach":.45,"unit_size":.11,"event":&"step","duration":.022,"contact":Vector3(.32,1290,158)},
 "green-praying-mantis":{"volume":-45.0,"reach":.87,"unit_size":.19,"event":&"step","duration":.061,"contact":Vector3(.26,490,48)},
 "acorn-weevil":{"volume":-49.0,"reach":.52,"unit_size":.14,"event":&"probe","duration":.095,"texture":Vector3(.37,1280,.52)},
 "aphid":{"volume":-54.0,"reach":.39,"unit_size":.10,"event":&"kick","duration":.224,"active":.13,"texture":Vector3(.28,980,.64)},
 "common-earthworm":{"volume":-51.0,"reach":.50,"unit_size":.14,"event":&"anchor","duration":.152,"texture":Vector3(.14,234,.32)},
 "garden-snail":{"volume":-50.0,"reach":.49,"unit_size":.14,"event":&"graze","duration":.205,"texture":Vector3(.20,615,.38)},
}
const RATE := 24000

static var streams: Dictionary[String,AudioStreamWAV] = {}

var source: String
var flight_loop := false
var event: StringName = &""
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
 event = settings.get("event",&"")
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


# Short contacts are fired by the mesh motion rather than by the ambient timer.
func advance_event(delta: float, allowed: bool, trigger: bool, gain := 1.0) -> bool:
 wait -= delta
 elapsed += delta
 if not allowed or elapsed>=stream.get_length():
  if playing:
   stop()
  elapsed = INF
 if not allowed or not trigger or wait>0.0:
  return false
 volume_db = full_volume+linear_to_db(gain)
 elapsed = 0.0
 play()
 _schedule()
 return true


func scrape_pose() -> float:
 if scrape==Vector2.ZERO or not playing or elapsed>=stream.get_length():
  return 0.0
 var phase := fposmod(elapsed,scrape.x)/scrape.y
 return level*sin(PI*clampf(phase,0.0,1.0))


static func cicada_pulse(age: float) -> Vector2:
 if not is_finite(age) or age<0. or age>=1.48:return Vector2.ZERO
 var breath := smoothstep(.025,.344,age)*(1.-smoothstep(.957,1.48,age))
 var phrase := .73+.27*cos(TAU*(9.2*age+.13*sin(TAU*1.65*age)))
 return Vector2(breath,breath*phrase)


static func orthoptera_stroke(source: String, age: float) -> Vector2:
 if not is_finite(age) or age<0. or age>=float(PROFILES[source].duration):
  return Vector2.ZERO
 if source=="house-cricket":
  var chirp := fposmod(age,CRICKET_CHIRP_SPACING)
  var tooth := fposmod(chirp,CRICKET_TOOTH_SPACING)
  var close := smoothstep(0.,.0025,tooth)*(1.-smoothstep(.011,.018,tooth))
  var lift := (1.-smoothstep(.072,.115,chirp))*(1.-smoothstep(.492,.54,age))
  return Vector2(close if chirp<3.*CRICKET_TOOTH_SPACING else 0.,lift)
 var scrape: Vector2 = PROFILES[source].scrape
 var local := fposmod(age,scrape.x)
 if source=="green-grasshopper":
  return Vector2(smoothstep(0.,.014,local)*(1.-smoothstep(.05,scrape.y,local))*
   (1.-smoothstep(.29,.355,age)),0.)
 var shut := smoothstep(.003,.016,local)*(1.-smoothstep(.085,scrape.y,local))
 var wing := (1.-smoothstep(.105,scrape.x,local))*(1.-smoothstep(.48,.555,age))
 return Vector2(shut*wing,wing)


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
 var contact: Vector3 = settings.get("contact",Vector3.ZERO)
 var texture: Vector3 = settings.get("texture",Vector3.ZERO)
 var count := RATE if flight else roundi(RATE*float(settings.duration))
 if flight:
  wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
  wave.loop_end = count
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var random := RandomNumberGenerator.new()
 random.seed = hash(source)
 var air := 0.0
 for index in count:
  var time := float(index)/RATE
  var amplitude := 0.0
  if flight:
   var phase := TAU*(float(settings.wing_hz)*time+float(settings.warble)*sin(TAU*4.0*time))
   var tone: Vector3 = settings.buzz
   amplitude = (tone.x*sin(phase)+tone.y*sin(2.0*phase)+tone.z*sin(3.0*phase))*(.82+.18*cos(TAU*3.0*time))
  else:
   match source:
    "crayfish-claws":
     for onset: float in [.055,.188]:
      var age := time-onset
      if age>=0. and age<.062:
       var contact_envelope := smoothstep(0.,.0018,age)*exp(-age*77.)*(1.-smoothstep(.045,.062,age))
       amplitude += contact_envelope*(.22*sin(TAU*545.*age)+.19*sin(TAU*1211.*age)+.20*random.randf_range(-1.,1.))
    "crayfish-tail-stroke":
     var grain := random.randf_range(-1.,1.)
     air = lerpf(air,grain,.042)
     var envelope := smoothstep(0.,.027,time)*(1.-smoothstep(.045,.26,time))
     amplitude = envelope*(.83*air+.15*sin(TAU*(95.*time-171.*time*time)))
    "atlas-moth":
     var grain := random.randf_range(-1.0,1.0)
     air = lerpf(air,grain,.12)
     var end := float(settings.duration)
     var envelope := smoothstep(.0,.009,time)*(1.0-smoothstep(.035,end,time))
     amplitude = envelope*(.63*air+.12*(grain-air)+.084*sin(TAU*(112.0*time-235.0*time*time)))
    "baltimore-checkerspot-wing","ebony-jewelwing-wing","swallowtail-butterfly","luna-moth","blue-morpho-butterfly":
     var grain := random.randf_range(-1.0,1.0)
     var luna := source=="luna-moth"
     air = lerpf(air,grain,.15 if luna else .27)
     var end := float(settings.duration)
     var envelope := smoothstep(0.0,end*.24,time)*(1.0-smoothstep(end*.48,end*.94,time))
     var flutter := sin(TAU*(94.0 if luna else 152.0)*time)
     amplitude = envelope*(air*.51+(grain-air)*(.09 if luna else .19)+.18*flutter)
    "wolf-spider":
     var within := fmod(time,scrape_timing.x)
     var envelope := smoothstep(0.0,.014,within)*(1.0-smoothstep(.048,scrape_timing.y,within))
     var tail := smoothstep(.0,.018,time)*(1.0-smoothstep(.55,.66,time))
     var grain := random.randf_range(-1.0,1.0)
     air = lerpf(air,grain,.14)
     amplitude = tail*envelope*(.15*sin(TAU*166.0*within)+.11*sin(TAU*241.0*within)+.38*air)
    "garden-orb-weaver-spider":
     var grain := random.randf_range(-1.,1.)
     air = lerpf(air,grain,.21)
     var attack := smoothstep(0.,.005,time)
     var release := 1.-smoothstep(.19,.285,time)
     var fundamental := .35*sin(TAU*129.*time)*exp(-time*16.)
     var overtones := (.19*sin(TAU*198.*time)+.11*sin(TAU*287.*time))*exp(-time*33.)
     amplitude = attack*release*(fundamental+overtones+.29*(grain-air)*exp(-time*97.))
    "pill-bug-litter","water-strider-contact","jewel-beetle","red-ladybug","black-garden-ant","green-praying-mantis":
     var grain := random.randf_range(-1.0,1.0)
     air = lerpf(air,grain,contact.x)
     var end := float(settings.duration)
     var envelope := smoothstep(0.0,.0035,time)*(1.0-smoothstep(end*.34,end*.91,time))
     var tap := sin(TAU*contact.y*time)*exp(-time*contact.z)
     amplitude = envelope*(.40*air+.14*(grain-air)+.18*tap)
    "acorn-weevil","aphid","common-earthworm","garden-snail","housefly-groom":
     var grain := random.randf_range(-1.0,1.0)
     air = lerpf(air,grain,texture.x)
     var end := float(settings.get("active",settings.duration))
     var envelope := smoothstep(end*.10,end*.31,time)*(1.0-smoothstep(end*.57,end*.96,time))
     var contact_motion := .62+.38*cos(TAU*(3.4/end)*time)
     amplitude = envelope*contact_motion*(.54*air+.13*(grain-air)+.095*sin(TAU*texture.y*time))*texture.z*1.75
    "house-cricket":
     var within_chirp := fmod(time,CRICKET_CHIRP_SPACING)
     var pulse := fmod(within_chirp,CRICKET_TOOTH_SPACING)
     if within_chirp<3.*CRICKET_TOOTH_SPACING:
      var envelope := smoothstep(0.0,.0025,pulse)*(1.0-smoothstep(.011,.018,pulse))
      amplitude = envelope*(.43*sin(TAU*4800.0*pulse)+.037*sin(TAU*9600.0*pulse))
    "cicada":
     var breath := cicada_pulse(time).y
     var pulse := pow(.5+.5*cos(TAU*(81.*time+6.9*time*time)),1.85)
     var offset := .11*sin(TAU*8.2*time)
     var ring := .29*sin(TAU*3980.*time+offset)+.18*sin(TAU*4235.*time)+.075*sin(TAU*4565.*time)
     amplitude = breath*(.29+.71*pulse)*ring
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
