extends RefCounted
## Model-local measurements in the original upright skins.
const PILEATED := "pileated-woodpecker"
const RED_HEAD := "red-headed-woodpecker"
const NONE := -1
const TAPS := 0
const DRUM := 1
const FEED_TIME := 1.0
const RATE := 24000
const FITS := {
 PILEATED: {
  "tip":Vector3(0,.623,.464),"neck":Vector4(.432,-.070,.338,.585),
  "foot":Vector4(.119,-.150,.267,.138),"tail":Vector4(-.432,-.243,-.802,-.495),
  "bark":Vector2(.296,.182),"tail_bend":-.965,"ground_pitch":-1.06,"gap":.132,
  "taps":[.105,.331,.633,.837],"period":12.8,"display_at":7.3,
  "tone":Vector2(362.,688.),"reach":16.,
 },
 RED_HEAD: {
  "tip":Vector3(0,.844,.361),"neck":Vector4(.580,-.090,.464,.710),
  "foot":Vector4(.137,.057,.334,.156),"tail":Vector4(-.427,-.162,-.815,-.490),
  "bark":Vector2(.396,.075),"tail_bend":-.581,"ground_pitch":-1.31,"gap":.118,
  "taps":[.090,.244,.501,.720],"period":10.6,"display_at":6.2,
  "tone":Vector2(622.,1237.),"reach":11.,
 },
}

static var programs: Dictionary[String,Array] = {}
var source: String
var visual: MeshInstance3D
var coat: ShaderMaterial
var voice: AudioStreamPlayer3D
var fit: Dictionary
var score: Array
var phase := 0.
var ground := 0.
var brace := 0.
var stroke := 0.
var head := Vector4.ZERO
var grip := Vector4.ZERO
var tail_angle := 0.
var bill := Vector3.ZERO
var current_phrase := NONE
var last_age := -1.


static func program(species: String, phrase: int) -> Dictionary:
 if not programs.has(species):
  var fit: Dictionary = FITS[species]
  var taps := PackedFloat32Array(fit.taps)
  var drum := PackedFloat32Array()
  var at := .075
  var count := 39 if species==PILEATED else 42
  for index in count:
   drum.append(at)
   if species==PILEATED:
    # The two ends of the rolling drum are slightly quicker than the middle.
    at += lerpf(.057,.076,sin(PI*index/float(count-1)))
   else:
    at += .046+.003*sin(index*1.82)
    if index==20:at += .32
  programs[species] = [
   {"strikes":taps,"stream":_render_phrase(taps,fit.tone,hash(species),false)},
   {"strikes":drum,"stream":_render_phrase(drum,fit.tone,hash(species)+31,true)},
  ]
 return programs[species][phrase]


static func _render_phrase(strikes: PackedFloat32Array, tone: Vector2, seed: int, drum: bool) -> AudioStreamWAV:
 var sound := AudioStreamWAV.new()
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate = RATE
 var bins := PackedFloat32Array()
 bins.resize(ceili((strikes[-1]+.078)*RATE))
 var noise := RandomNumberGenerator.new()
 noise.seed = seed
 for index in strikes.size():
  var first := roundi(strikes[index]*RATE)
  var power := noise.randf_range(.88,1.07)
  if drum:
   power *= .67+.33*sin(PI*index/float(strikes.size()-1))
  for i in roundi(.071*RATE):
   var t := float(i)/RATE
   var cavity := .37*sin(TAU*tone.x*t)*exp(-t*91.)
   cavity += .21*sin(TAU*tone.y*t)*exp(-t*162.)
   var chip := noise.randf_range(-.31,.31)*exp(-t*540.)
   var envelope := smoothstep(0.,.001,t)*(1.-smoothstep(.047,.070,t))
   bins[first+i] += power*envelope*(cavity+chip)
 var pcm := PackedByteArray()
 pcm.resize(bins.size()*2)
 for i in bins.size():
  pcm.encode_s16(i*2,roundi(clampf(bins[i],-.94,.94)*32767.))
 sound.data = pcm
 return sound


func bind(model: MeshInstance3D, species: String) -> void:
 source = species
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[source]
 score = [program(source,TAPS),program(source,DRUM)]
 coat.set_shader_parameter(&"woodpecker_neck",fit.neck)
 coat.set_shader_parameter(&"woodpecker_foot",fit.foot)
 coat.set_shader_parameter(&"woodpecker_tail",fit.tail)
 voice = AudioStreamPlayer3D.new()
 voice.name = "WoodContact"
 voice.max_distance = fit.reach
 voice.unit_size = .86
 voice.volume_db = -22.
 visual.add_child(voice)


func foot_center() -> Vector3:
 var foot: Vector4 = fit.foot
 return Vector3(0.,foot.y,foot.z)


func _sound(phrase: int, age: float) -> void:
 var restart := phrase!=current_phrase or age+.0001<last_age
 current_phrase = phrase
 last_age = age
 if phrase==NONE or restart:voice.stop()
 if phrase!=NONE and restart and age<.17 and visual.is_visible_in_tree():
  voice.stream = score[phrase].stream
  voice.play(maxf(age,0.))


func resident(delta: float, time: float, startled: bool, attention: float) -> StringName:
 var age := fposmod(time,float(fit.period))
 var phrase := NONE
 if age<float(score[TAPS].stream.get_length()):
  phrase = TAPS
 elif age>=float(fit.display_at):
  age -= float(fit.display_at)
  if age<float(score[DRUM].stream.get_length()):phrase = DRUM
 if startled or not visual.is_visible_in_tree() or (phrase!=current_phrase and age>=.17):phrase = NONE
 # An interrupted phrase stays silent until the next onset.
 _sound(phrase,age)
 _pose(delta,phrase,age,0.,1.,0.,0.,attention)
 if startled:return &"alert"
 if phrase==DRUM:return &"drumming"
 return &"pecking" if phrase==TAPS else &"watching"


func player(delta: float, action: String, left: float, climb_phase: float, climb_drive: float,
  climbing: bool, grounded: bool, swim: bool, flying: bool, motion_phase: float, motion_drive: float) -> void:
 var phrase := NONE
 var age := 0.
 if action=="Wildlife_Call" and left>0.:
  phrase = DRUM
  age = float(score[DRUM].stream.get_length())-left
 elif action=="Wildlife_Feed" and left>0.:
  phrase = TAPS
  age = FEED_TIME-left
 _sound(TAPS if phrase==TAPS and not flying and not swim else NONE,age)
 var listen := sin((1.18-left)*7.9)*smoothstep(.0,.16,left) if action=="Wildlife_Display" else 0.
 var hold := (climb_drive if climbing else motion_drive)*float(grounded or climbing or swim)
 var stride := climb_phase*TAU if climbing else motion_phase
 _pose(delta,phrase,age,float(grounded),float(climbing),stride,hold,listen*.91)


func _strike_at(phrase: int, age: float) -> float:
 if phrase==NONE:return 0.
 var strikes: PackedFloat32Array = score[phrase].strikes
 var lead := .065 if phrase==TAPS else .024
 var release := .071 if phrase==TAPS else .028
 var pull := 0.
 for strike in strikes:
  var since := age-strike
  if since< -lead:break
  pull = maxf(pull,smoothstep(-lead,0.,since)*(1.-smoothstep(0.,release,since)))
 return pull


func _pose(delta: float, phrase: int, age: float, stood: float, on_bark: float,
  step: float, stride: float, attention: float) -> void:
 phase += delta
 ground = move_toward(ground,stood,delta*8.)
 brace = move_toward(brace,on_bark,delta*8.)
 stroke = _strike_at(phrase,age)
 var force := stroke*(1. if phrase==TAPS else .56)
 var neck: Vector4 = fit.neck
 var tip: Vector3 = fit.tip
 var pitch := .244*force-.054*sin(phase*2.1)*(1.-stroke)-.76*ground
 var glance := (.64*attention+.065*sin(phase*2.4))*(1.-stroke)*(.86+.14*brace)
 var muzzle := (Vector2(tip.y,tip.z)-Vector2(neck.x,neck.y)).rotated(pitch)+Vector2(neck.x,neck.y)
 var bark: Vector2 = fit.bark
 var reach := bark.x+bark.y*muzzle.x-muzzle.y-float(fit.gap)*(1.-force)
 reach = lerpf(.112*force,reach,brace)
 # Bring light strokes to the bark as well, with a smaller head swing.
 reach += brace*stroke*(1.-force)*float(fit.gap)
 head = Vector4(pitch,reach,glance,.021*force)
 tail_angle = float(fit.tail_bend)*brace-.050*cos(step)*stride*brace+.14*ground
 grip = Vector4.ZERO
 for side in 2:
  var beat := step+float(side)*PI
  var recover := maxf(0.,cos(beat))
  grip[2*side] = .103*sin(beat)*stride
  grip[2*side+1] = -.106*recover*stride
 var pointed := Vector2(0.,muzzle.y+reach-neck.y).rotated(glance)
 bill = Vector3(pointed.x,muzzle.x,pointed.y+neck.y)
 voice.position = bill
 coat.set_shader_parameter(&"woodpecker_head",head)
 coat.set_shader_parameter(&"woodpecker_grip",grip)
 coat.set_shader_parameter(&"woodpecker_tail_angle",tail_angle)
