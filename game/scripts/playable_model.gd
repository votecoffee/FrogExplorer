extends RefCounted
## Directly pose the imported mesh. Travel uses the pilot's measured speed,
## flight bank, trunk cycle and swim stroke instead of an NPC route.
const Catalog = preload("res://scripts/playable_catalog.gd")
const Models = Catalog.Models
const Feeding = preload("res://scripts/woodland_feeding.gd")
const BeaverMotion := preload("res://scripts/woodland_beaver_motion.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const Dabble = Catalog.Dabble
const FalconPerch = Catalog.FalconPerch
const RaptorFlight = preload("res://scripts/woodland_raptor_flight.gd")
const FishSwim = preload("res://scripts/woodland_fish_swim.gd")
const InsectFlight = preload("res://scripts/woodland_insect_flight.gd")
const BeetleFlight := preload("res://scripts/woodland_beetle_flight.gd")
const WING_COLORS := {
 "blue-jay":0x3868a6,"eastern-bluebird":0x3c75ba,"red-cardinal":0xb63928,
 "white-swan":0xe9e8df,"barn-owl":0xbfa484,"sandhill-crane":0x99958e,
 "robin":0x494643,"wood-duck":0x364948,"black-crow":0x24242b,"house-sparrow":0x76533f,
 "quail":0x866349,
 "red-headed-woodpecker":0x28282b,"pileated-woodpecker":0x292931,
}

var root := Node3D.new()
var visual: MeshInstance3D
var coat: ShaderMaterial
var source: String
var canid: Models.CanidGait
var mustelid: Models.MustelidMotion
var feline: Models.FelineMotion
var cervid: Models.CervidMotion
var forager: Models.ForagerMotion
var beaver: BeaverMotion
var crane: Catalog.CraneMotion
var owl: Catalog.OwlMotion
var soil: Models.SoilMotion
var plant_feeder: Catalog.PlantFeeder
var mantis: Catalog.MantisMotion
var orb_spider: Catalog.OrbSpider
var cicada: Catalog.CicadaMotion
var mouse: Catalog.MouseMotion
var squirrel: Catalog.SquirrelMotion
var diamondback: Models.Diamondback
var beaver_chew: Catalog.Mammals
var woodpecker: Models.WoodpeckerMotion
var small_bird: Models.SmallBirdFlight
var ground_bird: Models.GroundBirdMotion
var flight_hum: Catalog.Birds
var raptor: RaptorFlight
var falcon: FalconPerch
var insect: InsectFlight
var beetle: BeetleFlight
var insect_foley: Catalog.Insects
var arthropod: Models.ArthropodGait
var fish: FishSwim
var waterfowl: Models.WaterfowlStroke
var fish_previous_speed := 0.
var fish_brake := 0.
var fish_roll := 0.
var fox_was_airborne := false
var bass_voice: AudioStreamPlayer3D
var bass_contacted := false
var spec: Dictionary
var profile: Dictionary
var span: float
var food := {}
var wings: Array[Node3D] = []
var time := 0.
var step := 0.
var beat := 0.
var drive := 0.
var airborne := 0.
var stretch := 0.
var previous_climb := 0.
var foot_y := 0.
var bounds: AABB
var bind_pose: Transform3D
var sound_duration := .45

func mount(entry: Dictionary, duration: float) -> Dictionary:
 profile = entry
 source = entry.source
 sound_duration = duration
 spec = Catalog.Profiles.profile(source)
 span = spec.span
 root.name = "PlayerModel"
 visual = Models.add(root,source,span,spec.rotation,spec.anchor,spec.motion)
 if not visual:
  root.free()
  return {}
 coat = visual.material_override
 bind_pose = visual.transform
 bounds = visual.transform*visual.mesh.get_aabb()
 foot_y = -bounds.position.y
 if Models.CanidGait.FITS.has(source):
  canid = Models.CanidGait.new()
  canid.bind(visual,source)
 if Models.MustelidMotion.FITS.has(source):
  mustelid = Models.MustelidMotion.new()
  mustelid.bind(visual,source)
 if Models.FelineMotion.FITS.has(source):
  feline = Models.FelineMotion.new()
  feline.bind(visual,source)
 if Models.CervidMotion.FITS.has(source):
  cervid = Models.CervidMotion.new()
  cervid.bind(visual,source)
 if Models.ForagerMotion.FITS.has(source):
  forager = Models.ForagerMotion.new()
  forager.bind(visual,source)
 if Models.WoodpeckerMotion.FITS.has(source):
  woodpecker = Models.WoodpeckerMotion.new()
  woodpecker.bind(visual,source)
 if Models.GroundBirdMotion.FITS.has(source):
  ground_bird = Models.GroundBirdMotion.new()
  ground_bird.bind(visual,source)
 if Models.SmallBirdFlight.FITS.has(source):
  small_bird = Models.SmallBirdFlight.new()
  small_bird.bind(visual,source)
  if source==Models.SmallBirdFlight.HUMMINGBIRD:
   flight_hum = Catalog.Birds.new()
   flight_hum.name = "FlightHum"
   flight_hum.configure(source,hash(source))
   flight_hum.flight_volume -= 9.
   root.add_child(flight_hum)
 if FishSwim.FITS.has(source):
  fish = FishSwim.new()
  fish.bind(visual,source)
  if fish.pike:fish.pike.bind_voice(visual)
  if source==FishSwim.BASS:
   bass_voice = AudioStreamPlayer3D.new()
   bass_voice.name = "BassSuction"
   bass_voice.stream = Catalog.Fish.bass_suction_cue()
   bass_voice.position = FishSwim.BASS_MOUTH
   bass_voice.volume_db = -28.
   bass_voice.max_distance = 5.
   bass_voice.unit_size = .59
   if AudioServer.get_bus_index(Catalog.Fish.POND_BUS)>=0:bass_voice.bus = Catalog.Fish.POND_BUS
   visual.add_child(bass_voice)
 if Models.ArthropodGait.FITS.has(source):
  arthropod = Models.ArthropodGait.new()
  arthropod.bind(visual,source)
  if source in [Catalog.PlantFeeder.WEEVIL,Catalog.PlantFeeder.APHID]:
   plant_feeder = Catalog.PlantFeeder.new()
   plant_feeder.bind(visual,arthropod)
  if source==Catalog.MantisMotion.SOURCE:
   mantis = Catalog.MantisMotion.new()
   mantis.bind(visual,arthropod)
  if source==Catalog.OrbSpider.SOURCE:
   orb_spider = Catalog.OrbSpider.new()
   orb_spider.bind(visual,arthropod)
  if source==Catalog.CicadaMotion.SOURCE:
   cicada = Catalog.CicadaMotion.new()
   cicada.bind(visual,arthropod)
 if source==Catalog.MouseMotion.SOURCE:
  mouse = Catalog.MouseMotion.new()
  mouse.bind(visual)
 if source==Models.Diamondback.SOURCE:
  diamondback = Models.Diamondback.new()
  diamondback.bind(visual,false)
 if source in [Models.SoilMotion.WORM,Models.SoilMotion.SNAIL]:
  soil = Models.SoilMotion.new()
  soil.bind(visual,source)
 if Catalog.OwlMotion.FITS.has(source):
  owl = Catalog.OwlMotion.new()
  owl.bind(visual,source)
 if source==Catalog.CraneMotion.SOURCE:
  crane = Catalog.CraneMotion.new()
  crane.bind(visual)
 if source==BeaverMotion.SOURCE:
  beaver = BeaverMotion.new()
  beaver.bind(visual)
  beaver_chew = Catalog.Mammals.new()
  beaver_chew.name = "BranchBite"
  beaver_chew.configure(source,hash(source))
  visual.add_child(beaver_chew)
 elif spec.motion==Models.NIBBLE:
  food = Feeding.mount(visual)
  food.food.hide()
  if Catalog.SquirrelMotion.Fit.FITS.has(source):
   squirrel = Catalog.SquirrelMotion.new()
   squirrel.bind(visual)
 if spec.motion==Models.WATERFOWL:
  Dabble.configure_mesh(visual,Dabble.PROFILES[source])
  waterfowl = Models.WaterfowlStroke.new()
  waterfowl.bind(visual,source)
 var voice: Dictionary = Catalog.Mammals.PROFILES.get(source,Catalog.Birds.CALLS.get(source,Catalog.Songs.PROFILES.get(source,{})))
 if voice.has("neck"):
  coat.set_shader_parameter("call_neck",voice.neck)
  coat.set_shader_parameter("call_pitch",voice.get("pitch",voice.get("head_angle",.21)))
  coat.set_shader_parameter("call_muzzle_range",voice.get("muzzle",Vector2.ZERO))
  coat.set_shader_parameter("lower_call_jaw",voice.has("jaw_lead"))
 if InsectFlight.FITS.has(source):
  insect = InsectFlight.new()
  insect.bind(visual,source)
  if insect.cecropia or insect.monarch or source==InsectFlight.MOTH:
   if insect.cecropia:foot_y = -insect.cecropia.footing().y
   elif insect.monarch:foot_y = -insect.monarch.footing().y
   else:foot_y = -InsectFlight.luna_footing(visual).y
   insect_foley = Catalog.Insects.new()
   insect_foley.name = "WingContact"
   insect_foley.configure(source,hash(source))
   visual.add_child(insect_foley)
 elif RaptorFlight.FITS.has(source):
  raptor = RaptorFlight.new()
  raptor.fit_model(root,visual,source,span)
  if FalconPerch.FITS.has(source):
   falcon = FalconPerch.new()
   falcon.bind(visual,source)
 elif BeetleFlight.FITS.has(source):
  beetle = BeetleFlight.new()
  beetle.bind(visual,source)
 elif not cicada and profile.has("flight") and spec.motion not in [Models.AERIAL,Models.WINGS]:
  _extend_wings()
 return {"node":root,"model":visual}

# On perched models the folded primaries are fused to the torso. Anchor the
# flight feathers at each shoulder and keep a continuous web across the wrist.
func _extend_wings() -> void:
 var insect: bool = profile.group=="Invertebrate"
 var color := Color.hex((int(WING_COLORS.get(source,0x574435))<<8)+255)
 if insect:color = Color(.81,.74,.58,.48)
 var center := bounds.get_center()+Vector3(0,bounds.size.y*(.10 if insect else .03),-.072*span)
 if crane:center = bind_pose*Catalog.CraneMotion.SHOULDER
 if source==Models.GroundBirdMotion.ROBIN:center = bind_pose*Vector3(0.,ground_bird.fit.shoulder.y,ground_bird.fit.shoulder.z)
 if spec.motion==Models.WATERFOWL:center.y = bounds.position.y+.46*bounds.size.y
 for side: float in [-1.,1.]:
  var shoulder := Node3D.new()
  root.add_child(shoulder)
  wings.append(shoulder)
  shoulder.position = center+Vector3.RIGHT*side*bounds.size.x*.21
  if source==Models.GroundBirdMotion.ROBIN:
   shoulder.position.x = side*ground_bird.fit.shoulder.x*bind_pose.basis.x.length()
  var wrist := Node3D.new()
  shoulder.add_child(wrist)
  wrist.position.x = side*.48
  for outer in [false,true]:
   var mesh := Forms.start()
   # A curved leading edge and a flexible trailing edge overlap at the hinge.
   var previous := PackedVector3Array()
   for i in 13:
    var u := i/12.
    var x := side*(.48*u if outer else -.075+.565*u)
    var camber := sin(u*PI)
    var leading := .005+.065*u-.048*camber if outer else .005-.075*camber
    var chord := .24+.04*camber-.19*u*u if outer else .294+.085*camber-.054*u
    if insect:chord *= .73
    var top := -.028*u*u if outer else .035*camber
    var strip := PackedVector3Array([Vector3(x,top,leading),
     Vector3(x,top+.032,leading+.32*chord),Vector3(x,top-.025,leading+chord)])
    if i>0:
     for k in 2:
      var tint := color.lightened(.12 if k==0 else .032)
      if crane and outer:tint = tint.darkened(.51*smoothstep(.42,.95,u))
      Forms.triangle(mesh,previous[k],strip[k],strip[k+1],tint)
      Forms.triangle(mesh,previous[k],strip[k+1],previous[k+1],tint)
    previous = strip
    if not insect and i<12 and (not crane or outer and i%2==0):
     var start := strip[1]
     var end := strip[2]+Vector3(side*(.07+.18*u if outer else .06),-.026,.125-.10*u if outer else .103)
     var axis := Vector3(.67,0,-side*.74) if outer else Vector3.RIGHT
     var feather := color.lightened(.11*absf(sin(i*2.5)))
     if crane and outer:feather = feather.darkened(.66*smoothstep(.42,.93,u))
     Forms.leaflet(mesh,start,end,axis,.076 if crane else .061,.015,feather)
   var material := StandardMaterial3D.new()
   material.vertex_color_use_as_albedo = true
   material.vertex_color_is_srgb = crane!=null or source==Models.GroundBirdMotion.ROBIN
   material.cull_mode = BaseMaterial3D.CULL_DISABLED
   if source==Models.GroundBirdMotion.ROBIN:
    material.albedo_color = Color(0.61,0.64,0.68)
    material.roughness = .94
    material.metallic_specular = .16
   if insect:material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
   var piece := MeshInstance3D.new()
   piece.mesh = Forms.finish(mesh)
   piece.material_override = material
   if outer:wrist.add_child(piece)
   else:shoulder.add_child(piece)
  shoulder.hide()

func _wings(power: float, display: float, delta: float) -> void:
 if wings.is_empty():return
 stretch = move_toward(stretch,maxf(airborne,display),delta*7.)
 var insect: bool = profile.group=="Invertebrate"
 var span_factor := .81 if insect else 1.18
 if source=="barn-owl":span_factor = 1.44
 if crane:span_factor = .93
 if source==Models.GroundBirdMotion.ROBIN:span_factor = .72
 var pitch := 0.
 if spec.motion==Models.BODY or spec.motion==Models.PECK:
  pitch = -.62
  if spec.motion==Models.PECK:pitch = -1.03
  if source in ["barn-owl","eastern-screech-owl"]:pitch = -.81
 var pivot := (wings[0].position+wings[1].position)*.5
 var lean := pitch*airborne
 if woodpecker:
  pivot = pivot.lerp(bind_pose*woodpecker.foot_center(),woodpecker.ground)
  lean = lerpf(lean,float(woodpecker.fit.ground_pitch),woodpecker.ground)
 var tilt := Basis(Vector3.RIGHT,lean)
 visual.transform = Transform3D(tilt,pivot-tilt*pivot)*bind_pose
 if not insect:
  coat.set_shader_parameter("flight_neck",-pitch*airborne*.83)
  if not ground_bird and not crane:coat.set_shader_parameter("bird_tuck",airborne)
 for wing in wings:
  var side := signf(wing.position.x)
  wing.visible = stretch>.01
  wing.scale = Vector3.ONE*span*span_factor*maxf(stretch,.001)
  wing.rotation = Vector3(.15,-side*((1.-stretch)*1.1+.09*cos(beat)),side*(.13+sin(beat)*power+.45*display))
  wing.get_child(0).rotation = Vector3(0,side*.11*cos(beat),side*(.09+sin(beat-.74)*power*.53))

func _pulse(left: float, duration: float) -> float:
 var edge := minf(duration*.32,.20)
 return smoothstep(0.,edge,left)*smoothstep(0.,edge,duration-left)

func animate(delta: float, velocity: Vector3, mode: String, jumping: bool, jump: float,
  climb: float, swim: Vector3, flight: Vector4, action: String, left: float, waterline: float, water_depth := NAN,
  floor_probe := Callable()) -> void:
 time += delta
 var flying := mode=="FLY"
 var swimming := mode=="SWIM"
 var climbing := mode=="CLIMB"
 var speed := Vector2(velocity.x,velocity.z).length()/root.scale.x
 var pace := smoothstep(.0,span*.48,speed)
 var signal_power := _pulse(left,sound_duration) if action=="Wildlife_Call" else 0.
 var feed := _pulse(left,profile.controls.feed_time) if action=="Wildlife_Feed" else 0.
 var display_time := Models.ForagerMotion.RaccoonProbe.SEARCH_TIME if forager and forager.raccoon else 1.18
 var display := _pulse(left,display_time) if action=="Wildlife_Display" else 0.
 var burst := _pulse(left,.52) if action=="Wildlife_Burst" else 0.
 var brace := _pulse(left,.68) if action=="Wildlife_Brace" else 0.
 var accent := signal_power*(.76+.24*sin(left*37.))
 var air := sin(PI*clampf((jump-.2)/.64,0.,1.)) if jumping else 0.
 var fox_pouncing := action=="Wildlife_Pounce" and canid!=null and canid.fox!=null
 var hop := 0.
 if climbing:
  pace = clampf(absf(wrapf(climb-previous_climb,-.5,.5))/maxf(delta,.001),0.,1.)
  step = climb*TAU
 elif swimming:
  step = swim.x*TAU
  pace = maxf(swim.y,clampf(absf(velocity.y),0.,1.))
 else:
  step = fposmod(step+TAU*delta*minf(7.,speed/(span*.56)),TAU)
 previous_climb = climb
 drive = move_toward(drive,pace,delta*8.)
 airborne = move_toward(airborne,float(flying),delta*6.)
 var cadence := float(insect.fit.cadence) if insect else float(profile.get("flight",{}).get("beat",2.))
 var prior_beat := beat
 beat = fposmod(beat+TAU*delta*cadence*lerpf(.74,1.1,flight.z),TAU)
 var power := airborne*(.10+.77*flight.z)
 var pitch := -.10*feed+.065*accent-.15*brace
 var bank := 0.
 var yaw := .035*sin(time*2.7)*(1.-drive)
 var nod := .03*sin(time*3.4)+.32*feed-.21*accent
 var scull := sin(step)*drive
 var motion: int = spec.motion
 var wave := sin(7.*left)*display
 var bounce := 0.
 var ground_y := foot_y*root.scale.y
 coat.set_shader_parameter("motion_weight",drive*(1.-airborne))
 coat.set_shader_parameter("idle_time",time)
 coat.set_shader_parameter("call_lift",accent)
 match motion:
  Models.SNAKE:
   var cue_age := sound_duration-left if action=="Wildlife_Call" and left>0. else INF
   var meal_age := Models.Diamondback.FEED_TIME-left if action=="Wildlife_Feed" and left>0. else -1.
   var warning := maxf(maxf(display,brace),signal_power)
   diamondback.sample(delta,speed*delta,mode in ["LAND","WADE"],warning,cue_age,meal_age,.42*wave,swimming)
   pitch = 0.
   yaw = 0.
  Models.WALK,Models.CARIBOU:
   if motion==Models.CARIBOU:
    Models.pose(visual,step/TAU,drive)
   else:
    Models.pose(visual,step,.23)
    var tuck := 0. if fox_pouncing else air
    coat.set_shader_parameter("coyote_pose",Vector4(smoothstep(.25,.92,drive),tuck,.34*feed if source=="wild-coyote" else 0.,0.))
   var crouch := source=="pine-marten"
   if not cervid and not forager and not mouse:coat.set_shader_parameter("player_head",Vector2(.36*feed-.20*display,.29*wave))
   bounce = -.05*display if crouch else .012*absf(scull)
   if canid:
    var forward := root.get_parent_node_3d().global_basis.z.normalized()
    var heading := atan2(forward.x,forward.z)
    var grounded := not jumping and mode in ["LAND","WADE"]
    canid.pose(delta,speed*delta,heading,grounded,time,Vector2(swim.x,swim.y),swimming)
    if canid.fox:
     var launched := fox_pouncing and jumping
     var phase := -1.
     if launched:phase = .5*smoothstep(.20,.48,jump)+.5*smoothstep(.48,.84,jump)
     var charge := smoothstep(0.,.20,jump) if fox_pouncing and not launched and jump<=.20 else 0.
     var settling := smoothstep(.43,.84,jump) if fox_pouncing and grounded and jump>.20 else 0.
     var listen := display*(1.-smoothstep(.08,.43,speed)) if grounded else 0.
     canid.fox.sample(delta,phase,charge,settling,listen,feed if grounded else 0.)
     if fox_was_airborne and fox_pouncing and mode=="LAND" and grounded:canid.fox.landed()
     fox_was_airborne = launched
    # The shoulders rise over the planted pads in the shader. Keep the
    # root flat so that neck action or breathing cannot raise the whole foot.
    if grounded:
     bounce = 0.
     pitch = 0.
     yaw = 0.
  Models.CRAWL,Models.WORM,Models.HOPPER,Models.SNAIL:
   if plant_feeder:
    var planted := not jumping and mode in ["LAND","WADE","CLIMB"]
    var travel := pace*arthropod.stride_meters*2.2*delta if climbing else speed*delta
    var meal_age := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
    var cue_age := maxf(0.,sound_duration-left) if action=="Wildlife_Call" and left>0. else INF
    plant_feeder.sample(delta,travel,planted,meal_age,display,cue_age)
    pitch = 0.
    yaw = 0.
   elif mantis:
    var planted := not jumping and mode in ["LAND","WADE","CLIMB"]
    var travel := pace*arthropod.stride_meters*2.2*delta if climbing else speed*delta
    var meal_age := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
    var cue_age := maxf(0.,sound_duration-left) if action=="Wildlife_Call" and left>0. else INF
    var groom_age := Catalog.MantisMotion.GROOM_TIME-left if action=="Wildlife_Display" and left>0. else INF
    mantis.sample(delta,travel,planted,meal_age,cue_age,groom_age)
    pitch = 0.
    yaw = 0.
   elif orb_spider:
    var planted := not jumping and mode in ["LAND","WADE","CLIMB"]
    var travel := pace*arthropod.stride_meters*2.2*delta if climbing else speed*delta
    var cue_age := maxf(0.,sound_duration-left) if action=="Wildlife_Call" and left>0. else INF
    var tug_age := maxf(0.,1.18-left) if action=="Wildlife_Display" and left>0. else INF
    var meal_age := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
    orb_spider.sample(delta,travel,planted,cue_age,tug_age,meal_age)
    pitch = 0.
    yaw = 0.
   elif cicada:
    var planted := not jumping and mode in ["LAND","WADE","CLIMB"]
    var travel := pace*arthropod.stride_meters*2.4*delta if climbing else speed*delta
    var meal_age := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
    var cue_age := maxf(0.,sound_duration-left) if action=="Wildlife_Call" and left>0. else INF
    cicada.sample(delta,travel,planted,airborne,beat,flight,cue_age,meal_age,display)
    pitch = 0.
    yaw = 0.
   elif beetle:
    var grounded := mode in ["LAND","WADE","CLIMB"] and not jumping
    var travel := pace*arthropod.stride_meters*2.3*delta if climbing else speed*delta
    var cue_age := maxf(0.,sound_duration-left) if action=="Wildlife_Call" and left>0. and grounded else INF
    arthropod.advance(delta,travel,grounded,time,feed if grounded else 0.,display,cue_age)
    var gesture := display
    if source==BeetleFlight.JEWEL_BEETLE:gesture *= float(grounded)*(1.-smoothstep(.02,.12,speed))
    beetle.sample(delta,flying,flight.z,clampf(flight.x/.37,-1.,1.),gesture)
    pitch = 0.
    yaw = 0.
   elif arthropod:
    var cue_age := maxf(0.,sound_duration-left) if action=="Wildlife_Call" and left>0. else INF
    var spring := arthropod.spring!=Vector3.ZERO
    var bark_stride := spring and climbing
    var gait_speed := pace*arthropod.stride_meters*4. if bark_stride else speed
    var planted := not jumping and mode=="LAND" and (not spring or is_zero_approx(jump))
    arthropod.advance(delta,gait_speed*delta,planted or bark_stride,time,feed,display,cue_age)
    if spring:
     var charge := smoothstep(0.,.20,jump) if jump<.20 else 0.
     var arc := clampf((jump-.20)/.64,0.,1.) if jumping and jump>=.20 else -1.
     var landing := 1.-smoothstep(.84,1.,jump) if not jumping and jump>=.20 else 0.
     arthropod.pose_spring(charge,arc,landing,cue_age,display*(1.-arthropod.moving))
    pitch = 0.
    yaw = 0.
   Models.pose(visual,step,.23)
   var rub := maxf(signal_power,display)*sin(time*41.)
   coat.set_shader_parameter("stridulation",rub)
   if motion==Models.HOPPER:Models.pose(visual,jump if jumping else 0.,time)
   if soil:
    var crawl := mode in ["LAND","WADE","CLIMB"] and not jumping
    var travel := pace*.26*delta if climbing else speed*delta
    var meal_age := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
    soil.sample(delta,travel,crawl,maxf(display,brace),feed,.78*signal_power,meal_age)
    pitch = 0.
    yaw = 0.
   if not arthropod and not soil:
    bank += wave*.17
    yaw += .18*wave
  Models.FISH:
   var parent := root.get_parent_node_3d()
   var forward := parent.global_basis.z.normalized()
   var target_speed := clampf(speed/float(profile.aquatic.speed),0.,1.)
   var decel := clampf((fish_previous_speed-target_speed)/maxf(delta,.001)*.31,0.,1.)
   fish_previous_speed = target_speed
   var strike := Vector4.ZERO
   var bass := source==FishSwim.BASS
   if bass:
    var age := FishSwim.BASS_FEED_TIME-left if action=="Wildlife_Feed" and left>0. else -1.
    strike = FishSwim.bass_strike(age)
    if age<FishSwim.BASS_CONTACT or not swimming:bass_contacted = false
    elif age<.42 and not bass_contacted:
     bass_contacted = true
     if root.is_visible_in_tree():bass_voice.play()
    if bass_voice.playing and (not swimming or not root.is_visible_in_tree()):bass_voice.stop()
   if fish.sift:
    var age := FishSwim.Sturgeon.FEED_TIME-left if action=="Wildlife_Feed" and left>0. else INF
    fish.sift.sample(age)
   var pike_age := FishSwim.PikeStrike.TIME-left if fish.pike and action=="Wildlife_Feed" and left>0. else INF
   if fish.pike:fish.pike.sample(pike_age,display)
   var braking := strike.z if bass else fish.sift.pose.x if fish.sift else feed
   if fish.pike:braking = fish.pike.motion.x
   fish_brake = move_toward(fish_brake,maxf(decel,maxf(braking*.66,display*.55)),delta*4.6)
   # On a bank, flop from the side. In water, level out and use the fins to
   # trim the dive and to keep the head steady as the tail does the work.
   var kick := action=="Wildlife_Burst"
   var effort := maxf(target_speed,maxf(.95*burst,.85*strike.w)) if swimming else maxf(.31*target_speed,.68*burst)
   var coil := (.24*wave+.16*strike.w*sin(step)) if bass else 0.
   var gape := maxf(strike.x,.20*accent) if bass else maxf(feed,.62*accent)
   if fish.sift:gape = fish.sift.pose.y
   if fish.pike:gape = maxf(fish.pike.motion.w,.18*accent)
   var catfish := source==FishSwim.Catfish.SOURCE
   if catfish:gape = feed
   fish.pose(delta,effort,atan2(forward.x,forward.z),kick,
    clampf(velocity.y*.88,-1.,1.) if swimming else 0.,fish_brake,gape,coil,Vector2(strike.y,strike.z))
   if fish.pike:fish.pike.rush(pike_age,swimming,fish.tail_base())
   if catfish:
    var age := sound_duration-left if action=="Wildlife_Call" and left>0. else INF
    coat.set_shader_parameter(&"pectoral_sweep",FishSwim.Catfish.extension(age))
   var sideways := 1.39-.37*burst*sin(time*27.)+.12*wave
   var roll_amount := .68 if source in ["rainbow-trout","common-sturgeon"] else .16
   fish_roll = move_toward(fish_roll,-.28*fish.turn+roll_amount*wave if swimming else sideways,delta*7.5)
   bank = fish_roll
   if swimming:
    if fish.sift:
     pitch += .12*fish.trim-.26*fish.sift.pose.x
     yaw = .065*fish.sift.pose.z
    elif fish.pike:
     pitch += .12*fish.trim+.034*fish.pike.motion.z
    else:
     pitch += .12*fish.trim+(.10*strike.x if bass else .15*feed)
   else:
    hop = maxf(.16*burst,.047*target_speed)*absf(sin(time*29.))
    ground_y = lerpf(ground_y,-bounds.position.x*root.scale.y,smoothstep(.36,1.39,absf(fish_roll)))
   if not swimming:yaw = .29*burst*sin(time*21.)
   elif not fish.sift:yaw = 0.
  Models.AERIAL,Models.WINGS:
   if insect:
    var turn := clampf(flight.x/0.37,-1.,1.)
    var lift := airborne*(.72+.28*flight.z)
    var display_wings := maxf(display,.40*accent)
    var walk := Vector2(step,drive*(1.-airborne)) if mode in ["LAND","WADE"] else Vector2.ZERO
    var warm := feed if mode in ["LAND","CLIMB"] and not jumping and speed<.12 else 0.
    if insect.grooming:
     var grooming := action=="Wildlife_Display" and left>0. and mode=="LAND" and not jumping and speed<.045
     insect.grooming.sample(InsectFlight.FlyGrooming.TIME-left if grooming else INF)
     display_wings = .40*accent
     if grooming:yaw = 0.
    insect.sample(delta,beat,lift,flight.w,turn,feed,display_wings,walk,warm)
    if insect.pollen:
     var packing := action==InsectFlight.HoneyPollen.ACTION and left>0.
     insect.pollen.advance(delta,packing,flying and insect.drive>.52,insect.drive,insect.contact,walk)
    if insect_foley:
     var downstroke := beat>=PI and (prior_beat<PI or beat<prior_beat)
     var audible := root.is_visible_in_tree() and action!="Wildlife_Call"
     var warming := insect.warmth>.26
     var gain := maxf(.17,maxf(lift,.41*warm if warming else 0.))
     insect_foley.advance_event(delta,audible and (flying or warming),
      (flying and downstroke) or insect.warm_tick,gain)
    pitch += insect.pose.x
    bank += insect.pose.y
    if source==InsectFlight.BEE:yaw += (1.-airborne)*wave*.43
    if source==InsectFlight.MOSQUITO and flying:bank += .18*wave
    if source==InsectFlight.BUTTERFLY:bounce += .009*sin(beat-.79)*lift
   elif small_bird:
    var cruise: float = profile.flight.cruise
    var travel := clampf(speed/cruise,0.,1.)
    var turn := clampf(flight.x/.37,-1.,1.)
    var brake := maxf(flight.w,display if source==Models.SmallBirdFlight.HUMMINGBIRD else 0.)
    var reach := feed
    if source==Models.SmallBirdFlight.SWALLOW and action=="Wildlife_Feed":
     var age := float(profile.controls.feed_time)-left
     reach = smoothstep(.105,.183,age)*(1.-smoothstep(.205,.336,age))
    small_bird.sample(delta,beat,airborne,travel,turn,brake,reach,display)
    ground_y = lerpf(-small_bird.footing().y*root.scale.y,ground_y,airborne)
    pitch += small_bird.pose.x
    bank += small_bird.pose.y
    if flight_hum:
     flight_hum.advance_hum(delta,flying and action!="Wildlife_Call" and root.is_visible_in_tree(),small_bird.effort)
   else:
    var fold := (1.-airborne)*(1.-display)
    var flap := maxf(power,maxf(.61*display,.47*accent))
    coat.set_shader_parameter("wing_tuck",fold)
    Models.pose(visual,flap*sin(beat)-fold*float(spec.get("perch_fold",.41)),fold*float(spec.get("perch_sweep",.48)))
    pitch -= .24*feed
    yaw += .41*wave
    hop = .06*display
  Models.WATERFOWL:
   var dabble := swim.z if swimming else 0.
   var reach := maxf(feed,dabble)
   var fit: Dictionary = Dabble.PROFILES[source]
   Models.pose(visual,nod,.15*wave)
   Dabble.apply_reach(visual,fit,reach)
   var forward := root.get_parent_node_3d().global_basis.z
   var bank_step := speed*delta if not swimming and not flying and not jumping else 0.
   waterfowl.sample(delta,swim.x,swim.y,bank_step,swimming,maxf(airborne,.55*air),dabble,
    atan2(forward.x,forward.z))
   if not swimming:ground_y += waterfowl.bank_lift()*root.scale.y
   pitch -= fit.pitch*reach
   bank += .083*display*sin(time*48.)
  Models.OTTER:
   pitch -= .22*feed
  Models.WADER:
   var cue := 0.
   if action=="Wildlife_Call":
    var notes: Array = Catalog.Birds.CALLS[source].syllables
    cue = Catalog.Songs.note_accent(notes,sound_duration-left)
   var meal := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
   var depth := clampf(water_depth,0.,.26) if is_finite(water_depth) else (.10 if mode=="WADE" else 0.)
   var planted := not jumping and mode in ["LAND","WADE"] and speed<crane.size*.13
   var bow_age := crane.player_bow(action=="Wildlife_Display" and left>0.,planted,left)
   crane.sample(delta,speed*delta,flying,meal,bow_age,cue,depth)
   pitch = 0.
   yaw = 0.
  Models.NIBBLE:
   if beaver:
    var on_land := mode in ["LAND","WADE"] and not jumping
    var previous_bite := beaver.bite
    var slap := 1.18-left if action=="Wildlife_Display" and left>0. else -1.
    var call := -1.
    if action=="Wildlife_Call":
     var notes: Array = Catalog.Mammals.PROFILES[source].syllables
     call = Catalog.Songs.note_accent(notes,sound_duration-left)
    beaver.sample(delta,speed*delta*float(on_land),swimming,swim,maxf(feed,signal_power),slap,call,-velocity.y)
    var audible := feed>.12 and beaver.branch.visible and visual.is_visible_in_tree()
    if audible and previous_bite!=beaver.bite and beaver.bite%2==0:beaver_chew.play_event()
    beaver_chew.position = beaver.mouth()
    beaver_chew.advance(delta,false,false,audible)
    pitch = 0.
    yaw = 0.
   elif squirrel:
    var planted := not jumping and mode in ["LAND","WADE","CLIMB"]
    var travel := pace*span*1.45*delta if climbing else speed*delta
    var grip := feed*(1.-smoothstep(.04,.42,pace)) if planted and not climbing else 0.
    var cue := sound_duration-left if action=="Wildlife_Call" and left>0. else INF
    squirrel.player(delta,travel,planted,climbing,Vector2(jump,float(jumping)),grip,display,cue,
     Vector2(swim.x,pace if swimming else -1.))
    food.food.visible = grip>.055 and squirrel.walking<.28
    food.food.scale = Vector3.ONE*maxf(.001,grip)
    var bite := Feeding.animate(food,1.52+1.52-left if grip>0. else time,grip)
    squirrel.food_contact(food.food,bite,food.food.visible and grip>.43)
    if planted:
     ground_y = 0.
     pitch = 0.
     yaw = 0.
  Models.PECK:
   var landed := mode in ["LAND","WADE"] and not jumping
   woodpecker.player(delta,action,left,climb,pace,climbing,landed,swimming,flying,step,drive)
   var toes := bind_pose*woodpecker.foot_center()
   ground_y = lerpf(ground_y,-toes.y*root.scale.y,maxf(woodpecker.ground,woodpecker.brace))
   if landed or climbing:pitch = 0.
   yaw = 0.
  Models.BODY:
   Models.pose(visual,.08*sin(time*3.1)+.60*wave)
   if ground_bird:
    var playing_call := action=="Wildlife_Call" and left>0.
    if playing_call:
     var notes: Array = Catalog.Birds.CALLS[source].syllables if source==Models.GroundBirdMotion.QUAIL else Catalog.Songs.PROFILES[source].contact
     accent = Catalog.Songs.note_accent(notes,sound_duration-left)
    var meal_age := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and not flying else -1.
    var dust_age := -1.
    if ground_bird.quail_dust:
     var dry := not is_finite(water_depth) or water_depth<=.006
     var ready := mode=="LAND" and dry and not jumping and speed<span*.26
     dust_age = ground_bird.quail_dust.player_age(action=="Wildlife_Display" and left>0.,ready,left)
    var cardinal_age := -1.
    if ground_bird.cardinal_display:
     var ready := mode=="LAND" and not jumping and speed<span*.33
     cardinal_age = ground_bird.cardinal_display.player_age(action=="Wildlife_Display" and left>0.,ready,left)
    var preen_age := -1.
    if ground_bird.bluebird_preen:
     var preen := Models.GroundBirdMotion.BluebirdPreen
     var limit := ground_bird.bind_pose.basis.x.length()*preen.MAX_SPEED
     var ready := mode=="LAND" and not jumping and speed<limit
     preen_age = ground_bird.bluebird_preen.player_age(action==preen.ACTION and left>0.,ready,left)
    ground_bird.sample(delta,speed*delta,flying,jumping,jump,meal_age,display,accent,0.,true,dust_age,cardinal_age,
     false,preen_age)
    ground_y = lerpf(-ground_bird.footing().y*root.scale.y,ground_y,airborne)
    bounce = 0.
    hop = ground_bird.heave*visual.basis.x.length()/span
    if not flying:pitch = 0.
    yaw = 0.
   elif owl:
    var note := 0.
    if action=="Wildlife_Call":
     var notes: Array = Catalog.Birds.CALLS[source].syllables
     note = Catalog.Songs.note_accent(notes,sound_duration-left)
    var meal := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
    var look := 1.18-left if action=="Wildlife_Display" and left>0. else -1.
    var conceal := 0.
    if source==Catalog.OwlMotion.SCREECH:
     var limit := owl.bind_pose.basis.x.length()*Catalog.OwlMotion.CONCEAL_SPEED
     var settled := mode=="LAND" and not jumping and speed<limit and owl.ground>.92
     conceal = owl.player_conceal(action==Catalog.OwlMotion.CONCEAL_ACTION and left>0.,settled,left)
    owl.sample(delta,speed*delta,flying,flight.w,meal,look,note,flight.x*.23*airborne,false,conceal)
    ground_y = lerpf(-owl.footing().y*root.scale.y,ground_y,airborne)
    pitch = 0.
    yaw = 0.
   elif falcon:
    Models.pose(visual,0.)
    ground_y *= airborne
    pitch *= airborne
    yaw = 0.
   elif raptor:
    yaw *= 1.-airborne
    if source==RaptorFlight.HAWK:bank += .37*wave
   else:
    hop = .078*absf(scull)*(1.-airborne)
    pitch -= .19*feed
 var spread := display if profile.controls.gestures[0][2] in ["Spread wings","Mantle","Arch wings","Shake feathers"] else 0.
 if raptor:
  var cruise: float = profile.flight.cruise
  raptor.animate(delta,airborne,flight,clampf(speed/cruise,0.,1.),spread,feed)
  if falcon:
   var planted := (1.-airborne)*(1.-float(jumping))
   var at_rest := not flying and not jumping and speed<.24
   var meal := FalconPerch.FEED_TIME-left if action=="Wildlife_Feed" and left>0. and at_rest else -1.
   var cue := Catalog.Songs.note_accent(Catalog.Birds.CALLS[source].syllables,sound_duration-left) if action=="Wildlife_Call" else 0.
   falcon.sample(time,planted,meal,spread,cue,0.,true)
 else:
  _wings(power,spread,delta)
 if flying:
  pitch += flight.y
  bank += flight.x
  var heave := .004 if raptor else .015
  bounce += heave*sin(beat)*flight.z
 if air>0. and not fox_pouncing:pitch += .24*cos(jump*PI)*air
 if swimming or climbing:hop = 0.
 if mustelid:
  var forward := root.get_parent_node_3d().global_basis.z
  var grounded := not jumping and mode in ["LAND","WADE"]
  var distance := pace*span*1.5*delta if climbing else speed*delta
  var draft: float = profile.aquatic.draft
  var submerged := smoothstep(draft+.055,draft+.46,water_depth) if is_finite(water_depth) else 0.
  var swim_pose := Vector3(swim.x,pace,submerged if swimming else -1.)
  if source==Models.MustelidMotion.OTTER:
   var requested := action=="Wildlife_Display" and left>0.
   var bank_rest := grounded and speed<span*.24
   if requested and not mustelid.roll_requested and (swimming or bank_rest):
    mustelid.begin_roll(swimming)
   mustelid.roll_requested = requested
   var surface := root.get_parent_node_3d().to_global(Vector3.UP*water_depth).y if is_finite(water_depth) else INF
   if not swimming or submerged>.14:
    surface = INF
   mustelid.advance_roll(delta,swimming if mustelid.roll_wet else bank_rest,surface)
  if mustelid.bank_probe:
   var ready := grounded and speed<mustelid.mesh_scale*.22
   var probe_age := mustelid.bank_probe.player_age(action=="Wildlife_Feed" and left>0.,ready,left)
   var ground := floor_probe.bind(root.get_parent_node_3d().global_basis.y.length()) if floor_probe.is_valid() else Callable()
   mustelid.bank_probe.sample(delta,probe_age,ground)
  if mustelid.hunt:
   var planted := grounded and mode=="LAND" and speed<mustelid.mesh_scale*.19
   var hunt_age := mustelid.hunt.player_age(action=="Wildlife_Feed" and left>0.,planted,left)
   var ground := floor_probe.bind(root.get_parent_node_3d().global_basis.y.length()) if floor_probe.is_valid() else Callable()
   mustelid.hunt.sample(delta,hunt_age,ground)
  mustelid.pose(delta,distance,atan2(forward.x,forward.z),grounded or climbing,swim_pose,
   Vector2(0. if mustelid.bank_probe or mustelid.hunt else feed,0. if source==Models.MustelidMotion.OTTER else display))
  if grounded:
   bounce = 0.
   pitch = 0.
   yaw = 0.
  elif swimming:
   pitch += clampf(.23*velocity.y,-.24,.24)
 if feline:
  var grounded := not jumping and is_zero_approx(jump) and mode in ["LAND","WADE"]
  var distance := pace*span*1.45*delta if climbing else speed*delta
  feline.sample_pose(delta,distance,grounded or climbing,Vector2(jump,float(jumping)),
   display if grounded else 0.,feed,signal_power,Vector2(swim.x,pace if swimming else -1.))
  if feline.lynx:
   var listen_age := Models.FelineMotion.LISTEN_TIME-left if action=="Wildlife_Listen" and left>0. else INF
   var cue_age := sound_duration-left if action=="Wildlife_Call" and left>0. else INF
   feline.sample_attention(listen_age,1.,grounded and speed<feline.mesh_scale*.10,cue_age)
  bounce = 0.
  pitch = 0.
  yaw = 0.
 if cervid:
  var planted := not jumping and is_zero_approx(jump) and mode in ["LAND","WADE"]
  var paddle := Vector2(swim.x,pace if swimming else -1.)
  var paw_age := 1.18-left if cervid.caribou and action=="Wildlife_Display" and left>0. else -1.
  if cervid.bull_elk:
   cervid.sample_bugle(delta,sound_duration-left if action=="Wildlife_Call" and left>0. else INF)
  cervid.sample(delta,speed*delta,planted,feed,wave,paddle,Vector2(jump,float(jumping)),paw_age)
  bounce = 0.
  pitch = 0.
  yaw = 0.
 if forager:
  var planted := not jumping and is_zero_approx(jump) and mode in ["LAND","WADE"]
  var paddle := Vector2(swim.x,pace if swimming else -1.)
  var warning := Vector2.ZERO
  if forager.fit.skunk:
   var ready := planted and mode=="LAND" and speed<forager.mesh_scale*.21
   var grubbing := forager.skunk_dig.player_age(action=="Wildlife_Feed" and left>0.,ready,left)
   forager.skunk_dig.sample(delta,grubbing)
   if action=="Wildlife_Call":
    var call_age := sound_duration-left
    var stamps: Array = Catalog.Mammals.PROFILES[source].syllables
    warning = Vector2(1.,Catalog.Mammals.contact_lift(stamps,call_age,.105))
   elif action=="Wildlife_Display":
    const STAMPS := [[.31],[.68]]
    warning = Vector2(display,Catalog.Mammals.contact_lift(STAMPS,1.18-left,.146))
  elif forager.bear and action=="Wildlife_Call":
   var notes: Array = Catalog.Mammals.PROFILES[source].syllables
   warning.y = Catalog.Songs.note_accent(notes,sound_duration-left)
  elif forager.rodent!=0:
   warning.x = signal_power
  var distance := pace*span*1.75*delta if climbing else speed*delta
  var gesture := 0. if forager.raccoon and climbing else display
  var lookout_age := -1.
  if forager.lookout:
   var ready := planted and mode=="LAND" and speed<forager.mesh_scale*.14
   lookout_age = forager.lookout.player_age(action=="Wildlife_Display" and left>0.,ready,left)
  if forager.bear_stand:
   var ready := planted and mode=="LAND" and speed<forager.mesh_scale*.14
   var stand_age := forager.bear_stand.player_age(action=="Wildlife_Display" and left>0.,ready,left)
   forager.bear_stand.sample(delta,stand_age)
  var quill_age := -1.
  if forager.quills:
   var ready := planted and mode=="LAND" and speed<forager.mesh_scale*.19
   quill_age = forager.quills.player_age(action=="Wildlife_Display" and left>0.,ready,left)
  forager.sample(delta,distance,planted or climbing,feed,gesture,warning,paddle,Vector2(jump,float(jumping)),lookout_age,quill_age)
  bounce = 0.
  pitch *= float(swimming)
  yaw = 0.
 if mouse:
  var planted := not jumping and mode in ["LAND","WADE","CLIMB"]
  var distance := pace*span*1.54*delta if climbing else speed*delta
  var meal := float(profile.controls.feed_time)-left if action=="Wildlife_Feed" and left>0. else -1.
  var cue_age := sound_duration-left if action=="Wildlife_Call" and left>0. else INF
  mouse.sample(delta,distance,planted,meal,display,0.,cue_age,Vector2(jump,float(jumping)),
   Vector2(swim.x,pace if swimming else -1.))
  ground_y = 0.
  bounce = 0.
  if planted:
   pitch = 0.
   yaw = 0.
 root.position.y = (waterline if swimming else ground_y)+span*root.scale.y*(bounce+hop)
 if beaver:root.position.y = lerpf(ground_y,waterline,beaver.water)
 root.rotation = Vector3(pitch,PI+yaw,bank)
 if mustelid and mode=="LAND":mustelid.footfall()
 if feline and mode=="LAND":feline.footfall()
 if cervid and mode=="LAND":cervid.footfall()
 if forager and mode=="LAND":
  var soil := floor_probe.bind(root.get_parent_node_3d().global_basis.y.length()) if forager.skunk_dig and floor_probe.is_valid() else Callable()
  forager.footfall(soil)
