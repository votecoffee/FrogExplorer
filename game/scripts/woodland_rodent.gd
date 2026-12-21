extends RefCounted
## Skeletal poses shared by the bank squirrel and the smaller forest chipmunks.

const Meshes := preload("res://scripts/woodland_animal_meshes.gd")
const ChipmunkPouch := preload("res://scripts/woodland_chipmunk_pouch.gd")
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
# The lowest toe vertices in the fitted GLBs, in bind space. Hands and
# hind feet have different pivots, and the two sides are not mirror images.
const GRAY_TOES := [
 Vector3(-.00907,.13599,-.16258), Vector3(-.04801,.0,-.10140),
 Vector3(.01184,.13413,-.16255), Vector3(.04760,.00012,-.10140),
]
const CHIP_TOES := [
 Vector3(-.01227,.10009,-.09560), Vector3(-.04791,.0,-.05480),
 Vector3(.01176,.10088,-.09496), Vector3(.04865,.00001,-.05632),
]
static var sounds := {}
static var acorn_mesh: ArrayMesh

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
var shore_nut: MeshInstance3D
var bank_surface: Callable
var actor: Node3D
var heading := NAN
var turn := 0.
var cycle_distance := .28
var step_cycle := 0.
var pouch: ChipmunkPouch


func fit(animal: Node3D, small: bool) -> bool:
 actor = animal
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
 if chip and coat.mesh.get_blend_shape_count()==2:
  pouch = ChipmunkPouch.new()
  pouch.bind(coat,head,nut,[feet[0],feet[2]])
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


# The acorn is a rigid island of the same textured GLB. Copy only those
# triangles once so the prop can stay on the bank while the animal is away.
func set_shore_acorn(anchor: Node3D) -> void:
 if acorn_mesh==null:
  var source: Mesh = skeleton.get_node("Coat").mesh
  var arrays := source.surface_get_arrays(0)
  var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
  var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
  var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for index in arrays[Mesh.ARRAY_INDEX]:
   if joints[4*index]!=nut.bone:
    continue
   surface.set_normal(normals[index])
   surface.set_uv(uvs[index])
   surface.add_vertex(positions[index]-rest[nut])
  surface.index()
  surface.generate_tangents()
  surface.set_material(source.surface_get_material(0))
  acorn_mesh = surface.commit()
 shore_nut = MeshInstance3D.new()
 shore_nut.name = "Acorn"
 shore_nut.mesh = acorn_mesh
 shore_nut.position.y = -acorn_mesh.get_aabb().position.y-.012
 anchor.add_child(shore_nut)


# Follow the existing retreat/return path. Limit the change in facing, even
# when the first step toward shelter is directly behind the animal.
func steer(direction: Vector2, delta: float) -> Vector2:
 var target := atan2(-direction.x,-direction.y)
 if not is_finite(heading) or delta<=0.:
  heading = target
  turn = 0.
 else:
  var change := clampf(angle_difference(heading,target),-20.*delta,20.*delta)
  heading = wrapf(heading+change,-PI,PI)
  turn = move_toward(turn,change/(20.*delta),delta*18.)
 return Vector2(-sin(heading),-cos(heading))


func scurry(distance: float, delta: float, time: float, effort: float, sit: float, crouch: float) -> void:
 if delta>0.:
  var speed := distance/delta
  # Longer, faster bounds on the dash. Keep the same phase on entering
  # cover and on resuming the patrol so a paw never jumps to a new step.
  cycle_distance = maxf(.12,speed/6.8)
  step_cycle = fposmod(step_cycle+distance/cycle_distance,1.)
  effort *= smoothstep(.0,.052,speed)
 pose(time,step_cycle,effort,sit,crouch)


# The bind pose already holds the nut exactly between both palms. Fold the
# spine forward for travel, leaving the skull level and the tail free to trail.
func pose(time: float, cycle: float, stride: float, sit: float, crouch: float,
  reach := 0.0, pickup := false, portion := 1.) -> void:
 var low := 1.0-sit
 var sniff := reach*low
 var size := .61 if chip else 1.0
 var beat := cycle*TAU
 var swing := sin(beat)*stride
 # Push off the hind feet, then reach forward and land on both hands.
 var lift := pow(.5-.5*cos(beat+.94),2.)*stride
 var chew := sin(time*(27.0 if chip else 23.0))*sit
 var breath := .0022*sin(time*5.1)*size
 var hip: Vector3 = rest[haunch]
 var rise := (.032*lift+.006*low-.009*crouch+.013*absf(turn))*size
 haunch.position = hip+Vector3(0,rise,.049*low*size-.043*sniff)
 haunch.rotation.x = -.27*low+.07*swing
 var pitch := (-.95 if chip else -.69)*low+.11*swing-.13*sniff-.145*crouch
 var spine := Basis(Vector3.RIGHT,pitch)
 chest.position = haunch.position+spine*(rest[chest]-hip)+Vector3.UP*breath
 chest.rotation.x = pitch
 head.position = haunch.position+spine*(rest[head]-hip)+Vector3.UP*(breath+.002*chew*size)
 head.rotation = Vector3(-.17*low-.025*chew+.065*swing,.086*sin(time*2.7)*(1.-stride)*(1.-sit),0)
 head.rotation.y += .29*turn
 tail.position = haunch.position+haunch.basis*(rest[tail]-hip)
 if chip:
  tail.position.z -= .010*low
 tail.rotation.x = (1.02 if chip else .93)*low+.09*sin(beat-.91)*stride+.045*sin(time*3.45)
 tail.rotation.y = .10*sin(time*3.8)*low-.32*turn
 brush.position = tail.position+tail.basis*(rest[brush]-rest[tail])
 brush.rotation = tail.rotation+Vector3(.105*sin(time*4.5-.7),-.18*turn,.086*sin(time*3.1))
 _paws(cycle,stride,size,low,chew)
 var held := smoothstep(.23,.60,sit) if chip else float(pickup)*portion
 nut.position = (feet[0].position+feet[2].position)*.5+(rest[nut]-rest[feet[0]]).y*Vector3.UP
 nut.rotation = Vector3(-.28*low+.048*chew,0,0)
 if chip and sit>0. and sit<1.:
  _cheek_pass(sit,held)
 if shore_nut:
  shore_nut.get_parent().visible = not pickup and portion>0.
  if reach>0.:
   _grasp(reach,sit,chew,time)
 if held<=0.:
  nut.position = chest.position
 skeleton.set_bone_pose_scale(nut.bone,Vector3.ONE*maxf(.0001,held))
 chewing = sit>.86 and chew<-.54 and portion>0.


# Bring the paws to the cheek first. When startled, tuck the seed back
# against the muzzle before the hands separate to break into a run.
func _cheek_pass(sit: float, held: float) -> void:
 var cheek := head.transform*Vector3(.011,-.018,-.031)
 var palms := head.transform*Vector3(.005,-.043,-.041)
 var close := smoothstep(.0,.25,sit)*(1.-smoothstep(.60,1.,sit))
 var grip := cheek.lerp(palms,held)
 nut.position = nut.position.lerp(grip,close)
 for i in [0,2]:
  var hand := feet[i]
  var gap: Vector3 = rest[hand]-rest[nut]
  gap.x *= lerpf(.60,1.,held)
  hand.position = hand.position.lerp(grip+gap,close)
  hand.quaternion = hand.quaternion.slerp(nut.quaternion,close)


# Follow one arc in both directions. At each handoff the ground prop and
# skinned acorn have the same world transform, including on a sloping bank.
func _grasp(reach: float, sit: float, chew: float, time: float) -> void:
 var ground := skeleton.global_transform.affine_inverse()*shore_nut.global_transform
 # Lead the lifting nut with the muzzle. The shoulder and paws then close
 # the gap, even when the bank rises a little above the hind feet.
 var mouth := ground.origin+Vector3(0,.066,.076)
 var upright: Vector3 = rest[head]+Vector3.UP*(.002*chew)
 var arc := sin(PI*sit)
 var nod := -.50+.025*sin(time*10.4)
 var look := mouth.lerp(upright,sit)+Vector3.UP*.020*arc
 head.position = head.position.lerp(look,reach)
 head.rotation.x = lerpf(head.rotation.x,lerpf(nod,-.025*chew,sit),reach)
 head.rotation.y *= 1.-reach
 var raised := Transform3D(Basis(Vector3.RIGHT,.048*chew),rest[nut]+Vector3.UP*(.003+.002*chew))
 nut.transform = ground.interpolate_with(raised,sit)
 nut.position += Vector3(0,.010,-.016)*arc
 for index in [0,2]:
  var hand := feet[index]
  var gap: Vector3 = rest[hand]-rest[nut]
  gap.y *= lerpf(.36,1.,sit)
  var grip := nut.transform*gap
  var clasp := smoothstep(.23,1.,reach)
  hand.position = hand.position.lerp(grip,clasp)
  hand.quaternion = hand.quaternion.slerp(nut.quaternion,clasp)


func _paws(cycle: float, stride: float, size: float, low: float, chew: float) -> void:
 for i in feet.size():
  var paw := feet[i]
  var side := -1.0 if i<2 else 1.0
  var front := i%2==0
  # A planted paw moves back by the same distance the body advances.
  # Shorten stance on a long leap so the limb stays within reach.
  var stance := minf(.38,.066*size/cycle_distance)
  var phase := fposmod(cycle+stance*.5-(.56 if front else 0.)+side*.014,1.)
  var sweep := phase-stance*.5
  var fold := 0.
  var flex := 0.
  if phase>stance:
   var t := (phase-stance)/(1.-stance)
   var recovery := sin(PI*t)
   fold = recovery*recovery*stride
   flex = cos(PI*t)*recovery*stride
   # Match ground speed at lift-off and landing, then tuck the paw back.
   var tangent := t*(1.-t)*(1.-2.*t)
   sweep = stance*(.5-smoothstep(0.,1.,t))+tangent*minf(1.-stance,2.*stance)
  var origin: Vector3 = rest[paw]
  var contact := origin
  if front:
   # The hands separate at takeoff and close around the food on sitting.
   contact = Vector3(side*.057,.029 if chip else .025,-.120)*size
   origin.y += (.006 if chip else .003)+.002*size*chew
  else:
   contact.z += .073*size
  var lift := (.036*fold+(.022+side*.006)*absf(turn))*size
  contact.y += lift
  contact.z += sweep*cycle_distance*stride
  paw.position = origin.lerp(contact,low)
  if front:
   paw.basis = Basis(Vector3.UP,-side*.19*low)*Basis(Vector3.RIGHT,-.41*low+.37*flex)
   paw.basis *= Basis(Vector3.BACK,side*(1.25 if chip else 1.12)*low)
  else:
   paw.rotation.x = .38*flex
   paw.rotation.y = -side*.062*low
  if not front or low>.9:
   _land_toes(i,lift,fold,low)


func _land_toes(i: int, lift: float, fold: float, low: float) -> void:
 var front := i%2==0
 var paw := feet[i]
 var tip: Vector3 = CHIP_TOES[i] if chip else GRAY_TOES[i]
 var toe: Vector3 = paw.transform*(tip-rest[paw])
 var weight := 1.
 if chip and front:
  # In the chipmunk skin the fingertips share some of the muzzle's motion.
  # Follow the same blend as the mesh, including the dip into cover.
  var skull := .091 if i==0 else .110
  var shoulder := .018 if i==0 else .021
  weight = 1.-skull-shoulder-.004
  toe = toe*weight+skull*(head.transform*(tip-rest[head]))
  toe += shoulder*(chest.transform*(tip-rest[chest]))+.004*(haunch.transform*(tip-rest[haunch]))
 var height := 0.
 if bank_surface.is_valid():
  # Chipmunks already inherit the terrain normal. The squirrel stays
  # upright and can straddle two different triangles on the bank.
  var point := actor.transform*toe
  var surface: Transform3D = bank_surface.call(Vector2(point.x,point.z))
  height = surface.origin.y-actor.position.y
 var correction := (lift-toe.y)/weight
 if chip and front:
  # The outer digit becomes the contact point as the wrist rolls forward.
  var digit := Vector3(-.01651,.09706,-.09265) if i==0 else Vector3(.01663,.09749,-.09390)
  var outer: Vector3 = paw.transform*(digit-rest[paw])
  correction = maxf(correction,lift-outer.y-.0004)
 # Keep the natural wrist roll in the air. Never drag a hind toe through
 # the surface as the long foot tips forward just before landing.
 if not front:
  correction = maxf(0.,correction)
 elif correction<0.:
  correction *= (1.-smoothstep(.0,.36,fold))*smoothstep(.90,1.,low)
 paw.position.y += correction+height
