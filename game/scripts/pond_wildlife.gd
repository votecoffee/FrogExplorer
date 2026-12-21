extends "res://scripts/woodland_animal_rig.gd"
## Small, non-colliding animals authored at pond scale.

const Rodent = preload("res://scripts/woodland_rodent.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Voice = preload("res://scripts/woodland_bird_calls.gd")
const ImportedTurtle = preload("res://scripts/woodland_painted_turtle.gd")
const DarnerMotion := preload("res://scripts/woodland_darner_motion.gd")
const Landforms := preload("res://scripts/woodland_landforms.gd")
const InsectSounds := preload("res://scripts/woodland_insect_sounds.gd")
const MEMBRANE = preload("res://shaders/pond_dragonfly_wing.gdshader")
const INK := Color("#272a2a")
const SQUIRREL_PATH := [
 Vector2(1.60, 3.24), Vector2(.95, 3.74), Vector2(.22, 4.13), Vector2(-.72, 4.02), Vector2(-1.55, 4.36),
]
const SQUIRREL_FORAGE_INDEX := 2
const SQUIRREL_FORAGE_SPAN := 1.35
const BOUNDS_PER_SEGMENT := 3.1
const DARNER_REEDS := [
 Vector2(2.10,1.09), Vector2(-2.08,-.79), Vector2(.78,-1.91), Vector2(2.34,-.62),
]
const BIRD_REST := 2.05
const BIRD_FLIGHT := 4.45
const DARNER_REST := 2.25
const DARNER_FLIGHT := 4.05
const WETLAND_DARNER_SCALE := .39
const WETLAND_DARNER_REACH := 1.3
const BIRD_FOOT_HEIGHT := .064
const BASK_POINT := Vector2(2.79, 1.12)
const BASK_NOTICE := .88
const BASK_DIVE_DISTANCE := 1.34
const BASK_CLEAR_DELAY := 2.50
const SWIMMER_NOTICE := .79
const TURTLE_NECK_Z := -.115
# Original local voices shaped to the springy green frog call and
# grouped cricket chirps. Each sound has its own positional emitter.
const LOCAL_CALLS := {
 &"field_cricket":{
  "syllables":[[.08,.24,4320.0,4340.0,4260.0],[.71,.22,4190.0,4250.0,4160.0],
   [1.46,.25,4290.0,4340.0,4220.0]],
  "harmonics":Vector4(.61,.03,0,0),"roughness":.014,"flutter":22.0,
 },
 &"green_frog":{
  "syllables":[[.10,.16,330.0,298.0,241.0],[.37,.12,289.0,263.0,207.0],
   [1.27,.16,318.0,291.0,241.0]],
  "harmonics":Vector4(.48,.37,.13,.05),"roughness":.13,
 },
}
static var synthesized: Dictionary[StringName,AudioStreamWAV] = {}

const CALLS := [
 ["Crickets", &"field_cricket", Vector3(1.62, .21, 2.55), 1.3, 4.6, 8.2, -15.0],
 ["FrogCalls", &"green_frog", Vector3(-2.15, .14, -1.16), 3.4, 9.5, 15.0, -11.0],
 ["Birdsong", preload("res://assets/audio/pond_bird.tres"), Vector3(2.62, 2.35, -.91), .7, 12.0, 18.0, -11.0],
]

var ground_at: Callable
var ambience_bus: StringName
var bird_perches: Array[Transform3D] = []
var birds: Array[Node3D] = []
var dragonflies: Array[Node3D] = []
var habitat_darners: Array[Dictionary] = []
var swimming_turtle: Node3D
var basking_turtle: Node3D
var squirrel: Node3D
var frog_positions := PackedVector3Array()
var time := 0.0
var next_wake := .8
var _wake: MeshInstance3D
var _wake_material: StandardMaterial3D
var _flight_feathers := StandardMaterial3D.new()
var _wing_membrane := ShaderMaterial.new()
var _calls: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _audio_enabled := false
var green_frog_call: AudioStreamPlayer3D
var _darner_perches: Array[Transform3D] = []
var _bird_flight_advance := PackedFloat32Array()
var _darner_flight_advance := PackedFloat32Array()
var _bask_home: Vector3
var _bask_progress := 0.0
var _bask_hold := 0.0
var _swimmer_dive := 0.0
var _swimmer_hold := 0.0


func _ready() -> void:
 _wing_membrane.shader = MEMBRANE
 _rng.seed = 1374
 _audio_enabled = DisplayServer.get_name() != "headless"
 for cue in CALLS:
  var voice := AudioStreamPlayer3D.new()
  voice.name = cue[0]
  if cue[1] is AudioStream:
   voice.stream = cue[1]
  else:
   var key: StringName = cue[1]
   if not synthesized.has(key):synthesized[key] = Voice.synthesize(LOCAL_CALLS[key],hash(key))
   voice.stream = synthesized[key]
  voice.position = cue[2]
  voice.bus = ambience_bus
  voice.unit_size = 3.5
  voice.max_distance = 17.0
  voice.volume_db = cue[6]
  add_child(voice)
  if cue[0]=="FrogCalls":
   green_frog_call = voice
  _calls.append({"voice":voice, "at":cue[3], "interval":Vector2(cue[4], cue[5])})
 for i in bird_perches.size():
  birds.append(_bird("Chickadee%d" % (i + 1)))
 for i in DARNER_REEDS.size():
  _add_darner_reed(i)
  dragonflies.append(_dragonfly("Dragonfly%d" % (i + 1), i==2))
 _bird_flight_advance.resize(birds.size())
 _darner_flight_advance.resize(dragonflies.size())
 swimming_turtle = _turtle("SwimmingTurtle")
 _make_wake()
 basking_turtle = _turtle("BaskingTurtle")
 var bask := BASK_POINT
 _bask_home = Vector3(bask.x, maxf(.035, ground_at.call(bask.x, bask.y)) + .055, bask.y)
 basking_turtle.position = _bask_home
 _face(basking_turtle,-BASK_POINT)
 squirrel = _squirrel()
 _add_forage_acorn()
 _process(0.0)


func _animal(label: String) -> Node3D:
 var root := Node3D.new()
 root.name = label
 add_child(root)
 return root

func add_boreal_perches(perches: Array[Transform3D]) -> void:
 bird_perches = bird_perches.duplicate()
 for i in perches.size():
  birds.append(_bird("BorealChickadee%d" % (i + 1),true))
 bird_perches.append_array(perches)
 _bird_flight_advance.resize(birds.size())
 _update_birds()
 _respect_habitats()


func _wing(parent: Node3D, side: float, hinge: Vector3, outline: PackedVector2Array,
           material: Material) -> Node3D:
 var pivot := _pivot(parent, hinge)
 var surface := Forms.start()
 var bounds := Rect2(outline[0], Vector2.ZERO)
 for point in outline:
  bounds = bounds.expand(point)
 for i in range(1, outline.size() - 1):
  for p in [outline[0], outline[i], outline[i + 1]]:
   var uv: Vector2 = (p-bounds.position)/bounds.size
   surface.set_normal(Vector3.UP)
   surface.set_uv(uv)
   var coverts := Color("#797f7c").lerp(Color("#383e3e"), smoothstep(.43, .86, uv.x))
   var edging := .13 if i%2==0 and p==outline[i+1] and uv.x>.50 else 0.0
   surface.set_color(coverts.lightened(edging))
   surface.add_vertex(Vector3(side*p.x, sin(uv.y*PI)*.006*(1.0-uv.x), p.y))
 var wing := MeshInstance3D.new()
 wing.mesh = surface.commit()
 wing.material_override = material
 wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pivot.add_child(wing)
 return pivot


func _bird(label: String, boreal := false) -> Node3D:
 _flight_feathers.vertex_color_use_as_albedo = true
 _flight_feathers.cull_mode = BaseMaterial3D.CULL_DISABLED
 _flight_feathers.roughness = .81
 var bird := _animal(label)
 _field_tag(bird,"BorealChickadee" if boreal else "Chickadee")
 var slate := Color("#84776c") if boreal else Color("#6f7470")
 var cream := Color("#d0cab9") if boreal else Color("#bfb69d")
 var feathers := Meshes.material(Meshes.FEATHERS)
 var body := Meshes.material(Meshes.FEATHERS) if boreal else feathers
 if boreal:
  body.set_shader_parameter("boreal_flanks",true)
  bird.set_meta("boreal_perch",true)
 Meshes.loft(bird, [
  Vector4(-.079,.008,.010,.016),Vector4(-.058,.004,.029,.031),
  Vector4(-.019,-.004,.042,.043),Vector4(.026,-.001,.040,.032),
  Vector4(.060,.006,.028,.021),Vector4(.089,.010,.010,.009)
 ],slate,cream,body,20)
 var face := Meshes.material(Meshes.FEATHERS,false,1.23)
 face.set_shader_parameter("chickadee_cheeks",true)
 face.set_shader_parameter("boreal_head",boreal)
 var head := _pivot(bird,Vector3(0,.031,-.051))
 Meshes.loft(head, [
  Vector4(-.050,-.005,.005,.007),Vector4(-.038,.000,.019,.022),
  Vector4(-.023,.001,.031,.028),Vector4(.000,.000,.033,.029),
  Vector4(.024,-.004,.021,.022),Vector4(.036,-.017,.008,.009)
 ],Color("#6d5648") if boreal else INK,INK.darkened(.11),face,20)
 _taper(head,[Vector3(0,-.007,-.040),Vector3(0,-.009,-.056),Vector3(0,-.011,-.074)],
  [.011,.007,.001],INK,8)
 Meshes.loft(bird,[
  Vector4(.063,.009,.012,.007),Vector4(.093,.006,.019,.006),
  Vector4(.147,.013,.023,.004),Vector4(.160,.014,.018,.002)
 ],Color("#535c5a"),Color("#75786d"),feathers,14)
 var pivots: Array[Node3D] = []
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#171a1a"),Vector3(side*.028,.008,-.028),Vector3.ONE*.010)
  var foot := _pivot(bird,Vector3(side*.020,-.030,.008))
  var toes := Color("#6c675f")
  _taper(foot,[Vector3.ZERO,Vector3(0,-.020,.005),Vector3(0,-.031,-.004)],
   [.0045,.0035,.0028],toes,7)
  for digit in [-1,0,1]:
   var tip := Vector3(digit*.007,-.035,-.019+.003*absi(digit))
   _taper(foot,[Vector3(0,-.031,-.004),tip+Vector3(0,.002,.004),tip],
    [.0027,.0018,.0009],toes,6)
  _link(foot,toes,Vector3(0,-.031,-.004),Vector3(0,-.035,.011),.0037)
  feet.append(foot)
  var wing := _wing(bird,side,Vector3(side*.029,.020,-.010),PackedVector2Array([
   Vector2(0,-.029),Vector2(.043,-.050),Vector2(.106,-.054),Vector2(.151,-.032),
   Vector2(.161,-.020),Vector2(.154,-.010),Vector2(.150,-.011),Vector2(.150,-.004),
   Vector2(.137,.010),Vector2(.132,.010),Vector2(.129,.017),Vector2(.118,.027),
   Vector2(.111,.025),Vector2(.106,.032),Vector2(.092,.039),Vector2(.083,.038),
   Vector2(.070,.047),Vector2(.047,.042),Vector2(.017,.031)
  ]),_flight_feathers)
  Meshes.loft(wing,[
   Vector4(-.015,.002,.010,.005),Vector4(.014,.004,.029,.009),
   Vector4(.047,.005,.032,.009),Vector4(.080,.003,.027,.007),
   Vector4(.108,.002,.017,.004),Vector4(.122,.001,.003,.002)
  ],Color("#68726e"),Color("#717770"),feathers,14).rotation.y = side*PI*.5
  pivots.append(wing)
 bird.set_meta("wings", pivots)
 bird.set_meta("feet",feet)
 bird.set_meta("head",head)
 return bird

func playable_model(kind: StringName) -> Dictionary:
 var animal: Node3D
 match kind:
  &"Chickadee": animal = _bird("Chickadee")
  &"PaintedTurtle": animal = _turtle("PaintedTurtle")
  &"BankSquirrel": animal = _squirrel()
  &"Dragonfly": animal = _dragonfly("PlayableDarner",false)
 var rig := {"node":animal,"head":animal.get_meta("head"),"tail":animal.get_meta("tail") if animal.has_meta("tail") else null,
  "feet":animal.get_meta("feet",animal.get_meta("legs",[])),"wings":animal.get_meta("wings",[])}
 if animal.has_meta("darner"):rig.darner = animal.get_meta("darner")
 return rig


func _dragonfly(label: String, female: bool) -> Node3D:
 var insect := _animal(label)
 _wing_membrane.shader = MEMBRANE
 _field_tag(insect,"Dragonfly",0.0)
 var green := Color("#62744c")
 var shell := Meshes.material(Meshes.SHELL,false,1.20)
 Meshes.loft(insect,[
  Vector4(-.043,.002,.006,.008),Vector4(-.030,.003,.014,.014),
  Vector4(-.011,.002,.015,.013),Vector4(.008,.001,.010,.009),
  Vector4(.023,0,.006,.008)
 ],green,Color("#818663"),shell,16)
 var abdomen := _pivot(insect,Vector3(0.,-.001,.011))
 Meshes.loft(abdomen,[
  Vector4(.001,.000,.008,.007),Vector4(.024,-.001,.009,.008),
  Vector4(.065,-.002,.007,.006),Vector4(.101,-.002,.006,.005),
  Vector4(.132,-.001,.003,.003),Vector4(.145,.000,.001,.001)
 ],Color("#263e35"),Color("#5b7468"),shell,14)
 var head := _pivot(insect,Vector3(0.,.005,-.046))
 _piece(head,green,Vector3.ZERO,Vector3(.029,.022,.021))
 _piece(head,Color("#aebc83"),Vector3(0.,.007,-.008),Vector3(.013,.010,.007))
 _piece(head,Color("#282b25"),Vector3(0.,.0095,-.010),Vector3(.0074,.0064,.0046))
 var pivots: Array[Node3D] = []
 var legs: Array[Node3D] = []
 var joints: Array[Dictionary] = []
 for side: float in [-1.0,1.0]:
  var eye := _piece(head,Color("#506044"),Vector3(side*.011,.005,-.004),Vector3(.020,.019,.020))
  var glass := (eye.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
  glass.roughness = .33
  glass.metallic_specular = .49
  eye.material_override = glass
  _link(head,INK,Vector3(side*.005,.009,-.007),Vector3(side*.006,.016,-.013),.0011)
  for segment in 7:
   var reduction := 1.0-segment*.096
   var band := Color("#659eaa") if segment<5 else Color("#545c53")
   if female:band = band.lerp(Color("#907156"),.79)
   _piece(abdomen,band,Vector3(side*.0047*reduction,.004,.020+segment*.016),
    Vector3(.0088*reduction,.0078*reduction,.0141))
  for leg in 3:
   var base := Vector3(side*.009,-.004,-.028+leg*.012)
   var hip := _pivot(insect,base)
   var knee_at := Vector3(side*(.017+leg*.003),-.013,-.031+leg*.015)
   var knee := _pivot(hip,knee_at-base)
   var toes := Vector3(side*(.018+leg*.004),-.017,-.036+leg*.018)
   _link(hip,INK,Vector3.ZERO,knee_at-base,.0029)
   _link(knee,INK,Vector3.ZERO,toes-knee_at,.0019)
   var claw := toes-knee_at+Vector3(side*.006,-.010,-.009)
   _link(knee,INK,toes-knee_at,claw,.00125)
   _link(knee,INK,claw,claw+Vector3(-side*.0015,.0012,-.0034),.00075)
   legs.append(hip)
   joints.append({"hip":hip,"knee":knee})
  pivots.append(_wing(insect,side,Vector3(side*.011,.009,-.017),PackedVector2Array([
   Vector2(0,-.007),Vector2(.038,-.015),Vector2(.094,-.024),Vector2(.134,-.024),
   Vector2(.151,-.016),Vector2(.143,-.005),Vector2(.111,.006),Vector2(.047,.007),Vector2(.012,.002)
  ]),_wing_membrane))
  pivots.append(_wing(insect,side,Vector3(side*.012,.007,.002),PackedVector2Array([
   Vector2(0,-.005),Vector2(.052,-.005),Vector2(.111,.009),Vector2(.140,.025),Vector2(.145,.037),
   Vector2(.131,.046),Vector2(.095,.044),Vector2(.044,.022),Vector2(.008,.003)
  ]),_wing_membrane))
 insect.set_meta("wings",pivots)
 insect.set_meta("legs",legs)
 insect.set_meta("head",head)
 insect.set_meta("tail",abdomen)
 var motion := DarnerMotion.new()
 motion.bind(insect,head,abdomen,pivots,joints)
 var voice := InsectSounds.new()
 voice.name = "DarnerWingSound"
 voice.configure(DarnerMotion.SOURCE,hash([label,female]))
 motion.attach_voice(voice)
 insect.set_meta("darner",motion)
 return insect


func _add_darner_reed(index: int) -> void:
 var home: Vector2 = DARNER_REEDS[index]
 var into_pond := Vector3(-home.x,0,-home.y).normalized()
 var root := Vector3(home.x,ground_at.call(home.x,home.y),home.y)
 var bend := Vector3(home.x,.19,home.y)+into_pond*.055
 var grip := Vector3(home.x,.35+.037*(index%3),home.y)+into_pond*.11
 var tip := grip+Vector3.UP*.12+into_pond*.07
 var stem := _animal("DarnerReed%d" % (index+1))
 # The top of the reed leans into the clearing to leave a bare grip below its seed head.
 _taper(stem,[root,root.lerp(bend,.49),bend,grip,tip],
  [.011,.008,.006,.0045,.0017],Color("#7f8453"),8)
 _link(stem,Color("#776240"),tip-Vector3.UP*.013,tip+Vector3.UP*.035,.018)
 for side: float in [-1.0,1.0]:
  var lateral := Vector3.UP.cross(into_pond)*side
  var leaf := root.lerp(bend,.70)+Vector3.UP*.023
  _taper(stem,[leaf,leaf+lateral*.077+Vector3.UP*.052,leaf+lateral*.151+Vector3.UP*.048],
   [.012,.010,.0008],Color("#64864a"),6)
 _darner_perches.append(Transform3D(Basis.looking_at(into_pond),grip))


func add_habitat_darners(grips: Dictionary) -> void:
 for region in [&"woodland_lakeshore",&"ontario_barrier_bay",Landforms.RIDGE_LAKE]:
  var site := _wetland_darner_site(region,grips.get(region,PackedVector3Array()))
  if site.is_empty():continue
  var insect := _dragonfly("HabitatDarner%d" % (habitat_darners.size()+1),region==&"ontario_barrier_bay")
  insect.scale = Vector3.ONE*WETLAND_DARNER_SCALE
  field_animals.back().habitat_id = region
  site.node = insect
  site.clock_offset = habitat_darners.size()*2.18
  habitat_darners.append(site)
 _update_darners()
 _respect_habitats()


func _wetland_darner_site(region: StringName, grips: PackedVector3Array) -> Dictionary:
 for grip in grips:
  for check_direction in 8:
   var direction := Vector2.from_angle(check_direction*TAU/8.0)
   var perch := Transform3D(Basis.looking_at(Vector3(direction.x,0,direction.y)),grip)
   var curve := _darner_curve(perch,WETLAND_DARNER_SCALE,WETLAND_DARNER_REACH)
   var fits := true
   for i in 17:
    var sample := curve[0].bezier_interpolate(curve[1],curve[2],curve[0],i/16.0)
    var point := Vector2(sample.x,sample.z)
    var surface: float = wildlife_habitats.water_at.call(point)
    if wildlife_habitats.region_at(point)!=region or not is_finite(surface) or sample.y<surface+.14:
     fits = false
     break
   if fits:return {"region":region,"perch":perch,"curve":curve}
 return {}


func _turtle(label: String) -> Node3D:
 var turtle := _animal(label)
 _field_tag(turtle,"PaintedTurtle")
 if ImportedTurtle.build_if_available(turtle):
  var skull: Node3D = turtle.get_meta("skull")
  var lens := SphereMesh.new()
  lens.radial_segments = 24
  lens.rings = 14
  for side: float in [-1.0,1.0]:
   var eye := Vector3(.0218*side,-.0006,-.023)
   var frame := Basis.looking_at(Vector3(-side*.82,-.12,.55).normalized(),Vector3.UP)
   # A horizontal dark band crosses the gold iris on both sides of the pupil.
   var iris := _piece(skull,Color("#ccac5a"),eye,Vector3(.011,.0087,.005))
   iris.mesh = lens
   iris.basis = frame*Basis.from_scale(iris.scale)
   var band := _piece(skull,INK,eye+frame.z*.00035,Vector3(.0114,.0021,.005))
   band.mesh = lens
   band.basis = frame*Basis.from_scale(band.scale)
   var pupil := _piece(skull,Color("#121411"),eye+frame.z*.0017,Vector3(.0064,.0059,.0036))
   pupil.mesh = lens
   pupil.basis = frame*Basis.from_scale(pupil.scale)
   _piece(skull,Color("#f6f1db"),eye+frame.z*.00326+Vector3(0,.0012,-.0008),Vector3.ONE*.00095)
  return turtle
 var olive := Color("#292d27")
 var shell := Meshes.material(Meshes.PAINTED_TURTLE)
 Meshes.loft(turtle,[
  Vector4(-.158,.027,.003,.004),Vector4(-.151,.028,.045,.014),Vector4(-.135,.029,.074,.025),
  Vector4(-.112,.031,.099,.036),Vector4(-.083,.032,.116,.044),
  Vector4(-.046,.035,.124,.051),Vector4(-.006,.037,.127,.055),Vector4(.034,.036,.126,.052),
  Vector4(.070,.034,.122,.046),Vector4(.102,.032,.108,.038),
  Vector4(.130,.030,.090,.029),Vector4(.153,.029,.064,.019),
  Vector4(.168,.027,.034,.010),Vector4(.174,.026,.003,.003)
 ],Color("#373831"),Color("#af8650"),shell,56,.50).name="CarapaceAndPlastron"
 var flesh := Meshes.material(Meshes.SCALES,false,1.27)
 flesh.set_shader_parameter("painted_turtle_stripes",true)
 var face := Meshes.material(Meshes.SCALES,false,1.21)
 face.set_shader_parameter("painted_turtle_stripes",true)
 face.set_shader_parameter("painted_turtle_head",true)
 var neck := _pivot(turtle,Vector3(0,.028,TURTLE_NECK_Z))
 neck.name = "CervicalBase"
 Meshes.loft(neck,[
  Vector4(-.091,.018,.016,.013),Vector4(-.073,.014,.018,.014),
  Vector4(-.048,.009,.019,.016),Vector4(-.022,.006,.022,.017),
  Vector4(.005,.006,.025,.017),Vector4(.026,.009,.029,.015),Vector4(.038,.013,.022,.013)
 ],olive,Color("#655d49"),flesh,24)
 var head := _pivot(neck,Vector3(0,.019,-.077))
 head.name = "Skull"
 Meshes.loft(head,[
  Vector4(-.051,-.002,.008,.004),Vector4(-.046,.002,.015,.010),Vector4(-.035,.006,.022,.014),
  Vector4(-.021,.009,.026,.017),Vector4(-.006,.009,.029,.018),Vector4(.010,.007,.027,.015),
  Vector4(.025,.004,.022,.013),Vector4(.042,-.002,.012,.008)
 ],olive,Color("#665d47"),face,32,.80)
 var jaw := _pivot(head,Vector3(0,-.005,.015))
 jaw.name = "Mandible"
 Meshes.loft(jaw,[
  Vector4(-.065,-.001,.006,.002),Vector4(-.056,-.004,.013,.005),
  Vector4(-.043,-.007,.019,.008),Vector4(-.028,-.007,.022,.009),
  Vector4(-.012,-.006,.022,.008),Vector4(.006,-.004,.016,.006),Vector4(.014,-.002,.007,.004)
 ],Color("#3c392c"),Color("#746855"),flesh,26,.82)
 var tail := _pivot(turtle,Vector3(0,.016,.145))
 _taper(tail,[Vector3.ZERO,Vector3(.002,-.007,.025),
  Vector3(.007,-.013,.047),Vector3(.012,-.016,.064)],[.012,.010,.006,.001],olive,8)
 var legs: Array[Node3D] = []
 var paddles: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.023,.014,-.024)
  _piece(head,Color("#544e37"),eye,Vector3(.010,.014,.016))
  _piece(head,Color("#b2a357"),eye+Vector3(side*.004,.000,-.001),Vector3(.006,.010,.012))
  _piece(head,INK,eye+Vector3(side*.006,.000,-.001),Vector3(.004,.007,.0085))
  _piece(head,Color("#ded7b9"),eye+Vector3(side*.0078,.002,-.003),Vector3.ONE*.0017)
  var mark := Color("#201f1a")
  _piece(head,mark,Vector3(side*.008,.003,-.047),Vector3(.004,.003,.002))
  _taper(head,[Vector3(side*.005,-.006,-.049),Vector3(side*.020,-.008,-.036),
   Vector3(side*.026,-.008,-.017),Vector3(side*.026,-.004,-.003)],[.0011,.0010,.0009,.0005],mark,5)
  for z: float in [-.086,.091]:
   var socket := _pivot(turtle,Vector3(side*.067,.019,z))
   socket.name = "%s%s" % ["Left" if side<0.0 else "Right","Hip" if z>0.0 else "Shoulder"]
   socket.set_meta("rest_position",socket.position)
   paddles.append(_turtle_foot(socket,side,z>0.0,olive,flesh))
   legs.append(socket)
 turtle.set_meta("head",neck)
 turtle.set_meta("skull",head)
 turtle.set_meta("jaw",jaw)
 turtle.set_meta("tail",tail)
 turtle.set_meta("legs",legs)
 turtle.set_meta("paddles",paddles)
 turtle.set_meta("neck_rest",neck.position)
 return turtle


func _turtle_foot(socket: Node3D, side: float, hind: bool, olive: Color, skin: ShaderMaterial) -> Node3D:
 var bend := Vector3(side*(.037 if hind else .044),-.012,.025 if hind else .012)
 var distal := Vector3(side*.070,-.023,.023 if hind else -.015)
 var width := 1.26 if hind else 1.14
 var limb := Meshes.loft(socket,[
  Vector4(-.34,0,.015*width,.014),Vector4(.0,0,.020*width,.017),
  Vector4(.31,0,.020*width,.016),Vector4(.66,0,.018*width,.014),
  Vector4(1.0,0,.015*width,.012),Vector4(1.28,0,.014*width,.011),
  Vector4(1.65,0,.012*width,.009),Vector4(2.11,0,.010*width,.007)
 ],olive,Color("#65584a"),skin,20,.81)
 limb.extra_cull_margin = .05
 var labels := ["Femur","Knee","Ankle"] if hind else ["UpperArm","Elbow","Wrist"]
 var palm := Meshes.jointed_limb(socket,limb,bend,distal,PackedStringArray(labels))
 _piece(palm,olive,Vector3(side*.008,0,-.002),Vector3(.034,.015,.043 if hind else .035))
 var digits := Forms.start()
 var previous := Vector3.ZERO
 var spread := .013 if hind else .0095
 for digit in 5:
  var offset := float(digit-2)
  var base := Vector3(side*.008,.001,offset*.006-.002)
  var knuckle := Vector3(side*(.018-.0015*absf(offset)),.001,offset*spread*.68-.005)
  # Uneven toes fan out from the ankle. Webbing stops short of the
  # last knuckle so the individual claws stay visible against the water.
  var length := (.038 if hind else .033)-.0027*offset*offset+.0015*offset
  var tip := Vector3(side*length,-.003,offset*spread-.010)
  var joint := knuckle.lerp(tip,.60)+Vector3.UP*.0017
  Forms.tube(digits,[base,knuckle,joint,tip],[.0052 if hind else .0044,.0044,.0035,.0022],olive.lightened(.055),8)
  var accent := Color("#ad823b") if digit%2==0 else Color("#887043")
  Forms.tube(digits,[knuckle+Vector3.UP*.0043,joint+Vector3.UP*.0033,tip+Vector3.UP*.0021],
   [.00048,.00093,.00037],accent,5)
  var claw := (tip-knuckle).normalized()*(.009 if hind else .011)
  Forms.tube(digits,[tip,tip+claw*.63,tip+claw-Vector3.UP*.003],
   [.0017,.0011,.00028],Color("#9e9071"),6)
  var web := joint.lerp(tip,.41) if hind else knuckle.lerp(joint,.71)
  if digit>0:
   Forms.triangle(digits,Vector3(side*.008,.000,-.003),previous,web,olive.lightened(.08))
  previous = web
 _colored_detail(palm,digits,.68,true)
 return palm


func _make_wake() -> void:
 # Separate decoration from the player ripple budget and splash physics.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 24:
  var a := Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24))
  var b := Vector3(cos((i + 1) * TAU / 24), 0, sin((i + 1) * TAU / 24))
  for v in [a * .13, a * .16, b * .16, a * .13, b * .16, b * .13]:
   surface.set_normal(Vector3.UP)
   surface.add_vertex(v)
 _wake_material = StandardMaterial3D.new()
 _wake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 _wake_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 _wake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 _wake = MeshInstance3D.new()
 _wake.name = "TurtleWake"
 _wake.mesh = surface.commit()
 _wake.material_override = _wake_material
 _wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _wake.hide()
 add_child(_wake)


func _squirrel() -> Node3D:
 var animal := _animal("BankSquirrel")
 _field_tag(animal,"BankSquirrel",.12)
 if Rodent.new().fit(animal,false):
  return animal
 var grizzled := Color("#77746a")
 var pale := Color("#dcd2bd")
 var fur := Meshes.material(Meshes.FUR,false,1.16)
 Meshes.loft(animal,[
  Vector4(-.174,.128,.006,.009),Vector4(-.158,.124,.029,.034),
  Vector4(-.114,.110,.046,.045),Vector4(-.064,.103,.050,.044),
  Vector4(.002,.103,.054,.053),Vector4(.057,.111,.066,.064),
  Vector4(.108,.119,.063,.061),Vector4(.148,.122,.037,.041),Vector4(.174,.131,.007,.013)
 ],grizzled,pale,fur,36)
 var head := _pivot(animal,Vector3(0,.143,-.139))
 Meshes.loft(head,[
  Vector4(-.104,-.012,.009,.006),Vector4(-.094,-.013,.018,.012),Vector4(-.074,-.010,.026,.018),
  Vector4(-.048,.000,.039,.033),Vector4(-.024,.009,.044,.039),Vector4(.003,.011,.045,.040),
  Vector4(.027,.007,.038,.033),Vector4(.051,.002,.009,.013)
 ],Color("#898070"),Color("#cbbd9f"),fur,32)
 _piece(head,Color("#282322"),Vector3(0,-.012,-.104),Vector3(.017,.012,.014))
 var whiskers := Forms.start()
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#8f806f"),Vector3(side*.035,.052,.006),Vector3(.026,.038,.017)).rotation.z=side*-.24
  _piece(head,Color("#73625b"),Vector3(side*.036,.055,-.001),Vector3(.016,.024,.007)).rotation.z=side*-.24
  _piece(head,Color("#b7a890"),Vector3(side*.033,.041,-.004),Vector3(.018,.014,.017))
  var eye := Vector3(side*.038,.014,-.047)
  _piece(head,Color("#b2a389"),eye,Vector3(.014,.018,.020))
  _piece(head,Color("#211b19"),eye+Vector3(side*.006,.001,-.002),Vector3(.007,.013,.015))
  _piece(head,Color("#dfd1b9"),eye+Vector3(side*.009,.004,-.006),Vector3.ONE*.0024)
  for strand in 4:
   var fan := float(strand)-1.5
   var base := Vector3(side*.018,-.012+fan*.002,-.087)
   var tip := Vector3(side*(.058-.005*absf(fan)),-.008+fan*.010,-.105+fan*.012)
   Forms.tube(whiskers,[base,base.lerp(tip,.5),tip],[.00076,.00050,.00013],Color("#bdb2a1"),5)
  feet.append(_rodent_leg(animal,Vector3(side*.044,.090,-.102),.090,false,grizzled,Color("#8a7761")))
  feet.append(_rodent_leg(animal,Vector3(side*.052,.099,.090),.099,true,grizzled,Color("#8e7d66")))
 _colored_detail(head,whiskers)
 var tail := _pivot(animal,Vector3(0,.130,.155))
 tail.rotation.x = -.86
 Meshes.furred_tail(tail,[
  Vector4(-.009,-.002,.009,.009),Vector4(.030,-.010,.019,.017),
  Vector4(.077,-.017,.035,.031),Vector4(.123,-.015,.049,.047),
  Vector4(.176,-.002,.061,.057),Vector4(.224,.023,.065,.060),
  Vector4(.267,.061,.054,.054),Vector4(.305,.104,.039,.043),
  Vector4(.332,.148,.022,.026),Vector4(.345,.177,.008,.012),Vector4(.351,.192,.001,.002)
 ],Color("#656159"),Color("#b1a69a"),Color("#e1d6c7"),.019,920)
 animal.set_meta("head",head)
 animal.set_meta("feet",feet)
 animal.set_meta("tail", tail)
 return animal


func _add_forage_acorn() -> void:
 var stop: Vector2 = SQUIRREL_PATH[SQUIRREL_FORAGE_INDEX]
 var next: Vector2 = SQUIRREL_PATH[SQUIRREL_FORAGE_INDEX+1]
 var point := stop+(next-stop).normalized()*.232
 var acorn := _animal("ShoreAcorn")
 acorn.position = Vector3(point.x,ground_at.call(point.x,point.y)+.012,point.y)
 _face(acorn,next-stop)
 if squirrel.has_meta("rodent"):
  var rig: Rodent = squirrel.get_meta("rodent")
  if wildlife_habitats!=null and wildlife_habitats.terrain_at.is_valid():
   rig.bank_surface = wildlife_habitats.terrain_at
   var surface: Transform3D = rig.bank_surface.call(point)
   acorn.position.y = surface.origin.y+.012
  rig.set_shore_acorn(acorn)
  return
 _piece(acorn,Color("#825237"),Vector3.ZERO,Vector3(.024,.023,.041))
 _piece(acorn,Color("#695339"),Vector3(0,.002,.015),Vector3(.026,.024,.021))
 _link(acorn,Color("#53432a"),Vector3(0,.002,.021),Vector3(.003,.009,.029),.0046)


func _process(delta: float) -> void:
 time += delta
 for call in _calls:
  if time < call.at:
   continue
  if _audio_enabled:
   call.voice.pitch_scale = _rng.randf_range(.94, 1.06)
   call.voice.play()
  call.at = time + _rng.randf_range(call.interval.x, call.interval.y)
 _update_birds(delta)
 _update_darners(delta)
 _update_turtles(delta)
 _update_squirrel()
 _respect_habitats()


func _update_birds(delta: float = 0.0) -> void:
 for i: int in range(birds.size()):
  var bird := birds[i]
  var perch := bird_perches[i]
  var heading := -perch.basis.z
  var perch_yaw := _yaw(Vector2(heading.x,heading.z))
  var rest := perch.origin+Vector3.UP*BIRD_FOOT_HEIGHT
  var boreal := bird.has_meta("boreal_perch")
  var phase := fposmod(time+i*3.21+_bird_flight_advance[i],BIRD_REST+BIRD_FLIGHT)
  if delta>0.0 and phase<BIRD_REST and nearest_frog(to_global(rest),frog_positions,.85).is_finite():
   _bird_flight_advance[i] = fposmod(_bird_flight_advance[i]+BIRD_REST-phase,BIRD_REST+BIRD_FLIGHT)
   phase = BIRD_REST
  var flight := clampf((phase-BIRD_REST)/BIRD_FLIGHT,0.0,1.0)
  var t := smoothstep(0.0,1.0,flight)
  var airborne := smoothstep(.0,.11,flight)*(1.0-smoothstep(.85,1.0,flight))
  var out := rest+heading*2.65+Vector3(-1.20,.92,0)
  var approach := rest-heading*1.67+Vector3(-1.90,.36,0)
  if boreal:
   var side := heading.cross(Vector3.UP).normalized()
   out = rest+heading*1.70+side*.56+Vector3.UP*.64
   approach = rest+heading*.27-side*1.25+Vector3.UP*.25
  bird.position = rest.bezier_interpolate(out,approach,rest,t)
  if boreal and wildlife_habitats!=null:
   var point := Vector2(bird.position.x,bird.position.z)
   var floor: Transform3D = wildlife_habitats.terrain_at.call(point)
   bird.position.y = maxf(bird.position.y,floor.origin.y+.19)
  var course := rest.bezier_derivative(out,approach,rest,t).normalized()
  var flight_yaw := _yaw(Vector2(course.x,course.z))
  bird.rotation.y = lerp_angle(perch_yaw,flight_yaw,airborne)
  bird.rotation.x = clampf(course.y*.68,-.31,.31)*airborne
  bird.rotation.z = (-.19+.10*sin(phase*2.2))*airborne
  var power := .80+.20*sin(phase*5.60)
  var beat := sin(phase*45.0)
  var wings: Array = bird.get_meta("wings")
  var feet: Array = bird.get_meta("feet")
  var head: Node3D = bird.get_meta("head")
  head.rotation.y = (1.0-airborne)*.38*sin(phase*4.3)
  head.rotation.x = (1.0-airborne)*.17*sin(phase*5.9+.6)
  for n: int in range(wings.size()):
   var side := -1.0 if n==0 else 1.0
   wings[n].rotation.y = side*lerpf(-1.37,-.18-.20*(1.0-power)+.12*beat,airborne)
   wings[n].rotation.z = side*lerpf(-.27,.10+.79*beat*power,airborne)
   feet[n].rotation.x = .98*airborne


func _update_darners(delta: float = 0.0) -> void:
 for i: int in range(dragonflies.size()):
  var insect := dragonflies[i]
  var perch := _darner_perches[i]
  var curve := _darner_curve(perch,1.0,1.0)
  var rest := curve[0]
  var phase := fposmod(time+i*1.54+_darner_flight_advance[i],DARNER_REST+DARNER_FLIGHT)
  if delta>0.0 and phase<DARNER_REST and nearest_frog(to_global(rest),frog_positions,.62).is_finite():
   _darner_flight_advance[i] = fposmod(_darner_flight_advance[i]+DARNER_REST-phase,DARNER_REST+DARNER_FLIGHT)
   phase = DARNER_REST
  _pose_darner(insect,perch,curve,phase,delta)
 for site in habitat_darners:
  var phase := fposmod(time+float(site.clock_offset),DARNER_REST+DARNER_FLIGHT)
  if delta>0.0 and phase<DARNER_REST and nearest_frog(to_global(site.curve[0]),frog_positions,.62).is_finite():
   site.clock_offset = fposmod(float(site.clock_offset)+DARNER_REST-phase,DARNER_REST+DARNER_FLIGHT)
   phase = DARNER_REST
  _pose_darner(site.node,site.perch,site.curve,phase,delta)


static func _darner_curve(perch: Transform3D, size: float, reach: float) -> PackedVector3Array:
 var heading := -perch.basis.z
 var lateral := perch.basis.x
 var rest := perch.origin-(heading*.021+Vector3.UP*.034)*size
 var out := rest+(heading*1.53+lateral*.60)*reach+Vector3.UP*.36
 var approach := rest+(heading*1.09-lateral*.72)*reach+Vector3.UP*.27
 return PackedVector3Array([rest,out,approach])


func _pose_darner(insect: Node3D, perch: Transform3D, curve: PackedVector3Array, phase: float, delta: float) -> void:
 var rest := curve[0]
 var heading := -perch.basis.z
 var flight := clampf((phase-DARNER_REST)/DARNER_FLIGHT,0.0,1.0)
 var t := .43*smoothstep(.0,.43,flight)+.57*smoothstep(.59,1.0,flight)
 var hover := smoothstep(.37,.43,flight)*(1.0-smoothstep(.59,.65,flight))
 var airborne := smoothstep(.0,.10,flight)*(1.0-smoothstep(.87,1.0,flight))
 insect.position = rest.bezier_interpolate(curve[1],curve[2],rest,t)+Vector3.UP*(.017*sin(phase*18.0)*hover)
 var course := rest.bezier_derivative(curve[1],curve[2],rest,t).normalized()
 var perch_yaw := _yaw(Vector2(heading.x,heading.z))
 insect.rotation.y = lerp_angle(perch_yaw,_yaw(Vector2(course.x,course.z)),airborne)
 insect.rotation.x = lerpf(1.28,clampf(course.y*.37,-.28,.28),airborne)
 insect.rotation.z = .16*(1.0-hover)*airborne*sin(phase*5.1)
 var driver: DarnerMotion = insect.get_meta("darner")
 var braking := smoothstep(.76,.96,flight)*(1.-smoothstep(.96,1.0,flight))
 var hunt := (flight-.408)*DARNER_FLIGHT
 driver.sample(delta,phase,phase*TAU*DarnerMotion.CADENCE,Vector4(airborne,airborne*(1.-hover),
  insect.rotation.z,braking),hunt,.43*(1.-airborne),0.,true,Vector2.ZERO,_audio_enabled)

func stop_calls() -> void:
 _audio_enabled = false
 for call in _calls:
  call.voice.stop()
 for insect in dragonflies:
  insect.get_meta("darner").wing_voice.stop()
 for site in habitat_darners:
  site.node.get_meta("darner").wing_voice.stop()
 if squirrel and squirrel.has_meta("rodent"):
  squirrel.get_meta("rodent").voice.stop()


func _update_turtles(delta: float = 0.0) -> void:
 var a := time * .34 + .68
 var p := Vector3(.32 + 1.12 * cos(a), -.036 + .012 * sin(time * 3.0), .48 + .68 * sin(a))
 if delta>0.0:
  var watch := nearest_frog(swimming_turtle.global_position,frog_positions,SWIMMER_NOTICE).is_finite()
  _swimmer_hold = 1.35 if watch else maxf(0.0,_swimmer_hold-delta)
  _swimmer_dive = move_toward(_swimmer_dive,1.0 if _swimmer_hold>0.0 else 0.0,
   delta*(2.9 if _swimmer_hold>0.0 else .78))
 p.y -= .28*_swimmer_dive
 swimming_turtle.position = p
 _face(swimming_turtle,Vector2(-1.12*sin(a),.68*cos(a)))
 var cadence := time*5.3+.81*_swimmer_dive
 swimming_turtle.rotation.x = -.21*_swimmer_dive+.025*cos(2.0*cadence)
 swimming_turtle.rotation.z = .037*sin(cadence-.25)
 pose_turtle_strokes(swimming_turtle,cadence,1.0,_swimmer_dive)
 if p.y>-.10 and time>=next_wake:
  _turtle_ripple(p)
 _update_basking_turtle(delta)
 if _wake.visible:
  var progress := clampf(1.0 - (next_wake - time) / 1.25, 0, 1)
  _wake.scale = Vector3.ONE * lerpf(.88, 2.65, progress)
  _wake_material.albedo_color = Color(.63, .76, .71, .27 * (1.0 - progress))

func _turtle_ripple(point: Vector3) -> void:
 _wake.position = Vector3(point.x,.011,point.z)
 _wake.show()
 next_wake = time+1.25


static func pose_turtle_strokes(turtle: Node3D, cadence: float, effort: float, dive: float = 0.0,
                                turn: float = 0.0, bite: float = 0.0, coast: float = 0.0,
                                forward_swim: float = 0.0, backstroke := Vector2.ZERO) -> void:
 var legs: Array = turtle.get_meta("legs")
 var paddles: Array = turtle.get_meta("paddles")
 for index in legs.size():
  var hind := index%2==1
  var right := index>=2
  var side := 1.0 if right else -1.0
  var paddle: Node3D = paddles[index]
  var hinge := paddle.get_parent() as Node3D
  # The opposite forefoot and hindfoot row together. Turn the broad hindfoot
  # across the flow during the power stroke and fold it edgewise to recover.
  var strike := fposmod(cadence/TAU+(.5 if right!=hind else 0.0)+(.07 if hind else 0.0),1.0)
  # The forward turn braces the inside forefoot into the flow while
  # both hindfeet keep rowing (Rivera et al. 2006). Ease into the
  # stronger two-foot brake during a slow pivot.
  var brake := smoothstep(.10,.66,side*turn)*(1.-forward_swim if hind else 1.)
  var power := smoothstep(0.,.85,effort)
  var sweep := 1.0-2.0*smoothstep(0.0,.43,strike)+2.0*smoothstep(.43,1.0,strike)
  var thrust := smoothstep(0.0,.12,strike)*(1.0-smoothstep(.35,.55,strike))
  var recovery := smoothstep(.45,.65,strike)*(1.0-smoothstep(.81,1.0,strike))
  legs[index].position = legs[index].get_meta("rest_position")
  # The wrist starts ahead of the shoulder, the ankle behind the hip.
  # Sweep from these different rest angles. Flex the elbow and knee
  # during recovery to bring the webbing close to the shell.
  var arc := (.12+.80*sweep) if hind else (-.32+.68*sweep)
  var yaw := lerpf(.04,arc,power)
  var bend := ((-.88 if hind else .73)*recovery-.12*thrust)*power
  var roll := (.14*recovery-.23*thrust)*power
  var catch := (.10+(.95 if hind else .78)*thrust)*power
  yaw = lerpf(yaw,-.55 if hind else .31,coast)
  bend = lerpf(bend,.18 if hind else .54,coast)
  var brace_yaw := -.15 if hind else lerpf(-.08,.10,forward_swim)
  yaw = lerpf(yaw,brace_yaw,brake)
  bend = lerpf(bend,.08 if hind else .13,brake)
  roll = lerpf(roll,-.24,brake)
  catch = lerpf(catch,.83 if hind else .68,brake)
  legs[index].rotation = Vector3((.10*recovery-.11*thrust)*power*(1.-brake),side*yaw,side*roll)
  hinge.rotation = Vector3(0,side*bend,side*.15*recovery*power*(1.-brake))
  paddle.rotation = Vector3(-catch,0,side*roll*.48)
  var web_angle := lerpf((.36*thrust-.22*recovery)*power,-.10,coast)
  web_angle = lerpf(web_angle,.24,brake)
  if backstroke.y>0.:
   var reverse_web := _pose_turtle_backstroke(legs[index],hinge,paddle,hind,side,backstroke,turn)
   web_angle = lerpf(web_angle,reverse_web,backstroke.y)
  if hind:ImportedTurtle.pose_hind_web(paddle,web_angle)
 var neck: Node3D = turtle.get_meta("head")
 var skull: Node3D = turtle.get_meta("skull")
 var tail: Node3D = turtle.get_meta("tail")
 var rest: Vector3 = turtle.get_meta("neck_rest")
 ImportedTurtle.fold_neck(turtle,0.)
 neck.position = rest+Vector3(0,0,.018*dive-.009*effort-.015*bite)
 var surface_reach := .46 if rest.y<.035 else .18
 neck.rotation = Vector3((.045+.050*cos(cadence*2.0-.5))*effort+lerpf(surface_reach,.10,dive),-.17*turn,0)
 skull.rotation = Vector3(-.55*neck.rotation.x+.12*bite,0,0)
 var jaw: Node3D = turtle.get_meta("jaw")
 jaw.rotation.x = -.34*bite
 tail.rotation = Vector3(0,.14*sin(cadence-.89)*effort,0)

# Start with a paired forward sweep of the wide hindfeet. Once backing,
# the outside forefoot pulls aft with the inside hindfoot's forward sweep.
# The outside hindfoot then pulls aft to finish the turn (Rivera et al. 2006).
static func _pose_turtle_backstroke(socket: Node3D, hinge: Node3D, palm: Node3D, hind: bool, side: float,
                                   backstroke: Vector2, turn: float) -> float:
 var phase := fposmod(backstroke.x,1.)
 var turning := smoothstep(.38,.74,backstroke.x)*smoothstep(.14,.60,absf(turn))
 # The outside of a backward arc is on the side the head is turning toward.
 var outside := side*turn>0.
 var sweep := smoothstep(.035,.42,phase)-smoothstep(.49,1.,phase)
 var web := smoothstep(.025,.14,phase)*(1.-smoothstep(.37,.54,phase))
 var fold := smoothstep(.49,.65,phase)*(1.-smoothstep(.83,.98,phase))
 var yaw := -.05-lerpf(.22,.54 if outside else .07,turning)*(2.*sweep-1.)
 var bend := .17+.32*fold
 var catch := .13+.34*web
 if hind:
  yaw = -.64+1.40*sweep
  if outside:
   var follow := smoothstep(.44,.73,phase)-smoothstep(.77,1.,phase)
   yaw = lerpf(yaw,.72-1.36*follow,turning)
   web = lerpf(web,sin(PI*smoothstep(.43,.75,phase)),turning)
  bend = -.58*fold-.08*web
  catch = .12+.90*web
 var weight := backstroke.y
 socket.rotation = socket.rotation.lerp(Vector3(.04+.09*fold-.10*web,side*yaw,-side*.15*web),weight)
 hinge.rotation = hinge.rotation.lerp(Vector3(0,side*bend,side*.10*fold),weight)
 palm.rotation = palm.rotation.lerp(Vector3(-catch,0,-side*.12*web),weight)
 return .34*web-.18*fold

# Bring the wrist back toward the midline, keeping the elbow out in the
# gap between the carapace and plastron. Work in shell space so rotating
# the upper arm does not swing the claws back outside the rim.
static func _fold_turtle_foot(socket: Node3D, hinge: Node3D, foot: Node3D,
                              rest: Vector3, side: float, hind: bool, fold: float) -> void:
 var weight := smoothstep(.0 if hind else .16,.89 if hind else 1.,fold)
 var z := 1. if hind else -1.
 var upper := Vector3(side,.03,-z*.37).normalized()
 var lower := Vector3(-side*.86,-.11,z).normalized()
 var elbow := Quaternion(hinge.position.normalized(),upper)
 var wrist := Quaternion(foot.position.normalized(),lower)
 var claw := Quaternion(Vector3.UP,-z*side*1.08)
 var arm := socket.quaternion
 var forearm := arm*hinge.quaternion
 var hand := forearm*foot.quaternion
 socket.position = socket.position.lerp(rest-Vector3(side*.023,-.003,z*.019),weight)
 arm = arm.slerp(elbow,weight)
 forearm = forearm.slerp(wrist,weight)
 socket.quaternion = arm
 hinge.quaternion = arm.inverse()*forearm
 foot.quaternion = forearm.inverse()*hand.slerp(claw,weight)

static func pose_turtle_land(turtle: Node3D, cycle: float, effort: float, direction: Vector2,
                             tuck: float, fold: float, bask: float, feed: float, bite: float,
                             scan: float, relaxed_neck := 0.) -> void:
 var legs: Array = turtle.get_meta("legs")
 var paddles: Array = turtle.get_meta("paddles")
 for index in legs.size():
  var hind := index%2==1
  var side := 1.0 if index>=2 else -1.0
  var foot: Node3D = paddles[index]
  var hinge := foot.get_parent() as Node3D
  var socket: Node3D = legs[index]
  var rest: Vector3 = socket.get_meta("rest_position")
  if hind:ImportedTurtle.pose_hind_web(foot,0.)
  if hind and bask>0.0:
   # Shift the weight onto the shell, then extend one leg ahead of the other.
   var reach := smoothstep(.16 if side<0. else .46,.82 if side<0. else 1.,bask)
   socket.position = socket.position.lerp(rest+Vector3.UP*.008,reach)
   var rear_splay := .96 if side<0. else .82
   socket.quaternion = socket.quaternion.slerp(Quaternion.from_euler(Vector3(0,-side*rear_splay,side*.31)),reach)
   hinge.quaternion = hinge.quaternion.slerp(Quaternion.IDENTITY,reach)
   foot.quaternion = foot.quaternion.slerp(Quaternion.from_euler(Vector3(.34 if side<0. else .28,-side*.18,-side*.16)),reach)
  if fold>0.:
   _fold_turtle_foot(socket,hinge,foot,rest,side,hind,fold)
 var neck: Node3D = turtle.get_meta("head")
 var skull: Node3D = turtle.get_meta("skull")
 var tail: Node3D = turtle.get_meta("tail")
 var rest: Vector3 = turtle.get_meta("neck_rest")
 var imported := turtle.has_node("SkinnedPaintedTurtle")
 var lower := smoothstep(0.,.67,tuck)
 ImportedTurtle.fold_neck(turtle,smoothstep(0.,.47,tuck))
 neck.position = rest+Vector3(0,.010*bask-.011*lower-.004*relaxed_neck,
  .114*tuck-.021*bask-.023*bite+.013*relaxed_neck)
 var stretch := .375 if imported else .53
 neck.rotation = Vector3(stretch*bask-(.254 if imported else .08)*lower-.24*feed+.038*sin(cycle*TAU)*effort,
  .11*direction.x*effort+.29*scan,0)
 neck.rotation.x += .104*absf(scan)-.15*relaxed_neck
 skull.rotation = Vector3(-.025*bask+.25*lower-.15*feed+.16*bite+.055*relaxed_neck,.17*scan,.044*scan)
 var jaw: Node3D = turtle.get_meta("jaw")
 jaw.rotation.x = -.34*bite
 tail.rotation = Vector3(-.38*fold,1.25*fold,.10*sin(cycle*TAU)*effort)

static func turtle_paddle_tips(turtle: Node3D) -> PackedVector3Array:
 var paddles: Array = turtle.get_meta("paddles")
 var tips := PackedVector3Array()
 for index in [1,3]:
  var foot: Node3D = paddles[index]
  tips.append(foot.to_global(Vector3(-.025 if index==1 else .025,0,-.012)))
 return tips


func _update_basking_turtle(delta: float) -> void:
 var before := _bask_progress
 var old_height := basking_turtle.position.y
 if delta>0.0:
  var watch := nearest_frog(to_global(_bask_home),frog_positions,BASK_NOTICE).is_finite()
  watch = watch or nearest_frog(basking_turtle.global_position,frog_positions,BASK_NOTICE).is_finite()
  _bask_hold = BASK_CLEAR_DELAY if watch else maxf(0.0,_bask_hold-delta)
  var hiding := _bask_hold>0.0
  _bask_progress = move_toward(before,1.0 if hiding else 0.0,delta*(1.52 if hiding else .48))
 var inward := -BASK_POINT.normalized()
 var slide := smoothstep(0.0,1.0,_bask_progress)
 var point := BASK_POINT+inward*BASK_DIVE_DISTANCE*slide
 var dip := smoothstep(.14,.84,slide)
 var depth := lerpf(_bask_home.y,-.36,dip)
 basking_turtle.position = Vector3(point.x,maxf(depth,ground_at.call(point.x,point.y)+.027),point.y)
 var returning := _bask_progress<before
 if delta>0.0:
  var face := -inward if returning and _bask_progress>0.0 else inward
  basking_turtle.rotation.y = lerp_angle(basking_turtle.rotation.y,_yaw(face),minf(delta*7.2,1.0))
 var angle := .038+.015*sin(time*1.65)
 var tilt := smoothstep(.04,.22,slide)*(1.0-smoothstep(.76,.98,slide))
 basking_turtle.rotation.x = angle+tilt*(.22 if returning else -.38)
 var moving := 0.0 if is_equal_approx(_bask_progress,before) else smoothstep(.02,.24,slide)
 pose_turtle_strokes(basking_turtle,time*6.7,moving,dip)
 var basking_head: Node3D = basking_turtle.get_meta("head")
 var neck_rest: Vector3 = basking_turtle.get_meta("neck_rest")
 basking_head.rotation.y = .15*sin(time*.79)*(1.0-dip)
 basking_head.rotation.x = lerpf(-.062+.032*sin(time*1.9),.09,dip)
 basking_head.position.z = neck_rest.z+lerpf(-.013,.021,dip)
 if before<_bask_progress and old_height>.0 and basking_turtle.position.y<=.0:
  _turtle_ripple(basking_turtle.position)


# Turn in the pause between consecutive bounds, including the two ends of
# the bank. The route clock makes this continuous even across its wrap.
func _squirrel_turn(rig: Rodent, index: int, forward: int, elapsed: float) -> void:
 var last := SQUIRREL_PATH.size()-1
 var point: Vector2 = SQUIRREL_PATH[index]
 var prior := index-forward
 var following := index+forward
 if index==0 or index==last:
  prior = 1 if index==0 else last-1
  following = prior
 var incoming: Vector2 = point-SQUIRREL_PATH[prior]
 var outgoing: Vector2 = SQUIRREL_PATH[following]-point
 var angle := angle_difference(_yaw(incoming),_yaw(outgoing))
 if index==0 or index==last:
  angle = PI if index==last else -PI
 var progress := smoothstep(-.06,.17,elapsed)
 squirrel.rotation.y = _yaw(incoming)+angle*progress
 rig.turn = sin(PI*progress)*angle/PI


func _update_squirrel() -> void:
 var count := SQUIRREL_PATH.size() - 1
 var route := fposmod(time*.63+.16,2.0*count+SQUIRREL_FORAGE_SPAN)
 var forage_phase := route-SQUIRREL_FORAGE_INDEX
 var stopped := forage_phase>=0.0 and forage_phase<SQUIRREL_FORAGE_SPAN
 var stride := minf(route,SQUIRREL_FORAGE_INDEX) if stopped else route
 if forage_phase>=SQUIRREL_FORAGE_SPAN:
  stride -= SQUIRREL_FORAGE_SPAN
 var segment := int(stride)
 var progress := fposmod(stride, 1.0)
 var reverse := segment >= count
 var from_index := 2 * count - segment if reverse else segment
 var to_index := from_index - 1 if reverse else from_index + 1
 var start: Vector2 = SQUIRREL_PATH[from_index]
 var finish: Vector2 = SQUIRREL_PATH[to_index]
 var moving := smoothstep(.17, .94, progress)
 var p := start.lerp(finish, moving)
 var trot := smoothstep(.16,.29,progress)*(1.0-smoothstep(.84,.96,progress))
 var phase := moving*BOUNDS_PER_SEGMENT
 if squirrel.has_meta("rodent"):
  squirrel.position = Vector3(p.x,ground_at.call(p.x,p.y),p.y)
  var rig: Rodent = squirrel.get_meta("rodent")
  var arriving := progress>.94
  var elapsed := progress-1. if arriving else progress
  if from_index==SQUIRREL_FORAGE_INDEX and not reverse and not arriving:
   elapsed = forage_phase
  _squirrel_turn(rig,to_index if arriving else from_index,-1 if reverse else 1,elapsed)
  rig.cycle_distance = start.distance_to(finish)/BOUNDS_PER_SEGMENT
  var sit := smoothstep(.62,.88,forage_phase)*(1.-smoothstep(1.245,1.43,forage_phase))
  var reach := smoothstep(.07,.41,forage_phase)*(1.-smoothstep(1.43,1.55,forage_phase))
  var pickup := forage_phase>=.62 and forage_phase<1.43
  # Each bite removes part of the nut. Only replenish the bank when
  # the squirrel is back at the far end of its route.
  var portion := 1.-.31*smoothstep(.92,.98,forage_phase)-.31*smoothstep(1.05,1.11,forage_phase)
  portion *= 1.-smoothstep(1.18,1.24,forage_phase)
  rig.pose(time,phase,trot,sit,0.,reach,pickup,portion)
  if _audio_enabled and rig.chewing:
   rig.sound(time)
  return
 get_node("ShoreAcorn").visible = forage_phase<1.24
 var bound := pow(absf(sin(phase*PI)),1.36)
 var rise := .046*bound*trot
 squirrel.position = Vector3(p.x,ground_at.call(p.x,p.y)+rise,p.y)
 _face(squirrel,finish-start)
 squirrel.rotation.x = .11*sin(phase*TAU)*trot
 var feet: Array = squirrel.get_meta("feet")
 _pose_rodent_bounds(feet,phase,trot,rise,.096)
 var head: Node3D = squirrel.get_meta("head")
 var nose_down := smoothstep(.0,.24,forage_phase)*(1.0-smoothstep(.93,SQUIRREL_FORAGE_SPAN,forage_phase))
 head.position.y = .143-.053*nose_down
 var nod := -.16*(1.0-trot)*(.38+.62*sin(time*2.5))+.11*trot*bound
 head.rotation.x = lerpf(nod,-.55+.07*sin(time*10.4),nose_down)
 head.rotation.y = .19*(1.0-trot)*(1.0-.72*nose_down)*sin(time*1.48)
 var tail: Node3D = squirrel.get_meta("tail")
 tail.rotation.x = -.86+.16*nose_down+.16*trot*sin(phase*TAU-.62)
 tail.rotation.z = .083*sin(time*3.7)*(.42+.58*trot)
