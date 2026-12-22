extends Node3D

const Forms = preload("res://scripts/woodland_forms.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")
const TURKEY_TAIL := &"TurkeyTail"
const OYSTER := &"OysterMushroom"
const PUFFBALL := &"PearShapedPuffball"
const TAIL_BANDS := [
 Color("#907959"),Color("#685643"),Color("#766b65"),Color("#998469"),
 Color("#bba689"),Color("#61514b"),Color("#857770"),Color("#a28a71"),
 Color("#b29a79"),Color("#89817a"),Color("#b6a585"),Color("#d6c9af")
]
const OYSTER_FAN_WIDTH := 2.09
const OYSTER_GILLS := 62
const TAIL_RINGS := [0.0,.13,.265,.358,.437,.489,.575,.672,.785,.874,.928,.958,1.0]

var field_guide: FieldGuide
var colonies: Array[Dictionary] = []
var placements := {TURKEY_TAIL:[],OYSTER:[],PUFFBALL:[]}

func mount(log: MeshInstance3D, profile: Vector4, seed: int, species: StringName,
 axial: float, angle: float, contact_sides: int = 0, waterline := -INF, snag := false) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed*31+roundi(axial*317.0)
 var upright := species==PUFFBALL
 var count := 10 if upright else (8 if species==TURKEY_TAIL else 5)
 var start: int = placements[species].size()
 var center := Transform3D.IDENTITY
 for index in count:
  var phase := index*2.39996
  var radius := sqrt(float(index)/count)
  var spread := .14 if upright else (.114 if species==TURKEY_TAIL else .18)
  var t := axial+cos(phase)*radius*spread/profile.x
  var wrap := angle+sin(phase)*radius*(.46 if species==TURKEY_TAIL else .31)
  var bark := Deadwood.bark_contact(profile,seed,t,wrap,contact_sides,snag)
  var contact := log.global_transform*bark
  if contact.origin.y<waterline+.033:
   continue
  if placements[species].size()==start:
   center = bark
  var normal := contact.basis.y
  var forward := Vector3(normal.x,0,normal.z).normalized()
  if upright:
   forward = Vector3(cos(phase),0,sin(phase))
  var up := Vector3.UP.lerp(normal,.08 if upright else .12).normalized()
  var across := up.cross(forward).normalized()
  var basis := Basis(across,up,across.cross(up))
  var size := rng.randf_range(.61,1.28)
  var embed := .003 if upright else .005
  var origin := contact.origin-normal*embed
  var shape := Vector3.ONE
  if not upright:
   shape = Vector3(1.0+.15*sin(phase),1.0,.96+.14*cos(phase))
   basis = basis.rotated(across,.071*cos(phase*1.9)).rotated(Vector3.UP,.16*sin(phase))
  placements[species].append(Transform3D(basis.scaled_local(shape*size),to_local(origin)))
 var mounted: int = placements[species].size()-start
 if mounted>0:
  var pose := to_local(log.to_global(center.origin))
  field_guide.add_fungus(species,pose,.09,.14)
  colonies.append({"species":species,"log":log,"position":pose,"count":mounted,"bark":center})

func bake() -> void:
 var cap := ShaderMaterial.new()
 cap.shader = preload("res://shaders/woodland_fungi.gdshader")
 for species: StringName in placements:
  var poses: Array = placements[species]
  if poses.is_empty():
   continue
  var cluster := MultiMesh.new()
  cluster.transform_format = MultiMesh.TRANSFORM_3D
  cluster.mesh = _puffball() if species==PUFFBALL else _fan(species==OYSTER)
  cluster.instance_count = poses.size()
  for index in poses.size():
   cluster.set_instance_transform(index,poses[index])
  var batch := MultiMeshInstance3D.new()
  batch.name = species
  batch.multimesh = cluster
  batch.material_override = cap
  batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(batch)

static func _fan_point(oyster: bool, angle: float, reach: float, top: bool) -> Vector3:
 var span := .064 if oyster else .037
 var lobes := .085*cos(angle*3.7)+.055*sin(angle*6.3)+.025*sin(angle*13.0+.8)
 var scallop := 1.0+lobes*lerpf(.20,1.0,reach)
 var rise := (.013*sin(PI*reach)-.009*reach*reach) if oyster else (.0038*sin(PI*reach)+.0024*reach*reach)
 var lip := pow(reach,2.7)*(.0024*sin(angle*7.7)+.0015*cos(angle*11.3))
 var thickness := (.008-.0058*reach) if oyster else (.0026-.0016*reach)
 if oyster and not top:
  # Build the gills into the underside so each fold meets the flesh above it.
  var radial := (angle+OYSTER_FAN_WIDTH)/(2.0*OYSTER_FAN_WIDTH)
  var ridge := pow(.5+.5*cos(TAU*OYSTER_GILLS*radial),1.6)
  var plate := smoothstep(0.0,.18,reach)*(1.0-smoothstep(.84,1.0,reach))
  thickness += .0033*plate*ridge*(.87+.13*sin(angle*32.0))
 var stem := .014+.012*reach if oyster else -.003
 var crown := .020 if oyster else .001
 return Vector3(sin(angle)*span*reach*scallop,crown+rise+lip-(0.0 if top else thickness),
  stem+cos(angle)*reach*span*scallop)

static func _fan(oyster: bool) -> ArrayMesh:
 var surface := Forms.start()
 var sides := OYSTER_GILLS*2 if oyster else 34
 var width := OYSTER_FAN_WIDTH if oyster else 1.73
 var bands := TAIL_BANDS.size() if not oyster else 9
 if oyster:
  Forms.tube(surface,[Vector3(0,-.006,-.005),Vector3(.002,.006,.010),Vector3(0,.016,.015)],
   [.0071,.0062,.0054],Color("#d9cdb7"),10)
 for shell_top: bool in [true,false]:
  surface.set_smooth_group(0 if shell_top else 1)
  for row in bands:
   var inner: float = float(row)/bands if oyster else TAIL_RINGS[row]
   var edge: float = float(row+1)/bands if oyster else TAIL_RINGS[row+1]
   var center_tone: Color = TAIL_BANDS[row]
   if oyster:
    center_tone = Color("#796d65").lerp(Color("#c5baa4"),smoothstep(.04,1.04,edge))
   if not shell_top:
    center_tone = Color("#e4d8be") if oyster else Color("#d9c6a4")
   for side in sides:
    var left := lerpf(-width,width,float(side)/sides)
    var right := lerpf(-width,width,float(side+1)/sides)
    var a := _fan_point(oyster,left,inner,shell_top)
    var b := _fan_point(oyster,right,inner,shell_top)
    var c := _fan_point(oyster,left,edge,shell_top)
    var d := _fan_point(oyster,right,edge,shell_top)
    var color := center_tone.lightened(.053*sin(left*3.7)+.028*cos(left*12.2))
    var surface_id := 0 if oyster else (3 if shell_top else 1)
    _triangle(surface,a,c,d,color,surface_id,not shell_top)
    if row>0:
     _triangle(surface,a,d,b,color,surface_id,not shell_top)
    if shell_top and (side==0 or side==sides-1):
     var margin := left if side==0 else right
     var rim_a := a if side==0 else b
     var rim_b := c if side==0 else d
     var under_a := _fan_point(oyster,margin,inner,false)
     var under_b := _fan_point(oyster,margin,edge,false)
     _triangle(surface,rim_a,under_a,rim_b,color.lightened(.08),0,side>0)
     _triangle(surface,rim_b,under_a,under_b,color.lightened(.08),0,side>0)
    if shell_top and row==bands-1:
     var below_left := _fan_point(oyster,left,edge,false)
     var below_right := _fan_point(oyster,right,edge,false)
     _triangle(surface,c,below_left,d,color.lightened(.08),0,true)
     _triangle(surface,d,below_left,below_right,color.lightened(.08),0,true)
 return Forms.finish(surface)

static func _puffball() -> ArrayMesh:
 var surface := Forms.start()
 var rows := [Vector2(.004,-.002),Vector2(.006,.005),Vector2(.012,.014),Vector2(.015,.023),
  Vector2(.012,.030),Vector2(.006,.033),Vector2(.0019,.0324),Vector2(.0003,.0308)]
 for row in range(1,rows.size()):
  for edge in 18:
   for sample: Vector2i in [Vector2i(row-1,edge),Vector2i(row,edge),Vector2i(row-1,edge+1),
    Vector2i(row-1,edge+1),Vector2i(row,edge),Vector2i(row,edge+1)]:
    var t := float(sample.y)*TAU/18
    var band: Vector2 = rows[sample.x]
    var rim := band.x*(1.0+.058*sin(t*3.0+float(sample.x)*.54))
    var point := Vector3(sin(t)*rim+.0014*sin(float(sample.x)*.47),band.y,cos(t)*rim)
    var tan := Color("#b38c5f").lerp(Color("#d8c8a0"),smoothstep(0,5,sample.x))
    if sample.x>=6:
     tan = Color("#806047") if sample.x==6 else Color("#423228")
    _vertex(surface,point,tan,2)
 return Forms.finish(surface)

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
 tint: Color, surface_id: int, keep_winding: bool) -> void:
 _vertex(surface,a,tint,surface_id)
 _vertex(surface,b if keep_winding else c,tint,surface_id)
 _vertex(surface,c if keep_winding else b,tint,surface_id)

static func _vertex(surface: SurfaceTool, at: Vector3, tint: Color, surface_id: int) -> void:
 surface.set_color(tint)
 surface.set_uv(Vector2(at.x+.46*at.y,at.z+.72*at.y))
 surface.set_uv2(Vector2(surface_id,0))
 surface.add_vertex(at)
