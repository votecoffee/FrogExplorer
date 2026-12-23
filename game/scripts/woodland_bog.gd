extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const Pitcher = preload("res://scripts/woodland_pitcher.gd")
const Sundew = preload("res://scripts/woodland_sundew.gd")
const Shrubs = preload("res://scripts/woodland_bog_shrubs.gd")
const Tamarack = preload("res://scripts/woodland_tamarack.gd")
const BlackSpruce = preload("res://scripts/woodland_black_spruce.gd")
const Clubmoss = preload("res://scripts/woodland_clubmoss.gd")
const Moss = preload("res://scripts/woodland_sphagnum.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const Bladderwort = preload("res://scripts/woodland_bladderwort.gd")
const Cottongrass = preload("res://scripts/woodland_cottongrass.gd")

const CENTER := Vector2(16.75,-40.33)
const REGION := Rect2(7.8,-54.0,17.2,17.85)
const RADII := Vector2(3.16,2.14)
const TILT := -.19
const HUMMOCKS := [
 Vector4(14.35,-39.73,.68,.18),Vector4(15.54,-39.01,.72,.16),Vector4(17.09,-38.69,.61,.14),
 Vector4(18.15,-39.18,.73,.16),Vector4(19.17,-40.12,.88,.19),Vector4(18.74,-41.31,.76,.17),
 Vector4(16.80,-41.89,.79,.18),Vector4(15.26,-41.71,.60,.16),Vector4(14.53,-40.84,.86,.16),
 Vector4(17.86,-40.57,.99,.31),Vector4(15.81,-39.60,.81,.24),
 Vector4(14.1,-44.6,.86,.28),Vector4(16.5,-45.9,1.02,.33),
 Vector4(12.3,-46.2,.82,.27),Vector4(15.1,-49.0,1.04,.29),Vector4(18.7,-46.3,.92,.26)
]

const TAMARACK_SITES := [
 [Vector4(18.5,-43.0,.41,1.0),Vector4(11.5,-48.0,2.93,.92)],
 [Vector4(14.0,-39.0,1.86,.97),Vector4(18.0,-49.0,4.12,1.08)]
]
const SPRUCE_SITES := [
 [Vector4(11.590,-43.79,1.10,1.00),Vector4(13.415,-48.79,.67,.94),Vector4(19.255,-47.79,2.37,.97)],
 [Vector4(12.685,-41.79,2.00,.83),Vector4(16.700,-49.79,5.25,1.01),Vector4(19.255,-40.79,3.40,.97)]
]
const CLUBMOSS_BANK := Vector2(.013,.078)
const MOSS_DETAIL_RANGE := 18.0
const CLUBMOSS_BEDS := [Vector2(14.80,-39.04),Vector2(18.16,-40.55),
 Vector2(13.88,-42.64),Vector2(15.62,-42.77)]
const PEAT_EDGES := [Vector2(14.84,-40.02),Vector2(15.47,-39.43),
 Vector2(17.12,-39.02),Vector2(15.75,-41.63),Vector2(16.97,-41.52),
 Vector2(14.48,-42.77),Vector2(12.71,-43.77),Vector2(17.30,-44.77),
 Vector2(12.84,-46.77),Vector2(13.31,-47.77)]
const MARGIN_LOG := [Vector2(16.55,-43.13),Vector2(18.05,-42.86)]
const BLADDERWORT_FREEBOARD := .003
const BLADDERWORT_CLEARANCE := .019
const BLADDERWORT_COVES := [
 Vector3(15.10,-40.31,.69),Vector3(15.74,-41.03,.70),Vector3(17.15,-41.21,.74),
 Vector3(17.96,-39.91,.73),Vector3(16.54,-39.57,.66),
 Vector3(15.86,-44.71,.84),Vector3(14.32,-45.72,.89)
]
const COTTONGRASS_BANK := Vector2(.019,.218)
const COTTONGRASS_PATCHES := [
 Vector3(18.42,-39.79,.82),Vector3(17.23,-38.90,.65),Vector3(14.91,-39.50,.76),
 Vector3(14.53,-41.30,.73),Vector3(17.35,-42.16,.78),Vector3(18.69,-45.18,1.10),
 Vector3(12.48,-43.94,1.02),Vector3(13.13,-47.73,1.00)
]

static func basin_radius(point: Vector2) -> float:
 var scale := (point-CENTER).rotated(-TILT)/RADII
 var angle := scale.angle()
 var edge := 1.0+.11*sin(3.0*angle+.47)+.068*cos(5.0*angle-1.1)
 var lobe := (point-Vector2(15.3,-45.7)).rotated(.32)/Vector2(4.4,4.5)
 return minf(scale.length()/edge,lobe.length()/(1.0+.07*sin(lobe.angle()*3.0)))

static func contains_surface(point: Vector2) -> bool:
 return REGION.has_point(point) and basin_radius(point)<1.12

static func height_at(point: Vector2, terrain: float) -> float:
 if not REGION.has_point(point):
  return terrain
 var radius := basin_radius(point)
 if radius>1.72:
  return terrain
 var bed := -.25+.48*smoothstep(.24,1.05,radius)
 bed += .025*sin(point.x*4.3+point.y*2.9)+.016*cos(point.x*7.4-point.y*4.2)
 for hummock: Vector4 in HUMMOCKS:
  var reach := point.distance_to(Vector2(hummock.x,hummock.y))/hummock.z
  bed += hummock.w*(1.0-smoothstep(.16,1.0,reach))
 return lerpf(bed,terrain,smoothstep(1.06,1.72,radius))

static func mat_cover(point: Vector2) -> float:
 if not REGION.has_point(point):
  return 0.0
 return 1.0-smoothstep(.95,1.23,basin_radius(point))

static func pitcher_layout(terrain_at: Callable) -> Array[Transform3D]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 74186
 var poses: Array[Transform3D] = []
 for hummock: Vector4 in HUMMOCKS:
  var limit := rng.randi_range(2,5)
  var planted := 0
  for candidate in 28:
   var spread := Vector2.from_angle(rng.randf_range(0.0,TAU))*hummock.z*rng.randf_range(.29,.83)
   var point := Vector2(hummock.x,hummock.y)+spread
   var soil: Transform3D = terrain_at.call(point)
   if soil.origin.y<.060 or soil.origin.y>.36 or soil.basis.y.y<.73 or mat_cover(point)<.40:
    continue
   if poses.any(func(pose: Transform3D) -> bool: return pose.origin.distance_squared_to(soil.origin)<.092):
    continue
   # Keep the cups upright on sloping moss so their pooled rainwater stays level.
   var yaw := rng.randf_range(0.0,TAU)
   var size := rng.randf_range(.72,1.22)
   poses.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),soil.origin-Vector3.UP*.008))
   planted += 1
   if planted==limit:
    break
 return poses

static func plant(parent: Node3D, terrain_at: Callable, batch_at: Callable, reflection_layer: int,
                   open_bog: Callable, bark: Material, trail_cover: Callable,
                   floating_skin: Material, canopy_skin: Material) -> void:
 var habitat := Node3D.new()
 habitat.name = "SphagnumBog"
 parent.add_child(habitat)
 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.039)
 leaves.set_shader_parameter("leaf_gloss",.40)
 leaves.set_shader_parameter("pitcher_veins",true)
 var plants := pitcher_layout(terrain_at)
 for variant in 3:
  var poses: Array[Transform3D] = []
  for index in range(variant,plants.size(),3):
   poses.append(plants[index])
  if poses.is_empty():
   continue
  var label := StringName("PurplePitcherPlant" if variant==0 else "PurplePitcherPlant_%d"%(variant+1))
  var stand: MultiMeshInstance3D = batch_at.call(habitat,label,Pitcher.rosette(leaves,variant),poses,Pitcher.SPECIES)
  stand.layers |= reflection_layer
  stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 var mat := _moss(habitat,terrain_at,batch_at,reflection_layer)
 var sundews := _sundews(habitat,terrain_at,batch_at,reflection_layer,plants,mat,open_bog)
 var cranberries := _cranberries(terrain_at,mat,sundews,plants,open_bog)
 _shrub_batches(habitat,batch_at,reflection_layer,Shrubs.CRANBERRY,cranberries)
 # Keep taller shrubs clear of the trail and viewing deck.
 var open_shrub_site := func(point: Vector2) -> bool:
  return bool(open_bog.call(point)) and float(trail_cover.call(point))<.83
 var leatherleaf := _leatherleaf(terrain_at,open_shrub_site,plants,sundews,cranberries)
 _shrub_batches(habitat,batch_at,reflection_layer,Shrubs.LEATHERLEAF,leatherleaf)
 var laurels := _laurels(terrain_at,mat,sundews,plants+cranberries+leatherleaf,open_shrub_site)
 _shrub_batches(habitat,batch_at,reflection_layer,Shrubs.BOG_LAUREL,laurels)
 _clubmoss(habitat,terrain_at,batch_at,reflection_layer,open_bog,
  plants+cranberries+leatherleaf+laurels,mat+sundews)
 _tamaracks(habitat,terrain_at,batch_at,reflection_layer,open_bog)
 _black_spruces(habitat,terrain_at,batch_at,reflection_layer,open_bog,trail_cover,bark,canopy_skin)
 _peat_edges(habitat,terrain_at,trail_cover,batch_at,reflection_layer,sundews)
 _margin_deadfall(habitat,terrain_at,bark,reflection_layer)
 _bladderwort(habitat,terrain_at,open_bog,trail_cover,batch_at,reflection_layer,floating_skin)
 _cottongrass(habitat,terrain_at,open_bog,trail_cover,batch_at,reflection_layer,
  plants+leatherleaf+laurels,sundews)

static func _cottongrass(habitat: Node3D, terrain_at: Callable, open_bog: Callable, trail_cover: Callable,
 batch_at: Callable, layer: int, taller: Array[Transform3D], sundews: PackedVector2Array) -> void:
 var blocked := sundews.duplicate()
 for pose in taller:
  blocked.append(Vector2(pose.origin.x,pose.origin.z))
 var planted := PackedVector2Array()
 var stages: Array[Array] = [[],[],[]]
 var rng := RandomNumberGenerator.new()
 rng.seed = 817169
 for site: Vector3 in COTTONGRASS_PATCHES:
  var center := Vector2(site.x,site.y)
  var start := rng.randf_range(0.0,TAU)
  var count := 0
  var limit := rng.randi_range(4,6)
  for attempt in 103:
   var point := center+Vector2.from_angle(start+attempt*2.399963)*site.z*sqrt(float(attempt)/102.0)
   if mat_cover(point)<.49 or not open_bog.call(point) or float(trail_cover.call(point))>.07:
    continue
   if _within(point,blocked,.24) or _within(point,planted,.138):
    continue
   var soil: Transform3D = terrain_at.call(point)
   if soil.origin.y<COTTONGRASS_BANK.x or soil.origin.y>COTTONGRASS_BANK.y or soil.basis.y.y<.84:
    continue
   var stage := Cottongrass.Stage.RIPE if count%4==0 else (count+planted.size())%stages.size()
   var rotation := Basis(Vector3.UP,rng.randf_range(0,TAU))
   var scale := Vector3.ONE*rng.randf_range(.78,1.14)
   stages[stage].append(Transform3D(rotation.scaled(scale),soil.origin))
   planted.append(point)
   count += 1
   if count==limit:
    break
 var skin := Plants.material()
 skin.set_shader_parameter("wind_strength",.089)
 skin.set_shader_parameter("leaf_gloss",.22)
 for stage: Cottongrass.Stage in Cottongrass.Stage.values():
  var label := StringName("%s_%02d"%[Cottongrass.SPECIES,stage])
  var stand: MultiMeshInstance3D = batch_at.call(habitat,label,Cottongrass.shoot(stage,skin),
   stages[stage],Cottongrass.SPECIES)
  if stand:
   stand.layers |= layer
   stand.visibility_range_end = 21.0
   stand.visibility_range_end_margin = 2.0

static func _bladderwort(habitat: Node3D, terrain_at: Callable, open_bog: Callable, trail_cover: Callable,
 batch_at: Callable, layer: int, skin: Material) -> void:
 var sprouts: Array[ArrayMesh] = []
 for form: Bladderwort.Form in Bladderwort.Form.values():
  sprouts.append(Bladderwort.sprig(form,skin))
 var rng := RandomNumberGenerator.new()
 rng.seed = 420181
 var forms: Array[Array] = [[],[],[]]
 var planted := PackedVector2Array()
 for site: Vector3 in BLADDERWORT_COVES:
  var center := Vector2(site.x,site.y)
  var phase := rng.randf_range(0.0,TAU)
  var count := 0
  for attempt in 73:
   var spread := Vector2.from_angle(phase+attempt*2.399963)*site.z*sqrt(float(attempt)/72.0)
   var point := center+spread
   if not contains_surface(point) or not open_bog.call(point) or float(trail_cover.call(point))>.09:
    continue
   if point.distance_squared_to(CENTER)<.61*.61 or _within(point,planted,.23):
    continue
   var form := rng.randi_range(0,forms.size()-1)
   var yaw := rng.randf_range(0.0,TAU)
   var scale := rng.randf_range(.75,1.07)
   var pose := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale),
    Vector3(point.x,BLADDERWORT_FREEBOARD,point.y))
   if not bladderwort_floats(pose*sprouts[form].get_aabb(),terrain_at):
    continue
   forms[form].append(pose)
   planted.append(point)
   count += 1
   if count==5:
    break
 for form in forms.size():
  var label := StringName("%s_%02d"%[Bladderwort.SPECIES,form])
  var batch: MultiMeshInstance3D = batch_at.call(habitat,label,sprouts[form],forms[form],Bladderwort.SPECIES)
  if batch:
   batch.layers |= layer
   batch.visibility_range_end = 18.0
   batch.visibility_range_end_margin = 1.7
   batch.set_meta("floating_poses",forms[form])

static func bladderwort_floats(box: AABB, terrain_at: Callable) -> bool:
 for across in 3:
  for along in 3:
   var check := Vector2(box.position.x+box.size.x*float(across)*.5,
    box.position.z+box.size.z*float(along)*.5)
   var bed: Transform3D = terrain_at.call(check)
   if bed.origin.y>box.position.y-BLADDERWORT_CLEARANCE:
    return false
 return true

static func _peat_edges(habitat: Node3D, terrain_at: Callable, trail_cover: Callable, batch_at: Callable,
 layer: int, sundews: PackedVector2Array) -> void:
 var surface := Forms.start()
 var fibres := Forms.start()
 var fringe: Array[Array] = [[],[]]
 var rng := RandomNumberGenerator.new()
 rng.seed = 944105
 var groups := 0
 var lower_pool_groups := 0
 var has_fibres := false
 var tones := [Color("#626444"),Color("#696849"),Color("#645439"),Color("#523b2c"),
  Color("#3c2f23"),Color("#3f3126")]
 for index in PEAT_EDGES.size():
  var center: Vector2 = PEAT_EDGES[index]
  var support: Transform3D = terrain_at.call(center)
  var grade := Vector2(-support.basis.y.x,-support.basis.y.z)
  if grade.length_squared()<.008:
   continue
  var uphill := grade.normalized()
  var along := uphill.orthogonal()
  var previous := PackedVector3Array()
  var previous_tones := PackedColorArray()
  var prior_offset := 0.0
  var segments := 0
  var width := rng.randf_range(.34,.58)
  for column in 33:
   var t := float(column)/32.0
   var at := center+along*lerpf(-width,width,t)+uphill*.039*sin(t*5.17+index)
   var best := .104
   var chosen := Vector2.INF
   var next_offset := prior_offset
   for check in range(-5,6):
    var offset := check*.027
    var point := at+uphill*offset
    var bed: Transform3D = terrain_at.call(point)
    var score := absf(bed.origin.y-.027)+.32*absf(offset-prior_offset)
    if score<best and absf(bed.origin.y-.027)<.043 and contains_surface(point) and float(trail_cover.call(point))<.11:
     chosen = point
     best = score
     next_offset = offset
   if not chosen.is_finite():
    previous.clear()
    continue
   prior_offset = next_offset
   var taper := pow(maxf(0.0,sin(PI*t)),.79)
   var row := _peat_section(chosen,uphill,taper,t*TAU+index,terrain_at)
   var row_tones := PackedColorArray()
   for band in tones.size():
    var variation := .075*sin(t*25.3+index+band*.29)+.051*sin(t*58.1+index*.81-band*.27)
    row_tones.append(tones[band].lightened(variation))
   if not previous.is_empty() and previous[2].distance_to(row[2])<.16:
    for band in range(1,row.size()):
     surface.set_color(previous_tones[band-1])
     surface.add_vertex(previous[band-1])
     surface.set_color(row_tones[band-1])
     surface.add_vertex(row[band-1])
     surface.set_color(previous_tones[band])
     surface.add_vertex(previous[band])
     surface.add_vertex(previous[band])
     surface.set_color(row_tones[band-1])
     surface.add_vertex(row[band-1])
     surface.set_color(row_tones[band])
     surface.add_vertex(row[band])
    segments += 1
    var lip := row[2].lerp(previous[2],.46)
    var face := row[3].lerp(previous[3],.46)
    if taper>.43 and lip.y>.015 and column%2==1:
     _peat_fibres(fibres,lip,face,uphill,along,rng)
     has_fibres = true
     if column%6==1 and not _within(Vector2(lip.x,lip.z),sundews,.105):
      var variant := 1 if (column+index)%4==0 else 0
      var root := row[1].lerp(row[2],rng.randf_range(.34,.69))
      var scale := Vector3(.34,.77,.30)*rng.randf_range(.68,1.24)
      var twist := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
      fringe[variant].append(Transform3D(twist.scaled_local(scale),root-Vector3.UP*.003))
   previous = row
   previous_tones = row_tones
  if segments>0:
   groups += 1
   lower_pool_groups += int(center.y<-42.5)
 if groups==0:
  return
 var bank := MeshInstance3D.new()
 bank.name = "FibrousPeatBanks"
 bank.mesh = Forms.finish(surface)
 var skin := ShaderMaterial.new()
 skin.shader = Deadwood.WET_ORGANIC_SHADER
 bank.material_override = skin
 bank.layers |= layer
 bank.set_meta("shore_patches",groups)
 bank.set_meta("lower_pool_patches",lower_pool_groups)
 habitat.add_child(bank)
 if has_fibres:
  var threads := MeshInstance3D.new()
  threads.name = "ExposedPeatFibres"
  threads.mesh = Forms.finish(fibres)
  threads.material_override = skin
  threads.layers |= layer
  threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  threads.visibility_range_end = 10.0
  threads.visibility_range_end_margin = 1.5
  habitat.add_child(threads)
 var moss_skin := _moss_material()
 for variant in fringe.size():
  var label := StringName("PeatFringe_%d"%variant)
  var tips: MultiMeshInstance3D = batch_at.call(habitat,label,Moss.cushion(variant*2,moss_skin),fringe[variant])
  if tips:
   tips.layers |= layer
   tips.visibility_range_end = MOSS_DETAIL_RANGE
   tips.visibility_range_end_margin = 2.0

static func _peat_section(at: Vector2, uphill: Vector2, taper: float, phase: float,
 terrain_at: Callable) -> PackedVector3Array:
 var form := .5+.32*sin(3.7*phase)+.18*cos(7.2*phase+.38)
 var cut := lerpf(.024,.067,form)*taper
 var bed: Transform3D = terrain_at.call(at)
 var row := PackedVector3Array()
 for point: Vector2 in [at+uphill*.155,at+uphill*.082,at-uphill*cut,
  at-uphill*cut*.63,at+uphill*.011,at-uphill*.139]:
  var ground: Transform3D = terrain_at.call(point)
  row.append(ground.origin-Vector3.UP*.009)
 var crown := lerpf(bed.origin.y,row[1].y+.009,.26)+.040*taper
 row[1].y += .027*taper
 row[2].y = lerpf(row[2].y,crown,taper)
 row[3].y = lerpf(row[3].y,crown-(.026+.016*form),taper)
 row[4].y = lerpf(row[4].y,crown-(.064+.011*form),taper)
 return row

static func _peat_fibres(surface: SurfaceTool, lip: Vector3, face: Vector3, uphill: Vector2, along: Vector2,
 rng: RandomNumberGenerator) -> void:
 var inward := Vector3(uphill.x,0,uphill.y)
 var sideways := Vector3(along.x,0,along.y)
 for fibre in rng.randi_range(3,6):
  var root := lip.lerp(face,rng.randf_range(.07,.48))+sideways*rng.randf_range(-.025,.025)
  var span := rng.randf_range(.020,.061)
  var bend := sideways*rng.randf_range(-.024,.024)
  var twist := inward*rng.randf_range(.004,.017)
  var end := root+Vector3.DOWN*span+bend-twist*.63
  var knee := root.lerp(end,.52)-twist
  var color := Color("#694c35").lerp(Color("#ae8c60"),rng.randf_range(.12,.79))
  var width := rng.randf_range(.00055,.00107)
  Forms.tube(surface,[root,knee,end],[width,width*.63,width*.21],color,4,1.0,.12)

static func _margin_deadfall(habitat: Node3D, terrain_at: Callable, bark: Material, layer: int) -> void:
 var root: Transform3D = terrain_at.call(MARGIN_LOG[0])
 var tip: Transform3D = terrain_at.call(MARGIN_LOG[1])
 var base := root.origin+Vector3.UP*.102
 var end := tip.origin+Vector3.UP*.036
 var profile := Vector4(base.distance_to(end),.139,.079,.89)
 const SEED := 50719
 var log := Deadwood.add_piece(habitat,"BogMarginDeadfall",base,end,profile,SEED,.51,bark,layer)
 log.create_convex_collision()
 var up := log.basis.inverse()*Vector3.UP
 var moss := MeshInstance3D.new()
 moss.name = "DeadfallMoss"
 moss.mesh = Deadwood.moss_cushions(profile,SEED,atan2(up.x,up.z))
 var moss_skin := ShaderMaterial.new()
 moss_skin.shader = preload("res://shaders/woodland_moss.gdshader")
 moss.material_override = moss_skin
 moss.layers |= layer
 log.add_child(moss)

static func _tamaracks(habitat: Node3D, terrain_at: Callable, batch_at: Callable,
                       reflection_layer: int, open_bog: Callable) -> void:
 var group := Node3D.new()
 group.name = "TamarackMargin"
 habitat.add_child(group)
 var roots := Forms.start()
 var ground := func(x: float,z: float) -> float:
  var support: Transform3D = terrain_at.call(Vector2(x,z))
  return support.origin.y
 for form in TAMARACK_SITES.size():
  var poses: Array[Transform3D] = []
  for site: Vector4 in TAMARACK_SITES[form]:
   var point := Vector2(site.x,site.y)
   var support: Transform3D = terrain_at.call(point)
   if not contains_surface(point) or not bool(open_bog.call(point)) or support.origin.y<.137:
    continue
   var foot := support.origin-Vector3.UP*.019
   var pose := Basis(Vector3.UP,site.z).scaled(Vector3.ONE*site.w)
   poses.append(Transform3D(pose,foot))
   var girth: float = Tamarack.TRUNK_RADII[form]*site.w
   Forms.roots(roots,foot,girth,5,int(point.x*173.0-point.y*97.0),ground,
    Color("#81746b"),Vector3(1.09,.73,1.28))
   var trunk := StaticBody3D.new()
   trunk.name = "TamarackTrunk_%d_%d"%[form,poses.size()]
   trunk.position = foot
   var cylinder := CylinderShape3D.new()
   cylinder.radius = girth*.86
   cylinder.height = Tamarack.HEIGHTS[form]*site.w*.70
   var contact := CollisionShape3D.new()
   contact.shape = cylinder
   contact.position.y = cylinder.height*.5
   trunk.add_child(contact)
   group.add_child(trunk)
  if not poses.is_empty():
   var label := Tamarack.SPECIES if form==0 else &"YoungTamarack"
   var stands: MultiMeshInstance3D = batch_at.call(group,label,Tamarack.prototype(form),poses,Tamarack.SPECIES)
   stands.layers |= reflection_layer
   stands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 if group.get_child_count()>0:
  var base := MeshInstance3D.new()
  base.name = "ShallowRoots"
  base.mesh = Forms.finish(roots)
  base.material_override = Tamarack.bark_material()
  base.layers |= reflection_layer
  group.add_child(base)

static func _black_spruces(habitat: Node3D, terrain_at: Callable, batch_at: Callable, layer: int,
 open_bog: Callable, trail_cover: Callable, bark: Material, canopy_skin: Material) -> void:
 var group := Node3D.new()
 group.name = "BlackSpruceMargin"
 habitat.add_child(group)
 var roots := Forms.start()
 var bark_skin := BlackSpruce.bark_material(bark)
 var ground := func(x: float,z: float) -> float:
  var soil: Transform3D = terrain_at.call(Vector2(x,z))
  return soil.origin.y
 for form in SPRUCE_SITES.size():
  var poses: Array[Transform3D] = []
  for site: Vector4 in SPRUCE_SITES[form]:
   var point := Vector2(site.x,site.y)
   var soil: Transform3D = terrain_at.call(point)
   if basin_radius(point)<.73 or not contains_surface(point) or not open_bog.call(point):
    continue
   if soil.origin.y<.139 or soil.basis.y.y<.77 or float(trail_cover.call(point))>.065:
    continue
   var foot := soil.origin-Vector3.UP*.013
   var axis := Basis(Vector3.UP,site.z).scaled(Vector3.ONE*site.w)
   poses.append(Transform3D(axis,foot))
   var radius: float = BlackSpruce.RADII[form]*site.w
   Forms.roots(roots,foot,radius,5,int(site.x*193.0-site.y*127.0),ground,
    Color("#777063"),Vector3(1.29,.67,.95))
   var trunk := StaticBody3D.new()
   trunk.name = "BlackSpruceTrunk_%d_%d"%[form,poses.size()]
   trunk.position = foot
   var cylinder := CylinderShape3D.new()
   cylinder.height = BlackSpruce.HEIGHTS[form]*site.w*.72
   cylinder.radius = radius*.82
   var contact := CollisionShape3D.new()
   contact.shape = cylinder
   contact.position.y = cylinder.height*.5
   trunk.add_child(contact)
   group.add_child(trunk)
  if not poses.is_empty():
   var mesh := BlackSpruce.prototype(form,bark_skin,canopy_skin)
   var label := StringName("BlackSpruce_%02d"%form)
   var trees: MultiMeshInstance3D = batch_at.call(group,label,mesh,poses,BlackSpruce.SPECIES)
   trees.layers |= layer
   trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
   for detail: MeshInstance3D in trees.get_children():
    detail.layers |= layer
 if group.get_child_count()>0:
  var root_mesh := MeshInstance3D.new()
  root_mesh.name = "ShallowRoots"
  root_mesh.mesh = Forms.finish(roots)
  root_mesh.material_override = bark_skin
  root_mesh.layers |= layer
  group.add_child(root_mesh)

static func _clubmoss(habitat: Node3D, terrain_at: Callable, batch_at: Callable, layer: int,
                      open_bog: Callable, taller: Array[Transform3D], moss: PackedVector2Array) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 876011
 var blocked := PackedVector2Array()
 for pose in taller:
  blocked.append(Vector2(pose.origin.x,pose.origin.z))
 var seeded := PackedVector2Array()
 var forms := [[],[],[]]
 var stages := [1,2,0,1,2]
 for center in CLUBMOSS_BEDS:
  var planted := 0
  var start := rng.randf_range(0,TAU)
  for attempt in 76:
   var spread := Vector2.from_angle(start+attempt*2.399963)*.34*sqrt(float(attempt)/76.0)
   var point: Vector2 = center+spread
   if mat_cover(point)<.72 or not bool(open_bog.call(point)) or _within(point,moss,.070):
    continue
   if _within(point,blocked,.146) or _within(point,seeded,.134):
    continue
   var support: Transform3D = terrain_at.call(point)
   if support.origin.y<CLUBMOSS_BANK.x or support.origin.y>CLUBMOSS_BANK.y or support.basis.y.y<.93:
    continue
   var contour := support.basis.y.cross(Vector3.UP)
   var yaw := -Vector2(contour.x,contour.z).angle()+rng.randf_range(-.79,.79)
   if rng.randf()<.5:
    yaw += PI
   var pose := Plants.planting_pose(support,yaw,rng.randf_range(.86,1.15),.0008)
   if not _runner_fits(pose,terrain_at):
    continue
   var stage: int = stages[seeded.size()%stages.size()]
   forms[stage].append(pose)
   seeded.append(point)
   planted += 1
   if planted==4:
    break

 var patch := Node3D.new()
 patch.name = "WetPeatClubmoss"
 habitat.add_child(patch)
 var skin := _moss_material()
 for variant in forms.size():
  if forms[variant].is_empty():
   continue
  var label := Clubmoss.SPECIES if variant==0 else StringName("%s_%d"%[Clubmoss.SPECIES,variant+1])
  var stand: MultiMeshInstance3D = batch_at.call(patch,label,Clubmoss.plant_mesh(variant,skin),
   forms[variant],Clubmoss.SPECIES)
  stand.layers |= layer

static func _runner_fits(pose: Transform3D, terrain_at: Callable) -> bool:
 for sample: Vector3 in Clubmoss.RUNNER_FOOTPRINT:
  var at := pose*sample
  var soil: Transform3D = terrain_at.call(Vector2(at.x,at.z))
  var clearance := at.y-soil.origin.y
  if soil.origin.y<.004 or clearance<-.0028 or clearance>.011:
   return false
 return true

static func _sundews(habitat: Node3D, terrain_at: Callable, batch_at: Callable, layer: int,
 pitchers: Array[Transform3D], moss: PackedVector2Array, open_bog: Callable) -> PackedVector2Array:
 var rng := RandomNumberGenerator.new()
 rng.seed = 154659
 var groups := [[],[],[],[]]
 var stages := [Sundew.GREEN,Sundew.RED,Sundew.BLOOM,Sundew.GREEN,Sundew.FRUIT,Sundew.RED]
 var spots := PackedVector2Array()
 var cushions: Array[Transform3D] = []
 var pitcher_feet := PackedVector2Array()
 for pitcher in pitchers:
  pitcher_feet.append(Vector2(pitcher.origin.x,pitcher.origin.z))
 for hummock: Vector4 in HUMMOCKS:
  var center := Vector2(hummock.x,hummock.y)
  var planted := 0
  var limit := rng.randi_range(4,7)
  for attempt in 110:
   var point := center+Vector2.from_angle(rng.randf_range(0.0,TAU))*hummock.z*rng.randf_range(.37,1.13)
   if not contains_surface(point) or mat_cover(point)<.75 or not bool(open_bog.call(point)):
    continue
   var soil: Transform3D = terrain_at.call(point)
   if soil.origin.y<.007 or soil.origin.y>.098 or soil.basis.y.y<.80:
    continue
   if not _within(point,moss,.127) or _within(point,pitcher_feet,.196) or _within(point,spots,.078):
    continue
   spots.append(point)
   var variant: int = stages[(spots.size()-1)%stages.size()]
   var turn := rng.randf_range(0.0,TAU)
   groups[variant].append(Plants.planting_pose(soil,turn,rng.randf_range(.79,1.09),.0015))
   cushions.append(_moss_pose(soil,turn+1.1,.50+.09*cos(turn)))
   planted += 1
   if planted>=limit:
    break
 for variant in groups.size():
  if groups[variant].is_empty():
   continue
  var label := Sundew.SPECIES if variant==0 else StringName("%s_%d"%[Sundew.SPECIES,variant+1])
  var stand: MultiMeshInstance3D = batch_at.call(habitat,label,Sundew.rosette(variant),
   groups[variant],Sundew.SPECIES)
  stand.layers |= layer
 if not cushions.is_empty():
  var cover: MultiMeshInstance3D = batch_at.call(habitat,&"SphagnumTufts_Sundew",
   Moss.cushion(0,_moss_material()),cushions)
  cover.layers |= layer
  cover.visibility_range_end = MOSS_DETAIL_RANGE
  cover.visibility_range_end_margin = 2.0
 return spots

static func _cranberries(terrain_at: Callable, moss: PackedVector2Array, sundews: PackedVector2Array,
 pitchers: Array[Transform3D], open_bog: Callable) -> Array[Transform3D]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 290617
 var poses: Array[Transform3D] = []
 var rooted := PackedVector2Array()
 var pitcher_feet := PackedVector2Array()
 for pitcher in pitchers:
  pitcher_feet.append(Vector2(pitcher.origin.x,pitcher.origin.z))
 for hummock: Vector4 in HUMMOCKS:
  var center := Vector2(hummock.x,hummock.y)
  var accepted := 0
  for attempt in 80:
   var point := center+Vector2.from_angle(rng.randf_range(0.0,TAU))*hummock.z*rng.randf_range(.28,.95)
   if basin_radius(point)>1.02 or not bool(open_bog.call(point)) or not _within(point,moss,.14):
    continue
   if _within(point,sundews,.138) or _within(point,pitcher_feet,.239) or _within(point,rooted,.218):
    continue
   var soil: Transform3D = terrain_at.call(point)
   if soil.origin.y<.043 or soil.origin.y>.185 or soil.basis.y.y<.89:
    continue
   rooted.append(point)
   poses.append(Plants.planting_pose(soil,rng.randf_range(0.0,TAU),rng.randf_range(.84,1.11),.003))
   accepted += 1
   if accepted==3:
    break
 return poses

static func _leatherleaf(terrain_at: Callable, open_bog: Callable,
 pitchers: Array[Transform3D], sundews: PackedVector2Array, cranberries: Array[Transform3D]) -> Array[Transform3D]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 432019
 var poses: Array[Transform3D] = []
 var stems := PackedVector2Array()
 var low_plants := sundews.duplicate()
 for pose in cranberries+pitchers:
  low_plants.append(Vector2(pose.origin.x,pose.origin.z))
 # Plant groups on the bog shoulder and leave breaks open into the pool.
 for angle: float in [-2.79,-2.44,-1.99,-1.58,-1.18,-.69,-.31,.22,.66,1.03,1.98,2.48,1.65]:
  var center := CENTER+(Vector2.from_angle(angle)*RADII*1.04).rotated(TILT)
  for attempt in 22:
   var point := center+Vector2.from_angle(rng.randf_range(0.0,TAU))*rng.randf_range(.015,.33)
   if not contains_surface(point) or basin_radius(point)<.91 or not bool(open_bog.call(point)):
    continue
   if _within(point,low_plants,.31) or _within(point,stems,.54):
    continue
   var soil: Transform3D = terrain_at.call(point)
   if soil.origin.y<.148 or soil.origin.y>.397 or soil.basis.y.y<.83:
    continue
   stems.append(point)
   poses.append(Plants.planting_pose(soil,rng.randf_range(0.0,TAU),rng.randf_range(.78,1.08),.008))
   break
 return poses

static func _laurels(terrain_at: Callable, moss: PackedVector2Array, sundews: PackedVector2Array,
 other_shrubs: Array[Transform3D], open_bog: Callable) -> Array[Transform3D]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 581311
 var poses: Array[Transform3D] = []
 var occupied := PackedVector2Array()
 for pose in other_shrubs:
  occupied.append(Vector2(pose.origin.x,pose.origin.z))
 # Favor the higher shoulders beside the central peat pool and keep gaps open.
 for center: Vector2 in [Vector2(14.42,-39.66),Vector2(17.65,-38.49),Vector2(14.45,-41.01),
  Vector2(15.32,-41.70),Vector2(16.85,-41.85),Vector2(18.77,-41.39)]:
  for attempt in 60:
   var offset := Vector2.from_angle(rng.randf_range(0.0,TAU))*rng.randf_range(.042,.42)
   var point := center+offset
   if not bool(open_bog.call(point)) or mat_cover(point)<.79 or not _within(point,moss,.16):
    continue
   if _within(point,occupied,.34) or _within(point,sundews,.23):
    continue
   var support: Transform3D = terrain_at.call(point)
   if support.origin.y<.102 or support.origin.y>.31 or support.basis.y.y<.84:
    continue
   occupied.append(point)
   poses.append(Plants.planting_pose(support,rng.randf_range(0.0,TAU),rng.randf_range(.89,1.10),.007))
   break
 return poses

static func _shrub_batches(habitat: Node3D, batch_at: Callable, layer: int, species: StringName,
 plants: Array[Transform3D]) -> void:
 for variant in 3:
  var poses: Array[Transform3D] = []
  for index in range(variant,plants.size(),3):
   poses.append(plants[index])
  if poses.is_empty():
   continue
  var label := species if variant==0 else StringName("%s_%d"%[species,variant+1])
  var stand: MultiMeshInstance3D = batch_at.call(habitat,label,Shrubs.shrub(species,variant),poses,species)
  stand.layers |= layer
  if species!=Shrubs.CRANBERRY:
   stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func _within(point: Vector2, locations: PackedVector2Array, radius: float) -> bool:
 var distance := radius*radius
 for other in locations:
  if point.distance_squared_to(other)<distance:
   return true
 return false

static func _moss(habitat: Node3D, terrain_at: Callable, batch_at: Callable, layer: int) -> PackedVector2Array:
 var rng := RandomNumberGenerator.new()
 rng.seed = 61282
 var material := _moss_material()
 var patches := [[],[],[]]
 var moss_sites := PackedVector2Array()
 for row in 22:
  for column in 30:
   var step := Vector2(column/29.0,row/21.0)*2.12-Vector2.ONE*1.06
   var point := CENTER+(step*RADII).rotated(TILT)+Vector2(rng.randf_range(-.078,.078),rng.randf_range(-.071,.071))
   var cover := mat_cover(point)
   if cover<.14 or rng.randf()>.38+.54*cover:
    continue
   var soil: Transform3D = terrain_at.call(point)
   if soil.origin.y<-.014 or soil.origin.y>.39 or soil.basis.y.y<.73:
    continue
   var stain := sin(point.x*2.53+point.y*.69)*cos(point.y*2.87-point.x*.52)
   var variant := 2 if stain>.27 else (1 if soil.origin.y>.15 else 0)
   patches[variant].append(_moss_pose(soil,rng.randf_range(0.0,TAU),rng.randf_range(.81,1.20)))
   moss_sites.append(point)
 for variant in patches.size():
  if patches[variant].is_empty():
   continue
  var label := StringName("SphagnumTufts_%d"%variant)
  var moss: MultiMeshInstance3D = batch_at.call(habitat,label,Moss.cushion(variant,material),patches[variant])
  moss.layers |= layer
  moss.visibility_range_end = MOSS_DETAIL_RANGE
  moss.visibility_range_end_margin = 2.0
 return moss_sites

static func _moss_pose(soil: Transform3D, yaw: float, size: float) -> Transform3D:
 var axes := soil.basis*Basis(Vector3.UP,yaw)
 return Transform3D(axes.scaled_local(Vector3.ONE*size),soil.origin-soil.basis.y*.003)

static func _moss_material() -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.vertex_color_is_srgb = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .88
 return material
