extends RefCounted

const Habitats = WoodlandWorld.WoodlandHabitats
const Expansion = WoodlandWorld.WoodlandExpansion
const Wetlands = WoodlandWorld.WoodlandWetlands
const Fen = WoodlandWorld.WoodlandFen
const Landforms = WoodlandWorld.WoodlandLandforms
const REED_BED := &"dense_reed_bed"
const COLORS := {
 &"hardwood_forest":Color("#6e884e"),
 &"pond_marsh":Color("#78d2e7"),
 &"pond_meadow":Color("#e1b740"),
 &"woodland_creek":Color("#4777d2"),
 &"woodland_marsh":Color("#53bb86"),
 REED_BED:Color("#d1ee81"),
 &"maple_swamp":Color("#a078bf"),
 &"sphagnum_bog":Color("#c87988"),
 &"marl_fen":Color("#c99b78"),
 &"northern_white_cedar_swamp":Color("#468c88"),
 &"genesee_gorge":Color("#8686d1"),
 &"woodland_lakeshore":Color("#498bc8"),
 &"adirondack_ridge":Color("#bd874a"),
 &"adirondack_spruce_fir":Color("#427c57"),
 &"adirondack_ledge":Color("#e0a6d1"),
 Landforms.RIDGE_LAKE:Color("#58cbe2"),
 Landforms.RIDGE_MEADOW:Color("#c9b85c"),
 Landforms.OAK_OPENING:Color("#cf9351"),
 &"ontario_quiet_shore":Color("#e4c29d"),
 &"ontario_dune_woodland":Color("#aab758"),
 &"ontario_barrier_beach":Color("#f9df9c"),
 &"ontario_backshore_meadow":Color("#da9860"),
 &"ontario_barrier_bay":Color("#4eb1bd"),
 &"lake_ontario_shore":Color("#566899"),
}
const LONG_EDGE := 336

var bounds: Rect2
var size: Vector2i
var habitat_ids: Array[StringName] = [Habitats.DEFAULT_ZONE]
var texture: ImageTexture
var anchors := {}
var _index := {}
var _palette: Array[Color] = []
var _regions: PackedByteArray
var _pixels: PackedByteArray
var _counts: PackedInt32Array
var _centers: PackedVector2Array
var _sites: PackedVector2Array
var _distances: PackedFloat32Array
var _sample_row := 0
var _paint_row := 0

func _init(habitats: Habitats, area: Rect2) -> void:
 bounds = area
 size = Vector2i((area.size / maxf(area.size.x, area.size.y) * LONG_EDGE).round().max(Vector2.ONE))
 for region in habitats.regions:
  habitat_ids.append(region.id)
  if region.id==&"woodland_marsh":
   habitat_ids.append(REED_BED)
 for index in habitat_ids.size():
  var id := habitat_ids[index]
  _index[id] = index
  _palette.append(color_for(id))
 _seed_anchors(habitats)
 _regions.resize(size.x * size.y)
 _pixels.resize(_regions.size() * 4)
 _counts.resize(habitat_ids.size())
 _centers.resize(habitat_ids.size())
 _sites.resize(habitat_ids.size())
 _distances.resize(habitat_ids.size())
 _distances.fill(INF)

static func color_for(id: StringName) -> Color:
 return COLORS.get(id, Color("#ccd9ab"))

static func title_for(id: StringName) -> String:
 if id==REED_BED:
  return "Dense Reed Bed"
 var info: Array = Habitats.PRESENTATION.get(id, [])
 return info[0] if not info.is_empty() else String(id).capitalize()

static func habitat_at(habitats: Habitats, point: Vector2) -> StringName:
 return REED_BED if Wetlands.reed_bed_contains(point) else habitats.region_at(point)

func _seed_anchors(habitats: Habitats) -> void:
 # Stable landing pins are available while the habitat raster is building.
 var sites := {
  Habitats.DEFAULT_ZONE:Vector2(-75,36),
  &"pond_marsh":Vector2.ZERO,
  &"pond_meadow":Expansion.Trails.CONNECTORS.pond_meadow[-1],
  &"woodland_creek":Vector2(26.7,Expansion.Creek.center(26.7)),
  &"woodland_marsh":Wetlands.MARSH,
  REED_BED:Wetlands.REED_BED,
  &"maple_swamp":Wetlands.SWAMP,
  &"sphagnum_bog":Expansion.Trails.BOG_VIEWING_SPOT,
  Fen.MARL:Fen.MARL_CENTER,
  Fen.CEDARS:Fen.CEDAR_CENTER,
  Expansion.Gorge.REGION:Expansion.Gorge.OVERLOOK,
  &"woodland_lakeshore":Expansion.LAKE_CENTER,
  Landforms.RIDGE_MIXED:Landforms.RIDGE_PATH[2],
  Landforms.RIDGE_CONIFERS:Landforms.RIDGE_PATH[5],
  Landforms.RIDGE_LEDGE:Landforms.OVERLOOK,
  Landforms.RIDGE_LAKE:Landforms.MOUNTAIN_COVE_LANDING,
  Landforms.RIDGE_MEADOW:Landforms.MEADOW_LOOKOUT,
  Landforms.OAK_OPENING:Landforms.OAK_OPENING_CENTER,
  &"ontario_quiet_shore":Vector2(131,Landforms.open_shore_z(131)+2.0),
  &"ontario_dune_woodland":Vector2(122,Landforms.open_shore_z(122)+9.7),
  &"ontario_barrier_beach":Landforms.BARRIER_BEACH,
  &"ontario_backshore_meadow":Landforms.BACKSHORE_CENTER,
  &"ontario_barrier_bay":Landforms.BAY_CENTER,
  &"lake_ontario_shore":Vector2(154,-92),
 }
 for id in habitat_ids:
  if sites.has(id):
   var at: Vector2 = sites[id]
   if bounds.has_point(at) and habitat_at(habitats,at)==id:
    anchors[at] = id

func build_slice(habitats: Habitats, budget_usec := 3000) -> void:
 if texture != null:
  return
 # Build once per visit in short slices so the map never blocks input.
 var deadline := Time.get_ticks_usec() + budget_usec
 var step := bounds.size / Vector2(size)
 while _sample_row < size.y:
  var y := bounds.position.y + (_sample_row + .5) * step.y
  var row := _sample_row * size.x
  for x in size.x:
   var at := Vector2(bounds.position.x + (x + .5) * step.x, y)
   var index: int = _index.get(habitat_at(habitats,at),0)
   _regions[row + x] = index
   _counts[index] += 1
   _centers[index] += Vector2(x,_sample_row)
  _sample_row += 1
  if _sample_row == size.y:
   for index in _centers.size():
    if _counts[index] > 0:
     _centers[index] /= float(_counts[index])
  if Time.get_ticks_usec() >= deadline:
   return
 while _paint_row < size.y:
  var row := _paint_row * size.x
  for x in size.x:
   var cell := row + x
   var region := _regions[cell]
   var at := Vector2(x,_paint_row)
   var distance := _centers[region].distance_squared_to(at)
   if distance < _distances[region]:
    _sites[region] = at
    _distances[region] = distance
   var ink := _palette[region]
   var border := (
    (x > 0 and _regions[cell - 1] != region)
    or (x + 1 < size.x and _regions[cell + 1] != region)
    or (_paint_row > 0 and _regions[cell - size.x] != region)
    or (_paint_row + 1 < size.y and _regions[cell + size.x] != region))
   var shade := ink.lightened(.30) if border and region!=0 else ink
   var pixel := cell * 4
   _pixels[pixel] = shade.r8
   _pixels[pixel + 1] = shade.g8
   _pixels[pixel + 2] = shade.b8
   _pixels[pixel + 3] = 245 if border and region!=0 else (198 if region!=0 else 112)
  _paint_row += 1
  if Time.get_ticks_usec() >= deadline:
   return
 texture = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, _pixels))
 # Supply a representative landing for regions without a named waypoint.
 var seeded := anchors.values()
 for index in _sites.size():
  if _distances[index] != INF and not seeded.has(habitat_ids[index]):
   anchors[bounds.position + (_sites[index] + Vector2.ONE * .5) * step] = habitat_ids[index]
 _pixels.clear()
 _regions.clear()
