extends RefCounted

const CELL_SIZE := 4.0
const PLANT_NAMES := {
 &"WhiteOak":"White oak", &"EasternWhitePine":"Eastern white pine",
 &"PaperBirch":"Paper birch", &"BlackWillow":"Black willow", &"RedMaple":"Red maple",
 &"EasternHemlock":"Eastern hemlock", &"NorthernWhiteCedar":"Northern white cedar",
 &"SugarMaple":"Sugar maple", &"AmericanBeech":"American beech", &"ShagbarkHickory":"Shagbark hickory",
 &"TulipTree":"Tulip tree", &"AmericanSycamore":"American sycamore", &"AmericanBasswood":"American basswood",
 &"ChristmasFern":"Christmas fern", &"LowbushBlueberry":"Lowbush blueberry",
 &"SkunkCabbage":"Skunk cabbage", &"TussockSedge":"Tussock sedge",
 &"BroadleafCattail":"Broadleaf cattail", &"NorthernBlueFlag":"Northern blue flag",
 &"PennsylvaniaSedge":"Pennsylvania sedge", &"Mayapple":"Mayapple",
 &"MarshMarigold":"Marsh marigold", &"CardinalFlower":"Cardinal flower",
 &"WhiteTrillium":"White trillium", &"WildGinger":"Wild ginger", &"SensitiveFern":"Sensitive fern",
 &"SpottedJewelweed":"Spotted jewelweed", &"NewEnglandAster":"New England aster", &"RedOsierDogwood":"Red-osier dogwood",
 &"WildStrawberry":"Wild strawberry", &"Partridgeberry":"Partridgeberry", &"NorthernSpicebush":"Northern spicebush",
 &"Pickerelweed":"Pickerelweed", &"Spatterdock":"Spatterdock",
 &"WildCelery":"Wild celery", &"FragrantWaterLily":"Fragrant water lily",
 &"BroadleafArrowhead":"Broadleaf arrowhead", &"CommonDuckweed":"Common duckweed",
 &"GiantBurReed":"Giant bur-reed", &"WaterStargrass":"Water stargrass", &"LargeLeafPondweed":"Large-leaf pondweed",
 &"CommonWaterweed":"Common waterweed", &"Coontail":"Coontail",
 &"SoftstemBulrush":"Softstem bulrush", &"NorthernWaterPlantain":"Northern water-plantain",
 &"BecksWaterMarigold":"Beck's water-marigold",
 &"JackInThePulpit":"Jack-in-the-pulpit",
 &"BlackChokeberry":"Black chokeberry",
 &"AlleghenyVine":"Allegheny vine",
 &"PurplePitcherPlant":"Purple pitcher plant",
 &"ScouringRush":"Scouring rush", &"AmericanWaterWillow":"American water-willow"
}
const ANIMAL_NAMES := {
 "Chickadee":"Black-capped chickadee", "Dragonfly":"Common green darner",
 "PaintedTurtle":"Painted turtle", "BankSquirrel":"Eastern gray squirrel",
 "Duck":"Mallard", "Goose":"Canada goose", "Perch":"Yellow perch",
 "Shiner":"Golden shiner", "Crawdad":"Virile crayfish", "GreatBlueHeron":"Great blue heron",
 "Muskrat":"Muskrat", "TigerSwallowtail":"Eastern tiger swallowtail",
 "SpottedSalamander":"Spotted salamander", "WaterStrider":"Water strider",
 "Opossum":"Virginia opossum", "Chipmunk":"Eastern chipmunk", "BlackRatSnake":"Black rat snake",
 "Woodpecker":"Downy woodpecker", "Cricket":"Field cricket", "WaterBug":"Giant water bug",
 "Ant":"Ant", "RolyPoly":"Pill bug", "Earthworm":"Earthworm", "LunaMoth":"Luna moth",
 "MonarchButterfly":"Monarch butterfly", "WhiteTailedDeer":"White-tailed deer",
 "EasternCottontail":"Eastern cottontail", "BeltedKingfisher":"Belted kingfisher",
 "GreenFrog":"Green frog", "GreenFrogSpawn":"Green frog", "GoldenRetriever":"Golden retriever", "Fly":"Fly"
}
const FUNGUS_NAMES := {
 &"TurkeyTail":"Turkey tail", &"OysterMushroom":"Oyster mushroom",
 &"PearShapedPuffball":"Pear-shaped puffball"
}

# Stationary species keep their CPU coordinates independent of the renderer.
var cells := {}
var animals: Array[Dictionary] = []

func _cell(point: Vector3) -> Vector2i:
 return Vector2i(floori(point.x/CELL_SIZE),floori(point.z/CELL_SIZE))

func add_plant(species: StringName, base: Vector3, height: float, width: float) -> void:
 _add_fixed(PLANT_NAMES[species],base,height,width)

func add_fungus(species: StringName, base: Vector3, height: float, width: float) -> void:
 _add_fixed(FUNGUS_NAMES[species],base,height,width)

func _add_fixed(common: String, base: Vector3, height: float, width: float) -> void:
 var cell := _cell(base)
 if not cells.has(cell):
  cells[cell] = []
 cells[cell].append({"name":common,"base":base,"height":height,"width":width})

func add_animals(entries: Array[Dictionary]) -> void:
 animals.append_array(entries)

func add_batch(species: StringName, transforms: Array, bounds: AABB, tree: bool = false) -> void:
 var width := .36 if tree else minf(.39,maxf(bounds.size.x,bounds.size.z)*.35)
 var height := bounds.end.y*(.74 if tree else 1.0)
 for pose: Transform3D in transforms:
  add_plant(species,pose.origin,height*pose.basis.y.length(),width*pose.basis.x.length())

func nearest(point: Vector3, origin: Vector3, radius: float, seen: Dictionary) -> String:
 var cell := _cell(point)
 var distance := radius*radius
 var best := ""
 for z in range(cell.y-1,cell.y+2):
  for x in range(cell.x-1,cell.x+2):
   for plant: Dictionary in cells.get(Vector2i(x,z),[]):
    if seen.has(plant.name):
     continue
    var base: Vector3 = plant.base
    var horizontal := maxf(0.0,Vector2(point.x-base.x,point.z-base.z).length()-float(plant.width))
    var height := point.y-clampf(point.y,base.y,base.y+float(plant.height))
    var gap := horizontal*horizontal+height*height
    if gap<distance:
     distance = gap
     best = plant.name
 var world_position := point+origin
 for animal in animals:
  var subject: Node3D = animal.node
  if seen.has(animal.name) or not is_instance_valid(subject) or not subject.is_visible_in_tree():
   continue
  var at := subject.global_position+Vector3.UP*float(animal.center)
  var gap := world_position.distance_squared_to(at)
  if gap<distance:
   distance = gap
   best = animal.name
 return best
