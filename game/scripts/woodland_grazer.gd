extends RefCounted
## The same fitted skins drive the woodland residents and the roster previews.
## A control node mirrors each local bind frame. Moving it also updates its
## Skeleton3D bone, so the jaws, ears, eyes and feet stay on the same skin.

const Meshes := preload("res://scripts/woodland_animal_meshes.gd")
const DOE := preload("res://assets/woodland/white_tailed_doe.glb")
const BUCK := preload("res://assets/woodland/white_tailed_deer_buck.glb")
const COTTONTAIL := preload("res://assets/woodland/eastern_cottontail.glb")


static func _fit(node: Node3D, scene: PackedScene) -> Dictionary:
 var model := scene.instantiate()
 node.add_child(model)
 var rig: Skeleton3D = model.get_node("Skeleton3D")
 var coat: MeshInstance3D = rig.get_node("Coat")
 coat.extra_cull_margin = .6
 var joints := {}
 var controls: Array[Node3D] = []
 for i in rig.get_bone_count():
  var control := Meshes.LimbJoint.new()
  var parent := rig.get_bone_parent(i)
  control.name = rig.get_bone_name(i)
  control.transform = rig.get_bone_rest(i)
  (controls[parent] if parent>=0 else rig).add_child(control)
  control.bind_joint(rig,i)
  controls.append(control)
  joints[control.name] = control
 return {"node":node,"skeleton":rig,"coat":coat,"joints":joints,
  "neck":joints.Neck,"head":joints.Head,"jaw":joints.Jaw,"tail":joints.Tail,
  "ears":[joints.LeftEar,joints.RightEar],"neck_base":joints.Neck.position}


static func deer(node: Node3D, buck: bool) -> Dictionary:
 var animal := _fit(node,BUCK if buck else DOE)
 var joints: Dictionary = animal.joints
 animal.buck = buck
 animal.muzzle = Vector3(0,-.051,-.24) if buck else Vector3(0,-.055,-.224)
 animal.reach = .88 if buck else .79
 animal.legs = []
 for side in ["Left","Right"]:
  for rear: bool in [false,true]:
   var prefix: String = side+("Hind" if rear else "Fore")
   var upper: Node3D = joints[prefix+"Upper"]
   var lower: Node3D = joints[prefix+"Lower"]
   var pastern: Node3D = joints[prefix+"Pastern"]
   var hoof: Node3D = joints[prefix+"Hoof"]
   var rest := upper.position+lower.position+pastern.position+hoof.position
   animal.legs.append({"upper":upper,"lower":lower,"pastern":pastern,"hoof":hoof,
    "rear":rear,"side":signf(rest.x),"rest":rest,"hip":upper.position,"bend":lower.position,
    "cannon":pastern.position,"foot":hoof.position})
 return animal


static func rabbit(node: Node3D) -> Dictionary:
 var animal := _fit(node,COTTONTAIL)
 var joints: Dictionary = animal.joints
 animal.muzzle = Vector3(0,-.050,-.094)
 animal.nose_y = joints.Nose.position.y
 animal.neck_origin = joints.Neck.position+joints.Chest.position+joints.Spine.position+(
  joints.Loin.position+joints.Pelvis.position+joints.Rump.position)
 animal.reach = .177
 animal.feet = [joints.LeftShoulder,joints.LeftHip,joints.RightShoulder,joints.RightHip]
 animal.forelegs = []
 animal.hindlegs = []
 for side in ["Left","Right"]:
  for rear: bool in [false,true]:
   var upper: Node3D = joints[side+("Hip" if rear else "Shoulder")]
   var lower: Node3D = joints[side+("Knee" if rear else "Elbow")]
   var foot: Node3D = joints[side+("Hock" if rear else "Wrist")]
   var toe: Node3D = joints[side+("Toes" if rear else "Paw")]
   var chain := {"upper":upper,"lower":lower,"foot":foot,"toe":toe,"base":upper.position}
   if rear:animal.hindlegs.append(chain)
   else:animal.forelegs.append(chain)
 return animal


static func browse(actor: Dictionary, feed: float, time: float, target: Vector3) -> void:
 var neck: Node3D = actor.neck
 var head: Node3D = actor.head
 var collar: Node3D = actor.joints.Collar
 var bend := -1.835 if actor.buck else -1.94
 var nod := .018*sin(time*13.82)
 # Solve the endpoint in the animal's frame. The skull pitches less than
 # the neck and the withers yield slightly as each shoot gets shorter.
 var tip: Vector3 = Basis(Vector3.RIGHT,bend)*head.position+Basis(Vector3.RIGHT,-1.12)*actor.muzzle
 var base: Vector3 = actor.neck_base
 var shift := (target-tip-base).limit_length(.15)
 neck.position = base+shift*feed
 neck.rotation.x = (bend+nod)*feed+.119*actor.alert
 head.rotation.x = (-1.12-bend-.5*nod)*feed
 collar.position = base+shift*.44*feed
 collar.quaternion = Quaternion.IDENTITY.slerp(neck.quaternion,.48)
 # Relax the raised flag while browsing, then flick it up at a disturbance.
 actor.tail.rotation.x = (2.03+.08*feed)*(1.-actor.alert)+.064*sin(time*4.1)
 for i in 2:
  actor.ears[i].rotation.x = (.16*sin(time*2.3+i*1.4)-.18*actor.alert)*(.52 if actor.buck else 1.)


static func place_hoof(leg: Dictionary, contact: Vector3, lift: float) -> void:
 # The carpus folds towards the body. The hock folds behind the hind leg.
 # Solve the two long segments in the sagittal plane, with a short pastern
 # that rolls away from a planted hoof at the beginning of swing.
 var pastern := Basis(Vector3.RIGHT,-.28*lift)
 var target: Vector3 = contact-pastern*leg.foot-leg.hip
 # Let the shoulder blade rise on high ground so a small slope does not
 # force a deep bend in a weight-bearing front knee.
 var yield_height: float = clampf((leg.bend+leg.cannon).length()-target.length(),-.04,.08)*(1.-lift)
 leg.upper.position = leg.hip+Vector3.UP*yield_height
 target.y -= yield_height
 var length := maxf(.001,target.length())
 var a: Vector3 = leg.bend
 var b: Vector3 = leg.cannon
 var along := (a.length_squared()-b.length_squared()+length*length)/(2.*length)
 var depth := sqrt(maxf(0.,a.length_squared()-along*along))
 var axis := target/length
 var pole := axis.cross(Vector3.RIGHT).normalized()*(1. if leg.rear else -1.)
 var knee := axis*along+pole*depth
 var upper := Basis(Quaternion(a.normalized(),knee.normalized()))
 var lower := Basis(Quaternion(b.normalized(),(target-knee).normalized()))
 leg.upper.basis = upper
 leg.lower.position = upper.transposed()*knee
 leg.lower.basis = upper.transposed()*lower
 leg.pastern.position = lower.transposed()*(target-knee)
 leg.pastern.basis = lower.transposed()*pastern
 leg.hoof.rotation.x = -.18*lift


static func nibble(actor: Dictionary, time: float, feed: float, target: Vector3, spring: float) -> void:
 var head: Node3D = actor.head
 var neck: Node3D = actor.neck
 var pitch := -.54
 var tip: Vector3 = actor.neck_origin+head.position+Basis(Vector3.RIGHT,pitch)*actor.muzzle
 var shift := (target-tip).limit_length(.047)
 neck.position = actor.neck_base+shift*feed
 head.rotation.x = (pitch+.038*sin(time*30.16))*feed+.165*actor.alert
 actor.joints.Nose.position.y = actor.nose_y+.0014*sin(time*32.)
 actor.tail.rotation.x = .38+.13*spring+.057*sin(time*3.8)
 for i in 2:
  actor.ears[i].rotation.x = -.6-.35*actor.alert+.46*spring+.19*feed+.067*sin(time*3.1+i*1.31)


static func hop(actor: Dictionary, gather: float, push: float, tuck: float, reach: float, land: float) -> void:
 for leg in actor.hindlegs:
  leg.upper.position.y = leg.base.y+.010*land*land*land
  leg.upper.rotation.x = -.57*push-.12*tuck+.04*gather
  leg.lower.rotation.x = -.32*push+.34*tuck-.04*gather
  leg.foot.rotation.x = -1.03*push-.32*tuck
  leg.toe.rotation.x = -.32*push+.13*tuck
 for leg in actor.forelegs:
  # The source wrists sit nine millimetres above the hind toes.
  leg.upper.position.y = leg.base.y-.009+(.014*reach-.003)*land
  leg.upper.rotation.x = .44*reach-.26*push-.06*gather
  leg.lower.rotation.x = .24*reach+.48*push+.06*gather
  leg.foot.rotation.x = -.61*reach-.86*push+.12*land
  leg.toe.rotation.x = -.12*push-.09*land
