extends RefCounted
## Skeletal poses shared by the bank squirrel and the smaller forest chipmunks.

const Meshes := preload("res://scripts/woodland_animal_meshes.gd")
const Voice := preload("res://scripts/woodland_bird_calls.gd")
const SQUIRREL := "res://assets/woodland/gray_squirrel.glb"
const CHIPMUNK := "res://assets/woodland/eastern_chipmunk.glb"
const CHEW := {
 "syllables":[[.0,.043,510,728,190],[.066,.032,325,418,183]],
 "harmonics":Vector4(.30,.12,.042,.01),"roughness":.69,"bright_noise":true,
}
const CHIRP := {
 "syllables":[[.0,.088,3150,4660,2830],[.167,.074,3390,4500,2960]],
 "harmonics":Vector4(.75,.11,.035,.0),"roughness":.14,
}
static var sounds := {}

var chip: bool
var skeleton: Skeleton3D
var haunch: Node3D
var chest: Node3D
var head: Node3D
var tail: Node3D
var brush: Node3D
var nut: Meshes.LimbJoint
var feet: Array[Node3D] = []
var rest := {}
var voice: AudioStreamPlayer3D
var next_sound := 0.0
var chewing := false


func fit(animal: Node3D, small: bool) -> bool:
 chip = small
 var path := CHIPMUNK if chip else SQUIRREL
 if not ResourceLoader.exists(path,"PackedScene"):
  return false
 var scene := load(path) as PackedScene
 if scene == null:
  return false
 var model := scene.instantiate()
 skeleton = model.get_node_or_null("Skeleton3D") as Skeleton3D
 var coat := model.get_node_or_null("Skeleton3D/Coat") as MeshInstance3D
 if skeleton==null or coat==null or coat.skin==null:
  model.free()
  return false
 animal.add_child(model)
 coat.extra_cull_margin = .22
 haunch = _joint("Haunch")
 chest = _joint("Chest")
 head = _joint("Head")
 tail = _joint("Tail")
 brush = _joint("Brush")
 nut = _joint("Acorn")
 for side in ["Left","Right"]:
  feet.append(_joint(side+"Hand"))
  feet.append(_joint(side+"Foot"))
 animal.set_meta("rodent",self)
 animal.set_meta("head",head)
 animal.set_meta("tail",tail)
 animal.set_meta("feet",feet)
 if not sounds.has(chip):
  sounds[chip] = Voice.synthesize(CHIRP if chip else CHEW,473 if chip else 815)
 voice = AudioStreamPlayer3D.new()
 voice.name = "CoverChirp" if chip else "Nibble"
 voice.stream = sounds[chip]
 voice.bus = &"Pond Ambience"
 voice.unit_size = .85 if chip else .62
 voice.max_distance = 6.0 if chip else 3.5
 voice.volume_db = -27.0 if chip else -32.0
 head.add_child(voice)
 return true


func _joint(label: String) -> Meshes.LimbJoint:
 var joint := Meshes.LimbJoint.new()
 var index := skeleton.find_bone(label)
 joint.name = label
 joint.position = skeleton.get_bone_rest(index).origin
 rest[joint] = joint.position
 skeleton.add_child(joint)
 joint.bind_joint(skeleton,index)
 return joint


func sound(time: float) -> void:
 if time<next_sound or not head.is_visible_in_tree():
  return
 next_sound = time+(4.2 if chip else .22)
 voice.pitch_scale = 1.0+.055*sin(time*33.0)
 if DisplayServer.get_name()!="headless":
  voice.play()


# The bind pose already holds the nut exactly between both palms. Fold the
# spine forward for travel, leaving the skull level and the tail free to trail.
func pose(time: float, cycle: float, stride: float, sit: float, crouch: float,
  sniff := 0.0, pickup := 0.0) -> void:
 var low := 1.0-sit
 var size := .61 if chip else 1.0
 var beat := cycle*TAU
 var swing := sin(beat)*stride
 # Push off the hind feet, then reach forward and land on both hands.
 var lift := pow(.5-.5*cos(beat+.94),2.)*stride
 var chew := sin(time*(27.0 if chip else 23.0))*sit
 var breath := .0022*sin(time*5.1)*size
 var hip: Vector3 = rest[haunch]
 var rise := (.032*lift+.006*low-.009*crouch)*size
 haunch.position = hip+Vector3(0,rise,.049*low*size-.021*sniff)
 haunch.rotation.x = -.27*low+.07*swing
 var pitch := (-.95 if chip else -.69)*low+.11*swing-.13*sniff-.145*crouch
 var spine := Basis(Vector3.RIGHT,pitch)
 chest.position = haunch.position+spine*(rest[chest]-hip)+Vector3.UP*breath
 chest.rotation.x = pitch
 head.position = haunch.position+spine*(rest[head]-hip)+Vector3.UP*(breath+.002*chew*size)
 head.rotation = Vector3(-.17*low-.025*chew+.065*swing,.086*sin(time*2.7)*(1.-stride)*(1.-sit),0)
 if sniff>0.:
  head.position = head.position.lerp(Vector3(0,.078+.002*sin(time*10.4),-.164),sniff)
  head.rotation.x = lerpf(head.rotation.x,-.57+.035*sin(time*10.4),sniff)
  head.rotation.y *= 1.-sniff
 tail.position = haunch.position+haunch.basis*(rest[tail]-hip)
 if chip:
  tail.position.z -= .010*low
 tail.rotation.x = (1.02 if chip else .93)*low+.09*sin(beat-.91)*stride+.045*sin(time*3.45)
 tail.rotation.y = .10*sin(time*3.8)*low
 brush.position = tail.position+tail.basis*(rest[brush]-rest[tail])
 brush.rotation = tail.rotation+Vector3(.105*sin(time*4.5-.7),0,.086*sin(time*3.1))
 _paws(beat,stride,size,low,chew,sniff)
 var held := smoothstep(.02,.46,sit) if chip else pickup
 nut.position = (feet[0].position+feet[2].position)*.5+(rest[nut]-rest[feet[0]]).y*Vector3.UP
 nut.position.z -= .041*sniff
 nut.rotation.x = -.28*low+.048*chew
 if held<=0.:
  nut.position = chest.position
 skeleton.set_bone_pose_scale(nut.bone,Vector3.ONE*maxf(.0001,held))
 chewing = sit>.86 and chew<-.54


func _paws(beat: float, stride: float, size: float, low: float, chew: float, sniff: float) -> void:
 for i in feet.size():
  var paw := feet[i]
  var side := -1.0 if i<2 else 1.0
  var front := i%2==0
  var step := beat+(.0 if front else PI)+side*.093
  var push := sin(step)*stride
  var fold := smoothstep(-.59,.95,cos(step))*stride
  var origin: Vector3 = rest[paw]
  var contact := origin
  if front:
   # The hands separate at takeoff and close around the food on sitting.
   contact = Vector3(side*.057,.029 if chip else .025,-.120)*size
   contact.y += (.002 if chip else .001)*push
   contact = contact.lerp(Vector3(side*.039,.021,-.186),sniff)
   origin.y += (.006 if chip else .003)+.002*size*chew
  else:
   contact.z += .073*size
  contact.y += .032*fold*size
  # During stance the paw travels back relative to the forward-moving root.
  contact.z -= push*.038*size
  paw.position = origin.lerp(contact,low)
  if front:
   paw.basis = Basis(Vector3.UP,-side*.19*low)*Basis(Vector3.RIGHT,-.41*low-.245*push*fold)
   paw.basis *= Basis(Vector3.BACK,side*(1.25 if chip else 1.12)*low*(1.-.45*sniff))
  else:
   paw.rotation.x = -.38*push*fold
   paw.rotation.y = -side*.062*low
