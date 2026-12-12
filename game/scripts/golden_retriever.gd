extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const GOLD := Color("#c38a4e")
const CREAM := Color("#e2b982")
const MUZZLE := Color("#272023")
const CALL_DURATION := .45
const PLAY_DURATION := .90
const PAW_HEIGHT := .032
const TOUCHDOWN_POSE := .84

var head: Node3D
var jaw: Node3D
var tongue: MeshInstance3D
var tail: Node3D
var body: Node3D
var limb_skeleton: Skeleton3D
var ears: Array[Node3D] = []
var legs: Array[Dictionary] = []
var clock := 0.0
var gait := 0.0
var paddling := 0.0
var trot_blend := 0.0
var last_yaw := NAN

func build_model() -> void:
 name = "GoldenRetriever"
 oval.radial_segments = 18
 oval.rings = 9
 body = _pivot(self,Vector3(0,.53,.12))
 var coat := _coat(1.16)
 # Deep forechest at the elbow, with the abdomen rising toward the short loin.
 var torso := _smooth_profile([
  Vector4(-.597,.112,.043,.045),Vector4(-.548,.096,.096,.097),
  Vector4(-.496,.045,.119,.133),Vector4(-.437,-.012,.128,.161),
  Vector4(-.378,-.055,.145,.177),Vector4(-.302,-.079,.160,.190),
  Vector4(-.195,-.082,.157,.172),Vector4(-.071,-.073,.145,.157),
  Vector4(.049,-.065,.116,.136),Vector4(.132,-.064,.125,.135),
  Vector4(.217,-.072,.144,.145),Vector4(.291,-.073,.128,.128),
  Vector4(.361,-.078,.091,.097),Vector4(.402,-.079,.050,.059),Vector4(.428,-.072,.005,.010)
 ])
 Meshes.loft(body,torso,GOLD,CREAM,coat,40)
 _chest_feathering(torso)
 _build_head()
 tail = _pivot(body,Vector3(0,.033,.315))
 Meshes.furred_tail(tail,[
  Vector4(-.049,-.014,.039,.038),Vector4(.017,-.012,.041,.042),
  Vector4(.103,-.027,.044,.056),Vector4(.192,-.038,.047,.067),
  Vector4(.285,-.047,.043,.062),Vector4(.374,-.046,.031,.045),
  Vector4(.457,-.035,.015,.023),Vector4(.511,-.022,.001,.002)
 ],GOLD.darkened(.12),CREAM,CREAM.lightened(.12),.023,380)
 _build_legs(coat)

static func _coat(density: float) -> ShaderMaterial:
 var material := Meshes.material(Meshes.FUR,false,density)
 material.set_shader_parameter("retriever_coat",true)
 return material

static func _smooth_profile(profile: Array[Vector4]) -> Array[Vector4]:
 # Keep ring spacing monotonic while rounding the contours between authored sections.
 var result: Array[Vector4] = []
 for index in profile.size()-1:
  var a := profile[maxi(0,index-1)]
  var b := profile[index]
  var c := profile[index+1]
  var d := profile[mini(index+2,profile.size()-1)]
  for step in 3:
   var t := float(step)/3.0
   var ring := b.cubic_interpolate(c,a,d,t)
   ring.x = lerpf(b.x,c.x,t)
   ring.z = maxf(.001,ring.z)
   ring.w = maxf(.001,ring.w)
   result.append(ring)
 result.append(profile[-1])
 return result

func _chest_feathering(torso: Array[Vector4]) -> void:
 var fringe := Forms.start()
 var random := RandomNumberGenerator.new()
 random.seed = 399
 for index in 410:
  var row := random.randi_range(7,torso.size()-5)
  var ring := torso[row].lerp(torso[row+1],random.randf())
  var angle := random.randf_range(1.77,4.51)
  var under := maxf(0.0,-cos(angle))
  var ruff := (1.0-smoothstep(-.40,-.19,ring.x))*smoothstep(-.57,-.46,ring.x)
  var length := (.011+.067*ruff+.025*under)*random.randf_range(.48,1.0)
  var normal := Vector3(sin(angle),cos(angle),0.0)
  var root := Vector3(ring.z*normal.x,ring.y+ring.w*normal.y,ring.x)-normal*.006
  var crosswise := Vector3(cos(angle),-sin(angle),0)*random.randf_range(.002,.006)
  var strand := Vector3(normal.x*.15,-.68,lerpf(.65,.27,ruff))
  var tip := root+length*strand
  var tone := GOLD.lerp(CREAM,smoothstep(.0,.85,under)).darkened(random.randf_range(-.11,.18))
  fringe.set_normal(normal)
  fringe.set_color(tone)
  fringe.add_vertex(root-crosswise)
  fringe.add_vertex(root+crosswise)
  fringe.set_color(tone.lerp(CREAM,.32))
  fringe.add_vertex(tip)
 fringe.index()
 var mesh := MeshInstance3D.new()
 mesh.mesh = fringe.commit()
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .82
 mesh.material_override = material
 body.add_child(mesh)

func _build_head() -> void:
 head = _pivot(body,Vector3(0,.111,-.515))
 var short_coat := _coat(1.56)
 # Keep the foreface deep and only slightly narrower at the nose than at the stop.
 Meshes.loft(head,_smooth_profile([
  Vector4(-.235,-.001,.046,.032),Vector4(-.217,-.002,.060,.043),
  Vector4(-.185,-.002,.066,.047),Vector4(-.141,-.002,.071,.049),
  Vector4(-.113,.003,.079,.056),Vector4(-.086,.022,.095,.070),
  Vector4(-.050,.027,.110,.079),Vector4(-.006,.029,.115,.080),
  Vector4(.036,.026,.111,.075),Vector4(.071,.020,.092,.061),
  Vector4(.104,.012,.056,.039),Vector4(.126,.004,.012,.011)
 ]),GOLD.lightened(.075),CREAM,short_coat,48)
 var nose_surface := StandardMaterial3D.new()
 nose_surface.vertex_color_use_as_albedo = true
 nose_surface.roughness = .36
 Meshes.loft(head,_smooth_profile([
  Vector4(-.261,.004,.002,.004),Vector4(-.258,.002,.030,.019),
  Vector4(-.251,.001,.049,.024),Vector4(-.239,.001,.059,.030),
  Vector4(-.222,.003,.051,.028),Vector4(-.206,.006,.021,.013)
 ]),MUZZLE.lightened(.09),MUZZLE,nose_surface,32,.86)
 jaw = _pivot(head,Vector3(0,-.037,-.040))
 Meshes.loft(jaw,_smooth_profile([
  Vector4(-.193,-.004,.016,.005),Vector4(-.175,-.008,.046,.011),
  Vector4(-.125,-.012,.059,.016),Vector4(-.064,-.019,.071,.024),
  Vector4(.024,-.019,.078,.030),Vector4(.066,-.021,.066,.023),Vector4(.090,-.023,.024,.010)
 ]),GOLD.lerp(CREAM,.36),CREAM,short_coat,32)
 _piece(jaw,Color("#39272a"),Vector3(0,-.007,-.094),Vector3(.086,.013,.171))
 tongue = _piece(jaw,Color("#b45f6a"),Vector3(0,-.005,-.145),Vector3(.056,.018,.105))
 tongue.hide()
 var facial_detail := Forms.start()
 for side: float in [-1.0,1.0]:
  _build_eye(side)
  _piece(head,Color("#140e11"),Vector3(side*.027,-.007,-.253),Vector3(.018,.010,.007)).rotation.y = side*.32
  Forms.tube(facial_detail,[
   Vector3(side*.020,-.031,-.239),Vector3(side*.047,-.034,-.219),
   Vector3(side*.058,-.035,-.185),Vector3(side*.064,-.037,-.146),
   Vector3(side*.071,-.041,-.111),Vector3(side*.074,-.044,-.087)
  ],[.0010,.0013,.0017,.0017,.0018,.0007],Color("#543628"),8)
  var ear := _pivot(head,Vector3(side*.104,.058,.010))
  Meshes.loft(ear,_smooth_profile([
   Vector4(-.021,-.009,.020,.012),Vector4(.007,-.003,.039,.017),
   Vector4(.040,.008,.048,.018),Vector4(.077,.014,.052,.015),
   Vector4(.118,.011,.049,.013),Vector4(.151,.003,.037,.011),
   Vector4(.177,-.002,.029,.009),Vector4(.190,-.006,.016,.006),Vector4(.196,-.009,.003,.002)
  ]),GOLD.darkened(.16),GOLD.darkened(.24),_coat(.94),28)
  ears.append(ear)
 _colored_detail(head,facial_detail)
 _pose_head(0.0,0.0,0.0,0.0)

func _build_eye(side: float) -> void:
 var pivot := _pivot(head,Vector3(side*.090,.046,-.088))
 pivot.basis = Basis.looking_at(-Vector3(side*.74,.13,-.66))
 var eyeball := _piece(pivot,Color("#291c17"),Vector3(0,0,-.001),Vector3(.037,.026,.023))
 var glossy := StandardMaterial3D.new()
 glossy.albedo_color = Color("#3b2519")
 glossy.roughness = .23
 eyeball.material_override = glossy
 _piece(pivot,Color("#171216"),Vector3(side*.002,.001,.009),Vector3(.014,.019,.006))
 _piece(pivot,Color("#b8a98f"),Vector3(side*.004,.004,.012),Vector3.ONE*.0024)
 var rim := Forms.start()
 for half: float in [-1.0,1.0]:
  var edge := PackedVector3Array()
  var size := PackedFloat32Array()
  for index in 9:
   var t := float(index)/8.0
   edge.append(Vector3((t-.5)*.040,half*sin(t*PI)*(.012 if half>0.0 else .009)-side*(t-.5)*.006,
    .004+.008*sin(t*PI)))
   size.append(.0012+.0018*sin(t*PI))
  Forms.tube(rim,edge,size,Color("#633d25") if half>0.0 else Color("#493024"),8)
 _colored_detail(pivot,rim,.77)

func _build_legs(coat: ShaderMaterial) -> void:
 limb_skeleton = Skeleton3D.new()
 limb_skeleton.name = "LimbRig"
 add_child(limb_skeleton)
 for rear: bool in [false,true]:
  for side: float in [-1.0,1.0]:
   var socket := Vector3(side*(.093 if rear else .105),-.094,.217 if rear else -.339)
   var endpoint := Vector3(side*(.109 if rear else .115),PAW_HEIGHT,.337 if rear else -.267)
   var foot := _pivot(self,endpoint)
   Meshes.loft(foot,_smooth_profile([
    Vector4(-.078,-.012,.007,.009),Vector4(-.067,-.010,.027,.017),Vector4(-.045,-.005,.036,.025),
    Vector4(-.014,.001,.033,.030),Vector4(.009,.012,.026,.031),Vector4(.031,.013,.021,.027),
    Vector4(.043,.009,.005,.012)
   ]),GOLD.lightened(.09),CREAM,coat,26,.82)
   for toe in 4:
    var offset := (float(toe)-1.5)*.0145
    var front := -.069+.45*absf(offset)
    _piece(foot,GOLD.lightened(.10),Vector3(offset,-.010,front),Vector3(.016,.028,.027))
    _piece(foot,Color("#766049"),Vector3(offset,-.013,front-.014),Vector3(.006,.007,.009))
   var leg := {"rear":rear,"side":side,"socket":socket,"rest":endpoint,"paw":foot,
    "contact":Vector3.INF,"normal":Vector3.UP,"stance":true}
   leg.bone = limb_skeleton.get_bone_count()
   limb_skeleton.add_bone("UpperLeg%d"%legs.size())
   limb_skeleton.add_bone("LowerLeg%d"%legs.size())
   legs.append(leg)
   var rest := _leg_anchors(leg,endpoint)
   limb_skeleton.set_bone_rest(leg.bone,_leg_frame(rest[0],rest[1]))
   limb_skeleton.set_bone_rest(leg.bone+1,_leg_frame(rest[1],rest[2]))
   leg.skin_mesh = _build_leg_skin(leg,rest,coat)
 limb_skeleton.reset_bone_poses()
 var skin := limb_skeleton.create_skin_from_rest_transforms()
 for leg in legs:
  var mesh: MeshInstance3D = leg.skin_mesh
  mesh.skeleton = mesh.get_path_to(limb_skeleton)
  mesh.skin = skin

func _build_leg_skin(leg: Dictionary, rest: PackedVector3Array, coat: ShaderMaterial) -> MeshInstance3D:
 # In this profile z=0 is the shoulder or hip, z=1 the elbow or stifle, and z=2 the paw.
 var profile: Array[Vector4]
 if leg.rear:
  profile = [
   Vector4(-.19,.000,.029,.041),Vector4(.05,.007,.074,.087),Vector4(.28,.007,.071,.088),
   Vector4(.54,.012,.056,.073),Vector4(.82,.005,.044,.054),Vector4(1.00,.001,.034,.040),
   Vector4(1.22,.002,.028,.036),Vector4(1.49,.002,.023,.028),Vector4(1.70,.000,.020,.024),
   Vector4(1.89,.000,.019,.020),Vector4(2.05,.000,.019,.018)
  ]
 else:
  profile = [
   Vector4(-.24,.004,.023,.035),Vector4(.02,.005,.059,.072),Vector4(.30,.009,.055,.064),
   Vector4(.61,.007,.046,.051),Vector4(.87,.005,.037,.040),Vector4(1.04,.004,.029,.032),
   Vector4(1.28,.002,.022,.028),Vector4(1.56,.001,.019,.024),Vector4(1.81,.000,.020,.021),
   Vector4(2.05,.000,.021,.020)
  ]
 var mesh := Meshes.loft(self,_smooth_profile(profile),GOLD,GOLD.lerp(CREAM,.52),coat,26)
 var arrays := mesh.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var bones := PackedInt32Array()
 var weights := PackedFloat32Array()
 var upper := _leg_frame(rest[0],rest[1]).basis
 var lower := _leg_frame(rest[1],rest[2]).basis
 for index in vertices.size():
  var point := vertices[index]
  var weight := smoothstep(.74,1.25,point.z)
  var frame := upper.slerp(lower,weight)
  var center := rest[0].lerp(rest[1],point.z) if point.z<1.0 else rest[1].lerp(rest[2],point.z-1.0)
  vertices[index] = center+frame*Vector3(point.x,point.y,0)
  var normal := normals[index]
  normal.z /= lerpf(rest[0].distance_to(rest[1]),rest[1].distance_to(rest[2]),weight)
  normals[index] = (frame*normal).normalized()
  bones.append_array([leg.bone,leg.bone+1,0,0])
  weights.append_array([1.0-weight,weight,0.0,0.0])
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 var skinned := ArrayMesh.new()
 skinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.mesh = skinned
 return mesh

func pose(delta: float, movement: Vector3, swimming: bool, jumping: bool,
          action: String, remaining: float, swim_pose: Vector3, floor_probe := Callable(), jump_sample := 0.0) -> void:
 clock = fmod(clock+delta,TAU*10.0)
 var facing := global_basis.orthonormalized()
 var yaw := atan2(facing.z.x,facing.z.z)
 var turn_rate := clampf(angle_difference(last_yaw,yaw)/delta,-4.0,4.0) if delta>0.0 and is_finite(last_yaw) else 0.0
 last_yaw = yaw
 paddling = move_toward(paddling,swim_pose.y if swimming else 0.0,delta*5.0)
 if not swimming and (jump_sample>0.0 or jumping):
  var fall_pose := lerpf(.56,.82,smoothstep(0.0,2.5,-movement.y))
  _pose_bound(jump_sample if jump_sample>0.0 else fall_pose,jumping,floor_probe)
  return
 var horizontal := Vector3(movement.x,0.0,movement.z)
 var local_velocity := facing.transposed()*horizontal/maxf(scale.x,.001)
 local_velocity.y = 0.0
 var step_speed := maxf(local_velocity.length(),absf(turn_rate)*.26)
 var stride := smoothstep(.035,.95,step_speed)
 trot_blend = move_toward(trot_blend,smoothstep(.43,.86,horizontal.length()),delta*3.0)
 var cycle_length := lerpf(.39,.57,trot_blend)
 if not swimming:
  gait = fposmod(gait+step_speed*delta*TAU/cycle_length,TAU)
 var bark := 0.0
 var sniff := 0.0
 var bow := 0.0
 if remaining>0.0:
  match action:
   "Wildlife_Call":
    var elapsed := CALL_DURATION-remaining
    bark = smoothstep(0.0,.035,elapsed)*(1.0-smoothstep(.11,.28,elapsed))
   "Wildlife_Feed":
    sniff = sin(clampf(remaining/CALL_DURATION,0.0,1.0)*PI)
   "Wildlife_Play":
    var elapsed := PLAY_DURATION-remaining
    bow = smoothstep(0.0,.20,elapsed)*(1.0-smoothstep(.55,PLAY_DURATION,elapsed))
 bow *= 1.0-stride if not swimming else 0.0
 var swim_angle := swim_pose.x*TAU
 body.position.y = .53+.004*sin(clock*5.0)*(1.0-stride)
 body.rotation.x = -.32*bow+.013*cos(gait*2.0)*stride
 body.rotation.z = .036*sin(gait)*stride*(1.0-trot_blend)+.018*turn_rate*stride
 if swimming:
  body.position.y += .008*cos(swim_angle*2.0)*paddling
  body.rotation.x = .10+.026*sin(swim_angle*2.0)*paddling
  body.rotation.z = .02*sin(swim_angle)*paddling
 _pose_head(bark,sniff,bow,stride)
 head.rotation.z = -.62*body.rotation.z
 tail.rotation.y = sin(clock*8.0)*(.16+.23*bow+.12*stride)-.083*turn_rate*stride
 tail.rotation.x = -.09*bark+.065*cos(clock*8.0)
 for leg in legs:
  var rear: bool = leg.rear
  var side: float = leg.side
  var target: Vector3 = leg.rest
  var pitch := 0.0
  if swimming:
   var angle := swim_angle+(PI if side>0.0 else 0.0)+(1.08 if rear else 0.0)
   target.y = .12+.047*maxf(0.0,-cos(angle))*paddling
   target.z += .048-.109*sin(angle)*paddling
   pitch = .38+.62*cos(angle)*paddling
  else:
   _place_ground_paw(leg,local_velocity,turn_rate,step_speed,cycle_length,stride,bow,floor_probe)
   continue
  leg.contact = Vector3.INF
  leg.stance = false
  _pose_leg(leg,target,pitch)

func _pose_bound(sample: float, airborne: bool, floor_probe: Callable) -> void:
 # Pose time follows the pilot's crouch, vertical velocity and collision-driven landing.
 var gather := smoothstep(0.0,.12,sample)*(1.0-smoothstep(.12,.22,sample))
 var push := smoothstep(.12,.21,sample)*(1.0-smoothstep(.22,.37,sample))
 var tuck := smoothstep(.23,.46,sample)*(1.0-smoothstep(.50,.79,sample))
 var reach := smoothstep(.51,TOUCHDOWN_POSE,sample)*(1.0-smoothstep(.87,1.0,sample))
 var compression := smoothstep(TOUCHDOWN_POSE,.89,sample)*(1.0-smoothstep(.89,1.0,sample))
 var hind_settle := smoothstep(.87,.97,sample)
 body.position.y = .53-.099*gather+.021*push-.074*compression
 body.position.z = .12+.041*gather-.027*push-.032*compression
 body.rotation.x = .092*gather+.31*push+.075*tuck-.19*reach-.072*compression
 body.rotation.z = 0.0
 _pose_head(0.0,0.0,0.0,0.0)
 head.rotation.x -= .61*body.rotation.x-.048*reach
 head.rotation.z = 0.0
 tail.rotation.x = -.12*gather-.21*push-.15*tuck+.16*reach+.11*compression
 tail.rotation.y = .025*sin(clock*6.0)
 for ear in ears:
  ear.rotate_object_local(Vector3.RIGHT,.22*push+.14*tuck-.17*compression)
 for leg in legs:
  var rear: bool = leg.rear
  var target: Vector3 = leg.rest
  var pitch := 0.0
  if rear:
   target.y += -.020*push+.141*tuck+.093*reach*(1.0-hind_settle)
   target.z += .136*push-.053*tuck+.095*reach*(1.0-hind_settle)
   pitch = .47*push-.52*tuck+.26*reach*(1.0-hind_settle)
  else:
   var lead := .014 if leg.side>0.0 else -.008
   target.y += .077*push+.184*tuck-.018*reach+lead*reach
   target.z += .026*push+.105*tuck-(.127-lead)*reach
   pitch = -.31*push-.68*tuck+.13*reach
  var supports := not airborne and (sample<.20 or (sample>=TOUCHDOWN_POSE and (not rear or sample>=.91)))
  var grip := smoothstep(.91,.964,sample) if rear and sample>=TOUCHDOWN_POSE else 1.0
  _apply_paw_pose(leg,target,pitch,supports,grip,floor_probe)

func _place_ground_paw(leg: Dictionary, velocity: Vector3, turn_rate: float, speed: float,
                       cycle_length: float, stride: float, bow: float, floor_probe: Callable) -> void:
 var rest: Vector3 = leg.rest
 var turn := Vector3.UP.cross(rest)*turn_rate
 var direction := (velocity+turn)/maxf(speed,.001)
 direction = direction.limit_length(1.20)
 # Walk lands hind then fore on the same side. At the trot, each diagonal lands together.
 var offset := (0.5 if leg.side>0.0 else 0.0)+(0.0 if leg.rear else lerpf(.24,.50,trot_blend))
 var step := fposmod(gait/TAU-offset,1.0)
 var duty := lerpf(.66,.50,trot_blend)
 var standing := speed<.025
 var stance := standing or step<duty
 var travel := lerpf(0.0,cycle_length,smoothstep(.025,.22,speed))
 var half_stance := .5*travel*duty
 var target := rest
 var pitch := 0.0
 if stance:
  target += direction*(half_stance-travel*step)
 else:
  var swing := (step-duty)/(1.0-duty)
  var clearance := sin(swing*PI)
  # The swing starts and ends with the rearward velocity of a loaded paw.
  var tangent := -travel*(1.0-duty)*swing*(swing-1.0)*(2.0*swing-1.0)
  target += direction*(lerpf(-half_stance,half_stance,smoothstep(0.0,1.0,swing))+tangent)
  target.y += lerpf(.041,.085,trot_blend)*clearance*clearance*stride
  pitch = .37*clearance*cos(swing*PI)*stride
 if not leg.rear:
  target.z -= bow*.084
 var grip := 1.0 if standing else smoothstep(0.0,.065,step)*(1.0-smoothstep(duty-.065,duty,step))
 _apply_paw_pose(leg,target,pitch,stance,grip,floor_probe)

func _apply_paw_pose(leg: Dictionary, target: Vector3, pitch: float, stance: bool, grip: float,
                     floor_probe: Callable) -> void:
 var normal := Vector3.UP
 if stance and floor_probe.is_valid():
  var predicted := to_global(target)
  var world_scale := global_basis.x.length()
  var contact: Vector3 = leg.contact
  if not leg.stance or contact.distance_to(predicted)>.16*world_scale:
   var hit: Dictionary = floor_probe.call(predicted,world_scale)
   leg.contact = hit.position+Vector3.UP*(PAW_HEIGHT*world_scale) if not hit.is_empty() else Vector3.INF
   leg.normal = hit.normal if not hit.is_empty() else Vector3.UP
  if leg.contact.is_finite():
   target = target.lerp(to_local(leg.contact),grip)
   normal = normal.lerp(global_basis.orthonormalized().transposed()*leg.normal,grip).normalized()
   pitch *= 1.0-grip
 else:
  leg.contact = Vector3.INF
 leg.stance = stance
 _pose_leg(leg,target,pitch,normal)

func release_footholds() -> void:
 last_yaw = NAN
 for leg in legs:
  leg.contact = Vector3.INF

func _pose_head(bark: float, sniff: float, bow: float, stride: float) -> void:
 head.rotation.x = .15*bark-.25*sniff+.13*bow+.035*sin(gait)*stride
 head.rotation.y = .051*sin(clock*3.4)*(1.0-stride)+.14*sniff*sin(clock*15.0)
 jaw.rotation.x = -.37*bark-.13*stride
 tongue.visible = stride>.61 or bark>.31
 for index in ears.size():
  var side := -1.0 if index==0 else 1.0
  var drape := Basis.from_euler(Vector3(1.48+.11*stride*sin(gait+float(index)*.5)-.14*bark,
   side*.10,side*(.046+.11*stride*cos(gait))))
  ears[index].basis = drape*Basis(Vector3.FORWARD,side*1.24)

func _pose_leg(leg: Dictionary, target: Vector3, pitch: float, normal := Vector3.UP) -> void:
 var anchors := _leg_anchors(leg,target)
 for limb in 2:
  var frame := _leg_frame(anchors[limb],anchors[limb+1])
  limb_skeleton.set_bone_pose_position(leg.bone+limb,frame.origin)
  limb_skeleton.set_bone_pose_rotation(leg.bone+limb,frame.basis.get_rotation_quaternion())
 leg.paw.position = target
 var back := Vector3.BACK.slide(normal).normalized()
 leg.paw.basis = Basis(normal.cross(back),normal,back)*Basis(Vector3.RIGHT,-pitch)

func _leg_anchors(leg: Dictionary, target: Vector3) -> PackedVector3Array:
 var socket: Vector3 = body.transform*leg.socket
 var rear: bool = leg.rear
 var ankle := target+Vector3(0,.022,.008)
 var bend := (.104 if rear else .008)+.18*(target.y-PAW_HEIGHT)
 var joint := socket.lerp(ankle,.51)+Vector3(0,0,(-bend if rear else bend))
 return PackedVector3Array([socket,joint,ankle])

static func _leg_frame(base: Vector3, tip: Vector3) -> Transform3D:
 var along := (tip-base).normalized()
 var across := (Vector3.RIGHT-along*along.x).normalized()
 return Transform3D(Basis(across,along.cross(across),along),base)

func fore_paw_tips() -> PackedVector3Array:
 var tips := PackedVector3Array()
 for index in 2:
  tips.append(legs[index].paw.to_global(Vector3(0,-.018,-.047)))
 return tips
