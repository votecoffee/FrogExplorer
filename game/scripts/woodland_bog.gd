extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const Pitcher = preload("res://scripts/woodland_pitcher.gd")
const Sundew = preload("res://scripts/woodland_sundew.gd")
const Shrubs = preload("res://scripts/woodland_bog_shrubs.gd")
const Tamarack = preload("res://scripts/woodland_tamarack.gd")
const Clubmoss = preload("res://scripts/woodland_clubmoss.gd")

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
const CLUBMOSS_BANK := Vector2(.013,.078)
const CLUBMOSS_BEDS := [Vector2(14.80,-39.04),Vector2(18.16,-40.55),
 Vector2(13.88,-42.64),Vector2(15.62,-42.77)]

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

static func plant(parent: Node3D, terrain_at: Callable, batch_at: Callable, reflection_layer: int, open_bog: Callable) -> void:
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
 var leatherleaf := _leatherleaf(terrain_at,open_bog,plants,sundews,cranberries)
 _shrub_batches(habitat,batch_at,reflection_layer,Shrubs.LEATHERLEAF,leatherleaf)
 var laurels := _laurels(terrain_at,mat,sundews,plants+cranberries+leatherleaf,open_bog)
 _shrub_batches(habitat,batch_at,reflection_layer,Shrubs.BOG_LAUREL,laurels)
 _clubmoss(habitat,terrain_at,batch_at,reflection_layer,open_bog,
  plants+cranberries+leatherleaf+laurels,mat+sundews)
 _tamaracks(habitat,terrain_at,batch_at,reflection_layer,open_bog)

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
   cushions.append(Plants.planting_pose(soil,turn+1.1,.50+.09*cos(turn),.0024))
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
   _moss_patch(rng,_moss_material(),0),cushions)
  cover.layers |= layer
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
 for angle: float in [-2.79,-2.44,-1.99,-1.58,-1.18,-.69,-.31,.22,.66,1.03,1.98,2.48]:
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
 for center: Vector2 in [Vector2(14.42,-39.66),Vector2(18.78,-39.06),Vector2(14.45,-41.01),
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
   patches[variant].append(Plants.planting_pose(soil,rng.randf_range(0.0,TAU),rng.randf_range(.81,1.20),.001))
   moss_sites.append(point)
 for variant in patches.size():
  if patches[variant].is_empty():
   continue
  var label := StringName("SphagnumTufts_%d"%variant)
  var moss: MultiMeshInstance3D = batch_at.call(habitat,label,_moss_patch(rng,material,variant),patches[variant])
  moss.layers |= layer
 return moss_sites

static func _moss_material() -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.vertex_color_is_srgb = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .88
 return material

static func _moss_patch(rng: RandomNumberGenerator, material: Material, variant: int) -> ArrayMesh:
 var surface := Forms.start()
 var tones := [Color("#677b3e"),Color("#8c7942"),Color("#855240")]
 for shoot in 32:
  var angle := shoot*2.39996
  var root := Vector3(cos(angle),0.0,sin(angle))*sqrt(shoot/32.0)*rng.randf_range(.074,.123)
  var head := root+Vector3.UP*rng.randf_range(.011,.027)
  var tint: Color = tones[variant].lightened(rng.randf_range(-.15,.08))
  # Star-shaped heads sit above shorter branches at the sides of the shoot.
  for ray in 5:
   var bearing := Vector3.RIGHT.rotated(Vector3.UP,angle+ray*TAU/5)
   var length := rng.randf_range(.0048,.0105)
   Forms.leaflet(surface,head,head+bearing*length-Vector3.UP*.002,bearing.cross(Vector3.UP),.0025,.001,tint)
   if ray%2==0:
    var stem := head-Vector3.UP*.006
    Forms.leaflet(surface,stem,stem+bearing*length*.92-Vector3.UP*.005,
     bearing.cross(Vector3.UP),.0024,.0007,tint.darkened(.20))
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,material)
 return mesh
