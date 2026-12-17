extends RefCounted
## Four feet carry the body while the raptorial pair stays folded or strikes.
const Gait := preload("res://scripts/woodland_arthropod_gait.gd")
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const MeshFit := preload("res://scripts/woodland_mantis_mesh.gd")

const SOURCE := "green-praying-mantis"
const FEED_TIME := 1.08
const CATCH := .348
const WAIT := 1.06

static var grasp_stream: AudioStreamWAV

var visual: MeshInstance3D
var coat: ShaderMaterial
var gait: Gait
var footsteps: Sounds
var grasp: AudioStreamPlayer3D
var clock := 0.
var resting_age := 0.
var last_meal := -1.
var pose := Vector4.ZERO
var caught := false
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


func advance_resident(delta: float, distance: float, planted: bool, moving: bool, quiet: bool) -> bool:
 resting_age = resting_age+delta if quiet and planted else 0.
 var meal := resting_age-WAIT
 var hunting := meal>=0. and meal<FEED_TIME
 var hit := sample(delta,distance,planted,meal if hunting else -1.,0.,INF)
 if hit:
  footsteps.global_position = visual.to_global(_foot_at(foot))
 footsteps.advance_event(delta,moving and visual.is_visible_in_tree(),hit)
 return hunting


func sample(delta: float, distance: float, planted: bool, meal: float, peering: float, cue_age: float) -> bool:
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
 var yaw := sin(clock*3.7)*(.19+.32*peering)*stalk
 # Positive tibia opens the spiny catching surface. The thigh follows
 # through, then draws the prey back to the mouth while the other feet brace.
 pose = Vector4(-.12*aim-.82*dart-.42*hold,1.44*dart+.14*hold,yaw,.13*aim+.22*hold)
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
