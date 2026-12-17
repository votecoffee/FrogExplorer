extends Node3D

const Forms = preload("res://scripts/woodland_forms.gd")
const Trees = preload("res://scripts/woodland_trees.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const Stone = preload("res://scripts/woodland_stone.gd")
const Creek = preload("res://scripts/woodland_creek.gd")
const CREEK_DEPOSITS := [Vector2(21.97,-1),Vector2(24.0,1),Vector2(26.85,1),
 Vector2(28.18,-1),Vector2(31.39,-1),Vector2(33.05,1)]
const LITTER_NAMES := {
 Trees.OAK:&"OakLeafLitter", Trees.PINE:&"PineNeedleLitter",
 Trees.BIRCH:&"BirchLeafLitter", Trees.WILLOW:&"WillowLeafLitter",
 Trees.MAPLE:&"MapleLeafLitter", Trees.HEMLOCK:&"HemlockNeedleLitter", Trees.CEDAR:&"CedarSprayLitter",
 Trees.SUGAR_MAPLE:&"SugarMapleLeafLitter", Trees.BEECH:&"BeechLeafLitter",
 Trees.HICKORY:&"HickoryLeafLitter", Trees.TULIP:&"TulipTreeLeafLitter", Trees.SYCAMORE:&"SycamoreLeafLitter",
 Trees.FIR:&"BalsamFirNeedleLitter", Trees.COTTONWOOD:&"CottonwoodLeafLitter",
 Trees.SPRUCE:&"RedSpruceNeedleLitter", Trees.BASSWOOD:&"BasswoodLeafLitter"
}
const LITTER_TONES := {
 Trees.OAK:[Color("#875737"),Color("#63432e"),Color("#a78253")],
 Trees.PINE:[Color("#8f6740"),Color("#77563b"),Color("#ab7947")],
 Trees.BIRCH:[Color("#a98449"),Color("#927a3c"),Color("#6e502d")],
 Trees.WILLOW:[Color("#686246"),Color("#9d8747"),Color("#876747")],
 Trees.MAPLE:[Color("#a94c28"),Color("#bf732f"),Color("#8e4b2b")],
 Trees.HEMLOCK:[Color("#63513d"),Color("#837143"),Color("#746147")],
 Trees.CEDAR:[Color("#895d32"),Color("#866f39"),Color("#796647")],
 Trees.SUGAR_MAPLE:[Color("#c88b38"),Color("#ad552a"),Color("#916839")],
 Trees.BEECH:[Color("#ab7e49"),Color("#a38a5a"),Color("#795237")],
 Trees.HICKORY:[Color("#ad9646"),Color("#8b7545"),Color("#947341")],
 Trees.TULIP:[Color("#c49b43"),Color("#ab782f"),Color("#746238")],
 Trees.SYCAMORE:[Color("#977852"),Color("#6c593b"),Color("#94643d")],
 Trees.FIR:[Color("#655339"),Color("#826942"),Color("#8b7050")],
 Trees.COTTONWOOD:[Color("#c1a254"),Color("#969052"),Color("#92703e")],
 Trees.SPRUCE:[Color("#806047"),Color("#776140"),Color("#9a794a")],
 Trees.BASSWOOD:[Color("#958347"),Color("#ad8c46"),Color("#786345")]
}

var surface_at: Callable
var shoreline_at: Callable
var pond_shoreline_at: Callable
var waterline_point: Callable
var lake_center: Vector2
var bark_color: Texture2D
var deadwood_bark: Material
var tree_sites: Array[Dictionary] = []
var ridge_litter_sites: Array[Dictionary] = []
var log_paths: Array[PackedVector2Array] = []
var trail_distance: Callable
var moss_texture: Texture2D
var wrack_sites := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
 rng.seed = 839107
 _leaf_litter()
 _waterline_debris()
 var detail := Node3D.new()
 detail.name = "ForestFloorDetails"
 add_child(detail)
 _stranded_leaves(detail)
 if pond_shoreline_at.is_valid():
  _vernal_pool_litter(detail)
 rng.seed = 119320
 _tree_fall(detail)
 _fallen_fragments(detail)
 _moss_colonies(detail)

func _leaf_litter() -> void:
 var placements := {}
 var tints := {}
 for species: StringName in Trees.SPECIES:
  placements[species] = []
  tints[species] = []
 _scatter_litter(tree_sites,placements,tints,rng)
 var ridge_rng := RandomNumberGenerator.new()
 ridge_rng.seed = 221573
 _scatter_litter(ridge_litter_sites,placements,tints,ridge_rng)
 var litter_material := _material(Color.WHITE)
 litter_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 for species: StringName in Trees.SPECIES:
  _batch(LITTER_NAMES[species],_litter_mesh(species),litter_material,placements[species],PackedColorArray(tints[species]))

func _scatter_litter(sites: Array[Dictionary], placements: Dictionary, tints: Dictionary,
                     random: RandomNumberGenerator) -> void:
 for site in sites:
  var species: StringName = site.species
  var center: Vector2 = site.point
  var spread: float = site.spread
  var colors: Array = LITTER_TONES[species]
  var count := 68 if spread>3.0 else 28
  for index in count:
   var radial := Vector2.from_angle(random.randf_range(-PI,PI))
   var point := center+radial*spread*sqrt(random.randf_range(.10,1.0))
   var contact: Transform3D = surface_at.call(point)
   if contact.origin.y < .022:
    continue
   var age := .5+.5*sin(index*2.39996+center.x*1.75+center.y*.81)
   var scale := random.randf_range(.066,.169)
   var axes := Vector3(random.randf_range(.81,1.23),lerpf(.94,.53,age),random.randf_range(.76,1.17))*scale
   var frame := _grounded(contact,axes,lerpf(.007,.004,age))
   placements[species].append(frame)
   var tone: Color = colors[random.randi_range(0,colors.size()-1)]
   var damp := 1.0-smoothstep(.048,.55,contact.origin.y)
   tints[species].append(tone.lerp(Color("#594638"),.56*age).darkened(.13*damp))

func _litter_mesh(species: StringName) -> ArrayMesh:
 var surface := Forms.start()
 if species in [Trees.MAPLE,Trees.SUGAR_MAPLE,Trees.TULIP,Trees.SYCAMORE,Trees.COTTONWOOD,Trees.BEECH]:
  Trees.lobed_leaf(surface,species,Vector3.ZERO,Vector3(.18,.08,1.02),Vector3(1,0,-.16),Color.WHITE)
 elif species==Trees.BASSWOOD:
  Trees.Shoots.deciduous_litter(surface,species,Vector3.ZERO,Vector3(.04,.048,1.02),Color.WHITE)
 elif species==Trees.HICKORY:
  var stem := Vector3(.06,.025,.64)
  Forms.tube(surface,[Vector3.ZERO,stem],[.008,.003],Color.WHITE.darkened(.25),4)
  for row in 2:
   var joint := stem*(.32+row*.39)
   for side: float in [-1.0,1.0]:
    var heading := Vector3(side*(.29+row*.05),.035,.33+row*.05)
    Forms.leaflet(surface,joint,joint+heading,heading.cross(Vector3.UP),.064+.015*row,.030,Color.WHITE)
  Forms.leaflet(surface,stem,Vector3(.095,.067,1.06),Vector3.RIGHT,.09,.033,Color.WHITE)
 elif species in Trees.CONIFERS:
  for fan in 3:
   var base := Vector3((fan-1)*.24,.005*fan,.22*sin(fan*2.4))
   var direction := Vector3(cos(fan*2.75),0,sin(fan*2.75))
   var across := Vector3(-direction.z,0,direction.x)
   for needle in range(-2,3):
    var length := (.69 if species==Trees.PINE else .41)+.13*cos(fan+needle)
    var tip := base+direction*length+across*needle*.077
    var width := .049 if species==Trees.CEDAR else .014
    Forms.leaflet(surface,base,tip,across,width,.026,Color.WHITE.darkened(.043*absf(needle)))
 else:
  var edge := [0.0,.19,.32,.29,.24,.16,0.0]
  match species:
   Trees.OAK: edge = [0.0,.22,.12,.36,.19,.39,.18,.24,0.0]
   Trees.WILLOW: edge = [0.0,.091,.126,.122,.097,.06,0.0]
   Trees.BEECH: edge = [0.0,.12,.23,.21,.32,.28,.34,.29,.28,.19,.18,.08,0.0]
  var prev := Vector3.ZERO
  for index in range(1,edge.size()):
   var t := float(index)/(edge.size()-1)
   var crease := Vector3(.063*sin(PI*t),.076*sin(PI*t),t)
   for side: float in [-1.0,1.0]:
    var shade := Color.WHITE.darkened(.16 if side<0.0 else .02)
    var a := prev+Vector3(side*float(edge[index-1]),-.012,0)
    var b := crease+Vector3(side*float(edge[index]),-.018,.023*side*sin(t*PI))
    Forms.triangle(surface,prev,a,b,shade)
    Forms.triangle(surface,prev,b,crease,shade)
   prev = crease
 return Forms.finish(surface)

func _waterline_debris() -> void:
 var stones := []
 var wood := []
 var stone_colors := PackedColorArray()
 var wood_colors := PackedColorArray()
 for bar in 35:
  var angle := bar*TAU/35.0+rng.randf_range(-.09,.09)
  var bank: Vector2 = shoreline_at.call(angle)
  var tangent := (Vector2(shoreline_at.call(angle+.08))-bank).normalized()
  var cross_bank := tangent.orthogonal()
  var edge: Transform3D = surface_at.call(bank)
  var gradient := -Vector2(edge.basis.y.x,edge.basis.y.z)/edge.basis.y.y
  bank += gradient.normalized()*clampf((-.036-edge.origin.y)/maxf(.14,gradient.length()),-1.35,1.35)
  var stone_tone := Color("#596358").lerp(Color("#847760"),rng.randf())
  for index in rng.randi_range(29,51):
   var point := bank+tangent*rng.randfn(0,1.42)+cross_bank*rng.randfn(0,.68)
   var contact: Transform3D = surface_at.call(point)
   if contact.origin.y < -.52 or contact.origin.y > .29:
    continue
   var size := lerpf(.034,.37,pow(rng.randf(),2.42))
   var axes := Vector3(size,size*rng.randf_range(.48,.72),size*rng.randf_range(.78,1.46))
   stones.append(_grounded(contact,axes,axes.y*.11))
   var wet := 1.0-smoothstep(-.07,.18,contact.origin.y)
   var hue := stone_tone.lerp(Color("#ad9c82"),rng.randf_range(.0,.47))
   stone_colors.append(hue.darkened(.27*wet))
  for index in rng.randi_range(2,6):
   var point := bank+tangent*rng.randfn(0,2.02)+cross_bank*rng.randfn(0,1.44)
   var contact: Transform3D = surface_at.call(point)
   if contact.origin.y < -.08 or contact.origin.y > .56:
    continue
   var size := rng.randf_range(.32,1.24)
   var alignment := atan2(tangent.y,tangent.x)+rng.randf_range(-.37,.37)
   var twist := Basis(Vector3.UP,-alignment)*Basis(Vector3.BACK,-PI*.5)
   var axes := Vector3(rng.randf_range(.63,.92),size,rng.randf_range(.59,.89))
   var frame := Transform3D((contact.basis*twist).scaled_local(axes),contact.origin+contact.basis.y*.019)
   wood.append(frame)
   wood_colors.append(Color("#594b3a").lerp(Color("#9a8770"),rng.randf()))
 var cobble := Stone.rock_mesh(0,.24,1,Vector3(.48,.38,.53))
 _batch(&"ShorePebbleBars",cobble,_material(Color.WHITE),stones,stone_colors)
 var weathered := _material(Color.WHITE)
 weathered.albedo_texture = bark_color
 const BASE := .052
 const TIP := .023
 const LENGTH := 1.13
 var drift := Deadwood.mesh(LENGTH,BASE,TIP,693,.92)
 var driftwood := _batch(&"WaterlineDriftwood",drift,deadwood_bark if deadwood_bark else weathered,wood,wood_colors)
 Deadwood.configure(driftwood,LENGTH,BASE,TIP,.92,.21)

func _stranded_leaves(detail: Node3D) -> void:
 if not pond_shoreline_at.is_valid() or not waterline_point.is_valid():
  return
 var material := _material(Color.WHITE)
 material.roughness = .72
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 var fragments := Forms.start()
 Forms.leaflet(fragments,Vector3(-.14,0,-.30),Vector3(.07,.065,.47),Vector3.RIGHT,
  .16,.065,Color("#997d54"))
 Forms.leaflet(fragments,Vector3(.12,.035,-.15),Vector3(.31,.052,.30),Vector3.RIGHT,
  .092,.031,Color("#72674a"))
 Forms.leaflet(fragments,Vector3(-.21,.021,.14),Vector3(-.37,.042,.64),Vector3.RIGHT,
  .073,.039,Color("#806543"))
 Forms.tube(fragments,[Vector3(.04,.02,-.58),Vector3(.04,.02,-.14),Vector3(.22,.038,.54)],
  [.031,.023,.009],Color("#b49c69"),4)
 var mesh := Forms.finish(fragments)
 for large: bool in [false,true]:
  var label := &"LakeShoreWrack" if large else &"PondShoreWrack"
  var center := lake_center if large else Vector2.ZERO
  var bank_at := shoreline_at if large else pond_shoreline_at
  var sectors := [.59,1.67,2.97,3.48,4.84,5.52] if large else [.34,1.55,2.93,4.29,5.46]
  var deposits: Array[Transform3D] = []
  var shades := PackedColorArray()
  for angle: float in sectors:
   var bank: Vector2 = bank_at.call(angle)
   var tangent := bank.direction_to(bank_at.call(angle+.045))
   var cross_bank := tangent.orthogonal()
   var height := rng.randf_range(.066,.132) if large else rng.randf_range(.036,.074)
   var strip: Vector2 = waterline_point.call(center,bank,height)
   for index in (60 if large else 28):
    var along := rng.randfn(0,.91 if large else .31)
    var across := rng.randfn(0,.17 if large else .066)+.037*sin(along*4.0)
    var at := strip+tangent*along+cross_bank*across
    var contact: Transform3D = surface_at.call(at)
    if contact.origin.y<.018 or contact.origin.y>(.21 if large else .119):
     continue
    var size := rng.randf_range(.055,.119)
    var turn := Basis(Vector3.UP,atan2(tangent.x,tangent.y)+rng.randf_range(-1.04,1.04))
    var axes := Vector3(rng.randf_range(.70,1.16),.52,1)*size
    var frame := Transform3D((contact.basis*turn).scaled_local(axes),contact.origin+contact.basis.y*.003)
    deposits.append(frame)
    shades.append(Color("#a7a088").lerp(Color.WHITE,rng.randf()))
  wrack_sites[label] = deposits
  _batch(label,mesh,material,deposits,shades)
 _creek_wrack(detail,mesh,material)

func _vernal_pool_litter(detail: Node3D) -> void:
 var material := _material(Color.WHITE)
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 var leaves := RandomNumberGenerator.new()
 leaves.seed = 674259
 for species: StringName in [Trees.OAK,Trees.SUGAR_MAPLE]:
  var placements: Array[Transform3D] = []
  var tones := PackedColorArray()
  for sector in 18:
   var bank: Vector2 = pond_shoreline_at.call((sector+leaves.randf_range(-.34,.34))*TAU/18.0)
   var tangent := bank.normalized().orthogonal()
   for index in 22:
    var at := bank*leaves.randf_range(.72,1.12)+tangent*leaves.randfn(0.0,.21)
    var contact: Transform3D = surface_at.call(at)
    if contact.origin.y<-.53 or contact.origin.y>.13:
     continue
    var axes := Vector3(.88,.48,1.0)*leaves.randf_range(.051,.117)
    var turn := Basis(Vector3.UP,leaves.randf_range(0.0,TAU))
    placements.append(Transform3D((contact.basis*turn).scaled_local(axes),contact.origin+contact.basis.y*.004))
    var tone := Color("#493a2d").lerp(Color("#8a704c"),leaves.randf())
    tones.append(tone.darkened(.20*(1.0-smoothstep(-.25,.07,contact.origin.y))))
  _batch(StringName("VernalLitter%s" % species),_litter_mesh(species),material,placements,tones,detail)

func _creek_wrack(detail: Node3D, mesh: Mesh, material: Material) -> void:
 var deposits: Array[Transform3D] = []
 var shades := PackedColorArray()
 var creek_rng := RandomNumberGenerator.new()
 creek_rng.seed = 65237
 for site: Vector2 in CREEK_DEPOSITS:
  var count := 0
  for index in 90:
   var x := site.x+creek_rng.randf_range(-.57,.57)
   var side := site.y*creek_rng.randf_range(.75,1.16)
   var point := Vector2(x,Creek.center(x)+side*Creek.width(x))
   var bed: Transform3D = surface_at.call(point)
   var above := bed.origin.y-Creek.grade(x)
   if above<.015 or above>.086 or bed.basis.y.y<.68:
    continue
   var downstream := Vector2(1.0,Creek.center(x+.5)-Creek.center(x-.5)).normalized()
   var angle := atan2(downstream.x,downstream.y)+creek_rng.randf_range(-.46,.46)
   var width := creek_rng.randf_range(.042,.085)
   var axes := Vector3(.72,.50,1.18)*width
   var flow := bed.basis*Basis(Vector3.UP,angle)
   deposits.append(Transform3D(flow.scaled_local(axes),bed.origin+bed.basis.y*.003))
   shades.append(Color("#75674e").lerp(Color("#c0a585"),creek_rng.randf()))
   count += 1
   if count==4:
    break
 wrack_sites[&"CreekWrack"] = deposits
 _batch(&"CreekWrack",mesh,material,deposits,shades,detail)

func _tree_fall(detail: Node3D) -> void:
 var acorns: Array[Transform3D] = []
 var cones: Array[Transform3D] = []
 var acorn_colors := PackedColorArray()
 var cone_colors := PackedColorArray()
 for site in tree_sites:
  if site.species!=Trees.OAK and site.species!=Trees.PINE:
   continue
  var acorn: bool = site.species==Trees.OAK
  var center: Vector2 = site.point
  var count := 24 if float(site.spread)>3.0 else 11
  for index in count:
   var heading := Vector2.from_angle(rng.randf_range(-PI,PI))
   var point := center+heading*float(site.spread)*rng.randf_range(.28,.88)
   var bed: Transform3D = surface_at.call(point)
   if bed.basis.y.y<.76 or bed.origin.y<.073 or Creek.bank_distance(point)<1.18:
    continue
   var size := rng.randf_range(.75,1.18)
   var axes := Vector3(1.0,.92,1.14)*size
   var pose := _grounded(bed,axes,0.0)
   var tone := Color("#b8a287").lerp(Color("#fff6de"),rng.randf())
   if acorn:
    acorns.append(pose)
    acorn_colors.append(tone)
   else:
    cones.append(pose)
    cone_colors.append(tone)
 var surface := Forms.start()
 Forms.cluster(surface,Vector3(0,.009,.0018),Vector3(.0077,.0079,.0128),9.41,Color("#a37143"),12,6)
 Forms.cluster(surface,Vector3(0,.009,-.0091),Vector3(.0087,.0087,.0054),.83,Color("#6c6548"),12,5)
 for index in 14:
  var angle := float(index)*TAU/14.0
  var knob := Vector3(cos(angle)*.0075,.009+sin(angle)*.0073,-.0075+.0013*sin(index*2.1))
  Forms.cluster(surface,knob,Vector3(.0012,.0012,.0017),index,Color("#766a49"),5,2)
 _batch(&"WhiteOakAcorns",Forms.finish(surface),_material(Color.WHITE),acorns,acorn_colors,detail)
 surface = Forms.start()
 Forms.tube(surface,[Vector3(0,.023,-.077),Vector3(-.005,.026,-.031),
  Vector3(.004,.032,.036),Vector3(.014,.025,.074)],[.0055,.0096,.009,.004],Color("#5a422d"),8,.95)
 for row in 9:
  var along := -.058+.0143*row
  var radius := .023+.005*sin(row*.64)-.013*smoothstep(5.1,8.2,float(row))
  for scale_index in 6:
   var angle := scale_index*TAU/6.0+row*.47
   var radial := Vector3(cos(angle),sin(angle),0)
   var base := Vector3(.01*float(row)/8.0,.030,along)+radial*radius*.35
   var tip := base+radial*radius*.76+Vector3.BACK*.014
   var tint := Color("#785638").lerp(Color("#b29a78"),.29+.24*sin(angle*2.2+row*1.7))
   var side := radial.cross(Vector3.BACK)
   var shoulder := base.lerp(tip,.53)+radial*.004
   var ridge := shoulder+radial*.004
   var left := shoulder+side*.0095
   var right := shoulder-side*.0095
   Forms.triangle(surface,base,left,ridge,tint.darkened(.13))
   Forms.triangle(surface,base,ridge,right,tint.darkened(.19))
   Forms.triangle(surface,ridge,left,tip,tint.lightened(.17))
   Forms.triangle(surface,ridge,tip,right,tint.lightened(.07))
   Forms.triangle(surface,left,right,tip,tint.darkened(.31))
 var scale_material := _material(Color.WHITE)
 scale_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 _batch(&"WhitePineCones",Forms.finish(surface),scale_material,cones,cone_colors,detail)

func _fallen_fragments(detail: Node3D) -> void:
 var twigs := Forms.start()
 var bark := Forms.start()
 for path in log_paths:
  var across := path[0].direction_to(path[1]).orthogonal()
  for index in 38:
   var point := path[0].lerp(path[1],rng.randf())+across*rng.randf_range(-.94,.94)
   var bed: Transform3D = surface_at.call(point)
   if bed.origin.y<.045 or bed.basis.y.y<.71:
    continue
   var direction := Vector2.from_angle(rng.randf_range(-PI,PI))
   var size := rng.randf_range(.045,.167)
   if index%3!=0:
    _bark_flake(bark,point,direction,size)
    continue
   var end := point+direction*(size*2.1)
   var fork := point.lerp(end,.58)+direction.orthogonal()*size*.68
   var thick := size*.085
   var start := _surface_vertex(point,thick*.47)
   var middle := _surface_vertex(point.lerp(end,.51),thick*.75)
   var tip := _surface_vertex(end,.004)
   var split := _surface_vertex(fork,thick*.55)
   var tone := Color("#64533e").lerp(Color("#937b57"),rng.randf())
   Forms.tube(twigs,[start,middle,tip],[thick,thick*.72,thick*.16],tone,7,.77,.12)
   Forms.tube(twigs,[middle,split],[thick*.48,thick*.12],tone,6,.81)
   Forms.cluster(twigs,start,Vector3.ONE*thick*.63,index,tone.lightened(.15),6,3)
 var twig_material: Material = _material(Color.WHITE)
 if deadwood_bark is ShaderMaterial:
  twig_material = deadwood_bark.duplicate()
  twig_material.set_shader_parameter("tube_uv",true)
  twig_material.set_shader_parameter("bark_profile",Vector4(2.0,5.2,.31,.46))
 _floor_mesh(detail,&"FallenTwigs",Forms.finish(twigs,null,true),twig_material)
 var material := _material(Color.WHITE)
 material.albedo_texture = bark_color
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 _floor_mesh(detail,&"BarkFlakes",Forms.finish(bark),material)

func _bark_flake(surface: SurfaceTool, point: Vector2, direction: Vector2, size: float) -> void:
 var edge := PackedVector3Array()
 var cross := direction.orthogonal()
 var center := _surface_vertex(point,size*.11)
 for corner in 7:
  var around := Vector2.from_angle(corner*TAU/7)
  var reach := size*rng.randf_range(.37,.63)
  var offset := reach*(direction*around.x+cross*around.y*.44)
  edge.append(_surface_vertex(point+offset,rng.randf_range(.008,.065)*size+.0024))
 var tone := Color("#66513f").lerp(Color("#a38d67"),rng.randf())
 for corner in edge.size():
  surface.set_color(tone.lightened(.10*sin(corner*.92)))
  for at: Vector3 in [center,edge[corner],edge[(corner+1)%edge.size()]]:
   var offset := Vector2(at.x,at.z)-point
   surface.set_uv(Vector2(.33+offset.dot(cross)*7.0,.65+offset.dot(direction)*4.5))
   surface.add_vertex(at)

func _moss_colonies(detail: Node3D) -> void:
 var surface := Forms.start()
 for path in log_paths:
  var cross := path[0].direction_to(path[1]).orthogonal()
  for index in 10:
   var point := path[0].lerp(path[1],rng.randf())+cross*rng.randf_range(-.68,.68)
   _moss_cushion(surface,point,.25,.026)
 for index in range(0,tree_sites.size(),4):
  var site := tree_sites[index]
  var center: Vector2 = site.point
  var direction := Vector2.from_angle(rng.randf_range(-PI,PI))
  var point := center+direction*rng.randf_range(.44,1.05)
  for fleck in 3:
   _moss_cushion(surface,point+direction.orthogonal()*float(fleck-1)*.22,.17,.018)
 for site: Vector2 in CREEK_DEPOSITS:
  for index in 7:
   var x := site.x+rng.randf_range(-.93,.93)
   var distance := Creek.width(x)*site.y*rng.randf_range(1.06,1.42)
   var point := Vector2(x,Creek.center(x)+distance)
   _moss_cushion(surface,point,.23,.028)
 var material := ShaderMaterial.new()
 material.shader = preload("res://shaders/woodland_moss.gdshader")
 if moss_texture:
  material.set_shader_parameter("moss_texture",moss_texture)
 _floor_mesh(detail,&"MossCushions",Forms.finish(surface),material)

func _moss_cushion(surface: SurfaceTool, center: Vector2, scale: float, loft: float) -> void:
 var bed: Transform3D = surface_at.call(center)
 var level := Creek.grade(center.x) if Creek.bank_distance(center)<1.56 else 0.0
 if bed.origin.y<level+.061 or bed.basis.y.y<.73 or float(trail_distance.call(center))<1.63:
  return
 var phase := rng.randf_range(0,TAU)
 var extent := Vector2(1.0,rng.randf_range(.52,1.05))*scale*rng.randf_range(.69,1.55)
 var tint := Color("#30432a").lerp(Color("#546536"),rng.randf_range(.13,.91))
 const SIDES := 13
 const RINGS := 4
 var samples := PackedVector3Array([bed.origin+Vector3.UP*loft])
 for row in range(1,RINGS+1):
  var radius := float(row)/RINGS
  for side in SIDES:
   var angle := side*TAU/SIDES
   var scallop := .91+.19*sin(angle*3.0+phase)+.10*cos(angle*7.0-phase)
   var offset := (Vector2.from_angle(angle)*extent).rotated(phase)*radius*scallop
   var height := .0038+loft*(1.0-smoothstep(.12,1.0,radius))*(.79+.21*cos(angle*5.0+phase))
   samples.append(_surface_vertex(center+offset,height))
 for side in SIDES:
  var next := (side+1)%SIDES
  for index: int in [0,1+side,1+next]:
   _moss_corner(surface,samples[index],0.0 if index==0 else 1.0/RINGS,tint,phase)
  for row in range(1,RINGS):
   var first := 1+(row-1)*SIDES
   var second := first+SIDES
   for index: int in [first+side,second+side,first+next,first+next,second+side,second+next]:
    var radius := float(row if index<second else row+1)/RINGS
    _moss_corner(surface,samples[index],radius,tint,phase)

func _moss_corner(surface: SurfaceTool, at: Vector3, radius: float, tint: Color, phase: float) -> void:
 surface.set_color(tint)
 surface.set_uv(Vector2(at.x,at.z))
 surface.set_uv2(Vector2(radius,phase))
 surface.add_vertex(at)

func _surface_vertex(point: Vector2, lift: float) -> Vector3:
 var contact: Transform3D = surface_at.call(point)
 return contact.origin+Vector3.UP*lift

func _floor_mesh(parent: Node3D, label: StringName, mesh: ArrayMesh, material: Material) -> void:
 var detail := MeshInstance3D.new()
 detail.name = label
 detail.mesh = mesh
 detail.material_override = material
 detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(detail)

func _material(color: Color) -> StandardMaterial3D:
 var result := StandardMaterial3D.new()
 result.albedo_color = color
 result.vertex_color_use_as_albedo = true
 result.roughness = .94
 return result

func _grounded(contact: Transform3D, axes: Vector3, offset: float) -> Transform3D:
 var twist := Basis(Vector3.UP,rng.randf_range(-PI,PI))
 return Transform3D((contact.basis*twist).scaled_local(axes),contact.origin+contact.basis.y*offset)

func _batch(label: StringName, mesh: Mesh, material: Material, transforms: Array,
 colors: PackedColorArray, parent: Node3D = self) -> MultiMeshInstance3D:
 var batch := MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.use_colors = true
 batch.mesh = mesh
 batch.instance_count = transforms.size()
 for index in transforms.size():
  batch.set_instance_transform(index,transforms[index])
  batch.set_instance_color(index,colors[index])
 var instance := MultiMeshInstance3D.new()
 instance.name = label
 instance.multimesh = batch
 instance.material_override = material
 instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(instance)
 return instance
