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
 checks.check(acorn.visible and nose.distance_to(acorn.global_position)<.06 and stop.distance_to(squirrel.global_position)<.001,
  "The squirrel reaches the shore acorn with its snout while stopped")
 var low := rig.head.position.y
 var gnaws := false
 for i in 24:
  pond.time = 4.43+i*.02
  pond._update_squirrel()
  gnaws = gnaws or rig.chewing
 checks.check(not acorn.visible and rig.skeleton.get_bone_pose_scale(rig.nut.bone).x>.99
  and rig.head.position.y>low+.10 and gnaws,"The squirrel sits and gnaws one acorn")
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
  "The squirrel bounds with moving feet and brush and leaves the shore acorn behind")


func _chipmunks(land: Node3D) -> void:
 for resident in land.chipmunks:
  _skin(resident.node,Rodent.CHIPMUNK)
 var a: Rodent = land.chipmunks[0].rodent
 var b: Rodent = land.chipmunks[1].rodent
 checks.check(a.skeleton!=b.skeleton and a.skeleton.get_node("Coat").mesh==b.skeleton.get_node("Coat").mesh,
  "Chipmunks share texture and geometry resources while posing independently")
 land.seconds = 3.7
 land._dash_chipmunks(0.)
 checks.check(a.nut.position.y>.095 and a.skeleton.get_bone_pose_scale(a.nut.bone).x>.99
  and b.feet[0].position.y<.06 and b.skeleton.get_bone_pose_scale(b.nut.bone).x<.001,
  "One chipmunk feeds upright while the other is moving")
 var start := a.head.position
 land.frog_positions = PackedVector3Array([land.chipmunks[0].node.global_position+Vector3.RIGHT*.32])
 land._dash_chipmunks(.04)
 var chirp := a.next_sound
 checks.check(a.head.position.y<start.y and a.head.position.y>.068 and chirp>land.seconds,
  "An approaching frog interrupts the meal with a chirp and a smooth descent")
 land.seconds += .17
 land._dash_chipmunks(.17)
 checks.check(a.skeleton.get_bone_pose_scale(a.nut.bone).x<.001 and a.next_sound==chirp,
  "The escaping chipmunk frees both forepaws without repeating the alarm")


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
  _squirrel(pond)
  checks.check_land_reactions(game,land)
  _chipmunks(land)
 print("WOODLAND_RODENTS ",checks.checks.size()," checks, failures ",checks.failures)
 await game.shutdown(0 if checks.failures.is_empty() else 1)
