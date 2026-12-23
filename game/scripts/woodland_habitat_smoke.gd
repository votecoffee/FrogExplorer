extends SceneTree

const Habitats = preload("res://scripts/woodland_habitats.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const Trees = preload("res://scripts/woodland_trees.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const SummitPlants = preload("res://scripts/woodland_summit_plants.gd")
const Fen = preload("res://scripts/woodland_fen.gd")
const Gorge = preload("res://scripts/woodland_gorge.gd")
const Trails = preload("res://scripts/woodland_trails.gd")
const Bumblebee = preload("res://scripts/woodland_bumblebee.gd")

var game: Node3D
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 _run.call_deferred()

func _check(passed: bool, description: String) -> void:
 checks += 1
 if not passed:
  failures.append(description)

func _site_medium() -> void:
 # The local origin is translated in the real game when maps are staged.
 var map := Node3D.new()
 map.position = Vector3(40,7,-60)
 root.add_child(map)
 var habitats := Habitats.new()
 habitats.world = map
 habitats.bed_at = func(point: Vector2) -> float: return -.45 if point.y<1.0 and point.x>1.4 and point.x<1.8 else .12
 habitats.water_at = func(point: Vector2) -> float: return .32 if point.y<1.0 and point.x>1.4 and point.x<1.8 else -INF
 habitats.terrain_at = func(point: Vector2) -> Transform3D:
  return Transform3D(Basis.IDENTITY,Vector3(point.x,habitats.bed_at.call(point),point.y))
 habitats.register_polygon(&"test_meadow","meadow",PackedVector2Array([
  Vector2(-1,-1),Vector2(6,-1),Vector2(6,6),Vector2(4,6),Vector2(4,2),Vector2(2,2),Vector2(2,6),Vector2(-1,6)]))
 var rabbit := Node3D.new()
 rabbit.position = Vector3(1.0,.12,.5)
 map.add_child(rabbit)
 var resident := {"node":rabbit,"species":"EasternCottontail"}
 habitats.update(resident)
 rabbit.position = Vector3(2.3,.30,.5)
 habitats.update(resident)
 _check(rabbit.position.x<1.21 and rabbit.position.x>1.14 and absf(rabbit.position.y-.30)<.015
  and rabbit.get_meta("habitat_type")=="meadow", "A rabbit stops before a flooded strip, preserving hop height and its assigned meadow")
 rabbit.position = Vector3(1.0,.20,4.0)
 habitats.update(resident)
 rabbit.position = Vector3(5.0,.20,4.0)
 habitats.update(resident)
 _check(rabbit.position.x>1.92 and rabbit.position.x<2.001 and rabbit.get_meta("habitat_id")==&"test_meadow",
  "Two points inside a concave meadow cannot be connected by hopping across the habitat boundary")
 var fly := Node3D.new()
 fly.position = Vector3(1.6,-1.0,.5)
 map.add_child(fly)
 var darner := {"node":fly,"species":"Dragonfly"}
 habitats.update(darner)
 _check(fly.position.y>=.419 and is_equal_approx(fly.position.x,1.6),
  "The dragonfly can cross water and holds clearance above the local water surface")
 var strider := Node3D.new()
 strider.position = Vector3(1.6,-.4,.5)
 map.add_child(strider)
 var skater := {"node":strider,"species":"WaterStrider"}
 habitats.update(skater)
 strider.position = Vector3(2.1,.35,.5)
 habitats.update(skater)
 _check(strider.position.x<1.801 and absf(strider.position.y-.32)<.05,
  "A water strider stays on the pool surface as its route reaches dry ground")
 # Drop the callback retaining the test habitat before destroying the fixture.
 habitats.terrain_at = Callable()
 map.free()

func _pond_meadow(map: WoodlandWorld) -> void:
 const Vegetation = WoodlandWorld.WoodlandVegetation
 var limits := {"Little bluestem":60,"Common milkweed":18,"Butterfly weed":12}
 for name: String in limits:
  var specimens: Array = map.field_guide.fixed_by_species.get(name,[])
  var correctly_planted := true
  var meadow_count := 0
  for specimen: Dictionary in specimens:
   var foot: Vector3 = specimen.base
   var world_foot := map.to_global(foot)
   var region := map.wildlife_habitats.region_at(Vector2(foot.x,foot.z))
   if region in [&"ontario_backshore_meadow",Landforms.OAK_OPENING,Landforms.RIDGE_MEADOW]:
    continue
   meadow_count += 1
   correctly_planted = correctly_planted and region==&"pond_meadow" and foot.y>=.04
   correctly_planted = correctly_planted and not is_finite(map.water_level_at(world_foot.x,world_foot.z))
  _check(correctly_planted and meadow_count>=int(limits[name]) and map.field_guide.has_subject(name),
   "%s grows in dry pond meadow drifts and can be found in the Field Guide (%d plants)" % [name,meadow_count])
 var center := Vegetation.SWALE_CENTER
 var bottom: Transform3D = map.vegetation.surface_at.call(center)
 var low_side: Transform3D = map.vegetation.surface_at.call(center-Vector2(0,.93))
 var high_side: Transform3D = map.vegetation.surface_at.call(center+Vector2(0,.93))
 var bottom_world := map.to_global(bottom.origin)
 _check(bottom.origin.y+.045<minf(low_side.origin.y,high_side.origin.y)
  and not is_finite(map.water_level_at(bottom_world.x,bottom_world.z)),
  "The meadow has a shallow ground depression with no standing water")
 for name: String in ["Virginia mountain mint","White turtlehead"]:
  var specimens: Array = map.field_guide.fixed_by_species.get(name,[])
  var meadow_count := 0
  var follows_swale := true
  for specimen: Dictionary in specimens:
   var foot: Vector3 = specimen.base
   var point := Vector2(foot.x,foot.z)
   if map.wildlife_habitats.region_at(point)!=&"pond_meadow":
    continue
   meadow_count += 1
   follows_swale = follows_swale and Vegetation.swale_weight(point)>=.49
  _check(follows_swale and meadow_count>=12 and map.field_guide.has_subject(name),
   "%s grows in the swale and is discoverable in the Field Guide (%d plants)" % [name,meadow_count])

func _woodland() -> void:
 var map: WoodlandWorld = game.woodland
 _vernal_start(map)
 _vernal_wood_frogs(map)
 _pond_meadow(map)
 _regional_landscapes(map)
 const Creek = WoodlandWorld.WoodlandCreek
 var index = map.wildlife_habitats
 _check(index.region_at(Vector2.ZERO)==&"pond_marsh" and index.region_at(Vector2(0,4.35))==&"pond_meadow"
  and index.region_at(Vector2(64,-19))==&"woodland_lakeshore" and index.region_at(Vector2(-40,-26))==&"hardwood_forest",
  "Woodland Pond resolves named marsh, meadow, lakeshore and forest areas")
 var creek_x := 31.35
 var creek_center := Vector2(creek_x,Creek.center(creek_x))
 var inlet := Vector2(Creek.MOUTH-.25,Creek.center(Creek.MOUTH-.25))
 _check(index.region_at(creek_center)==&"woodland_creek"
  and index.region_at(creek_center+Vector2(0,Creek.width(creek_x)*1.42))==&"woodland_creek"
  and index.region_at(creek_center+Vector2(0,Creek.width(creek_x)*2.0))!=&"woodland_creek"
  and index.region_at(inlet)==&"woodland_lakeshore",
  "The creek habitat follows both banks and gives way to the lake at the inlet")
 var creek_striders: Array[Node3D] = []
 var creek_starts: Array[Vector3] = []
 for actor in map.visitors.striders:
  var subject: Node3D = actor.node
  if subject.get_meta("habitat_id", &"")==&"woodland_creek":
   creek_striders.append(subject)
   creek_starts.append(subject.global_position)
 var creek_surface_ok := true
 var creek_movement := {}
 var land_ok := true
 var land_issues := {}
 var flyers_ok := true
 var swimmers_ok := true
 var residents_ok := true
 var rabbit_moves := false
 var squirrel_forages := false
 var dragonfly_skims := false
 var seen := {}
 var monarch: Dictionary = map.small_fauna.butterflies[0]
 var flower_stops: PackedVector3Array = monarch.get("nectar_stops",PackedVector3Array())
 var pink: PackedVector3Array = map.vegetation.meadow_flowers.get(Plants.COMMON_MILKWEED,PackedVector3Array())
 var orange: PackedVector3Array = map.vegetation.meadow_flowers.get(Plants.BUTTERFLY_WEED,PackedVector3Array())
 var visited_flowers := {}
 var in_flight := false
 var squirrel: Node3D = map.wildlife.squirrel
 var rabbit: Node3D = map.edge_fauna.rabbits[3].node
 var first := rabbit.position
 for tick in 490:
  var elapsed := float(tick)*.125
  for herd in [map.wildlife,map.lake_wildlife,map.visitors,map.land_fauna,map.small_fauna,map.edge_fauna]:
   herd._process(.125)
  if flower_stops.size()==2:
   var pose: Vector3 = monarch.node.position
   var wing: Node3D = monarch.wings[1]
   for stop in flower_stops.size():
    if pose.distance_to(flower_stops[stop]+Vector3.UP*.018)<.025 and wing.rotation.z>.92:
     visited_flowers[stop] = true
   in_flight = in_flight or (pose.distance_to(flower_stops[0])>.25
    and pose.distance_to(flower_stops[1])>.25 and wing.rotation.z<.5)
  for strider_index in creek_striders.size():
   var strider := creek_striders[strider_index]
   var at := strider.global_position
   var surface := map.water_level_at(at.x,at.z)
   creek_surface_ok = creek_surface_ok and strider.is_visible_in_tree() and is_finite(surface) and absf(at.y-surface-.013)<.018
   if at.distance_to(creek_starts[strider_index])>.20:
    creek_movement[strider] = true
  map.frog_life.pose_at(elapsed*15.0)
  map.draw_flies(elapsed)
  for resident in map.field_guide.animals:
   var subject: Node3D = resident.node
   if not subject.is_visible_in_tree():
    continue
   var at := subject.global_position
   var surface := map.water_level_at(at.x,at.z)
   var species: String = resident.species
   seen[species] = true
   residents_ok = residents_ok and subject.has_meta("habitat_id")
   var profile: Array = Habitats.MOVEMENT.get(species,[Habitats.Medium.SHORE,0.0])
   match profile[0]:
    Habitats.Medium.LAND:
     var dry := not is_finite(surface)
     for direction: Vector2 in Habitats.LAND_EDGES:
      var offset := direction*float(profile[1])
      dry = dry and not is_finite(map.water_level_at(at.x+offset.x,at.z+offset.y))
     land_ok = land_ok and dry
     if not dry and not land_issues.has(subject.name):
      land_issues[subject.name] = at
    Habitats.Medium.AIR:
     flyers_ok = flyers_ok and (not is_finite(surface) or at.y>=surface+float(profile[1])-.001)
    Habitats.Medium.WATER,Habitats.Medium.SURFACE,Habitats.Medium.SUBMERGED,Habitats.Medium.BED:
     swimmers_ok = swimmers_ok and is_finite(surface)
   if species=="Dragonfly" and is_finite(surface) and at.y>surface+.09:
    dragonfly_skims = true
  rabbit_moves = rabbit_moves or first.distance_to(rabbit.position)>.2
  var acorn: Node3D = map.wildlife.get_node("ShoreAcorn")
  squirrel_forages = squirrel_forages or squirrel.position.distance_to(acorn.position)<.23
 _check(residents_ok and seen.size()>=28, "The live woodland's visible NPCs have a named habitat")
 _check(land_ok, "Rabbits, deer and woodland ground fauna stay dry throughout their real patrols: %s" % str(land_issues))
 _check(rabbit_moves, "The lakeshore rabbit still moves on dry ground: %s → %s" % [str(first),str(rabbit.position)])
 _check(flyers_ok and dragonfly_skims, "Flying insects can cross the pond and remain above its surface")
 _check(swimmers_ok, "Fish, waterfowl, water bugs and striders remain over water")
 _check(flower_stops.size()==2 and pink.has(flower_stops[0]) and orange.has(flower_stops[1])
  and monarch.node.get_meta("habitat_id")==&"pond_meadow" and visited_flowers.size()==2 and in_flight,
  "The meadow monarch flies between and settles on actual common milkweed and butterfly weed flower heads")
 _check(creek_striders.size()==3 and creek_surface_ok and creek_movement.size()==creek_striders.size()
  and absf(creek_starts[0].y-creek_starts[1].y)>.25,
  "Three striders patrol at the local surface of separate creek reaches at different elevations")
 _check(squirrel_forages, "The shoreline squirrel can still reach its acorn")
 _pollinator_forage(map)
 _wetland_darners(map)
 _coastal_waterfowl(map)
 _barrier_beach_gulls(map)
 _rocky_perch_cormorants(map)
 _nearshore_terns(map)
 _backshore_meadow(map)
 _quiet_shore_plover(map)
 _dune_cottonwoods(map)
 _shore_flowers(map)
 _pickerel_reproductive_forms(map)
 _arrowhead_reproductive_forms(map)
 _cardinal_flower_stages(map)
 _spatterdock_stages(map)
 _stargrass_stages(map)
 _wild_celery_reproductive_forms(map)
 _duckweed_colony_forms(map)
 _waterweed_growth_forms(map)
 _coontail_reproductive_forms(map)
 _pondweed_waterline_forms(map)
 _bulrush_reproductive_forms(map)
 _bur_reed_reproductive_forms(map)
 _plantain_reproductive_forms(map)
 _aster_flower_and_seed_heads(map)
 _wetland_seed_heads(map)
 _woodland_understory_forms(map)
 _meadow_nectar_surfaces(map)
 _ridge_ecology(map)
 _northern_expansion(map)
 _mountain_cove(map)
 _mountain_meadow(map)
 _woodland_edge_grass(map)
 _summit_plants(map)
 _summit_map_lichen(map)
 _tree_surfaces(map)
 _hemlock_forms(map)
 _white_pine_forms(map)
 _white_cedar_forms(map)
 _white_oak_forms(map)
 _maple_forms(map)
 _red_maple_leaves(map)
 _sugar_maple_leaves(map)
 _beech_forms(map)
 _basswood_forms(map)
 _hickory_forms(map)
 _sycamore_forms(map)
 _tulip_tree_forms(map)
 _peeling_bark(map)
 _close_tree_shoots(map)
 _crown_lod(map)

func _shore_flowers(map: WoodlandWorld) -> void:
 var iris := map.vegetation.get_node_or_null(String(Plants.IRIS)) as MultiMeshInstance3D
 var marigold := map.vegetation.get_node_or_null(String(Plants.MARIGOLD)) as MultiMeshInstance3D
 var cardinal := map.vegetation.get_node_or_null(String(Plants.CARDINAL)) as MultiMeshInstance3D
 var pickerel := map.get_node_or_null("WoodlandExpansion/AquaticPlants/SmallPond/Pickerelweed") as MultiMeshInstance3D
 _check(iris!=null and marigold!=null and cardinal!=null and pickerel!=null,
  "The four remodeled shoreline flowers grow in the live pond scene")
 if iris==null or marigold==null or cardinal==null or pickerel==null:
  return
 var iris_uv: PackedVector2Array = iris.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 var fall_vertices := 0
 for uv in iris_uv:
  if uv.y<=-4.0:
   fall_vertices += 1
 _check(fall_vertices>=250,"The blue flag has marked fall surfaces distinct from its leaves and standards")
 var marigold_mesh: Array = marigold.multimesh.mesh.surface_get_arrays(0)
 var leaf_uv: PackedVector2Array = marigold_mesh[Mesh.ARRAY_TEX_UV2]
 var vertices: PackedVector3Array = marigold_mesh[Mesh.ARRAY_VERTEX]
 var joints := PackedVector3Array()
 var stems := PackedVector3Array()
 for index in vertices.size():
  if leaf_uv[index].is_equal_approx(Vector2(.5,.41)):
   joints.append(vertices[index])
  elif leaf_uv[index].y<0.0:
   stems.append(vertices[index])
 var attached := joints.size()>=8
 for joint in joints:
  var contact := false
  for point in stems:
   if point.distance_squared_to(joint)<.003*.003:
    contact = true
    break
  attached = attached and contact
 _check(attached,"The marsh marigold's leaf blades connect to their petioles")
 var emerged := true
 var specimens: Array = map.field_guide.fixed_by_species.get("Pickerelweed",[])
 for specimen: Dictionary in specimens:
  var foot := map.to_global(specimen.base)
  var water := map.water_level_at(foot.x,foot.z)
  emerged = emerged and is_finite(water) and foot.y+specimen.height>water+.10
 _check(not specimens.is_empty() and emerged,"Pickerelweed spikes rise above the water in all existing beds")

func _pickerel_reproductive_forms(map: WoodlandWorld) -> void:
 var beds := map.get_node(^"WoodlandExpansion/AquaticPlants")
 var ready := true
 for pond: Node in beds.get_children():
  for stage in 3:
   var label := String(Plants.PICKEREL) if stage==0 else "%s_%d"%[Plants.PICKEREL,stage+1]
   var batch := pond.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    ready = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var coordinates: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var buds := false
   var flowers := false
   var fruit := false
   var guides := false
   for uv in coordinates:
    buds = buds or is_equal_approx(uv.y,Plants.PICKEREL_BUD_UV)
    flowers = flowers or is_equal_approx(uv.y,Plants.PICKEREL_LOBE_UV)
    fruit = fruit or is_equal_approx(uv.y,Plants.PICKEREL_FRUIT_UV)
    guides = guides or (uv.y>=Plants.PICKEREL_GUIDE_UV-.001 and uv.y<=Plants.PICKEREL_GUIDE_UV+.101)
   var grips: PackedVector3Array = mesh.get_meta("darner_grips",PackedVector3Array())
   ready = ready and material!=null and material.get_shader_parameter("pickerelweed")
   ready = ready and buds==(stage<2) and flowers==buds and guides==flowers and fruit==(stage>0)
   ready = ready and grips.size()==2
   for grip in grips:
    var nearest := INF
    for point in points:
     nearest = minf(nearest,point.distance_squared_to(grip))
    ready = ready and nearest<.033*.033
 _check(ready,"Both water bodies grow pickerelweed buds, marked flowers and mature fruit with stalk perches for darners")


func _arrowhead_reproductive_forms(map: WoodlandWorld) -> void:
 var beds := map.get_node(^"WoodlandExpansion/AquaticPlants")
 var forms_ready := true
 for shore: Node in beds.get_children():
  for stage in 3:
   var label := String(Plants.ARROWHEAD) if stage==0 else "%s_%d"%[Plants.ARROWHEAD,stage+1]
   var batch := shore.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    forms_ready = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var coordinates: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var lowest_stamen := INF
   var highest_carpel := -INF
   var highest_fruit := -INF
   for i in coordinates.size():
    var uv := coordinates[i].y
    if is_equal_approx(uv,Plants.ARROWHEAD_STAMEN_UV):
     lowest_stamen = minf(lowest_stamen,vertices[i].y)
    elif is_equal_approx(uv,Plants.ARROWHEAD_CARPEL_UV):
     highest_carpel = maxf(highest_carpel,vertices[i].y)
    elif is_equal_approx(uv,Plants.ARROWHEAD_ACHENE_UV):
     highest_fruit = maxf(highest_fruit,vertices[i].y)
   forms_ready = forms_ready and material!=null and material.get_shader_parameter("arrowhead_leaf")
   forms_ready = forms_ready and is_finite(highest_carpel)==(stage==0)
   forms_ready = forms_ready and is_finite(lowest_stamen)==(stage==1)
   forms_ready = forms_ready and is_finite(highest_fruit)==(stage>0)
   if stage==1:
    forms_ready = forms_ready and highest_fruit<lowest_stamen
 _check(forms_ready,"Broadleaf arrowhead opens lower pistillate whorls first, then upper staminate flowers above developing fruit")
 var plants: Array = map.field_guide.fixed_by_species.get("Broadleaf arrowhead",[])
 var emerged := not plants.is_empty()
 for plant: Dictionary in plants:
  var foot := map.to_global(plant.base)
  var water := map.water_level_at(foot.x,foot.z)
  emerged = emerged and is_finite(water) and foot.y+plant.height>water+.10
 _check(emerged,"Broadleaf arrowhead stalks emerge above the water in every existing bed")

func _cardinal_flower_stages(map: WoodlandWorld) -> void:
 var ready := map.field_guide.has_subject("Cardinal flower")
 for stage in 3:
  var label := String(Plants.CARDINAL) if stage==0 else "%s_%d"%[Plants.CARDINAL,stage+1]
  var batch := map.vegetation.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if batch==null or batch.multimesh.instance_count==0:
   ready = false
   continue
  var material := batch.material_override as ShaderMaterial
  var uv2: PackedVector2Array = batch.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var petals := false
  var anthers := false
  var capsules := false
  var valves := false
  var seeds := false
  for uv in uv2:
   petals = petals or (uv.y>=Plants.CARDINAL_PETAL_UV-.001 and uv.y<=Plants.CARDINAL_PETAL_UV+.101)
   anthers = anthers or is_equal_approx(uv.y,Plants.CARDINAL_ANTHER_UV)
   capsules = capsules or is_equal_approx(uv.y,Plants.CARDINAL_CAPSULE_UV)
   valves = valves or is_equal_approx(uv.y,Plants.CARDINAL_VALVE_UV)
   seeds = seeds or is_equal_approx(uv.y,Plants.CARDINAL_SEED_UV)
  ready = ready and material!=null and material.get_shader_parameter("cardinal_flower")
  ready = ready and petals==(stage<2) and petals==anthers and capsules==(stage>0)
  ready = ready and valves==(stage==2) and seeds==valves
 _check(ready,"Shoreline cardinal flowers have scarlet blooms, forming capsules and split seed valves")

func _spatterdock_stages(map: WoodlandWorld) -> void:
 var beds := map.get_node(^"WoodlandExpansion/AquaticPlants")
 var flourishing := map.field_guide.has_subject("Spatterdock")
 var waterline := true
 for shore: Node in beds.get_children():
  for stage in 3:
   var label := String(Plants.SPATTERDOCK) if stage==0 else "%s_%d"%[Plants.SPATTERDOCK,stage+1]
   var batch := shore.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    flourishing = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var coordinates: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var bud := false
   var disk := false
   var fruit := false
   var submerged := false
   var floating := 0
   for i in coordinates.size():
    var uv := coordinates[i].y
    var point := points[i]
    if uv>=0.0 and uv<=1.001:
     floating += 1
     waterline = waterline and point.y>.014 and point.y<.045
    elif uv>=Plants.SPATTERDOCK_SUBMERGED_UV:
     submerged = submerged or point.y<-.20
    bud = bud or is_equal_approx(uv,Plants.SPATTERDOCK_BUD_UV)
    disk = disk or is_equal_approx(uv,Plants.SPATTERDOCK_DISK_UV)
    fruit = fruit or is_equal_approx(uv,Plants.SPATTERDOCK_FRUIT_UV)
   for index in batch.multimesh.instance_count:
    var placement := batch.multimesh.get_instance_transform(index)
    var base := batch.to_global(placement.origin)
    waterline = waterline and absf(base.y-map.water_level_at(base.x,base.z))<.001
   flourishing = flourishing and material!=null and material.get_shader_parameter("spatterdock_leaf")
   flourishing = flourishing and disk and bud==(stage==1) and fruit==(stage==2) and submerged==(stage<2)
   waterline = waterline and floating>0 and material!=null and material.get_shader_parameter("water_wave_scale")>0.0
 _check(flourishing,"Spatterdock has buds, open disks, ribbed fruit and occasional underwater blades in both water bodies")
 _check(waterline,"Spatterdock pads hug the water and follow the same waves as the surrounding surface")

func _stargrass_stages(map: WoodlandWorld) -> void:
 var beds := map.get_node(^"WoodlandExpansion/AquaticPlants")
 var parts := map.field_guide.has_subject("Water stargrass")
 var waterline := true
 for pool in ["SmallPond","WoodlandLake"]:
  for stage in 3:
   var label := String(Plants.STARGRASS) if stage==0 else "%s_%d"%[Plants.STARGRASS,stage+1]
   var batch := beds.get_node_or_null(NodePath(pool+"/"+label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    parts = false
    waterline = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var coordinates: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var ribbons := false
   var tepals := false
   var closed := false
   var capsules := false
   for i in coordinates.size():
    var tag := coordinates[i].y
    var height := points[i].y
    if tag>=0.0:
     ribbons = true
     waterline = waterline and height<-.014
    elif is_equal_approx(tag,Plants.STARGRASS_TEPAL_UV):
     tepals = true
     waterline = waterline and height>.063
    elif is_equal_approx(tag,Plants.STARGRASS_CLOSED_UV):
     closed = true
     waterline = waterline and height<-.042
    elif is_equal_approx(tag,Plants.STARGRASS_CAPSULE_UV):
     capsules = true
     waterline = waterline and height<-.042
   parts = parts and ribbons and tepals==(stage<2) and closed==(stage<2) and capsules==(stage==2)
   waterline = waterline and material!=null and material.get_shader_parameter("water_stargrass")
   waterline = waterline and material.get_shader_parameter("underwater_current")
   waterline = waterline and material.get_shader_parameter("water_wave_scale")>0.0
 _check(parts,"Water stargrass has open stars, closed sheaths and capsules across both water bodies")
 _check(waterline,"Water stargrass follows the current with submerged leaves and capsules below open flowers")

func _wild_celery_reproductive_forms(map: WoodlandWorld) -> void:
 var beds := [
  ^"WoodlandExpansion/AquaticPlants/SmallPond",
  ^"WoodlandExpansion/AquaticPlants/WoodlandLake",
  ^"WoodlandExpansion/HabitatPlantBeds/woodland_lakeshore",
  ^"WoodlandExpansion/HabitatPlantBeds/ontario_barrier_bay",
 ]
 var leaves := map.field_guide.has_subject("Wild celery")
 var flowers_and_fruit := true
 for bed: NodePath in beds:
  for variant in 3:
   var label := String(Plants.CELERY) if variant==0 else "%s_%d"%[Plants.CELERY,variant+1]
   var batch := map.get_node_or_null(NodePath(String(bed)+"/"+label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    leaves = false
    flowers_and_fruit = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var middle_band := false
   var margin := false
   var on_surface := false
   var submerged_spathe := false
   var female := false
   var coil := false
   var fruit := false
   for i in positions.size():
    var y := positions[i].y
    var tag := uv[i].y
    if tag>=0.0 and y<-.20:
     middle_band = middle_band or is_equal_approx(uv[i].x,.5)
     margin = margin or uv[i].x<.03
    on_surface = on_surface or (is_equal_approx(tag,Plants.CELERY_MALE_FLOWER_UV) and absf(y)<.013)
    submerged_spathe = submerged_spathe or (is_equal_approx(tag,Plants.CELERY_MALE_SPATHE_UV) and y<-.70)
    female = female or (is_equal_approx(tag,Plants.CELERY_FEMALE_FLOWER_UV) and absf(y)<.021)
    coil = coil or (is_equal_approx(tag,Plants.CELERY_COIL_UV) and y<-.39 and y>-.53)
    fruit = fruit or (is_equal_approx(tag,Plants.CELERY_FRUIT_UV) and y<-.25)
   leaves = leaves and middle_band and margin and material!=null and material.get_shader_parameter("wild_celery")==true
   flowers_and_fruit = flowers_and_fruit and submerged_spathe==(variant==0) and on_surface==submerged_spathe \
    and female==(variant==1) and coil==(variant==2) and fruit==coil
 _check(leaves,"Wild celery grows ribbon leaves with a translucent central band at all four sites")
 _check(flowers_and_fruit,"Wild celery has submerged male spathes, floating flowers and coiled fruit stalks")

func _duckweed_colony_forms(map: WoodlandWorld) -> void:
 var shapes := map.field_guide.has_subject("Common duckweed")
 var colony_variation := true
 for place: String in ["SmallPond","WoodlandLake"]:
  var counts := PackedInt32Array()
  for variant in 3:
   var label := String(Plants.DUCKWEED) if variant==0 else "%s_%d"%[Plants.DUCKWEED,variant+1]
   var batch := map.get_node_or_null("WoodlandExpansion/AquaticPlants/%s/%s"%[place,label]) as MultiMeshInstance3D
   if batch==null:
    shapes = false
    colony_variation = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var vertex: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var fronds := {}
   var undersides := {}
   var joined := false
   var pockets := false
   var roots := false
   var caps := false
   for i in vertex.size():
    var tag := uv[i].y
    var point := vertex[i]
    if is_equal_approx(tag,.43) and point.y>Plants.DUCKWEED_FROND_HEIGHT:
     fronds[point] = true
    elif is_equal_approx(tag,2.43) and point.y<Plants.DUCKWEED_FROND_HEIGHT:
     undersides[point] = true
    pockets = pockets or is_equal_approx(tag,Plants.DUCKWEED_POCKET_UV)
    joined = joined or is_equal_approx(tag,Plants.DUCKWEED_JOIN_UV)
    roots = roots or (is_equal_approx(tag,Plants.DUCKWEED_ROOT_UV) and point.y<-.012)
    caps = caps or (is_equal_approx(tag,Plants.DUCKWEED_ROOT_CAP_UV) and point.y<-.020)
   shapes = shapes and material!=null and material.get_shader_parameter("duckweed_frond")==true
   shapes = shapes and fronds.size()>=70 and fronds.size()==undersides.size() and pockets and joined and roots and caps
   counts.append(fronds.size())
   if variant==1:
    var bounds := mesh.get_aabb()
    colony_variation = colony_variation and bounds.size.x>bounds.size.z*2.0
  colony_variation = colony_variation and counts.size()==3 and counts[0]>counts[1] and counts[1]>counts[2]
 _check(shapes,"Duckweed colonies have two-sided fronds, budding pockets and hanging roots with rounded tips")
 _check(colony_variation,"Pond and lake duckweed include dense clumps, elongated windrows and sparse patches")

func _waterweed_growth_forms(map: WoodlandWorld) -> void:
 var groups := [
  ^"WoodlandExpansion/AquaticPlants/SmallPond",
  ^"WoodlandExpansion/AquaticPlants/WoodlandLake",
  ^"WoodlandExpansion/MountainAndCoastalPlants"
 ]
 var ready := map.field_guide.has_subject("Common waterweed")
 for group: NodePath in groups:
  var bed := map.get_node(group)
  for stage in 3:
   var label := String(Plants.WATERWEED) if stage==0 else "%s_%d"%[Plants.WATERWEED,stage+1]
   var batch := bed.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    ready = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var coordinates: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
   var whorls := false
   var lower_pairs := false
   var roots := false
   var winter_buds := false
   for uv in coordinates:
    whorls = whorls or (uv.y>=0.0 and uv.y<1.0)
    lower_pairs = lower_pairs or uv.y>=Plants.WATERWEED_PAIR_UV
    roots = roots or is_equal_approx(uv.y,Plants.WATERWEED_ROOT_UV)
    winter_buds = winter_buds or (uv.y>=Plants.WATERWEED_BUD_UV and uv.y<Plants.WATERWEED_PAIR_UV)
   ready = ready and whorls and lower_pairs and roots and winter_buds==(stage==2)
   ready = ready and material!=null and material.get_shader_parameter("waterweed_leaf")
   ready = ready and material.get_shader_parameter("underwater_current")
   ready = ready and mesh.get_aabb().end.y<Plants.SUBMERGED_HEIGHTS[Plants.WATERWEED]
 _check(ready,"The pond, lake and bay grow submerged waterweed whorls, node roots and winter buds")

func _coontail_reproductive_forms(map: WoodlandWorld) -> void:
 var shores := [
  ^"WoodlandExpansion/AquaticPlants/SmallPond",
  ^"WoodlandExpansion/AquaticPlants/WoodlandLake",
  ^"WoodlandExpansion/HabitatPlantBeds/ontario_barrier_bay"
 ]
 var ready := map.field_guide.has_subject("Coontail")
 for shore: NodePath in shores:
  var bed := map.get_node(shore)
  for stage in 3:
   var label := String(Plants.COONTAIL) if stage==0 else "%s_%d"%[Plants.COONTAIL,stage+1]
   var batch := bed.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    ready = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
   var teeth := false
   var anthers := false
   var pistil := false
   var fruit := false
   var spines := false
   for uv in tags:
    teeth = teeth or is_equal_approx(uv.y,Plants.COONTAIL_DENTICLE_UV)
    anthers = anthers or is_equal_approx(uv.y,Plants.COONTAIL_ANTHER_UV)
    pistil = pistil or is_equal_approx(uv.y,Plants.COONTAIL_PISTIL_UV)
    fruit = fruit or is_equal_approx(uv.y,Plants.COONTAIL_ACHENE_UV)
    spines = spines or is_equal_approx(uv.y,Plants.COONTAIL_SPINE_UV)
   ready = ready and teeth and anthers==(stage==1) and pistil==anthers
   ready = ready and fruit==(stage==2) and spines==fruit
   ready = ready and material!=null and material.get_shader_parameter("coontail_leaf")
   ready = ready and material.get_shader_parameter("underwater_current")
   ready = ready and material.get_shader_parameter("loose_stems")
   var bounds := mesh.get_aabb()
   ready = ready and bounds.position.y>=-.002 and bounds.end.y<Plants.SUBMERGED_HEIGHTS[Plants.COONTAIL]
 _check(ready,"The pond, lake and bay have rootless coontail with toothed whorls, underwater flowers and spined fruits")

func _pondweed_waterline_forms(map: WoodlandWorld) -> void:
 var beds := map.get_node(^"WoodlandExpansion/AquaticPlants")
 var stages := map.field_guide.has_subject("Large-leaf pondweed")
 var waterline := true
 for shore: Node in beds.get_children():
  for stage in 3:
   var label := String(Plants.PONDWEED) if stage==0 else "%s_%d"%[Plants.PONDWEED,stage+1]
   var batch := shore.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    stages = false
    waterline = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var floating := false
   var submerged := false
   var stipules := false
   var flowers := false
   var fruit := false
   for i in tags.size():
    var uv := tags[i].y
    var height := points[i].y
    if uv>=Plants.PONDWEED_FLOATING_UV:
     floating = true
     waterline = waterline and height>.010 and height<.038
    elif uv>=0.0:
     submerged = true
     waterline = waterline and height<-.035
    elif is_equal_approx(uv,Plants.PONDWEED_STIPULE_UV):
     stipules = true
     waterline = waterline and height<-.049
    elif is_equal_approx(uv,Plants.PONDWEED_FLOWER_UV):
     flowers = true
     waterline = waterline and height>.060
    elif is_equal_approx(uv,Plants.PONDWEED_FRUIT_UV):
     fruit = true
     waterline = waterline and height>.060
   stages = stages and floating and submerged and stipules and flowers==(stage<2) and fruit==(stage==2)
   waterline = waterline and material!=null and material.get_shader_parameter("pondweed_leaf")
   waterline = waterline and material.get_shader_parameter("underwater_current")
   waterline = waterline and material.get_shader_parameter("water_wave_scale")>0.0
 _check(stages,"Large-leaf pondweed has stipules, two leaf forms, flowers and beaked fruit in both water bodies")
 _check(waterline,"Pondweed spikes emerge above the floating leaves while the broad folded blades stay underwater")

func _bulrush_reproductive_forms(map: WoodlandWorld) -> void:
 var sites := [
  ^"WoodlandExpansion/AquaticPlants/SmallPond",
  ^"WoodlandExpansion/AquaticPlants/WoodlandLake",
  ^"WoodlandExpansion/WoodlandWetlands/OpenMarsh",
  ^"WoodlandExpansion/WoodlandWetlands/OpenMarsh/DenseReedBed"
 ]
 var stages := map.field_guide.has_subject("Softstem bulrush")
 var stems := true
 for site: NodePath in sites:
  var stand := map.get_node(site)
  for stage in 3:
   var label := String(Plants.BULRUSH) if stage==0 else "%s_%d"%[Plants.BULRUSH,stage+1]
   var batch := stand.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    stages = false
    stems = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var culm := false
   var sheath := false
   var bract := false
   var scales := false
   var flowers := false
   var nutlets := false
   var bristles := false
   for i in tags.size():
    var tag := tags[i].y
    var height := points[i].y
    if is_equal_approx(tag,Plants.BULRUSH_CULM_UV):
     culm = true
    elif is_equal_approx(tag,Plants.BULRUSH_SHEATH_UV):
     sheath = true
     stems = stems and height<.43
    elif is_equal_approx(tag,Plants.BULRUSH_BRACT_UV):
     bract = true
     stems = stems and height>.90
    elif tag>=Plants.BULRUSH_SCALE_UV or is_equal_approx(tag,Plants.BULRUSH_SPIKE_UV):
     scales = true
     stems = stems and height>.90
    flowers = flowers or is_equal_approx(tag,Plants.BULRUSH_FLOWER_UV)
    nutlets = nutlets or is_equal_approx(tag,Plants.BULRUSH_ACHENE_UV)
    bristles = bristles or is_equal_approx(tag,Plants.BULRUSH_BRISTLE_UV)
   stems = stems and culm and sheath and bract==(stage>0)
   stems = stems and material!=null and material.get_shader_parameter("bulrush_surface")
   stages = stages and scales==(stage>0) and flowers==(stage==1) and nutlets==(stage==2) and bristles==nutlets
 _check(stems,"Softstem bulrush grows round stems with low sheaths and short upper bracts throughout its beds")
 _check(stages,"Marsh and shoreline bulrush beds have overlapping scales, florets and bristled nutlets")

func _bur_reed_reproductive_forms(map: WoodlandWorld) -> void:
 const Bur = Plants.WetlandPlants
 var sites := [
  ^"WoodlandExpansion/AquaticPlants/SmallPond",
  ^"WoodlandExpansion/AquaticPlants/WoodlandLake",
  ^"WoodlandExpansion/HabitatPlantBeds/woodland_lakeshore",
  ^"WoodlandExpansion/MountainAndCoastalPlants",
 ]
 var blades := map.field_guide.has_subject("Giant bur-reed")
 var stages := true
 for site: NodePath in sites:
  for stage in 3:
   var label := String(Plants.BUR_REED) if stage==0 else "%s_%d"%[Plants.BUR_REED,stage+1]
   var batch := map.get_node_or_null(NodePath(String(site)+"/"+label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    blades = false
    stages = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var grips: PackedVector3Array = mesh.get_meta("darner_grips",PackedVector3Array())
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var spine := false
   var edge := false
   var bracts := false
   var bud := false
   var pollen := false
   var ovary := false
   var stigma := false
   var drupe := false
   var beak := false
   var spent := false
   var lowest_female := INF
   var highest_male := -INF
   for i in points.size():
    var y := points[i].y
    var tag := uv[i].y
    if tag>=0.0 and y<.50:
     spine = spine or is_equal_approx(uv[i].x,.5)
     edge = edge or is_zero_approx(uv[i].x)
    bracts = bracts or is_equal_approx(tag,Bur.BUR_BRACT_UV)
    bud = bud or is_equal_approx(tag,Bur.BUR_MALE_BUD_UV)
    pollen = pollen or is_equal_approx(tag,Bur.BUR_ANTHER_UV)
    ovary = ovary or is_equal_approx(tag,Bur.BUR_OVARY_UV)
    stigma = stigma or is_equal_approx(tag,Bur.BUR_STIGMA_UV)
    drupe = drupe or is_equal_approx(tag,Bur.BUR_DRUPE_UV)
    beak = beak or is_equal_approx(tag,Bur.BUR_BEAK_UV)
    spent = spent or is_equal_approx(tag,Bur.BUR_SPENT_UV)
    if is_equal_approx(tag,Bur.BUR_OVARY_UV) or is_equal_approx(tag,Bur.BUR_DRUPE_UV):
     lowest_female = minf(lowest_female,y)
    if is_equal_approx(tag,Bur.BUR_MALE_BUD_UV) or is_equal_approx(tag,Bur.BUR_ANTHER_UV) \
     or is_equal_approx(tag,Bur.BUR_SPENT_UV):
     highest_male = maxf(highest_male,y)
   blades = blades and spine and edge and bracts and grips.size()==2 \
    and material!=null and material.get_shader_parameter("bur_reed")==true
   stages = stages and highest_male>lowest_female+.075 and bud==(stage<2) \
    and pollen==(stage==1) and stigma==pollen and ovary==(stage<2) \
    and drupe==(stage==2) and beak==drupe and spent==(stage>0)
 _check(blades,"Giant bur-reed has keeled strap leaves, ascending bracts and stalk perches across its wetland beds")
 _check(stages,"Bur-reed has upper pollen heads and lower heads with paired stigmas or broad, beaked fruits")

func _plantain_reproductive_forms(map: WoodlandWorld) -> void:
 var sites := [
  ^"WoodlandExpansion/AquaticPlants/SmallPond",
  ^"WoodlandExpansion/AquaticPlants/WoodlandLake",
  ^"WoodlandExpansion/WoodlandWetlands/OpenMarsh"
 ]
 var rosettes := map.field_guide.has_subject("Northern water-plantain")
 var stages := true
 for site: NodePath in sites:
  var bed := map.get_node(site)
  for stage in 3:
   var label := String(Plants.WATER_PLANTAIN) if stage==0 else "%s_%d"%[Plants.WATER_PLANTAIN,stage+1]
   var batch := bed.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    rosettes = false
    stages = false
    continue
   var mesh := batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var blades := false
   var petioles := false
   var bracts := false
   var petals := false
   var anthers := false
   var buds := false
   var fruit := false
   for i in tags.size():
    var tag := tags[i].y
    var lower := points[i].y<.34
    blades = blades or (tag>=0.0 and lower)
    petioles = petioles or (is_equal_approx(tag,Plants.PLANTAIN_PETIOLE_UV) and lower)
    bracts = bracts or is_equal_approx(tag,Plants.PLANTAIN_BRACT_UV)
    petals = petals or is_equal_approx(tag,Plants.PLANTAIN_PETAL_UV)
    anthers = anthers or is_equal_approx(tag,Plants.PLANTAIN_ANTHER_UV)
    buds = buds or is_equal_approx(tag,Plants.PLANTAIN_BUD_UV)
    fruit = fruit or is_equal_approx(tag,Plants.PLANTAIN_ACHENE_UV)
   rosettes = rosettes and blades and petioles and material!=null
   rosettes = rosettes and material.get_shader_parameter("water_plantain_leaf") and material.get_shader_parameter("parallel_veins")
   stages = stages and bracts==(stage>0) and petals==(stage==1) and anthers==petals and buds==petals
   stages = stages and fruit==(stage==2)
 _check(rosettes,"Northern water-plantain forms basal rosettes with channeled petioles and long veins in all its beds")
 _check(stages,"Water-plantain produces flowers and flat fruit rings on open whorled panicles")

func _aster_flower_and_seed_heads(map: WoodlandWorld) -> void:
 var beds := map.get_node(^"WoodlandExpansion/HabitatPlantBeds")
 var ready := map.field_guide.has_subject("New England aster")
 var anchored := true
 for region in ["pond_meadow","ontario_backshore_meadow"]:
  var bed := beds.get_node(NodePath(region))
  for stage in 3:
   var label := String(Plants.ASTER) if stage==0 else "%s_%d"%[Plants.ASTER,stage+1]
   var plant := bed.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if plant==null or plant.multimesh.instance_count==0:
    ready = false
    anchored = false
    continue
   var mesh := plant.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var fresh := {}
   var aged := false
   var fruit := false
   var pappus := false
   for i in coords.size():
    var y := coords[i].y
    if is_equal_approx(y,Plants.MeadowHeads.ASTER_OPEN_DISK_UV):
     fresh[points[i]] = true
    aged = aged or is_equal_approx(y,Plants.MeadowHeads.ASTER_AGED_DISK_UV)
    fruit = fruit or is_equal_approx(y,Plants.MeadowHeads.ASTER_CYPSELA_UV)
    pappus = pappus or is_equal_approx(y,Plants.MeadowHeads.ASTER_PAPPUS_UV)
   ready = ready and material!=null and material.get_shader_parameter("new_england_aster")
   ready = ready and aged==(stage<2) and fruit==(stage==2) and pappus==fruit
   var nectar: PackedVector3Array = mesh.get_meta("nectar",PackedVector3Array())
   anchored = anchored and not nectar.is_empty()
   for anchor in nectar:
    anchored = anchored and fresh.has(anchor)
 _check(ready,"Both meadows grow asters with aging disk florets and bristled fruiting heads")
 _check(anchored,"Aster nectar stops sit on rendered fresh disk florets")

func _wetland_seed_heads(map: WoodlandWorld) -> void:
 var sedge := map.get_node("ShorelineSedge") as MultiMeshInstance3D
 var mesh := sedge.multimesh.mesh
 var records: Array = map.field_guide.fixed_by_species.get("Tussock sedge",[])
 var shoreline_sedges := 0
 var above_leaves := true
 for record: Dictionary in records:
  var point: Vector3 = record.base
  if Vector2(point.x,point.z).length()<5.0:
   shoreline_sedges += 1
   above_leaves = above_leaves and record.height>=mesh.get_aabb().end.y*.68
 _check(shoreline_sedges==sedge.multimesh.instance_count and above_leaves,
  "The Field Guide includes the taller sedge spikes around Woodland Pond")
 var cattail := map.get_node("WoodlandExpansion/NativeUnderstory/BroadleafCattail") as MultiMeshInstance3D
 var spike: Array = cattail.multimesh.mesh.surface_get_arrays(0)
 var uv: PackedVector2Array = spike[Mesh.ARRAY_TEX_UV2]
 var colors: PackedColorArray = spike[Mesh.ARRAY_COLOR]
 var points: PackedVector3Array = spike[Mesh.ARRAY_VERTEX]
 var seed_tips := PackedVector3Array()
 var pollen_bases := PackedVector3Array()
 for index in points.size():
  if is_equal_approx(uv[index].y,-8.0) and colors[index].g<.38:
   seed_tips.append(points[index])
  elif is_equal_approx(uv[index].y,-7.0) and colors[index].g>.53:
   pollen_bases.append(points[index])
 var touching := false
 for tip in seed_tips:
  for base in pollen_bases:
   touching = touching or tip.distance_squared_to(base)<.004*.004
 _check(touching,"Broadleaf cattail's pollen spike directly adjoins the seed-bearing spike")

func _vernal_start(map: WoodlandWorld) -> void:
 var start: Vector3 = game.pilot.position
 var bank := Vector2(start.x,start.z)
 var forward: Vector3 = game.pilot.forward()
 var faces_water := Vector2(forward.x,forward.z).dot(-bank.normalized())>.99
 _check(bank.distance_to(WoodlandWorld.POND_START)<.10 and faces_water
  and not is_finite(map.water_level_at(start.x,start.z))
  and map.wildlife_habitats.region_at(bank)==&"pond_marsh",
  "The frog starts on dry ground at the vernal pond facing the water")
 var isolated := is_finite(map.water_level_at(0,0))
 for angle in 72:
  var point := Vector2.from_angle(angle*TAU/72.0)*WoodlandWorld.POND*1.55
  isolated = isolated and not is_finite(map.water_level_at(point.x,point.y)) and map.ground_height(point.x,point.y)>WoodlandWorld.WATER
 var lake := WoodlandWorld.WoodlandExpansion.LAKE_CENTER
 _check(isolated and is_finite(map.water_level_at(lake.x,lake.y))
  and is_finite(map.water_level_at(154,-92)), "A closed dry rim separates the vernal pond from the eastern waters")
 var detail := map.get_node("WoodlandExpansion/GroundCover/ForestFloorDetails")
 var leaf_count := 0
 for child in detail.get_children():
  if child is MultiMeshInstance3D and child.name.begins_with("VernalLitter"):
   leaf_count += child.multimesh.instance_count
 _check(leaf_count>=300,"The spring pool has a leaf-litter fringe over its shallow bed")

func _vernal_wood_frogs(map: WoodlandWorld) -> void:
 var life := map.frog_life
 var wood_clutches := 0
 var green_clutches := 0
 for clutch: Dictionary in life.clutches:
  var expected := &"pond_marsh" if clutch.wood_frog else &"woodland_lakeshore"
  if map.wildlife_habitats.region_at(clutch.pool)!=expected:
   continue
  if clutch.wood_frog:
   wood_clutches += 1
  else:
   green_clutches += 1
 _check(wood_clutches==3 and green_clutches==3 and map.field_guide.has_subject("Wood frog")
  and map.field_guide.has_subject("Green frog"),
  "Vernal Pond holds wood frog clutches and Woodland Lake holds green frog clutches, with guide entries for both")
 if wood_clutches!=3:
  return
 life.pose_at(0.0,false)
 var wood: Dictionary = life.clutches[0]
 var eggs: Node3D = wood.eggs
 _check(eggs.is_visible_in_tree() and eggs.name.begins_with("WoodFrogSpawn")
  and absf(eggs.position.y-wood.water+.012)<.002 and eggs.get_child_count()==2,
  "The wood frog egg raft sits in the surface film with jelly and visible embryos")
 life.pose_at(120.0,false)
 var larva: Node3D = wood.frog
 _check(wood.stage==life.Stage.TADPOLE and larva.is_visible_in_tree() and wood.tail.visible
  and map.water_depth_at(larva.global_position)>.025 and not eggs.visible,
  "A wood frog tadpole hatches and swims below the pool surface")
 life.pose_at(600.0,false)
 _check(wood.stage==life.Stage.ADULT and larva.is_visible_in_tree() and not wood.tail.visible
  and not is_finite(map.water_level_at(larva.global_position.x,larva.global_position.z)),
  "A wood frog completes metamorphosis and reaches dry ground")
 var in_pool := life.callers.size()==2
 var inflated := false
 for step in 80:
  life.pose_at(.23*step,false)
  for actor: Dictionary in life.callers:
   var frog: Node3D = actor.frog
   var at := frog.global_position
   var depth := map.water_depth_at(at)
   in_pool = in_pool and frog.is_visible_in_tree() and frog.get_meta("habitat_id")==&"pond_marsh"
   in_pool = in_pool and depth>.009 and depth<.019
   inflated = inflated or actor.throat.scale.y>1.40
 _check(in_pool and inflated,"Two adult wood frogs stay at the surface and inflate their throats during the chorus")
 life.pose_at(0.0,false)

func _woodland_understory_forms(map: WoodlandWorld) -> void:
 var trail := map.get_node("WoodlandExpansion/NativeUnderstory")
 var ready := true
 for habitat: Node in [map.vegetation,trail]:
  for species: StringName in [Plants.TRILLIUM,Plants.GINGER,Plants.SENSITIVE_FERN,Plants.JEWELWEED]:
   var forms := {}
   for variant in 3:
    var label := String(species) if variant==0 else "%s_%d" % [species,variant+1]
    var batch := habitat.get_node_or_null(label) as MultiMeshInstance3D
    if batch!=null and batch.multimesh.instance_count>0:
     forms[batch.multimesh.mesh] = true
   ready = ready and forms.size()==3
 _check(ready,"The four woodland plants have three living forms in both the clearing and the trail understory")
 var jewelweed := map.vegetation.get_node("SpottedJewelweed") as MultiMeshInstance3D
 var coordinates: PackedVector2Array = jewelweed.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 var marked := 0
 for uv in coordinates:
  if uv.y<=-10.0 and uv.y>=-11.001:
   marked += 1
 _check(marked>=110,"The jewelweed's lower lip carries pigmentation on the petal surface")

func _meadow_nectar_surfaces(map: WoodlandWorld) -> void:
 var on_crowns := true
 var checked := 0
 for species: StringName in [Plants.COMMON_MILKWEED,Plants.BUTTERFLY_WEED,Plants.VIRGINIA_MOUNTAIN_MINT]:
  for variant in 3:
   var label := String(species) if variant==0 else "%s_%d" % [species,variant+1]
   var flowers := map.vegetation.get_node_or_null(label) as MultiMeshInstance3D
   if flowers==null or not flowers.multimesh.mesh.has_meta("nectar"):
    continue
   checked += 1
   var mesh := flowers.multimesh.mesh
   var nectar: PackedVector3Array = mesh.get_meta("nectar")
   var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   on_crowns = on_crowns and not nectar.is_empty()
   for landing in nectar:
    on_crowns = on_crowns and points.has(landing)
 _check(checked==9 and on_crowns,
  "The milkweed and mountain mint variants offer landings on the modeled flower surfaces")

func _peeling_bark(map: WoodlandWorld) -> void:
 var species_with_relief := {}
 var on_trunk := true
 for tree: Dictionary in map.trees:
  if tree.species not in [Trees.BIRCH,Trees.HICKORY,Trees.SYCAMORE]:
   continue
  var trunk: MeshInstance3D = tree.collider.get_parent()
  var detail := trunk.get_node_or_null("BarkDetail") as MeshInstance3D
  if detail==null:
   on_trunk = false
   continue
  var vertices: PackedVector3Array = detail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var material := detail.material_override as ShaderMaterial
  on_trunk = on_trunk and material.get_shader_parameter("bark_photo")==Trees.bark_photo(tree.species)
  var deepest := INF
  var lifted := 0.0
  for point in vertices:
   var angle := atan2(point.z,point.x)
   var radius := Forms.trunk_facet_radius(map.trunk_radius_at(tree,point.y),angle,PI/map.TRUNK_SIDES)
   var relief := Vector2(point.x,point.z).length()-radius
   deepest = minf(relief,deepest)
   lifted = maxf(relief,lifted)
  species_with_relief[tree.species] = true
  on_trunk = on_trunk and deepest<.007 and deepest>-.009 and lifted>.012 and lifted<.065
  on_trunk = on_trunk and detail.get_child_count()==0 and is_equal_approx(detail.position.y,-tree.bark_height*.5)
 _check(species_with_relief.size()==3 and on_trunk,
  "Birch paper, hickory strips and sycamore scales stay anchored while lifting from the bark")

func _close_tree_shoots(map: WoodlandWorld) -> void:
 var modeled_species := {}
 var fruiting_species := {}
 var all_trees := true
 var split_from_canopy := true
 for tree: Dictionary in map.trees:
  var samples: Array = tree.canopy.filter(func(part: MeshInstance3D) -> bool:
   return part.name==&"DetailedTreeShoots")
  if samples.size()!=1:
   all_trees = false
   continue
  var detail: MeshInstance3D = samples[0]
  var mesh := detail.mesh as ArrayMesh
  var has_fruit: bool = tree.species in Trees.Fruit.SPECIES
  if mesh.get_surface_count()!=(3 if has_fruit else 2):
   all_trees = false
   continue
  if has_fruit and mesh.surface_get_array_index_len(2)>300 and mesh.surface_get_material(2)==map.tree_fruit_material:
   fruiting_species[tree.species] = true
  var twig_surface := mesh.surface_get_material(0) as StandardMaterial3D
  var blade_surface := mesh.surface_get_material(1) as ShaderMaterial
  modeled_species[tree.species] = true
  all_trees = all_trees and mesh.surface_get_array_index_len(0)>100
  all_trees = all_trees and mesh.surface_get_array_index_len(1)>300
  split_from_canopy = split_from_canopy and detail.visibility_range_end>9.0 and detail.visibility_range_end<14.0
  split_from_canopy = split_from_canopy and twig_surface.vertex_color_use_as_albedo
  split_from_canopy = split_from_canopy and blade_surface.get_shader_parameter("attached_leaf")==true
  split_from_canopy = split_from_canopy and detail.get_child_count()==0
 var great_oak := map.get_node("GreatOak")
 var oak_shoots := great_oak.get_node("DetailedTreeShoots") as MeshInstance3D
 var perch := great_oak.get_node("GreatOakPerch") as MeshInstance3D
 _check(all_trees and modeled_species.size()>=11 and split_from_canopy,
  "The climbable trees carry nearby twig and blade meshes that follow the existing camera cutaway")
 _check(perch.get_child(0) is StaticBody3D and oak_shoots.mesh.get_aabb().end.x>5.9,
  "Modeled leaf shoots reach the end of Great Oak's climbable perch")
 _check(fruiting_species.size()==Trees.Fruit.SPECIES.size(),
  "The climbable fruiting species carry their nutlets, seeds or cones in the close-up mesh")
 var oak_fruit: PackedVector3Array = PackedVector3Array()
 if oak_shoots.mesh.get_surface_count()==3:
  oak_fruit = oak_shoots.mesh.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
 var perch_fruit := AABB(Vector3(4.6,5.0,-.9),Vector3(1.8,.85,2.9))
 var acorns_near_perch := false
 for point in oak_fruit:
  if perch_fruit.has_point(point):
   acorns_near_perch = true
   break
 _check(acorns_near_perch,"Great Oak has attached acorns beside the landing branch")
 _check(map.climbable_canopy_material.get_shader_parameter("fade_close_atlas")==true
  and map.canopy_material.get_shader_parameter("fade_close_atlas")==true
  and (map.trees[0].canopy[0] as MeshInstance3D).material_override==map.climbable_canopy_material,
  "Climbable and forest canopy cards recede near the camera")

func _crown_lod(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var checked := {}
 var species := {}
 var per_tree := true
 var bounded := true
 var actual_blades := true
 var forest := expansion.find_children("ModeledCrown*","MeshInstance3D",true,false)
 for instance: MeshInstance3D in forest:
  var stand := instance.get_parent() as MultiMeshInstance3D
  var source := stand.multimesh.mesh
  per_tree = per_tree and stand.get_child_count()==stand.multimesh.instance_count
  per_tree = per_tree and instance.visibility_range_end> Trees.Crown.FADE.y and instance.visibility_range_end<22.0
  if checked.has(instance.mesh):
   continue
  checked[instance.mesh] = true
  var recipe: Variant = source.get_meta(Trees.Crown.CROWN)
  if not recipe.boughs.is_empty():
   species[recipe.boughs[0].species] = true
  var foliage_surface := instance.mesh.get_surface_count()-1
  var blade_skin := instance.mesh.surface_get_material(foliage_surface) as ShaderMaterial
  var card_skin := source.surface_get_material(1) as ShaderMaterial
  var uv: PackedVector2Array = instance.mesh.surface_get_arrays(foliage_surface)[Mesh.ARRAY_TEX_UV2]
  actual_blades = actual_blades and blade_skin.get_shader_parameter("close_crown")==true
  actual_blades = actual_blades and card_skin.get_shader_parameter("crown_card_fade")==Trees.Crown.FADE
  actual_blades = actual_blades and not uv.is_empty()
  for at in uv:
   actual_blades = actual_blades and at.y>=0.0
  bounded = bounded and instance.mesh.surface_get_array_index_len(foliage_surface)<270000
 _check(forest.size()>900 and species.has_all(Trees.SPECIES) and per_tree,
  "Every instanced woodland crown uses camera-range foliage at its own tree placement")
 _check(actual_blades and bounded and checked.size()>=Trees.SPECIES.size(),
  "The shared close meshes contain individual leaves and needles with a bounded triangle count")
 var climbable := true
 for tree: Dictionary in map.trees:
  var modeled: Array = tree.canopy.filter(func(part: MeshInstance3D) -> bool: return part.name.begins_with("ModeledCrown"))
  climbable = climbable and not modeled.is_empty()
 _check(climbable,"Close crown meshes participate in the existing climbable-tree cutaway")

func _tree_surfaces(map: WoodlandWorld) -> void:
 var atlas: Texture2D = map.canopy_material.get_shader_parameter("crown_leaves")
 var image := atlas.get_image()
 var grid := Trees.CROWN_ATLAS_GRID
 var tile_size := Vector2i(image.get_size())/grid
 var sprays := {}
 var bark_surfaces := {}
 var height_fields_ok := true
 for index in Trees.SPECIES.size():
  var species: StringName = Trees.SPECIES[index]
  for variant in Trees.CROWN_SPRAYS_PER_SPECIES:
   var slot := index*Trees.CROWN_SPRAYS_PER_SPECIES+variant
   var tile := Vector2i(slot%grid.x,floori(float(slot)/grid.x))*tile_size
   var foliage := image.get_region(Rect2i(tile,tile_size))
   if foliage.get_used_rect().has_area():
    sprays[hash(foliage.get_data())] = true
  var bark: Texture2D = Trees.BARK_PHOTOS[species]
  var surface := bark.get_image()
  bark_surfaces[hash(surface.get_data())] = true
  height_fields_ok = height_fields_ok and surface.get_format()==Image.FORMAT_RGBA8
  height_fields_ok = height_fields_ok and surface.get_pixel(90,90).a>0.0 and surface.get_pixel(90,90).a<1.0
 _check(sprays.size()==Trees.SPECIES.size()*Trees.CROWN_SPRAYS_PER_SPECIES,
  "Every tree species has two distinct populated foliage tiles")
 _check(height_fields_ok and bark_surfaces.size()==Trees.SPECIES.size(),
  "Every tree species has distinct photographed bark color and relief")
 var grove := map.get_node("WoodlandExpansion/MixedForest/TrailsideTrees")
 var oak := grove.get_node("WhiteOak") as MultiMeshInstance3D
 var birch := grove.get_node("PaperBirch") as MultiMeshInstance3D
 var oak_bark := oak.multimesh.mesh.surface_get_material(0) as ShaderMaterial
 var birch_bark := birch.multimesh.mesh.surface_get_material(0) as ShaderMaterial
 var oak_photo: Texture2D = oak_bark.get_shader_parameter("bark_photo")
 var birch_photo: Texture2D = birch_bark.get_shader_parameter("bark_photo")
 _check(oak_bark.get_shader_parameter("use_bark_photo")==true and oak_photo!=birch_photo
  and oak_photo!=null and birch_photo!=null and birch_bark.shader==Trees.BIRCH_SHADER,
  "The live trees use species bark photos and retain the peeling birch treatment")

func _hemlock_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/EasternHemlock") as MultiMeshInstance3D
 var mature: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.HEMLOCK,null,null,false)
 var bounds := mature.get_aabb().size
 var bark := mature.surface_get_material(0) as ShaderMaterial
 var wood := mature.surface_get_arrays(0)
 var points: PackedVector3Array = wood[Mesh.ARRAY_VERTEX]
 var radii: PackedVector2Array = wood[Mesh.ARRAY_TEX_UV2]
 var peak := -INF
 var hooked_tip := -INF
 for index in points.size():
  peak = maxf(peak,points[index].y)
  if is_equal_approx(radii[index].x,.005):
   hooked_tip = maxf(hooked_tip,points[index].y)
 _check(mature.get_surface_count()==3 and bounds.y>10.0 and maxf(bounds.x,bounds.z)<bounds.y*.74
  and bounds.distance_to(distant.get_aabb().size)<1.05 and hooked_tip>10.0 and peak-hooked_tip>.14
  and bark.get_shader_parameter("hardwood_bark")==10
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.HEMLOCK),
  "Mature hemlocks carry hanging cones and a hooked leader that holds its crown profile across draw distances")
 var juvenile := map.get_node(^"WoodlandExpansion/YoungTrees/EasternHemlock") as MultiMeshInstance3D
 var young: Mesh = juvenile.multimesh.mesh
 var young_uv: PackedVector2Array = young.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV]
 var young_bark := young.surface_get_material(0) as ShaderMaterial
 var young_canopy := young.surface_get_material(1) as ShaderMaterial
 var living := false
 for specimen: Dictionary in map.trees:
  if specimen.species!=Trees.HEMLOCK:
   continue
  var shoots: Mesh = specimen.canopy[2].mesh
  var data := shoots.surface_get_arrays(1)
  var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
  var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
  var upper := Array(normals).filter(func(normal: Vector3) -> bool: return normal.y>.1).size()
  living = shoots.get_surface_count()==3 and upper>normals.size()*.59 and Array(tags).all(func(point: Vector2) -> bool:
   return is_equal_approx(point.y,Trees.Shoots.HEMLOCK_NEEDLE_UV))
  break
 _check(living and young_bark.get_shader_parameter("hardwood_bark")==10
  and young_canopy.get_shader_parameter("fade_close_atlas")==true
  and Array(young_uv).any(func(point: Vector2) -> bool: return is_equal_approx(point.y,Trees.Shoots.HEMLOCK_NEEDLE_UV)),
  "Climbable hemlocks and saplings carry separate flat needles with the striped underside material")

func _white_pine_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/EasternWhitePine") as MultiMeshInstance3D
 var mature: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.PINE,null,null,false,true)
 var younger := Trees.prototype(Trees.PINE,null,null,true)
 var bounds := mature.get_aabb().size
 var bark := mature.surface_get_material(0) as ShaderMaterial
 var taper: PackedVector2Array = mature.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 var upper_widths: Array[float] = []
 for tree: Mesh in [mature,younger]:
  var crown: PackedVector3Array = tree.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
  var upper := AABB(Vector3.UP*tree.get_aabb().size.y*.69,Vector3.ZERO)
  for point in crown:
   if point.y>=upper.position.y:
    upper = upper.expand(point)
  upper_widths.append(minf(upper.size.x,upper.size.z))
 _check(mature.get_surface_count()==3 and bounds.y>younger.get_aabb().size.y+1.5
  and upper_widths[0]>upper_widths[1]*1.12
  and bounds.distance_to(distant.get_aabb().size)<1.15
  and bark.get_shader_parameter("hardwood_bark")==11
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.PINE)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>.45)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>0.0 and point.x<.018),
  "Trailside white pines have a broad old crown, hanging cones, and bark that changes from trunk to twig")
 var rng := RandomNumberGenerator.new()
 rng.seed = 121
 var surface := Trees.Forms.start()
 Trees.Shoots._pine_fascicle(surface,Vector3.ZERO,Vector3.RIGHT,Color.WHITE,rng,1.0,.20)
 var data := Trees.Forms.finish(surface).surface_get_arrays(0)
 var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
 var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
 var sections: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
 var roots := {}
 for index in points.size():
  if tags[index].is_equal_approx(Vector2(1.0,Trees.Shoots.PINE_NEEDLE_UV)) and sections[index]==Vector2.ZERO:
   roots[points[index]] = true
 var live_shoots := false
 for specimen: Dictionary in map.trees:
  if specimen.species!=Trees.PINE:
   continue
  var shoot: Mesh = specimen.canopy[2].mesh
  var live_tags: PackedVector2Array = shoot.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV]
  live_shoots = shoot.get_surface_count()==3 and Array(live_tags).all(func(uv: Vector2) -> bool:
   return is_equal_approx(uv.y,Trees.Shoots.PINE_NEEDLE_UV))
  break
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/PineNeedleLitter") as MultiMeshInstance3D
 _check(roots.size()==5 and live_shoots and litter.multimesh.instance_count>0,
  "White pines use five distinct triangular needles per bundle on climbable trees and scatter fallen needles below")

func _white_cedar_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/WoodlandFen/CedarSwamp/NorthernWhiteCedar") as MultiMeshInstance3D
 var tree: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.CEDAR,null,null,false)
 var bark := tree.surface_get_material(0) as ShaderMaterial
 var trunk := tree.surface_get_arrays(0)
 var points: PackedVector3Array = trunk[Mesh.ARRAY_VERTEX]
 var taper: PackedVector2Array = trunk[Mesh.ARRAY_TEX_UV2]
 var split_leader := false
 for index in points.size():
  if is_equal_approx(taper[index].x,.008) and points[index].y>6.4 and points[index].x<-.80:
   split_leader = true
 _check(tree.get_surface_count()==3 and split_leader and tree.get_aabb().size.distance_to(distant.get_aabb().size)<.9
  and bark.get_shader_parameter("hardwood_bark")==12 and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.CEDAR),
  "Cedar Swamp trees carry forked crowns, upright cones and weathered fibrous bark")
 var live_spray := false
 for specimen: Dictionary in map.trees:
  if specimen.species!=Trees.CEDAR:
   continue
  var shoots: Mesh = specimen.canopy[2].mesh
  var data := shoots.surface_get_arrays(1)
  var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
  var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
  var top := 0
  var bottom := 0
  for normal in normals:
   top += int(normal.y>.40)
   bottom += int(normal.y<-.40)
  live_spray = shoots.get_surface_count()==3 and mini(top,bottom)>tags.size()*.13
  live_spray = live_spray and Array(tags).all(func(uv: Vector2) -> bool:
   return is_equal_approx(uv.y,Trees.Shoots.CEDAR_SCALE_UV))
  break
 _check(live_spray,"Climbable cedars carry folded scale leaves on both faces of flattened fans")

func _white_oak_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/WhiteOak") as MultiMeshInstance3D
 var mature: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.OAK,null,null,false)
 var bounds := mature.get_aabb().size
 var bark := mature.surface_get_material(0) as ShaderMaterial
 var taper: PackedVector2Array = mature.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 var landmark := map.get_node(^"GreatOak")
 var limb := landmark.get_node(^"OuterBranches") as MeshInstance3D
 var landmark_bark := limb.material_override as ShaderMaterial
 _check(maxf(bounds.x,bounds.z)>bounds.y*.70 and bounds.distance_to(distant.get_aabb().size)<1.2
  and bark.get_shader_parameter("hardwood_bark")==9 and landmark_bark.get_shader_parameter("hardwood_bark")==9
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.OAK)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>.60)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>0.0 and point.x<.018),
  "White oaks keep a broad crown across draw distances and carry ash-gray bark from trunk to twig")
 var detail := landmark.get_node(^"DetailedTreeShoots") as MeshInstance3D
 var data := detail.mesh.surface_get_arrays(1)
 var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
 var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
 var coords: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
 var above := Array(normals).filter(func(point: Vector3) -> bool: return point.y>.05).size()
 var deep := false
 var shallow := false
 var sinus := Vector2(.35153,.3781)
 for index in tags.size():
  if tags[index].y<Trees.Shoots.OAK_VEIN_UV or tags[index].y>Trees.Shoots.OAK_VEIN_UV+.41:continue
  deep = deep or (tags[index].x<1.05 and coords[index].is_equal_approx(sinus))
  shallow = shallow or tags[index].x>1.05
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/OakLeafLitter") as MultiMeshInstance3D
 var fallen: PackedVector2Array = litter.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(deep and shallow and above>normals.size()*.55 and litter.multimesh.instance_count>0
  and Array(fallen).any(func(point: Vector2) -> bool: return point.is_equal_approx(sinus)),
  "Great Oak grows deep- and shallow-lobed leaves, and fallen leaves retain the deep rounded sinuses")

func _maple_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees")
 var saplings := map.get_node(^"WoodlandExpansion/YoungTrees")
 var crown_widths: Array[float] = []
 var crown_lods := true
 var bark_ages := true
 var leaf_species := {}
 for species: StringName in Trees.MAPLES:
  var species_index := Trees.MAPLES.find(species)
  var batch := grove.get_node(NodePath(species)) as MultiMeshInstance3D
  var mature: Mesh = batch.multimesh.mesh
  var distant := Trees.prototype(species,null,null,false)
  var bounds := mature.get_aabb()
  crown_widths.append(Vector2(bounds.size.x,bounds.size.z).length())
  crown_lods = crown_lods and bounds.size.distance_to(distant.get_aabb().size)<1.05
  var bark := mature.surface_get_material(0) as ShaderMaterial
  var taper: PackedVector2Array = mature.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  bark_ages = bark_ages and bark.get_shader_parameter("hardwood_bark")==6+species_index
  bark_ages = bark_ages and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(species)
  bark_ages = bark_ages and Array(taper).any(func(point: Vector2) -> bool: return point.x>.27)
  bark_ages = bark_ages and Array(taper).any(func(point: Vector2) -> bool: return point.x>0.0 and point.x<.016)
  for tree: Dictionary in map.trees:
   if tree.species!=species:
    continue
   var shoots: Mesh = tree.canopy[2].mesh
   var blades: PackedVector2Array = shoots.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV]
   var vein_uv := float(2+species_index)
   if not blades.is_empty() and Array(blades).all(func(point: Vector2) -> bool:
    return point.y>=vein_uv and point.y<=vein_uv+.401):
    leaf_species[species] = true
 var red_sapling := saplings.get_node(^"RedMaple") as MultiMeshInstance3D
 var young := red_sapling.multimesh.mesh
 var young_bark := young.surface_get_material(0) as ShaderMaterial
 var young_taper: PackedVector2Array = young.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(bark_ages and young_bark.get_shader_parameter("hardwood_bark")==6
  and not young_taper.is_empty() and Array(young_taper).all(func(point: Vector2) -> bool:
   return point.x>0.0 and point.x<.047),
  "Maples use species bark photos and tapered bark relief from the mature bole to young stems")
 _check(leaf_species.size()==Trees.MAPLES.size(),"Climbable maples carry species-specific veins on the modeled leaves")
 _check(crown_lods and crown_widths[1]>crown_widths[0]*1.13,
  "The broad sugar maple and upright red maple retain their crown sizes across draw distances")

func _red_maple_leaves(map: WoodlandWorld) -> void:
 var complete := false
 var lateral_tip := Vector2(.9851,.551)
 var sinus := Vector2(.68522,.492)
 var smaller_lobe := Vector2(.81164,.192)
 for tree: Dictionary in map.trees:
  if tree.species!=Trees.MAPLE:
   continue
  var shoots: Mesh = tree.canopy[2].mesh
  var data := shoots.surface_get_arrays(1)
  var coords: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
  var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
  var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
  var upper := Array(normals).filter(func(point: Vector3) -> bool: return point.y>.05).size()
  var atlas := tree.canopy[0].material_override as ShaderMaterial
  var fade: Vector2 = atlas.get_shader_parameter("crown_card_fade")
  complete = upper>normals.size()*.56 and fade.y>fade.x
  complete = complete and [lateral_tip,sinus,smaller_lobe].all(func(mark: Vector2) -> bool:
   return Array(coords).any(func(point: Vector2) -> bool: return point.is_equal_approx(mark)))
  var season_start := Trees.Shoots.RED_MAPLE_VEIN_UV
  complete = complete and Array(tags).any(func(point: Vector2) -> bool: return point.y<season_start+.15)
  complete = complete and Array(tags).any(func(point: Vector2) -> bool: return point.y>season_start+.25)
  break
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/MapleLeafLitter") as MultiMeshInstance3D
 var fallen: PackedVector2Array = litter.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(complete and litter.multimesh.instance_count>0 and [lateral_tip,sinus].all(func(mark: Vector2) -> bool:
  return Array(fallen).any(func(point: Vector2) -> bool: return point.is_equal_approx(mark))),
  "Red maple shoots carry green and turning leaves with sharp sinuses and variable basal lobes, and litter shares the outline")

func _sugar_maple_leaves(map: WoodlandWorld) -> void:
 var attachment := false
 var forms := false
 # The five tips, the base of the two upper sinuses and the inset petiole.
 var landmarks := [Vector2(.5,1),Vector2(.07566,.619),Vector2(.98755,.735),
  Vector2(.06341,.023),Vector2(.92777,.158),Vector2(.3824,.591),Vector2(.64553,.591),Vector2(.5,.112)]
 for tree: Dictionary in map.trees:
  if tree.species!=Trees.SUGAR_MAPLE:
   continue
  var shoots: Mesh = tree.canopy[2].mesh
  var material := shoots.surface_get_material(1) as ShaderMaterial
  var data := shoots.surface_get_arrays(1)
  var coords: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
  var ages: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
  var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
  var vein_uv := Trees.Shoots.SUGAR_MAPLE_VEIN_UV
  var upper_faces := Array(normals).filter(func(point: Vector3) -> bool: return point.y>.05).size()
  attachment = material.get_shader_parameter("sugar_maple_tissue")==Trees.Shoots.sugar_maple_tissue()
  var atlas := tree.canopy[0].material_override as ShaderMaterial
  var atlas_fade: Vector2 = atlas.get_shader_parameter("crown_card_fade")
  attachment = attachment and atlas_fade.x>1.0 and atlas_fade.y>atlas_fade.x
  attachment = attachment and upper_faces>normals.size()*.60
  attachment = attachment and Array(ages).any(func(point: Vector2) -> bool: return point.y<vein_uv+.13)
  attachment = attachment and Array(ages).any(func(point: Vector2) -> bool: return point.y>vein_uv+.27)
  forms = landmarks.all(func(mark: Vector2) -> bool:
   return Array(coords).any(func(point: Vector2) -> bool: return point.is_equal_approx(mark)))
  break
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/SugarMapleLeafLitter") as MultiMeshInstance3D
 var fallen: PackedVector2Array = litter.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(attachment,"Sugar maple shoots have upward-facing green and turning blades with their own vein texture")
 _check(forms and litter.multimesh.instance_count>0 and landmarks.all(func(mark: Vector2) -> bool:
  return Array(fallen).any(func(point: Vector2) -> bool: return point.is_equal_approx(mark))),
  "Attached and fallen sugar maple blades have five unequal lobes, open sinuses and an inset petiole")

func _beech_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/AmericanBeech") as MultiMeshInstance3D
 var mature: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.BEECH,null,null,false)
 var bounds := mature.get_aabb().size
 _check(maxf(bounds.x,bounds.z)>bounds.y*.76 and bounds.distance_to(distant.get_aabb().size)<1.0,
  "The wide American beech crown keeps the same profile at both draw distances")
 var sapling := map.get_node(^"WoodlandExpansion/YoungTrees/AmericanBeechSaplings") as MultiMeshInstance3D
 var young: Mesh = sapling.multimesh.mesh
 var bark := young.surface_get_material(0) as ShaderMaterial
 var mature_bark := mature.surface_get_material(0) as ShaderMaterial
 var widths: PackedVector2Array = young.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(bark.get_shader_parameter("hardwood_bark")==1 and mature_bark.get_shader_parameter("hardwood_bark")==1
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.BEECH)
  and not widths.is_empty() and Array(widths).all(func(point: Vector2) -> bool:
   return point.x>0.0 and point.x<.05),
  "Young beeches use the smooth bark profile and carry branch radii into their fine twigs")
 var uvs: PackedVector2Array = young.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV]
 var normals: PackedVector3Array = young.surface_get_arrays(1)[Mesh.ARRAY_NORMAL]
 var upward := Array(normals).filter(func(point: Vector3) -> bool: return point.y>.05).size()
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/BeechLeafLitter") as MultiMeshInstance3D
 var fallen: PackedVector2Array = litter.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 var tooth_sites := {}
 for point in fallen:
  if point.x<=.55 or point.y<0.0:
   continue
  var vein := (point.y-.117*(point.x-.5)/.49-.047)/.068
  var index := roundi(vein)
  if index>=0 and index<12 and absf(vein-index)<.003:
   tooth_sites[index] = true
 _check(tooth_sites.size()==12 and upward>normals.size()*.70 and not uvs.is_empty()
  and Array(uvs).all(func(point: Vector2) -> bool:
   return point.y>=Trees.Shoots.BEECH_VEIN_UV and point.y<Trees.Shoots.BEECH_VEIN_UV+.41),
  "Beech saplings use modeled leaves with upward faces, and fallen leaves preserve all twelve vein tips")

func _basswood_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/AmericanBasswood") as MultiMeshInstance3D
 var mature: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.BASSWOOD,null,null,false)
 var bounds := mature.get_aabb().size
 var bark := mature.surface_get_material(0) as ShaderMaterial
 var radii: PackedVector2Array = mature.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(bounds.y>10.0 and maxf(bounds.x,bounds.z)>bounds.y*.66
  and bounds.distance_to(distant.get_aabb().size)<1.10 and mature.get_surface_count()==3
  and bark.get_shader_parameter("hardwood_bark")==5
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.BASSWOOD)
  and Array(radii).any(func(point: Vector2) -> bool: return point.x>.42)
  and Array(radii).any(func(point: Vector2) -> bool: return point.x>0.0 and point.x<.012),
  "Basswood carries a broad crown, bracts and a taper from ridged trunk to smooth twigs")
 var leaf_ready := false
 var marks := [Vector2(.5,.117),Vector2(.3138,.012),Vector2(.91503,.362)]
 for specimen: Dictionary in map.trees:
  if specimen.species!=Trees.BASSWOOD:
   continue
  var shoots: Mesh = specimen.canopy[2].mesh
  var leaves := shoots.surface_get_arrays(1)
  var coords: PackedVector2Array = leaves[Mesh.ARRAY_TEX_UV2]
  var tags: PackedVector2Array = leaves[Mesh.ARRAY_TEX_UV]
  var normals: PackedVector3Array = leaves[Mesh.ARRAY_NORMAL]
  var upper := Array(normals).filter(func(point: Vector3) -> bool: return point.y>.05).size()
  leaf_ready = shoots.get_surface_count()==3 and upper>normals.size()*.55
  leaf_ready = leaf_ready and Array(tags).all(func(point: Vector2) -> bool:
   return point.y>=Trees.Shoots.BASSWOOD_VEIN_UV and point.y<Trees.Shoots.BASSWOOD_VEIN_UV+.41)
  leaf_ready = leaf_ready and marks.all(func(mark: Vector2) -> bool:
   return Array(coords).any(func(point: Vector2) -> bool: return point.is_equal_approx(mark)))
  break
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/BasswoodLeafLitter") as MultiMeshInstance3D
 var fallen: PackedVector2Array = litter.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(leaf_ready and litter.multimesh.instance_count>0 and marks.all(func(mark: Vector2) -> bool:
  return Array(fallen).any(func(point: Vector2) -> bool: return point.is_equal_approx(mark))),
  "Living and fallen basswood leaves share the unequal heart-shaped base and inset leaf stalk")

func _hickory_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/ShagbarkHickory") as MultiMeshInstance3D
 var mature: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.HICKORY,null,null,false)
 var bounds := mature.get_aabb().size
 var bark := mature.surface_get_material(0) as ShaderMaterial
 var taper: PackedVector2Array = mature.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(bounds.y>11.5 and maxf(bounds.x,bounds.z)<bounds.y*.70
  and bounds.distance_to(distant.get_aabb().size)<1.10
  and bark.get_shader_parameter("hardwood_bark")==2
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.HICKORY)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>.39)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>0.0 and point.x<.013),
  "The upright hickory holds its crown across draw distances and tapers to young bark on the twigs")
 var live := false
 for specimen: Dictionary in map.trees:
  if specimen.species!=Trees.HICKORY:
   continue
  var shoots: Mesh = specimen.canopy[2].mesh
  var data := shoots.surface_get_arrays(1)
  var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
  var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
  var upper := Array(normals).filter(func(point: Vector3) -> bool: return point.y>.05).size()
  live = upper>normals.size()*.56 and Array(tags).all(func(point: Vector2) -> bool:
   return point.y>=Trees.Shoots.HICKORY_VEIN_UV and point.y<Trees.Shoots.HICKORY_VEIN_UV+.41)
  break
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/HickoryLeafLitter") as MultiMeshInstance3D
 var data := litter.multimesh.mesh.surface_get_arrays(0)
 var texture: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
 var coordinates: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
 var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
 var bases := {}
 for index in coordinates.size():
  if is_equal_approx(texture[index].y,Trees.Shoots.HICKORY_VEIN_UV) and coordinates[index].is_equal_approx(Vector2(.5,0)):
   bases[points[index]] = true
 _check(live and litter.multimesh.instance_count>0 and bases.size()==5,
  "Hickory shoots carry marked leaflet veins and fallen compound leaves retain five leaflet attachments")

func _sycamore_forms(map: WoodlandWorld) -> void:
 var grove := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/AmericanSycamore") as MultiMeshInstance3D
 var mature: Mesh = grove.multimesh.mesh
 var distant := Trees.prototype(Trees.SYCAMORE,null,null,false)
 var bounds := mature.get_aabb().size
 var bark := mature.surface_get_material(0) as ShaderMaterial
 var radii: PackedVector2Array = mature.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(bounds.y>11.0 and maxf(bounds.x,bounds.z)>bounds.y*.70
  and bounds.distance_to(distant.get_aabb().size)<1.10
  and bark.get_shader_parameter("hardwood_bark")==3
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.SYCAMORE)
  and Array(radii).any(func(point: Vector2) -> bool: return point.x>.52)
  and Array(radii).any(func(point: Vector2) -> bool: return point.x>0.0 and point.x<.019),
  "Sycamore keeps its spreading crown across draw distances and tapers from scaled trunk to smooth twigs")
 var modeled := false
 var three_lobes := Vector2(.99,.403)
 var five_lobes := Vector2(.99,.427)
 for specimen: Dictionary in map.trees:
  if specimen.species!=Trees.SYCAMORE:
   continue
  var shoot: Mesh = specimen.canopy[2].mesh
  var data := shoot.surface_get_arrays(1)
  var blades: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
  var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
  var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
  var upper := Array(normals).filter(func(point: Vector3) -> bool: return point.y>.05).size()
  modeled = upper>normals.size()*.56 and Array(tags).all(func(point: Vector2) -> bool:
   return point.y>=Trees.Shoots.SYCAMORE_VEIN_UV and point.y<Trees.Shoots.SYCAMORE_VEIN_UV+.41)
  modeled = modeled and Array(blades).any(func(point: Vector2) -> bool: return point.is_equal_approx(three_lobes))
  modeled = modeled and Array(blades).any(func(point: Vector2) -> bool: return point.is_equal_approx(five_lobes))
  break
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/SycamoreLeafLitter") as MultiMeshInstance3D
 var fallen: PackedVector2Array = litter.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(modeled and litter.multimesh.instance_count>0 and Array(fallen).any(func(point: Vector2) -> bool:
  return point.is_equal_approx(three_lobes)),
  "Three- and five-lobed sycamore leaves grow on the live shoots, and the modeled blade carries into leaf litter")

func _tulip_tree_forms(map: WoodlandWorld) -> void:
 var batch := map.get_node(^"WoodlandExpansion/MixedForest/TrailsideTrees/TulipTree") as MultiMeshInstance3D
 var tree: Mesh = batch.multimesh.mesh
 var distant := Trees.prototype(Trees.TULIP,null,null,false)
 var wood: PackedVector3Array = tree.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var lowest_limb := INF
 for point in wood:
  if Vector2(point.x,point.z).length_squared()>.65*.65:
   lowest_limb = minf(lowest_limb,point.y)
 var size := tree.get_aabb().size
 _check(size.y>13.0 and size.y>1.65*maxf(size.x,size.z) and lowest_limb>size.y*.51
  and lowest_limb<INF and size.distance_to(distant.get_aabb().size)<1.02,
  "Tulip trees have a tall clear bole and retain their crown dimensions across draw distances")
 var bark := tree.surface_get_material(0) as ShaderMaterial
 var taper: PackedVector2Array = tree.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(bark.get_shader_parameter("hardwood_bark")==8
  and bark.get_shader_parameter("bark_photo")==Trees.bark_photo(Trees.TULIP)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>.30)
  and Array(taper).any(func(point: Vector2) -> bool: return point.x>0.0 and point.x<.015),
  "Tulip bark uses the photographed surface and graduates from thick furrows to smooth twigs")
 var crown_notch := false
 var notch := Vector2(.5,.781)
 for specimen: Dictionary in map.trees:
  if specimen.species!=Trees.TULIP:
   continue
  var shoot: Mesh = specimen.canopy[2].mesh
  var uvs: PackedVector2Array = shoot.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV]
  var blade: PackedVector2Array = shoot.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV2]
  crown_notch = Array(uvs).all(func(point: Vector2) -> bool: return point.y==Trees.Shoots.TULIP_VEIN_UV)
  crown_notch = crown_notch and Array(blade).any(func(point: Vector2) -> bool: return point.is_equal_approx(notch))
  break
 var litter := map.get_node(^"WoodlandExpansion/GroundCover/TulipTreeLeafLitter") as MultiMeshInstance3D
 var fallen: PackedVector2Array = litter.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
 _check(crown_notch and Array(fallen).any(func(point: Vector2) -> bool: return point.is_equal_approx(notch))
  and litter.multimesh.instance_count>0,"Living and fallen tulip leaves share their notched tip")

func _dune_cottonwoods(map: WoodlandWorld) -> void:
 var grove := map.get_node("WoodlandExpansion/MixedForest/TrailsideTrees")
 var mature := grove.get_node_or_null("EasternCottonwood") as MultiMeshInstance3D
 var saplings := grove.get_node_or_null("DuneCottonwoodSaplings") as MultiMeshInstance3D
 _check(mature!=null and saplings!=null,"Mature cottonwoods and saplings grow behind the dunes")
 if mature==null or saplings==null:
  return
 var mesh: Mesh = mature.multimesh.mesh
 var sapling_ceiling := mesh.get_aabb().end.y*.49
 # The headless renderer preserves counts but cannot read back instance transforms.
 var specimens: Array = map.field_guide.fixed_by_species.get("Eastern cottonwood",[])
 var shore_sites := {"west":0,"east":0}
 var tree_sites_ok := true
 var short_trees := 0
 for specimen: Dictionary in specimens:
  var base: Vector3 = specimen.base
  var point := Vector2(base.x,base.z)
  var contact := map.vegetation.surface_at.call(point) as Transform3D
  var world := map.to_global(base)
  shore_sites["west" if point.x<140.0 else "east"] += 1
  short_trees += int(specimen.height < sapling_ceiling)
  tree_sites_ok = tree_sites_ok and map.wildlife_habitats.region_at(point)==&"ontario_dune_woodland"
  tree_sites_ok = tree_sites_ok and not is_finite(map.water_level_at(world.x,world.z))
  tree_sites_ok = tree_sites_ok and Landforms.trail_cover(point)<.12
  tree_sites_ok = tree_sites_ok and base.y<contact.origin.y and base.y>contact.origin.y-.13
 _check(tree_sites_ok and shore_sites.west>=6 and shore_sites.east>=6
  and short_trees==saplings.multimesh.instance_count
  and specimens.size()==saplings.multimesh.instance_count+mature.multimesh.instance_count
  and map.field_guide.has_subject("Eastern cottonwood"),
  "Cottonwood groves keep the trail and active beach clear and register %d Field Guide specimens" % specimens.size())
 var bark := mesh.surface_get_material(0) as ShaderMaterial
 var juvenile := saplings.multimesh.mesh.surface_get_material(0) as ShaderMaterial
 var leaves: Array = mesh.surface_get_arrays(1)
 var uv: PackedVector2Array = leaves[Mesh.ARRAY_TEX_UV]
 var flags: PackedVector2Array = leaves[Mesh.ARRAY_TEX_UV2]
 var grid := Vector2(Trees.CROWN_ATLAS_GRID)
 var slot := Trees.SPECIES.find(Trees.COTTONWOOD)*Trees.CROWN_SPRAYS_PER_SPECIES
 var tile := Vector2(slot%Trees.CROWN_ATLAS_GRID.x,floori(slot/grid.x))
 var cottonwood_tile := Rect2(tile/grid,Vector2(Trees.CROWN_SPRAYS_PER_SPECIES+.00001,1.00001)/grid)
 _check(bark!=null and juvenile!=null and bark.get_shader_parameter("hardwood_bark")==4
  and juvenile.get_shader_parameter("cottonwood_sapling")==true and uv.size()>50
  and Array(uv).all(func(point: Vector2) -> bool: return cottonwood_tile.has_point(point))
  and Array(flags).all(func(point: Vector2) -> bool: return point.y==-3.0),
  "Cottonwood crowns use their own fluttering leaf sprays and age-specific bark")

func _quiet_shore_plover(map: WoodlandWorld) -> void:
 var grass_in_quiet_strip := 0
 for specimen: Dictionary in map.field_guide.fixed_by_species.get("American beachgrass",[]):
  var base: Vector3 = specimen.base
  if Landforms.plover_beach_contains(Vector2(base.x,base.z)):
   grass_in_quiet_strip += 1
 var plover := map.beach_plover
 var bird := plover.bird
 _check(grass_in_quiet_strip==0 and bird.get_meta("habitat_id")==&"ontario_quiet_shore"
  and map.field_guide.has_subject("Piping plover"),
  "The quiet sand-and-pebble beach has an identifiable plover and an open feeding strip")
 var dry_strand := true
 var offshore_clear := true
 var ran := false
 var pecked := false
 var quiet_pause := false
 var offshore_flight := false
 var returns := 0
 var was_feeding := true
 var old := bird.position
 var largest_step := 0.0
 var cycle: float = plover.FORAGE_TIME+plover.FLIGHT_TIME
 for tick in ceili(cycle*2.1/.065):
  plover._process(.065)
  var at := bird.position
  var world := bird.global_position
  var point := Vector2(at.x,at.z)
  var wet := is_finite(map.water_level_at(world.x,world.z))
  var stride := at.distance_to(old)
  var feeding := fposmod(plover.elapsed,cycle)<plover.FORAGE_TIME
  largest_step = maxf(largest_step,stride)
  if feeding:
   var support := map.vegetation.surface_at.call(point) as Transform3D
   dry_strand = dry_strand and not wet and bird.is_visible_in_tree() and plover.folded[0].visible
   dry_strand = dry_strand and map.wildlife_habitats.region_at(point)==&"ontario_quiet_shore"
   dry_strand = dry_strand and absf(at.y-support.origin.y-plover.STAND_HEIGHT)<.006
   if was_feeding:
    ran = ran or stride>.038
    quiet_pause = quiet_pause or (stride<.001 and absf(plover.body.rotation.x)<.05)
   if plover.body.rotation.x<-.36:
    var tip := plover.head.to_global(Vector3(0,-.010,-.050))
    var ground := map.vegetation.surface_at.call(Vector2(tip.x-map.global_position.x,tip.z-map.global_position.z)) as Transform3D
    var clearance := tip.y-map.global_position.y-ground.origin.y
    pecked = pecked or (clearance>-.014 and clearance<.016)
   if not was_feeding and at.x<128.6:
    returns += 1
  else:
   if wet:
    var clearance := map.water_depth_at(world)
    offshore_clear = offshore_clear and clearance<-.060
    offshore_flight = offshore_flight or (plover.spread[0].visible and at.z<-50.0 and clearance<-2.0)
  old = at
  was_feeding = feeding
 _check(dry_strand and ran and quiet_pause and pecked,
  "The piping plover runs, pauses and pecks at the actual sand surface within its dry feeding strip")
 _check(offshore_clear and offshore_flight and returns==2 and largest_step<.52,
  "The plover flies out over the lake and lands smoothly twice (maximum step %.2f m, %d returns)" % [largest_step,returns])

func _backshore_meadow(map: WoodlandWorld) -> void:
 var minima := {"Little bluestem":75,"Common milkweed":8,"Tussock sedge":8}
 for name: String in minima:
  var count := 0
  var on_dry_ground := true
  for specimen: Dictionary in map.field_guide.fixed_by_species.get(name,[]):
   var foot: Vector3 = specimen.base
   if map.wildlife_habitats.region_at(Vector2(foot.x,foot.z))!=&"ontario_backshore_meadow":
    continue
   count += 1
   var at := map.to_global(foot)
   on_dry_ground = on_dry_ground and not is_finite(map.water_level_at(at.x,at.z))
  _check(count>=int(minima[name]) and on_dry_ground,
   "%s grows in the backshore meadow (%d plants)" % [name,count])
 var harrier := map.backshore_harrier
 var bird := harrier.bird
 var old := bird.position
 var meadow_only := true
 var close_to_trail := false
 var east_pass := false
 var west_pass := false
 var shallow_v := false
 var lowest := INF
 var highest := 0.0
 var largest_step := 0.0
 for tick in 480:
  harrier._process(.06)
  var at := bird.position
  var point := Vector2(at.x,at.z)
  var world := bird.global_position
  var bed := map.vegetation.surface_at.call(point) as Transform3D
  var height := at.y-bed.origin.y
  meadow_only = meadow_only and bird.is_visible_in_tree() and bird.get_meta("habitat_id")==&"ontario_backshore_meadow"
  meadow_only = meadow_only and map.wildlife_habitats.region_at(point)==&"ontario_backshore_meadow"
  meadow_only = meadow_only and not is_finite(map.water_level_at(world.x,world.z))
  lowest = minf(lowest,height)
  highest = maxf(highest,height)
  largest_step = maxf(largest_step,at.distance_to(old))
  close_to_trail = close_to_trail or point.distance_to(Vector2(108.3,5.0))<5.8
  east_pass = east_pass or (at.x>old.x+.18 and at.z>8.0 and at.z<11.8)
  west_pass = west_pass or (at.x<old.x-.18 and at.z>14.4 and at.z<18.4)
  var left: Node3D = harrier.wings[0].shoulder
  var right: Node3D = harrier.wings[1].shoulder
  shallow_v = shallow_v or (left.rotation.z<-.26 and right.rotation.z>.26 and absf(bird.rotation.z)<.18)
  old = at
 _check(meadow_only and close_to_trail and east_pass and west_pass and shallow_v and largest_step<.53
  and lowest>.66 and highest<2.67 and map.field_guide.has_subject("Northern harrier"),
  "The northern harrier quarters and glides in a shallow V over the backshore meadow (%.2f–%.2f m clearance)"
   % [lowest,highest])

func _nearshore_terns(map: WoodlandWorld) -> void:
 var pair := map.coastal_terns.terns
 _check(pair.size()==2 and map.field_guide.has_subject("Common tern"),
  "Two common terns patrol the Lake Ontario shore and appear in the Field Guide")
 var previous := {}
 var hovered := {}
 var flown := {}
 var plunged := {}
 var climbed := {}
 var offshore := true
 var largest_step := 0.0
 for frame in 815:
  map.coastal_terns._process(.04)
  for tern: Dictionary in pair:
   var bird: Node3D = tern.node
   var at := bird.global_position
   var local := bird.position
   var depth := map.water_depth_at(at)
   var point := Vector2(local.x,local.z)
   var bed := map.vegetation.surface_at.call(point) as Transform3D
   var wing: Node3D = tern.wings[0].shoulder
   offshore = offshore and bird.is_visible_in_tree() and bird.get_meta("habitat_id")==&"lake_ontario_shore"
   offshore = offshore and is_finite(depth) and local.y>bed.origin.y+.24
   var last: Vector3 = previous.get(bird,at)
   var travel := at-last
   var across := Vector2(travel.x,travel.z).length()
   largest_step = maxf(largest_step,travel.length())
   previous[bird] = at
   if depth<-1.8 and across>.050:
    flown[bird] = true
   if depth<-2.3 and across<.012 and bird.rotation.x<-.12 and wing.scale.x>.90:
    hovered[bird] = true
   if hovered.has(bird) and depth>.115 and bird.rotation.x<-.85 and wing.scale.x<.68:
    plunged[bird] = true
   if plunged.has(bird) and depth<-1.65 and wing.scale.x>.84:
    climbed[bird] = true
 var splashes := {}
 for ripple in map.pond_ripples:
  var center: Vector2 = ripple.center
  for tern: Dictionary in pair:
   if absf(center.x-float(tern.coast_x)-.68)<.55 and Landforms.open_shore_distance(center)<-4.7:
    splashes[tern.node] = true
 _check(offshore and largest_step<.34 and flown.size()==2 and hovered.size()==2,
  "Both terns make continuous low passes and hover over water (%d patrols, %d hovers, max step %.2f m)"
   % [flown.size(),hovered.size(),largest_step])
 _check(plunged.size()==2 and climbed.size()==2 and splashes.size()==2,
  "Both terns fold into a plunge, make a ripple on entry and climb out (%d plunged, %d climbed, %d splashes)"
   % [plunged.size(),climbed.size(),splashes.size()])

func _rocky_perch_cormorants(map: WoodlandWorld) -> void:
 var flock := map.coastal_cormorants.cormorants
 var usable_rocks := true
 for cormorant: Dictionary in flock:
  var perch := map.to_global(cormorant.perch)
  var probe := PhysicsRayQueryParameters3D.create(perch+Vector3.UP*.24,perch-Vector3.UP*.24,1)
  var hit := map.get_world_3d().direct_space_state.intersect_ray(probe)
  var water := map.water_level_at(perch.x,perch.z)
  usable_rocks = usable_rocks and not hit.is_empty() and is_finite(water) and perch.y>water+.32
  if not hit.is_empty():
   usable_rocks = usable_rocks and hit.position.distance_to(perch)<.025 and hit.collider.get_parent().name.begins_with("CormorantRock")
 _check(flock.size()==2 and usable_rocks and map.field_guide.has_subject("Double-crested cormorant"),
  "Two cormorants have dry rock perches with collision and an illustrated Field Guide entry")
 var offshore := true
 var submerged := {}
 var traveled := {}
 var surfaced := {}
 var dried := {}
 for frame in 480:
  map.coastal_cormorants._process(.1)
  for cormorant: Dictionary in flock:
   var bird: Node3D = cormorant.node
   var at := bird.global_position
   var depth := map.water_depth_at(at)
   var local := bird.position
   var floor_pose := map.vegetation.surface_at.call(Vector2(local.x,local.z)) as Transform3D
   var open_wing: Node3D = cormorant.wings[0].shoulder
   offshore = offshore and bird.is_visible_in_tree() and bird.get_meta("habitat_id")==&"lake_ontario_shore"
   offshore = offshore and is_finite(depth) and local.y>floor_pose.origin.y+.27
   if depth>.60 and not open_wing.visible:
    if not submerged.has(bird):
     submerged[bird] = at
    var first: Vector3 = submerged[bird]
    if Vector2(at.x,at.z).distance_to(Vector2(first.x,first.z))>1.45:
     traveled[bird] = true
   if traveled.has(bird) and absf(depth)<.082 and not open_wing.visible:
    surfaced[bird] = true
   var perch: Vector3 = cormorant.perch
   if surfaced.has(bird) and open_wing.visible and absf(local.y-perch.y-.145*bird.scale.y)<.008:
    if Vector2(local.x,local.z).distance_to(Vector2(perch.x,perch.z))<.035:
     dried[bird] = true
 _check(offshore and traveled.size()==2 and surfaced.size()==2 and dried.size()==2,
  "Both cormorants swim underwater, resurface, and return to dry with wings spread (%d dived, %d surfaced, %d dried)"
   % [traveled.size(),surfaced.size(),dried.size()])

func _barrier_beach_gulls(map: WoodlandWorld) -> void:
 var flock := map.shore_gulls.gulls
 _check(flock.size()==3 and map.field_guide.has_subject("Ring-billed gull"),
  "Barrier Beach has three ring-billed gulls and a Field Guide entry")
 var walked := {}
 var pecked := {}
 var flown := {}
 var landed := {}
 var previous := {}
 var habitat_ok := true
 var dry_feet := true
 var largest_step := 0.0
 for frame in 310:
  map.shore_gulls._process(.1)
  for gull: Dictionary in flock:
   var bird: Node3D = gull.node
   var wing: Node3D = gull.wings[0].shoulder
   var at := bird.global_position
   var local := bird.position
   var point := Vector2(local.x,local.z)
   var water := map.water_level_at(at.x,at.z)
   var bed := map.vegetation.surface_at.call(point) as Transform3D
   habitat_ok = habitat_ok and bird.is_visible_in_tree() and bird.get_meta("habitat_id")==&"lake_ontario_shore"
   if previous.has(bird):
    largest_step = maxf(largest_step,at.distance_to(previous[bird]))
   previous[bird] = at
   if is_finite(water):
    habitat_ok = habitat_ok and at.y>water+.065
    if wing.visible and at.y>water+.75:
     flown[bird] = true
   elif not wing.visible and local.y-bed.origin.y<.17:
    dry_feet = dry_feet and Landforms.beach_contains(point)
    var first: Vector2 = walked.get(bird,point)
    if not walked.has(bird):
     walked[bird] = first
    if flown.has(bird) and point.distance_to(gull.sand_start)<.31:
     landed[bird] = true
    if gull.neck.rotation.x<-.60 and first.distance_to(point)> .38:
     var bill: Vector3 = map.to_local(gull.head.to_global(Vector3(0,-.011,-.105)))
     var bill_bed := map.vegetation.surface_at.call(Vector2(bill.x,bill.z)) as Transform3D
     if absf(bill.y-bill_bed.origin.y)<.067:
      pecked[bird] = true
 _check(dry_feet and walked.size()==3 and pecked.size()==3,
  "All three gulls walk and peck along the dry strand (%d pecked)" % pecked.size())
 _check(habitat_ok and flown.size()==3 and landed.size()==3 and largest_step<.96,
  "All three gulls fly over Lake Ontario and return to sand without jumps (%d flew, %d landed, max step %.2f m)"
   % [flown.size(),landed.size(),largest_step])

func _coastal_waterfowl(map: WoodlandWorld) -> void:
 var wildlife := map.lake_wildlife
 var pair: Array[Dictionary] = []
 for bird: Dictionary in wildlife.animals:
  if bird.has("feeding_site"):
   pair.append(bird)
 var loon: Dictionary = wildlife.loon
 _check(pair.size()==2 and not loon.is_empty() and map.field_guide.has_subject("Common loon"),
  "Barrier Bay has two mallards and an offshore common loon with a Field Guide entry")
 if loon.is_empty():
  return
 var drake_and_hen_stay_afloat := true
 var fed := {}
 var diver: Node3D = loon.node
 var wake: MeshInstance3D = loon.wake
 var deep_start := Vector3.INF
 var traveled_submerged := false
 var resurfaced := false
 var first_surface := false
 var loon_stays_offshore := true
 for step in 450:
  wildlife._process(.125)
  for bird: Dictionary in pair:
   var duck: Node3D = bird.node
   var level := map.water_level_at(duck.global_position.x,duck.global_position.z)
   drake_and_hen_stay_afloat = drake_and_hen_stay_afloat and duck.is_visible_in_tree() \
    and is_finite(level) and absf(duck.global_position.y-level)<.083 and duck.get_meta("habitat_id")==&"ontario_barrier_bay"
   var patch: Vector2 = bird.feeding_site
   var at := Vector2(duck.position.x,duck.position.z)
   var bill: Vector3 = bird.bill.global_position
   var bill_water := map.water_level_at(bill.x,bill.z)
   if at.distance_to(patch)<.28 and bird.feeding>.65 and bill.y<bill_water:
    fed[duck] = true
  var point := diver.global_position
  var depth := map.water_depth_at(point)
  var bed := map.vegetation.surface_at.call(Vector2(diver.position.x+wildlife.position.x,diver.position.z+wildlife.position.z)) as Transform3D
  loon_stays_offshore = loon_stays_offshore and diver.is_visible_in_tree() and is_finite(depth) \
   and diver.get_meta("habitat_id")==&"lake_ontario_shore" and point.y>map.to_global(bed.origin).y+.22
  if depth<.065 and wake.visible:
   first_surface = true
   resurfaced = resurfaced or traveled_submerged
  elif depth>.78 and not wake.visible and first_surface:
   if not deep_start.is_finite():
    deep_start = point
   traveled_submerged = traveled_submerged or Vector2(point.x,point.z).distance_to(Vector2(deep_start.x,deep_start.z))>2.0
 _check(drake_and_hen_stay_afloat and fed.size()==2,
  "Both bay mallards stay afloat and dabble at their assigned shoals (%d fed)" % fed.size())
 _check(loon_stays_offshore and traveled_submerged and resurfaced,
  "The common loon swims over deep water, travels below the surface and returns with a visible wake")
 if pair.size()==2:
  var duck: Node3D = pair[0].node
  wildlife.track_frogs(PackedVector3Array([duck.global_position+Vector3.RIGHT*.64]))
  wildlife._process(.125)
  wildlife.track_frogs(PackedVector3Array())
  _check(pair[0].retreat.length()>.45 and duck.get_meta("habitat_id")==&"ontario_barrier_bay",
   "A nearby frog prompts a bay mallard to paddle away within its habitat")

func _regional_landscapes(map: WoodlandWorld) -> void:
 var ridge_path: Array = Landforms.MOUNTAIN_APPROACH+Landforms.RIDGE_PATH.slice(1)
 var mountain_grade := _dry_trail_grade(map,ridge_path)
 var beach_grade := _dry_trail_grade(map,Landforms.BEACH_PATH)
 var foot := map.vegetation.surface_at.call(Landforms.OVERLOOK) as Transform3D
 _check(map.travel_bounds.has_point(Landforms.OVERLOOK) and foot.origin.y>29.0
  and map.wildlife_habitats.region_at(Landforms.OVERLOOK)==Landforms.RIDGE_LEDGE and mountain_grade<.92,
  "The dry Adirondack trail climbs to a rocky overlook (steepest grade %.2f)" % mountain_grade)
 _check(Landforms.sand_cover(Landforms.BARRIER_BEACH)>.7 and beach_grade<.92
  and map.wildlife_habitats.region_at(Landforms.BARRIER_BEACH)==&"ontario_barrier_beach",
  "The marked shoreline trail reaches the dry sandy barrier (steepest grade %.2f)" % beach_grade)
 var water_routes := [
  [Landforms.BAY_CENTER,Landforms.INLET_BAY,Landforms.INLET_LAKE,Vector2(208,-54)],
  [Vector2(76,-25),Vector2(106,-28),Vector2(205,-59)]]
 var minimum_depth := INF
 for route: Array in water_routes:
  for index in range(1,route.size()):
   var start: Vector2 = route[index-1]
   var finish: Vector2 = route[index]
   for step in 81:
    var point := start.lerp(finish,step/80.0)
    var bed := map.vegetation.surface_at.call(point) as Transform3D
    var global_bed := map.to_global(bed.origin)
    minimum_depth = minf(minimum_depth,map.water_depth_at(global_bed))
 _check(minimum_depth>.24 and map.wildlife_habitats.region_at(Landforms.BAY_CENTER)==&"ontario_barrier_bay"
  and map.wildlife_habitats.region_at(Vector2(208,-54))==&"lake_ontario_shore",
  "The bay and original lake both join open Lake Ontario at navigable depth (minimum %.2f m)" % minimum_depth)
 var allocations := {
  "Balsam fir":&"adirondack_ridge","American beachgrass":&"ontario_barrier_beach",
  "Red spruce":Landforms.RIDGE_CONIFERS,"Bunchberry":Landforms.RIDGE_CONIFERS,
  "Giant bur-reed":&"ontario_barrier_bay","Common waterweed":&"ontario_barrier_bay"}
 for name: String in allocations:
  var count := 0
  for specimen: Dictionary in map.field_guide.fixed_by_species.get(name,[]):
   var point: Vector3 = specimen.base
   if map.wildlife_habitats.region_at(Vector2(point.x,point.z))==allocations[name]:
    count += 1
  _check(count>=10 and map.field_guide.has_subject(name),"%s has %d discoverable plants in its new habitat" % [name,count])

func _northern_expansion(map: WoodlandWorld) -> void:
 var habitats := map.wildlife_habitats
 var bounds: Rect2 = map.travel_bounds
 var open_water := true
 for sample in 43:
  var point := Vector2(bounds.end.x-.35,lerpf(bounds.position.y+.1,bounds.end.y-.1,sample/42.0))
  open_water = open_water and habitats.region_at(point)==&"lake_ontario_shore"
  open_water = open_water and is_finite(habitats.water_at.call(point))
 _check(open_water,"Lake Ontario has navigable water along the full north edge")
 var lake := Landforms.MOUNTAIN_LAKE
 var view := Landforms.MOUNTAIN_LAKE_LOOKOUT
 var bed: Transform3D = habitats.terrain_at.call(lake)
 _check(habitats.region_at(lake)==Landforms.RIDGE_LAKE and habitats.region_at(view)==Landforms.RIDGE_LAKE
  and is_equal_approx(habitats.water_at.call(lake),Landforms.MOUNTAIN_LAKE_LEVEL)
  and Landforms.MOUNTAIN_LAKE_LEVEL-bed.origin.y>3.0 and not is_finite(habitats.water_at.call(view))
  and _dry_trail_grade(map,Landforms.MOUNTAIN_LAKE_PATH)<.78,
  "Mountain Lake has a deep swimming basin, a dry overlook and a walkable loop")
 var population := map.habitat_population
 var moose: Dictionary = population.animal_sites.get(&"cow-moose",{})
 var elk: Dictionary = population.animal_sites.get(&"elk-range",{})
 _check(not moose.is_empty() and not elk.is_empty()
  and moose.region==Landforms.RIDGE_MEADOW and elk.region==Landforms.RIDGE_MEADOW
  and moose.center.distance_to(elk.center)>moose.radius+elk.radius,
  "The mountain meadow has separate dry roaming areas for moose and elk")
 var oak: Vector2 = Landforms.OAK_OPENING_CENTER
 _check(habitats.region_at(oak)==Landforms.OAK_OPENING and _dry_trail_grade(map,Landforms.OAK_OPENING_PATH)<.78
  and map.get_node_or_null(^"WoodlandExpansion/MixedForest/OakOpeningTrees")!=null,
  "The Oak Opening is a distinct habitat with a dry walking connection")
 var features := map.get_node(^"WoodlandExpansion/NorthernWoodland")
 var tower := features.get_node(^"AdirondackFireTower") as Node3D
 var space := tower.get_world_3d().direct_space_state
 var stairs_clear := true
 for flight in 5:
  var side := 1.0 if flight%2==0 else -1.0
  var step := Vector3(0,(flight+.5)*1.74,-.76*side)
  var floor := tower.to_global(step)
  var ray := PhysicsRayQueryParameters3D.create(floor+Vector3.UP*.19,floor-Vector3.UP*.19,1)
  stairs_clear = stairs_clear and not space.intersect_ray(ray).is_empty()
 var entry := tower.to_global(Vector3(-1.55,8.7,-.77))
 var cab := tower.to_global(Vector3(.45,8.7,.33))
 var entry_ray := PhysicsRayQueryParameters3D.create(entry+Vector3.UP*.65,cab+Vector3.UP*.65,1)
 var cab_ray := PhysicsRayQueryParameters3D.create(cab+Vector3.UP*.23,cab-Vector3.UP*.23,1)
 _check(stairs_clear and space.intersect_ray(entry_ray).is_empty() and not space.intersect_ray(cab_ray).is_empty(),
  "All fire tower flights are solid and the top landing opens into the cab")

func _mountain_cove(map: WoodlandWorld) -> void:
 var habitats := map.wildlife_habitats
 var shore := Landforms.MOUNTAIN_COVE_LANDING
 var wading := shore-Vector2(1.32,0)
 var swimming := shore-Vector2(3.4,0)
 var shallow: Transform3D = habitats.terrain_at.call(wading)
 var deep: Transform3D = habitats.terrain_at.call(swimming)
 var water: float = habitats.water_at.call(wading)
 _check(not is_finite(habitats.water_at.call(shore)) and is_finite(water)
  and water-shallow.origin.y>.045 and water-shallow.origin.y<.23
  and water-deep.origin.y>.46 and shallow.basis.y.y>.90
  and _dry_trail_grade(map,Trails.CONNECTORS.mountain_cove)<.75,
  "The signed mountain cove spur reaches a dry bank with a gradual entry into swimming water")
 var visitor := map.visitors
 var sites: Array[Dictionary] = visitor.striders.filter(func(actor: Dictionary) -> bool:
  return Landforms.MOUNTAIN_COVE_BOUNDS.has_point(actor.home))
 var stays_wet := true
 var original := visitor.seconds
 for tick in 48:
  visitor.seconds = original+tick*.17
  visitor._skate_striders(0.0)
  for site in sites:
   var local: Vector3 = site.node.position
   var surface: float = habitats.water_at.call(Vector2(local.x,local.z))
   stays_wet = stays_wet and site.node.get_meta("habitat_id")==Landforms.RIDGE_LAKE
   stays_wet = stays_wet and absf(local.y-surface-WoodlandWorld.WoodlandVisitors.Strider.SURFACE_HEIGHT)<.002
 visitor.seconds = original
 visitor._skate_striders(0.0)
 _check(sites.size()==2 and stays_wet,"Two cove striders skate at the elevation of the mountain lake")
 var spatterdock := 0
 var rooted := true
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.region!=Landforms.RIDGE_LAKE or bed.species!=Plants.SPATTERDOCK:
   continue
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var floor: Transform3D = habitats.terrain_at.call(point)
   var root := pose*(Vector3.DOWN*Plants.SPATTERDOCK_STEM_DEPTH)
   spatterdock += 1
   rooted = rooted and is_equal_approx(pose.origin.y,Landforms.MOUNTAIN_LAKE_LEVEL)
   rooted = rooted and absf(root.y-floor.origin.y)<.002
 _check(spatterdock>=12 and rooted,"The cove spatterdock reaches from the sediment to the mountain lake surface")
 _cove_pipewort(map,shore)
 _cove_watershield(map,shore)
 _mountain_lake_regrowth(map,shore)
 _mountain_lake_nurse_log(map)
 var entry := Vector3(wading.x,water,wading.y)
 map._pond_ripple_step(entry-Vector3.UP*.012,entry+Vector3.UP*.08,1.0,false,0.0,1.6,water)
 map.update_pond_ripples([],0.0)
 var rings: Array = map.mountain_lake_material.get_shader_parameter("pond_ripples")
 var ripple_at_entry := rings.any(func(ring: Vector4) -> bool:
  return Vector2(ring.x,ring.y).distance_to(wading)<.01 and ring.w>0.0)
 _check(ripple_at_entry and not map.pond_droplets.is_empty()
  and is_equal_approx(map.pond_droplets[0].surface,water),
  "A splash at the elevated cove creates ripples and spray at the local waterline")
 map._update_pond_spray(2.0)
 _check(map.pond_droplets.is_empty(),"Cove droplets disappear when they return to the mountain lake surface")
 map.pond_ripples.pop_back()

func _mountain_lake_nurse_log(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var stand := expansion.get_node(^"WoodlandDeadwood")
 var log := stand.get_node(^"CoveNurseLog") as MeshInstance3D
 var axis := WoodlandWorld.WoodlandExpansion.COVE_NURSE_LOG
 var fits := true
 for index in 7:
  var point: Vector2 = axis[0].lerp(axis[1],index/6.0)
  fits = fits and not is_finite(map.wildlife_habitats.water_at.call(point))
  fits = fits and Trails.cover(point)<.02 and Landforms.trail_cover(point)<.03
 var herb := map.field_guide.fixed_by_species.get("Mountain woodsorrel",[]) as Array
 for plant: Dictionary in herb:
  var base: Vector3 = plant.base
  var point := Vector2(base.x,base.z)
  var ground := expansion.terrain_pose(point)
  fits = fits and absf(ground.origin.y-base.y)<.014 and Trails.cover(point)<.03
  fits = fits and not is_finite(map.wildlife_habitats.water_at.call(point))
 var seedling_count := 0
 for plant: Dictionary in map.field_guide.fixed_by_species.get("Eastern hemlock",[]):
  var base: Vector3 = plant.base
  var perch := log.to_local(expansion.to_global(base))
  if absf(perch.y)>log.mesh.get_aabb().size.y*.50 or absf(perch.z)>.112 or perch.x<.09 or perch.x>.42:
   continue
  var at := expansion.to_global(base)
  var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.078,at-Vector3.UP*.092,1)
  var hit := log.get_world_3d().direct_space_state.intersect_ray(ray)
  if not hit.is_empty() and hit.collider.get_parent()==log and absf(at.y-hit.position.y)<.047:
   seedling_count += 1
 var moss := log.get_node_or_null(^"LogMoss") as MeshInstance3D
 var saplings := stand.get_node_or_null(^"NurseLogHemlocks") as MultiMeshInstance3D
 _check(fits and herb.size()>=35 and seedling_count==3 and saplings!=null and saplings.multimesh.instance_count==3,
  "Woodsorrel roots beside the dry nurse log and its hemlock seedlings have solid bark contact")
 _check(moss!=null and moss.mesh.get_surface_count()==1 and map.field_guide.has_subject("Mountain woodsorrel"),
  "The nurse log carries surface-fitted moss and woodsorrel appears in the Field Guide")

func _mountain_lake_regrowth(map: WoodlandWorld, landing: Vector2) -> void:
 var expansion := map.get_node(^"WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var grove := expansion.get_node(^"MixedForest/MountainLakeWoodland")
 var young := grove.get_node(^"HemlockUnderstory")
 var flanks := grove.get_node(^"CoveConifers")
 var older_tree_count := 0
 for node: MultiMeshInstance3D in flanks.get_children():
  older_tree_count += node.multimesh.instance_count
 var saplings := 0
 var nodding := true
 for age in 2:
  var batch := young.get_node_or_null(NodePath("HemlockRegrowth%d"%age)) as MultiMeshInstance3D
  if batch==null:
   nodding = false
   continue
  saplings += batch.multimesh.instance_count
  var wood: Array = batch.multimesh.mesh.surface_get_arrays(0)
  var points: PackedVector3Array = wood[Mesh.ARRAY_VERTEX]
  var radius: PackedVector2Array = wood[Mesh.ARRAY_TEX_UV2]
  var tip := -INF
  var crest := -INF
  for index in points.size():
   crest = maxf(crest,points[index].y)
   if is_equal_approx(radius[index].x,.0026):
    tip = maxf(tip,points[index].y)
  nodding = nodding and is_finite(tip) and crest-tip>.026
 var floor := expansion.floor_material as ShaderMaterial
 var patches := Array(floor.get_shader_parameter("mountain_duff_patches"))
 # The Field Guide retains the authored poses when headless MultiMesh readback returns identity.
 var groundcover := 0
 var measured_saplings := 0
 var rooted := true
 for species: String in ["Eastern hemlock","Bunchberry","Partridgeberry"]:
  var tree := species=="Eastern hemlock"
  for specimen: Dictionary in map.field_guide.fixed_by_species.get(species,[]):
   var base: Vector3 = specimen.base
   var point := Vector2(base.x,base.z)
   if base.y<Landforms.MOUNTAIN_LAKE_LEVEL or (tree and (specimen.height<.46 or specimen.height>2.4)):
    continue
   if not patches.any(func(pocket: Vector4) -> bool:
    return pocket.z>0.0 and point.distance_to(Vector2(pocket.x,pocket.y))<pocket.z+.26):
    continue
   var bed := expansion.terrain_pose(point)
   rooted = rooted and absf(bed.origin.y-base.y)<.032 and point.distance_to(landing)>3.97
   rooted = rooted and Landforms.mountain_lake_contains(point) and Trails.cover(point)<.04
   rooted = rooted and Landforms.trail_cover(point)<.05 and not is_finite(map.wildlife_habitats.water_at.call(point))
   groundcover += int(not tree)
   measured_saplings += int(tree)
 _check(rooted and nodding and saplings>=26 and groundcover>=125 and measured_saplings==saplings and older_tree_count==4,
  "Cove conifers and two ages of hemlock saplings anchor mixed groundcover clear of the water and marked trails")
 _check(int(floor.get_shader_parameter("mountain_duff_count"))>=6 and map.field_guide.has_subject("Eastern hemlock"),
  "The mountain lake floor carries needle litter beneath the hemlock stands and the guide identifies the young trees")

func _cove_watershield(map: WoodlandWorld, landing: Vector2) -> void:
 var habitats := map.wildlife_habitats
 var sides := Vector2i.ZERO
 var fits := true
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.species!=Plants.WATERSHIELD:
   continue
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var contact: Transform3D = habitats.terrain_at.call(point)
   var root := pose*(Vector3.DOWN*Plants.WATERSHIELD_STEM_DEPTH)
   var depth := pose.origin.y-contact.origin.y
   fits = fits and bed.region==Landforms.RIDGE_LAKE and habitats.region_at(point)==bed.region
   fits = fits and absf(root.y-contact.origin.y)<.002 and absf(pose.origin.y-Landforms.MOUNTAIN_LAKE_LEVEL)<.002
   fits = fits and depth>=.718 and depth<=1.522 and absf(point.y-landing.y)>2.2
   sides.x += int(point.y<landing.y)
   sides.y += int(point.y>landing.y)
 _check(fits and sides.x>=18 and sides.y>=18 and map.field_guide.has_subject("Watershield"),
  "Watershield roots on the beds beyond the gravel shelf and leaves an open swimming corridor")
 var group := map.get_node(^"WoodlandExpansion/HabitatPlantBeds/adirondack_mountain_lake")
 var shaped := true
 for variant in 3:
  var label := String(Plants.WATERSHIELD) if variant==0 else "%s_%d"%[Plants.WATERSHIELD,variant+1]
  var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if batch==null:
   shaped = false
   continue
  var mesh := batch.multimesh.mesh as ArrayMesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var grid: Vector4 = material.get_shader_parameter("water_wave_grid")
  var arrays := mesh.surface_get_arrays(0)
  var blades := 0
  for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
   blades += int(uv.is_equal_approx(Vector2(.5,.5)))
  shaped = shaped and blades>=5 and mesh.get_aabb().end.y>(.040 if variant<2 else .01)
  shaped = shaped and material.get_shader_parameter("watershield_leaf") and grid.z>0.0 and grid.w>0.0
  shaped = shaped and is_equal_approx(material.get_shader_parameter("water_wave_scale"),Landforms.MOUNTAIN_LAKE_WAVE)
 _check(shaped,"Each watershield form has centered floating pads that follow the mountain lake mesh")

func _cove_pipewort(map: WoodlandWorld, landing: Vector2) -> void:
 var habitats := map.wildlife_habitats
 var rocks := map.habitat_population.cove_rock_footprints
 var sides := Vector2i.ZERO
 var correct_depth := true
 var field_subject := false
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.species!=Plants.PIPEWORT:
   continue
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var floor: Transform3D = habitats.terrain_at.call(point)
   var water: float = habitats.water_at.call(point)
   var head := pose*(Vector3.UP*Plants.PIPEWORT_SCAPE_HEIGHT)
   var leaf := pose*(Vector3.UP*.058)
   correct_depth = correct_depth and bed.region==Landforms.RIDGE_LAKE and is_finite(water)
   correct_depth = correct_depth and not rocks.any(func(rock: Rect2) -> bool: return rock.has_point(point))
   correct_depth = correct_depth and absf(floor.origin.y-pose.origin.y)<.014 and leaf.y<water-.045
   correct_depth = correct_depth and head.y>water+.055 and head.y<water+.125
   if point.y<landing.y-1.25:
    sides.x += 1
   elif point.y>landing.y+1.25:
    sides.y += 1
   else:
    correct_depth = false
   field_subject = field_subject or "Northern pipewort" in map.field_guide.nearby(head,map.global_position,.02)
 _check(correct_depth and sides.x>=22 and sides.y>=22 and field_subject,
  "Northern pipewort roots on both sides of the wading route clear of stones, with submerged leaves and identifiable heads above water")

func _mountain_meadow(map: WoodlandWorld) -> void:
 var habitats := map.wildlife_habitats
 var population := map.habitat_population
 var moose: Dictionary = population.animal_sites.get(&"cow-moose",{})
 var elk: Dictionary = population.animal_sites.get(&"elk-range",{})
 var rabbit: Dictionary = population.animal_sites.get(&"mountain_meadow_rabbit",{})
 var swale: Transform3D = habitats.terrain_at.call(Landforms.MEADOW_SWALE)
 var shoulder: Transform3D = habitats.terrain_at.call(Landforms.MEADOW_SWALE+Vector2(0,4.4))
 _check(not rabbit.is_empty() and habitats.region_at(Landforms.MEADOW_LOOKOUT)==Landforms.RIDGE_MEADOW
  and _dry_trail_grade(map,Trails.CONNECTORS.mountain_meadow)<.75
  and swale.origin.y<shoulder.origin.y-.24 and not is_finite(habitats.water_at.call(Landforms.MEADOW_SWALE)),
  "The meadow spur reaches a dry lookout over a lower swale with a cottontail patrol")
 var white_asters := 0
 var clear_browse := not moose.is_empty() and not elk.is_empty()
 for bed: Dictionary in population.plant_beds:
  if bed.region!=Landforms.RIDGE_MEADOW:
   continue
  if bed.species==Plants.WHITE_ASTER:
   white_asters += bed.plants.size()
  if bed.species==Plants.DOGWOOD and clear_browse:
   for pose: Transform3D in bed.plants:
    var point := Vector2(pose.origin.x,pose.origin.z)
    clear_browse = clear_browse and point.distance_to(moose.center)>moose.radius+.42
    clear_browse = clear_browse and point.distance_to(elk.center)>elk.radius+.42
 _check(white_asters>=42 and clear_browse and map.field_guide.has_subject("Flat-topped white aster"),
  "Both swale margins have white asters in the Field Guide and the large-animal routes clear the thickets")
 var grass := map.get_node_or_null(^"WoodlandExpansion/MountainMeadowGrass") as MultiMeshInstance3D
 _check(grass!=null and grass.multimesh.instance_count>600,
  "Low grass covers the open meadow around the flowering swale")
 var resident := map.edge_fauna.rabbits.filter(func(actor: Dictionary) -> bool:
  return actor.node.get_meta("habitat_id",&"")==Landforms.RIDGE_MEADOW)
 _check(resident.size()==1 and resident[0].node.is_visible_in_tree(),
  "The mountain meadow cottontail spawns on the dry forest edge")

func _woodland_edge_grass(map: WoodlandWorld) -> void:
 var regions := {Landforms.RIDGE_MEADOW:0,Landforms.RIDGE_MIXED:0,Landforms.OAK_OPENING:0}
 var habitats := map.wildlife_habitats
 var sites := map.habitat_population.animal_sites
 var roaming: Array[Dictionary] = [sites.get(&"cow-moose",{}),sites.get(&"elk-range",{})]
 var positioned := true
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.species!=Plants.BOTTLEBRUSH_GRASS:
   continue
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var root: Transform3D = habitats.terrain_at.call(point)
   positioned = positioned and regions.has(bed.region) and habitats.region_at(point)==bed.region
   positioned = positioned and not is_finite(habitats.water_at.call(point)) and Trails.cover(point)<.75
   positioned = positioned and absf(pose.origin.y-root.origin.y)<.021
   for area in roaming:
    positioned = positioned and not area.is_empty() and point.distance_to(area.center)>area.radius+.24
   regions[bed.region] = regions.get(bed.region,0)+1
 _check(positioned and regions[Landforms.RIDGE_MEADOW]>=15 and regions[Landforms.RIDGE_MIXED]>=23
  and regions[Landforms.OAK_OPENING]>=23 and map.field_guide.has_subject("Bottlebrush grass"),
  "Bottlebrush grass grows on dry woodland edges clear of trails and large-animal patrols and appears in the Field Guide")

func _ridge_ecology(map: WoodlandWorld) -> void:
 var habitats := map.wildlife_habitats
 var stops: Array = [Landforms.ridge_site(Vector2(-135,-146)),Landforms.ridge_site(Vector2(-158,-151)),Landforms.OVERLOOK]
 var bands := [Landforms.RIDGE_MIXED,Landforms.RIDGE_CONIFERS,Landforms.RIDGE_LEDGE]
 for index in bands.size():
  _check(habitats.region_at(stops[index])==bands[index],"The switchbacks reach "+String(bands[index]))
 var expansion := map.get_node("WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var mountain := expansion.get_node("MixedForest/AdirondackRidgeForest")
 var stunted := mountain.get_node("WindStuntedFir")
 var scrub := 0
 var heights: Array[float] = []
 var leeward := true
 for batch: MultiMeshInstance3D in stunted.get_children():
  scrub += batch.multimesh.instance_count
  var mesh := batch.multimesh.mesh
  heights.append(mesh.get_aabb().end.y)
  var crown: Variant = mesh.get_meta(Trees.Crown.CROWN,null)
  if crown==null or crown.mesh==null:
   leeward = false
   continue
  var surface: Array = crown.mesh.surface_get_arrays(0)
  var needles: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
  var tags: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
  var sheltered := 0
  var modeled := 0
  for index in needles.size():
   if tags[index].y>=0.0:
    modeled += 1
    sheltered += int(needles[index].x>.08)
  var material := mesh.surface_get_material(1) as ShaderMaterial
  leeward = leeward and modeled>2500 and sheltered>modeled*.87
  leeward = leeward and material.get_shader_parameter("fade_close_atlas")
  leeward = leeward and batch.get_child_count()==batch.multimesh.instance_count
 var ledge_firs := 0
 var all_stunted := true
 for plant: Dictionary in map.field_guide.fixed_by_species.get("Balsam fir",[]):
  var base: Vector3 = plant.base
  var ground := Vector2(base.x,base.z)
  if habitats.region_at(ground)!=Landforms.RIDGE_LEDGE:
   continue
  ledge_firs += 1
  all_stunted = all_stunted and ground.distance_to(Landforms.OVERLOOK)>6.0 and float(plant.height)<1.9
 _check(ledge_firs>=6 and ledge_firs==scrub and all_stunted,
  "The overlook remains open with low balsam fir rooted in surrounding ledge pockets")
 _check(heights.size()==3 and heights[0]<heights[1] and heights[1]<heights[2] and leeward,
  "Summit firs have distinct mat, crooked, and flag forms with modeled needles concentrated to leeward")
 var birds: Array[Node3D] = []
 var butterflies: Array[Node3D] = []
 var butterflies_by_band := {}
 for entry in map.field_guide.animals:
  if entry.species=="BorealChickadee":
   birds.append(entry.node)
  elif entry.species=="CanadianTigerSwallowtail":
   butterflies.append(entry.node)
   butterflies_by_band[entry.node.get_meta("habitat_id",&"")] = true
 _check(birds.size()==2 and expansion.ridge_spruce_perches.size()==2
  and map.field_guide.has_subject("Boreal chickadee"),"Boreal chickadees use two real red spruce branches")
 _check(butterflies.size()==2 and butterflies_by_band.has_all([Landforms.RIDGE_MIXED,Landforms.RIDGE_CONIFERS])
  and map.field_guide.has_subject("Canadian tiger swallowtail"),"Canadian tiger swallowtails visit openings in both forest bands")
 var animals := birds+butterflies
 var homes := {}
 var starts := {}
 for animal: Node3D in animals:
  homes[animal] = animal.get_meta("habitat_id",&"")
  starts[animal] = animal.position
 var moved := {}
 var above_ground := true
 for step in 80:
  map.wildlife._process(.12)
  map.visitors._process(.12)
  for animal: Node3D in animals:
   var at := map.to_local(animal.global_position)
   var point := Vector2(at.x,at.z)
   var surface: Transform3D = habitats.terrain_at.call(point)
   above_ground = above_ground and at.y>=surface.origin.y+.052 and habitats.region_at(point)==homes[animal]
   if animal.position.distance_to(starts[animal])>.21:
    moved[animal] = true
 _check(above_ground and moved.size()==4,"The ridge fliers move above ground within their elevation bands")
 _ridge_polypody(map,expansion)
 _ridge_bluebead_lily(map,expansion)
 _ridge_intermediate_wood_fern(map,expansion)
 _ridge_canada_mayflower(map,expansion)
 _ridge_painted_trillium(map,expansion)
 _ridge_mountain_ash(map,expansion)
 _ridge_hobblebush(map,expansion)
 _ridge_striped_maple(map,expansion)

func _ridge_painted_trillium(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var groups := 0
 var plants := 0
 var grounded := true
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.species!=Plants.PAINTED_TRILLIUM:
   continue
  groups += 1
  plants += bed.plants.size()
  for pose: Transform3D in bed.plants:
   var at := Vector2(pose.origin.x,pose.origin.z)
   var soil := expansion.terrain_pose(at)
   grounded = grounded and absf(soil.origin.y-pose.origin.y)<.015
   grounded = grounded and map.wildlife_habitats.region_at(at)==Landforms.RIDGE_CONIFERS
   grounded = grounded and not is_finite(map.wildlife_habitats.water_at.call(at))
   grounded = grounded and Landforms.trail_cover(at)<=.061
   grounded = grounded and not expansion.ridge_rock_footprints.any(func(rock: Rect2) -> bool:
    return rock.has_point(at))
   grounded = grounded and expansion.ridge_canopy.any(func(trunk: Vector2) -> bool:
    return trunk.distance_squared_to(at)<4.2*4.2)
 var subjects: Array = map.field_guide.fixed_by_species.get("Painted trillium",[])
 var group := expansion.get_node(^"HabitatPlantBeds/adirondack_spruce_fir")
 var forms := true
 for variant in 3:
  var label := "PaintedTrillium" if variant==0 else "PaintedTrillium_%d"%(variant+1)
  var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if batch==null:
   forms = false
   continue
  var mesh := batch.multimesh.mesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var uv: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var flowers := false
  for coords in uv:
   if coords.y<=-1.799 and coords.y>=-1.901:
    flowers = true
    break
  forms = forms and flowers==(variant<2) and material.get_shader_parameter("painted_trillium")==true
 var white := Plants.mesh_for(Plants.TRILLIUM,Plants.material(),0)
 var white_petals := white.surface_get_material(0) as ShaderMaterial
 forms = forms and white_petals.get_shader_parameter("painted_trillium")!=true
 _check(grounded and groups==6 and plants==18 and subjects.size()==plants and forms,
  "Painted trillium grows in small spruce–fir groups with marked flowers, leafy plants and Field Guide sightings")

func _ridge_canada_mayflower(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var colonies := 0
 var plants := 0
 var grounded := true
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.species!=Plants.CANADA_MAYFLOWER:
   continue
  colonies += 1
  plants += bed.plants.size()
  for pose: Transform3D in bed.plants:
   var base := pose.origin
   var at := Vector2(base.x,base.z)
   grounded = grounded and absf(base.y-expansion.terrain_pose(at).origin.y)<.015
   grounded = grounded and map.wildlife_habitats.region_at(at)==Landforms.RIDGE_MIXED
   grounded = grounded and not is_finite(map.wildlife_habitats.water_at.call(at))
   grounded = grounded and Landforms.trail_cover(at)<=.061
 var subjects: Array = map.field_guide.fixed_by_species.get("Canada mayflower",[])
 var group := expansion.get_node(^"HabitatPlantBeds/adirondack_ridge")
 var marker := preload("res://scripts/woodland_mayflower.gd").FLOWER_UV
 var forms := true
 for variant in 3:
  var label := "CanadaMayflower" if variant==0 else "CanadaMayflower_%d"%(variant+1)
  var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if batch==null:
   forms = false
   continue
  var mesh := batch.multimesh.mesh
  var channel: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var flower := false
  for uv in channel:
   if is_equal_approx(uv.y,marker):
    flower = true
    break
  forms = forms and flower==(variant!=1) and mesh.get_aabb().end.y<.24
 _check(grounded and colonies==6 and plants>=120 and subjects.size()==plants and forms,
  "Canada mayflower grows in six mixed-forest colonies with leafy and flowering shoots registered in the Field Guide")

func _ridge_striped_maple(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var grove := expansion.get_node_or_null(^"MixedForest/AdirondackRidgeForest/StripedMapleGrove")
 var subjects: Array = map.field_guide.fixed_by_species.get("Striped maple",[])
 var suitable := grove!=null and grove.get_child_count()==5 and subjects.size()==5
 var seed_bearing := 0
 if grove:
  for tree: MeshInstance3D in grove.get_children():
   var base := tree.position
   var at := Vector2(base.x,base.z)
   suitable = suitable and map.wildlife_habitats.region_at(at)==Landforms.RIDGE_MIXED
   suitable = suitable and not is_finite(map.wildlife_habitats.water_at.call(at))
   suitable = suitable and absf(expansion.terrain_pose(at).origin.y-base.y)<.028
   suitable = suitable and subjects.any(func(subject: Dictionary) -> bool:
    return base.distance_squared_to(subject.base)<.0001)
   var mesh := tree.mesh
   var bounds := mesh.get_aabb()
   var racemes: PackedVector3Array = mesh.get_meta(&"samara_racemes",PackedVector3Array())
   if not racemes.is_empty():
    seed_bearing += 1
   suitable = suitable and mesh.get_surface_count()==(3 if not racemes.is_empty() else 2)
   suitable = suitable and bounds.end.y*tree.basis.y.length()>2.8
   for x: float in [bounds.position.x,bounds.end.x]:
    for z: float in [bounds.position.z,bounds.end.z]:
     var edge := tree.transform*Vector3(x,0,z)
     var point := Vector2(edge.x,edge.z)
     suitable = suitable and Landforms.trail_cover(point)<.04 and Trails.cover(point)<.04
 _check(suitable and seed_bearing==3,
  "Striped maple grows under the mixed canopy off the trail, with three seed-bearing saplings and Field Guide sightings")

func _ridge_hobblebush(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var stand := expansion.get_node_or_null(^"MixedForest/AdirondackRidgeForest/HobblebushThickets")
 var subjects: Array = map.field_guide.fixed_by_species.get("Hobblebush",[])
 var fitted := stand!=null and stand.get_child_count()==6 and subjects.size()==6
 var layered := 0
 var fruiting := 0
 if stand:
  for bush: MeshInstance3D in stand.get_children():
   var base := bush.position
   var point := Vector2(base.x,base.z)
   fitted = fitted and map.wildlife_habitats.region_at(point)==Landforms.RIDGE_MIXED
   fitted = fitted and not is_finite(map.wildlife_habitats.water_at.call(point))
   fitted = fitted and absf(expansion.terrain_pose(point).origin.y-base.y)<.015
   fitted = fitted and subjects.any(func(subject: Dictionary) -> bool:
    return base.distance_squared_to(subject.base)<.0001)
   var mesh := bush.mesh
   var bounds := mesh.get_aabb()
   fitted = fitted and mesh.get_surface_count()==2 and bounds.end.y>.95
   for x: float in [bounds.position.x,bounds.end.x]:
    for z: float in [bounds.position.z,bounds.end.z]:
     var edge := bush.transform*Vector3(x,0,z)
     var at := Vector2(edge.x,edge.z)
     fitted = fitted and Landforms.trail_cover(at)<.04 and Trails.cover(at)<.04
   if mesh.has_meta(&"layer_tip"):
    layered += 1
    var tip := bush.transform*Vector3(mesh.get_meta(&"layer_tip"))
    var dirt := expansion.terrain_pose(Vector2(tip.x,tip.z)).origin.y
    fitted = fitted and tip.y<dirt and dirt-tip.y<.021
   if mesh.has_meta(&"fruit_cluster"):
    fruiting += 1
 _check(fitted and layered==3 and fruiting==4,
  "Hobblebush fills six dry mixed-forest pockets off the trail, with rooted branch tips and fruit-bearing forms")

func _ridge_mountain_ash(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var grove := expansion.get_node_or_null(^"MixedForest/AdirondackRidgeForest/MountainAshGrove")
 var subjects: Array = map.field_guide.fixed_by_species.get("American mountain-ash",[])
 var fixtures := 0
 var grounded := grove!=null and grove.get_child_count()==2
 if grove:
  for tree: MultiMeshInstance3D in grove.get_children():
   var mesh := tree.multimesh.mesh
   grounded = grounded and mesh.get_surface_count()==3 and mesh.get_aabb().end.y>2.8
   fixtures += tree.multimesh.instance_count
 # The headless renderer retains the batch count but does not return instance transforms.
 # Field Guide registrations retain the same placement transforms used to build the batches.
 for subject: Dictionary in subjects:
  var base: Vector3 = subject.base
  var point := Vector2(base.x,base.z)
  var soil := expansion.terrain_pose(point)
  grounded = grounded and absf(soil.origin.y-base.y)<.04 and base.y>=19.8
  grounded = grounded and map.wildlife_habitats.region_at(point)==Landforms.RIDGE_CONIFERS
  var trail := Landforms.ridge_trail_distance(point)
  grounded = grounded and trail>2.8 and trail<5.0
  grounded = grounded and Landforms.trail_cover(point)<.05 and Trails.cover(point)<.05
 _check(grounded and fixtures==4 and subjects.size()==fixtures and map.field_guide.has_subject("American mountain-ash"),
  "Four fruiting mountain-ash trees grow in gaps off the spruce–fir switchbacks and register with the field guide")

func _ridge_intermediate_wood_fern(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var beds := 0
 var count := 0
 var grounded := true
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.species!=Plants.INTERMEDIATE_FERN:
   continue
  beds += 1
  count += bed.plants.size()
  for pose: Transform3D in bed.plants:
   var base := pose.origin
   var at := Vector2(base.x,base.z)
   var soil := expansion.terrain_pose(at)
   grounded = grounded and absf(base.y-soil.origin.y)<.015
   grounded = grounded and not is_finite(map.wildlife_habitats.water_at.call(at))
   grounded = grounded and map.wildlife_habitats.region_at(at)==Landforms.RIDGE_CONIFERS
   grounded = grounded and Landforms.trail_cover(at)<=.061
   grounded = grounded and expansion.ridge_canopy.any(func(trunk: Vector2) -> bool:
    return at.distance_squared_to(trunk)<3.6*3.6)
 var subjects: Array = map.field_guide.fixed_by_species.get("Intermediate wood fern",[])
 _check(grounded and beds>=4 and count>=20 and subjects.size()==count,
  "Intermediate wood fern grows in shaded pockets beside the upper switchbacks and registers in the Field Guide")
 var group := expansion.get_node(^"HabitatPlantBeds/adirondack_spruce_fir")
 var shape = preload("res://scripts/woodland_intermediate_fern.gd")
 var forms := true
 for variant in 3:
  var label := "IntermediateWoodFern" if variant==0 else "IntermediateWoodFern_%d"%(variant+1)
  var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if batch==null:
   forms = false
   continue
  var mesh := batch.multimesh.mesh
  var uv: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var has_sori := false
  for coords in uv:
   if is_equal_approx(coords.y,shape.SORI_MARK):
    has_sori = true
    break
  forms = forms and has_sori==(variant<2) and mesh.get_aabb().size.y>.30
 _check(forms,"Wood fern has separate leafy and spore-bearing forms with modeled sori")

func _ridge_bluebead_lily(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var count := 0
 var beds := 0
 var grounded := true
 for bed: Dictionary in map.habitat_population.plant_beds:
  if bed.species!=Plants.BLUEBEAD_LILY:
   continue
  beds += 1
  count += bed.plants.size()
  for pose: Transform3D in bed.plants:
   var at := Vector2(pose.origin.x,pose.origin.z)
   var soil := expansion.terrain_pose(at)
   grounded = grounded and absf(soil.origin.y-pose.origin.y)<.015
   grounded = grounded and not is_finite(map.wildlife_habitats.water_at.call(at))
   grounded = grounded and map.wildlife_habitats.region_at(at)==Landforms.RIDGE_CONIFERS
   grounded = grounded and Landforms.trail_cover(at)<=.061
   grounded = grounded and expansion.ridge_canopy.any(func(trunk: Vector2) -> bool:
    return at.distance_to(trunk)<2.45)
 var group := expansion.get_node(^"HabitatPlantBeds/adirondack_spruce_fir")
 var forms := true
 for variant in 3:
  var label := "BluebeadLily" if variant==0 else "BluebeadLily_%d"%(variant+1)
  var patch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if patch==null:
   forms = false
   continue
  var channel: PackedVector2Array = patch.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var berries := false
  for uv: Vector2 in channel:
   berries = berries or absf(uv.y+1.42)<.003
  forms = forms and berries==(variant<2)
 var subjects: Array = map.field_guide.fixed_by_species.get("Bluebead lily",[])
 _check(grounded and beds>=3 and count>=30 and subjects.size()==count and forms
  and map.field_guide.has_subject("Bluebead lily"),
  "Bluebead lily grows as fruiting and leafy rosettes on spruce–fir soil beside the upper switchbacks")

func _ridge_polypody(map: WoodlandWorld, expansion: WoodlandWorld.WoodlandExpansion) -> void:
 var boulders := expansion.get_node(^"RidgeAndShoreStones/PolypodyBoulders")
 var ferns: Array = map.field_guide.fixed_by_species.get("Rock polypody",[])
 var colonies := {}
 var fits := true
 for plant: Dictionary in ferns:
  var root: Vector3 = plant.base
  var point := Vector2(root.x,root.z)
  var at := expansion.to_global(root)
  var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.08,at-Vector3.UP*.09,1)
  var hit := expansion.get_world_3d().direct_space_state.intersect_ray(ray)
  var stone: Node = null if hit.is_empty() else hit.collider.get_parent()
  var band: StringName = map.wildlife_habitats.region_at(point)
  if stone and stone.get_parent()==boulders:
   colonies[stone.name] = int(colonies.get(stone.name,0))+1
  fits = fits and stone!=null and stone.get_parent()==boulders and absf(at.y-hit.position.y)<.012
  fits = fits and band in [Landforms.RIDGE_MIXED,Landforms.RIDGE_CONIFERS]
  fits = fits and Landforms.trail_cover(point)<.04 and Trails.cover(point)<.04
  fits = fits and root.y-expansion.terrain_pose(point).origin.y>.060
 _check(fits and ferns.size()>=35 and colonies.size()==3 and colonies.values().min()>=8
  and map.field_guide.has_subject("Rock polypody"),
  "Rock polypody colonizes three solid boulder surfaces off the switchbacks and has a Field Guide entry")

func _summit_plants(map: WoodlandWorld) -> void:
 var expansion := map.get_node("WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var site: Dictionary = map.habitat_population.animal_sites.get(&"red-squirrel",{})
 var under_spruce: bool = not site.is_empty() and site.region==Landforms.RIDGE_CONIFERS \
  and Landforms.ridge_trail_distance(site.center)>=2.0 and expansion.ridge_litter_sites.any(func(spot: Dictionary) -> bool:
   return Vector2(spot.point).distance_squared_to(site.center)<1.28)
 _check(under_spruce,"The red squirrel feeds beside a spruce off the upper switchbacks")
 var stones := expansion.get_node("RidgeAndShoreStones/RidgeGranite") as MultiMeshInstance3D
 var extents := stones.multimesh.mesh.get_aabb().size*.5
 for species: String in ["Mountain sandwort","Three-toothed cinquefoil"]:
  var specimens: Array = map.field_guide.fixed_by_species.get(species,[])
  var sheltered := true
  for plant: Dictionary in specimens:
   var base: Vector3 = plant.base
   var point := Vector2(base.x,base.z)
   var has_rock := expansion.ridge_scree.any(func(rock: Transform3D) -> bool:
    var offset := rock.affine_inverse()*base
    var separation := Vector3(offset.x-clampf(offset.x,-extents.x,extents.x),0,
     offset.z-clampf(offset.z,-extents.z,extents.z))
    return (rock.basis*separation).length()<.61)
   var contact := expansion.terrain_pose(point)
   sheltered = sheltered and has_rock and Landforms.trail_cover(point)<.09 \
    and point.distance_to(Landforms.OVERLOOK)>2.0 and plant.height<.24 \
    and absf(base.y-contact.origin.y)<.02 and map.wildlife_habitats.region_at(point)==Landforms.RIDGE_LEDGE
  _check(specimens.size()>=9 and sheltered and map.field_guide.has_subject(species),
   "%s stays low to the granite outside the summit path (%d plants)" % [species,specimens.size()])

func _summit_map_lichen(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var shelves := expansion.get_node(^"RidgeAndShoreStones/MapLichenLedges")
 var colonies: Array = map.field_guide.fixed_by_species.get("Map lichen",[])
 var rock_names := {}
 var fits := true
 for colony: Dictionary in colonies:
  var base: Vector3 = colony.base
  var point := Vector2(base.x,base.z)
  var at := expansion.to_global(base)
  var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.06,at-Vector3.UP*.09,1)
  var hit := expansion.get_world_3d().direct_space_state.intersect_ray(ray)
  var stone: MeshInstance3D = null if hit.is_empty() else hit.collider.get_parent()
  if stone==null or stone.get_parent()!=shelves:
   fits = false
   continue
  rock_names[stone.name] = true
  var material := stone.material_override as ShaderMaterial
  var patch: Vector4 = material.get_shader_parameter("map_lichen_patch")
  fits = fits and absf(at.y-hit.position.y)<.008 and patch.z>0.0 and patch.w>0.0
  fits = fits and map.wildlife_habitats.region_at(point)==Landforms.RIDGE_LEDGE
  fits = fits and Landforms.trail_cover(point)<.08 and Trails.cover(point)<.08
  var from_tower := (point-Landforms.FIRE_TOWER).rotated(-.16)
  fits = fits and maxf(absf(from_tower.x),absf(from_tower.y))>3.25
  fits = fits and not is_finite(map.wildlife_habitats.water_at.call(point))
  fits = fits and map.field_guide.nearby(base+Vector3.UP*.07,map.global_position,.18).has("Map lichen")
 _check(fits and colonies.size()==3 and rock_names.size()==3 and WoodlandWorld.FieldGuide.category("Map lichen")=="Fungus",
  "Map lichen can be discovered on three solid, exposed granite slabs clear of the trails and tower")

func _sandwort_forms(map: WoodlandWorld) -> void:
 var pockets := map.get_node(^"WoodlandExpansion/RidgeAndShoreStones/SummitSoilPockets")
 var stages_fit := true
 var growth_fits := true
 for variant in 3:
  var species := String(Plants.MOUNTAIN_SANDWORT)
  var label := species if variant==0 else "%s_%d"%[species,variant+1]
  var cushion := pockets.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if cushion==null or cushion.multimesh.instance_count==0:
   stages_fit = false
   growth_fits = false
   continue
  var surface := cushion.multimesh.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
  var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
  var leaves: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
  var top_leaf := 0.0
  var top_bloom := 0.0
  var first_head := INF
  var blooms := 0
  var green_capsules := 0
  var dry_capsules := 0
  var seeds := 0
  for index in colors.size():
   var tint := colors[index]
   var height := vertices[index].y
   var is_bloom := tint.is_equal_approx(SummitPlants.SANDWORT_PETAL)
   var green := tint.is_equal_approx(SummitPlants.SANDWORT_GREEN_FRUIT)
   var dry := tint.is_equal_approx(SummitPlants.SANDWORT_DRY_FRUIT)
   if leaves[index].y>0.0:
    top_leaf = maxf(height,top_leaf)
   if is_bloom or green or dry:
    first_head = minf(height,first_head)
    top_bloom = maxf(height,top_bloom)
   blooms += int(is_bloom)
   green_capsules += int(green)
   dry_capsules += int(dry)
   seeds += int(tint.is_equal_approx(SummitPlants.SANDWORT_SEED))
  growth_fits = growth_fits and top_leaf>.022 and top_leaf<.046 and first_head>top_leaf+.018 and top_bloom<.12
  stages_fit = stages_fit and ((blooms>150)==(variant!=2) and (green_capsules>150)==(variant==1)
   and (dry_capsules>150)==(variant==2) and (seeds>100)==(variant==2))
 _check(growth_fits,"All summit sandwort forms have low leaf cushions with elevated flower or fruit stalks")
 _check(stages_fit,"Sandwort soil pockets contain white flowers, green capsules and dry capsules with seeds")


func _cinquefoil_forms(map: WoodlandWorld) -> void:
 var pockets := map.get_node(^"WoodlandExpansion/RidgeAndShoreStones/SummitSoilPockets")
 var leaves_fit := true
 var head_stages := true
 for variant in 3:
  var species := String(Plants.TOOTHED_CINQUEFOIL)
  var label := species if variant==0 else "%s_%d"%[species,variant+1]
  var mat := pockets.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if mat==null or mat.multimesh.instance_count==0:
   leaves_fit = false
   head_stages = false
   continue
  var mesh := mat.multimesh.mesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var arrays := mesh.surface_get_arrays(0)
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var green := 0
  var red := 0
  var stipules := 0
  var petals := 0
  var young_fruit := 0
  var ripe_fruit := 0
  for index in colors.size():
   var tint := colors[index]
   if tags[index].y>=0.0:
    green += int(tint.g>tint.r*1.10)
    red += int(tint.r>tint.g*1.23)
   stipules += int(tint.is_equal_approx(SummitPlants.CINQUEFOIL_STIPULE))
   petals += int(tint.is_equal_approx(SummitPlants.CINQUEFOIL_PETAL))
   young_fruit += int(tint.is_equal_approx(SummitPlants.CINQUEFOIL_YOUNG_ACHENE))
   ripe_fruit += int(tint.is_equal_approx(SummitPlants.CINQUEFOIL_RIPE_ACHENE))
  leaves_fit = leaves_fit and mesh.get_aabb().end.y<.17 and is_equal_approx(material.get_shader_parameter("leaf_gloss"),.47)
  leaves_fit = leaves_fit and green>300 and (red>100)==(variant==2) and stipules>140
  head_stages = head_stages and (petals>100)==(variant!=2) and (young_fruit>200)==(variant==1)
  head_stages = head_stages and (ripe_fruit>200)==(variant==2)
 _check(leaves_fit,"Summit cinquefoil forms low glossy mats with stipules and some red leaves on fruiting plants")
 _check(head_stages,"Summit cinquefoil has white flowers and separate young and ripe achene heads")


func _dry_trail_grade(map: WoodlandWorld, path: Array) -> float:
 var steepest := 0.0
 for index in range(1,path.size()):
  var start: Vector2 = path[index-1]
  var finish: Vector2 = path[index]
  var samples := ceili(start.distance_to(finish)*2.0)
  var run := start.distance_to(finish)/samples
  var previous := INF
  for step in samples+1:
   var point := start.lerp(finish,float(step)/samples)
   var support := map.vegetation.surface_at.call(point) as Transform3D
   var world_point := map.to_global(support.origin)
   if is_finite(map.water_level_at(world_point.x,world_point.z)) or support.basis.y.y<cos(deg_to_rad(55.0)):
    return INF
   if step>0:
    steepest = maxf(steepest,absf(support.origin.y-previous)/run)
   previous = support.origin.y
 return steepest

func _pollinator_forage(map: WoodlandWorld) -> void:
 var workers := map.small_fauna.bumblebees.filter(func(worker: Dictionary) -> bool: return not worker.hanging)
 var mint: PackedVector3Array = map.vegetation.meadow_flowers.get(Plants.VIRGINIA_MOUNTAIN_MINT,PackedVector3Array())
 var flowers := map.small_fauna.habitat_flowers
 _check(workers.size()==5 and map.field_guide.has_subject("Common eastern bumble bee"),
  "Five common eastern bumble bee workers and their Field Guide entry are present")
 var sites := {&"pond_meadow":0,&"ontario_backshore_meadow":0,Landforms.RIDGE_MEADOW:0}
 var on_mint := 0
 var on_bergamot := 0
 for worker: Dictionary in workers:
  var bee: Bumblebee = worker.node
  var stops: PackedVector3Array = worker.stops
  var wing := bee.wings[0]
  var region: StringName = bee.get_meta("habitat_id",&"")
  var aster: PackedVector3Array = flowers.get(region,{}).get(Plants.ASTER,PackedVector3Array())
  var white: PackedVector3Array = flowers.get(region,{}).get(Plants.WHITE_ASTER,PackedVector3Array())
  var bergamot: PackedVector3Array = flowers.get(region,{}).get(Plants.WILD_BERGAMOT,PackedVector3Array())
  var mixed := region==Landforms.RIDGE_MEADOW and stops.size()==2 and white.has(stops[0]) and aster.has(stops[1])
  var uses_mint := stops.size()>=2
  var uses_aster := stops.size()>=2
  for stop: Vector3 in stops:
   uses_mint = uses_mint and region==&"pond_meadow" and mint.has(stop)
   uses_aster = uses_aster and aster.has(stop)
  var meadow_mix := region==&"pond_meadow" and stops.size()==3 and aster.has(stops[0]) \
   and aster.has(stops[1]) and bergamot.has(stops[2])
  if uses_mint:on_mint += 1
  if uses_aster and sites.has(region):sites[region] += 1
  if mixed:sites[region] += 1
  if meadow_mix:
   on_bergamot += 1
   sites[region] += 1
  var visited := {}
  var in_flight := false
  var in_meadow := true
  for tick in 64:
   map.small_fauna._process(.125)
   var point := Vector2(bee.position.x,bee.position.z)
   in_meadow = in_meadow and bee.is_visible_in_tree() and map.wildlife_habitats.region_at(point)==region
   in_meadow = in_meadow and not is_finite(map.wildlife_habitats.water_at.call(point))
   var near_flower := false
   for stop: Vector3 in stops:
    var distance := bee.position.distance_to(stop+Vector3.UP*.0035)
    near_flower = near_flower or distance<.04
    if distance<.004 and absf(wing.rotation.y)>1.0:
     visited[stop] = true
   in_flight = in_flight or (not near_flower and absf(wing.rotation.y)<.30)
  _check((uses_mint or uses_aster or mixed or meadow_mix) and in_meadow and visited.size()==stops.size() and in_flight,
   "%s visits its rendered flower heads over dry %s (%d/%d visited)" % [bee.name,region,visited.size(),stops.size()])
 _check(on_mint==2 and on_bergamot==1 and sites[&"pond_meadow"]==1 and sites[&"ontario_backshore_meadow"]==1
  and sites[Landforms.RIDGE_MEADOW]==1,
  "Pond Meadow has two mint workers and an aster-and-bergamot worker, Backshore has an aster worker, and Adirondack Meadow has a mixed-aster worker")
 _ridge_pollinators(map)
 _meadow_monarch(map,&"ontario_backshore_meadow",[Plants.COMMON_MILKWEED,Plants.ASTER])
 _meadow_monarch(map,&"pond_meadow",[Plants.COMMON_MILKWEED,Plants.ASTER])
 _meadow_monarch(map,Landforms.OAK_OPENING,[Plants.COMMON_MILKWEED,Plants.BUTTERFLY_WEED,Plants.SMOOTH_ASTER])

func _meadow_monarch(map: WoodlandWorld, region: StringName, species: Array[StringName]) -> void:
 var flowers: Dictionary = map.small_fauna.habitat_flowers.get(region,{})
 var monarch: Dictionary = {}
 for candidate: Dictionary in map.small_fauna.butterflies:
  var stops: PackedVector3Array = candidate.get("nectar_stops",PackedVector3Array())
  if stops.size()!=species.size():
   continue
  var matches := true
  for index in species.size():
   matches = matches and flowers.get(species[index],PackedVector3Array()).has(stops[index])
  if matches:
   monarch = candidate
   break
 if monarch.is_empty():
  _check(false,"A monarch in %s has nectar stops on all its modeled flowers" % region)
  return
 var nectar: PackedVector3Array = monarch.nectar_stops
 var butterfly: Node3D = monarch.node
 var reached := {}
 var airborne := false
 var stayed := true
 for tick in (80 if nectar.size()==2 else 120):
  map.small_fauna._process(.125)
  var point := Vector2(butterfly.position.x,butterfly.position.z)
  stayed = stayed and butterfly.is_visible_in_tree() and map.wildlife_habitats.region_at(point)==region \
   and not is_finite(map.wildlife_habitats.water_at.call(point))
  var on_flower := false
  for stop in nectar:
   if butterfly.position.distance_to(stop+Vector3.UP*.018)<.008:
    on_flower = true
    reached[stop] = true
  airborne = airborne or not on_flower
 _check(stayed and reached.size()==nectar.size() and airborne,
  "The monarch in %s visits all %d flower stops within its dry habitat" % [region,nectar.size()])

func _wetland_darners(map: WoodlandWorld) -> void:
 var wildlife := map.wildlife
 var expansion := map.get_node("WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var seen := {}
 var original_time := wildlife.time
 var original_players := wildlife.frog_positions
 wildlife.frog_positions = PackedVector3Array()
 for site in wildlife.habitat_darners:
  var insect: Node3D = site.node
  var region: StringName = site.region
  var perch: Transform3D = site.perch
  var grips: PackedVector3Array = expansion.darner_grips.get(region,PackedVector3Array())
  var rest: Vector3 = site.curve[0]
  var native_grip := grips.has(perch.origin) and insect.scale.x<.5
  var perched := false
  var hunting := false
  var above_surface := true
  var returned := false
  for step in 144:
   wildlife.time = step*.06-float(site.clock_offset)
   wildlife._update_darners()
   wildlife._respect_habitats()
   var point := Vector2(insect.position.x,insect.position.z)
   var surface: float = map.wildlife_habitats.water_at.call(point)
   above_surface = above_surface and insect.is_visible_in_tree() and is_finite(surface) \
    and insect.position.y>surface+.12 and map.wildlife_habitats.region_at(point)==region
   var at_stalk := insect.position.distance_to(rest)<.003 and insect.rotation.x>1.2
   perched = perched or at_stalk
   hunting = hunting or insect.position.distance_to(rest)>.90
   returned = returned or (hunting and at_stalk)
  wildlife.time = .30-float(site.clock_offset)
  wildlife.frog_positions = PackedVector3Array([wildlife.to_global(rest)])
  wildlife._update_darners(.02)
  wildlife.time += .55
  wildlife._update_darners(.55)
  var startled := insect.position.distance_to(rest)>.07
  wildlife.frog_positions = PackedVector3Array()
  _check(native_grip and perched and hunting and returned and startled and above_surface,
   "%s darner hangs from a rendered stem, patrols above water, returns, and takes off when approached" % region)
  seen[region] = true
 wildlife.time = original_time
 wildlife.frog_positions = original_players
 wildlife._update_darners()
 wildlife._respect_habitats()
 _check(wildlife.dragonflies.size()==4 and wildlife.habitat_darners.size()==3 and seen.has_all([
  &"woodland_lakeshore",&"ontario_barrier_bay",Landforms.RIDGE_LAKE]) and map.field_guide.has_subject("Common green darner"),
  "Woodland Lake, Barrier Bay and the mountain cove each have a darner and share the Field Guide entry")

func _ridge_pollinators(map: WoodlandWorld) -> void:
 var regions := {Landforms.RIDGE_CONIFERS:0,Landforms.RIDGE_LEDGE:0}
 var flowers := map.small_fauna.habitat_flowers
 for worker: Dictionary in map.small_fauna.bumblebees:
  if not worker.hanging:
   continue
  var bee: Bumblebee = worker.node
  var wing := bee.wings[0]
  var region: StringName = bee.get_meta("habitat_id",&"")
  var blooms: PackedVector3Array = flowers.get(region,{}).get(Plants.BOG_BILBERRY,PackedVector3Array())
  var stops: PackedVector3Array = worker.stops
  var on_route := stops.size()>=2 and bee.name.begins_with("TricoloredBumbleBee")
  for stop: Vector3 in stops:
   on_route = on_route and blooms.has(stop)
  var visited := {}
  var flying := false
  for tick in 64:
   map.small_fauna._process(.125)
   var point := Vector2(bee.position.x,bee.position.z)
   var support: Transform3D = map.wildlife_habitats.terrain_at.call(point)
   on_route = on_route and bee.is_visible_in_tree() and map.wildlife_habitats.region_at(point)==region
   on_route = on_route and bee.position.y>=support.origin.y+.009
   if absf(bee.rotation.z-PI)<.06 and bee.proboscis.visible:
    var mouth := bee.proboscis.to_global(Vector3.FORWARD*Bumblebee.PROBE_LENGTH)
    for stop: Vector3 in stops:
     if bee.position.y<stop.y and mouth.distance_to(map.small_fauna.to_global(stop))<.0065:
      visited[stop] = true
   flying = flying or (absf(bee.rotation.z)<.2 and absf(wing.rotation.y)<.30)
  if on_route and visited.size()==stops.size() and flying and regions.has(region):
   regions[region] += 1
  _check(on_route and visited.size()==stops.size() and flying,
   "%s flies and clings below modeled bilberry flowers in %s (%d/%d visited)" % [bee.name,region,visited.size(),stops.size()])
 _check(regions[Landforms.RIDGE_CONIFERS]==1 and regions[Landforms.RIDGE_LEDGE]==1 \
  and map.field_guide.has_subject("Bog bilberry") and map.field_guide.has_subject("Tricolored bumble bee"),
  "Both upper ridge habitats have bilberry patches and a resident tricolored worker with Field Guide entries")
 var contact_mesh := true
 var forms_fit := true
 for variant in 3:
  var mesh := Plants.mesh_for(Plants.BOG_BILBERRY,Plants.material(),variant)
  var anchors: PackedVector3Array = mesh.get_meta("nectar",PackedVector3Array())
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var arrays := mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var open_bells := PackedVector3Array()
  var green_fruit := 0
  var dusty_fruit := 0
  var bud_scales := 0
  for index in tags.size():
   var tag := tags[index]
   if is_equal_approx(tag.y,SummitPlants.BILBERRY_FLOWER_UV):
    open_bells.append(vertices[index])
   if is_equal_approx(tag.y,Forms.BERRY_BLOOM_UV):
    green_fruit += int(tag.x<.20)
    dusty_fruit += int(tag.x>.65)
   bud_scales += int(colors[index].is_equal_approx(SummitPlants.BILBERRY_BUD_SCALE))
  contact_mesh = contact_mesh and (anchors.is_empty() if variant==2 else anchors.size()>=8)
  for anchor: Vector3 in anchors:
   contact_mesh = contact_mesh and open_bells.has(anchor)
  forms_fit = forms_fit and material.get_shader_parameter("glaucous_leaf_underside") and bud_scales>100
  forms_fit = forms_fit and (open_bells.size()>150)==(variant!=2)
  forms_fit = forms_fit and (green_fruit>100)==(variant==2) and (dusty_fruit>100)==(variant==2)
 _check(contact_mesh,"Bilberry nectar anchors sit on the flower mouths and the fruiting variant has no anchors")
 _check(forms_fit,"Bog bilberry has pale leaf undersides, scaled buds, hanging flowers and waxy fruit forms")

func _cinnamon_fern(map: WoodlandWorld) -> void:
 const CinnamonFern = preload("res://scripts/woodland_cinnamon_fern.gd")
 var population := map.habitat_population
 var crowns := 0
 var on_banks := true
 for bed: Dictionary in population.plant_beds:
  if bed.species!=Plants.CINNAMON_FERN:
   continue
  for pose: Transform3D in bed.plants:
   crowns += 1
   var at := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(at,&"maple_swamp",WoodlandWorld.HabitatPopulation.Medium.BANK,Vector2(.06,.34))
   on_banks = on_banks and absf(pose.origin.y-soil.origin.y)<.015
   on_banks = on_banks and WoodlandWorld.WoodlandWetlands.ROOT_MOUNDS.any(func(mound: Vector4) -> bool:
    var distance := at.distance_to(Vector2(mound.x,mound.y))
    return distance>.53 and distance<1.45)
 var subjects: Array = map.field_guide.fixed_by_species.get("Cinnamon fern",[])
 var group := map.get_node(^"WoodlandExpansion/HabitatPlantBeds/maple_swamp")
 var forms := true
 var instanced := 0
 for variant in 3:
  var label := "CinnamonFern" if variant==0 else "CinnamonFern_%d"%(variant+1)
  var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if batch==null:
   forms = false
   continue
  instanced += batch.multimesh.instance_count
  var mesh := batch.multimesh.mesh
  var channel: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var spore_count := 0
  for hint in channel:
   spore_count += int(is_equal_approx(hint.y,CinnamonFern.SPORE_MARK))
  forms = forms and (spore_count>100)==(variant<2) and mesh.get_aabb().size.y>.40
 _check(on_banks and crowns==13 and subjects.size()==crowns and instanced==crowns and forms,
  "Maple Swamp cinnamon fern crowns sit on damp soil and spawn mature and spring forms with guide sightings")

func _spotted_joe_pye(map: WoodlandWorld) -> void:
 const JoePye = preload("res://scripts/woodland_spotted_joe_pye.gd")
 const Vegetation = preload("res://scripts/woodland_vegetation.gd")
 var population := map.habitat_population
 var planted := {}
 var rooted := true
 for bed in population.plant_beds:
  if bed.species!=Plants.SPOTTED_JOE_PYE:
   continue
  var region: StringName = bed.region
  planted[region] = int(planted.get(region,0))+bed.plants.size()
  for pose: Transform3D in bed.plants:
   var at := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(at,region,bed.medium,bed.band)
   rooted = rooted and absf(soil.origin.y-pose.origin.y)<.018
   rooted = rooted and Trails.connector_distance(at)>.95
   if region==&"pond_meadow":
    rooted = rooted and Vegetation.swale_weight(at)>=.539
 var subjects: Array = map.field_guide.fixed_by_species.get("Spotted Joe-Pye weed",[])
 var instanced := 0
 var detailed := true
 for region in ["pond_meadow","woodland_marsh"]:
  var group := map.get_node(^"WoodlandExpansion/HabitatPlantBeds").get_node_or_null(NodePath(region))
  for variant in 3:
   var label := String(Plants.SPOTTED_JOE_PYE) if variant==0 else "%s_%d"%[Plants.SPOTTED_JOE_PYE,variant+1]
   var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D if group else null
   if not batch:
    detailed = false
    continue
   instanced += batch.multimesh.instance_count
   var mesh: Mesh = batch.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
   detailed = detailed and material.get_shader_parameter("spotted_joe_pye")
   detailed = detailed and tags.has(Vector2(.5,JoePye.STEM_UV))
   detailed = detailed and tags.has(Vector2(.5,JoePye.BLOOM_UV))==(variant<2)
   detailed = detailed and tags.has(Vector2(.5,JoePye.SEED_UV))==(variant==2)
   var size := mesh.get_aabb().size
   detailed = detailed and size.y>1.06 and maxf(size.x,size.z)>.30
 _check(rooted and detailed and planted.size()==2 and instanced==subjects.size()
  and instanced==int(planted.get(&"pond_meadow",0))+int(planted.get(&"woodland_marsh",0)),
  "Spotted Joe-Pye weed follows damp swale and bank terrain and has discoverable spotted, flowering, and fruiting forms")

func _buttonbush(map: WoodlandWorld) -> void:
 const Buttonbush = preload("res://scripts/woodland_buttonbush.gd")
 const Population = WoodlandWorld.HabitatPopulation
 var population := map.habitat_population
 var group := map.get_node(^"WoodlandExpansion/HabitatPlantBeds/ontario_barrier_bay")
 var rooted := true
 var count := 0
 var beds := 0
 for bed in population.plant_beds:
  if bed.species!=Plants.BUTTONBUSH:
   continue
  beds += 1
  count += bed.plants.size()
  for pose: Transform3D in bed.plants:
   var at := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(at,&"ontario_barrier_bay",Population.Medium.WATER,Vector2(.035,.176))
   rooted = rooted and absf(soil.origin.y-pose.origin.y)<.018 and Landforms.inlet_distance(at)>=7.0
   rooted = rooted and Trails.connector_distance(at)>=1.50
 var subjects: Array = map.field_guide.fixed_by_species.get("Common buttonbush",[])
 var rendered := 0
 var anatomy := true
 for variant in 3:
  var label := String(Plants.BUTTONBUSH) if variant==0 else "%s_%d"%[Plants.BUTTONBUSH,variant+1]
  var stand := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not stand:
   anatomy = false
   continue
  var mesh := stand.multimesh.mesh
  var uv: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  anatomy = anatomy and uv.has(Vector2(.5,Buttonbush.FLOWER_UV))==(variant<2)
  anatomy = anatomy and uv.has(Vector2(.5,Buttonbush.FRUIT_UV))==(variant==2)
  anatomy = anatomy and mesh.get_aabb().size.y>1.15 and mesh.get_aabb().size.x>.74
  anatomy = anatomy and stand.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  anatomy = anatomy and (stand.layers & WoodlandWorld.WoodlandExpansion.LAKE_REFLECTION_SOURCES)!=0
  rendered += stand.multimesh.instance_count
 _check(rooted and anatomy and beds==4 and count>=9 and count==rendered and count==subjects.size(),
  "Buttonbush roots in shallow sheltered water and shows distinct flower and fruit globes (%d shrubs)" % count)

func _wild_bergamot(map: WoodlandWorld) -> void:
 const Bergamot = preload("res://scripts/woodland_wild_bergamot.gd")
 const Vegetation = preload("res://scripts/woodland_vegetation.gd")
 const Population = WoodlandWorld.HabitatPopulation
 var region := &"pond_meadow"
 var population := map.habitat_population
 var group := map.get_node(^"WoodlandExpansion/HabitatPlantBeds/pond_meadow")
 var crowns: Array[Transform3D] = []
 var beds := 0
 var rooted := true
 for bed in population.plant_beds:
  if bed.species!=Plants.WILD_BERGAMOT:
   continue
  beds += 1
  crowns.append_array(bed.plants)
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(point,region,Population.Medium.DRY,Vector2(.09,1.15))
   rooted = rooted and bed.region==region and absf(pose.origin.y-soil.origin.y)<.016
   rooted = rooted and Vegetation.swale_weight(point)<=.32 and Trails.connector_distance(point)>=.68
 var subjects: Array = map.field_guide.fixed_by_species.get("Wild bergamot",[])
 var flowers: PackedVector3Array = map.small_fauna.habitat_flowers.get(region,{}).get(Plants.WILD_BERGAMOT,[])
 var rendered := 0
 var anatomy := true
 for variant in 3:
  var label := String(Plants.WILD_BERGAMOT) if variant==0 else "%s_%d"%[Plants.WILD_BERGAMOT,variant+1]
  var stand := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not stand:
   anatomy = false
   continue
  var mesh := stand.multimesh.mesh
  var arrays := mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var nectar: PackedVector3Array = mesh.get_meta("nectar",PackedVector3Array())
  anatomy = anatomy and tags.has(Vector2(.5,Bergamot.BLOOM_UV))==(variant<2)
  anatomy = anatomy and tags.has(Vector2(.5,Bergamot.CALYX_UV))==(variant==2)
  anatomy = anatomy and nectar.size()==(0 if variant==2 else variant+2)
  for mouth in nectar:
   var near_corolla := false
   for index in vertices.size():
    if is_equal_approx(tags[index].y,Bergamot.BLOOM_UV) and vertices[index].distance_squared_to(mouth)<.0025*.0025:
     near_corolla = true
     break
   anatomy = anatomy and near_corolla
   # The headless renderer does not retain every MultiMesh transform.
   for index in range(variant,crowns.size(),3):
    anatomy = anatomy and flowers.has(crowns[index]*mouth)
  rendered += stand.multimesh.instance_count
 _check(rooted and beds==4 and crowns.size()==16 and rendered==16 and subjects.size()==16,
  "Pond Meadow has sixteen discoverable bergamot clumps rooted above the swale")
 _check(anatomy and flowers.size()==27,
  "Bergamot flower mouths have nectar stops and dry seed heads have no stops")

func _boneset(map: WoodlandWorld) -> void:
 const Boneset = preload("res://scripts/woodland_boneset.gd")
 const Vegetation = preload("res://scripts/woodland_vegetation.gd")
 const Population = WoodlandWorld.HabitatPopulation
 var population := map.habitat_population
 var planted := {&"pond_meadow":0,&"woodland_marsh":0}
 var rooted := true
 for bed in population.plant_beds:
  if bed.species!=Plants.BONESET:
   continue
  var region: StringName = bed.region
  planted[region] = int(planted.get(region,0))+bed.plants.size()
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(point,region,bed.medium,bed.band)
   rooted = rooted and absf(pose.origin.y-soil.origin.y)<.017
   if region==&"pond_meadow":
    rooted = rooted and bed.medium==Population.Medium.DRY and Vegetation.swale_weight(point)>=.43
   else:
    rooted = rooted and region==&"woodland_marsh" and bed.medium==Population.Medium.BANK
 var subjects: Array = map.field_guide.fixed_by_species.get("Common boneset",[])
 var cover := map.get_node(^"WoodlandExpansion/HabitatPlantBeds")
 var forms := true
 var rendered := 0
 for region: StringName in planted:
  var group := cover.get_node(NodePath(region))
  var count := 0
  for variant in 3:
   var label := String(Plants.BONESET) if variant==0 else "%s_%d"%[Plants.BONESET,variant+1]
   var stand := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if not stand:
    forms = false
    continue
   count += stand.multimesh.instance_count
   var mesh := stand.multimesh.mesh
   var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
   var upper_collars := 0
   for tag in tags:
    if is_equal_approx(tag.y,Boneset.COLLAR_UV):
     upper_collars += 1
   forms = forms and upper_collars>=56 and mesh.get_aabb().size.y>.80
   forms = forms and tags.has(Vector2(.5,Boneset.BLOOM_UV))==(variant<2)
   forms = forms and tags.has(Vector2(.5,Boneset.FRUIT_UV))==(variant==2)
  rooted = rooted and count==planted[region]
  rendered += count
 _check(rooted and planted.size()==2 and planted[&"pond_meadow"]>=6 and planted[&"woodland_marsh"]>=10
  and subjects.size()==rendered,"Common boneset is discoverable in the damp swale and on rooted marsh shelves (%d plants)"%rendered)
 _check(forms,"Boneset has joined leaf collars, white disk flowers, and tufted dry fruits")

func _prairie_dropseed(map: WoodlandWorld) -> void:
 const Dropseed = preload("res://scripts/woodland_prairie_dropseed.gd")
 const Population = WoodlandWorld.HabitatPopulation
 var population := map.habitat_population
 var planted := 0
 var beds := 0
 var rooted := true
 for bed in population.plant_beds:
  if bed.species!=Plants.PRAIRIE_DROPSEED:
   continue
  beds += 1
  planted += bed.plants.size()
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(point,Landforms.OAK_OPENING,Population.Medium.DRY,bed.band)
   rooted = rooted and bed.region==Landforms.OAK_OPENING and bed.medium==Population.Medium.DRY
   rooted = rooted and absf(pose.origin.y-soil.origin.y)<.017 and Landforms.trail_cover(point)<=.12
   rooted = rooted and Trails.connector_distance(point)>=1.10
 var group := map.get_node(^"WoodlandExpansion/HabitatPlantBeds/oak_opening")
 var subjects: Array = map.field_guide.fixed_by_species.get("Prairie dropseed",[])
 var rendered := 0
 var forms := true
 for variant in 3:
  var label := String(Plants.PRAIRIE_DROPSEED) if variant==0 else "%s_%d"%[Plants.PRAIRIE_DROPSEED,variant+1]
  var stand := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not stand:
   forms = false
   continue
  rendered += stand.multimesh.instance_count
  var mesh := stand.multimesh.mesh
  var arrays := mesh.surface_get_arrays(0)
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var outside_blades := 0
  var raised_branches := 0
  for index in tags.size():
   var mark := tags[index].y
   var vertex := vertices[index]
   if mark>=0.0 and vertex.y<.29 and Vector2(vertex.x,vertex.z).length_squared()>.22*.22:
    outside_blades += 1
   elif is_equal_approx(mark,Dropseed.PANICLE_UV) and vertex.y>.44:
    raised_branches += 1
  forms = forms and outside_blades>100 and raised_branches>100
  forms = forms and tags.has(Vector2(.5,Dropseed.SPIKELET_UV))
  forms = forms and tags.has(Vector2(.5,Dropseed.FRUIT_UV))==(variant==2)
 _check(rooted and beds==4 and planted==20 and rendered==planted and subjects.size()==planted,
  "Oak Opening has twenty discoverable prairie dropseed clumps rooted away from the trail")
 _check(forms,"Prairie dropseed has low arching blades, raised branched panicles, and separate ripe fruits")

func _smooth_blue_aster(map: WoodlandWorld) -> void:
 const SmoothAster = preload("res://scripts/woodland_smooth_aster.gd")
 const MeadowHeads = preload("res://scripts/woodland_meadow_heads.gd")
 const Population = WoodlandWorld.HabitatPopulation
 const Vegetation = preload("res://scripts/woodland_vegetation.gd")
 var population := map.habitat_population
 var crowns := {&"pond_meadow":0,Landforms.OAK_OPENING:0}
 var rooted := true
 for bed in population.plant_beds:
  if bed.species!=Plants.SMOOTH_ASTER:
   continue
  var region: StringName = bed.region
  crowns[region] = int(crowns.get(region,0))+bed.plants.size()
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(point,region,Population.Medium.DRY,bed.band)
   rooted = rooted and bed.medium==Population.Medium.DRY and absf(pose.origin.y-soil.origin.y)<.017
   if region==&"pond_meadow":
    rooted = rooted and Vegetation.swale_weight(point)<=.30
 var subjects: Array = map.field_guide.fixed_by_species.get("Smooth blue aster",[])
 var cover := map.get_node(^"WoodlandExpansion/HabitatPlantBeds")
 var forms := true
 var rendered := 0
 for region: StringName in crowns:
  var group := cover.get_node(NodePath(region))
  var count := 0
  for variant in 3:
   var label := String(Plants.SMOOTH_ASTER) if variant==0 else "%s_%d"%[Plants.SMOOTH_ASTER,variant+1]
   var stand := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if not stand:
    forms = false
    continue
   count += stand.multimesh.instance_count
   var mesh := stand.multimesh.mesh
   var arrays := mesh.surface_get_arrays(0)
   var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var open_disks := {}
   var clasp := false
   for index in tags.size():
    if is_equal_approx(tags[index].y,MeadowHeads.ASTER_OPEN_DISK_UV):
     open_disks[points[index]] = true
    elif is_equal_approx(tags[index].y,SmoothAster.CLASP_UV):
     clasp = true
   var nectar: PackedVector3Array = mesh.get_meta("nectar",PackedVector3Array())
   forms = forms and clasp and mesh.get_aabb().size.y>.58
   forms = forms and tags.has(Vector2(.5,MeadowHeads.SMOOTH_ASTER_RAY_UV))==(variant<2)
   forms = forms and tags.has(Vector2(.51,MeadowHeads.ASTER_PAPPUS_UV))==(variant==2)
   forms = forms and nectar.is_empty()==(variant==2)
   for landing in nectar:
    forms = forms and open_disks.has(landing)
  rooted = rooted and count==crowns[region]
  rendered += count
 _check(rooted and crowns.size()==2 and crowns[&"pond_meadow"]>=4 and crowns[Landforms.OAK_OPENING]>=12
  and subjects.size()==rendered,"Smooth blue aster occupies sunny meadow and oak-opening soil (%d plants)"%rendered)
 _check(forms,"Smooth blue aster has clasping leaves, open disks with nectar, and tufted fruit heads")

func _red_trillium(map: WoodlandWorld) -> void:
 const Population = WoodlandWorld.HabitatPopulation
 const REGION := &"hardwood_forest"
 var population := map.habitat_population
 var rooted := true
 var plants := 0
 var patches := 0
 for bed in population.plant_beds:
  if bed.species!=Plants.RED_TRILLIUM:
   continue
  patches += 1
  for pose: Transform3D in bed.plants:
   plants += 1
   var point := Vector2(pose.origin.x,pose.origin.z)
   var soil := population.contact(point,REGION,Population.Medium.DRY,bed.band)
   rooted = rooted and bed.region==REGION and bed.medium==Population.Medium.DRY
   rooted = rooted and absf(pose.origin.y-soil.origin.y)<.017
   rooted = rooted and population.trail_distance.call(point)>=.85 and Trails.connector_distance(point)>=.68

 var forms := true
 var rendered := 0
 var group := map.get_node(^"WoodlandExpansion/HabitatPlantBeds/hardwood_forest")
 for variant in 3:
  var label := String(Plants.RED_TRILLIUM) if variant==0 else "%s_%d"%[Plants.RED_TRILLIUM,variant+1]
  var stand := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not stand:
   forms = false
   continue
  rendered += stand.multimesh.instance_count
  var mesh := stand.multimesh.mesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var arrays := mesh.surface_get_arrays(0)
  var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var bracts := {}
  var sepals := {}
  var petals := {}
  var berry := false
  var pigment := true
  for i in tags.size():
   var tag := tags[i]
   if tag.is_equal_approx(Vector2(.5,1.0)):
    bracts[points[i]] = true
   elif tag.is_equal_approx(Vector2(.5,Plants.TRILLIUM_SEPAL_UV+1.0)):
    sepals[points[i]] = true
   elif tag.is_equal_approx(Vector2(.5,Plants.TRILLIUM_PETAL_UV-.10)):
    petals[points[i]] = true
    pigment = pigment and colors[i].r-colors[i].g>.11 and colors[i].b>colors[i].g
   elif is_equal_approx(tag.y,Plants.TRILLIUM_FRUIT_UV):
    berry = true
    pigment = pigment and colors[i].r-colors[i].g>.11 and colors[i].b>colors[i].g
  forms = forms and material!=null and material.get_shader_parameter("trillium_leaf")
  forms = forms and bracts.size()==3 and sepals.size()==3 and pigment
  forms = forms and petals.size()==(3 if variant<2 else 0) and berry==(variant==2)

 var subjects: Array = map.field_guide.fixed_by_species.get("Red trillium",[])
 _check(rooted and patches==4 and plants>=14 and rendered==plants and subjects.size()==plants,
  "Red trillium roots in four hardwood patches above the vernal pond (%d plants)"%plants)
 _check(forms,"Red trillium has a three-bract whorl, separate maroon petals and a burgundy berry")

func _habitat_population(map: WoodlandWorld) -> void:
 const Population = WoodlandWorld.HabitatPopulation
 var population := map.habitat_population
 var zones := {}
 var plant_count := 0
 var suitable := true
 var layers := {}
 for bed in population.plant_beds:
  zones[bed.region] = true
  layers[bed.medium] = true
  for pose: Transform3D in bed.plants:
   plant_count += 1
   var point := Vector2(pose.origin.x,pose.origin.z)
   var terrain := population.contact(point,bed.region,bed.medium,bed.band)
   suitable = suitable and terrain.origin!=Vector3.INF
   if Plants.SUBMERGED_HEIGHTS.has(bed.species):
    var surface: float = map.wildlife_habitats.water_at.call(point)
    suitable = suitable and pose.origin.y+pose.basis.y.y*float(Plants.SUBMERGED_HEIGHTS[bed.species])<surface
   elif bed.species==Plants.CELERY:
    var surface: float = map.wildlife_habitats.water_at.call(point)
    var base := pose.origin.y-pose.basis.y.y*Plants.CELERY_STEM_DEPTH
    suitable = suitable and is_equal_approx(pose.origin.y,surface) and is_equal_approx(base,terrain.origin.y)
   if bed.medium!=Population.Medium.WATER:
    suitable = suitable and population.trail_distance.call(point)>=.85 and Landforms.trail_cover(point)<=.45
 _check(suitable and plant_count>=650 and zones.has_all([&"pond_meadow",&"woodland_marsh",&"maple_swamp",
  Fen.MARL,Fen.CEDARS,Landforms.RIDGE_MIXED,Landforms.RIDGE_CONIFERS,Landforms.RIDGE_LEDGE,Gorge.REGION]) and layers.size()==3,
  "Habitat beds stay within measured dry, damp-bank and submerged bands (%d plants, %d regions)"
  % [plant_count,zones.size()])
 _check(not zones.has(&"ontario_quiet_shore") and not zones.has(&"lake_ontario_shore"),
  "The plover's open feeding strand and exposed lake stay clear of added planting beds")
 for key in [&"bay_strider_west",&"bay_strider_south",&"creek_strider_pool",&"bay_muskrat",
             &"backshore_rabbit",&"dune_ant_west",&"dune_ant_east",&"wood-duck",
             &"north-american-beaver",&"american-mink",&"northern-pike",&"green-grasshopper",&"wild-coyote",&"red-squirrel",
             &"meadow_cricket",&"maple_swamp_strider",&"bog_strider",&"gorge_strider",&"gorge_perch",&"gorge_strike"]:
  var site: Dictionary = population.animal_sites.get(key,{})
  _check(not site.is_empty() and (site.radius==0.0 or population._patrol_fits(
   site.center,site.radius,site.region,site.medium,site.band)),
   str(key)+" has a native habitat with enough room for its selected patrol")
 for id in [&"wood-duck",&"north-american-beaver",&"american-mink",&"northern-pike",
            &"green-grasshopper",&"wild-coyote",&"red-squirrel"]:
  var scene = population.optional_actors.get(id)
  var available := ResourceLoader.exists(Population.Models.DIRECTORY+str(id)+".glb","PackedScene")
  _check(is_instance_valid(scene)==available,str(id)+" appears only when the reviewed model is installed")
  if not available or not is_instance_valid(scene):continue
  var site: Dictionary = population.animal_sites[id]
  var registered: Dictionary = scene.field_subject()
  var ignores_outside: Dictionary = scene._support(scene.global_position+Vector3(200.0,0,200.0))
  var stays_inside := not registered.is_empty() and ignores_outside.is_empty()
  for step in 165:
   scene._physics_process(.12)
   var node: Node3D = registered.node
   var local := map.to_local(node.global_position)
   var point := Vector2(local.x,local.z)
   stays_inside = stays_inside and node.is_visible_in_tree() and map.wildlife_habitats.region_at(point)==site.region
   if site.medium==Population.Medium.WATER:
    var depth := map.water_depth_at(node.global_position)
    stays_inside = stays_inside and (absf(depth)<.05 if id==&"wood-duck" else depth>.09)
   else:
    stays_inside = stays_inside and not is_finite(map.water_level_at(node.global_position.x,node.global_position.z))
  _check(stays_inside and map.field_guide.has_subject(registered.name),
   str(id)+" follows its physical habitat at runtime and is visible in the Field Guide")
 var added_land := {}
 var sheltered := {}
 for entry in map.field_guide.animals:
  var node: Node3D = entry.node
  var region: StringName = node.get_meta("habitat_id",&"")
  if not node.is_visible_in_tree():continue
  if region in [&"ontario_backshore_meadow",&"ontario_dune_woodland"]:
   added_land[entry.name] = true
  if region==&"ontario_barrier_bay":
   sheltered[entry.name] = true
 _check(added_land.has_all(["Eastern cottontail","Ant"]) and sheltered.has_all(["Water strider","Muskrat"]),
  "Dry meadow and dune animals and sheltered-water visitors spawn without optional downloads")

func _gorge_harebells(map: WoodlandWorld) -> void:
 const Harebell = preload("res://scripts/woodland_harebell.gd")
 var expansion := map.get_node(^"WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var gorge := expansion.get_node(^"GeneseeRiverGorge")
 var group := gorge.get_node(^"HarebellShelves")
 var plants: Array = map.field_guide.fixed_by_species.get("Harebell",[])
 var colonies := {}
 var grounded := true
 for plant: Dictionary in plants:
  var root: Vector3 = plant.base
  var point := Vector2(root.x,root.z)
  var at := expansion.to_global(root)
  var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.14,at-Vector3.UP*.06,1)
  var hit := map.get_world_3d().direct_space_state.intersect_ray(ray)
  var stone: Node = null if hit.is_empty() else hit.collider.get_parent()
  var faces_shelf := stone!=null and stone.get_parent()==gorge and String(stone.name).begins_with("ShaleShelf")
  if faces_shelf:
   colonies[stone.name] = int(colonies.get(stone.name,0))+1
  grounded = grounded and faces_shelf and absf(hit.position.y-at.y)<.013
  grounded = grounded and map.wildlife_habitats.region_at(point)==Gorge.REGION
  grounded = grounded and Gorge.path_pose(point).x>=1.42 and root.y>Gorge.grade(point.y)+.58
  grounded = grounded and root.y-expansion.terrain_pose(point).origin.y>=.035
 var rendered := 0
 var anatomy := true
 for variant in 3:
  var label := String(Plants.HAREBELL) if variant==0 else "%s_%d"%[Plants.HAREBELL,variant+1]
  var stand := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if stand==null:
   anatomy = false
   continue
  rendered += stand.multimesh.instance_count
  var mesh := stand.multimesh.mesh
  var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var material := mesh.surface_get_material(0) as ShaderMaterial
  anatomy = anatomy and material!=null and material.get_shader_parameter("harebell")
  anatomy = anatomy and mesh.get_aabb().size.y>.22 and tags.has(Vector2(.5,Harebell.BASAL_UV))
  anatomy = anatomy and tags.has(Vector2(.5,Harebell.BELL_UV))==(variant<2)
  anatomy = anatomy and tags.has(Vector2(.5,Harebell.CAPSULE_UV))==(variant==2)
  anatomy = anatomy and tags.has(Vector2(.5,Harebell.PORE_UV))==(variant==2)
 _check(grounded and colonies.size()==4 and colonies.values().min()>=2 and plants.size()==rendered,
  "Harebells root directly on four exposed gorge shelves and can be found in the Field Guide (%d plants)"%rendered)
 _check(anatomy,"Harebell models have round basal leaves, hollow five-lobed bells, and ripe seed capsules")

func _river_gorge(map: WoodlandWorld) -> void:
 const Expansion = WoodlandWorld.WoodlandExpansion
 var expansion := map.get_node(^"WoodlandExpansion") as Expansion
 var channel := expansion.get_node(^"GeneseeRiverGorge/RiverFlow") as MeshInstance3D
 var previous := INF
 var continuous := true
 for step in 124:
  var z := lerpf(Gorge.HEAD+1.8,-43.8,step/123.0)
  if z>Gorge.FALLS_LIP and z<Gorge.POOL_START:
   continue
  var point := Gorge.bank_point(z,0.0)
  var level: float = map.wildlife_habitats.water_at.call(point)
  var bed := expansion.terrain_pose(point)
  continuous = continuous and is_finite(level) and level>=bed.origin.y+.17 and level<=previous+.001
  previous = level
 var channel_floor := expansion.terrain_pose(Gorge.bank_point(-77.5,0.0)).origin.y
 var rim := expansion.terrain_pose(Gorge.bank_point(-77.5,3.0)).origin.y
 _check(continuous and channel.mesh.get_surface_count()==1 and rim-channel_floor>5.0
  and map.wildlife_habitats.region_at(Gorge.bank_point(-44.0,0.0))==&"woodland_lakeshore",
  "The upper and lower river carry water through high walls into Woodland Lake")
 var lip: float = map.wildlife_habitats.water_at.call(Gorge.bank_point(Gorge.FALLS_LIP-.4,0.0))
 var pool_point := Gorge.bank_point(Gorge.FALLS_TOE+1.3,0.0)
 var pool: float = map.wildlife_habitats.water_at.call(pool_point)
 var pool_bed := expansion.terrain_pose(pool_point).origin.y
 var falls := expansion.get_node(^"GeneseeRiverGorge/WaterfallCurtain") as MeshInstance3D
 var bounds := falls.get_aabb()
 var gap: float = map.wildlife_habitats.water_at.call(Gorge.bank_point(lerpf(Gorge.FALLS_LIP,Gorge.POOL_START,.5),0.0))
 _check(is_finite(lip) and is_finite(pool) and lip-pool>12.0 and pool-pool_bed>1.70
  and is_equal_approx(bounds.end.y,Gorge.grade(Gorge.FALLS_LIP)+.018)
  and absf(bounds.position.y-pool)<.25 and not is_finite(gap),
  "The waterfall joins two distinct water levels above a deep plunge pool")
 var rapid_steps := true
 for ledge: Vector3 in Gorge.RAPIDS:
  rapid_steps = rapid_steps and Gorge.riffle(ledge.x)>.95 and (
   Gorge.grade(ledge.x-ledge.y)-Gorge.grade(ledge.x+ledge.y)>ledge.z)
 var river_material := channel.material_override as ShaderMaterial
 _check(rapid_steps and river_material.get_shader_parameter("wake_count")==7
  and expansion.has_node(^"GeneseeRiverGorge/ImpactMist"),
  "Bedrock steps drop through boulder wakes and the plunge pool has impact spray")
 var cap := expansion.get_node(^"GeneseeRiverGorge/SandstoneCap") as MeshInstance3D
 var talus := expansion.get_node(^"GeneseeRiverGorge/TalusFans")
 var chips := 0
 for batch in talus.get_children():
  if batch is MultiMeshInstance3D:
   chips += batch.multimesh.instance_count
 _check(cap.get_child_count()>0 and cap.position.y+cap.get_aabb().end.y<Gorge.grade(Gorge.FALLS_LIP)+.06
  and chips>=100,"Solid caprock sits below the falling water and loose chips collect around the cliff base")
 var walk := true
 for index in range(1,Gorge.PATH.size()):
  var from: Vector2 = Gorge.PATH[index-1]
  var to: Vector2 = Gorge.PATH[index]
  for step in 12:
   var point := from.lerp(to,step/11.0)
   var ground := expansion.terrain_pose(point)
   walk = walk and ground.basis.y.y>.80 and not is_finite(map.wildlife_habitats.water_at.call(point))
 _check(walk and Gorge.trail_cover(Gorge.FALLS_OVERLOOK)>.95
  and map.wildlife_habitats.region_at(Gorge.FALLS_OVERLOOK)==Gorge.REGION,
  "The falls overlook is reachable on the signed dry gorge rim trail")
 var viewer := expansion.to_global(expansion.terrain_pose(Gorge.FALLS_OVERLOOK).origin+Vector3.UP*.72)
 var target := expansion.to_global(Vector3(bounds.get_center().x,bounds.get_center().y,Gorge.FALLS_TOE))
 var sightline := PhysicsRayQueryParameters3D.create(viewer,target)
 _check(map.get_world_3d().direct_space_state.intersect_ray(sightline).is_empty(),
  "The overlook has a clear view of the waterfall across the plunge pool")
 var sites := map.habitat_population.animal_sites
 var perch: Dictionary = sites.get(&"gorge_perch",{})
 var strike: Dictionary = sites.get(&"gorge_strike",{})
 var used := false
 if not perch.is_empty() and not strike.is_empty():
  for bird in map.edge_fauna.kingfishers:
   var destination: Vector3 = bird.strike
   used = used or Vector2(destination.x,destination.z).is_equal_approx(strike.center)
 _check(used and map.field_guide.has_subject("Belted kingfisher"),
  "The gorge kingfisher uses the selected bank and a submerged strike site and is discoverable in the Field Guide")

func _habitat_trails(map: WoodlandWorld) -> void:
 const Expansion = WoodlandWorld.WoodlandExpansion
 var expansion := map.get_node(^"WoodlandExpansion") as Expansion
 var all_routes := Trails.routes()
 var connected := [Trails.CONNECTORS.pond_east]
 var remaining := all_routes.filter(func(path: Array) -> bool: return path!=Trails.CONNECTORS.pond_east)
 while not remaining.is_empty():
  var linked := remaining.filter(func(path: Array) -> bool:
   return connected.any(func(other: Array) -> bool:
    return (_touches_segment(path[0],other) or _touches_segment(path[-1],other)
     or _touches_segment(other[0],path) or _touches_segment(other[-1],path))))
  if linked.is_empty():
   break
  connected.append_array(linked)
  for path: Array in linked:
   remaining.erase(path)
 _check(remaining.is_empty(),"Every habitat route connects to the walking network from Vernal Pond")
 var collision := map.get_world_3d().direct_space_state
 var raised_tread := expansion.get_node(^"NorthernWoodland/WetlandBoardwalk").find_children(
  "WalkableDeck","StaticBody3D",true,false)
 for id: StringName in Trails.CONNECTORS:
  var route: Array = Trails.CONNECTORS[id]
  var stays_clear := _dry_trail_grade(map,route)<.94
  for index in range(1,route.size()):
   var a: Vector2 = route[index-1]
   var b: Vector2 = route[index]
   var side := a.direction_to(b).orthogonal()
   var steps := ceili(a.distance_to(b)/.29)
   for step in steps+1:
    var point := a.lerp(b,step/float(steps))
    stays_clear = stays_clear and Trails.cover(point)>.95
    var ground := map.to_global(expansion.terrain_pose(point).origin)
    var probe := PhysicsRayQueryParameters3D.create(ground+Vector3.UP*.47,ground-Vector3.UP*.040,1)
    probe.hit_from_inside = true
    var hit := collision.intersect_ray(probe)
    if hit.is_empty():
     stays_clear = false
     continue
    var on_boardwalk: bool = hit.collider in raised_tread
    stays_clear = stays_clear and (hit.normal.y>.94 if on_boardwalk else hit.position.y<=ground.y+.085)
    for offset: float in [-.39,.39]:
     var water: float = map.wildlife_habitats.water_at.call(point+side*offset)
     stays_clear = stays_clear and (water<hit.position.y if on_boardwalk else not is_finite(water))
  _check(stays_clear,"%s has a continuous dry tread without solid obstacles" % id)
 var signs := expansion.get_node(^"HabitatWayposts")
 var readable := signs.get_child_count()==Trails.WAYPOSTS.size()
 var directions := 0
 for post: Node3D in signs.get_children():
  var point := Vector2(post.position.x,post.position.z)
  var junction: Vector2 = post.get_meta("junction")
  readable = readable and not is_finite(map.wildlife_habitats.water_at.call(point)) and point.distance_to(junction)<1.60
  for arm: MeshInstance3D in post.find_children("*","MeshInstance3D",false,false):
   if not arm.has_meta("waypoint"):
    continue
   var target: Vector2 = arm.get_meta("waypoint")
   var horizontal := Vector2(arm.basis.x.x,arm.basis.x.z)
   readable = readable and horizontal.dot(junction.direction_to(target))>.999
   readable = readable and all_routes.any(func(path: Array) -> bool:
    return _touches_segment(junction,path) and _touches_segment(target,path))
   readable = readable and arm.get_child_count()==2
   directions += 1
 _check(readable and directions>=30,"Junction wayposts stand on dry shoulders and point along the connected paths")

func _touches_segment(at: Vector2, path: Array) -> bool:
 for index in range(1,path.size()):
  if at.distance_to(Geometry2D.get_closest_point_to_segment(at,path[index-1],path[index]))<.39:
   return true
 return false

func _bay_perch_cover(map: WoodlandWorld) -> void:
 var lake := map.lake_wildlife
 var school: Array[Dictionary] = []
 for fish in lake.animals:
  if fish.get("school",-1)==lake.BAY_SCHOOL:school.append(fish)
 var anchored := false
 for bed in map.habitat_population.plant_beds:
  if bed.region!=&"ontario_barrier_bay" or bed.species!=Plants.COONTAIL:continue
  for pose: Transform3D in bed.plants:
   anchored = anchored or lake.bay_perch_cover.is_equal_approx(Vector2(pose.origin.x,pose.origin.z))
 _check(anchored and school.size()==3 and school.all(func(fish: Dictionary) -> bool: return fish.has("coontail_patrol")),
  "All three Barrier Bay perch use a patrol centered on the visible coontail bed")
 if not anchored or school.is_empty():return
 lake.track_frogs(PackedVector3Array())
 var witness: Node3D = school[0].node
 var first := witness.position
 var travel := 0.0
 var lowest := INF
 var highest := -INF
 var suitable := true
 for step in 180:
  lake._process(.20)
  travel = maxf(travel,witness.position.distance_to(first))
  lowest = minf(lowest,witness.position.y)
  highest = maxf(highest,witness.position.y)
  for fish in school:
   var node: Node3D = fish.node
   var local := map.to_local(node.global_position)
   var point := Vector2(local.x,local.z)
   var bed: Transform3D = map.wildlife_habitats.terrain_at.call(point)
   suitable = suitable and node.is_visible_in_tree() and map.wildlife_habitats.region_at(point)==&"ontario_barrier_bay" \
    and point.distance_to(lake.bay_perch_cover)<1.6 and map.water_depth_at(node.global_position)>.19 \
    and local.y-bed.origin.y>.17
 _check(suitable and travel>1.7 and highest-lowest>.15,
  "The coontail school travels and dips below the surface while clearing the real bed")
 var unaffected := {}
 for fish in lake.animals:
  if fish.has("school") and fish.school!=lake.BAY_SCHOOL:unaffected[fish.node] = fish.escape_at
 lake.track_frogs(PackedVector3Array([witness.global_position]))
 for step in 12:lake._process(.075)
 var scattered := 0
 var stayed_wet := true
 for fish in school:
  var at: Vector3 = fish.node.global_position
  if is_finite(fish.escape_at) and fish.offset.length()>.16:scattered += 1
  stayed_wet = stayed_wet and map.water_depth_at(at)>.19 and fish.node.is_visible_in_tree()
 for fish in lake.animals:
  if unaffected.has(fish.node):stayed_wet = stayed_wet and fish.escape_at==unaffected[fish.node]
 _check(scattered>=2 and stayed_wet and lake.school_ready_at[lake.BAY_SCHOOL]>lake.elapsed,
  "A close swimmer startles the Bay school underwater without triggering either Woodland Lake school")
 lake.track_frogs(PackedVector3Array())


func _regional_roster(map: WoodlandWorld) -> void:
 var frog := map.wildlife.green_frog_call
 var cricket := map.wildlife.get_node("Crickets") as AudioStreamPlayer3D
 var chorus := map.frog_life.chorus
 _check(frog.stream==map.wildlife.synthesized[&"green_frog"]
  and cricket.stream==map.wildlife.synthesized[&"field_cricket"]
  and frog.stream.get_length()>1.0 and cricket.stream.get_length()>1.0
  and frog.bus==WoodlandWorld.POND_AMBIENCE_BUS and cricket.bus==frog.bus,
  "Synthesized green frog and field cricket cues use the shared positional audio bus")
 _check(chorus!=null and chorus.stream==map.frog_life.CHORUS and chorus.stream.get_length()>5.5
  and chorus.bus==frog.bus and chorus.max_distance<chorus.position.distance_to(frog.position)
  and map.wildlife_habitats.region_at(Vector2(frog.position.x,frog.position.z))==&"woodland_lakeshore",
  "Vernal Pond plays a recorded wood frog chorus and the green frog call is at the lake")
 var region_sites := {}
 for entry in map.field_guide.animals:
  var subject: Node3D = entry.node
  if not subject.is_visible_in_tree():continue
  var region: StringName = subject.get_meta("habitat_id",&"")
  if not region_sites.has(region):region_sites[region] = {}
  region_sites[region][entry.name] = true
 for item in [
  [&"adirondack_ridge","Eastern chipmunk"],
  [&"ontario_dune_woodland","Luna moth"],
  [&"ontario_barrier_beach","Hairy-necked tiger beetle"],
  [&"ontario_backshore_meadow","Monarch butterfly"],
  [&"ontario_backshore_meadow","Field cricket"],
  [&"ontario_barrier_bay","Yellow perch"],
  [&"maple_swamp","Water strider"],
  [&"sphagnum_bog","Water strider"],
  [Gorge.REGION,"Water strider"],
 ]:
  _check(region_sites.get(item[0],{}).has(item[1]),"%s has an encounter in %s" % [item[1],item[0]])
 for fish in map.lake_wildlife.animals:
  if not fish.has("school") or fish.school!=2:continue
  var at: Vector3 = fish.node.global_position
  _check(map.water_depth_at(at)>.20 and at.y>map.ground_height(at.x,at.z)+.17,
   "A Barrier Bay perch has suitable depth and bed clearance")
 var aster_sites := 0
 for plant in map.field_guide.fixed_by_species.get("New England aster",[]):
  var point: Vector3 = plant.base
  if map.wildlife_habitats.region_at(Vector2(point.x,point.z))==&"ontario_backshore_meadow":
   aster_sites += 1
 _check(aster_sites>=3,"New England asters fill damp spots in Backshore Meadow (%d specimens)" % aster_sites)
 var zones := map.wildlife_habitats.regions.map(func(region):return region.id)
 zones.append(Habitats.DEFAULT_ZONE)
 var loops := {}
 for id in zones:
  var info: Array = Habitats.PRESENTATION.get(id,[])
  _check(info.size()==2 and not info[0].is_empty() and not info[1].is_empty(),
   "Habitat title and local ambience exist for "+str(id))
  if info.size()==2 and not loops.has(info[1]):
   var bed: AudioStreamWAV = game.Soundscape.make_bed(info[1])
   loops[info[1]] = bed.data.hex_encode().sha256_text()
   _check(bed.loop_mode==AudioStreamWAV.LOOP_FORWARD and is_equal_approx(bed.get_length(),6.0)
    and bed.data.count(0)<bed.data.size()*.90,"The "+str(info[1])+" bed contains six seconds of looped audio")
 _check(loops.size()==6 and loops.values().all(func(digest):return loops.values().count(digest)==1),
  "Forest, creek, ridge, meadow, shore and wetland each have distinct audio")

func _habitat_encounters(map: WoodlandWorld) -> void:
 var roster := {
  &"pond_marsh":["Broadleaf cattail","Wood frog"],
  &"pond_meadow":["Little bluestem","Monarch butterfly"],
  &"woodland_creek":["American water-willow","Ebony jewelwing"],
  &"woodland_marsh":["Softstem bulrush","Red-winged blackbird"],
  &"maple_swamp":["Skunk cabbage","Water strider"],
  &"sphagnum_bog":["Purple pitcher plant","Four-toed salamander"],
  Fen.MARL:["Crawe's sedge","Baltimore checkerspot"],
  Fen.CEDARS:["Northern white cedar","Northern waterthrush"],
  Gorge.REGION:["Scouring rush","Belted kingfisher"],
  Landforms.RIDGE_MIXED:["Christmas fern","Eastern chipmunk"],
  Landforms.RIDGE_CONIFERS:["Balsam fir","Boreal chickadee"],
  Landforms.RIDGE_LEDGE:["Mountain sandwort","Tricolored bumble bee"],
  &"woodland_lakeshore":["Wild celery","Green frog"],
  &"ontario_barrier_beach":["American beachgrass","Hairy-necked tiger beetle"],
  &"ontario_dune_woodland":["Eastern cottonwood","Luna moth"],
  &"ontario_quiet_shore":["","Piping plover"],
  &"ontario_backshore_meadow":["Common milkweed","Northern harrier"],
  &"ontario_barrier_bay":["Coontail","Yellow perch"],
  &"lake_ontario_shore":["","Common loon"],
  Habitats.DEFAULT_ZONE:["Wild ginger","Downy woodpecker"],
 }
 var active := {}
 for entry in map.field_guide.animals:
  var animal: Node3D = entry.node
  if not animal.is_visible_in_tree():
   continue
  var at := map.to_local(animal.global_position)
  var zone := map.wildlife_habitats.region_at(Vector2(at.x,at.z))
  if not active.has(zone):
   active[zone] = {}
  active[zone][entry.name] = true
 for zone: StringName in roster:
  var names: Array = roster[zone]
  var plants: Array = map.field_guide.fixed_by_species.get(names[0],[])
  var rooted := String(names[0]).is_empty() or plants.any(func(plant: Dictionary) -> bool:
   var at: Vector3 = plant.base
   return map.wildlife_habitats.region_at(Vector2(at.x,at.z))==zone)
  _check(rooted and active.get(zone,{}).has(names[1]),"A characteristic live encounter is present in %s" % zone)
 var pitchers: Array = map.field_guide.fixed_by_species.get("Purple pitcher plant",[])
 _check(not pitchers.is_empty() and pitchers.all(func(plant: Dictionary) -> bool:
  var at: Vector3 = plant.base
  return map.wildlife_habitats.region_at(Vector2(at.x,at.z))==&"sphagnum_bog"),
  "Pitcher plants stay on the peat mat where the bog and swamp outlines meet")

func _guide_key(code: Key) -> void:
 var key := InputEventKey.new()
 key.physical_keycode = code
 key.pressed = true
 Input.parse_input_event(key)
 Input.flush_buffered_events()
 key = key.duplicate()
 key.pressed = false
 Input.parse_input_event(key)
 Input.flush_buffered_events()

func _scavenger(map: WoodlandWorld) -> void:
 var pilot: FrogPilot = game.pilot
 var hud: ExplorerHUD = game.hud
 var start := pilot.position
 var meadow := Vector3(2.8,.2,3.5)
 pilot.position = Vector3(0,.05,0)
 hud.update_woodland(.01,pilot,true)
 hud.update_woodland(.34,pilot,true)
 _check(hud.habitat_banner.visible and hud.habitat_banner.title.text=="Vernal Pond",
  "A large top title announces the habitat after a short boundary dwell")
 game._process(.0)
 _check(game.soundscape.current==&"wetland","Entering the pond marsh selects wetland ambience")
 pilot.position = meadow
 hud.update_woodland(.01,pilot,true)
 hud.update_woodland(.16,pilot,true)
 pilot.position = Vector3(0,.05,0)
 hud.update_woodland(.19,pilot,true)
 _check(hud.habitat_id==&"pond_marsh","A brief reversal at a boundary does not show a second title")
 pilot.position = meadow
 hud.update_woodland(.01,pilot,true)
 hud.update_woodland(.34,pilot,true)
 _check(hud.habitat_banner.title.text=="Pond Meadow","The new habitat title follows the player's committed crossing")
 hud.update_woodland(3.5,pilot,true)
 _check(not hud.habitat_banner.visible,"The habitat title disappears automatically")
 var popup = game.field_guide_popup
 game.open_field_guide(game)
 _guide_key(KEY_H)
 _check(popup.visible and popup.hunt_view and popup.track_button.text=="Start hunt",
  "Open the scavenger hunt from the Field Guide")
 _guide_key(KEY_ENTER)
 _check(hud.hunt.targets.size()==6 and popup.species_list.item_count==6,
  "Start a six-item randomized Field Guide checklist")
 for group in ExplorerHUD.Hunt.GROUPS:
  _check(hud.hunt.targets.filter(func(name):return name in group and map.field_guide.has_subject(name)).size()==2,
   "The checklist draws two distinct on-map targets from each group")
 _guide_key(KEY_ENTER)
 _check(not popup.visible and hud.tracked_species==hud.hunt.targets[0],
  "Selecting a checklist item starts directional tracking")
 var first := hud.hunt.targets[0]
 hud.species_labels.set_mode("off")
 pilot.global_position = map.field_guide.nearest_position(first,pilot.global_position,map)
 hud.update_woodland(.25,pilot,false)
 _check(hud.hunt.found.is_empty(),"A paused or busy player does not collect a target")
 hud.update_woodland(.25,pilot,true)
 _check(hud.hunt.found.has(first) and hud.tracked_species.is_empty(),
  "Getting close counts a target even with species labels off")
 hud.species_labels.set_mode("timed")
 var already := hud.hunt.found.size()
 hud.update_woodland(.25,pilot,true)
 _check(hud.hunt.found.size()==already,"A repeated sighting never gives duplicate credit")
 var stored := ExplorerHUD.Hunt.new()
 stored.restore(game._current_player_settings().woodland_hunt,map.field_guide)
 _check(stored.snapshot()==hud.hunt.snapshot(),"Player settings restore the exact checklist and discoveries")
 for common in hud.hunt.targets:
  if hud.hunt.found.has(common):continue
  pilot.global_position = map.field_guide.nearest_position(common,pilot.global_position,map)
  hud.update_woodland(.25,pilot,true)
 _check(hud.hunt.complete() and hud.celebration_time>0.0 and hud.habitat_banner.burst_age<.1
  and hud.habitat_banner.title.text=="Scavenger Hunt Complete!" and not hud.hunt_progress.visible,
  "The last find completes the round and starts the celebration")
 hud.update_woodland(.6,pilot,true)
 _check(hud.celebration_time<ExplorerHUD.HUNT_CELEBRATION,"A completed hunt does not replay the celebration on later sightings")
 game.open_field_guide(game)
 _guide_key(KEY_H)
 _check(popup.new_hunt_button.visible and popup.count.text=="Complete","Reopening the guide shows the completed hunt")
 _guide_key(KEY_R)
 _check(hud.hunt.targets.size()==6 and hud.hunt.found.is_empty(),"A new round draws a fresh checklist with no previous finds")
 popup.close()
 pilot.position = start

func _wetland_water_detail(map: WoodlandWorld) -> void:
 const Wetlands = WoodlandWorld.WoodlandWetlands
 var expansion := map.get_node(^"WoodlandExpansion")
 var wetland := expansion.get_node(^"WoodlandWetlands")
 var fen := expansion.get_node(^"WoodlandFen")
 var lakebed: Texture2D = wetland.water_material.get_shader_parameter("bed_depth")
 var seep_bed: Texture2D = fen.water_material.get_shader_parameter("bed_depth")
 var pools := lakebed.get_image()
 var rill := seep_bed.get_image()
 var atlas_ok := pools!=null and rill!=null
 if atlas_ok:
  var bog := _wetland_water_pixel(pools,Wetlands.AREA,Wetlands.Bog.CENTER)
  var swamp := _wetland_water_pixel(pools,Wetlands.AREA,Wetlands.SWAMP)
  var marsh := _wetland_water_pixel(pools,Wetlands.AREA,Wetlands.MARSH)
  var seep := _wetland_water_pixel(rill,Fen.AREA,Vector2(-1.02,-31.15))
  var lime_flat := _wetland_water_pixel(rill,Fen.AREA,Fen.MARL_CENTER)
  atlas_ok = minf(minf(bog.r,swamp.r),marsh.r)>.2 and bog.g>.7 and bog.b<.1
  atlas_ok = atlas_ok and swamp.b>.7 and swamp.g<.1 and marsh.g+marsh.b<.1
  atlas_ok = atlas_ok and seep.r>.3 and seep.a>.65 and lime_flat.r>.3 and lime_flat.a<.1
 _check(atlas_ok and bool(wetland.water_material.get_shader_parameter("wetland_optics"))
  and bool(fen.water_material.get_shader_parameter("fen_flow")),
  "Wetland water textures distinguish tannic peat pools, shaded swamp water and the active fen seep")

 var bog_bed: Texture2D = wetland.water_material.get_shader_parameter("bog_bed_depth")
 var bog_image := bog_bed.get_image() if bog_bed else null
 var contact_fit := bog_image!=null and pools!=null
 if contact_fit:
  var mask: Vector4 = wetland.water_material.get_shader_parameter("bog_bed_region")
  var bounds := Rect2(mask.x,mask.y,mask.z,mask.w)
  var upper := _wetland_water_pixel(bog_image,bounds,Wetlands.Bog.CENTER)
  var lower := _wetland_water_pixel(bog_image,bounds,Vector2(15.3,-45.7))
  var hummock := _wetland_water_pixel(bog_image,bounds,Vector2(17.86,-40.57))
  var bank_point := Vector2(17.20,-44.80)
  var bank := _wetland_water_pixel(bog_image,bounds,bank_point)
  var coarse_bank := _wetland_water_pixel(pools,Wetlands.AREA,bank_point)
  var bank_contact: Transform3D = expansion.terrain_pose(bank_point)
  var depth := map.water_depth_at(map.to_global(bank_contact.origin))
  contact_fit = bounds==Wetlands.Bog.REGION and bog_image.get_size()==Wetlands.BOG_DEPTH_RESOLUTION
  contact_fit = contact_fit and minf(upper.r,lower.r)>.45 and minf(upper.g,lower.g)>.9
  contact_fit = contact_fit and hummock.r==0.0 and hummock.a>.9
  contact_fit = contact_fit and depth>.004 and depth<.036 and bank.a>.9 and bank.b>.20
  var detailed_error := absf(bank.r*bank.r*Wetlands.WATER_DEPTH_RANGE-depth)
  var coarse_error := absf(coarse_bank.r*coarse_bank.r*Wetlands.WATER_DEPTH_RANGE-depth)
  contact_fit = contact_fit and detailed_error<.012 and detailed_error<coarse_error
 _check(contact_fit,"Bog depth resolves a thin wet peat shelf and adjacent dry moss in both pools")

 var isolated := SubViewport.new()
 root.add_child(isolated)
 var camera := ExplorerCamera.new()
 camera.woodland = map
 isolated.add_child(camera)
 var ambient := map.environment.fog_light_color
 camera.position = map.to_global(Vector3(0,-.18,0))
 camera._update_waterline(.30)
 var fog_fit := camera.environment.fog_light_color.is_equal_approx(ExplorerCamera.WATER_FOG_COLOR)
 var bog_center := Wetlands.Bog.CENTER
 camera.position = map.to_global(Vector3(bog_center.x,-.18,bog_center.y))
 camera._update_waterline(.06)
 fog_fit = fog_fit and is_equal_approx(camera.water_blend,1.0) and camera.tannin_blend>.1 and camera.tannin_blend<.9
 camera._update_waterline(.30)
 fog_fit = fog_fit and camera.environment.fog_light_color.is_equal_approx(ExplorerCamera.BOG_FOG_COLOR)
 fog_fit = fog_fit and is_equal_approx(camera.environment.fog_density,ExplorerCamera.BOG_FOG_DENSITY)
 camera.position += Vector3.UP*.24
 camera._update_waterline(.30)
 fog_fit = fog_fit and camera.environment.fog_light_color.is_equal_approx(map.dry_fog_color)
 _check(fog_fit and map.environment.fog_light_color.is_equal_approx(ambient),
  "Bog haze blends to amber while immersed and clears in air without changing another view")
 isolated.free()

 var wrack := wetland.get_node_or_null(^"MapleSwamp/FloatingMapleWrack") as MultiMeshInstance3D
 var floating := wrack!=null and wrack.multimesh.instance_count>=30 and wrack.get_child_count()==0
 if floating:
  var skin := wrack.multimesh.mesh.surface_get_material(0) as ShaderMaterial
  var grid: Vector4 = skin.get_shader_parameter("water_wave_grid")
  var spacing := Wetlands.AREA.size/Vector2(Wetlands.WATER_GRID+Vector2i.ONE)
  floating = bool(skin.get_shader_parameter("free_floating"))
  floating = floating and is_equal_approx(float(skin.get_shader_parameter("water_wave_scale")),Wetlands.WAVE_SCALE)
  floating = floating and Vector2(grid.z,grid.w).is_equal_approx(spacing)
 _check(floating,"Swamp leaf rafts follow the water mesh without adding collision")

func _wetland_water_pixel(image: Image, bounds: Rect2, point: Vector2) -> Color:
 var uv := (point-bounds.position)/bounds.size
 return image.get_pixelv(Vector2i(uv*Vector2(image.get_size())))

func _wetland_scenery(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var swamp := expansion.get_node(^"WoodlandWetlands/MapleSwamp")
 var roots := swamp.get_node_or_null(^"SwampDeadfall_00/UprootedMapleRootPlate") as MeshInstance3D
 var litter := swamp.get_node_or_null(^"WaterloggedMapleLitter") as MultiMeshInstance3D
 _check(roots!=null and roots.mesh.get_aabb().size.length()>.65 and roots.get_child_count()>0
  and litter!=null and litter.multimesh.instance_count>=220 and litter.multimesh.use_colors,
  "Maple Swamp has a rooted deadfall and tinted ground litter around its dry hummock edges")

 var fen := expansion.get_node(^"WoodlandFen/MarlFen")
 var gravel := fen.get_node_or_null(^"MarlLimestoneChips") as MultiMeshInstance3D
 var stone_fit := gravel!=null and gravel.multimesh.instance_count>=110
 for index in Fen.LIMESTONE_SHELVES.size():
  var slab := fen.get_node_or_null(NodePath("LimestoneShelf_%02d"%index)) as MeshInstance3D
  if not slab:
   stone_fit = false
   continue
  var point := Vector2(slab.position.x,slab.position.z)
  var rock := slab.material_override as ShaderMaterial
  stone_fit = stone_fit and slab.get_child_count()>0 and rock!=null
  stone_fit = stone_fit and bool(rock.get_shader_parameter("bedded_outcrop"))
  stone_fit = stone_fit and map.wildlife_habitats.region_at(point)==Fen.MARL and Trails.cover(point)<.12
 _check(stone_fit,"Marl Fen has bedded limestone and low gravel drifts clear of the signed route")

 var bog := expansion.get_node(^"WoodlandWetlands/SphagnumBog")
 var peat := bog.get_node_or_null(^"FibrousPeatBanks") as MeshInstance3D
 var log := bog.get_node_or_null(^"BogMarginDeadfall") as MeshInstance3D
 _check(peat!=null and int(peat.get_meta("shore_patches",0))>=8 and peat.get_child_count()==0
  and log!=null and bog.has_node(^"DeadfallFernMoss_00") and log.get_child_count()>=2,
  "Sphagnum Bog has low exposed peat banks and a moss-covered log on the wooded margin")
 var fibres := bog.get_node_or_null(^"ExposedPeatFibres") as MeshInstance3D
 var fringe := 0
 for variant in 2:
  var live := bog.get_node_or_null(NodePath("PeatFringe_%d"%variant)) as MultiMeshInstance3D
  if live:
   fringe += live.multimesh.instance_count
 var lip_fit := peat!=null and int(peat.get_meta("lower_pool_patches",0))>=3
 if lip_fit:
  var banks := peat.mesh.get_aabb()
  lip_fit = banks.position.y<-.01 and banks.end.y>.04 and banks.end.y<.19
 _check(lip_fit and fibres!=null and fibres.mesh.get_aabb().size.y>.036 and fibres.get_child_count()==0 and fringe>=20,
  "Low peat lips cross the waterline in both bog basins with exposed fibres and living moss fringes")

func _bog_nurse_log(map: WoodlandWorld) -> void:
 const NurseLog = WoodlandWorld.WoodlandWetlands.Bog.Deadfall
 var bog := map.get_node(^"WoodlandExpansion/WoodlandWetlands/SphagnumBog")
 var log := bog.get_node_or_null(^"BogMarginDeadfall") as MeshInstance3D
 if not log:
  _check(false,"Bog nurse log carries moss and young black spruce")
  return
 var counts := {}
 var rooted := true
 for species: String in ["Black spruce","Delicate fern moss"]:
  var count := 0
  var notes: Array = map.field_guide.fixed_by_species.get(species,[])
  for note: Dictionary in notes:
   var base: Vector3 = note.base
   var point := Vector2(base.x,base.z)
   var axis := Geometry2D.get_closest_point_to_segment(point,NurseLog.START,NurseLog.END)
   if point.distance_to(axis)>.20 or float(note.height)>.30:
    continue
   var at := map.to_global(base)
   var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.11,at-Vector3.UP*.055,1)
   var hit := map.get_world_3d().direct_space_state.intersect_ray(ray)
   rooted = rooted and map.wildlife_habitats.region_at(point)==&"sphagnum_bog"
   rooted = rooted and not hit.is_empty() and hit.collider.get_parent()==log
   rooted = rooted and species in map.field_guide.nearby(base,map.global_position,.032)
   count += 1
  counts[species] = count
 var young := bog.get_node_or_null(^"NurseLogBlackSpruce_00") as MultiMeshInstance3D
 var branched := bog.get_node_or_null(^"NurseLogBlackSpruce_01") as MultiMeshInstance3D
 var bark := log.get_node_or_null(^"PeelingBark") as MeshInstance3D
 var roots := log.get_node_or_null(^"NurseSpruceRoots") as MeshInstance3D
 var litter := bog.get_node_or_null(^"NurseLogBarkLitter") as MeshInstance3D
 var stages := young!=null and branched!=null and young.multimesh.mesh.get_aabb().end.y<.095
 stages = stages and branched.multimesh.mesh.get_aabb().end.y>.18
 _check(rooted and counts["Black spruce"]==NurseLog.NURSERY.size() and counts["Delicate fern moss"]>=23,
  "Bog seedlings and fern moss root on the same physical nurse-log surface and appear in the Field Guide")
 _check(stages and bark!=null and roots!=null and litter!=null and litter.get_child_count()==0,
  "Bog nurse log has peeling bark, settled bark litter, exposed fine roots and two spruce seedling forms")

func _swamp_snags(map: WoodlandWorld) -> void:
 const Logs = WoodlandWorld.WoodlandExpansion.Deadwood
 var expansion := map.get_node(^"WoodlandExpansion")
 var group := expansion.get_node_or_null(^"WoodlandWetlands/MapleSwamp/StandingDeadwood")
 var snags_fit := group!=null
 for label: String in ["CavitySnag","WeatheredSnag","BrokenStump"]:
  var bole := group.get_node_or_null(NodePath(label)) as MeshInstance3D if group else null
  if bole==null:
   snags_fit = false
   continue
  var size: Vector3 = bole.get_instance_shader_parameter("wood_size")
  var foot := bole.to_global(Vector3.DOWN*size.x*.5)
  var point := Vector2(foot.x,foot.z)
  var bed: Transform3D = expansion.terrain_pose(point)
  var water := map.water_level_at(point.x,point.y)
  snags_fit = snags_fit and map.wildlife_habitats.region_at(point)==&"maple_swamp"
  snags_fit = snags_fit and is_finite(water) and water-bed.origin.y>.08
  snags_fit = snags_fit and bed.origin.y-foot.y>.04 and Trails.cover(point)<.1
  snags_fit = snags_fit and is_equal_approx(bole.get_instance_shader_parameter("flood_height"),water-foot.y)
  snags_fit = snags_fit and bole.mesh.get_aabb().size.y>size.x and bole.get_child_count()==1
 _check(snags_fit,"Standing snags and a low stump are embedded in the flooded hollows clear of trails")
 var cavity := group.get_node_or_null(^"CavitySnag") as MeshInstance3D if group else null
 var cuts: Array[float] = []
 if cavity:
  var size: Vector3 = cavity.get_instance_shader_parameter("wood_size")
  var row := Logs.CAVITY_ROW
  var height := (lerpf(Logs.SNAG_SECTIONS[row-1],Logs.SNAG_SECTIONS[row],.52)-.5)*size.x
  for offset: float in [-.31,0.0,.31]:
   var first := cavity.to_global(Vector3(size.y*.46,height+offset,-size.y*3.0))
   var last := cavity.to_global(Vector3(size.y*.46,height+offset,size.y*.40))
   var ray := PhysicsRayQueryParameters3D.create(first,last,1)
   var hit := map.get_world_3d().direct_space_state.intersect_ray(ray)
   if not hit.is_empty() and hit.collider.get_parent()==cavity:
    cuts.append(cavity.to_local(hit.position).z)
 _check(cuts.size()==3 and cuts[1]>maxf(cuts[0],cuts[2])+.034,
  "The maple snag cavity recesses into the collidable trunk")

func _swamp_fungi(map: WoodlandWorld) -> void:
 const Fungi = WoodlandWorld.WoodlandFungi
 var hosts := {
  &"SwampDeadfall_00":Fungi.TURKEY_TAIL,
  &"SwampDeadfall_01":Fungi.OYSTER,
  &"CavitySnag":Fungi.TURKEY_TAIL,
  &"WeatheredSnag":Fungi.OYSTER,
 }
 var counts := {}
 var matched := {}
 var rooted := true
 var visible := true
 for colony in map.fungi.colonies:
  var species: StringName = colony.species
  var start: int = counts.get(species,0)
  var stop: int = start+colony.count
  counts[species] = stop
  var log: MeshInstance3D = colony.log
  if not hosts.has(log.name):
   continue
  matched[log.name] = species
  var at: Transform3D = log.global_transform*colony.bark
  var point := map.to_local(at.origin)
  var ray := PhysicsRayQueryParameters3D.create(at.origin+at.basis.y*.12,at.origin-at.basis.y*.05,1)
  var hit := map.get_world_3d().direct_space_state.intersect_ray(ray)
  rooted = rooted and species==hosts[log.name] and colony.count>=4
  rooted = rooted and map.wildlife_habitats.region_at(Vector2(point.x,point.z))==&"maple_swamp"
  rooted = rooted and not hit.is_empty() and hit.collider.get_parent()==log
  for index in range(start,stop):
   var pose: Transform3D = map.fungi.placements[species][index]
   rooted = rooted and map.fungi.to_global(pose.origin).y>map.global_position.y+.025
  var name: String = WoodlandWorld.FieldGuide.FUNGUS_NAMES[species]
  visible = visible and name in map.field_guide.nearby(colony.position,map.global_position,.09)
 for species: StringName in counts:
  var batch := map.fungi.get_node_or_null(NodePath(species)) as MultiMeshInstance3D
  visible = visible and batch!=null and batch.multimesh.instance_count==counts[species]
 _check(rooted and matched.size()==hosts.size(),"Both swamp fungi grow on exposed bark above the waterline")
 _check(visible and matched.size()==hosts.size(),"The new swamp colonies are instanced and discoverable in the Field Guide")

func _swamp_fern_moss(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var woods := expansion.get_node(^"WoodlandWetlands/MapleSwamp")
 var populations := {}
 var capsules := false
 for label: String in ["FernMossRootMounds","FernMossOnDeadwood"]:
  var group := woods.get_node_or_null(NodePath(label))
  var count := 0
  if group:
   for batch: MultiMeshInstance3D in group.get_children():
    count += batch.multimesh.instance_count
    var bounds := batch.multimesh.mesh.get_aabb()
    capsules = capsules or bounds.end.y>.026
  populations[label] = count
 var bank_count: int = populations.FernMossRootMounds
 var log_count: int = populations.FernMossOnDeadwood
 var sightings: Array = map.field_guide.fixed_by_species.get("Delicate fern moss",[]).filter(
  func(note: Dictionary) -> bool:
   var base: Vector3 = note.base
   return map.wildlife_habitats.region_at(Vector2(base.x,base.z))==&"maple_swamp")
 var on_support := true
 for index in sightings.size():
  var base: Vector3 = sightings[index].base
  var point := Vector2(base.x,base.z)
  on_support = on_support and base.y>.033 and Trails.cover(point)<.14
  on_support = on_support and map.wildlife_habitats.region_at(point)==&"maple_swamp"
  if index<bank_count:
   var bed: Transform3D = expansion.terrain_pose(point)
   on_support = on_support and absf(bed.origin.y-base.y)<.006
   continue
  var at := map.to_global(base)
  var hit := map.ground_hit(at+Vector3.UP*.14,at.y-.061,1)
  on_support = on_support and not hit.is_empty() and String(hit.collider.get_parent().name).begins_with("SwampDeadfall_")
 _check(on_support and bank_count>=75 and log_count>=12,
  "Delicate fern moss hugs raised soil and the bark of both swamp deadfalls")
 var discoverable := false
 if not sightings.is_empty():
  var at: Vector3 = sightings[0].base+Vector3.UP*.013
  discoverable = "Delicate fern moss" in map.field_guide.nearby(at,map.global_position,.08)
 _check(capsules and discoverable and sightings.size()==bank_count+log_count,
  "Delicate fern moss includes fertile shoots and an encounter in the Field Guide")

func _wetland_boardwalk(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var walk := expansion.get_node_or_null(^"NorthernWoodland/WetlandBoardwalk")
 var loop := Trails.WETLAND_LOOP
 var crossings := {
  &"CedarCrossing":loop.slice(1,4),
  &"BogCrossing":loop.slice(6,8),
  &"BogOverlook":Trails.CONNECTORS.bog_overlook,
 }
 for title: StringName in crossings:
  var span := walk.get_node_or_null(NodePath(title)) if walk else null
  var deck := span.get_node_or_null(^"WalkableDeck") if span else null
  var path: Array = crossings[title]
  var walkable := deck!=null
  var previous := INF
  for index in range(1,path.size()):
   for step in range(25):
    var a: Vector2 = path[index-1]
    var b: Vector2 = path[index]
    var point := a.lerp(b,lerpf(.008,.992,float(step)/24.0))
    var soil: Transform3D = expansion.terrain_pose(point)
    var hit := map.ground_hit(soil.origin+Vector3.UP*.52,soil.origin.y-.10,1)
    if hit.is_empty() or hit.collider!=deck:
     walkable = false
     continue
    var y: float = hit.position.y
    walkable = walkable and y>soil.origin.y+.018 and hit.normal.y>.94
    if is_finite(previous):
     walkable = walkable and absf(y-previous)<.045
    previous = y
  _check(walkable,"%s has a continuous walkable timber deck from one end to the other" % title)
 var signs: Array = Trails.WAYPOSTS.bog_gate[2]
 _check(Trails.routes().has(crossings.BogOverlook) and ["Bog Overlook",crossings.BogOverlook[1]] in signs,
  "The Bog Overlook spur is on the overhead route and signed at the bog junction")
 var spot := FrogPlacement.from_map(map,Trails.BOG_VIEWING_SPOT,1.0)
 var soil: Transform3D = expansion.terrain_pose(Trails.BOG_VIEWING_SPOT)
 _check(not spot.is_empty() and spot.position.y>soil.origin.y+.10,
  "The Sphagnum Bog map destination places the frog on the viewing deck")

func _wetland_hillside(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var grade := 0.0
 for transect: Vector3 in [Vector3(-33,-11,-32),Vector3(-33,-10,-29.93),Vector3(-21,-7,-45.51)]:
  var start: Transform3D = expansion.terrain_pose(Vector2(transect.x,transect.z))
  var previous := start.origin.y
  for step in range(1,57):
   var x := lerpf(transect.x,transect.y,float(step)/56.0)
   var contact: Transform3D = expansion.terrain_pose(Vector2(x,transect.z))
   grade = maxf(grade,absf(contact.origin.y-previous)*56.0/(transect.y-transect.x))
   previous = contact.origin.y
 var crest: Transform3D = expansion.terrain_pose(Vector2(-27.5,-32))
 var low: Transform3D = expansion.terrain_pose(Vector2(-9.0,-32))
 _check(grade<1.35 and crest.origin.y-low.origin.y>7.0,
  "The western hill keeps its rise and meets the fen and loop along graded slopes")

 var seam := true
 var edge: float = WoodlandWorld.WoodlandWetlands.AREA.position.x
 for step in 38:
  var z := -47.4+.30*step
  var left: float = map.ground_height(edge-.020,z)
  var right: float = map.ground_height(edge+.020,z)
  seam = seam and absf(right-left)<.090
 _check(seam,"The swamp's western ground crosses the water bounds without a height jump")

func _marl_fen(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen := expansion.get_node(^"WoodlandFen")
 var fen_level := map.water_level_at(Fen.MARL_CENTER.x,Fen.MARL_CENTER.y)
 var cedar_level := map.water_level_at(Fen.CEDAR_CENTER.x,Fen.CEDAR_CENTER.y)
 _check(map.wildlife_habitats.region_at(Fen.MARL_CENTER)==Fen.MARL
  and map.wildlife_habitats.region_at(Fen.CEDAR_CENTER)==Fen.CEDARS
  and Habitats.PRESENTATION[Fen.MARL][0]=="Marl Fen"
  and Habitats.PRESENTATION[Fen.CEDARS][0]=="Northern White Cedar Swamp",
  "The marl opening and cedar swamp have distinct habitat boundaries and names")
 var matching_water := fen.has_node(^"FenWater") and cedar_level>fen_level
 for point: Vector2 in [Fen.MARL_CENTER,Fen.CEDAR_CENTER]:
  var terrain: Transform3D = expansion.terrain_pose(point)
  var water := map.water_level_at(point.x,point.y)
  var hit := map.ground_hit(terrain.origin+Vector3.UP*.14,terrain.origin.y-.14,1)
  matching_water = matching_water and is_equal_approx(water,Fen.grade(point.y))
  matching_water = matching_water and water-terrain.origin.y>.08 and water-terrain.origin.y<Fen.DEPTH_RANGE
  matching_water = matching_water and not hit.is_empty() and absf(hit.position.y-terrain.origin.y)<.003
 _check(matching_water,"Fen and cedar shallows follow the seep downhill and lie above collidable ground")
 _check(not is_finite(map.water_level_at(4.1,-34.0)) and not is_finite(map.water_level_at(4.1,-39.0))
  and is_zero_approx(map.water_level_at(13.65,-32.1)) and is_zero_approx(map.water_level_at(16.75,-40.33)),
  "A dry divide keeps fen water apart from Maple Swamp and Sphagnum Bog")
 var trail_is_dry := true
 var span := 0.0
 for i in range(1,Fen.TRAIL.size()):
  var start: Vector2 = Fen.TRAIL[i-1]
  var stop: Vector2 = Fen.TRAIL[i]
  span += start.distance_to(stop)
  for step in 16:
   var point := start.lerp(stop,float(step)/15.0)
   var contact: Transform3D = expansion.terrain_pose(point)
   trail_is_dry = trail_is_dry and not is_finite(map.water_level_at(point.x,point.y)) and contact.basis.y.y>.89
 _check(trail_is_dry and span>15.0,"The signed approach and overlook are dry and walkable")
 var woods := fen.get_node(^"CedarSwamp")
 var trees := woods.get_node(^"NorthernWhiteCedar") as MultiMeshInstance3D
 var supports := woods.find_children("CedarTrunk_*","StaticBody3D",false,false)
 var rooted := woods.has_node(^"CedarRoots") and supports.size()==trees.multimesh.instance_count
 for body: StaticBody3D in supports:
  var at := body.global_position
  rooted = rooted and not is_finite(map.water_level_at(at.x,at.z))
 var fen_flowers := 0
 for specimen: Dictionary in map.field_guide.fixed_by_species.get("White turtlehead",[]):
  var foot: Vector3 = specimen.base
  if map.wildlife_habitats.region_at(Vector2(foot.x,foot.z))==Fen.MARL:
   fen_flowers += 1
 _check(fen_flowers>0 and rooted and supports.size()>=4 and fen.has_node(^"MarlFen/TussockSedge")
  and fen.has_node(^"MarlFen/WhiteTurtlehead") and woods.has_node(^"SensitiveFern"),
  "Rooted white cedars stand on dry mounds beside shaded fern patches and a planted fen edge")

func _marl_ramshorn_shells(map: WoodlandWorld) -> void:
 const Ramshorn = Fen.Ramshorn
 const NAME := "Marsh ramshorn"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var marl := fen.get_node(^"MarlFen")
 var complete := 0
 var fragments := 0
 var submerged := 0
 var exposed := 0
 var seated := true
 var hollow := true
 for stand: MultiMeshInstance3D in marl.find_children("MarlRamshornShells_*","MultiMeshInstance3D",false,false):
  var kind := String(stand.name).get_slice("_",2).to_int()
  var mesh := stand.multimesh.mesh
  var center := mesh.get_aabb().get_center()
  var arrays := mesh.surface_get_arrays(0)
  var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var has_interior := Array(colors).any(func(c: Color) -> bool: return c.r<.36 and c.g<.31)
  hollow = hollow and has_interior==(kind!=Ramshorn.FRAGMENT)
  if kind==Ramshorn.FRAGMENT:
   fragments += stand.multimesh.instance_count
  else:
   complete += stand.multimesh.instance_count
  # The headless rendering driver only retains the MultiMesh instance count.
  for pose: Transform3D in stand.get_meta("terrain_placements"):
   var at := pose*Vector3(center.x,0,center.z)
   var point := Vector2(at.x,at.z)
   var bed: Transform3D = expansion.terrain_pose(point)
   var bank := bed.origin.y-Fen.grade(point.y)
   var bottom := INF
   for vertex in positions:
    bottom = minf(bottom,(pose*vertex-bed.origin).dot(bed.basis.y))
   seated = seated and bottom>-.005 and bottom<.002 and Fen.habitat_contains(point,Fen.MARL)
   seated = seated and bank>=Fen.SHELL_BANK.x-.004 and bank<=Fen.SHELL_BANK.y+.004
   seated = seated and float(fen.route_cover.call(point))<=.095
   if is_finite(map.water_level_at(point.x,point.y)):
    submerged += 1
   else:
    exposed += 1
 _check(seated and submerged>=12 and exposed>=12 and fragments>=12,
  "Ramshorn coils and fragments rest in marl on both sides of the quiet pool waterline")
 var notes: Array = map.field_guide.fixed_by_species.get(NAME,[])
 var nearby := not notes.is_empty() and NAME in map.field_guide.nearby(notes[0].base,map.global_position,.07)
 _check(hollow and complete>=20 and complete==notes.size() and nearby and map.field_guide.has_subject(NAME),
  "Intact ramshorn shells have hollow apertures and can be identified in the Field Guide")

func _marl_variegated_horsetail(map: WoodlandWorld) -> void:
 const Horsetail = Fen.Horsetail
 const NAME := "Variegated horsetail"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var marl := fen.get_node(^"MarlFen")
 var sightings: Array = map.field_guide.fixed_by_species.get(NAME,[])
 var rooted := true
 for note: Dictionary in sightings:
  var foot: Vector3 = note.base
  var point := Vector2(foot.x,foot.z)
  var seat: Transform3D = expansion.terrain_pose(point)
  var above := seat.origin.y-Fen.grade(point.y)
  rooted = rooted and seat.origin.distance_to(foot)<.004 and Fen.habitat_contains(point,Fen.MARL)
  rooted = rooted and above>=Fen.HORSETAIL_BANK.x-.002 and above<=Fen.HORSETAIL_BANK.y+.002
  rooted = rooted and not is_finite(map.water_level_at(point.x,point.y)) and float(fen.route_cover.call(point))<=.09
 var nearby := not sightings.is_empty() and NAME in map.field_guide.nearby(sightings[0].base,map.global_position,.08)
 _check(rooted and sightings.size()>=22 and nearby,
  "Variegated horsetail is rooted on damp open marl above the pools and can be found in the Field Guide")

 var detailed := true
 var total := 0
 for form: Horsetail.Form in Horsetail.Form.values():
  var stand := marl.get_node_or_null(NodePath("%s_%02d"%[Horsetail.SPECIES,form])) as MultiMeshInstance3D
  if not stand:
   detailed = false
   continue
  var mesh := stand.multimesh.mesh
  var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var dark := Array(colors).any(func(c: Color) -> bool: return c.r<.25 and c.g<.25)
  var teeth := Array(colors).any(func(c: Color) -> bool: return c.r>.73 and c.g>.71 and c.b>.59)
  var ripe := Array(colors).any(func(c: Color) -> bool: return c.r>.66 and c.g<.65 and c.b<.48)
  detailed = detailed and dark and teeth and ripe==(form==Horsetail.Form.RIPE_CONES)
  detailed = detailed and mesh.get_aabb().size.y<.42
  total += stand.multimesh.instance_count
 _check(detailed and total==sightings.size(),"Short horsetail shoots have dark sheath bands, pale teeth and separate cone stages")

func _marl_spikerush(map: WoodlandWorld) -> void:
 const Spikerush = Fen.Spikerush
 const NAME := "Beaked spikerush"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var marl := fen.get_node(^"MarlFen")
 var arch_mesh := marl.get_node_or_null(^"BeakedSpikerushLayeringCulms") as MeshInstance3D
 var paths: Array = arch_mesh.get_meta("rooting_paths",[]) if arch_mesh else []
 var notes: Array = map.field_guide.fixed_by_species.get(NAME,[])
 var wet := 0
 var established := true
 for entry: Dictionary in notes:
  var foot: Vector3 = entry.base
  var point := Vector2(foot.x,foot.z)
  var bed: Transform3D = expansion.terrain_pose(point)
  var bank := bed.origin.y-Fen.grade(point.y)
  established = established and foot.distance_to(bed.origin)<.004 and Fen.habitat_contains(point,Fen.MARL)
  established = established and bank>=Fen.SPIKERUSH_BANK.x-.003 and bank<=Fen.SPIKERUSH_BANK.y+.003
  established = established and float(fen.route_cover.call(point))<=.09
  wet += int(is_finite(map.water_level_at(point.x,point.y)))
 var total := 0
 var daughters := 0
 for form: Spikerush.Form in Spikerush.Form.values():
  var stand := marl.get_node_or_null(NodePath("%s_%02d"%[Spikerush.SPECIES,form])) as MultiMeshInstance3D
  if not stand:
   established = false
   continue
  var size := stand.multimesh.mesh.get_aabb().size.y
  established = established and (size<.38 if form==Spikerush.Form.DAUGHTER else size>.49)
  total += stand.multimesh.instance_count
  if form==Spikerush.Form.DAUGHTER:
   daughters = stand.multimesh.instance_count
 var nearby := not notes.is_empty() and NAME in map.field_guide.nearby(notes[0].base,map.global_position,.08)
 _check(established and total==notes.size() and total>=35 and wet>=12 and total-wet>=12 and nearby,
  "Beaked spikerush occupies wet marl and shallows and is discoverable in the Field Guide")

 var layered := paths.size()>=9 and daughters==paths.size()
 for path: PackedVector3Array in paths:
  var ends := PackedVector3Array([path[0],path[-1]])
  layered = layered and path.size()==Spikerush.SAMPLE_COUNT and ends[0].distance_to(ends[1])>.31
  for foot in ends:
   var point := Vector2(foot.x,foot.z)
   var ground: Transform3D = expansion.terrain_pose(point)
   layered = layered and absf(foot.y-ground.origin.y)<.003
   layered = layered and notes.any(func(entry: Dictionary) -> bool: return foot.distance_to(entry.base)<.012)
  var apex := path[roundi(float(path.size()-1)*.5)]
  layered = layered and apex.y-ends[0].lerp(ends[1],.5).y>.23
  for slot in range(1,path.size()-1):
   var point := path[slot]
   var under: Transform3D = expansion.terrain_pose(Vector2(point.x,point.z))
   layered = layered and point.y>under.origin.y
 _check(layered,"Arching spikerush stems link their parent tufts to rooted daughter shoots")

func _marl_twig_rush(map: WoodlandWorld) -> void:
 const TwigRush = Fen.TwigRush
 const NAME := "Twig-rush"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var marl := fen.get_node(^"MarlFen")
 var notes: Array = map.field_guide.fixed_by_species.get(NAME,[])
 var orchids: Array = map.field_guide.fixed_by_species.get("Tuberous grass-pink",[])
 var rooted := true
 var submerged := 0
 for note: Dictionary in notes:
  var foot: Vector3 = note.base
  var point := Vector2(foot.x,foot.z)
  var bed: Transform3D = expansion.terrain_pose(point)
  var above := bed.origin.y-Fen.grade(point.y)
  rooted = rooted and foot.distance_to(bed.origin)<.006 and Fen.habitat_contains(point,Fen.MARL)
  rooted = rooted and above>=Fen.TWIG_RUSH_BANK.x-.003 and above<=Fen.TWIG_RUSH_BANK.y+.003
  rooted = rooted and float(fen.route_cover.call(point))<=.09
  for orchid: Dictionary in orchids:
   var other: Vector3 = orchid.base
   rooted = rooted and point.distance_squared_to(Vector2(other.x,other.z))>.31*.31
  if is_finite(map.water_level_at(point.x,point.y)):
   submerged += 1
 _check(rooted and notes.size()>=36 and submerged>=8 and notes.size()-submerged>=10,
  "Twig-rush forms emergent bands on both sides of the Marl Fen waterline with clearings around grass-pink")
 var total := 0
 var detailed := true
 for form: TwigRush.Form in TwigRush.Form.values():
  var stand := marl.get_node_or_null(NodePath("%s_%02d"%[TwigRush.SPECIES,form])) as MultiMeshInstance3D
  if not stand:
   detailed = false
   continue
  var mesh := stand.multimesh.mesh
  var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var filaments := Array(colors).any(func(c: Color) -> bool: return c.r>.88 and c.g>.85 and c.b>.69)
  detailed = detailed and filaments==(form==TwigRush.Form.FLOWERING)
  detailed = detailed and mesh.get_aabb().size.y>.62 and mesh.get_aabb().size.y<.88
  total += stand.multimesh.instance_count
 var nearby := not notes.is_empty() and NAME in map.field_guide.nearby(notes[0].base,map.global_position,.08)
 _check(detailed and nearby and total==notes.size() and map.field_guide.has_subject(NAME),
  "Compact, flowering and ripe twig-rush clumps show varied seed heads and can be identified in the Field Guide")

func _marl_grass_pink(map: WoodlandWorld) -> void:
 const NAME := "Tuberous grass-pink"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var marl := fen.get_node(^"MarlFen")
 var notes: Array = map.field_guide.fixed_by_species.get(NAME,[])
 var seated := true
 for note: Dictionary in notes:
  var foot: Vector3 = note.base
  var point := Vector2(foot.x,foot.z)
  var bed: Transform3D = expansion.terrain_pose(point)
  var bank := bed.origin.y-Fen.grade(point.y)
  seated = seated and Fen.habitat_contains(point,Fen.MARL) and float(fen.route_cover.call(point))<=.08
  seated = seated and bank>=Fen.GRASS_PINK_BANK.x-.002 and bank<=Fen.GRASS_PINK_BANK.y+.002
  seated = seated and not is_finite(map.water_level_at(point.x,point.y))
  seated = seated and foot.distance_to(bed.origin)<.0035
 _check(seated and notes.size()>=15 and notes.size()<=4*Fen.GRASS_PINK_BEDS.size(),
  "Small grass-pink orchid groups occupy exposed damp marl above the pools and away from the trail")

 var detailed := true
 var total := 0
 for variant in 3:
  var label := NodePath("%s_%02d"%[Fen.GrassPink.SPECIES,variant])
  var stand := marl.get_node_or_null(label) as MultiMeshInstance3D
  if not stand:
   detailed = false
   continue
  var mesh := stand.multimesh.mesh
  var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var petals := Array(colors).any(func(tone: Color) -> bool: return tone.r>.64 and tone.g<.47 and tone.b>.62)
  var beard := Array(colors).any(func(tone: Color) -> bool: return tone.r>.88 and tone.g>.69 and tone.b<.4)
  detailed = detailed and petals and beard and mesh.get_aabb().size.y>.34
  total += stand.multimesh.instance_count
 var nearby := not notes.is_empty() and NAME in map.field_guide.nearby(notes[0].base,map.global_position,.08)
 _check(detailed and nearby and total==notes.size() and map.field_guide.has_subject(NAME),
  "The three grass-pink meshes carry magenta flowers and yellow bristles and appear in the Field Guide")

func _cedar_goldthread(map: WoodlandWorld) -> void:
 const Goldthread = Fen.Goldthread
 const NAME := "Threeleaf goldthread"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var woods := fen.get_node(^"CedarSwamp")
 var total := 0
 var distinct := true
 for stage in Goldthread.FORMS:
  var name := NodePath("%s_%02d"%[Goldthread.SPECIES,stage])
  var stand := woods.get_node_or_null(name) as MultiMeshInstance3D
  if not stand:
   distinct = false
   continue
  var mesh := stand.multimesh.mesh
  var height := mesh.get_aabb().end.y
  var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var has_sepals := Array(colors).any(func(tone: Color) -> bool:
   return tone.r>.9 and tone.g>.9 and tone.b>.8)
  distinct = distinct and has_sepals==(stage==Goldthread.FLOWER)
  distinct = distinct and (height<.067 if stage==Goldthread.FOLIAGE else height>.076 and height<.125)
  total += stand.multimesh.instance_count
 var notes: Array = map.field_guide.fixed_by_species.get(NAME,[])
 var rooted := true
 for note: Dictionary in notes:
  var foot: Vector3 = note.base
  var point := Vector2(foot.x,foot.z)
  var bed: Transform3D = expansion.terrain_pose(point)
  var above := bed.origin.y-Fen.grade(point.y)
  rooted = rooted and foot.distance_to(bed.origin)<.007 and Fen.habitat_contains(point,Fen.CEDARS)
  rooted = rooted and above>=Fen.GOLDTHREAD_BANK.x and above<=Fen.GOLDTHREAD_BANK.y
  rooted = rooted and not is_finite(map.water_level_at(point.x,point.y)) and float(fen.route_cover.call(point))<=.08
 _check(rooted and total>=50 and total==notes.size(),
  "Goldthread colonies are rooted on damp cedar hummocks above the waterline")
 var discoverable := false
 if not notes.is_empty():
  var foot: Vector3 = notes.front().base
  discoverable = NAME in map.field_guide.nearby(foot,map.global_position,.08)
 _check(distinct and discoverable and map.field_guide.has_subject(NAME),
  "Goldthread has leafy, flowering and fruiting stages indexed in the Field Guide")

func _cedar_dwarf_raspberry(map: WoodlandWorld) -> void:
 const Raspberry = Fen.DwarfRaspberry
 const NAME := "Dwarf raspberry"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var woods := fen.get_node(^"CedarSwamp")
 var runners := woods.get_node_or_null(^"DwarfRaspberryRunners") as MeshInstance3D
 var paths: Array = runners.get_meta("paths",[]) if runners else []
 var rooted := not paths.is_empty()
 var nodes := PackedVector3Array()
 for path: PackedVector3Array in paths:
  rooted = rooted and path.size()==Fen.RASPBERRY_RUNNER_SAMPLES
  for foot in path:
   var point := Vector2(foot.x,foot.z)
   var bed: Transform3D = expansion.terrain_pose(point)
   var above := bed.origin.y-Fen.grade(point.y)
   rooted = rooted and foot.y>bed.origin.y and foot.y-bed.origin.y<.014
   rooted = rooted and above>=Fen.RASPBERRY_BANK.x and above<=Fen.RASPBERRY_BANK.y
   rooted = rooted and not is_finite(map.water_level_at(point.x,point.y))
   rooted = rooted and Fen.habitat_contains(point,Fen.CEDARS) and float(fen.route_cover.call(point))<=.08
   nodes.append(foot)
 var notes: Array = map.field_guide.fixed_by_species.get(NAME,[])
 for note: Dictionary in notes:
  rooted = rooted and nodes.has(note.base)
 _check(rooted and paths.size()>=10 and notes.size()>=2*paths.size(),
  "Dwarf raspberry shoots rise from ground-following runners on dry cedar hummocks outside the trail")

 var distinct := true
 var total := 0
 for stage: Raspberry.Stage in Raspberry.Stage.values():
  var stand := woods.get_node_or_null(NodePath("%s_%02d"%[Raspberry.SPECIES,stage])) as MultiMeshInstance3D
  if not stand:
   distinct = false
   continue
  var mesh := stand.multimesh.mesh
  var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var has_petals := Array(colors).any(func(tone: Color) -> bool: return tone.r>.9 and tone.g>.89 and tone.b>.80)
  var has_drupelets := Array(colors).any(func(tone: Color) -> bool: return tone.r>.57 and tone.g<.35)
  distinct = distinct and has_petals==(stage==Raspberry.Stage.FLOWER)
  distinct = distinct and has_drupelets==(stage==Raspberry.Stage.FRUIT)
  total += stand.multimesh.instance_count
 var nearby := not notes.is_empty() and NAME in map.field_guide.nearby(notes[0].base,map.global_position,.08)
 _check(distinct and nearby and total==notes.size() and map.field_guide.has_subject(NAME),
  "Dwarf raspberry has leafy, flowering and fruiting shoots indexed in the Field Guide")

func _cedar_pool_detail(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var atlas: Texture2D = fen.water_material.get_shader_parameter("fen_surface_mask")
 var shared: bool = atlas!=null and fen.floor_material is ShaderMaterial
 shared = shared and atlas==fen.floor_material.get_shader_parameter("fen_surface_mask")
 var material_fit := false
 if shared:
  var mask := atlas.get_image()
  var bed := _wetland_water_pixel(mask,Fen.AREA,Fen.CEDAR_CENTER)
  var bank := _wetland_water_pixel(mask,Fen.AREA,Vector2(-2.36,-34.02))
  var hummock := _wetland_water_pixel(mask,Fen.AREA,Vector2(1.69,-34.75))
  var marl := _wetland_water_pixel(mask,Fen.AREA,Fen.MARL_CENTER)
  material_fit = bed.r>.9 and bed.g>.9 and bank.r>.9 and bank.g>.25 and bank.g<.85
  material_fit = material_fit and hummock.g<.04 and marl.r+marl.g<.04
 _check(material_fit,"Cedar water and ground share a mask for sheltered hollows and saturated banks")

 var woods := fen.get_node(^"CedarSwamp/SunkenCedarLitter")
 var meshes: Array[AABB] = []
 var amount := 0
 var seated := true
 for batch: MultiMeshInstance3D in woods.get_children():
  amount += batch.multimesh.instance_count
  meshes.append(batch.multimesh.mesh.get_aabb())
  seated = seated and batch.get_child_count()==0
 var verified := 0
 if meshes.size()==2:
  var placements := fen.cedar_pool_litter_placements(meshes)
  for part in placements.size():
   for pose: Transform3D in placements[part]:
    var point := Vector2(pose.origin.x,pose.origin.z)
    var bed: Transform3D = expansion.terrain_pose(point)
    var water := map.water_level_at(point.x,point.y)
    var box := pose*meshes[part]
    seated = seated and is_finite(water) and box.end.y<water-.004
    seated = seated and Fen.habitat_contains(point,Fen.CEDARS) and Fen._rill(point)>=.85
    seated = seated and bed.origin.distance_to(pose.origin)<.005
    verified += 1
 _check(seated and amount>=32 and verified==amount,
  "Waterlogged cedar sprays and bark rest below the surface, clear of the active seep")

func _cedar_windfalls(map: WoodlandWorld) -> void:
 const Logs = Fen.Deadwood
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var group := fen.get_node(^"CedarSwamp/CedarWindfalls")
 var grounded := true
 var straddles := false
 for site: Dictionary in Fen.CEDAR_WINDFALLS:
  var log := group.get_node(NodePath(site.label)) as MeshInstance3D
  var size: Vector3 = log.get_instance_shader_parameter("wood_size")
  var plane: Vector4 = log.get_instance_shader_parameter("graded_waterline")
  var up := log.basis.inverse()*Vector3.UP
  var bearing := atan2(up.x,up.z)
  var seated_start := false
  var seated_end := false
  for step in 15:
   var along := lerpf(.035,.965,float(step)/14.0)
   var profile := Vector4(size.x,size.y,size.z,site.decay)
   var foot := log.to_global(Logs.bark_contact(profile,site.seed,along,bearing+PI).origin)
   var ridge := log.to_global(Logs.bark_contact(profile,site.seed,along,bearing).origin)
   var point := Vector2(foot.x,foot.z)
   var floor: Transform3D = expansion.terrain_pose(point)
   var water := map.water_level_at(point.x,point.y)
   var gap := foot.y-floor.origin.y
   grounded = grounded and (gap<.085 or (is_finite(water) and foot.y<water+.04))
   grounded = grounded and ridge.y-floor.origin.y>.035
   grounded = grounded and Fen.habitat_contains(point,Fen.CEDARS) and Trails.cover(point)<.1
   seated_start = seated_start or (along<.18 and gap<.025)
   seated_end = seated_end or (along>.82 and gap<.025)
   if site.label=="PoolCedar" and is_finite(water):
    straddles = straddles or (foot.y<water-.024 and ridge.y>water+.029)
    grounded = grounded and absf(plane.x+clampf(point.y-plane.y,0.0,plane.w)*plane.z-water)<.003
  grounded = grounded and seated_start and seated_end
  grounded = grounded and log.find_children("*","StaticBody3D",false,false).size()==1
 _check(grounded and straddles and group.has_node(^"CedarBrokenLimb_00") and group.has_node(^"CedarBrokenLimb_01"),
  "Cedar windfalls are supported by the pool bed, with a sloping waterline and broken limbs")

 var nurse := group.get_node(^"NurseCedar") as MeshInstance3D
 var saplings := group.get_node(^"NurseCedarSeedlings") as MultiMeshInstance3D
 var seats: Array = map.field_guide.fixed_by_species.get("Northern white cedar",[])
 var size: Vector3 = nurse.get_instance_shader_parameter("wood_size")
 var site: Dictionary = Fen.CEDAR_WINDFALLS[0]
 var profile := Vector4(size.x,size.y,size.z,site.decay)
 var up := nurse.basis.inverse()*Vector3.UP
 var top := atan2(up.x,up.z)
 var planted := 0
 for mark: Vector3 in Fen.CEDAR_SEEDLING_SITES:
  var on_bark := nurse.to_global(Logs.bark_contact(profile,site.seed,mark.x,top+mark.y).origin)
  var hit := map.ground_hit(on_bark+Vector3.UP*.10,on_bark.y-.05,1)
  if hit.is_empty() or hit.collider.get_parent()!=nurse or absf(hit.position.y-on_bark.y)>.006:
   continue
  if seats.any(func(note: Dictionary) -> bool:
   return Vector3(note.base).distance_to(on_bark)<.009 and float(note.height)<.40):
   planted += 1
 _check(planted==Fen.CEDAR_SEEDLING_SITES.size() and planted==saplings.multimesh.instance_count
  and nurse.has_node(^"NurseCedarRoots") and nurse.has_node(^"NurseLogMoss"),
  "Young cedars are rooted on the collidable nurse log and discoverable in the Field Guide")

func _cedar_swamp_litter(map: WoodlandWorld) -> void:
 const Litter = Fen.CedarLitter
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var group := fen.get_node(^"CedarSwamp/CedarLitter")
 var total := 0
 var bark := 0
 var cones := 0
 var supported := true
 for batch: MultiMeshInstance3D in group.get_children():
  var amount := batch.multimesh.instance_count
  total += amount
  supported = supported and batch.get_child_count()==0 and batch.visibility_range_end>0.0
  if batch.name.begins_with("CedarBarkStrip"):
   bark += amount
  elif batch.name.begins_with("CedarCone"):
   cones += amount
   supported = supported and batch.multimesh.mesh.get_aabb().size.y<.02
  else:
   var coords: PackedVector2Array = batch.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
   supported = supported and coords.has(Vector2(1.0,Trees.Shoots.CEDAR_SCALE_UV))
 var covered := 0
 var ground_count := 0
 for mound in fen.cedar_litter_placements():
  for variant in Litter.VARIANTS:
   for pose: Transform3D in mound[variant]:
    var point := Vector2(pose.origin.x,pose.origin.z)
    var soil: Transform3D = expansion.terrain_pose(point)
    supported = supported and Fen.habitat_contains(point,Fen.CEDARS) and float(fen.route_cover.call(point))<=.08
    supported = supported and soil.origin.distance_to(pose.origin)<.007
    supported = supported and not is_finite(map.water_level_at(point.x,point.y))
    covered += int(Fen.cedar_duff(point,soil.origin.y)>.10)
    ground_count += 1
 _check(supported and ground_count==total and total>=250 and bark>=40 and cones>=25,
  "Cedar swamp litter includes grounded scale-leaf sprays, fibrous bark and small cones")
 _check(covered>total*.80 and is_zero_approx(Fen.cedar_duff(Fen.MARL_CENTER,Fen.grade(Fen.MARL_CENTER.y)+.09)),
  "Cedar duff covers the root mounds and damp banks without covering open marl")

func _fen_seep(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var texture: Texture2D = fen.water_material.get_shader_parameter("bed_depth")
 var field := texture.get_image()
 var connected := true
 for step in 49:
  var z := lerpf(Fen.RILL_START,Fen.RILL_END,float(step)/48.0)
  var point := Vector2(Fen.rill_axis(z),z)
  var floor: Transform3D = expansion.terrain_pose(point)
  var level := map.water_level_at(point.x,z)
  connected = connected and is_finite(level) and level-floor.origin.y>.033
  var pixel := _wetland_water_pixel(field,Fen.AREA,point)
  var heading := Fen.rill_tangent(z)
  connected = connected and pixel.r>.28 and pixel.a>.042 and absf(pixel.g-.5)<.11
  # The heading is constant across a row. Match the water shader's linear
  # sampling between row centers when comparing it with the terrain tangent.
  var row := (z-Fen.AREA.position.y)/Fen.AREA.size.y*field.get_height()-.5
  var before := floori(row)
  var eastward := lerpf(field.get_pixel(0,before).b,field.get_pixel(0,before+1).b,row-before)*2.0-1.0
  connected = connected and absf(eastward-heading.x)<.075
 var upstream := _wetland_water_pixel(field,Fen.AREA,Vector2(Fen.rill_axis(-32.8),-32.8))
 var bend := _wetland_water_pixel(field,Fen.AREA,Vector2(Fen.rill_axis(-31.6),-31.6))
 _check(connected and absf(bend.b-upstream.b)>.14,
  "The connected fen seep stays wet to the pool and its current turns with the channel")
 var root := fen.get_node(^"SeepGravel")
 var bounds: Array[AABB] = []
 var gravel := 0
 var decorative := true
 for batch: MultiMeshInstance3D in root.get_children():
  gravel += batch.multimesh.instance_count
  bounds.append(batch.multimesh.mesh.get_aabb())
  decorative = decorative and batch.multimesh.use_custom_data and batch.get_child_count()==0
 var seated := 0
 for group in fen.seep_gravel_placements(bounds):
  for pose: Transform3D in group.poses:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var floor: Transform3D = expansion.terrain_pose(point)
   if floor.origin.y-pose.origin.y<.03 and map.water_level_at(point.x,point.y)-pose.origin.y>.045:
    seated += 1
 _check(decorative and gravel>=120 and seated==gravel,
  "Submerged limestone gravel is seated on the seep floor and leaves the channel traversable")

func _fen_riffles(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var stones := fen.get_node(^"SeepRiffles")
 var count := stones.get_child_count()
 var wakes: PackedVector4Array = fen.water_material.get_shader_parameter("seep_riffle_edges")
 var headings: PackedVector2Array = fen.water_material.get_shader_parameter("seep_riffle_headings")
 var seated := count==Fen.SEEP_RIFFLES.size()
 var fitted := count==int(fen.water_material.get_shader_parameter("seep_riffle_count"))
 fitted = fitted and wakes.size()==count and headings.size()==count
 for index in count:
  var stone := stones.get_child(index) as MeshInstance3D
  var at := Vector2(stone.position.x,stone.position.z)
  var bed: Transform3D = expansion.terrain_pose(at)
  var bounds := stone.transform*stone.get_aabb()
  var cap := bounds.end.y-Fen.grade(at.y)
  var probe := stone.global_position+Vector3.UP*.32
  var hit := map.ground_hit(probe,probe.y-.54,1)
  seated = seated and cap>.021 and cap<.07
  seated = seated and bed.origin.y-bounds.position.y>.015 and bed.origin.y-bounds.position.y<.04
  seated = seated and not hit.is_empty() and hit.collider.get_parent()==stone
  if index>=wakes.size() or index>=headings.size():
   fitted = false
   continue
  var wake := wakes[index]
  var position := Vector2(wake.x,wake.y)
  var heading := headings[index]
  var across := Vector2(heading.y,-heading.x)
  var waterline := Fen._riffle_waterline(stone.mesh.get_faces(),stone.transform,across,heading)
  var centre := Vector2(Fen.rill_axis(position.y),position.y)
  fitted = fitted and position.distance_to(at)<.04 and heading.is_equal_approx(Fen.rill_tangent(at.y))
  fitted = fitted and waterline.get_center().is_equal_approx(Vector2(position.dot(across),position.dot(heading)))
  fitted = fitted and (waterline.size*.5).is_equal_approx(Vector2(wake.z,wake.w))
  fitted = fitted and minf(wake.z,wake.w)>.06 and absf((position-centre).dot(across))-wake.z>.065
 _check(seated,"Low limestone cobbles are embedded in the seep bed and have traversable caps")
 _check(fitted,"Each ripple starts at the actual cobble waterline and leaves an open channel")

func _fen_carbonate(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen: Fen = expansion.get_node(^"WoodlandFen")
 var atlas: Texture2D = fen.water_material.get_shader_parameter("fen_surface_mask")
 var source := fen.get_node(^"LimestoneSeep") as MeshInstance3D
 var pebbles := fen.get_node(^"SeepGravel/Limestone_00") as MultiMeshInstance3D
 var slab := source.material_override as ShaderMaterial
 var gravel := pebbles.multimesh.mesh.surface_get_material(0) as ShaderMaterial
 var profile := Vector4(Fen.GRADE_SOURCE.x,Fen.GRADE_SOURCE.y,Fen.GRADE_SLOPE,Fen.GRADE_LENGTH)
 var bounds := Vector4(Fen.AREA.position.x,Fen.AREA.position.y,Fen.AREA.size.x,Fen.AREA.size.y)
 var floor := fen.floor_material as ShaderMaterial
 var aligned: bool = atlas!=null and floor!=null and atlas==floor.get_shader_parameter("fen_surface_mask")
 for stone: ShaderMaterial in [slab,gravel]:
  aligned = aligned and stone.get_shader_parameter("fen_surface_mask")==atlas
  aligned = aligned and stone.get_shader_parameter("fen_water_profile")==profile
  aligned = aligned and stone.get_shader_parameter("fen_surface_region")==bounds
  aligned = aligned and stone.get_shader_parameter("fen_surface_origin")==fen.global_position
 _check(aligned,"Seep sediment and limestone share a surface mask and the stones follow the sloping water grade")
 var deposited := false
 if atlas:
  var mask := atlas.get_image()
  var z := -31.70
  var centre := Vector2(Fen.rill_axis(z),z)
  var wash := _wetland_water_pixel(mask,Fen.AREA,centre-Vector2(.44,0.0))
  var thread := _wetland_water_pixel(mask,Fen.AREA,centre)
  var fan := _wetland_water_pixel(mask,Fen.AREA,Vector2(Fen.rill_axis(-27.34),-27.34))
  var head := _wetland_water_pixel(mask,Fen.AREA,Fen.SEEP_LEDGE)
  var cedar := _wetland_water_pixel(mask,Fen.AREA,Fen.CEDAR_CENTER)
  var pool := _wetland_water_pixel(mask,Fen.AREA,Fen.MARL_CENTER)
  deposited = head.b>.30 and wash.b>.48 and thread.b<.12 and thread.a>.70 and fan.b>.18
  deposited = deposited and cedar.b+cedar.a<.01 and pool.b+pool.a<.01
 _check(deposited,"Carbonate gathers at the spring, quiet shoulders and fan while the wet thread stays visible")

func _fen_stonewort(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var marl := expansion.get_node(^"WoodlandFen/MarlFen")
 var beds := marl.find_children("Stonewort*","MultiMeshInstance3D",false,false)
 var beds_fit := beds.size()==Fen.Stonewort.MORPHS
 var count := 0
 for batch: MultiMeshInstance3D in beds:
  var mesh := batch.multimesh
  var bounds := mesh.mesh.get_aabb()
  beds_fit = beds_fit and bounds.size.x>.10 and bounds.size.y<.28 and bounds.position.y<-.024
  count += mesh.instance_count
 # Field Guide records use the planting transforms before rendering uploads them.
 var notes: Array = map.field_guide.fixed_by_species.get("Stonewort",[])
 var western_count := 0
 for specimen: Dictionary in notes:
  var base: Vector3 = specimen.base
  var point := Vector2(base.x,base.z)
  var bed: Transform3D = expansion.terrain_pose(point)
  var water := map.water_level_at(point.x,point.y)
  var top: float = base.y+specimen.height
  beds_fit = beds_fit and map.wildlife_habitats.region_at(point)==Fen.MARL and is_finite(water)
  beds_fit = beds_fit and water-top>=Fen.Stonewort.MIN_CLEARANCE-.001 and absf(bed.origin.y-base.y)<.005
  western_count += int(point.x<0.0)
 _check(beds_fit and western_count>=25 and count-western_count>=25,
  "Submerged stonewort forms rooted patches in both marl pools (%d clumps)" % count)
 var seen := false
 if not notes.is_empty():
  var specimen: Dictionary = notes.front()
  var focus: Vector3 = specimen.base+Vector3.UP*specimen.height*.6
  seen = "Stonewort" in map.field_guide.nearby(focus,map.global_position,.075)
 _check(seen and notes.size()==count and WoodlandWorld.FieldGuide.category("Stonewort")=="Alga",
  "The stonewort field guide entry is discoverable from the submerged beds")

func _fen_starry_moss(map: WoodlandWorld) -> void:
 const SPECIES := "Yellow starry feather-moss"
 var expansion := map.get_node(^"WoodlandExpansion")
 var fen := expansion.get_node(^"WoodlandFen")
 var marl := fen.get_node(^"MarlFen")
 var batches := marl.find_children("YellowStarryFeatherMoss*","MultiMeshInstance3D",false,false)
 var planted := 0
 for batch: MultiMeshInstance3D in batches:
  planted += batch.multimesh.instance_count
 var notes: Array = map.field_guide.fixed_by_species.get(SPECIES,[])
 var anchored := true
 var west := 0
 for note: Dictionary in notes:
  var base: Vector3 = note.base
  var point := Vector2(base.x,base.z)
  var soil: Transform3D = expansion.terrain_pose(point)
  var above := base.y-Fen.grade(point.y)
  anchored = anchored and map.wildlife_habitats.region_at(point)==Fen.MARL
  anchored = anchored and absf(base.y-soil.origin.y)<.004 and is_finite(above)
  anchored = anchored and above>=Fen.MOSS_BANK.x-.001 and above<=Fen.MOSS_BANK.y+.001
  anchored = anchored and float(fen.route_cover.call(point))<=.10
  west += int(point.x<0.0)
 _check(anchored and west>=40 and planted-west>=40,
  "Yellow starry feather-moss roots on damp ground above both pools and away from the path")
 var seen := false
 if not notes.is_empty():
  var at: Vector3 = notes.front().base
  seen = SPECIES in map.field_guide.nearby(at,map.global_position,.075)
 _check(seen and notes.size()==planted and WoodlandWorld.FieldGuide.category(SPECIES)=="Plant",
  "Starry feather-moss mats can be identified in the Field Guide")

func _fen_cinquefoil(map: WoodlandWorld) -> void:
 const Shrub = Fen.Cinquefoil
 const TITLE := "Shrubby cinquefoil"
 var expansion := map.get_node(^"WoodlandExpansion")
 var marl := expansion.get_node(^"WoodlandFen/MarlFen")
 var shrubs: Array = map.field_guide.fixed_by_species.get(TITLE,[])
 var open_banks := true
 var patches := {}
 for specimen: Dictionary in shrubs:
  var origin: Vector3 = specimen.base
  var point := Vector2(origin.x,origin.z)
  var terrain: Transform3D = expansion.terrain_pose(point)
  var bank := terrain.origin.y-Fen.grade(point.y)
  open_banks = open_banks and map.wildlife_habitats.region_at(point)==Fen.MARL
  open_banks = open_banks and not is_finite(map.water_level_at(point.x,point.y))
  open_banks = open_banks and bank>=Fen.CINQUEFOIL_BANK.x-.002 and bank<=Fen.CINQUEFOIL_BANK.y+.002
  open_banks = open_banks and absf(origin.y-terrain.origin.y)<.015 and Trails.connector_distance(point)>.69
  for site: Vector2 in Fen.CINQUEFOIL_SITES:
   if point.distance_to(site)<1.24:
    patches[site] = true
 var count := 0
 var morphology := true
 for variant in 3:
  var label := String(Shrub.SPECIES) if variant==0 else "%s_%d"%[Shrub.SPECIES,variant+1]
  var batch := marl.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not batch:
   morphology = false
   continue
  count += batch.multimesh.instance_count
  var mesh := batch.multimesh.mesh
  var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  for tag: float in [Shrub.BARK_UV,Shrub.LEAFLET_UV,Shrub.PETAL_UV]:
   morphology = morphology and tags.has(Vector2(.5,tag))
  morphology = morphology and tags.has(Vector2(.5,Shrub.ACHENE_UV))==(variant==2)
  morphology = morphology and mesh.get_aabb().size.y>.30 and mesh.get_aabb().size.y<.53
 _check(open_banks and count==shrubs.size() and count>=8 and patches.size()>=5,
  "Shrubby cinquefoil grows in scattered patches of raised marl above the seep (%d shrubs, %d patches)"%[count,patches.size()])
 _check(morphology,"Shrubby cinquefoil meshes include bark strips, five-leaflet foliage, flowers and achenes")

func _fen_flowers(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var marl := expansion.get_node(^"WoodlandFen/MarlFen")
 for species: StringName in Plants.FEN_FLOWERS:
  var orchid := species==Plants.SMALL_WHITE_SLIPPER
  var showy := species==Plants.SHOWY_SLIPPER
  var parnassia := species==Plants.FEN_PARNASSIA
  var band := Vector2(.084,.245) if orchid else Vector2(-.016,.148)
  if parnassia:
   band = Vector2(.018,.114)
  elif showy:
   band = Fen.SHOWY_SLIPPER_BANK
  var title: String = map.FieldGuide.PLANT_NAMES[species]
  var specimens: Array = map.field_guide.fixed_by_species.get(title,[])
  var rooted := true
  for specimen: Dictionary in specimens:
   var at: Vector3 = specimen.base
   var point := Vector2(at.x,at.z)
   var support: Transform3D = expansion.terrain_pose(point)
   var level := support.origin.y-Fen.grade(point.y)
   rooted = rooted and map.wildlife_habitats.region_at(point)==Fen.MARL
   rooted = rooted and level>=band.x-.001 and level<=band.y+.001
   rooted = rooted and absf(at.y-support.origin.y)<.009 and Fen.trail_cover(point)<.06
   if parnassia or showy:
    rooted = rooted and not is_finite(map.water_level_at(point.x,point.y))
    rooted = rooted and Trails.connector_distance(point)>.68
  var count := 0
  var forms := true
  for i in 3:
   var label := String(species) if i==0 else "%s_%d"%[species,i+1]
   var stand := marl.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if not stand:
    forms = false
    continue
   count += stand.multimesh.instance_count
   var mesh: Mesh = stand.multimesh.mesh
   if showy:
    var details: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
    var pouch := details.has(Vector2(.5,Plants.FenFlowers.SHOWY_POUCH_UV))
    var sepals := details.has(Vector2(.5,Plants.FenFlowers.SHOWY_SEPAL_UV))
    var capsule := details.has(Vector2(.5,Plants.FenFlowers.SHOWY_CAPSULE_UV))
    forms = forms and pouch==(i<2) and sepals==(i<2) and capsule==(i==2)
    forms = forms and mesh.get_aabb().size.y>.48 and mesh.get_aabb().size.y<.76
    continue
   if parnassia:
    var details: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
    var petal := details.has(Vector2(.5,Plants.FenFlowers.PARNASSIA_PETAL_UV))
    var capsule := details.has(Vector2(.5,Plants.FenFlowers.PARNASSIA_CAPSULE_UV))
    forms = forms and petal==(i<2) and capsule==(i==2) and mesh.get_aabb().size.y<.42
    continue
   var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
   var has_petals := false
   for tone in colors:
    has_petals = has_petals or (tone.r>.84 and tone.g>.79 and tone.b>.72 if orchid
     else tone.b>.56 and tone.b>tone.g*1.22)
   forms = forms and mesh.get_aabb().size.y<.36 and has_petals==(not orchid or i!=2)
  var near_subjects: Array[String] = []
  if not specimens.is_empty():
   var first: Vector3 = specimens.front().base
   near_subjects = map.field_guide.nearby(first+Vector3.UP*.11,map.global_position,.25)
  var minimum := 6 if showy else (3 if orchid else 12)
  _check(forms and rooted and specimens.size()==count and count>=minimum
   and title in near_subjects,
   "%s has distinct bloom and seed forms in the marl fen and can be discovered (%d specimens)" % [title,count])

func _cedar_orchids(map: WoodlandWorld) -> void:
 const TITLE := "Ram's-head lady's slipper"
 var expansion := map.get_node(^"WoodlandExpansion")
 var woods := expansion.get_node(^"WoodlandFen/CedarSwamp")
 var specimens: Array = map.field_guide.fixed_by_species.get(TITLE,[])
 var rooted := true
 var patches := {}
 for specimen: Dictionary in specimens:
  var at: Vector3 = specimen.base
  var point := Vector2(at.x,at.z)
  var support: Transform3D = expansion.terrain_pose(point)
  var bank := support.origin.y-Fen.grade(point.y)
  rooted = rooted and map.wildlife_habitats.region_at(point)==Fen.CEDARS
  rooted = rooted and bank>=Fen.RAMS_HEAD_BANK.x-.001 and bank<=Fen.RAMS_HEAD_BANK.y+.001
  rooted = rooted and absf(at.y-support.origin.y)<.009 and not is_finite(map.water_level_at(point.x,point.y))
  rooted = rooted and Trails.connector_distance(point)>.68
  var clearance := INF
  for mound: Vector4 in Fen.MOUNDS:
   clearance = minf(clearance,point.distance_to(Vector2(mound.x,mound.y)))
  rooted = rooted and clearance>=Fen.RAMS_HEAD_TRUNK_CLEARANCE and clearance<1.18
  for bed: Vector4 in Fen.CEDAR_BLOOM_BEDS[Plants.RAMS_HEAD_SLIPPER]:
   if point.distance_to(Vector2(bed.x,bed.y))<=bed.z:
    patches[Vector2(bed.x,bed.y)] = true

 var count := 0
 var forms := true
 const Species := Plants.RAMS_HEAD_SLIPPER
 const Forms := Plants.FenFlowers
 for variant in 3:
  var label := String(Species) if variant==0 else "%s_%d"%[Species,variant+1]
  var stand := woods.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not stand:
   forms = false
   continue
  count += stand.multimesh.instance_count
  var mesh := stand.multimesh.mesh
  var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var pouch := tags.has(Vector2(.5,Forms.RAMS_HEAD_POUCH_UV))
  var sepals := tags.has(Vector2(.5,Forms.RAMS_HEAD_SEPAL_UV))
  var petals := tags.has(Vector2(.5,Forms.RAMS_HEAD_PETAL_UV))
  var capsule := tags.has(Vector2(.5,Forms.RAMS_HEAD_CAPSULE_UV))
  forms = forms and pouch==(variant<2) and sepals==(variant<2) and petals==(variant<2) and capsule==(variant==2)
  forms = forms and tags.has(Vector2(.5,1.0)) and mesh.get_aabb().size.y<.35
 _check(rooted and patches.size()==3 and count>=6 and specimens.size()==count,
  "Ram's-head lady's slipper occupies three raised cedar shoulders (%d specimens)"%count)
 _check(forms,"Ram's-head lady's slipper has leafy stems, a pointed open lip and separate capsule forms")

func _fen_checkerspots(map: WoodlandWorld) -> void:
 var fauna = map.small_fauna
 var fen = fauna.fen
 var expansion := map.get_node(^"WoodlandExpansion")
 var sedges: Array = map.field_guide.fixed_by_species.get("Crawe's sedge",[])
 var rooted := sedges.size()>=14
 for sedge: Dictionary in sedges:
  var base: Vector3 = sedge.base
  var point := Vector2(base.x,base.z)
  var support: Transform3D = expansion.terrain_pose(point)
  rooted = rooted and map.wildlife_habitats.region_at(point)==Fen.MARL
  rooted = rooted and absf(base.y-support.origin.y)<.02
  rooted = rooted and float(sedge.height)>.12 and float(sedge.height)<.38
 _check(rooted,"Low Crawe's sedge stands root in open Marl Fen ground")
 var age: float = fauna.seconds
 var larvae: Array[Dictionary] = fauna.checkerspot_larvae
 var paths_match := larvae.size()==3
 var hosts := []
 fauna.seconds = .1
 fauna._process(0.0)
 for larva in larvae:
  var leaf: PackedVector3Array = larva.leaf
  var parts: Array[MeshInstance3D] = larva.segments
  var insect: Node3D = larva.node
  paths_match = paths_match and fen.turtlehead_leaves.has(leaf) and not hosts.has(leaf)
  paths_match = paths_match and parts.size()==11 and insect.get_meta("habitat_id", &"")==Fen.MARL
  hosts.append(leaf)
  var head: Vector3 = parts[0].global_position
  fauna.Checkerspot.crawl(larva,2.3)
  var new_head: Vector3 = parts[0].global_position
  var contact := Geometry3D.get_closest_point_to_segment(new_head,leaf[1],leaf[2])
  paths_match = paths_match and new_head.distance_to(head)>.001 and new_head.distance_to(contact)<.002
  paths_match = paths_match and "Baltimore checkerspot" in map.field_guide.nearby(insect.position,map.global_position,.05)
 _check(paths_match,"Three discoverable Baltimore checkerspot caterpillars crawl on separate turtlehead leaves")
 var route_ok: bool = fauna.checkerspots.size()==1
 if route_ok:
  var adult: Dictionary = fauna.checkerspots.front()
  var stops: PackedVector3Array = adult.nectar_stops
  var butterfly: Node3D = adult.node
  route_ok = stops.size()==2 and stops[0].distance_to(stops[1])>.28
  for stop in stops:
   route_ok = route_ok and fen.mint_nectar.has(stop)
  for i in 48:
   fauna.seconds = float(i)*fauna.NECTAR_LEG/24.0
   fauna._process(0.0)
   var at := butterfly.position
   var point := Vector2(at.x,at.z)
   var foot: Transform3D = expansion.terrain_pose(point)
   route_ok = route_ok and map.wildlife_habitats.region_at(point)==Fen.MARL
   route_ok = route_ok and at.y>maxf(foot.origin.y,map.water_level_at(point.x,point.y))
   if i%24==0:
    route_ok = route_ok and at.distance_to(stops[0 if i==0 else 1]+Vector3.UP*.006)<.001
    if adult.has("checkerspot"):
     route_ok = route_ok and adult.checkerspot.wing_pose.x>1.25 and adult.checkerspot.monarch.grip>.96
    else:
     route_ok = route_ok and absf(adult.wings[1].rotation.z)>.9
   if i%24==17:
    route_ok = route_ok and at.y>maxf(stops[0].y,stops[1].y)+.25
  route_ok = route_ok and "Baltimore checkerspot" in map.field_guide.nearby(butterfly.position,map.global_position,.075)
 _check(route_ok,"Adult Baltimore checkerspot stays above fen ground and water between two Virginia mountain mint blooms")
 fauna.seconds = age
 fauna._process(0.0)

func _cedar_waterthrush(map: WoodlandWorld) -> void:
 var flock := map.cedar_waterthrush
 var bird := flock.bird
 var age := flock.seconds
 var registered: bool = bird.get_meta("habitat_id", &"")==Fen.CEDARS
 var guide_ok := "Northern waterthrush" in map.field_guide.nearby(bird.position+Vector3.UP*.063,map.global_position,.09)
 _check(registered and guide_ok,"Northern waterthrush is discoverable in the Cedar Swamp")
 var bank := map.get_node(^"WoodlandExpansion")
 var dry := 0
 var wet := 0
 var on_bank := true
 var peck := 0.0
 var tail_low := INF
 var tail_high := -INF
 for index in 200:
  flock.seconds = flock.lap*float(index)/200.0
  flock._process(0.0)
  var at := bird.position
  var site := Vector2(at.x,at.z)
  var bed: Transform3D = bank.terrain_pose(site)
  var water := map.water_level_at(at.x,at.z)
  on_bank = on_bank and map.wildlife_habitats.region_at(site)==Fen.CEDARS
  on_bank = on_bank and at.y>=bed.origin.y-.008 and water-at.y<.032
  if is_finite(water):
   wet += 1
  elif index>60:
   dry += 1
  peck = minf(peck,flock.head.rotation.x)
  tail_low = minf(tail_low,flock.tail.rotation.x)
  tail_high = maxf(tail_high,flock.tail.rotation.x)
 _check(on_bank and dry>20 and wet>4 and peck<-.55 and tail_high-tail_low>.28,
  "Northern waterthrush walks both damp ground and shallow water, bobs its tail, and probes for prey (%d wading samples)" % wet)
 flock.seconds = flock.SONG_TIME+.42
 flock._process(0.0)
 var perch_hit := map.ground_hit(flock.perch+Vector3.UP*.10,flock.perch.y-.06,1)
 _check(flock.singing and flock.voice.stream.get_length()>1.5
  and flock.voice.stream.get_length()<flock.PERCH_TIME-flock.SONG_TIME
  and flock.voice.get_parent()==flock.head and bird.position.is_equal_approx(flock.perch)
  and not perch_hit.is_empty() and absf(perch_hit.position.y-flock.perch.y)<.002,
  "The recorded territorial song plays from the bird on the fallen cedar perch")
 flock.seconds = age
 flock.song_serial = -1
 flock._process(0.0)

func _bog_cottongrass(map: WoodlandWorld) -> void:
 const Bog = WoodlandWorld.WoodlandWetlands.Bog
 const Cottongrass = Bog.Cottongrass
 const Trails = WoodlandWorld.WoodlandExpansion.Trails
 const TITLE := "Tawny cottongrass"
 var expansion := map.get_node(^"WoodlandExpansion")
 var bog := expansion.get_node(^"WoodlandWetlands/SphagnumBog")
 var notes: Array = map.field_guide.fixed_by_species.get(TITLE,[])
 var sites := {}
 var fits := true
 for note: Dictionary in notes:
  var base: Vector3 = note.base
  var point := Vector2(base.x,base.z)
  var world_position := map.to_global(base)
  var soil: Transform3D = expansion.terrain_pose(point)
  fits = fits and map.wildlife_habitats.region_at(point)==&"sphagnum_bog"
  fits = fits and not is_finite(map.water_level_at(world_position.x,world_position.z))
  fits = fits and is_equal_approx(base.y,soil.origin.y) and Trails.cover(point)<=.07
  fits = fits and base.y>=Bog.COTTONGRASS_BANK.x and base.y<=Bog.COTTONGRASS_BANK.y
  for site: Vector3 in Bog.COTTONGRASS_PATCHES:
   if point.distance_to(Vector2(site.x,site.y))<=site.z:
    sites[site] = true
 var count := 0
 var stages_fit := true
 for stage in Cottongrass.Stage.size():
  var stand := bog.get_node_or_null(NodePath("TawnyCottongrass_%02d"%stage)) as MultiMeshInstance3D
  if not stand:
   stages_fit = false
   continue
  var mesh := stand.multimesh.mesh
  var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var has_bristles := tags.has(Vector2(1.0,Cottongrass.FILAMENT))
  stages_fit = stages_fit and has_bristles==(stage!=Cottongrass.Stage.FLOWERING)
  stages_fit = stages_fit and mesh.get_aabb().end.y>.48 and mesh.get_aabb().end.y<.81
  count += stand.multimesh.instance_count
 _check(fits and count>=27 and notes.size()==count and sites.size()>=7,
  "Tawny cottongrass grows in open damp bog peat with boardwalk clearance (%d shoots)"%count)
 _check(stages_fit,"Tawny cottongrass has both early flowering heads and mature seed bristles")

func _bog_bladderwort(map: WoodlandWorld) -> void:
 const Wetlands = WoodlandWorld.WoodlandWetlands
 const Bog = Wetlands.Bog
 const Bladderwort = Bog.Bladderwort
 const Trails = WoodlandWorld.WoodlandExpansion.Trails
 const TITLE := "Common bladderwort"
 var expansion := map.get_node(^"WoodlandExpansion")
 var bog := expansion.get_node(^"WoodlandWetlands/SphagnumBog")
 var notes: Array = map.field_guide.fixed_by_species.get(TITLE,[])
 var count := 0
 var forms_fit := true
 var sites_fit := true
 for form in Bladderwort.Form.size():
  var stand := bog.get_node_or_null(NodePath("CommonBladderwort_%02d"%form)) as MultiMeshInstance3D
  if not stand:
   forms_fit = false
   continue
  count += stand.multimesh.instance_count
  var mesh := stand.multimesh.mesh
  var bounds := mesh.get_aabb()
  var skin := mesh.surface_get_material(0) as ShaderMaterial
  var grid: Vector4 = skin.get_shader_parameter("water_wave_grid")
  var spacing := Wetlands.AREA.size/Vector2(Wetlands.WATER_GRID+Vector2i.ONE)
  sites_fit = sites_fit and bool(skin.get_shader_parameter("free_floating"))
  sites_fit = sites_fit and is_equal_approx(float(skin.get_shader_parameter("water_wave_scale")),Wetlands.WAVE_SCALE)
  sites_fit = sites_fit and Vector2(grid.z,grid.w).is_equal_approx(spacing)
  var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var trap := false
  var flower := false
  var fruit := false
  var fruit_tone := Vector3(Bladderwort.FRUIT.r,Bladderwort.FRUIT.g,Bladderwort.FRUIT.b)
  for color in colors:
   trap = trap or (color.r<.42 and color.g<.40 and color.b>.25)
   flower = flower or (color.r>.76 and color.g>.48 and color.b<.30)
   fruit = fruit or fruit_tone.distance_squared_to(Vector3(color.r,color.g,color.b))<.014*.014
  var emergent := form!=Bladderwort.Form.SUBMERGED
  forms_fit = forms_fit and trap and flower==emergent and fruit==(form==Bladderwort.Form.FRUITING)
  forms_fit = forms_fit and bounds.position.y<-.065
  forms_fit = forms_fit and (bounds.end.y>.085 if emergent else bounds.end.y<-.02)
  for pose: Transform3D in stand.get_meta("floating_poses",[]):
   var point := Vector2(pose.origin.x,pose.origin.z)
   var world_position := map.to_global(pose.origin)
   sites_fit = sites_fit and map.wildlife_habitats.region_at(point)==&"sphagnum_bog"
   sites_fit = sites_fit and is_equal_approx(map.water_level_at(world_position.x,world_position.z),map.global_position.y)
   sites_fit = sites_fit and is_equal_approx(pose.origin.y,Bog.BLADDERWORT_FREEBOARD)
   sites_fit = sites_fit and Trails.cover(point)<=.09 and point.distance_to(Bog.CENTER)>=.61
   sites_fit = sites_fit and Bog.bladderwort_floats(pose*bounds,expansion.terrain_pose)
 var discoverable := false
 if not notes.is_empty():
  var base: Vector3 = notes[0].base
  discoverable = base.y<-.04 and TITLE in map.field_guide.nearby(base,map.global_position,.075)
 _check(sites_fit and count>=16 and count==notes.size(),
  "Common bladderwort floats above the peat in bog shallows and clears the trail and pool center (%d shoots)"%count)
 _check(forms_fit and discoverable,
  "Common bladderwort has submerged traps, separate flowering and fruiting forms, and underwater Field Guide discovery")

func _bog_pitchers(map: WoodlandWorld) -> void:
 const Pitcher = WoodlandWorld.WoodlandWetlands.Bog.Pitcher
 var bog := map.get_node(^"WoodlandExpansion/WoodlandWetlands/SphagnumBog")
 var upright := map.field_guide.has_subject("Purple pitcher plant")
 var forms_fit := true
 for variant in 3:
  var name := String(Pitcher.SPECIES) if variant==0 else "%s_%d"%[Pitcher.SPECIES,variant+1]
  var stand := bog.get_node_or_null(NodePath(name)) as MultiMeshInstance3D
  if stand==null or stand.multimesh.instance_count==0:
   upright = false
   forms_fit = false
   continue
  for index in stand.multimesh.instance_count:
   var basis := stand.multimesh.get_instance_transform(index).basis
   upright = upright and basis.y.normalized().is_equal_approx(Vector3.UP)
  var arrays := stand.multimesh.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var water_heights := {}
  var water_centers := {}
  var hood_top := 0.0
  var style_top := 0.0
  var capsule_top := 0.0
  for i in tags.size():
   var tag := tags[i]
   var height := vertices[i].y
   if is_equal_approx(tag.y,Pitcher.CUP_WATER_UV):
    var level := roundi(height*100000.0)
    water_heights[level] = true
    if is_zero_approx(tag.x):
     water_centers[level] = true
   elif tag.y>=Pitcher.HOOD_UV:
    hood_top = maxf(hood_top,height)
   elif is_equal_approx(tag.y,Pitcher.STYLE_UV):
    style_top = maxf(style_top,height)
   elif is_equal_approx(tag.y,Pitcher.CAPSULE_UV):
    capsule_top = maxf(capsule_top,height)
  upright = upright and water_centers.size()>=2 and water_heights==water_centers
  forms_fit = forms_fit and hood_top>.12 and (style_top>hood_top)==(variant==1)
  forms_fit = forms_fit and (capsule_top>hood_top)==(variant==2)
 _check(upright,"Sphagnum Bog pitchers have level rain surfaces inside upright traps")
 _check(forms_fit,"Pitcher plant rosettes carry upright hoods, with the flower style and seed capsule on distinct tall stalks")


func _bog_moss(map: WoodlandWorld) -> void:
 const Bog = WoodlandWorld.WoodlandWetlands.Bog
 const Moss = Bog.Moss
 var habitat := map.get_node(^"WoodlandExpansion/WoodlandWetlands/SphagnumBog")
 var forms := true
 var patches := 0
 var palettes := {}
 for label in ["SphagnumTufts_0","SphagnumTufts_1","SphagnumTufts_2","SphagnumTufts_Sundew"]:
  var bed := habitat.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not bed:
   forms = false
   continue
  patches += bed.multimesh.instance_count
  var mesh := bed.multimesh.mesh
  var arrays := mesh.surface_get_arrays(0)
  var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
  var head_top := -INF
  var pendant_low := INF
  var tone := Vector3.ZERO
  var head_vertices := 0
  for vertex in vertices.size():
   if is_equal_approx(uv[vertex].y,Moss.CAPITULUM_UV):
    head_top = maxf(head_top,vertices[vertex].y)
    tone += Vector3(colors[vertex].r,colors[vertex].g,colors[vertex].b)
    head_vertices += 1
   elif is_equal_approx(uv[vertex].y,Moss.PENDENT_UV):
    pendant_low = minf(pendant_low,vertices[vertex].y)
  var tint := tone/float(maxi(head_vertices,1))
  palettes[Vector3i(tint*32)] = true
  forms = forms and uv.has(Vector2(.5,Moss.SPREADING_UV))
  forms = forms and pendant_low<.015 and head_top>.020 and head_top<.038
  forms = forms and head_vertices>Moss.SHOOTS*30 and triangles.size()/3<=3900
  forms = forms and bed.visibility_range_end==Bog.MOSS_DETAIL_RANGE
 _check(forms and patches>=400 and palettes.size()==3,
  "Bog moss has low cushions with clustered heads and trailing branches in three color forms")

func _bog_sundews(map: WoodlandWorld) -> void:
 const Bog = WoodlandWorld.WoodlandWetlands.Bog
 const Sundew = Bog.Sundew
 var expansion := map.get_node(^"WoodlandExpansion")
 var habitat := expansion.get_node(^"WoodlandWetlands/SphagnumBog")
 var cushions := habitat.get_node_or_null(^"SphagnumTufts_Sundew") as MultiMeshInstance3D
 var groups := 0
 var count := 0
 var form_ok := true
 for variant in 4:
  var label := Sundew.SPECIES if variant==0 else StringName("%s_%d"%[Sundew.SPECIES,variant+1])
  var stand := habitat.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not stand:
   continue
  groups += 1
  count += stand.multimesh.instance_count
  var mesh: Mesh = stand.multimesh.mesh
  var size := mesh.get_aabb().size
  var dew := mesh.surface_get_material(1) as StandardMaterial3D
  var foliage: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var has_petals := false
  for color in foliage:
   has_petals = has_petals or (color.r>.88 and color.g>.86 and color.b>.75)
  form_ok = form_ok and dew!=null and dew.roughness<.20 and size.x<.11
  form_ok = form_ok and has_petals==(variant==Sundew.BLOOM)
  form_ok = form_ok and (size.y<.068 if variant<Sundew.BLOOM else size.y>.086 and size.y<.16)
 _check(form_ok and groups==4 and count>=35 and cushions!=null and cushions.multimesh.instance_count==count,
  "Sphagnum Bog has low sundew rosettes with sticky drops and distinct flowering and fruiting stalks (%d plants)" % count)

 var specimens: Array = map.field_guide.fixed_by_species.get("Round-leaved sundew",[])
 var rooted := specimens.size()==count and count>0
 var close_to_approach := false
 var seen := {"Purple pitcher plant":true}
 for specimen: Dictionary in specimens:
  var at: Vector3 = specimen.base
  var point := Vector2(at.x,at.z)
  var support: Transform3D = expansion.terrain_pose(point)
  rooted = rooted and map.wildlife_habitats.region_at(point)==&"sphagnum_bog" and Bog.mat_cover(point)>.75
  rooted = rooted and not is_finite(map.water_level_at(at.x,at.z))
  rooted = rooted and absf(at.y-support.origin.y)<.004 and at.y<.10
  rooted = rooted and map.field_guide.nearest(at+Vector3.UP*.029,map.global_position,.07,seen)=="Round-leaved sundew"
  close_to_approach = close_to_approach or point.distance_to(Vector2(18.10,-37.62))<2.0
 _check(rooted and close_to_approach,"Round-leaved sundews are rooted in damp moss inside the bog and discoverable near its signed approach")

func _bog_clubmoss(map: WoodlandWorld) -> void:
 const Bog = WoodlandWorld.WoodlandWetlands.Bog
 const Clubmoss = Bog.Clubmoss
 const TITLE := "Bog clubmoss"
 var expansion := map.get_node(^"WoodlandExpansion")
 var beds := expansion.get_node(^"WoodlandWetlands/SphagnumBog/WetPeatClubmoss")
 var shoots: Array = map.field_guide.fixed_by_species.get(TITLE,[])
 var patches := {}
 var rooted := true
 for specimen: Dictionary in shoots:
  var root: Vector3 = specimen.base
  var at := Vector2(root.x,root.z)
  var contact: Transform3D = expansion.terrain_pose(at)
  rooted = rooted and map.wildlife_habitats.region_at(at)==&"sphagnum_bog"
  rooted = rooted and not is_finite(map.water_level_at(at.x,at.y))
  rooted = rooted and contact.origin.y>=Bog.CLUBMOSS_BANK.x-.001 and contact.origin.y<=Bog.CLUBMOSS_BANK.y+.001
  rooted = rooted and absf(root.y-contact.origin.y)<.004 and Trails.connector_distance(at)>.68
  for bed: Vector2 in Bog.CLUBMOSS_BEDS:
   if at.distance_to(bed)<.35:
    patches[bed] = true
 var meshes := true
 var count := 0
 for variant in 3:
  var label := String(Clubmoss.SPECIES) if variant==0 else "%s_%d"%[Clubmoss.SPECIES,variant+1]
  var patch := beds.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not patch:
   meshes = false
   continue
  count += patch.multimesh.instance_count
  var mesh := patch.multimesh.mesh
  var tags: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var size := mesh.get_aabb().size
  meshes = meshes and tags.has(Vector2(.5,Clubmoss.RUNNER_LEAF_UV)) and size.x>.09
  meshes = meshes and tags.has(Vector2(.5,Clubmoss.STALK_LEAF_UV))==(variant>0)
  meshes = meshes and tags.has(Vector2(.5,Clubmoss.CONE_SCALE_UV))==(variant>0)
  meshes = meshes and tags.has(Vector2(.5,Clubmoss.SPORANGIUM_UV))==(variant==2)
  meshes = meshes and (size.y<.024 if variant==0 else (size.y>.044 and size.y<.078))
 _check(rooted and count>=12 and count==shoots.size() and patches.size()==Bog.CLUBMOSS_BEDS.size(),
  "Bog clubmoss occupies four damp peat gaps above the bog pool (%d runners)"%count)
 _check(meshes,"Bog clubmoss has creeping leaves and distinct green and mature spore cones")

func _bog_tamaracks(map: WoodlandWorld) -> void:
 const Bog = WoodlandWorld.WoodlandWetlands.Bog
 const Tamarack = Bog.Tamarack
 var expansion := map.get_node(^"WoodlandExpansion")
 var margin := expansion.get_node(^"WoodlandWetlands/SphagnumBog/TamarackMargin")
 var stems := margin.find_children("TamarackTrunk_*","StaticBody3D",false,false)
 var subjects: Array = map.field_guide.fixed_by_species.get("Tamarack",[])
 var rooted := margin.has_node(^"ShallowRoots") and stems.size()==subjects.size() and stems.size()==4
 for stem: StaticBody3D in stems:
  var foot := stem.position
  var point := Vector2(foot.x,foot.z)
  var ground: Transform3D = expansion.terrain_pose(point)
  rooted = rooted and map.wildlife_habitats.region_at(point)==&"sphagnum_bog"
  rooted = rooted and not is_finite(map.water_level_at(point.x,point.y))
  rooted = rooted and absf(foot.y-ground.origin.y)<.030
  rooted = rooted and Bog.basin_radius(point)>.85 and Trails.connector_distance(point)>1.22
  rooted = rooted and stem.get_child(0) is CollisionShape3D
 _check(rooted,"Tamaracks keep the open bog clear and root on four dry shoulders above the pool")

 var crowns := true
 for form in 2:
  var name := Tamarack.SPECIES if form==0 else &"YoungTamarack"
  var stand := margin.get_node_or_null(NodePath(name)) as MultiMeshInstance3D
  if not stand:
   crowns = false
   continue
  var tree := stand.multimesh.mesh
  var extent := tree.get_aabb().size
  var foliage := tree.surface_get_arrays(1)
  var needles: PackedVector3Array = foliage[Mesh.ARRAY_VERTEX]
  var widths: PackedFloat32Array = foliage[Mesh.ARRAY_CUSTOM0]
  var bark := tree.surface_get_material(0) as ShaderMaterial
  crowns = crowns and stand.multimesh.instance_count==2 and needles.size()>2000
  crowns = crowns and widths.size()==needles.size()*3
  crowns = crowns and tree.get_surface_count()==(3 if form==0 else 2)
  crowns = crowns and absf(extent.y-.078-Tamarack.HEIGHTS[form])<.12
  crowns = crowns and maxf(extent.x,extent.z)<extent.y*.73
  crowns = crowns and bark!=null and bark.shader==Tamarack.BARK
 _check(crowns,"Tamaracks have narrow crowns with modeled needles, thin bark scales and mature-tree cones")

func _bog_black_spruces(map: WoodlandWorld) -> void:
 const Bog = WoodlandWorld.WoodlandWetlands.Bog
 const Spruce = Bog.BlackSpruce
 var expansion := map.get_node(^"WoodlandExpansion")
 var margin := expansion.get_node(^"WoodlandWetlands/SphagnumBog/BlackSpruceMargin")
 var stems := margin.find_children("BlackSpruceTrunk_*","StaticBody3D",false,false)
 var records: Array = map.field_guide.fixed_by_species.get("Black spruce",[]).filter(
  func(note: Dictionary) -> bool: return note.height>1.0)
 var rooted := margin.has_node(^"ShallowRoots") and stems.size()==records.size() and stems.size()==6
 for stem: StaticBody3D in stems:
  var foot := stem.position
  var point := Vector2(foot.x,foot.z)
  var center := stem.global_position
  var bed: Transform3D = expansion.terrain_pose(point)
  rooted = rooted and map.wildlife_habitats.region_at(point)==&"sphagnum_bog"
  rooted = rooted and not is_finite(map.water_level_at(center.x,center.z)) and Bog.basin_radius(point)>.73
  rooted = rooted and absf(foot.y-bed.origin.y)<.018 and Trails.cover(point)<=.065
  rooted = rooted and stem.get_child(0) is CollisionShape3D
 _check(rooted,"Black spruce roots on six dry peat shoulders clear of paths and open bog water")

 var crowns := true
 for form in Spruce.HEIGHTS.size():
  var stand := margin.get_node_or_null(NodePath("BlackSpruce_%02d"%form)) as MultiMeshInstance3D
  if not stand:
   crowns = false
   continue
  var tree := stand.multimesh.mesh
  var bark := tree.surface_get_material(0) as ShaderMaterial
  var cards := tree.surface_get_material(1) as ShaderMaterial
  var bounds := tree.get_aabb()
  var crown := stand.get_child(0) as MeshInstance3D
  crowns = crowns and stand.multimesh.instance_count==stand.get_child_count() and crown!=null
  crowns = crowns and tree.get_surface_count()==3 and bounds.size.x<Spruce.HEIGHTS[form]*.66
  crowns = crowns and absf(bounds.end.y-Spruce.HEIGHTS[form])<.24
  crowns = crowns and bark!=null and bark.shader==Spruce.Trees.BARK_SHADER
  crowns = crowns and cards!=null and bool(cards.get_shader_parameter("fade_close_atlas"))
  if crown:
   var needle_surface := crown.mesh.get_surface_count()-1
   var leaves: PackedVector3Array = crown.mesh.surface_get_arrays(needle_surface)[Mesh.ARRAY_VERTEX]
   crowns = crowns and leaves.size()>2000
  if tree.get_surface_count()==3:
   var cones: PackedVector3Array = tree.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
   for tip in cones:
    crowns = crowns and tip.y>Spruce.HEIGHTS[form]*.52
 _check(crowns,"Black spruce has tapered spires, photo bark, individually modeled needles near the camera, and upper-crown cones")

func _bog_shrubs(map: WoodlandWorld) -> void:
 const Bog = WoodlandWorld.WoodlandWetlands.Bog
 const Shrubs = Bog.Shrubs
 var expansion := map.get_node(^"WoodlandExpansion")
 var habitat := expansion.get_node(^"WoodlandWetlands/SphagnumBog")
 for species: StringName in [Shrubs.CRANBERRY,Shrubs.LEATHERLEAF,Shrubs.BOG_LAUREL]:
  var cranberry := species==Shrubs.CRANBERRY
  var laurel := species==Shrubs.BOG_LAUREL
  var common: String = map.FieldGuide.PLANT_NAMES[species]
  var count := 0
  var forms_ok := true
  for variant in 3:
   var label := species if variant==0 else StringName("%s_%d"%[species,variant+1])
   var stand := habitat.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if not stand:
    forms_ok = false
    continue
   count += stand.multimesh.instance_count
   var mesh: Mesh = stand.multimesh.mesh
   var material := mesh.surface_get_material(0) as ShaderMaterial
   var size := mesh.get_aabb().size
   var arrays := mesh.surface_get_arrays(0)
   var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
   var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var has_flowers := false
   var has_fruit := false
   for index in colors.size():
    var c := colors[index]
    if cranberry:
     has_flowers = has_flowers or (c.r>.83 and c.b>.60 and c.r>c.g*1.19)
     has_fruit = has_fruit or uv[index].y<-1.5
    elif laurel:
     has_flowers = has_flowers or is_equal_approx(uv[index].y,Shrubs.LAUREL_CUP_UV)
     has_fruit = has_fruit or is_equal_approx(uv[index].y,Shrubs.LAUREL_CAPSULE_UV)
    else:
     has_flowers = has_flowers or (c.r>.85 and c.g>.81 and c.b>.70)
     has_fruit = has_fruit or is_equal_approx(uv[index].y,-1.25)
   forms_ok = forms_ok and has_flowers==(variant==Shrubs.FLOWERING)
   forms_ok = forms_ok and has_fruit==(variant==Shrubs.FRUITING)
   var material_kind := 1 if cranberry else (3 if laurel else 2)
   forms_ok = forms_ok and int(material.get_shader_parameter("bog_evergreen"))==material_kind
   if cranberry:
    forms_ok = forms_ok and size.y<.095 and size.x>.22
   else:
    forms_ok = forms_ok and size.y>(.22 if laurel else .33) and size.y<(.45 if laurel else .71)
  _check(forms_ok and count>=(12 if cranberry else 6),
   "%s has distinct leafy, flowering, and fruiting forms at the right height (%d plants)" % [common,count])
  var records: Array = map.field_guide.fixed_by_species.get(common,[])
  var rooted := records.size()==count and count>0
  var near_trail := false
  for record: Dictionary in records:
   var foot: Vector3 = record.base
   var point := Vector2(foot.x,foot.z)
   var soil: Transform3D = expansion.terrain_pose(point)
   rooted = rooted and map.wildlife_habitats.region_at(point)==&"sphagnum_bog"
   rooted = rooted and not is_finite(map.water_level_at(point.x,point.y))
   rooted = rooted and absf(foot.y-soil.origin.y)<.011
   if laurel:
    rooted = rooted and soil.origin.y>=.102 and soil.origin.y<=.31 and Bog.mat_cover(point)>=.79
    rooted = rooted and Trails.connector_distance(point)>.68
   elif cranberry:
    rooted = rooted and soil.origin.y<.186
   else:
    rooted = rooted and soil.origin.y>=.147 and Bog.basin_radius(point)>.905
   near_trail = near_trail or point.distance_to(Vector2(18.10,-37.62))<2.20
  var choices: Array[String] = []
  if not records.is_empty():
   var first: Vector3 = records.front().base
   choices = map.field_guide.nearby(first+Vector3.UP*(.034 if cranberry else .22),map.global_position,.10)
  _check(rooted and near_trail and common in choices,
   "%s is discoverable from rooted planting sites in its own part of the bog" % common)

func _four_toed_salamanders(map: WoodlandWorld) -> void:
 var residents := map.bog_salamanders
 var forager: Node3D = residents.forager.node
 var brooder: Node3D = residents.brooder.node
 var clutch := residents.clutch
 var anatomy := true
 for actor: Dictionary in [residents.forager,residents.brooder]:
  var feet: Array[Node3D] = actor.feet
  anatomy = anatomy and feet.size()==4
  for leg in feet:
   anatomy = anatomy and leg.get_child(1).get_child_count()==4
  var tail_mesh: Mesh = actor.tail.get_child(0).mesh
  var points: PackedVector3Array = tail_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var at_ring := 0.0
  var past_ring := 0.0
  for point in points:
   if absf(point.z-.0030)<.0001:
    at_ring = maxf(at_ring,absf(point.x))
   if absf(point.z-.0056)<.0001:
    past_ring = maxf(past_ring,absf(point.x))
  anatomy = anatomy and at_ring>0.0 and at_ring<past_ring*.77
  var material := (actor.body.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
  anatomy = anatomy and int(material.get_shader_parameter("four_toed_skin"))==1
 _check(anatomy,"Both four-toed salamander models have four digits per foot, a constricted tail base, and their own skin markings")

 var age := residents.seconds
 var began := forager.position
 var range_to_bank := INF
 var stretch := 0.0
 var route_ok: bool = forager.get_meta("habitat_id", &"")==residents.HABITAT
 for index in 160:
  residents.seconds = residents.LAP*float(index)/160.0
  residents._process(0.0)
  var point := forager.position
  route_ok = route_ok and not is_finite(map.water_level_at(point.x,point.z))
  route_ok = route_ok and map.wildlife_habitats.region_at(Vector2(point.x,point.z))==residents.HABITAT
  stretch = maxf(stretch,began.distance_to(point))
  range_to_bank = minf(range_to_bank,Vector2(point.x,point.z).distance_to(residents.SHELF))
 _check(route_ok and stretch>.62 and range_to_bank<.58,
  "The four-toed salamander travels between fallen wood and the mossy bank without entering the pool")

 var nesting := clutch!=null and residents.egg_sites.size()==residents.EGGS
 for point in residents.egg_sites:
  var water := map.water_level_at(point.x,point.z)
  var roof := map.ground_hit(point+Vector3.UP*.09,point.y+.002,1)
  nesting = nesting and is_finite(water) and point.y>water+.014 and point.y<water+.032
  nesting = nesting and not roof.is_empty()
 var adult := brooder.position
 var seat := map.ground_hit(adult+Vector3.UP*.006,adult.y-.007,1)
 nesting = nesting and not seat.is_empty() and brooder.get_meta("habitat_id", &"")==residents.HABITAT
 if clutch:
  nesting = nesting and clutch.position.distance_to(adult)<.09
  nesting = nesting and "Four-toed salamander" in map.field_guide.nearby(clutch.position,map.global_position,.06)
 _check(nesting,"A discoverable clutch hangs under a moss overhang above the bog pool, with an adult resting beside it")
 residents.seconds = age
 residents._process(0.0)

func _ebony_jewelwings(map: WoodlandWorld) -> void:
 var residents := map.creek_jewelwings
 var expansion := map.get_node(^"WoodlandExpansion") as WoodlandWorld.WoodlandExpansion
 var sheltered := 0
 for batch: MultiMeshInstance3D in expansion.get_node(^"RiparianPlants").get_children():
  if str(batch.name).ends_with("_Sheltered"):
   sheltered += batch.multimesh.instance_count
 # Rebuild the placement data since the headless renderer cannot read back MultiMesh transforms.
 var placements := expansion.riparian_placements(map.water_level_at)
 var contacts: Array[Vector3] = []
 for batch in Plants.planting_batches(Plants.WATER_WILLOW,placements[Plants.WATER_WILLOW],Plants.material()):
  for pose: Transform3D in batch.poses:
   for leaf: Transform3D in batch.mesh.get_meta("leaf_perches",[]):
    contacts.append((pose*leaf).origin)
 var sexes: Array[StringName] = []
 var landed := residents.adults.size()==2 and sheltered==2
 for adult: Dictionary in residents.adults:
  residents._pose_adult(adult,0.0)
  var insect: Node3D = adult.node
  var point := insect.position
  sexes.append(insect.get_meta("sex"))
  landed = landed and contacts.any(func(contact: Vector3) -> bool: return contact.is_equal_approx(point))
  landed = landed and "Ebony jewelwing" in map.field_guide.nearby(insect.global_position,map.global_position,.045)
  var wings: Array[Node3D] = adult.wings
  landed = landed and wings.size()==4 and absf(wings[0].rotation.z)>1.25 and absf(wings[2].rotation.z)>1.25
 _check(landed and &"male" in sexes and &"female" in sexes,
  "Male and female ebony jewelwings fold four wings over the back on actual water-willow leaves and appear in the guide")

 var route_ok := residents.adults.size()==2
 var previous_time := residents.elapsed
 for adult: Dictionary in residents.adults:
  var insect: Node3D = adult.node
  var leaf: Transform3D = adult.perch
  var excursion := 0.0
  var lift := 0.0
  for index in 81:
   residents.elapsed = residents.PERIOD*float(index)/80.0-float(adult.phase)
   residents._process(0.0)
   var point := insect.global_position
   var surface := map.water_level_at(point.x,point.z)
   route_ok = route_ok and is_finite(surface) and point.y>surface+.017
   route_ok = route_ok and insect.get_meta("habitat_id")==residents.HABITAT
   route_ok = route_ok and map.wildlife_habitats.region_at(Vector2(insect.position.x,insect.position.z))==residents.HABITAT
   excursion = maxf(excursion,insect.position.distance_to(leaf.origin))
   lift = maxf(lift,point.y-surface)
  route_ok = route_ok and excursion>.8 and lift>.34 and lift<1.1
  route_ok = route_ok and insect.position.distance_to(leaf.origin)<.004
 _check(route_ok,"Both jewelwings make short flights over the creek and return to the same leaf above the water")
 residents.elapsed = previous_time
 residents._process(0.0)



func _marsh_blackbirds(map: WoodlandWorld) -> void:
 var blackbirds := map.marsh_blackbirds
 var reeds := map.get_node(^"WoodlandExpansion/WoodlandWetlands") as WoodlandWorld.WoodlandWetlands
 var layout := reeds.planting_layout()
 var placements: Array = layout[&"DenseReedBed"][Plants.CATTAIL]
 var initial_time := blackbirds.elapsed
 blackbirds.elapsed = 0.0
 blackbirds._process(0.0)
 var fitted := blackbirds.residents.size()==2
 var heights := {}
 for resident in blackbirds.residents:
  var bird: Node3D = resident.bird
  var perch: Dictionary = resident.perch
  var plant: MultiMeshInstance3D = perch.plant
  var point := bird.position
  var grips: PackedVector3Array = plant.multimesh.mesh.get_meta("stalk_grips",PackedVector3Array())
  var touches := false
  for pose: Transform3D in placements:
   if pose.origin.is_equal_approx(perch.root):
    for contact in grips:
     touches = touches or (pose*contact).is_equal_approx(perch.grip)
  fitted = fitted and touches and point.is_equal_approx(plant.transform*Vector3(perch.grip))
  fitted = fitted and is_finite(map.water_level_at(point.x,point.z))
  fitted = fitted and bird.get_meta("habitat_id")==blackbirds.HABITAT
  fitted = fitted and "Red-winged blackbird" in map.field_guide.nearby(bird.global_position,map.global_position,.15)
  heights[bird.get_meta("sex")] = point.y
 _check(fitted and heights.get(&"male",0.0)>heights.get(&"female",0.0)+.20,
  "Red-winged blackbirds grip actual cattail stalks over marsh water, with the male above the female")

 var display := fitted and is_instance_valid(blackbirds.voice)
 if display:
  var male: Dictionary = blackbirds.residents[0]
  var female: Dictionary = blackbirds.residents[1]
  var wing: Node3D = male.wings[1]
  var jaw: Node3D = male.jaw
  var plant: Node3D = male.perch.plant
  var rest := wing.rotation.z
  var stem_angle := plant.rotation
  blackbirds.elapsed = blackbirds.SONG_START+.43
  blackbirds._process(0.0)
  display = wing.rotation.z>rest+.55 and jaw.rotation.x<-.13 and not stem_angle.is_equal_approx(plant.rotation)
  display = display and male.bird.position.is_equal_approx(plant.transform*Vector3(male.perch.grip))
  display = display and absf(female.jaw.rotation.x)<.001 and blackbirds.voice.stream.get_length()>1.0
  display = display and blackbirds.voice.bus==map.POND_AMBIENCE_BUS
 _check(display,"The male sways with the cattail and flares his wings and bill during a spatial song")
 blackbirds.elapsed = initial_time
 blackbirds._process(0.0)


func _wetland_plant_details(map: WoodlandWorld) -> void:
 var marsh := map.get_node(^"WoodlandExpansion/WoodlandWetlands/OpenMarsh")
 var floodplain := marsh.get_node(^"FloodplainTrees")
 var barren := floodplain.get_node_or_null(^"BlackWillow") as MultiMeshInstance3D
 var female := floodplain.get_node_or_null(^"BlackWillowFruiting") as MultiMeshInstance3D
 var stands := barren!=null and female!=null
 if stands:
  var leaf_mesh := female.multimesh.mesh
  var blade_uv: PackedVector2Array = leaf_mesh.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV2]
  var blades := 0
  for uv in blade_uv:
   if uv.y>0:
    blades += 1
  var shoots: PackedColorArray = barren.multimesh.mesh.surface_get_arrays(2)[Mesh.ARRAY_COLOR]
  var with_seeds: PackedColorArray = leaf_mesh.surface_get_arrays(2)[Mesh.ARRAY_COLOR]
  var cotton := func(tone: Color) -> bool: return tone.r>.85 and tone.g>.84 and tone.b>.72
  stands = blades>1000 and not Array(shoots).any(cotton) and Array(with_seeds).any(cotton)
  stands = stands and female.multimesh.instance_count==1 and barren.multimesh.instance_count>0
 _check(stands,"Flooded black willows have modeled leaf shoots and selected trees carry cottony seed catkins")

 var iris_growth := true
 for stage in 3:
  var label := String(Plants.IRIS) if stage==0 else "%s_%d"%[Plants.IRIS,stage+1]
  var iris := marsh.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if iris==null:
   iris_growth = false
   continue
  var mesh := iris.multimesh.mesh
  var mat := mesh.surface_get_material(0) as ShaderMaterial
  var arr := mesh.surface_get_arrays(0)
  var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
  var petals := 0
  var veins := 0
  for point in uv:
   petals += int(point.y<=-4.0)
   veins += int(point.y>0.0)
  var seeds := 0
  var green_valves := 0
  var colors: PackedColorArray = arr[Mesh.ARRAY_COLOR]
  var positions: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
  var seed_tone := Color("#74503b")
  var valve_tone := Color("#718147").lightened(.038)
  for index in colors.size():
   if positions[index].y<.50:
    continue
   var tone := colors[index]
   seeds += int(Vector3(tone.r-seed_tone.r,tone.g-seed_tone.g,tone.b-seed_tone.b).length()<.045)
   green_valves += int(Vector3(tone.r-valve_tone.r,tone.g-valve_tone.g,tone.b-valve_tone.b).length()<.018)
  iris_growth = iris_growth and veins>100 and mat.get_shader_parameter("parallel_veins")==true
  iris_growth = iris_growth and (petals>0)==(stage<2) and (seeds>0)==(stage==2)
  iris_growth = iris_growth and (green_valves>0)==(stage>0)
 _check(iris_growth,"Marsh blue flag grows parallel-veined leaves, flowers, green capsules and ripe open seed capsules")


func _ridge_conifer_details(map: WoodlandWorld) -> void:
 var mountain := map.get_node(^"WoodlandExpansion/MixedForest/AdirondackRidgeForest")
 var spruce := mountain.get_node_or_null(^"TrailsideRedSpruce") as MultiMeshInstance3D
 var fir := mountain.get_node_or_null(^"ConeBearingBalsamFir") as MultiMeshInstance3D
 var regrowth := mountain.get_node_or_null(^"SpruceFirRegrowth") as MultiMeshInstance3D
 var needles := spruce!=null and fir!=null and regrowth!=null
 var cone_height := 0.0
 var young_height := 0.0
 if needles:
  var spruce_mesh := spruce.multimesh.mesh
  var fir_mesh := fir.multimesh.mesh
  var spruce_uv: PackedVector2Array = spruce_mesh.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV2]
  var spruce_bases: PackedColorArray = spruce_mesh.surface_get_arrays(2)[Mesh.ARRAY_COLOR]
  var fir_color: PackedColorArray = fir_mesh.surface_get_arrays(1)[Mesh.ARRAY_COLOR]
  var prism_corners := 0
  var pegs := 0
  var pale_bands := 0
  for uv in spruce_uv:
   prism_corners += int(absf(uv.y-.32)<.002)
  var peg_tone := Color("#986042").lightened(.11)
  for tone in spruce_bases:
   pegs += int(absf(tone.r-peg_tone.r)+absf(tone.g-peg_tone.g)+absf(tone.b-peg_tone.b)<.025)
  for tone in fir_color:
   pale_bands += int(tone.g>.75 and tone.b>.67 and tone.r>.67)
  needles = prism_corners>200 and pegs>200 and pale_bands>200

  var crown: PackedVector3Array = fir_mesh.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
  var young: PackedVector3Array = regrowth.multimesh.mesh.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
  for point in crown:
   cone_height = maxf(cone_height,point.y)
  for point in young:
   young_height = maxf(young_height,point.y)
 _check(needles,"Trailside red spruce has modeled needles on pegs and balsam fir has pale bands below its needles")
 _check(fir!=null and fir.multimesh.instance_count in range(1,6) and cone_height>5.5 and young_height<4.5,
  "A few mature balsam firs carry upright cones in the upper crown while the regrowth carries only shoots")


func _ridge_bunchberry(map: WoodlandWorld) -> void:
 var cover := map.get_node(^"WoodlandExpansion/HabitatPlantBeds")
 var planted := true
 var recognizable := true
 for habitat: StringName in [Landforms.RIDGE_MIXED,Landforms.RIDGE_CONIFERS]:
  var group := cover.get_node(NodePath(habitat))
  for variant in 3:
   var label := String(Plants.BUNCHBERRY) if variant==0 else "Bunchberry_%d"%(variant+1)
   var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch==null or batch.multimesh.instance_count==0:
    planted = false
    continue
   var mesh := batch.multimesh.mesh
   var bounds := mesh.get_aabb()
   var arrays := mesh.surface_get_arrays(0)
   var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
   var leaf_vertices := 0
   var fruit_vertices := 0
   var bract_vertices := 0
   var rhizome_vertices := 0
   for index in points.size():
    var tint := colors[index]
    var point := points[index]
    leaf_vertices += int(uv[index].y>.0)
    fruit_vertices += int(absf(uv[index].y+1.42)<.009 and tint.r>.55 and tint.g<.40)
    bract_vertices += int(tint.r>.81 and tint.g>.82 and tint.b>.68 and point.y>.12)
    rhizome_vertices += int(point.y<-.036 and tint.r>.37 and tint.g<.37)
   var foliage := mesh.surface_get_material(0) as ShaderMaterial
   var spread := maxf(bounds.size.x,bounds.size.z)
   recognizable = recognizable and spread>.17 and bounds.end.y<.245
   recognizable = recognizable and leaf_vertices>500 and rhizome_vertices>40
   recognizable = recognizable and foliage.get_shader_parameter("arcuate_vein_pairs")==3
   recognizable = recognizable and (bract_vertices>0)==(variant<2) and (fruit_vertices>0)==(variant==2)
 _check(planted and map.field_guide.has_subject("Bunchberry"),
  "Flowering and fruiting bunchberry colonies are indexed on both forest bands of Adirondack Ridge")
 _check(recognizable,"Bunchberry colonies have rhizomes, curved leaf veins, flower bracts and separate red-fruited growth")


func _pennsylvania_sedge(map: WoodlandWorld) -> void:
 var expansion := map.get_node(^"WoodlandExpansion")
 var ridge := expansion.get_node(^"HabitatPlantBeds/adirondack_ridge")
 var trail := expansion.get_node(^"TrailMargins")
 var trail_stages := 0
 var grounded := true
 var stage_marks := true
 for stage in 3:
  var name := String(Plants.DRY_SEDGE) if stage==0 else "%s_%d"%[Plants.DRY_SEDGE,stage+1]
  var tuft := ridge.get_node_or_null(NodePath(name)) as MultiMeshInstance3D
  var margin := trail.get_node_or_null(NodePath(name)) as MultiMeshInstance3D
  trail_stages += int(margin!=null and margin.multimesh.instance_count>0)
  if tuft==null:
   grounded = false
   stage_marks = false
   continue
  var mesh := tuft.multimesh.mesh
  var skin := mesh.surface_get_material(0) as ShaderMaterial
  var bounds := mesh.get_aabb()
  grounded = grounded and tuft.multimesh.instance_count>0 and bounds.position.y<-.032 and bounds.end.y<.32
  grounded = grounded and skin.get_shader_parameter("parallel_veins")
  var arrays := mesh.surface_get_arrays(0)
  var leaf_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var leaf := 0
  var anthers := 0
  var beaks := 0
  for index in colors.size():
   leaf += int(leaf_uv[index].y>0.0)
   var tint := colors[index]
   anthers += int(tint.is_equal_approx(Color("#ead58e")))
   beaks += int(tint.is_equal_approx(Color("#b4a077")))
  stage_marks = stage_marks and leaf>150 and (anthers>8)==(stage==1) and (beaks>12)==(stage==2)
 _check(grounded and trail_stages==3 and map.field_guide.has_subject("Pennsylvania sedge"),
  "Low Pennsylvania sedge clumps with parallel-veined blades grow beside both routes and appear in the guide")
 _check(stage_marks,"Pennsylvania sedge has separate leafy, flowering and beaked-fruit stages")


func _christmas_fern(map: WoodlandWorld) -> void:
 var cover := map.get_node(^"WoodlandExpansion/HabitatPlantBeds")
 var ridge := cover.get_node(^"adirondack_ridge")
 var hardwood := cover.get_node(^"hardwood_forest")
 var found := map.field_guide.has_subject("Christmas fern")
 var shapes_fit := true
 for variant in 3:
  var label := String(Plants.FERN) if variant==0 else "%s_%d"%[Plants.FERN,variant+1]
  var upland := ridge.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  var lowland := hardwood.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  found = found and upland!=null and lowland!=null and lowland.multimesh.instance_count>0
  if upland==null:
   shapes_fit = false
   continue
  var mesh := upland.multimesh.mesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var arrays := mesh.surface_get_arrays(0)
  var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var texcoords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var scales := 0
  var pale := 0
  var fertile := 0
  var low_fertile := 0
  for index in points.size():
   var tint := colors[index]
   if texcoords[index].y<0:
    scales += int(tint.r>.55 and tint.g>.36 and tint.g<.61 and tint.b<.46)
    pale += int(tint.r>.68 and tint.g>.64 and tint.b>.53)
   if texcoords[index].y>=2.0:
    fertile += 1
    low_fertile += int(points[index].y<.30)
  shapes_fit = shapes_fit and material.get_shader_parameter("christmas_fern")
  shapes_fit = shapes_fit and scales>80 and (pale>50)==(variant==0)
  shapes_fit = shapes_fit and (fertile>200)==(variant==2) and low_fertile==0
 _check(found,"Both woodland bands contain the separate Christmas fern forms with a Field Guide entry")
 _check(shapes_fit,"Christmas fern has scaly stipes, early fiddleheads and sori restricted to tall fern tips")


func _lowbush_blueberry(map: WoodlandWorld) -> void:
 var cover := map.get_node(^"WoodlandExpansion/HabitatPlantBeds")
 var ledge := cover.get_node(NodePath(Landforms.RIDGE_LEDGE))
 var dunes := cover.get_node(^"ontario_dune_woodland")
 var present := map.field_guide.has_subject("Lowbush blueberry")
 var stages := true
 for variant in 3:
  var label := String(Plants.BLUEBERRY) if variant==0 else "%s_%d"%[Plants.BLUEBERRY,variant+1]
  var upland := ledge.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  var shore := dunes.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if upland==null or shore==null:
   present = false
   stages = false
   continue
  present = present and upland.multimesh.instance_count>0 and shore.multimesh.instance_count>0
  var mesh := upland.multimesh.mesh
  var arrays := mesh.surface_get_arrays(0)
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var leaves := 0
  var bells := 0
  var green_fruit := 0
  var blue_fruit := 0
  for tag in tags:
   leaves += int(tag.y>0)
   bells += int(is_equal_approx(tag.y,Plants.BLUEBERRY_BELL_UV))
   if is_equal_approx(tag.y,Plants.BLUEBERRY_FRUIT_UV):
    green_fruit += int(is_zero_approx(tag.x))
    blue_fruit += int(tag.x>.5)
  var bounds := mesh.get_aabb()
  stages = stages and leaves>500 and bounds.end.y<.46
  stages = stages and ((bells>200)==(variant==0) and (green_fruit>200)==(variant==1)
   and (blue_fruit>200)==(variant==2))
 _check(present,"Lowbush blueberry forms are planted on ridge ledges and in dune woods, with a Field Guide entry")
 _check(stages,"Lowbush blueberry stays low and has separate flower, green fruit and waxy blue fruit forms")


func _strawberry_forms(map: WoodlandWorld) -> void:
 var trails := map.get_node(^"WoodlandExpansion/NativeUnderstory")
 var runners_fit := map.field_guide.has_subject("Wild strawberry")
 var stages_fit := true
 for variant in 3:
  var label := String(Plants.STRAWBERRY) if variant==0 else "%s_%d"%[Plants.STRAWBERRY,variant+1]
  var plants := trails.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if plants==null or plants.multimesh.instance_count==0:
   runners_fit = false
   stages_fit = false
   continue
  var arrays := plants.multimesh.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var runners := 0
  var blooms := 0
  var pits := 0
  var achenes := 0
  for index in vertices.size():
   if vertices[index].y<.018 and colors[index].is_equal_approx(Plants.STRAWBERRY_NODE):
    runners += 1
   blooms += int(colors[index].is_equal_approx(Plants.STRAWBERRY_PETAL))
   if not is_equal_approx(tags[index].y,Plants.STRAWBERRY_FRUIT_UV):
    continue
   pits += int(is_equal_approx(tags[index].x,1.0))
   achenes += int(is_equal_approx(tags[index].x,2.0))
  runners_fit = runners_fit and runners>30 and plants.multimesh.mesh.get_aabb().end.y<.20
  stages_fit = stages_fit and (blooms>100)==(variant==1)
  stages_fit = stages_fit and (pits>200)==(variant==2) and (achenes>200)==(variant==2)
 _check(runners_fit,"Trails have low wild strawberry colonies with runner nodes and a Field Guide entry")
 _check(stages_fit,"Wild strawberry has a flowering form and a fruiting form with separate pits and achenes")


func _partridgeberry_forms(map: WoodlandWorld) -> void:
 var trails := map.get_node(^"WoodlandExpansion/NativeUnderstory")
 var runners_fit := map.field_guide.has_subject("Partridgeberry")
 var two_flower_forms := true
 for variant in 3:
  var species := String(Plants.PARTRIDGEBERRY)
  var label := species if variant==0 else "%s_%d"%[species,variant+1]
  var mat := trails.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if mat==null or mat.multimesh.instance_count==0:
   runners_fit = false
   two_flower_forms = false
   continue
  var mesh := mat.multimesh.mesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var arrays := mesh.surface_get_arrays(0)
  var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var roots := 0
  var tall_styles := 0
  var short_styles := 0
  var near_scars := 0
  var far_scars := 0
  for index in tags.size():
   var tag := tags[index]
   if colors[index].is_equal_approx(Plants.PARTRIDGEBERRY_ROOT) and points[index].y<.005:
    roots += 1
   if is_equal_approx(tag.y,Plants.PARTRIDGEBERRY_FLOWER_UV):
    tall_styles += int(tag.x>.5)
    short_styles += int(tag.x<-.5)
   if is_equal_approx(tag.y,Plants.PARTRIDGEBERRY_FRUIT_UV):
    near_scars += int(tag.x>.5)
    far_scars += int(tag.x<-.5)
  runners_fit = runners_fit and material.get_shader_parameter("partridgeberry_leaf")
  runners_fit = runners_fit and roots>70 and mesh.get_aabb().end.y<.068
  two_flower_forms = two_flower_forms and (tall_styles>100)==(variant==1) and (short_styles>100)==(variant==1)
  two_flower_forms = two_flower_forms and (near_scars>18)==(variant==2) and (far_scars>18)==(variant==2)
 _check(runners_fit,"Trail partridgeberry grows as low, glossy mats with roots at the runner nodes")
 _check(two_flower_forms,"Partridgeberry has both flower morphs and two separate calyx scars on the red fruit")


func _mayapple_forms(map: WoodlandWorld) -> void:
 var pond := map.get_node(^"WoodlandVegetation")
 var understory := map.get_node(^"WoodlandExpansion/NativeUnderstory")
 var present := map.field_guide.has_subject("Mayapple")
 var stages_fit := true
 for variant in 3:
  var label := String(Plants.MAYAPPLE) if variant==0 else "%s_%d"%[Plants.MAYAPPLE,variant+1]
  var colony := pond.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  var outside := understory.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if colony==null or outside==null or colony.multimesh.instance_count==0 or outside.multimesh.instance_count==0:
   present = false
   stages_fit = false
   continue
  var arrays := colony.multimesh.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var crowns := {}
  var canopy_floor := INF
  var reproductive_top := 0.0
  var petals := 0
  var fruit := 0
  for index in uv.size():
   var tag := uv[index]
   var height := vertices[index].y
   if tag.y>=0.0:
    canopy_floor = minf(canopy_floor,height)
    if is_zero_approx(tag.y) and is_equal_approx(tag.x,.5):
     crowns[vertices[index]] = true
   var is_petal := is_equal_approx(tag.y,Plants.MAYAPPLE_PETAL_UV)
   var is_fruit := is_equal_approx(tag.y,Plants.MAYAPPLE_FRUIT_UV)
   if is_fruit or is_petal:
    reproductive_top = maxf(reproductive_top,height)
   petals += int(is_petal)
   fruit += int(is_fruit)
  var material := colony.material_override as ShaderMaterial
  present = present and material!=null and material.get_shader_parameter("mayapple_leaf")
  stages_fit = stages_fit and crowns.size()==(1 if variant==0 else 2) and reproductive_top<canopy_floor
  stages_fit = stages_fit and (petals>100)==(variant==1) and (fruit>100)==(variant==2)
 _check(present,"Mayapple has three planted forms by the pond and in the outer woodland, with its leaf material and guide entry")
 _check(stages_fit,"Mayapple has a single sterile umbrella or a pair of leaves above a hanging blossom or fruit")


func _jack_in_the_pulpit_forms(map: WoodlandWorld) -> void:
 var swamp := map.get_node(^"WoodlandExpansion/WoodlandWetlands/MapleSwamp")
 var planted := map.field_guide.has_subject("Jack-in-the-pulpit")
 var shapes_fit := true
 for variant in 3:
  var label := String(Plants.JACK_IN_PULPIT) if variant==0 else "%s_%d"%[Plants.JACK_IN_PULPIT,variant+1]
  var patch := swamp.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if patch==null or patch.multimesh.instance_count==0:
   planted = false
   shapes_fit = false
   continue
  var mesh := patch.multimesh.mesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  planted = planted and material!=null and material.get_shader_parameter("jack_leaf")
  var arrays := mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var coordinates: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var leaflets := {}
  var green_spathe := false
  var striped_spathe := false
  var lowest_berry := INF
  var highest_berry := -INF
  for i in coordinates.size():
   var uv := coordinates[i]
   if is_zero_approx(uv.y) and is_equal_approx(uv.x,.5):
    leaflets[vertices[i]] = true
   elif is_equal_approx(uv.y,Plants.JACK_SPATHE_UV-.08):
    green_spathe = green_spathe or uv.x<=1.0
    striped_spathe = striped_spathe or uv.x>=2.0
   elif is_equal_approx(uv.y,Plants.JACK_FRUIT_UV):
    lowest_berry = minf(lowest_berry,vertices[i].y)
    highest_berry = maxf(highest_berry,vertices[i].y)
  var fruit_height := highest_berry-lowest_berry
  var fruit_fits := fruit_height>=.048 and fruit_height<=.071 if variant==2 else highest_berry==-INF
  shapes_fit = shapes_fit and leaflets.size()==[3,6,0][variant] and fruit_fits
  shapes_fit = shapes_fit and green_spathe==(variant==0) and striped_spathe==(variant==1)
 _check(planted,"Maple Swamp grows all three Jack-in-the-pulpit forms with their own leaf material and a guide entry")
 _check(shapes_fit,"Jack-in-the-pulpit has three leaflets per leaf, a green or striped hood, and a separate scarlet fruiting stage")


func _marsh_marigold_forms(map: WoodlandWorld) -> void:
 var pond := map.get_node(^"WoodlandVegetation")
 var marsh := map.get_node(^"WoodlandExpansion/WoodlandWetlands/OpenMarsh")
 var planted := map.field_guide.has_subject("Marsh marigold")
 var forms_fit := true
 for variant in 3:
  var name := String(Plants.MARIGOLD) if variant==0 else "%s_%d"%[Plants.MARIGOLD,variant+1]
  var colony := pond.get_node_or_null(NodePath(name)) as MultiMeshInstance3D
  var bed := marsh.get_node_or_null(NodePath(name)) as MultiMeshInstance3D
  if colony==null or bed==null or colony.multimesh.instance_count==0 or bed.multimesh.instance_count==0:
   planted = false
   forms_fit = false
   continue
  var pond_material := colony.material_override as ShaderMaterial
  var marsh_material := bed.multimesh.mesh.surface_get_material(0) as ShaderMaterial
  planted = planted and pond_material!=null and pond_material.get_shader_parameter("marigold_leaf")
  planted = planted and marsh_material!=null and marsh_material.get_shader_parameter("marigold_leaf")
  var coordinates: PackedVector2Array = colony.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var bloom := false
  var bud := false
  var closed_pod := false
  var open_pod := false
  var seeds := false
  for uv in coordinates:
   bloom = bloom or is_equal_approx(uv.y,Plants.MARIGOLD_SEPAL_UV)
   bud = bud or is_equal_approx(uv.y,Plants.MARIGOLD_BUD_UV)
   seeds = seeds or is_equal_approx(uv.y,Plants.MARIGOLD_SEED_UV)
   if is_equal_approx(uv.y,Plants.MARIGOLD_POD_UV):
    closed_pod = closed_pod or is_zero_approx(uv.x)
    open_pod = open_pod or is_equal_approx(uv.x,1.0)
  if variant<2:
   forms_fit = forms_fit and bloom and bud and not (closed_pod or open_pod or seeds)
  else:
   forms_fit = forms_fit and closed_pod and open_pod and seeds and not (bloom or bud)
 _check(planted,"Marsh marigold has three planted forms with glossy leaf material at the pond and marsh")
 _check(forms_fit,"Marsh marigold flowers and buds give way to green follicles and split pods with seeds")


func _wild_ginger_forms(map: WoodlandWorld) -> void:
 var pond := map.get_node(^"WoodlandVegetation")
 var understory := map.get_node(^"WoodlandExpansion/NativeUnderstory")
 var planted := map.field_guide.has_subject("Wild ginger")
 var forms_fit := true
 for variant in 3:
  var label := String(Plants.GINGER) if variant==0 else "%s_%d"%[Plants.GINGER,variant+1]
  var leaves := pond.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  var outside := understory.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if leaves==null or outside==null or leaves.multimesh.instance_count==0 or outside.multimesh.instance_count==0:
   planted = false
   forms_fit = false
   continue
  var material := leaves.material_override as ShaderMaterial
  planted = planted and material!=null and material.get_shader_parameter("ginger_leaf")
  var arrays := leaves.multimesh.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var leaf_stalks := {}
  var lowest_leaf := INF
  var highest_reproductive := -INF
  var flower := false
  var green_capsule := false
  var split_capsule := false
  var seed := false
  var elaiosome := false
  for i in tags.size():
   var uv := tags[i]
   var height := vertices[i].y
   if uv.y>=0.0:
    lowest_leaf = minf(lowest_leaf,height)
    if uv.is_equal_approx(Vector2(.5,.41)):
     leaf_stalks[vertices[i]] = true
    continue
   var is_flower := is_equal_approx(uv.y,Plants.GINGER_FLOWER_UV)
   var is_capsule := is_equal_approx(uv.y,Plants.GINGER_CAPSULE_UV)
   var is_seed := is_equal_approx(uv.y,Plants.GINGER_SEED_UV)
   if is_flower or is_capsule or is_seed:
    highest_reproductive = maxf(highest_reproductive,height)
   flower = flower or is_flower
   green_capsule = green_capsule or (is_capsule and is_zero_approx(uv.x))
   split_capsule = split_capsule or (is_capsule and is_equal_approx(uv.x,1.0))
   seed = seed or (is_seed and is_zero_approx(uv.x))
   elaiosome = elaiosome or (is_seed and is_equal_approx(uv.x,1.0))
  forms_fit = forms_fit and leaf_stalks.size()==2 and highest_reproductive<lowest_leaf-.035
  forms_fit = forms_fit and flower==(variant==0) and green_capsule==(variant==1)
  forms_fit = forms_fit and split_capsule==(variant==2) and seed==(variant==2) and elaiosome==(variant==2)
 _check(planted,"Wild ginger has three forms beside the vernal pond and in the outer woodland")
 _check(forms_fit,"Wild ginger carries a single ground-level flower or capsule below paired leaves, with exposed seeds in the ripe capsule")


func _sensitive_fern_forms(map: WoodlandWorld) -> void:
 var pond := map.get_node(^"WoodlandVegetation")
 var swamp := map.get_node(^"WoodlandExpansion/WoodlandWetlands/MapleSwamp")
 var present := map.field_guide.has_subject("Sensitive fern")
 var form_ok := true
 for stage in 3:
  var label := String(Plants.SENSITIVE_FERN) if stage==0 else "%s_%d"%[Plants.SENSITIVE_FERN,stage+1]
  var patch := pond.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  var swamp_patch := swamp.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if patch==null or swamp_patch==null or patch.multimesh.instance_count==0 or swamp_patch.multimesh.instance_count==0:
   present = false
   form_ok = false
   continue
  var shading := patch.material_override as ShaderMaterial
  present = present and shading!=null and shading.get_shader_parameter("sensitive_fern")
  var arrays := patch.multimesh.mesh.surface_get_arrays(0)
  var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var has_fiddleheads := false
  var beaded_stalk := false
  var spore_opening := false
  var wing_spread := false
  var leaf_top := 0.0
  var bead_top := 0.0
  for i in uv.size():
   var tag := uv[i]
   if tag.y>=0.0:
    leaf_top = maxf(leaf_top,points[i].y)
   if tag.y>=Plants.SENSITIVE_WING_UV and not is_equal_approx(tag.x,.5):
    wing_spread = true
   elif is_equal_approx(tag.y,Plants.SENSITIVE_FIDDLE_UV):
    has_fiddleheads = true
   elif is_equal_approx(tag.y,Plants.SENSITIVE_BEAD_UV):
    beaded_stalk = beaded_stalk or is_equal_approx(tag.x,float(stage))
    spore_opening = spore_opening or is_equal_approx(tag.x,.25)
    bead_top = maxf(bead_top,points[i].y)
  form_ok = form_ok and wing_spread and beaded_stalk and has_fiddleheads==(stage==0) and spore_opening==(stage==0)
  form_ok = form_ok and (stage==0 or bead_top<leaf_top)
 _check(present,"All three sensitive fern forms grow by the pond and in Maple Swamp")
 _check(form_ok,"Sensitive fern has winged ordinary fronds, separate bead-bearing stalks, and spring fiddleheads")


func _jewelweed_reproductive_forms(map: WoodlandWorld) -> void:
 var pond := map.get_node(^"WoodlandVegetation")
 var ready := map.field_guide.has_subject("Spotted jewelweed")
 for variant in 3:
  var label := String(Plants.JEWELWEED) if variant==0 else "%s_%d"%[Plants.JEWELWEED,variant+1]
  var plant := pond.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if plant==null or plant.multimesh.instance_count==0:
   ready = false
   continue
  var material := plant.material_override as ShaderMaterial
  var coordinates: PackedVector2Array = plant.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var flower := false
  var nectar_spur := false
  var capsule := false
  var coils := false
  for uv in coordinates:
   flower = flower or (uv.y<=Plants.JEWELWEED_SEPAL_UV and uv.y>=Plants.JEWELWEED_SEPAL_UV-1.001)
   nectar_spur = nectar_spur or is_equal_approx(uv.y,Plants.JEWELWEED_SPUR_UV)
   capsule = capsule or is_equal_approx(uv.y,Plants.JEWELWEED_CAPSULE_UV)
   coils = coils or is_equal_approx(uv.y,Plants.JEWELWEED_VALVE_UV)
  ready = ready and material!=null and material.get_shader_parameter("jewelweed")
  ready = ready and flower==(variant<2) and nectar_spur==flower
  ready = ready and capsule==(variant>0) and coils==(variant==2)
 _check(ready,"Spotted jewelweed grows hooked flowers, intact seed capsules, and coiled discharged pods at the pond")


func _trillium_forms(map: WoodlandWorld) -> void:
 var ready := map.field_guide.has_subject("White trillium")
 for variant in 3:
  var label := String(Plants.TRILLIUM) if variant==0 else "%s_%d"%[Plants.TRILLIUM,variant+1]
  var plant := map.vegetation.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if plant==null or plant.multimesh.instance_count==0:
   ready = false
   continue
  var material := plant.material_override as ShaderMaterial
  var arrays := plant.multimesh.mesh.surface_get_arrays(0)
  var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var coordinates: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
  var bracts := {}
  var sepals := {}
  var petals := {}
  var fruit := false
  var pink := false
  for i in coordinates.size():
   var uv := coordinates[i]
   if uv.is_equal_approx(Vector2(.5,1.0)):
    bracts[points[i]] = true
   elif uv.is_equal_approx(Vector2(.5,Plants.TRILLIUM_SEPAL_UV+1.0)):
    sepals[points[i]] = true
   elif uv.is_equal_approx(Vector2(.5,Plants.TRILLIUM_PETAL_UV-.10)):
    petals[points[i]] = true
    pink = pink or colors[i].r-colors[i].g>.14
   fruit = fruit or is_equal_approx(uv.y,Plants.TRILLIUM_FRUIT_UV)
  ready = ready and material!=null and material.get_shader_parameter("trillium_leaf")
  ready = ready and bracts.size()==3 and sepals.size()==3
  ready = ready and petals.size()==(3 if variant<2 else 0) and pink==(variant==1) and fruit==(variant==2)
 _check(ready,"White trillium grows three bracts and sepals with fresh white flowers, aging pink flowers, or pale fruit")


func _run() -> void:
 if not "--test-session" in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 _site_medium()
 game = load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 _habitat_population(game.woodland)
 _spotted_joe_pye(game.woodland)
 _buttonbush(game.woodland)
 _wild_bergamot(game.woodland)
 _boneset(game.woodland)
 _prairie_dropseed(game.woodland)
 _smooth_blue_aster(game.woodland)
 _red_trillium(game.woodland)
 _cinnamon_fern(game.woodland)
 _river_gorge(game.woodland)
 await physics_frame
 await physics_frame
 _gorge_harebells(game.woodland)
 _habitat_trails(game.woodland)
 _regional_roster(game.woodland)
 _habitat_encounters(game.woodland)
 _marl_fen(game.woodland)
 _marl_ramshorn_shells(game.woodland)
 _marl_twig_rush(game.woodland)
 _marl_spikerush(game.woodland)
 _marl_variegated_horsetail(game.woodland)
 _marl_grass_pink(game.woodland)
 _cedar_goldthread(game.woodland)
 _cedar_dwarf_raspberry(game.woodland)
 _cedar_pool_detail(game.woodland)
 _cedar_windfalls(game.woodland)
 _cedar_swamp_litter(game.woodland)
 _fen_seep(game.woodland)
 _fen_riffles(game.woodland)
 _fen_carbonate(game.woodland)
 _fen_stonewort(game.woodland)
 _fen_starry_moss(game.woodland)
 _wetland_hillside(game.woodland)
 _wetland_scenery(game.woodland)
 _bog_nurse_log(game.woodland)
 _swamp_snags(game.woodland)
 _swamp_fungi(game.woodland)
 _swamp_fern_moss(game.woodland)
 _wetland_boardwalk(game.woodland)
 _wetland_water_detail(game.woodland)
 _fen_flowers(game.woodland)
 _fen_cinquefoil(game.woodland)
 _cedar_orchids(game.woodland)
 _fen_checkerspots(game.woodland)
 _cedar_waterthrush(game.woodland)
 _bog_pitchers(game.woodland)
 _bog_bladderwort(game.woodland)
 _bog_cottongrass(game.woodland)
 _bog_sundews(game.woodland)
 _bog_moss(game.woodland)
 _bog_shrubs(game.woodland)
 _bog_clubmoss(game.woodland)
 _bog_tamaracks(game.woodland)
 _bog_black_spruces(game.woodland)
 _four_toed_salamanders(game.woodland)
 _ebony_jewelwings(game.woodland)
 _marsh_blackbirds(game.woodland)
 _wetland_plant_details(game.woodland)
 _ridge_conifer_details(game.woodland)
 _ridge_bunchberry(game.woodland)
 _sandwort_forms(game.woodland)
 _cinquefoil_forms(game.woodland)
 _pennsylvania_sedge(game.woodland)
 _christmas_fern(game.woodland)
 _lowbush_blueberry(game.woodland)
 _strawberry_forms(game.woodland)
 _partridgeberry_forms(game.woodland)
 _mayapple_forms(game.woodland)
 _jack_in_the_pulpit_forms(game.woodland)
 _marsh_marigold_forms(game.woodland)
 _wild_ginger_forms(game.woodland)
 _sensitive_fern_forms(game.woodland)
 _jewelweed_reproductive_forms(game.woodland)
 _trillium_forms(game.woodland)
 _scavenger(game.woodland)
 _woodland()
 _bay_perch_cover(game.woodland)
 print("WOODLAND_HABITAT_SMOKE " + JSON.stringify({"checks":checks,"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
