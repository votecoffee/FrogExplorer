extends Node3D

const Sprites = preload("res://scripts/woodland_insect_sprites.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const SWALLOWTAIL_HOMES := [Vector2(3.45,1.27),Vector2(-2.48,3.12),Vector2(.88,-2.95),Vector2(38.4,-14.8)]
const SALAMANDER_HOMES := [Vector2(-3.41,3.75),Vector2(3.13,-2.25),Vector2(28.4,-14.9)]
const STRIDER_HOMES := [Vector2(-1.59,.63),Vector2(-.98,1.19),Vector2(.39,1.12),
 Vector2(1.59,-.97),Vector2(.45,-1.33),Vector2(-1.06,-1.05)]

var terrain_at: Callable
var shoreline_at: Callable
var lake_center: Vector2
var herons: Array[Dictionary] = []
var muskrats: Array[Dictionary] = []
var swallowtails: Array[Dictionary] = []
var salamanders: Array[Dictionary] = []
var striders: Array[Dictionary] = []
var seconds := 0.0
var oval := SphereMesh.new()
var palette := {}

func _ready() -> void:
 oval.radial_segments = 9
 oval.rings = 5
 for angle in [2.79,.70]:
  _heron(angle)
 for angle in [2.50,1.22]:
  _muskrat(angle)
 for home in SALAMANDER_HOMES:
  _salamander(home)
 var wing := Sprites.swallowtail_wing()
 for home in SWALLOWTAIL_HOMES:
  _swallowtail(home,wing)
 var strider_texture := Sprites.strider_sheet()
 for home in STRIDER_HOMES:
  _strider(home,.18,strider_texture)
 for angle: float in [2.82,2.90,-2.66,-2.75]:
  _strider(_lake_point(angle,.87),.38,strider_texture)
 _process(0.0)

func _new_animal(label: String, index: int) -> Node3D:
 var animal := Node3D.new()
 animal.name = "%s_%02d"%[label,index+1]
 add_child(animal)
 return animal

func _pivot(parent: Node3D, point: Vector3) -> Node3D:
 var joint := Node3D.new()
 joint.position = point
 parent.add_child(joint)
 return joint

func _piece(parent: Node3D, color: Color, at: Vector3, size: Vector3) -> MeshInstance3D:
 if not palette.has(color):
  var material := StandardMaterial3D.new()
  material.albedo_color = color
  material.roughness = .92
  palette[color] = material
 var piece := MeshInstance3D.new()
 piece.mesh = oval
 piece.material_override = palette[color]
 piece.position = at
 piece.scale = size
 piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(piece)
 return piece

func _link(parent: Node3D, color: Color, start: Vector3, end: Vector3, width: float) -> MeshInstance3D:
 var axis := end-start
 var piece := _piece(parent,color,(start+end)*.5,Vector3(width,axis.length()+width*.5,width))
 piece.quaternion = Quaternion(Vector3.UP,axis.normalized())
 return piece

func _taper(parent: Node3D, path: PackedVector3Array, radii: PackedFloat32Array, color: Color,
            sides: int = 8) -> void:
 var surface := Forms.start()
 Forms.tube(surface,path,radii,color,sides)
 var mesh := MeshInstance3D.new()
 mesh.mesh = Forms.finish(surface)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.roughness = .88
 mesh.material_override = material
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(mesh)

func _heron(angle: float) -> void:
 var bird := _new_animal("GreatBlueHeron",herons.size())
 var slate := Color("#667d91")
 var bill := Color("#b99a59")
 var dark := Color("#333839")
 var chest := _pivot(bird,Vector3(0,.58,0))
 _piece(chest,slate,Vector3(0,.08,.008),Vector3(.26,.28,.49)).rotation.x = -.12
 _piece(chest,Color("#b4afa0"),Vector3(0,.07,-.14),Vector3(.18,.22,.34))
 _piece(chest,Color("#556c80"),Vector3(0,.091,.20),Vector3(.15,.11,.27)).rotation.x = -.13
 var legs: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(chest,Color("#526b80"),Vector3(side*.075,.105,.042),Vector3(.14,.19,.42)).rotation.z = side*.10
  var leg := _pivot(bird,Vector3(side*.072,.56,.055))
  var knee := Vector3(0,-.25,.077)
  var sole := Vector3(0,-.545,-.028)
  _link(leg,dark,Vector3.ZERO,knee,.034)
  _link(leg,Color("#585647"),knee,sole,.025)
  for toe in [-1,0,1]:
   _link(leg,dark,sole,sole+Vector3(toe*.039,-.012,-.087),.013)
  legs.append(leg)
 var neck := _pivot(chest,Vector3(0,.13,-.146))
 _taper(neck,[Vector3.ZERO,Vector3(0,.072,-.091),Vector3(0,.121,-.122),Vector3(0,.172,-.108),
  Vector3(0,.223,-.070),Vector3(0,.282,-.061),Vector3(0,.349,-.109),Vector3(0,.391,-.20)],
  [.086,.078,.068,.058,.052,.048,.047,.051],Color("#afb1ad"),10)
 var head := _pivot(neck,Vector3(0,.390,-.205))
 _piece(head,Color("#d1cec2"),Vector3.ZERO,Vector3(.104,.108,.196))
 _piece(head,dark,Vector3(0,.033,.007),Vector3(.101,.046,.149))
 _link(head,dark,Vector3(0,.047,.058),Vector3(0,.018,.152),.021)
 _taper(head,[Vector3(0,-.016,-.061),Vector3(0,-.017,-.156),Vector3(0,-.026,-.303)],
  [.045,.027,.0014],bill,6)
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#d7b46b"),Vector3(side*.046,.013,-.050),Vector3.ONE*.022)
  _piece(head,dark,Vector3(side*.054,.014,-.052),Vector3.ONE*.011)
 herons.append({"node":bird,"chest":chest,"neck":neck,"legs":legs,
  "start":_wading_point(angle-.068),"end":_wading_point(angle+.068),"phase":herons.size()*4.3})

func _muskrat(angle: float) -> void:
 var rat := _new_animal("Muskrat",muskrats.size())
 var coat := Color("#5c463c")
 var head := _pivot(rat,Vector3(0,.060,-.151))
 _piece(rat,coat,Vector3(0,-.029,.035),Vector3(.247,.181,.46))
 _piece(rat,Color("#7d6450"),Vector3(0,.012,.008),Vector3(.204,.123,.36))
 _piece(head,Color("#655044"),Vector3.ZERO,Vector3(.183,.165,.209))
 _piece(head,Color("#897664"),Vector3(0,-.021,-.073),Vector3(.147,.108,.139))
 _piece(head,Color("#392d2a"),Vector3(0,-.017,-.144),Vector3(.048,.035,.037))
 for side: float in [-1.0,1.0]:
  _piece(head,coat,Vector3(side*.071,.056,.025),Vector3(.046,.054,.034))
  _piece(head,Color("#b09275"),Vector3(side*.073,.062,.010),Vector3(.030,.038,.010))
  _piece(head,Color("#231d1c"),Vector3(side*.079,.029,-.040),Vector3.ONE*.029)
  for line in 2:
   _link(head,Color("#ac9a82"),Vector3(side*.053,-.021,-.123),Vector3(side*(.123+.014*line),-.004-.030*line,-.152+.038*line),.003)
 var tail := _pivot(rat,Vector3(0,-.046,.227))
 _taper(tail,[Vector3.ZERO,Vector3(.020,.014,.135),Vector3(.071,.002,.263),Vector3(.126,-.014,.404)],
  [.027,.022,.013,.003],Color("#4b3d38"),7)
 muskrats.append({"node":rat,"head":head,"tail":tail,"angle":angle,"phase":muskrats.size()*2.93})

func _salamander(home: Vector2) -> void:
 var amphibian := _new_animal("SpottedSalamander",salamanders.size())
 var skin := Color("#303536")
 _piece(amphibian,skin,Vector3(0,.035,.015),Vector3(.084,.063,.173))
 _piece(amphibian,skin,Vector3(0,.040,-.088),Vector3(.085,.066,.116))
 var tail := _pivot(amphibian,Vector3(0,.035,.090))
 _taper(tail,[Vector3.ZERO,Vector3(.014,-.011,.059),Vector3(.045,-.018,.124),Vector3(.058,-.022,.169)],
  [.031,.023,.014,.002],skin,7)
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(amphibian,Color("#161e23"),Vector3(side*.035,.053,-.105),Vector3.ONE*.017)
  for spot in 5:
   var z := -.112+spot*.043
   _piece(amphibian,Color("#ebbb48"),Vector3(side*(.021+.004*sin(2.7*spot)),.064+.004*cos(spot*1.2),z),
    Vector3(.017-.001*(spot%2),.009,.014+spot*.0005))
  for z: float in [-.062,.064]:
   var foot := _pivot(amphibian,Vector3(side*.026,.028,z))
   _link(foot,skin,Vector3.ZERO,Vector3(side*.032,-.018,.021),.022)
   _piece(foot,skin,Vector3(side*.043,-.021,.008),Vector3(.027,.016,.041))
   feet.append(foot)
 salamanders.append({"node":amphibian,"tail":tail,"feet":feet,"home":home,"phase":salamanders.size()*2.4})

func _swallowtail(home: Vector2, texture: Texture2D) -> void:
 var insect := _new_animal("TigerSwallowtail",swallowtails.size())
 var wing_pivots: Array[Node3D] = []
 var dark := Color("#312832")
 _piece(insect,dark,Vector3.ZERO,Vector3(.014,.017,.077))
 _piece(insect,dark,Vector3(0,.002,-.036),Vector3.ONE*.026)
 for side: float in [-1.0,1.0]:
  var hinge := _pivot(insect,Vector3(side*.005,.007,0))
  var wing := Sprite3D.new()
  wing.texture = texture
  wing.pixel_size = .00072
  wing.axis = Vector3.AXIS_Y
  wing.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
  wing.alpha_scissor_threshold = .20
  wing.position.x = .035*side
  wing.flip_h = side<0
  hinge.add_child(wing)
  wing_pivots.append(hinge)
  _link(insect,dark,Vector3(side*.006,.002,-.039),Vector3(side*.019,.017,-.059),.003)
 swallowtails.append({"node":insect,"wings":wing_pivots,"home":home,"phase":swallowtails.size()*2.23})

func _strider(home: Vector2, reach: float, texture: Texture2D) -> void:
 var insect := _new_animal("WaterStrider",striders.size())
 var sprite := Sprite3D.new()
 sprite.texture = texture
 sprite.hframes = 3
 sprite.axis = Vector3.AXIS_Y
 sprite.pixel_size = .00135
 sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
 sprite.alpha_scissor_threshold = .25
 insect.add_child(sprite)
 striders.append({"node":insect,"sprite":sprite,"home":home,"reach":reach,"phase":striders.size()*1.37})

func _process(delta: float) -> void:
 seconds += delta
 _walk_herons()
 _swim_muskrats()
 _crawl_salamanders()
 _fly_swallowtails()
 _skate_striders()

func _walk_herons() -> void:
 const PERIOD := 10.8
 for actor in herons:
  var time: float = seconds+actor.phase
  var beats := fposmod(time,PERIOD)
  var retreat := floori(time/PERIOD)%2==1
  var start: Vector2 = actor.end if retreat else actor.start
  var end: Vector2 = actor.start if retreat else actor.end
  var progress := smoothstep(.25,2.7,beats)
  var point := start.lerp(end,progress)
  var step_power := smoothstep(.25,.65,beats)*(1.0-smoothstep(2.43,2.7,beats))
  var hunt := smoothstep(5.75,6.08,beats)*(1.0-smoothstep(6.28,6.77,beats))
  var bird: Node3D = actor.node
  var ground: Transform3D = terrain_at.call(point)
  bird.position = ground.origin
  var turn := smoothstep(.0,.38,beats)*(1.0-smoothstep(2.18,3.05,beats))
  var facing := (lake_center-point).normalized().lerp((end-start).normalized(),turn)
  _face(bird,facing)
  actor.chest.position.y = .58-.11*hunt+.012*step_power*sin(12.0*beats)
  actor.chest.rotation.x = -.38*hunt
  actor.neck.rotation.x = .045*sin(beats*1.8)-1.52*hunt
  actor.legs[0].rotation.x = .38*sin(beats*8.4)*step_power
  actor.legs[1].rotation.x = -.38*sin(beats*8.4)*step_power

func _swim_muskrats() -> void:
 for actor in muskrats:
  var time: float = seconds+actor.phase
  var angle: float = actor.angle+sin(time*.28)*.192
  var radius := .886+.027*cos(time*.49)
  var future: float = actor.angle+sin((time+.10)*.28)*.192
  var point := _lake_point(angle,radius)
  var next := _lake_point(future,.886+.027*cos((time+.10)*.49))
  var rat: Node3D = actor.node
  rat.position = Vector3(point.x,.002+.012*sin(time*3.7),point.y)
  _face(rat,next-point)
  actor.tail.rotation.y = .42*sin(time*5.4)
  actor.head.rotation.x = .094*sin(time*3.2+.30)

func _crawl_salamanders() -> void:
 for actor in salamanders:
  var time: float = seconds+actor.phase
  var drift := Vector2(.37,.23)
  var phase := time*.42
  var point: Vector2 = actor.home+Vector2(cos(phase),sin(phase))*drift
  var direction := Vector2(-sin(phase),cos(phase))*drift
  var ground: Transform3D = terrain_at.call(point)
  var amphibian: Node3D = actor.node
  amphibian.transform = Transform3D(ground.basis*Basis(Vector3.UP,_yaw(direction)),ground.origin+ground.basis.y*.009)
  actor.tail.rotation.y = .46*sin(time*6.4)
  for foot in actor.feet.size():
   actor.feet[foot].rotation.y = .41*sin(time*6.4+foot*2.7)

func _fly_swallowtails() -> void:
 for actor in swallowtails:
  var time: float = seconds+actor.phase
  var beat := fposmod(time,7.6)
  var flight := smoothstep(.25,1.06,beat)*(1.0-smoothstep(5.35,6.35,beat))
  var drift := Vector2(sin(time*1.87)+.30*sin(time*4.7),cos(time*1.23)+.27*cos(time*3.5))*.57
  var point: Vector2 = actor.home+drift*flight
  var ground: Transform3D = terrain_at.call(point)
  var insect: Node3D = actor.node
  insect.position = ground.origin+Vector3.UP*(.032+flight*(.43+.16*sin(time*4.1)))
  _face(insect,Vector2(cos(time*1.87),-sin(time*1.23)))
  var flap := lerpf(.73,sin(time*60.0)*.94,flight)
  actor.wings[0].rotation.z = -flap
  actor.wings[1].rotation.z = flap

func _skate_striders() -> void:
 for actor in striders:
  var time: float = seconds+actor.phase
  var phase := time*.80+.095*sin(time*8.1)
  var direction := Vector2.from_angle(phase)
  var point: Vector2 = actor.home+direction*float(actor.reach)
  var insect: Node3D = actor.node
  insect.position = Vector3(point.x,.013,point.y)
  _face(insect,Vector2(-direction.y,direction.x))
  actor.sprite.frame = floori(time*13.0)%3

func _lake_point(angle: float, factor: float) -> Vector2:
 var edge: Vector2 = shoreline_at.call(angle)
 return lake_center.lerp(edge,factor)

func _wading_point(angle: float) -> Vector2:
 var edge: Vector2 = shoreline_at.call(angle)
 var inward := (lake_center-edge).normalized()
 var best := edge
 var best_error := INF
 for index in 25:
  var point := edge+inward*(index*.17-.55)
  var sample: Transform3D = terrain_at.call(point)
  var error := absf(sample.origin.y+.104)
  if error<best_error:
   best = point
   best_error = error
 return best

func _yaw(direction: Vector2) -> float:
 return atan2(-direction.x,-direction.y)

func _face(node: Node3D, direction: Vector2) -> void:
 if direction.length_squared()>.0000001:
  node.rotation.y = _yaw(direction)
