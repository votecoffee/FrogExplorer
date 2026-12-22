extends RefCounted
## Each pulse accompanies a small forward movement of the pectoral spine.
## Fine et al., PMID 8873247 and the American Fisheries Society spine review.

const SOURCE := "channel-catfish"
const TIME := .48
const RELEASE := .286
const RATE := 24000
const HINGE := Vector3(.183,-.186,.414)
# Onset, ringing time, gain.
const PULSES := [
 Vector3(.057,.010,.49),Vector3(.078,.009,.67),Vector3(.103,.012,.77),
 Vector3(.135,.013,1.),Vector3(.158,.010,.75),Vector3(.187,.012,.89),
 Vector3(.218,.011,.69),
]

static var stream: AudioStreamWAV


static func extension(age: float) -> float:
 if age<0. or age>=TIME:return 0.
 var sweep := .085*smoothstep(.018,.051,age)
 for hit: Vector3 in PULSES:
  sweep += (.915/float(PULSES.size()))*smoothstep(hit.x-.001,hit.x+.004,age)
 return sweep*(1.-smoothstep(RELEASE,.433,age))


static func sound() -> AudioStreamWAV:
 if stream:return stream
 var noise := RandomNumberGenerator.new()
 noise.seed = 74416
 var pcm := PackedByteArray()
 pcm.resize(roundi(TIME*RATE)*2)
 for pulse: Vector3 in PULSES:
  var start := roundi(pulse.x*RATE)
  var tint := noise.randf_range(.93,1.08)
  var low := 0.
  var chest := 0.
  for i in roundi(pulse.y*RATE):
   var age := float(i)/RATE
   var grain := noise.randf_range(-1.,1.)
   low = lerpf(low,grain,.29)
   chest = lerpf(chest,low,.074)
   var pulse_edge := smoothstep(0.,.0007,age)*(1.-smoothstep(.62*pulse.y,pulse.y,age))
   var ring := .30*sin(TAU*455.*tint*age)+.17*sin(TAU*918.*tint*age)
   var pressure := (.54*chest+.48*(low-chest)+ring)*exp(-335.*age)
   pcm.encode_s16(2*(start+i),roundi(32767.*pressure*pulse_edge*pulse.z))
 stream = AudioStreamWAV.new()
 stream.format = AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate = RATE
 stream.data = pcm
 return stream
