extends RefCounted
## A bull elk's rising call, sustained whistle, falling note and two grunts.
const SOURCE := "elk-bull"
const RATE := 24000
const TIME := 2.15
const FIRST := .060
const PEAK := .486
const TURN := 1.028
const FALL := 1.414
const GRUNTS := Vector2(1.549,1.812)
const GRUNT_TIME := .153
const SYLLABLES := [[FIRST,FALL-FIRST,418,2350,481],
 [GRUNTS.x,GRUNT_TIME,140,245,119],[GRUNTS.y,GRUNT_TIME,123,202,93]]
const SNOUT := Vector2(.200,.742)

static var stream: AudioStreamWAV


static func posture(time: float) -> Vector4:
 var breath := _window(time,.0,.20,1.360,1.532)
 var reach := _window(time,.118,.561,1.091,1.485)
 var whistle := _window(time,FIRST,.224,1.244,FALL)
 var grunt := maxf(_grunt(time,GRUNTS.x),.82*_grunt(time,GRUNTS.y))
 var lift := .077*breath+.345*reach+.098*grunt
 var jaw := .245*whistle+.345*grunt
 var throat := .23*breath+.64*whistle+.83*grunt
 return Vector4(-lift,.070*breath+.118*reach+.051*grunt,jaw,throat)


static func sound() -> AudioStreamWAV:
 if stream!=null:return stream
 var count := roundi(TIME*RATE)
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = 9287
 var flute_phase := 0.
 var throat_phase := 0.
 var air := 0.
 var last := 0.
 for index in count:
  var time := float(index)/RATE
  var raw := rng.randf_range(-1.,1.)
  air = lerpf(air,raw,.125)
  var grain := raw-last
  last = raw
  var whistle := _window(time,FIRST,PEAK-.087,1.242,FALL)
  var low_call := _window(time,.017,.18,.389,.683)+.56*_window(time,1.015,1.202,1.343,1.458)
  var grunt := maxf(_grunt(time,GRUNTS.x),.79*_grunt(time,GRUNTS.y))
  var flutter := sin(TAU*6.7*time)*sin(TAU*1.19*time+.73)
  flute_phase += TAU*_frequency(time)*(1.+.012*flutter)/RATE
  throat_phase += TAU*(130.+28.*sin(time*3.11)+37.*grunt+13.*flutter)/RATE
  var high := whistle*(.54*sin(flute_phase)+.101*sin(2.*flute_phase+.13)+.029*sin(3.*flute_phase))
  var chest := (.29*low_call+.51*grunt)*(sin(throat_phase)+.41*sin(2.*throat_phase)+.17*sin(3.*throat_phase))
  var airflow := (.08*low_call+.042*whistle+.15*grunt)*air+.025*grunt*grain
  var sample := (high+chest+airflow)*(.87+.064*flutter)
  pcm.encode_s16(2*index,roundi(32767.*clampf(sample,-.94,.94)))
 stream = AudioStreamWAV.new()
 stream.format = AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate = RATE
 stream.data = pcm
 return stream


static func _frequency(time: float) -> float:
 if time<PEAK:
  return exp(lerpf(log(418.),log(2350.),smoothstep(FIRST,PEAK,time)))
 if time<TURN:
  return lerpf(2350.,2190.,smoothstep(PEAK,TURN,time))
 return exp(lerpf(log(2190.),log(481.),smoothstep(TURN,FALL,time)))


static func _grunt(time: float, start: float) -> float:
 return _window(time,start,start+.028,start+.071,start+GRUNT_TIME)


static func _window(time: float, start: float, up: float, down: float, end: float) -> float:
 return smoothstep(start,up,time)*(1.-smoothstep(down,end,time))
