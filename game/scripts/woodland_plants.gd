extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const WetlandPlants = preload("res://scripts/woodland_wetland_plants.gd")
const BRANCH_SPRAYS = preload("res://assets/woodland/branch_sprays.png")
static var _mipmapped_crown: Texture2D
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
const SCOURING_RUSH := &"ScouringRush"
const WATER_WILLOW := &"AmericanWaterWillow"
const LITTLE_BLUESTEM := &"LittleBluestem"
const COMMON_MILKWEED := &"CommonMilkweed"
const BUTTERFLY_WEED := &"ButterflyWeed"
const VIRGINIA_MOUNTAIN_MINT := &"VirginiaMountainMint"
const WHITE_TURTLEHEAD := &"WhiteTurtlehead"
const BEACHGRASS := &"AmericanBeachgrass"
const RIPARIAN_SPECIES := [SCOURING_RUSH,WATER_WILLOW]
const BASE_UNDERSTORY := [FERN,BLUEBERRY,CABBAGE,SEDGE,CATTAIL,IRIS,DRY_SEDGE,MAYAPPLE,MARIGOLD,CARDINAL]
const REGIONAL_UNDERSTORY := [TRILLIUM,GINGER,SENSITIVE_FERN,JEWELWEED,ASTER,DOGWOOD]
const SPECIES := BASE_UNDERSTORY+REGIONAL_UNDERSTORY
const AQUATIC_DEPTHS := {PICKEREL:.22,SPATTERDOCK:.43,CELERY:.79,ARROWHEAD:.14}
const REGIONAL_AQUATIC_SPECIES := [BUR_REED,STARGRASS,PONDWEED,WATERWEED,COONTAIL]
const AQUATIC_SPECIES := [PICKEREL,SPATTERDOCK,CELERY,ARROWHEAD,DUCKWEED]+REGIONAL_AQUATIC_SPECIES
const SWALE_SPECIES := [VIRGINIA_MOUNTAIN_MINT,WHITE_TURTLEHEAD]
const MEADOW_SPECIES := [LITTLE_BLUESTEM,COMMON_MILKWEED,BUTTERFLY_WEED]+SWALE_SPECIES
const VARIED_SPECIES := [FERN,BLUEBERRY,CABBAGE,IRIS,MAYAPPLE,MARIGOLD,CARDINAL,TRILLIUM,
 GINGER,SENSITIVE_FERN,JEWELWEED,DOGWOOD]+MEADOW_SPECIES+[BEACHGRASS]
# Patch radius, minimum elevation above the water, and maximum elevation.
const UNDERSTORY_HABITAT := {
 TRILLIUM:Vector3(.49,.085,2.5), GINGER:Vector3(.42,.085,2.5),
 SENSITIVE_FERN:Vector3(.43,.055,.44), JEWELWEED:Vector3(.49,.052,.455),
 ASTER:Vector3(.58,.115,2.5), DOGWOOD:Vector3(.58,.128,.65)
}
const SPATTERDOCK_STEM_DEPTH := .92
const STARGRASS_STEM_DEPTH := .72
const PONDWEED_STEM_DEPTH := 1.04
const SURFACE_STEM_DEPTHS := {SPATTERDOCK:SPATTERDOCK_STEM_DEPTH,STARGRASS:STARGRASS_STEM_DEPTH,PONDWEED:PONDWEED_STEM_DEPTH}
const SUBMERGED_HEIGHTS := {CELERY:.56,WATERWEED:.55,COONTAIL:.64}
const COONTAIL_BED_CLEARANCE := .12
const SHORE_PLANT_RADII := {BUR_REED:.40,STARGRASS:.24,PONDWEED:.38}
const DUCKWEED_PATCH_RADIUS := .145
# The fronds clear the shallow wave mesh. Their root tips hang below it.
const DUCKWEED_FROND_HEIGHT := .014
const SOIL_TONE := Color(.165,.115,.073)
const CARDINAL_LEAF := [
 Vector2(0,0),Vector2(.40,.12),Vector2(.61,.21),Vector2(.56,.26),Vector2(.93,.34),
 Vector2(.82,.38),Vector2(1.0,.45),Vector2(.86,.49),Vector2(.92,.57),Vector2(.71,.59),
 Vector2(.73,.67),Vector2(.49,.69),Vector2(.54,.76),Vector2(.29,.80),Vector2(.29,.87),Vector2(0,1),
 Vector2(-.23,.87),Vector2(-.30,.80),Vector2(-.39,.77),Vector2(-.47,.69),Vector2(-.62,.66),
 Vector2(-.64,.59),Vector2(-.80,.56),Vector2(-.84,.48),Vector2(-.96,.45),Vector2(-.84,.38),
 Vector2(-.91,.33),Vector2(-.61,.26),Vector2(-.64,.21),Vector2(-.38,.12)
]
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
const ARROWHEAD_LEAF := [
 Vector2(0,1),Vector2(.31,.74),Vector2(.64,.52),Vector2(.77,.32),
 Vector2(.71,.16),Vector2(.68,0),Vector2(.35,.19),Vector2(0,.34),
 Vector2(-.35,.18),Vector2(-.66,.025),Vector2(-.78,.25),Vector2(-.68,.46),Vector2(-.42,.69)
]
# Coordinates start on one side of the basal cleft and end on the other.
const SPATTERDOCK_LEAF := [
 Vector2(-.012,-.055),Vector2(-.039,-.24),Vector2(-.080,-.43),Vector2(-.17,-.55),
 Vector2(-.28,-.55),Vector2(-.38,-.45),Vector2(-.43,-.27),Vector2(-.45,-.04),
 Vector2(-.43,.24),Vector2(-.37,.52),Vector2(-.28,.75),Vector2(-.15,.94),Vector2(0,1.0),
 Vector2(.17,.93),Vector2(.30,.77),Vector2(.41,.53),Vector2(.46,.26),Vector2(.47,-.04),
 Vector2(.45,-.28),Vector2(.38,-.46),Vector2(.29,-.55),Vector2(.18,-.55),Vector2(.084,-.42),
 Vector2(.043,-.22),Vector2(.014,-.055)
]
const GINGER_EDGE := [
 Vector2(-.044,-.035),Vector2(-.10,-.19),Vector2(-.22,-.34),Vector2(-.39,-.38),
 Vector2(-.56,-.31),Vector2(-.65,-.14),Vector2(-.68,.051),Vector2(-.61,.26),
 Vector2(-.45,.49),Vector2(-.23,.64),Vector2(0,.72),Vector2(.22,.64),
 Vector2(.43,.49),Vector2(.61,.26),Vector2(.66,.055),Vector2(.65,-.15),
 Vector2(.55,-.30),Vector2(.39,-.37),Vector2(.23,-.34),Vector2(.12,-.21),Vector2(.049,-.039)
]
const JEWELWEED_LEAF := [
 Vector2(0,0),Vector2(-.44,.124),Vector2(-.59,.22),Vector2(-.73,.284),Vector2(-.67,.30),
 Vector2(-.88,.379),Vector2(-.78,.39),Vector2(-.98,.472),Vector2(-.84,.48),Vector2(-.94,.574),
 Vector2(-.75,.602),Vector2(-.80,.674),Vector2(-.57,.71),Vector2(-.58,.765),Vector2(-.34,.83),
 Vector2(-.24,.896),Vector2(0,1),Vector2(.27,.891),Vector2(.34,.846),Vector2(.52,.78),
 Vector2(.49,.746),Vector2(.719,.680),Vector2(.66,.649),Vector2(.89,.586),Vector2(.78,.555),
 Vector2(.96,.49),Vector2(.836,.45),Vector2(.866,.384),Vector2(.72,.35),Vector2(.751,.29),
 Vector2(.581,.22),Vector2(.421,.13)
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
 rng.seed = seed+REGIONAL_UNDERSTORY.find(species)*617
 var habitat: Vector3 = UNDERSTORY_HABITAT[species]
 for center: Vector2 in centers:
  var phase := rng.randf_range(0.0,TAU)
  for shoot in (4 if species==DOGWOOD else 6):
   var offset := Vector2.from_angle(phase+shoot*2.399963)*habitat.x*rng.randf_range(.17,1.0)
   var point := center+offset
   if away_from_path.is_valid() and float(away_from_path.call(point))<1.84:
    continue
   var foot: Transform3D = surface_at.call(point)
   if foot.origin.y<habitat.y or foot.origin.y>habitat.z or foot.basis.y.y<.80:
    continue
   var size := rng.randf_range(.75,1.16)
   if species==DOGWOOD:
    size *= .85
   poses.append(planting_pose(foot,rng.randf_range(0.0,TAU),size,.008))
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
 var varied := species in VARIED_SPECIES or species in RIPARIAN_SPECIES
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
 var surface := Forms.start()
 var nectar := PackedVector3Array()
 var rng := RandomNumberGenerator.new()
 # The regional additions follow the existing models so their seeds stay stable.
 rng.seed = 202067+(BASE_UNDERSTORY+AQUATIC_SPECIES+REGIONAL_UNDERSTORY+RIPARIAN_SPECIES+MEADOW_SPECIES+[BEACHGRASS]).find(species)*137+variant*419
 match species:
  FERN: _fern(surface,rng,variant)
  BLUEBERRY: _blueberry(surface,rng,variant)
  CABBAGE: _cabbage(surface,rng,variant)
  SEDGE: WetlandPlants.sedge(surface,rng)
  CATTAIL: WetlandPlants.cattail(surface,rng)
  IRIS: _iris(surface,rng)
  DRY_SEDGE: _dry_sedge(surface,rng)
  MAYAPPLE: _mayapple(surface,rng,variant)
  MARIGOLD: _marigold(surface,rng)
  CARDINAL: _cardinal(surface,rng)
  PICKEREL: _pickerelweed(surface,rng)
  TRILLIUM: _trillium(surface,rng,variant)
  GINGER: _wild_ginger(surface,rng)
  SENSITIVE_FERN: _sensitive_fern(surface,rng)
  JEWELWEED: _jewelweed(surface,rng,variant)
  ASTER: _new_england_aster(surface,rng)
  DOGWOOD: _dogwood(surface,rng,variant)
  SPATTERDOCK: _spatterdock(surface,rng)
  CELERY: _wild_celery(surface,rng)
  ARROWHEAD: _arrowhead(surface,rng)
  DUCKWEED: _duckweed(surface,rng)
  BUR_REED: WetlandPlants.bur_reed(surface,rng)
  STARGRASS: _stargrass(surface,rng)
  PONDWEED: _pondweed(surface,rng)
  WATERWEED: _waterweed(surface,rng)
  COONTAIL: _coontail(surface,rng)
  SCOURING_RUSH: _scouring_rush(surface,rng,variant)
  WATER_WILLOW: _water_willow(surface,rng,variant)
  LITTLE_BLUESTEM: _little_bluestem(surface,rng,variant)
  COMMON_MILKWEED: nectar = _common_milkweed(surface,rng,variant)
  BUTTERFLY_WEED: nectar = _butterfly_weed(surface,rng,variant)
  VIRGINIA_MOUNTAIN_MINT: nectar = _virginia_mountain_mint(surface,rng,variant)
  WHITE_TURTLEHEAD: _white_turtlehead(surface,rng,variant)
  BEACHGRASS: _beachgrass(surface,rng,variant)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,leaves)
 if not nectar.is_empty():
  mesh.set_meta("nectar",nectar)
 return mesh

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
 width_axis: Vector3, camber: float, tint: Color) -> void:
 var center := foot.lerp(tip,.39)+Vector3.UP*camber
 for edge in outline.size():
  var a: Vector2 = outline[edge]
  var b: Vector2 = outline[(edge+1)%outline.size()]
  var p := foot.lerp(tip,a.y)+width_axis*a.x-Vector3.UP*camber*.32*absf(a.x)
  var q := foot.lerp(tip,b.y)+width_axis*b.x-Vector3.UP*camber*.32*absf(b.x)
  Forms.leaf_triangle(surface,p,q,center,Vector2(clampf(.5+a.x*.45,0,1),a.y),
   Vector2(clampf(.5+b.x*.45,0,1),b.y),Vector2(.5,.39),tint)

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

static func _dry_sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 for blade in 9:
  var direction := _radial(blade*2.4)
  var height := rng.randf_range(.12,.22)
  var reach := rng.randf_range(.088,.26)
  var base := direction*.023-Vector3.UP*.01
  var tone := Color(.32,.41,.16).darkened(rng.randf_range(.0,.17))
  _blade(surface,direction,base,height,reach,.009,tone,true)

static func _iris(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.039,.165,7,43,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 var axis := _radial(phase)
 for fan in 2:
  var base := axis*float(fan)*.079
  var side := axis.rotated(Vector3.UP,.46*fan)
  for blade in 6:
   var reach := (blade-2.6)*rng.randf_range(.055,.080)
   var height := rng.randf_range(.43,.63)-.31*absf(reach)
   var tint := Color("#537854").lerp(Color("#688765"),rng.randf())
   _iris_blade(surface,base+side*((blade-2.6)*.004),side,height,reach,tint)
 for stem in 2:
  var base := axis*stem*.079
  var tip := base+axis*(.033+stem*.044)+Vector3.UP*rng.randf_range(.59,.73)
  var branch := base.lerp(tip,.87)
  var leaf_green := Color("#587b4d")
  Forms.tube(surface,[base-Vector3.UP*.013,base.lerp(tip,.54),branch,tip],[.0060,.0050,.0037,.0027],leaf_green,6)
  _iris_bloom(surface,tip,phase+stem*1.21,rng.randf_range(.86,1.06))
  var bud_direction := _radial(phase+.92+stem*2.8)
  var bud := branch+bud_direction*.041+Vector3.UP*.036
  Forms.tube(surface,[branch,branch.lerp(bud,.46),bud],[.0031,.0028,.0016],leaf_green,5)
  var end := bud+bud_direction*.021+Vector3.UP*.027
  _rounded_lobe(surface,bud-Vector3.UP*.009,end,bud_direction.cross(Vector3.UP)*.008,Vector3.UP*.002,leaf_green)
  Forms.tube(surface,[bud,bud.lerp(end,.46),end],[.0044,.0060,.0007],Color("#8175b2"),7)

static func _iris_blade(surface: SurfaceTool, base: Vector3, axis: Vector3, height: float,
                        reach: float, green: Color) -> void:
 var previous := PackedVector3Array([base-axis*.003,base,base+axis*.003])
 var fold := axis.cross(Vector3.UP)
 for row in range(1,10):
  var t := row/9.0
  var middle := base+Vector3.UP*height*sin(t*1.67)+axis*reach*t*t
  var width := .0125*lerpf(.40,1.0,smoothstep(0.0,.20,t))*(1.0-.98*pow(t,3.1))
  var current := PackedVector3Array([middle-axis*width,middle+fold*width*.24,middle+axis*width])
  for side in 2:
   var tone := green.lightened(.095 if side==0 else -.083)
   Forms.triangle(surface,previous[side],current[side],previous[side+1],tone)
   Forms.triangle(surface,previous[side+1],current[side],current[side+1],tone)
  previous = current

static func _iris_bloom(surface: SurfaceTool, receptacle: Vector3, phase: float, scale: float) -> void:
 for part in 3:
  var facing := _radial(phase+part*TAU/3.0)
  _iris_tepal(surface,receptacle,facing,scale,Color("#6551ad").lightened(.09*sin(part*2.7+phase)),true)
  # Above each fall is the pale style arm. The upright standards alternate with the falls.
  _rounded_lobe(surface,receptacle+Vector3.UP*.001,receptacle+(facing*.027+Vector3.UP*.014)*scale,
   facing.cross(Vector3.UP)*.0060*scale,Vector3.UP*.003*scale,Color("#b5a2d6"))
  var inner := facing.rotated(Vector3.UP,TAU/6.0)
  _iris_tepal(surface,receptacle,inner,scale,Color("#8673c6"),false)

static func _iris_tepal(surface: SurfaceTool, base: Vector3, facing: Vector3, scale: float,
                        tone: Color, fall: bool) -> void:
 var across := facing.cross(Vector3.UP)
 var points: Array[PackedVector3Array] = []
 for row in 13:
  var t := row/12.0
  var forward := .053*t if fall else .036*pow(t,1.45)
  var rise := .009*sin(PI*t)-.022*smoothstep(.54,1.0,t) if fall else .034*sin(t*1.66)
  var center := base+(facing*forward+Vector3.UP*rise)*scale
  var spread := scale*(.0165 if fall else .0118)*(.05+.95*pow(sin(PI*pow(t,1.78)),.42))
  var rail := PackedVector3Array()
  for col in 5:
   var u := col/2.0-1.0
   var ruffle := absf(u)*absf(u)*t*(.0029*sin(t*26.0+u*4.0)+.005*t)
   rail.append(center+across*u*spread+Vector3.UP*ruffle*scale)
  points.append(rail)
 for row in 12:
  # Only the falls use the petal markings in the foliage material.
  var v0 := -4.0-row/12.0 if fall else -1.0
  var v1 := -4.0-(row+1)/12.0 if fall else -1.0
  for col in 4:
   var u0 := col*.25
   var u1 := (col+1)*.25
   Forms.leaf_triangle(surface,points[row][col],points[row+1][col],points[row][col+1],
    Vector2(u0,v0),Vector2(u0,v1),Vector2(u1,v0),tone)
   Forms.leaf_triangle(surface,points[row][col+1],points[row+1][col],points[row+1][col+1],
    Vector2(u1,v0),Vector2(u0,v1),Vector2(u1,v1),tone)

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
 var phase := rng.randf_range(0,TAU)
 var stem_tone := Color("#66823c")
 for index in 8:
  var heading := _radial(phase+index*2.399963)
  var joint := heading*rng.randf_range(.047,.135)+Vector3.UP*rng.randf_range(.068,.142)
  var base := heading*.011-Vector3.UP*.013
  Forms.tube(surface,[base,base.lerp(joint,.52)+Vector3.UP*.024,joint],[.0036,.0032,.0021],stem_tone,6)
  _marigold_leaf(surface,joint,heading,rng.randf_range(.058,.117),Color("#4a762f").lightened(.12*rng.randf()))
 for index in rng.randi_range(4,6):
  var heading := _radial(phase+.73+index*2.399963)
  var fork := heading*.039+Vector3.UP*rng.randf_range(.103,.171)
  var crown := fork+heading*rng.randf_range(.017,.084)+Vector3.UP*rng.randf_range(.047,.135)
  Forms.tube(surface,[heading*.012-Vector3.UP*.014,fork,crown],[.0043,.0035,.0020],stem_tone,6)
  if index%2==0:
   var joint := fork+heading*.033+Vector3.UP*.028
   Forms.tube(surface,[fork,joint],[.0029,.0016],stem_tone,5)
   _marigold_leaf(surface,joint,heading,.042,Color("#588039"))
  _marigold_bloom(surface,crown,rng.randf_range(.015,.020),phase+index*.7,rng.randi_range(5,7))

static func _marigold_leaf(surface: SurfaceTool, joint: Vector3, heading: Vector3,
                           width: float, green: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var origin := joint-(heading*.18+Vector3.UP*.059)*width
 var rim := PackedVector3Array()
 var uvs := PackedVector2Array()
 for index in 32:
  var angle := index*TAU/32.0
  var notch := .39*pow(maxf(0.0,-cos(angle)),18.0)
  var outline := 1.0+.038*cos(14.0*angle)
  var xy := Vector2(.55*sin(angle)*outline,.13+.46*cos(angle)*outline+notch)
  rim.append(origin+(across*xy.x+heading*xy.y+Vector3.UP*(.096*cos(angle)-.053*absf(sin(angle))))*width)
  uvs.append(Vector2(.5+xy.x*.81,clampf((xy.y+.2)/.84,0.0,1.0)))
 for index in rim.size():
  var next := (index+1)%rim.size()
  Forms.leaf_triangle(surface,joint,rim[index],rim[next],Vector2(.5,.41),uvs[index],uvs[next],green)

static func _marigold_bloom(surface: SurfaceTool, crown: Vector3, size: float, phase: float, sepals: int) -> void:
 for index in sepals:
  var outward := _radial(phase+index*TAU/sepals)
  var tip := crown+(outward*(1.0+.085*sin(index*4.1+phase))+Vector3.UP*.18)*size
  _rounded_lobe(surface,crown,tip,outward.cross(Vector3.UP)*size*.35,
   Vector3.DOWN*size*.13,Color("#ffd62b").lightened(.09*sin(index*3.5+phase)))
 Forms.cluster(surface,crown+Vector3.UP*size*.13,Vector3(.21,.19,.21)*size,phase,Color("#c2aa39"),7,4)
 for index in 28:
  var axis := _radial(phase+index*2.399963)
  var ring := sqrt((index+.5)/28.0)*size
  var base := crown+axis*ring*.26
  var tip := crown+axis*ring*.51+Vector3.UP*size*(.25+.10*sin(index*2.1))
  Forms.tube(surface,[base,base.lerp(tip,.84),tip],[.00037,.00075,.00049],Color("#eeb332"),4,1.0,0.0)

static func _cardinal(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.029,.17,6,83,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 for stem in 2:
  var heading := _radial(phase+stem*2.7)
  var base := heading*.036-Vector3.UP*.016
  var top := heading*rng.randf_range(.070,.126)+Vector3.UP*rng.randf_range(.79,1.01)
  var green := Color("#557037")
  Forms.tube(surface,[base,base.lerp(top,.40),base.lerp(top,.77),top],[.007,.0048,.0037,.0016],green,6)
  for leaf in 9:
   var joint := base.lerp(top,.14+.065*leaf)
   var facing := _radial(phase+leaf*2.399963+stem*1.8)
   var length := lerpf(.144,.056,leaf/8.0)*rng.randf_range(.88,1.12)
   var blade := joint+facing*.008
   Forms.tube(surface,[joint,blade],[.0018,.0014],green,4)
   _outline_leaf(surface,CARDINAL_LEAF,blade,blade+facing*length-Vector3.UP*length*.12,
    facing.cross(Vector3.UP)*length*.18,length*.12,Color("#446c35").lightened(.12*rng.randf()))
  for flower in 15:
   var t := flower/14.0
   var joint := base.lerp(top,lerpf(.72,.989,t))
   var facing := _radial(phase+flower*2.399963+stem*1.52)
   var scale := lerpf(1.12,.61,t)*rng.randf_range(.86,1.09)
   _cardinal_bloom(surface,joint,facing,scale,flower>=11)

static func _cardinal_bloom(surface: SurfaceTool, joint: Vector3, facing: Vector3, scale: float, bud: bool) -> void:
 var up := Vector3.UP*scale
 var out := facing*scale
 var across := facing.cross(Vector3.UP)*scale
 var heel := joint+out*.012+up*.007
 var lip := heel+out*.019+up*.010
 var red := Color("#d9232a")
 Forms.tube(surface,[joint,heel],[.0014,.0022],Color("#758846"),5)
 Forms.leaflet(surface,heel,heel+out*.008+up*.007,across,.0027*scale,.0015,Color("#728442"))
 Forms.tube(surface,[heel,heel.lerp(lip,.43),lip],[.0026*scale,.0035*scale,.0039*scale],red.darkened(.17),6)
 if bud:
  Forms.tube(surface,[lip,lip+out*.006+up*.004,lip+out*.010+up*.008],
   [.0036*scale,.0034*scale,.0011*scale],Color("#a65245"),6)
  return
 for lobe: float in [-1.0,0.0,1.0]:
  var point := lip+out*(.018-.003*absf(lobe))+across*lobe*.011-up*(.011-.002*absf(lobe))
  _rounded_lobe(surface,lip,point,across*.0037,up*.0014,red.lightened(.10-.05*absf(lobe)))
 for side: float in [-1.0,1.0]:
  _rounded_lobe(surface,lip,lip+across*side*.015+up*.011+out*.003,
   up*.0019,out*.0010,red.lightened(.075))
 var column := lip+out*.010+up*.016
 Forms.tube(surface,[lip,lip+up*.011,column],[.0017*scale,.0013*scale,.00085*scale],Color("#c83338"),5)
 Forms.cluster(surface,column,Vector3(.0016,.0013,.0016)*scale,.2,Color("#dbd8bb"),5,3)

static func _pickerelweed(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.011,.031,.191,7,112,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 var stem_tone := Color("#557c39")
 for leaf in 6:
  var heading := _radial(phase+leaf*2.399963)
  var root := heading*.022-Vector3.UP*.019
  var point := heading*rng.randf_range(.09,.218)+Vector3.UP*rng.randf_range(.43,.62)
  Forms.tube(surface,[root,root.lerp(point,.48)-heading*.029,point],[.006,.0048,.0036],stem_tone,6)
  _heart_leaf(surface,point-Vector3.UP*.014,heading,rng.randf_range(.082,.111),
   Color("#4a7934").lightened(.14*rng.randf()),.46,.45,.71)
 for shoot in 2:
  var heading := _radial(phase+shoot*2.72+.71)
  var root := heading*.064-Vector3.UP*.019
  var joint := heading*.106+Vector3.UP*rng.randf_range(.58,.77)
  var head := joint+Vector3.UP*.076+heading*.024
  Forms.tube(surface,[root,root.lerp(joint,.54),joint,head],[.008,.0064,.0047,.0034],stem_tone,6)
  _heart_leaf(surface,joint,heading,rng.randf_range(.080,.097),Color("#4b7533"),.45,.40,.72)
  var spike := Vector3.UP*rng.randf_range(.082,.113)+heading*.012
  Forms.tube(surface,[head,head+spike*.53,head+spike],[.0043,.0031,.0014],Color("#506b38"),7)
  for tier in 13:
   var t := tier/12.0
   var level := head+spike*t
   for index in (2 if tier>=11 else 4):
    var facing := _radial(phase+index*TAU/4.0+tier*1.07+rng.randf_range(-.18,.18))
    var width := lerpf(1.0,.48,smoothstep(.44,1.0,t))*rng.randf_range(.85,1.12)
    _pickerel_floret(surface,level+Vector3.UP*rng.randf_range(-.0015,.0018),facing,width,tier>=11)

static func _pickerel_floret(surface: SurfaceTool, level: Vector3, facing: Vector3, scale: float, bud: bool) -> void:
 var up := Vector3.UP*scale
 var across := facing.cross(Vector3.UP)*scale
 var out := facing*scale
 var throat := level+out*.0067+up*.0036
 var tint := Color("#8d7bcf").lightened(.074*sin(level.y*56.0+facing.x*3.6))
 Forms.tube(surface,[level,throat],[.0013*scale,.0017*scale],tint.darkened(.19),5)
 if bud:
  Forms.tube(surface,[throat,throat+up*.005+out*.002],[.0022*scale,.0009*scale],tint.lightened(.13),5)
  return
 for side: float in [-1.0,1.0]:
  for column: float in [-1.0,0.0,1.0]:
   var end := throat+out*.004+up*side*(.006-.0017*absf(column))+across*column*.0042
   var mid := throat.lerp(end,.61)+out*.0012
   var width := (end-throat).cross(facing).normalized()*.0016*scale
   var edge := throat.lerp(end,.89)
   Forms.triangle(surface,throat,mid-width,mid+width,tint)
   Forms.triangle(surface,mid-width,edge-width*.58,mid+width,tint.lightened(.10))
   Forms.triangle(surface,edge-width*.58,edge+width*.58,mid+width,tint.lightened(.08))
   Forms.triangle(surface,edge-width*.58,end,edge+width*.58,tint.lightened(.14))
 for side: float in [-1.0,1.0]:
  var mark := throat+up*.0031+out*.0033+across*side*.00061
  Forms.triangle(surface,mark-across*.00043,mark+across*.00043,mark+up*.00145+out*.0011,Color("#efce4e"))

static func _trillium(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var forward := _radial(phase)
 var head := forward*.021+Vector3.UP*(.230+variant*.027)
 Forms.tube(surface,[Vector3.DOWN*.009,head*.56,head],[.0048,.0041,.003],Color("#536d3e"),7)
 for bract in 3:
  var heading := _radial(phase+bract*TAU/3.0)
  var length := rng.randf_range(.121,.166)
  var blade := PackedVector3Array()
  for row in 11:
   var t := row/10.0
   var lift := length*(.143*sin(t*PI)-.263*t*t)
   blade.append(head+heading*length*t+Vector3.UP*lift)
  _ribbon(surface,blade,length*rng.randf_range(.35,.44),heading.cross(Vector3.UP),
   Color("#4b713f").lightened(rng.randf_range(-.04,.063)))
 var flower := head+forward*(.012+.008*variant)+Vector3.UP*(.056-.013*variant)
 Forms.tube(surface,[head,head.lerp(flower,.57)-forward*.003,flower],[.0033,.0026,.0018],Color("#647d3d"),6)
 var face := (Vector3.UP+forward*(.50+.16*variant)).normalized()
 var width_axis := forward.cross(Vector3.UP)
 var plane_axis := width_axis.cross(face).normalized()
 for part in 3:
  var heading := plane_axis.rotated(face,part*TAU/3.0+.31)
  var backing := heading.rotated(face,PI/3.0)
  var length := rng.randf_range(.039,.048)
  var sepal_tip := flower+backing*(length*.77)-face*.004
  Forms.leaflet(surface,flower,sepal_tip,face.cross(backing),.0069,.0016,Color("#627941"))
  if variant<2:
   var petal_tint := Color("#e5dfd3") if variant==0 else Color("#d88eab")
   _trillium_petal(surface,flower,heading,face,length,petal_tint,part*1.91+phase)
 if variant==2:
  var tip := flower+face*.013
  Forms.tube(surface,[flower,flower+face*.003,flower+face*.009,tip],
   [.0037,.0070,.0057,.0010],Color("#b0a45d"),6,.92,.04)
  for part in 3:
   var faded := plane_axis.rotated(face,part*TAU/3+.42)
   var end := flower+faded*.024-face*.005
   _ribbon(surface,[flower,flower.lerp(end,.46)+face*.004,end],.0038,face.cross(faded),Color("#8b4f39"),false,false)
  return
 Forms.tube(surface,[flower,flower+face*.007],[.0028,.0019],Color("#aeb064"),6)
 for stamen in 6:
  var heading := plane_axis.rotated(face,stamen*TAU/6)
  var start := flower+heading*.0023
  var base := flower+heading*.0044+face*.0044
  var tip := flower+heading*.0070+face*.0072
  Forms.tube(surface,[start,base],[.00045,.00042],Color("#d2bd55"),4)
  Forms.tube(surface,[base,base.lerp(tip,.74),tip],[.00076,.00072,.00042],Color("#e0b736"),5)

static func _trillium_petal(surface: SurfaceTool, base: Vector3, heading: Vector3, face: Vector3,
                            length: float, tone: Color, phase: float) -> void:
 var across := face.cross(heading)
 var prior := PackedVector3Array()
 for row in 21:
  var t := row/20.0
  var width := length*.39*(.032+.968*pow(sin(PI*pow(t,1.21)),.56))
  var cup := length*(.25*sin(t*PI*.85)-.092*t*t)
  var center := base+heading*t*length+face*cup
  var ring := PackedVector3Array()
  for column in 7:
   var u := column/3.0-1.0
   var margin := absf(u)*absf(u)
   var frill := sin(t*24.1+phase+u*2.3)*width*.061*margin
   var fold := width*(.095*margin+.051*cos(u*6.7+t*3.9)*(1.0-margin))
   ring.append(center+across*u*(width+frill)+face*(fold+frill*.83))
  if row>0:
   var shade := tone.lerp(Color("#b8b173"),.23*(1.0-smoothstep(.01,.29,t)))
   for column in 6:
    Forms.triangle(surface,prior[column],ring[column],prior[column+1],shade)
    Forms.triangle(surface,prior[column+1],ring[column],ring[column+1],shade)
  prior = ring

static func _wild_ginger(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var root := Vector3.DOWN*.009
 Forms.plant_roots(surface,root,.019,.108,5,158,SOIL_TONE)
 for leaf in 2:
  var heading := _radial(phase+(leaf*2.0-1.0)*1.16)
  var seat := heading*rng.randf_range(.060,.082)+Vector3.UP*(.118+leaf*.036)
  var bend := root.lerp(seat,.53)-heading*.018
  Forms.tube(surface,[root,bend,seat],[.0047,.0036,.0025],Color("#5d7447"),7)
  _ginger_hairs(surface,root,bend,.0041,Color("#a6a177"),phase)
  _ginger_hairs(surface,bend,seat,.0033,Color("#b5ae7f"),phase+leaf)
  _ginger_leaf(surface,seat,heading,rng.randf_range(.088,.112),Color("#47714a").darkened(.064*leaf))
 var out := _radial(phase+.23)
 var heel := out*.053+Vector3.UP*.017
 var axis := (out*.75+Vector3.UP*.67).normalized()
 Forms.tube(surface,[root,out*.032+Vector3.UP*.003,heel],[.004,.0036,.0031],Color("#6a5641"),6)
 _ginger_calyx(surface,heel,axis,phase)

static func _ginger_leaf(surface: SurfaceTool, seat: Vector3, heading: Vector3, size: float, green: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var rim := PackedVector3Array()
 var inner := PackedVector3Array()
 for index in GINGER_EDGE.size():
  var xy: Vector2 = GINGER_EDGE[index]
  var roll := -.128*absf(xy.x)-.078*xy.y+.037*sin(index*.81)
  var edge := seat+size*(heading*xy.y+across*xy.x+Vector3.UP*roll)
  rim.append(edge)
  inner.append(seat.lerp(edge,.61)+Vector3.UP*size*.025)
 for index in range(rim.size()-1):
  Forms.triangle(surface,seat,inner[index],inner[index+1],green.lightened(.052))
  var tone := green.darkened(.034+.025*cos(index*2.71))
  Forms.triangle(surface,inner[index],rim[index],rim[index+1],tone)
  Forms.triangle(surface,inner[index],rim[index+1],inner[index+1],tone)
 for index in [2,5,8,10,12,15,18]:
  var rib := inner[index]+Vector3.UP*.00032
  var tip := rim[index]+Vector3.UP*.00028
  var edge := (tip-seat).cross(Vector3.UP).normalized()*.0011
  var tone := green.lightened(.236)
  Forms.triangle(surface,seat+Vector3.UP*.00043,rib-edge*.40,rib+edge*.40,tone)
  Forms.triangle(surface,rib-edge*.40,tip,rib+edge*.40,tone.darkened(.076))

static func _ginger_calyx(surface: SurfaceTool, heel: Vector3, axis: Vector3, phase: float) -> void:
 var side := axis.cross(Vector3.RIGHT).normalized()
 var up := axis.cross(side)
 var mouth := heel+axis*.015
 Forms.tube(surface,[heel,heel+axis*.005,mouth],[.0046,.0093,.0112],Color("#79584a"),15,.97,.032)
 var well := heel+axis*.0042
 Forms.tube(surface,[well,heel+axis*.009,mouth],[.0046,.0081,.0108],Color("#743441"),15,.97,.032)
 Forms.cluster(surface,well,Vector3(.0054,.0048,.0051),phase,Color("#c4ae69"),9,4)
 Forms.cluster(surface,well+axis*.004,Vector3(.0021,.0021,.0021),phase,Color("#9b4e62"),6,3)
 for segment in 3:
  var angle := phase+segment*TAU/3.0
  var heading := side*cos(angle)+up*sin(angle)
  var tannin := Color("#71313e").lightened(.056*sin(segment+phase))
  _ginger_sepal(surface,mouth,axis,heading,tannin)
 _ginger_hairs(surface,heel+axis*.004,mouth-axis*.001,.0096,Color("#a18b72"),phase)

static func _ginger_sepal(surface: SurfaceTool, mouth: Vector3, axis: Vector3, heading: Vector3, tone: Color) -> void:
 var across := axis.cross(heading)
 var previous := PackedVector3Array()
 for row in 13:
  var t := row/12.0
  var bend := .0038*sin(t*PI)-.0046*t*t
  var width := .0084*(1.0+.13*sin(t*PI))*maxf(.025,1.0-pow(t,2.04))
  var center := mouth+heading*lerpf(.0104,.030,t)+axis*(bend-.0005)
  var band := PackedVector3Array()
  for column in 7:
   var u := column/3.0-1.0
   var back := .0043*u*u*(1.0-t)*(1.0-t)
   var edge := .0012*sin(t*PI)*u*u
   band.append(center+across*(u*width)-heading*back-axis*edge)
  if row>0:
   var tint := tone.lightened(.064*t)
   for column in 6:
    Forms.triangle(surface,previous[column],band[column],previous[column+1],tint)
    Forms.triangle(surface,previous[column+1],band[column],band[column+1],tint)
  previous = band

static func _ginger_hairs(surface: SurfaceTool, base: Vector3, tip: Vector3, radius: float,
                          tone: Color, phase: float) -> void:
 var axis := (tip-base).normalized()
 var side := axis.cross(Vector3.RIGHT).normalized()
 var facing := axis.cross(side)
 for hair in 35:
  var angle := hair*2.399963+phase
  var out := side*cos(angle)+facing*sin(angle)
  var at := base.lerp(tip,(hair+.5)/35.0)+out*radius*.85
  var width := axis.cross(out)*.00015
  Forms.triangle(surface,at-width,at+width,at+out*.0021+axis*.0014,tone.darkened(.11*sin(hair*2.1)))

static func _sensitive_fern(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.027,.135,5,159,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 for stalk in 4:
  var direction := _radial(stalk*2.399963+phase)
  var height := rng.randf_range(.29,.46)
  var length := rng.randf_range(.30,.50)
  var rachis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for row in 10:
   var t := row/9.0
   rachis.append(_sensitive_spine(direction,length,height,t))
   radii.append(lerpf(.0050,.0014,t))
  var green := Color("#527b43").lerp(Color("#76924c"),rng.randf_range(.09,.61))
  Forms.tube(surface,rachis,radii,green.darkened(.24),5)
  _sensitive_blade(surface,direction,length,height,phase+stalk*.73,green)
 for fertile in rng.randi_range(1,2):
  var heading := _radial(phase+.77+fertile*2.8)
  var end := heading*rng.randf_range(.087,.134)+Vector3.UP*rng.randf_range(.328,.409)
  _sensitive_beads(surface,end,heading,phase+fertile,rng)

static func _sensitive_spine(heading: Vector3, length: float, height: float, t: float) -> Vector3:
 return heading*length*pow(t,1.43)+Vector3.UP*height*sin(t*1.89)

static func _sensitive_blade(surface: SurfaceTool, heading: Vector3, length: float, height: float,
                             phase: float, tint: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var wing := PackedVector3Array()
 for step in 9:
  var t := lerpf(.44,1.0,step/8.0)
  wing.append(_sensitive_spine(heading,length,height,t)+Vector3.UP*.0012)
 _ribbon(surface,wing,length*.021,across,tint.lightened(.101))
 for rank in 8:
  var taper := 1.0-rank/8.5
  var t := lerpf(.327,.927,rank/7.0)
  var joint := _sensitive_spine(heading,length,height,t)
  for side: float in [-1.0,1.0]:
   var direction := (across*side+heading*(-.24+.83*(1.0-taper))).normalized()
   var reach := length*(.35+.029*sin(rank*2.61+phase+side))*pow(taper,.68)
   var tone := tint.lightened(.088*(1.0-taper)+.054*sin(rank+phase+side))
   _sensitive_pinna(surface,joint,direction,reach,phase+rank*.56+side,tone)

static func _sensitive_pinna(surface: SurfaceTool, base: Vector3, heading: Vector3, length: float,
                             phase: float, green: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var previous := PackedVector3Array()
 for row in 17:
  var t := row/16.0
  var center := base+heading*length*t+Vector3.UP*length*(.09*sin(PI*t)-.18*t*t)
  var width := length*.225*(.038+.962*pow(sin(PI*t),.70))
  var edge := PackedVector3Array()
  for side: float in [-1.0,0.0,1.0]:
   var wave := 1.0+.18*absf(side)*sin(t*36.0+side*.69+phase)
   edge.append(center+across*side*width*wave-Vector3.UP*width*.16*absf(side))
  if row>0:
   for column in 2:
    var u := column*.5
    var t0 := (row-1)/16.0
    var tone := green.lightened(.045*sin(t*PI+column*.72))
    Forms.leaf_triangle(surface,previous[column],edge[column],previous[column+1],
     Vector2(u,t0),Vector2(u,t),Vector2(u+.5,t0),tone)
    Forms.leaf_triangle(surface,previous[column+1],edge[column],edge[column+1],
     Vector2(u+.5,t0),Vector2(u,t),Vector2(u+.5,t),tone)
  previous = edge

static func _sensitive_beads(surface: SurfaceTool, tip: Vector3, heading: Vector3, phase: float,
                             rng: RandomNumberGenerator) -> void:
 var across := heading.cross(Vector3.UP)
 var spine := tip.normalized()
 var brown := Color("#624835")
 Forms.tube(surface,[Vector3.ZERO,tip*.51,tip],[.0032,.0022,.00085],brown.lightened(.07),6)
 for row in 8:
  var t := row/7.0
  var joint := tip*lerpf(.60,.989,t)
  for side: float in [-1.0,1.0]:
   var elbow := joint+across*side*(.006+.0044*(1.0-t))+spine*.004
   var end := elbow+across*side*.005+spine*lerpf(.021,.0085,t)
   Forms.tube(surface,[joint,elbow,end],[.00085,.00065,.00038],brown,4)
   for pair in 4 if row<5 else 2:
    var along := .075+pair*(.24 if row<5 else .51)
    var node := elbow.lerp(end,along)
    for width: float in [-1.0,1.0]:
     var bead := node+heading*width*.00155
     var size := rng.randf_range(.0012,.0020)
     var tone := brown.lerp(Color("#785542"),rng.randf_range(.02,.64))
     Forms.cluster(surface,bead,Vector3(size,size*1.21,size*.92),phase+pair,tone,6,3)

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
   var green := Color("#5b864e").lightened(.089*sin(node*2.1+stalk))
   _outline_leaf(surface,JEWELWEED_LEAF,blade,end,heading.cross(Vector3.UP)*length*.365,.008,green)
   if node<3 or (node+stalk+variant)%2==0:
    continue
   var bloom := joint+heading*rng.randf_range(.056,.094)-Vector3.UP*.053
   var curve := joint.lerp(bloom,.52)+Vector3.UP*.024
   Forms.tube(surface,[joint,curve,curve.lerp(bloom,.67)+heading*.009,bloom],[.0024,.0017,.0013,.0008],sap,5)
   if variant==2 and node%3!=0:
    var tip := bloom+heading*.005-Vector3.UP*rng.randf_range(.018,.024)
    Forms.tube(surface,[bloom,bloom.lerp(tip,.23),bloom.lerp(tip,.62),tip],
     [.00125,.0029,.00245,.00045],Color("#78934f"),5,.88,.08)
   else:
    _jewelweed_bloom(surface,bloom,heading,rng.randf_range(.018,.024))

static func _jewelweed_bloom(surface: SurfaceTool, center: Vector3, heading: Vector3, size: float) -> void:
 var across := heading.cross(Vector3.UP)
 var forward := (heading*.93-Vector3.UP*.36).normalized()
 var up := across.cross(forward).normalized()
 center -= up*size*.32
 var mouth := center+forward*size*.48
 var gold := Color("#df8d26")
 # A swollen sepal rolls inward at the mouth, leaving the throat open.
 var profile := [Vector4(-.60,-.07,.11,.13),Vector4(-.45,-.03,.30,.28),Vector4(-.22,.015,.45,.41),
  Vector4(.05,.02,.49,.47),Vector4(.29,.012,.44,.39),Vector4(.48,0,.33,.31),
  Vector4(.48,0,.300,.278),Vector4(.35,-.014,.239,.225),Vector4(.13,-.014,.153,.158),
  Vector4(-.09,-.024,.054,.063)]
 var prior := PackedVector3Array()
 for row in profile.size():
  var section: Vector4 = profile[row]
  var joint := center+size*(forward*section.x+up*section.y)
  var ring := PackedVector3Array()
  for index in 14:
   var angle := index*TAU/14.0
   ring.append(joint+size*(across*section.z*cos(angle)+up*section.w*sin(angle)))
  if row>0:
   var tone := gold.lerp(Color("#a45123"),smoothstep(5.0,9.0,row)*.74)
   for index in 14:
    var next := (index+1)%14
    Forms.triangle(surface,prior[index],ring[index],prior[next],tone)
    Forms.triangle(surface,prior[next],ring[index],ring[next],tone)
  prior = ring
 var heel := center-(forward*.51+up*.119)*size
 var hook := heel-(forward*.29+up*.36)*size
 Forms.tube(surface,[heel,heel.lerp(hook,.54)-forward*size*.06,hook,
  hook+(forward*.11-up*.17)*size,hook+(forward*.38-up*.19)*size,hook+(forward*.56-up*.11)*size],
  [size*.118,size*.088,size*.068,size*.052,size*.036,size*.018],Color("#db8627"),7,.94,.023)
 var hood := mouth+up*size*.186
 _rounded_lobe(surface,hood,hood+size*(up*.232+forward*.285),across*size*.296,up*size*.048,Color("#f5a03a"))
 for side: float in [-1.0,1.0]:
  var attachment := mouth+size*(across*side*.15-up*.08)
  var end := mouth+size*(across*side*.37+forward*.58-up*.65)
  _jewelweed_lip(surface,attachment,end,forward,across*size*.295,Color("#eb8a25"),side)

static func _jewelweed_lip(surface: SurfaceTool, root: Vector3, tip: Vector3, face: Vector3,
                           width_axis: Vector3, orange: Color, side: float) -> void:
 var previous := PackedVector3Array()
 var last := -10.0
 for row in 14:
  var t := 1.0-pow(1.0-row/13.0,1.46)
  var center := root.lerp(tip,t)+face*width_axis.length()*.16*sin(PI*t)
  var closure := sqrt(1.0-pow(smoothstep(.64,1.0,t),2.0))
  var spread := lerpf(.145,1.0,smoothstep(.02,.46,t))*maxf(.032,closure)
  var band := PackedVector3Array()
  for column in 7:
   var u := column/3.0-1.0
   var ruffle := .094*sin(t*9.0+side*u*1.62)*u*u
   band.append(center+width_axis*u*spread*(1.0+ruffle)+face*width_axis.length()*.18*u*u)
  var end := -10.0-t
  if row>0:
   var tone := orange.lerp(Color("#e46f27"),t*.53)
   for column in 6:
    var west := column/6.0
    var east := (column+1)/6.0
    Forms.leaf_triangle(surface,previous[column],band[column],previous[column+1],
     Vector2(west,last),Vector2(west,end),Vector2(east,last),tone)
    Forms.leaf_triangle(surface,previous[column+1],band[column],band[column+1],
     Vector2(east,last),Vector2(west,end),Vector2(east,end),tone)
  previous = band
  last = end

static func _new_england_aster(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 for stem in 3:
  var direction := _radial(stem*2.399963+.53)
  var top := Vector3.UP*rng.randf_range(.55,.76)+direction*rng.randf_range(.083,.17)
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
   _aster_head(surface,at,rng.randf_range(.029,.044),stem*.63+flower*.98)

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

static func _spatterdock(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var root := Vector3.DOWN*SPATTERDOCK_STEM_DEPTH
 var phase := rng.randf_range(0,TAU)
 var stem := Color("#627242")
 for leaf in 4:
  var heading := _radial(phase+leaf*2.399963)
  var joint := heading*rng.randf_range(.13,.26)+Vector3.UP*rng.randf_range(.039,.051)
  var bend := root.lerp(joint,.67)+heading*.041
  Forms.tube(surface,[root,bend,bend.lerp(joint,.65),joint],[.009,.007,.006,.004],stem,7,.67,.017)
  var size := rng.randf_range(.144,.190)
  var tint := Color("#57793c").lerp(Color("#748242"),rng.randf_range(.02,.64))
  _spatterdock_leaf(surface,joint,heading,size,tint)
 var flower := _radial(phase+.67)*.078+Vector3.UP*.104
 Forms.tube(surface,[root,root.lerp(flower,.57),flower],[.011,.008,.005],stem,7)
 _spatterdock_bloom(surface,flower,phase,rng.randf_range(.018,.024))

static func _spatterdock_leaf(surface: SurfaceTool, joint: Vector3, heading: Vector3,
                              length: float, tint: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var rim := PackedVector3Array()
 var inner := PackedVector3Array()
 var uv := PackedVector2Array()
 var inner_uv := PackedVector2Array()
 var center_uv := Vector2(.5,.355)
 for index in SPATTERDOCK_LEAF.size():
  var p: Vector2 = SPATTERDOCK_LEAF[index]
  var bow := length*(.011*cos(index*.61)+.016*sin(index*.44)*absf(p.x))
  var point := joint+length*(heading*p.y+across*p.x)+Vector3.UP*bow
  rim.append(point)
  inner.append(joint.lerp(point,.57)+Vector3.UP*length*.013)
  var coordinate := Vector2(.5+p.x*.93,(p.y+.55)/1.55)
  uv.append(coordinate)
  inner_uv.append(center_uv.lerp(coordinate,.57))
 for index in range(rim.size()-1):
  Forms.leaf_triangle(surface,joint,inner[index],inner[index+1],center_uv,inner_uv[index],inner_uv[index+1],tint)
  var edge_tone := tint.darkened(.041+.014*sin(index*1.9))
  Forms.leaf_triangle(surface,inner[index],rim[index],rim[index+1],inner_uv[index],uv[index],uv[index+1],edge_tone)
  Forms.leaf_triangle(surface,inner[index],rim[index+1],inner[index+1],inner_uv[index],uv[index+1],inner_uv[index+1],edge_tone)

static func _spatterdock_bloom(surface: SurfaceTool, base: Vector3, phase: float, radius: float) -> void:
 # Most beds compress the stalk to roughly half its modeled depth.
 var rise := Vector3.UP*1.94
 for index in 6:
  var direction := _radial(phase+index*TAU/6.0)
  var across := direction.cross(Vector3.UP)
  var previous := PackedVector3Array()
  for row in 9:
   var t := row/8.0
   var swell := sin(t*2.48)
   var center := base+radius*(direction*(.22+.78*swell)+rise*(1.28*t))
   var width := radius*(.06+.49*pow(sin(PI*t),.47))
   var current := PackedVector3Array()
   for col in 5:
    var side := .5*col-1.0
    current.append(center+across*width*side+radius*side*side*(rise*.15-direction*.15))
   if row>0:
    var tone := Color("#87903b").lerp(Color("#dcb233"),smoothstep(.02,.56,t))
    for col in 4:
     Forms.triangle(surface,previous[col],current[col],previous[col+1],tone)
     Forms.triangle(surface,previous[col+1],current[col],current[col+1],tone.lightened(.031))
   previous = current
 var disk := base+rise*radius*.96
 Forms.tube(surface,[base,base.lerp(disk,.51),disk],
  [radius*.27,radius*.25,radius*.40],Color("#a4a64a"),14,1.0,0.0)
 for ray in 14:
  var axis := _radial(phase+ray*TAU/14.0)
  var other := _radial(phase+(ray+1.0)*TAU/14.0)
  Forms.triangle(surface,disk,disk+axis*radius*.40,disk+other*radius*.40,Color("#e0bc42"))
  var tip := disk+axis*radius*.365+Vector3.UP*.00027
  var middle := disk+axis*radius*.14+Vector3.UP*.00033
  var edge := axis.cross(Vector3.UP)*radius*.039
  Forms.triangle(surface,middle-edge,middle+edge,tip,Color("#9e9135"))
 for index in 25:
  var axis := _radial(phase+index*2.399963)
  var attachment := base+axis*radius*.42+rise*radius*.27
  var tip := base+axis*radius*(.48+.10*cos(index*1.9))+rise*radius*(.63+.13*sin(index*3.4))
  Forms.tube(surface,[attachment,tip],[radius*.042,radius*.061],Color("#c79721"),4)

static func _wild_celery(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.018,.166,7,113,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 Forms.tube(surface,[-_radial(phase)*.065-Vector3.UP*.007,Vector3.ZERO,_radial(phase)*.022],
  [.0046,.0053,.0042],Color("#788048"),6)
 for leaf in 11:
  var heading := _radial(phase+leaf*2.399963)
  var height := rng.randf_range(.30,.544) if leaf<7 else rng.randf_range(.13,.30)
  var width := rng.randf_range(.005,.012)
  var shape := Vector3(height,rng.randf_range(.093,.281),width)
  var green := Color("#3b7036").lerp(Color("#658a40"),rng.randf_range(.04,.79))
  _celery_ribbon(surface,heading,shape,green,phase+leaf*1.9)

static func _celery_ribbon(surface: SurfaceTool, heading: Vector3, shape: Vector3,
                           green: Color, phase: float) -> void:
 var across := heading.cross(Vector3.UP)
 var previous := PackedVector3Array()
 for row in 18:
  var t := 1.0-pow(1.0-row/17.0,1.45)
  var angle := t*(1.71+.58*sin(phase))
  var bend := heading*shape.y*t*t+Vector3.UP*shape.x*sin(angle)
  var center := bend+across*sin(t*6.8+phase)*.035*t+heading*.011
  var tangent := (heading*(.032+shape.y*t*2.0)+Vector3.UP*shape.x*cos(angle)*1.85).normalized()
  var side := across.rotated(tangent,t*(.35+.97*sin(t*4.7+phase)))
  var closing := sqrt(1.0-pow(smoothstep(.92,1.0,t),2.0))
  var spread := shape.z*maxf(.07,closing)*lerpf(.52,1.0,smoothstep(.02,.19,t))
  var ridge := tangent.cross(side)*spread*.12
  var current := PackedVector3Array([center-side*spread,center-side*spread*.13+ridge,
   center+side*spread*.13+ridge,center+side*spread])
  if row>0:
   for col in 3:
    var tone := green.lightened(.18 if col==1 else -.041*col+.06*sin(t*11.0+phase))
    Forms.triangle(surface,previous[col],current[col],previous[col+1],tone)
    Forms.triangle(surface,previous[col+1],current[col],current[col+1],tone)
  previous = current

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

static func _duckweed(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 # Many small groups leave water visible between the fronds.
 for cluster in 76:
  var angle := cluster*2.39996+rng.randf_range(-.26,.26)
  var radius := DUCKWEED_PATCH_RADIUS*rng.randf_range(.72,.92)*pow(float(cluster)/76,.73)
  var center := _radial(angle)*radius+Vector3.UP*DUCKWEED_FROND_HEIGHT
  center.z *= .75+.16*sin(angle*3.0)
  var count := rng.randi_range(2,3)
  for frond in count:
   var heading := _radial(angle+frond*TAU/count)
   var across := heading.cross(Vector3.UP)
   var length := rng.randf_range(.0023,.0038)
   var foot := center+heading*length*.82
   var tint := Color("#527835").lerp(Color("#839a4d"),rng.randf_range(0,1))
   var crown := foot+Vector3.UP*.0007
   for edge in 7:
    var a := float(edge)*TAU/7
    var b := float(edge+1)*TAU/7
    var p := foot+heading*cos(a)*length+across*sin(a)*length*.64
    var q := foot+heading*cos(b)*length+across*sin(b)*length*.64
    Forms.triangle(surface,crown,p,q,tint)
   var root := foot+heading*length*.57-Vector3.UP*rng.randf_range(.024,.036)
   Forms.triangle(surface,foot-across*.00022,foot+across*.00022,root,Color("#a39b65"))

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

static func _pondweed(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var root := Vector3.DOWN*PONDWEED_STEM_DEPTH
 for shoot in 3:
  var direction := _radial(shoot*2.399963+.43)
  var stem := direction*(.087+.023*shoot)+Vector3.UP*(.032+shoot*.004)
  var elbow := root.lerp(stem,.53)+direction*.040
  var green := Color("#527a40").lerp(Color("#809351"),rng.randf_range(.08,.49))
  Forms.tube(surface,[root,elbow,stem],[.0049,.0040,.0025],green.darkened(.19),6)
  for node in 5:
   var t := .21+node*.139
   var stalk := root.lerp(elbow,t/.53) if t<.53 else elbow.lerp(stem,(t-.53)/.47)
   var heading := direction.rotated(Vector3.UP,float(node%2*2-1)*rng.randf_range(.75,1.52))
   var blade := stalk+heading*.019
   var length := rng.randf_range(.106,.172)
   var blade_tip := blade+heading*length+Vector3.UP*.062
   Forms.tube(surface,[stalk,blade],[.0020,.0011],green.darkened(.10),4)
   _pondweed_blade(surface,blade,blade_tip,heading,length*.29,green.lightened(.080*cos(node)),false)
  var seam := stem+direction*.019
  var leaf_end := seam+direction*rng.randf_range(.110,.157)
  Forms.tube(surface,[stem,seam],[.0026,.0017],green,4)
  _pondweed_blade(surface,seam,leaf_end,direction,.040,green.darkened(.11),true)
  if shoot!=1:
   var spike := stem+Vector3.UP*(.112+shoot*.025)-direction*.022
   Forms.tube(surface,[stem,spike],[.0028,.0021],green,5)
   var ear_base := spike-Vector3.UP*.044
   Forms.tube(surface,[ear_base,spike],[.0060,.0045],green.darkened(.12),6)
   for fruit in 25:
    var t := fruit/24.0
    var out := _radial(fruit*2.399963)
    var width := .006+.0035*sin(t*PI)
    var center := ear_base.lerp(spike,t)+out*width
    Forms.cluster(surface,center,Vector3(.0042,.0040,.0042),fruit*.87,
     green.darkened(.12).lightened(.088*cos(fruit*2.11)),6,3)

static func _pondweed_blade(surface: SurfaceTool, foot: Vector3, tip: Vector3, heading: Vector3,
                            width: float, tone: Color, floating: bool) -> void:
 var side := heading.cross(Vector3.UP)
 var before := PackedVector3Array()
 for row in 10:
  var t := row/9.0
  var rise := (0.004 if floating else .024)*sin(PI*t)
  var spine := foot.lerp(tip,t)+Vector3.UP*rise
  var spread := width*(.022+.978*pow(sin(PI*t),.83))*(1.1-.23*t)
  var edges := PackedVector3Array()
  for column in 3:
   var bank := float(column-1)
   var wave := sin(t*43.0+bank*.73)*(0.001 if floating else .008)
   var lift := (wave-0.21*spread)*absf(bank)
   edges.append(spine+side*spread*bank+Vector3.UP*lift)
  if row>0:
   var a := (row-1)/9.0
   for column in 2:
    var u := column*.50
    var next := u+.50
    Forms.leaf_triangle(surface,before[column],edges[column],before[column+1],
     Vector2(u,a),Vector2(u,t),Vector2(next,a),tone)
    Forms.leaf_triangle(surface,edges[column],edges[column+1],before[column+1],
     Vector2(u,t),Vector2(next,t),Vector2(next,a),tone)
  before = edges

static func _waterweed(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.004,.013,.069,4,113,Color("#717449"))
 var phase := rng.randf_range(0,TAU)
 for stem in 3:
  var heading := _radial(phase+stem*2.399963)
  var root := heading*.018-Vector3.UP*.008
  var end := heading*rng.randf_range(.092,.191)+Vector3.UP*rng.randf_range(.35,.48)
  var green := Color("#355c31").lerp(Color("#64843c"),rng.randf_range(.05,.79))
  var axis := _waterweed_stem(surface,root,end,heading,green,rng)
  var joint := axis[floori(axis.size()/3.0)]
  var side := heading.rotated(Vector3.UP,rng.randf_range(1.05,1.76))
  var tip := joint+side*rng.randf_range(.066,.123)+Vector3.UP*rng.randf_range(.141,.216)
  _waterweed_stem(surface,joint,tip,side,green.lightened(.10),rng)

static func _waterweed_stem(surface: SurfaceTool, root: Vector3, tip: Vector3, heading: Vector3,
                            tone: Color, rng: RandomNumberGenerator) -> PackedVector3Array:
 var nodes := clampi(roundi(root.distance_to(tip)/.016),10,29)
 var axis := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in nodes+1:
  var unit := float(row)/nodes
  var t := 1.0-pow(1.0-unit,1.86)
  axis.append(root.lerp(tip,t)-heading*.042*sin(t*PI))
  radii.append(lerpf(.00135,.00044,t))
 Forms.tube(surface,axis,radii,tone.darkened(.16),5,1.0,.03)
 for row in range(1,axis.size()):
  var growth := float(row)/nodes
  var joint := axis[row]
  for leaf in 3:
   var facing := heading.rotated(Vector3.UP,leaf*TAU/3.0+row*.79+rng.randf_range(-.14,.14))
   var length := rng.randf_range(.010,.017)*lerpf(1.0,.64,smoothstep(.71,1.0,growth))
   var lift := lerpf(.07,.79,smoothstep(.17,1.0,growth))+rng.randf_range(-.11,.12)
   var end := joint+length*(facing*(1.0-.31*lift)+Vector3.UP*lift)
   _rounded_lobe(surface,joint,end,facing.cross(Vector3.UP)*length*.144,Vector3.UP*length*.13,
    tone.lightened(.083*growth+.031*cos(leaf*2.1+row)))
 return axis

static func _coontail(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 # Loose stems have no soil roots. Successive whorls crowd toward each growing tip.
 for stem in 3:
  var phase := stem*2.399963+rng.randf_range(-.31,.31)
  var heading := _radial(phase)
  var height := rng.randf_range(.38,.586)
  var reach := rng.randf_range(.106,.207)
  var axis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for row in 17:
   var unit := row/16.0
   var t := 1.0-pow(1.0-unit,1.64)
   axis.append(heading*t*t*reach+Vector3.UP*height*t)
   radii.append(lerpf(.0020,.00074,t))
  var green := Color("#345432").lerp(Color("#637741"),rng.randf_range(.25,.77))
  Forms.tube(surface,axis,radii,Color("#6c7142").lerp(green,.46),5)
  for row in range(1,axis.size()):
   var node := axis[row]
   var t := row/16.0
   var whorl := rng.randi_range(6,8) if row<8 else rng.randi_range(8,10)
   for leaf in whorl:
    var out := _radial(leaf*TAU/whorl+row*.68+phase+rng.randf_range(-.103,.103))
    var taper := lerpf(.75,1.0,smoothstep(.08,.55,t))*(1.0-.39*smoothstep(.87,1.0,t))
    var length := rng.randf_range(.024,.039)*taper
    var tint := green.lightened(.122*t+.043*cos(leaf*2.37+row))
    _coontail_leaf(surface,node,out,length,tint,row>6 and (row+leaf+stem)%4==0)

static func _coontail_leaf(surface: SurfaceTool, base: Vector3, facing: Vector3, length: float,
                           tone: Color, double_fork: bool) -> void:
 var side := facing.cross(Vector3.UP)
 var fork := base+length*(facing*.39+Vector3.UP*.19)
 _coontail_segment(surface,base,fork,side*.0011,tone,0)
 for part: float in [-1.0,1.0]:
  var end := fork+length*(facing*.47+side*part*.33+Vector3.UP*(.24+.051*part))
  if double_fork:
   var split := fork.lerp(end,.55)
   _coontail_segment(surface,fork,split,side*.00086,tone,1)
   for tip: float in [-1.0,1.0]:
    var prong := end+(side*tip*.12+Vector3.UP*.043)*length
    _coontail_segment(surface,split,prong,side*.00066,tone.lightened(.08),2)
  else:
   _coontail_segment(surface,fork,end,side*.00089,tone.lightened(.06),3)

static func _coontail_segment(surface: SurfaceTool, base: Vector3, tip: Vector3, side: Vector3,
                              tone: Color, teeth: int) -> void:
 var shoulder := base.lerp(tip,.39)
 Forms.triangle(surface,base,shoulder-side,shoulder+side,tone)
 Forms.triangle(surface,shoulder-side,tip,shoulder+side,tone.lightened(.049))
 for tooth in teeth:
  var t := (tooth+.52)/(teeth+.36)
  var point := shoulder.lerp(tip,t)
  var offset := side*(1.0-t)
  Forms.triangle(surface,point,point+offset*2.21+(tip-base)*.075,
   point.lerp(tip,.21),tone.lightened(.15))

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
                        tone: Color, cleft := .30, lift := 0.0, width_scale := 1.0) -> void:
 var across := heading.cross(Vector3.UP)
 var border := PackedVector3Array()
 for edge in 16:
  var angle := edge*TAU/16
  var forward := cos(angle)
  var contour := .72+.23*forward
  var tip := (forward*1.10+.33)*size
  var notch := cleft*smoothstep(.8,1.0,-forward)*absf(cos(angle))*size
  border.append(base+heading*(tip+notch)+across*(sin(angle)*contour*size*width_scale)
   +Vector3.UP*(.013*forward+(tip+notch)*lift))
 for edge in border.size():
  var tint := tone.lightened(.07*sin(edge*1.46))
  var first := border[edge]-base
  var second := border[(edge+1)%border.size()]-base
  var first_uv := Vector2(.5+first.dot(across)/(2.1*size),clampf((first.dot(heading)/size+.45)/1.94,0,1))
  var second_uv := Vector2(.5+second.dot(across)/(2.1*size),clampf((second.dot(heading)/size+.45)/1.94,0,1))
  Forms.leaf_triangle(surface,base+Vector3.UP*.014,base+first,base+second,Vector2(.5,.23),first_uv,second_uv,tint)

static func _rounded_lobe(surface: SurfaceTool, base: Vector3, tip: Vector3,
                          half_width: Vector3, camber: Vector3, tint: Color) -> void:
 var rounded := base.lerp(tip,.86)
 var shoulder := base.lerp(tip,.59)
 var center := shoulder+camber
 var outline := PackedVector3Array([base,base.lerp(shoulder,.47)-half_width*.53,
  shoulder-half_width,rounded-half_width*.67,tip-half_width*.23,tip+half_width*.23,
  rounded+half_width*.67,shoulder+half_width,base.lerp(shoulder,.47)+half_width*.53])
 for index in outline.size():
  var shade := .065*sin(PI*index/(outline.size()-1))
  Forms.triangle(surface,center,outline[index],outline[(index+1)%outline.size()],tint.lightened(shade))

static func _beachgrass(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var grass := Color("#889260").lerp(Color("#9c9260"),variant*.20)
 for leaf in 24+variant*3:
  var heading := _radial(leaf*2.399963)
  var root := heading*rng.randf_range(.02,.125)
  var height := rng.randf_range(.25,.58)
  var spread := rng.randf_range(.07,.34)
  var path := PackedVector3Array()
  for node in 7:
   var t := node/6.0
   path.append(root+heading*(spread*pow(t,1.8))+Vector3.UP*height*sin(t*1.77))
  _ribbon(surface,path,rng.randf_range(.0045,.008),heading.cross(Vector3.UP),
   grass.lightened(rng.randf_range(-.20,.14)),false,false)
 for stalk in 4+variant:
  var heading := _radial(stalk*2.399963+variant)
  var foot := heading*rng.randf_range(.026,.094)
  var tip := foot+heading*.11+Vector3.UP*rng.randf_range(.57,.84)
  var shoulder := foot.lerp(tip,.56)
  Forms.tube(surface,[foot,shoulder,tip],[.0033,.0022,.0012],grass,4)
  var head := tip+Vector3.UP*rng.randf_range(.10,.17)+heading*.024
  for floret in 19:
   var unit := (floret+.5)/19.0
   var outward := _radial(floret*2.399963)
   var seat := tip.lerp(head,unit)+outward*.008*sin(unit*PI)
   var husk := Color("#bda36a").lightened(rng.randf_range(-.15,.13))
   Forms.leaflet(surface,seat,seat+Vector3.UP*.021+outward*.004,outward.cross(Vector3.UP),.0044,.0012,husk)

static func _little_bluestem(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var blue_green := Color("#59795d").lerp(Color("#48756c"),variant*.32)
 for blade in 29:
  var heading := _radial(blade*2.399963)
  var height := rng.randf_range(.17,.56)
  var reach := rng.randf_range(.08,.27)
  var root := heading*rng.randf_range(.012,.076)
  var path := PackedVector3Array()
  for node in 7:
   var t := node/6.0
   var lift := height*(1.45*t-.45*t*t)-height*.16*pow(t,4.0)
   path.append(root+heading*reach*(.27*t+.73*t*t)+Vector3.UP*lift)
  var tint := blue_green.lightened(rng.randf_range(-.14,.13))
  _ribbon(surface,path,rng.randf_range(.0024,.0048),heading.cross(Vector3.UP),tint,false,false)
 for culm in 6+variant:
  var heading := _radial(culm*2.399963+variant)
  var height := rng.randf_range(.56,.87)
  var foot := heading*rng.randf_range(.016,.062)
  var knee := foot+heading*.04+Vector3.UP*height*.54
  var tip := foot+heading*rng.randf_range(.085,.175)+Vector3.UP*height
  Forms.tube(surface,[foot,knee,tip],[.0028,.0022,.0010],blue_green.darkened(.12),4)
  # Individual racemes rise from narrow leaf sheaths on the upper stem.
  for joint in 2+culm%2:
   var at := knee.lerp(tip,.12+.34*joint)
   var side := _radial(culm*1.63+joint*2.08)
   var raceme := side*rng.randf_range(.029,.062)+Vector3.UP*rng.randf_range(.079,.119)
   Forms.tube(surface,[at,at+raceme],[.0014,.0006],Color("#927359"),4)
   _ribbon(surface,[at,at+side*.034+Vector3.UP*.04,at+side*.074+Vector3.UP*.075],
    .0030,side.cross(Vector3.UP),blue_green,false,false)
   for floret in 7:
    var rachis := at+raceme*(.36+floret*.10)
    var facing := _radial(floret*2.399963+joint)
    var grain := rachis+facing*.0034+Vector3.UP*.012
    var across := facing.cross(Vector3.UP)
    for hair in 3:
     var bristle := grain+Vector3.UP*(.007+.003*hair)+across*(hair-1)*.005
     Forms.triangle(surface,rachis-across*.0010,rachis+across*.0010,bristle,Color("#ddd1b4"))

static func _common_milkweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var stem := Color("#687850")
 var height := rng.randf_range(.82,1.19)
 var bend := _radial(rng.randf_range(0,TAU))*rng.randf_range(.02,.054)
 var crown := bend+Vector3.UP*height
 Forms.tube(surface,[Vector3.DOWN*.018,crown*.34,crown*.68,crown],[.009,.008,.0055,.0037],stem,7)
 for pair in 6:
  var fraction := .23+pair*.122
  var joint := crown*fraction
  var axis := _radial(pair*1.45+variant*.70)
  for sign_value: float in [-1.0,1.0]:
   var facing := axis*sign_value
   var base := joint+facing*.014
   var length := rng.randf_range(.17,.234)*(1.0-.43*smoothstep(.65,1.0,fraction))
   var width := length*rng.randf_range(.209,.250)
   var tip := base+facing*length+Vector3.UP*rng.randf_range(-.047,.048)
   var drape := PackedVector3Array()
   for node in 7:
    var t := node/6.0
    drape.append(base.lerp(tip,t)+Vector3.UP*sin(t*PI)*length*.16)
   Forms.tube(surface,[joint,base],[.0030,.0018],stem.lightened(.05),5)
   _ribbon(surface,drape,width,facing.cross(Vector3.UP),
    Color("#487245").lightened(rng.randf_range(-.11,.12)))
 for branch in 2+variant%2:
  var joint := crown*(.90-.095*branch)
  var outward := _radial(variant*.91+branch*2.28)
  var head := joint+outward*(.085+branch*.023)+Vector3.UP*(.062-.012*branch)
  Forms.tube(surface,[joint,joint.lerp(head,.58)+Vector3.UP*.018,head],[.0037,.0027,.0019],stem,5)
  if variant<2 or branch==0:
   nectar.append(_milkweed_umbel(surface,head,rng,Color("#bd859e"),Color("#ddbdc6")))
  else:
   _milkweed_follicle(surface,head,outward)
 return nectar

static func _milkweed_umbel(surface: SurfaceTool, head: Vector3, rng: RandomNumberGenerator,
 petals: Color, hoods: Color, flat := false) -> Vector3:
 var phase := rng.randf_range(0.0,TAU)
 var summit := head
 for floret in 29:
  var y := .94-1.33*(floret+.5)/29.0
  var horizontal := _radial(phase+floret*2.399963)
  var facing := horizontal*sqrt(1.0-y*y)+Vector3.UP*y
  var spread := rng.randf_range(.038,.062)
  var flower := head+facing*spread
  if flat:
   var radius := sqrt((floret+.5)/29.0)*spread
   flower = head+horizontal*radius+Vector3.UP*(.030-.015*radius/spread)
   facing = Vector3.UP
  Forms.tube(surface,[head,flower],[.0012,.00065],Color("#856c63"),4)
  var side := horizontal.cross(Vector3.UP)
  var crown := flower+facing*.0047
  var tint := petals.lightened(rng.randf_range(-.18,.16))
  for petal in 5:
   var ray := side.rotated(facing,petal*TAU/5.0)
   var tip := flower+ray*.0053-facing*.0039
   Forms.leaflet(surface,flower,tip,facing.cross(ray),.0019,.0007,tint)
   var hood := crown+ray*.0022
   Forms.triangle(surface,flower+ray*.0026,hood,crown+facing*.0017,hoods)
  var flower_top := crown+facing*.0017
  if flower_top.y>summit.y:
   summit = flower_top
 return summit

static func _butterfly_weed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var stem := Color("#758250")
 var petals := Color("#e86b2d").lerp(Color("#db952f"),variant*.45)
 for shoot in 3:
  var outward := _radial(shoot*2.399963+variant)
  var height := rng.randf_range(.35,.56)
  var crown := outward*rng.randf_range(.093,.15)+Vector3.UP*height
  var fork := crown*.66
  Forms.tube(surface,[outward*.014,crown*.32,fork,crown],[.0044,.0038,.0024,.0016],stem,5)
  for leaf in 12:
   var fraction := .12+leaf*.066
   var joint := crown*fraction
   var facing := _radial(shoot*2.31+leaf*2.399963+variant*.47)
   var length := rng.randf_range(.067,.112)*(1.0-fraction*.44)
   var tip := joint+facing*length+Vector3.UP*rng.randf_range(-.026,.023)
   _ribbon(surface,[joint,joint.lerp(tip,.35)+Vector3.UP*.014,
    joint.lerp(tip,.74)+Vector3.UP*.012,tip],length*.128,
    facing.cross(Vector3.UP),Color("#4c7744").lightened(rng.randf_range(-.08,.13)))
  nectar.append(_milkweed_umbel(surface,crown,rng,petals,Color("#ffbb4b"),true))
  var side := outward.rotated(Vector3.UP,1.32)
  var side_head := crown+side*.086-Vector3.UP*.041
  Forms.tube(surface,[fork,fork.lerp(side_head,.61),side_head],[.0024,.0019,.0013],stem,5)
  if shoot>0 or variant<2:
   nectar.append(_milkweed_umbel(surface,side_head,rng,petals.darkened(.09),Color("#f4aa43"),true))
  else:
   var tip := side_head+side*.061+Vector3.UP*.095
   Forms.tube(surface,[side_head,side_head.lerp(tip,.32),side_head.lerp(tip,.68),tip],
    [.0017,.0079,.0048,.0006],stem.lightened(.13),6)
 return nectar

static func _virginia_mountain_mint(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var stem := Color("#63774d")
 var foliage := Color("#517747")
 for shoot in 4+variant%2:
  var phase := shoot*2.399963+variant*.71
  var outward := _radial(phase)
  var foot := outward*rng.randf_range(.022,.058)
  var height := rng.randf_range(.45,.77)
  var crown := outward*rng.randf_range(.049,.121)+Vector3.UP*height
  Forms.tube(surface,[foot,foot.lerp(crown,.52),crown],[.0029,.0023,.0012],stem,4,1.0,.025)
  for pair in 8:
   var fraction := .12+pair*.101
   var joint := foot.lerp(crown,fraction)
   var axis := _radial(phase+pair*PI*.5)
   for side: float in [-1.0,1.0]:
    var heading := axis*side
    var reach := rng.randf_range(.040,.067)*(1.0-.36*fraction)
    var tip := joint+heading*reach+Vector3.UP*rng.randf_range(-.009,.020)
    _ribbon(surface,[joint,joint.lerp(tip,.58)+Vector3.UP*.005,tip],reach*.070,
     heading.cross(Vector3.UP),foliage.lightened(rng.randf_range(-.09,.12)))
  nectar.append(_mountain_mint_head(surface,crown,phase,false))
  for fork in 2:
   var joint := foot.lerp(crown,.72+.095*fork)
   var direction := _radial(phase+fork*2.39)
   var head := joint+direction*rng.randf_range(.045,.083)+Vector3.UP*rng.randf_range(.053,.074)
   Forms.tube(surface,[joint,joint.lerp(head,.61),head],[.0017,.0013,.0009],stem,4,1.0,.02)
   var perch := _mountain_mint_head(surface,head,phase+fork,variant==2 and fork==1)
   if perch.is_finite():
    nectar.append(perch)
 return nectar

static func _mountain_mint_head(surface: SurfaceTool, crown: Vector3, phase: float, spent: bool) -> Vector3:
 var bracts := Color("#798565") if not spent else Color("#766d58")
 var perch := Vector3.INF
 for floret in 21:
  var progress := sqrt((floret+.5)/21.0)
  var outward := _radial(phase+floret*2.399963)
  var seat := crown+outward*progress*.0128+Vector3.UP*(.008+.008*(1.0-progress))
  Forms.cluster(surface,seat,Vector3(.0019,.0032,.0019),phase+floret,bracts,5,2)
  if spent or floret<5 or (floret+int(phase))%3==0:
   continue
  var flower := seat+Vector3.UP*.0042+outward*.0015
  if not perch.is_finite():
   perch = flower+Vector3.UP*.0027
  var side := outward.cross(Vector3.UP)
  Forms.leaflet(surface,flower,flower+Vector3.UP*.0027+outward*.0016,side,.0013,.0004,Color("#faf0df"))
  Forms.leaflet(surface,flower,flower+outward*.0040-Vector3.UP*.0013,side,.0023,.00045,Color("#f7e8f1"))
  Forms.triangle(surface,flower+Vector3.UP*.0008,flower+outward*.0018+side*.00065,
   flower+outward*.0013-side*.00075,Color("#966e94"))
 return perch

static func _white_turtlehead(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var stem := Color("#536747")
 var foliage := Color("#416a3d")
 var outline: Array[Vector2] = [Vector2.ZERO]
 for tooth in range(1,20):
  var t := tooth/20.0
  outline.append(Vector2(-pow(sin(PI*t),.83)*(1.0-.44*t)*(.90 if tooth%2==0 else 1.0),t))
 outline.append(Vector2(0,1))
 for tooth in range(19,0,-1):
  var t := tooth/20.0
  outline.append(Vector2(pow(sin(PI*t),.83)*(1.0-.44*t)*(.90 if tooth%2==0 else 1.0),t))
 for shoot in 2+variant%2:
  var phase := shoot*2.399963+variant
  var outward := _radial(phase)
  var foot := outward*.034
  var crown := outward*rng.randf_range(.032,.081)+Vector3.UP*rng.randf_range(.54,.82)
  Forms.tube(surface,[foot,foot.lerp(crown,.44),crown],[.0054,.0040,.0020],stem,5)
  for pair in 6:
   var fraction := .17+pair*.111
   var joint := foot.lerp(crown,fraction)
   var axis := _radial(phase+pair*PI*.5)
   for side: float in [-1.0,1.0]:
    var heading := axis*side
    var base := joint+heading*.008
    var reach := rng.randf_range(.076,.143)*(1.0-fraction*.49)
    var tip := base+heading*reach+Vector3.UP*rng.randf_range(-.009,.034)
    _outline_leaf(surface,outline,base,tip,heading.cross(Vector3.UP)*reach*.145,.006,
     foliage.lightened(rng.randf_range(-.075,.13)))
  for level in 5:
   var joint := foot.lerp(crown,.76+level*.054)
   var axis := _radial(phase+level*PI*.5)
   for side: float in [-1.0,1.0]:
    var heading := axis*side
    var heel := joint+heading*.004
    var scale := 1.0-.074*level
    if variant==2 and level==0:
     Forms.cluster(surface,heel+heading*.009+Vector3.UP*.008,Vector3(.0057,.0098,.0056),
      phase,Color("#7c8153"),6,3)
    else:
     _turtlehead_bloom(surface,heel,heading,scale,level>=4)

static func _turtlehead_bloom(surface: SurfaceTool, heel: Vector3, heading: Vector3, size: float, bud: bool) -> void:
 var up := Vector3.UP
 var across := heading.cross(up)
 var base := heel+heading*size*.008+up*size*.004
 var mid := heel+heading*size*.017+up*size*.009
 var mouth := heel+heading*size*.030+up*size*.010
 var ivory := Color("#f0e9d4")
 Forms.tube(surface,[heel,base],[.0038*size,.0047*size],Color("#6d8550"),5,.82)
 if bud:
  Forms.cluster(surface,mid+up*.003,Vector3(.007,.008,.007)*size,1.0,Color("#c8d1a5"),6,3)
  return
 Forms.tube(surface,[base,mid,mouth],[.0044*size,.0091*size,.0064*size],ivory,9,.86)
 # The arched upper lip covers a narrow, darker seam above the lower lip.
 Forms.leaflet(surface,mid+up*.006*size, mouth+(heading*.006+up*.003)*size,across,.0073*size,.0038*size,ivory)
 Forms.leaflet(surface,mouth-up*.0037*size,mouth+(heading*.006-up*.0025)*size,across,.0064*size,.0016*size,Color("#e8d6cc"))
 Forms.triangle(surface,mouth+(heading*.006+up*.0006)*size,
  mouth+(heading*.002-up*.002+across*.005)*size,
  mouth+(heading*.002-up*.002-across*.005)*size,Color("#976b77"))

static func _milkweed_follicle(surface: SurfaceTool, head: Vector3, outward: Vector3) -> void:
 # The tapered pod curves up from its stalk. Small ridges break the outline.
 var base := head+outward*.025-Vector3.UP*.013
 var shoulder := base+outward*.018+Vector3.UP*.028
 var belly := base+outward*.039+Vector3.UP*.065
 var tip := base+outward*.076+Vector3.UP*.108
 var green := Color("#81915d")
 Forms.tube(surface,[head,base,shoulder,belly,tip],[.002,.006,.019,.014,.0014],green,9,.72,.22)
 for bump in 11:
  var axis := _radial(bump*2.399963)
  var at := shoulder.lerp(belly,float(bump)/10.0)+axis*.014
  Forms.triangle(surface,at-Vector3.UP*.004,at+axis*.004+Vector3.UP*.005,at+Vector3.UP*.004,
   green.lightened(.10))
