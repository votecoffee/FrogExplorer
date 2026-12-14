extends "res://scripts/woodland_animal_rig.gd"

const Fen = preload("res://scripts/woodland_fen.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const FEATHERS = preload("res://shaders/woodland_waterthrush_feathers.gdshader")
const SONG = preload("res://assets/audio/northern_waterthrush_song.ogg")
const SPECIES := "NorthernWaterthrush"
const PATH := [
 Vector2(1.55,-34.10),Vector2(1.37,-33.99),Vector2(1.48,-33.73),Vector2(1.49,-33.50),
 Vector2(1.48,-33.29),Vector2(1.38,-33.04),Vector2(1.25,-32.78),
]
const PERCH_TIME := 6.75
const SONG_TIME := 2.02
const LEG_TIME := 1.52
const TURN_TIME := 1.15
const BELLY := .047
const BRANCH := Vector4(.47,.028,.021,.59)
const BRANCH_SEED := 3421
const UMBER := Color("#524936")
const BUFF := Color("#d7caab")
const INK := Color("#332a24")
const TOES := Color("#8e7265")

var terrain_at: Callable
var fen: Fen
var ambience_bus: StringName
var bird: Node3D
var bust: Node3D
var head: Node3D
var mandible: Node3D
var tail: Node3D
var feet: Array[Node3D] = []
var perch: Vector3
var voice: AudioStreamPlayer3D
var walk_time := LEG_TIME*(PATH.size()-1)
var lap := PERCH_TIME+walk_time*2.0+TURN_TIME
var seconds := 0.73
var song_serial := -1
var singing := false

func _ready() -> void:
 _fallen_branch()
 bird = _new_animal(SPECIES,0)
 field_animals.back().center = .063
 field_animals.back().habitat_id = Fen.CEDARS
 _plumage()
 voice = AudioStreamPlayer3D.new()
 voice.name = "TerritorialSong"
 voice.stream = SONG
 voice.bus = ambience_bus
 voice.max_distance = 17.0
 voice.unit_size = 2.2
 voice.volume_db = -18.5
 head.add_child(voice)
 _process(0.0)

func _fallen_branch() -> void:
 var soil: Transform3D = terrain_at.call(PATH[0])
 var branch := MeshInstance3D.new()
 branch.name = "FallenCedarPerch"
 branch.mesh = Deadwood.mesh(BRANCH.x,BRANCH.y,BRANCH.z,BRANCH_SEED,BRANCH.w)
 branch.position = soil.origin+Vector3.UP*.021
 branch.rotation.z = -PI*.5
 branch.material_override = fen.cedar_bark
 add_child(branch)
 Deadwood.configure(branch,BRANCH.x,BRANCH.y,BRANCH.z,BRANCH.w,.76)
 branch.create_trimesh_collision()
 perch = branch.transform*Deadwood.bark_contact(BRANCH,BRANCH_SEED,.50,-PI*.5).origin

func _feathers(marking: int) -> ShaderMaterial:
 var material := ShaderMaterial.new()
 material.shader = FEATHERS
 material.set_shader_parameter("plumage",marking)
 return material

func _plumage() -> void:
 bust = _pivot(bird,Vector3.UP*BELLY)
 var plain := _feathers(2)
 Meshes.loft(bust,[
  Vector4(-.047,.013,.0006,.0008),Vector4(-.042,.011,.008,.010),Vector4(-.031,.006,.017,.018),
  Vector4(-.019,.001,.023,.024),Vector4(-.002,-.001,.025,.024),
  Vector4(.018,.003,.021,.018),Vector4(.035,.007,.013,.011),Vector4(.045,.011,.006,.006)
 ],UMBER,BUFF,_feathers(0),36)
 head = _pivot(bust,Vector3(0,.018,-.030))
 Meshes.loft(head,[
  Vector4(-.026,-.0018,.0010,.0011),Vector4(-.023,.000,.004,.005),Vector4(-.018,.001,.010,.008),
  Vector4(-.012,.002,.013,.013),Vector4(-.005,.002,.015,.014),Vector4(.004,-.001,.014,.013),
  Vector4(.012,-.006,.011,.010),Vector4(.018,-.010,.006,.007),Vector4(.021,-.012,.0008,.0011)
 ],UMBER.darkened(.11),BUFF,_feathers(1),36)
 _taper(head,[Vector3(0,-.001,-.022),Vector3(0,-.003,-.031),Vector3(0,-.005,-.042)],
  [.00315,.0019,.00033],INK,8)
 mandible = _pivot(head,Vector3(0,-.0043,-.024))
 _taper(mandible,[Vector3.ZERO,Vector3(0,-.001,-.008),Vector3(0,-.001,-.017)],
  [.00245,.00125,.00026],INK.lightened(.15),8)
 tail = _pivot(bust,Vector3(0,.009,.031))
 var remiges := Forms.start()
 for vane in 8:
  var spread := (float(vane)-3.5)/3.5
  var quill := Vector3(spread*.0035,0,0)
  var end := Vector3(spread*.012,-.0045*absf(spread),.054-.005*absf(spread))
  _flight_feather(remiges,quill,end,Vector3.RIGHT*.0036,UMBER.darkened(.10+.15*absf(spread)))
 _colored_detail(tail,remiges,.87,true)
 for side: float in [-1.0,1.0]:
  var eye := _piece(head,Color("#15120f"),Vector3(side*.0125,.0045,-.0128),
   Vector3(.0031,.0049,.0044))
  var glass := eye.material_override.duplicate() as StandardMaterial3D
  glass.roughness = .24
  eye.material_override = glass
  _folded_wing(side,plain)
  feet.append(_leg(side))

func _folded_wing(side: float, material: Material) -> void:
 var shoulder := _pivot(bust,Vector3(side*.017,.007,-.012))
 shoulder.rotation.z = side*-.33
 shoulder.rotation.y = side*-.12
 Meshes.loft(shoulder,[
  Vector4(-.011,.001,.001,.002),Vector4(-.004,.002,.005,.008),Vector4(.004,.002,.007,.010),
  Vector4(.020,.003,.007,.011),Vector4(.034,.002,.0045,.007),Vector4(.048,.000,.001,.002)
 ],UMBER,UMBER.lightened(.07),material,16)
 var surface := Forms.start()
 for row in 8:
  var start := Vector3(side*(.0061+.00025*row),.008-.00205*row,.006+.0016*row)
  var end := Vector3(side*(.0021+.00028*row),.001-.00135*row,.060-.0021*row)
  _flight_feather(surface,start,end,Vector3(side*.0012,.0035,0.0),UMBER.darkened(.13+row*.011))
 _colored_detail(shoulder,surface,.86,true)

func _flight_feather(surface: SurfaceTool, base: Vector3, tip: Vector3, half_width: Vector3, tone: Color) -> void:
 var shoulder := base.lerp(tip,.23)
 var vane := base.lerp(tip,.75)
 var ridge := vane+Vector3.UP*.0008
 Forms.triangle(surface,base,shoulder-half_width*.60,shoulder+half_width*.68,tone)
 Forms.triangle(surface,shoulder-half_width*.60,vane-half_width,ridge,tone.lightened(.08))
 Forms.triangle(surface,shoulder-half_width*.60,ridge,shoulder+half_width*.68,tone)
 Forms.triangle(surface,shoulder+half_width*.68,ridge,vane+half_width*.78,tone.darkened(.07))
 Forms.triangle(surface,vane-half_width,tip,ridge,tone.lightened(.11))
 Forms.triangle(surface,ridge,tip,vane+half_width*.78,tone)

func _leg(side: float) -> Node3D:
 var foot := _pivot(bird,Vector3(side*.012,0.0,.004))
 _taper(foot,[Vector3(side*-.002,.041,.005),Vector3(0,.027,.006),Vector3.ZERO],
  [.0026,.0019,.0014],TOES,7)
 for toe: float in [-1,0,1]:
  var reach := Vector3(toe*.0045,-.001,-.011+.002*absf(toe))
  _taper(foot,[Vector3.ZERO,reach*.53+Vector3.UP*.0014,reach],
   [.00122,.00082,.00048],TOES,5)
  _taper(foot,[reach,reach+Vector3(0.0,-.0006,-.0025)],[.00052,.00012],INK,5)
 _taper(foot,[Vector3.ZERO,Vector3(side*.001,.001,.005),Vector3(side*.002,-.001,.0087)],
  [.00140,.00081,.00027],TOES,6)
 return foot

func _process(delta: float) -> void:
 seconds += delta
 var beat := fposmod(seconds,lap)
 var outbound := beat-PERCH_TIME
 var returning := outbound>walk_time+TURN_TIME
 var walking := clampf(walk_time*2.0+TURN_TIME-outbound if returning else outbound,0.0,walk_time)
 var progression := walking/LEG_TIME
 var index := mini(floori(progression),PATH.size()-2)
 var fraction := progression-float(index)
 var step := smoothstep(.16,.96,fraction)
 var point: Vector2 = PATH[index].lerp(PATH[index+1],step)
 var tangent: Vector2 = PATH[index].direction_to(PATH[index+1])
 var turn := smoothstep(walk_time,walk_time+TURN_TIME,outbound)
 if index>0:
  var approach: Vector2 = PATH[index-1].direction_to(PATH[index])
  tangent = approach.lerp(tangent,smoothstep(.05,.46,fraction)).normalized()
 var leaving_perch := smoothstep(0.0,.61,progression)
 var perched := outbound<=0.0
 var contact: Transform3D = terrain_at.call(point)
 var hop := .022*sin(leaving_perch*PI)
 var position_y := lerpf(perch.y,contact.origin.y,leaving_perch)+hop
 bird.position = Vector3(point.x,position_y,point.y)
 bird.rotation.y = _yaw(tangent)+PI*turn
 if perched:
  bird.position = perch
  bird.rotation.y = _yaw(tangent)+PI*(1.0-smoothstep(.2,1.0,beat))
 _respect_habitats()
 var moving := smoothstep(.16,.37,fraction)*(1.0-smoothstep(.80,.98,fraction))
 var gait := progression*TAU*3.0
 for i in feet.size():
  var phase := gait+float(i)*PI
  var motion := sin(phase)*.013*moving*(1.0 if returning else -1.0)
  var lift := maxf(cos(phase),0.0)*.017*moving
  var foot := feet[i]
  foot.position.z = .004+motion
  var toe := bird.transform*Vector3(foot.position.x,0.0,foot.position.z)
  var support: Transform3D = terrain_at.call(Vector2(toe.x,toe.z))
  var floor_y := lerpf(perch.y,support.origin.y,leaving_perch)
  foot.position.y = floor_y-bird.position.y+hop+lift+.001
  foot.rotation.x = .24*sin(phase)*moving
 var peck := sin(PI*smoothstep(.0,.19,fraction))*(1.0-float(perched))
 bust.position.y = BELLY+.002*sin(seconds*7.4)*(.2+.8*moving)
 tail.rotation.x = -.055+.20*sin(seconds*TAU*2.35)*(.35+.65*float(not perched))
 _sing(beat)
 head.position.y = .018-.029*peck
 head.rotation.x = -.81*peck+.23*float(singing)
 head.rotation.y = .17*sin(seconds*1.65)*(1.0-peck)
 mandible.rotation.x = -.13*maxf(0.0,sin((beat-SONG_TIME)*TAU*8.0))*float(singing)

func _sing(beat: float) -> void:
 singing = beat>=SONG_TIME and beat<SONG_TIME+voice.stream.get_length()
 var serial := floori(seconds/lap)
 if singing and serial!=song_serial:
  song_serial = serial
  if DisplayServer.get_name()!="headless":
   voice.play(beat-SONG_TIME)
