extends RefCounted
## Four feet carry the body while the raptorial pair stays folded or strikes.
const Gait := preload("res://scripts/woodland_arthropod_gait.gd")
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const MeshFit := preload("res://scripts/woodland_mantis_mesh.gd")

const SOURCE := "green-praying-mantis"
const FEED_TIME := 1.08
const CATCH := .348
const WAIT := 1.06
const GROOM_BEAT := .86
const GROOM_TIME := 2.*GROOM_BEAT
const BRUSH_CONTACT := .345
const REST_GROOM_START := .30
const MOUTHPART := Vector3(.014,.593,.510)
const TARSUS := Vector3(.26154,.48431,.63213)

static var grasp_stream: AudioStreamWAV
static var brush_stream: AudioStreamWAV

var visual: MeshInstance3D
var coat: ShaderMaterial
var gait: Gait
var footsteps: Sounds
var grasp: AudioStreamPlayer3D
var brush: AudioStreamPlayer3D
var clock := 0.
var resting_age := 0.
var groom_this_rest := false
var last_groom := INF
var groom_interrupted := false
var last_meal := -1.
var pose := Vector4.ZERO
var groom := Vector4.ZERO
var caught := false
var brushed := false
var foot := -1


func bind(model: MeshInstance3D, legs: Gait, emitter: Sounds = null) -> void:
 visual = model
 gait = legs
 coat = gait.coat
 footsteps = emitter
 if grasp_stream == null:grasp_stream = make_grasp()
 grasp = AudioStreamPlayer3D.new()
 grasp.name = "PreyContact"
 grasp.stream = grasp_stream
 grasp.volume_db = -39. if emitter else -26.
 grasp.unit_size = .16
 grasp.max_distance = .84 if emitter else 2.3
 visual.add_child(grasp)
 if brush_stream == null:brush_stream = make_brush()
 brush = AudioStreamPlayer3D.new()
 brush.name = "ForelegBrush"
 brush.stream = brush_stream
 brush.volume_db = -45. if emitter else -28.
 brush.unit_size = .15
 brush.max_distance = .65 if emitter else 1.9
 visual.add_child(brush)


func advance_resident(delta: float, distance: float, planted: bool, moving: bool, quiet: bool) -> StringName:
 if resting_age==0. and quiet and planted:
  groom_this_rest = fposmod(clock,8.)<2.4
 resting_age = resting_age+delta if quiet and planted else 0.
 var meal := resting_age-WAIT
 var hunting := not groom_this_rest and meal>=0. and meal<FEED_TIME
 var elapsed := resting_age-REST_GROOM_START
 var cleaning := groom_this_rest and elapsed>=0. and elapsed<GROOM_TIME
 var hit := sample(delta,distance,planted,meal if hunting else -1.,INF,elapsed if cleaning else INF)
 if hit:
  footsteps.global_position = visual.to_global(_foot_at(foot))
 footsteps.advance_event(delta,moving and visual.is_visible_in_tree(),hit)
 if hunting:return &"ambushing"
 if cleaning and not groom_interrupted:return &"grooming"
 return &""


func grooming_time_left() -> float:
 return GROOM_TIME-last_groom if is_finite(last_groom) and not groom_interrupted else 0.


func sample(delta: float, distance: float, planted: bool, meal: float, cue_age: float, grooming_age := INF) -> bool:
 clock += delta
 var hit := gait.advance(delta,distance,planted,clock)
 foot = 1 if gait.contact%2 else 5
 if planted and is_finite(cue_age):
  # Put the lift just before the contact in the audible three-tap phrase.
  var spacing := Sounds.CONTACT_PHRASE_SPACING
  var tap := floori((cue_age+.058)/spacing)
  var before := cue_age-tap*spacing
  if tap<3 and before<0.:
   var tapping_foot := 1+4*(tap%2)
   gait.lift[tapping_foot] += .137*sin(PI*clampf(-before/.058,0.,1.))*(1.-gait.moving)
   coat.set_shader_parameter(&"arthropod_lift",gait.lift)
 var foraging := planted and gait.moving<.19 and meal>=0. and meal<FEED_TIME
 var aim := 0.
 var dart := 0.
 var hold := 0.
 var chew := 0.
 if foraging:
  aim = smoothstep(.03,.25,meal)*(1.-smoothstep(.29,.39,meal))
  dart = smoothstep(.270,.322,meal)*(1.-smoothstep(.331,.386,meal))
  hold = smoothstep(.317,.370,meal)*(1.-smoothstep(.72,1.01,meal))
  chew = hold*smoothstep(.40,.48,meal)*(.56+.44*sin(34.*meal))
 var stalk := (1.-gait.moving)*(1.-maxf(dart,hold))
 var yaw := sin(clock*3.7)*.19*stalk
 # Positive tibia opens the spiny catching surface. The thigh follows
 # through, then draws the prey back to the mouth while the other feet brace.
 pose = Vector4(-.12*aim-.82*dart-.42*hold,1.44*dart+.14*hold,yaw,.13*aim+.22*hold)
 chew = maxf(chew,_groom(grooming_age,delta,distance,planted and not foraging))
 coat.set_shader_parameter(&"mantis_pose",pose)
 coat.set_shader_parameter(&"mantis_mouth",chew)
 caught = foraging and last_meal<CATCH and meal>=CATCH
 last_meal = meal if foraging else -1.
 if caught and visual.is_visible_in_tree():
  var hinge: Vector3 = MeshFit.FORE[1]
  var shoulder: Vector3 = MeshFit.FORE[0]
  var contact: Vector3 = MeshFit.FORE[2]
  contact = hinge+(contact-hinge).rotated(Vector3.RIGHT,pose.y)
  contact = shoulder+(contact-shoulder).rotated(Vector3.RIGHT,pose.x)
  contact.x = 0.
  grasp.position = contact
  grasp.play()
 elif not foraging and grasp.playing:
  grasp.stop()
 return hit


func _groom(age: float, delta: float, distance: float, available: bool) -> float:
 groom = Vector4.ZERO
 brushed = false
 var active := age>=0. and age<GROOM_TIME
 if not active or age<last_groom:groom_interrupted = false
 if active:
  groom_interrupted = groom_interrupted or not available or distance>.032*delta
 var mouth := 0.
 if active and not groom_interrupted:
  var second := age>=GROOM_BEAT
  var side := 1. if second else -1.
  var beat := age-GROOM_BEAT*float(second)
  var reach := smoothstep(.09,.33,beat)*(1.-smoothstep(.57,.79,beat))
  var cleaning := smoothstep(.31,.37,beat)*(1.-smoothstep(.53,.59,beat))
  var draw := sin((beat-BRUSH_CONTACT)*27.)*cleaning
  groom = Vector4(side,-.10*reach,(-.53+.07*draw)*reach,1.27*reach)
  pose.z = lerpf(pose.z,-side*.12,reach)
  pose.w = .17*reach
  mouth = cleaning*(.44+.16*draw)
  var onset := BRUSH_CONTACT+GROOM_BEAT*float(second)
  brushed = last_groom<onset and age>=onset
  if brushed and visual.is_visible_in_tree():
   brush.position = tarsus_position().lerp(mouth_position(mouth),.5)
   brush.play()
 elif brush.playing:
  brush.stop()
 last_groom = age if active else INF
 coat.set_shader_parameter(&"mantis_groom",groom)
 return mouth


func tarsus_position() -> Vector3:
 var shoulder: Vector3 = MeshFit.FORE[0]
 var elbow: Vector3 = MeshFit.FORE[1]
 shoulder.x *= groom.x
 elbow.x *= groom.x
 var tip := Vector3(TARSUS.x*groom.x,TARSUS.y,TARSUS.z)
 tip = elbow+(tip-elbow).rotated(Vector3.RIGHT,groom.z)
 tip = shoulder+(tip-shoulder).rotated(Vector3.RIGHT,groom.y)
 return shoulder+(tip-shoulder).rotated(Vector3.DOWN,groom.x*groom.w)


func mouth_position(open: float) -> Vector3:
 var face := smoothstep(.48,.63,MOUTHPART.y)
 var point := Vector3(MOUTHPART.x*groom.x,MOUTHPART.y,MOUTHPART.z)
 var neck := Vector3(0.,.595,.303)
 point = neck+(point-neck).rotated(Vector3.DOWN,pose.z*face)
 point = neck+(point-neck).rotated(Vector3.RIGHT,pose.w*face)
 point.y -= .046*open*face*smoothstep(.402,.512,MOUTHPART.z)
 return point


func _foot_at(index: int) -> Vector3:
 var tip: Vector3 = gait.fit.legs[index%4][2]
 tip.x *= 1. if index>=4 else -1.
 return tip+Vector3(0.,gait.lift[index],gait.reach[index])


static func make_grasp() -> AudioStreamWAV:
 var result := AudioStreamWAV.new()
 result.mix_rate = Sounds.RATE
 result.format = AudioStreamWAV.FORMAT_16_BITS
 var pcm := PackedByteArray()
 pcm.resize(roundi(.096*Sounds.RATE)*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = 30808
 var low := 0.
 for i in pcm.size()/2:
  var age := float(i)/Sounds.RATE
  var grain := rng.randf_range(-1.,1.)
  low = lerpf(low,grain,.24)
  var snap := smoothstep(0.,.002,age)*exp(-82.*age)
  var brush := smoothstep(.009,.031,age)*(1.-smoothstep(.043,.088,age))
  var sound := snap*(.24*sin(TAU*488.*age)+.48*low)+brush*.39*(grain-low)
  pcm.encode_s16(i*2,roundi(sound*32767.))
 result.data = pcm
 return result


static func make_brush() -> AudioStreamWAV:
 var result := AudioStreamWAV.new()
 result.mix_rate = Sounds.RATE
 result.format = AudioStreamWAV.FORMAT_16_BITS
 var pcm := PackedByteArray()
 pcm.resize(roundi(.187*Sounds.RATE)*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = 8037
 var grain := 0.
 var body := 0.
 for i in pcm.size()/2:
  var age := float(i)/Sounds.RATE
  grain = lerpf(grain,rng.randf_range(-1.,1.),.34)
  body = lerpf(body,grain,.14)
  var passes := .53+.47*cos(TAU*19.*age)
  var envelope := smoothstep(0.,.013,age)*(1.-smoothstep(.112,.183,age))
  var texture := .48*(grain-body)+.16*body
  pcm.encode_s16(i*2,roundi(32767.*texture*envelope*passes))
 result.data = pcm
 return result
