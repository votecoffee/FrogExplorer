extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const Wetlands = preload("res://scripts/woodland_wetlands.gd")
const HABITAT := &"sphagnum_bog"
const ADULT := "FourToedSalamander"
const BROODER := "FourToedSalamanderBrooder"
const CLUTCH := "FourToedSalamanderClutch"
const BACK := Color("#76503e")
const BELLY := Color("#e3e0d4")
const FOOT := Color("#634338")
const HOME := Vector2(19.61,-40.59)
const ROUTE := [HOME,Vector2(19.45,-40.60),Vector2(19.20,-40.57),
 Vector2(18.99,-40.57),Vector2(18.84,-40.57),Vector2(18.74,-40.59)]
const BROOD_SEAT := Vector3(-.060,.0155,.041)
const RUN := 13.7
const HIDE := 5.4
const PAUSE := 3.3
const LAP := HIDE+2.0*RUN+PAUSE
const SHELF := Vector2(18.52,-40.105)
const SHELF_ROWS := [
 Vector4(-.169,.111,.037,-.022),Vector4(-.117,.115,.061,.006),
 Vector4(-.043,.100,.070,.031),Vector4(.027,.096,.072,.032),
 Vector4(.066,.080,.065,.027),Vector4(.119,.064,.051,.037)
]
const SHELF_WIDTH_SEGMENTS := 10
const EGGS := 25

var terrain_at: Callable
var water_at: Callable
var bark: Material
var path := Curve2D.new()
var seconds := 7.2
var forager: Dictionary
var brooder: Dictionary
var clutch: Node3D
var egg_sites := PackedVector3Array()

func _ready() -> void:
 _route()
 var anchor: Transform3D = terrain_at.call(HOME)
 _fallen_cover(anchor)
 var shelf_pose := Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(SHELF.x,0,SHELF.y))
 _moss_lip(shelf_pose)
 var pool := shelf_pose*Vector3(0.0,0.0,.084)
 var surface: float = water_at.call(Vector2(pool.x,pool.z))
 if is_finite(surface):
  _nest(shelf_pose,Vector3(pool.x,surface+.022,pool.z))
 forager = _adult(0,.91)
 brooder = _adult(1,1.04)
 var attendant: Node3D = brooder.node
 attendant.position = shelf_pose*BROOD_SEAT
 _face(attendant,Vector2(-.83,.29))
 _process(0.0)

func _route() -> void:
 path.bake_interval = .012
 for index in ROUTE.size():
  var before: Vector2 = ROUTE[maxi(index-1,0)]
  var after: Vector2 = ROUTE[mini(index+1,ROUTE.size()-1)]
  var handle := (after-before)*.16
  path.add_point(ROUTE[index],-handle,handle)

func _fallen_cover(soil: Transform3D) -> void:
 var deadfall := MeshInstance3D.new()
 deadfall.name = "PeatlandDeadfall"
 deadfall.mesh = Deadwood.mesh(.37,.031,.026,13988,.77)
 deadfall.material_override = bark
 deadfall.rotation.x = PI*.5-.105
 deadfall.rotation.y = -.18
 deadfall.position = soil.origin+Vector3(.012,.042,.011)
 add_child(deadfall)
 Deadwood.configure(deadfall,.37,.031,.026,.77,.63)
 deadfall.layers |= Wetlands.REFLECTION_SOURCES
 deadfall.create_trimesh_collision()

func _moss_vertex(row: int, lane: int, underneath: bool) -> Vector3:
 var band: Vector4 = SHELF_ROWS[row]
 var cross := 2.0*float(lane)/SHELF_WIDTH_SEGMENTS-1.0
 var grain := sin(cross*7.2+row*1.26)
 var z := band.x-.012*cross*cross+.0052*sin(cross*8.2+row*.66)
 var height := band.w if underneath else band.z
 height += .004*grain-.009*cross*cross
 return Vector3(cross*band.y+.007*sin(row*.86),height,z)

func _moss_lip(pose: Transform3D) -> void:
 var shelf := Node3D.new()
 shelf.name = "SphagnumNestLip"
 shelf.transform = pose
 add_child(shelf)
 var peat := Forms.start()
 var clay := Color("#403a2b")
 var mat := Color("#5b6534")
 for row in range(1,SHELF_ROWS.size()):
  for lane in SHELF_WIDTH_SEGMENTS:
   var top := [ _moss_vertex(row-1,lane,false),_moss_vertex(row-1,lane+1,false),
    _moss_vertex(row,lane,false),_moss_vertex(row,lane+1,false)]
   var base := [ _moss_vertex(row-1,lane,true),_moss_vertex(row-1,lane+1,true),
    _moss_vertex(row,lane,true),_moss_vertex(row,lane+1,true)]
   var color := mat.lightened(.16*sin(row*3.68+lane*2.91))
   Forms.triangle(peat,top[0],top[1],top[2],color)
   Forms.triangle(peat,top[1],top[3],top[2],color)
   Forms.triangle(peat,base[0],base[2],base[1],clay)
   Forms.triangle(peat,base[1],base[2],base[3],clay.darkened(.15))
   if row==SHELF_ROWS.size()-1:
    Forms.triangle(peat,top[2],top[3],base[2],clay.lerp(mat,.67))
    Forms.triangle(peat,base[2],top[3],base[3],clay.lerp(mat,.35))
   if lane==0:
    Forms.triangle(peat,top[0],top[2],base[0],color)
    Forms.triangle(peat,base[0],top[2],base[2],clay)
   if lane==SHELF_WIDTH_SEGMENTS-1:
    Forms.triangle(peat,top[1],base[1],top[3],color)
    Forms.triangle(peat,base[1],base[3],top[3],clay)
 var bank_mesh := _colored_layer(shelf,"PeatShelf",peat,.94,true)
 bank_mesh.layers |= Wetlands.REFLECTION_SOURCES
 bank_mesh.create_trimesh_collision()
 var moss := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 27831
 _nest_seat(shelf,moss,rng)
 for row in range(1,SHELF_ROWS.size()):
  for column in SHELF_WIDTH_SEGMENTS:
   for shoot in 5:
    var lateral := rng.randf()
    var first := _moss_vertex(row-1,column,false).lerp(_moss_vertex(row-1,column+1,false),lateral)
    var last := _moss_vertex(row,column,false).lerp(_moss_vertex(row,column+1,false),lateral)
    var root := first.lerp(last,rng.randf())-Vector3.UP*.002
    var head := root+Vector3.UP*rng.randf_range(.0065,.017)
    var tone := Color("#657d42").lerp(Color("#957153"),rng.randf_range(.04,.69))
    for arm in 5:
     var ray := Vector3.RIGHT.rotated(Vector3.UP,arm*TAU/5.0+root.x*141.0)
     Forms.leaflet(moss,head,head+ray*rng.randf_range(.0036,.0080)-Vector3.UP*.0028,
      ray.cross(Vector3.UP),.00188,.00084,tone)
     if arm%2==1:
      Forms.leaflet(moss,head-Vector3.UP*.004,head+ray*.006-Vector3.UP*.006,
       ray.cross(Vector3.UP),.00192,.00076,tone.darkened(.22))
 _colored_layer(shelf,"SphagnumCushion",moss,.90,true).layers |= Wetlands.REFLECTION_SOURCES

func _nest_seat(parent: Node3D, moss: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var pad := Forms.start()
 var foundation := Vector3(-.061,.005,.008)
 var shape := Vector3(.036,.010,.111)
 Forms.cluster(pad,foundation,shape,.91,Color("#494a2d"),18,8,.34)
 var shelf := _colored_layer(parent,"BroodSeat",pad,.94,true)
 shelf.layers |= Wetlands.REFLECTION_SOURCES
 var support := StaticBody3D.new()
 support.name = "BroodSeatSupport"
 support.position = BROOD_SEAT-Vector3.UP*.006
 var core := BoxShape3D.new()
 core.size = Vector3(.025,.009,.068)
 var collision := CollisionShape3D.new()
 collision.shape = core
 support.add_child(collision)
 parent.add_child(support)
 for place in 52:
  var theta := place*2.399963
  var distance := sqrt((place+.5)/52.0)*.88
  var root := foundation+Vector3(distance*cos(theta),sqrt(1.0-distance*distance),distance*sin(theta))*shape
  if root.distance_to(BROOD_SEAT)<.014:
   continue
  var head := root+Vector3.UP*rng.randf_range(.0029,.0088)
  for sprig in 5:
   var ray := Vector3.RIGHT.rotated(Vector3.UP,sprig*TAU/5.0+theta)
   Forms.leaflet(moss,head,head+ray*.0048-Vector3.UP*.0014,ray.cross(Vector3.UP),.00127,.00065,
    Color("#6b764a").lightened(rng.randf_range(-.19,.10)))

func _nest(shelf_pose: Transform3D, at: Vector3) -> void:
 clutch = _new_animal(CLUTCH,0)
 field_animals.back().center = .003
 field_animals.back().habitat_id = HABITAT
 clutch.transform = Transform3D(shelf_pose.basis,at)
 var jelly := Forms.start()
 var embryos := Forms.start()
 var strands := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 703195
 for index in EGGS:
  var theta := index*2.399963
  var radius := sqrt((index+.4)/EGGS)*.0209
  var center := Vector3(cos(theta)*radius,rng.randf_range(-.003,.0051),sin(theta)*radius*.61)
  var size := rng.randf_range(.00219,.00310)
  egg_sites.append(clutch.transform*center)
  Forms.cluster(jelly,center,Vector3(1.0,.89,1.04)*size,theta,Color.WHITE,9,6,.20)
  Forms.cluster(embryos,center+Vector3(.00024,-.00020,.00015),Vector3(.61,.56,.64)*size,
   theta,Color("#937954").lerp(Color("#c2b597"),rng.randf_range(.04,.57)),7,5,.21)
  if index%4==0:
   var spot := center+Vector3(.00055,.00103,-.00054)
   Forms.cluster(embryos,spot,Vector3(.00062,.00046,.00063),theta,Color("#785945"),6,3,.21)
   Forms.tube(strands,[center+Vector3.UP*size*.66,center+Vector3(.0014,.0054,-.003),
    center+Vector3(.0019,.009,-.007)],[.00031,.00029,.00017],Color("#625338"),5)
 _colored_layer(clutch,"SphagnumFibres",strands,.84,true)
 _colored_layer(clutch,"Embryos",embryos,.51,false)
 var membranes := _colored_layer(clutch,"EggJelly",jelly,.18,false)
 var surface := membranes.material_override as StandardMaterial3D
 surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 surface.albedo_color = Color(.72,.80,.68,.35)
 surface.metallic_specular = .67

func _colored_layer(parent: Node3D, label: String, surface: SurfaceTool, roughness: float,
 both_faces: bool) -> MeshInstance3D:
 var mesh := MeshInstance3D.new()
 mesh.name = label
 mesh.mesh = Forms.finish(surface)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.vertex_color_is_srgb = true
 material.roughness = roughness
 if both_faces:
  material.cull_mode = BaseMaterial3D.CULL_DISABLED
 mesh.material_override = material
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(mesh)
 return mesh

func _adult(index: int, size: float) -> Dictionary:
 var animal := _new_animal(ADULT if index==0 else BROODER,index)
 field_animals.back().center = .008
 field_animals.back().habitat_id = HABITAT
 var body := _pivot(animal,Vector3.ZERO)
 body.scale = Vector3.ONE*size
 var head_skin := Meshes.material(Meshes.AMPHIBIAN)
 head_skin.set_shader_parameter("four_toed_skin",1)
 var tail_skin := Meshes.material(Meshes.AMPHIBIAN)
 tail_skin.set_shader_parameter("four_toed_skin",2)
 var torso := Meshes.loft(body,[
  Vector4(-.034,.0059,.0004,.0007),Vector4(-.0328,.0061,.0033,.0021),
  Vector4(-.0293,.00665,.0049,.0032),Vector4(-.024,.0070,.00555,.00439),
  Vector4(-.017,.00685,.00445,.00368),Vector4(-.011,.0063,.0040,.00401),
  Vector4(-.005,.00605,.00485,.00416),Vector4(.0035,.00575,.00466,.00396),
  Vector4(.0108,.00572,.00395,.00309),Vector4(.0157,.00552,.00271,.00235)
 ],BACK,BELLY,head_skin,30)
 torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 var tail := _pivot(body,Vector3(0,.00552,.0135))
 Meshes.loft(tail,[
  Vector4(-.0007,0,.00325,.00258),Vector4(.0017,-.00004,.00259,.00218),
  Vector4(.0030,-.00003,.00195,.00198),Vector4(.0056,-.00012,.00286,.00276),
  Vector4(.0105,-.00056,.0028,.0031),Vector4(.018,-.00136,.00226,.00260)
 ],BACK.lightened(.06),BELLY,tail_skin,18)
 var tip := _pivot(tail,Vector3(0,-.00136,.018))
 Meshes.loft(tip,[
  Vector4(-.00042,0,.00226,.00253),Vector4(.006, -.0006,.00195,.00201),
  Vector4(.013,-.0011,.00143,.00140),Vector4(.021,-.0013,.00088,.00089),
  Vector4(.028,-.0016,.00018,.00017)
 ],BACK.lightened(.10),BELLY,tail_skin,16)
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var iris := _piece(body,Color("#574635"),Vector3(side*.00488,.00925,-.026),Vector3(.0026,.00289,.0030))
  var pupil := _piece(body,Color("#171719"),iris.position+Vector3(side*.00066,.00035,-.00013),
   Vector3(.00195,.0024,.00245))
  var lens := pupil.material_override.duplicate() as StandardMaterial3D
  lens.roughness = .17
  pupil.material_override = lens
  var nostril := Vector3(side*.00242,.00719,-.0328)
  _piece(body,Color("#40302a"),nostril,Vector3(.00064,.00040,.00046))
  for rear: bool in [false,true]:
   feet.append(_leg(body,side,rear))
 return {"node":animal,"body":body,"tail":tail,"tip":tip,"feet":feet}

func _leg(parent: Node3D, side: float, rear: bool) -> Node3D:
 var socket := Vector3(side*.0038,.0056,.0103 if rear else -.0171)
 var limb := _pivot(parent,socket)
 var knee := Vector3(side*(.0050 if rear else .00385),-.00336,-.0036 if rear else .0029)
 var palm := knee+Vector3(side*.00275,-.00222,.0044 if rear else -.0037)
 var thigh := Forms.start()
 Forms.tube(thigh,[Vector3.ZERO,Vector3.ZERO.lerp(knee,.48)+Vector3.UP*.00054,knee,palm],
  [.00190,.00157,.00110,.00079],FOOT,8,.88,.14)
 _colored_layer(limb,"Leg",thigh,.58,false)
 var foot := _pivot(limb,palm)
 foot.name = "HindFoot" if rear else "ForeFoot"
 for digit in 4:
  var lateral := (float(digit)-1.5)/1.5
  var toe := _pivot(foot,Vector3(lateral*side*.00058,0.0,0.0))
  toe.name = "Toe_%d"%(digit+1)
  var end := Vector3(side*(.00114+lateral*.00214),-.00016,-.0039+.00156*absf(lateral))
  var flesh := Forms.start()
  Forms.tube(flesh,[Vector3.ZERO,end*.50+Vector3.UP*.00038,end],
   [.00035,.000233,.000112],FOOT.lightened(.12),6,1.0,.03)
  _colored_layer(toe,"Digit",flesh,.61,false)
 return limb

func _process(delta: float) -> void:
 seconds += delta
 var local := fposmod(seconds,LAP)
 var outside := local-HIDE
 var back := outside>RUN+PAUSE
 var walking := clampf(2.0*RUN+PAUSE-outside if back else outside,0.0,RUN)
 var progress := smoothstep(0.0,RUN,walking)
 var distance := progress*path.get_baked_length()
 var site := path.sample_baked(distance)
 var before := path.sample_baked(maxf(0.0,distance-.022))
 var after := path.sample_baked(minf(path.get_baked_length(),distance+.022))
 var turn := smoothstep(RUN+.5,RUN+PAUSE,outside)
 var yaw := _yaw(after-before)+PI*turn
 if outside<0.0:
  yaw = _yaw(after-before)+PI*(1.0-smoothstep(.3,2.2,local))
 var floor: Transform3D = terrain_at.call(site)
 var adult: Node3D = forager.node
 adult.transform = Transform3D(floor.basis*Basis(Vector3.UP,yaw),floor.origin+floor.basis.y*.00078)
 var in_motion := smoothstep(0.0,1.41,walking)*(1.0-smoothstep(RUN-1.3,RUN,walking))
 var stride := distance*TAU/.037
 forager.tail.rotation.y = .35*sin(stride)*in_motion
 forager.tip.rotation.y = .27*sin(stride-1.12)*in_motion
 forager.body.rotation.y = .094*sin(stride+.7)*in_motion
 for limb in forager.feet.size():
  var phase := stride+(PI if limb in [1,2] else 0.0)
  forager.feet[limb].rotation.y = .44*sin(phase)*in_motion
  forager.feet[limb].rotation.z = .22*maxf(0.0,cos(phase))*in_motion*(1.0 if limb>=2 else -1.0)
 brooder.tail.rotation.y = -.62+.092*sin(seconds*.64)
 brooder.tip.rotation.y = -.78+.073*sin(seconds*.59)
 brooder.body.rotation.y = .14+.052*sin(seconds*.71)
 _respect_habitats()
