extends RefCounted

const Meshes := preload("res://scripts/woodland_animal_meshes.gd")
const Voice := preload("res://scripts/woodland_bird_calls.gd")
const FEED_TIME := 1.18
const TRANSFER := .757
const HOLD := 6.8
const RUSTLE := {
 "syllables":[[.0,.043,476,1640,258],[.048,.034,615,1215,304]],
 "harmonics":Vector4(.12,.044,.014,.004),"roughness":.78,"bright_noise":true,
}

static var seed_sound: AudioStreamWAV
var mesh: MeshInstance3D
var head: Node3D
var food: Meshes.LimbJoint
var paws: Array[Node3D]
var voice: AudioStreamPlayer3D
var slot := -1
var previous_age := INF
var transferred := false
var carry := Vector2.ZERO
var fullness := Vector2.ZERO


func bind(coat: MeshInstance3D, face: Node3D, seed: Meshes.LimbJoint, forepaws: Array[Node3D]) -> void:
 mesh = coat
 head = face
 food = seed
 paws = forepaws
 if seed_sound==null:seed_sound = Voice.synthesize(RUSTLE,845)
 voice = AudioStreamPlayer3D.new()
 voice.name = "SeedStow"
 voice.stream = seed_sound
 voice.unit_size = .47
 voice.max_distance = 2.6
 voice.volume_db = -37.
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 head.add_child(voice)


func sample(delta: float, elapsed: float, unload := false) -> void:
 carry = Vector2.ZERO if unload else Vector2(maxf(0.,carry.x-delta),maxf(0.,carry.y-delta))
 var packing := is_finite(elapsed) and elapsed>=0. and elapsed<FEED_TIME
 var cheek := Vector3.ZERO
 if packing:
  if not is_finite(previous_age) or elapsed<previous_age-.15:
   slot = (slot+1)%2
   transferred = false
  var side := -1. if slot==0 else 1.
  cheek = Vector3(side*.019,-.023,-.030)
  var tuck := smoothstep(.565,.733,elapsed)
  var grasp := tuck*(1.-smoothstep(.775,.938,elapsed))
  var shift := head.transform*cheek-food.position
  paws[slot].position += shift*grasp*.91
  paws[1-slot].position += shift*grasp*.55
  food.position += shift*tuck
  food.rig.set_bone_pose_scale(food.bone,food.rig.get_bone_pose_scale(food.bone)*
   maxf(.0001,1.-smoothstep(.666,.808,elapsed)))
  if elapsed>=TRANSFER and not transferred:
   carry[slot] = HOLD
   transferred = true
   if elapsed<TRANSFER+.10 and head.is_visible_in_tree():
    voice.position = cheek
    voice.play()
 elif transferred:
  food.rig.set_bone_pose_scale(food.bone,Vector3.ONE*.0001)
 if (not head.is_visible_in_tree() or not packing) and voice.playing:voice.stop()
 var old := fullness
 for index in 2:
  var target := .90*smoothstep(0.,1.10,carry[index])
  fullness[index] = move_toward(fullness[index],target,delta*(5.6 if target>fullness[index] else 2.3))
 if old!=fullness:
  mesh.set_blend_shape_value(0,fullness.x)
  mesh.set_blend_shape_value(1,fullness.y)
 previous_age = elapsed if packing else INF
