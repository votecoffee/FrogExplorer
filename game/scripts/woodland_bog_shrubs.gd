extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const CRANBERRY := &"SmallCranberry"
const LEATHERLEAF := &"Leatherleaf"
const BOG_LAUREL := &"BogLaurel"
const LAUREL_CUP_UV := -1.71
const LAUREL_CAPSULE_UV := -1.73
const CRANBERRY_WOOD := Color("#794839")
const LEATHER_WOOD := Color("#665139")
const PETAL := Color("#e6a1b6")
const BELL := Color("#f2ede1")
enum { LEAVES, FLOWERING, FRUITING }

static var templates: Dictionary[Vector2i,ArrayMesh] = {}

static func shrub(species: StringName, variant: int) -> ArrayMesh:
 var cranberry := species==CRANBERRY
 var laurel := species==BOG_LAUREL
 var slot := 0 if cranberry else (2 if laurel else 1)
 var key := Vector2i(slot,variant)
 if templates.has(key):
  return templates[key]
 var rng := RandomNumberGenerator.new()
 rng.seed = 435917+variant*83+key.x*729
 var surface := Forms.start()
 if cranberry:
  _cranberry(surface,rng,variant)
 elif laurel:
  _bog_laurel(surface,rng,variant)
 else:
  _leatherleaf(surface,rng,variant)
 var leaves := Plants.material()
 leaves.set_shader_parameter("bog_evergreen",slot+1)
 leaves.set_shader_parameter("wind_strength",.028)
 leaves.set_shader_parameter("leaf_gloss",.32 if cranberry else .43)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,leaves)
 templates[key] = mesh
 return mesh

static func _evergreen_leaf(surface: SurfaceTool, base: Vector3, tip: Vector3, width: float,
 roll: float, teeth: float, color: Color) -> void:
 var axis := (tip-base).normalized()
 var across := axis.cross(Vector3.UP).normalized()
 var normal := across.cross(axis)
 var last := PackedVector3Array()
 for row in 7:
  var u := float(row)/6.0
  var profile := .029+.971*pow(sin(u*PI),.76)*(1.10-.18*u)
  var edge := width*profile*(1.0-teeth*float(row%2))
  var rib := base.lerp(tip,u)+normal*sin(PI*u)*width*.21
  var band := PackedVector3Array()
  for layer in 5:
   var across_leaf := (float(layer)-2.0)*.5
   var curl := pow(absf(across_leaf),2.65)*roll*profile
   band.append(rib+across*edge*across_leaf-normal*curl)
  if row>0:
   for lane in 4:
    var a := Vector2(lane*.25,u-1.0/6.0)
    var b := Vector2((lane+1)*.25,u)
    var shade := color.lightened(.048*sin(u*PI)-.021*absf(float(lane)-1.5))
    Forms.leaf_triangle(surface,last[lane],band[lane],last[lane+1],a,Vector2(a.x,b.y),Vector2(b.x,a.y),shade)
    Forms.leaf_triangle(surface,last[lane+1],band[lane],band[lane+1],Vector2(b.x,a.y),Vector2(a.x,b.y),b,shade)
  last = band

static func _cranberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 for runner in 3:
  var heading := Vector3.RIGHT.rotated(Vector3.UP,phase+runner*2.39996)
  var cross := heading.cross(Vector3.UP)
  var spread := rng.randf_range(.145,.258)
  var curve := rng.randf_range(-.044,.053)
  var vine := PackedVector3Array([Vector3.DOWN*.004])
  var thickness := PackedFloat32Array([.00152])
  var next_head := rng.randf_range(.7,1.6)
  for knot in range(1,13):
   var t := knot/12.0
   var joint := heading*spread*t+cross*sin(PI*t)*curve+Vector3.UP*(.015+.0028*sin(t*TAU+phase)+t*.006)
   vine.append(joint)
   thickness.append(lerpf(.00122,.00055,t))
   var bearing := heading.rotated(Vector3.UP,next_head*(1.0 if knot%2==0 else -1.0)+rng.randf_range(-.31,.33))
   var length := rng.randf_range(.006,.010)*(1.0-.22*t)
   var base := joint+bearing*.0017+Vector3.UP*.0013
   var blade_tip := base+bearing*length+Vector3.UP*rng.randf_range(-.0008,.0043)
   var green := Color("#3a532e").lerp(Color("#627341"),rng.randf_range(.12,.80))
   if runner==2 and knot%5==0:
    green = green.lerp(Color("#9b7b50"),.36)
   Forms.tube(surface,[joint,base],[.00057,.00044],CRANBERRY_WOOD,4)
   _evergreen_leaf(surface,base,blade_tip,length*.265,length*.177,0.0,green)
   if knot%4==0:
    Forms.tube(surface,[joint,joint+cross*.006-Vector3.UP*.023],[.00088,.00032],CRANBERRY_WOOD.darkened(.34),4)
  Forms.tube(surface,vine,thickness,CRANBERRY_WOOD,5,.90,.025)
  if variant!=LEAVES:
   _cranberry_head(surface,vine[-1],heading,rng.randf_range(.82,1.14),variant==FRUITING)
   if runner==1:
    _cranberry_head(surface,vine[-2],heading.rotated(Vector3.UP,1.92),.87,variant==FRUITING)

static func _cranberry_head(surface: SurfaceTool, joint: Vector3, heading: Vector3, scale: float, fruit: bool) -> void:
 var arch := joint+heading*.013*scale+Vector3.UP*.026*scale
 var calyx := arch+heading*.009*scale-Vector3.UP*.006*scale
 Forms.tube(surface,[joint,joint.lerp(arch,.51),arch,calyx],[.00082,.00064,.00048,.00038],CRANBERRY_WOOD,5)
 var side := heading.cross(Vector3.UP)
 for bract: float in [-1.0,1.0]:
  var collar := arch.lerp(calyx,bract*.15+.19)
  Forms.leaflet(surface,collar,collar+side*bract*.0029+Vector3.UP*.0011,heading,.00081,.00034,PETAL.darkened(.40))
 if fruit:
  var size := .0058*scale
  var center := calyx-Vector3.UP*size*.68
  var red := Color("#a7383d").lerp(Color("#9c443d"),(scale-.8)*1.8)
  surface.set_uv2(Vector2(.5,-2.0))
  Forms.cluster(surface,center,Vector3(1.0,.95,1.03)*size,.5,red,18,10,.11)
  surface.set_uv2(Vector2(-1.0,-1.0))
  var crown := center-Vector3.UP*size*.87
  Forms.cluster(surface,crown,Vector3(.00137,.00039,.0014)*scale,.4,red.darkened(.49),9,3)
  for sepal in 4:
   var ray := side.rotated(Vector3.UP,sepal*PI*.5)
   Forms.leaflet(surface,crown,crown+ray*.0019*scale-Vector3.UP*.0004,
    ray.cross(Vector3.UP),.00052*scale,.00017,red.darkened(.32))
  return
 var down := (Vector3.DOWN+heading*.21).normalized()
 var base := calyx+down*.00083*scale
 Forms.cluster(surface,calyx,Vector3(.00147,.00140,.00143)*scale,.4,Color("#957759"),8,5)
 for lobe in 4:
  var ray := side.rotated(down,lobe*PI*.5+.18)
  var across := ray.cross(down)*.00175*scale
  var shoulder := base+ray*.00376*scale+down*.00065*scale
  var bend := base+ray*.00494*scale-down*.00286*scale
  var tip := base+ray*.00389*scale-down*.0063*scale
  Forms.triangle(surface,base,shoulder-across*.75,shoulder+across*.71,PETAL.darkened(.11))
  Forms.triangle(surface,shoulder-across*.75,bend-across,shoulder+across*.71,PETAL)
  Forms.triangle(surface,shoulder+across*.71,bend-across,bend+across,PETAL.lightened(.05))
  Forms.triangle(surface,bend-across,bend+across,tip,PETAL.lightened(.12))
 var anthers := base+down*.0053*scale
 Forms.tube(surface,[base,base.lerp(anthers,.51),anthers],[.00162*scale,.00146*scale,.00056*scale],
  Color("#ab722e"),8)
 Forms.tube(surface,[anthers,anthers+down*.0020*scale],[.00052,.00021],Color("#e3a667"),5)

static func _bog_laurel(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var wood := Color("#865756")
 for shoot in 5:
  var ray := Vector3.RIGHT.rotated(Vector3.UP,phase+shoot*2.399963)
  var height := rng.randf_range(.22,.38)
  var reach := rng.randf_range(.10,.21)
  var foot := ray*.014+Vector3.DOWN*.009
  var bend := foot+ray*reach*.55+Vector3.UP*height*.35
  var head := foot+ray*reach+Vector3.UP*height
  Forms.tube(surface,[foot,bend,head],[.0040,.0024,.00104],wood,6,.86,.09)
  for pair in 6:
   var t := (pair+.48)/6.0
   var joint := bend.lerp(head,t)
   var direction := ray.rotated(Vector3.UP,.88+pair*PI*.50+rng.randf_range(-.18,.18))
   for side: float in [-1.0,1.0]:
    var base := joint+direction*side*.0025
    var length := rng.randf_range(.025,.044)*(1.0-.32*t)
    var tip := base+direction*(side*length)+Vector3.UP*rng.randf_range(-.003,.022)
    var green := Color("#385c49").lerp(Color("#527553"),rng.randf())
    Forms.tube(surface,[joint,base],[.00081,.00058],wood,4)
    _evergreen_leaf(surface,base,tip,length*.137,length*.089,0.0,green)
  if shoot!=1:
   _laurel_terminal(surface,rng,head,ray,variant)

static func _laurel_terminal(surface: SurfaceTool,rng: RandomNumberGenerator, head: Vector3,
 direction: Vector3, variant: int) -> void:
 var count := rng.randi_range(4,6) if variant==FLOWERING else rng.randi_range(2,4)
 var wood := Color("#8e555a")
 for flower in count:
  var ray := direction.rotated(Vector3.UP,(flower+.33)*TAU/count)
  var grow := rng.randf_range(.85,1.15)
  var axis := (Vector3.UP+ray*.51).normalized()
  var stalk := head+(ray*(.011+.004*(flower%2))+Vector3.UP*.014)*grow
  var root := stalk+axis*.006*grow
  Forms.tube(surface,[head,stalk,root],[.00093,.00065,.00042],wood,5)
  if variant==FLOWERING:
   _laurel_cup(surface,root,axis,grow)
  elif variant==FRUITING:
   _laurel_capsule(surface,root,axis,ray,grow)
  else:
   Forms.cluster(surface,root+axis*.0015,Vector3(.0019,.0027,.0019)*grow,.37,wood,7,4,.05)

static func _laurel_capsule(surface: SurfaceTool, base: Vector3, axis: Vector3,
 across: Vector3, scale: float) -> void:
 var center := base+axis*.0023*scale
 var side := (across-axis*axis.dot(across)).normalized()
 surface.set_uv2(Vector2(.5,LAUREL_CAPSULE_UV))
 for valve in 5:
  var ray := side.rotated(axis,valve*TAU/5.0)
  Forms.cluster(surface,center+ray*.00113*scale,Vector3(.00170,.00232,.00170)*scale,
   .33,Color("#a48054").darkened(.035*valve),8,5,.12)
 surface.set_uv2(Vector2(-1,-1))
 Forms.tube(surface,[center,center+axis*.0035*scale,center+axis*.0070*scale],
  [.00043,.00031,.00019],Color("#795549"),4)

static func _laurel_cup(surface: SurfaceTool, base: Vector3, axis: Vector3, scale: float) -> void:
 var across := axis.cross(Vector3.FORWARD).normalized()
 var calyx := Color("#9d5069")
 for sepal in 5:
  var ray := across.rotated(axis,sepal*TAU/5.0)
  Forms.leaflet(surface,base-axis*.0007,base+ray*.0022*scale+axis*.0011,
   ray.cross(axis),.00052*scale,.00012,calyx)
 var radii := [.00018,.0022,.00475,.0065]
 var rises := [.0003,.00078,.0020,.00428]
 var tone := [Color("#f2adbe"),Color("#ec9db4"),Color("#df7da0"),Color("#ef9fb9")]
 var last := PackedVector3Array()
 var sectors := 40
 for ring in radii.size():
  var points := PackedVector3Array()
  for segment in sectors:
   var angle := segment*TAU/sectors
   var lobes := cos(5.0*angle)
   var radial := across.rotated(axis,angle)
   var width: float = radii[ring]*(1.0+.055*ring/3.0*lobes)
   var pocket := maxf(0.0,cos(10.0*angle))
   var rise: float = rises[ring]-.00065*pocket*pocket if ring==2 else rises[ring]
   points.append(base+scale*(radial*width+axis*(rise+.0002*lobes)))
  if ring>0:
   var uv := Vector2(.5,LAUREL_CUP_UV)
   for segment in sectors:
    var next := (segment+1)%sectors
    var petals: Color = tone[ring].lerp(Color("#b74d7e"),.23*pow(maxf(0.0,cos(segment*TAU/sectors*10.0)),4.0))
    Forms.leaf_triangle(surface,last[segment],points[next],points[segment],uv,uv,uv,petals)
    Forms.leaf_triangle(surface,last[segment],last[next],points[next],uv,uv,uv,tone[ring-1])
  last = points
 for stamen in 10:
  var ray := across.rotated(axis,stamen*TAU/10.0)
  var throat := base+axis*.0007+ray*.0011*scale
  var tip := base+scale*(ray*.00455+axis*.00162)
  Forms.tube(surface,[throat,throat.lerp(tip,.54)+axis*.00145,tip],
   [.00017,.00015,.000095],Color("#f5dce5"),4)
  Forms.cluster(surface,tip+axis*.00019,Vector3(.00045,.00034,.00054)*scale,.4,Color("#6b4559"),6,4)
 Forms.tube(surface,[base,base+axis*.0042*scale,base+axis*.0065*scale],[.00031,.00021,.00016],Color("#ba6484"),5)
 Forms.cluster(surface,base+axis*.0065*scale,Vector3.ONE*.00043*scale,.20,Color("#de90ac"),6,4)

static func _leatherleaf(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 for shoot in 6:
  var heading := Vector3.RIGHT.rotated(Vector3.UP,phase+shoot*2.399963)
  var height := rng.randf_range(.29,.57)*(1.05 if shoot==0 else 1.0)
  var reach := rng.randf_range(.064,.167)
  var foot := heading*rng.randf_range(.016,.047)+Vector3.DOWN*.009
  var bend := foot+heading*reach*.48+Vector3.UP*height*.40
  var shoulder := bend+heading*reach*.32+Vector3.UP*height*.40
  var tip := shoulder+heading*reach*.43+Vector3.UP*height*.20
  var arch := PackedVector3Array([foot,bend,shoulder,tip])
  Forms.tube(surface,arch,[.0046,.0038,.00275,.00087],LEATHER_WOOD,8,.91,.14)
  for index in 8:
   var t := (index+.62)/8.0
   var joint := bend.lerp(shoulder,t)
   var ray := heading.rotated(Vector3.UP,index*2.399963+.23*shoot)
   var length := rng.randf_range(.026,.044)*(1.0-.24*t)
   _leatherleaf_blade(surface,rng,joint,ray,length,rng.randf_range(-.005,.020),index==0)
   if index in [1,4]:
    var reach_out := rng.randf_range(.055,.112)
    var twig := joint+ray*reach_out+Vector3.UP*reach_out*.82
    Forms.tube(surface,[joint,joint.lerp(twig,.53)+Vector3.UP*.006,twig],
     [.0024,.00161,.00072],LEATHER_WOOD.lightened(.10),6)
    for side_leaf in 4:
     var turn := ray.rotated(Vector3.UP,side_leaf*2.399963)
     _leatherleaf_blade(surface,rng,joint.lerp(twig,(side_leaf+1)*.21),turn,.028-side_leaf*.002,.012,false)
  _leatherleaf_tip(surface,rng,shoulder,tip,heading,variant,shoot)

static func _leatherleaf_blade(surface: SurfaceTool, rng: RandomNumberGenerator, joint: Vector3,
 heading: Vector3, length: float, rise: float, winter: bool) -> void:
 var base := joint+heading*.0034+Vector3.UP*.0028
 var tip := base+heading*length+Vector3.UP*rise
 var color := Color("#4e6637").lerp(Color("#77824b"),rng.randf_range(.0,.71))
 if winter:
  color = color.lerp(Color("#9a6f51"),.37)
 Forms.tube(surface,[joint,base],[.00131,.00075],LEATHER_WOOD.lightened(.19),5)
 _evergreen_leaf(surface,base,tip,length*.225,length*.072,.035,color)

static func _leatherleaf_tip(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
 tip: Vector3, heading: Vector3, variant: int, shoot: int) -> void:
 var span := base.distance_to(tip)
 var flowers := clampi(roundi(span/.014),5,9)
 for bloom in flowers:
  var t := (bloom+.52)/flowers
  var joint := base.lerp(tip,t)
  var ray := heading.rotated(Vector3.UP,.36*sin(bloom*1.37+shoot))
  var leaf_ray := ray.rotated(Vector3.UP,1.4 if bloom%2==0 else -1.4)
  var leaf_length := lerpf(.022,.010,t)
  _leatherleaf_blade(surface,rng,joint,leaf_ray,leaf_length,.008,true)
  if variant==LEAVES:
   continue
  var rim := joint+ray*(.006-.002*t)-Vector3.UP*rng.randf_range(.0018,.0041)
  Forms.tube(surface,[joint,joint.lerp(rim,.63)+Vector3.UP*.0017,rim],
   [.00116,.00085,.00066],Color("#8e7855"),6)
  if variant==FRUITING:
   _capsule(surface,rim,ray,.88+.20*rng.randf(),t<.32)
  else:
   _urn(surface,rim,ray,(1.08-.29*t)*rng.randf_range(.91,1.11))

static func _urn(surface: SurfaceTool, calyx: Vector3, ray: Vector3, size: float) -> void:
 var axis := (Vector3.DOWN+ray*.28).normalized()
 var side := ray.cross(Vector3.UP)
 Forms.cluster(surface,calyx,Vector3(.00215,.00125,.00218)*size,2.4,Color("#a19469"),8,4)
 var last := PackedVector3Array()
 const FACETS := 20
 const STATIONS := [0.0,.00195,.00465,.00655,.0079]
 const WIDTHS := [.00118,.00246,.00272,.00210,.00165]
 for ring in STATIONS.size():
  var current := PackedVector3Array()
  for facet in FACETS:
   var angle := facet*TAU/FACETS
   var radial := side.rotated(axis,angle)
   var tooth := (.5+.5*cos(5.0*angle)) if ring==STATIONS.size()-1 else 0.0
   current.append(calyx+axis*((STATIONS[ring]+tooth*.00050)*size)+radial*((WIDTHS[ring]+tooth*.00020)*size))
  if ring>0:
   for facet in FACETS:
    var next := (facet+1)%FACETS
    var tint := BELL.lerp(Color("#d1b0a3"),.21+(.11 if ring==1 else .0)*sin(facet*1.9))
    Forms.triangle(surface,last[facet],current[facet],last[next],tint)
    Forms.triangle(surface,last[next],current[facet],current[next],tint)
  last = current
 var throat := calyx+axis*.00575*size
 for facet in FACETS:
  Forms.triangle(surface,last[facet],last[(facet+1)%FACETS],throat,BELL.darkened(.57))

static func _capsule(surface: SurfaceTool, calyx: Vector3, heading: Vector3, size: float, ripe: bool) -> void:
 var axis := (Vector3.DOWN+heading*.41).normalized()
 var center := calyx+axis*.00241*size
 var pigment := Color("#a27758") if ripe else Color("#969657")
 var capsule_uv := Vector2(float(ripe),-1.25)
 surface.set_uv2(capsule_uv)
 var hub := center+axis*.00175*size
 var side := heading.cross(axis).normalized()
 if ripe:
  Forms.cluster(surface,center,Vector3.ONE*.00110*size,.3,pigment.darkened(.49),8,4)
 else:
  Forms.cluster(surface,center,Vector3(1.72,1.91,1.70)*.001*size,.31,pigment.darkened(.12),9,6)
 for slot in 5:
  surface.set_uv2(capsule_uv)
  var radial := side.rotated(axis,slot*TAU/5)
  if ripe:
   var edge := radial.cross(axis)*.00088*size
   var foot := center+radial*.0010*size
   var mouth := center+radial*.0030*size+axis*.00136*size
   var ridge := mouth-axis*.00063*size
   Forms.triangle(surface,foot,foot+edge,mouth+edge*.62,pigment)
   Forms.triangle(surface,foot,mouth+edge*.62,ridge,pigment.darkened(.26))
   Forms.triangle(surface,foot,ridge,mouth-edge*.62,pigment.darkened(.12))
   Forms.triangle(surface,foot, mouth-edge*.62,foot-edge,pigment.lightened(.15))
  else:
   var valve := center+radial*.00118*size
   Forms.cluster(surface,valve,Vector3(.00149,.00188,.00147)*size,slot*.19,pigment,8,5)
  Forms.leaflet(surface,calyx,calyx+radial*.0022*size+axis*.00125*size,radial.cross(axis),
   .00066*size,.00038*size,pigment.darkened(.23))
 surface.set_uv2(capsule_uv)
 Forms.cluster(surface,hub,Vector3(.00041,.000583,.00046)*size,.19,pigment.lightened(.09),5,3)
 surface.set_uv2(Vector2(-1.0,-1.0))
