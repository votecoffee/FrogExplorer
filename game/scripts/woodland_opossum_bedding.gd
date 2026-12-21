extends RefCounted

const Forms := preload("res://scripts/woodland_forms.gd")
const Trees := preload("res://scripts/woodland_trees.gd")
const GroundStride := preload("res://scripts/woodland_ground_stride.gd")
const RUSTLE := preload("res://assets/audio/opossum_flank.tres")
const DURATION := 2.24
const CARRY_TIMER := .60
const PICKUP := .37
const SECURE := 1.39
const DROP_TIME := .28
const LEAF_CLEARANCE := .033
const LEAF_MESH_SCALE := .10

static var leaf_mesh: ArrayMesh
var animal: Node3D
var rig: Dictionary
var bundle: MeshInstance3D
var voice: AudioStreamPlayer3D
var active := false
var age := 0.
var prior_age := 0.
var pack_weight := 0.
var tail_weight := 0.
var pickup_point := Vector3.ZERO
var drop_from := Vector3.ZERO
var drop_to := Vector3.ZERO
var drop_age := DROP_TIME


func _init(model: Node3D, joints: Dictionary) -> void:
 animal = model
 rig = joints
 if not leaf_mesh:leaf_mesh = _make_leaves()
 bundle = MeshInstance3D.new()
 bundle.name = "LeafBedding"
 bundle.mesh = leaf_mesh
 bundle.top_level = true
 bundle.hide()
 animal.add_child(bundle)
 voice = AudioStreamPlayer3D.new()
 voice.name = "LeafBeddingRustle"
 voice.stream = RUSTLE
 voice.top_level = true
 voice.unit_size = .65
 voice.max_distance = 3.9
 animal.add_child(voice)


func reset() -> void:
 active = false
 age = 0.
 prior_age = 0.
 pack_weight = 0.
 tail_weight = 0.
 drop_age = DROP_TIME
 bundle.hide()
 voice.stop()


func advance(delta: float, gathering: bool, remaining: float, floor_probe: Callable) -> void:
 var size := animal.global_basis.x.length()
 prior_age = age
 if gathering:
  if not active:
   pickup_point = _ground_point(animal.to_global(Vector3(-.009,0.,-.372)),floor_probe,size)
   drop_to = pickup_point
   prior_age = 0.
   bundle.global_transform = Transform3D(animal.global_basis*LEAF_MESH_SCALE,pickup_point)
   bundle.show()
  age = DURATION-remaining
  pack_weight = move_toward(pack_weight,1.-smoothstep(1.38,1.63,age),delta*9.)
  tail_weight = smoothstep(.79,SECURE,age)
 else:
  if active:
   drop_from = bundle.global_position
   drop_age = 0.
   if floor_probe.is_valid():drop_to = _ground_point(drop_from,floor_probe,size)
  pack_weight = move_toward(pack_weight,0.,delta*6.)
  tail_weight = move_toward(tail_weight,0.,delta*4.)
  if drop_age<DROP_TIME:
   drop_age = minf(DROP_TIME,drop_age+delta)
   var fall := drop_age/DROP_TIME
   bundle.global_position = drop_from.lerp(drop_to,fall*fall)
   if drop_age>=DROP_TIME and prior_age>=PICKUP:_rustle(.95,-21.)
 active = gathering


func pose_head(muzzle: Vector3) -> void:
 if pack_weight<=0.:return
 var body: Node3D = rig.body
 var head: Node3D = rig.head
 var jaw: Node3D = rig.jaw
 var lower := smoothstep(.02,.29,age)*(1.-smoothstep(.40,.64,age))*pack_weight
 var support := smoothstep(.45,.69,age)*(1.-smoothstep(1.15,1.54,age))*pack_weight
 body.position += Vector3(0,-.026,-.008)*lower+Vector3(0,-.013,.022)*support
 body.rotation.x += -.13*lower+.11*support
 rig.spine[0].rotation.x -= .11*lower
 rig.spine[1].rotation.x += .10*support
 var target := body.to_local(pickup_point)-head.position
 var aim := Basis.looking_at(target.normalized(),Vector3.UP)*Basis.looking_at(muzzle.normalized(),Vector3.UP).inverse()
 var shift := target-target.normalized()*muzzle.length()
 head.position += shift.clamp(Vector3(-.021,-.036,-.032),Vector3(.021,.020,.033))*lower
 head.quaternion = head.quaternion.slerp(aim.get_rotation_quaternion(),lower)
 head.rotation.x -= .30*smoothstep(.48,.70,age)*(1.-smoothstep(.87,1.18,age))*support
 jaw.rotation.x -= .33*smoothstep(.20,.31,age)*(1.-smoothstep(PICKUP,.43,age))*pack_weight


func pose_bundle(muzzle: Vector3, stride: GroundStride, floor_probe: Callable) -> void:
 if tail_weight>0. or pack_weight>0.:_curl_tail(floor_probe)
 if pack_weight>0.:
  var fore := smoothstep(.51,.72,age)*(1.-smoothstep(.94,1.16,age))*pack_weight
  var hind := smoothstep(.92,1.08,age)*(1.-smoothstep(1.28,1.53,age))*pack_weight
  var pass_back := smoothstep(.73,1.01,age)
  var lip: Vector3 = rig.head.to_global(muzzle)
  var front_goal := lip.lerp(animal.to_global(Vector3(-.015,.059,-.050)),pass_back)
  var back_goal := animal.to_global(Vector3(-.026,.070,lerpf(.040,.230,smoothstep(1.06,1.35,age))))
  if fore>0.:_reach(stride.legs[0],front_goal,fore,false)
  if hind>0.:_reach(stride.legs[1],back_goal,hind,true)
 if not active:return
 var front: Node3D = stride.legs[0].palm
 var hind_paw: Node3D = stride.legs[1].palm
 var head: Node3D = rig.head
 var reached := pickup_point.lerp(head.to_global(muzzle),smoothstep(.32,.45,age))
 reached = reached.lerp(front.to_global(Vector3(.009,-.005,-.028)),smoothstep(.59,.79,age))
 reached = reached.lerp(hind_paw.to_global(Vector3(.014,-.004,-.022)),smoothstep(.91,1.12,age))
 reached = reached.lerp(carry_point(),smoothstep(1.15,SECURE,age))
 var size := animal.global_basis.x.length()
 drop_to = _ground_point(reached,floor_probe,size)
 # Keep the leaves clear of the floor during the paw handoff and on slopes.
 reached.y = maxf(reached.y,drop_to.y)
 var leaves_basis := animal.global_basis*Basis(Vector3.RIGHT,.33*sin(PI*smoothstep(.32,SECURE,age)))
 bundle.global_transform = Transform3D(leaves_basis*LEAF_MESH_SCALE,reached)
 if prior_age<PICKUP and age>=PICKUP:_rustle(1.08,-19.)
 if prior_age<SECURE and age>=SECURE:_rustle(.91,-21.)


func carry_point() -> Vector3:
 var links: Array = rig.tail_links
 var upper: Node3D = links[floori(links.size()*.46)]
 var lower: Node3D = links[floori(links.size()*.71)]
 return upper.global_position.lerp(lower.global_position,.58)+animal.global_basis.y*.034


func _ground_point(point: Vector3, floor_probe: Callable, size: float) -> Vector3:
 var hit: Dictionary = floor_probe.call(point,size) if floor_probe.is_valid() else {}
 var ground: Vector3 = hit.position if not hit.is_empty() else Vector3(point.x,animal.get_parent_node_3d().global_position.y,point.z)
 return ground+Vector3.UP*(LEAF_CLEARANCE*size)


func _reach(leg: Dictionary, target: Vector3, weight: float, rear: bool) -> void:
 var palm: Node3D = leg.palm
 var body: Node3D = rig.body
 var socket: Node3D = leg.socket
 var pitch := -.92 if rear else .91
 var closed := Basis.from_euler(Vector3(pitch,.23 if rear else -.21,.57))
 var hand := body.global_basis.orthonormalized().transposed()*palm.global_basis.orthonormalized()
 var fingertip := Vector3(.010,-.005,-.026)
 socket.position += Vector3(-.014,0.,.023 if rear else -.025)*weight
 GroundStride._solve(leg,body.to_local(palm.global_position).lerp(body.to_local(target)-closed*fingertip,weight),
  hand.slerp(closed,weight))
 if leg.digits:leg.digits.rotation.x = -.23*weight
 leg.stance = false
 leg.contact = Vector3.INF


func _curl_tail(floor_probe: Callable) -> void:
 var links: Array = rig.tail_links
 var joint: Node3D = rig.tail
 var parent := joint.get_parent_node_3d().global_basis.orthonormalized()
 var relaxed := parent
 var frame := animal.global_basis.orthonormalized()
 var up := frame.y
 var size := animal.global_basis.x.length()
 var floor := _ground_point(joint.global_position,floor_probe,size)-Vector3.UP*((LEAF_CLEARANCE-.008)*size)
 for index in links.size():
  var child: Node3D = links[index]
  var along := float(index)/maxi(1,links.size()-1)
  # Run down and back from the rump, then wind the tip up over the leaves.
  var pitch := .24+.24*smoothstep(0.,.33,along)+7.5*maxf(0.,along-.33)
  var direction := Vector3(-.16-.06*sin(pitch),-sin(pitch),cos(pitch)).normalized()
  var axis := child.position.normalized()
  relaxed *= joint.basis.orthonormalized()
  var curled := Basis.looking_at(frame*direction,frame.x)*Basis.looking_at(axis,Vector3.RIGHT).inverse()
  var posed := relaxed.slerp(curled,tail_weight)
  var min_slope := clampf((floor-joint.global_position).dot(up)/(child.position.length()*size),-1.,.86)
  var heading := posed*axis
  if heading.dot(up)<min_slope:
   var clear := heading.slide(up).normalized()*sqrt(1.-min_slope*min_slope)+up*min_slope
   posed = Basis(Quaternion(heading,clear))*posed
  joint.basis = parent.transposed()*posed
  parent = posed
  joint = child


func _rustle(pitch: float, gain: float) -> void:
 voice.global_position = bundle.global_position
 voice.pitch_scale = pitch
 voice.volume_db = gain
 voice.play()


static func _make_leaves() -> ArrayMesh:
 var surface := Forms.start()
 var shades := [Color("#ab6434"),Color("#824328"),Color("#bd813f"),Color("#996338"),Color("#7f4f2f")]
 for index in 11:
  var angle := index*2.399963
  var along := Vector3(cos(angle),0.,sin(angle))
  var base := along*(.011+.013*sin(index*1.45))+Vector3.UP*(.012*cos(index*2.49))
  var reach := along*(.073+.052*pow(sin(angle+.25),2.))+Vector3.UP*(.026*sin(index*1.67))
  var tint: Color = shades[index%shades.size()]
  var across := Vector3(-along.z,0.,along.x)
  Trees.lobed_leaf(surface,Trees.OAK,base/LEAF_MESH_SCALE,(base+reach)/LEAF_MESH_SCALE,across,tint)
 var mesh := Forms.finish(surface)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .94
 mesh.surface_set_material(0,material)
 return mesh
