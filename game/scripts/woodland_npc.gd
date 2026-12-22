extends Node3D

const Profiles := preload("res://scripts/woodland_npc_profiles.gd")
const InsectFlight := preload("res://scripts/woodland_insect_flight.gd")
const BeetleFlight := preload("res://scripts/woodland_beetle_flight.gd")
const Kingfisher := preload("res://scripts/woodland_kingfisher_motion.gd")
const FalconPerch := preload("res://scripts/woodland_falcon_perch.gd")
const RaptorFlight := preload("res://scripts/woodland_raptor_flight.gd")
const Models := preload("res://scripts/woodland_downloaded_model.gd")
const Feeding := preload("res://scripts/woodland_feeding.gd")
const BeaverMotion := preload("res://scripts/woodland_beaver_motion.gd")
const CraneMotion := preload("res://scripts/woodland_crane_motion.gd")
const PlantFeeder := preload("res://scripts/woodland_plant_feeder.gd")
const MantisMotion := preload("res://scripts/woodland_mantis_motion.gd")
const OwlMotion := preload("res://scripts/woodland_owl_motion.gd")
const OrbWeb := preload("res://scripts/woodland_orb_web.gd")
const OrbSpider := preload("res://scripts/woodland_orb_spider_motion.gd")
const CicadaMotion := preload("res://scripts/woodland_cicada_motion.gd")
const MouseMotion := preload("res://scripts/woodland_field_mouse_motion.gd")
const SquirrelMotion := preload("res://scripts/woodland_squirrel_motion.gd")
const BirdCalls := preload("res://scripts/woodland_bird_calls.gd")
const HoppingBirdCalls := preload("res://scripts/woodland_hopping_bird_calls.gd")
const InsectSounds := preload("res://scripts/woodland_insect_sounds.gd")
const MammalCalls := preload("res://scripts/woodland_mammal_calls.gd")
const FishActivity := preload("res://scripts/woodland_fish_activity.gd")
const WaterfowlFeeding := preload("res://scripts/woodland_waterfowl_feeding.gd")
const Rig := preload("res://scripts/woodland_animal_rig.gd")
const Behavior = Profiles.Behavior
const OBSERVER_INTERVAL := .16
const ALERT_TIME := 2.1


# Set the species to a profile key before placing the scene in Woodland Pond.
@export var species := ""
@export var roam_radius := -1.0
@export var variation := 0
@export var flower_landing := false
@export var rest_landing := false
@export_flags_3d_physics var terrain_layers := 1

# Overrides accept global coordinates. Without overrides, ground uses terrain
# collision and water uses the nearest parent world that exposes water_level_at.
var ground_at: Callable
var water_at: Callable
var observers_at: Callable
var web_anchors := PackedVector3Array()
var activity: StringName = &"unavailable"

var profile: Dictionary
var behavior: int
var visual: MeshInstance3D
var coat: ShaderMaterial
var feeding: Dictionary
var feeding_focus := 1.0
var radius := 0.0
var seconds := 0.0
var distance_walked := 0.0
var canid: Models.CanidGait
var mustelid: Models.MustelidMotion
var feline: Models.FelineMotion
var cervid: Models.CervidMotion
var forager: Models.ForagerMotion
var beaver: BeaverMotion
var crane: CraneMotion
var owl: OwlMotion
var crane_meal := -1.
var crane_next_bow := 19.
var groundhog_next_lookout := 10.
var mink_next_probe := 7.
var forage_until := 0.
var raptor_pose := false
var falcon: FalconPerch
var kingfisher: Kingfisher
var wing_insect: InsectFlight
var beetle: BeetleFlight
var next_beetle_escape := 0.
var beetle_brace_until := 0.
var arthropod: Models.ArthropodGait
var travel_step := 0.0
var motion_weight := 0.0
var rest := 0.0
var target := Vector2.ZERO
var has_target := false
var supported := false
var reaction_time := 0.0
var notice_range := 0.0
var observer_delay := 0.0
var alert_turn := 0.0
var evade_turn := 0.0
var flight_alert := 0.0
var small_bird: Models.SmallBirdFlight
var bird_turn := 0.
var bird_brake := 0.
var wing_drive := 1.0
var landing_height := 0.0
var landing_activity: StringName = &""
var stroke_phase := 0.0
var woodpecker: Models.WoodpeckerMotion
var ground_bird: Models.GroundBirdMotion
var ground_bird_meal := -1.
var quail_dust_age := -1.
var quail_next_dust := 16.
var bird_voice: BirdCalls
var bird_call_lift := 0.0
var hopping_bird_voice: HoppingBirdCalls
var insect_voice: InsectSounds
var last_leaf_step := -1
var plant_feeder: PlantFeeder
var mantis: MantisMotion
var soil: Models.SoilMotion
var diamondback: Models.Diamondback
var web_silk: ShaderMaterial
var orb_spider: OrbSpider
var cicada: CicadaMotion
var mouse: MouseMotion
var squirrel: SquirrelMotion
var mammal_voice: MammalCalls
var fish: FishActivity
var waterfowl: WaterfowlFeeding
var last_bite := -1
var otter_submerged := false
var observer_position := Vector3.ZERO
var threat := Vector3.ZERO
var dive := 0.0
var dive_speed := 0.0
var leap_elapsed := 0.0
var leap_duration := 0.0
var spring_landing := 0.0
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var pounce_wait := INF
var listen_left := 0.0
var sniff_left := 0.0
var coyote_trot := 0.0
var random := RandomNumberGenerator.new()

@onready var body: Node3D = $Body


func _ready() -> void:
 profile = Profiles.profile(species)
 if profile.is_empty():
  set_physics_process(false)
  return
 behavior = profile.behavior
 visual = Models.add(body,species,profile.span,profile.rotation,profile.anchor,profile.motion)
 if visual==null:
  set_physics_process(false)
  return
 coat = visual.material_override as ShaderMaterial
 if species==MouseMotion.SOURCE:
  mouse = MouseMotion.new()
  mouse.bind(visual)
 if species==Models.Diamondback.SOURCE:
  diamondback = Models.Diamondback.new()
  diamondback.bind(visual,true)
 if species==Kingfisher.SOURCE:
  kingfisher = Kingfisher.new()
  kingfisher.bind_perch(visual)
 raptor_pose = RaptorFlight.FITS.has(species)
 if raptor_pose:RaptorFlight.configure_coat(coat,species)
 if FalconPerch.FITS.has(species):
  falcon = FalconPerch.new()
  falcon.bind(visual,species)
 if InsectFlight.FITS.has(species):
  wing_insect = InsectFlight.new()
  wing_insect.bind(visual,species)
 if Models.ArthropodGait.FITS.has(species):
  arthropod = Models.ArthropodGait.new()
  arthropod.bind(visual,species)
 if BeetleFlight.FITS.has(species):
  beetle = BeetleFlight.new()
  beetle.bind(visual,species)
 if Models.CanidGait.FITS.has(species):
  canid = Models.CanidGait.new()
  canid.bind(visual,species)
 if Models.MustelidMotion.FITS.has(species):
  mustelid = Models.MustelidMotion.new()
  mustelid.bind(visual,species)
 if Models.FelineMotion.FITS.has(species):
  feline = Models.FelineMotion.new()
  feline.bind(visual,species)
 if Models.CervidMotion.FITS.has(species):
  cervid = Models.CervidMotion.new()
  cervid.bind(visual,species)
 if Models.ForagerMotion.FITS.has(species):
  forager = Models.ForagerMotion.new()
  forager.bind(visual,species)
 if OwlMotion.FITS.has(species):
  owl = OwlMotion.new()
  owl.bind(visual,species,true)
  visual.position.y -= owl.footing().y
 if species==CraneMotion.SOURCE:
  crane = CraneMotion.new()
  crane.bind(visual)
 if species==BeaverMotion.SOURCE:
  beaver = BeaverMotion.new()
  beaver.bind(visual)
 elif behavior==Behavior.FEED:
  feeding = Feeding.mount(visual)
  if SquirrelMotion.Fit.FITS.has(species):
   squirrel = SquirrelMotion.new()
   squirrel.bind(visual,true)
 if behavior==Behavior.WEB:
  web_silk = OrbWeb.add(self,web_anchors)
 if Models.WoodpeckerMotion.FITS.has(species):
  woodpecker = Models.WoodpeckerMotion.new()
  woodpecker.bind(visual,species)
 if Models.GroundBirdMotion.FITS.has(species):
  ground_bird = Models.GroundBirdMotion.new()
  ground_bird.bind(visual,species)
  visual.position.y -= ground_bird.footing().y
 if Models.SmallBirdFlight.FITS.has(species):
  small_bird = Models.SmallBirdFlight.new()
  small_bird.bind(visual,species)
 _find_world_providers()
 notice_range = clampf(float(profile.span)*1.65,.24,3.15)
 radius = float(profile.radius) if roam_radius<0.0 else roam_radius
 random.seed = hash([species,variation,global_position])
 if profile.has("pounce"):
  pounce_wait = random.randf_range(10.0,22.0)
 if behavior==Behavior.FISH and FishActivity.PROFILES.has(species):
  fish = FishActivity.new()
  fish.name = "FishActivity"
  fish.configure(species,random.seed,visual)
  add_child(fish)
 if behavior==Behavior.SURFACE and WaterfowlFeeding.PROFILES.has(species):
  waterfowl = WaterfowlFeeding.new()
  waterfowl.name = "WaterfowlFeeding"
  waterfowl.configure(species,random.seed,visual)
  add_child(waterfowl)
 if BirdCalls.CALLS.has(species):
  bird_voice = BirdCalls.new()
  bird_voice.name = "BirdCall"
  bird_voice.configure(species,random.seed)
  if bird_voice.profile.has("neck"):
   coat.set_shader_parameter(&"call_neck",bird_voice.profile.neck)
   coat.set_shader_parameter(&"call_pitch",bird_voice.head_angle)
   if bird_voice.profile.has("muzzle"):
    coat.set_shader_parameter(&"call_muzzle_range",bird_voice.profile.muzzle)
  if bird_voice.flight_loop:
   landing_activity = &"perched"
  body.add_child(bird_voice)
 if HoppingBirdCalls.PROFILES.has(species):
  hopping_bird_voice = HoppingBirdCalls.new()
  hopping_bird_voice.name = "BirdCall"
  hopping_bird_voice.configure(species,random.seed)
  coat.set_shader_parameter(&"call_neck",HoppingBirdCalls.PROFILES[species].neck)
  body.add_child(hopping_bird_voice)
 if InsectSounds.PROFILES.has(species):
  insect_voice = InsectSounds.new()
  insect_voice.name = "InsectSound"
  insect_voice.configure(species,random.seed)
  body.add_child(insect_voice)
  if species==CicadaMotion.SOURCE:
   cicada = CicadaMotion.new()
   cicada.bind(visual,arthropod,insect_voice)
  if species==OrbSpider.SOURCE:
   orb_spider = OrbSpider.new()
   orb_spider.bind(visual,arthropod,insect_voice)
  if species==MantisMotion.SOURCE:
   mantis = MantisMotion.new()
   mantis.bind(visual,arthropod,insect_voice)
  if species in [PlantFeeder.WEEVIL,PlantFeeder.APHID]:
   plant_feeder = PlantFeeder.new()
   plant_feeder.bind(visual,arthropod,insect_voice)
  if species in [Models.SoilMotion.WORM,Models.SoilMotion.SNAIL]:
   soil = Models.SoilMotion.new()
   soil.bind(visual,species,insect_voice)
  if insect_voice.flight_loop:
   landing_activity = &"visiting_flower" if species=="honey-bee" else &"perched"
  elif insect_voice.event==&"wing":
   landing_activity = &"visiting_flower" if behavior==Behavior.HOVER and flower_landing else &"perched"
 if landing_activity!=&"":
  var bounds := visual.transform*visual.mesh.get_aabb()
  var feet := float(profile.get("perch_foot",0.0))
  landing_height = -small_bird.footing().y if small_bird else -(bounds.position.y+bounds.size.y*feet)
  if wing_insect and wing_insect.cecropia:landing_height = -wing_insect.cecropia.footing().y
  if wing_insect and wing_insect.monarch:
   landing_height = -wing_insect.monarch.footing().y
   if flower_landing:landing_activity = &"visiting_flower"
  if species==InsectFlight.MOTH:landing_height = -InsectFlight.luna_footing(visual).y
 if MammalCalls.PROFILES.has(species):
  mammal_voice = MammalCalls.new()
  mammal_voice.name = "MammalCall"
  mammal_voice.configure(species,random.seed)
  var call_profile: Dictionary = MammalCalls.PROFILES[species]
  if call_profile.has("neck"):
   coat.set_shader_parameter(&"call_neck",call_profile.neck)
   coat.set_shader_parameter(&"call_muzzle_range",call_profile.muzzle)
   coat.set_shader_parameter(&"call_pitch",call_profile.pitch)
   coat.set_shader_parameter(&"lower_call_jaw",call_profile.has("jaw_lead"))
  body.add_child(mammal_voice)
 seconds = random.randf_range(0.0,5.0)
 if falcon:falcon.next_meal = seconds+random.randf_range(11.,19.)
 observer_delay = random.randf_range(0.0,OBSERVER_INTERVAL)
 stroke_phase = random.randf_range(0.0,TAU)
 rest = random.randf_range(.2,.9)
 activity = &"resting"


func field_subject() -> Dictionary:
 if not is_instance_valid(visual):
  return {}
 return {"node":body,"name":profile.title,"center":float(profile.span)*.22}


func _find_world_providers() -> void:
 var ancestor := get_parent()
 while ancestor!=null and (not water_at.is_valid() or not observers_at.is_valid()):
  if not water_at.is_valid() and ancestor.has_method("water_level_at"):
   water_at = Callable(ancestor,"water_level_at")
  if not observers_at.is_valid() and ancestor.has_method("wildlife_observers"):
   observers_at = Callable(ancestor,"wildlife_observers")
  ancestor = ancestor.get_parent()


func _sample_observers(delta: float) -> void:
 observer_delay -= delta
 if observer_delay>0.0 or not observers_at.is_valid() or not body.is_visible_in_tree():
  return
 observer_delay = OBSERVER_INTERVAL
 var points: PackedVector3Array = observers_at.call()
 var closest := Rig.nearest_frog(body.global_position,points,notice_range)
 if closest.is_finite():
  notice(closest)


# Custom disturbances, such as a landing splash, can use the same response.
func notice(at: Vector3) -> void:
 if not is_instance_valid(visual) or not at.is_finite() or body.global_position.distance_squared_to(at)>notice_range*notice_range:
  return
 observer_position = at
 if species==BeetleFlight.JEWEL_BEETLE and supported and leap_duration<=0.0 and reaction_time<=0.0:
  if body.global_position.distance_squared_to(at)<.085*.085:
   beetle_brace_until = seconds+BeetleFlight.JEWEL_DEFENSE_TIME
 if reaction_time<=0.0 or threat.distance_to(at)>notice_range*.22:
  threat = at
  has_target = false
  rest = 0.0
  evade_turn = 0.0
  if leap_elapsed<0.0:
   leap_duration = 0.0
 reaction_time = ALERT_TIME


func _physics_process(delta: float) -> void:
 seconds += delta
 spring_landing = move_toward(spring_landing,0.0,delta*7.5)
 var was_alert := reaction_time>0.0
 reaction_time = maxf(0.0,reaction_time-delta)
 _sample_observers(delta)
 if was_alert and reaction_time<=0.0:
  has_target = false
  evade_turn = 0.0
 var look := 0.0
 if reaction_time>0.0:
  var local := body.to_local(threat)
  look = clampf(atan2(local.x,-local.z),-.88,.88)
 if alert_turn!=look:
  alert_turn = move_toward(alert_turn,look,delta*3.8)
  coat.set_shader_parameter(&"alert_turn",alert_turn)
 if is_instance_valid(mammal_voice) and mammal_voice.event==&"":
  var grounded := (supported or behavior==Behavior.FEED) and body.is_visible_in_tree()
  var resting := (rest>delta or radius<=0.0) and activity not in [&"listening",&"pouncing",&"sniffing"]
  var warning_range := float(mammal_voice.profile.get("warning_range",INF))
  var close_enough := body.global_position.distance_squared_to(observer_position)<=warning_range*warning_range
  var call_lift := mammal_voice.advance(delta,reaction_time>0.0,resting,grounded,close_enough)
  if mammal_voice.profile.has("neck"):
   coat.set_shader_parameter(&"call_lift",call_lift)
  if mammal_voice.profile.get("stamp",false):
   coat.set_shader_parameter(&"forepaw_stamp",mammal_voice.stamp_lift())
  rest = maxf(rest,mammal_voice.pause_time_left())
 if is_instance_valid(fish):
  _advance_fish(delta)
 if is_instance_valid(waterfowl):
  _advance_waterfowl(delta)
 var before := body.global_position
 match behavior:
  Behavior.WALK,Behavior.HOP,Behavior.FISH,Behavior.SURFACE,Behavior.DIVE,Behavior.WADE:
   _route(delta)
  Behavior.FLIGHT,Behavior.HOVER,Behavior.GLIDE:
   _flight(delta)
  Behavior.FEED:
   activity = &"feeding" if fposmod(seconds,8.1)>1.42 and fposmod(seconds,8.1)<5.25 else &"resting"
  Behavior.HOST:
   activity = &"feeding" if fposmod(seconds,5.0)<3.1 else &"resting"
  Behavior.WEB:
   var approach := smoothstep(2.8,3.6,fposmod(seconds,7.0))*(1.0-smoothstep(4.2,5.1,fposmod(seconds,7.0)))
   var web_shift := minf(radius,.039)*approach if reaction_time<=0.0 else 0.0
   body.position.x = move_toward(body.position.x,web_shift,delta*.11)
   activity = &"checking_web" if approach>.42 else &"waiting"
  Behavior.PERCH:
   activity = &"watching"
 if reaction_time>0.0 and behavior in [Behavior.FEED,Behavior.PECK,Behavior.PERCH,Behavior.HOST,Behavior.WEB]:
  activity = &"alert"
 var traveled := Vector2(body.global_position.x-before.x,body.global_position.z-before.z).length()
 travel_step = traveled
 distance_walked += traveled
 motion_weight = move_toward(motion_weight,1.0 if traveled>delta*.004 else 0.0,delta*8.0)
 if is_instance_valid(bird_voice):
  _advance_bird_voice(delta)
 _pose(delta)
 if is_instance_valid(fish) and fish.surface_action and reaction_time<=0.0 and not is_inf(fish.bout_age):
  activity = fish.profile.effect
 if is_instance_valid(insect_voice) and insect_voice.event==&"":
  var allowed := activity in [&"hovering",&"darting"] if insect_voice.flight_loop else activity==&"resting" and reaction_time<=0.0
  insect_voice.advance(delta,allowed and body.is_visible_in_tree(),flight_alert)
  if cicada:
   var meal := fposmod(seconds,5.) if activity==&"feeding" and reaction_time<=0. else -1.
   var age := insect_voice.elapsed if allowed and insect_voice.playing else INF
   cicada.on_bark(delta,meal,age)
  elif arthropod:
   var age := insect_voice.elapsed if allowed and insect_voice.playing else INF
   arthropod.advance(delta,travel_step,supported and leap_duration<=0.,seconds,0.,0.,age)
   if arthropod.spring!=Vector3.ZERO:
    var windup := _insect_windup()
    var charge := (1.-clampf(-leap_elapsed/windup,0.,1.)) if leap_duration>0. and leap_elapsed<0. else 0.
    var flight_phase := leap_elapsed/leap_duration if leap_duration>0. and leap_elapsed>=0. else -1.
    arthropod.pose_spring(charge,flight_phase,spring_landing,age,0.)
  elif insect_voice.scrape!=Vector2.ZERO:
   coat.set_shader_parameter(&"stridulation",insect_voice.scrape_pose() if allowed else 0.0)


func _advance_bird_voice(delta: float) -> void:
 if bird_voice.flight_loop:
  var flying := activity in [&"hovering",&"darting"] and body.is_visible_in_tree()
  var effort := maxf(flight_alert,small_bird.effort) if small_bird else flight_alert
  bird_voice.advance_hum(delta,flying,effort)
  return
 var cruising := activity in [&"flying",&"gliding"]
 var audible := body.is_visible_in_tree() and (supported or cruising or behavior==Behavior.PERCH)
 var submerged := is_instance_valid(waterfowl) and waterfowl.submerged
 var feeding_now := quail_dust_age>=0. or (crane!=null and crane.bow_age>=0.) or (
  is_instance_valid(waterfowl) and (waterfowl.active() or waterfowl.grooming())) or (
  falcon!=null and falcon.resident_feeding(seconds) and reaction_time<=0.)
 var hissing := is_instance_valid(waterfowl) and waterfowl.warning!=null and waterfowl.warning.active()
 bird_call_lift = bird_voice.advance(delta,reaction_time>0.0 and not submerged,
  audible and not submerged and not feeding_now and not hissing,activity==&"resting")
 if bird_voice.profile.has("neck"):
  coat.set_shader_parameter(&"call_lift",bird_call_lift)
 var hold := bird_voice.rest_time_left()
 if hold>0.0:
  rest = maxf(rest,hold)


func _route(delta: float) -> void:
 var aquatic := behavior in [Behavior.FISH,Behavior.SURFACE,Behavior.DIVE]
 if behavior==Behavior.DIVE:
  var beat := fposmod(seconds,11.5)
  var dive_cycle := smoothstep(2.7,4.05,beat)*(1.0-smoothstep(6.9,8.2,beat))
  var previous := dive
  dive = move_toward(dive,1.0 if reaction_time>0.0 else dive_cycle,delta*1.6)
  dive_speed = absf(dive-previous)/maxf(delta,.001)
 if not supported:
  var initial := _support(body.global_position)
  body.visible = not initial.is_empty()
  if initial.is_empty():
   activity = &"waiting_for_surface"
   return
  _seat(initial)
  supported = true
 if leap_duration>0.0:
  _jump(delta)
  return
 rest -= delta
 if beetle and seconds<beetle_brace_until:
  activity = &"defending"
  return
 if diamondback and reaction_time>0.:
  activity = &"alert"
  return
 if profile.has("pounce") and _canid_foraging(delta):
  return
 if species==Models.SoilMotion.SNAIL and (reaction_time>0.0 or soil.retract>.34):
  rest = maxf(rest,delta)
 if rest>0.0 or radius<=0.0:
  if forager and forager.fit.skunk and reaction_time>0. and mammal_voice.playing:
   var facing := to_local(threat)-body.position
   _face(Vector3(facing.x,0.,facing.z),delta,body.global_basis.y.normalized())
  activity = &"alert" if reaction_time>0.0 else (&"swimming" if aquatic else &"resting")
  # A resting swimmer still follows the water plane and its diving cycle.
  if aquatic:
   var seat := _support(body.global_position)
   if not seat.is_empty():
    _seat(seat)
  return
 var current := Vector2(body.position.x,body.position.z)
 if not has_target:
  target = _next_target(current)
  if species==Models.GroundBirdMotion.ROBIN and reaction_time<=0.0:
   target = current+(target-current).limit_length(random.randf_range(.23,.41))
  has_target = true
 var remaining := target-current
 if remaining.length()<.005:
  _pause(aquatic)
  return
 var speed := float(profile.speed)*(1.35 if reaction_time>0.0 else 1.0)
 if feline:speed *= lerpf(1.0,.52,feline.crouch)
 if profile.has("pounce"):
  speed *= lerpf(1.0,1.28,coyote_trot)
 if int(profile.motion)==Models.WORM:
  speed *= soil.worm_pace()
 if is_instance_valid(fish):
  speed *= fish.pace()
 if is_instance_valid(waterfowl):
  speed *= waterfowl.pace(reaction_time>0.0)
 var escape_hop := profile.has("hop_speed") and reaction_time>0.0
 if beetle:escape_hop = escape_hop and seconds>=next_beetle_escape
 if ground_bird and species in [Models.GroundBirdMotion.CROW,Models.GroundBirdMotion.ROBIN]:
  escape_hop = escape_hop and not hopping_bird_voice.was_alert
 if behavior==Behavior.HOP or escape_hop:
  var stride := remaining.limit_length(float(profile.get("hop_stride",.42 if profile.span<.10 else .33)))
  var next := current+stride
  var landing := _support(to_global(Vector3(next.x,body.position.y,next.y)))
  if landing.is_empty() or absf(float(landing.position.y)-body.global_position.y)>.19:
   _pause(false,true)
   return
  leap_from = body.position
  leap_to = to_local(landing.position)
  leap_elapsed = -_insect_windup() if arthropod else 0.0
  if beetle:
   leap_elapsed = -float(beetle.fit.prepare)
   next_beetle_escape = seconds+1.65
  if ground_bird and ground_bird.hops_on_ground():leap_elapsed = -.046
  var leap_speed := float(profile.get("hop_speed",speed))
  leap_duration = maxf(sqrt(8.0*float(profile.hop)/9.81),stride.length()/leap_speed)
  _jump(delta)
  return
 var step := current.move_toward(target,speed*delta)
 var next_point := to_global(Vector3(step.x,body.position.y,step.y))
 var contact := _support(next_point)
 if contact.is_empty() or (not aquatic and absf(float(contact.position.y)-body.global_position.y)>.26):
  _pause(aquatic,true)
  return
 _seat(contact)
 if speed>0.0:
  _face(Vector3(remaining.x,0,remaining.y),delta,contact.normal)
 activity = &"retreating" if reaction_time>0.0 else (&"swimming" if aquatic else (&"wading" if behavior==Behavior.WADE else &"walking"))
 if feline and activity==&"walking" and feline.crouch>.62:activity = &"stalking"


func _seat(contact: Dictionary) -> void:
 body.global_position = contact.position
 if is_instance_valid(fish):
  fish.depth = contact.depth
 if is_instance_valid(waterfowl):
  waterfowl.depth = contact.depth


func _advance_fish(delta: float) -> void:
 var at := body.global_position
 var wet := water_at.is_valid() and is_finite(float(water_at.call(at.x,at.z)))
 if not wet:
  supported = false
 var disturbed := reaction_time>0.0
 var close_submerged := false
 if wet and disturbed and not fish.surface_action and at.distance_squared_to(observer_position)<.54*.54:
  var water := float(water_at.call(observer_position.x,observer_position.z))
  close_submerged = observer_position.y<water-.05
 fish.advance(delta,wet and supported and body.is_visible_in_tree(),disturbed,close_submerged)


func _advance_waterfowl(delta: float) -> void:
 var at := body.global_position
 var wet := water_at.is_valid() and is_finite(float(water_at.call(at.x,at.z)))
 if not wet:
  supported = false
 var disturbed := reaction_time>0.0
 var audible := supported and body.is_visible_in_tree()
 var vocal := is_instance_valid(bird_voice) and bird_voice.playing
 var reachable := false
 if wet and audible and not disturbed and not vocal and waterfowl.next_bout<=delta \
  and waterfowl.depth>=float(waterfowl.profile.depth):
  var bill := waterfowl.full_reach_bill()
  var patch := _support(bill)
  reachable = not patch.is_empty() and bill.y>float(patch.position.y)-float(patch.depth)+.025
 waterfowl.advance(delta,wet and audible,disturbed,vocal,reachable)
 if waterfowl.warning:
  var point := body.to_local(threat) if disturbed else Vector3.INF
  if waterfowl.warning.observe(delta,wet and audible and waterfowl.drive<.06,point):
   rest = maxf(rest,.84)


func _next_target(current: Vector2) -> Vector2:
 if reaction_time>0.0:
  var away := _away_from_threat(current)
  return (current+away.rotated(evade_turn)*radius).limit_length(radius)
 return Vector2.from_angle(random.randf_range(0,TAU))*radius*sqrt(random.randf_range(.08,1.0))


func _away_from_threat(current: Vector2) -> Vector2:
 var local := to_local(threat)
 var away := current-Vector2(local.x,local.z)
 return Vector2(0,-1) if away.is_zero_approx() else away.normalized()


func _pause(aquatic: bool, blocked := false) -> void:
 has_target = false
 if reaction_time>0.0:
  if blocked:
   if is_zero_approx(evade_turn):
    evade_turn = .92
   else:
    evade_turn = -.92 if evade_turn>0.0 else 0.0
  rest = .36
  activity = &"alert"
 else:
  rest = random.randf_range(.12,.36) if aquatic else random.randf_range(.68,2.1)
  activity = &"swimming" if aquatic else &"resting"
  if species==Models.GroundBirdMotion.ROBIN:
   rest = random.randf_range(.20,.42)
   if not blocked and random.randf()<.41:
    rest = Models.GroundBirdMotion.ROBIN_FEED_TIME+.21
    forage_until = seconds+Models.GroundBirdMotion.ROBIN_FEED_TIME
  elif (cervid or forager or ground_bird or crane or mouse) and not blocked and random.randf()<.54:
   rest = random.randf_range(2.9,4.1)
   forage_until = seconds+rest


func _canid_foraging(delta: float) -> bool:
 pounce_wait -= delta
 if reaction_time>0.0:
  listen_left = 0.0
  sniff_left = 0.0
  return false
 if listen_left>0.0:
  listen_left -= delta
  if listen_left>0.0:
   activity = &"listening"
   return true
  if _start_pounce():
   _jump(delta)
   return true
 if sniff_left>0.0:
  sniff_left -= delta
  activity = &"sniffing"
  return true
 if pounce_wait<=0.0 and rest>0.0 and radius>=.43 and not mammal_voice.playing:
  pounce_wait = random.randf_range(21.0,39.0)
  listen_left = .79 if canid and canid.fox else .56
  activity = &"listening"
  return true
 return false


func _start_pounce() -> bool:
 # The leap stays in the existing roaming radius and needs a dry, walkable approach.
 var current := Vector2(body.position.x,body.position.z)
 var nose := -body.basis.z
 var forward := Vector2(nose.x,nose.z).normalized()
 var goal := (current+forward*float(profile.pounce)).limit_length(radius)
 var travel := goal-current
 if travel.length()<.35 or travel.normalized().dot(forward)<.76:
  return false
 var landing: Dictionary
 for fraction: float in [.34,.67,1.0]:
  var sample := current.lerp(goal,fraction)
  landing = _support(to_global(Vector3(sample.x,body.position.y,sample.y)))
  if landing.is_empty() or absf(float(landing.position.y)-body.global_position.y)>.19:
   return false
 leap_from = body.position
 leap_to = to_local(landing.position)
 leap_elapsed = 0.0
 leap_duration = sqrt(8.0*float(profile.hop)/9.81)
 return true


func _insect_windup() -> float:
 return arthropod.spring.z*lerpf(1.,.62,float(reaction_time>0.0))


func _jump(delta: float) -> void:
 leap_elapsed = minf(leap_elapsed+delta,leap_duration)
 var heading := leap_to-leap_from
 if leap_elapsed<0.0:
  _face(Vector3(heading.x,0,heading.z),delta,body.basis.y)
  activity = &"loading_jump"
  return
 var lift := leap_elapsed/leap_duration
 body.position = leap_from.lerp(leap_to,lift)+Vector3.UP*(4.0*lift*(1.0-lift)*float(profile.hop))
 _face(Vector3(heading.x,0,heading.z),delta,Vector3.UP)
 if profile.has("pounce"):
  if lift>=1.0:
   leap_duration = 0.0
   has_target = false
   rest = 0.0
   var fox: bool = canid and canid.fox
   if fox:canid.fox.landed()
   sniff_left = (canid.FoxPounce.SNIFF_TIME if fox else .72) if reaction_time<=0.0 else 0.0
   activity = &"sniffing" if sniff_left>0.0 else &"alert"
  else:
   activity = &"pouncing"
  return
 body.rotate_object_local(Vector3.RIGHT,.24*sin(PI*lift)*cos(PI*lift))
 if lift>=1.0:
  leap_duration = 0.0
  if arthropod:spring_landing = 1.0
  rest = .22 if reaction_time>0.0 else random.randf_range(.45,1.17)
  activity = &"alert" if reaction_time>0.0 else &"resting"
 else:
  if beetle:activity = &"darting"
  else:activity = &"retreating" if reaction_time>0.0 else &"hopping"


func _flight(delta: float) -> void:
 var t := seconds*float(profile.speed)
 var hovering := behavior==Behavior.HOVER
 var can_land := flower_landing if landing_activity==&"visiting_flower" else rest_landing and landing_activity==&"perched"
 var lands_on_return := can_land and is_instance_valid(insect_voice) and insect_voice.event==&"wing"
 var approach := smoothstep(.21,.91,cos(t*.48)) if hovering or lands_on_return else 0.0
 var reach := radius*(1.0-.87*approach)
 var curve := Vector3(sin(t),.5+.5*sin(t*1.67),sin(t*1.14)*.68)
 if wing_insect:curve = wing_insect.route(t)
 if small_bird:curve = small_bird.route(t)
 var offset := (Vector2(curve.x,curve.z)*reach).limit_length(radius)
 var rise := radius*.19*curve.y*(1.0-approach)
 flight_alert = move_toward(flight_alert,1.0 if reaction_time>0.0 else 0.0,delta*(4.8 if reaction_time>0.0 else 1.4))
 if flight_alert>0.0:
  var current := Vector2(body.position.x,body.position.z)
  var evade := (current+_away_from_threat(current)*radius).limit_length(radius)
  offset = offset.lerp(evade,flight_alert)
  rise += minf(.42,radius*.43)*flight_alert
 var landing := can_land and flight_alert<.04
 if small_bird:
  bird_brake = smoothstep(.74,.97,approach) if landing else .23*approach*(1.-flight_alert)
 var perch := Vector3.UP*landing_height
 var desired := Vector3(offset.x,rise+(landing_height if can_land else 0.0),offset.y)
 if landing:
  desired = desired.lerp(perch,smoothstep(.81,.96,approach))
 var forward := desired-body.position
 body.position = body.position.lerp(desired,1.0-exp(-delta*(7.0+4.0*flight_alert)))
 if landing and approach>.96 and body.position.distance_squared_to(perch)<.000009:
  body.position = perch
  body.basis = body.basis.orthonormalized().slerp(Basis(Vector3.UP,body.rotation.y),minf(1.0,delta*14.0))
  activity = landing_activity
  return
 var follow_heading := not (small_bird and hovering and flight_alert<.07 and forward.length_squared()<.00003)
 if follow_heading and forward.length_squared()>.0000001:
  if small_bird:
   var face := -body.basis.z
   var turn := face.cross(forward.normalized()).y
   bird_turn = move_toward(bird_turn,clampf(turn*2.8,-1.,1.),delta*7.)
  _face(forward,delta,Vector3.UP)
  var bank := .22*sin(t)*(0.43 if hovering else 1.0)
  if wing_insect:bank += wing_insect.pose.y
  if small_bird:
   bank = small_bird.pose.y*minf(1.,delta*9.)
   body.rotate_object_local(Vector3.RIGHT,small_bird.pose.x*delta*6.)
  body.rotate_object_local(Vector3.FORWARD,bank)
 if flight_alert>.40:
  activity = &"darting"
 else:
  activity = &"hovering" if hovering else (&"gliding" if behavior==Behavior.GLIDE else &"flying")


func _terrain_hit(point: Vector3) -> Dictionary:
 if ground_at.is_valid():return ground_at.call(point)
 var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.4,point+Vector3.DOWN*12.0,terrain_layers)
 return get_world_3d().direct_space_state.intersect_ray(query)


func _support(point: Vector3) -> Dictionary:
 var water := float(water_at.call(point.x,point.z)) if water_at.is_valid() else -INF
 var hit := _terrain_hit(point)
 if hit.is_empty():
  return {}
 var floor: Vector3 = hit.position
 var normal: Vector3 = hit.get("normal",Vector3.UP)
 var depth := water-floor.y
 match behavior:
  Behavior.FISH:
   var margin := maxf(.08,float(profile.span)*.19)
   if depth<margin*2.0:
    return {}
   var preferred := float(profile.get("depth",.65))
   var y := floor.y+margin if preferred==0.0 else maxf(water-preferred,floor.y+margin)
   y = minf(y,water-margin)
   if is_instance_valid(fish):
    y = fish.swim_y(y,water)
   return {"position":Vector3(point.x,y,point.z),"normal":Vector3.UP,"depth":depth}
  Behavior.SURFACE,Behavior.DIVE:
   if depth<.18:
    return {}
   var y := water if behavior==Behavior.SURFACE else maxf(floor.y+.22,water-.13-1.14*dive)
   return {"position":Vector3(point.x,y,point.z),"normal":Vector3.UP,"depth":depth}
  Behavior.WADE:
   if depth>.26 or normal.y<.69:
    return {}
  _:
   if depth>.012 or normal.y<.69:
    return {}
 return {"position":floor,"normal":normal}


func _face(direction: Vector3, delta: float, normal: Vector3) -> void:
 var up := (global_basis.inverse()*normal).normalized()
 var forward := direction.slide(up).normalized()
 if forward.is_zero_approx():
  return
 var aim := Basis.looking_at(forward,up)
 body.basis = body.basis.orthonormalized().slerp(aim,minf(1.0,delta*15.0))


func _pose(delta: float) -> void:
 if cicada:return # Its motion follows the audio clock below the route update.
 if beetle:
  var escaping := leap_duration>0.
  var airborne := escaping and leap_elapsed>=0.
  beetle.sample(delta,airborne,1.,clampf(alert_turn,-1.,1.),float(activity==&"defending"),escaping and not airborne)
  var hit := arthropod.advance(delta,travel_step,supported and not escaping,seconds)
  var walking := supported and not escaping and activity in [&"walking",&"retreating"]
  insect_voice.advance_event(delta,walking and body.is_visible_in_tree(),hit)
  return
 if mouse:
  var quiet := activity==&"resting" and reaction_time<=0.
  var eating := quiet and seconds<forage_until and not mammal_voice.playing
  var cue_age := mammal_voice.call_age if mammal_voice.playing else INF
  mouse.resident(delta,travel_step,supported,quiet,eating,alert_turn,cue_age)
  mammal_voice.global_position = visual.to_global(mouse.snout())
  return
 if mantis:
  var walking := supported and activity in [&"walking",&"retreating"]
  var quiet := activity==&"resting" and reaction_time<=0.
  var mantis_activity := mantis.advance_resident(delta,travel_step,supported,walking,quiet)
  if mantis_activity!=&"":
   activity = mantis_activity
   rest = maxf(rest,mantis.grooming_time_left())
  return
 if plant_feeder:
  var wary := reaction_time>0.
  var feeding_now := activity==(&"resting" if species==PlantFeeder.WEEVIL else &"feeding")
  var near_side := 0.
  if species==PlantFeeder.APHID and wary and body.global_position.distance_squared_to(observer_position)<.11*.11:
   near_side = 1. if visual.to_local(threat).x>=0. else -1.
  plant_feeder.sample(delta,travel_step,supported or behavior==Behavior.HOST,-1.,0.,INF,feeding_now,wary,near_side)
  return
 var stride := distance_walked*TAU/maxf(.015,float(profile.span)*.56)
 var hop_phase := leap_elapsed/leap_duration if leap_duration>0.0 else 0.0
 var ripple := sin(seconds*3.3)
 match int(profile.motion):
  Models.SNAKE:
   diamondback.sample(delta,travel_step,supported,float(reaction_time>0.),INF,-1.,.61*alert_turn)
  Models.SNAIL,Models.WORM:
   var resting := supported and activity==&"resting" and reaction_time<=0.
   var withdrawal := (1. if species==Models.SoilMotion.SNAIL else .41)*float(reaction_time>0.)
   var probe := .49*float(resting) if species==Models.SoilMotion.WORM else 0.
   soil.sample(delta,travel_step,supported,withdrawal,probe,0.,-1.,resting)
  Models.WALK,Models.CRAWL,Models.CARIBOU:
   if orb_spider:
    orb_spider.on_web(delta,body,web_silk,activity)
   elif arthropod:
    if insect_voice.event==&"step":
     var hit := arthropod.advance(delta,travel_step,supported,seconds)
     var moving := supported and activity in [&"walking",&"retreating"]
     insect_voice.advance_event(delta,moving and body.is_visible_in_tree(),hit)
   else:
    coat.set_shader_parameter(&"motion_weight",motion_weight)
    Models.pose(visual,stride,.23)
    if profile.has("pounce"):
     _pose_canid_pounce(delta,hop_phase)
    if is_instance_valid(insect_voice) and insect_voice.event==&"step":
     var contact := floori((stride+PI*.5)/PI)
     var moving := supported and motion_weight>.25 and activity in [&"walking",&"retreating"]
     insect_voice.advance_event(delta,moving and body.is_visible_in_tree(),last_leaf_step>=0 and contact!=last_leaf_step)
     last_leaf_step = contact
    if canid:
     var forward := -body.global_basis.z
     canid.pose(delta,travel_step,atan2(forward.x,forward.z),supported and leap_duration<=0.,seconds)
    if mustelid:
     var forward := -body.global_basis.z
     if mustelid.bank_probe:
      var probe_age := _mink_probe_age(delta)
      mustelid.bank_probe.sample(delta,probe_age,_terrain_hit)
      if probe_age>=0.:activity = &"searching_bank"
     if mustelid.hunt:
      var hunt_age := _marten_hunt_age(delta)
      mustelid.hunt.sample(delta,hunt_age,_support)
      if hunt_age>=0. and hunt_age<Models.MustelidMotion.MartenHunt.TIME:
       if hunt_age<.45 or mustelid.hunt.blocked:activity = &"listening"
       elif hunt_age<1.01:activity = &"pouncing"
       else:activity = &"sniffing"
     mustelid.pose(delta,travel_step,atan2(forward.x,forward.z),supported and leap_duration<=0.)
     mustelid.footfall()
    if feline:
     feline.sample_pose(delta,travel_step,supported,Vector2.ZERO,
      feline.stalk_goal(seconds,reaction_time>0.0),0.,absf(alert_turn))
     if feline.lynx:
      var cue_age := mammal_voice.call_age*mammal_voice.pitch_scale if mammal_voice.playing else INF
      var quiet := supported and activity==&"resting" and reaction_time<=0. and not mammal_voice.playing
      if feline.resident_attention(delta,quiet,rest,cue_age):activity = &"listening"
      mammal_voice.global_position = visual.to_global(feline.lynx_muzzle(alert_turn))
     feline.footfall()
    if cervid:
     var left := forage_until-seconds
     var quiet := not is_instance_valid(mammal_voice) or not mammal_voice.playing
     var can_feed := activity==&"resting" and reaction_time<=0. and quiet
     var browse := smoothstep(.29,1.03,left) if can_feed else 0.
     if cervid.bull_elk:
      cervid.sample_bugle(delta,mammal_voice.call_age*mammal_voice.pitch_scale if not quiet else INF)
     cervid.sample(delta,travel_step,supported,browse,.22*alert_turn)
     if cervid.bull_elk and not quiet:
      mammal_voice.global_position = visual.to_global(cervid.bugle_muzzle(alert_turn))
      activity = &"bugling"
     cervid.footfall()
    if forager:
     var can_feed := activity==&"resting" and reaction_time<=0. and not mammal_voice.playing
     var forage := smoothstep(.25,.88,forage_until-seconds) if can_feed else 0.
     var warning := Vector2.ZERO
     if forager.skunk_dig:
      var ready := can_feed and supported and body.is_visible_in_tree() and seconds<forage_until
      forager.skunk_dig.sample(delta,forager.skunk_dig.resident_age(delta,ready))
     if forager.fit.skunk and reaction_time>0.0 and mammal_voice.call_age<.43:
      warning = Vector2(1.,mammal_voice.stamp_lift())
     elif forager.rodent==Models.ForagerMotion.GROUNDHOG and mammal_voice.playing:
      warning.x = 1.
     elif forager.rodent==Models.ForagerMotion.PORCUPINE and reaction_time>0.0:
      warning.x = 1.-smoothstep(.59,1.04,body.global_position.distance_to(observer_position))
     elif forager.bear:
      warning = Vector2(.64*float(reaction_time>0.0),float(coat.get_shader_parameter(&"call_lift")))
     var lookout_age := _groundhog_lookout_age(delta,can_feed) if forager.lookout else -1.
     if lookout_age>=0.:forage = 0.
     if forager.bear_stand:
      var stand_age := _bear_stand_age(delta,can_feed)
      forager.bear_stand.sample(delta,stand_age)
      if forager.bear_stand.posture.x>0.:
       forage = 0.
       if stand_age>=0.:activity = &"sniffing"
     var quill_warning := mammal_voice.call_age if forager.quills and mammal_voice.playing and activity==&"alert" else -1.
     forager.sample(delta,travel_step,supported,0. if forager.raccoon else forage,forage if forager.raccoon else 0.,
      warning,Vector2(0.,-1.),Vector2.ZERO,lookout_age,-1.,quill_warning)
     if forager.lookout and forager.lookout.age>=0.:activity = &"watching"
     if forager.raccoon:forager.raccoon.contacts(delta,water_at)
     if forager.bear:mammal_voice.global_position = visual.to_global(forager.bear_muzzle())
     forager.footfall(_support if forager.skunk_dig else Callable())
     if forager.skunk_dig and forager.skunk_dig.age>=0.:activity = &"digging_for_grubs"
  Models.HOPPER:
   Models.pose(visual,hop_phase,seconds)
  Models.WINGS,Models.AERIAL:
   if small_bird:
    _pose_small_bird(delta)
    return
   var frequency := float(profile.get("wing_rate",38.0 if behavior==Behavior.HOVER else 23.0))
   if wing_insect:frequency = TAU*float(wing_insect.fit.cadence)
   var previous := stroke_phase
   var phase := _stroke(delta,frequency*(1.0+.31*flight_alert))
   var beat := sin(phase)
   var sweep := float(profile.get("sweep",.14))*(.5+.5*ripple)
   if landing_activity!=&"":
    wing_drive = move_toward(wing_drive,0.0 if activity==landing_activity else 1.0,delta*8.0)
    sweep += float(profile.get("perch_sweep",.60 if species=="honey-bee" else .42))*(1.0-wing_drive)
   var fold := 0.0
   if profile.has("perch_fold"):
    var tuck := 1.0-wing_drive
    fold = float(profile.perch_fold)*tuck
    coat.set_shader_parameter(&"wing_tuck",tuck)
   Models.pose(visual,beat*.62*wing_drive-fold,sweep)
   if wing_insect:
    var landing := float(activity==landing_activity) if landing_activity!=&"" else 0.
    if landing==0. and flight_alert<.04:
     var has_perch := flower_landing if landing_activity==&"visiting_flower" else rest_landing
     if has_perch:
      var path_phase := seconds*float(profile.speed)*.48
      landing = smoothstep(.88,.991,cos(path_phase))
    var inspect := .61*float(activity==&"visiting_flower")
    var warm := 0.
    if (wing_insect.cecropia or species==InsectFlight.MOTH) and activity==&"perched":
     var departure := fposmod(seconds*float(profile.speed)*.48,TAU)
     warm = smoothstep(.035,.16,departure)*(1.-smoothstep(.30,.49,departure))
    wing_insect.sample(delta,phase,wing_drive,landing,.42*sin(seconds*2.6)*(1.-landing),inspect,0.,Vector2.ZERO,warm)
    if wing_insect.pollen:
     var calm := reaction_time<=0. and body.is_visible_in_tree()
     var visiting := calm and activity==&"visiting_flower" and wing_drive<.25
     wing_insect.pollen.visit(delta,visiting)
     var carrying := calm and wing_drive>.52 and activity in [&"hovering",&"flying"]
     wing_insect.pollen.advance(delta,carrying,carrying and landing<.43,
      wing_insect.drive,wing_insect.contact,Vector2.ZERO)
   if is_instance_valid(insect_voice) and insect_voice.event==&"wing":
    var flying := activity in [&"hovering",&"flying",&"darting"] and body.is_visible_in_tree()
    var downstroke := phase>=PI and (previous<PI or phase<previous)
    var warmth: float = wing_insect.warmth if wing_insect else 0.
    var warming := warmth>.26
    insect_voice.advance_event(delta,flying or (warming and body.is_visible_in_tree()),
     (flying and downstroke) or (warming and wing_insect.warm_tick),maxf(.16,maxf(wing_drive,.41*warmth)))
  Models.FISH:
   if is_instance_valid(fish):
    var forward := -body.global_basis.z
    var speed := clampf(travel_step/maxf(.001,delta*float(profile.span))*0.57,0.,1.)
    var burst := reaction_time>0.0 or fish.pace()>1.36
    var wet := supported and body.is_visible_in_tree()
    fish.pose(delta,speed,atan2(forward.x,forward.z),burst,body.global_position,wet,water_at)
    if fish.swimmer.sift:fish.swimmer.sift.follow_bed(wet,_terrain_hit,visual)
   else:
    Models.pose(visual,.37*sin(_stroke(delta,6.5)))
  Models.WATERFOWL:
   if is_instance_valid(waterfowl):
    var feed := waterfowl.drive
    var nod := .13*ripple*motion_weight
    if is_instance_valid(bird_voice):
     nod = lerpf(nod,bird_voice.head_angle,bird_call_lift)
    Models.pose(visual,nod*(1.0-feed),.08*sin(seconds*1.75)*(1.0-feed))
    var effort := clampf(.72*travel_step/maxf(.001,delta*float(profile.speed)),0.,1.)
    waterfowl.pose(delta,supported and body.is_visible_in_tree(),water_at,effort,reaction_time>0.0)
    if waterfowl.warning:
     var local := body.to_local(threat)
     waterfowl.warning.sample(delta,waterfowl.warning.age,atan2(local.x,-local.z))
    if waterfowl.active():
     activity = waterfowl.profile.activity
    elif waterfowl.grooming():
     activity = &"preening"
    elif waterfowl.warning and waterfowl.warning.active():
     activity = &"hissing"
  Models.OTTER:
   if mustelid:
    var forward := -body.global_basis.z
    var speed := clampf(travel_step/maxf(.001,delta*float(profile.speed))*.71,0.,1.)
    var level := float(water_at.call(body.global_position.x,body.global_position.z)) if water_at.is_valid() else -INF
    var depth := smoothstep(.19,.81,level-body.global_position.y)
    var phase := _stroke(delta,lerpf(5.3,10.8,speed))/TAU
    var calm := supported and body.is_visible_in_tree() and is_finite(level) and dive<.055 and reaction_time<=0.
    # Leave a pause after resurfacing and before the next dive on alternate circuits.
    var beat := fposmod(seconds,23.)
    if calm and beat>=9.12 and beat-delta<9.12:
     mustelid.begin_roll(true)
    mustelid.advance_roll(delta,calm,level)
    mustelid.pose(delta,0.,atan2(forward.x,forward.z),false,Vector3(phase,maxf(speed,.51*dive_speed),depth))
    if calm and is_finite(mustelid.roll_age):
     activity = &"rolling"
   if is_instance_valid(mammal_voice):
    _otter_surface_voice(delta)
  Models.WADER:
   var position := body.global_position
   var level := float(water_at.call(position.x,position.z)) if water_at.is_valid() else -INF
   var depth := maxf(0.,level-position.y)
   var bow_age := _crane_bow_age(delta)
   var feeding := bow_age<0. and activity==&"resting" and reaction_time<=0.0 and seconds<forage_until and not bird_voice.playing
   crane_meal = fposmod(maxf(0.,crane_meal)+delta,1.63) if feeding else -1.
   crane.sample(delta,travel_step,false,crane_meal,bow_age,bird_call_lift,depth,alert_turn)
   if crane.bow_age>=0.:activity = &"bowing"
   bird_voice.global_position = visual.to_global(crane.mouth)
  Models.NIBBLE:
   feeding_focus = move_toward(feeding_focus,0.0 if activity==&"alert" else 1.0,delta*3.5)
   var bite: int
   if beaver:
    var age := fposmod(seconds,8.1)
    var meal := smoothstep(.79,1.57,age)*(1.-smoothstep(5.05,5.29,age))*feeding_focus
    beaver.sample(delta,0.,false,Vector3.ZERO,meal,-1.,-1.,0.,absf(alert_turn))
    bite = beaver.bite
    mammal_voice.global_position = visual.to_global(beaver.mouth())
   else:
    bite = Feeding.animate(feeding,seconds,feeding_focus)
    if squirrel:
     var note := float(coat.get_shader_parameter(&"call_lift")) if mammal_voice.playing and mammal_voice.profile.has("neck") else 0.
     squirrel.perch(delta,alert_turn,note)
     mammal_voice.global_position = (feeding.food as Node3D).global_position
   if is_instance_valid(mammal_voice) and mammal_voice.event==&"bite":
    var audible := activity==&"feeding" and body.is_visible_in_tree()
    if audible and last_bite>=0 and bite!=last_bite and bite%2==0:
     mammal_voice.play_event()
    mammal_voice.advance(delta,false,false,audible)
   last_bite = bite
  Models.PECK:
   activity = woodpecker.resident(delta,seconds,reaction_time>0.0,alert_turn)
  Models.BODY:
   var head := .14*ripple if behavior==Behavior.HOP else .16*sin(seconds*1.4)+.063*sin(seconds*3.3)
   var call_lift := bird_call_lift
   var emitter: AudioStreamPlayer3D = bird_voice
   if is_instance_valid(hopping_bird_voice):
    var grounded := leap_duration<=0.0 and activity in [&"resting",&"alert"]
    call_lift = hopping_bird_voice.advance(delta,reaction_time>0.0,grounded,supported and body.is_visible_in_tree())
    coat.set_shader_parameter(&"call_lift",call_lift)
    rest = maxf(rest,hopping_bird_voice.contact_time_left())
    emitter = hopping_bird_voice
   if ground_bird:
    var robin := species==Models.GroundBirdMotion.ROBIN
    if ground_bird.quail_dust:_quail_dust_bath(delta)
    var feeding := activity==&"resting" and reaction_time<=0.0 and seconds<forage_until and not emitter.playing
    if ground_bird.jay_cache:
     # Cache a single nut during the existing pause and leave at the scheduled time.
     ground_bird_meal = maxf(0.,ground_bird_meal)+delta if feeding else -1.
    else:
     ground_bird_meal = fposmod(maxf(0.,ground_bird_meal)+delta,1.18) if feeding else -1.
    var scanning := .50 if robin and activity==&"resting" and not feeding else 0.
    var preen_age := -1.
    if ground_bird.bluebird_preen:
     var quiet := supported and body.is_visible_in_tree() and activity==&"resting" and not feeding and not emitter.playing and reaction_time<=0.
     preen_age = ground_bird.bluebird_preen.resident_age(delta,quiet,rest)
    ground_bird.sample(delta,travel_step,false,leap_duration>0.0,hop_phase,ground_bird_meal,scanning,call_lift,alert_turn,
     false,quail_dust_age,-1.,reaction_time>0.,preen_age)
    if ground_bird.bluebird_preen and ground_bird.bluebird_preen.age>=0.:activity = &"preening"
    if robin and feeding:activity = &"feeding"
    emitter.global_position = visual.to_global(ground_bird.bill)
   Models.pose(visual,head)
   if owl:
    var conceal := float(species==OwlMotion.SCREECH and reaction_time>0. and body.is_visible_in_tree())
    owl.sample(delta,0.,false,0.,-1.,-1.,bird_call_lift,alert_turn,true,conceal)
    bird_voice.global_position = visual.to_global(owl.mouth)
   elif kingfisher:
    Models.pose(visual,0.)
    var cue := HoppingBirdCalls.note_accent(Kingfisher.RATTLE.syllables,bird_voice.call_age*bird_voice.pitch_scale)
    kingfisher.inspect_perch(seconds,cue,alert_turn)
    bird_voice.position = kingfisher.mouth
   elif falcon:
    Models.pose(visual,0.)
    var cue := HoppingBirdCalls.note_accent(bird_voice.profile.syllables,bird_voice.call_age*bird_voice.pitch_scale)
    var interrupted := reaction_time>0. or not visual.is_visible_in_tree()
    falcon.resident(seconds,alert_turn,interrupted,bird_voice.playing,cue)
    if falcon.resident_feeding(seconds):activity = &"feeding"
    bird_voice.global_position = visual.to_global(falcon.mouth)
   elif raptor_pose:RaptorFlight.npc_pose(coat,species,seconds,flight_alert)


func _pose_small_bird(delta: float) -> void:
 var lift := float(landing_activity==&"" or activity!=landing_activity)
 var speed := clampf(travel_step/maxf(delta*radius*1.35,.001),0.,1.)
 var wingbeat := TAU*float(small_bird.fit.cadence)*lerpf(.88,1.10,maxf(flight_alert,speed))
 var feed := 0.
 if species==Models.SmallBirdFlight.SWALLOW and activity==&"flying":
  feed = pow(maxf(0.,sin(seconds*.97-1.35)),30.)
 small_bird.sample(delta,_stroke(delta,wingbeat),lift,speed,bird_turn,bird_brake,feed,0.)


func _pose_canid_pounce(delta: float, phase: float) -> void:
 var airborne := leap_duration>0.0
 coyote_trot = move_toward(coyote_trot,1.0 if reaction_time>0.0 else 0.0,delta*4.4)
 if canid and canid.fox:
  var listen := smoothstep(0.,.19,listen_left)*(1.-smoothstep(.61,.79,listen_left))
  var settle := smoothstep(.61,canid.FoxPounce.SNIFF_TIME,sniff_left)
  var sniff := smoothstep(0.,.19,sniff_left)*(1.-smoothstep(.58,.81,sniff_left))
  var charge := 1.-smoothstep(.04,.23,listen_left) if listen_left>0. else 0.
  canid.fox.sample(delta,phase if airborne else -1.,charge,settle,listen,sniff)
 else:
  var tuck := sin(PI*phase) if airborne else 0.0
  var pitch := .27*sin(TAU*phase) if airborne else 0.0
  var listen := 1.0-smoothstep(.17,.56,listen_left) if listen_left>0.0 else 0.0
  var sniff := smoothstep(0.0,.19,sniff_left)*(1.0-smoothstep(.52,.72,sniff_left))
  coat.set_shader_parameter(&"coyote_pose",Vector4(coyote_trot,tuck,.17*listen+.37*sniff,pitch))
 if airborne:
  coat.set_shader_parameter(&"motion_weight",0.0)


func _mink_probe_age(delta: float) -> float:
 if not supported or activity!=&"resting" or reaction_time>0. or not body.is_visible_in_tree() or mammal_voice.playing:
  return -1.
 var duration := Models.MustelidMotion.MinkBankProbe.TIME
 if mustelid.bank_probe.age>=0.:
  var age: float = mustelid.bank_probe.age+delta
  return age if age<duration else -1.
 if seconds>=mink_next_probe and rest>duration:
  mink_next_probe = seconds+random.randf_range(6.,13.)
  return 0.
 return -1.


func _marten_hunt_age(delta: float) -> float:
 if not supported or activity!=&"resting" or reaction_time>0. or not body.is_visible_in_tree() or mammal_voice.playing:
  return -1.
 var hunt := mustelid.hunt
 var duration := Models.MustelidMotion.MartenHunt.TIME
 if hunt.age>=0.:return hunt.age+delta
 if seconds>=hunt.next_search and rest>duration:
  hunt.next_search = seconds+random.randf_range(8.,15.)
  return 0.
 return -1.


func _groundhog_lookout_age(delta: float, calm: bool) -> float:
 if not calm or not supported or not body.is_visible_in_tree():
  return -1.
 var duration := Models.ForagerMotion.GroundhogLookout.TIME
 if forager.lookout.age>=0.:
  var age := forager.lookout.age+delta
  return age if age<duration else -1.
 var forage_left := forage_until-seconds
 if seconds>=groundhog_next_lookout and rest>duration and forage_left>duration:
  groundhog_next_lookout = seconds+random.randf_range(12.,21.)
  return 0.
 return -1.


func _bear_stand_age(delta: float, calm: bool) -> float:
 if not calm or not supported or not body.is_visible_in_tree():return -1.
 var stand := forager.bear_stand
 if stand.age>=0.:return stand.age+delta
 if seconds>=stand.next_stand and rest>Models.ForagerMotion.BearStand.TIME:
  stand.next_stand = seconds+random.randf_range(17.,26.)
  return 0.
 return -1.


func _crane_bow_age(delta: float) -> float:
 if not supported or not body.is_visible_in_tree() or activity!=&"resting" or reaction_time>0. or bird_voice.playing:
  return -1.
 var duration := CraneMotion.BOW_TIME
 if crane.bow_age>=0.:
  var age := crane.bow_age+delta
  return age if age<duration else -1.
 if seconds>=crane_next_bow and rest>duration:
  crane_next_bow = seconds+random.randf_range(20.,34.)
  return 0.
 return -1.


func _quail_dust_bath(delta: float) -> void:
 var safe := supported and body.is_visible_in_tree() and activity==&"resting" and reaction_time<=0. and not bird_voice.playing
 if safe and water_at.is_valid():
  var at := body.global_position
  safe = float(water_at.call(at.x,at.z))<=at.y+.006
 if not safe:
  quail_dust_age = -1.
  return
 var duration := Models.GroundBirdMotion.QuailDust.TIME
 if quail_dust_age>=0.:
  quail_dust_age += delta
  if quail_dust_age>=duration:
   quail_dust_age = -1.
 elif seconds>=quail_next_dust and rest>duration:
  quail_dust_age = 0.
  quail_next_dust = seconds+random.randf_range(19.,34.)
  forage_until = minf(forage_until,seconds)
 if quail_dust_age>=0.:
  activity = &"dust_bathing"


func _otter_surface_voice(delta: float) -> void:
 var snout := mustelid.muzzle_at(mammal_voice.profile.snout)
 var water := float(water_at.call(snout.x,snout.z)) if water_at.is_valid() else -INF
 var audible := supported and body.is_visible_in_tree() and is_finite(water)
 var surfaced := audible and snout.y>=water
 if not audible:
  otter_submerged = false
 elif not surfaced and dive>.42:
  otter_submerged = true
 elif surfaced and otter_submerged:
  if reaction_time<=0.0:
   mammal_voice.play_event()
  otter_submerged = false
 var lift := mammal_voice.advance(delta,reaction_time>0.0,false,surfaced)
 coat.set_shader_parameter(&"call_lift",lift)


func _stroke(delta: float, frequency: float) -> float:
 stroke_phase = fposmod(stroke_phase+delta*frequency,TAU)
 return stroke_phase
