extends SceneTree

const Rodent := preload("res://scripts/woodland_rodent.gd")
const TravelChecks := preload("res://scripts/travel_smoke.gd")
var checks := TravelChecks.new()


func _initialize() -> void:
 _run.call_deferred()


func _skin(animal: Node3D, path: String) -> void:
 var rig: Rodent = animal.get_meta("rodent")
 var coat := rig.skeleton.get_node("Coat") as MeshInstance3D
 var material := coat.mesh.surface_get_material(0) as StandardMaterial3D
 checks.check(rig.skeleton.get_parent().scene_file_path==path and coat.skin.get_bind_count()==11
  and coat.get_node(coat.skeleton)==rig.skeleton and material.albedo_texture and material.normal_texture,
  "%s has its own fitted GLB, textured fur and all 11 skin joints" % animal.name)
 checks.check(animal.find_children("*","MeshInstance3D",true,false).size()==1,
  "%s draws one skinned surface without the procedural body underneath" % animal.name)
 checks.check(rig.voice.bus==&"Pond Ambience" and rig.voice.stream.get_length()>.08 and rig.voice.max_distance<=6.,
  "%s has a short positional cue on the pond bus" % animal.name)


# Skin the vertices from the imported mesh independently of the rig's toe
# landmarks. A low ankle alone is no guarantee that the toes touch the floor.
func _footing(rig: Rodent) -> void:
 var skel := rig.skeleton
 var mesh: Mesh = skel.get_node("Coat").mesh
 var arrays := mesh.surface_get_arrays(0)
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
 var candidates := PackedInt32Array()
 var indices := {}
 for i in rig.feet.size():
  indices[rig.feet[i].bone] = i
 for v in points.size():
  if indices.has(bones[v*4]):
   candidates.append(v)
 var surface := rig.bank_surface
 rig.bank_surface = Callable()
 rig.cycle_distance = .12 if rig.chip else .28
 rig.turn = 0.
 var deepest := 0.
 var worst := 0.
 var clearance := [0.,0.,0.,0.]
 for sample in 32:
  var cycle := sample/32.
  rig.pose(1.,cycle,1.,0.,0.)
  var skin: Array[Transform3D] = []
  for b in skel.get_bone_count():
   skin.append(skel.get_bone_global_pose(b)*skel.get_bone_global_rest(b).affine_inverse())
  var floor_y := [INF,INF,INF,INF]
  for v in candidates:
   var paw: int = indices[bones[4*v]]
   var y := 0.
   for j in range(4*v,4*v+4):
    y += weights[j]*(skin[bones[j]]*points[v]).y
   floor_y[paw] = minf(floor_y[paw],y)
  for i in 4:
   var offset := cycle-(.56 if i%2==0 else 0.)+(-.014 if i<2 else .014)
   if absf(wrapf(offset,-.5,.5))<(.16 if rig.chip else .11):
    worst = maxf(worst,absf(floor_y[i]))
   deepest = minf(deepest,floor_y[i])
   clearance[i] = maxf(clearance[i],floor_y[i])
 rig.bank_surface = surface
 checks.check(deepest>-.001 and worst<.001 and clearance.min()>.012,
  "%s lifts all four paws and lands within 1 mm of the ground" % rig.actor.name)


func _squirrel(pond: Node3D) -> void:
 var squirrel: Node3D = pond.squirrel
 _skin(squirrel,Rodent.SQUIRREL)
 var rig: Rodent = squirrel.get_meta("rodent")
 var acorn := pond.get_node("ShoreAcorn") as Node3D
 pond.time = 3.69
 pond._update_squirrel()
 var stop := squirrel.global_position
 pond.time += .19
 pond._update_squirrel()
 var nose := rig.head.to_global(Vector3(0,-.011,-.089))
 checks.check(acorn.visible and rig.head.position.y<.11 and nose.distance_to(acorn.global_position)<.06
  and stop.distance_to(squirrel.global_position)<.001,
  "The squirrel reaches the shore acorn with its snout while stopped")
 var low := rig.head.position.y
 var toe_error := 0.
 var gnaws := false
 var filling := 0.
 for i in 32:
  pond.time = 4.27+i*.02
  pond._update_squirrel()
  gnaws = gnaws or rig.chewing
  filling = maxf(filling,rig.skeleton.get_bone_pose_scale(rig.nut.bone).x)
  for foot in [1,3]:
   var paw := rig.feet[foot]
   var toe: Vector3 = squirrel.transform*(paw.transform*(Rodent.GRAY_TOES[foot]-rig.rest[paw]))
   var surface: Transform3D = pond.wildlife_habitats.terrain_at.call(Vector2(toe.x,toe.z))
   toe_error = maxf(toe_error,absf(toe.y-surface.origin.y))
 checks.check(toe_error<.001,"The squirrel keeps its hind toes on the sloping bank throughout its meal")
 checks.check(not acorn.visible and filling>.99
  and rig.head.position.y>low+.10 and gnaws,"The squirrel sits and gnaws one acorn")
 pond.time = 4.53
 pond._update_squirrel()
 checks.check(rig.nut.position.distance_to((rig.feet[0].position+rig.feet[2].position)*.5)<.012,
  "The lifted acorn stays between the two front paws")
 pond.time = .63
 pond._update_squirrel()
 var foot := rig.feet[0].transform
 var tail := rig.brush.transform
 pond.time += .18
 pond._update_squirrel()
 checks.check(absf(rig.feet[0].rotation.x-foot.basis.get_euler().x)>.05
  and tail.origin.distance_to(rig.brush.position)>.004 and acorn.visible
  and rig.skeleton.get_bone_pose_scale(rig.nut.bone).x<.001,
  "The squirrel bounds with moving feet and brush while an acorn awaits its next visit")


func _bank_loop(pond: Node3D) -> void:
 var squirrel: Node3D = pond.squirrel
 var rig: Rodent = squirrel.get_meta("rodent")
 var prop := rig.shore_nut
 var coat := rig.skeleton.get_node("Coat") as MeshInstance3D
 checks.check(prop.mesh.surface_get_material(0)==coat.mesh.surface_get_material(0)
  and prop.get_aabb().size.length()>.05,"The shore acorn uses the fitted model and coat texture")
 var last_pos := prop.global_position
 var pickups := 0
 var diminishing := false
 var eaten := false
 var peak_jump := 0.
 var grip_error := 0.
 var peak_turn := 0.
 var turning := 0.
 var bank := true
 var one_acorn := true
 # Follow both ends of the bank and cross the clock wrap at 60 Hz.
 for frame in 910:
  var previous := squirrel.rotation.y
  pond.time = frame/60.
  pond._update_squirrel()
  var portion := rig.skeleton.get_bone_pose_scale(rig.nut.bone).x
  var held := portion>.001
  if held and bank:pickups += 1
  bank = prop.get_parent().visible
  one_acorn = one_acorn and not (bank and held)
  diminishing = diminishing or (held and portion<.75 and rig.chewing)
  eaten = eaten or (not bank and not held and frame>300 and frame<720)
  if held or bank:
   var point := prop.global_position if bank else rig.nut.global_position
   if last_pos.is_finite():peak_jump = maxf(peak_jump,last_pos.distance_to(point))
   last_pos = point
  else:
   last_pos = Vector3.INF
  if held:
   var hands := (rig.feet[0].position+rig.feet[2].position)*.5
   grip_error = maxf(grip_error,rig.nut.position.distance_to(hands))
  if frame>0:
   var change := absf(angle_difference(previous,squirrel.rotation.y))
   turning += change
   peak_turn = maxf(peak_turn,change)
 checks.check(pickups==1 and one_acorn and peak_jump<.021 and grip_error<.011,
  "Both paws lift the only acorn without a jump or a midair release")
 checks.check(diminishing and eaten and bank,
  "Bites reduce the acorn, the bank remains empty after the meal and a new nut appears on the next lap")
 checks.check(turning>TAU and peak_turn<.25,"The squirrel rounds both reversals without snapping around")


func _chipmunks(land: Node3D) -> void:
 for resident in land.chipmunks:
  _skin(resident.node,Rodent.CHIPMUNK)
 var a: Rodent = land.chipmunks[0].rodent
 var b: Rodent = land.chipmunks[1].rodent
 checks.check(a.skeleton!=b.skeleton and a.skeleton.get_node("Coat").mesh==b.skeleton.get_node("Coat").mesh,
  "Chipmunks share texture and geometry resources while posing independently")
 var gap := 0.
 for step in 61:
  var sit := .24+.76*step/60.
  a.pose(3.,.0,0.,sit,.0)
  var grip := (a.feet[0].position+a.feet[2].position)*.5
  gap = maxf(gap,a.nut.position.distance_to(grip))
 checks.check(gap<.005,"The chipmunk keeps both palms together around the food on the way to its cheek")
 land.seconds = 3.7
 land._dash_chipmunks(0.)
 checks.check(a.nut.position.y>.095 and a.skeleton.get_bone_pose_scale(a.nut.bone).x>.99
  and b.feet[0].position.y<.06 and b.skeleton.get_bone_pose_scale(b.nut.bone).x<.001,
  "One chipmunk feeds upright while the other is moving")
 var start := a.head.position
 land.frog_positions = PackedVector3Array([land.chipmunks[0].node.global_position+Vector3.RIGHT*.32])
 land._dash_chipmunks(.04)
 var chirp := a.next_sound
 var palms := (a.feet[0].position+a.feet[2].position)*.5
 checks.check(palms.distance_to(a.nut.position)<.009 and a.nut.position.distance_to(a.head.position)<.067,
  "The chipmunk brings the food to its cheek before releasing its grip")
 checks.check(a.head.position.y<start.y and a.head.position.y>.068 and chirp>land.seconds,
  "An approaching frog interrupts the meal with a chirp and a smooth descent")
 land.seconds += .17
 land._dash_chipmunks(.17)
 checks.check(a.skeleton.get_bone_pose_scale(a.nut.bone).x<.001 and a.next_sound==chirp,
  "The escaping chipmunk frees both forepaws without repeating the alarm")
 var peak_turn := 0.
 var fastest := a.cycle_distance
 var sheltered := false
 var first := a.step_cycle
 var quiet := true
 for frame in 168:
  if frame==74:
   land.frog_positions.clear()
  var previous := a.heading
  land.seconds += 1./60.
  land._dash_chipmunks(1./60.)
  peak_turn = maxf(peak_turn,absf(angle_difference(previous,a.heading)))
  fastest = maxf(fastest,a.cycle_distance)
  if frame==38:
   first = a.step_cycle
  if frame>38 and frame<64:
   sheltered = land.chipmunks[0].cover_clock>land.BOLT
   quiet = quiet and is_equal_approx(first,a.step_cycle)
 checks.check(sheltered and quiet and fastest>.22 and a.cycle_distance<=.121,
  "The escape lengthens each bound, pauses in the brush and resumes short patrol steps")
 checks.check(peak_turn<.34 and land.chipmunks[0].cover_clock<0.,
  "The chipmunk turns back out of shelter without a one-frame reversal")
 _chipmunk_pouch(land,a,b)


func _chipmunk_pouch(land: Node3D, a: Rodent, b: Rodent) -> void:
 checks.check(a.pouch!=null and b.pouch!=null and a.pouch.mesh.mesh.get_blend_shape_count()==2,
  "The original chipmunk head has independent cheek-pouch shapes")
 if not a.pouch or not b.pouch:return
 var other_carry := b.pouch.carry
 land.seconds = 3.74
 var lifted := false
 var sounded := false
 for tick in 67:
  land.seconds += 1./60.
  land._dash_chipmunks(1./60.)
  if a.pouch.previous_age>.69 and a.pouch.previous_age<.735:
   lifted = lifted or a.nut.position.distance_to(a.head.transform*Vector3(-.019,-.023,-.030))<.009
  sounded = sounded or a.pouch.voice.playing
 var wave := a.pouch.voice.stream as AudioStreamWAV
 checks.check(lifted and sounded and wave.data.count(0)<wave.data.size()
  and a.skeleton.get_bone_pose_scale(a.nut.bone).x<.005 and a.pouch.fullness.x>.82
  and a.pouch.fullness.y<.05,
  "The feeding resident tucks the seed with a quiet contact and fills only one cheek")
 checks.check(b.pouch.carry.x<=other_carry.x and b.pouch.carry.y<=other_carry.y
  and is_equal_approx(b.pouch.mesh.get_blend_shape_value(0),b.pouch.fullness.x)
  and is_equal_approx(b.pouch.mesh.get_blend_shape_value(1),b.pouch.fullness.y),
  "One chipmunk loading a seed does not fill another chipmunk's cheeks")
 land.frog_positions = PackedVector3Array([land.chipmunks[0].node.global_position+Vector3.RIGHT*.28])
 for tick in 22:
  land.seconds += 1./60.
  land._dash_chipmunks(1./60.)
 checks.check(a.pouch.fullness.x>.82 and land.chipmunks[0].cover_clock>0.
  and a.feet[0].position.y<.12,"The resident carries the seed into cover with its paws free")
 for tick in 103:
  land.seconds += 1./60.
  land._dash_chipmunks(1./60.)
 checks.check(a.pouch.fullness.is_zero_approx(),"The resident empties its pouch after reaching its existing shelter")
 land.frog_positions.clear()


func _grazer_skins(edge: Node3D) -> void:
 const Grazer := preload("res://scripts/woodland_grazer.gd")
 var residents: Array = edge.deer+edge.rabbits
 for index in residents.size():
  var actor: Dictionary = residents[index]
  var scene := Grazer.DOE if index==0 else Grazer.BUCK if index==1 else Grazer.COTTONTAIL
  var coat: MeshInstance3D = actor.coat
  var skeleton: Skeleton3D = actor.skeleton
  var material := coat.mesh.surface_get_material(0) as StandardMaterial3D
  var count := 24 if index<2 else 29
  checks.check(skeleton.get_parent().scene_file_path==scene.resource_path
   and coat.skin.get_bind_count()==count and coat.get_node(coat.skeleton)==skeleton
   and material.albedo_texture!=null and coat.mesh.get_surface_count()==(1 if index<2 else 2)
   and actor.node.find_children("*","MeshInstance3D",true,false).size()==1,
   "%s uses the fitted %s mesh, coat and %d joints"%[actor.node.name,scene.resource_path.get_file(),count])
 checks.check(edge.rabbits[0].coat.mesh==edge.rabbits[1].coat.mesh
  and edge.rabbits[0].skeleton!=edge.rabbits[1].skeleton,
  "Cottontails share the coat mesh and pose independently")


func _deer_footing(edge: Node3D) -> void:
 edge.frog_positions = PackedVector3Array()
 for actor in edge.deer:
  actor.watch_until = -INF
  actor.alert = 0.
  actor.clock = .56
  for leg in actor.legs:
   leg.previous = Vector3.INF
   leg.still = 0
   leg.high = 0.
   leg.low = INF
 for frame in 126:
  edge._walk_deer(1./30.)
  for actor in edge.deer:
   for leg in actor.legs:
    var hoof: Vector3 = edge.to_local(leg.hoof.global_position)
    var floor_pose: Transform3D = edge.terrain_at.call(Vector2(hoof.x,hoof.z))
    var clearance := hoof.y-floor_pose.origin.y-.032
    leg.low = minf(leg.low,clearance)
    leg.high = maxf(leg.high,clearance)
    if absf(clearance)<.002 and hoof.distance_to(leg.previous)<.001:leg.still += 1
    leg.previous = hoof
 for actor in edge.deer:
  var planted: bool = actor.legs.all(func(leg):return leg.still>45 and leg.high>.08 and leg.low>-.002)
  checks.check(planted,"%s plants each hoof between swings without sliding on the trail"%actor.node.name)


func _grazing(edge: Node3D) -> void:
 edge.frog_positions = PackedVector3Array()
 for deer: bool in [true,false]:
  var animals: Array = edge.deer if deer else edge.rabbits
  var count := 5 if deer else 12
  var period := 10.6 if deer else 2.54
  var start := 5.45 if deer else 1.18
  var grazed := 0
  var gap := 0.
  var regrown := true
  var species := "Deer" if deer else "Cottontails"
  for actor in animals:
   actor.watch_until = -INF
   actor.alert = 0.
   for patch in actor.greens:patch.scale.y = 1.
  for stop in count:
   for actor in animals:
    actor.clock = stop*period+start
    actor.bites = 0
    actor.sampled = 0
   for frame in (154 if deer else 56):
    if deer:edge._walk_deer(1./60.)
    else:edge._hop_rabbits(1./60.)
    for actor in animals:
     if actor.bites==actor.sampled:continue
     actor.sampled = actor.bites
     var plant: Node3D = actor.greens[(stop+1)%count]
     var nose: Vector3 = actor.head.to_global(actor.muzzle)
     var tip := plant.to_global(Vector3.UP*(.183 if deer else .065))
     gap = maxf(gap,nose.distance_to(tip))
   for actor in animals:
    var patch: Node3D = actor.greens[(stop+1)%count]
    if actor.bites>=3 and patch.scale.y<.70:grazed += 1
    edge._graze(actor,stop+2,0.,0.,3.)
    regrown = regrown and is_equal_approx(patch.scale.y,1.)
  checks.check(grazed==animals.size()*count and grazed>0 and regrown,
   "%s take repeated bites and leave regrowing plants at all %d stops"%[species,grazed])
  checks.check(gap<(.055 if deer else .035),
   "%s reach the foliage on sloping ground (maximum gap %.3f m)"%[species,gap])
  for actor in animals:
   actor.clock = start+.45
   actor.bites = 0
   actor.alert = 1.
   actor.watch_until = edge.seconds+1.
  for frame in 32:
   if deer:edge._walk_deer(1./60.)
   else:edge._hop_rabbits(1./60.)
  checks.check(animals.all(func(a):return a.bites==0),species+" stop eating while watching a visitor")


func _run() -> void:
 if not "--test-session" in OS.get_cmdline_user_args():
  quit(2)
  return
 var game := (load("res://main.tscn") as PackedScene).instantiate()
 root.add_child(game)
 root.add_child(checks)
 await process_frame
 var pond: Node3D = game.woodland.wildlife
 var land: Node3D = game.woodland.land_fauna
 var loaded: bool = pond.squirrel.has_meta("rodent") and land.chipmunks.size()>=2
 for resident in land.chipmunks:
  loaded = loaded and resident.has("rodent")
 checks.check(loaded,"Every bank squirrel and chipmunk uses the bundled model")
 if loaded:
  _footing(pond.squirrel.get_meta("rodent"))
  _footing(land.chipmunks[0].rodent)
  _squirrel(pond)
  _bank_loop(pond)
  checks.check_land_reactions(game,land)
  _chipmunks(land)
 _grazer_skins(game.woodland.edge_fauna)
 checks.check_western_ny_wildlife(game,game.woodland.edge_fauna)
 _deer_footing(game.woodland.edge_fauna)
 _grazing(game.woodland.edge_fauna)
 print("WOODLAND_RODENTS ",checks.checks.size()," checks, failures ",checks.failures)
 await game.shutdown(0 if checks.failures.is_empty() else 1)
