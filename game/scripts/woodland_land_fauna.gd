extends "res://scripts/woodland_animal_rig.gd"

const Rodent = preload("res://scripts/woodland_rodent.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const ImportedOpossum = preload("res://scripts/woodland_imported_opossum.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const SNAKE_RINGS := 32
const CHIPMUNK_NOTICE := 1.62
const BOLT := .64
const SHELTER := 1.40
const REJOIN := 2.44
var terrain_at: Callable
var dry_at: Callable
var bark_at: Callable
var perch_trees: Array[Dictionary] = []
var opossums: Array[Dictionary] = []
var chipmunks: Array[Dictionary] = []
var snakes: Array[Dictionary] = []
var woodpeckers: Array[Dictionary] = []
var seconds := 0.0
var frog_positions := PackedVector3Array()

func _ready() -> void:
 _opossum(Vector2(-2.0,4.25))
 _opossum(Vector2(31.0,-14.5))
 _chipmunk(Vector2(-2.37,-3.59),PackedVector2Array([Vector2(-3.10,-4.48),Vector2(-1.25,-4.43)]))
 _chipmunk(Vector2(10.17,-1.22),PackedVector2Array([Vector2(9.68,-2.62),Vector2(11.0,-2.44)]))
 _chipmunk(Vector2(34.3,-7.2),PackedVector2Array([Vector2(33.0,-8.02),Vector2(34.92,-5.84)]))
 _chipmunk(Landforms.ridge_site(Vector2(-131.5,-143.9)),PackedVector2Array([Landforms.ridge_site(Vector2(-132.8,-144.3)),Landforms.ridge_site(Vector2(-130.8,-145.6))]))
 _chipmunk_cover()
 _snake(Vector2(0,-4.28))
 _snake(Vector2(32,-20.2))
 for tree in perch_trees:
  _woodpecker(tree)
 _process(0.0)

func _opossum(home: Vector2) -> void:
 var actor := opossum_model(opossums.size())
 actor.merge({"home":home,"phase":opossums.size()*3.6,"alert":0.0,"rest_time":0.0,"look_yaw":0.0})
 opossums.append(actor)

func opossum_model(index: int = 0) -> Dictionary:
 var possum := _new_animal("Opossum",index)
 var imported := ImportedOpossum.build_if_available(possum)
 if not imported.is_empty():
  imported.tongue = _opossum_features(imported.head,imported.jaw)
  for i in imported.paws.size():
   _opossum_digits(imported.paws[i],-1. if i<2 else 1.,i%2==1)
  return imported
 var fur := Color("#5b5957")
 var underfur := Color("#373332")
 var ivory := Color("#ded3c3")
 var body := _pivot(possum,Vector3(0,.151,0))
 var coat := Meshes.material(Meshes.FUR)
 coat.set_shader_parameter("opossum_coat",true)
 var body_rings: Array[Vector4] = [
  Vector4(-.263,.032,.014,.018),Vector4(-.245,.033,.052,.054),
  Vector4(-.215,.031,.076,.074),Vector4(-.173,.032,.088,.084),
  Vector4(-.127,.035,.096,.092),Vector4(-.082,.039,.102,.100),
  Vector4(-.035,.041,.107,.105),Vector4(.013,.044,.111,.112),
  Vector4(.058,.045,.114,.116),Vector4(.104,.043,.114,.115),
  Vector4(.148,.039,.107,.104),Vector4(.187,.032,.090,.085),
  Vector4(.222,.020,.061,.055),Vector4(.250,.014,.029,.031),
  Vector4(.261,.014,.009,.010)
 ]
 var torso := Meshes.loft(body,body_rings,fur,underfur,coat,48)
 var hairs := _opossum_guard_hair(body,body_rings,fur,underfur,index)
 var head := _pivot(body,Vector3(0,.024,-.225))
 head.name = "Skull"
 var face_fur := Meshes.material(Meshes.FUR,false,1.36)
 face_fur.set_shader_parameter("opossum_face",true)
 Meshes.loft(head,[
  Vector4(-.144,-.029,.009,.007),Vector4(-.138,-.028,.020,.010),
  Vector4(-.126,-.023,.028,.016),Vector4(-.112,-.019,.036,.023),
  Vector4(-.094,-.011,.044,.034),Vector4(-.075,-.003,.054,.045),
  Vector4(-.052,.007,.065,.055),Vector4(-.029,.018,.072,.063),
  Vector4(-.004,.024,.074,.065),Vector4(.024,.024,.072,.062),
  Vector4(.051,.019,.064,.054),Vector4(.075,.009,.046,.040),
  Vector4(.103,.006,.019,.022)
 ],ivory,Color("#c8baab"),face_fur,44,.87)
 var jaw := _pivot(head,Vector3(0,-.003,-.018))
 jaw.name = "Mandible"
 Meshes.loft(jaw,[
  Vector4(-.122,-.029,.012,.005),Vector4(-.113,-.029,.023,.008),
  Vector4(-.094,-.029,.031,.010),Vector4(-.071,-.027,.040,.013),
  Vector4(-.040,-.023,.049,.016),Vector4(-.010,-.018,.053,.018),
  Vector4(.020,-.010,.048,.017),Vector4(.046,-.004,.032,.015)
 ],Color("#c2ae9d"),Color("#908276"),Meshes.material(Meshes.FUR,false,1.3),32,.83)
 var mouth := _pivot(jaw,Vector3(0,-.017,0))
 var tongue := _opossum_mouth(mouth)
 var face_detail := SphereMesh.new()
 face_detail.radial_segments = 24
 face_detail.rings = 12
 var nose := _piece(head,Color("#bd8c86"),Vector3(0,-.029,-.146),Vector3(.037,.020,.019))
 nose.mesh = face_detail
 var nose_skin := nose.material_override.duplicate() as StandardMaterial3D
 nose_skin.roughness = .48
 nose.material_override = nose_skin
 var vibrissae := Forms.start()
 var ears: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  ears.append(_opossum_ear(head,side))
  var eye := Vector3(side*.037,.025,-.077)
  var outward := Vector3(side*.73,.26,-.63).normalized()
  var rim := _piece(head,Color("#3e322f"),eye,Vector3(.025,.020,.011))
  var eye_frame := Basis.looking_at(-outward,Vector3.UP)
  rim.basis = eye_frame*Basis.from_scale(rim.scale)
  rim.mesh = face_detail
  var globe := _piece(head,Color("#1b1718"),eye+outward*.002,Vector3(.020,.017,.013))
  globe.basis = eye_frame*Basis.from_scale(globe.scale)
  globe.mesh = face_detail
  var eye_skin := globe.material_override.duplicate() as StandardMaterial3D
  eye_skin.roughness = .17
  globe.material_override = eye_skin
  _piece(head,Color("#765051"),Vector3(side*.009,-.032,-.154),Vector3(.008,.004,.003))
  Forms.tube(vibrissae,[Vector3(side*.015,-.036,-.144),Vector3(side*.023,-.035,-.128),
   Vector3(side*.032,-.033,-.107),Vector3(side*.040,-.027,-.086)],
   [.0012,.0010,.0009,.00035],Color("#735951"),7)
  for whisker in 6:
   var fan := float(whisker)-2.5
   var root := Vector3(side*(.023+.001*fan),-.024+.003*fan,-.132+fan*.004)
   var tip := Vector3(side*(.089-.006*absf(fan)),-.029+fan*.011,-.148+fan*.014)
   var arc := root.lerp(tip,.51)+Vector3.UP*.004
   Forms.tube(vibrissae,[root,arc,tip],[.00044,.00024,.00007],Color("#a59887"),6)
 _colored_detail(head,vibrissae,.83)
 var tail := _pivot(body,Vector3(0,.015,.229))
 tail.name = "TailBase"
 var tail_links := _opossum_tail(tail)
 var limbs := _opossum_feet(body,fur,underfur)
 return {"node":possum,"body":body,"head":head,"jaw":jaw,"tongue":tongue,"tail":tail,"tail_links":tail_links,
  "legs":limbs.legs,"paws":limbs.paws,"ears":ears,"coats":[torso,hairs]}


# Use the same contact and curl solver as the imported opossum. Stations
# roughly 45 mm apart follow the resting arc from the rump to the tip.
func _opossum_tail(tail: Node3D) -> Array[Node3D]:
 var anchors := PackedVector3Array([
  Vector3.ZERO,Vector3(0,-.029,.034),Vector3(0,-.055,.071),Vector3(0,-.077,.110),
  Vector3(0,-.097,.151),Vector3(0,-.112,.193),Vector3(0,-.122,.237),
  Vector3(0,-.127,.281),Vector3(0,-.125,.326),Vector3(0,-.116,.369),Vector3(0,-.103,.412)])
 var surface := Meshes.material(Meshes.SKIN)
 surface.set_shader_parameter("opossum_tail",true)
 var rings: Array[Vector4] = [Vector4(-.62,0,.021,.020)]
 var last := anchors.size()-1
 for station in range(3*last+1):
  var t := float(station)/(3*last)
  var radius := lerpf(.020,.0012,pow(t,1.23))
  rings.append(Vector4(station/3.,0,radius,radius*.95))
 var shape := Meshes.loft(tail,rings,Color("#a78279"),Color("#c29c8d"),surface,18)
 shape.extra_cull_margin = .46
 var bones := Skeleton3D.new()
 tail.add_child(bones)
 bones.add_bone("TailBase")
 var links: Array[Node3D] = []
 var parent := tail
 for index in range(1,last+1):
  var link := Meshes.LimbJoint.new()
  link.name = "Caudal%d"%index
  parent.add_child(link)
  link.position = anchors[index]-anchors[index-1]
  bones.add_bone(link.name)
  bones.set_bone_parent(index,index-1)
  bones.set_bone_rest(index,link.transform)
  link.bind_joint(bones,index)
  links.append(link)
  parent = link
 bones.reset_bone_poses()
 Meshes.skin_limb(shape,anchors,0)
 shape.skeleton = shape.get_path_to(bones)
 shape.skin = bones.create_skin_from_rest_transforms()
 return links

func _opossum_features(head: Node3D, jaw: Node3D) -> MeshInstance3D:
 # The supplied muzzle and chin form one continuous mesh. A separate chin
 # lets the animal expose a dark mouth and teeth without moving its nose.
 var chin := Meshes.loft(jaw,[
  Vector4(-.118,-.009,.006,.004),Vector4(-.108,-.010,.014,.008),
  Vector4(-.081,-.011,.025,.012),Vector4(-.054,-.010,.033,.014),
  Vector4(-.023,-.007,.039,.016),Vector4(.008,-.006,.040,.013),
  Vector4(.030,-.002,.027,.010)
 ],Color("#b3a99e"),Color("#a69c92"),null,28)
 var chin_skin := StandardMaterial3D.new()
 chin_skin.albedo_color = Color("#89786e")
 chin_skin.roughness = .91
 chin.material_override = chin_skin
 chin.scale.x = .68
 chin.scale.y = .82
 var tongue := _opossum_mouth(jaw)
 var whiskers := Forms.start()
 var sphere := SphereMesh.new()
 sphere.radial_segments = 22
 sphere.rings = 12
 for side: float in [-1.0,1.0]:
  var eye := Vector3(.024*side-.001,-.022,-.100)
  var outward := Vector3(side*.81,.18,-.56).normalized()
  var globe := _piece(head,Color("#191512"),eye,Vector3(.019,.019,.013))
  globe.basis = Basis.looking_at(-outward,Vector3.UP)*Basis.from_scale(globe.scale)
  globe.mesh = sphere
  var iris := globe.material_override.duplicate() as StandardMaterial3D
  iris.roughness = .16
  globe.material_override = iris
  _piece(head,Color("#e8e4d6"),eye+.007*outward+Vector3(0,.003,-.001),Vector3.ONE*.0025)
  _piece(head,Color("#714b4d"),Vector3(side*.005,-.069,-.163),Vector3(.006,.004,.004))
  for i in 7:
   var fan := float(i)-3.0
   var base := Vector3(side*.014,-.062+.002*fan,-.137+fan*.003)
   var tip := Vector3(side*(.090-.004*absf(fan)),-.068+fan*.013,-.129+fan*.016)
   Forms.tube(whiskers,[base,base.lerp(tip,.54)+Vector3.UP*.006,tip],
    [.00058,.00038,.00008],Color("#d4c8b5"),5)
 _colored_detail(head,whiskers,.70,true)
 return tongue

func _opossum_mouth(jaw: Node3D) -> MeshInstance3D:
 var mouth := Forms.start()
 _piece(jaw,Color("#793f41"),Vector3(0,.001,-.060),Vector3(.036,.008,.092))
 for side: float in [-1.0,1.0]:
  Forms.tube(mouth,[Vector3(side*.008,0,-.107),Vector3(side*.015,.002,-.083),
   Vector3(side*.020,.003,-.054),Vector3(side*.024,.003,-.019)],
   [.0014,.0022,.0027,.0020],Color("#49302f"),7)
  for i in 4:
   var base := Vector3(side*(.010+.0026*i),0,-.099+.014*i)
   Forms.tube(mouth,[base,base+Vector3.UP*(.012 if i==0 else .005)],
    [.0029,.00038],Color("#d6c7a8"),7)
 _colored_detail(jaw,mouth,.56)
 var oral_tissue := StandardMaterial3D.new()
 oral_tissue.vertex_color_use_as_albedo = true
 oral_tissue.roughness = .52
 var tongue := Meshes.loft(jaw,[
  Vector4(-.042,-.006,.0008,.0007),Vector4(-.038,-.005,.006,.0017),
  Vector4(-.030,-.002,.0085,.0025),Vector4(-.016,0,.010,.0036),
  Vector4(0,.001,.010,.0038),Vector4(.013,0,.009,.0035)
 ],Color("#ba797b"),Color("#85474f"),oral_tissue,18)
 tongue.name = "Tongue"
 tongue.hide()
 return tongue

func _opossum_guard_hair(parent: Node3D, rows: Array[Vector4], fur: Color, underfur: Color,
                        index: int, leg: bool = false) -> MeshInstance3D:
 var mesh := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 7781+index
 # The limb loft has one unit between joints. Place hairs in meters, then return them to that space for skinning.
 var station_length := .065 if leg else 1.0
 var around_count := 28 if leg else 56
 var fur_depth := 2.68 if leg else 2.56
 var stretch := Vector3(1,1,station_length)
 # Jitter a grid to cover the coat without leaving smooth patches between rings.
 for section in range(rows.size()-1):
  var front := rows[section]
  var back := rows[section+1]
  var span := (back.x-front.x)*station_length
  var slope := (back-front)/span
  var strips := maxi(1,roundi(span/(.005 if leg else .0065)))
  for strip in strips:
   for strand in around_count:
    var row := front.lerp(back,(strip+rng.randf())/strips)
    var theta := lerpf(-fur_depth,fur_depth,(strand+rng.randf())/around_count)
    var radial := Vector3(sin(theta),cos(theta),0)
    var around := Vector3(radial.y,-radial.x,0)
    var nx := radial.x*row.w
    var ny := radial.y*row.z
    var outward := Vector3(nx,ny,-nx*radial.x*slope.z-ny*(slope.y+radial.y*slope.w)).normalized()
    var root := Vector3(row.z*radial.x,row.y+row.w*radial.y,row.x*station_length)-outward*.0012
    var fall := signf(theta)*smoothstep(.14,1.80,absf(theta))
    var drape := fall*(.31 if leg else 1.29)+rng.randf_range(-.39,.39)
    var flow := (Vector3.BACK+around*drape).slide(outward).normalized()
    var across := flow.cross(outward).normalized()
    var length_scale := (1.0-smoothstep(.35,1.94,row.x))*.6+.14 if leg else smoothstep(.012,.102,row.z)
    var length := rng.randf_range(.008,.028)*length_scale
    var width := length*rng.randf_range(.080,.149)
    var crest := root+flow*length*.36+outward*length*.18
    var tip := root+flow*length+outward*length*rng.randf_range(.18,.38)
    var shade := smoothstep(.06,1.71,row.x) if leg else 1.0-smoothstep(-.58,.23,radial.y)
    var base := fur.lerp(underfur,shade).darkened(rng.randf_range(.02,.26))
    var silver := Color("#a29c91").lerp(underfur.lightened(.12),shade)
    var glint := base.lerp(silver,rng.randf_range(.32,.84))
    var points := PackedVector3Array([root,crest-across*width-outward*width,crest,
     crest+across*width-outward*width,tip+across*width*rng.randf_range(-.67,.67)])
    var normals := PackedVector3Array([outward,(outward-across*.53).normalized(),outward,
     (outward+across*.53).normalized(),outward])
    var colors := PackedColorArray([base,base,glint,base.lightened(.07),glint])
    for sample: int in [0,1,2,1,4,2,0,2,3,2,4,3]:
     mesh.set_normal(normals[sample]*stretch)
     mesh.set_color(colors[sample])
     mesh.add_vertex(points[sample]/stretch)
 var hairs := MeshInstance3D.new()
 hairs.name = "GuardHairs"
 mesh.index()
 hairs.mesh = mesh.commit()
 var coat := StandardMaterial3D.new()
 coat.vertex_color_use_as_albedo = true
 coat.cull_mode = BaseMaterial3D.CULL_DISABLED
 coat.roughness = .93
 hairs.material_override = coat
 hairs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hairs.extra_cull_margin = .10 if leg else 0.0
 parent.add_child(hairs)
 return hairs


func _opossum_ear(head: Node3D, side: float) -> Node3D:
 var ear := _pivot(head,Vector3(side*.067,.073,-.003))
 ear.name = "LeftPinna" if side<0.0 else "RightPinna"
 ear.rotation = Vector3(.15,side*-.52,side*-.31)
 # The outer rim curls forward around a dark recessed cup.
 var rings := [Vector3(0,0,.011),Vector3(.024,.035,.008),Vector3(.028,.037,-.001),
  Vector3(.025,.033,-.008),Vector3(.020,.027,-.006),Vector3(.011,.019,.004),Vector3(0,0,.007)]
 var shades := [Color("#242223"),Color("#302b2b"),Color("#4b403d"),Color("#6d5e56"),
  Color("#332b2e"),Color("#3a2e30"),Color("#291f21")]
 var rim_normals := [Vector2(0,1),Vector2(.51,.86),Vector2(1,.06),Vector2(.63,-.78),
  Vector2(-.35,-.94),Vector2(-.51,-.86),Vector2(0,-1)]
 var mesh := Forms.start()
 for layer in rings.size()-1:
  for slice in 24:
   for sample: Vector2i in [Vector2i(layer,slice),Vector2i(layer,slice+1),Vector2i(layer+1,slice),
    Vector2i(layer,slice+1),Vector2i(layer+1,slice+1),Vector2i(layer+1,slice)]:
    var ring: Vector3 = rings[sample.x]
    var around := float(sample.y)*TAU/24.0
    var radial := Vector2(cos(around),sin(around))
    var edge := 1.0+.032*sin(around*3.0)+.026*cos(around*5.0)
    var depth := ring.z+(.003*radial.y-.003*radial.x*side)*ring.y/.037
    var normal: Vector2 = rim_normals[sample.x]
    mesh.set_normal(Vector3(radial.x*normal.x,radial.y*normal.x*.82,normal.y).normalized())
    var tone: Color = shades[sample.x]
    tone = tone.lerp(Color("#89605a"),maxf(-radial.y,0.0)*.35) if sample.x>=4 else tone
    mesh.set_color(tone)
    mesh.add_vertex(Vector3(radial.x*ring.x*(.86+.14*radial.y)*edge,radial.y*ring.y*edge,depth))
 var cup := MeshInstance3D.new()
 mesh.index()
 cup.mesh = mesh.commit()
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .76
 cup.material_override = skin
 cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ear.add_child(cup)
 return ear


func _opossum_digits(palm: Node3D, side: float, hind: bool) -> void:
 var pink := Color("#764f48")
 var nail := Color("#57493d")
 var fan := _pivot(palm,Vector3(0,-.013,-.019))
 fan.name = "Digits"
 # Flex the tips about the knuckle line without rotating the whole palm.
 # The opposing hind toe has its own axis and never carries a claw.
 var knuckles := _pivot(fan,Vector3(0,-.001,-.012))
 knuckles.name = "Knuckles"
 var digits := Forms.start()
 var tips := Forms.start()
 # The palm overlaps the wrist through flexion. Round the metacarpal
 # pad into the base of the toes so the fan stays attached when curled.
 Forms.tube(digits,[Vector3(0,.008,.020),Vector3(0,.004,.011),Vector3.ZERO,Vector3(0,-.001,-.006)],
  [.010,.015,.018,.013],Color("#643e39"),14,.54)
 for digit in (4 if hind else 5):
  var offset := float(digit)-(1.5 if hind else 2.)
  var base := Vector3(offset*.007,0,0)
  var spread := offset*.0065
  var knuckle := base+Vector3(.53*spread,-.001,-.012)
  var tip := base+Vector3(spread,-.004,(-.031 if hind else -.027)+.004*absf(offset))
  var pad := tip.lerp(knuckle,.24)+Vector3.UP*.0014
  var skin := pink.lightened(.028*absf(offset))
  Forms.tube(digits,[base,knuckle,knuckle+Vector3.FORWARD*.0035],
   [.0047,.0043,.0012],skin,10,.91)
  knuckle -= knuckles.position
  pad -= knuckles.position
  tip -= knuckles.position
  Forms.tube(tips,[knuckle+Vector3.BACK*.0035,knuckle,pad,tip,tip+Vector3(0,-.001,-.0015)],
   [.0012,.0043,.0036,.0032,.0017],skin,10,.91)
  Forms.tube(tips,[tip,tip+Vector3(0,0,-.003),tip+Vector3(0,-.002,-.005),tip+Vector3(0,-.004,-.0056)],
   [.0019,.0016,.00095,.00032],nail,8)
 _colored_detail(fan,digits,.8)
 _colored_detail(knuckles,tips,.8)
 if hind:
  # The opposable toe hinges at the base and between its two phalanges.
  var thumb := _pivot(palm,Vector3(-side*.012,-.010,-.008))
  thumb.name = "Hallux"
  var tip := _pivot(thumb,Vector3(-side*.017,-.005,.001))
  tip.name = "Distal"
  var pad := Forms.start()
  Forms.tube(pad,[Vector3.ZERO,Vector3(-side*.011,-.004,.002),tip.position,
   tip.position+Vector3(-side*.003,-.001,-.001)],[.0063,.0055,.0048,.0025],pink,10)
  _colored_detail(thumb,pad,.82)
  var last := Forms.start()
  Forms.tube(last,[Vector3(side*.003,0,0),Vector3.ZERO,Vector3(-side*.007,-.001,-.002),
   Vector3(-side*.013,-.003,-.006),Vector3(-side*.015,-.003,-.009)],
   [.0025,.0047,.0044,.0036,.0015],pink.lightened(.035),10)
  _colored_detail(tip,last,.82)
  _pivot(tip,Vector3(-side*.013,-.006,-.006)).name = "Pad"

func _opossum_feet(body: Node3D, fur: Color, dark: Color) -> Dictionary:
 var legs: Array[Node3D] = []
 var paws: Array[Node3D] = []
 var short_fur := Meshes.material(Meshes.FUR,false,1.30)
 short_fur.set_shader_parameter("opossum_leg",true)
 var paw_fur := Meshes.material(Meshes.FUR,false,1.53)
 for side: float in [-1.0,1.0]:
  for z: float in [-.141,.131]:
   var hind := z>0.0
   var socket := _pivot(body,Vector3(side*(.084 if hind else .076),0,z))
   socket.name = "%s%s" % ["Left" if side<0.0 else "Right","Hip" if hind else "Shoulder"]
   socket.set_meta("rest_position",socket.position)
   var bend := Vector3(side*.014,-.056,-.025 if hind else .019)
   var distal := Vector3(side*.022,-.126,.014 if hind else -.007)
   var width := 1.16 if hind else 1.0
   var leg_rings: Array[Vector4] = [
    Vector4(-.56,0,.024*width,.023),Vector4(-.10,.004,.036*width,.038),
    Vector4(.38,.004,.035*width,.037),Vector4(.77,.003,.031*width,.030),
    Vector4(1.12,0,.024*width,.026),Vector4(1.46,0,.020*width,.021),
    Vector4(1.79,0,.016*width,.017),Vector4(2.02,0,.015*width,.015)
   ]
   var limb := Meshes.loft(socket,leg_rings,fur,fur.lerp(dark,.68),short_fur,28)
   limb.extra_cull_margin = .10
   var labels := ["Femur","Stifle","Ankle"] if hind else ["UpperArm","Elbow","Wrist"]
   var palm := Meshes.jointed_limb(socket,limb,bend,distal,PackedStringArray(labels))
   var fringe := _opossum_guard_hair(socket,leg_rings,fur,Color("#272324"),legs.size(),true)
   Meshes.skin_limb(fringe,PackedVector3Array([Vector3.ZERO,bend,distal]),0)
   fringe.skeleton = limb.skeleton
   fringe.skin = limb.skin
   Meshes.loft(palm,[
    Vector4(-.038,-.013,.009,.005),Vector4(-.028,-.010,.021,.011),
    Vector4(-.012,-.006,.021,.014),Vector4(.005,-.001,.018,.018),Vector4(.015,.001,.011,.011)
   ],Color("#302a2a"),Color("#5a4946"),paw_fur,24,.78)
   _opossum_digits(palm,side,hind)
   legs.append(socket)
   paws.append(palm)
 return {"legs":legs,"paws":paws}


func _chipmunk(home: Vector2, shelters: PackedVector2Array) -> void:
 var actor := chipmunk_model(chipmunks.size())
 actor.merge({"home":home,"phase":chipmunks.size()*2.4,"shelters":shelters,
  "cover_clock":-1.0,"cover_from":home,"cover_to":home})
 chipmunks.append(actor)

func chipmunk_model(index: int = 0) -> Dictionary:
 var chipmunk := _new_animal("Chipmunk",index)
 var rig := Rodent.new()
 if rig.fit(chipmunk,true):
  return {"node":chipmunk,"rodent":rig,"body":rig.chest,"head":rig.head,"tail":rig.tail,"legs":rig.feet,
   "sit":0.0}
 var russet := Color("#82634b")
 var underfur := Color("#dbccb2")
 var body := _pivot(chipmunk,Vector3(0,.085,0))
 Meshes.loft(body,[
  Vector4(-.129,.045,.005,.008),Vector4(-.110,.039,.025,.029),
  Vector4(-.077,.023,.038,.043),Vector4(-.040,.022,.043,.051),
  Vector4(.013,.027,.049,.057),Vector4(.054,.034,.054,.059),
  Vector4(.086,.039,.050,.050),Vector4(.115,.042,.039,.037),
  Vector4(.139,.045,.023,.022),Vector4(.153,.046,.005,.007)
 ],russet,underfur,Meshes.material(Meshes.FUR,true,1.15),36)
 var head := _pivot(body,Vector3(0,.052,-.089))
 var cheek := Meshes.material(Meshes.FUR,false,1.26)
 cheek.set_shader_parameter("chipmunk_face",true)
 Meshes.loft(head,[
  Vector4(-.100,.009,.005,.004),Vector4(-.090,.007,.016,.011),
  Vector4(-.070,.013,.028,.020),Vector4(-.047,.022,.038,.029),
  Vector4(-.021,.029,.042,.036),Vector4(.008,.028,.041,.038),
  Vector4(.034,.025,.033,.030),Vector4(.055,.019,.013,.014)
 ],Color("#806047"),underfur,cheek,32)
 _piece(head,Color("#342826"),Vector3(0,.008,-.098),Vector3(.014,.010,.011))
 var whiskers := Forms.start()
 var legs: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#91765c"),Vector3(side*.030,.060,.008),Vector3(.025,.032,.016)).rotation.z=side*-.23
  _piece(head,Color("#7a594a"),Vector3(side*.031,.062,.001),Vector3(.016,.021,.008)).rotation.z=side*-.23
  var eye := Vector3(side*.036,.034,-.039)
  _piece(head,Color("#ba9c77"),eye,Vector3(.010,.014,.016))
  _piece(head,Color("#211b18"),eye+Vector3(side*.005,0,-.001),Vector3(.006,.012,.013))
  _piece(head,Color("#ddc8a7"),eye+Vector3(side*.008,.003,-.005),Vector3.ONE*.0021)
  for strand in 4:
   var fan := float(strand)-1.5
   var base := Vector3(side*.017,.006+.0017*fan,-.081)
   var tip := Vector3(side*(.052-.005*absf(fan)),.009+.010*fan,-.099+.013*fan)
   Forms.tube(whiskers,[base,base.lerp(tip,.54),tip],[.00066,.00039,.00013],Color("#bbaa8b"),5)
  legs.append(_rodent_leg(body,Vector3(side*.032,-.010,-.058),.075,false,russet,Color("#a98d71")))
  legs.append(_rodent_leg(body,Vector3(side*.034,-.001,.067),.084,true,russet,Color("#b09070")))
 _colored_detail(head,whiskers)
 var tail := _pivot(body,Vector3(0,.069,.108))
 Meshes.furred_tail(tail,[
  Vector4(-.009,-.005,.005,.006),Vector4(.025,-.001,.010,.009),
  Vector4(.061,.009,.014,.011),Vector4(.100,.020,.015,.012),
  Vector4(.136,.030,.012,.010),Vector4(.165,.039,.007,.006),
  Vector4(.192,.046,.001,.001)
 ],Color("#534638"),Color("#9d744e"),Color("#b79b75"),.012,250)
 return {"node":chipmunk,"body":body,"head":head,"tail":tail,"legs":legs}

func _chipmunk_cover() -> void:
 var plants := MultiMesh.new()
 plants.transform_format = MultiMesh.TRANSFORM_3D
 plants.mesh = Plants.mesh_for(Plants.BLUEBERRY,Plants.material())
 plants.instance_count = chipmunks.size()*2
 for i in chipmunks.size():
  var shelter: PackedVector2Array = chipmunks[i].shelters
  for j in shelter.size():
   var pose: Transform3D = terrain_at.call(shelter[j])
   pose.basis = (pose.basis*Basis(Vector3.UP,(i*2+j)*1.81)).scaled_local(Vector3.ONE*1.12)
   plants.set_instance_transform(i*2+j,pose)
 var brush := MultiMeshInstance3D.new()
 brush.name = "ChipmunkBrush"
 brush.multimesh = plants
 brush.extra_cull_margin = .18
 brush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(brush)

func _snake(home: Vector2) -> void:
 var actor := snake_model(snakes.size())
 actor.merge({"home":home,"phase":snakes.size()*2.9,"retreat":Vector2.ZERO,"extra_time":0.0})
 snakes.append(actor)

func snake_model(index: int = 0) -> Dictionary:
 var snake := _new_animal("BlackRatSnake",index)
 var scales := Color("#303537")
 var belly := Color("#8b8880")
 var skeleton := Meshes.snake_body(snake,SNAKE_RINGS,scales,belly)
 var head := _pivot(snake,Vector3.ZERO)
 Meshes.loft(head,[
  Vector4(-.082,-.003,.003,.004), Vector4(-.075,-.002,.011,.008), Vector4(-.059,.004,.019,.012),
  Vector4(-.038,.007,.027,.017), Vector4(-.017,.009,.030,.019), Vector4(.012,.003,.026,.018),
  Vector4(.037,.0,.020,.013)
 ],scales,belly,Meshes.material(Meshes.SCALES,false,.57))
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#6e5c44"),Vector3(side*.022,.017,-.042),Vector3(.012,.014,.016))
  _piece(head,Color("#15171a"),Vector3(side*.026,.018,-.044),Vector3(.008,.010,.010))
  _piece(head,Color("#14191c"),Vector3(side*.013,.006,-.070),Vector3.ONE*.004)
 var tongue := _pivot(head,Vector3(0,.001,-.070))
 var tongue_color := Color("#a84954")
 _link(tongue,tongue_color,Vector3.ZERO,Vector3(0,0,-.025),.003)
 for side: float in [-1.0,1.0]:
  _link(tongue,tongue_color,Vector3(0,0,-.021),Vector3(side*.005,0,-.037),.002)
 return {"node":snake,"head":head,"tongue":tongue,"spine":skeleton}

func _woodpecker(tree: Dictionary) -> void:
 var actor := woodpecker_model(woodpeckers.size())
 actor.merge({"tree":tree,"angle":2.39 if woodpeckers.is_empty() else .58,"phase":woodpeckers.size()*2.2})
 woodpeckers.append(actor)

func woodpecker_model(index: int = 0) -> Dictionary:
 var bird := _new_animal("Woodpecker",index)
 var black := Color("#272c32")
 var white := Color("#e0dbce")
 var plume := Meshes.material(Meshes.FEATHERS)
 var body := Meshes.loft(bird,[
  Vector4(-.069,.001,.009,.012),Vector4(-.049,.002,.024,.029),
  Vector4(-.023,-.002,.039,.040),Vector4(.007,-.004,.041,.038),
  Vector4(.037,-.005,.030,.027),Vector4(.063,-.005,.016,.012),
  Vector4(.091,-.012,.018,.004),Vector4(.132,-.014,.009,.002)
 ],black,white,plume)
 body.position = Vector3(0,.097,.044)
 body.rotation.x = 1.32
 var wings: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var wing := Meshes.loft(bird,[
   Vector4(-.038,-.005,.005,.005),Vector4(-.025,-.002,.020,.012),
   Vector4(.000,.001,.022,.014),Vector4(.028,.002,.015,.010),Vector4(.052,.001,.003,.002)
  ],Color("#293038"),black,plume,16)
  wing.position = Vector3(side*.025,.101,.063)
  wing.rotation = Vector3(1.48,0,side*.31)
  wings.append(wing)
  for spot: int in 5:
   var y := .133-.015*spot
   _link(bird,white,Vector3(side*(.031-.002*spot),y,.074),
    Vector3(side*(.039-.002*spot),y-.002,.077),.0055)
  _link(bird,Color("#5d5853"),Vector3(side*.022,.051,.021),Vector3(side*.031,.032,-.032),.007)
  for claw: int in [-1,0,1]:
   _link(bird,Color("#68635a"),Vector3(side*.031,.032,-.031),
    Vector3(side*.030+claw*.009,.018+.008*absi(claw),-.049),.003)
 var head := _pivot(bird,Vector3(0,.155,.039))
 Meshes.loft(head,[
  Vector4(-.050,.014,.007,.008),Vector4(-.037,.018,.019,.021),
  Vector4(-.019,.024,.028,.027),Vector4(.006,.024,.026,.026),
  Vector4(.023,.023,.015,.017),Vector4(.035,.021,.001,.002)
 ],black,Color("#c4bdb0"),plume,18)
 _piece(head,Color("#963638"),Vector3(0,.042,.019),Vector3(.034,.014,.019))
 for side: float in [-1.0,1.0]:
  _link(head,white,Vector3(side*.021,.010,-.036),Vector3(side*.026,.019,.014),.011)
  _link(head,white,Vector3(side*.018,.036,-.033),Vector3(side*.021,.043,.004),.007)
  _piece(head,black,Vector3(side*.022,.027,-.035),Vector3.ONE*.010)
 _taper(head,[Vector3(0,.012,-.047),Vector3(0,.011,-.070),Vector3(0,.010,-.096)],
  [.013,.009,.0008],Color("#555c62"),6)
 return {"node":bird,"head":head,"wings":wings}

func _process(delta: float) -> void:
 seconds += delta
 _walk_opossums(delta)
 _dash_chipmunks(delta)
 _slither_snakes(delta)
 _peck_trunks()
 _respect_habitats()

func _walk_opossums(delta: float) -> void:
 for actor in opossums:
  var node: Node3D = actor.node
  var frog := nearest_frog(node.global_position,frog_positions,1.54)
  var noticed := frog.is_finite()
  actor.alert = move_toward(actor.alert,1.0 if noticed else 0.0,delta*(6.5 if noticed else 1.6))
  var search := fposmod(seconds+float(actor.phase),8.4)
  var sniff := smoothstep(2.95,3.67,search)*(1.0-smoothstep(4.43,5.18,search))*(1.0-float(actor.alert))
  var pace := 1.0-maxf(actor.alert,.90*sniff)
  actor.rest_time += (1.0-pace)*delta
  var time: float = seconds+actor.phase-actor.rest_time
  var angle := time*.37
  var radii := Vector2(.68,.37)
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*radii
  var heading := Vector2(-sin(angle),cos(angle))*radii
  var look := 0.0
  if noticed:
   var delta_to_frog := frog-node.global_position
   if Vector2(delta_to_frog.x,delta_to_frog.z).length_squared()>.004:
    look = clampf(angle_difference(_yaw(heading),_yaw(Vector2(delta_to_frog.x,delta_to_frog.z))),-1.18,1.18)
  actor.look_yaw = move_toward(actor.look_yaw,look,delta*3.8)
  var stance: float = actor.look_yaw*.27*actor.alert
  _ground_actor(node,point,heading.rotated(-stance))
  actor.head.rotation.y = actor.look_yaw*actor.alert-stance+.13*sniff*sin(seconds*6.4)
  var gait := time*TAU*1.25
  var rise := absf(sin(gait))*.008*pace
  actor.body.position.y = .151+rise+.003*sin(seconds*3.5)*actor.alert-.010*sniff
  actor.body.rotation.z = .033*sin(gait)*pace
  actor.head.rotation.x = lerpf(-.08+.068*sin(time*4.0)-.31*sniff,.15,actor.alert)
  actor.tail.rotation.y = .12*sin(gait*.5-.8)*pace
  pose_opossum_tail(actor,.40*sin(gait*.5-1.6)*pace+.19*actor.look_yaw)
  for index: int in actor.legs.size():
   var foot: Node3D = actor.legs[index]
   var fore := index%2==0
   var cycle := fposmod(gait/TAU+float(index>=2)*.5+(0.0 if fore else .72),1.0)
   var support := minf(cycle/.67,1.0)
   var lift := smoothstep(.67,1.0,cycle)
   var rest: Vector3 = foot.get_meta("rest_position")
   var step_distance: float = actor.get("step_distance",.064)
   foot.position.z = rest.z+step_distance*(-1.0+2.0*support-2.0*lift)*pace
   foot.position.y = rest.y+.032*sin(PI*lift)*pace-rise+.010*sniff
   foot.rotation.x = -.16*sin(PI*lift)*pace
   pose_opossum_paw(actor.paws[index],fore,lift,pace)

static func pose_opossum_tail(actor: Dictionary, bend: float, swim_weight := 0., swim_angle := 0.) -> void:
 if actor.has("skeleton"):
  ImportedOpossum.pose_tail(actor.tail_links,bend,swim_weight,swim_angle)
  return
 var preceding_yaw := 0.
 var links: Array = actor.tail_links
 for index in links.size():
  var link: Node3D = links[index]
  var ground_yaw := .24*smoothstep(3.,6.,index)+bend*(.066+.012*index)
  var along := float(index+1)/links.size()
  var yaw := ImportedOpossum.sculling_yaw(along,swim_angle)
  link.rotation.y = lerpf(ground_yaw,yaw-preceding_yaw,swim_weight)
  preceding_yaw = yaw

static func pose_opossum_paw(paw: Node3D, fore: bool, recovery: float, effort: float) -> void:
 var swing := sin(PI*recovery)*effort
 var hinge := paw.get_parent() as Node3D
 hinge.rotation.x = (.35 if fore else -.43)*swing
 paw.rotation.x = (-.38 if fore else .29)*swing+.28*recovery*(1.0-recovery)*effort

func _dash_chipmunks(delta: float) -> void:
 const CYCLE := 5.6
 for actor in chipmunks:
  var time: float = seconds+actor.phase
  var step := fposmod(time,CYCLE)
  var stride := smoothstep(.12,.40,step)*(1.0-smoothstep(1.98,2.28,step))
  var angle := (floorf(time/CYCLE)+smoothstep(.12,2.28,step))*.93
  var radii := Vector2(.44,.33)
  var baseline: Vector2 = actor.home+Vector2.from_angle(angle)*radii
  var heading := Vector2(-sin(angle),cos(angle))*radii
  var node: Node3D = actor.node
  var before := Vector2(node.position.x,node.position.z)
  var was_dashing: bool = actor.cover_clock>=0.0 and actor.cover_clock<=SHELTER
  var point := _chipmunk_retreat(actor,baseline,delta)
  var sit := smoothstep(2.28,2.76,step)*(1.0-smoothstep(4.71,5.29,step))
  var crouch := 0.0
  var gait := time*TAU*1.82
  if actor.cover_clock>=0.0:
   var cover_clock: float = actor.cover_clock
   var displacement := point-before
   if displacement.length_squared()>.000001:
    heading = displacement
   else:
    heading = -Vector2(node.basis.z.x,node.basis.z.z)
   crouch = smoothstep(BOLT-.12,BOLT+.12,cover_clock)*(1.0-smoothstep(SHELTER,SHELTER+.23,cover_clock))
   stride = (1.0-crouch)*(1.0-smoothstep(REJOIN-.22,REJOIN,cover_clock))
   sit = 0.0
   gait = cover_clock*TAU*3.7
  if actor.has("rodent"):
   var rig: Rodent = actor.rodent
   _ground_actor(node,point,rig.steer(heading,delta))
   if not was_dashing and actor.cover_clock>=0.0:
    rig.sound(time)
   # Lower a feeding chipmunk onto its paws over the start of the dash.
   if delta>0.:
    sit = move_toward(actor.sit,sit,delta*(8.5 if actor.cover_clock>=0.0 else 3.2))
   actor.sit = sit
   rig.scurry(before.distance_to(point),delta,time,stride,sit,crouch)
   if rig.pouch:
    var age := step-3.74 if actor.cover_clock<0. else INF
    rig.pouch.sample(delta,age,actor.cover_clock>=SHELTER)
   continue
  _ground_actor(node,point,heading)
  var rise := .031*pow(absf(sin(gait*.5)),1.35)*stride
  actor.body.position.y = .085+rise+.006*sit-.019*crouch
  actor.body.rotation.x = .30*sit+.13*stride*sin(gait)-.13*crouch
  actor.head.rotation.x = -.23*sit+.08*crouch
  actor.tail.rotation.x = -.40*stride-.19*sit+.20*crouch+.13*sin(gait-.82)*stride
  actor.tail.rotation.y = .17*sin(time*7.5)*(1.0-crouch)
  _pose_rodent_bounds(actor.legs,gait/TAU,stride,rise,.076)
  for index in [0,2]:
   var forepaw: Node3D = actor.legs[index]
   forepaw.position += Vector3(-signf(forepaw.position.x)*.014,.022,.012)*sit
   forepaw.rotation.x += .45*sit

func _chipmunk_retreat(actor: Dictionary, baseline: Vector2, delta: float) -> Vector2:
 var node: Node3D = actor.node
 var frog := nearest_frog(node.global_position,frog_positions,CHIPMUNK_NOTICE)
 var clock: float = actor.cover_clock
 if delta>0.0 and frog.is_finite() and (clock<0.0 or clock>SHELTER):
  var start := Vector2(node.position.x,node.position.z)
  actor.cover_from = start
  actor.cover_to = _choose_shelter(start,Vector2(frog.x,frog.z),actor.shelters)
  clock = 0.0
 if clock<0.0:
  return baseline
 clock += delta
 if frog.is_finite() and clock>SHELTER:
  clock = SHELTER
 if clock>=REJOIN:
  actor.cover_clock = -1.0
  return baseline
 actor.cover_clock = clock
 var shelter: Vector2 = actor.cover_to
 if clock<BOLT:
  return actor.cover_from.lerp(shelter,smoothstep(0.0,BOLT,clock))
 return shelter.lerp(baseline,smoothstep(SHELTER,REJOIN,clock))

func _choose_shelter(start: Vector2, frog: Vector2, shelters: PackedVector2Array) -> Vector2:
 var chosen := start
 var distance := start.distance_squared_to(frog)
 for shelter: Vector2 in shelters:
  var across := shelter.distance_squared_to(frog)
  if across<=distance:
   continue
  var dry := true
  for step in range(1,7):
   if not dry_at.call(start.lerp(shelter,step/6.0)):
    dry = false
    break
  if dry:
   distance = across
   chosen = shelter
 return chosen

func _slither_snakes(delta: float) -> void:
 for actor in snakes:
  var head: Node3D = actor.head
  var frog := nearest_frog(head.global_position,frog_positions,1.27)
  var away := Vector2.ZERO
  if frog.is_finite():
   var gap := head.global_position-frog
   var direction := Vector2(gap.x,gap.z)
   away = (Vector2.RIGHT if direction.is_zero_approx() else direction.normalized())*.86
  var retreat: Vector2 = actor.retreat
  retreat = retreat.lerp(away,1.0-exp(-delta*(2.9 if frog.is_finite() else .74)))
  actor.retreat = retreat
  actor.extra_time += delta*retreat.length()*.87
  var time: float = seconds+actor.phase+actor.extra_time
  var snake: Node3D = actor.node
  var home: Vector2 = actor.home
  var track := PackedVector2Array()
  var angle := time*.28
  snake.position = Vector3(home.x,0,home.y)
  var spine: Skeleton3D = actor.spine
  for index in spine.get_bone_count():
   var along := float(index)/(SNAKE_RINGS-1)
   var path := angle-along*1.207
   var wave := Vector2.from_angle(path*2.0)*(.056*sin(along*14.45-time*4.5))
   track.append(home+Vector2.from_angle(path)*Vector2(1.51,.69)+wave)
  var safe := _snake_clearance(track,retreat)
  var positions := PackedVector3Array()
  for index in track.size():
   var along := float(index)/(SNAKE_RINGS-1)
   var point := track[index]+retreat*safe*(1.0-.38*along)
   var support: Transform3D = terrain_at.call(point)
   positions.append(support.origin+support.basis.y*lerpf(.028,.006,along)-snake.position)
  for index in positions.size():
   var ahead := positions[maxi(0,index-1)]-positions[mini(index+1,positions.size()-1)]
   spine.set_bone_pose_position(index,positions[index])
   if not ahead.is_zero_approx():
    spine.set_bone_pose_rotation(index,Basis.looking_at(ahead,Vector3.UP).get_rotation_quaternion())
  head.position = positions[0]
  var forward := positions[0]-positions[1]
  if not forward.is_zero_approx():
   head.basis = Basis.looking_at(forward,Vector3.UP)
  actor.tongue.visible = retreat.length_squared()<.09 and fposmod(time,2.23)>.2 and fposmod(time,2.23)<.39

func _snake_clearance(track: PackedVector2Array, retreat: Vector2) -> float:
 if retreat.is_zero_approx():
  return 1.0
 # Limit the whole body's steering together so its outline stays continuous near water.
 var safe := 1.0
 for index in track.size():
  var step := retreat*(1.0-.38*float(index)/(track.size()-1))
  if dry_at.call(track[index]+step*safe):
   continue
  var wet := safe
  var dry := 0.0
  for probe in 6:
   var middle := (dry+wet)*.5
   if dry_at.call(track[index]+step*middle):
    dry = middle
   else:
    wet = middle
  safe = dry
 return safe

func _peck_trunks() -> void:
 for actor in woodpeckers:
  var time: float = seconds+actor.phase
  var beat := fposmod(time,8.3)
  var tap := smoothstep(.82,1.08,beat)*(1.0-smoothstep(2.51,2.79,beat))*pow(maxf(0,sin(time*32.0)),3.0)
  var step_height := .23*smoothstep(3.65,4.16,beat)+.235*smoothstep(4.68,5.18,beat)
  var y := 1.26+step_height*(1.0-smoothstep(7.40,8.26,beat))*1.3
  var tree: Dictionary = actor.tree
  var direction := Vector2.from_angle(actor.angle)
  var basis: Basis = tree.basis
  var tree_center: Vector3 = tree.center
  var away := (basis*Vector3(direction.x,0,direction.y)).normalized()
  var probe := tree_center+basis*Vector3(direction.x*float(tree.radius),y,direction.y*float(tree.radius))
  var bird: Node3D = actor.node
  bird.position = bark_at.call(tree,probe,.047)
  _face(bird,Vector2(-away.x,-away.z))
  actor.head.rotation.x = -.08+.67*tap
  actor.head.position.z = .043-.023*tap

func _ground_actor(actor: Node3D, point: Vector2, heading: Vector2) -> void:
 var pose: Transform3D = terrain_at.call(point)
 actor.transform = Transform3D(pose.basis*Basis(Vector3.UP,_yaw(heading)),pose.origin)
