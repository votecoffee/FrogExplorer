extends RefCounted

const Habitats = WoodlandWorld.WoodlandHabitats
const COLORS := {
 &"hardwood_forest":Color("#79995d"),
 &"pond_marsh":Color("#52d8da"),
 &"pond_meadow":Color("#e5d16c"),
 &"woodland_creek":Color("#7cb8fb"),
 &"woodland_marsh":Color("#64e2a7"),
 &"maple_swamp":Color("#b9a4ec"),
 &"sphagnum_bog":Color("#f4a998"),
 &"woodland_lakeshore":Color("#72aef8"),
 &"adirondack_ridge":Color("#e2ab75"),
 &"adirondack_spruce_fir":Color("#81d2a2"),
 &"adirondack_ledge":Color("#eebddb"),
 &"ontario_quiet_shore":Color("#fad4a4"),
 &"ontario_dune_woodland":Color("#b1ce7f"),
 &"ontario_barrier_beach":Color("#fff0a4"),
 &"ontario_backshore_meadow":Color("#f4a571"),
 &"ontario_barrier_bay":Color("#72dfea"),
 &"lake_ontario_shore":Color("#6699db"),
}
const LONG_EDGE := 448

var bounds: Rect2
var size: Vector2i
var habitat_ids: Array[StringName] = [Habitats.DEFAULT_ZONE]
var texture: ImageTexture
var _index := {}
var _palette: Array[Color] = []
var _regions: PackedByteArray
var _pixels: PackedByteArray
var _sample_row := 0
var _paint_row := 0

func _init(habitats: Habitats, area: Rect2) -> void:
 bounds = area
 size = Vector2i((area.size / maxf(area.size.x, area.size.y) * LONG_EDGE).round().max(Vector2.ONE))
 for region in habitats.regions:
  habitat_ids.append(region.id)
 for index in habitat_ids.size():
  var id := habitat_ids[index]
  _index[id] = index
  _palette.append(color_for(id))
 _regions.resize(size.x * size.y)
 _pixels.resize(_regions.size() * 4)

static func color_for(id: StringName) -> Color:
 return COLORS.get(id, Color("#ccd9ab"))

static func title_for(id: StringName) -> String:
 var info: Array = Habitats.PRESENTATION.get(id, [])
 return info[0] if not info.is_empty() else String(id).capitalize()

func build_slice(habitats: Habitats) -> void:
 if texture != null:
  return
 # Build once per visit in short slices so the map never blocks input.
 var deadline := Time.get_ticks_usec() + 3000
 var step := bounds.size / Vector2(size)
 while _sample_row < size.y:
  var y := bounds.position.y + (_sample_row + .5) * step.y
  var row := _sample_row * size.x
  for x in size.x:
   var at := Vector2(bounds.position.x + (x + .5) * step.x, y)
   _regions[row + x] = _index[habitats.region_at(at)]
  _sample_row += 1
  if Time.get_ticks_usec() >= deadline:
   return
 while _paint_row < size.y:
  var row := _paint_row * size.x
  for x in size.x:
   var cell := row + x
   var region := _regions[cell]
   var ink := _palette[region]
   var border := (
    (x > 0 and _regions[cell - 1] != region)
    or (x + 1 < size.x and _regions[cell + 1] != region)
    or (_paint_row > 0 and _regions[cell - size.x] != region)
    or (_paint_row + 1 < size.y and _regions[cell + size.x] != region))
   var shade: Color
   if region == 0:
    shade = Color("#243629") if border else ink.darkened(.50)
   else:
    shade = ink.lightened(.57) if border else ink.darkened(.40)
   var pixel := cell * 4
   _pixels[pixel] = shade.r8
   _pixels[pixel + 1] = shade.g8
   _pixels[pixel + 2] = shade.b8
   _pixels[pixel + 3] = 255 if border else (221 if region != 0 else 190)
  _paint_row += 1
  if Time.get_ticks_usec() >= deadline:
   return
 texture = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, _pixels))
 _pixels.clear()


func labels_in(area: Rect2) -> Dictionary:
 var scale := Vector2(size) / bounds.size
 var corners := area.intersection(bounds)
 var first := Vector2i(((corners.position - bounds.position) * scale).floor()).max(Vector2i.ZERO)
 var last := Vector2i(((corners.end - bounds.position) * scale).ceil()).min(size)
 var counts := PackedInt32Array()
 var totals := PackedVector2Array()
 counts.resize(habitat_ids.size())
 totals.resize(counts.size())
 for y in range(first.y, last.y, 2):
  for x in range(first.x, last.x, 2):
   var region := _regions[y * size.x + x]
   counts[region] += 1
   totals[region] += Vector2(x,y)
 for index in counts.size():
  if counts[index] > 0:
   totals[index] /= float(counts[index])
 var closest := PackedFloat32Array()
 var sites := PackedVector2Array()
 closest.resize(counts.size())
 closest.fill(INF)
 sites.resize(counts.size())
 # A centroid can fall outside an irregular habitat. Label a classified cell.
 for y in range(first.y, last.y):
  for x in range(first.x, last.x):
   var region := _regions[y * size.x + x]
   if counts[region] == 0:
    continue
   var distance := totals[region].distance_squared_to(Vector2(x,y))
   if distance < closest[region]:
    closest[region] = distance
    sites[region] = Vector2(x,y)
 var labels := {}
 for index in sites.size():
  if closest[index] != INF:
   var location := bounds.position + (sites[index] + Vector2.ONE * .5) / scale
   labels[location] = habitat_ids[index]
 return labels
