extends SceneTree
## Run after importing the local model pack. --require-models asserts all 82 types.
const Wildlife = preload("res://scripts/playable_wildlife.gd")
const Controls = preload("res://scripts/controls.gd")
const CallPlayback := preload("res://scripts/call_playback_smoke.gd")
var game: Node3D
var failures := PackedStringArray()
var controls := Controls.new()
var checked := 0

func _initialize() -> void:
 run.call_deferred()

func expect(ok: bool, label: String) -> void:
 if not ok:
  failures.append(label)
  print("FAIL ",label)

func action(pilot: FrogPilot, key: Key, button: JoyButton) -> void:
 var keyboard := InputEventKey.new()
 keyboard.pressed = true
 keyboard.physical_keycode = key
 controls._input(keyboard)
 var keys := controls.drain()
 var joy := InputEventJoypadButton.new()
 joy.device = controls.device
 joy.pressed = true
 joy.button_index = button
 controls._input(joy)
 var buttons := controls.drain()
 expect(keys==buttons and buttons.size()==1,"Keyboard and pad map to the same action")
 pilot.action_timer = 0.
 pilot.action_name = ""
 if not buttons.is_empty():pilot.request_action(buttons[0])

func snapshot(avatar: Wildlife) -> Array:
 var result := [avatar.animal.transform]
 if avatar.rodent:
  var rig := avatar.rodent.rig
  result.append_array([rig.head.transform,rig.tail.transform,rig.feet[0].transform,rig.brush.transform])
 if avatar.rig.has("model"):
  var coat := avatar.rig.model.material_override as ShaderMaterial
  for param in ["amount","call_lift","forage_bend","goose_warning","web_foot_near","web_foot_far","player_head","player_tail","stridulation","aphid_kick"]:
   result.append(coat.get_shader_parameter(param))
 if avatar.imported and avatar.imported.beetle:
  var beetle := avatar.imported.beetle
  result.append_array([beetle.cover_open,beetle.stroke,beetle.extension,beetle.defense])
 if avatar.imported and avatar.imported.insect:
  var wing_coat := avatar.imported.insect.coat
  for parameter in ["insect_left","insect_right","insect_limbs","insect_step","luna_tail_motion"]:
   result.append(wing_coat.get_shader_parameter(parameter))
  if avatar.imported.insect.grooming:
   result.append(avatar.imported.insect.grooming.tips.duplicate())
 if avatar.imported and avatar.imported.plant_feeder:
  var feeder := avatar.imported.plant_feeder
  result.append_array([feeder.posture,feeder.stylet_depth,feeder.probe])
 if avatar.imported and avatar.imported.arthropod:
  var gait := avatar.imported.arthropod
  for parameter in [&"arthropod_action",&"arthropod_reach",&"arthropod_lift"]:
   result.append(gait.coat.get_shader_parameter(parameter))
  if gait.spring!=Vector3.ZERO:
   result.append(gait.coat.get_shader_parameter(&"orthoptera_spring"))
   result.append(gait.coat.get_shader_parameter(&"orthoptera_wings"))
  if avatar.imported.mantis:
   result.append(avatar.imported.mantis.groom)
 if avatar.imported and avatar.imported.diamondback:
  var snake := avatar.imported.diamondback
  result.append_array([snake.state,snake.action,snake.visible_shake])
 if avatar.imported and avatar.imported.soil:
  var soil := avatar.imported.soil
  result.append_array([soil.state,soil.graze,soil.feelers,soil.retract])
 if avatar.imported and avatar.imported.fish:
  result.append(avatar.imported.fish.centerline.duplicate())
  result.append(avatar.imported.fish.fin_angles)
  result.append(avatar.imported.fish.coat.get_shader_parameter("fish_gape"))
  if avatar.imported.fish.source==Wildlife.Catalog.Fish.Swim.Catfish.SOURCE:
   result.append(avatar.imported.fish.coat.get_shader_parameter(&"pectoral_sweep"))
  if avatar.imported.fish.source==Wildlife.Catalog.Fish.Swim.BASS:
   result.append(avatar.imported.fish.coat.get_shader_parameter("bass_suction"))
  if avatar.imported.fish.sift:result.append(avatar.imported.fish.sift.pose)
 if avatar.imported and avatar.imported.mustelid:
  var driver := avatar.imported.mustelid
  result.append_array([driver.reach,driver.lift,driver.trunk,driver.tail,driver.roll_pose])
  if driver.bank_probe:result.append(driver.bank_probe.head)
 if avatar.imported and avatar.imported.canid and avatar.imported.canid.fox:
  var fox := avatar.imported.canid.fox
  result.append_array([fox.attention,fox.leap])
 if avatar.imported and avatar.imported.feline:
  var stance := avatar.imported.feline
  result.append_array([stance.reach,stance.lift,stance.trunk])
  if stance.lynx:result.append_array([stance.ear_swivel,stance.listening,stance.calling])
 if avatar.imported and avatar.imported.cervid:
  var hoof := avatar.imported.cervid
  result.append_array([hoof.reach,hoof.lift,hoof.head,hoof.bugle])
 if avatar.imported and avatar.imported.squirrel:
  var squirrel := avatar.imported.squirrel
  result.append_array([squirrel.walking,squirrel.reach,squirrel.lift,squirrel.tail,squirrel.eyes])
 if avatar.imported and avatar.imported.mouse:
  var mouse := avatar.imported.mouse
  result.append_array([mouse.upright,mouse.grip,mouse.tilt,mouse.reach,mouse.lift,mouse.tail])
 if avatar.imported and avatar.imported.forager:
  var paws := avatar.imported.forager
  result.append_array([paws.reach,paws.lift,paws.tail,paws.head,paws.sit,paws.quill_power,paws.bear_pose])
  if paws.bear_stand:result.append(paws.bear_stand.posture)
 if avatar.imported and avatar.imported.falcon:
  var falcon := avatar.imported.falcon
  result.append_array([falcon.pose,falcon.body,falcon.foot,falcon.morsel.visible])
 if avatar.imported and avatar.imported.owl:
  var owl := avatar.imported.owl
  result.append_array([owl.head,owl.torso,owl.talons.duplicate(),owl.tufts])
  if owl.species==Wildlife.Catalog.OwlMotion.SCREECH:result.append(owl.conceal)
 if avatar.imported and avatar.imported.crane:
  var crane := avatar.imported.crane
  result.append_array([crane.spine,crane.head,crane.legs.duplicate(),crane.toes,crane.bow_pose])
 if avatar.imported and avatar.imported.beaver:
  var beaver := avatar.imported.beaver
  result.append_array([beaver.body,beaver.tail,beaver.branch.transform,beaver.branch.visible])
 if avatar.imported and avatar.imported.woodpecker:
  var pecker := avatar.imported.woodpecker
  result.append_array([pecker.head,pecker.grip,pecker.tail_angle,pecker.ground])
 if avatar.imported and avatar.imported.small_bird:
  var bird := avatar.imported.small_bird
  result.append_array([bird.left,bird.right,bird.tail,bird.mouth])
 if avatar.imported and avatar.imported.ground_bird:
  var bird := avatar.imported.ground_bird
  result.append_array([bird.head,bird.left,bird.right,bird.crest,bird.gape])
  if bird.quail_dust:result.append(bird.quail_dust.pose)
 if avatar.profile.id==Wildlife.Lake.CRAYFISH_ID:
  var crayfish := avatar.rig
  result.append_array([crayfish.legs[0].rotation,crayfish.claws[0].rotation,crayfish.feelers[0].rotation,crayfish.fan.rotation])
 if avatar.animal is Wildlife.Pillbug:
  var bug: Wildlife.Pillbug = avatar.animal
  result.append_array([bug.hips[0].rotation,bug.palps[0].rotation,bug.antennae[0].rotation,bug.curl])
 if avatar.animal is Wildlife.Strider:
  var skater: Wildlife.Strider = avatar.animal
  result.append_array([skater.head.rotation,skater.antennae[0].rotation,skater.feet[0].pad.position,
   skater.feet[1].pad.position,skater.hop])
 if avatar.animal is Wildlife.Bumblebee:
  var bee: Wildlife.Bumblebee = avatar.animal
  result.append_array([bee.head.rotation,bee.wings[0].rotation,bee.proboscis.visible,bee.brush])
 if avatar.rig.has("checkerspot"):
  var wing: Wildlife.Checkerspot = avatar.rig.checkerspot
  result.append_array([wing.wing_pose,wing.monarch.tip,wing.monarch.grip,wing.monarch.legs[1].rotation])
 if avatar.rig.has("jewelwing"):
  var insect: Wildlife.Jewelwing = avatar.rig.jewelwing
  var foreleg: Node3D = insect.legs[0].hip
  result.append_array([insect.strokes,insect.fold,insect.scoop,insect.prey.visible,foreleg.rotation])
 if avatar.rig.has("darner"):
  var darner: Wildlife.DarnerMotion = avatar.rig.darner
  result.append_array([darner.strokes,darner.head.rotation,darner.bowl,darner.prey.visible])
 if avatar.rig.has("kingfisher"):
  var kingfisher: Wildlife.KingfisherMotion = avatar.rig.kingfisher
  result.append_array([kingfisher.pose,kingfisher.morsel.visible,kingfisher.morsel.transform])
 if avatar.rig.has("neck"):
  result.append_array([avatar.rig.neck.transform,avatar.rig.head.transform])
 for wing: Node3D in avatar.wings:result.append(wing.transform)
 return result

func exercise(pilot: FrogPilot, entry: Dictionary) -> void:
 var name := pilot.character_name()
 var a := pilot.animal_avatar
 var index := pilot.character_index()
 var key := FrogPilot.character_key(index)
 expect(FrogPilot.character_for_key(key)==index and index in game.character_picker.choices,name+" selection and save")
 expect(a.profile.id==entry.id and a.animal.is_visible_in_tree(),name+" visible")
 var stream := pilot.sound.stream as AudioStreamWAV
 expect(stream!=null and stream.loop_mode==AudioStreamWAV.LOOP_DISABLED and stream.get_length()>=.20 and
  stream.data.count(0)<stream.data.size(),name+" finite, nonempty cue")
 if a.grazer:
  expect(a.rig.coat.skin!=null and a.rig.skeleton.get_bone_count()==(24 if a.grazer.deer else 29),name+" fitted GLB")
 elif a.rodent:
  var rig := a.rodent.rig
  var coat := rig.skeleton.get_node("Coat") as MeshInstance3D
  expect(coat.skin!=null and rig.skeleton.get_bone_count()==11 and rig.chip==(entry.id==&"Chipmunk"),name+" fitted GLB")
 elif a.profile.id==Wildlife.Lake.CRAYFISH_ID:
  expect(a.rig.legs.size()==8 and a.rig.jaws.size()==2 and a.rig.feelers.size()==2
   and a.rig.abdomen.size()==6 and a.rig.lobes.size()==5,name+" mounts the resident crayfish rig")
  expect(pilot.woodland.field_guide.has_subject(name),name+" field guide subject")
 elif a.animal is Wildlife.Pillbug:
  var bug: Wildlife.Pillbug = a.animal
  expect(bug.plates.size()==9 and bug.hips.size()==14 and bug.knees.size()==14,name+" mounts nine plated regions and fourteen legs")
 elif a.animal is Wildlife.Strider:
  var skater: Wildlife.Strider = a.animal
  expect(skater.feet.size()==6 and skater.antennae.size()==2,name+" mounts its modeled legs")
 elif a.animal is Wildlife.Bumblebee:
  var bee: Wildlife.Bumblebee = a.animal
  expect(bee.wings.size()==2 and bee.feet.size()==6 and bee.antennae.size()==2 and bee.pollen.size()==2,
   name+" mounts modeled wings, feet, antennae, and pollen baskets")
 elif a.rig.has("checkerspot"):
  var wing: Wildlife.Checkerspot = a.rig.checkerspot
  expect(wing.visual.get_meta("source_model")==Wildlife.Checkerspot.DONOR and
   wing.coat.get_shader_parameter("checkerspot_fit") and wing.monarch.legs.size()==6 and wing.monarch.antennae.size()==2,
   name+" uses the refitted source and six brush-footed limbs")
  a.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
  expect(wing.wing_pose.x>1.25 and wing.monarch.grip>.97,name+" folds the wings while perched")
 elif a.rig.has("jewelwing"):
  var insect: Wildlife.Jewelwing = a.rig.jewelwing
  expect(insect.male and insect.wings.size()==4 and insect.legs.size()==6,name+" uses the resident male rig")
  a.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
  expect(insect.fold>.99 and absf(insect.strokes.x)>1.35,name+" folds four wings together on land")
 elif a.rig.has("darner"):
  var darner: Wildlife.DarnerMotion = a.rig.darner
  expect(darner.wings.size()==4 and darner.legs.size()==6 and darner.head.is_visible_in_tree(),
   name+" mounts four wings and six articulated legs")
 elif a.rig.has("kingfisher"):
  var bird: Wildlife.KingfisherMotion = a.rig.kingfisher
  var source := Wildlife.KingfisherMotion.SOURCE
  if Wildlife.Catalog.available(source):
   expect(bird.model!=null and bird.model.is_visible_in_tree() and bird.model.get_meta("source_model")==source,
    name+" matching GLB")
 else:
  var source: String = entry.get("source","mallard-duck" if entry.id==&"Duck" else "canada-goose")
  if Wildlife.Catalog.available(source):
   var glb := a.rig.get("model") as MeshInstance3D
   expect(glb!=null and glb.is_visible_in_tree() and glb.get_meta("source_model")==source,name+" matching GLB")
 var grade := func(at: Vector3, _size: float) -> Dictionary:
  return {"position":Vector3(at.x,.18*at.x,at.z),"normal":Vector3(-.18,1,0).normalized()}
 for frame in 20:
  a.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var idle := snapshot(a)
 for frame in 25:
  a.animate(.016,Vector3.FORWARD*.72,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,grade)
 expect(snapshot(a)!=idle and a.camera_eye().is_finite(),name+" locomotion")
 if a.ground_mount:expect(a.ground_mount.global_basis.orthonormalized().y.dot(Vector3(-.18,1.,0.).normalized())>.998,name+" slope")
 if a.rodent:expect(a.rodent.effort>.5,name+" bound")
 if a.imported:expect(a.imported.drive>.4,name+" gait")
 if a.imported and a.imported.canid:
  var gait := a.imported.canid
  var phase := gait.phase
  var low_gear: Vector2 = gait.fit.speed
  for tick in 32:
   a.animate(.016,Vector3.FORWARD*low_gear.x*.65*gait.mesh_scale*a.animal.scale.x,"LAND",false,"",0.)
  var low_lift: Vector4 = gait.coat.get_shader_parameter("canid_lift")
  expect(not is_equal_approx(phase,gait.phase) and gait.trot<.1 and low_lift.length()>.01,name+" distance-driven walk")
  for tick in 32:
   a.animate(.016,Vector3.FORWARD*(low_gear.y+.2)*gait.mesh_scale*a.animal.scale.x,"LAND",false,"",0.)
  expect(gait.trot>.95,name+" faster player input reaches the trot")
 if a.controls.climb:
  for tick in 18:
   a.animate(.016,Vector3.ZERO,"CLIMB",false,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),0.,tick*.04)
  expect((a.rodent.effort if a.rodent else a.imported.drive)>.35,name+" trunk stroke")
 if a.controls.swim not in ["none","bottom"]:
  for tick in 22:
   a.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(tick*.036,.95,.5))
  expect(a.paddle_effort>.4 and a.paddle_tips().size()==2 and a.camera_eye().is_finite(),name+" swim")
  if a.rig.has("stroke") or (a.imported and a.imported.waterfowl):check_waterfowl_stroke(a,name)
 if a.imported and a.imported.fish:check_fish_pose(a)
 if a.imported and a.imported.mustelid:check_mustelid_motion(a,name)
 if a.imported and a.imported.arthropod:check_arthropod_pose(a)
 if a.imported and a.imported.plant_feeder:check_plant_feeding(a)
 if a.imported and a.imported.feline:check_feline_pose(a,name)
 if a.imported and a.imported.cervid:check_cervid_pose(a,name)
 if a.imported and a.imported.forager:check_forager_pose(a,name)
 if a.imported and a.imported.mouse:check_field_mouse(a)
 if a.imported and a.imported.squirrel:check_squirrel(a)
 if a.imported and a.imported.beaver:check_beaver_pose(a)
 if a.imported and a.imported.crane:check_crane_pose(a)
 if a.imported and a.imported.owl:check_owl_pose(a,name)
 if a.imported and a.imported.falcon:check_falcon_perch(a,name)
 if a.imported and a.imported.soil:check_soil_pose(a)
 if a.imported and a.imported.diamondback:check_diamondback_pose(a)
 if a.imported and a.imported.woodpecker:check_woodpecker_pose(a,name)
 if a.imported and a.imported.ground_bird:check_ground_bird_pose(a,name)
 if a.rig.has("kingfisher"):check_kingfisher(a,name)
 for command in [[KEY_V,JOY_BUTTON_A,"Wildlife_Call"],[KEY_F,JOY_BUTTON_Y,"Wildlife_Feed"],[KEY_G,JOY_BUTTON_B,""]]:
  action(pilot,command[0],command[1])
  var clip: String = pilot.action_name
  var duration: float = pilot.action_timer
  if command[0]==KEY_V:expect(pilot.sound.playing,name+" sound playback")
  if command[0]==KEY_G:expect(clip==a.controls.gestures[0][0],name+" gesture binding")
  else:expect(clip==command[2],name+" action "+command[2])
  var before := snapshot(a)
  for tick in 20:
   a.animate(.016,Vector3.ZERO,"LAND",false,clip,duration*(1.-.025*tick))
  expect(clip.begins_with("Wildlife_") and duration>0. and snapshot(a)!=before,name+" "+clip)
  if command[0]==KEY_F and a.rodent:
   expect(a.rodent.feeding>.95 and a.rodent.rig.skeleton.get_bone_pose_scale(a.rodent.rig.nut.bone).x>.8,name+" holds food")
  for tick in 28:a.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 if a.imported and a.imported.feline and a.imported.feline.lynx:
  action(pilot,KEY_G,JOY_BUTTON_B)
  expect(pilot.action_name=="Wildlife_Listen" and is_equal_approx(pilot.action_timer,a.controls.gestures[1][1]),
   "Canada lynx alternates between stalking and listening from the gesture input")
  check_lynx_attention(a)
 if a.imported and a.imported.ground_bird and a.imported.ground_bird.bluebird_preen:
  action(pilot,KEY_G,JOY_BUTTON_B)
  const Preen := Wildlife.Catalog.Models.GroundBirdMotion.BluebirdPreen
  expect(pilot.action_name==Preen.ACTION and is_equal_approx(pilot.action_timer,Preen.TIME),
   "Eastern bluebird alternates Cock head and Preen shoulder from the gesture input")
  check_bluebird_preen(a)
 if a.imported and a.imported.owl and a.imported.owl.species==Wildlife.Catalog.OwlMotion.SCREECH:
  action(pilot,KEY_G,JOY_BUTTON_B)
  const OwlMotion := Wildlife.Catalog.OwlMotion
  expect(pilot.action_name==OwlMotion.CONCEAL_ACTION and is_equal_approx(pilot.action_timer,OwlMotion.CONCEAL_TIME),
   "Eastern screech owl alternates Turn head and Camouflage stance from the gesture input")
  check_screech_owl_conceal(a)
 if entry.id==&"Chipmunk":
  var nods := PackedFloat32Array()
  var duration := Wildlife.PlayerRodent.CALL_DURATION
  for elapsed: float in [.03,.13,.20,.30]:
   a.animate(0.,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-elapsed)
   nods.append(a.rig.head.rotation.x)
  expect(nods[0]-nods[1]>.09 and nods[2]-nods[3]>.09 and absf(nods[1]-nods[3])<.03,
   name+" two separate head movements follow the two notes")
 if a.rodent:
  action(pilot,KEY_G,JOY_BUTTON_B)
  expect(pilot.action_name==a.controls.gestures[1][0] and a.rodent.feeding<.01,name+" second gesture and release")
 pilot.coyote=.12
 action(pilot,KEY_SPACE,JOY_BUTTON_X)
 match a.controls.x:
  "flight":
   expect(pilot.mode=="FLY" and pilot.velocity.y>0.,name+" takeoff")
   for tick in 24:a.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(.25,.12,1.,0.))
   action(pilot,KEY_SPACE,JOY_BUTTON_X)
   expect(pilot.bird_flight.approaching and absf(a.animal.rotation.z)>.06,name+" bank and approach")
   if a.animal is Wildlife.Bumblebee:
    var bee: Wildlife.Bumblebee = a.animal
    expect(bee.voice.playing and bee.lift>.98 and bee.wings[0].rotation.z*bee.wings[1].rotation.z<0.,
     name+" beats both wing pairs in flight with a close buzz")
   if a.rig.has("checkerspot"):
    var wing: Wildlife.Checkerspot = a.rig.checkerspot
    var offset := 0.
    for tick in 18:
     a.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(.32,.09,.53,.12))
     offset = maxf(offset,absf(wing.wing_pose.x-wing.wing_pose.y))
    expect(wing.drive>.98 and wing.monarch.grip<.15 and offset>.21,name+" flutters on the wing with tucked feet")
   if a.rig.has("jewelwing"):
    var insect: Wildlife.Jewelwing = a.rig.jewelwing
    expect(insect.tuck>.44 and insect.fold<.05 and absf(insect.strokes.x-insect.strokes.y)>.03,
     name+" flutters the fore- and hindwings with staggered strokes")
   if a.rig.has("darner"):
    var motion: Wildlife.DarnerMotion = a.rig.darner
    var split := 0.
    for tick in 20:
     a.animate(.016,Vector3.ZERO,"FLY",true,"",0.,Vector4(0.,0.,.10,0.))
     split = maxf(split,absf(motion.strokes.x-motion.strokes.y))
    expect(split>.74 and motion.grip<.06,name+" counterstrokes on two wing pairs while hovering")
    pilot.bird_flight.reset()
    var coast := Vector3(.42,.18,-.59)
    for tick in 60:
     coast = pilot.bird_flight.step(coast,Vector3.ZERO,0.,0.,INF,pilot.metrics.factor,1./60.)
    expect(coast.is_zero_approx(),name+" brakes to a stationary hover at neutral input")
   if a.imported and a.imported.raptor:check_raptor_pose(a)
   if a.imported and a.imported.beetle:check_beetle(a)
   if a.imported and a.imported.insect:check_insect_pose(a)
   if a.imported and a.imported.insect and a.imported.insect.monarch:check_monarch(a)
   if a.imported and a.imported.small_bird:check_small_bird_pose(a,name)
  "bound":
   expect(pilot.jump_phase==FrogPilot.JumpPhase.CROUCH,name+" jump")
   a.animate(.016,Vector3.UP,"LAND",true,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),.48)
   if a.imported and a.imported.arthropod and a.imported.arthropod.spring!=Vector3.ZERO:check_insect_jump(a)
   if a.imported and a.imported.feline:check_feline_jump(a,name)
   if a.imported and a.imported.cervid:check_cervid_jump(a,name)
  "burst":
   if entry.id==Wildlife.Lake.CRAYFISH_ID:
    a.animate(.016,Vector3.ZERO,"LAND",false,pilot.action_name,pilot.action_timer*.5)
    expect(pilot.action_name=="Wildlife_Brace" and a.rig.claws[0].rotation.x>.50
     and is_zero_approx(a.rig.fan.rotation.x),name+" raises pincers on shore")
   else:
    expect(pilot.action_name=="Wildlife_Burst" and pilot.velocity.length()>1.,name+" burst")
  "brace":
   expect(pilot.action_name=="Wildlife_Brace",name+" brace")
   if a.animal is Wildlife.Pillbug:
    var bug: Wildlife.Pillbug = a.animal
    var spread: float = bug.plates.front().position.distance_to(bug.plates.back().position)
    a.animate(.016,Vector3.ZERO,"LAND",false,pilot.action_name,pilot.action_timer*.5)
    expect(bug.curl>.98 and bug.plates.front().position.distance_to(bug.plates.back().position)<spread*.20
     and absf(bug.hips[0].rotation.z)>1.3,name+" closes its plates around the legs")
    a.animate(.016,Vector3.ZERO,"LAND",false,pilot.action_name,0.)
    expect(bug.curl<.01 and bug.plates.front().position.distance_to(bug.plates.back().position)>spread*.97,
     name+" opens the plates again after the curl")
 pilot.reset_position()
 if a.animal is Wildlife.Strider:check_strider_surface(pilot)
 check_meal(pilot)
 if a.imported and a.imported.insect and a.imported.insect.pollen:check_honey_bee_pollen(pilot)
 pilot.reset_position()
 checked+=1

func check_strider_surface(pilot: FrogPilot) -> void:
 var avatar := pilot.animal_avatar
 var skater: Wildlife.Strider = avatar.animal
 var pond: float = pilot.woodland.water_level_at(0.,0.)
 pilot.reset_position(Vector3(0.,pond-.048,0.))
 pilot.mode = "SWIM"
 pilot.swim_phase = .04
 pilot.swim_kick_power = .82
 pilot._animate_avatar(.016,Vector3.FORWARD,false)
 pilot.swim_phase = .24
 pilot._animate_avatar(.016,Vector3.FORWARD,false)
 var contacts := skater.ripple_points
 expect(contacts.size()==2 and absf(contacts[0].y-pond)<.007 and absf(contacts[1].y-pond)<.007,
  "Water strider rows with both middle tarsi on the film")
 var planted: Vector3 = skater.feet[1].pad.position
 pilot.swim_phase = .52
 pilot._animate_avatar(.016,Vector3.FORWARD,false)
 expect(skater.feet[1].pad.position.y>planted.y+.005 and not skater.feet[1].film.visible
  and skater.feet[0].film.visible and skater.feet[2].film.visible,
  "Water strider lifts its middle legs on the return while the other four support it")
 pilot.swim_kick_power = 0.
 action(pilot,KEY_V,JOY_BUTTON_A)
 pilot.action_timer -= .15
 pilot._animate_avatar(.016,Vector3.ZERO,false)
 expect(pilot.sound.playing and skater.ripple_points.size()==2,"Water strider taps the film while hovering in place")
 action(pilot,KEY_SPACE,JOY_BUTTON_X)
 pilot.action_timer -= Wildlife.Strider.HOP_TIME*.5
 pilot._animate_avatar(.016,Vector3.FORWARD,true)
 expect(pilot.mode=="SWIM" and skater.hop>.95 and not skater.feet[1].film.visible and
  pilot.velocity.length()>1.,"Water strider escapes in a short skip off the surface")
 pilot.reset_position()


func check_ground_bird_pose(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.ground_bird
 var rig := Wildlife.Catalog.Models.GroundBirdMotion
 var jay := gait.source==rig.JAY
 var cardinal := gait.source==rig.CARDINAL
 var bluebird := gait.source==rig.BLUEBIRD
 var sparrow := gait.source==rig.SPARROW
 var quail := gait.source==rig.QUAIL
 var robin := gait.source==rig.ROBIN
 var contacts := {}
 var paired := 0.
 var separate := 0.
 for tick in 85:
  avatar.animate(.016,Vector3.FORWARD*.52,"LAND",false,"",0.)
  paired = maxf(paired,gait.heave)
  separate = maxf(separate,absf(gait.left.y-gait.right.y))
  if gait.contact>=0:contacts[gait.contact] = true
 if gait.hops_on_ground():
  expect(paired>(.18 if jay else .085) and separate<.001 and contacts.has(1) and gait.voice.playing,
   name+" tucks both feet on the hop and sounds the landing")
 else:
  expect(is_zero_approx(paired) and separate>.095 and contacts.size()==2 and gait.voice.playing,
   name+" walks on alternating claws and sounds each footfall")
 for tick in 20:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 if bluebird:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.829)
  expect(gait.head.x>.095 and gait.head.w<.05,name+" looks down before making the strike")
 var strike := .237 if cardinal else (.196 if bluebird else .213)
 if jay:strike = rig.JayCache.PICK
 var feed_time: float = avatar.controls.feed_time
 if robin:
  strike = rig.ROBIN_PROBE
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-.12)
  expect(float(gait.coat.get_shader_parameter(&"robin_head_tilt"))>.20 and not gait.food.visible,
   name+" tilts its head before touching the worm")
 if sparrow:strike = .163
 if quail:
  strike = .544
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.836)
  expect(gait.left.x>.16 and gait.right.length()<.04,name+" reaches with one foot before scratching")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.80)
  expect(gait.scratching and gait.contact==0 and gait.voice.playing and gait.voice.pitch_scale<.9,
   name+" sounds the rake when the first claw reaches the litter")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.602)
  expect(gait.scratching and gait.contact==1 and gait.left.length()<.04,
   name+" alternates scratching claws")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-strike)
 var foot: Vector3 = gait.fit.sole
 expect(gait.bill.y<foot.y+.19 and gait.head.w>.85,name+" lowers its bill toward food over planted claws")
 if robin:
  expect(gait.food.visible and gait.bill.distance_to(gait.food.position)<.06 and gait.seed_voice.playing,
   name+" probes the litter and plays a quiet soil contact")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-.58)
  expect(gait.food.visible and gait.food.position.distance_to(gait.bill)<.05 and gait.head.w<.45,
   name+" draws the worm out and raises it in the bill")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-.97)
  expect(not gait.food.visible,name+" swallows the earthworm")
 if sparrow:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.649)
  expect(gait.head.w<.1,name+" raises its head between short pecks")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.565)
  expect(gait.head.w>.94,name+" pecks again without advancing its feet")
 if quail:
  var bath := gait.quail_dust
  var duration := rig.QuailDust.TIME
  var touches := {}
  var crouched := false
  var fanned := false
  var sound := false
  for frame in 124:
   var remaining := maxf(0.,duration-frame*.016)
   avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",remaining)
   if bath.contact>=0:
    touches[bath.contact] = bath.voice.position
    sound = sound or bath.voice.playing
   crouched = crouched or bath.pose.x>.95
   fanned = fanned or (bath.pose.z>.64 and bath.pose.w<.35)
  expect(touches.size()==5 and touches[0].x<0. and touches[1].x>0. and sound and crouched and fanned,
   name+" alternates scrapes with dust sounds, crouches and opens its flank feathers")
  expect(bath.pose.is_zero_approx(),name+" stands upright after dusting")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-.30)
  avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Display",duration-.32)
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-.84)
  expect(bath.age<0. and bath.contact<0 and not bath.voice.playing,name+" leaves the dust bath when moving")
  var cue_length := avatar.imported.sound_duration
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",cue_length-.061)
  var first_note := gait.gape
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",cue_length-.137)
  var silent_gap := gait.gape
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",cue_length-.276)
  expect(first_note>.30 and silent_gap<.03 and gait.gape>.30,name+" opens its bill on the two whistle notes")
 if jay:
  var cache := gait.jay_cache
  expect(gait.food.visible and absf(gait.bill.z-gait.food.position.z)<.09,name+" reaches the acorn with its bill")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-.56)
  expect(gait.food.visible and cache.carry>.95 and gait.food.position.distance_to(gait.bill)<.056
   and gait.food.position.y>cache.pickup.y+.52,name+" lifts the same acorn in its bill")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-1.105)
  expect(gait.food.visible and cache.carry<.05 and gait.food.position.distance_to(cache.cache)<.041
   and cache.pickup.distance_to(cache.cache)>.20,name+" puts the acorn down at a new spot")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-1.59)
  expect(not gait.food.visible and cache.leaf.visible and cache.cover>.95,name+" covers the acorn with leaf litter")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",.59)
  expect(gait.crest>.20 and not gait.food.visible and not cache.leaf.visible,name+" raises its crest as it looks around")
 if cardinal:
  expect(gait.food.visible and gait.food.position.distance_to(gait.bill)<.08,name+" picks up the seed")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.489)
  expect(gait.food.visible and gait.food.position.distance_to(gait.bill)<.04 and gait.head.w<.18
   and gait.gape>.16 and gait.seed_voice.playing,name+" lifts the seed and makes an audible crack at the bill")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.19)
  expect(not gait.food.visible,name+" swallows the seed")
  check_cardinal_display(avatar)
 for tick in 28:
  avatar.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(.26,-.08,.74,0.))
 expect(gait.air>.97 and gait.left.x<-.17 and gait.left.y>.25 and gait.contact<0,
  name+" folds both claws under the body for flight")


func check_cardinal_display(avatar: Wildlife) -> void:
 var bird := avatar.imported.ground_bird
 var display := bird.cardinal_display
 var duration := bird.CardinalDisplay.TIME
 var relaxed := display.tip_at()
 var first := false
 var second := false
 var gap := false
 var planted := true
 var emitting := false
 var peak_y := relaxed.x
 for frame in 39:
  var time := float(frame)*.016
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-time)
  peak_y = maxf(peak_y,display.tip_at().x)
  planted = planted and bird.left.is_zero_approx() and bird.right.is_zero_approx()
  if display.note>.65:
   if time<.34:first = bird.gape>.18 and display.height>.97
   else:second = bird.gape>.18 and display.height>.97
   emitting = emitting or (is_instance_valid(display.voice) and display.voice.playing
    and display.voice.position.distance_to(bird.bill)<.001)
  if time>.32 and time<.388:gap = gap or (bird.gape<.025 and display.height>.98)
 expect(peak_y-relaxed.x>.13 and relaxed.y<.36 and planted and first and second and gap and emitting,
  "the cardinal lifts its crest before both chips and keeps the bill still between notes")
 avatar.animate(.016,Vector3.ZERO,"FLY",true,"Wildlife_Display",.59)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",.57)
 expect(display.age<0. and is_instance_valid(display.voice) and not display.voice.playing,
  "takeoff clears the cardinal's warning gesture")
 for tick in 27:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(display.tip_at().distance_to(relaxed)<.008,"the cardinal lays the source crest back against its crown")


func check_woodpecker_pose(avatar: Wildlife, name: String) -> void:
 var driver := avatar.imported.woodpecker
 for tick in 24:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var toepoint := avatar.animal.transform*(driver.visual.transform*driver.foot_center())
 expect(driver.ground>.98 and absf(toepoint.y)<.008,name+" places its modeled claws on level ground")
 var changed := false
 var tail_at := driver.tail_angle
 for tick in 31:
  avatar.animate(.016,Vector3.UP,"CLIMB",false,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),0.,tick*.027)
  changed = changed or (driver.grip.y<-.042 and absf(driver.grip.w)<.001)
 expect(changed and driver.brace>.98 and driver.tail_angle<tail_at-.35,name+" alternates claws and braces the tail on bark")
 var strikes: PackedFloat32Array = driver.score[1].strikes
 var length: float = driver.score[1].stream.get_length()
 avatar.animate(.008,Vector3.ZERO,"CLIMB",false,"Wildlife_Call",length-strikes[4],Vector4.ZERO,Vector3.ZERO,Callable(),0.,.81)
 var plane: Vector2 = driver.fit.bark
 expect(driver.stroke>.99 and absf(driver.bill.z-plane.x-plane.y*driver.bill.y)<.007,
  name+" reaches the bark at an audible stroke in the drum")
 avatar.animate(.016,Vector3.ZERO,"CLIMB",false,"Wildlife_Feed",.882)
 expect(driver.voice.playing and driver.voice.stream==driver.score[0].stream,name+" uses a separate foraging tap phrase")


func check_crane_pose(avatar: Wildlife) -> void:
 var crane := avatar.imported.crane
 var stance := Wildlife.Catalog.CraneMotion.TOE.y
 var contacts := {}
 var clearance := 0.
 for tick in 118:
  avatar.animate(.016,Vector3.FORWARD*.36,"WADE",false,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),0.,0.,.16)
  clearance = maxf(clearance,maxf(crane.toe_point(0).y,crane.toe_point(1).y)-stance)
  if crane.plant>=0:
   contacts[crane.plant] = absf(crane.toe_point(crane.plant).y-stance)<.035
 expect(contacts.size()==2 and bool(contacts.get(0,false)) and bool(contacts.get(1,false)) and clearance>.171
  and crane.step_voice.stream==Wildlife.Catalog.CraneMotion.WATER_STEP,"crane alternates planted toes with a high wading recovery")
 var probe_height := INF
 var taps := 0
 for tick in 70:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",1.36-.016*tick)
  probe_height = minf(probe_height,crane.mouth.y)
  if crane.probe_tap and crane.probe_voice.playing:taps+=1
 expect(absf(probe_height-stance)<.075 and taps==2,"crane crouches to the ground and sounds two bill contacts")
 var duration := avatar.imported.sound_duration
 var accents := PackedFloat32Array()
 for age: float in [.14,.405,.565]:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-age)
  accents.append(crane.head.z)
 expect(accents[0]>.37 and accents[1]<.05 and accents[2]>.37,"crane opens its lower bill in time with the rattles")
 var bow_time := Wildlife.Catalog.CraneMotion.BOW_TIME
 var contacts_before := 0
 var rustles := {}
 var fanned := false
 var bowed := false
 for tick in 145:
  var left := maxf(0.,bow_time-.016*tick)
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",left)
  if absf(crane.toe_point(0).y-stance)<.025 and absf(crane.toe_point(1).y-stance)<.025:
   contacts_before += 1
  if crane.wing_contact>=0 and crane.wing_voice.playing:rustles[crane.wing_contact] = crane.wing_voice.position
  fanned = fanned or (crane.bow_pose.z>.88 and crane.bow_pose.w>.88)
  bowed = bowed or (crane.bow_pose.x>.93 and crane.mouth.y<stance+.26)
 expect(contacts_before==145 and fanned and bowed and crane.bow_pose.is_zero_approx(),
  "the crane bows and fans its original wings over planted toes, then stands upright")
 expect(rustles.size()==2 and rustles[0].x<0. and rustles[1].x>0.,
  "the crane sounds the opening and folding wings at the shoulder")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",bow_time-.63)
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Display",bow_time-.67)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",bow_time-.82)
 expect(crane.bow_age<0. and not crane.wing_voice.playing,"the crane cancels its bow as soon as the player walks")
 for tick in 36:
  avatar.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(.14,-.04,.72,0.))
 expect(crane.airborne>.99 and crane.toe_point(0).z<-.60 and crane.mouth.z>.60
  and avatar.imported.wings[0].visible and crane.plant<0,"crane extends the neck and trails both legs in flight")


func check_beaver_pose(avatar: Wildlife) -> void:
 var gait := avatar.imported.beaver
 var surface := gait.model.mesh.surface_get_arrays(0)
 var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
 var half_width := 0.
 for point in points:
  if point.z<-.88:half_width = maxf(half_width,absf(point.x))
 expect(half_width>.19 and gait.incisors.mesh.get_aabb().size.x>.07,
  "beaver has a broad paddle and two visible upper incisors")
 var heard := false
 for tick in 65:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",1.38-tick*.016)
  heard = heard or avatar.imported.beaver_chew.playing
 var point := gait.branch.transform*(Vector3.UP*.46)
 expect(gait.branch.visible and point.distance_to(gait.mouth())<.008
  and heard,"beaver keeps its branch at the incisors on each audible bite")
 var left_push := 0.
 var right_push := 0.
 for tick in 48:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(tick*.031,.92,0.))
  left_push = maxf(left_push,gait.hind[0].z-gait.hind[1].z)
  right_push = maxf(right_push,gait.hind[1].z-gait.hind[0].z)
 var wakes := avatar.paddle_tips()
 expect(gait.water>.99 and gait.body.x>.65 and not gait.branch.visible and wakes==gait.paddle_tips()
  and minf(left_push,right_push)>.26,"beaver floats horizontally and alternates both modeled hind feet")
 var slaps := 0
 var high := 0.
 for tick in 49:
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Display",1.18-tick*.016)
  high = maxf(high,gait.tail.x)
  if gait.splashed and gait.splash.playing:slaps+=1
 expect(high>.98 and slaps==1,
  "beaver raises its tail and plays one water impact as it comes down")
 for tick in 25:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var dry_splash := false
 for tick in 48:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",1.18-tick*.016)
  dry_splash = dry_splash or gait.splashed
 expect(not dry_splash,"beaver keeps a dry tail gesture quiet")


func check_forager_pose(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.forager
 var unit := gait.mesh_scale*avatar.animal.scale.x
 var touched := {}
 for tick in 120:
  avatar.animate(.016,Vector3.FORWARD*.69*unit,"LAND",false,"",0.)
  if gait.touch>=0:touched[gait.touch] = true
 expect(touched.size()==4 and gait.voice.playing and gait.quick<.03,name+" sounds four fitted paw contacts")
 if gait.rodent!=0:
  check_rodent_forager(avatar,name)
  return
 if gait.bear:
  check_bear_pose(avatar)
  return
 if gait.skunk_dig:
  check_skunk_dig(avatar,name)
 else:
  var paws := {}
  for tick in 86:
   avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.65)
   if gait.lift.x>.05 and gait.lift.y<.001:paws[0] = true
   if gait.lift.y>.05 and gait.lift.x<.001:paws[1] = true
  expect(paws.size()==2 and gait.lift.z<.001 and gait.lift.w<.001 and gait.head.x>.42,
   name+" alternates forepaws while the hind feet stay planted")
 for tick in 42:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(.125,.83,0.))
 expect(absf(gait.reach.x-gait.reach.y)>.11 and gait.touch<0,name+" paddles without dry stepping sounds")
 if gait.fit.skunk:
  var tall := false
  var stamp_count := 0
  for tick in 73:
   avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",1.18-tick*.016)
   tall = tall or gait.tail.x>.08
   if gait.stamp:stamp_count+=1
  expect(tall and stamp_count==2,name+" raises the original plume and sounds two warning stamps")
 elif gait.raccoon:
  var duration := gait.RaccoonProbe.SEARCH_TIME
  var reached := [false,false]
  var planted := true
  for tick in ceili(duration/.016):
   avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-tick*.016)
   for paw in 2:
    reached[paw] = reached[paw] or (gait.reach[paw]>.22 and absf(gait.reach[1-paw])<.02)
   planted = planted and is_zero_approx(gait.lift.z) and is_zero_approx(gait.lift.w)
  expect(reached[0] and reached[1] and planted,name+" searches one forepaw at a time with planted hind paws")


func check_skunk_dig(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.forager
 var dig := gait.skunk_dig
 var time: float = avatar.controls.feed_time
 for frame in 12:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var floor_y := gait.visual.to_global(Vector3(0.,gait.floor_y,0.)).y
 var ground := func(at: Vector3, _size: float) -> Dictionary:
  return {"position":Vector3(at.x,floor_y,at.z),"normal":Vector3.UP}
 var rakes := PackedInt32Array()
 var sounded := true
 var braced := true
 var inspected := false
 for frame in 106:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",time-frame*.016,Vector4.ZERO,Vector3.ZERO,ground)
  braced = braced and absf(gait.lift.z)+absf(gait.lift.w)<.002 and minf(gait.lift.x,gait.lift.y)<.006
  inspected = inspected or (dig.inspecting>.9 and gait.head.x>.92)
  if dig.contact>=0:
   rakes.append(dig.contact%2)
   var claw := dig.claw_at(dig.contact%2)
   sounded = (sounded and dig.voice.playing and is_equal_approx(dig.voice.global_position.y,floor_y)
    and Vector2(dig.voice.global_position.x,dig.voice.global_position.z).distance_to(Vector2(claw.x,claw.z))<.002)
 expect(rakes==PackedInt32Array([0,1,0]) and sounded and braced and inspected,
  name+" rakes and inspects (paws %s, sound %s, brace %s, inspect %s)" % [rakes,sounded,braced,inspected])
 avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Feed",.20)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.18)
 expect(dig.age<0. and not dig.voice.playing,name+" abandons the scrape when it enters the water")


func check_bear_pose(avatar: Wildlife) -> void:
 var gait := avatar.imported.forager
 var bites := 0
 for tick in 84:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.71)
  if gait.chewing:bites+=1
 expect(bites>=2 and gait.chew_sound.playing and gait.lift.is_zero_approx()
   and gait.bear_muzzle().y<gait.floor_y+.165,"bear lowers its muzzle to berries with planted paws and sounds each bite")
 var stand := gait.bear_stand
 var duration := gait.BearStand.TIME
 var cues := PackedInt32Array()
 var peak := -INF
 var left := 0.
 var right := 0.
 var planted := true
 var positioned := true
 for tick in 149:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-tick*.016)
  peak = maxf(peak,gait.bear_muzzle().y)
  left = minf(left,stand.posture.w)
  right = maxf(right,stand.posture.w)
  planted = planted and is_zero_approx(gait.lift.z) and is_zero_approx(gait.lift.w)
  if stand.contact>=0:
   cues.append(stand.contact)
   var where: Vector3 = gait.bear_muzzle() if stand.contact<2 else stand.fore_sole
   positioned = positioned and stand.voice.playing and stand.voice.position.distance_to(where)<.002
 expect(cues==PackedInt32Array([0,1,2]) and peak>1.35 and left<-.33 and right>.37 and planted and positioned,
  "bear rises over its planted hind paws, sniffs to either side and sounds its forepaws returning")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-1.02)
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Display",duration-1.04)
 for tick in 18:avatar.animate(.016,Vector3.FORWARD,"LAND",false,"",0.)
 expect(stand.age<0. and stand.posture.is_zero_approx() and not stand.voice.playing,
  "moving interrupts the bear's scent check and brings its forepaws down")
 var call_time := avatar.imported.sound_duration
 var breaths := PackedFloat32Array()
 for age: float in [.09,.247,.385]:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",call_time-age)
  breaths.append(gait.bear_pose.z)
 expect(breaths[0]>.55 and breaths[1]<.05 and breaths[2]>.55,"bear makes two muzzle accents separated by the gap in its huff")
 for tick in 38:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(.125,.83,0.))
 expect(absf(gait.reach.x-gait.reach.y)>.11 and gait.touch<0,"bear paddles with opposing paws without dry footfalls")


func check_rodent_forager(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.forager
 var croppings := 0
 for tick in 72:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.66)
  if gait.chewing:croppings+=1
 expect(croppings>=2 and gait.chew_sound.playing and gait.lift.is_zero_approx() and gait.head.x>.32,
  name+" crops or browses with timed mouth sounds over planted paws")
 var tail_swing := 0.
 for tick in 31:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",.61)
  tail_swing = maxf(tail_swing,absf(gait.tail.y))
 if gait.rodent==Wildlife.Catalog.Models.ForagerMotion.GROUNDHOG:
  var data := gait.visual.mesh.surface_get_arrays(0)
  expect(gait.sit>.96 and data[Mesh.ARRAY_CUSTOM0].size()==data[Mesh.ARRAY_VERTEX].size()*3,
   name+" rises into its original lookout pose")
  check_groundhog_lookout(avatar)
 else:
  expect(tail_swing>.13,name+" braces and begins a tail flick during its display")
  check_porcupine_quills(avatar)
 for tick in 31:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(.125,.83,0.))
 expect(gait.sit<.12 and gait.quill_power<.12 and absf(gait.reach.x-gait.reach.y)>.11 and gait.touch<0,
  name+" relaxes its display and paddles without dry contacts")


func check_porcupine_quills(avatar: Wildlife) -> void:
 var gait := avatar.imported.forager
 var defense := gait.quills
 var rig := Wildlife.Catalog.Models.ForagerMotion.Quills
 var mesh := defense.layer.mesh
 var geo := mesh.surface_get_arrays(0)
 var roots: PackedFloat32Array = geo[Mesh.ARRAY_CUSTOM0]
 var tail_vertices := 0
 for i in range(2,roots.size(),4):
  if roots[i]<rig.TAIL_ZONE:tail_vertices += 1
 expect(tail_vertices>80 and roots.size()>1800,"the porcupine has quills rooted across its back, rump and tail")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var sounded := {}
 var left := false
 var right := false
 var braced := false
 for tick in 128:
  var remaining := maxf(0.,rig.TIME-tick*.016)
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",remaining)
  braced = braced or (gait.quill_power>.93 and gait.chest.y>.043 and gait.lift.is_zero_approx())
  left = left or gait.tail.y<-.36
  right = right or gait.tail.y>.36
  if defense.contact>=0 and defense.voice.playing:sounded[defense.contact] = defense.voice.position
 expect(left and right and braced and gait.quill_power<.02 and absf(gait.tail.y)<.01,
  "the porcupine braces, raises its quills, flicks both ways, and returns to rest")
 expect(sounded.size()==2 and sounded[0].x<-.06 and sounded[1].x>.06 and sounded[1].z<-.55,
  "the rustle follows the moving tail through both warnings")


func check_groundhog_lookout(avatar: Wildlife) -> void:
 var gait := avatar.imported.forager
 var driver := gait.lookout
 var duration := Wildlife.Catalog.Models.ForagerMotion.GroundhogLookout.TIME
 var contacts := {}
 var left := false
 var right := false
 var landing := false
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 for tick in 138:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",maxf(0.,duration-.016*tick))
  left = left or gait.sit>.92 and driver.scan.x<-.34 and driver.nose_at().x>.085
  right = right or gait.sit>.92 and driver.scan.x>.34 and driver.nose_at().x<-.085
  landing = landing or driver.forelegs.y-driver.forelegs.x>.14
  if driver.contact>=0 and driver.voice.playing:
   contacts[driver.contact] = driver.voice.position
 expect(left and right and landing and gait.sit<.01 and driver.scan.length()<.02,
  "the groundhog scans both sides while upright, then lowers its forepaws in order")
 expect(contacts.size()==4 and contacts[0].x>.08 and contacts[1].x<-.08 and
  contacts[2].x<0. and contacts[3].x>0. and absf(contacts[2].y-gait.floor_y)<.001,
  "the groundhog sounds two sniffs at its turning muzzle and two forepaw contacts on the ground")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-.63)
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Display",duration-.65)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-1.16)
 expect(driver.age<0. and driver.contact<0 and not driver.voice.playing,
  "movement interrupts the groundhog lookout without replaying the second sniff")


func check_cervid_pose(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.cervid
 var unit := gait.mesh_scale*avatar.animal.scale.x
 var contacts := {}
 var has_one_raised := false
 for tick in 105:
  avatar.animate(.016,Vector3.FORWARD*.64*unit,"LAND",false,"",0.)
  if gait.contact>=0:contacts[gait.contact] = true
  has_one_raised = has_one_raised or (gait.lift.x>.06 and gait.lift.y<.001 and gait.lift.z<.001 and gait.lift.w<.001)
 expect(contacts.size()==4 and has_one_raised and gait.voice.playing,name+" four audible contacts in the walk")
 for tick in 52:
  avatar.animate(.016,Vector3.FORWARD*1.8*unit,"LAND",false,"",0.)
 expect(gait.trot>.98 and absf(gait.lift.x-gait.lift.w)<.002 and absf(gait.lift.y-gait.lift.z)<.002,
  name+" pairs diagonal hooves in the trot")
 for tick in 26:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.9)
 var ground_feed := name=="Elk" or gait.caribou
 expect(gait.lift.is_zero_approx() and gait.head.x>(.9 if ground_feed else .20) and
  (gait.head.w>.1 if ground_feed else is_zero_approx(gait.head.w)),name+" feeds over planted hooves")
 if gait.caribou:check_caribou_scrape(avatar)
 if gait.bull_elk:check_elk_bugle(avatar)
 for tick in 15:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(.125,.8,0.))
 expect(absf(gait.reach.x-gait.reach.y)>.15 and gait.contact<0,name+" alternates paddling without dry contacts")


func check_elk_bugle(avatar: Wildlife) -> void:
 var gait := avatar.imported.cervid
 var spec := gait.ElkBugle
 var clip := Wildlife.call_stream(spec.SOURCE) as AudioStreamWAV
 expect(clip==spec.sound() and clip.mix_rate==spec.RATE and is_equal_approx(clip.get_length(),spec.TIME),
  "the bull elk uses the fitted bugle audio")
 var whistle := _elk_crossings(clip,.61,.09)
 var grunt := _elk_crossings(clip,1.584,.09)
 expect(whistle>293 and grunt>16 and grunt<95 and _elk_crossings(clip,1.475,.06)==0,
  "the bull elk bugle has a high sustained note, a gap, and low closing grunts")
 for tick in 26:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var base := gait.bugle_muzzle()
 var hooves: Array[Vector3] = []
 for hoof in 4:hooves.append(gait.hoof_at(hoof))
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",spec.TIME-.76)
 var planted := true
 for hoof in 4:planted = planted and gait.hoof_at(hoof).distance_to(hooves[hoof])<.003
 expect(planted and gait.bugle_muzzle().y-base.y>.26 and gait.bugle.x<-.34 and gait.bugle.w>.63,
  "the bull elk raises the muzzle and expands the throat over planted hooves")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",spec.TIME-1.475)
 var gap := gait.bugle.z
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",spec.TIME-1.591)
 var first := gait.bugle.z
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",spec.TIME-1.857)
 expect(gap<.008 and first>.30 and gait.bugle.z>.26,"the elk jaw opens again on each closing grunt")
 for tick in 13:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(gait.bugle.is_zero_approx(),"the elk lowers its head after the bugle")


func _elk_crossings(clip: AudioStreamWAV, start: float, duration: float) -> int:
 var first := roundi(start*clip.mix_rate)
 var count := roundi(duration*clip.mix_rate)
 var data := clip.data
 var before := data.decode_s16(2*first)
 var crossings := 0
 for tick in range(first+1,first+count):
  var current := data.decode_s16(2*tick)
  if (current<0)!=(before<0):crossings += 1
  before = current
 return crossings


func check_caribou_scrape(avatar: Wildlife) -> void:
 var gait := avatar.imported.cervid
 var scrapes := 0
 var highest := 0.
 var placed := true
 var widest := 0.
 var foot_plane := gait.hoof_at(1).y
 for tick in 72:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",1.18-.016*tick)
  highest = maxf(highest,gait.lift.x)
  widest = maxf(widest,gait.hoof_load.x)
  placed = placed and Vector3(gait.lift.y,gait.lift.z,gait.lift.w).is_zero_approx()
  if gait.scraping:
   scrapes += 1
   expect(gait.contact==0 and absf(gait.hoof_at(0).y-foot_plane)<.012 and gait.voice.playing
    and gait.voice.stream.get_length()>.17,"Caribou sounds a scrape when its forehoof meets the ground")
 expect(scrapes==2 and highest>.16 and placed and widest>.95 and gait.lift.is_zero_approx(),
  "Caribou scoops twice over three planted hooves and returns to its stance")
 var scraped_while_moving := false
 for tick in 34:
  avatar.animate(.016,Vector3.FORWARD*.72,"LAND",false,"Wildlife_Display",1.18-.016*tick)
  scraped_while_moving = scraped_while_moving or gait.scraping
 expect(not scraped_while_moving,"Caribou interrupts ground scraping to move")


func check_cervid_jump(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.cervid
 expect(gait.lift.x>.22 and gait.contact<0,name+" flexes its front legs off the ground")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),.85)
 expect(gait.landed and gait.lift.is_zero_approx() and gait.voice.playing,name+" lands on the forefeet with a hoof sound")


func check_feline_pose(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.feline
 var supported := false
 for tick in 53:
  avatar.animate(.016,Vector3.FORWARD*.40,"LAND",false,"Wildlife_Display",.58)
  supported = supported or (gait.lift.length()>.035 and minf(gait.lift.x,gait.lift.z)<.0001)
 expect(supported and gait.crouch>.95 and gait.trunk.x<-.15,name+" lowers the chest without lifting the planted paw")
 for tick in 19:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(.125,.8,0.))
 expect(absf(gait.reach.x-gait.reach.y)>.12 and gait.crouch<.01,name+" alternates its front paws when swimming")


func check_lynx_attention(avatar: Wildlife) -> void:
 var lynx := avatar.imported.feline
 var duration: float = avatar.controls.gestures[1][1]
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Listen",duration)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Listen",duration-.21)
 expect(lynx.ear_swivel.y<-.54 and absf(lynx.ear_swivel.x)<.04 and lynx.listening.is_zero_approx(),
  "Canada lynx swivels the near ear before shifting its gaze")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Listen",duration-.60)
 expect(lynx.ear_swivel.x<-.26 and lynx.listening.x<-.27 and lynx.lift.is_zero_approx(),
  "Canada lynx follows with the other ear and turns its head over four planted paws")
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Listen",duration-.62)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Listen",duration-.66)
 expect(lynx.ear_swivel.is_zero_approx() and lynx.listening.is_zero_approx(),
  "Canada lynx cancels listening when it walks")
 var samples := PackedFloat32Array()
 var call_time := avatar.imported.sound_duration
 for elapsed: float in [.15,.484,.555,.74]:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",call_time-elapsed)
  var head: Vector3 = lynx.coat.get_shader_parameter(&"lynx_face")
  samples.append(head.z)
 expect(samples[0]>.24 and samples[1]==0. and samples[2]>.24 and samples[3]==0.,
  "Canada lynx opens its jaw with both audible notes and closes it in the gap")


func check_feline_jump(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.feline
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),.17)
 expect(gait.trunk.y<-.14 and gait.lift.is_zero_approx(),name+" compresses over the hind paws before the spring")
 avatar.animate(.016,Vector3.UP,"LAND",true,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),.23)
 expect(gait.reach.x>.20 and gait.reach.z<-.25,name+" reaches forward as the hind legs extend")
 avatar.animate(.016,Vector3.DOWN,"LAND",true,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),.78)
 expect(gait.reach.x>.20 and gait.lift.x<gait.lift.z,name+" reaches with the forepaws first on descent")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),.85)
 expect(gait.impact>.95 and gait.trunk.x<-.11 and gait.lift.x==0. and gait.voice.playing,
  name+" absorbs the landing over the front paws with a contact sound")


func check_mustelid_motion(avatar: Wildlife, name: String) -> void:
 var gait := avatar.imported.mustelid
 var speeds: Vector2 = gait.fit.speed
 var velocity := Vector3.FORWARD*(speeds.y+.25)*gait.mesh_scale*avatar.animal.scale.x
 var paired := false
 var flexed := false
 for tick in 54:
  avatar.animate(.016,velocity,"LAND",false,"",0.)
  var paws := gait.lift
  paired = paired or (paws.x>.04 and paws.y>.04 and paws.z<.001 and paws.w<.001)
  flexed = flexed or (gait.lope>.98 and gait.trunk.z>.032)
 expect(paired and flexed,name+" pairs its front paws and flexes its back into the lope")
 for tick in 30:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(.11,.95,0.),Callable(),0.,0.,.10)
 expect(absf(gait.reach.x-gait.reach.y)>.08 and gait.undulation<.01,name+" paddles alternately near the surface")
 if gait.fit.kind==2:
  expect(absf(gait.reach.x*.84-gait.reach.w)<.002 and absf(gait.reach.y*.84-gait.reach.z)<.002,
   name+" pairs its diagonal paws on the surface")
 for tick in 34:
  avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(.37,.95,0.),Callable(),0.,0.,.82)
 if gait.fit.kind==3:
  expect(gait.undulation>.8 and gait.tail.y>.16 and absf(gait.trunk.y)>.035 and gait.trim.x>.41,
   name+" levels its torso and shifts to a body and tail wave in deep water")
 else:
  expect(is_zero_approx(gait.undulation) and absf(gait.reach.x-gait.reach.y)>.1,name+" keeps paddling when submerged")
 for tick in 30:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(gait.swimming<.01 and gait.lift.is_zero_approx(),name+" settles its paws after leaving the water")
 if gait.bank_probe:
  check_mink_bank_probe(avatar)
 if gait.hunt:
  check_marten_hunt(avatar)
 if gait.fit.kind==3:
  check_otter_roll(avatar)


func check_marten_hunt(avatar: Wildlife) -> void:
 var gait := avatar.imported.mustelid
 var hunt := gait.hunt
 var duration: float = avatar.controls.feed_time
 var floor_y := gait.visual.to_global(Vector3(0.,gait.floor_y,0.)).y
 var ground := func(at: Vector3, _size: float) -> Dictionary:
  return {"position":Vector3(at.x,floor_y,at.z),"normal":Vector3.UP}
 var cues := PackedInt32Array()
 var audible := true
 var anchored := true
 var listening := false
 var reached := false
 var clearance := INF
 for tick in 100:
  var age := tick*.016
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-age,Vector4.ZERO,Vector3.ZERO,ground)
  anchored = anchored and is_zero_approx(gait.lift.z) and is_zero_approx(gait.lift.w)
  listening = listening or (hunt.ears.x>.22 and absf(hunt.head.y)>.25 and gait.lift.is_zero_approx())
  reached = reached or (gait.lift.x>.09 and gait.lift.y>.09 and gait.reach.x>.15 and gait.reach.y>.15)
  clearance = minf(clearance,hunt.muzzle_at().y-gait.floor_y)
  if hunt.contact>=0:
   cues.append(hunt.contact)
   var contact := hunt.paw_at(0).lerp(hunt.paw_at(1),.5) if hunt.contact==0 else hunt.paw_at(1)
   audible = audible and hunt.voice.playing and hunt.voice.global_position.distance_to(contact)<.003
 expect(cues==PackedInt32Array([0,1]) and audible and listening and reached and anchored and clearance>.048,
  "the marten listens, strikes with both forepaws, and steps back with positioned sounds")
 avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Feed",.072)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",.056)
 expect(hunt.age<0. and not hunt.voice.playing,"water interrupts the marten's land pounce")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var void_floor := func(_at: Vector3, _size: float) -> Dictionary:return {}
 for tick in 66:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-tick*.016,Vector4.ZERO,Vector3.ZERO,void_floor)
 expect(hunt.blocked and gait.reach.is_zero_approx() and not hunt.voice.playing,
  "the marten skips the strike when it cannot land on both forepaws")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var unit := gait.visual.global_basis.y.length()
 var raised := floor_y+.10*unit
 var shelf := func(at: Vector3, _size: float) -> Dictionary:
  return {"position":Vector3(at.x,raised,at.z),"normal":Vector3.UP}
 var landed := false
 for tick in 51:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-tick*.016,Vector4.ZERO,Vector3.ZERO,shelf)
  if hunt.contact==0:
   var muzzle_y := gait.visual.to_global(hunt.muzzle_at()).y
   landed = absf(hunt.paw_at(0).y-raised)<.003 and absf(hunt.paw_at(1).y-raised)<.003 and muzzle_y>raised+.048*unit
 expect(landed,"both marten paws land on a raised surface while the muzzle clears it")


func check_mink_bank_probe(avatar: Wildlife) -> void:
 var gait := avatar.imported.mustelid
 var bank := gait.bank_probe
 var duration := Wildlife.Catalog.Models.MustelidMotion.MinkBankProbe.TIME
 var base: float = bank.visual.to_global(Vector3(0.,gait.floor_y,0.)).y
 var unit: float = bank.visual.global_basis.y.length()
 var depths := []
 for rise: float in [0.,.12]:
  var hits := {}
  var low := INF
  var nose_min := INF
  var planted := true
  var floor_probe := func(at: Vector3, _size: float) -> Dictionary:
   return {"position":Vector3(at.x,base+rise*unit,at.z),"normal":Vector3.UP}
  for frame in 104:
   avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",maxf(0.,duration-frame*.016),
    Vector4.ZERO,Vector3.ZERO,floor_probe)
   planted = planted and gait.lift.y==0. and gait.lift.z==0. and gait.lift.w==0.
   if bank.contact>=0 and bank.voice.playing:hits[bank.contact] = bank.voice.position
   if bank.age>=0.:
    nose_min = minf(nose_min,bank.nose_at().y)
    low = minf(low,bank.nose_at().y-bank.nose_floor)
  expect(planted and low>=.046 and low<.09 and hits.size()==3 and
   hits[0].x<0. and hits[1].x>.075 and hits[2].x<-.09,
   "the mink braces one forepaw and sniffs at two positions clear of the sampled bank")
  depths.append(nose_min)
 expect(depths[1]>depths[0]+.10 and bank.head.is_zero_approx(),
  "the mink holds its nose higher over a raised bank and returns to its normal posture")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-.485)
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Feed",duration-.50)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-.92)
 expect(bank.age<0. and bank.contact<0 and not bank.voice.playing,
  "moving breaks off the mink's bank search")


func check_otter_roll(avatar: Wildlife) -> void:
 var gait := avatar.imported.mustelid
 var duration := Wildlife.Catalog.Models.MustelidMotion.ROLL_TIME
 var draft: float = avatar.swim_tuning.draft
 var shoulder_led := false
 var belly_up := false
 var splashes := []
 for tick in 82:
  var left := maxf(0.,duration-tick*.016)
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Display",left,
   Vector4.ZERO,Vector3(.15,.36,0.),Callable(),0.,0.,draft)
  var roll := gait.roll_pose
  shoulder_led = shoulder_led or roll.x-roll.y>.42 and roll.y>roll.z
  belly_up = belly_up or (absf(roll.y-PI)<.20 and gait.roll_tuck>.90 and gait.lift.x>.085)
  if gait.roll_contact>=0 and gait.roll_voice.playing:
   splashes.append(gait.roll_voice.global_position)
 expect(shoulder_led and belly_up and gait.roll_pose.is_zero_approx(),
  "the river otter leads the roll with its shoulders, tucks its feet and returns upright")
 expect(splashes.size()==2 and splashes[0].distance_to(splashes[1])>.17,
  "the river otter's surface roll splashes at the shoulder and then at the tail")
 gait.roll_voice.stop()
 var quiet_below := true
 for tick in 82:
  var left := maxf(0.,duration-tick*.016)
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Display",left,
   Vector4.ZERO,Vector3(.15,.36,0.),Callable(),0.,0.,draft+.45)
  quiet_below = quiet_below and not gait.roll_voice.playing
 expect(quiet_below,"the river otter rolls quietly below the surface")
 var valley := 0.
 for tick in 82:
  var left := maxf(0.,duration-tick*.016)
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",left)
  valley = maxf(gait.roll_pose.x,valley)
 expect(valley>.9 and valley<PI*.5 and gait.roll_pose.is_zero_approx(),
  "the river otter rubs its shoulder on the bank and returns to all four feet")


func check_waterfowl_stroke(avatar: Wildlife, name: String) -> void:
 var driver: Wildlife.Catalog.Models.WaterfowlStroke = avatar.imported.waterfowl if avatar.imported else avatar.rig.stroke
 for tail in [.22,.72]:
  for frame in 16:
   avatar.animate(.016,Vector3.FORWARD,"SWIM",false,"",0.,Vector4.ZERO,Vector3(tail,.93,0.))
  var push := int(tail>.4)
  var drive := driver.feet[push]
  var recovery := driver.feet[1-push]
  var tips := avatar.paddle_tips()
  expect(drive.w<.01 and recovery.w>.43 and tips[push].y<tips[1-push].y-.015 and is_equal_approx(driver.floating,1.),
   name+" opens one webbed foot and folds the other above it")
 var lifted := false
 for frame in 37:
  avatar.animate(.016,Vector3.FORWARD*.44,"LAND",false,"",0.)
  var first := driver.feet[0].y+driver.bank_extension
  var second := driver.feet[1].y+driver.bank_extension
  lifted = lifted or (driver.floating<.01 and minf(first,second)<.001 and maxf(first,second)>.024)
 expect(lifted and driver.floating<.01,name+" blends back to alternating plants on land")
 if avatar.rig.has("preening"):
  var preening: Wildlife.MallardPreening = avatar.rig.preening
  var spec := Wildlife.MallardPreening
  var played := false
  for frame in 40:
   avatar.animate(.016,Vector3.ZERO,"SWIM",false,spec.ACTION,spec.DURATION-(frame+1)*.016)
   played = played or preening.voice.playing
  expect(preening.weight>.98 and played and preening.voice.stream.get_length()>.08 and
   preening.voice.global_position.distance_to(preening.bill_position())<.015,name+" preens with quiet bill contact while afloat")
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,spec.ACTION,1.,Vector4.ZERO,Vector3(.2,.4,.6))
  expect(is_zero_approx(preening.weight) and not preening.voice.playing,name+" stops preening to upend")
 if avatar.rig.has("warning"):
  var warning: Wildlife.GooseWarning = avatar.rig.warning
  var spec := Wildlife.GooseWarning
  var base := warning.bill_local()
  var hiss := false
  var stretched := false
  var gape := false
  for frame in 49:
   avatar.animate(.016,Vector3.ZERO,"SWIM",false,spec.ACTION,spec.TIME-frame*.016)
   hiss = hiss or (warning.voice.playing and warning.voice.position.distance_to(warning.bill_local())<.002)
   var bill_at := warning.bill_local()
   stretched = stretched or (base.y-bill_at.y>.35 and bill_at.z-base.z>.32)
   gape = gape or warning.pose.z>.27
  expect(hiss and stretched and gape,name+" stretches its neck, parts its bill and hisses while afloat")
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,spec.ACTION,.45,Vector4.ZERO,Vector3(.2,.5,.6))
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,spec.ACTION,.43)
  expect(warning.pose.is_zero_approx() and not warning.voice.playing,
   name+" clears its warning pose and hiss after upending")


func check_arthropod_pose(avatar: Wildlife) -> void:
 var gait := avatar.imported.arthropod
 var name: String = avatar.profile.title
 var speed := gait.stride_meters*4.*avatar.animal.scale.x
 var active := {}
 var has_support := true
 for tick in 55:
  avatar.animate(.012,Vector3.FORWARD*speed,"LAND",false,"",0.)
  var raised := 0
  for leg in gait.lift.size():
   if gait.lift[leg]>.03:
    active[leg] = true
    raised += 1
  has_support = has_support and raised<=gait.fit.legs.size()
 var paired_feet: int = gait.fit.legs.size()*2-2 if avatar.imported.mantis else gait.fit.legs.size()*2
 expect(active.size()==paired_feet and has_support,name+" alternates measured legs with support through the cycle")
 for tick in 12:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(is_zero_approx(gait.moving) and gait.lift.count(0.0)==8,name+" settles every foot when it stops")
 if avatar.imported.mantis:
  check_mantis_strike(avatar)
  check_mantis_grooming(avatar)
 if avatar.imported.orb_spider:
  check_orb_spider(avatar)
 if avatar.imported.cicada:
  check_cicada(avatar)
 if gait.fit.kind==4:
  var duration := avatar.imported.sound_duration
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-.128)
  var lift_before := gait.lift[0]
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-.172)
  expect(lift_before>.16 and gait.lift[0]<.025 and gait.lift[1]<.025 and gait.lift[5]<.025,
   name+" lands its forefeet at the percussion pulse")
 if gait.spring!=Vector3.ZERO:
  var duration := avatar.imported.sound_duration
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-.026)
  var wings: Vector2 = gait.coat.get_shader_parameter(&"orthoptera_wings")
  var limbs: Vector4 = gait.coat.get_shader_parameter(&"orthoptera_spring")
  var grasshopper := gait.source=="green-grasshopper"
  expect((wings.is_zero_approx() and limbs.x>.12) if grasshopper else (wings.x>.6 and limbs.is_zero_approx()),
   name+" uses its fitted wings or hind legs for the audible note")
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
  wings = gait.coat.get_shader_parameter(&"orthoptera_wings")
  limbs = gait.coat.get_shader_parameter(&"orthoptera_spring")
  expect(wings.is_zero_approx() and limbs.is_zero_approx(),name+" releases the call pose at silence")


func check_squirrel(avatar: Wildlife) -> void:
 var driver := avatar.imported.squirrel
 var name: String = avatar.profile.title
 var arrays := driver.visual.mesh.surface_get_arrays(0)
 var travel_skin: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
 var weights: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM2]
 var soles := {}
 for i in range(0,weights.size(),4):
  if weights[i+1]>.71 and absf(travel_skin[i+1]-float(driver.fit.floor))<.087:
   soles[int(weights[i])] = true
 expect(soles.size()==4,name+" uses four fitted paws in the crouched source pose")
 var contacts := 0
 var located := false
 var speed := driver.model_scale*7.5*avatar.animal.scale.x
 for tick in 88:
  avatar.animate(.014,Vector3.FORWARD*speed,"LAND",false,"",0.)
  contacts |= driver.contact_mask
  if driver.contact_mask:
   for emitter in driver.stride_voices:
    for leg in 4:
     if (driver.contact_mask&(1<<leg))!=0 and emitter.playing:
      located = located or emitter.global_position.distance_to(driver.visual.to_global(driver.paw(leg)))<.0004
 expect(contacts==15 and located and driver.walking>.86 and driver.gait_blend>.88,
  name+" bounds across all four paws with sounds emitted from the contacts")
 for tick in 24:
  avatar.animate(.020,Vector3.ZERO,"LAND",true,"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),.68)
 expect(driver.airborne>.6 and driver.reach[0]>.29 and driver.reach[2]<-.07 and driver.contact_mask==0,
  name+" reaches the forepaws before the hind paws on approach and makes no airborne footfall")
 var previous := driver.snack_ticks
 var held := false
 for tick in 65:
  var left := float(avatar.controls.feed_time)-.022*tick
  avatar.animate(.022,Vector3.ZERO,"LAND",false,"Wildlife_Feed",left)
  held = held or (driver.walking<.1 and avatar.imported.food.food.visible)
 expect(held and driver.snack_ticks-previous>=2,name+" sits to hold food and times its gnaws")
 var sound := Wildlife.call_stream(avatar.controls.voice)
 if driver.source==driver.Fit.FOX:
  var chewing := driver.bite_voice.stream
  expect(sound.get_length()>.21 and chewing.get_length()<.13,name+" chatter has a distinct cue from its acorn bite")


func check_field_mouse(avatar: Wildlife) -> void:
 var mouse := avatar.imported.mouse
 var arrays := mouse.visual.mesh.surface_get_arrays(0)
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var pose: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM2]
 var paws := {}
 for i in points.size():
  if pose[i*4+1]>.72 and absf(points[i].y-mouse.Fit.SOLE)<.048:
   paws[int(pose[i*4])] = true
 expect(paws.size()==4 and mouse.visual.mesh.get_aabb().position.z< -1.62,
  "field mouse has four planted paws and its source tail trails the body")
 var contacts := 0
 var tail_swing := 0.
 for i in 65:
  avatar.animate(.016,Vector3.FORWARD*.43,"LAND",false,"",0.)
  contacts |= mouse.contact_mask
  tail_swing = maxf(tail_swing,mouse.tail.length())
 expect(contacts==15 and mouse.quick>.28 and tail_swing>.10,
  "field mouse quickens into a bound with its tail moving behind the paw cycle")
 for i in 22:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var first := mouse.bites
 var held := false
 var duration: float = avatar.controls.feed_time
 for i in 82:
  avatar.animate(.02,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-i*.02)
  held = held or (mouse.seed.visible and mouse.grip>.82 and mouse.upright>.78)
 expect(held and mouse.bites-first==2 and mouse.seed_voice.playing,
  "field mouse sits, brings the seed into both forepaws and makes two husk contacts")
 for i in 16:avatar.animate(.025,Vector3.ZERO,"LAND",false,"Wildlife_Display",.52)
 expect(mouse.upright>.77 and not mouse.seed.visible,"field mouse rises into the source lookout pose")
 for i in 16:avatar.animate(.025,Vector3.FORWARD*.46,"LAND",false,"",0.)
 expect(mouse.upright<.01 and mouse.pace>.53,"field mouse drops cleanly onto its four-paw stance")
 var call_length := avatar.imported.sound_duration
 var squeak := Wildlife.call_stream(avatar.controls.voice)
 expect(squeak.get_length()>.20 and squeak.get_length()<.26,
  "field mouse retains the three short squeaks in one phrase")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",call_length-.072)
 var muzzle: Vector4 = mouse.coat.get_shader_parameter(&"mouse_look")
 expect(muzzle.z>.16,"field mouse muzzle moves with the audible squeak")


func check_cicada(avatar: Wildlife) -> void:
 var driver := avatar.imported.cicada
 var mesh := driver.visual.mesh.surface_get_arrays(0)
 var points: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
 var skin: PackedFloat32Array = mesh[Mesh.ARRAY_CUSTOM0]
 var soles := {}
 for i in points.size():
  if skin[i*4+1]>.60 and absf(points[i].y-driver.Fit.SOLE)<.048:
   soles[int(skin[i*4])] = true
 expect(soles.size()==6,"cicada's six fitted tarsi reach the same level on the original body")
 var duration := avatar.imported.sound_duration
 avatar.animate(.025,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-.52)
 expect(driver.thorax>.55 and is_zero_approx(driver.opening) and driver.gait.lift.count(0.)==8,
  "cicada raises the abdomen for its audible buzz while all six legs and folded wings stay parked")
 var feed_time: float = avatar.controls.feed_time
 for tick in 20:
  avatar.animate(.018,Vector3.ZERO,"LAND",false,"Wildlife_Feed",feed_time-.48)
 var tip := driver.rostrum.transform*Vector3(0.,-.5,0.)
 expect(driver.probe>.98 and driver.rostrum.visible and absf(tip.y-driver.Fit.SOLE)<.005,
  "cicada extends its rostrum to the feeding surface")
 for tick in 28:
  avatar.animate(.022,Vector3.FORWARD*.83,"FLY",false,"",0.,Vector4(.26,-.13,.83,.0))
 var left := driver.panels[0]
 var right := driver.panels[1]
 expect(driver.opening>.92 and left.visible and right.visible and left.get_child_count()==2 and right.get_child_count()==2
  and left.get_node("Forewing").mesh.get_surface_count()==1 and not driver.rostrum.visible
  and absf(left.rotation.z+right.rotation.z)>.014,
  "cicada opens the source-textured forewings and coupled hindwings and biases its beating into a turn")
 for tick in 30:
  avatar.animate(.022,Vector3.ZERO,"LAND",false,"",0.)
 expect(is_zero_approx(driver.opening) and not left.visible and not right.visible,
  "cicada folds the wings on landing and settles onto its modeled feet")


func check_orb_spider(avatar: Wildlife) -> void:
 var spider := avatar.imported.orb_spider
 var data: PackedFloat32Array = spider.visual.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
 var feet := {}
 for i in range(0,data.size(),4):
  if data[i+1]>.9:feet[int(data[i])] = true
 expect(feet.size()==8,"garden spider retains eight separately weighted feet")
 var stream := Wildlife.call_stream(avatar.controls.voice) as AudioStreamWAV
 var onset := roundi(spider.PLAYER_LEAD*stream.mix_rate)
 var silent := true
 var ringing := false
 for i in range(0,onset+900):
  var sample := absi(stream.data.decode_s16(i*2))
  if i<onset:silent = silent and sample==0
  else:ringing = ringing or sample>500
 var duration := avatar.imported.sound_duration
 avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-spider.PLAYER_LEAD)
 expect(silent and ringing and spider.leg==4 and spider.lock>.97 and spider.thread.mesh.get_surface_count()==1,
  "garden spider reaches the silk before the pluck sounds")
 avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Display",1.18-.31)
 avatar.animate(.05,Vector3.ZERO,"LAND",false,"Wildlife_Display",1.18-.362)
 expect(spider.leg==0 and spider.lock>.9 and spider.tug_voice.playing
  and spider.tug_voice.position.is_equal_approx(spider.foot(0)+spider.displacement),
  "garden spider tugs with its other front foot and localizes its contact cue")
 avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Feed",avatar.controls.feed_time-.40)
 expect(spider.palps>.3 and spider.gait.lift.count(0.)==8 and spider.thread.mesh.get_surface_count()==0,
  "garden spider works the pedipalps for its bite while the walking feet stay planted")
 avatar.animate(.01,Vector3.ZERO,"LAND",false,"",0.)
 expect(is_zero_approx(spider.palps) and is_zero_approx(spider.lock),"garden spider releases silk and resets its mouth after actions")


func check_mantis_strike(avatar: Wildlife) -> void:
 var driver := avatar.imported.mantis
 var duration: float = avatar.controls.feed_time
 var cues := 0
 var peak := 0.
 var bit := false
 var held := true
 var states: PackedFloat32Array = driver.visual.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
 var tips := {}
 for i in range(0,states.size(),4):
  if states[i+1]>.82:tips[int(states[i])] = true
 expect(tips.size()==6,"mantis has six independently weighted limbs on the textured mesh")
 for tick in 108:
  avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-tick*.01)
  if driver.caught:
   cues += 1
   held = held and driver.grasp.playing and driver.grasp.position.z>.55
  peak = maxf(peak,driver.pose.y)
  held = held and driver.gait.lift.count(0.)==8
  bit = bit or (tick>44 and float(driver.coat.get_shader_parameter(&"mantis_mouth"))>.24)
 expect(peak>1.30 and held and cues==1 and bit,"mantis leads with a quick strike, sounds once, then returns to chew on planted feet")
 var call_duration := avatar.imported.sound_duration
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",call_duration-(Wildlife.Catalog.Insects.CONTACT_PHRASE_SPACING-.029))
 var raised := driver.gait.lift[5]>.1
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",call_duration-(Wildlife.Catalog.Insects.CONTACT_PHRASE_SPACING+.005))
 expect(raised and driver.gait.lift.count(0.)==8,"mantis lands its tapping foot at the contact pulse")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(absf(driver.pose.y)<.03 and not driver.grasp.playing,"mantis relaxes the strike to its folded rest pose")


func check_mantis_grooming(avatar: Wildlife) -> void:
 var mantis := avatar.imported.mantis
 var duration: float = avatar.controls.gestures[0][1]
 var sides: Array[float] = []
 var planted := true
 var at_mouth := true
 for tick in roundi(duration*100.):
  avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-tick*.01)
  planted = planted and mantis.gait.lift.count(0.)==8
  if mantis.brushed:
   sides.append(mantis.groom.x)
   var mouth: float = mantis.coat.get_shader_parameter(&"mantis_mouth")
   at_mouth = at_mouth and mouth>.10 and mantis.brush.playing
   at_mouth = at_mouth and mantis.tarsus_position().distance_to(mantis.mouth_position(mouth))<.038
   at_mouth = at_mouth and mantis.brush.position.distance_to(mantis.mouth_position(mouth))<.020
 expect(sides==[-1.,1.] and planted and at_mouth,"mantis cleans each foreleg once with four feet down and sounds at the mouth")
 var pcm: PackedByteArray = mantis.brush.stream.data
 var peak := 0
 for i in range(0,pcm.size(),2):
  peak = maxi(peak,absi(pcm.decode_s16(i)))
 expect(peak>1200 and pcm.decode_s16(0)==0 and pcm.decode_s16(pcm.size()-2)==0,
  "mantis foreleg brush emits a bounded, non-silent contact sample")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-.35)
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Display",duration-.37)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-1.22)
 expect(mantis.groom.is_zero_approx() and not mantis.brush.playing and not mantis.brushed,
  "walking cancels a grooming bout and it stays cancelled")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",duration-.35)
 avatar.animate(.016,Vector3.ZERO,"LAND",true,"Wildlife_Display",duration-.37)
 expect(mantis.groom.is_zero_approx() and not mantis.brush.playing,"leaving the perch releases the foreleg immediately")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)


func check_plant_feeding(avatar: Wildlife) -> void:
 var feeder := avatar.imported.plant_feeder
 var duration: float = avatar.controls.feed_time
 var hits := 0
 var strongest := 0.
 for tick in 80:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-.016*tick)
  strongest = maxf(strongest,feeder.probe if feeder.weevil else feeder.stylet_depth)
  if feeder.contact:
   hits += 1
   expect(feeder.voice.playing and feeder.voice.global_position.is_equal_approx(feeder.visual.to_global(feeder.contact_at)),
    avatar.profile.title+" has an audible aligned surface contact")
   if feeder.weevil:
    expect(feeder.acorn.visible and feeder.mouth.distance_to(feeder.acorn.position)<.44 and feeder.gait.lift.count(0.)==8,
     "Acorn weevil braces all six legs and rasps over the visible acorn")
   else:
    expect(feeder.stylet.visible and feeder.gait.lift.count(0.)==8,"Aphid feeds with planted legs and an extended stylet")
 expect(hits==(2 if feeder.weevil else 1) and strongest>.79,avatar.profile.title+" completes the fitted feeding cycle")
 if feeder.weevil:
  expect(not feeder.acorn.visible,"Acorn weevil clears the acorn after feeding")
 else:
  expect(not feeder.stylet.visible,"Aphid withdraws the stylet after feeding")
  var cue: float = avatar.imported.sound_duration
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",cue-.061)
  expect(feeder.kick<-.95 and feeder.gait.lift[2]>.30 and feeder.gait.lift.count(0.)==7,
   "Aphid kicks with one rear leg while holding the other feet still")


func check_insect_jump(avatar: Wildlife) -> void:
 var coat := avatar.imported.arthropod.coat
 var name: String = avatar.profile.title
 var stages: Array[Vector4] = []
 for stage in [[.17,false],[.23,true],[.50,true],[.82,true],[.87,false],[0.,false]]:
  avatar.animate(.016,Vector3.ZERO,"LAND",stage[1],"",0.,Vector4.ZERO,Vector3.ZERO,Callable(),stage[0])
  stages.append(coat.get_shader_parameter(&"orthoptera_spring"))
 expect(stages[0].y<-.16 and stages[1].y>.45 and stages[2].y<-.08 and stages[3].z>.9 and
  stages[4].w>.04 and stages[5].is_zero_approx(),name+" cocks, extends, tucks, and reaches in the player jump")


func check_monarch(avatar: Wildlife) -> void:
 var driver := avatar.imported.insect
 var fit = driver.monarch
 var duration: float = avatar.controls.feed_time
 expect(fit.legs.size()==6 and fit.antennae.size()==2 and fit.reach<.05,
  "Monarch mounts its clubbed antennae, four walking legs, brush legs and coiled proboscis")
 var target: Vector3 = fit.model.to_global(Vector3(0.,.477,-.259))
 fit.nectar_target = target
 for tick in 29:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-tick*.016)
 expect(fit.reach>.95 and fit.grip>.96 and fit.model.to_global(fit.tip).distance_to(target)<.009,
  "Monarch extends its proboscis to a nectar target on planted tarsi")
 for tick in 15:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",.57)
 expect(fit.reach<.05 and driver.wing_pose.x<.33,"Monarch recoils its proboscis and opens the wings to bask")


func check_beetle(avatar: Wildlife) -> void:
 var beetle := avatar.imported.beetle
 var title: String = avatar.profile.title
 for tick in 24:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(beetle.visual.get_meta("source_model")==avatar.profile.source and beetle.covers.size()==2
  and avatar.imported.wings.is_empty() and not beetle.shoulders[0].visible,title+" rests with its original textured covers closed")
 if beetle.source==beetle.JEWEL_BEETLE:
  var shell := beetle.covers[0].material_override as StandardMaterial3D
  expect(shell.metallic>.25 and avatar.controls.diet==&"WhiteTailedDeer",title+" retains a metallic coat and eats leafy shoots")
  for tick in 13:avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",.59)
  expect(beetle.defense>.96 and float(beetle.coat.get_shader_parameter("beetle_feeler_tuck"))>.96
   and is_zero_approx(beetle.cover_open),title+" retracts feet and antennae with the wing cases closed")
  for tick in 13:avatar.animate(.016,Vector3.FORWARD,"LAND",false,"Wildlife_Display",.59)
  expect(beetle.defense<.01,title+" releases the tuck to walk")
 avatar.animate(.035,Vector3.FORWARD,"FLY",true,"",0.)
 expect(beetle.cover_open>.18 and is_zero_approx(beetle.spread),title+" opens the covers before deploying its hindwings")
 var split := 0.
 var least := INF
 var most := -INF
 for tick in 29:
  avatar.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(.27,0.,.83,0.))
  split = maxf(split,absf(beetle.stroke.x-beetle.stroke.y))
  least = minf(least,beetle.stroke.x)
  most = maxf(most,beetle.stroke.x)
 var stream := beetle.voice.stream as AudioStreamWAV
 expect(beetle.extension>.98 and split>.15 and most-least>1.05
  and float(beetle.coat.get_shader_parameter("beetle_tuck"))>.98,title+" beats its opened hindwings and tucks its feet")
 expect(beetle.voice.playing and beetle.voice.level>.8 and stream.loop_mode==AudioStreamWAV.LOOP_FORWARD
  and beetle.voice.source==beetle.fit.sound and stream.data.count(0)<stream.data.size(),title+" has its own flight buzz")
 for tick in 4:avatar.animate(.035,Vector3.ZERO,"LAND",false,"",0.)
 expect(beetle.cover_open>.93 and beetle.extension<.43,title+" folds the tips before closing the covers")
 for tick in 21:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(is_zero_approx(beetle.cover_open) and not beetle.shoulders[1].visible and not beetle.voice.playing,
  title+" parks the wings without buzzing")

func check_honey_bee_pollen(pilot: FrogPilot) -> void:
 const Pollen := Wildlife.Catalog.InsectFlight.HoneyPollen
 var avatar := pilot.animal_avatar
 var insect := avatar.imported.insect
 var pollen := insect.pollen
 expect(pollen.loose.x>.20 and pollen.loose.y>.20 and pollen.load.is_zero_approx(),
  "a successful honey bee flower visit gives it loose pollen")
 avatar.gesture_index = 1
 action(pilot,KEY_G,JOY_BUTTON_B)
 expect(pilot.action_name==Pollen.ACTION,"the honey bee has a separately mapped pollen-packing gesture")
 avatar.animate(.025,Vector3.ZERO,"LAND",false,pilot.action_name,pilot.action_timer)
 expect(pollen.age<0. and pollen.load.is_zero_approx(),"the honey bee starts packing after takeoff")
 var pressed: Array[int] = []
 var swept := false
 for tick in 72:
  avatar.animate(.016,Vector3.ZERO,"FLY",true,pilot.action_name,Pollen.TIME-.016*tick,Vector4(0.,0.,1.,0.))
  if pollen.stamped>=0:pressed.append(pollen.stamped)
  swept = swept or (pollen.press.x>.78 and pollen.press.y>.25) or (pollen.press.y>.78 and pollen.press.x>.25)
 var left := pollen.pellets[0]
 var right := pollen.pellets[1]
 expect(pressed==[0,1,0,1] and swept and pollen.load.is_equal_approx(Vector2.ONE*Pollen.PORTION)
  and pollen.loose.is_zero_approx() and insect.drive>.94,
  "the honey bee alternates hind-leg presses as both loads grow in flight")
 expect(left.visible and right.visible and left.get_parent()==insect.pollen.visual and right.get_parent()==insect.pollen.visual
  and left.position.x<-.38 and right.position.x>.38,
  "both pollen loads stay attached to opposite hind legs")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(pollen.press.is_zero_approx() and left.visible and right.visible,"landing ends the presses and leaves the cargo attached")


func check_insect_pose(avatar: Wildlife) -> void:
 var insect := avatar.imported.insect
 var name: String = avatar.profile.title
 for tick in 25:
  avatar.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(.25,.04,.85,.0))
 var left: Vector4 = insect.coat.get_shader_parameter("insect_left")
 var right: Vector4 = insect.coat.get_shader_parameter("insect_right")
 expect(insect.drive>.90 and absf(left.z-right.z)>.23,name+" changes each wing's sweep while banking")
 if insect.source==insect.MOTH:
  var tail: Vector3 = insect.coat.get_shader_parameter("luna_tail_motion")
  var delay := 0.
  var active := true
  for tick in 7:
   avatar.animate(.023,Vector3.FORWARD,"FLY",true,"",0.,Vector4(.20,.04,.85,0.))
   var next: Vector3 = insect.coat.get_shader_parameter("luna_tail_motion")
   active = active and next.y>.90 and absf(angle_difference(tail.x,next.x))>.6
   delay = maxf(delay,absf(insect.wing_pose.x-insect.wing_pose.y))
   tail = next
  expect(active and delay>.24,name+" drives the original tails with a delayed hindwing stroke")
 for tick in 15:
  avatar.animate(.016,Vector3.FORWARD*.25,"FLY",true,"",0.,Vector4(.0,.07,.45,.94))
 var reach: Vector4 = insect.coat.get_shader_parameter("insect_limbs")
 expect(reach.x>.78 and reach.y>.70,name+" reaches for the landing surface")
 if insect.source==insect.MOTH:
  var tail: Vector3 = insect.coat.get_shader_parameter("luna_tail_motion")
  expect(tail.y<.40,name+" lets its tail flex subside as its feet reach the surface")
 for tick in 32:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var parked: Vector4 = insect.coat.get_shader_parameter("insect_left")
 expect(insect.drive<.001 and absf(parked.x-float(insect.fit.rest))<.02
  and absf(parked.z-float(insect.fit.park))<.02,name+" settles into its resting wing pose")


func check_bluebird_preen(avatar: Wildlife) -> void:
 const Preen := Wildlife.Catalog.Models.GroundBirdMotion.BluebirdPreen
 var bird := avatar.imported.ground_bird
 var motion := bird.bluebird_preen
 var brushed := 0
 var stayed := true
 for tick in 98:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,Preen.ACTION,Preen.TIME-.016*tick)
  stayed = stayed and bird.left.is_zero_approx() and bird.right.is_zero_approx()
  if motion.brushed:
   brushed += 1
   var shoulder := Vector3(Preen.SHOULDER.x*motion.side,Preen.SHOULDER.y,Preen.SHOULDER.z)
   stayed = stayed and bird.bill.distance_to(shoulder)<.034
   stayed = stayed and motion.voice.playing and motion.voice.position.distance_to(bird.bill)<.001
 expect(stayed and brushed==2 and is_zero_approx(motion.amount),
  "Eastern bluebird makes two feather contacts from the original bill while its feet stay planted")
 var pcm: PackedByteArray = motion.voice.stream.data
 var peak := 0
 for i in range(0,pcm.size(),2):peak = maxi(peak,absi(pcm.decode_s16(i)))
 expect(peak>1000,"Eastern bluebird has an audible feather brush")
 var first_side: float = motion.side
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,Preen.ACTION,Preen.TIME)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,Preen.ACTION,Preen.TIME-.55)
 expect(motion.side==-first_side and motion.amount>.95,"Eastern bluebird turns to the other shoulder on the next bout")
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,Preen.ACTION,Preen.TIME-.57)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,Preen.ACTION,Preen.TIME-.96)
 expect(is_zero_approx(motion.amount) and not motion.voice.playing and not motion.brushed,
  "movement interrupts the preen and silences the feather brush")


func check_catfish_rasp(avatar: Wildlife) -> void:
 const Rasp := Wildlife.Catalog.Fish.Swim.Catfish
 var coat := avatar.imported.fish.coat
 var voice := Wildlife.call_stream(Rasp.SOURCE) as AudioStreamWAV
 var duration := voice.get_length()
 var pcm := voice.data
 var matched := true
 var voiced := true
 for pulse: Vector3 in Rasp.PULSES:
  avatar.animate(.001,Vector3.ZERO,"SWIM",false,"Wildlife_Call",duration-pulse.x+.003)
  var earlier: float = coat.get_shader_parameter(&"pectoral_sweep")
  avatar.animate(.009,Vector3.ZERO,"SWIM",false,"Wildlife_Call",duration-pulse.x-.006)
  var later: float = coat.get_shader_parameter(&"pectoral_sweep")
  var peak := 0
  var start := roundi(pulse.x*voice.mix_rate)
  for i in range(start,start+roundi(pulse.y*voice.mix_rate)):
   peak = maxi(peak,absi(pcm.decode_s16(i*2)))
  matched = matched and later>earlier+.10 and is_zero_approx(float(coat.get_shader_parameter(&"fish_gape")))
  voiced = voiced and peak>1600 and pcm.decode_s16((start-18)*2)==0
 expect(matched and voiced and voice==Rasp.sound(),"catfish advances its pectoral spine with the audible pulses")
 avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Call",duration-.355)
 var folding: float = coat.get_shader_parameter(&"pectoral_sweep")
 avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Call",duration-.459)
 expect(folding>.25 and folding<.70 and is_zero_approx(float(coat.get_shader_parameter(&"pectoral_sweep")))
  and pcm.decode_s16(roundi(.355*voice.mix_rate)*2)==0,
  "catfish folds the fin in silence after the forward rasp")


func check_fish_pose(avatar: Wildlife) -> void:
 var original := avatar.rotation
 var name: String = avatar.profile.title
 var swimmer := avatar.imported.fish
 var fast: float = avatar.profile.aquatic.speed*.86*avatar.animal.scale.x
 var slow_span := 0.
 var fast_span := 0.
 for tick in 92:
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"",0.)
  if tick>=52:slow_span = maxf(slow_span,absf(swimmer.centerline[-1].x))
 for tick in 92:
  avatar.animate(.016,Vector3.FORWARD*fast,"SWIM",false,"",0.)
  if tick>=52:fast_span = maxf(fast_span,absf(swimmer.centerline[-1].x))
 expect(fast_span>slow_span+.052,name+" uses stronger tail strokes at swimming speed")
 for tick in 32:
  avatar.rotate_y(.035)
  avatar.animate(.016,Vector3.FORWARD*fast*.41,"SWIM",false,"",0.)
 expect(absf(swimmer.turn)>.18 and absf(swimmer.fin_angles.x-swimmer.fin_angles.y)>.083,
  name+" drives its inner and outer fins differently in a turn")
 avatar.rotation = original
 var eye := avatar.to_local(avatar.camera_eye())
 expect(eye.y<float(avatar.swim_tuning.draft),name+" puts its first-person view below the surface")
 for tick in 11:
  avatar.animate(.016,Vector3.FORWARD*fast,"SWIM",false,"Wildlife_Burst",.52-.016*tick)
 expect(swimmer.burst_time<.21 and swimmer.was_bursting,name+" starts a separate tail burst")
 if swimmer.source==Wildlife.Catalog.Fish.Swim.Catfish.SOURCE:check_catfish_rasp(avatar)
 if swimmer.source==Wildlife.Catalog.Fish.Swim.BASS:
  var duration := Wildlife.Catalog.Fish.Swim.BASS_FEED_TIME
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Feed",duration-.115)
  var early: float = swimmer.coat.get_shader_parameter("fish_gape")
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Feed",duration-.250)
  var opened: float = swimmer.coat.get_shader_parameter("fish_gape")
  var draw: Vector2 = swimmer.coat.get_shader_parameter("bass_suction")
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Feed",duration-.326)
  var flare: Vector2 = swimmer.coat.get_shader_parameter("bass_suction")
  expect(is_zero_approx(early) and opened>.80 and draw.x>draw.y+.22 and flare.y>.90,
   "Bass drives forward before the jaws open, then expands its throat and gill covers")
  avatar.animate(.016,Vector3.ZERO,"SWIM",false,"Wildlife_Feed",duration-.54)
  expect(is_zero_approx(float(swimmer.coat.get_shader_parameter("fish_gape")))
   and Vector2(swimmer.coat.get_shader_parameter("bass_suction")).is_zero_approx(),
   "Bass closes its jaws and gill covers after the strike")


func check_small_bird_pose(avatar: Wildlife, name: String) -> void:
 var bird := avatar.imported.small_bird
 var hummingbird: bool = bird.fit.kind==2
 var movement := Vector3.FORWARD*float(avatar.profile.flight.cruise)*avatar.animal.scale.x*.49
 var high := -INF
 var low := INF
 var elastic := Vector2(INF,-INF)
 for tick in 54:
  avatar.animate(.016,movement,"FLY",true,"",0.,Vector4(.28,.0,.79,.0))
  if tick>27:
   high = maxf(high,bird.left.w)
   low = minf(low,bird.left.w)
   elastic.x = minf(elastic.x,bird.left.z)
   elastic.y = maxf(elastic.y,bird.left.z)
 _check_small_bird_hover(avatar,name)
 expect(bird.left.distance_to(bird.right)>.19 and bird.tail.x>.36 and bird.drive>.99,
  name+" banks with asymmetric strokes and spreads the tail")
 if hummingbird:
  expect(high>.58 and low<-.58,name+" reverses wing pitch between hover half strokes")
 else:
  expect(elastic.y-elastic.x>.22,name+" folds its outer wings on recovery")
 for tick in 29:
  avatar.animate(.016,movement*.22,"FLY",true,"",0.,Vector4(.0,.14,.43,1.))
 var tuck: Vector4 = bird.coat.get_shader_parameter(&"small_bird_action")
 expect(tuck.y<.14 and bird.tail.x>.62,name+" extends its toes and fans the tail before landing")
 for tick in 34:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 tuck = bird.coat.get_shader_parameter(&"small_bird_action")
 var foot := avatar.animal.transform*bird.footing()
 expect(tuck.x>.99 and absf(foot.y)<.006 and (not hummingbird or not avatar.imported.flight_hum.playing),
  name+" folds the original wings at its fitted footing")


func _check_small_bird_hover(avatar: Wildlife, name: String) -> void:
 if avatar.imported.small_bird.fit.kind==2:
  var hum := avatar.imported.flight_hum
  expect(hum.playing and hum.flight_gain>.97 and hum.stream.loop_mode!=AudioStreamWAV.LOOP_DISABLED,
   name+" plays the continuous wing hum in flight")


func check_diamondback_pose(avatar: Wildlife) -> void:
 var snake := avatar.imported.diamondback
 for tick in 45:
  avatar.animate(.016,Vector3.FORWARD*.49,"LAND",false,"",0.)
 var bounds := snake.traveler.mesh.get_aabb()
 expect(snake.extent>.95 and snake.effort>.95 and bounds.size.z>4.8 and bounds.size.y<.7,
  "Eastern diamondback extends its original head, skin and rattle for a grounded crawl")
 for tick in 32:
  avatar.animate(.016,Vector3.FORWARD*.048,"LAND",false,"",0.)
 expect(snake.extent>.998 and snake.effort<.38,
  "Eastern diamondback stays fully extended at a slow crawl")
 for tick in 40:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",1.56-.016*tick)
 expect(snake.extent<.04 and snake.state.w>.95 and snake.visible_shake.length()>.20 and not snake.traveler.visible,
  "Eastern diamondback settles into a coil and shakes the tail with its warning cue")
 for tick in 55:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",1.36-.016*tick)
 expect(snake.action.z>.67 and snake.state.w==0.,
  "Eastern diamondback swallows and keeps the warning cue quiet")


func check_soil_pose(avatar: Wildlife) -> void:
 var soil := avatar.imported.soil
 var anchors := {}
 for tick in 56:
  avatar.animate(.016,Vector3.FORWARD*.44,"LAND",false,"",0.)
  if soil.contact>=0:anchors[soil.contact] = true
 expect(soil.phase>0. and soil.effort>.96,"Soil crawler motion follows travel")
 if soil.source==Wildlife.Catalog.Models.SoilMotion.WORM:
  var bounds := soil.visual.mesh.get_aabb()
  expect(bounds.size.z>1.85 and bounds.size.x<.21 and anchors.size()==2 and soil.voice.playing,
   "Earthworm follows the straightened source rings and sounds contacts at both anchors")
 for tick in 24:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var rasp := 0
 var reach := 0.
 for tick in 66:
  var left: float = float(avatar.controls.feed_time)-tick*.016
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",left)
  reach = maxf(reach,soil.graze)
  if soil.contact>=0:
   rasp += 1
   expect(soil.voice.playing and soil.voice.global_position.is_equal_approx(soil.visual.to_global(soil.tone_point)),
    "Garden snail rasps at the lowered mouth")
 if soil.source==Wildlife.Catalog.Models.SoilMotion.SNAIL:
  expect(rasp==2 and reach>.90,"Garden snail alternates two rasps while stationary")
 else:
  expect(rasp==0 and reach>.92 and not soil.voice.playing,"Earthworm probes the litter with its leading tip")
 for tick in 29:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Display",1.18-tick*.016)
 expect(soil.retract>.95,"Soil crawler contracts from the gesture")
 if soil.source==Wildlife.Catalog.Models.SoilMotion.SNAIL:
  expect(soil.feelers.is_equal_approx(Vector2.ONE) and soil.state.w>.95,
   "Garden snail retracts both stalks before withdrawing its head")
 for tick in 45:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(is_zero_approx(soil.retract) and is_zero_approx(soil.effort),"Soil crawler returns to its settled pose")


func check_screech_owl_conceal(avatar: Wildlife) -> void:
 const OwlMotion := Wildlife.Catalog.OwlMotion
 var owl := avatar.imported.owl
 var resting_tufts := owl.tufts
 var foot := owl.toe_point(0)
 for tick in 34:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,OwlMotion.CONCEAL_ACTION,OwlMotion.CONCEAL_TIME-.016*tick)
 var shape: Vector3 = owl.coat.get_shader_parameter(&"owl_conceal")
 expect(shape.x>.95 and shape.y>.95 and absf(shape.z)>.25 and owl.tufts>resting_tufts+.85
  and owl.toe_point(0).is_equal_approx(foot) and owl.contact<0,
  "Eastern screech owl narrows its eyes and raises its feather tufts above a planted stance")
 avatar.animate(.016,Vector3.FORWARD,"LAND",false,OwlMotion.CONCEAL_ACTION,1.52)
 avatar.animate(.016,Vector3.ZERO,"LAND",false,OwlMotion.CONCEAL_ACTION,1.45)
 expect(is_zero_approx(owl.conceal),"walking interrupts the camouflage stance")
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 for tick in 32:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,OwlMotion.CONCEAL_ACTION,OwlMotion.CONCEAL_TIME-.016*tick)
 avatar.animate(.016,Vector3.ZERO,"FLY",true,OwlMotion.CONCEAL_ACTION,1.55)
 expect(is_zero_approx(owl.conceal),"takeoff immediately clears the camouflage stance")
 for tick in 24:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)


func check_owl_pose(avatar: Wildlife, name: String) -> void:
 var owl := avatar.imported.owl
 var barn := owl.species==Wildlife.Catalog.OwlMotion.BARN
 var limits := Vector2.ZERO
 var gesture: Array = avatar.controls.gestures[0]
 for tick in 24:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 for tick in 67:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,gesture[0],float(gesture[1])-.016*tick)
  limits.x = minf(limits.x,owl.head.y)
  limits.y = maxf(limits.y,owl.head.y)
  if tick==17:
   expect(owl.talons==[Vector3.ZERO,Vector3.ZERO] and owl.coat.get_shader_parameter(&"owl_head")==owl.head,
    name+" turns the fitted head over stationary talons")
 expect(limits.x<-1.15 and limits.y>1.15,name+" scans to both sides")
 var contacts := Vector2i.ZERO
 for tick in 82:
  avatar.animate(.016,Vector3.FORWARD*.72,"LAND",false,"",0.)
  if owl.contact==0:contacts.x += 1
  if owl.contact==1:contacts.y += 1
 expect(contacts.x>0 and contacts.y>0 and owl.voice.stream.get_length()>.02,
  name+" alternates talon contacts with a dry step cue")
 for tick in 24:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 var bites := 0
 var reach := 0.0
 for tick in 81:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Feed",Wildlife.Catalog.OwlMotion.FEED_TIME-.016*tick)
  reach = maxf(reach,owl.torso.x)
  if owl.biting:
   bites += 1
   expect(owl.meal_node.visible and owl.bite_voice.playing and owl.mouth.distance_to(owl.meal_node.position)<.19,
    name+" bill meets the visible morsel on the contact cue")
 expect(reach>.51 and bites==(1 if barn else 2) and not owl.meal_node.visible,
  name+" uses its feeding sequence and clears the morsel")
 for tick in 24:
  avatar.animate(.016,Vector3.FORWARD*.7,"FLY",true,"",0.,Vector4(.05,.12,.78,0.))
 var airborne := owl.toe_point(0)
 for tick in 16:
  avatar.animate(.016,Vector3.FORWARD*.3,"FLY",true,"",0.,Vector4(0.,.14,.49,1.))
 expect(airborne.y>owl.toe_point(0).y+.17 and owl.toe_point(0).z>airborne.z+.20,
  name+" reaches forward with its talons on approach")
 for tick in 24:
  avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 expect(owl.talons==[Vector3.ZERO,Vector3.ZERO],name+" finishes on its fitted stance")


func check_falcon_perch(avatar: Wildlife, name: String) -> void:
 var falcon := avatar.imported.falcon
 var contacts := 0
 var farthest := 0.
 var start := avatar.imported.root.position
 for tick in range(130):
  var left := float(avatar.controls.feed_time)-tick*.01
  avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Feed",left)
  if falcon.jaw_hit:
   contacts += 1
   farthest = maxf(farthest,falcon.mouth.distance_to(falcon.morsel.position))
 expect(contacts==2 and farthest<.036 and falcon.foley.playing,name+" uses two fitted bill contacts with close feeding audio")
 expect(not falcon.morsel.visible and falcon.foot==Vector2.ZERO and avatar.imported.root.position.is_equal_approx(start),
  name+" releases the morsel and settles on the original footing")
 var duration := avatar.imported.sound_duration
 avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-.04)
 var voiced := falcon.pose.z
 avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Call",duration-.15)
 expect(voiced>.036 and falcon.pose.z<.001,name+" opens the bill on the note and closes it between notes")
 avatar.animate(.01,Vector3.ZERO,"FLY",true,"Wildlife_Feed",float(avatar.controls.feed_time)-.49)
 expect(not falcon.morsel.visible and falcon.foot==Vector2.ZERO,name+" clears its ground meal in flight")


func check_raptor_pose(avatar: Wildlife) -> void:
 var raptor := avatar.imported.raptor
 var name: String = avatar.profile.title
 var speed: float = avatar.profile.flight.cruise*avatar.animal.scale.x*.94
 var movement := Vector3.FORWARD*speed
 for tick in 32:
  avatar.animate(.016,movement,"FLY",true,"",0.,Vector4(.24,.0,.76,.0))
 var tuck: Vector2 = raptor.coat.get_shader_parameter("raptor_talons")
 var tail: Vector2 = raptor.coat.get_shader_parameter("raptor_tail")
 expect(tuck.x>.95 and absf(tail.x)>.08,name+" retracts its talons and steers with the tail")
 if raptor.shoulders.is_empty():
  var stroke: Vector4 = raptor.coat.get_shader_parameter("raptor_wing")
  expect(raptor.coat.get_shader_parameter("raptor_native_wings") and stroke.w<.05,
   name+" spreads the wings in its source mesh")
 else:
  expect(raptor.shoulders.size()==2 and raptor.wrists.size()==2 and raptor.shoulders[0].visible,
   name+" deploys flight feathers from both shoulders")
  var wrist := raptor.wrists[0].basis
  for tick in 7:avatar.animate(.016,movement,"FLY",true,"",0.,Vector4(.24,.0,.76,.0))
  expect(not wrist.is_equal_approx(raptor.wrists[0].basis),name+" bends the wrist during the stroke")
 if raptor.source=="peregrine-falcon":
  for tick in 24:
   avatar.animate(.016,movement,"FLY",true,"",0.,Vector4(.0,-.29,.79,.0))
  expect(raptor.reef>.92 and raptor.spread<.70,name+" draws its wings in during a fast descent")
 for tick in 25:
  avatar.animate(.016,movement*.28,"FLY",true,"",0.,Vector4(.0,.14,.49,1.))
 tuck = raptor.coat.get_shader_parameter("raptor_talons")
 tail = raptor.coat.get_shader_parameter("raptor_tail")
 expect(tuck.x<.10 and tuck.y>.95 and tail.y>.40,name+" extends talons and fans its tail before landing")
 for tick in 26:avatar.animate(.016,Vector3.ZERO,"LAND",false,"",0.)
 if raptor.shoulders.is_empty():
  var folded: Vector4 = raptor.coat.get_shader_parameter("raptor_wing")
  expect(folded.w>.97,name+" folds the original wings when grounded")
 else:
  expect(not raptor.shoulders[0].visible and raptor.body.transform.is_equal_approx(raptor.bind_pose),
   name+" settles back onto the original perched model")


func check_kingfisher(avatar: Wildlife, name: String) -> void:
 var bird: Wildlife.KingfisherMotion = avatar.rig.kingfisher
 var duration := Wildlife.KingfisherMotion.FISH_TIME
 var taps := 0
 for tick in 141:
  avatar.animate(.01,Vector3.ZERO,"LAND",false,"Wildlife_Feed",duration-tick*.01)
  if bird.contact:taps += 1
 expect(taps==2 and bird.knock.playing and not bird.morsel.visible,name+" taps its fish twice and swallows")
 var note := Wildlife.KingfisherMotion.voice().get_length()
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",note-.027)
 var open := bird.pose.w
 avatar.animate(.016,Vector3.ZERO,"LAND",false,"Wildlife_Call",note-.062)
 expect(open>.14 and bird.pose.w<.01,name+" moves its bill on the rattle and closes it between bursts")
 for index in 14:
  avatar.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(0.,-.37,.77,0.))
 expect(bird.spread<.20 and not bird.morsel.visible,name+" folds its wings into the plunge")
 for index in 12:
  avatar.animate(.016,Vector3.FORWARD,"FLY",true,"",0.,Vector4(0.,.16,.67,1.))
 expect(bird.spread>.95 and bird.wings[0].visible,name+" opens its remiges for approach")


func check_aerial_meal(pilot: FrogPilot) -> void:
 var kind: StringName = pilot.animal_avatar.profile.id
 var hunt: Dictionary = Wildlife.AERIAL_HUNTS[kind]
 var hunter = pilot.animal_avatar.rig[hunt.rig]
 var pet_name := pilot.character_name()
 var fly: Dictionary = pilot.woodland.flies[0]
 var original: Vector3 = fly.node.global_position
 var visible: bool = fly.node.visible
 var respawn: float = fly.respawn
 var before: int = pilot.meals.get(kind,0)
 var frog_score: int = pilot.flies_caught
 pilot.reset_position(Vector3(.18,2.25,.41))
 pilot.take_off()
 var capture := pilot._aerial_basket(hunt)
 fly.respawn = 0.
 fly.node.global_position = capture
 expect(pilot.fly_target()==0 and pilot.food_score().contains("F / Y"),pet_name+" senses a live fly in reach while on the wing")
 action(pilot,KEY_F,JOY_BUTTON_Y)
 var left := float(hunt.impact)-.008
 fly.node.global_position = capture+Vector3.RIGHT*.46
 pilot.action_timer = left
 pilot._catch_update(.016)
 expect(fly.respawn==0. and not hunter.caught,pet_name+" misses when the fly leaves reach before the scoop")
 fly.node.global_position = capture
 action(pilot,KEY_F,JOY_BUTTON_Y)
 pilot.action_timer = left
 pilot._catch_update(.016)
 pilot.animal_avatar.animate(.016,Vector3.ZERO,"FLY",true,pilot.action_name,left,Vector4(0.,0.,.38,0.))
 expect(fly.respawn>0. and not fly.node.visible and hunter.prey.visible and
  pilot.meals.get(kind,0)==before+1 and pilot.flies_caught==frog_score,
  pet_name+" takes one fly and carries it in its basket on its own score")
 fly.respawn = respawn
 fly.node.global_position = original
 fly.node.visible = visible


func check_meal(pilot: FrogPilot) -> void:
 var a := pilot.animal_avatar
 var kind: StringName = a.profile.id
 var diet: StringName = a.controls.get("diet",kind)
 var forage := pilot.woodland.forage
 if Wildlife.AERIAL_HUNTS.has(kind):
  check_aerial_meal(pilot)
  return
 if diet==&"" and kind==&"cecropia-moth":
  var timers := forage.timers.duplicate()
  action(pilot,KEY_F,JOY_BUTTON_Y)
  var driver := a.imported.insect
  var faces: PackedVector3Array = a.rig.model.mesh.get_faces()
  var closed := 0
  for side in [-1.,1.]:
   var top := Vector3(side*.305,-.078,.19)
   var bottom := Vector3(side*.305,-.078,.04)
   for i in range(0,faces.size(),3):
    if Geometry3D.segment_intersects_triangle(top,bottom,faces[i],faces[i+1],faces[i+2])!=null:
     closed += 1
     break
  expect(closed==2,"Opaque Cecropia scales cover both source wing windows")
  var least := INF
  var most := -INF
  var rustle := false
  for tick in 38:
   a.animate(.016,Vector3.ZERO,"LAND",false,pilot.action_name,pilot.action_timer-.016*tick)
   least = minf(least,driver.wing_pose.x)
   most = maxf(most,driver.wing_pose.x)
   rustle = rustle or a.imported.insect_foley.playing
  expect(driver.cecropia.warmth>.78 and driver.cecropia.grip>.99 and most-least>.19 and rustle,
   "Cecropia vibrates its wings and sounds the warm-up over planted tarsi")
  expect(driver.cecropia.legs.size()==6 and driver.cecropia.antennae.size()==2 and pilot.food_target()==-1
   and pilot.meals.get(kind,0)==0 and forage.timers==timers,"Cecropia has six legs and warms up without consuming food")
  return
 if diet==&"" and kind==&"BeltedKingfisher":
  var timers := forage.timers.duplicate()
  action(pilot,KEY_F,JOY_BUTTON_Y)
  a.animate(.016,Vector3.ZERO,"LAND",false,pilot.action_name,pilot.action_timer*.54)
  expect(a.rig.kingfisher.morsel.visible and pilot.food_target()==-1 and forage.timers==timers,
   "Kingfisher handles a fish without consuming a shared forage site")
  return
 if diet==&"":
  var timers := forage.timers.duplicate()
  action(pilot,KEY_F,JOY_BUTTON_Y)
  var driver := a.imported.insect
  var least := INF
  var most := -INF
  var rustle := false
  for tick in 20:
   a.animate(.016,Vector3.ZERO,"LAND",false,pilot.action_name,pilot.action_timer*.57)
   least = minf(least,driver.wing_pose.x)
   most = maxf(most,driver.wing_pose.x)
   rustle = rustle or a.imported.insect_foley.playing
  var legs: Vector4 = driver.coat.get_shader_parameter("insect_limbs")
  var tail: Vector3 = driver.coat.get_shader_parameter("luna_tail_motion")
  expect(pilot.action_name=="Wildlife_Feed" and driver.warmth>.72 and most-least>.13 and rustle
   and is_zero_approx(legs.x) and is_zero_approx(tail.y),
   "Luna moth warms its wings over planted feet with a timed rustle")
  expect(pilot.food_target()==-1 and pilot.meals.get(kind,0)==0 and forage.timers==timers,
   "Adult Luna moth leaves forage sites intact")
  return
 var water := Wildlife.Forage.floating(diet)
 var reach: float = a.controls.get("reach",Wildlife.Forage.REACH[diet])
 var flies: int = pilot.flies_caught
 for index: int in forage.by_species[diet]:
  var site: Node3D = forage.sites[index]
  for direction in 12:
   var angle := direction*TAU/12.
   var origin := site.global_position-Vector3.BACK.rotated(Vector3.UP,angle)*reach
   origin.y = -.10 if water else pilot.woodland.ground_height(origin.x,origin.z)+.006
   pilot.reset_position(origin)
   pilot.heading = angle
   if water:pilot.mode = "SWIM"
   else:
    pilot.velocity = Vector3.DOWN
    pilot.move_and_slide()
   if pilot.food_target()!=index:continue
   expect(pilot.food_score().contains("F / Y"),str(kind)+" prompt")
   action(pilot,KEY_F,JOY_BUTTON_Y)
   pilot.heading += PI
   pilot._bite_food()
   expect(site.visible and pilot.meals.get(kind,0)==0,str(kind)+" turn cancels")
   pilot.heading = angle
   action(pilot,KEY_F,JOY_BUTTON_Y)
   pilot.action_timer *= .42
   pilot._catch_update(.016)
   expect(not site.visible and pilot.meals.get(kind,0)==1 and pilot.flies_caught==flies,str(kind)+" bite")
   forage.advance(forage.REGROW+.1)
   expect(site.visible,str(kind)+" regrowth")
   return
 expect(false,str(kind)+" reachable food")

func key(code: Key, down := true) -> void:
 var event := InputEventKey.new()
 event.physical_keycode = code
 event.keycode = code
 event.pressed = down
 Input.parse_input_event(event)

func exercise_fox(pilot: FrogPilot) -> void:
 var fox := pilot.animal_avatar.imported.canid.fox
 var world := pilot.woodland
 var ready := false
 for point: Vector2 in [Vector2(4.2,3.1),Vector2(-4.3,3.25),Vector2(3.5,5.6)]:
  var height: float = world.ground_height(point.x,point.y)
  pilot.reset_position(Vector3(point.x,height+.025,point.y))
  pilot.heading = 0.
  await create_timer(.14).timeout
  if pilot.mode=="LAND" and pilot.is_on_floor() and pilot._fox_pounce_has_footing(pilot.metrics.factor):
   ready = true
   break
 expect(ready and fox!=null,"Red fox has a supported woodland pounce test site")
 if not ready or fox==null:return
 var start := pilot.position
 key(KEY_G)
 key(KEY_G,false)
 var listened := false
 for frame in 29:
  await physics_frame
  listened = listened or (absf(fox.attention.y)>.08 and fox.attention.z>.28)
 expect(listened and pilot.position.distance_to(start)<.03,"Red fox stays put while listening with its ears and head")
 var heading: Vector3 = pilot.forward()
 key(KEY_SPACE)
 key(KEY_SPACE,false)
 var height := 0.
 var tucked := false
 var reached := false
 var heard := false
 for frame in 78:
  await physics_frame
  height = maxf(height,pilot.position.y-start.y)
  tucked = tucked or fox.leap.y>.78
  reached = reached or (fox.leap.x>.27 and fox.leap.z>.77)
  heard = heard or fox.landing_voice.playing
 var travel := (pilot.position-start).dot(heading)
 expect(height>.46 and travel>.51 and travel<1.05 and tucked and reached,
  "Red fox springs upward and reaches with its forepaws on descent")
 expect(heard and pilot.is_on_floor() and fox.leap.is_zero_approx() and pilot.jump_phase==FrogPilot.JumpPhase.NONE,
  "Red fox sounds one landing while returning to its planted stance")
 pilot.reset_position()

func exercise_raccoon(pilot: FrogPilot) -> void:
 var forager := pilot.animal_avatar.imported.forager
 var probe := forager.raccoon
 var world := pilot.woodland
 var ready := false
 for index in 12:
  var edge: Vector2 = world._pond_shoreline(TAU*(float(index)+.17)/12.)
  for inset: float in [.07,.10,.13,.16,.19,.22,.25,.28,.31]:
   var point := edge-edge.normalized()*inset
   var bed: float = world.ground_height(point.x,point.y)
   pilot.reset_position(Vector3(point.x,bed+.013,point.y))
   pilot.heading = atan2(-point.x,-point.y)
   await create_timer(.17).timeout
   if pilot.mode not in ["LAND","WADE"] or not pilot.is_on_floor():continue
   # The raccoon leans down the bank, so check the forepaw height rather than the body depth.
   var paws_near_surface := true
   for paw in 2:
    var tip := probe.fingertip(paw)
    var gap: float = tip.y-world.water_level_at(tip.x,tip.z)
    paws_near_surface = paws_near_surface and gap>=-.039 and gap<=.018
   if paws_near_surface:
    ready = true
    break
  if ready:break
 expect(ready,"Raccoon can reach the Woodland pond from supported footing on the bank")
 if not ready:return
 var start := pilot.position
 var initial_contacts := probe.wet_touches
 key(KEY_G)
 key(KEY_G,false)
 var left := 0.
 var right := 0.
 var visible_ripples := [false,false]
 var heard := false
 for frame in 100:
  await physics_frame
  left = maxf(left,forager.reach.x)
  right = maxf(right,forager.reach.y)
  heard = heard or probe.water_voice.playing
  for paw in 2:visible_ripples[paw] = visible_ripples[paw] or probe.rings[paw].visible
 expect(left>.20 and right>.20 and pilot.position.distance_to(start)<.045,
  "Raccoon alternates its forepaws without moving its body when the player searches")
 expect(heard and visible_ripples[0] and visible_ripples[1]
  and probe.wet_touches==initial_contacts+2 and probe.strength<.03,
  "Raccoon plays water taps and ripples during the search and returns to idle")
 pilot.reset_position()


func exercise_bass(pilot: FrogPilot) -> void:
 var model := pilot.animal_avatar.imported
 var pond: float = pilot.woodland.water_level_at(0.,0.)
 pilot.reset_position(Vector3(0.,pond-.31,0.))
 await create_timer(.25).timeout
 var start := pilot.position
 var facing: Vector3 = pilot.forward()
 key(KEY_F)
 key(KEY_F,false)
 var mouth := 0.
 var thrust := 0.
 var gulp := false
 for frame in 44:
  await physics_frame
  thrust = maxf(thrust,pilot.velocity.dot(facing))
  mouth = maxf(mouth,float(model.fish.coat.get_shader_parameter("fish_gape")))
  gulp = gulp or model.bass_voice.playing
 var wave := model.bass_voice.stream as AudioStreamWAV
 expect(pilot.mode=="SWIM" and (pilot.position-start).dot(facing)>.06 and thrust>.22 and mouth>.90,
  "Bass lunges through the pond when the player strikes")
 expect(gulp and wave.data.count(0)<wave.data.size() and not model.bass_voice.playing,
  "Bass plays a short suction cue at the mouth and returns to quiet water")
 pilot.reset_position()

func exercise_blue_jay(pilot: FrogPilot) -> void:
 var bird := pilot.animal_avatar.imported.ground_bird
 var jay := bird.jay_cache
 var ground := Vector2(4.2,3.1)
 var height: float = pilot.woodland.ground_height(ground.x,ground.y)
 pilot.reset_position(Vector3(ground.x,height+.019,ground.y))
 await create_timer(.23).timeout
 var start := pilot.position
 key(KEY_F)
 key(KEY_F,false)
 var pickup := false
 var placed := false
 var rustled := false
 var covered := false
 for frame in 115:
  await physics_frame
  pickup = pickup or (jay.tap.playing and jay.tap.position.is_equal_approx(jay.pickup))
  placed = placed or (jay.tap.playing and jay.tap.position.is_equal_approx(jay.cache))
  rustled = rustled or jay.rustle.playing
  covered = covered or (jay.cover>.97 and jay.leaf.visible and not jay.nut.visible)
 expect(pilot.is_on_floor() and pilot.position.distance_to(start)<.035 and pickup and placed and rustled and covered,
  "Blue jay caches an acorn without moving its feet and sounds the nut and covering leaf")
 expect(not jay.leaf.visible and not jay.nut.visible,"Blue jay finishes the cache and releases its temporary props")
 key(KEY_F)
 key(KEY_F,false)
 for frame in 31:await physics_frame
 var was_carrying := jay.carry>.80 and jay.nut.visible
 key(KEY_SPACE)
 key(KEY_SPACE,false)
 for frame in 13:await physics_frame
 expect(was_carrying and pilot.mode=="FLY" and not jay.nut.visible and not jay.leaf.visible,
  "Blue jay interrupts the cache when taking off")
 pilot.reset_position()


func exercise_pike(pilot: FrogPilot) -> void:
 var swimmer := pilot.animal_avatar.imported.fish
 var pike := swimmer.pike
 var pond: float = pilot.woodland.water_level_at(0.,0.)
 pilot.reset_position(Vector3(0.,pond-.43,0.))
 await create_timer(.16).timeout
 var start := pilot.position
 key(KEY_G)
 key(KEY_G,false)
 var pose_only := false
 for frame in 76:
  await physics_frame
  pose_only = pose_only or (swimmer.centerline[3].x*swimmer.centerline[6].x<-.009
   and pike.motion.z==0. and pike.motion.w==0. and not pike.voice.playing)
 expect(pose_only and Vector2(pilot.position.x-start.x,pilot.position.z-start.z).length()<.035,
  "Pike can hold a visible S-bend before striking")
 start = pilot.position
 var heading: Vector3 = pilot.forward()
 key(KEY_F)
 key(KEY_F,false)
 var loaded := false
 var snapped := false
 var sounded := false
 var speed := 0.
 var phase_order := false
 for frame in 73:
  await physics_frame
  loaded = loaded or (swimmer.centerline[3].x*swimmer.centerline[6].x<-.013
   and absf(pike.motion.y)>.76 and pike.motion.z<.05 and pike.motion.w<.05)
  if pike.motion.y*pike.lead<-.47 and pike.motion.z>.84 and pike.motion.w>.62:
   snapped = true
   phase_order = loaded
  sounded = sounded or pike.voice.playing
  speed = maxf(speed,pilot.velocity.dot(heading))
 var wave := pike.voice.stream as AudioStreamWAV
 expect(loaded and snapped and phase_order and speed>1.1 and (pilot.position-start).dot(heading)>.44,
  "Pike closes the distance with the counterstroke after gathering with closed jaws")
 expect(sounded and wave.data.count(0)<wave.data.size() and not pike.voice.playing and pike.motion.is_zero_approx(),
  "Pike sounds a tail rush on the stroke and settles with closed jaws")
 pilot.reset_position()


func exercise_sturgeon(pilot: FrogPilot) -> void:
 var sift := pilot.animal_avatar.imported.fish.sift
 var world := pilot.woodland
 var bed: float = world.ground_height(0.,0.)
 pilot.reset_position(Vector3(0.,bed+.175,0.))
 await create_timer(.10).timeout
 var initial := sift.mouth_at()
 key(KEY_F)
 key(KEY_F,false)
 var low := initial.y
 var probed := false
 var played := false
 var draws := 0
 var previously_drew := false
 for frame in 95:
  await physics_frame
  low = minf(low,sift.mouth_at().y)
  probed = probed or (absf(sift.pose.z)>.47 and sift.pose.y<.03)
  played = played or sift.voice.playing
  if sift.contacted and not previously_drew:draws += 1
  previously_drew = sift.contacted
 expect(pilot.mode=="SWIM" and probed and low<initial.y-.068 and low>=bed-.021 and sift.pose.is_zero_approx(),
  "Sturgeon probes, extends its mouth toward the bed, then resumes swimming")
 expect(played and draws==1 and absf(sift.voice.global_position.y-bed)<.075,
  "Sturgeon plays one suction sound at its mouth near the Woodland pond bed")
 pilot.reset_position(Vector3(0.,bed+.69,0.))
 await create_timer(.11).timeout
 key(KEY_F)
 key(KEY_F,false)
 var false_contact := false
 for frame in 86:
  await physics_frame
  false_contact = false_contact or sift.voice.playing or sift.contacted
 expect(not false_contact,"Sturgeon stays quiet when the feed action cannot reach the bottom")
 pilot.reset_position()


func exercise_crayfish(pilot: FrogPilot) -> void:
 var lake := Wildlife.Lake
 var rig := pilot.animal_avatar.rig
 var world := pilot.woodland
 var start: Vector3 = world.lake_wildlife.to_global(Vector3(-17.9,0.,7.7))
 start.y = world.ground_height(start.x,start.z)+.017
 pilot.reset_position(start)
 await create_timer(.24).timeout
 var stride := float(rig.stride)
 start = pilot.position
 key(KEY_W)
 await create_timer(.40).timeout
 key(KEY_W,false)
 expect(pilot.mode=="SWIM" and pilot.is_on_floor() and pilot.position.distance_to(start)>.12
  and absf(float(rig.stride)-stride)>.20 and pilot.swim_wake_feet().is_empty(),
  "Crayfish walks on the lakebed without surface paddles")
 await create_timer(.24).timeout
 start = pilot.position
 var backward: Vector3 = -pilot.forward()
 key(KEY_SPACE)
 key(KEY_SPACE,false)
 var peak := 0.
 var curl := 0.
 var tuck := 0.
 var played := false
 for frame in 72:
  await physics_frame
  peak = maxf(peak,pilot.position.y-world.ground_height(pilot.position.x,pilot.position.z))
  curl = maxf(curl,rig.abdomen.back().rotation.x)
  tuck = maxf(tuck,absf(rig.legs[0].rotation.z))
  played = played or rig.rush.playing
 var stream := rig.rush.stream as AudioStreamWAV
 expect((pilot.position-start).dot(backward)>.49 and peak>.075 and curl>.40 and tuck>.28,
  "Crayfish curls the tail, tucks its legs, and travels backward above the bed")
 expect(played and rig.rush.source==lake.CRAYFISH_RUSH and stream.data.count(0)<stream.data.size()
  and rig.rush.volume_db>-40.,"Crayfish tail stroke plays audible water contact")
 expect(pilot.mode=="SWIM" and pilot.is_on_floor() and is_zero_approx(rig.fan.rotation.x),
  "Crayfish settles back on the bed and opens the tail fan")
 pilot.reset_position()

func exercise_housefly(pilot: FrogPilot) -> void:
 var insect := pilot.animal_avatar.imported.insect
 var groom := insect.grooming
 var world := pilot.woodland
 var ground := Vector2(4.2,3.1)
 var height: float = world.ground_height(ground.x,ground.y)
 pilot.reset_position(Vector3(ground.x,height+.019,ground.y))
 await create_timer(.21).timeout
 var at := pilot.position
 key(KEY_G)
 key(KEY_G,false)
 var rubbed := false
 var wiped := false
 var sound := false
 var folded := true
 for frame in 100:
  await physics_frame
  if groom.amount>.78:
   rubbed = rubbed or (groom.tips[0].distance_to(groom.tips[1])<.070 and groom.tips[0].y<.0)
   wiped = wiped or (groom.tips[0].y>.25 and groom.tips[1].y>.22)
   folded = folded and insect.drive<.03 and absf(insect.wing_pose.x-float(insect.fit.rest))<.042
  sound = sound or groom.brush.playing
 var wave := groom.brush.stream as AudioStreamWAV
 expect(rubbed and wiped and folded and pilot.is_on_floor() and pilot.position.distance_to(at)<.019
  and is_zero_approx(groom.amount),"Housefly rubs the forelegs and sweeps its head while stationary with folded wings")
 expect(sound and wave.data.count(0)<wave.data.size(),"Housefly plays a quiet close-up brush sound during foreleg contact")
 key(KEY_G)
 key(KEY_G,false)
 for frame in 22:await physics_frame
 key(KEY_SPACE)
 key(KEY_SPACE,false)
 for frame in 9:await physics_frame
 expect(pilot.mode=="FLY" and is_zero_approx(groom.amount) and not groom.brush.playing,
  "Housefly interrupts grooming on takeoff")
 pilot.reset_position()
 _check_resident_housefly(world)


func _check_resident_housefly(world: WoodlandWorld) -> void:
 for fly: Dictionary in world.flies:
  if not fly.has("landing") or not fly.has("insect"):continue
  var insect: Wildlife.Catalog.InsectFlight = fly.insect
  var groom := insect.grooming
  var actor: Node3D = fly.node
  var first := -float(fly.phase)+WoodlandWorld.LILY_FLY_CYCLE
  var brushes := 0
  var wiped := false
  var stayed := true
  var prior_respawn: float = fly.respawn
  fly.respawn = 0.
  for tick in 98:
   world.draw_flies(first+float(tick)/60.)
   if groom.amount>.78:
    wiped = wiped or (groom.tips[0].y>.25 and groom.tips[1].y>.22)
    stayed = stayed and actor.position.is_equal_approx(fly.landing) and insect.drive<.001
   if is_zero_approx(groom.brush.elapsed):brushes += 1
  var position: Vector3 = actor.position
  world.draw_flies(first+WoodlandWorld.LILY_FLY_REST+WoodlandWorld.LILY_FLY_TRANSITION+.10)
  expect(wiped and stayed and brushes==3 and position.distance_to(fly.landing)<.02,
   "The resident lily-pad fly completes the same wash and sounds three rubs at its original perch")
  expect(groom.amount==0. and not groom.brush.playing and insect.drive>.97
   and actor.position.distance_to(fly.landing)>.035,"The resident fly stops grooming as it leaves the lily pad")
  fly.respawn = prior_respawn
  world.draw_flies(world.elapsed)
  return
 expect(false,"The resident lily-pad fly uses the reviewed housefly model")


func exercise_rodent(pilot: FrogPilot) -> void:
 var name := pilot.character_name()
 var avatar := pilot.animal_avatar
 var driver := avatar.rodent
 pilot.reset_position()
 await create_timer(.24).timeout
 var start := pilot.position
 key(KEY_W)
 await create_timer(.54).timeout
 key(KEY_W,false)
 expect(pilot.position.distance_to(start)>.044 and driver.effort>.25,name+" ground movement from W")
 # The starting bank faces open water. Jump inland for an unambiguous dry landing.
 pilot.reset_position()
 pilot.heading = 0.
 pilot.visual_root.basis = Basis.IDENTITY
 await create_timer(.34).timeout
 key(KEY_SPACE)
 key(KEY_SPACE,false)
 var airborne := false
 var landed := false
 for frame in 76:
  await physics_frame
  if pilot.jump_phase==FrogPilot.JumpPhase.FLIGHT:airborne = true
  if airborne and pilot.is_on_floor() and pilot.jump_phase==FrogPilot.JumpPhase.NONE:
   landed = true
   break
 expect(airborne and landed,name+" launch and land")
 pilot.reset_position()
 await create_timer(.21).timeout
 var call := CallPlayback.new(pilot.sound)
 key(KEY_V)
 key(KEY_V,false)
 Input.flush_buffered_events()
 for frame in 12:
  await physics_frame
  if pilot.action_name=="Wildlife_Call" and call.observed():break
 expect(call.played() and pilot.action_name=="Wildlife_Call",name+" keyboard call")
 await create_timer(.66).timeout
 key(KEY_G)
 key(KEY_G,false)
 await create_timer(.27).timeout
 expect(pilot.action_timer>0. and pilot.action_name==avatar.controls.gestures[0][0],name+" keyboard gesture")
 await create_timer(.97).timeout
 expect(pilot.action_timer<=0.,name+" gesture recovers")
 var tree: Dictionary = pilot.woodland.trees[0]
 var foot: Vector3 = tree.center+Vector3.RIGHT*(tree.radius+.38)
 foot.y=pilot.woodland.ground_height(foot.x,foot.z)+.01
 pilot.reset_position(foot)
 pilot.grab_cooldown = 0.
 pilot.heading = -PI*.5
 pilot.visual_root.basis = Basis(Vector3.UP,pilot.heading)
 pilot.velocity = Vector3.LEFT*pilot.metrics.walk_speed()
 var input: ExplorerControls = game.controls
 input.remote_move = Vector2.LEFT
 input.remote_until = Time.get_ticks_msec()/1000.+30.
 input.velocity_until = 0
 for frame in 60:
  await physics_frame
  if pilot.mode=="CLIMB":break
 var height := pilot.position.y
 await create_timer(.40).timeout
 expect(pilot.mode=="CLIMB" and pilot.position.y>height+.015 and driver.effort>.01,name+" attach and climb")
 input.neutralize()
 key(KEY_SPACE)
 key(KEY_SPACE,false)
 await create_timer(.10).timeout
 expect(pilot.mode!="CLIMB",name+" release trunk")
 var pond: float = pilot.woodland.water_level_at(0.,0.)
 pilot.reset_position(Vector3(0,pond-.16,0))
 await create_timer(.5).timeout
 key(KEY_W)
 await create_timer(.41).timeout
 key(KEY_W,false)
 expect(pilot.mode=="SWIM" and avatar.paddle_effort>.2 and avatar.camera_eye().y>pond,name+" surface paddling")
 pilot.reset_position()
 await create_timer(.24).timeout

func exercise_chipmunk_pouches(pilot: FrogPilot) -> void:
 var rig := pilot.animal_avatar.rodent.rig
 var pouch := rig.pouch
 expect(pouch!=null,"Chipmunk has the model-fitted cheek pouches")
 if not pouch:return
 var world := pilot.woodland
 var point := Vector2(4.2,3.1)
 pilot.reset_position(Vector3(point.x,world.ground_height(point.x,point.y)+.018,point.y))
 await create_timer(.21).timeout
 var started := pilot.position
 var sounded := false
 for side in 2:
  key(KEY_F)
  key(KEY_F,false)
  for frame in 83:
   await physics_frame
   sounded = sounded or pouch.voice.playing
  expect(pouch.fullness[pouch.slot]>.82 and is_equal_approx(
   pouch.mesh.get_blend_shape_value(pouch.slot),pouch.fullness[pouch.slot]),
   "Chipmunk stows a seed visibly in cheek %d" % (side+1))
 expect(sounded and pouch.fullness.x>.82 and pouch.fullness.y>.82 and pilot.position.distance_to(started)<.025
  and rig.skeleton.get_bone_pose_scale(rig.nut.bone).x<.005,
  "Chipmunk can fill both cheeks with separate seed motions and soft stowing audio")
 key(KEY_W)
 await create_timer(.44).timeout
 key(KEY_W,false)
 expect(pilot.position.distance_to(started)>.04 and pouch.fullness.x>.79 and pouch.fullness.y>.79,
  "Chipmunk keeps its cheeks full while running with free forepaws")
 pilot.reset_position()


func run() -> void:
 if not "--test-session" in OS.get_cmdline_user_args():
  controls.free()
  quit(2)
  return
 game = load("res://main.tscn").instantiate()
 root.add_child(game)
 await create_timer(.28).timeout
 var pilot: FrogPilot = game.pilot
 var all_models := "--require-models" in OS.get_cmdline_user_args()
 var visited := {}
 for i in Wildlife.ROSTER.size():
  var entry: Dictionary = Wildlife.ROSTER[i]
  if entry.id not in [&"BankSquirrel",&"Chipmunk",&"Duck",&"Goose",&"WhiteTailedDeer",&"EasternCottontail",&"BeltedKingfisher",&"Dragonfly",Wildlife.Bumblebee.EASTERN,Wildlife.Bumblebee.TRICOLORED,Wildlife.Strider.ID,Wildlife.Jewelwing.ID,Wildlife.Pillbug.ID,Wildlife.Lake.CRAYFISH_ID] and not entry.has("source"):continue
  var index := FrogPilot.SPECIES.size()+i
  var available := not entry.has("source") or Wildlife.Catalog.available(entry.source)
  expect(FrogPilot.character_playable(index)==available,str(entry.id)+" availability")
  if not available:continue
  game.choose_character(game,index)
  if pilot.character_index()!=index:
   expect(false,str(entry.id)+" mount")
   continue
  pilot.reset_position()
  var start := failures.size()
  if pilot.animal_avatar.rodent:await exercise_rodent(pilot)
  pilot.animal_avatar.gesture_index=0
  exercise(pilot,entry)
  if entry.id==Wildlife.Lake.CRAYFISH_ID:await exercise_crayfish(pilot)
  if entry.id==Wildlife.Catalog.Fish.Swim.BASS:await exercise_bass(pilot)
  if entry.id==Wildlife.Catalog.Fish.Swim.Sturgeon.SOURCE:await exercise_sturgeon(pilot)
  if entry.id==Wildlife.Catalog.Fish.Swim.PikeStrike.SOURCE:await exercise_pike(pilot)
  if entry.id==Wildlife.Catalog.Models.GroundBirdMotion.JAY:await exercise_blue_jay(pilot)
  if entry.id==Wildlife.Catalog.Models.CanidGait.FoxPounce.SOURCE:await exercise_fox(pilot)
  if entry.id==Wildlife.Catalog.Models.ForagerMotion.RaccoonProbe.SOURCE:await exercise_raccoon(pilot)
  if entry.id==Wildlife.Catalog.InsectFlight.FLY:await exercise_housefly(pilot)
  if entry.id==&"Chipmunk":await exercise_chipmunk_pouches(pilot)
  var label := pilot.character_name()
  expect(not visited.has(label),label+" unique type")
  visited[label] = true
  if failures.size()==start:print("PASS ",label)
  await process_frame
 expect(checked>=6 and (not all_models or checked==82),"complete roster")
 if all_models:
  for waterbird in ["canada-goose","mallard-duck"]:expect(Wildlife.Catalog.available(waterbird),waterbird+" download")
 game.choose_character(game,0)
 expect(pilot.animal_avatar==null and pilot.character_index()==0,"restore starting character")
 controls.free()
 print("PLAYER_AUDIT types=",checked," failures=",failures.size())
 await game.shutdown(0 if failures.is_empty() else 1)
