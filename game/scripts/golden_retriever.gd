extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const GOLD := Color("#bd853d")
const CREAM := Color("#e8be7f")
const MUZZLE := Color("#252026")
const CALL_DURATION := .45
const PLAY_DURATION := .90

var head: Node3D
var jaw: Node3D
var tongue: MeshInstance3D
var tail: Node3D
var body: Node3D
var ears: Array[Node3D] = []
var legs: Array[Dictionary] = []
var clock := 0.0
var gait := 0.0
var paddling := 0.0

func build_model() -> void:
 name = "GoldenRetriever"
 oval.radial_segments = 18
 oval.rings = 9
 body = _pivot(self,Vector3(0,.53,.12))
 var coat := Meshes.material(Meshes.FUR,false,1.35)
 # Torso radii are relative to the pivot above the hindquarters so the chest can bow.
 Meshes.loft(body,[
  Vector4(-.565,.099,.075,.080),Vector4(-.515,.074,.100,.110),
  Vector4(-.455,.005,.121,.159),Vector4(-.376,-.076,.146,.195),
  Vector4(-.282,-.101,.155,.187),Vector4(-.130,-.094,.142,.173),
  Vector4(.015,-.082,.115,.153),Vector4(.144,-.091,.128,.147),
  Vector4(.237,-.086,.141,.142),Vector4(.306,-.094,.123,.116),
  Vector4(.375,-.093,.073,.069),Vector4(.404,-.092,.022,.027)
 ],GOLD,CREAM,coat,32)
 _build_head()
 tail = _pivot(body,Vector3(0,.012,.306))
 Meshes.furred_tail(tail,[
  Vector4(-.036,-.019,.036,.039),Vector4(.026,-.010,.039,.048),
  Vector4(.108,-.015,.042,.069),Vector4(.192,-.012,.048,.078),
  Vector4(.280,.007,.037,.066),Vector4(.356,.031,.026,.044),
  Vector4(.423,.059,.011,.020),Vector4(.454,.073,.001,.002)
 ],GOLD.darkened(.12),CREAM,CREAM.lightened(.14),.021,310)
 _build_legs(coat)

func _build_head() -> void:
 head = _pivot(body,Vector3(0,.108,-.518))
 var short_coat := Meshes.material(Meshes.FUR,false,1.16)
 Meshes.loft(head,[
  Vector4(-.247,-.017,.024,.021),Vector4(-.230,-.015,.048,.030),
  Vector4(-.200,-.013,.052,.034),Vector4(-.145,-.003,.056,.040),
  Vector4(-.115,.011,.068,.054),Vector4(-.077,.033,.089,.069),
  Vector4(-.031,.037,.104,.074),Vector4(.025,.036,.105,.068),
  Vector4(.071,.029,.089,.061),Vector4(.105,.014,.057,.039),Vector4(.124,.004,.018,.017)
 ],GOLD.lightened(.11),CREAM,short_coat,32)
 var nose := _piece(head,MUZZLE,Vector3(0,-.006,-.242),Vector3(.100,.054,.045))
 nose.material_override = StandardMaterial3D.new()
 nose.material_override.albedo_color = MUZZLE
 nose.material_override.roughness = .39
 jaw = _pivot(head,Vector3(0,-.034,-.040))
 Meshes.loft(jaw,[
  Vector4(-.190,-.026,.012,.009),Vector4(-.174,-.029,.036,.014),
  Vector4(-.124,-.031,.048,.020),Vector4(-.060,-.029,.061,.029),
  Vector4(.024,-.020,.077,.034),Vector4(.068,-.024,.060,.027),Vector4(.085,-.027,.023,.009)
 ],GOLD.darkened(.19),CREAM,short_coat,26)
 _piece(jaw,Color("#482a29"),Vector3(0,-.011,-.094),Vector3(.097,.012,.184))
 tongue = _piece(jaw,Color("#c06a71"),Vector3(0,-.004,-.142),Vector3(.056,.012,.084))
 tongue.hide()
 var facial_detail := Forms.start()
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.082,.041,-.087)
  _piece(head,Color("#5e3923"),eye,Vector3(.029,.035,.036))
  _piece(head,Color("#241a16"),eye+Vector3(side*.008,0,-.006),Vector3(.025,.026,.025))
  _piece(head,Color("#e7ccaa"),eye+Vector3(side*.016,.006,-.013),Vector3.ONE*.005)
  _piece(head,MUZZLE.darkened(.35),Vector3(side*.026,-.013,-.260),Vector3(.026,.012,.006))
  Forms.tube(facial_detail,[
   Vector3(side*.023,-.039,-.245),Vector3(side*.049,-.044,-.208),
   Vector3(side*.057,-.049,-.150),Vector3(side*.071,-.057,-.094)
  ],[.0024,.0031,.0030,.0010],Color("#67452d"),8)
  var ear := _pivot(head,Vector3(side*.090,.060,.014))
  Meshes.loft(ear,[
   Vector4(-.017,0,.023,.014),Vector4(.015,-.009,.045,.019),
   Vector4(.054,-.009,.047,.018),Vector4(.101,-.005,.042,.014),
   Vector4(.141,.000,.034,.010),Vector4(.170,.006,.022,.008),
   Vector4(.182,.009,.010,.004),Vector4(.186,.009,.002,.002)
  ],GOLD.darkened(.24),GOLD.darkened(.35),short_coat,22)
  ears.append(ear)
 _colored_detail(head,facial_detail)
 _pose_head(0.0,0.0,0.0,0.0)

func _build_legs(coat: ShaderMaterial) -> void:
 for rear: bool in [false,true]:
  for side: float in [-1.0,1.0]:
   var socket := Vector3(side*(.100 if rear else .102),-.110,.216 if rear else -.339)
   var endpoint := Vector3(side*(.101 if rear else .114),.032,.368 if rear else -.262)
   var thigh := Meshes.loft(self,[
    Vector4(-.25,0,.27,.29),Vector4(-.08,0,.73,.83),Vector4(.16,0,1.0,1.0),
    Vector4(.49,0,.86,.83),Vector4(.78,0,.60,.68),Vector4(1.02,0,.42,.47),Vector4(1.16,0,.18,.23)
   ],GOLD,CREAM,coat,20)
   var lower := Meshes.loft(self,[
    Vector4(-.14,0,.23,.24),Vector4(.02,0,.88,.86),Vector4(.26,0,.85,.82),
    Vector4(.63,0,.66,.72),Vector4(.93,0,.65,.61),Vector4(1.09,0,.38,.43)
   ],GOLD.lightened(.10),CREAM,coat,18)
   var foot := _pivot(self,endpoint)
   _piece(foot,GOLD.lightened(.13),Vector3(0,0,-.018),Vector3(.061,.064,.085))
   for toe in 3:
    var offset := (float(toe)-1.0)*.016
    _piece(foot,GOLD.lightened(.19),Vector3(offset,-.011,-.044+.20*absf(offset)),Vector3(.024,.038,.033))
   var leg := {"rear":rear,"side":side,"socket":socket,"rest":endpoint,"thigh":thigh,"shank":lower,"paw":foot}
   legs.append(leg)
   _pose_leg(leg,endpoint,0.0)

func pose(delta: float, movement: Vector3, swimming: bool, jumping: bool,
          action: String, remaining: float, swim_pose: Vector3) -> void:
 clock = fmod(clock+delta,TAU*10.0)
 var speed := Vector2(movement.x,movement.z).length()
 var stride := smoothstep(.025,.92,speed)
 var trot := smoothstep(.40,.87,speed)
 gait = fmod(gait+delta*TAU*(1.20+1.64*trot)*stride,TAU)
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
 bow *= 1.0-stride if not (swimming or jumping) else 0.0
 var swim_angle := swim_pose.x*TAU
 paddling = move_toward(paddling,swim_pose.y if swimming else 0.0,delta*5.0)
 body.position.y = .53+.004*sin(clock*5.0)*(1.0-stride)
 body.rotation.x = -.32*bow+.013*cos(gait*2.0)*stride
 if swimming:
  body.position.y += .008*cos(swim_angle*2.0)*paddling
  body.rotation.x = .10+.026*sin(swim_angle*2.0)*paddling
 _pose_head(bark,sniff,bow,stride)
 tail.rotation.y = sin(clock*8.0)*(.16+.23*bow+.12*stride)
 tail.rotation.x = -.12*bark+.07*cos(clock*8.0)
 for leg in legs:
  var rear: bool = leg.rear
  var side: float = leg.side
  var delay := (lerpf(.70,PI,trot) if rear else 0.0)+(PI if side>0.0 else 0.0)
  var angle := gait+delay
  var target: Vector3 = leg.rest
  var lift := maxf(0,cos(angle))*stride
  target.y += .072*lift
  target.z -= sin(angle)*.132*stride
  var pitch := .28*lift
  if swimming:
   angle = swim_angle+(PI if side>0.0 else 0.0)+(1.08 if rear else 0.0)
   target.y = .12+.047*maxf(0.0,-cos(angle))*paddling
   target.z += .048-.109*sin(angle)*paddling
   pitch = .38+.62*cos(angle)*paddling
  elif jumping:
   target.y += .12 if rear else .15
   target.z += .048 if rear else -.056
   pitch = -.42
  elif not rear:
   target.z -= bow*.084
  _pose_leg(leg,target,pitch)

func _pose_head(bark: float, sniff: float, bow: float, stride: float) -> void:
 head.rotation.x = .15*bark-.25*sniff+.13*bow+.035*sin(gait)*stride
 head.rotation.y = .051*sin(clock*3.4)*(1.0-stride)+.14*sniff*sin(clock*15.0)
 jaw.rotation.x = -.37*bark-.13*stride
 tongue.visible = stride>.61 or bark>.31
 for index in ears.size():
  var side := -1.0 if index==0 else 1.0
  var drape := Basis.from_euler(Vector3(1.38+.13*stride*sin(gait+float(index)*.5)-.13*bark,
   side*.15,side*(.11+.10*stride*cos(gait))))
  ears[index].basis = drape*Basis(Vector3.FORWARD,side*1.18)

func _pose_leg(leg: Dictionary, target: Vector3, pitch: float) -> void:
 var socket: Vector3 = body.transform*leg.socket
 var rear: bool = leg.rear
 var ankle := target+Vector3(0,.024,.016)
 var bend := (.122 if rear else .019)+.18*(target.y-.032)
 var joint := socket.lerp(ankle,.51)+Vector3(0,0,(-bend if rear else bend))
 _place_segment(leg.thigh,socket,joint,.079 if rear else .057,.069 if rear else .051)
 _place_segment(leg.shank,joint,ankle,.034 if rear else .031,.038 if rear else .034)
 leg.paw.position = target
 leg.paw.rotation.x = -pitch

static func _place_segment(mesh: MeshInstance3D, base: Vector3, tip: Vector3,
                           width: float, depth: float) -> void:
 var axis := tip-base
 var along := axis.normalized()
 var across := (Vector3.RIGHT-along*along.x).normalized()
 var orientation := Basis(across,along.cross(across),along)
 mesh.transform = Transform3D(orientation.scaled_local(Vector3(width,depth,axis.length())),base)

func fore_paw_tips() -> PackedVector3Array:
 var tips := PackedVector3Array()
 for index in 2:
  tips.append(legs[index].paw.to_global(Vector3(0,-.018,-.047)))
 return tips
