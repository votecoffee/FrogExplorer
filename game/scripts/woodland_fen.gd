extends Node3D

const Trees = preload("res://scripts/woodland_trees.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const Stone = preload("res://scripts/woodland_stone.gd")
const Stonewort = preload("res://scripts/woodland_stonewort.gd")
const Cinquefoil = preload("res://scripts/woodland_cinquefoil.gd")
const StarryMoss = preload("res://scripts/woodland_starry_moss.gd")
const CedarLitter = preload("res://scripts/woodland_cedar_litter.gd")
const CedarSeedling = preload("res://scripts/woodland_cedar_seedling.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const FernMoss = preload("res://scripts/woodland_fern_moss.gd")
const Goldthread = preload("res://scripts/woodland_goldthread.gd")
const DwarfRaspberry = preload("res://scripts/woodland_dwarf_raspberry.gd")
const GrassPink = preload("res://scripts/woodland_grass_pink.gd")
const Ramshorn = preload("res://scripts/woodland_ramshorn_shell.gd")
const TwigRush = preload("res://scripts/woodland_twig_rush.gd")
const Spikerush = preload("res://scripts/woodland_beaked_spikerush.gd")
const Horsetail = preload("res://scripts/woodland_variegated_horsetail.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")

const MARL := &"marl_fen"
const CEDARS := &"northern_white_cedar_swamp"
const AREA := Rect2(-19.0,-47.5,22.9,29.5)
const GRADING_BOUNDS := Rect2(-39.0,-60.5,42.9,48.5)
const HILL_JOIN_WIDTH := .62
const MARL_CENTER := Vector2(1.05,-25.5)
const MARL_RADII := Vector2(2.4,4.8)
const CEDAR_CENTER := Vector2(.0,-34.1)
const CEDAR_RADII := Vector2(2.9,4.4)
const CEDAR_LITTER_BANK := Vector2(.014,.57)
const CEDAR_SUNKEN_DEPTH := Vector2(.045,.118)
const GOLDTHREAD_BANK := Vector2(.056,.345)
const GOLDTHREAD_SPACING := .16
const RASPBERRY_BANK := Vector2(.061,.39)
const RASPBERRY_RUNNER_SAMPLES := 17
const CEDAR_WINDFALLS := [
 {"label":"NurseCedar","start":Vector2(-2.74,-34.09),"end":Vector2(-1.02,-34.62),
  "radii":Vector2(.195,.112),"decay":.80,"seed":1849},
 {"label":"PoolCedar","start":Vector2(1.25,-35.65),"end":Vector2(-.60,-34.05),
  "radii":Vector2(.167,.088),"decay":.57,"seed":3291}
]
const CEDAR_SEEDLING_SITES := [Vector3(.24,-.27,.78),Vector3(.45,.16,1.14),Vector3(.64,-.11,.89)]
const GRADE_SOURCE := Vector2(-35.0,-.52)
const GRADE_SLOPE := -.075
const GRADE_LENGTH := 10.0
const SEEP := Vector2(-2.0,-33.15)
const SEEP_LEDGE := SEEP+Vector2(-.78,-.26)
const RILL_WIDTH := .71
const RILL_START := -33.48
const RILL_END := -27.65
const SEEP_GRAVEL := [
 Vector4(-33.07,-.23,.57,.25),Vector4(-32.07,.27,.42,.20),Vector4(-30.98,-.26,.71,.26),
 Vector4(-29.75,.24,.57,.19),Vector4(-28.32,-.16,.73,.24)
]
# Downstream station, offset across the run, cobble size and exposed cap height.
const SEEP_RIFFLES := [
 Vector4(-32.38,.26,.234,.039),Vector4(-31.21,-.25,.253,.051),
 Vector4(-29.77,.27,.217,.036),Vector4(-28.18,-.25,.226,.047)
]
const MOUNDS := [
 Vector4(-2.01,-35.91,1.19,.47),Vector4(.72,-37.24,1.12,.42),
 Vector4(1.69,-34.75,1.11,.46),Vector4(-1.74,-32.16,1.08,.39),
 Vector4(.87,-31.59,1.04,.46),Vector4(-7.3,-34.6,1.60,.59),
 Vector4(-10.4,-38.2,1.45,.54),Vector4(-3.6,-39.3,1.50,.50),
 Vector4(-13.5,-35.1,1.35,.56),Vector4(-7.5,-41.2,1.64,.59)
]
const TRAIL := [Vector2(3.0,-7.0),Vector2(6.0,-10.25),Vector2(8.4,-14.5),
 Vector2(9.0,-18.0),Vector2(7.7,-20.0),Vector2(4.45,-20.6)]
const TRAIL_HEIGHTS := [.15,.41,.06,-.52,-.93,-.99]
const TRAIL_BOUNDS := Rect2(1.4,-22.3,9.35,17.0)
const DEPTH_RANGE := .38
const SHOWY_SLIPPER_BANK := Vector2(.065,.245)
const RAMS_HEAD_BANK := Vector2(.095,.355)
const RAMS_HEAD_TRUNK_CLEARANCE := .36
const CINQUEFOIL_BANK := Vector2(.075,.315)
const CINQUEFOIL_SITES := [
 Vector2(3.03,-23.74),Vector2(2.81,-28.61),Vector2(-.99,-24.11),
 Vector2(-4.63,-22.51),Vector2(-8.93,-22.95),Vector2(-10.26,-29.64)
]
const GRASS_PINK_BANK := Vector2(.028,.158)
const GRASS_PINK_BEDS := [
 Vector3(1.68,-22.94,.85),Vector3(2.35,-24.69,.86),Vector3(-.21,-26.82,1.07),
 Vector3(1.56,-28.30,.94),Vector3(-4.03,-23.86,1.12),Vector3(-7.56,-23.98,1.18)
]
const TWIG_RUSH_BANK := Vector2(-.087,.108)
const TWIG_RUSH_BEDS := [
 Vector4(1.37,-23.35,.91,.56),Vector4(2.35,-24.54,.97,.57),
 Vector4(1.52,-28.13,.99,.66),Vector4(-.21,-26.16,.91,.58),
 Vector4(-3.80,-24.89,1.05,.73),Vector4(-4.79,-27.86,1.19,.74),
 Vector4(-8.68,-24.51,1.23,.76)
]
const SPIKERUSH_BANK := Vector2(-.074,.107)
const SPIKERUSH_BEDS := [
 Vector3(1.13,-22.94,.94),Vector3(2.25,-24.29,1.02),Vector3(-.40,-26.61,.99),
 Vector3(1.46,-28.03,1.05),Vector3(-3.55,-24.94,1.15),Vector3(-4.53,-27.94,1.14),
 Vector3(-8.67,-24.36,1.20)
]
const HORSETAIL_BANK := Vector2(.034,.218)
const HORSETAIL_BEDS := [
 Vector3(1.15,-22.51,1.10),Vector3(2.42,-24.22,.94),Vector3(-.45,-24.35,.91),
 Vector3(1.53,-27.83,1.04),Vector3(-3.67,-24.55,1.24),Vector3(-6.02,-23.92,1.13),
 Vector3(-9.01,-24.53,1.08)
]
const LIMESTONE_SHELVES := [
 Vector4(-.34,-28.90,.91,.53),Vector4(2.49,-26.08,.68,.94),
 Vector4(-3.62,-24.09,.86,-.31),Vector4(2.46,-27.81,.57,-.87)
]
const STONEWORT_BEDS := [
 Vector4(1.26,-24.12,.54,.52),Vector4(1.44,-25.57,.54,.73),
 Vector4(.78,-27.25,.47,.67),Vector4(-4.77,-25.83,1.02,.64),
 Vector4(-6.93,-27.34,1.14,.66),Vector4(-8.95,-25.66,.80,.62)
]
const MARL_CHIP_BEDS := [
 Vector2(2.27,-23.53),Vector2(2.48,-26.50),Vector2(-3.68,-24.22),
 Vector2(-4.93,-29.64),Vector2(-.17,-29.02),Vector2(1.05,-22.17)
]
const SHELL_BANK := Vector2(-.090,.039)
const SHELL_BEDS := [
 Vector3(1.05,-23.10,.70),Vector3(2.37,-24.24,.74),Vector3(-.25,-26.27,.74),
 Vector3(1.67,-28.18,.81),Vector3(-3.56,-24.96,.86),Vector3(-4.17,-27.88,.89),
 Vector3(-8.68,-24.29,.98)
]
const MOSS_BANK := Vector2(.005,.11)
const MOSS_COVER := Rect2(-11.0,-31.0,15.0,10.0)
const MOSS_BEDS := [
 Vector3(1.56,-22.67,.93),Vector3(2.51,-24.88,.80),Vector3(-.33,-26.64,.83),
 Vector3(1.60,-28.39,.86),Vector3(-3.94,-23.49,1.01),Vector3(-7.60,-23.65,1.14),
 Vector3(-9.44,-28.94,1.02),Vector3(-4.64,-29.23,1.16)
]
const CEDAR_BLOOM_BEDS := {
 Plants.RAMS_HEAD_SLIPPER:[
  Vector4(1.60,-31.80,.48,3),Vector4(-2.65,-32.23,.24,3),Vector4(-2.27,-35.09,.59,3)
 ]
}
const BLOOM_BEDS := {
 Plants.VIRGINIA_MOUNTAIN_MINT:[Vector4(2.65,-22.1,.74,4),Vector4(.35,-21.80,.78,3)],
 Plants.KALMS_LOBELIA:[
  Vector4(2.55,-22.25,1.16,6),Vector4(-.43,-24.7,1.03,5),
  Vector4(2.48,-26.75,1.04,6),Vector4(-.27,-29.35,1.04,4)
 ],
 Plants.SMALL_WHITE_SLIPPER:[
  Vector4(2.86,-23.45,.94,3),Vector4(-.63,-25.70,1.02,2)
 ],
 Plants.FEN_PARNASSIA:[
  Vector4(2.43,-23.82,.42,2),Vector4(.38,-23.55,1.05,4),
  Vector4(.07,-26.6,1.08,5),Vector4(2.24,-28.48,.88,4)
 ],
 Plants.SHOWY_SLIPPER:[
  Vector4(.8,-22.8,.96,3),Vector4(-2.55,-26.8,1.06,3),Vector4(-6.7,-29.7,1.17,3)
 ]
}

var terrain_at: Callable
var batch_at: Callable
var route_cover: Callable
var cedar_bark: Material
var canopy_material: Material
var floor_material: Material
var water_material: ShaderMaterial
var _surface_mask: Texture2D
var _seep_stone_materials: Array[ShaderMaterial] = []
var field_guide: FieldGuide
var turtlehead_leaves: Array[PackedVector3Array] = []
var mint_nectar := PackedVector3Array()

static func _outline(point: Vector2, center: Vector2, radii: Vector2) -> float:
 var offset := (point-center)/radii
 var phase := offset.angle()
 return offset.length()/(1.0+.072*sin(3.0*phase-.64)+.05*cos(5.0*phase+.53))

static func rill_axis(z: float) -> float:
 var t := smoothstep(SEEP.y,-27.05,z)
 var cedar_bend := 1.0-smoothstep(.08,1.24,absf(z+32.20))
 return lerpf(SEEP.x,MARL_CENTER.x,t)+.29*sin(t*TAU)+cedar_bend*1.02

static func rill_tangent(z: float) -> Vector2:
 return Vector2((rill_axis(z+.04)-rill_axis(z-.04))/.08,1.0).normalized()

static func _rill(point: Vector2) -> float:
 return Vector2((point.x-rill_axis(point.y))/RILL_WIDTH,(point.y+30.40)/3.85).length()

static func _basins(point: Vector2) -> Vector2:
 var marl := minf(_outline(point,MARL_CENTER,MARL_RADII),
  _outline(point,Vector2(-7.0,-26.4),Vector2(6.9,4.4)))
 var cedars := minf(_outline(point,CEDAR_CENTER,CEDAR_RADII),
  _outline(point,Vector2(-7.4,-36.4),Vector2(8.6,6.5)))
 return Vector2(marl,cedars)

static func _edge(point: Vector2, basins: Vector2) -> float:
 return minf(minf(basins.x,basins.y),_rill(point))

static func grade(z: float) -> float:
 return GRADE_SOURCE.y+GRADE_SLOPE*clampf(z-GRADE_SOURCE.x,0.0,GRADE_LENGTH)

static func habitat_contains(point: Vector2, id: StringName) -> bool:
 if not AREA.has_point(point):
  return false
 var basins := _basins(point)
 if _edge(point,basins)>1.16:
  return false
 return (MARL if basins.x<=basins.y else CEDARS)==id

static func wet_at(point: Vector2, terrain: Callable) -> bool:
 if not AREA.has_point(point) or _edge(point,_basins(point))>1.04:
  return false
 var foot: Transform3D = terrain.call(point)
 return foot.origin.y<grade(point.y)

static func seep_surface(point: Vector2, height: float, channel_x: float, tangent_z: float) -> Vector2:
 var along := point.y-RILL_START
 var across := (point.x-channel_x)*tangent_z
 var ribbon := smoothstep(-.74,.18,along)*(1.0-smoothstep(RILL_END-.51,RILL_END+.39,point.y))
 # Carbonate settles on the shoulders and on the fan where the current spreads.
 var inner_bank := .39+.084*sin(along*1.86)+.037*cos(along*4.73)
 var fringe := 1.0-smoothstep(.078,.34,absf(absf(across)-inner_bank))
 var patch := .64+.24*sin(along*3.39+across*9.2)+.10*cos(along*7.8-across*4.1)
 var source := 1.0-smoothstep(.24,1.0,((point-SEEP_LEDGE)/Vector2(1.09,.83)).length())
 var fan_center := Vector2(rill_axis(RILL_END+.22)+.15,RILL_END+.35)
 var fan := 1.0-smoothstep(.22,1.0,((point-fan_center)/Vector2(.89,.82)).length())
 var above := height-grade(point.y)
 var shallow := smoothstep(-.19,-.083,above)*(1.0-smoothstep(.031,.161,above))
 var lime := maxf(.74*source,maxf(ribbon*fringe*patch,fan*.76))*shallow
 var wetted := maxf(source*.85,maxf(ribbon*(1.0-smoothstep(.40,.76,absf(across))),fan))
 var damp := wetted*(1.0-smoothstep(.005,.101,above))
 return Vector2(lime,damp)

static func _trail_profile(point: Vector2) -> Vector2:
 var distance := INF
 var height := 0.0
 for i in range(1,TRAIL.size()):
  var first: Vector2 = TRAIL[i-1]
  var delta: Vector2 = TRAIL[i]-first
  var fraction := clampf((point-first).dot(delta)/delta.length_squared(),0.0,1.0)
  var gap := point.distance_squared_to(first+delta*fraction)
  if gap<distance:
   distance = gap
   height = lerpf(TRAIL_HEIGHTS[i-1],TRAIL_HEIGHTS[i],fraction)
 return Vector2(sqrt(distance),height)

static func trail_cover(point: Vector2) -> float:
 if not TRAIL_BOUNDS.has_point(point):
  return 0.0
 return 1.0-smoothstep(.18,.95,_trail_profile(point).x)

static func terrain_height(point: Vector2, base: float) -> float:
 var height := base
 if GRADING_BOUNDS.has_point(point):
  var basins := _basins(point)
  var edge := _edge(point,basins)
  # The western hill meets the fen across a broad slope. The east side is a
  # narrower divide between the fen and swamp, with a separate water grade.
  var west := 1.0-smoothstep(-6.0,-.5,point.x)
  var outer := lerpf(1.31,2.75,west)
  if edge<outer:
   var relief := .031*sin(point.x*2.6+point.y*1.4)+.024*cos(point.x*5.3-point.y*.9)
   var bed := grade(point.y)+lerpf(-.205,.51,smoothstep(.25,1.18,edge))+relief
   for mound: Vector4 in MOUNDS:
    var reach := point.distance_to(Vector2(mound.x,mound.y))/mound.z
    bed += mound.w*(1.0-smoothstep(.12,1.0,reach))
   var rim := minf(point.x-GRADING_BOUNDS.position.x,GRADING_BOUNDS.end.x-point.x)
   rim = minf(rim,minf(point.y-GRADING_BOUNDS.position.y,GRADING_BOUNDS.end.y-point.y))
   # Blend the two dry slopes where the basin outlines meet. Keep the
   # sharper separation between the seep and the pools below.
   var overlap := maxf(0.0,HILL_JOIN_WIDTH-absf(basins.x-basins.y))
   var join := west*smoothstep(1.10,1.42,edge)*overlap*overlap/(4.0*HILL_JOIN_WIDTH)
   var apron := 1.0-smoothstep(1.0,outer,edge-join)
   height = lerpf(height,bed,apron*smoothstep(0.0,lerpf(.82,3.0,west),rim))
  if point.y>RILL_START-.85 and point.y<RILL_END+.56:
   var along := smoothstep(RILL_START-.85,RILL_START,point.y)
   along *= 1.0-smoothstep(RILL_END,RILL_END+.56,point.y)
   var bank := absf(point.x-rill_axis(point.y))*rill_tangent(point.y).y
   # Cut a shallow thread through the low saddles while leaving the adjacent
   # root mounds intact. Broaden the banks where the bed spills into the pool.
   var width := .31+.052*sin(point.y*1.64)
   var rill_bed := grade(point.y)-.128+.013*sin(point.y*4.7)
   var edge_bed := rill_bed+.285*smoothstep(width,width+.48,bank)
   var blend := along*(1.0-smoothstep(width+.19,width+.56,bank))
   height = lerpf(height,minf(height,edge_bed),blend)
 if TRAIL_BOUNDS.has_point(point):
  var profile := _trail_profile(point)
  var reach := 1.0-smoothstep(.24,1.7,profile.x)
  height = lerpf(height,profile.y,reach*(1.0-smoothstep(-8.0,-6.98,point.y)))
 return height

static func soil_cover(point: Vector2) -> Vector2:
 if not AREA.has_point(point):
  return Vector2.ZERO
 var basins := _basins(point)
 var coverage := 1.0-smoothstep(.74,1.14,_edge(point,basins))
 var marl := 1.0-smoothstep(.58,1.12,minf(basins.x,_rill(point)))
 return Vector2(coverage,marl)

static func cedar_duff(point: Vector2, elevation: float) -> float:
 if not habitat_contains(point,CEDARS):
  return 0.0
 var moisture := smoothstep(-.068,.089,elevation-grade(point.y))
 var cover := 0.0
 for mound: Vector4 in MOUNDS:
  var offset := point-Vector2(mound.x,mound.y)
  if absf(offset.x)>mound.z*1.50 or absf(offset.y)>mound.z*1.50:
   continue
  cover = maxf(cover,1.0-smoothstep(.44,1.50,offset.length()/mound.z))
 return cover*moisture

func _ready() -> void:
 set_notify_transform(true)
 var marsh := Node3D.new()
 marsh.name = "MarlFen"
 add_child(marsh)
 var woods := Node3D.new()
 woods.name = "CedarSwamp"
 add_child(woods)
 _water()
 _limestone_seep()
 _seep_gravel()
 _seep_riffles()
 var limestone_chips := _marl_floor(marsh)
 _marl_shells(marsh,limestone_chips)
 _stonewort_beds(marsh)
 _starry_moss_beds(marsh)
 _cedars(woods)
 _cedar_litter(woods)
 _cedar_windfalls(woods)
 _cedar_pool_litter(woods)
 _plant_floor(marsh,woods)

func _notification(what: int) -> void:
 if what==NOTIFICATION_TRANSFORM_CHANGED:
  for stone in _seep_stone_materials:
   stone.set_shader_parameter("fen_surface_origin",global_position)

func _water() -> void:
 const DIVISIONS := Vector2i(26,110)
 var half := AREA.size*.5
 var center := AREA.get_center()
 var vertices := PackedVector3Array()
 var normals := PackedVector3Array()
 var indices := PackedInt32Array()
 for row in (DIVISIONS.y+1):
  for column in (DIVISIONS.x+1):
   var at := Vector2(column,row)/Vector2(DIVISIONS)*AREA.size-half
   vertices.append(Vector3(at.x,grade(center.y+at.y)+.002,at.y))
   normals.append(Vector3.UP)
   if row<DIVISIONS.y and column<DIVISIONS.x:
    var i := row*(DIVISIONS.x+1)+column
    var below := i+DIVISIONS.x+1
    indices.append_array(PackedInt32Array([i,i+1,below,i+1,below+1,below]))
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_INDEX] = indices
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var sheet := MeshInstance3D.new()
 sheet.name = "FenWater"
 sheet.mesh = mesh
 sheet.position = Vector3(center.x,0.0,center.y)
 sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 water_material = ShaderMaterial.new()
 water_material.shader = preload("res://shaders/water.gdshader")
 water_material.set_shader_parameter("pond_half_extent",half)
 water_material.set_shader_parameter("ripple_origin",center)
 var textures := _water_textures()
 _surface_mask = textures.surface
 water_material.set_shader_parameter("bed_depth",textures.depth)
 water_material.set_shader_parameter("fen_surface_mask",_surface_mask)
 if floor_material is ShaderMaterial:
  floor_material.set_shader_parameter("fen_surface_mask",_surface_mask)
 water_material.set_shader_parameter("depth_range",DEPTH_RANGE)
 water_material.set_shader_parameter("wave_scale",.61)
 water_material.set_shader_parameter("wind_strength",.19)
 water_material.set_shader_parameter("absorption_strength",.48)
 water_material.set_shader_parameter("surface_opacity_boost",.024)
 water_material.set_shader_parameter("shallow_color",Color(.38,.48,.44))
 water_material.set_shader_parameter("deep_color",Color(.18,.28,.25))
 water_material.set_shader_parameter("wetland_optics",true)
 water_material.set_shader_parameter("fen_flow",true)
 sheet.material_override = water_material
 add_child(sheet)

func _water_textures() -> Dictionary:
 const SIZE := Vector2i(164,248)
 var depth := Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
 # R/G hold the cedar basin and its damp soil. B/A hold carbonate and seep saturation.
 var surface := Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
 for row in SIZE.y:
  var z := AREA.position.y+(row+.5)/SIZE.y*AREA.size.y
  var axis := rill_axis(z)
  var heading := rill_tangent(z)
  for column in SIZE.x:
   var point := Vector2(AREA.position.x+(column+.5)/SIZE.x*AREA.size.x,z)
   var side := (point.x-axis)*heading.y/RILL_WIDTH
   var rill := _rill(point)
   var basins := _basins(point)
   var edge := minf(rill,minf(basins.x,basins.y))
   var metres := 0.0
   if edge<=1.12:
    var foot: Transform3D = terrain_at.call(point)
    var bank := grade(z)-foot.origin.y
    if edge<=1.04:
     metres = maxf(0.0,bank)
    # Map the wooded basin continuously across the seep. Store saturated
    # ground separately so the water tint can persist beyond a muddy margin.
    var wooded := smoothstep(-.10,.32,basins.x-basins.y)*(1.0-smoothstep(.83,1.12,basins.y))
    var damp := wooded*smoothstep(-.178,.019,bank)
    var deposit := seep_surface(point,foot.origin.y,axis,heading.y)
    surface.set_pixel(column,row,Color(wooded,damp,deposit.x,deposit.y))
   var seep := (1.0-smoothstep(.26,.92,rill))*smoothstep(.018,.085,metres)
   # Lateral position and heading extend across dry texels so sampling the
   # edge of a wet texel does not pull the current toward an unrelated angle.
   depth.set_pixel(column,row,Color(sqrt(clampf(metres/DEPTH_RANGE,0.0,1.0)),
    clampf(.5+.5*side,0.0,1.0),.5+.5*heading.x,seep))
 return {"depth":ImageTexture.create_from_image(depth),"surface":ImageTexture.create_from_image(surface)}

func _limestone_seep() -> void:
 var site := SEEP_LEDGE
 var foot: Transform3D = terrain_at.call(site)
 var ledge := MeshInstance3D.new()
 ledge.name = "LimestoneSeep"
 ledge.position = foot.origin-Vector3.UP*.17
 var origin := ledge.position
 var floor_at := func(point: Vector2) -> float:
  var contact: Transform3D = terrain_at.call(site+point)
  return contact.origin.y-origin.y
 ledge.mesh = Stone.ledge_mesh(Vector3(1.24,.40,.92),2.43,12,floor_at)
 var stone := Stone.material(2,.22,foot.origin.y,grade(site.y))
 stone.set_shader_parameter("base_tone",Color("#a6a69a"))
 stone.set_shader_parameter("bedded_outcrop",true)
 stone.set_shader_parameter("bedding_plane",Vector4(.018,1,.02,foot.origin.y))
 _seep_stone(stone)
 ledge.material_override = stone
 add_child(ledge)
 ledge.create_trimesh_collision()

func _seep_gravel() -> void:
 var skin := Stone.material(2,.04,-100.0,0.0,true)
 skin.set_shader_parameter("base_tone",Color("#afaa98"))
 skin.set_shader_parameter("creek_pebbles",true)
 _seep_stone(skin)
 var beds := Node3D.new()
 beds.name = "SeepGravel"
 add_child(beds)
 var meshes: Array[ArrayMesh] = [
  Stone.rock_mesh(2,8.63,2),Stone.rock_mesh(2,12.49,2)
 ]
 var bounds: Array[AABB] = [meshes[0].get_aabb(),meshes[1].get_aabb()]
 var layout := seep_gravel_placements(bounds)
 for index in meshes.size():
  meshes[index].surface_set_material(0,skin)
  var batch: MultiMeshInstance3D = batch_at.call(beds,StringName("Limestone_%02d"%index),
   meshes[index],layout[index].poses,&"",layout[index].wetness)
  if batch:
   batch.visibility_range_end = 15.0
   batch.visibility_range_end_margin = 2.0

func _seep_stone(stone: ShaderMaterial) -> void:
 stone.set_shader_parameter("fen_surface_mask",_surface_mask)
 stone.set_shader_parameter("fen_surface_region",Vector4(AREA.position.x,AREA.position.y,AREA.size.x,AREA.size.y))
 stone.set_shader_parameter("fen_water_profile",Vector4(GRADE_SOURCE.x,GRADE_SOURCE.y,GRADE_SLOPE,GRADE_LENGTH))
 stone.set_shader_parameter("fen_surface_origin",global_position)
 _seep_stone_materials.append(stone)

func _seep_riffles() -> void:
 var stones := Node3D.new()
 stones.name = "SeepRiffles"
 add_child(stones)
 var outlines := PackedVector4Array()
 var headings := PackedVector2Array()
 for index in SEEP_RIFFLES.size():
  var site: Vector4 = SEEP_RIFFLES[index]
  var direction := rill_tangent(site.x)
  var across := Vector2(direction.y,-direction.x)
  var point := Vector2(rill_axis(site.x)+site.y/direction.y,site.x)
  var bed: Transform3D = terrain_at.call(point)
  var water := grade(point.y)
  var stone := MeshInstance3D.new()
  stone.name = "RiffleCobble_%02d"%index
  stone.mesh = Stone.rock_mesh(2,27.38+index*5.17)
  var face := stone.mesh.get_aabb()
  var stone_height := water+site.w-bed.origin.y+.027
  var scale := Vector3(site.z,stone_height/face.size.y,site.z*(1.20-.11*sin(index*3.74)))
  var spin := Basis(Vector3.UP,-direction.angle()+PI*.5+.25*sin(index*2.41))
  var base := Vector3(point.x,water+site.w-face.end.y*scale.y,point.y)
  stone.transform = Transform3D(spin.scaled_local(scale),base)
  var skin := Stone.material(2,.035,bed.origin.y,water)
  skin.set_shader_parameter("base_tone",Color("#a6a595").lerp(Color("#bdb39b"),.48+.33*sin(index*1.93)))
  _seep_stone(skin)
  stone.material_override = skin
  stones.add_child(stone)
  stone.create_convex_collision()

  var edge := _riffle_waterline(stone.mesh.get_faces(),stone.transform,across,direction)
  if edge.has_area():
   var middle := edge.get_center()
   var anchor := across*middle.x+direction*middle.y
   outlines.append(Vector4(anchor.x,anchor.y,edge.size.x*.5,edge.size.y*.5))
   headings.append(direction)
 water_material.set_shader_parameter("seep_riffle_count",outlines.size())
 outlines.resize(SEEP_RIFFLES.size())
 headings.resize(SEEP_RIFFLES.size())
 water_material.set_shader_parameter("seep_riffle_edges",outlines)
 water_material.set_shader_parameter("seep_riffle_headings",headings)

static func _riffle_waterline(faces: PackedVector3Array, pose: Transform3D, across: Vector2,
 downstream: Vector2) -> Rect2:
 var low := Vector2(INF,INF)
 var high := Vector2(-INF,-INF)
 for face in range(0,faces.size(),3):
  for side in 3:
   var start := pose*faces[face+side]
   var end := pose*faces[face+(side+1)%3]
   var a := start.y-grade(start.z)-.002
   var b := end.y-grade(end.z)-.002
   if (a>0.0)==(b>0.0):
    continue
   var hit := start.lerp(end,a/(a-b))
   var point := Vector2(hit.x,hit.z)
   var projected := Vector2(point.dot(across),point.dot(downstream))
   low = low.min(projected)
   high = high.max(projected)
 return Rect2(low,high-low) if low.is_finite() else Rect2()

func seep_gravel_placements(bounds: Array[AABB]) -> Array[Dictionary]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 589313
 var groups: Array[Dictionary] = [
  {"poses":[],"wetness":PackedColorArray()},
  {"poses":[],"wetness":PackedColorArray()}
 ]
 for site in SEEP_GRAVEL.size():
  var bed: Vector4 = SEEP_GRAVEL[site]
  for chip in 54:
   var spread := Vector2.from_angle(rng.randf_range(0.0,TAU))*sqrt(rng.randf())
   var z := bed.x+spread.x*bed.z
   var point := Vector2(rill_axis(z)+bed.y+spread.y*bed.w,z)
   if _rill(point)>.94:
    continue
   var foot: Transform3D = terrain_at.call(point)
   var water := grade(z)
   var depth := water-foot.origin.y
   if depth<.045 or foot.basis.y.y<.90:
    continue
   var size := lerpf(.035,lerpf(.19,.092,float(site)/(SEEP_GRAVEL.size()-1)),
    pow(rng.randf(),1.45))
   var angle := atan2(rill_tangent(z).x,rill_tangent(z).y)+rng.randf_range(-1.4,1.4)
   var shape := Vector3(size*rng.randf_range(.75,1.10),size*rng.randf_range(.38,.60),size*1.23)
   var basis := (foot.basis*Basis(Vector3.UP,angle)).scaled_local(shape)
   var origin := foot.origin-Vector3.UP*(size*.088)
   var pose := Transform3D(basis,origin)
   var variant := rng.randi_range(0,bounds.size()-1)
   var rock: AABB = pose*bounds[variant]
   # Even the downstream edge stays below the sloping water surface.
   if rock.end.y>grade(rock.end.z)-.008:
    continue
   groups[variant].poses.append(pose)
   groups[variant].wetness.append(Color(water-origin.y,rng.randf_range(.79,1.12),0,0))
 return groups

func _marl_floor(marl: Node3D) -> Array[AABB]:
 var random := RandomNumberGenerator.new()
 random.seed = 400741
 for index in LIMESTONE_SHELVES.size():
  var site: Vector4 = LIMESTONE_SHELVES[index]
  var point := Vector2(site.x,site.y)
  var foot: Transform3D = terrain_at.call(point)
  var ledge := MeshInstance3D.new()
  ledge.name = "LimestoneShelf_%02d"%index
  ledge.position = foot.origin-Vector3.UP*.038
  ledge.rotation.y = site.w
  var origin := ledge.position
  var turn := ledge.basis
  var contact_at := func(local: Vector2) -> float:
   var offset := turn*Vector3(local.x,0,local.y)
   var contact: Transform3D = terrain_at.call(point+Vector2(offset.x,offset.z))
   return contact.origin.y-origin.y
  ledge.mesh = Stone.ledge_mesh(Vector3(site.z,.15+site.z*.072,site.z*.52),1.43+index*2.38,9,contact_at,false)
  var stone := Stone.material(2,.10,foot.origin.y,grade(point.y))
  stone.set_shader_parameter("base_tone",Color("#aca999").lerp(Color("#c0bbae"),random.randf()))
  stone.set_shader_parameter("bedded_outcrop",true)
  stone.set_shader_parameter("bedding_plane",Vector4(.027,1,.015,origin.y))
  _seep_stone(stone)
  ledge.material_override = stone
  marl.add_child(ledge)
  ledge.create_trimesh_collision()

 var chips: Array[Transform3D] = []
 var colors := PackedColorArray()
 for center: Vector2 in MARL_CHIP_BEDS:
  var phase := random.randf_range(-PI,PI)
  for attempt in 54:
   var spray := Vector2.from_angle(random.randf_range(-PI,PI))*sqrt(random.randf())
   var point := center+(spray*Vector2(.73,.31)).rotated(phase)
   if not habitat_contains(point,MARL) or float(route_cover.call(point))>.10:
    continue
   var soil: Transform3D = terrain_at.call(point)
   var above := soil.origin.y-grade(point.y)
   if above<-.052 or above>.24 or soil.basis.y.y<.84:
    continue
   var size := random.randf_range(.028,.098)
   var plan := Vector3(size,size*random.randf_range(.27,.58),size*random.randf_range(.54,.86))
   var spin := Basis(Vector3.UP,random.randf_range(-PI,PI))
   chips.append(Transform3D((soil.basis*spin).scaled_local(plan),soil.origin+soil.basis.y*.005))
   colors.append(Color(.38,.34,.26).lerp(Color(.62,.59,.49),random.randf_range(.08,.89)))
 if chips.is_empty():
  return []
 var grain := Stone.rock_mesh(2,3.72,1)
 var skin := Stone.material(2,.04,-100.0,-1.12,true)
 grain.surface_set_material(0,skin)
 var gravel: MultiMeshInstance3D = batch_at.call(marl,&"MarlLimestoneChips",grain,chips,&"",
  PackedColorArray(),colors)
 gravel.visibility_range_end = 18.0
 gravel.visibility_range_end_margin = 2.0
 var chip_bounds: Array[AABB] = []
 for pose in chips:
  chip_bounds.append((pose*grain.get_aabb()).grow(.015))
 return chip_bounds

func _marl_shells(marl: Node3D, chip_bounds: Array[AABB]) -> void:
 var skin := StandardMaterial3D.new()
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.roughness = .70
 skin.albedo_color = Color(.87,.84,.79)
 var shells: Array[ArrayMesh] = []
 var vertices: Array[PackedVector3Array] = []
 for kind in Ramshorn.KINDS:
  var shell := Ramshorn.mesh(kind,skin)
  shells.append(shell)
  vertices.append(shell.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
 var rng := RandomNumberGenerator.new()
 rng.seed = 302781
 var placed: Array[Vector2] = []
 for index in SHELL_BEDS.size():
  var site: Vector3 = SHELL_BEDS[index]
  var groups: Array[Array] = [[],[],[]]
  var tints: Array[PackedColorArray] = [PackedColorArray(),PackedColorArray(),PackedColorArray()]
  var counts := Vector2i.ZERO
  var center := Vector2(site.x,site.y)
  var pivot: Transform3D = terrain_at.call(center)
  var bearing := Vector2(pivot.basis.y.z,-pivot.basis.y.x).angle()
  var phase := rng.randf_range(0.0,TAU)
  for attempt in 140:
   var spread := Vector2.from_angle(phase+attempt*2.399963)*sqrt(float(attempt)/139.0)
   var point := center+(spread*Vector2(site.z,site.z*.61)).rotated(bearing)
   if not habitat_contains(point,MARL) or _edge(point,_basins(point))>1.03 or float(route_cover.call(point))>.09:
    continue
   var bed: Transform3D = terrain_at.call(point)
   var bank := bed.origin.y-grade(point.y)
   if bank<SHELL_BANK.x or bank>SHELL_BANK.y or bed.basis.y.y<.91:
    continue
   var zone := 0 if bank<0.0 else 1
   if counts[zone]>=(12 if zone==0 else 9):
    continue
   if LIMESTONE_SHELVES.any(func(shelf: Vector4) -> bool:
    return point.distance_squared_to(Vector2(shelf.x,shelf.y))<shelf.z*shelf.z):
    continue
   if chip_bounds.any(func(rock: AABB) -> bool: return rock.has_point(bed.origin)):
    continue
   if placed.any(func(other: Vector2) -> bool: return other.distance_squared_to(point)<.032*.032):
    continue
   var age := rng.randf()
   var kind := Ramshorn.WHOLE if age<.35 else (Ramshorn.CHIPPED if age<.68 else Ramshorn.FRAGMENT)
   var size := rng.randf_range(.011,.027)
   var roll := rng.randf_range(-.56,.56)
   if rng.randf()<.30:
    roll += PI
   var attitude := Basis(Vector3.UP,rng.randf_range(0.0,TAU))*Basis(Vector3.FORWARD,roll)
   var local := attitude.scaled(Vector3.ONE*size)
   var shell_center := shells[kind].get_aabb().get_center()
   var horizontal := Vector3(shell_center.x,0,shell_center.z)
   var lowest := INF
   for vertex in vertices[kind]:
    lowest = minf(lowest,(local*(vertex-horizontal)).y)
   var embed := size*rng.randf_range(.073,.121)
   var basis := bed.basis*local
   var origin := bed.origin+bed.basis.y*(-lowest-embed)-basis*horizontal
   groups[kind].append(Transform3D(basis,origin))
   var tint := Color("#ceb594").lerp(Color("#feecd0"),age)
   if kind==Ramshorn.WHOLE and bank<0.0:
    tint = tint.lerp(Color("#a4a28a"),rng.randf_range(.21,.57))
   var colors := tints[kind]
   colors.append(tint)
   tints[kind] = colors
   if field_guide and kind!=Ramshorn.FRAGMENT:
    field_guide.add_animal_trace(Ramshorn.SPECIES,bed.origin,size*.40,size*.46)
   placed.append(point)
   counts[zone] += 1
   if counts.x==12 and counts.y==9:
    break
  # Small groups cull by their own bank as the frog moves around the fen.
  for kind in Ramshorn.KINDS:
   var label := StringName("MarlRamshornShells_%02d_%02d"%[index,kind])
   var batch: MultiMeshInstance3D = batch_at.call(marl,label,shells[kind],groups[kind],&"",
    PackedColorArray(),tints[kind])
   if batch:
    batch.visibility_range_end = 5.0
    batch.visibility_range_end_margin = .7
    batch.set_meta("terrain_placements",groups[kind])

func _stonewort_beds(marl: Node3D) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 811803
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.roughness = .86
 var clumps: Array[ArrayMesh] = []
 var groups: Array[Array] = []
 for variant in Stonewort.MORPHS:
  clumps.append(Stonewort.clump(variant,skin))
  groups.append([])
 for site: Vector4 in STONEWORT_BEDS:
  var center := Vector2(site.x,site.y)
  var footprint := Vector2(site.z,site.w)
  var planted := PackedVector2Array()
  for attempt in 130:
   var offset := Vector2.from_angle(rng.randf_range(0.0,TAU))*sqrt(rng.randf())
   var point := center+offset*footprint
   if not habitat_contains(point,MARL) or float(route_cover.call(point))>.12:
    continue
   var spaced := true
   for neighbor in planted:
    if point.distance_squared_to(neighbor)<.0144:
     spaced = false
     break
   if not spaced:
    continue
   var foot: Transform3D = terrain_at.call(point)
   var bed := foot.origin.y
   if foot.basis.y.y<.89:
    continue
   var variant := rng.randi_range(0,Stonewort.MORPHS-1)
   var bounds := clumps[variant].get_aabb()
   # The lower waterline at the downstream edge sets the height limit.
   var reach := maxf(bounds.size.x,bounds.size.z)*.65
   var available := grade(point.y+reach)-bed-Stonewort.MIN_CLEARANCE
   var scale := minf(rng.randf_range(.64,1.12),available/bounds.end.y)
   if scale<.48:
    continue
   var turn := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale)
   groups[variant].append(Transform3D(turn,foot.origin))
   planted.append(point)
   if planted.size()==25:
    break
 for variant in groups.size():
  if groups[variant].is_empty():
   continue
  var label := Stonewort.SPECIES if variant==0 else StringName("Stonewort_%02d"%variant)
  var patch: MultiMeshInstance3D = batch_at.call(marl,label,clumps[variant],groups[variant],Stonewort.SPECIES)
  patch.visibility_range_end = 15.0
  patch.visibility_range_end_margin = 2.0

func _starry_moss_beds(marl: Node3D) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 794119
 var patches := FastNoiseLite.new()
 patches.seed = 88431
 patches.frequency = 3.8
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .78
 var mats: Array[ArrayMesh] = []
 for variant in StarryMoss.VARIANTS:
  mats.append(StarryMoss.mat(variant,skin))
 var carpet: Image
 if floor_material is ShaderMaterial:
  carpet = Image.create_empty(1024,704,false,Image.FORMAT_R8)
 const SPACING := .101
 for index in MOSS_BEDS.size():
  var site: Vector3 = MOSS_BEDS[index]
  var center := Vector2(site.x,site.y)
  var steps := ceili(site.z/SPACING)
  var groups: Array[Array] = []
  for variant in StarryMoss.VARIANTS:
   groups.append([])
  for row in range(-steps,steps+1):
   for col in range(-steps,steps+1):
    var offset := (Vector2(col,row)+Vector2(rng.randf(),rng.randf())*.56)*SPACING
    var point := center+offset
    var margin := 1.0-offset.length()/site.z
    if margin<=0.0 or patches.get_noise_2dv(point)<.32-.74*margin:
     continue
    if not habitat_contains(point,MARL) or float(route_cover.call(point))>.10:
     continue
    var foot: Transform3D = terrain_at.call(point)
    var above := foot.origin.y-grade(point.y)
    if above<MOSS_BANK.x or above>MOSS_BANK.y or foot.basis.y.y<.89:
     continue
    var turn := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
    var size := Vector3.ONE*rng.randf_range(.85,1.19)
    var variant := rng.randi_range(0,groups.size()-1)
    var basis := (foot.basis*turn).scaled_local(size)
    groups[variant].append(Transform3D(basis,foot.origin))
    if carpet:
     _stamp_moss_cover(carpet,point,.108*size.x)
  for variant in groups.size():
   if groups[variant].is_empty():
    continue
   var label := StringName("%s_%02d_%02d" % [StarryMoss.SPECIES,index,variant])
   var patch: MultiMeshInstance3D = batch_at.call(marl,label,mats[variant],
    groups[variant],StarryMoss.SPECIES)
   patch.visibility_range_end = 9.0
   patch.visibility_range_end_margin = 1.0
 if carpet:
  carpet.generate_mipmaps()
  floor_material.set_shader_parameter("fen_moss_cover",ImageTexture.create_from_image(carpet))
  var bounds := MOSS_COVER
  floor_material.set_shader_parameter("fen_moss_region",
   Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y))

func _stamp_moss_cover(image: Image, point: Vector2, radius: float) -> void:
 var dimensions := image.get_size()
 var metres := MOSS_COVER.size/Vector2(dimensions)
 var center := (point-MOSS_COVER.position)/metres-Vector2.ONE*.5
 var reach := Vector2.ONE*radius/metres
 var first := Vector2i((center-reach).floor()).max(Vector2i.ZERO)
 var last := Vector2i((center+reach).ceil()).min(dimensions-Vector2i.ONE)
 for row in range(first.y,last.y+1):
  for column in range(first.x,last.x+1):
   var radial := ((Vector2(column,row)-center)/reach).length_squared()
   var amount := .84*(1.0-smoothstep(.08,1.0,radial))
   if amount>0.0:
    var prior := image.get_pixel(column,row).r
    image.set_pixel(column,row,Color(lerpf(prior,1.0,amount),0,0))

func _cedars(woods: Node3D) -> void:
 var seed := RandomNumberGenerator.new()
 seed.seed = 84592
 var poses: Array[Transform3D] = []
 var roots := Forms.start()
 var soil := func(x: float,z: float) -> float:
  var support: Transform3D = terrain_at.call(Vector2(x,z))
  return support.origin.y
 for mound: Vector4 in MOUNDS:
  var support: Transform3D = terrain_at.call(Vector2(mound.x,mound.y))
  var scale := seed.randf_range(.51,.72)
  var at := support.origin-Vector3.UP*.057
  var axes := Vector3(scale*.88,scale,scale)
  var turn := Basis(Vector3.UP,seed.randf_range(0.0,TAU))
  poses.append(Transform3D(turn.scaled_local(axes),at))
  var radius: float = Trees.TRUNK_RADII[Trees.CEDAR]*scale
  Forms.roots(roots,at,radius,Trees.ROOT_COUNTS[Trees.CEDAR],seed.randi(),soil,
   Color(.66,.59,.43),Trees.ROOT_PROFILES[Trees.CEDAR])
  var trunk := StaticBody3D.new()
  trunk.name = "CedarTrunk_%02d"%poses.size()
  trunk.position = at
  var cylinder := CylinderShape3D.new()
  cylinder.radius = radius*.86
  cylinder.height = 3.5*scale
  var shape := CollisionShape3D.new()
  shape.shape = cylinder
  shape.position.y = cylinder.height*.5
  trunk.add_child(shape)
  woods.add_child(trunk)
 var mesh := Trees.prototype(Trees.CEDAR,cedar_bark,canopy_material,true)
 var stand: MultiMeshInstance3D = batch_at.call(woods,Trees.CEDAR,mesh,poses,Trees.CEDAR)
 stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 var roots_node := MeshInstance3D.new()
 roots_node.name = "CedarRoots"
 roots_node.mesh = Forms.finish(roots,null,true)
 roots_node.material_override = cedar_bark
 woods.add_child(roots_node)

func _cedar_litter(woods: Node3D) -> void:
 var group := Node3D.new()
 group.name = "CedarLitter"
 woods.add_child(group)
 var skin := StandardMaterial3D.new()
 skin.albedo_color = Color(.65,.61,.56)
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .93
 var meshes: Array[ArrayMesh] = []
 for variant in CedarLitter.VARIANTS:
  meshes.append(CedarLitter.mesh(variant,skin))
 var placements := cedar_litter_placements()
 for mound in placements.size():
  for variant in CedarLitter.VARIANTS:
   var label := StringName("%s_%02d_%d"%[CedarLitter.LABELS[variant],mound,variant])
   var patch: MultiMeshInstance3D = batch_at.call(group,label,meshes[variant],placements[mound][variant])
   if patch:
    patch.visibility_range_end = 8.0 if variant<CedarLitter.BARK else 5.5
    patch.visibility_range_end_margin = 1.0

func cedar_litter_placements() -> Array[Array]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 682831
 var stands: Array[Array] = []
 for mound: Vector4 in MOUNDS:
  var groups: Array[Array] = []
  for variant in CedarLitter.VARIANTS:
   groups.append([])
  var center := Vector2(mound.x,mound.y)
  for _sample in 58:
   var heading := Vector2.from_angle(rng.randf_range(0.0,TAU))
   var distance := sqrt(rng.randf_range(.076,1.0))*mound.z*1.34
   var point := center+heading*distance
   if not habitat_contains(point,CEDARS) or float(route_cover.call(point))>.08:
    continue
   var foot: Transform3D = terrain_at.call(point)
   var above := foot.origin.y-grade(point.y)
   if above<CEDAR_LITTER_BANK.x or above>CEDAR_LITTER_BANK.y or foot.basis.y.y<.79:
    continue
   var kind := rng.randf()
   var variant := rng.randi_range(0,CedarLitter.BARK-1)
   if kind>.64:
    variant = CedarLitter.CONE if kind>.85 else CedarLitter.BARK
   var spin := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
   if variant==CedarLitter.CONE:
    spin *= Basis(Vector3.RIGHT,rng.randf_range(.92,1.36))
   var size := rng.randf_range(.76,1.28)
   var frame := (foot.basis*spin).scaled_local(Vector3(size,size*.79,size))
   groups[variant].append(Transform3D(frame,foot.origin+foot.basis.y*.005))
  stands.append(groups)
 return stands

func _cedar_windfalls(woods: Node3D) -> void:
 var group := Node3D.new()
 group.name = "CedarWindfalls"
 woods.add_child(group)
 var bark := cedar_bark
 if cedar_bark is ShaderMaterial:
  var log_bark := cedar_bark.duplicate() as ShaderMaterial
  log_bark.set_shader_parameter("tube_uv",false)
  bark = log_bark
 for site: Dictionary in CEDAR_WINDFALLS:
  var foot: Transform3D = terrain_at.call(site.start)
  var tip: Transform3D = terrain_at.call(site.end)
  var radii: Vector2 = site.radii
  var base := foot.origin+Vector3.UP*radii.x*.69
  var end := tip.origin+Vector3.UP*radii.y*.70
  var profile := Vector4(base.distance_to(end),radii.x,radii.y,site.decay)
  var log := Deadwood.add_piece(group,site.label,base,end,profile,site.seed,.41,bark,0)
  _stain_cedar_wood(log)
  log.create_trimesh_collision()
  if site.label=="NurseCedar":
   _nurse_cedar_growth(group,log,profile,site.seed)
  else:
   _broken_cedar_limbs(group,log,profile,site.seed)

func _stain_cedar_wood(wood: MeshInstance3D) -> void:
 if wood.material_override is ShaderMaterial:
  var origin := global_position
  wood.set_instance_shader_parameter("graded_waterline",
   Vector4(origin.y+GRADE_SOURCE.y,origin.z+GRADE_SOURCE.x,GRADE_SLOPE,GRADE_LENGTH))

func _broken_cedar_limbs(group: Node3D, log: MeshInstance3D, profile: Vector4, seed: int) -> void:
 var forward := log.basis.y
 var side := Vector3.UP.cross(forward).normalized()
 var up := log.basis.inverse()*Vector3.UP
 var top := atan2(up.x,up.z)
 var limbs := [Vector3(.34,.78,.49),Vector3(.57,-.58,.33)]
 for index in limbs.size():
  var mark: Vector3 = limbs[index]
  var joint := log.transform*Deadwood.bark_contact(profile,seed,mark.x,top+mark.y)
  var at := joint.origin-joint.basis.y*.022
  var heading := (forward*.58+side*signf(mark.y)*.67+Vector3.UP*.37).normalized()
  var end := at+heading*mark.z
  var limb := Vector4(mark.z,.036,.015,.59)
  var branch := Deadwood.add_piece(group,"CedarBrokenLimb_%02d"%index,at,end,limb,seed+roundi(mark.x*500),
   .10,log.material_override,0)
  _stain_cedar_wood(branch)
  branch.create_trimesh_collision()

func _nurse_cedar_growth(group: Node3D, log: MeshInstance3D, profile: Vector4, seed: int) -> void:
 var up := log.basis.inverse()*Vector3.UP
 var top := atan2(up.x,up.z)
 _nurse_log_moss(log,profile,seed,top)
 var young: Array[Transform3D] = []
 var roots := Forms.start()
 for mark: Vector3 in CEDAR_SEEDLING_SITES:
  var angle := top+mark.y
  var seat := Deadwood.bark_contact(profile,seed,mark.x,angle)
  var planted := log.transform*seat.origin
  var twist := Basis(Vector3.UP,mark.x*TAU).scaled_local(Vector3.ONE*mark.z)
  young.append(Transform3D(twist,planted+Vector3.UP*.004))
  for flank: float in [-1.0,1.0]:
   var joint := Deadwood.bark_contact(profile,seed,mark.x+flank*.014,angle+flank*.22)
   var end := Deadwood.bark_contact(profile,seed,mark.x+flank*.034,angle+flank*.38)
   Forms.tube(roots,[seat.origin+up*.005,joint.origin+joint.basis.y*.003,end.origin],
    [.0027,.0012,.00057],Color("#76593c"),5)
 var root_mesh := MeshInstance3D.new()
 root_mesh.name = "NurseCedarRoots"
 root_mesh.mesh = Forms.finish(roots)
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 root_mesh.material_override = skin
 log.add_child(root_mesh)
 var seedlings: MultiMeshInstance3D = batch_at.call(group,&"NurseCedarSeedlings",CedarSeedling.mesh(),
  young,Trees.CEDAR)
 seedlings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _nurse_log_moss(log: MeshInstance3D, profile: Vector4, seed: int, bearing: float) -> void:
 var moss := Node3D.new()
 moss.name = "NurseLogMoss"
 log.add_child(moss)
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.albedo_color = Color(.78,.78,.69)
 skin.roughness = .92
 var random := RandomNumberGenerator.new()
 random.seed = seed+15311
 var variants: Array[Array] = [[],[]]
 for patch in 27:
  var along := .090+.024*patch
  var angle := bearing+random.randf_range(-.83,.86)
  var seat := Deadwood.bark_contact(profile,seed,along,angle)
  var world_seat := log.transform*seat.origin
  if world_seat.y<grade(world_seat.z)+.035:
   continue
  var bed: Transform3D = terrain_at.call(Vector2(world_seat.x,world_seat.z))
  if world_seat.y<bed.origin.y+.019:
   continue
  var turn := Basis(Vector3.UP,random.randf_range(0.0,TAU))
  turn = turn.scaled_local(Vector3.ONE*random.randf_range(.59,.95))
  variants[patch%2].append(seat*Transform3D(turn,Vector3.DOWN*.003))
 for index in variants.size():
  var batch: MultiMeshInstance3D = batch_at.call(moss,StringName("MossSprigs_%02d"%index),
   FernMoss.mat(index,skin),variants[index])
  if batch:
   batch.visibility_range_end = 10.0
   batch.visibility_range_end_margin = 1.0

func _under_cedar_windfall(pose: Transform3D) -> bool:
 var point := Vector2(pose.origin.x,pose.origin.z)
 for site: Dictionary in CEDAR_WINDFALLS:
  var near := Geometry2D.get_closest_point_to_segment(point,site.start,site.end)
  if near.distance_squared_to(point)<pow(float(site.radii.x)+.065,2.0):
   return true
 return false

func _cedar_pool_litter(woods: Node3D) -> void:
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.albedo_color = Color(.54,.45,.37)
 skin.roughness = .81
 var models: Array[ArrayMesh] = [CedarLitter.mesh(1,skin),CedarLitter.mesh(CedarLitter.BARK,skin)]
 var bounds: Array[AABB] = [models[0].get_aabb(),models[1].get_aabb()]
 var debris := cedar_pool_litter_placements(bounds)
 var group := Node3D.new()
 group.name = "SunkenCedarLitter"
 woods.add_child(group)
 for index in models.size():
  var label := &"WaterloggedSprays" if index==0 else &"WaterloggedBark"
  var batch: MultiMeshInstance3D = batch_at.call(group,label,models[index],debris[index])
  if batch:
   batch.visibility_range_end = 11.0
   batch.visibility_range_end_margin = 1.5

func cedar_pool_litter_placements(bounds: Array[AABB]) -> Array[Array]:
 var random := RandomNumberGenerator.new()
 random.seed = 674111
 var pieces: Array[Array] = [[],[]]
 for mound: Vector4 in MOUNDS:
  var center := Vector2(mound.x,mound.y)
  var count := 0
  for attempt in 65:
   var heading := Vector2.from_angle(random.randf_range(0.0,TAU))
   var point := center+heading*mound.z*random.randf_range(.68,1.57)
   if not habitat_contains(point,CEDARS) or _rill(point)<.85:
    continue
   var foot: Transform3D = terrain_at.call(point)
   var depth := grade(point.y)-foot.origin.y
   if depth<CEDAR_SUNKEN_DEPTH.x or depth>CEDAR_SUNKEN_DEPTH.y or foot.basis.y.y<.87:
    continue
   if _under_cedar_windfall(foot):
    continue
   var variant := count%2
   var turn := Basis(Vector3.UP,random.randf_range(0.0,TAU))
   var scale := Vector3.ONE*random.randf_range(.66,1.11)
   var pose := Transform3D((foot.basis*turn).scaled_local(scale),foot.origin+foot.basis.y*.003)
   var box := pose*bounds[variant]
   if box.end.y>grade(box.end.z)-.011:
    continue
   pieces[variant].append(pose)
   count += 1
   if count==7:
    break
 return pieces

func _plant_floor(marl: Node3D, woods: Node3D) -> void:
 var seed := RandomNumberGenerator.new()
 seed.seed = 52971
 var groups := [{Plants.CRAWES_SEDGE:[],Plants.SEDGE:[],Plants.WHITE_TURTLEHEAD:[]},{Plants.SENSITIVE_FERN:[]}]
 for attempt in 1150:
  var point := AREA.position+Vector2(seed.randf(),seed.randf())*AREA.size
  var basins := _basins(point)
  var in_fen := basins.x<=basins.y
  var habitat := MARL if in_fen else CEDARS
  if not habitat_contains(point,habitat):
   continue
  var bed: Transform3D = terrain_at.call(point)
  var bank := bed.origin.y-grade(point.y)
  var minimum_bank := -.038 if in_fen else float(Plants.UNDERSTORY_HABITAT[Plants.SENSITIVE_FERN].y)
  if bank<minimum_bank or bank>.28 or bed.basis.y.y<.82:
   continue
  var species := Plants.SENSITIVE_FERN
  if in_fen:
   species = Plants.SEDGE if bank<.024 and point.y<-26.2 else Plants.CRAWES_SEDGE
  if in_fen and bank>.065 and point.x>1.60 and seed.randf()<.68:
   species = Plants.WHITE_TURTLEHEAD
  var stand: Array = groups[0 if in_fen else 1][species]
  if stand.any(func(pose: Transform3D) -> bool: return pose.origin.distance_squared_to(bed.origin)<.30*.30):
   continue
  var size := seed.randf_range(.35,.63) if species==Plants.SEDGE else seed.randf_range(.55,.84)
  if species==Plants.CRAWES_SEDGE:
   size *= 1.34
  stand.append(Plants.planting_pose(bed,seed.randf_range(0.0,TAU),size,.012))
 _plant_bloom_beds(groups[0])
 _plant_bloom_beds(groups[1],CEDARS)
 _cinquefoil(marl,groups[0])
 var orchids := _grass_pink(marl,groups[0])
 var twig_rush := _twig_rush(marl,groups[0],orchids)
 var spikerush := _spikerush(marl,groups[0],orchids,twig_rush)
 _variegated_horsetail(marl,groups[0],orchids+twig_rush+spikerush)
 var goldthread := _goldthread(woods,groups[1])
 _dwarf_raspberry(woods,groups[1],goldthread)
 var leaves := Plants.material()
 for i in groups.size():
  var group: Node3D = marl if i==0 else woods
  for species: StringName in groups[i]:
   var poses: Array = groups[i][species]
   if species==Plants.SENSITIVE_FERN:
    poses = poses.filter(func(pose: Transform3D) -> bool: return not _under_cedar_windfall(pose))
   for batch in Plants.planting_batches(species,poses,leaves):
    batch_at.call(group,batch.label,batch.mesh,batch.poses,species)
    var host: PackedVector3Array = batch.mesh.get_meta("host_leaf",PackedVector3Array())
    var nectar: PackedVector3Array = batch.mesh.get_meta("nectar",PackedVector3Array())
    for pose: Transform3D in batch.poses:
     if not host.is_empty():
      turtlehead_leaves.append(PackedVector3Array([pose*host[0],pose*host[1],pose*host[2]]))
     for head in nectar:
      mint_nectar.append(pose*head)

func _goldthread(woods: Node3D, floor_plants: Dictionary) -> Array[Vector2]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 970431
 var existing: Array[Vector2] = []
 for species: StringName in floor_plants:
  for pose: Transform3D in floor_plants[species]:
   existing.append(Vector2(pose.origin.x,pose.origin.z))
 var colonies: Array[Array] = [[],[],[]]
 var planted: Array[Vector2] = []
 for mound: Vector4 in MOUNDS:
  var center := Vector2(mound.x,mound.y)
  var phase := rng.randf_range(0.0,TAU)
  var count := 0
  for sample in 80:
   var heading := Vector2.from_angle(phase+sample*2.399963)
   var reach := lerpf(.40,1.34,sqrt(float(sample)/79.0))
   var point := center+heading*mound.z*reach
   if not habitat_contains(point,CEDARS) or float(route_cover.call(point))>.08:
    continue
   var support: Transform3D = terrain_at.call(point)
   var elevation := support.origin.y
   var above := elevation-grade(point.y)
   if above<GOLDTHREAD_BANK.x or above>GOLDTHREAD_BANK.y or support.basis.y.y<.86:
    continue
   if cedar_duff(point,elevation)<.19 or _under_cedar_windfall(support):
    continue
   if existing.any(func(p: Vector2) -> bool: return point.distance_squared_to(p)<.20*.20):
    continue
   if planted.any(func(p: Vector2) -> bool: return point.distance_squared_to(p)<GOLDTHREAD_SPACING*GOLDTHREAD_SPACING):
    continue
   var maturity := rng.randf()
   var stage := Goldthread.FOLIAGE
   if maturity>.70:
    stage = Goldthread.FRUIT
   elif maturity>.31:
    stage = Goldthread.FLOWER
   colonies[stage].append(Plants.planting_pose(support,rng.randf_range(0.0,TAU),rng.randf_range(.88,1.15),.005))
   planted.append(point)
   count += 1
   if count==9:
    break
 var skin := StandardMaterial3D.new()
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.albedo_color = Color(.80,.86,.79)
 skin.roughness = .59
 for stage in Goldthread.FORMS:
  var label := StringName("%s_%02d"%[Goldthread.SPECIES,stage])
  var batch: MultiMeshInstance3D = batch_at.call(woods,label,Goldthread.colony(stage,skin),
   colonies[stage],Goldthread.SPECIES)
  if batch:
   batch.visibility_range_end = 13.0
   batch.visibility_range_end_margin = 1.5
 return planted

func _dwarf_raspberry(woods: Node3D, floor_plants: Dictionary, goldthread: Array[Vector2]) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 706231
 var occupied := goldthread.duplicate()
 for species: StringName in floor_plants:
  for pose: Transform3D in floor_plants[species]:
   occupied.append(Vector2(pose.origin.x,pose.origin.z))
 var shoots: Array[Array] = [[],[],[]]
 var paths: Array[PackedVector3Array] = []
 var centers: Array[Vector2] = []
 var runners := Forms.start()
 for mound: Vector4 in MOUNDS:
  var accepted := 0
  for attempt in 76:
   var heading := rng.randf_range(0.0,TAU)
   var radius := mound.z*rng.randf_range(.60,1.21)
   var center := Vector2(mound.x,mound.y)+Vector2.from_angle(heading)*radius
   if centers.any(func(other: Vector2) -> bool: return center.distance_squared_to(other)<.43*.43):
    continue
   var path := _raspberry_runner(mound,heading,radius,rng.randf_range(-.13,.13))
   if path.is_empty():
    continue
   var nodes: Array[int] = []
   for node: int in [2,8,14]:
    var point := Vector2(path[node].x,path[node].z)
    if not occupied.any(func(other: Vector2) -> bool: return point.distance_squared_to(other)<.115*.115):
     nodes.append(node)
   if nodes.size()<2:
    continue
   DwarfRaspberry.runner(runners,path)
   paths.append(path)
   centers.append(center)
   for node in nodes:
    var tangent := path[node+1]-path[node-1]
    var yaw := -atan2(tangent.z,tangent.x)+rng.randf_range(-1.2,1.2)
    var size := rng.randf_range(.81,1.12)
    var axes := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size)
    var stage := DwarfRaspberry.Stage.FOLIAGE
    if node==nodes[0] and paths.size()%5!=0:
     stage = DwarfRaspberry.Stage.FRUIT if paths.size()%3==0 else DwarfRaspberry.Stage.FLOWER
    shoots[stage].append(Transform3D(axes,path[node]))
    occupied.append(Vector2(path[node].x,path[node].z))
   accepted += 1
   if accepted==3:
    break
 if paths.is_empty():
  return
 var skin := StandardMaterial3D.new()
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.roughness = .64
 skin.albedo_color = Color(.85,.89,.80)
 runners.set_material(skin)
 var stems := MeshInstance3D.new()
 stems.name = "DwarfRaspberryRunners"
 stems.mesh = Forms.finish(runners)
 stems.set_meta("paths",paths)
 stems.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 stems.visibility_range_end = 8.0
 woods.add_child(stems)
 for stage: DwarfRaspberry.Stage in DwarfRaspberry.Stage.values():
  var label := StringName("%s_%02d"%[DwarfRaspberry.SPECIES,stage])
  var batch: MultiMeshInstance3D = batch_at.call(woods,label,DwarfRaspberry.shoot(stage,skin),
   shoots[stage],DwarfRaspberry.SPECIES)
  if batch:
   batch.visibility_range_end = 13.0
   batch.visibility_range_end_margin = 1.5

func _raspberry_runner(mound: Vector4, heading: float, radius: float, drift: float) -> PackedVector3Array:
 var center := Vector2(mound.x,mound.y)
 var path := PackedVector3Array()
 for node in RASPBERRY_RUNNER_SAMPLES:
  var step := float(node)/(RASPBERRY_RUNNER_SAMPLES-1)-.5
  var angle := heading+step*.69/radius
  var reach := radius+drift*step+.043*sin(step*TAU)
  var point := center+Vector2.from_angle(angle)*reach
  if not habitat_contains(point,CEDARS) or float(route_cover.call(point))>.08:
   return PackedVector3Array()
  var bed: Transform3D = terrain_at.call(point)
  var above := bed.origin.y-grade(point.y)
  if above<RASPBERRY_BANK.x or above>RASPBERRY_BANK.y or bed.basis.y.y<.83:
   return PackedVector3Array()
  if cedar_duff(point,bed.origin.y)<.18 or _under_cedar_windfall(bed):
   return PackedVector3Array()
  var gap := .003+.009*pow(sin(float(node-2)*PI/6.0),2)
  path.append(bed.origin+Vector3.UP*gap)
 return path

func _cinquefoil(marl: Node3D, floor_plants: Dictionary) -> void:
 var seed := RandomNumberGenerator.new()
 seed.seed = 213059
 var flowers: Array[Vector2] = []
 for species: StringName in floor_plants:
  if species in [Plants.SEDGE,Plants.CRAWES_SEDGE]:
   continue
  for pose: Transform3D in floor_plants[species]:
   flowers.append(Vector2(pose.origin.x,pose.origin.z))
 var rooted: Array[Vector2] = []
 var forms := [[],[],[]]
 for site: Vector2 in CINQUEFOIL_SITES:
  var phase := seed.randf_range(0,TAU)
  var count := 0
  for attempt in 94:
   var spread := Vector2.from_angle(phase+attempt*2.399963)*1.23*sqrt(float(attempt)/94.0)
   var point := site+spread
   if not habitat_contains(point,MARL) or trail_cover(point)>.015:
    continue
   var foot: Transform3D = terrain_at.call(point)
   var above := foot.origin.y-grade(point.y)
   if above<CINQUEFOIL_BANK.x or above>CINQUEFOIL_BANK.y or foot.basis.y.y<.91:
    continue
   if flowers.any(func(other: Vector2) -> bool: return other.distance_squared_to(point)<.44*.44):
    continue
   if rooted.any(func(other: Vector2) -> bool: return other.distance_squared_to(point)<.69*.69):
    continue
   var size := seed.randf_range(.79,1.22)
   var pose := Plants.planting_pose(foot,seed.randf_range(0,TAU),size,.008)
   forms[rooted.size()%forms.size()].append(pose)
   rooted.append(point)
   count += 1
   if count==2:
    break
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .88
 for variant in forms.size():
  if forms[variant].is_empty():
   continue
  var label := Cinquefoil.SPECIES if variant==0 else StringName("%s_%d"%[Cinquefoil.SPECIES,variant+1])
  batch_at.call(marl,label,Cinquefoil.shrub(variant,skin),forms[variant],Cinquefoil.SPECIES)


func _grass_pink(marl: Node3D, floor_plants: Dictionary) -> PackedVector2Array:
 var occupied: Array[Vector2] = []
 for stand: Array in floor_plants.values():
  for pose: Transform3D in stand:
   occupied.append(Vector2(pose.origin.x,pose.origin.z))
 var rng := RandomNumberGenerator.new()
 rng.seed = 936532
 var variants: Array[Array] = [[],[],[]]
 var orchids := PackedVector2Array()
 for site: Vector3 in GRASS_PINK_BEDS:
  var spin := rng.randf_range(0.0,TAU)
  var count := 0
  for attempt in 64:
   var radial := Vector2.from_angle(spin+attempt*2.399963)
   var point := Vector2(site.x,site.y)+radial*site.z*sqrt(float(attempt)/63.0)
   if not habitat_contains(point,MARL) or float(route_cover.call(point))>.08:
    continue
   var bed: Transform3D = terrain_at.call(point)
   var bank := bed.origin.y-grade(point.y)
   if bank<GRASS_PINK_BANK.x or bank>GRASS_PINK_BANK.y or bed.basis.y.y<.89:
    continue
   if occupied.any(func(other: Vector2) -> bool: return other.distance_squared_to(point)<.185*.185):
    continue
   if LIMESTONE_SHELVES.any(func(ledge: Vector4) -> bool:
    return point.distance_squared_to(Vector2(ledge.x,ledge.y))<ledge.z*ledge.z):
    continue
   var variant := rng.randi_range(0,variants.size()-1)
   var yaw := rng.randf_range(0.0,TAU)
   var size := rng.randf_range(.83,1.15)
   variants[variant].append(Plants.planting_pose(bed,yaw,size,.002))
   occupied.append(point)
   orchids.append(point)
   count += 1
   if count==4:
    break
 var skin := StandardMaterial3D.new()
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.albedo_color = Color(.90,.86,.88)
 skin.roughness = .71
 for variant in variants.size():
  var label := StringName("%s_%02d"%[GrassPink.SPECIES,variant])
  var batch: MultiMeshInstance3D = batch_at.call(marl,label,GrassPink.plant(variant,skin),
   variants[variant],GrassPink.SPECIES)
  if batch:
   batch.visibility_range_end = 17.0
   batch.visibility_range_end_margin = 2.0
 return orchids

func _twig_rush(marl: Node3D, floor_plants: Dictionary, grass_pink: PackedVector2Array) -> PackedVector2Array:
 var occupied: Array[Vector3] = []
 for species: StringName in floor_plants:
  var spacing := .15 if species in [Plants.SEDGE,Plants.CRAWES_SEDGE] else .28
  for pose: Transform3D in floor_plants[species]:
   occupied.append(Vector3(pose.origin.x,pose.origin.z,spacing))
 for point in grass_pink:
  occupied.append(Vector3(point.x,point.y,.32))
 var rng := RandomNumberGenerator.new()
 rng.seed = 7038291
 var variants: Array[Array] = [[],[],[]]
 var tufts := PackedVector2Array()
 for site: Vector4 in TWIG_RUSH_BEDS:
  var center := Vector2(site.x,site.y)
  var pivot: Transform3D = terrain_at.call(center)
  var contour := Vector2(pivot.basis.y.z,-pivot.basis.y.x).angle()
  var phase := rng.randf_range(0.0,TAU)
  var accepted := 0
  var in_water := 0
  for sample in 138:
   var ellipse := Vector2.from_angle(phase+sample*2.399963)*sqrt(float(sample)/137.0)
   var point := center+(ellipse*Vector2(site.z,site.w)).rotated(contour)
   if not habitat_contains(point,MARL) or _rill(point)<.70 or float(route_cover.call(point))>.08:
    continue
   var bed: Transform3D = terrain_at.call(point)
   var above := bed.origin.y-grade(point.y)
   if above<TWIG_RUSH_BANK.x or above>TWIG_RUSH_BANK.y or bed.basis.y.y<.88:
    continue
   if above<0.0 and in_water==6:
    continue
   if LIMESTONE_SHELVES.any(func(shelf: Vector4) -> bool:
    return point.distance_squared_to(Vector2(shelf.x,shelf.y))<shelf.z*shelf.z):
    continue
   if occupied.any(func(other: Vector3) -> bool:
    return point.distance_squared_to(Vector2(other.x,other.y))<other.z*other.z):
    continue
   var size := rng.randf_range(.72,1.03)
   var yaw := rng.randf_range(0.0,TAU)
   var form := rng.randi_range(0,variants.size()-1)
   variants[form].append(Plants.planting_pose(bed,yaw,size,.0045))
   occupied.append(Vector3(point.x,point.y,.21))
   tufts.append(point)
   accepted += 1
   if above<0.0:
    in_water += 1
   if accepted==9:
    break
 var skin := Plants.material()
 skin.set_shader_parameter("wind_strength",.041)
 for form: TwigRush.Form in TwigRush.Form.values():
  var label := StringName("%s_%02d"%[TwigRush.SPECIES,form])
  var batch: MultiMeshInstance3D = batch_at.call(marl,label,TwigRush.tuft(form,skin),
   variants[form],TwigRush.SPECIES)
  if batch:
   batch.visibility_range_end = 20.0
   batch.visibility_range_end_margin = 2.0
 return tufts

func _spikerush(marl: Node3D, floor_plants: Dictionary, orchids: PackedVector2Array,
 twig_rush: PackedVector2Array) -> PackedVector2Array:
 var occupied: Array[Vector3] = []
 for species: StringName in floor_plants:
  var spacing := .124 if species in [Plants.SEDGE,Plants.CRAWES_SEDGE] else .25
  for pose: Transform3D in floor_plants[species]:
   occupied.append(Vector3(pose.origin.x,pose.origin.z,spacing))
 for point in orchids:
  occupied.append(Vector3(point.x,point.y,.29))
 for point in twig_rush:
  occupied.append(Vector3(point.x,point.y,.18))
 var rng := RandomNumberGenerator.new()
 rng.seed = 148637
 var forms: Array[Array] = [[],[],[]]
 var planted := PackedVector2Array()
 var paths: Array[PackedVector3Array] = []
 var arches := Forms.start()
 for bed: Vector3 in SPIKERUSH_BEDS:
  var center := Vector2(bed.x,bed.y)
  var pivot: Transform3D = terrain_at.call(center)
  var contour := Vector2(pivot.basis.y.z,-pivot.basis.y.x).angle()
  var spin := rng.randf_range(0.0,TAU)
  var accepted := 0
  for sample in 140:
   var sweep := Vector2.from_angle(spin+sample*2.399963)*sqrt(float(sample)/139.0)
   var point := center+(sweep*Vector2(bed.z,bed.z*.72)).rotated(contour)
   var support: Transform3D = terrain_at.call(point)
   if not _spikerush_seat(point,support,occupied):
    continue
   var form := Spikerush.Form.BROWN if rng.randf()<.58 else Spikerush.Form.STRAW
   forms[form].append(Plants.planting_pose(support,rng.randf_range(0.0,TAU),rng.randf_range(.69,1.04),.003))
   occupied.append(Vector3(point.x,point.y,.15))
   planted.append(point)
   accepted += 1
   if accepted%2!=0:
    var path := _spikerush_layer(point,support,occupied,rng)
    if not path.is_empty():
     Spikerush.layering_culm(arches,path)
     paths.append(path)
     var tip := Vector2(path[-1].x,path[-1].z)
     var soil: Transform3D = terrain_at.call(tip)
     forms[Spikerush.Form.DAUGHTER].append(Plants.planting_pose(soil,(tip-point).angle(),
      rng.randf_range(.53,.75),.002))
     occupied.append(Vector3(tip.x,tip.y,.124))
     planted.append(tip)
   if accepted==8:
    break
 if not paths.is_empty():
  var fixed_skin := Plants.material()
  fixed_skin.set_shader_parameter("wind_strength",0.0)
  arches.set_material(fixed_skin)
  var stems := MeshInstance3D.new()
  stems.name = "BeakedSpikerushLayeringCulms"
  stems.mesh = Forms.finish(arches)
  stems.set_meta("rooting_paths",paths)
  stems.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  stems.visibility_range_end = 17.0
  marl.add_child(stems)
 var skin := Plants.material()
 skin.set_shader_parameter("wind_strength",.032)
 for form: Spikerush.Form in Spikerush.Form.values():
  var label := StringName("%s_%02d"%[Spikerush.SPECIES,form])
  var batch: MultiMeshInstance3D = batch_at.call(marl,label,Spikerush.tuft(form,skin),
   forms[form],Spikerush.SPECIES)
  if batch:
   batch.visibility_range_end = 17.0
   batch.visibility_range_end_margin = 2.0
 return planted

func _spikerush_layer(point: Vector2, parent: Transform3D, occupied: Array[Vector3],
 rng: RandomNumberGenerator) -> PackedVector3Array:
 var heading := Vector2(parent.basis.y.z,-parent.basis.y.x).angle()
 for attempt in 12:
  var angle := heading+float(attempt%2)*PI+rng.randf_range(-.98,.98)
  var direction := Vector2.from_angle(angle)
  var aim := point+direction*rng.randf_range(.32,.60)
  var landing: Transform3D = terrain_at.call(aim)
  if landing.origin.y<grade(aim.y)-.025 or not _spikerush_seat(aim,landing,occupied):
   continue
  var lean := Vector3(-direction.y,0,direction.x)*rng.randf_range(-.076,.076)
  var path := Spikerush.layering_path(parent.origin-Vector3.UP*.002,landing.origin+Vector3.UP*.002,
   rng.randf_range(.37,.57),lean)
  var supported := true
  for slot in range(1,path.size()-1):
   var node := path[slot]
   var bed: Transform3D = terrain_at.call(Vector2(node.x,node.z))
   if node.y<bed.origin.y+.002:
    supported = false
    break
  if supported:
   return path
 return PackedVector3Array()

func _spikerush_seat(point: Vector2, bed: Transform3D, occupied: Array[Vector3]) -> bool:
 if not habitat_contains(point,MARL) or _rill(point)<.79 or float(route_cover.call(point))>.08:
  return false
 var bank := bed.origin.y-grade(point.y)
 if bank<SPIKERUSH_BANK.x or bank>SPIKERUSH_BANK.y or bed.basis.y.y<.88:
  return false
 if LIMESTONE_SHELVES.any(func(shelf: Vector4) -> bool:
  return point.distance_squared_to(Vector2(shelf.x,shelf.y))<shelf.z*shelf.z):
  return false
 return not occupied.any(func(other: Vector3) -> bool:
  return point.distance_squared_to(Vector2(other.x,other.y))<other.z*other.z)

func _variegated_horsetail(marl: Node3D, floor_plants: Dictionary, planted: PackedVector2Array) -> void:
 var occupied: Array[Vector3] = []
 for species: StringName in floor_plants:
  var clear := .14 if species in [Plants.SEDGE,Plants.CRAWES_SEDGE] else .25
  for pose: Transform3D in floor_plants[species]:
   occupied.append(Vector3(pose.origin.x,pose.origin.z,clear))
 for plant in planted:
  occupied.append(Vector3(plant.x,plant.y,.19))
 var rng := RandomNumberGenerator.new()
 rng.seed = 801531
 var forms: Array[Array] = [[],[],[]]
 for site: Vector3 in HORSETAIL_BEDS:
  var centre := Vector2(site.x,site.y)
  var base: Transform3D = terrain_at.call(centre)
  var long_axis := Vector2(base.basis.y.z,-base.basis.y.x).angle()
  var spin := rng.randf_range(0.0,TAU)
  var accepted := 0
  for attempt in 105:
   var offset := Vector2.from_angle(spin+attempt*2.399963)*sqrt(float(attempt)/104.0)
   var point := centre+(offset*Vector2(site.z,site.z*.64)).rotated(long_axis)
   if not habitat_contains(point,MARL) or float(route_cover.call(point))>.08:
    continue
   var support: Transform3D = terrain_at.call(point)
   var bank := support.origin.y-grade(point.y)
   if bank<HORSETAIL_BANK.x or bank>HORSETAIL_BANK.y or support.basis.y.y<.89:
    continue
   if LIMESTONE_SHELVES.any(func(shelf: Vector4) -> bool:
    return point.distance_squared_to(Vector2(shelf.x,shelf.y))<shelf.z*shelf.z):
    continue
   if occupied.any(func(plant: Vector3) -> bool:
    return point.distance_squared_to(Vector2(plant.x,plant.y))<plant.z*plant.z):
    continue
   var form := rng.randi_range(0,forms.size()-1)
   forms[form].append(Plants.planting_pose(support,rng.randf_range(0.0,TAU),
    rng.randf_range(.65,1.05),.003))
   occupied.append(Vector3(point.x,point.y,.17))
   accepted += 1
   if accepted==6:
    break
 var skin := Plants.material()
 skin.set_shader_parameter("wind_strength",.018)
 for form: Horsetail.Form in Horsetail.Form.values():
  var label := StringName("%s_%02d"%[Horsetail.SPECIES,form])
  var batch: MultiMeshInstance3D = batch_at.call(marl,label,Horsetail.cluster(form,skin),
   forms[form],Horsetail.SPECIES)
  if batch:
   batch.visibility_range_end = 15.0
   batch.visibility_range_end_margin = 1.6

func _plant_bloom_beds(floor_plants: Dictionary, habitat: StringName = MARL) -> void:
 var seed := RandomNumberGenerator.new()
 seed.seed = 719153 if habitat==MARL else 719171
 var occupied: Array[Vector2] = []
 for stand: Array in floor_plants.values():
  for pose: Transform3D in stand:
   occupied.append(Vector2(pose.origin.x,pose.origin.z))
 var beds := BLOOM_BEDS if habitat==MARL else CEDAR_BLOOM_BEDS
 for species: StringName in beds:
  var orchid := species==Plants.SMALL_WHITE_SLIPPER
  var mint := species==Plants.VIRGINIA_MOUNTAIN_MINT
  var band := Vector2(.084,.245) if orchid else Vector2(-.016,.148)
  if mint:
   band = Vector2(.115,.31)
  var spacing := .29 if mint else (.23 if orchid else .15)
  if species==Plants.FEN_PARNASSIA:
   band = Vector2(.018,.114)
   spacing = .198
  elif species==Plants.SHOWY_SLIPPER:
   band = SHOWY_SLIPPER_BANK
   spacing = .34
  elif species==Plants.RAMS_HEAD_SLIPPER:
   band = RAMS_HEAD_BANK
   spacing = .23
  var patch: Array[Transform3D] = []
  for bed: Vector4 in beds[species]:
   var accepted := 0
   var spin := seed.randf_range(0.0,TAU)
   for index in 60:
    var direction := Vector2.from_angle(spin+index*2.399963)
    var point := Vector2(bed.x,bed.y)+direction*bed.z*sqrt(float(index)/60.0)
    if not habitat_contains(point,habitat) or trail_cover(point)>.05:
     continue
    if habitat==CEDARS and MOUNDS.any(func(mound: Vector4) -> bool:
     return point.distance_squared_to(Vector2(mound.x,mound.y))<RAMS_HEAD_TRUNK_CLEARANCE*RAMS_HEAD_TRUNK_CLEARANCE):
     continue
    var foot: Transform3D = terrain_at.call(point)
    var bank := foot.origin.y-grade(point.y)
    if bank<band.x or bank>band.y or foot.basis.y.y<.87:
     continue
    if occupied.any(func(other: Vector2) -> bool: return point.distance_squared_to(other)<spacing*spacing):
     continue
    if species in [Plants.SHOWY_SLIPPER,Plants.RAMS_HEAD_SLIPPER]:
     foot.basis = Basis.IDENTITY
    var pose := Plants.planting_pose(foot,seed.randf_range(0.0,TAU),seed.randf_range(.84,1.16),.0025)
    pose.origin.x = point.x
    pose.origin.z = point.y
    occupied.append(point)
    patch.append(pose)
    accepted += 1
    if accepted>=int(bed.w):
     break
  floor_plants[species] = patch
