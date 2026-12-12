extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BRANCH_SPRAYS = preload("res://assets/woodland/branch_sprays.png")
static var _mipmapped_crown: Texture2D
static var _plant_templates: Dictionary[Vector2i, ArrayMesh] = {}
const FERN := &"ChristmasFern"
const BLUEBERRY := &"LowbushBlueberry"
const CABBAGE := &"SkunkCabbage"
const SEDGE := &"TussockSedge"
const CATTAIL := &"BroadleafCattail"
const IRIS := &"NorthernBlueFlag"
const DRY_SEDGE := &"PennsylvaniaSedge"
const MAYAPPLE := &"Mayapple"
const MARIGOLD := &"MarshMarigold"
const CARDINAL := &"CardinalFlower"
const TRILLIUM := &"WhiteTrillium"
const GINGER := &"WildGinger"
const SENSITIVE_FERN := &"SensitiveFern"
const JEWELWEED := &"SpottedJewelweed"
const ASTER := &"NewEnglandAster"
const DOGWOOD := &"RedOsierDogwood"
const SPICEBUSH := &"NorthernSpicebush"
const STRAWBERRY := &"WildStrawberry"
const PARTRIDGEBERRY := &"Partridgeberry"
const PICKEREL := &"Pickerelweed"
const SPATTERDOCK := &"Spatterdock"
const CELERY := &"WildCelery"
const ARROWHEAD := &"BroadleafArrowhead"
const DUCKWEED := &"CommonDuckweed"
const BUR_REED := &"GiantBurReed"
const STARGRASS := &"WaterStargrass"
const PONDWEED := &"LargeLeafPondweed"
const WATERWEED := &"CommonWaterweed"
const COONTAIL := &"Coontail"
const BULRUSH := &"SoftstemBulrush"
const WATER_PLANTAIN := &"NorthernWaterPlantain"
const WATER_MARIGOLD := &"BecksWaterMarigold"
const JACK_IN_PULPIT := &"JackInThePulpit"
const CHOKEBERRY := &"BlackChokeberry"
const SCOURING_RUSH := &"ScouringRush"
const WATER_WILLOW := &"AmericanWaterWillow"
const RIPARIAN_SPECIES := [SCOURING_RUSH,WATER_WILLOW]
const BASE_UNDERSTORY := [FERN,BLUEBERRY,CABBAGE,SEDGE,CATTAIL,IRIS,DRY_SEDGE,MAYAPPLE,MARIGOLD,CARDINAL]
const REGIONAL_UNDERSTORY := [TRILLIUM,GINGER,SENSITIVE_FERN,JEWELWEED,ASTER,DOGWOOD]
const CREEPING_SPECIES := [STRAWBERRY,PARTRIDGEBERRY]
const COLONY_SPECIES := REGIONAL_UNDERSTORY+CREEPING_SPECIES+[SPICEBUSH]
const SPECIES := BASE_UNDERSTORY+COLONY_SPECIES
const AQUATIC_DEPTHS := {PICKEREL:.22,CELERY:.79,ARROWHEAD:.14}
const REGIONAL_AQUATIC_SPECIES := [BUR_REED,STARGRASS,PONDWEED,WATERWEED,COONTAIL]
const EMERGENT_SPECIES := [BULRUSH,WATER_PLANTAIN]
const BASE_AQUATIC_SPECIES := [PICKEREL,SPATTERDOCK,CELERY,ARROWHEAD,DUCKWEED]+REGIONAL_AQUATIC_SPECIES
const AQUATIC_SPECIES := BASE_AQUATIC_SPECIES+EMERGENT_SPECIES+[WATER_MARIGOLD]
const AQUATIC_VARIANTS := [SPATTERDOCK,DUCKWEED,PONDWEED,WATERWEED,COONTAIL]+EMERGENT_SPECIES+[WATER_MARIGOLD]
const VARIED_SPECIES := [FERN,BLUEBERRY,CABBAGE,MAYAPPLE,TRILLIUM,JEWELWEED,DOGWOOD,SENSITIVE_FERN,ASTER,
 CARDINAL,CATTAIL,IRIS,SPICEBUSH]+CREEPING_SPECIES
# Patch radius, minimum elevation above the water, and maximum elevation.
const UNDERSTORY_HABITAT := {
 TRILLIUM:Vector3(.49,.085,2.5), GINGER:Vector3(.42,.085,2.5),
 SENSITIVE_FERN:Vector3(.43,.055,.44), JEWELWEED:Vector3(.49,.052,.455),
 ASTER:Vector3(.58,.115,2.5), DOGWOOD:Vector3(.58,.128,.65),
 STRAWBERRY:Vector3(.62,.098,5.0), PARTRIDGEBERRY:Vector3(.54,.14,4.0),
 SPICEBUSH:Vector3(1.15,.10,3.15)
}
const SPATTERDOCK_STEM_DEPTH := .92
const STARGRASS_STEM_DEPTH := .72
const PONDWEED_STEM_DEPTH := 1.04
const WATER_MARIGOLD_STEM_DEPTH := .68
const SURFACE_STEM_DEPTHS := {SPATTERDOCK:SPATTERDOCK_STEM_DEPTH,STARGRASS:STARGRASS_STEM_DEPTH,
 PONDWEED:PONDWEED_STEM_DEPTH,WATER_MARIGOLD:WATER_MARIGOLD_STEM_DEPTH}
const SUBMERGED_HEIGHTS := {CELERY:.56,WATERWEED:.55,COONTAIL:.64}
const COONTAIL_BED_CLEARANCE := .12
const COONTAIL_RADIUS := .34
const SHORE_PLANT_RADII := {SPATTERDOCK:.40,BUR_REED:.40,STARGRASS:.24,PONDWEED:.38,
 BULRUSH:.28,WATER_PLANTAIN:.30,WATER_MARIGOLD:.23}
const DUCKWEED_PATCH_RADIUS := .145
# The fronds clear the shallow wave mesh. Their root tips hang below it.
const DUCKWEED_FROND_HEIGHT := .009
const SOIL_TONE := Color(.165,.115,.073)
const FERN_PINNA := [
 Vector2(0,0),Vector2(-.66,.16),Vector2(-.94,.38),Vector2(-.86,.59),
 Vector2(-.49,.83),Vector2(0,1),Vector2(.43,.81),Vector2(.71,.55),
 Vector2(.79,.30),Vector2(1.37,.14),Vector2(.58,.06)
]
const BLUEBERRY_LEAF := [
 Vector2(0,0),Vector2(-.48,.12),Vector2(-.81,.24),Vector2(-.78,.32),
 Vector2(-.97,.40),Vector2(-.89,.49),Vector2(-.93,.55),Vector2(-.68,.71),
 Vector2(-.41,.87),Vector2(0,1),Vector2(.47,.86),Vector2(.67,.69),
 Vector2(.89,.57),Vector2(.84,.46),Vector2(.96,.38),Vector2(.75,.28),
 Vector2(.80,.20),Vector2(.47,.11)
]
const STRAWBERRY_LEAF := [
 Vector2(0,0),Vector2(-.47,.17),Vector2(-.64,.24),Vector2(-.55,.29),
 Vector2(-.83,.38),Vector2(-.70,.43),Vector2(-.99,.55),Vector2(-.81,.58),
 Vector2(-.99,.71),Vector2(-.79,.72),Vector2(-.83,.85),Vector2(-.63,.83),
 Vector2(-.57,.97),Vector2(-.38,.89),Vector2(-.23,1.0),Vector2(-.09,.92),
 Vector2(.032,.975),Vector2(.18,.91),Vector2(.31,.99),Vector2(.39,.88),
 Vector2(.58,.943),Vector2(.62,.80),Vector2(.82,.84),Vector2(.79,.71),
 Vector2(.97,.73),Vector2(.83,.60),Vector2(1.0,.55),Vector2(.73,.48),
 Vector2(.86,.41),Vector2(.59,.32),Vector2(.68,.25),Vector2(.47,.17)
]
const PARTRIDGEBERRY_LEAF := [
 Vector2(0,0),Vector2(-.65,.08),Vector2(-.94,.25),Vector2(-1.0,.48),Vector2(-.76,.75),
 Vector2(-.44,.92),Vector2(0,1),Vector2(.53,.92),Vector2(.83,.72),Vector2(.99,.47),
 Vector2(.91,.23),Vector2(.61,.07)
]
const ARROWHEAD_LEAF := [
 Vector2(0,1),Vector2(.31,.74),Vector2(.64,.52),Vector2(.77,.32),
 Vector2(.71,.16),Vector2(.68,0),Vector2(.35,.19),Vector2(0,.34),
 Vector2(-.35,.18),Vector2(-.66,.025),Vector2(-.78,.25),Vector2(-.68,.46),Vector2(-.42,.69)
]

const SPICEBUSH_LEAF := [
 Vector2(0,0),Vector2(.32,.13),Vector2(.70,.32),Vector2(.96,.51),Vector2(.94,.66),
 Vector2(.68,.79),Vector2(.29,.90),Vector2(0,1),Vector2(-.27,.90),Vector2(-.65,.80),
 Vector2(-.92,.67),Vector2(-.95,.52),Vector2(-.71,.33),Vector2(-.34,.15)
]
const CHOKEBERRY_LEAF := [
 Vector2(0,0),Vector2(.35,.16),Vector2(.64,.30),Vector2(.84,.426),Vector2(.77,.44),
 Vector2(.95,.52),Vector2(.85,.535),Vector2(1.0,.60),Vector2(.88,.62),Vector2(.94,.68),
 Vector2(.79,.699),Vector2(.82,.755),Vector2(.65,.771),Vector2(.62,.836),Vector2(.42,.866),Vector2(0,1),
 Vector2(-.39,.868),Vector2(-.61,.837),Vector2(-.65,.77),Vector2(-.81,.753),Vector2(-.78,.701),
 Vector2(-.94,.68),Vector2(-.87,.62),Vector2(-1.0,.60),Vector2(-.85,.535),Vector2(-.94,.518),
 Vector2(-.77,.441),Vector2(-.84,.423),Vector2(-.65,.29),Vector2(-.35,.16)
]
const WATER_MARIGOLD_LEAF := [
 Vector2(0,0),Vector2(.61,.19),Vector2(.95,.34),Vector2(.70,.38),Vector2(.96,.49),
 Vector2(.67,.53),Vector2(.85,.64),Vector2(.49,.67),Vector2(.57,.78),Vector2(.25,.82),Vector2(0,1),
 Vector2(-.23,.82),Vector2(-.57,.78),Vector2(-.46,.67),Vector2(-.85,.64),Vector2(-.64,.53),
 Vector2(-.93,.49),Vector2(-.69,.38),Vector2(-.95,.33),Vector2(-.63,.18)
]
const SPATTERDOCK_LEAF := [
 Vector2(0,0),Vector2(-.40,-.21),Vector2(-.76,-.18),Vector2(-.97,.10),
 Vector2(-1.0,.45),Vector2(-.84,.75),Vector2(-.46,.94),Vector2(0,1.0),
 Vector2(.44,.94),Vector2(.78,.77),Vector2(.98,.48),Vector2(.99,.13),
 Vector2(.79,-.15),Vector2(.42,-.22)
]

static func planting_pose(support: Transform3D, yaw: float, size: float, embed: float) -> Transform3D:
 # The roots follow the bank, while the leaves and stems stay closer to upright.
 var incline := support.basis.get_rotation_quaternion()
 var tilt := minf(.70,.34/maxf(.001,incline.get_angle()))
 var bank := Basis(Quaternion.IDENTITY.slerp(incline,tilt))
 var turn := bank*Basis(Vector3.UP,yaw)
 return Transform3D(turn.scaled_local(Vector3.ONE*size),support.origin-bank.y*embed)

static func understory_colonies(species: StringName, centers: Array, surface_at: Callable,
                                seed: int, away_from_path := Callable()) -> Array[Transform3D]:
 var poses: Array[Transform3D] = []
 var rng := RandomNumberGenerator.new()
 rng.seed = seed+COLONY_SPECIES.find(species)*617
 var habitat: Vector3 = UNDERSTORY_HABITAT[species]
 var creeping := species in CREEPING_SPECIES
 var spicebush := species==SPICEBUSH
 var shoots := 3 if spicebush else (4 if species==DOGWOOD else 6)
 var clearance := 2.32 if spicebush else 1.84
 for center: Vector2 in centers:
  var phase := rng.randf_range(0.0,TAU)
  for shoot in shoots:
   var offset := Vector2.from_angle(phase+shoot*2.399963)*habitat.x*rng.randf_range(.17,1.0)
   var point := center+offset
   if away_from_path.is_valid() and float(away_from_path.call(point))<clearance:
    continue
   var foot: Transform3D = surface_at.call(point)
   if foot.origin.y<habitat.y or foot.origin.y>habitat.z or foot.basis.y.y<(.90 if creeping else .80):
    continue
   if spicebush and poses.any(func(plant: Transform3D) -> bool: return plant.origin.distance_squared_to(foot.origin)<.94*.94):
    continue
   var size := rng.randf_range(.75,1.16)
   if species==DOGWOOD:
    size *= .85
   var yaw := rng.randf_range(0.0,TAU)
   if creeping:
    # Low runners follow the soil plane. Their leaves and fruit sit only a few centimeters above it.
    var basis := (foot.basis*Basis(Vector3.UP,yaw)).scaled_local(Vector3.ONE*size)
    poses.append(Transform3D(basis,foot.origin))
   else:
    poses.append(planting_pose(foot,yaw,size,.008))
 return poses

static func material() -> ShaderMaterial:
 var leaves := ShaderMaterial.new()
 leaves.shader = preload("res://shaders/woodland_foliage.gdshader")
 return leaves

static func canopy_material(pattern: Texture2D) -> ShaderMaterial:
 var leaves := material()
 leaves.set_shader_parameter("canopy",true)
 leaves.set_shader_parameter("wind_strength",.19)
 leaves.set_shader_parameter("crown_leaves",pattern)
 return leaves

static func distant_material(atlas: Texture2D = null) -> StandardMaterial3D:
 var leaves := StandardMaterial3D.new()
 if atlas:
  leaves.albedo_texture = atlas
  leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  # Thin needles and leaves need a lower cutoff when a pixel covers several texels.
  leaves.alpha_scissor_threshold = .16
 leaves.vertex_color_use_as_albedo = true
 leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
 leaves.roughness = .91
 return leaves

static func crown_texture() -> Texture2D:
 if _mipmapped_crown == null:
  var plate := BRANCH_SPRAYS.get_image()
  if not plate.has_mipmaps():
   plate.generate_mipmaps()
  _mipmapped_crown = ImageTexture.create_from_image(plate)
 return _mipmapped_crown

static func planting_batches(species: StringName, poses: Array, leaves: Material,
 tints := PackedColorArray()) -> Array[Dictionary]:
 var groups: Array[Dictionary] = []
 var varied := (species in VARIED_SPECIES or species in RIPARIAN_SPECIES
  or species in AQUATIC_VARIANTS or species in [JACK_IN_PULPIT,CHOKEBERRY])
 var variants := mini(3 if varied else 1,poses.size())
 for variant in variants:
  var sample: Array[Transform3D] = []
  var colors := PackedColorArray()
  for index in range(variant,poses.size(),variants):
   sample.append(poses[index])
   if not tints.is_empty():
    colors.append(tints[index])
  var label := species if variant==0 else StringName("%s_%d" % [species,variant+1])
  groups.append({"label":label,"mesh":mesh_for(species,leaves,variant),"poses":sample,"colors":colors})
 return groups

static func mesh_for(species: StringName, leaves: Material, variant: int = 0) -> ArrayMesh:
 # The regional additions follow the existing models so their seeds stay stable.
 var index := (BASE_UNDERSTORY+BASE_AQUATIC_SPECIES+REGIONAL_UNDERSTORY+RIPARIAN_SPECIES
  +CREEPING_SPECIES+EMERGENT_SPECIES+[SPICEBUSH,WATER_MARIGOLD,JACK_IN_PULPIT,CHOKEBERRY]).find(species)
 var slot := Vector2i(index,variant)
 if not _plant_templates.has(slot):
  _plant_templates[slot] = _plant_shape(species,slot)
 # The clearing, forest and water can set wind independently on the same geometry.
 var mesh := _plant_templates[slot].duplicate() as ArrayMesh
 mesh.surface_set_material(0,leaves)
 return mesh

static func _plant_shape(species: StringName, slot: Vector2i) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 var variant := slot.y
 rng.seed = 202067+slot.x*137+variant*419
 match species:
  FERN: _fern(surface,rng,variant)
  BLUEBERRY: _blueberry(surface,rng,variant)
  CABBAGE: _cabbage(surface,rng,variant)
  SEDGE: _sedge(surface,rng)
  CATTAIL: _cattail(surface,rng,variant)
  IRIS: _iris(surface,rng,variant)
  DRY_SEDGE: _dry_sedge(surface,rng)
  MAYAPPLE: _mayapple(surface,rng,variant)
  MARIGOLD: _marigold(surface,rng)
  CARDINAL,PICKEREL: _flower_spikes(surface,rng,species,variant)
  TRILLIUM: _trillium(surface,rng,variant)
  GINGER: _wild_ginger(surface,rng)
  SENSITIVE_FERN: _sensitive_fern(surface,rng,variant)
  JEWELWEED: _jewelweed(surface,rng,variant)
  ASTER: _new_england_aster(surface,rng,variant)
  DOGWOOD: _dogwood(surface,rng,variant)
  SPICEBUSH: _spicebush(surface,rng,variant)
  CHOKEBERRY: _black_chokeberry(surface,rng,variant)
  STRAWBERRY: _strawberry(surface,rng,variant)
  PARTRIDGEBERRY: _partridgeberry(surface,rng,variant)
  SPATTERDOCK: _spatterdock(surface,rng,variant)
  CELERY: _wild_celery(surface,rng)
  ARROWHEAD: _arrowhead(surface,rng)
  DUCKWEED: _duckweed(surface,rng,variant)
  BUR_REED: _bur_reed(surface,rng)
  STARGRASS: _stargrass(surface,rng)
  PONDWEED: _pondweed(surface,rng,variant)
  WATER_MARIGOLD: _water_marigold(surface,rng,variant)
  JACK_IN_PULPIT: _jack_in_the_pulpit(surface,rng,variant)
  WATERWEED: _waterweed(surface,rng,variant)
  COONTAIL: _coontail(surface,rng,variant)
  BULRUSH: _bulrush(surface,rng,variant)
  WATER_PLANTAIN: _water_plantain(surface,rng,variant)
  SCOURING_RUSH: _scouring_rush(surface,rng,variant)
  WATER_WILLOW: _water_willow(surface,rng,variant)
 return Forms.finish(surface)

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _ribbon(surface: SurfaceTool, path: PackedVector3Array, width: float,
                    across: Vector3, tone: Color, ribbed: bool = false, veined: bool = true) -> void:
 var rows: Array[PackedVector3Array] = []
 var segments := 6 if ribbed else 2
 var ends := path.size()-1
 var backward := across.cross(Vector3.UP)
 for row in path.size():
  var t := float(row)/ends
  var profile := pow(sin(PI*t),.64)
  if ribbed:
   # Broad shoulders sweep back around the petiole, creating a heart-shaped base.
   profile = pow(sin(PI*pow(t,.58)),.88)*(1.0+.068*sin(t*57.0))
  var spread := width*(.025+.975*profile)*(1.16-.41*t)
  var pleat := sin(t*43.0)*width*.075 if ribbed else 0.0
  var cross_section := PackedVector3Array()
  for edge in range(segments+1):
   var side := 2.0*edge/segments-1.0
   var bend := pow(absf(side),1.55)
   var camber := (spread*.29+pleat)*bend if ribbed else spread*.15*bend
   var point := path[row]+across*spread*side-Vector3.UP*camber
   if ribbed:
    point += backward*spread*.62*bend*(1.0-smoothstep(.08,.49,t))
    point.y += (sin(t*13.0)+.42)*spread*.13*side
   cross_section.append(point)
  rows.append(cross_section)
 for row in ends:
  var v0 := float(row)/ends if veined else -1.0
  var v1 := float(row+1)/ends if veined else -1.0
  for edge in segments:
   var u0 := float(edge)/segments
   var u1 := float(edge+1)/segments
   Forms.leaf_triangle(surface,rows[row][edge],rows[row+1][edge],rows[row][edge+1],
    Vector2(u0,v0),Vector2(u0,v1),Vector2(u1,v0),tone)
   Forms.leaf_triangle(surface,rows[row+1][edge],rows[row+1][edge+1],rows[row][edge+1],
    Vector2(u0,v1),Vector2(u1,v1),Vector2(u1,v0),tone)

static func _outline_leaf(surface: SurfaceTool, outline: Array, foot: Vector3, tip: Vector3,
 width_axis: Vector3, camber: float, tint: Color, folded := true) -> void:
 var center := foot.lerp(tip,.39)+Vector3.UP*camber
 var hub_uv := Vector2(.5,.39)
 var margin := PackedVector3Array()
 var fold := PackedVector3Array()
 var texcoords := PackedVector2Array()
 for marker: Vector2 in outline:
  var base := foot.lerp(tip,marker.y)+width_axis*marker.x
  var scallop := sin(marker.y*PI*7.0)*absf(marker.x)
  var edge := base+Vector3.UP*camber*(.15*marker.x-.28*absf(marker.x)+.10*scallop)
  margin.append(edge)
  if folded:
   fold.append(center.lerp(edge,.54)+Vector3.UP*camber*.15*(1.0-absf(marker.x)))
  texcoords.append(Vector2(clampf(.5+marker.x*.45,0.0,1.0),marker.y))
 for edge in outline.size():
  var next := (edge+1)%outline.size()
  if not folded:
   Forms.leaf_triangle(surface,margin[edge],margin[next],center,texcoords[edge],texcoords[next],hub_uv,tint)
   continue
  var near_uv := hub_uv.lerp(texcoords[edge],.54)
  var far_uv := hub_uv.lerp(texcoords[next],.54)
  Forms.leaf_triangle(surface,fold[edge],fold[next],center,near_uv,far_uv,hub_uv,tint)
  Forms.leaf_triangle(surface,margin[edge],margin[next],fold[next],texcoords[edge],texcoords[next],far_uv,tint)
  Forms.leaf_triangle(surface,margin[edge],fold[next],fold[edge],texcoords[edge],far_uv,near_uv,tint)

static func _fern_arc(direction: Vector3, unit: float, reach: float, lift: float, upright: bool) -> Vector3:
 return direction*pow(unit,1.24)*reach+Vector3.UP*(.015+lift*sin(unit*(1.76 if upright else 2.14)))

static func _fern(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.031,.165,6,17+variant,SOIL_TONE)
 var stems := 5+variant
 for stem in stems:
  var direction := _radial(float(stem)*TAU/stems+rng.randf_range(-.34,.32))
  var across := Vector3(-direction.z,0,direction.x)
  var upright := variant==2 and stem<3
  var length := rng.randf_range(.37,.64)*(.69 if upright else 1.0)
  var rise := rng.randf_range(.23,.43)*(1.37 if upright else 1.0)
  var axis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for row in 11:
   var t := row/10.0
   axis.append(_fern_arc(direction,t,length,rise,upright))
   radii.append(lerpf(.0055,.0012,t))
  Forms.tube(surface,axis,radii,Color("#596942"),4)
  var pinnae := rng.randi_range(22,27)+variant
  var frond_tone := Color("#345c2b").lerp(Color("#587339"),rng.randf_range(.08,.63))
  for leaf in pinnae:
   var t := lerpf(.18,.985,(leaf+rng.randf_range(-.29,.29))/pinnae)
   var side := float((leaf%2)*2-1)
   var base := _fern_arc(direction,t,length,rise,upright)
   var forward := _fern_arc(direction,minf(t+.035,1.0),length,rise,upright)-base
   forward = forward.normalized()
   var fertile := upright and t>.69
   var size := (.048+.030*sin(t*PI))*lerpf(1.0,.30,smoothstep(.54,1.0,t))
   size *= rng.randf_range(.85,1.14)
   var tip := base+(across*side+forward*.32-Vector3.UP*rng.randf_range(.08,.29))*size
   var tint := frond_tone.lightened(.13*t).darkened(rng.randf_range(0,.13))
   var width := size*(.16 if fertile else .23)
   _outline_leaf(surface,FERN_PINNA,base,tip,forward*width,width*.37,tint)

static func _blueberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.049,.212,7,19+variant,SOIL_TONE)
 for stem in 5+variant:
  var outward := _radial(stem*2.4+rng.randf_range(-.24,.24))
  var side := Vector3(-outward.z,0,outward.x)
  var vigor := .82+variant*.13
  var top := (outward*rng.randf_range(.14,.29)+Vector3.UP*rng.randf_range(.22,.47))*vigor
  var bend := top*.56+outward*.075
  Forms.tube(surface,[Vector3.DOWN*.026,bend,top],[.0062,.0041,.0014],Color("#675340"),5)
  _blueberry_leaves(surface,rng,bend,top,outward,8+variant)
  for branch in 1+(stem+variant)%2:
   var heading := (outward+side*float(branch*2-1)*.88).normalized()
   var fork := bend.lerp(top,.23+branch*.29)
   var twig := fork+heading*rng.randf_range(.037,.092)+Vector3.UP*rng.randf_range(.04,.091)
   var elbow := fork.lerp(twig,.54)+heading*.008
   Forms.tube(surface,[fork,elbow,twig],[.0029,.0020,.0009],Color("#725b43"),5)
   _blueberry_leaves(surface,rng,elbow,twig,heading,4)
  if variant==0 or (stem+variant)%3==0:
   continue
  for fruit in (3 if variant==1 else 5):
   var at := top*.86+side*float(fruit%2*2-1)*(.007+fruit*.005)-Vector3.UP*float(fruit)*.010
   var size := rng.randf_range(.0037,.0058)
   Forms.tube(surface,[top*.82,at],[.00125,.00065],Color("#6e7440"),4)
   var ripe := Color("#778aa1").lerp(Color("#314768"),rng.randf())
   var tint := Color("#8f8e4c") if variant==1 and fruit==2 else ripe
   Forms.cluster(surface,at,Vector3(size,size*.88,size),float(fruit),tint,7,4)
   Forms.cluster(surface,at-Vector3.UP*size*.76,Vector3(size*.43,size*.17,size*.43),float(fruit),tint.darkened(.46),5,2)

static func _blueberry_leaves(surface: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3,
 tip: Vector3, outward: Vector3, count: int) -> void:
 var side := outward.cross(Vector3.UP)
 for row in count:
  var around := float(row)*2.40
  var joint := foot.lerp(tip,float(row)/count)
  var heading := (side*sin(around)+outward*cos(around)+Vector3.UP*.43).normalized()
  var length := rng.randf_range(.026,.049)
  var blade := joint+heading*.004
  var green := Color("#3d632c").lerp(Color("#728443"),rng.randf_range(.04,.70))
  Forms.tube(surface,[joint,blade],[.00135,.0009],Color("#777142"),4)
  _outline_leaf(surface,BLUEBERRY_LEAF,blade,blade+heading*length,
   heading.cross(Vector3.UP).normalized()*length*.26,length*.095,green)

static func _cabbage(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.005,.044,.204,7,23+variant,SOIL_TONE)
 for stem in 4+variant*2:
  var direction := _radial(stem*2.4+rng.randf_range(-.26,.24))
  var across := Vector3(-direction.z,0,direction.x)
  var inner := (stem%3)==0
  var height := rng.randf_range(.26,.43)*(1.2 if inner else .81)
  var reach := rng.randf_range(.28,.47)*(.75 if inner else 1.13)
  var start := direction*.083+Vector3.UP*height*.48
  var tip := start+Vector3.UP*height*.42+direction*reach
  Forms.tube(surface,[Vector3.DOWN*.022,start*.54,start,start.lerp(tip,.28)],
   [.014,.011,.008,.003],Color("#536a40"),6)
  var strip := PackedVector3Array()
  var tip_drop := rng.randf_range(.02,.13) if not inner else 0.0
  for row in 15:
   var t := row/14.0
   var bend := sin(t*PI)*.145-tip_drop*t*t
   strip.append(start.lerp(tip,t)+Vector3.UP*bend+across*.042*sin(PI*t)*float(stem%2*2-1))
  var color := Color("#416533").lerp(Color("#7b9854"),rng.randf_range(.0,.68) if inner else rng.randf_range(.0,.28))
  _ribbon(surface,strip,rng.randf_range(.105,.166)*(.85 if inner else 1.0),across,color,true)

static func _sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 # A low mat of old leaf bases and exposed fibers surrounds the new shoots.
 Forms.cluster(surface,Vector3(0,-.023,0),Vector3(.102,.061,.091),.19,Color("#443b27"),7,4)
 Forms.plant_roots(surface,Vector3(0,-.018,0),.052,.161,9,27,Color("#625138"))
 for blade in 13:
  var direction := _radial(blade*2.4+.63)
  var base := direction*(.027+.020*sin(blade*1.94))-Vector3.UP*.012
  var bend := base+direction*(.059+.027*cos(blade*1.68))+Vector3.UP*.041
  var tip := bend+direction*(.068+.030*sin(blade*3.19))-Vector3.UP*.040
  _ribbon(surface,[base,bend,tip],.0045,direction.cross(Vector3.UP),
   Color("#8c8156").lightened(.12*sin(blade*2.11)),false,false)
 for blade in 27:
  var direction := _radial(blade*2.4+.12)
  var height := rng.randf_range(.145,.37)
  var length := rng.randf_range(.11,.39)
  _blade(surface,direction,Vector3.ZERO,height,length,.016,Color(.29,.40,.107).darkened(rng.randf_range(0,.23)),true)

static func _dry_sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 for blade in 12:
  var direction := _radial(blade*2.39996+rng.randf_range(-.26,.26))
  var basal := blade>=5
  var height := rng.randf_range(.08,.16) if basal else rng.randf_range(.15,.24)
  var reach := rng.randf_range(.20,.39) if basal else rng.randf_range(.11,.25)
  var root := direction*rng.randf_range(.008,.044)-Vector3.UP*.008
  var fresh := Color(.31,.40,.15).lerp(Color(.45,.49,.23),rng.randf_range(0.0,.57))
  var tone := Color(.47,.40,.21) if blade in [8,11] else fresh
  var across := Vector3(-direction.z,0,direction.x)
  var path := PackedVector3Array()
  for row in 4:
   var t := row/3.0
   var rise := height*sin(t*(2.93 if basal else 2.18))
   path.append(root+direction*reach*pow(t,1.65)+across*.039*sin(t*2.21)*t+Vector3.UP*rise)
  _ribbon(surface,path,rng.randf_range(.0045,.0073),across,tone)

static func _cattail(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.015,.044,.231,7,31,Color(.29,.22,.14))
 for shoot in 2:
  var facing := _radial(shoot*2.78+.42)
  var base := facing*.066-Vector3.UP*.018
  var height := rng.randf_range(.91,1.16)*(.84 if variant==0 else 1.0)
  for blade in 7:
   var outward := facing.rotated(Vector3.UP,float(blade%2)*PI+blade*.129)
   var old := blade>=5 and variant==2
   var tone := Color("#847b49") if old else Color("#567044").lerp(Color("#738653"),rng.randf())
   var reach := lerpf(.08,.43,float(blade)/6.0)
   var leaf_rise := height*rng.randf_range(.66,1.0)*lerpf(1.0,.48,float(blade)/6.0)
   _wetland_blade(surface,base,outward,Vector3(leaf_rise,reach,.012+rng.randf_range(0,.008)),tone)
  if variant>0:
   var lean := facing*.066+_radial(shoot*1.64)*.037
   var spike := base+lean+Vector3.UP*(height+.04)
   Forms.tube(surface,[base,base.lerp(spike,.56)+lean*.19,spike],[.009,.006,.0036],Color("#65774f"),7)
   _cattail_spike(surface,spike,rng.randf_range(.73,1.07),rng,variant==2)

static func _cattail_spike(surface: SurfaceTool, lower: Vector3, size: float,
 rng: RandomNumberGenerator, splitting: bool) -> void:
 var collar := lower+Vector3.UP*size*.211
 var brown := Color("#765238") if splitting else Color("#71452d")
 Forms.tube(surface,[lower,lower+Vector3.UP*size*.017,lower+Vector3.UP*size*.046,
  lower+Vector3.UP*size*.149,lower+Vector3.UP*size*.194,collar],
  [.0045,.015*size,.019*size,.020*size,.017*size,.005],brown,11,.95,.057)
 if not splitting:
  # The narrower pollen spike meets the brown seed-bearing spike at its shoulder.
  Forms.tube(surface,[collar,collar+Vector3.UP*size*.010,collar+Vector3.UP*size*.083,
   collar+Vector3.UP*size*.157,collar+Vector3.UP*size*.168],
   [.0045,.0071,.0082,.0065,.0014],Color("#9c8254"),8,.88,.125)
  return
 Forms.tube(surface,[collar,collar+Vector3.UP*size*.107],[.004,.0014],Color("#82684d"),5)
 var exposed := rng.randf_range(0,TAU)
 for tuft in 12:
  var angle := exposed+rng.randf_range(-1.07,1.07)
  var direction := _radial(angle)
  var root := lower+Vector3.UP*size*rng.randf_range(.081,.186)+direction*.017*size
  var tip := root+direction*size*rng.randf_range(.008,.027)+Vector3.UP*rng.randf_range(.001,.020)
  var tint := Color("#b59b76").lerp(Color("#e4d3a8"),rng.randf())
  Forms.cluster(surface,root.lerp(tip,.42),Vector3(.006,.008,.006)*size,angle,tint,6,3)
  for fiber in 4:
   var end := tip+_radial(angle+fiber*1.7)*.006
   Forms.tube(surface,[root,end],[.00086,.00029],tint,3)

static func _iris(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.039,.165,7,43,SOIL_TONE)
 var green := Color("#526b4b")
 for fan in 2:
  var heading := _radial(.42+fan*1.05)
  var base := heading*float(fan)*.118-Vector3.UP*.016
  for blade in 7:
   var side := float(blade%2)*2.0-1.0
   var direction := heading*side
   var height := rng.randf_range(.34,.63)*(1.0-.048*blade)
   var reach := .022+.026*blade
   var tint := green.lerp(Color("#6b8762"),rng.randf())
   _wetland_blade(surface,base+direction*.006*blade,direction,Vector3(height,reach,.023),tint)
 var tilt := _radial(rng.randf_range(0,TAU))
 var tip := Vector3.UP*(.55+.044*variant)+tilt*.064
 var joint := tip*.62+tilt*.028
 Forms.tube(surface,[Vector3.DOWN*.019,joint,tip],[.010,.007,.0048],green,7)
 var bud := joint+tilt*.11+Vector3.UP*.144
 Forms.tube(surface,[joint,joint.lerp(bud,.59)+tilt*.022,bud],[.0059,.0041,.0029],green,6)
 _iris_bud(surface,bud,tilt,.73)
 if variant==0:
  _iris_bud(surface,tip,tilt,1.0)
 elif variant==1:
  _iris_flower(surface,tip,rng.randf_range(0,TAU))
 else:
  var pod := tip+Vector3.UP*.018
  Forms.tube(surface,[tip,pod,pod+Vector3.UP*.021,pod+Vector3.UP*.041,pod+Vector3.UP*.054],
   [.004,.012,.016,.014,.0028],Color("#82804a"),6,1.0,.16)
  for seam in 3:
   var edge := _radial(seam*TAU/3)
   Forms.tube(surface,[pod+edge*.010,pod+edge*.015+Vector3.UP*.023,pod+edge*.003+Vector3.UP*.053],
    [.0009,.0012,.00065],Color("#4b5738"),4)

static func _wetland_blade(surface: SurfaceTool, base: Vector3, direction: Vector3,
 profile: Vector3, tone: Color) -> void:
 var path := PackedVector3Array()
 for row in 8:
  var t := float(row)/7.0
  var rising := sin(t*lerpf(1.48,2.14,clampf(profile.y/profile.x,0.0,1.0)))
  path.append(base+direction*profile.y*t*t+Vector3.UP*profile.x*rising)
 _ribbon(surface,path,profile.z,direction.cross(Vector3.UP),tone)

static func _iris_bud(surface: SurfaceTool, base: Vector3, tilt: Vector3, size: float) -> void:
 var tip := base+(Vector3.UP*.052+tilt*.019)*size
 var middle := base.lerp(tip,.57)
 Forms.tube(surface,[base,middle,tip],[.0031,.012*size,.0019],Color("#5e528e"),8,.88,.09)
 var side := tilt.cross(Vector3.UP)
 for sign_value: float in [-1.0,1.0]:
  Forms.leaflet(surface,base,middle+side*.008*sign_value+Vector3.UP*.018*size,tilt,.008*size,.004,Color("#71825b"))

static func _iris_flower(surface: SurfaceTool, center: Vector3, phase: float) -> void:
 var reach := [0.008,0.032,0.056,0.082,0.102,0.111]
 var height := [0.002,0.010,0.012,0.003,-0.012,-0.026]
 var widths := [.005,.011,.017,.023,.022,.004]
 var throat := [Color("#ccb75d"),Color("#dccd73"),Color("#e0d6c9"),Color("#a99acb"),
  Color("#796bb3"),Color("#6253a0")]
 var bands := [-1.0,-.56,-.31,-.15,0.0,.15,.31,.56,1.0]
 for petal in 3:
  var facing := _radial(phase+petal*TAU/3)
  var across := facing.cross(Vector3.UP)
  # Each broad fall curls down. The cream throat fades to violet at the margin.
  for row in reach.size()-1:
   for band in bands.size()-1:
    for corner: Vector2i in [Vector2i(row,band),Vector2i(row+1,band),Vector2i(row,band+1),
     Vector2i(row,band+1),Vector2i(row+1,band),Vector2i(row+1,band+1)]:
     var along := corner.x
     var lateral: float = bands[corner.y]
     var point := center+facing*float(reach[along])+across*lateral*float(widths[along])
     point.y += float(height[along])-.006*absf(lateral)+.003*lateral*sin(along*1.7)
     var color: Color = throat[along]
     color = color.lerp(Color("#6551a3"),pow(absf(lateral),.92))
     if corner.y==2 or corner.y==6:
      color = color.lerp(Color("#584484"),.28*smoothstep(0.0,2.0,along))
     surface.set_color(color)
     surface.add_vertex(point)
  var inward := facing.rotated(Vector3.UP,PI/3)
  _ribbon(surface,[center,center+inward*.018+Vector3.UP*.031,center+inward*.031+Vector3.UP*.054,
   center+inward*.052+Vector3.UP*.064],.015,inward.cross(Vector3.UP),Color("#8875ba"),false,false)

static func _blade(surface: SurfaceTool, direction: Vector3, base: Vector3, height: float, length: float,
                   width: float, tone: Color, droop: bool) -> void:
 var path := PackedVector3Array()
 for row in 6:
  var t := row/5.0
  var rise := sin(t*(2.43 if droop else 1.68))*height
  path.append(base+direction*pow(t,1.9)*length+Vector3.UP*rise)
 _ribbon(surface,path,width,Vector3(-direction.z,0,direction.x),tone)

static func _mayapple(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.004,.023,.143,5,36+variant,SOIL_TONE)
 var green := Color("#597044")
 var lean := _radial(rng.randf_range(0,TAU))
 var fork := lean*.045+Vector3.UP*rng.randf_range(.23,.29)
 Forms.tube(surface,[Vector3.DOWN*.016,fork*.51,fork],[.010,.008,.006],green,6)
 for leaf in (1 if variant==0 else 2):
  var side := lean.rotated(Vector3.UP,leaf*2.80)
  var span := rng.randf_range(.16,.184)
  var reach := .027 if variant==0 else span*.91
  var crown := fork+side*reach+Vector3.UP*rng.randf_range(.075,.128)
  Forms.tube(surface,[fork,fork.lerp(crown,.54),crown],[.006,.005,.003],green,5)
  _mayapple_blade(surface,crown,span,7+leaf*2,rng.randf_range(0,TAU))
 if variant==0:
  return
 var hanging := fork+lean.cross(Vector3.UP)*.027-Vector3.UP*.068
 Forms.tube(surface,[fork,fork+Vector3.DOWN*.027,hanging],[.004,.004,.0027],green,5)
 if variant==2:
  Forms.cluster(surface,hanging-Vector3.UP*.014,Vector3(.014,.021,.014),.44,Color("#c0bd61"),10,6)
  return
 for petal in 7:
  var outward := _radial(petal*TAU/7)
  var rim := hanging+outward*.027-Vector3.UP*.022
  _ribbon(surface,[hanging,hanging.lerp(rim,.6)+Vector3.UP*.006,rim],.011,
   outward.cross(Vector3.UP),Color("#eae4cd"),false,false)
 Forms.cluster(surface,hanging-Vector3.UP*.016,Vector3(.009,.008,.009),.41,Color("#d2aa4f"),7,4)

static func _mayapple_blade(surface: SurfaceTool, crown: Vector3, span: float, lobes: int, phase: float) -> void:
 for lobe in lobes:
  var rim := PackedVector3Array()
  var rib := PackedVector3Array()
  var edges := 6
  for edge in range(edges+1):
   var along := float(edge)/edges
   var angle := phase+(lobe+along-.5)*TAU/lobes
   var petal := sin(PI*along)
   var irregularity := 1.0+.09*sin(angle*3.0)+.023*cos(edge*PI)
   var reach := span*(.58+.42*pow(petal,.75))*irregularity
   var point := crown+_radial(angle)*reach-Vector3.UP*span*(.13+.10*petal)
   rim.append(point)
   rib.append(crown.lerp(point,.48)+Vector3.UP*span*(.10+.032*petal))
  var green := Color("#42672d").lightened(.08*sin(lobe*1.8+phase))
  for edge in edges:
   var a := float(edge)/edges
   var b := float(edge+1)/edges
   Forms.leaf_triangle(surface,crown,rib[edge],rib[edge+1],Vector2(.5,0),
    Vector2(a,.48),Vector2(b,.48),green)
   Forms.leaf_triangle(surface,rib[edge],rim[edge],rim[edge+1],
    Vector2(a,.48),Vector2(a,1),Vector2(b,1),green)
   Forms.leaf_triangle(surface,rib[edge],rim[edge+1],rib[edge+1],
    Vector2(a,.48),Vector2(b,1),Vector2(b,.48),green)

static func _marigold(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.024,.112,6,47,SOIL_TONE)
 for index in 6:
  var heading := _radial(index*2.4)
  var fork := heading*.090+Vector3.UP*.12
  var leaf := fork+heading*.12+Vector3.UP*.070
  var flower := fork+heading*.065+Vector3.UP*rng.randf_range(.12,.25)
  Forms.tube(surface,[Vector3.DOWN*.012,fork,flower],[.012,.008,.0035],Color("#547137"),5)
  _heart_leaf(surface,leaf,heading,.075,Color("#366b2b"))
  if index<4:
   _bloom(surface,flower,.043,Color("#edbd28"),5)

static func _flower_spikes(surface: SurfaceTool, rng: RandomNumberGenerator, species: StringName, variant: int) -> void:
 var pickerel := species==PICKEREL
 var green := Color("#42682b") if pickerel else Color("#354d29")
 var flower := Color("#9878da") if pickerel else Color("#dc282b")
 Forms.plant_roots(surface,Vector3.DOWN*.008,.029,.17,6,83,SOIL_TONE)
 for stem in (2 if not pickerel and variant==0 else 3):
  var heading := _radial(stem*2.4)
  var across := heading.cross(Vector3.UP)
  var base := heading*.064
  var rise := rng.randf_range(.63,.84)
  if not pickerel and variant==0:
   rise *= .82
  var top := heading*.14+Vector3.UP*rise
  Forms.tube(surface,[base-Vector3.UP*.035,base.lerp(top,.47),top],[.014,.010,.004],green,6)
  for leaf in (3 if pickerel else 6):
   var side := heading.rotated(Vector3.UP,PI*.88*leaf)
   var joint := base.lerp(top,.13+.082*leaf)
   var tip := joint+side*.18+Vector3.UP*(.16 if pickerel else .063)
   if pickerel:
    Forms.tube(surface,[joint,joint.lerp(tip,.48),tip],[.008,.005,.004],green,5)
    _heart_leaf(surface,tip,side,.119,green)
   else:
    Forms.leaflet(surface,joint,tip,across,.033,.013,green)
  for tier in (7 if pickerel else 5):
   var level := top-Vector3.UP*(.022+tier*.028)
   for petal in (4 if pickerel else 3):
    var facing := _radial(petal*TAU/(4 if pickerel else 3)+tier*1.17)
    var blossom := level+facing*(.018+.003*tier)
    if pickerel:
     var tint := flower.lightened(.025*tier)
     for petal_index in 3:
      var direction := facing.rotated(Vector3.UP,petal_index*2.094)
      var petal_tip := blossom+direction*.015+Vector3.UP*.004
      var edge := direction.cross(Vector3.UP)*.009
      Forms.triangle(surface,blossom,petal_tip-edge,petal_tip+edge,tint)
    elif variant==0 or (variant==2 and tier>=2):
     # Lower capsules can ripen while scarlet flowers are still opening above.
     var ripening := variant==2
     var capsule := blossom+Vector3.UP*.009
     var casing := Color("#8d6f46") if ripening else Color("#923a30")
     Forms.tube(surface,[level,blossom,capsule],[.0023,.0029,.0018],green,5)
     Forms.cluster(surface,capsule,Vector3(.0074,.0104,.0071),float(tier+petal),casing,7,4)
     for lobe in 3:
      var side := facing.rotated(Vector3.UP,lobe*2.39996)
      Forms.leaflet(surface,blossom,capsule+side*.0077,side.cross(Vector3.UP),.0027,.0011,green)
    else:
     Forms.tube(surface,[level,blossom,blossom+facing*.027+Vector3.UP*.013],
      [.007,.008,.005],flower,5)
     var lip := blossom+facing*.028
     Forms.leaflet(surface,blossom,lip+facing*.014-Vector3.UP*.018,facing.cross(Vector3.UP),.019,.005,flower.lightened(.07))

static func _trillium(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var head := Vector3(.016,.235+variant*.026,-.011)
 var phase := rng.randf_range(0.0,TAU)
 Forms.tube(surface,[Vector3.DOWN*.009,head*.56,head],[.006,.0042,.003],Color("#526e39"),6)
 for bract in 3:
  var heading := _radial(phase+bract*TAU/3)
  var length := rng.randf_range(.132,.177)
  var blade := PackedVector3Array()
  for row in 9:
   var t := row/8.0
   var lift := .025*sin(t*PI)-.041*t*t
   blade.append(head+heading*length*t+Vector3.UP*lift)
  _ribbon(surface,blade,length*.36,heading.cross(Vector3.UP),Color("#486c37").lightened(.036*bract))
 if variant==2:
  var fruit := head+Vector3.UP*.060
  Forms.tube(surface,[head,fruit],[.0033,.0023],Color("#6c783a"),5)
  Forms.cluster(surface,fruit,Vector3(.006,.008,.006),phase,Color("#807e48"),8,4)
  return
 var flower := head+Vector3(.004,.069,-.006)
 Forms.tube(surface,[head,flower],[.0031,.0019],Color("#68793f"),6)
 var petal_tint := Color("#dcd8d0") if variant==0 else Color("#e1b5bf")
 for part in 3:
  var heading := _radial(phase+.27+part*TAU/3)
  var backing := heading.rotated(Vector3.UP,PI/3.0)
  Forms.leaflet(surface,flower,flower+backing*.052,backing.cross(Vector3.UP),.012,.002,Color("#63773e"))
  var length := rng.randf_range(.057,.073)
  var petal := PackedVector3Array()
  for row in 9:
   var t := row/8.0
   petal.append(flower+heading*t*length+Vector3.UP*(.013*sin(t*PI)-.007*t*t))
  _ribbon(surface,petal,.024,heading.cross(Vector3.UP),petal_tint.lightened(.02*cos(part)),false,false)
 for stamen in 6:
  var heading := _radial(phase+stamen*TAU/6)
  var tip := flower+heading*.007+Vector3.UP*.011
  Forms.tube(surface,[flower+heading*.003,tip],[.00085,.00125],Color("#bd9541"),5)

static func _wild_ginger(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var root := Vector3.DOWN*.009
 Forms.plant_roots(surface,root,.019,.108,5,158,SOIL_TONE)
 for leaf in 2:
  var heading := _radial(phase+(leaf*2.0-1.0)*1.16)
  var seat := heading*.071+Vector3.UP*(.14+leaf*.037)
  Forms.tube(surface,[root,seat*.52-heading*.021,seat],[.006,.0037,.0022],Color("#536443"),5)
  _heart_leaf(surface,seat,heading,rng.randf_range(.073,.104),Color("#4f7739").darkened(.069*leaf),.78)
 var out := _radial(phase+.23)
 var cup := out*.059+Vector3.UP*.023
 Forms.tube(surface,[root,cup],[.004,.0033],Color("#6c4a3d"),5)
 Forms.tube(surface,[cup-Vector3.UP*.007,cup+Vector3.UP*.001,cup+Vector3.UP*.011],
  [.006,.012,.013],Color("#66332e"),9)
 Forms.cluster(surface,cup+Vector3.UP*.005,Vector3(.010,.003,.010),phase,Color("#351e22"),8,3)
 for segment in 3:
  var heading := _radial(phase+segment*TAU/3)
  var lip := cup+heading*.010+Vector3.UP*.010
  var end := lip+heading*.025+Vector3.UP*.002
  _ribbon(surface,[lip,lip.lerp(end,.46)+Vector3.UP*.008,end],.008,heading.cross(Vector3.UP),Color("#854738"),false,false)

static func _sensitive_fern(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.027,.135,5,159,SOIL_TONE)
 var maturity := .75+.14*variant
 for stalk in 3+variant:
  var direction := _radial(stalk*2.399963+.39)
  var height := rng.randf_range(.29,.46)*maturity
  var length := rng.randf_range(.30,.50)*maturity
  var rachis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for row in 10:
   var t := row/9.0
   rachis.append(direction*length*pow(t,1.43)+Vector3.UP*height*sin(t*1.89))
   radii.append(lerpf(.0050,.0014,t))
  var green := Color("#527b43").lerp(Color("#76924c"),rng.randf_range(.09,.61))
  Forms.tube(surface,rachis,radii,green.darkened(.24),5)
  _sensitive_blade(surface,direction,length,height,stalk*.73,green)
 if variant==0:
  var curl := PackedVector3Array([Vector3.ZERO,Vector3(.027,.086,.016)])
  for segment in 11:
   var t := float(segment)/10.0
   var angle := 1.0+t*5.19
   var radius := .026*(1.0-.72*t)
   curl.append(Vector3(.040+cos(angle)*radius,.136+sin(angle)*radius,.027))
  var curls := PackedFloat32Array()
  for row in curl.size():
   curls.append(lerpf(.0049,.0014,float(row)/(curl.size()-1)))
  Forms.tube(surface,curl,curls,Color("#857c47"),5)
  return
 for stalk in variant:
  var fertile := Vector3(.037-stalk*.108,.43-stalk*.097,-.041+stalk*.108)
  Forms.tube(surface,[Vector3.ZERO,fertile*.52,fertile],[.0040,.0029,.0019],Color("#674f33"),5)
  for row in 7:
   var node := fertile*(.57+row*.069)
   for side: float in [-1.0,1.0]:
    var bead := node+Vector3(side*(.021-.0017*row),.004,0)
    Forms.tube(surface,[node,bead],[.0016,.0011],Color("#694c33"),4)
    Forms.cluster(surface,bead,Vector3(.008,.009,.008),row,Color("#795c38").darkened(.026*row),7,3)

static func _sensitive_blade(surface: SurfaceTool, heading: Vector3, length: float, height: float,
                             phase: float, tint: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var before := PackedVector3Array()
 for row in 33:
  var t := row/32.0
  var along := lerpf(.31,1.0,t)
  var spine := heading*length*pow(along,1.43)+Vector3.UP*(height*sin(along*1.89)+.003)
  var width := .128*smoothstep(0.0,.16,t)*pow(1.0-t,.68)
  var section := PackedVector3Array()
  for side: float in [-1.0,0.0,1.0]:
   var notch := absf(sin((t*5.93+.091*side)*PI))
   var margin := width*(.33+.67*pow(notch,.43))*(1.0+.065*sin(t*23.0+phase+side))
   var lip := (-.195*margin+.0034*sin(t*57.0+side)) * absf(side)
   section.append(spine+across*side*margin+Vector3.UP*lip)
  if row>0:
   var previous := (row-1)/32.0
   for panel in 2:
    var west := panel*.5
    var east := west+.5
    var color := tint.lightened(t*.09+panel*.027)
    Forms.leaf_triangle(surface,before[panel],section[panel],before[panel+1],
     Vector2(west,previous),Vector2(west,t),Vector2(east,previous),color)
    Forms.leaf_triangle(surface,section[panel],section[panel+1],before[panel+1],
     Vector2(west,t),Vector2(east,t),Vector2(east,previous),color)
  before = section

static func _jewelweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.025,.126,5,163+variant,SOIL_TONE)
 for stalk in 2:
  var direction := _radial(stalk*2.81+variant*.62)
  var top := direction*(.075+.037*stalk)+Vector3.UP*(.59+.097*stalk+.043*variant)
  var elbow := top*.53-direction*.033
  var sap := Color("#658b4c").lerp(Color("#88a25e"),rng.randf_range(.11,.45))
  Forms.tube(surface,[Vector3.ZERO,elbow,top],[.012,.0075,.0035],sap,6)
  var growing_tip := top+direction*.035+Vector3.UP*.023
  Forms.leaflet(surface,top,growing_tip,direction.cross(Vector3.UP),.012,.006,sap.darkened(.19))
  for node in 8:
   var t := .19+node*.107
   var joint := Vector3.ZERO.lerp(elbow,t/.53) if t<.53 else elbow.lerp(top,(t-.53)/.47)
   var heading := direction.rotated(Vector3.UP,node*2.399963)
   var blade := joint+heading*.026+Vector3.UP*.006
   var length := rng.randf_range(.058,.11)*(1.1-.43*t)
   var end := blade+heading*length-Vector3.UP*.018
   Forms.tube(surface,[joint,blade],[.0031,.0019],sap.darkened(.14),5)
   _outline_leaf(surface,BLUEBERRY_LEAF,blade,end,heading.cross(Vector3.UP)*length*.39,.010,sap.darkened(.26))
   if node<3 or (node+stalk+variant)%2==0:
    continue
   var bloom := joint+heading*rng.randf_range(.056,.094)-Vector3.UP*.053
   var curve := joint.lerp(bloom,.52)+Vector3.UP*.024
   Forms.tube(surface,[joint,curve,bloom],[.0029,.0020,.0012],sap,5)
   _jewelweed_bloom(surface,bloom,heading,rng.randf_range(.024,.038))

static func _jewelweed_bloom(surface: SurfaceTool, center: Vector3, heading: Vector3, size: float) -> void:
 var across := heading.cross(Vector3.UP)
 var heel := center-heading*size*.42
 var mouth := center+heading*size*.52-Vector3.UP*size*.39
 var gold := Color("#dc7a24")
 Forms.tube(surface,[heel,center,mouth],[size*.24,size*.46,size*.33],gold,9)
 var hook := heel-heading*size*.48-Vector3.UP*size*.32
 Forms.tube(surface,[heel,hook,hook-heading*size*.34+Vector3.UP*size*.29],
  [size*.185,size*.077,size*.031],Color("#c9832c"),6)
 Forms.cluster(surface,mouth-heading*size*.08,Vector3.ONE*size*.29,.28,Color("#994922"),8,3)
 for side: float in [-1.0,1.0]:
  var lip := mouth+heading*size*.62+across*size*side*.37-Vector3.UP*size*.13
  _ribbon(surface,[mouth,mouth.lerp(lip,.52)+Vector3.UP*size*.13,lip],size*.24,across,gold.lightened(.18),false,false)
  for spot in 4:
   var point := mouth.lerp(lip,.28+.16*spot)+Vector3.UP*size*(.12+.033*sin(spot*1.95))
   Forms.cluster(surface,point,Vector3(size*.058,size*.023,size*.074),side+spot,Color("#a34b29"),5,2)

static func _new_england_aster(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 for stem in 2+variant:
  var direction := _radial(stem*2.399963+.53)
  var rise := rng.randf_range(.55,.76)*(.84+.11*variant)
  var top := Vector3.UP*rise+direction*rng.randf_range(.083,.17)
  var elbow := top*.47-direction*.024
  var stalk := Color("#577340").lerp(Color("#695746"),rng.randf_range(.14,.49))
  Forms.tube(surface,[Vector3.DOWN*.008,elbow,top],[.008,.0054,.0027],stalk,5)
  for rank in 9:
   var t := .14+rank*.082
   var joint := Vector3.ZERO.lerp(elbow,t/.47) if t<.47 else elbow.lerp(top,(t-.47)/.53)
   var out := direction.rotated(Vector3.UP,rank*2.399963)
   var length := (.113-.061*t)*rng.randf_range(.86,1.12)
   _ribbon(surface,[joint,joint+out*length*.58+Vector3.UP*.014,joint+out*length-Vector3.UP*.015],
    .014,out.cross(Vector3.UP),stalk.lightened(.069),false,true)
  for flower in 3:
   var heading := direction.rotated(Vector3.UP,flower*2.399963)
   var joint := elbow.lerp(top,.68+flower*.105)
   var at := top+heading*(.060+.027*flower)+Vector3.UP*(.031-flower*.034)
   Forms.tube(surface,[joint,joint.lerp(at,.61),at],[.0032,.0027,.0016],stalk,5)
   var width := rng.randf_range(.029,.044)
   var phase := stem*.63+flower*.98
   if variant==0 and flower!=0:
    Forms.cluster(surface,at,Vector3(width*.23,width*.36,width*.23),phase,Color("#71733f"),8,4)
   elif variant==2 and flower!=1:
    var seedbed := at+Vector3.UP*.004
    Forms.cluster(surface,seedbed,Vector3(width*.35,width*.22,width*.35),phase,Color("#80684a"),9,4)
    for fiber in 18:
     var angle := phase+fiber*2.39996
     var tip := seedbed+_radial(angle)*width*(.33+.13*sin(fiber)) + Vector3.UP*width*(.30+.21*cos(fiber*1.8))
     Forms.tube(surface,[seedbed.lerp(tip,.23),tip],[.0011,.00045],Color("#c9b895"),3)
   else:
    _aster_head(surface,at,width,phase)

static func _aster_head(surface: SurfaceTool, center: Vector3, size: float, phase: float) -> void:
 var purple := Color("#8371b6").lerp(Color("#b07cac"),.35+.28*sin(phase))
 for ray in 26:
  var direction := _radial(phase+ray*TAU/26)
  var base := center+direction*size*.22
  var tip := center+direction*size*(.89+.09*sin(ray*3.19))-Vector3.UP*size*.15
  Forms.leaflet(surface,base,tip,direction.cross(Vector3.UP),size*.048,.0022,purple.lightened(.09*cos(ray)))
 Forms.cluster(surface,center+Vector3.UP*.003,Vector3(size*.32,size*.18,size*.32),phase,Color("#ac7831"),9,4)
 for disk in 16:
  var direction := _radial(disk*2.399963+phase)
  var node := center+direction*size*.29*sqrt((disk+.5)/16.0)+Vector3.UP*size*.19
  Forms.cluster(surface,node,Vector3.ONE*size*.052,phase+disk,Color("#c9973c").lightened(.16*cos(disk)),5,2)

static func _dogwood(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.041,.203,7,173+variant,SOIL_TONE)
 for cane in 4+variant:
  var direction := _radial(cane*2.399963+variant*.72)
  var height := rng.randf_range(.53,.85)
  var reach := rng.randf_range(.26,.41)
  var joint := direction*reach*.34+Vector3.UP*height*.55
  var end := direction*reach+Vector3.UP*height
  var bark := Color("#713a3d").lerp(Color("#a74541"),rng.randf_range(.08,.62))
  Forms.tube(surface,[Vector3.DOWN*.009,joint,end],[.015,.009,.0046],bark,6)
  _dogwood_leaves(surface,rng,joint,end,direction,bark,variant,5)
  var out := direction.rotated(Vector3.UP,1.15 if cane%2==0 else -1.15)
  var start := joint.lerp(end,.17)
  var fork := start+out*.128+direction*.049+Vector3.UP*.19
  Forms.tube(surface,[start,start.lerp(fork,.60),fork],[.0060,.0046,.0026],bark.lightened(.10),5)
  _dogwood_leaves(surface,rng,start.lerp(fork,.36),fork,out,bark,variant,4)
  if variant==0 or cane%3==2:
   continue
  var cluster := end+Vector3.UP*.032
  Forms.tube(surface,[end,cluster],[.0027,.0018],bark,5)
  for fruit in 9:
   var outward := _radial(fruit*2.399963)
   var berry := cluster+outward*rng.randf_range(.011,.043)+Vector3.UP*rng.randf_range(.005,.022)
   Forms.tube(surface,[cluster,berry],[.0014,.0008],bark.lightened(.20),4)
   var size := rng.randf_range(.0046,.0068)
   Forms.cluster(surface,berry,Vector3(size,size*.91,size),fruit,Color("#dcd7b8").lightened(.13*cos(fruit)),7,3)

static func _dogwood_leaves(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3, end: Vector3,
                            direction: Vector3, bark: Color, variant: int, count: int) -> void:
 for row in count:
  var t := (row+.18)/(count-.19)
  var node := root.lerp(end,t)
  var wing := direction.rotated(Vector3.UP,.68+row*1.18)
  for side: float in [-1.0,1.0]:
   var heading := wing*side
   var blade := node+heading*.024+Vector3.UP*.010
   var tip := blade+heading*rng.randf_range(.076,.127)+Vector3.UP*rng.randf_range(-.013,.044)
   Forms.tube(surface,[node,blade],[.0031,.0017],bark,4)
   var green := Color("#4b6f3b").lerp(Color("#789048"),rng.randf_range(.10,.79))
   if variant==2:
    green = green.lerp(Color("#996b55"),rng.randf_range(.13,.42))
   _ribbon(surface,[blade,blade.lerp(tip,.38)+Vector3.UP*.012,blade.lerp(tip,.73),tip],
    .036,heading.cross(Vector3.UP),green)

static func _spicebush(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.044,.21,6,771+variant,SOIL_TONE)
 var phase := rng.randf_range(0.0,TAU)
 var shoots := 4 if variant==1 else 3
 for shoot in shoots:
  var heading := _radial(phase+shoot*2.399963+rng.randf_range(-.28,.28))
  var base := heading*rng.randf_range(.021,.087)+Vector3.DOWN*.013
  var height := rng.randf_range(.88,1.34)+.23*variant
  var spread := rng.randf_range(.29,.53)*lerpf(1.24,.91,variant*.5)
  var arc := heading.cross(Vector3.UP)*rng.randf_range(-.084,.084)
  var elbow := base+heading*spread*.25+Vector3.UP*height*.48+arc
  var crown := base+heading*spread*.66+Vector3.UP*height*.78
  var tip := base+heading*spread+Vector3.UP*height
  var bark := Color("#4f4733").lerp(Color("#77714f"),rng.randf_range(.07,.63))
  Forms.tube(surface,[base,elbow,crown,tip],[.019,.012,.006,.0019],bark,7)
  _spicebush_twig(surface,rng,crown,tip,heading,variant,6)
  for fork in 3:
   var at := elbow.lerp(crown,(fork+.12)/3.0)
   var side := -1.0 if fork%2==0 else 1.0
   var outward := heading.rotated(Vector3.UP,side*rng.randf_range(.58,1.43))
   var reach := rng.randf_range(.23,.41)
   var bend := at+outward*reach*.59+Vector3.UP*reach*.53
   var finish := at+outward*reach+Vector3.UP*reach*rng.randf_range(.72,1.23)
   Forms.tube(surface,[at,bend],[.0069-.0011*fork,.0042],bark.lightened(.09),6)
   _spicebush_twig(surface,rng,bend,finish,outward,variant,5)
   if fork>0:
    var spray := outward.rotated(Vector3.UP,-side*rng.randf_range(.89,1.51))
    var sprig := bend+spray*rng.randf_range(.13,.22)+Vector3.UP*rng.randf_range(-.008,.072)
    _spicebush_twig(surface,rng,bend,sprig,spray,variant,4)

static func _spicebush_twig(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3, tip: Vector3,
                           heading: Vector3, variant: int, buds: int) -> void:
 var bend := root.lerp(tip,.46)+Vector3.UP*.012
 var stem := Color("#746f48")
 Forms.tube(surface,[root,bend,tip],[.0041,.0026,.00125],stem,5)
 for leaf in buds:
  var t := (leaf+.23)/(buds-.54)
  var node := root.lerp(bend,t/.46) if t<.46 else bend.lerp(tip,(t-.46)/.54)
  var side := -1.0 if leaf%2==0 else 1.0
  var forward := heading.rotated(Vector3.UP,side*rng.randf_range(.67,1.49))
  var start := node+forward*rng.randf_range(.009,.017)+Vector3.UP*.004
  var span := rng.randf_range(.081,.153)*lerpf(1.0,.67,smoothstep(.72,1.0,t))
  var end := start+forward*span+Vector3.UP*span*rng.randf_range(-.36,.44)
  var across := forward.cross(Vector3.UP).rotated(forward,rng.randf_range(-.39,.42))
  var green := Color("#3b5e32").lerp(Color("#748e43"),rng.randf_range(.08,.78))
  Forms.tube(surface,[node,start],[.0015,.00085],stem.lightened(.10),4)
  _outline_leaf(surface,SPICEBUSH_LEAF,start,end,across*span*.224,span*.069,green)
  if variant==0 or leaf>=buds-2 or rng.randf()>(.47 if variant==1 else .27):
   continue
  # The short fruit stalk grows out of the same node as the leaf petiole.
  var fruit := node+forward*rng.randf_range(.012,.023)-Vector3.UP*rng.randf_range(.009,.019)
  Forms.tube(surface,[node,fruit],[.00124,.00071],stem,4)
  var size := rng.randf_range(.0039,.0053)
  var tint := Color("#aa3329").lerp(Color("#c7482a"),rng.randf_range(.05,.82))
  if variant==2:
   tint = tint.lerp(Color("#9e8841"),rng.randf_range(.52,.94))
  surface.set_uv2(Vector2(0,-2))
  Forms.cluster(surface,fruit,Vector3(size,size*1.58,size*.94),t*13.0,tint,8,5)
  surface.set_uv2(Vector2(-1,-1))

static func _black_chokeberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.055,.177,7,811+variant,SOIL_TONE)
 var phase := rng.randf_range(0.0,TAU)
 for cane in 7+variant:
  var heading := _radial(phase+cane*2.39996+rng.randf_range(-.30,.30))
  var base := heading*rng.randf_range(.024,.135)+Vector3.DOWN*.017
  var outer := cane%3!=0
  var lift := rng.randf_range(.59,.86)+.10*variant+(.21 if not outer else 0.0)
  var reach := rng.randf_range(.28,.49) if outer else rng.randf_range(.13,.26)
  var curve := heading.cross(Vector3.UP)*rng.randf_range(-.066,.068)
  var elbow := base+heading*reach*.26+Vector3.UP*lift*.30+curve
  var crown := base+heading*reach*.67+Vector3.UP*lift*.70+curve*.58
  var tip := base+heading*reach+Vector3.UP*lift
  var bark := Color("#493f37").lerp(Color("#75644d"),rng.randf_range(.14,.65))
  var autumn := .0
  if variant==2:
   autumn = rng.randf_range(.48,1.0) if outer else rng.randf_range(.03,.28)
  Forms.tube(surface,[base,elbow,crown],[.011,.007,.0038],bark,6)
  _chokeberry_twig(surface,rng,crown,tip,heading,8,autumn)
  if variant>0 and cane%2==0:
   _chokeberry_fruit(surface,rng,tip,heading,variant)
  for fork in 4:
   var at := elbow.lerp(crown,(fork+.34)/4.0)
   var side := -1.0 if (fork+cane)%2==0 else 1.0
   var outward := heading.rotated(Vector3.UP,side*rng.randf_range(.66,1.33))
   var span := rng.randf_range(.16,.30)
   var end := at+outward*span+Vector3.UP*span*rng.randf_range(.50,1.03)
   _chokeberry_twig(surface,rng,at,end,outward,6,autumn)
   var spray := outward.rotated(Vector3.UP,-side*rng.randf_range(.95,1.65))
   var joint := at.lerp(end,.49)+Vector3.UP*.013
   var spur := joint+spray*rng.randf_range(.105,.177)+Vector3.UP*rng.randf_range(.058,.138)
   _chokeberry_twig(surface,rng,joint,spur,spray,5,autumn*.88)
   if variant>0 and (cane+fork)%4==0:
    _chokeberry_fruit(surface,rng,end,outward,variant)

static func _chokeberry_twig(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3, tip: Vector3,
 heading: Vector3, count: int, autumn: float) -> void:
 var bend := root.lerp(tip,.48)+Vector3.UP*.021
 var stem := Color("#756147").lerp(Color("#824337"),autumn)
 Forms.tube(surface,[root,bend,tip],[.0038,.0023,.00105],stem,5)
 for leaf in count:
  var t := (leaf+.32)/count
  var node := root.lerp(bend,t/.48) if t<.48 else bend.lerp(tip,(t-.48)/.52)
  var side := -1.0 if leaf%2==0 else 1.0
  var bearing := heading.rotated(Vector3.UP,side*rng.randf_range(.57,1.61))
  var foot := node+bearing*rng.randf_range(.006,.012)+Vector3.UP*.0025
  var span := rng.randf_range(.051,.089)*lerpf(1.0,.68,smoothstep(.62,1.0,t))
  var end := foot+bearing*span+Vector3.UP*span*rng.randf_range(-.62,.75)
  var across := bearing.cross(Vector3.UP).rotated(bearing,rng.randf_range(-.76,.84))
  var green := Color("#34502b").lerp(Color("#748b43"),rng.randf_range(.10,.82))
  var blush := Color("#8e3538").lerp(Color("#b36636"),rng.randf_range(.08,.72))
  var tint := green.lerp(blush,smoothstep(.18,.86,autumn*rng.randf_range(.58,1.41)))
  Forms.tube(surface,[node,foot],[.00123,.00068],stem,4)
  _outline_leaf(surface,CHOKEBERRY_LEAF,foot,end,across*span*.255,span*.059,tint,span>=.070)

static func _chokeberry_fruit(surface: SurfaceTool, rng: RandomNumberGenerator, tip: Vector3,
 heading: Vector3, variant: int) -> void:
 var stalk := Color("#884f45")
 var fork := tip+heading*.027+Vector3.UP*.021
 Forms.tube(surface,[tip,fork],[.00115,.00081],stalk,4)
 var phase := rng.randf_range(0.0,TAU)
 for fruit in rng.randi_range(4,7):
  var ray := _radial(phase+fruit*2.39996+rng.randf_range(-.15,.15))
  var reach := rng.randf_range(.009,.033)
  var joint := fork+ray*reach*.43+Vector3.UP*rng.randf_range(.008,.021)
  var center := fork+ray*reach+Vector3.UP*rng.randf_range(-.014,.014)
  var size := rng.randf_range(.0041,.0064)
  var axis := joint.direction_to(center)
  Forms.tube(surface,[fork,joint,center-axis*size*.78],[.00072,.00052,.00042],stalk,4)
  var tone := Color("#252037").lerp(Color("#514157"),rng.randf_range(.08,.67))
  if variant==1:
   tone = tone.lerp(Color("#79474d"),rng.randf_range(.12,.66))
  surface.set_uv2(Vector2(0,-2))
  Forms.cluster(surface,center,Vector3(size,size*.94,size),fruit*.56,tone,9,6,.24)
  surface.set_uv2(Vector2(-1,-1))
  var eye := center+axis*size
  var side := ray.cross(axis).normalized()*size*.36
  for lobe in 5:
   var lobe_angle := lobe*TAU/5
   Forms.triangle(surface,eye,eye+side.rotated(axis,lobe_angle)-axis*size*.12,
    eye+side.rotated(axis,lobe_angle+.56)*.53-axis*size*.074,Color("#211b22"))

static func _strawberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var stem := Color("#697849")
 var root := Vector3.UP*.007
 Forms.plant_roots(surface,root,.014,.091,4,106+variant,SOIL_TONE)
 _strawberry_rosette(surface,rng,root,phase,5,1.0)
 for runner in (2 if variant==0 else 1):
  var heading := _radial(phase+1.3+runner*2.58)
  var across := heading.cross(Vector3.UP)
  var reach := rng.randf_range(.23,.37)
  var tip := root+heading*reach
  var path := PackedVector3Array()
  for knot in 6:
   var t := float(knot)/5.0
   path.append(root.lerp(tip,t)+sin(t*PI)*(across*.033+Vector3.UP*.009))
  Forms.tube(surface,path,[.0021,.0020,.0018,.0017,.00145,.0013],Color("#765739"),5)
  Forms.plant_roots(surface,tip,.007,.048,4,89+runner,SOIL_TONE)
  _strawberry_rosette(surface,rng,tip,phase+runner,3,.48)
 if variant==0:
  return
 for shoot in (3 if variant==1 else 2):
  var heading := _radial(phase-.86+shoot*1.31)
  var arch := root+heading*.051+Vector3.UP*rng.randf_range(.11,.15)
  var end := arch+heading*rng.randf_range(.04,.062)+Vector3.UP*(.009 if variant==1 else -.048)
  Forms.tube(surface,[root,arch,end],[.0027,.0019,.00135],stem,5)
  var size := rng.randf_range(.82,1.2)
  for sepal in 5:
   var ray := _radial(phase+sepal*TAU/5.0)
   Forms.leaflet(surface,end,end+ray*.010*size-Vector3.UP*.002,ray.cross(Vector3.UP),
    .0027*size,.0007,stem)
  if variant==1:
   _strawberry_flower(surface,end+Vector3.UP*.001,heading,.017*size)
  else:
   _strawberry_fruit(surface,end-Vector3.UP*.010*size,size,
    Color("#a62920") if shoot==0 else Color("#bd674d"))

static func _strawberry_rosette(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3,
 phase: float, leaves: int, size: float) -> void:
 for leaf in leaves:
  var heading := _radial(phase+leaf*2.39996+rng.randf_range(-.25,.25))
  var span := rng.randf_range(.048,.071)*size
  var joint := root+heading*span*rng.randf_range(.74,1.32)+Vector3.UP*span*rng.randf_range(1.12,2.0)
  var knee := root.lerp(joint,.52)-heading*.018*size
  var tint := Color("#365a2b").lerp(Color("#58783b"),rng.randf_range(.04,.64))
  Forms.tube(surface,[root,knee,joint],[.0028*size,.0021*size,.00135*size],
   tint.darkened(.08),5)
  for side: float in [-1.0,0.0,1.0]:
   var central := side==0.0
   var direction := heading.rotated(Vector3.UP,side*rng.randf_range(.85,1.12))
   var base := joint+direction*span*(.19 if central else .035)
   var tip := base+direction*span*(1.0 if central else .83)+Vector3.UP*span*rng.randf_range(-.16,.17)
   var across := direction.cross(Vector3.UP)
   if central:
    Forms.tube(surface,[joint,base],[.0014*size,.00095*size],tint.lightened(.13),4)
   _outline_leaf(surface,STRAWBERRY_LEAF,base,tip,across*span*(.365 if central else .32),
    span*.083,tint.lightened(.06*side))

static func _strawberry_flower(surface: SurfaceTool, center: Vector3, heading: Vector3, size: float) -> void:
 const PETAL := [Vector2(0,.15),Vector2(-.24,.38),Vector2(-.325,.69),Vector2(-.24,.925),
  Vector2(-.075,1.0),Vector2(.095,.977),Vector2(.26,.89),Vector2(.34,.68),Vector2(.25,.42)]
 for petal in 5:
  var ray := heading.rotated(Vector3.UP,petal*TAU/5.0)
  var across := ray.cross(Vector3.UP)
  var tint := Color("#e2dbcb").lightened(.05+.029*cos(petal*2.81))
  var ridge := center+size*(ray*.65+Vector3.UP*.16)
  for edge in PETAL.size():
   var from: Vector2 = PETAL[edge]
   var to: Vector2 = PETAL[(edge+1)%PETAL.size()]
   var a := center+size*(ray*from.y+across*from.x+Vector3.UP*from.y*.18)
   var b := center+size*(ray*to.y+across*to.x+Vector3.UP*to.y*.18)
   Forms.triangle(surface,ridge,b,a,tint)
 Forms.cluster(surface,center+Vector3.UP*size*.11,Vector3(.24,.14,.24)*size,.4,Color("#d6ae38"),8,4)

static func _strawberry_fruit(surface: SurfaceTool, center: Vector3, size: float, tint: Color) -> void:
 # Each panel dips under an achene so the seed sits in the surface.
 const PROFILE := [Vector2(0,.010),Vector2(.009,.008),Vector2(.012,.002),
  Vector2(.010,-.006),Vector2(.006,-.011),Vector2(0,-.013)]
 const SIDES := 9
 var rings: Array[PackedVector3Array] = []
 for row in PROFILE.size():
  var profile: Vector2 = PROFILE[row]*size
  var ring := PackedVector3Array()
  for index in SIDES:
   ring.append(center+_radial(index*TAU/SIDES+row*.319)*profile.x+Vector3.UP*profile.y)
  rings.append(ring)
 for row in PROFILE.size()-1:
  for index in SIDES:
   var next := (index+1)%SIDES
   var panel := [rings[row][index],rings[row+1][index],rings[row+1][next],rings[row][next]]
   var top := row==0
   var bottom := row==PROFILE.size()-2
   var mid: Vector3 = (panel[0]+panel[1]+panel[2]+panel[3])*.25
   var skin := tint.lightened(.038*sin(row*3.2+index*1.7))
   var pit := mid.lerp(center,.115)
   for edge in 4:
    if (top and edge==3) or (bottom and edge==1):
     continue
    Forms.triangle(surface,panel[edge],panel[(edge+1)%4],pit,skin)
   if not top and not bottom:
    var outward := (mid-center).normalized()
    var cross := outward.cross(Vector3.UP).normalized()*.00061*size
    var axis := cross.normalized().cross(outward)*.00111*size
    var seed := pit+outward*.00028*size
    Forms.triangle(surface,seed+axis,seed-cross,seed+cross,Color("#cd9859"))
    Forms.triangle(surface,seed-axis,seed+cross,seed-cross,Color("#a86134"))

static func _partridgeberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var stem := Color("#6c6444")
 for runner in 3:
  var direction := _radial(phase+runner*2.19)
  var cross := direction.cross(Vector3.UP)
  var reach := rng.randf_range(.17,.245)
  var curve := rng.randf_range(-.049,.059)
  var path := PackedVector3Array([Vector3.UP*.006])
  for knot in 6:
   var t := float(knot+1)/6.0
   var joint := direction*reach*t+cross*sin(t*2.05)*curve+Vector3.UP*(.009+.006*sin(knot*1.72+runner))
   path.append(joint)
   if knot%2==0:
    Forms.tube(surface,[joint,joint+cross*.004-Vector3.UP*.029],[.0013,.00051],SOIL_TONE,4)
   for side: float in [-1.0,1.0]:
    var ray := direction.rotated(Vector3.UP,side*rng.randf_range(.96,1.48))
    var length := rng.randf_range(.020,.032)*lerpf(1.0,.64,smoothstep(.60,1.0,t))
    var base := joint+ray*.004+Vector3.UP*.002
    var tip := base+ray*length+Vector3.UP*rng.randf_range(.004,.012)
    var width := ray.cross(Vector3.UP)
    var tint := Color("#325733").lerp(Color("#648448"),rng.randf_range(.06,.61))
    Forms.tube(surface,[joint,base],[.0012,.00082],stem,4)
    _outline_leaf(surface,PARTRIDGEBERRY_LEAF,base,tip,width*length*.49,.0027,tint)
    var vein := base.lerp(tip,.39)+Vector3.UP*.00285
    Forms.triangle(surface,base,width*.00043+vein,vein-width*.00043,Color("#81945d"))
    Forms.triangle(surface,vein-width*.00043,vein+width*.00043,base.lerp(tip,.86)+Vector3.UP*.00112,
     Color("#8f9e63"))
  Forms.tube(surface,path,[.002,.0018,.00175,.0015,.0014,.0012,.00095],stem,5)
  if variant>0:
   _partridgeberry_tip(surface,path[5],direction,variant)

static func _partridgeberry_tip(surface: SurfaceTool, node: Vector3, direction: Vector3, variant: int) -> void:
 var cross := direction.cross(Vector3.UP)
 var fork := node+direction*.004+Vector3.UP*.009
 Forms.tube(surface,[node,fork],[.0017,.00125],Color("#63804a"),5)
 if variant==1:
  for side: float in [-1.0,1.0]:
   var rim := fork+cross*side*.006+Vector3.UP*.009
   var petal := Color("#efe8dc")
   Forms.tube(surface,[fork,fork.lerp(rim,.63),rim],[.0016,.0019,.0030],petal,6)
   for lobe in 4:
    var ray := direction.rotated(Vector3.UP,lobe*PI*.5+.21*side)
    var lip := rim+ray*.0061+Vector3.UP*.0011
    _ribbon(surface,[rim,rim.lerp(lip,.57)+Vector3.UP*.002,lip],.00188,
     ray.cross(Vector3.UP),petal,false,false)
 else:
  var fruit := fork+Vector3.UP*.0042
  Forms.cluster(surface,fruit,Vector3(.0068,.00555,.0061),.83,Color("#981c20"),12,7)
  for side: float in [-1.0,1.0]:
   var scar := fruit+cross*side*.00247+Vector3.UP*.00492
   Forms.cluster(surface,scar,Vector3(.00128,.00039,.00094),1.2,Color("#65281e"),6,3)

static func _spatterdock(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var root := Vector3.DOWN*SPATTERDOCK_STEM_DEPTH
 var phase := rng.randf_range(0.0,TAU)
 var stalk := Color("#657748")
 var runner := _radial(phase+.44)*.070
 var rhizome := Color("#746448")
 Forms.tube(surface,[root-runner+Vector3.UP*.006,root+Vector3.UP*.014,root+runner+Vector3.UP*.009],
  [.009,.020,.006],rhizome,7,.86)
 Forms.plant_roots(surface,root,.022,.086,5,32+variant,rhizome.darkened(.15))
 for leaf in (3 if variant==0 else 4):
  var heading := _radial(phase+leaf*2.39996)
  var height := rng.randf_range(.020,.032)
  if variant==2 and leaf==2:
   height += .075
  var foot := heading*rng.randf_range(.071,.150)+Vector3.UP*height
  var bend := root.lerp(foot,.63)+heading*.049
  Forms.tube(surface,[root,bend,foot],[.009,.0069,.0042],stalk,7,.73)
  var width := rng.randf_range(.071,.100)
  var length := rng.randf_range(.156,.225)
  var tone := Color("#466932").lerp(Color("#6d873d"),rng.randf())
  var tip := foot+heading*length+Vector3.UP*rng.randf_range(-.004,.006)
  _outline_leaf(surface,SPATTERDOCK_LEAF,foot,tip,heading.cross(Vector3.UP)*width,.007,tone)
 for leaf in (4 if variant==0 else 3):
  var heading := _radial(phase+.65+leaf*2.39996)
  var foot := heading*rng.randf_range(.075,.15)+Vector3.DOWN*rng.randf_range(.29,.59)
  var tip := foot+heading*.126+Vector3.UP*.103
  Forms.tube(surface,[root,root.lerp(foot,.61)-heading*.021,foot],[.006,.0044,.0027],stalk.darkened(.15),5)
  var thin_leaf := Color("#6e6e42").lerp(Color("#8b674b"),rng.randf())
  _ribbon(surface,[foot,foot.lerp(tip,.36)+Vector3.UP*.022,foot.lerp(tip,.70),tip],
   rng.randf_range(.043,.073),heading.cross(Vector3.UP),thin_leaf,true)
 var top := Vector3(-.072,.099+variant*.026,-.036)
 Forms.tube(surface,[root,Vector3(-.033,-.27,.014),top],[.010,.008,.0048],stalk,7)
 _spatterdock_head(surface,top,phase,variant)

static func _spatterdock_head(surface: SurfaceTool, top: Vector3, phase: float, variant: int) -> void:
 if variant==2:
  var shoulder := top+Vector3.UP*.022
  var neck := top+Vector3.UP*.045
  Forms.tube(surface,[top,top+Vector3.UP*.010,shoulder,neck,neck+Vector3.UP*.005],
   [.005,.014,.015,.007,.0091],Color("#748550"),10,.94,.077)
  Forms.cluster(surface,neck+Vector3.UP*.006,Vector3(.0098,.0027,.0098),phase,Color("#8f8d47"),11,3)
  return
 for sepal in 6:
  var heading := _radial(phase+sepal*TAU/6)
  var closed := variant==0
  var rim := top+heading*(.011 if closed else .025)+Vector3.UP*(.027 if closed else .019)
  var bend := top+heading*(.018 if closed else .023)+Vector3.UP*.006
  var tone := Color("#9c993f") if closed else Color("#e2b735").lightened(.07*sin(sepal*2.88))
  _ribbon(surface,[top-Vector3.UP*.005,bend,bend.lerp(rim,.60),rim],
   .013,heading.cross(Vector3.UP),tone,false,false)
 if variant==0:
  return
 var disc := top+Vector3.UP*.018
 Forms.cluster(surface,disc,Vector3(.011,.0032,.011),phase,Color("#c99b28"),12,3)
 for index in 13:
  var radial := _radial(phase+index*TAU/13)
  var base := disc+radial*.008-Vector3.UP*.006
  var anther := base+radial*.008+Vector3.UP*.009
  Forms.tube(surface,[base,anther],[.0008,.0014],Color("#d8a637"),4)

static func _wild_celery(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.018,.166,7,113,SOIL_TONE)
 for leaf in 9:
  var heading := _radial(leaf*2.4)
  var across := heading.cross(Vector3.UP)
  var path := PackedVector3Array()
  var height := rng.randf_range(.22,.56)
  for row in 11:
   var t := row/10.0
   path.append(heading*(.024+.20*t*t)+Vector3.UP*(height*sin(t*1.96))+across*.049*sin(t*4.6)*t)
  _ribbon(surface,path,rng.randf_range(.013,.027),across,Color("#48753d").lightened(.020*leaf))

static func _arrowhead(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var stalk := Color("#6a8541")
 var blade := Color("#547a35")
 Forms.plant_roots(surface,Vector3.ZERO,.023,.16,7,145,SOIL_TONE)
 for leaf in 6:
  var heading := _radial(leaf*2.39996)
  var across := heading.cross(Vector3.UP)
  var length := rng.randf_range(.148,.241)
  var height := rng.randf_range(.31,.61)
  var petiole := heading*rng.randf_range(.098,.193)+Vector3.UP*height
  var axis := (heading*.86+Vector3.UP*.45)*length
  var ridge := length*.079
  var foot := petiole-axis*.39-Vector3.UP*ridge
  Forms.tube(surface,[heading*.017,petiole*.48+Vector3.UP*.05,petiole],[.008,.006,.0034],stalk,5)
  _outline_leaf(surface,ARROWHEAD_LEAF,foot,foot+axis,across*length*.70,ridge,blade.lightened(.026*leaf))
 var inflorescence := Vector3(.053,.82,-.026)
 Forms.tube(surface,[Vector3.ZERO,inflorescence*.56,inflorescence],[.009,.005,.0025],stalk,6)
 for tier in 3:
  var ring := inflorescence-Vector3.UP*tier*.059
  for index in 3:
   var facing := _radial((index+tier*.17)*TAU/3)
   var flower := ring+facing*(.035+tier*.008)+Vector3.UP*.012
   Forms.tube(surface,[ring,flower],[.0026,.0018],stalk,5)
   _arrowhead_bloom(surface,flower,index*.78,.021+tier*.0016)

static func _arrowhead_bloom(surface: SurfaceTool, flower: Vector3, phase: float, size: float) -> void:
 for index in 3:
  var heading := _radial(phase+index*TAU/3)
  var petal := PackedVector3Array()
  for row in 6:
   var t := row/5.0
   petal.append(flower+heading*size*t+Vector3.UP*size*(.32*t*t-.11*sin(PI*t)))
  _ribbon(surface,petal,size*.49,heading.cross(Vector3.UP),Color("#f8f0dd"),false,false)
 Forms.cluster(surface,flower+Vector3.UP*size*.12,Vector3(size*.24,size*.12,size*.24),
  phase,Color("#d8a83a"),6,3)

static func _duckweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var colonies := 155 if variant<2 else 89
 var phase := rng.randf_range(0,TAU)
 for cluster in colonies:
  var angle := phase+cluster*2.39996+rng.randf_range(-.26,.26)
  var radius := DUCKWEED_PATCH_RADIUS*(.82+.071*sin(angle*3.0+phase))*sqrt(float(cluster)/colonies)
  var center := _radial(angle)*radius
  center.z *= .63+.13*variant
  if variant==1 and absf(center.z-.021*sin(center.x*34.0))<.012:
   continue
  center.y = DUCKWEED_FROND_HEIGHT
  var count := rng.randi_range(2,4)
  var tint := Color("#5a7737").lerp(Color("#94a250"),rng.randf())
  for frond in count:
   var heading := _radial(angle+frond*TAU/count+rng.randf_range(-.19,.19))
   var across := heading.cross(Vector3.UP)
   var length := rng.randf_range(.0017,.0032)*(1.08 if frond==0 else .85)
   var foot := center+heading*length*.86
   var crown := foot+Vector3.UP*.00057
   for edge in 7:
    var a := float(edge)*TAU/7
    var b := float(edge+1)*TAU/7
    var p := foot+heading*cos(a)*length+across*sin(a)*length*.64
    var q := foot+heading*cos(b)*length+across*sin(b)*length*.64
    Forms.triangle(surface,crown,p,q,tint.lightened(.058*cos(edge*1.41+frond)))
   var root := foot+heading*length*.30-Vector3.UP*rng.randf_range(.021,.035)
   var bend := foot.lerp(root,.60)+across*.0013
   var thickness := across*.00015
   Forms.triangle(surface,foot-thickness,foot+thickness,bend,Color("#75754d"))
   Forms.triangle(surface,foot-thickness,bend,root,Color("#858264"))

static func _bulrush(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.011,.027,.17,6,281+variant,Color("#57543b"))
 var phase := rng.randf_range(0.0,TAU)
 for shoot in (4 if variant==0 else 5):
  var facing := _radial(phase+shoot*2.39996+rng.randf_range(-.19,.19))
  var foot := facing*rng.randf_range(.026,.112)-Vector3.UP*.012
  var height := rng.randf_range(.90,1.17) if variant==0 else rng.randf_range(1.02,1.41)
  var lean := facing*rng.randf_range(.068,.174)
  var sheath_top := foot+Vector3.UP*height*.22+lean*.043
  var fork := foot+Vector3.UP*height*.87+lean*.67
  var tip := foot+Vector3.UP*height+lean
  var width := rng.randf_range(.0083,.0121)
  var tone := Color("#496d5a").lerp(Color("#6d815b"),rng.randf_range(.07,.76))
  tone = tone.lerp(Color("#8e8161"),.27 if variant==2 and shoot%3==1 else 0.0)
  Forms.tube(surface,[foot,foot.lerp(sheath_top,.61),sheath_top],
   [width*1.12,width*.98,width*.82],tone.lerp(Color("#716046"),.45),7)
  Forms.tube(surface,[sheath_top,foot+Vector3.UP*height*.48+lean*.24,fork,tip],
   [width*.82,width*.73,width*.45,width*.087],tone,7)
  if variant>0 and shoot!=3:
   _bulrush_head(surface,fork,facing,rng,variant)

static func _bulrush_head(surface: SurfaceTool, fork: Vector3, facing: Vector3,
 rng: RandomNumberGenerator, variant: int) -> void:
 var base := fork+facing*.016+Vector3.UP*.007
 var straw := Color("#766442") if variant==2 else Color("#797444")
 Forms.tube(surface,[fork,base],[.0031,.00195],straw,5)
 for branch in rng.randi_range(3,5):
  var heading := facing.rotated(Vector3.UP,rng.randf_range(-1.19,1.31))
  var reach := rng.randf_range(.026,.083)
  var bend := base+heading*reach*.55+Vector3.UP*rng.randf_range(.021,.041)
  var tip := base+heading*reach+Vector3.UP*rng.randf_range(-.026,.019)
  Forms.tube(surface,[base,bend,tip],[.00165,.00117,.00064],straw,4)
  for spike in (3 if branch==0 else 2):
   var turn := heading.rotated(Vector3.UP,spike*2.4)
   var join := bend.lerp(tip,.35+.30*spike)
   var stalk := join+turn*(.006+.002*spike)+Vector3.UP*rng.randf_range(-.005,.009)
   Forms.tube(surface,[join,stalk],[.00069,.00037],straw,4)
   var length := rng.randf_range(.009,.018)
   var axis := Vector3.UP.lerp(turn,.29+.18*spike).normalized()
   var center := stalk+axis*length*.48
   var tone := (Color("#77472b") if variant==2 else Color("#977044")).lightened(rng.randf_range(0.0,.18))
   Forms.tube(surface,[stalk,center,stalk+axis*length],[length*.12,length*.20,.0007],tone,6)
   for scale in 8:
    var side := turn.rotated(Vector3.UP,scale*2.39996)
    var along := .25+float(scale)*.074
    var root := stalk+axis*length*along+side*(length*.16)
    Forms.leaflet(surface,root,root+axis*length*.21+side*length*.073,side.cross(axis),
     length*.087,length*.043,tone.lightened(.094+.038*sin(scale*2.4)))

static func _water_plantain(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.030,.14,6,361+variant,Color("#595236"))
 var phase := rng.randf_range(0.0,TAU)
 var stem := Color("#60723c")
 var rose := Color("#706347")
 for blade in 7:
  var heading := _radial(phase+blade*2.39996+rng.randf_range(-.22,.23))
  var base := heading*.021-Vector3.UP*.011
  var height := rng.randf_range(.27,.45) if blade<5 else rng.randf_range(.16,.29)
  var reach := rng.randf_range(.082,.168)
  var joint := base+heading*reach+Vector3.UP*height
  var knee := base.lerp(joint,.53)-heading*.027
  var green := Color("#3c6938").lerp(Color("#708645"),rng.randf_range(.08,.63))
  Forms.tube(surface,[base,knee,joint],[.0071,.0054,.0033],stem,7,.69)
  var length := rng.randf_range(.12,.221)*(1.0 if blade<5 else .68)
  var pitch := Vector3.UP*rng.randf_range(.19,.58)
  var tip := joint+(heading+pitch)*length
  var path := PackedVector3Array()
  for row in 9:
   var t := row/8.0
   path.append(joint.lerp(tip,t)+Vector3.UP*(length*.26*sin(t*PI)-length*.10*t*t))
  _ribbon(surface,path,length*.313,heading.cross(Vector3.UP),green,true)
 if variant==0:
  return
 var axis := _radial(phase+1.73)
 var height := rng.randf_range(.74,.91)
 var top := Vector3.UP*height+axis*.077
 var first := Vector3.UP*height*.52+axis*.028
 Forms.tube(surface,[Vector3.DOWN*.008,first,top],[.0066,.0049,.00135],stem.lerp(rose,.47),6)
 for tier in 4:
  var level := float(tier)/4.0
  var fork := first.lerp(top,level)
  for branch in 3:
   var out := _radial(phase+branch*TAU/3.0+tier*.49+rng.randf_range(-.19,.23))
   var spread := lerpf(.188,.050,level)*rng.randf_range(.79,1.17)
   var elbow := fork+out*spread*.55+Vector3.UP*.023
   var pedicel := elbow+out*spread*.45+Vector3.UP*rng.randf_range(.038,.086)
   Forms.tube(surface,[fork,elbow,pedicel],[.0024,.00165,.00058],stem,4)
   _plantain_head(surface,pedicel,out,variant,false)
   if tier<3:
    for side: float in [-1.0,1.0]:
     var offshoot := out.rotated(Vector3.UP,side*rng.randf_range(.52,.85))
     var bud := elbow+offshoot*spread*.26+Vector3.UP*rng.randf_range(.023,.058)
     Forms.tube(surface,[elbow,bud],[.00125,.00052],stem,4)
     _plantain_head(surface,bud,offshoot,variant,side<0.0 and tier%2==0)
 _plantain_head(surface,top,axis,variant,true)

static func _plantain_head(surface: SurfaceTool, center: Vector3, facing: Vector3, variant: int,
 closed: bool) -> void:
 var green := Color("#829249")
 for sepal in 3:
  var out := facing.rotated(Vector3.UP,sepal*TAU/3.0)
  Forms.leaflet(surface,center,center+out*.0043+Vector3.UP*.0017,out.cross(Vector3.UP),.00155,.00058,green)
 if variant==2:
  # The flattened achenes form an open ring, above the three persistent sepals.
  for husk in 11:
   var out := facing.rotated(Vector3.UP,husk*TAU/11.0)
   var base := center+Vector3.UP*.0034+out*.0012
   Forms.leaflet(surface,base,base+out*.0042+Vector3.UP*.0015,out.cross(Vector3.UP),
    .00145,.00107,green.lerp(Color("#a3935c"),.4+.15*sin(husk*2.31)))
 elif closed:
  Forms.cluster(surface,center+Vector3.UP*.0031,Vector3(.0032,.0039,.0032),.29,Color("#e0cbc2"),7,3)
 else:
  for petal in 3:
   var out := facing.rotated(Vector3.UP,(petal+.48)*TAU/3.0)
   var tip := center+out*.0082+Vector3.UP*.0018
   _ribbon(surface,[center,center.lerp(tip,.62)+Vector3.UP*.0008,tip],.0037,
    out.cross(Vector3.UP),Color("#efe5e3"),false,false)
  for anther in 6:
   var out := facing.rotated(Vector3.UP,anther*TAU/6.0)
   Forms.cluster(surface,center+out*.002+Vector3.UP*.0026,Vector3(.00081,.00061,.00081),
    .6,Color("#d5ae5e"),5,2)

static func _bur_reed(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.009,.027,.16,6,114,Color("#61563a"))
 var phase := rng.randf_range(0.0,TAU)
 for blade in 9:
  var side := float(blade%2*2-1)
  var heading := _radial(phase+side*PI*.5+rng.randf_range(-.61,.61))
  var foot := heading*.028
  var height := rng.randf_range(.48,.84)
  var reach := rng.randf_range(.13,.31)
  var path := PackedVector3Array()
  for row in 8:
   var t := row/7.0
   path.append(foot+heading*pow(t,2.0)*reach+Vector3.UP*height*sin(t*1.91))
  var across := Vector3(-heading.z,0,heading.x)
  var blade_tone := Color("#416536").lerp(Color("#829342"),rng.randf_range(.13,.65))
  _ribbon(surface,path,rng.randf_range(.013,.025),across,blade_tone,false,false)
  var midrib := PackedFloat32Array([.0034,.0031,.0027,.0022,.0019,.0014,.0009,.0004])
  Forms.tube(surface,path,midrib,blade_tone.lightened(.08),3)
 for stalk in 2:
  var heading := _radial(phase+.29+stalk*2.31)
  var height := .69+stalk*.14
  var top := heading*.096+Vector3.UP*height
  var elbow := top*.53+heading*.018
  Forms.tube(surface,[Vector3.ZERO,elbow,top],[.008,.005,.0025],Color("#64763d"),6)
  for fork in 3:
   var stem := elbow.lerp(top,.22+fork*.25)
   var out := heading.rotated(Vector3.UP,float(fork%2*2-1)*.91)
   var head := stem+out*(.094-fork*.013)+Vector3.UP*(.044+.012*fork)
   Forms.tube(surface,[stem,stem.lerp(head,.63)-Vector3.UP*.012,head],
    [.0034,.0024,.0017],Color("#718444"),4)
   _bur_head(surface,head,.023-fork*.0025,float(stalk*3+fork),rng)
  for male in 2:
   var at := top-Vector3.UP*(.024+.032*male)
   Forms.cluster(surface,at,Vector3(.010,.009,.010),phase+male,Color("#a5a15d"),7,3)

static func _bur_head(surface: SurfaceTool, center: Vector3, radius: float, phase: float,
                      rng: RandomNumberGenerator) -> void:
 Forms.cluster(surface,center,Vector3.ONE*radius,phase,Color("#5f7838"),8,4)
 for fruit in 22:
  var y := (fruit+.5)/11.0-1.0
  var latitude := sqrt(1.0-y*y)
  var angle := fruit*2.399963+phase
  var axis := Vector3(cos(angle)*latitude,y,sin(angle)*latitude)
  var root := center+axis*radius*.82
  var shoulder := center+axis*radius*rng.randf_range(1.05,1.25)
  var tip := center+axis*radius*rng.randf_range(1.25,1.48)+Vector3.UP*radius*.11
  var tint := Color("#637b35").lerp(Color("#9cab57"),rng.randf_range(.18,.78))
  Forms.tube(surface,[root,shoulder,tip],[radius*.22,radius*.16,.0007],tint,4)

static func _stargrass(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var root := Vector3.DOWN*STARGRASS_STEM_DEPTH
 for stem in 5:
  var direction := _radial(stem*2.399963+.15)
  var end_y := .051 if stem<3 else -.029
  var tip := direction*rng.randf_range(.074,.143)+Vector3.UP*end_y
  var bend := root.lerp(tip,.58)-direction*.053
  var green := Color("#4c803a").lerp(Color("#79a451"),rng.randf_range(.22,.76))
  Forms.tube(surface,[root,bend,bend.lerp(tip,.58),tip],[.0034,.003,.0024,.0011],green.darkened(.17),5)
  for node in 7:
   var t := .18+node*.112
   var at := root.lerp(bend,t/.58) if t<.58 else bend.lerp(tip,(t-.58)/.42)
   var heading := direction.rotated(Vector3.UP,(1.0 if node%2==0 else -1.0)*rng.randf_range(.61,1.38))
   var length := rng.randf_range(.079,.174)
   var rise := .038+.020*sin(node)
   var blade := at+heading*length+Vector3.UP*rise
   _ribbon(surface,[at,at.lerp(blade,.47)+Vector3.UP*.018,blade],.0048,
    heading.cross(Vector3.UP),green.lightened(.038*cos(node)),false,false)
  if stem<3:
   _stargrass_flower(surface,tip,rng.randf_range(.021,.027),stem*.83)

static func _stargrass_flower(surface: SurfaceTool, center: Vector3, size: float, phase: float) -> void:
 var yellow := Color("#edb928")
 for tepal in 6:
  var heading := _radial(phase+tepal*TAU/6)
  var length := size*(.88+.12*cos(tepal*2.1))
  var path := PackedVector3Array()
  for row in 8:
   var t := row/7.0
   var lift := (.29*sin(t*2.03)+.033*t*t)*size
   path.append(center+heading*length*t+Vector3.UP*lift)
  _ribbon(surface,path,size*.205,heading.cross(Vector3.UP),
   yellow.lightened(.061*sin(tepal*1.8)),false,false)
  var streak := center+heading*length*.48+Vector3.UP*size*.25
  Forms.leaflet(surface,center+Vector3.UP*size*.13,streak,heading.cross(Vector3.UP),
   size*.045,size*.023,Color("#d8a12d"))
 for stamen in 3:
  var side := _radial(phase+.28+stamen*TAU/3)
  var base := center+side*size*.062
  var tip := center+side*size*.145+Vector3.UP*size*.26
  Forms.tube(surface,[base,tip],[size*.024,size*.043],Color("#df992c"),4)

static func _jack_in_the_pulpit(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var leaf_green := Color("#4f753a")
 var base := Vector3.DOWN*.012
 for stalk in (1 if variant==0 else 2):
  var heading := _radial(phase+stalk*2.45)
  var elbow := heading*.027+Vector3.UP*.14
  var fork := heading*.058+Vector3.UP*(.28+.079*stalk)
  Forms.tube(surface,[base,elbow,fork],[.0051,.0038,.0021],Color("#75874d"),6)
  for leaflet in 3:
   var branch := heading.rotated(Vector3.UP,(leaflet-1)*1.05)
   var length := rng.randf_range(.093,.132)*(.79 if leaflet!=1 else 1.19)
   var blade := fork+branch*length*.13+Vector3.UP*.007
   var tip := blade+branch*length-Vector3.UP*length*rng.randf_range(.082,.37)
   Forms.tube(surface,[fork,blade],[.0019,.0011],Color("#778948"),4)
   _ribbon(surface,[blade,blade.lerp(tip,.33)+Vector3.UP*.011,blade.lerp(tip,.68)+Vector3.UP*.009,tip],
    length*.268,branch.cross(Vector3.UP),leaf_green.lightened(rng.randf_range(.0,.20)))
 var face := _radial(phase+1.81)
 var side := face.cross(Vector3.UP)
 var mid := face*.028+Vector3.UP*.158
 var mouth := face*.064+Vector3.UP*(.268+variant*.013)
 Forms.tube(surface,[base,mid,mouth],[.0064,.0056,.0042],Color("#72854a"),7)
 var plum := Color("#694346") if variant!=0 else Color("#6f8c4c")
 var lime := Color("#9da963")
 var stages := [Vector3(-.012,.010,.04),Vector3(.006,.021,.10),Vector3(.037,.031,.49),Vector3(.067,.027,1.02)]
 var collars: Array[PackedVector3Array] = []
 const RIBS := 22
 for stage: Vector3 in stages:
  var collar := PackedVector3Array()
  for rib in RIBS+1:
   var angle := lerpf(stage.z,TAU-stage.z,float(rib)/RIBS)
   var ring := face*cos(angle)+side*sin(angle)*1.07
   var y := stage.x+.008*pow(absf(sin(angle)),2.0)*smoothstep(.018,.067,stage.x)
   collar.append(mouth+Vector3.UP*y+ring*stage.y)
  collars.append(collar)
 for row in collars.size()-1:
  for rib in RIBS:
   var tint := plum.lerp(lime,.23+.53*pow(.5+.5*cos(rib*2.4),2.4))
   var a := collars[row][rib]
   var b := collars[row+1][rib]
   var c := collars[row][rib+1]
   var d := collars[row+1][rib+1]
   Forms.triangle(surface,a,b,c,tint.darkened(.09))
   Forms.triangle(surface,c,b,d,tint)
 # The hood bends out over the upright flower spike and leaves the front open.
 var back := mouth-face*.024+Vector3.UP*.055
 var crest := mouth-face*.037+Vector3.UP*.147
 var brow := mouth+face*.030+Vector3.UP*.148
 var point := mouth+face*.064+Vector3.UP*.086
 var hood := PackedVector3Array()
 for row in 9:
  hood.append(back.bezier_interpolate(crest,brow,point,row/8.0))
 _ribbon(surface,hood,.036,side,plum.lerp(lime,.54),false,false)
 var jack := mouth+Vector3.UP*.058+face*.002
 Forms.tube(surface,[mouth-Vector3.UP*.002,mouth+Vector3.UP*.031,jack],[.0053,.0072,.0061],Color("#799452"),8)
 Forms.cluster(surface,jack,Vector3(.0061,.0102,.0061),phase,Color("#839a55"),9,5)

static func _water_marigold(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var lean := _radial(phase)
 var bank := lean.cross(Vector3.UP)
 var reach := rng.randf_range(.044,.088)
 var leaf_hue := Color("#486c32").lerp(Color("#71883f"),rng.randf_range(.14,.65))
 var stem := Color("#637842")
 var path := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 8:
  var t := row/7.0
  var y := lerpf(-WATER_MARIGOLD_STEM_DEPTH,-.058,pow(t,.87))
  var at := Vector3.UP*y+lean*reach*t+bank*.026*sin(t*PI*1.2)
  path.append(at)
  radii.append(lerpf(.0035,.0019,t))
  if row>0:
   var fan := (.035+.029*sin(t*PI*.82))*rng.randf_range(.87,1.14)
   _water_marigold_fans(surface,at,phase+row*.48,fan,leaf_hue.lightened(.09*t))
 var seam := path[-1]
 for row in 2:
  var at := seam+lean*(.009+.012*row)+Vector3.UP*(.100+.071*row)
  path.append(at)
  radii.append(.0018-.00021*row)
  var leaf_phase := phase+.61+row*PI*.5
  for side in 2:
   var ray := _radial(leaf_phase+side*PI)
   var length := rng.randf_range(.032,.046)*lerpf(1.0,.81,float(row))
   var blade := at+ray*length+Vector3.UP*length*(.36-.13*row)
   _outline_leaf(surface,WATER_MARIGOLD_LEAF,at,blade,ray.cross(Vector3.UP)*length*.22,
    length*.077,leaf_hue.lightened(.12))
 var tip := path[-1]+lean*.026+Vector3.UP*(.084+.018*variant)
 path.append(tip)
 radii.append(.0013)
 Forms.tube(surface,path,radii,stem,6)
 _water_marigold_head(surface,tip,phase,variant)

static func _water_marigold_fans(surface: SurfaceTool, node: Vector3, phase: float,
                                length: float, tint: Color) -> void:
 # Two leaves divide at the stem into six main lobes with threadlike forks.
 for leaf in 2:
  for lobe in 3:
   var ray := _radial(phase+leaf*PI+(lobe-1)*.72)
   var edge := ray.cross(Vector3.UP)
   var lift := -.15+.30*cos(phase+lobe*1.1)
   var tip := node+(ray+Vector3.UP*lift)*length
   Forms.leaflet(surface,node,tip,edge,.00146,.00056,tint)
   for fork in 3:
    var at := node.lerp(tip,.26+.22*fork)
    for side: float in [-1.0,1.0]:
     var prong := (ray*.61+edge*side*.77+Vector3.UP*(lift+.19*side)).normalized()
     var middle := at+prong*length*(.29-.035*fork)
     var end := middle+(prong*.80+ray*.20-Vector3.UP*.19)*length*.27
     Forms.leaflet(surface,at,middle,edge,.00104,.00033,tint)
     Forms.leaflet(surface,middle,end,edge,.00081,.00024,tint.lightened(.06))
     var split := middle+(prong+edge*side*.36+Vector3.UP*.14)*length*.19
     Forms.leaflet(surface,middle,split,edge,.00076,.00022,tint.darkened(.06))

static func _water_marigold_head(surface: SurfaceTool, at: Vector3, phase: float, variant: int) -> void:
 var green := Color("#6c7939")
 Forms.cluster(surface,at,Vector3(.0048,.0039,.0048),phase,green,8,4)
 for bract in 8:
  var out := _radial(phase+bract*TAU/8)
  var height := .0052 if variant==0 else .0009
  Forms.leaflet(surface,at-Vector3.UP*.0032,at+out*.0064+Vector3.UP*height,
   out.cross(Vector3.UP),.00165,.001,green.lightened(.12))
 if variant==0:
  Forms.cluster(surface,at+Vector3.UP*.004,Vector3(.0036,.0048,.0036),phase,Color("#c8a53b"),8,4)
 elif variant==1:
  var disk := at+Vector3.UP*.0036
  Forms.cluster(surface,disk,Vector3(.0053,.0024,.0053),phase,Color("#c18c26"),11,4)
  for floret in 23:
   var ray := _radial(phase+floret*2.39996)
   var center := disk+ray*.0046*sqrt((floret+.5)/23.0)+Vector3.UP*.0017
   Forms.cluster(surface,center,Vector3(.00062,.0012,.00062),phase+floret,Color("#dcaa30"),5,2)
  for ray_index in 8:
   var ray := _radial(phase+ray_index*TAU/8.0)
   var edge := ray.cross(Vector3.UP)
   var base := disk+ray*.0042-Vector3.UP*.0015
   var length := .0138+.0019*sin(ray_index*5.1)
   var gold := Color("#e3b725").lightened(.13*sin(ray_index*3.2))
   var shoulder := base+ray*length*.68+Vector3.UP*.0028
   var end := base+ray*length+Vector3.UP*.0017
   Forms.triangle(surface,base,shoulder-edge*.0027,shoulder,gold)
   Forms.triangle(surface,base,shoulder,shoulder+edge*.0027,gold.lightened(.06))
   Forms.triangle(surface,shoulder-edge*.0027,end-edge*.0015,shoulder,gold)
   Forms.triangle(surface,shoulder,end-edge*.0015,end+edge*.0015,gold.lightened(.07))
   Forms.triangle(surface,shoulder,end+edge*.0015,shoulder+edge*.0027,gold.lightened(.03))
 else:
  for seed in 8:
   var out := _radial(phase+seed*TAU/8.0)
   var edge := out.cross(Vector3.UP)
   var base := at+out*.0026
   var end := base+out*.0055+Vector3.UP*(.0075+.0012*sin(seed*3.1))
   Forms.tube(surface,[base,end],[.00165,.0011],Color("#644e28"),5)
   for side: float in [-1.0,1.0]:
    var awn := end+out*.0024+edge*side*.0019+Vector3.UP*.007
    Forms.tube(surface,[end,awn],[.00045,.00023],Color("#4e402b"),3)

static func _pondweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var root := Vector3.DOWN*PONDWEED_STEM_DEPTH
 var phase := rng.randf_range(0.0,TAU)
 Forms.plant_roots(surface,root+Vector3.UP*.008,.014,.078,5,47+variant,Color("#666248"))
 for shoot in (2 if variant==0 else 3):
  var direction := _radial(shoot*2.399963+phase)
  var side := direction.cross(Vector3.UP)
  var stem := direction*rng.randf_range(.071,.153)+Vector3.UP*rng.randf_range(.028,.047)
  var green := Color("#526942").lerp(Color("#7e8146"),rng.randf())
  var axis := PackedVector3Array([root])
  var radii := PackedFloat32Array([.0047])
  for node in range(1,9):
   var t := float(node)/8.0
   var bend := (side*.06+direction*.035)*sin(PI*t)
   axis.append(root.lerp(stem,t)+bend)
   radii.append(lerpf(.0047,.0020,t))
  Forms.tube(surface,axis,radii,green.darkened(.18),6)
  for node in range(2,axis.size()-1):
   var joint := axis[node]
   var turn := float(node%2*2-1)*rng.randf_range(.76,1.48)
   var heading := direction.rotated(Vector3.UP,turn)
   var foot := joint+heading*rng.randf_range(.015,.033)+Vector3.UP*.013
   var length := rng.randf_range(.091,.148)*(1.0-.18*smoothstep(5.0,7.0,node))
   var tip := foot+heading*length+Vector3.UP*rng.randf_range(.029,.061)
   Forms.tube(surface,[joint,foot],[.0023,.0013],green.darkened(.08),5)
   var leaf_tone := green.lerp(Color("#888150"),rng.randf_range(.07,.36))
   _pondweed_blade(surface,foot,tip,heading,length*rng.randf_range(.20,.32),
    leaf_tone,variant*.89+node*.68,false)
  var seam := stem+direction*.016
  var leaf_end := seam+direction*rng.randf_range(.079,.125)
  Forms.tube(surface,[stem,seam],[.0026,.0017],green,4)
  _pondweed_blade(surface,seam,leaf_end,direction,.025,green.darkened(.11),shoot*.73,true)
  if shoot==0 or (shoot==2 and variant==2):
   _pondweed_spike(surface,stem,direction,green,variant)

static func _pondweed_spike(surface: SurfaceTool, stem: Vector3, direction: Vector3,
 green: Color, variant: int) -> void:
 var tip := stem+Vector3.UP*(.083+variant*.024)-direction*.019
 Forms.tube(surface,[stem,stem.lerp(tip,.56)-direction*.008,tip],[.0028,.0023,.0021],green,5)
 var ear := tip-Vector3.UP*(.029+variant*.009)
 Forms.tube(surface,[ear,tip],[.0049,.0035],green.darkened(.12),6)
 for fruit in 18:
  var t := fruit/17.0
  var out := _radial(fruit*2.399963)
  var width := .0045+.0031*sin(t*PI)
  var center := ear.lerp(tip,t)+out*width
  var color := green.lerp(Color("#92824d"),.15+.13*variant)
  Forms.cluster(surface,center,Vector3(.0035,.0039,.0035),fruit*.87,
   color.lightened(.088*cos(fruit*2.11)),6,3)

static func _pondweed_blade(surface: SurfaceTool, foot: Vector3, tip: Vector3, heading: Vector3,
                            width: float, tone: Color, phase: float, floating: bool) -> void:
 var side := heading.cross(Vector3.UP)
 var before := PackedVector3Array()
 const LAST_ROW := 12
 const SIDES := 4
 for row in LAST_ROW+1:
  var t := float(row)/LAST_ROW
  var rise := (.003 if floating else .039)*sin(PI*t)
  var spine := foot.lerp(tip,t)+Vector3.UP*rise
  var spread := width*(.02+.98*pow(sin(PI*pow(t,.77)),.66))*(1.09-.28*t)
  var edges := PackedVector3Array()
  for column in SIDES+1:
   var bank := float(column)/SIDES*2.0-1.0
   var wave := sin(t*31.0+bank*1.21+phase)*(.001 if floating else .007)
   var lift := (wave-.46*spread)*bank*bank
   var twist := 0.0 if floating else sin(PI*t+phase)*spread*.28
   edges.append(spine+side*spread*bank+Vector3.UP*(lift+twist*bank))
  if row>0:
   var a := float(row-1)/LAST_ROW
   for column in SIDES:
    var u := float(column)/SIDES
    var next := float(column+1)/SIDES
    var local_tone := tone.darkened(.09*sin(t*14.0+phase)+.1*absf(u+.125-.5))
    Forms.leaf_triangle(surface,before[column],edges[column],before[column+1],
     Vector2(u,a),Vector2(u,t),Vector2(next,a),local_tone)
    Forms.leaf_triangle(surface,edges[column],edges[column+1],before[column+1],
     Vector2(u,t),Vector2(next,t),Vector2(next,a),local_tone)
  before = edges

static func _waterweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.006,.016,.072,5,113+variant,Color("#6a6743"))
 var phase := rng.randf_range(-PI,PI)
 for stem in (3 if variant==0 else 4):
  var heading := _radial(phase+stem*2.399963)
  var base := heading*rng.randf_range(.006,.029)-Vector3.UP*.014
  var reach := heading*rng.randf_range(.07,.164)
  var height := rng.randf_range(.32,.497)*(.83 if variant==0 else 1.0)
  var green := Color("#3e6d41").lerp(Color("#709052"),rng.randf_range(.10,.74))
  var axis := _waterweed_shoot(surface,base,reach,height,31,green)
  if stem!=0 or variant==0:
   continue
  for branch in variant:
   var direction := heading.rotated(Vector3.UP,.83+branch*1.73)
   var joint := axis[10+branch*3]
   _waterweed_shoot(surface,joint,direction*(.095+.017*branch),.16-branch*.023,16,green)

static func _waterweed_shoot(surface: SurfaceTool, base: Vector3, reach: Vector3, height: float,
 nodes: int, green: Color) -> PackedVector3Array:
 var sideways := reach.normalized().cross(Vector3.UP)
 var axis := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in nodes:
  var t := 1.0-pow(1.0-float(row)/(nodes-1),1.97)
  var bend := reach*t*t+sideways*sin(t*3.7)*.027
  axis.append(base+bend+Vector3.UP*height*t)
  radii.append(lerpf(.00167,.00068,t))
 Forms.tube(surface,axis,radii,green.darkened(.20),5)
 for row in range(1,nodes):
  var t := float(row)/(nodes-1)
  var node := axis[row]
  var upward := axis[mini(row+1,nodes-1)]-axis[row-1]
  var tangent := upward.normalized()
  var across := sideways.cross(tangent).normalized()
  # Short opposed leaves at the base give way to triplets around the stem.
  var leaves := 2 if row<3 else 3
  for leaf in leaves:
   var out := across.rotated(tangent,leaf*TAU/leaves+row*.71)
   var width := .0027*(.86+.14*cos(row*1.98+leaf))
   var length := (.0181+.0044*sin(row*2.61+leaf*1.57))*(1.0-.21*t)
   var tip := node+out*length+tangent*length*(.24+.29*t)
   var tint := green.lightened(.145*t+.035*cos(leaf*2.4+row))
   _ribbon(surface,[node,node.lerp(tip,.55)+tangent*.002,tip],width,
    tangent.cross(out),tint,false,false)
 return axis

static func _coontail(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 # The stems float loose above the bed, with the leaf whorls crowded at the tips.
 var phase := rng.randf_range(0.0,TAU)
 for stem in (2 if variant<2 else 3):
  var heading := _radial(phase+stem*2.399963)
  var base := heading*.021+Vector3.UP*.015*stem
  var reach := heading*rng.randf_range(.115,.214)*(.94 if variant>0 else 1.09)
  var height := rng.randf_range(.36,.503)*(.66 if variant==0 else 1.0)
  var green := Color("#2e542e").lerp(Color("#6f8449"),rng.randf_range(.18,.64))
  var axis := _coontail_spray(surface,base,reach,height,19,green)
  if stem<2:
   var joint := axis[6+stem]
   var fork := heading.rotated(Vector3.UP,1.23+stem*2.8)
   _coontail_spray(surface,joint,fork*(.078+.024*variant),.119+.036*variant,11,green.lightened(.04))

static func _coontail_spray(surface: SurfaceTool, base: Vector3, reach: Vector3, height: float,
 nodes: int, green: Color) -> PackedVector3Array:
 var sideways := reach.normalized().cross(Vector3.UP)
 var axis := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in nodes:
  var t := 1.0-pow(1.0-float(row)/(nodes-1),1.67)
  var bend := reach*t*t+sideways*sin(PI*t)*.029
  axis.append(base+bend+Vector3.UP*height*t)
  radii.append(lerpf(.00235,.00084,t))
 Forms.tube(surface,axis,radii,green.darkened(.16),5)
 for row in range(1,nodes):
  var t := float(row)/(nodes-1)
  var node := axis[row]
  var upward := axis[mini(row+1,nodes-1)]-axis[row-1]
  var tangent := upward.normalized()
  var across := sideways.cross(tangent).normalized()
  var count := 6+int(row%3==0)+2*int(t>.55)
  for leaf in count:
   var out := across.rotated(tangent,leaf*TAU/count+row*.68)
   var length := (.033+.008*sin(row*2.12+leaf*1.67))*(1.0-.17*t)
   var tint := green.lightened(.094*t+.043*cos(leaf*2.18))
   _coontail_leaf(surface,node,out,tangent,length,tint,(row+leaf)%3!=0)
 return axis

static func _coontail_leaf(surface: SurfaceTool, node: Vector3, out: Vector3,
 tangent: Vector3, length: float, green: Color, twice: bool) -> void:
 var side := out.cross(tangent).normalized()
 var fork := node+(out*.45+tangent*.20)*length
 _coontail_segment(surface,node,fork,side*.00177,green)
 for part: float in [-1.0,1.0]:
  var direction := out*.46+side*part*.40+tangent*.31
  var tip := fork+direction*length
  if not twice:
   _coontail_segment(surface,fork,tip,side*.00112,green.lightened(.04))
   continue
  var joint := fork.lerp(tip,.64)
  _coontail_segment(surface,fork,joint,side*.00124,green)
  for branch: float in [-1.0,1.0]:
   var end := tip+(side*branch*.115+tangent*branch*.08)*length
   _coontail_segment(surface,joint,end,side*.00085,green.lightened(.04))

static func _coontail_segment(surface: SurfaceTool, base: Vector3, tip: Vector3,
 width: Vector3, tint: Color) -> void:
 var shoulder := base.lerp(tip,.24)
 Forms.triangle(surface,base,shoulder+width,tip,tint)
 Forms.triangle(surface,base,tip,shoulder-width,tint.darkened(.08))

static func _scouring_rush(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 for stem in 4+variant:
  var direction := _radial(stem*2.39996+rng.randf_range(-.27,.27))
  var foot := direction*rng.randf_range(.008,.073)-Vector3.UP*.033
  var height := rng.randf_range(.23,.70)*(1.0 if stem<2 else .86)
  var reach := rng.randf_range(.012,.084)
  var radius := rng.randf_range(.0037,.0061)
  var tone := Color("#446a39").lightened(rng.randf_range(-.08,.17))
  var joints := clampi(roundi(height/.082),4,10)
  var points := PackedVector3Array()
  var radii := PackedFloat32Array()
  for joint in joints+1:
   var t := float(joint)/joints
   points.append(foot+Vector3.UP*height*t+direction*reach*t*t)
   radii.append(radius*(1.0-.38*t))
  Forms.tube(surface,points,radii,tone,7,1.0,.05)
  for joint in range(1,joints):
   var at := points[joint]
   var axis := points[joint-1].direction_to(points[joint+1])
   var cuff := radii[joint]*1.16
   Forms.tube(surface,[at-axis*.005,at+axis*.005],[cuff*.95,cuff],Color("#343d29"),7)
   Forms.tube(surface,[at-axis*.0025,at+axis*.0029],[cuff,cuff*1.045],Color("#9eaa82"),7)
  if (stem+variant)%3==1:
   Forms.cluster(surface,points[-1]+Vector3.UP*.009,Vector3(radius*1.31,.012,radius*1.30),
    .80+stem,Color("#777347"),7,4)

static func _water_willow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 for stem in (1 if variant==0 else 2):
  var heading := _radial(stem*2.55+rng.randf_range(-.6,.6))
  var foot := heading*(.018+.045*stem)-Vector3.UP*.024
  var height := rng.randf_range(.41,.66)*(1.0-.24*stem)
  var lean := rng.randf_range(.028,.110)
  var top := foot+Vector3.UP*height+heading*lean
  var lower := foot.lerp(top,.46)-heading*lean*.28
  var green := Color("#557c45").lightened(rng.randf_range(-.035,.10))
  Forms.tube(surface,[foot,lower,top],[.0041,.0031,.0019],green.darkened(.15),6,.88)
  var phase := rng.randf_range(0.0,TAU)
  for node in 6:
   var t := float(node)/5.0
   var join := lower.lerp(top,.06+.91*t)
   var direction := _radial(phase+node*.91)
   for side: float in [-1.0,1.0]:
    var facing := direction*side
    var length := rng.randf_range(.070,.126)*(1.0-.47*t)
    var tip := join+facing*length+Vector3.UP*(.026-.041*t)
    var rib := join.lerp(tip,.47)+Vector3.UP*.009
    var tone := green.lightened(rng.randf_range(-.085,.060))
    _ribbon(surface,[join,join.lerp(rib,.5),rib,rib.lerp(tip,.53),tip],length*.104,
     facing.cross(Vector3.UP),tone)
  if variant==0:
   continue
  for stalk in 1+variant:
   var direction := _radial(phase+stalk*2.39996)
   var joint := lower.lerp(top,.57+.12*stalk)
   var head := joint+direction*rng.randf_range(.043,.085)+Vector3.UP*rng.randf_range(.066,.108)
   Forms.tube(surface,[joint,joint.lerp(head,.56),head],[.0019,.0014,.0011],green,5)
   for bud in 4:
    var facing := _radial(phase+float(bud)*1.61)
    var bud_tip := head+facing*(.006-.00088*bud)+Vector3.UP*(.0042*bud)
    Forms.cluster(surface,bud_tip,Vector3(.0029,.0051,.0029),float(bud),Color("#637d4a"),5,3)
    if bud<2:
     _water_willow_bloom(surface,bud_tip,facing,rng.randf_range(.008,.011))

static func _water_willow_bloom(surface: SurfaceTool, flower: Vector3, facing: Vector3, size: float) -> void:
 var side := facing.cross(Vector3.UP)
 var throat := flower+facing*size*.35
 Forms.tube(surface,[flower,throat],[size*.21,size*.32],Color("#dcc5e4"),5)
 for direction: float in [-1.0,1.0]:
  var upper := throat+(Vector3.UP*.73+side*direction*.29+facing*.59)*size
  var lobe := throat+(Vector3.DOWN*.15+side*direction*.81+facing*.65)*size
  Forms.leaflet(surface,throat,upper,side,size*.24,size*.10,Color("#f3e9f4"))
  Forms.leaflet(surface,throat,lobe,Vector3.UP,size*.29,size*.08,Color("#e9d6ed"))
 var lip := throat+(Vector3.DOWN*.63+facing*.91)*size
 Forms.leaflet(surface,throat,lip,side,size*.40,size*.07,Color("#f3e6f0"))
 var mark := throat+facing*size*.11+Vector3.UP*size*.095
 Forms.leaflet(surface,mark,mark.lerp(lip,.56),side,size*.17,size*.06,Color("#735080"))

static func _heart_leaf(surface: SurfaceTool, base: Vector3, heading: Vector3, size: float,
                        tone: Color, cleft := .30) -> void:
 var across := heading.cross(Vector3.UP)
 var border := PackedVector3Array()
 for edge in 16:
  var angle := edge*TAU/16
  var forward := cos(angle)
  var contour := .72+.23*forward
  var tip := (forward*1.10+.33)*size
  var notch := cleft*smoothstep(.8,1.0,-forward)*absf(cos(angle))*size
  border.append(base+heading*(tip+notch)+across*(sin(angle)*contour*size)+Vector3.UP*(.013*forward))
 for edge in border.size():
  var tint := tone.lightened(.07*sin(edge*1.46))
  var first := border[edge]-base
  var second := border[(edge+1)%border.size()]-base
  var first_uv := Vector2(.5+first.dot(across)/(2.1*size),clampf((first.dot(heading)/size+.45)/1.94,0,1))
  var second_uv := Vector2(.5+second.dot(across)/(2.1*size),clampf((second.dot(heading)/size+.45)/1.94,0,1))
  Forms.leaf_triangle(surface,base+Vector3.UP*.014,base+first,base+second,Vector2(.5,.23),first_uv,second_uv,tint)

static func _bloom(surface: SurfaceTool, center: Vector3, size: float, tint: Color, petals: int) -> void:
 for petal in petals:
  var heading := _radial(petal*TAU/petals)
  var tip := center+heading*size+Vector3.UP*size*.19
  _ribbon(surface,[center,center.lerp(tip,.50),tip],size*.37,
   heading.cross(Vector3.UP),tint.lightened(.045*sin(petal*2.7)),false,false)
 Forms.cluster(surface,center+Vector3.UP*size*.11,Vector3(size*.29,size*.15,size*.29),
  .4,Color("#d99625"),6,3)
