class_name FrogPilot
extends CharacterBody3D

signal event_occurred(kind:String,details:Dictionary)
const SPECIES = [
 {"name":"Montane brown frog","file":"montane","pitch":1.1,"playable":true},
 {"name":"Japanese toad","file":"toad","pitch":0.75,"playable":true},
 {"name":"American bullfrog","file":"bullfrog","pitch":0.65,"playable":true},
 {"name":"White’s tree frog","file":"whites","pitch":0.95,"playable":true},
 {"name":"Red-eyed tree frog","file":"red_eye_original","pitch":1.3,"walk_contact_speed":.2016,"playable":true},
 {"name":"American toad","file":"american_toad","pitch":1.0,"call":"american_toad.wav","playable":true}]
const LOOPING=["Idle","Living_Idle","Slow_Walk","Turn_Left","Turn_Right","Swim","Climb","Toe_Tap","Swamp_Shuffle","Disco_Frog"]
const REVERSED_TURN_CLIPS=["montane","toad","bullfrog","whites","american_toad"]
const SILLY=["Toe_Tap","Foot_Wave","Swamp_Shuffle","Disco_Frog","Victory_Ribbit","Breakdance"]
const CRAWL_ACCELERATION = .65
const CRAWL_BRAKING = 2.6
const WALK_CADENCE_REFERENCE = .20
const MAX_WALK_RATE = 2.8
const STEERING_RATE = 1.8
const TURN_CYCLE_ANGLE = PI/3.0
const MIN_TURN_SPEED = .12
const MAX_TURN_RATE = 3.0
const SWIM_CYCLE_DISTANCE = .60
const SWIM_MAX_CYCLES_PER_SECOND = 2.7
const SWIM_GLIDE_PHASE = .42
const SWIM_GLIDE_END_PHASE = .50
const SWIM_MIN_CYCLES_PER_SECOND = .72
const SWIM_FINISH_CYCLES_PER_SECOND = 3.6
const SWIM_GLIDE_DRAG = 3.0
const SWIM_STOP_SPEED = .020
const SWIM_VERTICAL_SPEED = .60
const SWIM_VERTICAL_ACCEL = 2.0
const SWIM_IMPACT_DRAG = 24.0
const SWIM_RISE_DEPTH = .06
const SWIM_FLOAT_DEPTH = .08
const SWIM_BODY_DEPTH = .012
const SWIM_MODEL_SETTLE_RATE = 2.6
const FROG_MODEL_SCALE = 2.8
const SWIM_FLOAT_SPEED = .18
const SWIM_RISE_GAIN = 5.0
const SWIM_FLOAT_GAIN = 1.8
const SWIM_PITCH_LIMIT = PI/10.0
const SWIM_PITCH_RATE = 2.2
const SWIM_JUMP_DEPTH = .09
const SWIM_JUMP_SPEED = 3.2
const SWIM_JUMP_BLOCK_TIME = .35
const WADE_ENTER_DEPTH = .022
const WADE_DRY_DEPTH = .010
const SWIM_ENTER_DEPTH = .14
const SWIM_EXIT_DEPTH = .105
const WADE_SPEED_FACTOR = .68
const FootPlant = preload("res://scripts/foot_plant.gd")
const Wildlife = preload("res://scripts/playable_wildlife.gd")
const BirdFlight = preload("res://scripts/bird_flight.gd")
const FoxPounce := preload("res://scripts/woodland_fox_pounce.gd")
const CLIMB_ENTRY_MIN = .10
const CLIMB_ENTRY_COS = .94
const ELEVATED_GRAB_HEIGHT = .65
const ELEVATED_GRAB_REACH = .065
const CLIMB_CYCLE_DISTANCE = .46
const CLIMB_POSE_TIME = .18
const PERCH_ALIGNMENT = .96
const TRUNK_OFFSET = .14
const JUMP_PUSH_POSE = .20
const JUMP_APEX_POSE = .48
const JUMP_BRACE_POSE = .84
const FOLDED_REST = &"Folded_Rest"
const FOLDED_REST_DELAY = 6.0
const FEED_CLIP = &"Catch_Fly_Swallow"
const TONGUE_WINDUP_TIME = .08
const TONGUE_IMPACT_TIME = .32
const TONGUE_RETRACT_TIME = .28
# Normalized clip times for preparation, visible tongue, impact, and return.
const LEGACY_FEED_POSES = Vector4(.32,.373,.400,.428)
const RED_EYE_FEED_POSES = Vector4(.10,.207,.360,.491)
const STARTER_FEED_POSES = Vector4(0,.170,.500,.830)
enum JumpPhase { NONE, CROUCH, FLIGHT, LANDING }
var rides:ExplorerRides
var actor_layer=1
var render_layer=0
var metrics=FrogBodyMetrics.new()
var collision_shape:CollisionShape3D
var resize_blocked=false
var resize_message=""
var resize_notice_after=0
var resize_blocked_until=0
var jump_factor=1.0
var jump_duration=.68
var jump_phase=JumpPhase.NONE
var jump_elapsed=0.0
var jump_launch_speed=0.0
var jump_pose=0.0
var landing_pose=0.0
var replica_wildlife_jump := Vector2.ZERO
var sampling_jump=false
var last_safe_position=Vector3.ZERO
var last_safe_world:WoodlandWorld
var woodland:WoodlandWorld
var controls:ExplorerControls
var camera_rig:ExplorerCamera
var species=0
var wildlife_index := -1
var animal_avatar: Wildlife
var bird_flight := BirdFlight.new()
var visual_root:Node3D
var model:Node3D
var player:AnimationPlayer
var skeleton:Skeleton3D
var sound:AudioStreamPlayer3D
var current_clip=""
var quiet_ground_time=0.0
var mode="LAND"
var heading=PI
var tree_index=-1
var climb_angle=0.0
var climb_phase=0.0
var climb_entry_direction=Vector2.ZERO
var perch_exit_input=Vector2.ZERO
var grab_cooldown=0.0
var jump_source_tree=-1
var action_timer=0.0
var action_name=""
var paused=false
var flies_caught=0
var meals := {}
var food_index := -1
var replica_food_index := -1
var catch_index=-1
var catch_timer=-1.0
var catch_endpoint=Vector3.ZERO
var feed_pose_times=Vector4.ZERO
var feed_duration=0.0
var tongue:MeshInstance3D
var tongue_anchor_bone=-1
var tongue_anchor_offset=Vector3.ZERO
var carried_fly:Node3D
var hop_impulse=Vector3.ZERO
var coyote=0.0
var rng=RandomNumberGenerator.new()
var climb_correction=Basis.IDENTITY
var climb_pose_time=CLIMB_POSE_TIME
var climb_pose_from=Quaternion.IDENTITY
var climb_pose_offset=Vector3.ZERO
var swim_phase=0.0
var swim_kick_power=0.0
var swim_dabble := 0.0
var swim_pitch=0.0
var swim_model_drop := 0.0
var swim_jump_pending=false
var swim_jump_blocked_time=0.0
var shore_exit_pending=false
var wade_step=0
var wade_footfalls=PackedVector3Array()
var idle_spine_rotation=Quaternion.IDENTITY
var walk_reference_speed=WALK_CADENCE_REFERENCE
var walk_max_rate=MAX_WALK_RATE
var reversed_turn_clips=false
var foot_plant:FootPlant

func _ready():
 rng.randomize();floor_snap_length=.18;floor_max_angle=deg_to_rad(55)
 collision_shape=CollisionShape3D.new();collision_shape.shape=FrogBodyMetrics.capsule(1.0);collision_shape.position.y=.15;add_child(collision_shape)
 visual_root=Node3D.new();add_child(visual_root)
 sound=AudioStreamPlayer3D.new();sound.max_distance=15;add_child(sound)
 if ResourceLoader.exists("res://assets/audio/croak.wav"):sound.stream=load("res://assets/audio/croak.wav")
 var mesh=CylinderMesh.new();mesh.top_radius=.009;mesh.bottom_radius=.012;mesh.height=1;mesh.radial_segments=8
 tongue=MeshInstance3D.new();tongue.mesh=mesh;var mat=StandardMaterial3D.new();mat.albedo_color=Color(.65,.24,.24);mat.roughness=.4;tongue.material_override=mat;tongue.visible=false;add_child(tongue)
 carried_fly=woodland.make_fly_visual()
 carried_fly.name="CarriedFly"
 carried_fly.hide()
 add_child(carried_fly)
 select_species(0)

func _find_nodes(node):
 if node is AnimationPlayer:player=node
 if node is Skeleton3D:skeleton=node
 # Player and LAN catches use the aimed tongue. Keep the animated bones for the mouth anchor.
 if node is MeshInstance3D and node.name in [&"FrogTongue",&"StrikeTongue",&"TongueRoot",&"Articulated tongue"]:
  node.hide()
 for child in node.get_children():_find_nodes(child)

func select_species(index):
 var next_species := posmod(int(index),SPECIES.size())
 if not character_playable(next_species):return
 if is_instance_valid(animal_avatar):
  animal_avatar.hide()
  animal_avatar.queue_free()
  animal_avatar=null
 wildlife_index=-1
 swim_dabble=0.0
 if mode=="FLY":mode="LAND"
 bird_flight.configure(&"")
 species=next_species
 quiet_ground_time=0.0
 if foot_plant:foot_plant.clear()
 foot_plant=null
 if is_instance_valid(model):model.hide();model.queue_free()
 model=frog_model(species)
 walk_reference_speed=WALK_CADENCE_REFERENCE
 walk_max_rate=MAX_WALK_RATE
 reversed_turn_clips=false
 if not model.get_meta("starter_model",false):
  walk_reference_speed=float(SPECIES[species].get("walk_contact_speed",WALK_CADENCE_REFERENCE))
  # The imported legacy labels oppose the spine lean in Godot's yaw convention.
  reversed_turn_clips=SPECIES[species].file in REVERSED_TURN_CLIPS
 model.scale=Vector3.ONE*(FROG_MODEL_SCALE*metrics.factor);visual_root.add_child(model)
 set_render_layer(render_layer)
 player=null;skeleton=null;_find_nodes(model)
 assert(player!=null and skeleton!=null,"Frog asset missing its rig")
 _bind_tongue_anchor()
 var feed_profile=LEGACY_FEED_POSES
 if model.get_meta("starter_model",false):feed_profile=STARTER_FEED_POSES
 elif SPECIES[species].file=="red_eye_original":feed_profile=RED_EYE_FEED_POSES
 var clip_length=player.get_animation(FEED_CLIP).length
 feed_pose_times=feed_profile*clip_length
 feed_duration=TONGUE_IMPACT_TIME+TONGUE_RETRACT_TIME+clip_length-feed_pose_times.w
 # Physical movement belongs to CharacterBody3D. Cancel baked root offsets.
 for clip in player.get_animation_list():
  var animation=player.get_animation(clip)
  animation.loop_mode=Animation.LOOP_LINEAR if clip in LOOPING else Animation.LOOP_NONE
  for track in range(animation.get_track_count()):
   var path=animation.track_get_path(track)
   if path.get_subname_count()==0:continue
   if path.get_subname(0)=="root":animation.track_set_enabled(track,false)
   if clip=="Big_Jump" and path.get_subname(0)=="DEF-spine" and animation.track_get_type(track)==Animation.TYPE_POSITION_3D:
    # Legacy clips lift the whole rig through a second, baked trajectory.
    var standing_height=animation.track_get_key_value(track,0).y
    for key in animation.track_get_key_count(track):
     var offset:Vector3=animation.track_get_key_value(track,key)
     var push_fraction=clampf(animation.track_get_key_time(track,key)/(animation.length*JUMP_PUSH_POSE),0.0,1.0)
     var crouch=sin(push_fraction*PI)
     offset.y=minf(offset.y,standing_height+.004-.009*crouch*crouch)
     animation.track_set_key_value(track,key,offset)
 # AFK's Climb already pitches the skeleton upright. Remove that bulk pose
 # before orienting it onto the current trunk, so it is not rotated twice.
 var spine=skeleton.find_bone("DEF-spine.003")
 # Legacy swim clips carry an elevated torso pose even with the root track disabled.
 # Align the rendered chest to the floating body without changing collision or buoyancy.
 swim_model_drop=0.0
 var chest := skeleton.find_bone("DEF-spine.002")
 if chest>=0 and player.has_animation("Swim"):
  player.play("Swim",0.0)
  player.advance(0.0)
  player.seek(player.current_animation_length*SWIM_GLIDE_PHASE,true)
  skeleton.force_update_all_bone_transforms()
  var point := skeleton.to_global(skeleton.get_bone_global_pose(chest).origin)
  swim_model_drop=maxf(0.0,model.to_local(point).y*FROG_MODEL_SCALE-(SWIM_FLOAT_DEPTH-SWIM_BODY_DEPTH))
 player.play("Living_Idle");player.seek(.1,true);player.advance(0)
 idle_spine_rotation=skeleton.get_bone_global_pose(spine).basis.get_rotation_quaternion()
 var variant:String=SPECIES[species].file
 if (variant=="red_eye_original" or FootPlant.STRIDE_PROFILES.has(variant)) and not model.get_meta("starter_model",false):
  var modifier=FootPlant.new()
  if modifier.bind_rig(skeleton,variant):
   modifier.capture_standing_pose(skeleton,visual_root,metrics.factor)
   if modifier.cycle_distance>0.0:
    var duration=player.get_animation("Slow_Walk").length
    walk_reference_speed=modifier.cycle_distance/duration
    walk_max_rate=modifier.max_cycles_per_second*duration
   foot_plant=modifier
   skeleton.add_child(foot_plant)
  else:modifier.free()
 player.play("Climb");player.seek(.1,true);player.advance(0)
 var climb_rotation=skeleton.get_bone_global_pose(spine).basis.get_rotation_quaternion()
 climb_correction=Basis((climb_rotation*idle_spine_rotation.inverse()).inverse())
 var call_path="res://assets/audio/"+str(SPECIES[species].get("call","croak.wav"))
 sound.stop()
 sound.stream=load(call_path) if ResourceLoader.exists(call_path) else null
 _clear_catch();current_clip=""
 if jump_phase==JumpPhase.NONE:
  action_timer=0;_play("Living_Idle")
 else:_sample_jump(jump_pose)
 event_occurred.emit("frog_switched",{"species":SPECIES[species].name})

static func frog_model(index: int) -> Node3D:
 var asset_path: String = "res://assets/frogs/"+SPECIES[index].file+".glb"
 if ResourceLoader.exists(asset_path) and not "--starter-models" in OS.get_cmdline_user_args():
  return (load(asset_path) as PackedScene).instantiate()
 return StarterFrog.create(index)

static func character_count() -> int:
 return SPECIES.size()+Wildlife.ROSTER.size()

static func character_label(index: int) -> String:
 if index<SPECIES.size():return SPECIES[index].name
 return Wildlife.display_name(index-SPECIES.size())

static func character_key(index: int) -> String:
 if index<SPECIES.size():return "frog/"+SPECIES[index].file
 return "wildlife/"+str(Wildlife.ROSTER[index-SPECIES.size()].id)

static func character_for_key(key: String) -> int:
 for index in character_count():
  if character_key(index)==key:return index
 return 0

func character_index() -> int:
 return species if wildlife_index<0 else SPECIES.size()+wildlife_index

func character_name() -> String:
 return character_label(character_index())

func show_player_visual(visible: bool) -> void:
 if model:model.visible=visible and not is_instance_valid(animal_avatar)
 if is_instance_valid(animal_avatar):animal_avatar.visible=visible

static func character_playable(index: int) -> bool:
 if index<0 or index>=character_count():return false
 if index<SPECIES.size():
  return SPECIES[index].get("playable",false) and ResourceLoader.exists(
   "res://assets/audio/"+str(SPECIES[index].get("call","croak.wav")),"AudioStream")
 return Wildlife.is_playable(index-SPECIES.size())

static func playable_character_indices() -> Array[int]:
 var indices: Array[int] = []
 for index in character_count():
  if character_playable(index):indices.append(index)
 return indices

func select_character(index: int) -> void:
 if not character_playable(index) or index==character_index():return
 if index<SPECIES.size():
  select_species(index)
  return
 _mount_wildlife(index-SPECIES.size())

func _mount_wildlife(offset: int) -> void:
 if is_instance_valid(animal_avatar):
  animal_avatar.hide()
  animal_avatar.queue_free()
 if foot_plant:
  foot_plant.clear()
  foot_plant.active=false
  foot_plant.queue_free()
  foot_plant=null
 animal_avatar=Wildlife.new()
 wildlife_index=offset
 swim_dabble=0.0
 animal_avatar.configure(wildlife_index)
 bird_flight.configure(animal_avatar.profile.id,animal_avatar.profile.get("flight",{}))
 animal_avatar.scale=Vector3.ONE*metrics.factor
 visual_root.add_child(animal_avatar)
 model.hide()
 set_render_layer(render_layer)
 climb_correction=Basis.IDENTITY
 if mode=="CLIMB" and not animal_avatar.profile.get("climbs",false):_leave_tree()
 if mode=="FLY" and not animal_avatar.flight_capable():mode="LAND"
 if mode=="SWIM" and animal_avatar.controls.get("swim")=="none":mode="LAND"
 _clear_jump();_clear_catch()
 sound.stop()
 sound.stream=Wildlife.call_stream(animal_avatar.controls.get("voice",""))
 sound.pitch_scale=1.0
 action_name="";action_timer=0
 _play("Living_Idle")
 event_occurred.emit("frog_switched",{"species":character_name()})

func _process(delta: float) -> void:
 if not paused and is_instance_valid(model) and not is_instance_valid(animal_avatar):
  var drop: float = -swim_model_drop*metrics.factor if mode=="SWIM" else 0.0
  model.position.y=move_toward(model.position.y,drop,SWIM_MODEL_SETTLE_RATE*metrics.factor*delta)
 if is_instance_valid(animal_avatar) and not paused:
  var airborne := not is_on_floor()
  if is_physics_processing() and (animal_avatar.animal is Wildlife.Retriever or animal_avatar.grazer
   or animal_avatar.profile.id in [&"Opossum",&"PaintedTurtle",Wildlife.Lake.CRAYFISH_ID] or
   (animal_avatar.ground_stride and mode in ["LAND","WADE","CLIMB"])):return
  if not is_physics_processing() and animal_avatar.ground_mount:
   airborne=replica_wildlife_jump.y>.5
  var probe := Callable()
  if animal_avatar.ground_mount and is_on_floor() and is_physics_processing():probe = _animal_floor
  _animate_avatar(delta,velocity,airborne,probe)

func _animate_avatar(delta: float, motion: Vector3, airborne: bool, floor_probe := Callable(),
                     swim_forward_intent := NAN) -> void:
 var swim_pose := Vector3(swim_phase,swim_kick_power,swim_dabble)
 var jump_sample := (float(jump_pose) if jump_phase!=JumpPhase.NONE else 0.0) if is_physics_processing() else replica_wildlife_jump.x
 var depth := NAN
 if mode=="CLIMB" and animal_avatar.profile.id==&"Opossum" and tree_index>=0:
  floor_probe = _opossum_bark
 if woodland and animal_avatar.profile.id==&"PaintedTurtle" and mode in ["LAND","WADE"]:
  var shore := woodland.water_level_at(global_position.x,global_position.z)
  if not is_finite(shore):
   var beak: Vector3 = global_position+forward()*.24*metrics.factor
   shore = woodland.water_level_at(beak.x,beak.z)
  depth = (shore-global_position.y)/maxf(metrics.factor,.001)
 elif mode=="SWIM" and woodland and animal_avatar.profile.id==&"PaintedTurtle":
  depth = woodland.water_depth_at(global_position)/metrics.factor
  if action_name=="Wildlife_BedRest" and (action_timer>0. or animal_avatar.turtle_bed_rest>0.):
   floor_probe = _animal_floor
  if woodland.field_guide and depth<.21:
   var shade := woodland.field_guide.lily_cover(woodland.to_local(global_position),forward(),metrics.factor)
   swim_pose.z=shade*(1.-smoothstep(.115,.21,depth))
 elif woodland and (mode=="SWIM" and (animal_avatar.swim_tuning.get("surface_only",false)
  or (animal_avatar.imported and animal_avatar.imported.mustelid))
  or mode in ["LAND","WADE"] and (animal_avatar.profile.id in [&"GoldenRetriever",&"Opossum",&"sandhill-crane"]
   or animal_avatar.grazer and not animal_avatar.grazer.deer)):
  depth = woodland.water_depth_at(global_position)/maxf(metrics.factor,.001)
 if action_name in ["Wildlife_Feed","Wildlife_Biscuit"] and woodland and woodland.forage:
  var site := food_index if is_physics_processing() else replica_food_index
  if site>=0 and site<woodland.forage.sites.size():
   var patch := woodland.forage.sites[site]
   if animal_avatar.grazer:
    var tip := .088 if animal_avatar.grazer.deer else .056
    animal_avatar.grazer.meal = patch.to_global(Vector3.UP*tip)
   elif animal_avatar.animal is Wildlife.Bumblebee:
    animal_avatar.animal.nectar_target = patch.to_global(Wildlife.Forage.NECTAR_CENTER)
   elif animal_avatar.rig.has("checkerspot"):
    animal_avatar.rig.checkerspot.monarch.nectar_target = patch.to_global(Wildlife.Forage.NECTAR_CENTER)
   elif animal_avatar.profile.id==&"PaintedTurtle":
    animal_avatar.turtle_browsing = site in woodland.forage.by_species.get(Wildlife.Forage.TURTLE_PONDWEED,[])
    animal_avatar.turtle_meal = patch.global_position if animal_avatar.turtle_browsing else patch.to_global(Wildlife.DUCKWEED_FROND)
   elif animal_avatar.profile.id==&"Opossum":
    animal_avatar.opossum_meal = patch.to_global(Wildlife.OPOSSUM_BERRY)
   elif action_name=="Wildlife_Biscuit" and animal_avatar.animal is Wildlife.Retriever:
    animal_avatar.animal.biscuit_target = patch.to_global(Wildlife.Retriever.BISCUIT_CENTER)
 var dog := animal_avatar.animal as Wildlife.Retriever
 if dog and action_name=="Wildlife_Drink":
  var water := _retriever_water_point(dog)
  if water.is_finite():dog.drink_target = water
 animal_avatar.animate(delta,motion/maxf(metrics.factor,.001),mode,airborne,action_name,action_timer,
  bird_flight.pose,swim_pose,floor_probe,jump_sample,climb_phase,depth,swim_forward_intent)
 var imported := animal_avatar.imported
 if woodland and imported and imported.forager and imported.forager.raccoon:
  imported.forager.raccoon.contacts(delta,woodland.water_level_at)
 if woodland and imported and imported.fish and imported.fish.sift:
  imported.fish.sift.follow_bed(mode=="SWIM",_animal_floor.bind(metrics.factor),imported.root)
 if woodland and animal_avatar.turtle_touchdowns!=0:animal_avatar.play_turtle_steps(woodland)
 if woodland and animal_avatar.opossum_touchdowns!=0:
  animal_avatar.play_opossum_steps(woodland,Vector2(motion.x,motion.z).length()/metrics.factor)
 if woodland and is_physics_processing() and animal_avatar.animal is Wildlife.Strider:
  var taps: PackedVector3Array = animal_avatar.animal.ripple_points
  if not taps.is_empty():woodland.water_strider_contact(taps,animal_avatar.animal.global_basis.x.length())
 if woodland and animal_avatar.turtle_surface_touch.is_finite():
  woodland.turtle_surface_ripple(animal_avatar.turtle_surface_touch,metrics.factor)
 if woodland and animal_avatar.turtle_dive_touch.is_finite():
  woodland.turtle_dive_ripple(animal_avatar.turtle_dive_touch,metrics.factor)
 if woodland and dog and dog.lap_contact.is_finite():
  woodland.retriever_lap_ripple(dog.lap_contact,metrics.factor)

func _opossum_bark(point: Vector3) -> Dictionary:
 var tree: Dictionary = woodland.trees[tree_index]
 var surface := WoodlandWorld.bark_point(tree,point,0.0)
 var radial := WoodlandWorld.trunk_local_point(tree,surface)
 radial.y = 0.0
 return {"position":surface,"normal":tree.basis*radial.normalized(),"grip":climb_grip_weight(),"base_y":tree.center.y}

func _animal_floor(point: Vector3, size: float) -> Dictionary:
 var depth := .23
 if mode=="SWIM" and is_instance_valid(animal_avatar) and (animal_avatar.profile.id in [&"GoldenRetriever",&"Opossum"]
  or animal_avatar.grazer and animal_avatar.grazer.deer):
  depth = .56
 var hit := woodland.ground_hit(point+Vector3.UP*.19*size,point.y-depth*size,collision_mask,[get_rid()])
 return hit if not hit.is_empty() and hit.normal.y>=.65 else {}

func set_render_layer(value:int,node:Node=null):
 if node==null:render_layer=value;node=visual_root
 if node is VisualInstance3D:node.layers=value if value>0 else 1
 for child in node.get_children():set_render_layer(value,child)

func _play(clip,rate=1.0):
 if not player.has_animation(clip):return
 if clip!="Living_Idle" and clip!=FOLDED_REST:quiet_ground_time=0.0
 if foot_plant and (current_clip!=clip or (mode!="CLIMB" and not foot_plant.bark_tree.is_empty())
  or (clip=="Slow_Walk" and signf(rate)!=signf(player.speed_scale))):
  if not (clip=="Living_Idle" and foot_plant.standing):
   # Keep the torso settled as the first step leaves the standing pose.
   foot_plant.clear(foot_plant.standing and clip=="Slow_Walk")
 var jump_sample=clip=="Big_Jump" and is_zero_approx(rate)
 var surface_sample=(clip=="Climb" and mode=="CLIMB") or (clip=="Swim" and mode=="SWIM")
 var sampled=jump_sample or ((surface_sample or clip in [FEED_CLIP,FOLDED_REST]) and is_zero_approx(rate))
 player.speed_scale=1.0 if sampled else rate
 if current_clip!=clip or sampling_jump!=jump_sample:
  # A zero clip speed still allows the incoming blend to advance.
  player.play(clip,.045 if sampled else .12,0.0 if sampled else 1.0)
  current_clip=clip;sampling_jump=jump_sample

func _ground_animation(displacement:Vector3,yaw_delta:float,delta:float):
 var movement=Vector3(displacement.x,0,displacement.z)
 var speed=movement.length()/delta
 var branch:StaticBody3D
 if foot_plant and foot_plant.bark_root>=0 and mode=="LAND":
  var branch_tree=_grounded_perch_tree()
  if branch_tree>=0:branch=woodland.trees[branch_tree].perch.collider
 if speed<=.025*metrics.factor:
  var yaw_speed=absf(yaw_delta)/delta
  if yaw_speed>MIN_TURN_SPEED:
   var turn_left=(yaw_delta>0.0)!=reversed_turn_clips
   var clip="Turn_Left" if turn_left else "Turn_Right"
   if player.has_animation(clip):
    var duration=player.get_animation(clip).length
    _play(clip,minf(yaw_speed*duration/TURN_CYCLE_ANGLE,MAX_TURN_RATE))
    return
  if not animal_avatar and mode=="LAND" and get_floor_normal().y>=.96 and player.has_animation(FOLDED_REST):
   if quiet_ground_time>=FOLDED_REST_DELAY:
    var duration:=player.get_animation(FOLDED_REST).length
    quiet_ground_time=minf(quiet_ground_time+delta,FOLDED_REST_DELAY+duration)
    _play(FOLDED_REST,0.0)
    player.seek(quiet_ground_time-FOLDED_REST_DELAY,true,true)
    return
   quiet_ground_time+=delta
  else:quiet_ground_time=0.0
  if foot_plant:foot_plant.sample_standing(self,woodland,metrics.factor,delta,true,branch)
  _play("Living_Idle")
  return
 var rate=minf(speed/(walk_reference_speed*metrics.factor),walk_max_rate)
 # The forward stride's contact sweep must reverse when the frog backs up.
 if movement.dot(forward())<-.5*movement.length():rate=-rate
 _play("Slow_Walk",rate)
 if foot_plant and player.current_animation=="Slow_Walk":
  var footfalls=foot_plant.sample_ground(self,woodland,
   player.current_animation_position/player.current_animation_length,metrics.factor,delta,mode=="WADE",branch)
  if not footfalls.is_empty() and woodland.wading_footfalls(footfalls,metrics.factor):
   wade_step+=1
   wade_footfalls=footfalls

func _water_transition(clip):
 if not player or not player.has_animation(clip):return
 if action_timer>0 and not (action_name in ["Water_Entry","Shore_Exit"]):return
 action_name=clip;action_timer=.60
 _play(clip,player.get_animation(clip).length/action_timer)

func _update_water_contact(size:float,depth:float):
 var grounded=is_on_floor()
 # A turtle can float as soon as the water reaches the rim of its shell.
 var aquatic: Dictionary = animal_avatar.swim_tuning if animal_avatar else {}
 var entry := float(aquatic.get("entry_depth",SWIM_ENTER_DEPTH))
 var exit_depth := float(aquatic.get("exit_depth",SWIM_EXIT_DEPTH))
 if mode=="SWIM":
  if depth>=-.02*size and not (grounded and depth<=exit_depth*size):return
  _cancel_swim_jump()
  mode="LAND"
  shore_exit_pending=true
 if animal_avatar and animal_avatar.controls.get("swim")=="none" and depth>=entry*size:
  # A non-swimming bird aborts a landing in deep water.
  take_off()
  return
 if depth>=entry*size and not (jump_phase==JumpPhase.FLIGHT and velocity.y>0.0):
  shore_exit_pending=false
  _clear_jump()
  mode="SWIM";hop_impulse=Vector3.ZERO;swim_phase=0.0
  _water_transition("Water_Entry");event_occurred.emit("water_entry",{})
  return
 if grounded:
  var wet_threshold=WADE_DRY_DEPTH if mode=="WADE" else WADE_ENTER_DEPTH
  mode="WADE" if depth>=wet_threshold*size else "LAND"
  if shore_exit_pending:
   shore_exit_pending=false
   _water_transition("Shore_Exit");event_occurred.emit("shore_exit",{})
 elif depth<=0.0 and mode=="WADE":mode="LAND"

func _sample_jump(phase:float):
 jump_pose=phase
 _play("Big_Jump",0.0)
 if player.current_animation=="Big_Jump":
  # Leave the player running so the next grounded clip can blend from this pose.
  player.seek(minf(phase,.999)*player.current_animation_length,true,true)

func _sample_climb(phase:float,grip:float=1.0):
 if current_clip!="Climb" or phase!=climb_phase:
  climb_phase=phase
  _sample_loop("Climb",phase)
 if foot_plant and tree_index>=0 and tree_index<woodland.trees.size():
  foot_plant.sample_bark(woodland.trees[tree_index],global_position,phase,metrics.factor,_climb_cycle_distance(),grip)

func _climb_cycle_distance()->float:
 if not foot_plant:return CLIMB_CYCLE_DISTANCE
 var normalized_radius=0.0
 if woodland and tree_index>=0 and tree_index<woodland.trees.size():
  var tree:Dictionary=woodland.trees[tree_index]
  var height=WoodlandWorld.trunk_local_point(tree,global_position).y
  normalized_radius=WoodlandWorld.trunk_radius_at(tree,height)/metrics.factor
 return foot_plant.climb_cycle_distance(CLIMB_CYCLE_DISTANCE,normalized_radius)

func _sample_loop(clip:String,phase:float):
 _play(clip,0.0)
 if player.current_animation==clip:
  player.seek(fposmod(phase,1.0)*player.current_animation_length,true,true)

func _sample_swim(phase:float):
 if current_clip=="Swim" and phase==swim_phase:return
 swim_phase=phase
 _sample_loop("Swim",phase)

func _swim_animation(displacement:Vector3,planar_input:bool,depth_input:bool,delta:float,tuning:Dictionary={}):
 var kick_step=displacement if planar_input else Vector3.UP*displacement.y
 if not depth_input:kick_step.y=0.0
 var distance=kick_step.length()/metrics.factor
 if animal_avatar and animal_avatar.animal is Wildlife.Retriever:
  var cruise: float = float(tuning.get("speed",FrogBodyMetrics.SWIM_SPEED))*metrics.factor
  var advance := clampf(Vector2(kick_step.x,kick_step.z).length()/(delta*cruise),0.,1.)
  swim_kick_power=lerpf(Wildlife.Retriever.TREAD_EFFORT,1.,advance)
  var cycle_rate := lerpf(Wildlife.Retriever.TREAD_RATE,cruise/(metrics.factor*float(tuning.get("cycle",SWIM_CYCLE_DISTANCE))),advance)
  _sample_swim(swim_phase+minf(cycle_rate,SWIM_MAX_CYCLES_PER_SECOND)*delta)
  return
 if distance>SWIM_STOP_SPEED*delta:
  var cycle_distance := float(tuning.get("cycle",SWIM_CYCLE_DISTANCE))
  var cycles=minf(distance/cycle_distance,SWIM_MAX_CYCLES_PER_SECOND*delta)
  if tuning.is_empty() and planar_input:
   cycles=maxf(cycles,SWIM_MIN_CYCLES_PER_SECOND*delta)
  if planar_input:
   var planar_distance=Vector2(displacement.x,displacement.z).length()
   var speed: float = float(tuning.get("speed",FrogBodyMetrics.SWIM_SPEED))*metrics.factor
   swim_kick_power=clampf(planar_distance/(delta*speed),0.0,1.0)
  _sample_swim(swim_phase+cycles)
 elif tuning.is_empty():
  # Finish forward through the tuck and kick, then hold the extended glide.
  # The finishing stroke carries no propulsion or wake power.
  var phase := fposmod(swim_phase,1.0)
  var in_glide := phase>=SWIM_GLIDE_PHASE-.00001 and phase<=SWIM_GLIDE_END_PHASE
  var remaining := 0.0 if in_glide else fposmod(SWIM_GLIDE_PHASE-phase,1.0)
  _sample_swim(swim_phase+minf(remaining,SWIM_FINISH_CYCLES_PER_SECOND*delta))
 else:
  _sample_swim(swim_phase)

func swim_wake_feet()->PackedVector3Array:
 if animal_avatar and animal_avatar.profile.id==Wildlife.Lake.CRAYFISH_ID:return PackedVector3Array()
 if animal_avatar and not animal_avatar.swim_tuning.is_empty():
  return animal_avatar.paddle_tips()
 var points=PackedVector3Array()
 if foot_plant:
  for index in [1,3]:
   var toe=foot_plant.limbs[index].tip
   points.append(skeleton.to_global(skeleton.get_bone_global_pose(toe).origin))
  return points
 # Procedural starter frogs lack the calibrated hind-toe bones.
 var rear=global_position-forward()*(.26*metrics.factor)
 var side=forward().cross(Vector3.UP)*(.09*metrics.factor)
 return PackedVector3Array([rear-side,rear+side])

func _swim_vertical_velocity(command:float,controlled:bool,depth:float,delta:float,draft:=SWIM_FLOAT_DEPTH)->float:
 var size=metrics.factor
 var acceleration=SWIM_VERTICAL_ACCEL*size
 if controlled and command<0.0:return move_toward(velocity.y,command,acceleration*delta)
 var distance=depth-(SWIM_RISE_DEPTH if controlled else draft)*size
 var float_speed=SWIM_FLOAT_SPEED*size
 var gain=SWIM_RISE_GAIN if controlled else SWIM_FLOAT_GAIN
 var speed=clampf(distance*gain,-float_speed,command if controlled else float_speed)
 # Reserve this tick's travel before budgeting the remaining braking distance.
 var brake_step=acceleration*delta
 var safe_speed=sqrt(brake_step*brake_step+2.0*acceleration*absf(distance))-brake_step
 var next=move_toward(velocity.y,clampf(speed,-safe_speed,safe_speed),brake_step)
 if next>0.0 and distance>=0.0:return minf(next,distance/delta)
 if next<0.0 and distance<=0.0:return maxf(next,distance/delta)
 return next

func _update_free_pose(vertical_step:float,depth_input:bool,delta:float):
 var target_pitch=0.0
 if mode=="SWIM" and depth_input and action_timer<=0.0:
  var vertical_speed=vertical_step/(delta*metrics.factor)
  target_pitch=-SWIM_PITCH_LIMIT*clampf(vertical_speed/SWIM_VERTICAL_SPEED,-1.0,1.0)
 # Ease back to level during an unpowered float, a shore exit, or a leap.
 swim_pitch=move_toward(swim_pitch,target_pitch,SWIM_PITCH_RATE*delta)
 _update_climb_pose(Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,swim_pitch),delta)

func _start_flight():
 jump_phase=JumpPhase.FLIGHT
 jump_launch_speed=velocity.y
 action_timer=jump_duration
 _sample_jump(JUMP_PUSH_POSE)
 event_occurred.emit("jump",{})

func _push_from_ground():
 var launch=sqrt(jump_factor)
 if action_name=="Wildlife_Pounce":
  var speed := FoxPounce.RANGE*9./(2.*FoxPounce.RISE_SPEED)
  hop_impulse=forward()*(speed*launch)
  velocity=hop_impulse+Vector3.UP*(FoxPounce.RISE_SPEED*launch)
  coyote=0
  _start_flight()
  return
 if animal_avatar and animal_avatar.grazer:
  var deer := animal_avatar.grazer.deer
  var run := Vector3(velocity.x,0.,velocity.z)
  hop_impulse=(run+forward()*((1.27 if deer else .86)*launch)).limit_length((2.10 if deer else 1.55)*launch)
  velocity=hop_impulse+Vector3.UP*((2.69 if deer else 2.12)*launch)
  coyote=0
  _start_flight()
  return
 if animal_avatar and animal_avatar.animal is Wildlife.Retriever:
  var run_up := Vector3(velocity.x,0.0,velocity.z)
  hop_impulse=(run_up+forward()*(.62*launch)).limit_length(1.37*launch)
  velocity=hop_impulse+Vector3.UP*(2.38*launch)
  coyote=0
  _start_flight()
  return
 if animal_avatar and animal_avatar.imported and animal_avatar.imported.feline:
  var spring: Vector2 = animal_avatar.imported.feline.fit.launch
  var run_up := Vector3(velocity.x,0.0,velocity.z)
  hop_impulse=(run_up*.55+forward()*(spring.x*launch)).limit_length(spring.x*1.53*launch)
  velocity=hop_impulse+Vector3.UP*(spring.y*launch)
  coyote=0
  _start_flight()
  return
 velocity.y=3.1*launch;hop_impulse=forward()*(1.1*launch);coyote=0
 var takeoff=Vector2(velocity.x,velocity.z).limit_length(FrogBodyMetrics.WALK_SPEED*launch)
 velocity.x=takeoff.x;velocity.z=takeoff.y
 _start_flight()

func _prepare_jump():
 jump_factor=metrics.factor;jump_duration=.68*sqrt(jump_factor)
 action_name="Big_Jump"

func _can_launch_from_water()->bool:
 var depth=woodland.water_depth_at(global_position)
 return is_finite(depth) and depth<=SWIM_JUMP_DEPTH*metrics.factor

func _cancel_swim_jump():
 swim_jump_pending=false
 swim_jump_blocked_time=0.0

func _push_from_water():
 _cancel_swim_jump()
 _prepare_jump()
 var launch=sqrt(jump_factor)
 mode="LAND";velocity.y=SWIM_JUMP_SPEED*launch
 hop_impulse=forward()*(1.3*launch)
 _start_flight()

func _update_swim_jump(rise_attempt:bool,step_y:float,delta:float)->bool:
 if not swim_jump_pending:return false
 if _can_launch_from_water():
  _push_from_water()
  return true
 if rise_attempt and step_y<=.0001*metrics.factor:
  swim_jump_blocked_time+=delta
  if swim_jump_blocked_time>=SWIM_JUMP_BLOCK_TIME:_cancel_swim_jump()
 else:swim_jump_blocked_time=0.0
 return false

func _grounded_perch_tree()->int:
 var walkable=cos(floor_max_angle)
 for i in get_slide_collision_count():
  var hit=get_slide_collision(i)
  if hit.get_normal().y<walkable:continue
  var index=woodland.tree_index_for_perch(hit.get_collider())
  if index>=0:return index
 # Floor snapping can support the frog without a recorded slide collision.
 var reach=.06*metrics.factor
 var floor_hit=woodland.ground_hit(position+Vector3.UP*reach,position.y-reach,collision_mask,[get_rid()])
 if floor_hit.is_empty() or floor_hit.normal.y<walkable:return -1
 return woodland.tree_index_for_perch(floor_hit.collider)

func _request_jump():
 if animal_avatar and animal_avatar.controls.get("x") in ["burst","brace"] and mode!="CLIMB":
  if action_timer>0. and action_name.begins_with("Wildlife_"):return
  if animal_avatar.profile.id==Wildlife.Lake.CRAYFISH_ID:
   if mode=="SWIM" and woodland and woodland.water_depth_at(global_position)>=-Wildlife.Lake.CRAYFISH_FLIP_BED*metrics.factor:
    action_name="Wildlife_Burst";action_timer=Wildlife.Lake.CRAYFISH_FLIP_TIME
   else:
    action_name="Wildlife_Brace";action_timer=Wildlife.Lake.CRAYFISH_GUARD_TIME
   return
  if animal_avatar.controls.x=="burst":
   action_name="Wildlife_Burst";action_timer=.52
   if animal_avatar.animal is Wildlife.Strider:action_timer=Wildlife.Strider.BURST_TIME
   velocity += forward()*1.68*metrics.factor
   if mode!="SWIM" and is_on_floor():velocity.y=.87*metrics.factor
  else:
   action_name="Wildlife_Brace";action_timer=.68
   if animal_avatar.animal is Wildlife.Pillbug:action_timer=Wildlife.Pillbug.CURL_TIME
  return
 if animal_avatar and animal_avatar.controls.get("x")=="shell":
  if mode=="SWIM":
   if action_timer>0. and action_name!="Water_Entry":return
   if woodland.water_depth_at(global_position)<=Wildlife.TURTLE_DIVE_START_DEPTH*metrics.factor:
    action_name="Wildlife_Dive";action_timer=Wildlife.TURTLE_DIVE_TIME
  elif action_timer<=0. or action_name not in ["Wildlife_Shell","Wildlife_Call"]:
   action_name="Wildlife_Shell";action_timer=animal_avatar.controls.call_time
  return
 if jump_phase in [JumpPhase.CROUCH,JumpPhase.FLIGHT]:return
 if mode=="SWIM":
  if swim_jump_pending:_cancel_swim_jump()
  elif _can_launch_from_water():_push_from_water()
  else:
   _clear_jump()
   action_timer=0.0;action_name="";swim_jump_pending=true
  return
 if mode!="CLIMB" and not is_on_floor() and coyote<=0:return
 perch_exit_input=Vector2.ZERO
 _prepare_jump()
 if animal_avatar and animal_avatar.profile.id==FoxPounce.SOURCE and mode=="LAND" and is_on_floor():
  var speed := Vector2(velocity.x,velocity.z).length()
  if speed<.57*metrics.factor and _fox_pounce_has_footing(metrics.factor):
   action_name="Wildlife_Pounce"
   jump_duration=(2.*FoxPounce.RISE_SPEED/9.+.065)*sqrt(jump_factor)
 if mode=="CLIMB":
  var launch=sqrt(jump_factor)
  if animal_avatar and animal_avatar.ground_stride:animal_avatar.ground_stride.transfer.clear()
  jump_source_tree=tree_index
  var radial:Vector3=facing_basis().y
  radial.y=0.0
  radial=radial.normalized()
  _leave_tree(true)
  heading=atan2(radial.x,radial.z)
  hop_impulse=radial*(1.8*launch);velocity=hop_impulse+Vector3.UP*(2.7*launch)
  _start_flight()
 elif is_on_floor():
  jump_source_tree=_grounded_perch_tree()
  jump_phase=JumpPhase.CROUCH;jump_elapsed=0.0;action_timer=0.0
  _sample_jump(0.0)
 else:_push_from_ground()

func _fox_pounce_has_footing(size: float) -> bool:
 for fraction: float in [.38,.71,1.]:
  var point: Vector3 = global_position+forward()*(FoxPounce.RANGE*size*fraction)
  var foot := _animal_floor(point,size)
  if foot.is_empty() or absf(float(foot.position.y)-global_position.y)>.17*size:
   return false
  if woodland.water_depth_at(foot.position)>.016*size:return false
 return true

func _clear_jump():
 jump_source_tree=-1
 _cancel_swim_jump()
 if jump_phase==JumpPhase.NONE:return
 jump_phase=JumpPhase.NONE;action_timer=0.0;action_name=""
 hop_impulse=Vector3.ZERO

func _jump_recovery_time()->float:
 if action_name=="Wildlife_Pounce":
  return clampf(FoxPounce.LANDING_TIME*sqrt(jump_factor),.13,.34)
 if animal_avatar and animal_avatar.animal is Wildlife.Retriever:
  return clampf(.20*sqrt(jump_factor),.11,.33)
 return clampf(.13*sqrt(jump_factor),.08,.23)

func _update_jump_pose(delta:float):
 if jump_phase==JumpPhase.FLIGHT:
  if is_on_floor() and velocity.y<=0:
   if animal_avatar and (animal_avatar.animal is Wildlife.Retriever or animal_avatar.grazer
    or action_name=="Wildlife_Pounce" or (animal_avatar.imported and animal_avatar.imported.feline)):
    _sample_jump(JUMP_BRACE_POSE)
   jump_phase=JumpPhase.LANDING;jump_elapsed=0.0;landing_pose=jump_pose
   hop_impulse=Vector3.ZERO;action_timer=0.0
   return
  var target=lerpf(JUMP_PUSH_POSE,JUMP_APEX_POSE,1.0-clampf(velocity.y/jump_launch_speed,0.0,1.0))
  if velocity.y<0:
   target=lerpf(JUMP_APEX_POSE,JUMP_BRACE_POSE,clampf(-velocity.y/jump_launch_speed,0.0,1.0))
  # Limit the pose change after a head hit or a sudden downward collision.
  _sample_jump(move_toward(jump_pose,maxf(jump_pose,target),delta*3.0))
 elif jump_phase==JumpPhase.LANDING:
  jump_elapsed+=delta
  var recover=_jump_recovery_time()
  if jump_elapsed>=recover or not is_on_floor():_clear_jump()
  else:_sample_jump(lerpf(landing_pose,1.0,jump_elapsed/recover))

func can_fly() -> bool:
 return animal_avatar != null and animal_avatar.flight_capable()

func take_off() -> void:
 if paused or not can_fly() or (rides and rides.active()):
  return
 if mode == "FLY":
  bird_flight.approaching = false
  return
 release_contacts()
 mode = "FLY"
 velocity.y = bird_flight.launch()*metrics.factor

func _turtle_bed_gap(size: float) -> float:
 if not woodland or woodland.water_depth_at(global_position)<Wildlife.TURTLE_BED_DEPTH*size:return INF
 var hit := _animal_floor(global_position,size)
 if hit.is_empty() or hit.normal.y<.82:return INF
 return maxf(0.,global_position.y-float(hit.position.y))/size

func request_action(action):
 if action=="reset":reset_position();return
 if paused:return
 if action=="jump" and rides and rides.active():rides.jump_out();return
 if action=="reset_size":try_resize(1.0);return
 var kind: StringName = animal_avatar.profile.id if animal_avatar else &""
 if kind==&"GoldenRetriever" and action_name=="Wildlife_Drink" and action in ["catch_fly","jump"]:
  if action_timer>0. or animal_avatar.animal.drink_blend>0.:
   action_timer=minf(action_timer,Wildlife.Retriever.DRINK_RECOVERY)
   return
 if kind==&"Opossum" and action_name=="Wildlife_Bedding" and action_timer>0. and (
  action in ["silly","jump","croak","catch_fly"]):
  action_name="";action_timer=0.0
  if action=="silly":return
 if kind==&"Opossum" and action_name=="Wildlife_Groom" and action in ["silly","jump"]:
  if action_timer>0. or animal_avatar.opossum_groom>0.:
   action_timer=minf(action_timer,Wildlife.OPOSSUM_GROOM_EXIT)
   return
 if kind==&"GoldenRetriever" and action_name=="Wildlife_Scratch" and action in ["silly","jump"]:
  if action_timer>0. or animal_avatar.animal.scratch_blend>0.:
   action_timer=minf(action_timer,Wildlife.Retriever.SCRATCH_RECOVERY)
   return
 if kind==&"GoldenRetriever" and action_name=="Wildlife_Down" and action in ["silly","jump"]:
  if action_timer>0. or animal_avatar.animal.down_blend>0.:
   action_timer=minf(action_timer,Wildlife.Retriever.DOWN_RECOVERY)
   return
 if kind==&"PaintedTurtle" and action in ["silly","jump","croak","catch_fly"]:
  if action_name=="Wildlife_BedRest" and action_timer>0.:
   action_timer=minf(action_timer,Wildlife.TURTLE_BED_EXIT)
   return
  if action=="silly" and mode=="SWIM":
   if action_timer>0. or _turtle_bed_gap(metrics.factor)>Wildlife.TURTLE_BED_REACH:return
   action_name="Wildlife_BedRest";action_timer=Wildlife.TURTLE_BED_HOLD
   event_occurred.emit("silly",{"clip":"Rest on the pond bed"})
   return
 if action=="silly" and kind in [&"PaintedTurtle",&"Opossum"]:
  if action_name=="Wildlife_Play" and action_timer>0.:
   var release := Wildlife.TURTLE_BASK_EXIT if kind==&"PaintedTurtle" else Wildlife.OPOSSUM_FEINT_EXIT
   action_timer=minf(action_timer,release)
   return
  if mode!="LAND" or not is_on_floor():return
 elif kind==&"PaintedTurtle" and action_name=="Wildlife_Play" and action in ["jump","croak","catch_fly"]:
  action_timer=0.
 if action=="jump":
  if can_fly():
   if mode=="FLY":
    bird_flight.approaching=not bird_flight.approaching
   else:
    take_off()
   return
  _request_jump();return
 if jump_phase in [JumpPhase.CROUCH,JumpPhase.FLIGHT]:return
 if action_timer>0 and not (action_name in ["Water_Entry","Shore_Exit"]):return
 if animal_avatar and action in ["catch_fly","croak","silly"]:
  action_name={"catch_fly":"Wildlife_Feed","croak":"Wildlife_Call","silly":"Wildlife_Play"}[action]
  action_timer=.45
  if action=="silly":
   var gesture := animal_avatar.next_gesture()
   if gesture[0] in ["Wildlife_Down","Wildlife_Scratch"] and (mode!="LAND" or not is_on_floor()):
    action_name="";action_timer=0.
    return
   action_name=gesture[0];action_timer=gesture[1]
   event_occurred.emit("silly",{"clip":gesture[2]})
  if action=="croak" and sound.stream:
   action_timer=float(animal_avatar.controls.get("call_time",maxf(.45,sound.stream.get_length())))
   sound.play()
  if action=="catch_fly":
   action_timer=float(animal_avatar.controls.get("feed_time",.45))
   food_index = food_target()
   if Wildlife.AERIAL_HUNTS.has(kind):
    var hunter = animal_avatar.rig[Wildlife.AERIAL_HUNTS[kind].rig]
    hunter.caught = false
    catch_index = fly_target()
   if animal_avatar.animal is Wildlife.Bumblebee:
    animal_avatar.animal.nectar_target = woodland.forage.sites[food_index].to_global(Wildlife.Forage.NECTAR_CENTER) if food_index>=0 else Vector3.INF
   if animal_avatar.rig.has("checkerspot"):
    animal_avatar.rig.checkerspot.monarch.nectar_target = woodland.forage.sites[food_index].to_global(Wildlife.Forage.NECTAR_CENTER) if food_index>=0 else Vector3.INF
   if animal_avatar.profile.id==&"monarch-butterfly":
    var mouth = animal_avatar.imported.insect.monarch
    mouth.nectar_target = Vector3.INF
    if food_index>=0:
     mouth.nectar_target = woodland.forage.sites[food_index].to_global(Wildlife.Forage.NECTAR_CENTER)
   if animal_avatar.profile.id==&"PaintedTurtle":
    animal_avatar.turtle_meal = Vector3.INF
    animal_avatar.turtle_swallow = false
    animal_avatar.turtle_browsing = food_index>=0 and _forage_diet()==Wildlife.Forage.TURTLE_PONDWEED
    if food_index<0:action_timer=.45
   elif animal_avatar.profile.id==&"Opossum":
    animal_avatar.opossum_meal = Vector3.INF
    animal_avatar.opossum_chewing = false
    if food_index<0:
     action_timer=.45
     if mode=="LAND" and is_on_floor():
      action_name="Wildlife_Sniff";action_timer=Wildlife.OPOSSUM_SNIFF_TIME
   if animal_avatar.animal is Wildlife.Retriever:
    animal_avatar.animal.biscuit_target = Vector3.INF
    animal_avatar.animal.biscuit_taken = false
    if food_index>=0:
     action_name="Wildlife_Biscuit"
     action_timer=Wildlife.Retriever.BISCUIT_DURATION
    elif is_on_floor():
     var dog := animal_avatar.animal as Wildlife.Retriever
     var water := _retriever_water_point(dog)
     if water.is_finite():
      dog.drink_target = water
      action_name="Wildlife_Drink"
      action_timer=Wildlife.Retriever.DRINK_DURATION
     elif mode=="LAND":
      action_name="Wildlife_Sniff"
      action_timer=Wildlife.Retriever.SNIFF_DURATION
  return
 if action in ["catch_fly","croak","silly"]:_clear_jump()
 match action:
  "catch_fly":
   catch_index=fly_target();catch_timer=TONGUE_IMPACT_TIME
   if catch_index>=0:
    catch_endpoint=woodland.flies[catch_index].node.global_position
    if mode!="CLIMB":heading=atan2(catch_endpoint.x-position.x,catch_endpoint.z-position.z)
   action_name=FEED_CLIP;action_timer=feed_duration
   _sample_feed_pose(0.0)
   event_occurred.emit("tongue_snap",{"target_found":catch_index>=0})
  "croak":
   action_name="Croak";action_timer=player.get_animation("Croak").length;_play("Croak");sound.pitch_scale=SPECIES[species].pitch;sound.play();event_occurred.emit("croak",{})
  "silly":
   action_name=SILLY[rng.randi_range(0,SILLY.size()-1)];action_timer=player.get_animation(action_name).length;_play(action_name);event_occurred.emit("silly",{"clip":action_name})

func release_contacts():
 perch_exit_input=Vector2.ZERO
 wade_footfalls.clear()
 _clear_jump()
 if foot_plant:foot_plant.clear()
 if animal_avatar:animal_avatar.release_footholds()
 if mode=="CLIMB":_leave_tree()
 if mode=="FLY":mode="LAND"
 bird_flight.reset()
 swim_dabble=0.0
 _clear_climb_pose()
 swim_pitch=0.0
 shore_exit_pending=false
 tree_index=-1
 _clear_catch()

func reset_position(checked_spawn:Variant=null):
 var destination=woodland.spawn_point
 if checked_spawn is Vector3:destination=checked_spawn
 elif not is_equal_approx(metrics.factor,1.0):
  var result=FrogPlacement.arrival(woodland,destination,metrics.factor,1,[get_rid()])
  if result.is_empty():
   for candidate in woodland.recovery_points:
    result=FrogPlacement.arrival(woodland,candidate,metrics.factor,1,[get_rid()])
    if not result.is_empty():break
  if result.is_empty() and is_instance_valid(last_safe_world) and last_safe_world==woodland:
   result=FrogPlacement.arrival(woodland,last_safe_position,metrics.factor,1,[get_rid()])
  if result.is_empty():
   _resize_warning("No clear recovery spot at this size. Shrink to recover.");return false
  destination=result.position
 release_contacts()
 quiet_ground_time=0.0
 position=destination;velocity=Vector3.ZERO;hop_impulse=Vector3.ZERO;heading=woodland.spawn_heading;mode="LAND";action_timer=0;grab_cooldown=1;current_clip="";visual_root.basis=Basis(Vector3.UP,heading)
 model.position.y=0.0
 coyote=0.0
 last_safe_position=destination;last_safe_world=woodland
 return true

func _resize_warning(reason:String):
 resize_blocked=true;resize_message=reason
 # Refresh the HUD and network state on every blocked attempt, even if
 # another attempt just displayed the same warning.
 var now := Time.get_ticks_msec()
 resize_blocked_until=now+1500
 if now>resize_notice_after:
  resize_notice_after=resize_blocked_until
  event_occurred.emit("resize_blocked",{"reason":reason})

func _can_climb(tree:Dictionary,size:float)->bool:
 return FrogBodyMetrics.BASE_RADIUS*size<=float(tree.radius)*2 and float(tree.height)>.5*size

func _climb_height_range(tree:Dictionary,size:float)->Vector2:
 return Vector2(.16*size,tree.height-.30*size)

func _climb_resize_obstruction(size:float)->String:
 if mode!="CLIMB":return ""
 var tree=woodland.trees[tree_index]
 if not _can_climb(tree,size):return "Trunk is too small. Jump off to grow."
 var heights=_climb_height_range(tree,size)
 var height=WoodlandWorld.trunk_local_point(tree,position).y
 if height<heights.x or height>heights.y:
  return "Move away from the end of the trunk to grow."
 return ""

func _climb_radius(tree:Dictionary,angle:float,height:float,size:float)->float:
 var radial:Vector3=tree.basis*Vector3(sin(angle),0,cos(angle))
 # The upright capsule needs extra room where the trunk leans over its upper end.
 var lean_clearance=maxf(0.0,-radial.y)*(FrogBodyMetrics.BASE_HEIGHT-FrogBodyMetrics.BASE_RADIUS)
 return WoodlandWorld.trunk_radius_at(tree,height)+(TRUNK_OFFSET+lean_clearance)*size

func _trunk_position(tree:Dictionary,angle:float,height:float,size:float)->Vector3:
 var radius=_climb_radius(tree,angle,height,size)
 return WoodlandWorld.trunk_point(tree,Vector3(radius*sin(angle),height,radius*cos(angle)))

func _resized_position(size:float)->Vector3:
 if mode!="CLIMB" or tree_index<0:return position
 var tree=woodland.trees[tree_index]
 return _trunk_position(tree,climb_angle,WoodlandWorld.trunk_local_point(tree,position).y,size)

func _fits_size(size:float)->bool:
 # The current contact must still be legal after the next climb update.
 if not _climb_resize_obstruction(size).is_empty():return false
 var foot=_resized_position(size)
 if not FrogPlacement.within_bounds(woodland,foot,size):return false
 if not woodland.surface_ready(foot,FrogBodyMetrics.BASE_RADIUS*size):return false
 return FrogPlacement.fits(get_world_3d().direct_space_state,foot,size,1,[get_rid()])

func _apply_size(factor:float,keep_ground_contacts:=false):
 if foot_plant and not keep_ground_contacts:foot_plant.clear()
 metrics.factor=factor
 collision_shape.shape=FrogBodyMetrics.capsule(factor);collision_shape.position.y=.15*factor
 model.scale=Vector3.ONE*(FROG_MODEL_SCALE*factor);floor_snap_length=.18*factor;safe_margin=.001*factor;sound.max_distance=15*factor
 if animal_avatar:animal_avatar.scale=Vector3.ONE*factor

func arrive_at_default_size(checked_spawn:Vector3):
 # Travel validates this position with the default capsule before committing.
 # Apply dimensions here rather than testing growth at the previous location.
 _apply_size(FrogBodyMetrics.DEFAULT_FACTOR)
 resize_blocked=false;resize_message="";resize_notice_after=0;resize_blocked_until=0
 reset_position(checked_spawn)

func try_resize(requested:float,continuous:=false)->bool:
 if rides and rides.active():rides.notify("Step off the ride before resizing.");return false
 if not is_finite(requested) or requested<=0:return false
 var target=clampf(requested,FrogBodyMetrics.MIN_FACTOR,FrogBodyMetrics.MAX_FACTOR)
 var old=metrics.factor;resize_blocked=false;resize_message=""
 if is_equal_approx(target,old):return true
 var complete=_fits_size(target)
 if not complete:
  var obstruction=_climb_resize_obstruction(target)
  var low=old;var high=target
  # Keep the largest safe growth, or the nearest safe shrink on a trunk.
  for i in range(10):
   var mid=(low+high)*.5
   if _fits_size(mid):low=mid
   else:high=mid
  target=low
  _resize_warning("Space is too tight to resize here." if obstruction.is_empty() else obstruction)
 if absf(target-old)>.000001:
  var planting=foot_plant and (current_clip=="Slow_Walk" or foot_plant.standing)
  var keep_ground_contacts=continuous and planting and is_on_floor() and mode in ["LAND","WADE"]
  position=_resized_position(target);_apply_size(target,keep_ground_contacts)
  if catch_timer!=-1.0 and catch_index>=0 and _tongue_origin().distance_to(catch_endpoint)>metrics.tongue_range():_clear_catch()
  if is_on_floor():last_safe_position=position;last_safe_world=woodland
 return complete

func _resize_input(delta:float):
 if absf(controls.size_axis)>.001:
  try_resize(metrics.factor*exp(controls.size_axis*FrogBodyMetrics.LOG_RATE*delta),true)
 elif Time.get_ticks_msec()>resize_blocked_until:resize_blocked=false;resize_message=""


func forward():
 return Vector3(sin(heading),0,cos(heading))

func facing_basis():
 if mode=="CLIMB":
  var radial=Vector3(sin(climb_angle),0,cos(climb_angle))
  var frame: Basis = woodland.trees[tree_index].basis*Basis(radial.cross(Vector3.UP),radial,Vector3.UP)
  if animal_avatar and animal_avatar.profile.id==&"Opossum":
   frame *= Basis(Vector3.UP,animal_avatar.ground_stride.trunk_angle())
  return frame
 return Basis(Vector3.UP,heading)

func eye_position():
 if animal_avatar:return animal_avatar.camera_eye()
 if skeleton:
  var l=skeleton.find_bone("FX_eye.L");var r=skeleton.find_bone("FX_eye.R")
  if l>=0 and r>=0:
   var eyes=skeleton.to_global((skeleton.get_bone_global_pose(l).origin+skeleton.get_bone_global_pose(r).origin)*.5)
   # Skeleton modifiers restore the raw bone poses after updating the skin.
   return eyes+bark_pose_offset()
 return position+Vector3(0,.23*metrics.factor,0)

func _bind_tongue_anchor():
 tongue_anchor_bone=skeleton.find_bone("Tongue")
 if tongue_anchor_bone<0:tongue_anchor_bone=skeleton.find_bone("FX_tongue_1")
 tongue_anchor_offset=Vector3.ZERO
 if tongue_anchor_bone<0 and model.get_meta("starter_model",false):
  tongue_anchor_bone=skeleton.find_bone("FX-jaw")
  # The starter mesh's lower lip extends forward of its jaw hinge.
  tongue_anchor_offset=Vector3(0,.003,.020)

func _tongue_origin()->Vector3:
 if tongue_anchor_bone>=0:
  var local=skeleton.get_bone_global_pose(tongue_anchor_bone)*tongue_anchor_offset
  return skeleton.to_global(local)+bark_pose_offset()
 return eye_position()-facing_basis().y*(.055*metrics.factor)

func fly_target()->int:
 if animal_avatar:
  var hunt: Dictionary = Wildlife.AERIAL_HUNTS.get(animal_avatar.profile.id,{})
  if hunt.is_empty() or mode!="FLY":return -1
  return woodland.nearest_fly(_aerial_basket(hunt),float(hunt.radius)*metrics.factor,[get_rid()])
 return woodland.nearest_fly(_tongue_origin(),metrics.tongue_range(),[get_rid()])


func _aerial_basket(hunt: Dictionary) -> Vector3:
 return animal_avatar.animal.to_global(hunt.basket)+forward()*float(hunt.lead)*metrics.factor


func _aerial_catch(hunt: Dictionary) -> void:
 var index: int = catch_index
 catch_index = -1
 if mode!="FLY" or index<0 or index>=woodland.flies.size():return
 var center := _aerial_basket(hunt)
 var prey: Vector3 = woodland.flies[index].node.global_position
 if center.distance_to(prey)>float(hunt.radius)*metrics.factor:return
 if not woodland.tongue_path_clear(center,prey,[get_rid()]) or not woodland.catch_fly(index):return
 animal_avatar.rig[hunt.rig].caught = true
 var kind: StringName = animal_avatar.profile.id
 meals[kind] = meals.get(kind,0)+1
 event_occurred.emit("food_eaten",{"food":"Flying insects","count":meals[kind]})


func _forage_diet() -> StringName:
 var kind: StringName = animal_avatar.profile.id
 if kind==&"PaintedTurtle" and mode=="SWIM" and woodland and woodland.water_depth_at(global_position)>.19*metrics.factor:
  return Wildlife.Forage.TURTLE_PONDWEED
 return animal_avatar.controls.get("diet",kind)


func food_target() -> int:
 if not animal_avatar or not woodland.forage or (rides and rides.active()):return -1
 if not is_physics_processing():return replica_food_index
 var diet := _forage_diet()
 if diet==&"":return -1
 if Wildlife.Forage.floating(diet):
  if mode not in ["WADE","SWIM"]:return -1
 elif mode not in ["LAND","WADE"] or not is_on_floor():return -1
 return woodland.forage.nearest(diet,global_position,forward(),metrics.factor,
  woodland.tongue_path_clear,[get_rid()],animal_avatar.controls.get("reach",0.))


func _retriever_water_point(dog: Wildlife.Retriever) -> Vector3:
 if not woodland or mode not in ["LAND","WADE"]:return Vector3.INF
 var size := dog.global_basis.y.length()
 var sample: Vector3 = global_position+forward()*Wildlife.Retriever.DRINK_REACH*size
 var surface := woodland.water_level_at(sample.x,sample.z)
 if not is_finite(surface) or surface<global_position.y-.12*size or surface>global_position.y+.20*size:
  return Vector3.INF
 var water := Vector3(sample.x,surface,sample.z)
 var clear := woodland.tongue_path_clear(
  dog.to_global(Vector3(0,.23,-.23)),water+Vector3.UP*.008*metrics.factor,[get_rid()])
 return water if clear else Vector3.INF


func food_score() -> String:
 if not animal_avatar:return "Flies caught  %02d"%flies_caught
 var kind: StringName = animal_avatar.profile.id
 if Wildlife.AERIAL_HUNTS.has(kind):
  var count := "Flying insects  %02d"%meals.get(kind,0)
  return count+"  ·  F / Y" if fly_target()>=0 else count
 var diet := _forage_diet()
 if not Wildlife.Forage.FOOD.has(diet):return ""
 var count: int = meals.get(kind,0)
 var score := "%s  %02d"%[Wildlife.Forage.FOOD[diet],count]
 if kind==&"PaintedTurtle":score="Pond plants  %02d  ·  %s"%[count,Wildlife.Forage.FOOD[diet]]
 if not woodland.forage:return score
 var food := food_target()
 var hint := "F / Y" if food>=0 else woodland.forage.hint(diet,global_position,forward(),metrics.factor)
 if food<0 and animal_avatar.animal is Wildlife.Retriever and _retriever_water_point(animal_avatar.animal).is_finite():
  hint = "Drink  F / Y"
 return "%s  ·  %s"%[score,hint]


func _bite_food() -> void:
 # A player can turn away or lose this portion to another player mid-gesture.
 var index := food_index
 food_index = -1
 if action_name not in ["Wildlife_Feed","Wildlife_Biscuit"] or index!=food_target():return
 var kind: StringName = animal_avatar.profile.id
 var diet := _forage_diet()
 if kind==&"PaintedTurtle":
  if animal_avatar.turtle_beak_position().distance_to(animal_avatar.turtle_meal)>.035*metrics.factor:return
 elif kind==&"Opossum":
  var berry := woodland.forage.sites[index].to_global(Wildlife.OPOSSUM_BERRY)
  if animal_avatar.opossum_mouth_position().distance_to(berry)>.030*metrics.factor:return
 elif animal_avatar.animal is Wildlife.Retriever:
  var biscuit := woodland.forage.sites[index].to_global(Wildlife.Retriever.BISCUIT_CENTER)
  if animal_avatar.animal.biscuit_mouth_position().distance_to(biscuit)>.035*metrics.factor:return
 if not woodland.forage.eat(diet,index):return
 if kind==&"honey-bee" and animal_avatar.imported and animal_avatar.imported.insect:
  var baskets := animal_avatar.imported.insect.pollen
  if baskets:baskets.gather()
 if kind==&"PaintedTurtle":
  animal_avatar.turtle_swallow = true
  if animal_avatar.turtle_browsing:animal_avatar.sound_turtle_crop()
 if kind==&"Opossum":animal_avatar.opossum_chewing = true
 if animal_avatar.animal is Wildlife.Retriever:animal_avatar.animal.biscuit_taken = true
 if animal_avatar.animal is Wildlife.Strider:animal_avatar.animal.fed = true
 if animal_avatar.grazer:animal_avatar.grazer.bite.play()
 meals[kind] = meals.get(kind,0)+1
 event_occurred.emit("food_eaten",{"food":Wildlife.Forage.FOOD[diet],"count":meals[kind]})


func bark_pose_offset()->Vector3:
 if foot_plant and mode=="CLIMB":return foot_plant.bark_body_delta*foot_plant.bark_blend
 return Vector3.ZERO

func _begin_climb_pose(origin:Vector3):
 climb_pose_from=visual_root.quaternion
 visual_root.global_position=origin
 climb_pose_offset=visual_root.position
 climb_pose_time=0.0

func _clear_climb_pose():
 climb_pose_time=CLIMB_POSE_TIME
 visual_root.position=Vector3.ZERO

func climb_grip_weight()->float:
 return smoothstep(.40,1.0,climb_pose_time/CLIMB_POSE_TIME)

func _update_climb_pose(target:Basis,delta:float):
 if climb_pose_time>=CLIMB_POSE_TIME:
  visual_root.basis=target
  return
 var step := {}
 if animal_avatar and animal_avatar.ground_stride:step=animal_avatar.ground_stride.transfer
 var headfirst := bool(step.get("headfirst",false))
 var stride_time := .94 if headfirst else .46 if not step.is_empty() else CLIMB_POSE_TIME
 climb_pose_time=minf(climb_pose_time+delta*CLIMB_POSE_TIME/stride_time,CLIMB_POSE_TIME)
 if not step.is_empty():
  step.time=climb_pose_time/CLIMB_POSE_TIME
  if step.time>=1.:animal_avatar.ground_stride.finish_transfer(animal_avatar.animal)
 var weight=smoothstep(.05,.72,step.time) if headfirst and not step.is_empty() else smoothstep(0.0,CLIMB_POSE_TIME,climb_pose_time)
 visual_root.quaternion=climb_pose_from.slerp(target.get_rotation_quaternion(),weight)
 visual_root.position=climb_pose_offset*(1.0-weight)

func _opossum_landing(tree: Dictionary, radial: Vector3, size: float) -> Dictionary:
 # The headfirst exit needs room for two short steps to clear the tail.
 var out := Vector3(radial.x,0,radial.z).normalized()
 var down := animal_avatar.ground_stride.facing_down
 var point := WoodlandWorld.bark_point(tree,global_position,0.)+out*(.44 if down else .304)*size
 var hit := woodland.ground_hit(point+Vector3.UP*.06*size,point.y-(.47 if down else .31)*size,collision_mask,[get_rid()])
 if hit.is_empty() or hit.normal.y<.78:return {}
 var foot: Vector3 = hit.position+Vector3.UP*.008*size
 if not FrogPlacement.within_bounds(woodland,foot,size):return {}
 if not FrogPlacement.fits(get_world_3d().direct_space_state,foot,size,collision_mask,[get_rid()]):return {}
 if test_move(global_transform,out*maxf(0.,(foot-global_position).dot(out))):return {}
 return {"foot":foot}

func _leave_tree(blend_pose:bool=false):
 if blend_pose:_begin_climb_pose(visual_root.global_position+bark_pose_offset())
 if foot_plant:foot_plant.clear()
 if tree_index>=0:
  for canopy in woodland.trees[tree_index].canopy:canopy.visible=true
 mode="LAND";tree_index=-1;climb_entry_direction=Vector2.ZERO
 grab_cooldown=1.2

func _try_perch_descent(tree:Dictionary,next:Vector3,command:Vector2)->bool:
 var perch:Dictionary=tree.get("perch",{})
 if perch.is_empty():return false
 var entry:Vector3=perch.entry
 var bearing=Vector2(entry.x,entry.z).normalized()
 if Vector2(sin(climb_angle),cos(climb_angle)).dot(bearing)<PERCH_ALIGNMENT:return false
 var target=WoodlandWorld.trunk_point(tree,entry)
 var hit=woodland.ground_hit(target+Vector3.UP*float(perch.probe_height),target.y,1,[get_rid()])
 if hit.is_empty() or hit.collider!=perch.collider or hit.normal.y<cos(floor_max_angle):return false
 var support:Vector3=hit.position
 var landing=support+Vector3.UP*(.035*metrics.factor)
 if position.y<support.y or next.y>landing.y:return false
 if not FrogPlacement.within_bounds(woodland,landing,metrics.factor):return false
 if test_move(global_transform,landing-position):return false

 var origin=visual_root.global_position+bark_pose_offset()
 var outward:Vector3=tree.basis*Vector3(bearing.x,0,bearing.y)
 _leave_tree()
 position=landing
 heading=atan2(outward.x,outward.z)
 velocity=Vector3.ZERO
 perch_exit_input=command.normalized()
 _begin_climb_pose(origin)
 _play("Living_Idle")
 return true

func _try_jump_grab(approach:Vector3,held_move:Vector2,size:float)->bool:
 if jump_source_tree<0 or mode!="LAND" or jump_phase!=JumpPhase.FLIGHT or is_on_floor():return false
 if approach.length()<=CLIMB_ENTRY_MIN:return false
 for i in get_slide_collision_count():
  var hit=get_slide_collision(i)
  if absf(hit.get_normal().y)>.55:continue
  var candidate=woodland.tree_index_for_collider(hit.get_collider())
  if candidate>=0 and candidate!=jump_source_tree and _try_climb(approach,held_move,size,candidate):
   return true
 return false

func _try_climb(approach:Vector3,held_move:Vector2,size:float,candidate:=-1)->bool:
 if animal_avatar and not animal_avatar.profile.get("climbs",false):return false
 if approach.length()<=CLIMB_ENTRY_MIN:return false
 var opossum: bool = animal_avatar and animal_avatar.profile.id==&"Opossum"
 if candidate<0:candidate=woodland.nearest_tree(position,(.283 if opossum else .33)*size)
 if candidate<0:return false
 var tree:Dictionary=woodland.trees[candidate]
 if not _can_climb(tree,size):return false
 var local=WoodlandWorld.trunk_local_point(tree,position)
 var offset:Vector3=tree.basis*Vector3(local.x,0,local.z)
 offset.y=0.0
 if approach.normalized().dot(-offset.normalized())<=.45:return false
 var angle=atan2(local.x,local.z)
 var height=clampf(local.y,.22*size,_climb_height_range(tree,size).y)
 var from_jump=jump_phase==JumpPhase.FLIGHT
 if from_jump and absf(height-local.y)>.002:return false
 var contact=_trunk_position(tree,angle,height,size)
 # On elevated approaches, let the frog walk up to the bark before attaching.
 if not from_jump and local.y>ELEVATED_GRAB_HEIGHT*size and position.distance_to(contact)>ELEVATED_GRAB_REACH*size:
  return false
 if not FrogPlacement.fits(get_world_3d().direct_space_state,contact,size,1,[get_rid()]):return false
 var visual_origin=visual_root.global_position
 if from_jump:_clear_jump()
 tree_index=candidate;mode="CLIMB";climb_angle=angle
 climb_entry_direction=held_move.normalized() if held_move.length()>CLIMB_ENTRY_MIN else Vector2.ZERO
 position=contact;velocity=Vector3.ZERO;hop_impulse=Vector3.ZERO
 _begin_climb_pose(visual_origin)
 if opossum and not from_jump and local.y<.105*size:
  animal_avatar.ground_stride.begin_transfer(animal_avatar.animal,tree,visual_origin,contact,facing_basis(),true,_animal_floor)
 swim_pitch=0.0
 shore_exit_pending=false
 for canopy in tree.canopy:canopy.visible=false
 _sample_climb(0.0,0.0)
 event_occurred.emit("climb",{})
 return true

func _local_climb_motion(move:Vector2,strafe:float)->Vector2:
 if not climb_entry_direction.is_zero_approx():
  var strength=move.length()
  # Preserve the initial ground direction until the player releases or steers away.
  if strength>CLIMB_ENTRY_MIN and move.dot(climb_entry_direction)>=strength*CLIMB_ENTRY_COS:
   return Vector2(strafe,strength).limit_length()*metrics.climb_speed()
  climb_entry_direction=Vector2.ZERO
 return Vector2(move.x+strafe,-move.y).limit_length()*metrics.climb_speed()

func _physics_process(delta):
 swim_kick_power=0.0
 if not woodland or not controls or paused:
  if foot_plant:foot_plant.clear()
  return
 var retriever: bool = is_instance_valid(animal_avatar) and animal_avatar.animal is Wildlife.Retriever
 var grazer: bool = is_instance_valid(animal_avatar) and animal_avatar.grazer!=null
 var opossum: bool = is_instance_valid(animal_avatar) and animal_avatar.profile.id==&"Opossum"
 var painted_turtle: bool = is_instance_valid(animal_avatar) and animal_avatar.profile.id==&"PaintedTurtle"
 var ground_rig: bool = retriever or grazer or (is_instance_valid(animal_avatar) and animal_avatar.ground_stride!=null)
 if rides and rides.active():
  action_timer=maxf(0,action_timer-delta);_catch_update(delta);rides.physics_update(delta)
  if ground_rig:_animate_avatar(delta,Vector3.ZERO,false)
  return
 _resize_input(delta)
 var size=metrics.factor
 grab_cooldown=maxf(0,grab_cooldown-delta)
 var rising_to_feed: bool = retriever and action_name in ["Wildlife_Biscuit","Wildlife_Drink","Wildlife_Sniff"] and animal_avatar.animal.sit_blend>0.
 if action_timer>0 and not rising_to_feed:
  var holds_bask: bool = painted_turtle and action_name=="Wildlife_Play" and (
   action_timer>Wildlife.TURTLE_BASK_EXIT and mode=="LAND" and is_on_floor())
  action_timer = maxf(Wildlife.TURTLE_BASK_HOLD if holds_bask else 0.,action_timer-delta)
  if painted_turtle and action_name=="Wildlife_Play" and not holds_bask:
   action_timer = minf(action_timer,Wildlife.TURTLE_BASK_EXIT)
  if painted_turtle and action_name=="Wildlife_BedRest" and action_timer>Wildlife.TURTLE_BED_EXIT:
   if mode=="SWIM" and _turtle_bed_gap(size)<=Wildlife.TURTLE_BED_REACH:
    action_timer = maxf(action_timer,Wildlife.TURTLE_BED_HOLD)
   else:action_timer = Wildlife.TURTLE_BED_EXIT
  if retriever and action_name=="Wildlife_Down" and action_timer>Wildlife.Retriever.DOWN_RECOVERY and (
   mode=="LAND" and is_on_floor()):
   action_timer = maxf(action_timer,Wildlife.Retriever.DOWN_HOLD)
  if opossum and action_name=="Wildlife_Bedding":
   if mode=="LAND" and is_on_floor():action_timer = maxf(action_timer,Wildlife.OpossumBedding.CARRY_TIMER)
   else:action_name="";action_timer=0.0
 _catch_update(delta)
 var m=controls.move;var aux=controls.auxiliary
 var remote=controls.velocity_active()
 var frozen=action_timer>0 and action_name in ["Croak",FEED_CLIP]+SILLY
 if frozen or (action_name=="Wildlife_Pounce" and jump_phase in [JumpPhase.CROUCH,JumpPhase.FLIGHT]):
  m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 if animal_avatar and animal_avatar.animal is Wildlife.Pillbug and action_name=="Wildlife_Brace" and action_timer>0.:
  m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 var move_command=Vector2(controls.remote_velocity.y,-controls.remote_velocity.x) if remote else m
 var wants_step: bool = move_command.length()>.035 or absf(aux.x)>.1 or (remote and absf(controls.remote_velocity.w)>.1)
 var end_feint: bool = opossum and action_name=="Wildlife_Play" and action_timer>0. and (
  move_command.length()>.05 or absf(aux.x)>.1 or (remote and absf(controls.remote_velocity.w)>.1))
 if (action_name=="Wildlife_Sit" and move_command.length()>.15) or end_feint:
  action_name="";action_timer=0.0
 # Let the weight return to the feet before accepting a step from a curl.
 if opossum:
  if action_name=="Wildlife_Sniff" and wants_step:
   action_timer=minf(action_timer,Wildlife.OPOSSUM_SNIFF_EXIT)
  if action_name=="Wildlife_Groom" and wants_step:
   action_timer=minf(action_timer,Wildlife.OPOSSUM_GROOM_EXIT)
  var gathering: bool = action_name=="Wildlife_Bedding" and action_timer>Wildlife.OpossumBedding.CARRY_TIMER
  if gathering or animal_avatar.opossum_bedding.pack_weight>.03 or (
   animal_avatar.opossum_roll>.01 or animal_avatar.opossum_groom>0.):
   m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 if retriever and mode=="LAND":
  if action_name=="Wildlife_Sniff" and wants_step:
   action_timer=minf(action_timer,Wildlife.Retriever.SNIFF_RECOVERY)
  if action_name=="Wildlife_Down" and wants_step:
   action_timer=minf(action_timer,Wildlife.Retriever.DOWN_RECOVERY)
  if action_name=="Wildlife_Scratch" and wants_step:
   action_timer=minf(action_timer,Wildlife.Retriever.SCRATCH_RECOVERY)
  if animal_avatar.animal.down_blend>0. or animal_avatar.animal.scratch_blend>0.:
   m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 if retriever and mode in ["LAND","WADE"]:
  if action_name=="Wildlife_Drink" and wants_step:
   action_timer=minf(action_timer,Wildlife.Retriever.DRINK_RECOVERY)
  if animal_avatar.animal.drink_blend>0.:
   m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 if painted_turtle and mode in ["LAND","WADE"]:
  if action_name=="Wildlife_Play" and wants_step:
   action_timer=minf(action_timer,Wildlife.TURTLE_BASK_EXIT)
  if animal_avatar.turtle_bask>.01:
   m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 var resting_on_bed: bool = painted_turtle and mode=="SWIM" and action_name=="Wildlife_BedRest" and action_timer>0.
 if resting_on_bed:
  var depth_command: float = controls.remote_velocity.z if remote else aux.y
  if wants_step or absf(depth_command)>.06:action_timer=minf(action_timer,Wildlife.TURTLE_BED_EXIT)
  m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 if animal_avatar and animal_avatar.profile.id==&"PaintedTurtle" and mode in ["LAND","WADE"] and (
   action_name in ["Wildlife_Shell","Wildlife_Call"] and action_timer>.15):
  # Movement cuts the pause short. Give the toes time to plant before
  # resuming the crawl, even if the player keeps holding a direction.
  if action_timer<=animal_avatar.controls.call_time-.32 and (move_command.length()>.035 or absf(aux.x)>.1):
   action_timer=maxf(.15,minf(action_timer,.86)-.75*delta)
  m=Vector2.ZERO;aux=Vector2.ZERO;remote=false
 if not perch_exit_input.is_zero_approx() and not frozen:
  # Holding descent through the transfer should keep the frog on the branch.
  var turn=controls.remote_velocity.w if remote else aux.x
  if move_command.normalized().dot(perch_exit_input)>=CLIMB_ENTRY_COS and absf(turn)<=CLIMB_ENTRY_MIN:
   m=Vector2.ZERO;remote=false
  else:perch_exit_input=Vector2.ZERO
 if mode=="CLIMB":
  var tree=woodland.trees[tree_index]
  var motion=Vector2.ZERO
  if remote:
   climb_entry_direction=Vector2.ZERO
   motion=Vector2(controls.remote_velocity.y,controls.remote_velocity.x)
  elif not frozen:motion=_local_climb_motion(m,aux.x)
  if opossum:
   motion=motion.limit_length(.32*size)
   var step := animal_avatar.ground_stride.transfer
   if not step.is_empty():motion*=smoothstep(.77,1.,step.time)
  var previous=position;var old_angle=climb_angle
  var old_height=WoodlandWorld.trunk_local_point(tree,previous).y
  if opossum and climb_pose_time>=CLIMB_POSE_TIME:
   var room: bool = old_height>.45*size and WoodlandWorld.trunk_radius_at(tree,old_height)>.16*size
   if animal_avatar.ground_stride.turn_on_trunk(delta,motion.y/size,room):motion=Vector2.ZERO
  var vertical=motion.y
  var radius=_climb_radius(tree,old_angle,old_height,size)
  climb_angle=wrapf(climb_angle+motion.x/radius*delta,-PI,PI)
  var heights=_climb_height_range(tree,size)
  var height=clampf(old_height+vertical*delta,heights.x,heights.y)
  var target=_trunk_position(tree,climb_angle,height,size)
  if vertical<0.0 and absf(motion.x)<-.16*vertical and _try_perch_descent(tree,target,move_command):return
  position=target
  if not FrogPlacement.fits(get_world_3d().direct_space_state,position,size,1,[get_rid()]):
   position=previous;climb_angle=old_angle;height=old_height
  _update_climb_pose(facing_basis()*(climb_correction if action_timer<=0 else Basis.IDENTITY),delta)
  velocity=Vector3.ZERO
  # Begin the headfirst transfer higher to clear the long muzzle.
  var headfirst: bool = opossum and animal_avatar.ground_stride.facing_down
  var release_height := .322 if headfirst else .219 if opossum else .17
  if height<=release_height*size and vertical<0:
   var radial:Vector3=facing_basis().y
   var landing := {}
   if opossum:
    landing=_opossum_landing(tree,radial,size)
    if not landing.is_empty():
     animal_avatar.ground_stride.begin_transfer(animal_avatar.animal,tree,landing.foot,position,facing_basis(),false,_animal_floor)
   var start := visual_root.global_position
   _leave_tree(true)
   if not landing.is_empty():
    position=landing.foot
    _begin_climb_pose(start)
   heading=wrapf(atan2(radial.x,radial.z)+(0. if headfirst else PI),-PI,PI)
   if headfirst:perch_exit_input=move_command.normalized()
  elif action_timer<=0:
   # Measure the accepted vertical and circumferential steps after limits and collisions.
   var surface_step=Vector2(angle_difference(old_angle,climb_angle)*radius,height-old_height)
   var cycles=surface_step.length()/(_climb_cycle_distance()*size)
   _sample_climb(climb_phase+(cycles if surface_step.y>=0.0 else -cycles),climb_grip_weight())
  if ground_rig and mode=="CLIMB":_animate_avatar(delta,velocity,false)
  return
 var water_depth=woodland.water_depth_at(global_position)
 if mode!="FLY":_update_water_contact(size,water_depth)
 if mode!="WADE":wade_footfalls.clear()
 var feline: Wildlife.Catalog.Models.FelineMotion = animal_avatar.imported.feline if animal_avatar and animal_avatar.imported else null
 if jump_phase==JumpPhase.CROUCH:
  jump_elapsed+=delta
  var windup=clampf(.115*sqrt(jump_factor),.075,.19) if retriever or grazer else clampf(.052*sqrt(jump_factor),.035,.075)
  if feline:windup=clampf(float(feline.fit.charge)*sqrt(jump_factor),.065,.18)
  if action_name=="Wildlife_Pounce":windup=clampf(FoxPounce.WINDUP*sqrt(jump_factor),.09,.23)
  if jump_elapsed<windup:_sample_jump(JUMP_PUSH_POSE*jump_elapsed/windup)
  elif is_on_floor() or coyote>0:_push_from_ground()
  else:_clear_jump()
 var frame_forward=camera_rig.planar_forward() if camera_rig else Vector3.FORWARD
 var frame_right=frame_forward.cross(Vector3.UP)
 var direction=(frame_right*m.x-frame_forward*m.y)
 var steering=camera_rig and camera_rig.view_mode!=0
 var heading_before=heading
 if steering:
  heading-=m.x*delta*STEERING_RATE
  frame_forward=forward();frame_right=frame_forward.cross(Vector3.UP)
  direction=frame_forward*(-m.y)
 var aquatic: Dictionary = animal_avatar.swim_tuning if animal_avatar and mode=="SWIM" else {}
 var crayfish: bool = animal_avatar and animal_avatar.profile.id==Wildlife.Lake.CRAYFISH_ID
 var tail_flip: bool = crayfish and mode=="SWIM" and action_name=="Wildlife_Burst" and action_timer>0.
 var tail_age: float = Wildlife.Lake.CRAYFISH_FLIP_TIME-action_timer if tail_flip else 0.
 var waterfowl := aquatic.has("tip")
 var swim_input: float = controls.remote_velocity.z if remote else -aux.y*SWIM_VERTICAL_SPEED*size
 var dabble := clampf(-swim_input/(SWIM_VERTICAL_SPEED*size),0.0,1.0) if waterfowl else 0.0
 swim_dabble=move_toward(swim_dabble,dabble,delta*(3.0 if dabble>swim_dabble else 4.3)) if waterfowl else 0.0
 var speed=metrics.swim_speed() if mode=="SWIM" else metrics.walk_speed()
 if not aquatic.is_empty():speed=float(aquatic.speed)*size
 elif animal_avatar and mode!="FLY":speed*=animal_avatar.resting_speed()
 if mode=="FLY":speed=float(bird_flight.profile.cruise)*size
 if mode=="WADE":speed*=WADE_SPEED_FACTOR
 if feline and mode=="LAND":speed*=lerpf(1.,.46,feline.crouch)
 if action_name=="Wildlife_Brace" and action_timer>0.:speed*=.16
 var jumping=action_timer>0 and jump_phase==JumpPhase.FLIGHT
 if retriever and mode=="LAND" and steering and m.y>0. and not remote:
  speed=minf(speed,Wildlife.Retriever.BACKWARD_WALK_SPEED*size)
 if jumping:
  var air_steer := .20 if retriever or grazer else .28 if feline else FrogBodyMetrics.WALK_SPEED
  speed=air_steer*sqrt(jump_factor)
 var planar_input=(direction+frame_right*aux.x).limit_length()
 var desired=planar_input*speed
 var climb_intent=planar_input
 if direction.length()>.05 and not steering:
  var turn_rate := 4.0 if mode=="FLY" else 10.0
  heading=lerp_angle(heading,atan2(direction.x,direction.z),minf(1,delta*turn_rate))
 if remote:
  heading+=controls.remote_velocity.w*delta
  desired=forward()*controls.remote_velocity.x+forward().cross(Vector3.UP)*controls.remote_velocity.y
  climb_intent=desired
 if tail_flip:
  # The abdomen throws the shell backward along its facing at launch.
  heading=heading_before
  var thrust := smoothstep(.11,.29,tail_age)*(1.-smoothstep(.31,.76,tail_age))
  desired=-forward()*2.46*size*thrust
 if mode=="SWIM" and animal_avatar and animal_avatar.profile.id==Wildlife.Catalog.Fish.Swim.BASS and (
  action_name=="Wildlife_Feed" and action_timer>0. and desired.dot(forward())>=0.):
  var strike := Wildlife.Catalog.Fish.Swim.bass_strike(Wildlife.Catalog.Fish.Swim.BASS_FEED_TIME-action_timer)
  var surge: float = .98*size*strike.w
  if food_index>=0 and woodland.forage and food_index<woodland.forage.sites.size():
   # Allow the mouth to close on the target at the existing bite reach.
   var food: Vector3 = woodland.forage.sites[food_index].global_position
   var gap: float = (food-global_position).dot(forward())-float(animal_avatar.controls.reach)*size
   surge=minf(surge,maxf(0.,gap)*7.0)
  desired+=forward()*surge
 var pike_stroke := Vector4.ZERO
 var pike_feeding: bool = mode=="SWIM" and animal_avatar and (
  animal_avatar.profile.id==Wildlife.Catalog.Fish.Swim.PikeStrike.SOURCE
  and action_name=="Wildlife_Feed" and action_timer>0.)
 if pike_feeding:
  var pike := Wildlife.Catalog.Fish.Swim.PikeStrike
  pike_stroke = pike.stroke(pike.TIME-action_timer)
  desired *= 1.-.88*pike_stroke.x
  if desired.dot(forward())>=0.:
   var surge: float = 2.37*size*pike_stroke.z
   if food_index>=0 and woodland.forage and food_index<woodland.forage.sites.size():
    var food: Vector3 = woodland.forage.sites[food_index].global_position
    var gap: float = (food-global_position).dot(forward())-float(animal_avatar.controls.reach)*size
    surge = minf(surge,maxf(0.,gap)*8.4)
   desired += forward()*surge
 var dive_drive := 0.0
 if painted_turtle and mode=="SWIM" and action_name=="Wildlife_Dive" and action_timer>0.:
  var elapsed: float = Wildlife.TURTLE_DIVE_TIME-action_timer
  dive_drive=smoothstep(.065,.235,elapsed)*(1.-smoothstep(.36,.53,elapsed))
  if absf(swim_input)<.02*size and desired.dot(forward())>=0.:
   desired+=forward()*.44*dive_drive*size
 if retriever and mode=="LAND" and animal_avatar.animal.sit_blend>0.:
  # A small weight shift starts the rise before accelerating into the stride.
  if desired.length()>.025*size:animal_avatar.animal.idle_seconds=0.
  desired*=1.-smoothstep(.23,.97,animal_avatar.animal.sit_blend)
 if animal_avatar and animal_avatar.ground_stride and not animal_avatar.ground_stride.transfer.is_empty():
  var step := animal_avatar.ground_stride.transfer
  desired*=smoothstep(.94 if step.get("headfirst",false) else .79,1.,step.time)
 if jumping:desired+=hop_impulse
 if waterfowl:desired*=lerpf(1.0,.24,swim_dabble)
 if jump_phase==JumpPhase.CROUCH:desired=Vector3(velocity.x,0,velocity.z) if retriever or grazer else Vector3.ZERO
 var crawling=mode in ["LAND","WADE"] and is_on_floor() and not (jumping or frozen or remote)
 if mode=="FLY":
  var lift := clampf(controls.remote_velocity.z if remote else -aux.y,-1,1)
  var turn: float = angle_difference(heading_before,heading)/(delta*3.0)-aux.x*.65
  var clearance := _flight_clearance(size) if bird_flight.approaching else INF
  velocity=bird_flight.step(velocity,desired,lift,clampf(turn,-1.0,1.0),clearance,size,delta)
  if global_position.y >= woodland.flight_ceiling-.25*size:velocity.y=minf(velocity.y,0.0)
 elif crawling:
  var horizontal=Vector2(velocity.x,velocity.z)
  var target=Vector2(desired.x,desired.z)
  # Brake to rest before accelerating in the opposite direction.
  if horizontal.dot(target)<0:target=Vector2.ZERO
  var braking=target.length_squared()<horizontal.length_squared()
  var ramp=(CRAWL_BRAKING if braking else CRAWL_ACCELERATION)*size
  if jump_phase==JumpPhase.LANDING and braking:
   # Absorb the excess landing speed across the bracing pose.
   var remaining=maxf(_jump_recovery_time()-jump_elapsed,delta)
   ramp=maxf(ramp,horizontal.distance_to(target)/remaining)
  horizontal=horizontal.move_toward(target,delta*ramp)
  velocity.x=horizontal.x;velocity.z=horizontal.y
 elif mode=="SWIM" and desired.is_zero_approx() and not frozen:
  # Retain momentum after a stroke. Water drag is proportional to speed.
  var swim_drag := float(aquatic.get("drag",SWIM_GLIDE_DRAG))+7.5*pike_stroke.x
  var glide=Vector2(velocity.x,velocity.z)*exp(-swim_drag*delta)
  if glide.length()<SWIM_STOP_SPEED*size:glide=Vector2.ZERO
  velocity.x=glide.x;velocity.z=glide.y
 else:
  var acceleration=3.5 if jumping else 3.5*size
  if not aquatic.is_empty():acceleration=float(aquatic.accel)*size
  if pike_feeding:acceleration += size*(6.5*pike_stroke.x+12.*pike_stroke.z)
  velocity.x=move_toward(velocity.x,desired.x,delta*acceleration);velocity.z=move_toward(velocity.z,desired.z,delta*acceleration)
 var swim_depth_input=false
 var swim_jump_rise_attempt=false
 var dive_speed=SWIM_VERTICAL_SPEED*size
 if mode=="SWIM":
  var up=0.0 if crayfish or waterfowl or aquatic.get("surface_only",false) else swim_input
  if swim_jump_pending:up=dive_speed
  elif absf(up)<.02*size and dive_drive>0.:up=-.78*dive_drive*size
  elif resting_on_bed and action_timer>.17:up=-.19*size
  swim_depth_input=swim_jump_pending or absf(up)>=(.02 if remote else .02*size)
  if crayfish:
   # Walking uses the solid lakebed. Only the tail kick supplies upward thrust.
   var rise := smoothstep(.11,.22,tail_age)*(1.-smoothstep(.24,.47,tail_age))
   rise*=smoothstep(.105,.22,water_depth/size)
   velocity.y=move_toward(velocity.y,(-.68+2.04*rise)*size,delta*9.1*size)
  else:
   var draft := float(aquatic.get("draft",SWIM_FLOAT_DEPTH))
   # Gentle sculling holds depth while cropping a submerged leaf. Depth input
   # still takes priority, and leaving reach cancels the bite at contact.
   if action_name=="Wildlife_Feed" and action_timer>0. and (
    painted_turtle and animal_avatar.turtle_browsing
    or pike_feeding
    or animal_avatar and animal_avatar.profile.id==Wildlife.Catalog.Fish.Swim.Sturgeon.SOURCE):
    draft=water_depth/size
   velocity.y=_swim_vertical_velocity(up,swim_depth_input,water_depth,delta,draft)
  swim_jump_rise_attempt=swim_jump_pending and velocity.y>0.0
  dive_speed=maxf(dive_speed,-up)
 elif mode!="FLY":
  if is_on_floor() and velocity.y<=0:coyote=.12
  else:coyote=maxf(0,coyote-delta)
  velocity.y-=9.0*delta
 # Apply drag to excess sinking speed as the body enters the water.
 if water_depth>0.0 and velocity.y<-dive_speed:
  var immersion=clampf(water_depth/(SWIM_ENTER_DEPTH*size),0.0,1.0)
  velocity.y=-dive_speed+(velocity.y+dive_speed)*exp(-SWIM_IMPACT_DRAG*immersion*delta)
 if not woodland.allow_motion(self,metrics.radius(),delta):
  if foot_plant:foot_plant.clear()
  velocity=Vector3.ZERO;hop_impulse=Vector3.ZERO
  if ground_rig or crayfish:_animate_avatar(delta,Vector3.ZERO,not is_on_floor())
  return
 var was_grounded=is_on_floor()
 var movement_origin=position
 move_and_slide()
 if mode=="FLY" and bird_flight.launch_remaining<=0.0:
  var reaches_water := velocity.y<0.0 and woodland.water_depth_at(global_position)>=0.0
  if is_on_floor() or reaches_water:
   mode="LAND"
   bird_flight.reset()
   if reaches_water:_update_water_contact(size,woodland.water_depth_at(global_position))
 if not was_grounded and is_on_floor() and velocity.y<=0:hop_impulse=Vector3.ZERO
 var bounds=woodland.travel_bounds.grow(-metrics.radius())
 position.x=clampf(position.x,bounds.position.x,bounds.end.x);position.z=clampf(position.z,bounds.position.y,bounds.end.y)
 if position.y < woodland.recovery_floor:reset_position();event_occurred.emit("recovered",{});return
 if is_on_floor():last_safe_position=position;last_safe_world=woodland
 var displacement=position-movement_origin
 _update_free_pose(displacement.y,swim_depth_input,delta)
 if _update_swim_jump(swim_jump_rise_attempt,displacement.y,delta):return
 if _try_jump_grab(climb_intent,m,size):return
 _update_jump_pose(delta)
 if crayfish or (ground_rig and mode in ["LAND","WADE"]):
  _animate_avatar(delta,displacement/delta,not is_on_floor(),_animal_floor if is_on_floor() else Callable())
 if jump_phase!=JumpPhase.NONE:return
 if mode=="LAND" and grab_cooldown<=0 and action_timer<=0 and (remote or direction.length()>CLIMB_ENTRY_MIN):
  if _try_climb(climb_intent,m,size):return
 var wildlife_stroke: bool = action_name.begins_with("Wildlife") and animal_avatar!=null and (
  animal_avatar.imported or grazer or animal_avatar.rodent or animal_avatar.animal is Wildlife.Strider
  or animal_avatar.profile.id in [&"PaintedTurtle",&"Opossum",&"GoldenRetriever"])
 var first_stroke: bool = action_name=="Water_Entry" and (retriever or opossum or aquatic.has("entry_depth"))
 if mode=="SWIM" and not crayfish and (action_timer<=0 or wildlife_stroke or first_stroke):
  _swim_animation(displacement,not desired.is_zero_approx(),swim_depth_input,delta,aquatic)
 elif action_timer<=0 and not crayfish:
  if mode=="FLY":_play("Living_Idle")
  elif not is_on_floor():_play("Hop")
  else:
   var yaw_delta=angle_difference(heading_before,heading) if steering or remote else 0.0
   _ground_animation(displacement,yaw_delta,delta)
 if (retriever or grazer or opossum or painted_turtle) and mode=="SWIM":
  var swim_forward_intent: float = desired.dot(forward())/size if painted_turtle else NAN
  _animate_avatar(delta,displacement/delta,false,_animal_floor,swim_forward_intent)

func _flight_clearance(size: float) -> float:
 var point := global_position
 var surface := woodland.water_level_at(point.x,point.z)
 var hit := woodland.ground_hit(point+Vector3.UP*.05*size,point.y-.95*size,collision_mask,[get_rid()],metrics.radius())
 if not hit.is_empty() and hit.normal.y>=cos(floor_max_angle):
  surface=maxf(surface,hit.position.y)
 return point.y-surface

func _clear_catch():
 food_index = -1
 replica_food_index = -1
 catch_timer=-1;catch_index=-1
 tongue.hide()
 carried_fly.hide()

func set_tongue_fly_visible(carrying:bool):
 carried_fly.visible=carrying and tongue.visible
 if carried_fly.visible:
  carried_fly.global_position=tongue.to_global(Vector3.UP*.5)
  carried_fly.global_rotation=Vector3(.3,heading,0)

func _sample_feed_pose(elapsed:float):
 var pose_time=feed_pose_times.w+elapsed-TONGUE_IMPACT_TIME-TONGUE_RETRACT_TIME
 if elapsed<TONGUE_WINDUP_TIME:
  pose_time=lerpf(feed_pose_times.x,feed_pose_times.y,elapsed/TONGUE_WINDUP_TIME)
 elif elapsed<TONGUE_IMPACT_TIME:
  var progress=inverse_lerp(TONGUE_WINDUP_TIME,TONGUE_IMPACT_TIME,elapsed)
  pose_time=lerpf(feed_pose_times.y,feed_pose_times.z,progress)
 elif elapsed<TONGUE_IMPACT_TIME+TONGUE_RETRACT_TIME:
  var progress=(elapsed-TONGUE_IMPACT_TIME)/TONGUE_RETRACT_TIME
  pose_time=lerpf(feed_pose_times.z,feed_pose_times.w,progress)
 _play(FEED_CLIP,0.0)
 player.seek(pose_time,true,true)

func _catch_update(delta):
 if catch_index>=0 and animal_avatar and Wildlife.AERIAL_HUNTS.has(animal_avatar.profile.id):
  var hunt: Dictionary = Wildlife.AERIAL_HUNTS[animal_avatar.profile.id]
  if action_name!="Wildlife_Feed":catch_index = -1
  elif action_timer<=float(hunt.impact):_aerial_catch(hunt)
 if food_index>=0:
  var contact := Wildlife.Retriever.BISCUIT_DURATION*.5 if action_name=="Wildlife_Biscuit" else .23
  if animal_avatar and action_name=="Wildlife_Feed":contact = float(animal_avatar.controls.get("feed_time",.46))*.5
  if action_timer<=contact:_bite_food()
 tongue.hide()
 carried_fly.hide()
 if action_name==FEED_CLIP and action_timer>0.0:
  _sample_feed_pose(feed_duration-action_timer)
 if catch_timer==-1:return
 var extending=catch_timer>0.0
 catch_timer-=delta
 if catch_timer<=-TONGUE_RETRACT_TIME:
  _clear_catch()
  return
 if catch_index<0:return

 var start=_tongue_origin()
 if extending:
  var fly=woodland.flies[catch_index]
  var endpoint:Vector3=fly.node.global_position
  if fly.respawn>0.0 or start.distance_to(endpoint)>metrics.tongue_range() or not woodland.tongue_path_clear(start,endpoint,[get_rid()]):
   catch_index=-1
   return
  catch_endpoint=endpoint
  if catch_timer<=0.0:
   if not woodland.catch_fly(catch_index):
    _clear_catch()
    return
   flies_caught+=1
   event_occurred.emit("fly_caught",{"count":flies_caught})

 var duration=TONGUE_IMPACT_TIME-TONGUE_WINDUP_TIME if catch_timer>0.0 else TONGUE_RETRACT_TIME
 var progress=clampf(1-absf(catch_timer)/duration,0,1)
 var end=start.lerp(catch_endpoint,progress)
 var d=end-start
 if d.length()<=.01:return
 if not extending and not woodland.tongue_path_clear(start,end,[get_rid()]):return
 tongue.visible=true
 tongue.global_position=(start+end)*.5
 tongue.global_basis=Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(metrics.factor,d.length(),metrics.factor))
 set_tongue_fly_visible(catch_timer<=0.0)
