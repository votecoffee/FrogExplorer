extends RefCounted

const CELL_SIZE := 4.0
const CATALOG := "res://data/woodland_field_guide.json"
const LOCAL_FOLDER := "user://field_guide/"
const PHOTO_FOLDER := "res://assets/woodland/field_guide/"
const PLAYABLE_FROGS := [
 "Montane brown frog", "Japanese toad", "American bullfrog",
 "White’s tree frog", "Red-eyed tree frog", "American toad"
]
const REFERENCE_PLANTS := ["Sphagnum moss"]
const PLANT_NAMES := {
 &"WhiteOak":"White oak", &"EasternWhitePine":"Eastern white pine",
 &"PaperBirch":"Paper birch", &"BlackWillow":"Black willow", &"RedMaple":"Red maple",
 &"EasternHemlock":"Eastern hemlock", &"NorthernWhiteCedar":"Northern white cedar",
 &"Tamarack":"Tamarack", &"BlackSpruce":"Black spruce",
 &"BalsamFir":"Balsam fir", &"RedSpruce":"Red spruce", &"AmericanBeachgrass":"American beachgrass",
 &"EasternCottonwood":"Eastern cottonwood",
 &"SugarMaple":"Sugar maple", &"AmericanBeech":"American beech", &"ShagbarkHickory":"Shagbark hickory",
 &"TulipTree":"Tulip tree", &"AmericanSycamore":"American sycamore",
 &"ChristmasFern":"Christmas fern", &"LowbushBlueberry":"Lowbush blueberry", &"Bunchberry":"Bunchberry",
 &"SkunkCabbage":"Skunk cabbage", &"TussockSedge":"Tussock sedge",
 &"BroadleafCattail":"Broadleaf cattail", &"NorthernBlueFlag":"Northern blue flag",
 &"PennsylvaniaSedge":"Pennsylvania sedge", &"Mayapple":"Mayapple",
 &"MarshMarigold":"Marsh marigold", &"CardinalFlower":"Cardinal flower",
 &"WhiteTrillium":"White trillium", &"WildGinger":"Wild ginger", &"SensitiveFern":"Sensitive fern",
 &"SpottedJewelweed":"Spotted jewelweed", &"NewEnglandAster":"New England aster",
 &"FlatToppedWhiteAster":"Flat-topped white aster", &"RedOsierDogwood":"Red-osier dogwood",
 &"BottlebrushGrass":"Bottlebrush grass",
 &"WildStrawberry":"Wild strawberry", &"Partridgeberry":"Partridgeberry", &"NorthernSpicebush":"Northern spicebush",
 &"MountainWoodsorrel":"Mountain woodsorrel",
 &"RockPolypody":"Rock polypody",
 &"BluebeadLily":"Bluebead lily",
 &"IntermediateWoodFern":"Intermediate wood fern",
 &"AmericanMountainAsh":"American mountain-ash",
 &"Hobblebush":"Hobblebush",
 &"StripedMaple":"Striped maple",
 &"CanadaMayflower":"Canada mayflower",
 &"PaintedTrillium":"Painted trillium",
 &"RedTrillium":"Red trillium",
 &"CinnamonFern":"Cinnamon fern",
 &"Pickerelweed":"Pickerelweed", &"Spatterdock":"Spatterdock", &"NorthernPipewort":"Northern pipewort",
 &"WildCelery":"Wild celery", &"Stonewort":"Stonewort", &"FragrantWaterLily":"Fragrant water lily", &"Watershield":"Watershield",
 &"CommonBladderwort":"Common bladderwort",
 &"BroadleafArrowhead":"Broadleaf arrowhead", &"CommonDuckweed":"Common duckweed",
 &"GiantBurReed":"Giant bur-reed", &"WaterStargrass":"Water stargrass", &"LargeLeafPondweed":"Large-leaf pondweed",
 &"CommonWaterweed":"Common waterweed", &"Coontail":"Coontail",
 &"ScouringRush":"Scouring rush", &"AmericanWaterWillow":"American water-willow",
 &"LittleBluestem":"Little bluestem", &"CommonMilkweed":"Common milkweed",
 &"ButterflyWeed":"Butterfly weed",
 &"VirginiaMountainMint":"Virginia mountain mint", &"WhiteTurtlehead":"White turtlehead",
 &"MountainSandwort":"Mountain sandwort", &"ThreeToothedCinquefoil":"Three-toothed cinquefoil",
 &"BogBilberry":"Bog bilberry",
 &"KalmsLobelia":"Kalm's lobelia", &"SmallWhiteLadysSlipper":"Small white lady's slipper",
 &"ShowyLadysSlipper":"Showy lady's slipper",
 &"ShrubbyCinquefoil":"Shrubby cinquefoil",
 &"RamsHeadLadysSlipper":"Ram's-head lady's slipper",
 &"FenGrassOfParnassus":"Fen grass-of-Parnassus",
 &"TuberousGrassPink":"Tuberous grass-pink",
 &"SpottedJoePyeWeed":"Spotted Joe-Pye weed",
 &"CommonButtonbush":"Common buttonbush",
 &"WildBergamot":"Wild bergamot",
 &"CommonBoneset":"Common boneset",
 &"PrairieDropseed":"Prairie dropseed",
 &"SmoothBlueAster":"Smooth blue aster",
 &"Harebell":"Harebell",
 &"CrawesSedge":"Crawe's sedge",
 &"TwigRush":"Twig-rush",
 &"BeakedSpikerush":"Beaked spikerush",
 &"VariegatedHorsetail":"Variegated horsetail",
 &"AmericanBasswood":"American basswood", &"SoftstemBulrush":"Softstem bulrush",
 &"NorthernWaterPlantain":"Northern water-plantain", &"BecksWaterMarigold":"Beck's water-marigold",
 &"JackInThePulpit":"Jack-in-the-pulpit", &"BlackChokeberry":"Black chokeberry",
 &"AlleghenyVine":"Allegheny vine", &"PurplePitcherPlant":"Purple pitcher plant",
 &"BogClubmoss":"Bog clubmoss", &"DelicateFernMoss":"Delicate fern moss", &"TawnyCottongrass":"Tawny cottongrass",
 &"YellowStarryFeatherMoss":"Yellow starry feather-moss",
 &"ThreeleafGoldthread":"Threeleaf goldthread",
 &"DwarfRaspberry":"Dwarf raspberry",
 &"RoundLeavedSundew":"Round-leaved sundew", &"SmallCranberry":"Small cranberry", &"Leatherleaf":"Leatherleaf",
 &"BogLaurel":"Bog laurel"
}
const ANIMAL_NAMES := {
 "Chickadee":"Black-capped chickadee", "BorealChickadee":"Boreal chickadee", "Dragonfly":"Common green darner",
 "PaintedTurtle":"Painted turtle", "BankSquirrel":"Eastern gray squirrel",
 "Duck":"Mallard", "Goose":"Canada goose", "Perch":"Yellow perch",
 "CommonLoon":"Common loon",
 "RingBilledGull":"Ring-billed gull",
 "DoubleCrestedCormorant":"Double-crested cormorant",
 "CommonTern":"Common tern",
 "NorthernHarrier":"Northern harrier", "NorthernWaterthrush":"Northern waterthrush", "RedWingedBlackbird":"Red-winged blackbird",
 "PipingPlover":"Piping plover",
 "Shiner":"Golden shiner", "Crawdad":"Virile crayfish", "GreatBlueHeron":"Great blue heron",
 "MarshRamshorn":"Marsh ramshorn",
 "Muskrat":"Muskrat", "TigerSwallowtail":"Eastern tiger swallowtail",
 "CanadianTigerSwallowtail":"Canadian tiger swallowtail",
 "SpottedSalamander":"Spotted salamander", "WaterStrider":"Water strider",
 "FourToedSalamander":"Four-toed salamander", "FourToedSalamanderClutch":"Four-toed salamander",
 "FourToedSalamanderBrooder":"Four-toed salamander",
 "Opossum":"Virginia opossum", "Chipmunk":"Eastern chipmunk", "BlackRatSnake":"Black rat snake",
 "Woodpecker":"Downy woodpecker", "Cricket":"Field cricket", "WaterBug":"Giant water bug",
 "Ant":"Ant", "RolyPoly":"Pill bug", "Earthworm":"Earthworm", "LunaMoth":"Luna moth",
 "CommonEasternBumbleBee":"Common eastern bumble bee", "BeachTigerBeetle":"Hairy-necked tiger beetle",
 "TricoloredBumbleBee":"Tricolored bumble bee",
 "MonarchButterfly":"Monarch butterfly", "WhiteTailedDeer":"White-tailed deer",
 "EbonyJewelwing":"Ebony jewelwing", "BaltimoreCheckerspot":"Baltimore checkerspot", "BaltimoreCheckerspotLarva":"Baltimore checkerspot",
 "EasternCottontail":"Eastern cottontail", "BeltedKingfisher":"Belted kingfisher",
 "GreenFrog":"Green frog", "GreenFrogSpawn":"Green frog", "GoldenRetriever":"Golden retriever", "Fly":"Fly",
 "WoodFrog":"Wood frog", "WoodFrogSpawn":"Wood frog"
}
const OPTIONAL_ANIMAL_NAMES := {
 "cecropia-moth":"Cecropia moth",
 "monarch-butterfly":"Monarch butterfly",
 "robin":"American robin",
 "diamondback-rattlesnake":"Eastern diamondback rattlesnake",
 "AmericanRedSquirrel":"American red squirrel",
 "Coyote":"Coyote",
 "WoodDuck":"Wood duck", "LargemouthBass":"Largemouth bass", "ChannelCatfish":"Channel catfish",
 "NorthernPike":"Northern pike", "RainbowTrout":"Rainbow trout",
 "LadyBeetle":"Lady beetle", "GardenSnail":"Garden snail", "AcornWeevil":"Acorn weevil",
 "WolfSpider":"Wolf spider", "JewelBeetle":"Jewel beetle", "PrayingMantis":"Praying mantis",
 "EasternBluebird":"Eastern bluebird", "NorthernCardinal":"Northern cardinal", "BlueJay":"Blue jay",
 "RedTailedHawk":"Red-tailed hawk",
 "Crow":"Crow", "RedFox":"Red fox", "Raccoon":"Raccoon", "StripedSkunk":"Striped skunk",
 "AmericanMink":"American mink", "BlackBear":"American black bear", "Bobcat":"Bobcat",
 "Groundhog":"Groundhog", "Beaver":"North American beaver", "Porcupine":"North American porcupine",
 "PineMarten":"Pine marten", "Grasshopper":"Grasshopper", "Katydid":"Katydid",
 "BaldEagle":"Bald eagle", "ScreechOwl":"Eastern screech owl", "PileatedWoodpecker":"Pileated woodpecker",
 "RubyThroatedHummingbird":"Ruby-throated hummingbird", "BarnSwallow":"Barn swallow",
 "HoneyBee":"Honey bee", "Cicada":"Cicada",
 "MuteSwan":"Mute swan", "RiverOtter":"North American river otter", "SandhillCrane":"Sandhill crane",
 "Sturgeon":"Sturgeon", "BullMoose":"Moose", "CowMoose":"Moose", "BullElk":"Elk", "CowElk":"Elk",
 "GrayWolf":"Gray wolf", "CanadaLynx":"Canada lynx", "Caribou":"Caribou", "FieldMouse":"Field mouse",
 "HouseCricket":"House cricket", "YellowGardenSpider":"Yellow garden spider",
 "AmericanKestrel":"American kestrel", "BarnOwl":"Barn owl", "PeregrineFalcon":"Peregrine falcon",
 "HouseSparrow":"House sparrow", "Quail":"Quail", "Aphid":"Aphid", "Mosquito":"Mosquito",
 "FoxSquirrel":"Eastern fox squirrel", "RedHeadedWoodpecker":"Red-headed woodpecker"
}
const MAP_LICHEN := &"MapLichen"
const FUNGUS_NAMES := {
 &"TurkeyTail":"Turkey tail", &"OysterMushroom":"Oyster mushroom",
 &"PearShapedPuffball":"Pear-shaped puffball", MAP_LICHEN:"Map lichen"
}

# Stationary species keep their CPU coordinates independent of the renderer.
var lilies := {}
var cells := {}
var fixed_by_species := {}
var animals: Array[Dictionary] = []
var max_width := 0.0
var fixed_count := 0

func _cell(point: Vector3) -> Vector2i:
 return Vector2i(floori(point.x/CELL_SIZE),floori(point.z/CELL_SIZE))

func add_plant(species: StringName, base: Vector3, height: float, width: float) -> void:
 _add_fixed(PLANT_NAMES[species],base,height,width)
 if species==&"FragrantWaterLily":
  var cell := _cell(base)
  if not lilies.has(cell):lilies[cell]=[]
  lilies[cell].append(Vector3(base.x,base.z,width))

# Floating cover uses the same local coordinates as the plant sightings.
# Check the span from the back of the shell to the nose, including the
# edge of the next cell when a leaf straddles a cell boundary.
func lily_cover(point: Vector3, facing: Vector3, size: float) -> float:
 if lilies.is_empty():return 0.
 var at := Vector2(point.x,point.z)
 var forward := Vector2(facing.x,facing.z)*size
 var margin := .42+.52*size
 var start := _cell(point-Vector3.ONE*margin)
 var end := _cell(point+Vector3.ONE*margin)
 var gap := INF
 for z in range(start.y,end.y+1):
  for x in range(start.x,end.x+1):
   var cell := Vector2i(x,z)
   if not lilies.has(cell):continue
   for leaf: Vector3 in lilies[cell]:
    var center := Vector2(leaf.x,leaf.y)
    var nearest := Geometry2D.get_closest_point_to_segment(center,at-forward*.136,at+forward*.276)
    gap = minf(gap,nearest.distance_to(center)-leaf.z)
 return 1.-smoothstep(.065*size,.205*size,gap)

func add_fungus(species: StringName, base: Vector3, height: float, width: float) -> void:
 _add_fixed(FUNGUS_NAMES[species],base,height,width)

func add_animal_trace(species: StringName, base: Vector3, height: float, width: float) -> void:
 _add_fixed(ANIMAL_NAMES[String(species)],base,height,width)

func _add_fixed(common: String, base: Vector3, height: float, width: float) -> void:
 max_width = maxf(max_width,width)
 var cell := _cell(base)
 if not cells.has(cell):
  cells[cell] = []
 fixed_count += 1
 var plant := {"name":common,"base":base,"height":height,"width":width,"id":-fixed_count}
 cells[cell].append(plant)
 if not fixed_by_species.has(common):
  fixed_by_species[common] = []
 fixed_by_species[common].append(plant)

func add_animals(entries: Array[Dictionary]) -> void:
 animals.append_array(entries)

func add_batch(species: StringName, transforms: Array, bounds: AABB, tree: bool = false) -> void:
 var width := .36 if tree else minf(.39,maxf(bounds.size.x,bounds.size.z)*.35)
 var lower := bounds.position.y if species==&"CommonBladderwort" else 0.0
 var height := (bounds.end.y-lower)*(.74 if tree else 1.0)
 for pose: Transform3D in transforms:
  add_plant(species,pose*(Vector3.UP*lower),height*pose.basis.y.length(),width*pose.basis.x.length())

func nearest(point: Vector3, origin: Vector3, radius: float, seen: Dictionary) -> String:
 var distances := near_distances(point,origin,radius,seen)
 var distance := radius*radius
 var best := ""
 for species: String in distances:
  if distances[species]<distance:
   distance = distances[species]
   best = species
 return best

func nearby(point: Vector3, origin: Vector3, radius: float) -> Array[String]:
 var distances := near_distances(point,origin,radius)
 var names: Array[String] = []
 names.assign(distances.keys())
 names.sort_custom(func(a: String,b: String) -> bool:
  return a.naturalnocasecmp_to(b)<0 if distances[a]==distances[b] else distances[a]<distances[b])
 return names

func near_distances(point: Vector3, origin: Vector3, radius: float, seen: Dictionary = {}) -> Dictionary:
 var distances := {}
 for sighting in nearby_subjects(point,origin,radius,seen):
  var species: String = sighting.subject.name
  var gap: float = sighting.gap
  if gap<float(distances.get(species,INF)):
   distances[species] = gap
 return distances

func nearby_subjects(point: Vector3, origin: Vector3, radius: float, seen: Dictionary = {}) -> Array[Dictionary]:
 var reach := Vector3.ONE*(radius+max_width)
 var start := _cell(point-reach)
 var finish := _cell(point+reach)
 var limit := radius*radius
 var sightings: Array[Dictionary] = []
 for z in range(start.y,finish.y+1):
  for x in range(start.x,finish.x+1):
   for plant: Dictionary in cells.get(Vector2i(x,z),[]):
    if seen.has(plant.name):
     continue
    var base: Vector3 = plant.base
    var horizontal := maxf(0.0,Vector2(point.x-base.x,point.z-base.z).length()-float(plant.width))
    var height := point.y-clampf(point.y,base.y,base.y+float(plant.height))
    var gap := horizontal*horizontal+height*height
    if gap<limit:
     sightings.append({"id":plant.id,"subject":plant,"gap":gap})
 var world_position := point+origin
 for animal in animals:
  var subject: Node3D = animal.node
  if seen.has(animal.name) or not _animal_visible(subject):
   continue
  var at := subject.global_position+Vector3.UP*float(animal.center)
  var gap := world_position.distance_squared_to(at)
  if gap<limit:
   sightings.append({"id":subject.get_instance_id(),"subject":animal,"gap":gap})
 return sightings

func has_subject(common: String) -> bool:
 if fixed_by_species.has(common):
  return true
 for animal in animals:
  if animal.name==common and _animal_visible(animal.node):
   return true
 return false

func nearest_position(common: String, point: Vector3, world: Node3D) -> Variant:
 var best: Variant = null
 var best_gap := INF
 var local := world.to_local(point)
 for plant: Dictionary in fixed_by_species.get(common,[]):
  var base: Vector3 = plant.base
  var offset := Vector2(local.x-base.x,local.z-base.z).limit_length(float(plant.width))
  var contact := Vector3(base.x+offset.x,clampf(local.y,base.y,base.y+float(plant.height)),base.z+offset.y)
  var position := world.to_global(contact)
  var gap := point.distance_squared_to(position)
  if gap<best_gap:
   best = position
   best_gap = gap
 for animal in animals:
  if animal.name!=common or not _animal_visible(animal.node):
   continue
  var position: Vector3 = animal.node.global_position+Vector3.UP*float(animal.center)
  var gap := point.distance_squared_to(position)
  if gap<best_gap:
   best = position
   best_gap = gap
 return best

func _animal_visible(subject: Variant) -> bool:
 return is_instance_valid(subject) and subject.is_visible_in_tree()

static func animal_name(species: String) -> String:
 return ANIMAL_NAMES.get(species,OPTIONAL_ANIMAL_NAMES.get(species,""))

static func all_species() -> Array[String]:
 var unique := {}
 for name: String in PLAYABLE_FROGS+REFERENCE_PLANTS:
  unique[name] = true
 for names: Dictionary in [PLANT_NAMES,ANIMAL_NAMES,OPTIONAL_ANIMAL_NAMES,FUNGUS_NAMES]:
  for name in names.values():
   unique[name] = true
 var result: Array[String] = []
 result.assign(unique.keys())
 result.sort()
 return result

static func category(species: String) -> String:
 if species=="Stonewort":
  return "Alga"
 if PLANT_NAMES.find_key(species)!=null or species in REFERENCE_PLANTS:
  return "Plant"
 if FUNGUS_NAMES.find_key(species)!=null:
  return "Fungus"
 return "Animal"

static func read_catalog(path: String) -> Dictionary:
 if not FileAccess.file_exists(path):
  return {}
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
 if data is Dictionary and data.get("version")==1 and data.get("entries") is Dictionary:
  var notes: Variant = data.get("optional_entries")
  if notes is Dictionary:
   return data.entries.merged(notes)
  return data.entries
 return {}

static func photo_texture(filename: String, local: bool) -> Texture2D:
 if filename.is_empty() or not filename.is_valid_filename() or filename.contains(":"):
  return null
 if filename.get_extension().to_lower() not in ["jpg","jpeg","png","webp"]:
  return null
 if not local:
  var bundled := PHOTO_FOLDER+filename
  return load(bundled) as Texture2D if ResourceLoader.exists(bundled,"Texture2D") else null
 var file := FileAccess.open(LOCAL_FOLDER+"photos/"+filename,FileAccess.READ)
 if file==null or file.get_length()>4*1024*1024:
  return null
 var bytes := file.get_buffer(file.get_length())
 var image := Image.new()
 var error := ERR_FILE_UNRECOGNIZED
 match filename.get_extension().to_lower():
  "jpg","jpeg":error = image.load_jpg_from_buffer(bytes)
  "png":error = image.load_png_from_buffer(bytes)
  "webp":error = image.load_webp_from_buffer(bytes)
 if error!=OK or image.is_empty():
  return null
 var dimensions := image.get_size()
 if maxi(dimensions.x,dimensions.y)>1200:
  var resized := Vector2i(Vector2(dimensions)*1200.0/maxi(dimensions.x,dimensions.y))
  image.resize(maxi(1,resized.x),maxi(1,resized.y),Image.INTERPOLATE_LANCZOS)
 return ImageTexture.create_from_image(image)
