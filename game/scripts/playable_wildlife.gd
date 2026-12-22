extends Node3D

const Forage = preload("res://scripts/woodland_forage.gd")
const Guide = preload("res://scripts/woodland_field_guide.gd")
const Pond = preload("res://scripts/pond_wildlife.gd")
const Lake = preload("res://scripts/lake_wildlife.gd")
const Land = preload("res://scripts/woodland_land_fauna.gd")
const Visitors = preload("res://scripts/woodland_visitors.gd")
const Edge = preload("res://scripts/woodland_edge_fauna.gd")
const FrogLife = preload("res://scripts/pond_frog_life.gd")
const BirdFlight = preload("res://scripts/bird_flight.gd")
const Catalog = preload("res://scripts/playable_catalog.gd")
const PlayerModel = preload("res://scripts/playable_model.gd")
const PlayerGrazer = preload("res://scripts/playable_grazer.gd")
const PlayerRodent = preload("res://scripts/playable_rodent.gd")
const GroundStride = preload("res://scripts/woodland_ground_stride.gd")
const OpossumBedding := preload("res://scripts/woodland_opossum_bedding.gd")
const Retriever = preload("res://scripts/golden_retriever.gd")
const BirdCalls = preload("res://scripts/woodland_bird_calls.gd")
const KingfisherMotion = Edge.Kingfisher
const MallardPreening := Lake.MallardPreening
const GooseWarning := Lake.GooseWarning
const DarnerMotion = Pond.DarnerMotion
const Jewelwings := preload("res://scripts/woodland_ebony_jewelwings.gd")
const Jewelwing = Jewelwings.Motion
const AERIAL_HUNTS := {
 DarnerMotion.ID:{"rig":&"darner","basket":DarnerMotion.BASKET,"lead":.039,
  "radius":DarnerMotion.CATCH_RADIUS,"impact":DarnerMotion.FEED_TIME-DarnerMotion.IMPACT},
 Jewelwing.ID:{"rig":&"jewelwing","basket":Jewelwing.BASKET,"lead":.032,
  "radius":Jewelwing.CATCH_RADIUS,"impact":Jewelwing.FEED_TIME-Jewelwing.IMPACT},
}
const Bumblebee := preload("res://scripts/woodland_bumblebee.gd")
const Strider := preload("res://scripts/woodland_water_strider.gd")
const Pillbug := preload("res://scripts/woodland_pillbug.gd")
const Checkerspot := preload("res://scripts/woodland_checkerspot_flight.gd")
const BUMBLEBEE_ACTIONS := {
 "x":"flight","swim":"none","climb":false,"voice":Bumblebee.SOURCE,"call":"Buzz",
 "feed":"Sip nectar","feed_time":Bumblebee.FEED_TIME,"diet":&"Nectar","reach":.078,
 "gestures":[["Wildlife_Groom",Bumblebee.GROOM_TIME,"Clean antennae"]],
}
const BUMBLEBEE_FLIGHT := {
 "cruise":2.17,"accel":7.1,"climb":1.22,"sink":0.,"launch":.22,"beat":Bumblebee.CADENCE,"coast_drag":5.2,
}
const OPOSSUM_CALL_DURATION := .45
const OPOSSUM_BARK_STEP := preload("res://assets/audio/opossum_bark_step.tres")
const OPOSSUM_GROUND_STEP := preload("res://assets/audio/opossum_ground_step.tres")
const OPOSSUM_PADDLE_SOUND := preload("res://assets/audio/pond_plip.tres")
const OPOSSUM_PADDLE_BEAT := .19
const OPOSSUM_FLANK_SOUND := preload("res://assets/audio/opossum_flank.tres")
const OPOSSUM_GROOM_SOUND := preload("res://assets/audio/opossum_groom.tres")
const OPOSSUM_SNIFF_SOUND := preload("res://assets/audio/opossum_sniff.tres")
const OPOSSUM_FEINT_TIME := 4.1
const OPOSSUM_FEINT_EXIT := .44
const OPOSSUM_FLANK_CONTACT := .78
const OPOSSUM_GROOM_TIME := 3.16
const OPOSSUM_GROOM_EXIT := .31
const OPOSSUM_FEED_TIME := .90
const OPOSSUM_SNIFF_TIME := 1.37
const OPOSSUM_SNIFF_EXIT := .20
const OPOSSUM_SNIFF_BEATS := [.38,.81]
const OPOSSUM_BERRY := Vector3(0,.012,0)
const TURTLE_FEED_TIME := .62
const TURTLE_BASK_TIME := 4.8
const TURTLE_BASK_HOLD := .72
const TURTLE_BASK_EXIT := .48
const TURTLE_BASK_SCAN_CYCLE := 10.6
const TURTLE_BASK_STEP_TIME := .24
const TURTLE_BED_DEPTH := .23
const TURTLE_BED_REACH := .20
const TURTLE_BED_HOLD := .74
const TURTLE_BED_EXIT := .42
const TURTLE_BREATH_TIME := .88
const TURTLE_DIVE_TIME := .72
const TURTLE_DIVE_START_DEPTH := .133
const TURTLE_NOSTRILS := Vector3(0,.011,-.041)
static var turtle_claw_tap: AudioStreamWAV
const TURTLE_BEAK := Vector3(0,.003,-.044)
const DUCKWEED_FROND := Vector3(0,.004,0)
const TURTLE_CROP_SOUND := preload("res://assets/audio/turtle_pondweed_bite.tres")

# Add a profile only once the species' controls and motions pass character_smoke.gd.
# X is a bound, a species-specific alternative, or takeoff/approach for a flier.
const CONTROLS := {
 &"WhiteTailedDeer":{
  "x":"bound","swim":"surface","climb":false,"voice":"doe-snort","call":"Snort and stamp","call_time":PlayerGrazer.SNORT,
  "feed":"Browse leafy shoots","feed_time":PlayerGrazer.DEER_FEED,
  "gestures":[["Wildlife_Flag",PlayerGrazer.FLAG,"Flag tail and scan"]],
 },
 &"EasternCottontail":{
  "x":"bound","swim":"surface","climb":false,"voice":"cottontail-thump","call":"Thump hind feet","call_time":PlayerGrazer.THUMP,
  "feed":"Nibble clover","feed_time":PlayerGrazer.RABBIT_FEED,
  "gestures":[["Wildlife_Listen",PlayerGrazer.LISTEN,"Listen and look around"]],
 },
 &"BankSquirrel":{
  "x":"bound","swim":"surface","climb":true,"voice":"gray-kuk","call":"Kuk and quaa","call_time":.53,
  "feed":"Gnaw an acorn","feed_time":1.35,
  "gestures":[["Wildlife_TailFlick",.94,"Flag tail"],["Wildlife_Lookout",1.16,"Stand watch"]],
 },
 &"Chipmunk":{
  "x":"bound","swim":"surface","climb":true,"voice":"chip-chip","call":"Chirp","call_time":PlayerRodent.CALL_DURATION,
  "feed":"Stow a seed","feed_time":PlayerRodent.Rodent.ChipmunkPouch.FEED_TIME,
  "gestures":[["Wildlife_Lookout",1.16,"Peek around"],["Wildlife_TailFlick",.94,"Twitch tail"]],
 },
 &"Opossum":{
  "x":"bound","swim":"surface","climb":true,"voice":"opossum_hiss.tres",
  "feed":"Sniff / eat berries","feed_time":OPOSSUM_FEED_TIME,"call":"Hiss","call_time":OPOSSUM_CALL_DURATION,
  "gestures":[["Wildlife_Play",OPOSSUM_FEINT_TIME,"Curl and play dead"],
   ["Wildlife_Groom",OPOSSUM_GROOM_TIME,"Groom face"],
   ["Wildlife_Bedding",OpossumBedding.DURATION,"Gather leaf bedding"]],
 },
 &"PaintedTurtle":{
  "x":"shell","swim":"dive","climb":false,"voice":"turtle-hiss",
  "feed":"Eat duckweed or submerged pondweed","feed_time":TURTLE_FEED_TIME,"call":"Hiss and retract","call_time":1.60,
  "gestures":[["Wildlife_Play",TURTLE_BASK_TIME,"Bask on land or rest on the pond bed"]],
 },
 &"Chickadee":{
  "x":"flight","swim":"none","climb":false,"voice":"chickadee",
  "feed":"Peck for seeds","call":"Chickadee call",
  "gestures":[["Wildlife_HeadTilt",.72,"Cock head"]],
 },
 &"Duck":{
  "x":"flight","swim":"dabble","climb":false,"voice":"mallard-duck",
  "feed":"Nibble pondweed","call":"Quack",
  "gestures":[[MallardPreening.ACTION,MallardPreening.DURATION,"Preen shoulder feathers"],
   ["Wildlife_FeatherShake",.95,"Shake out feathers"]],
 },
 &"Goose":{
  "x":"flight","swim":"dabble","climb":false,"voice":"canada-goose",
  "feed":"Graze on grass","call":"Honk",
  "gestures":[[GooseWarning.ACTION,GooseWarning.TIME,"Warn with a hiss"],
   ["Wildlife_WingStretch",1.10,"Stretch wings"]],
 },
 &"BeltedKingfisher":{
  "x":"flight","swim":"none","climb":false,"voice":KingfisherMotion.SOURCE,
  "call":"Rattle","feed":"Handle a fish","feed_time":KingfisherMotion.FISH_TIME,
  "gestures":[["Wildlife_Scan",KingfisherMotion.SCAN_TIME,"Scan the water"]],"diet":&"",
 },
 Checkerspot.ID:{
  "x":"flight","swim":"none","climb":false,"voice":Checkerspot.SOURCE,
  "call":"Flutter","call_time":Checkerspot.FLICK_TIME,"feed":"Sip nectar","feed_time":Checkerspot.FEED_TIME,
  "gestures":[["Wildlife_Bask",Checkerspot.BASK_TIME,"Bask with spread wings"]],"diet":&"Nectar","reach":.068,
 },
 Lake.CRAYFISH_ID:{
  "x":"burst","primary":"Tail flip / raise claws in the shallows","swim":"bottom","climb":false,
  "voice":Lake.CRAYFISH_CLAWS,"call":"Click pincers","call_time":.42,
  "feed":"Pick at larvae","feed_time":Lake.CRAYFISH_FEED_TIME,"diet":&"Aquatic","reach":.23,
  "gestures":[["Wildlife_Probe",Lake.CRAYFISH_SCAN_TIME,"Sweep antennae"]],
 },
 Pillbug.ID:{
  "x":"brace","primary":"Curl up","swim":"none","climb":false,"voice":Pillbug.SOURCE,
  "call":"Rustle litter","call_time":Pillbug.CALL_TIME,"feed":"Chew soft leaves","feed_time":Pillbug.FEED_TIME,
  "diet":&"Litter","reach":.080,"gestures":[["Wildlife_Probe",Pillbug.SCAN_TIME,"Sweep antennae"]],
 },
 Strider.ID:{
  "x":"burst","primary":"Escape skip","swim":"surface","climb":false,"voice":Strider.SOURCE,
  "call":"Tap the surface","call_time":Strider.TAP_TIME,"feed":"Grasp aquatic prey","feed_time":Strider.FEED_TIME,
  "diet":&"Aquatic","reach":.087,"gestures":[["Wildlife_Probe",Strider.PROBE_TIME,"Sense the surface"]],
 },
 Jewelwing.ID:{
  "x":"flight","swim":"none","climb":false,"voice":Jewelwing.SOURCE,
  "call":"Flutter","call_time":Jewelwing.FLICK_TIME,"feed":"Catch an insect","feed_time":Jewelwing.FEED_TIME,
  "gestures":[["Wildlife_Display",Jewelwing.DISPLAY_TIME,"Spread wings"]],"diet":&"",
 },
 Bumblebee.EASTERN:BUMBLEBEE_ACTIONS,
 Bumblebee.TRICOLORED:BUMBLEBEE_ACTIONS,
 &"Dragonfly":{
  "x":"flight","swim":"none","climb":false,"voice":DarnerMotion.SOURCE,
  "call":"Wing whir","feed":"Scoop a fly","feed_time":DarnerMotion.FEED_TIME,
  "gestures":[["Wildlife_Scan",.96,"Scan for insects"]],"diet":&"",
 },
 &"GoldenRetriever":{
  "x":"bound","swim":"surface","climb":false,"voice":"retriever_bark.tres",
  "feed":"Sniff for dog biscuits","call":"Bark","call_time":Retriever.CALL_DURATION,
  "gestures":[["Wildlife_Play",Retriever.PLAY_DURATION,"Play bow"],
   ["Wildlife_Sit",Retriever.SIT_DURATION,"Sit"],
   ["Wildlife_Down",Retriever.DOWN_DURATION,"Lie down"],
   ["Wildlife_Scratch",Retriever.SCRATCH_DURATION,"Scratch ruff"]],
 },
}

const LOCAL_VOICES := {
 "doe-snort":{
  "syllables":[[.06,.32,206.,380.,143.],[.39,.14,182.,148.,112.]],
  "harmonics":Vector4(.048,.044,.021,.01),"roughness":.91,"flutter":34.,
 },
 "gray-kuk":PlayerRodent.KUK,
 "chip-chip":PlayerRodent.Rodent.CHIRP,
 "chickadee":{
  "syllables":[[.0,.061,3250.0,4230.0,3120.0],[.086,.064,3500.0,4000.0,3000.0],
   [.175,.105,2360.0,2670.0,2060.0],[.302,.106,2200.0,2440.0,1950.0]],
  "harmonics":Vector4(.59,.12,.05,.01),"roughness":.29,"flutter":42.0,
 },
 "turtle-hiss":{
  "syllables":[[.018,.29,180.0,210.0,120.0]],
  "harmonics":Vector4(.025,0,0,0),"roughness":.56,"bright_noise":true,
 },
}

static var voices: Dictionary[String,AudioStream] = {}

const SWIM_TUNING := {
 Lake.CRAYFISH_ID:{"speed":.55,"accel":7.0,"drag":7.4,"bed_walk":true,"entry_depth":.087,"exit_depth":.056},
 Strider.ID:{"speed":1.05,"accel":5.4,"drag":2.05,"draft":.022,"waterline":-Strider.SURFACE_HEIGHT,
  "cycle":.31,"surface_only":true,"entry_depth":.014,"exit_depth":.007},
 &"WhiteTailedDeer":{"speed":.94,"accel":2.2,"drag":2.4,"draft":.11,"waterline":.94,"cycle":.53,"surface_only":true,
  "entry_depth":.32,"exit_depth":.27},
 &"EasternCottontail":{"speed":.57,"accel":1.9,"drag":3.3,"draft":.065,"waterline":.085,"cycle":.29,"surface_only":true,
  "entry_depth":.085,"exit_depth":.066},
 &"BankSquirrel":{"speed":.66,"accel":2.3,"drag":2.8,"draft":.068,"waterline":.069,"cycle":.28,"surface_only":true},
 &"Chipmunk":{"speed":.54,"accel":2.2,"drag":3.1,"draft":.059,"waterline":.044,"cycle":.19,"surface_only":true},
 &"Opossum":{"speed":.63,"accel":1.8,"drag":2.25,"draft":.12,"waterline":.191,"cycle":.34,"surface_only":true,
  "entry_depth":.079,"exit_depth":.057},
 &"Muskrat":{"speed":1.18,"accel":2.7,"drag":1.65,"draft":.088,"waterline":.034,"cycle":.47},
 &"Duck":{"speed":.96,"accel":2.6,"drag":1.75,"draft":.09,"waterline":.047,"cycle":.37,"tip":1.08,"reach":.12},
 &"Goose":{"speed":1.08,"accel":1.85,"drag":1.25,"draft":.11,"waterline":.061,"cycle":.49,"tip":.42,"reach":.91},
 &"PaintedTurtle":{"speed":.55,"accel":1.45,"drag":2.25,"draft":.085,"waterline":.078,"cycle":.34,
  "entry_depth":.092,"exit_depth":.075},
 &"GoldenRetriever":{"speed":1.01,"accel":2.5,"drag":1.9,"draft":.09,"waterline":.618,"cycle":.43,"surface_only":true},
}

const BUILTIN_ROSTER := [
 {"id":&"BankSquirrel","group":"Mammal","scale":.93,"speed":1.65,"climbs":true},
 {"id":&"Muskrat","group":"Mammal","scale":.76,"speed":1.12},
 {"id":&"Opossum","group":"Mammal","scale":.71,"speed":1.21,"climbs":true},
 {"id":&"Chipmunk","group":"Mammal","scale":1.15,"speed":1.52,"climbs":true},
 {"id":&"WhiteTailedDeer","group":"Mammal","scale":.48,"speed":1.85},
 {"id":&"EasternCottontail","group":"Mammal","scale":.86,"speed":1.57},
 {"id":&"PaintedTurtle","group":"Reptile","scale":1.18,"speed":.57},
 {"id":&"BlackRatSnake","group":"Reptile","scale":.49,"speed":1.03,"climbs":true},
 {"id":&"SpottedSalamander","group":"Amphibian","scale":1.31,"speed":.75},
 {"id":&"GreenFrog","group":"Amphibian","scale":2.16,"speed":.98,"climbs":true},
 {"id":&"Chickadee","group":"Bird","scale":1.34,"speed":1.00},
 {"id":&"Duck","group":"Bird","scale":.76,"speed":1.04},
 {"id":&"Goose","group":"Bird","scale":.64,"speed":1.26},
 {"id":&"GreatBlueHeron","group":"Bird","scale":.49,"speed":.87},
 {"id":&"Woodpecker","group":"Bird","scale":1.40,"speed":.88,"climbs":true},
 {"id":&"BeltedKingfisher","group":"Bird","scale":1.03,"speed":1.05},
 {"id":&"GoldenRetriever","group":"Mammal","scale":.66,"speed":1.72},
]

static var ROSTER: Array = BUILTIN_ROSTER+Catalog.entries()+[
 {"id":DarnerMotion.ID,"group":"Invertebrate","scale":.41,"speed":.70},
 {"id":Bumblebee.EASTERN,"group":"Invertebrate","scale":6.4,"speed":.48,"flight":BUMBLEBEE_FLIGHT},
 {"id":Bumblebee.TRICOLORED,"group":"Invertebrate","scale":6.1,"speed":.45,"flight":BUMBLEBEE_FLIGHT},
 {"id":Strider.ID,"group":"Invertebrate","scale":2.2,"speed":.47},
 {"id":Jewelwing.ID,"group":"Invertebrate","scale":2.54,"speed":.48,
  "flight":{"cruise":1.82,"accel":5.5,"climb":1.34,"sink":.13,"launch":.19,"beat":Jewelwing.CADENCE,"coast_drag":2.6}},
 {"id":Pillbug.ID,"group":"Invertebrate","scale":2.3,"speed":.43},
 {"id":Checkerspot.ID,"group":"Invertebrate","source":Checkerspot.DONOR,"scale":1.48,"speed":.47,
  "flight":{"cruise":1.45,"accel":4.8,"climb":1.18,"sink":.12,"launch":.22,"beat":Checkerspot.CADENCE}},
 {"id":Lake.CRAYFISH_ID,"group":"Invertebrate","scale":.91,"speed":.86},
]
var imported: PlayerModel
var profile: Dictionary
var controls: Dictionary
var gesture_index := 0
var swim_tuning: Dictionary
var grazer: PlayerGrazer
var rodent: PlayerRodent
var rig: Dictionary
var animal: Node3D
var feet: Array = []
var wings: Array = []
var pivots := {}
var resting_y := 0.0
var eye := Vector3.ZERO
var phase := 0.0
var beat := 0.0
var flight_seconds := 0.0
var flight_cadence := 0.0
var paddle_effort := 0.0
var muskrat_swim_blend := 0.0
var last_animal_heading := NAN
var turtle_turn_cycle := 0.0
var turtle_bask := 0.0
var turtle_bask_age := 0.0
var turtle_bask_step_time := 0.0
var turtle_breath_armed := false
var turtle_breath_remaining := 0.0
var turtle_breath_lift := 0.0
var turtle_nose_clearance := 0.0
var turtle_surface_touch := Vector3.INF
var turtle_dive_touch := Vector3.INF
var turtle_steer := 0.0
var turtle_reverse_cycle := 0.0
var turtle_reverse_swim := 0.0
var turtle_meal := Vector3.INF
var turtle_swallow := false
var turtle_browsing := false
var turtle_crop_voice: AudioStreamPlayer3D
var turtle_was_shallow := false
var turtle_bank_time := 0.0
var turtle_bank_pose: Array[Transform3D] = []
var turtle_fore_joints: Array[Node3D] = []
var turtle_hind_joints: Array[Node3D] = []
var turtle_body_joints: Array[Node3D] = []
var turtle_step_voices: Array[AudioStreamPlayer3D] = []
var turtle_touchdowns := 0
var turtle_bed_rest := 0.0
var plastron_y := 0.0
var lily_dip := 0.0
var opossum_meal := Vector3.INF
var opossum_chewing := false
var opossum_roll := 0.0
var opossum_ear_pose: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var opossum_drop_anchors := PackedVector3Array()
var opossum_drop_voice: AudioStreamPlayer3D
var opossum_grip_voices: Array[AudioStreamPlayer3D] = []
var opossum_step_voices: Array[AudioStreamPlayer3D] = []
var opossum_paddle_voice: AudioStreamPlayer3D
var opossum_bedding: OpossumBedding
var opossum_touchdowns := 0
var opossum_recover := 0.0
var opossum_groom := 0.0
var opossum_groom_time := 0.0
var opossum_groom_voice: AudioStreamPlayer3D
var opossum_sniff := 0.0
var opossum_sniff_time := 0.0
var opossum_sniff_voice: AudioStreamPlayer3D
var opossum_front_float := 0.0
var opossum_rear_float := 0.0
var opossum_stroke := 0.0
var opossum_last_stroke := 0.0
var ground_stride: GroundStride
var swim_view := false
var surface_offset := 0.0
var quiet_time := 0.0
var idle_look := Vector3.ZERO
var ground_mount: Node3D
var sampled_origin := Vector3.INF
var sampled_heading := Vector3.ZERO
var sampled_size := 0.
var ground_up := Vector3.UP
var ground_y := 0.

static func display_name(index: int) -> String:
 if ROSTER[index].has("title"):return ROSTER[index].title
 return Guide.ANIMAL_NAMES[ROSTER[index].id]

static func actions(entry: Dictionary) -> Dictionary:
 return entry.get("controls",CONTROLS.get(entry.id,{}))

static func is_playable(index: int) -> bool:
 var species: Dictionary = ROSTER[index]
 if species.id in [&"BankSquirrel",&"Chipmunk"]:
  var model := PlayerRodent.Rodent.CHIPMUNK if species.id==&"Chipmunk" else PlayerRodent.Rodent.SQUIRREL
  if not ResourceLoader.exists(model,"PackedScene"):return false
 if species.has("source") and not Catalog.available(species.source):return false
 var spec: Dictionary = actions(species)
 if spec.is_empty() or float(species.get("speed",0.0))<=0.0:return false
 var swim: Dictionary = species.get("aquatic",SWIM_TUNING.get(species.id,{}))
 var swim_mode := "none"
 if not swim.is_empty():
  if swim.get("bed_walk",false):swim_mode = "bottom"
  elif swim.has("tip"):swim_mode = "dabble"
  else:swim_mode = "surface" if swim.get("surface_only",false) else "dive"
 if spec.get("swim")!=swim_mode or spec.get("climb")!=species.get("climbs",false):return false
 var flier := species.has("flight") or BirdFlight.TUNING.has(species.id)
 if spec.get("x") not in ["flight","bound","shell","burst","brace"] or (spec.x=="flight")!=flier:return false
 var diet: StringName = spec.get("diet",species.id)
 if diet!=&"" and (not Forage.REACH.has(diet) or not Forage.FOOD.has(diet)):return false
 if str(spec.get("feed","")).is_empty() or str(spec.get("call","")).is_empty():return false
 var gestures: Array = spec.get("gestures",[])
 if gestures.is_empty():return false
 for gesture in gestures:
  if gesture.size()!=3 or not str(gesture[0]).begins_with("Wildlife_") or float(gesture[1])<=0.0 or str(gesture[2]).is_empty():
   return false
 var voice := call_stream(str(spec.get("voice","")))
 return voice!=null and voice.get_length()>0.0

static func call_stream(source: String) -> AudioStream:
 if voices.has(source):return voices[source]
 if source in [DarnerMotion.SOURCE,Bumblebee.SOURCE,Strider.SOURCE,Jewelwing.SOURCE,Pillbug.SOURCE,Checkerspot.SOURCE,Lake.CRAYFISH_CLAWS]:
  voices[source] = Catalog.voice(source)
  return voices[source]
 if source==KingfisherMotion.SOURCE:
  voices[source] = KingfisherMotion.voice()
  return voices[source]
 var spec: Dictionary = LOCAL_VOICES.get(source,BirdCalls.CALLS.get(source,{}))
 if source=="cottontail-thump":
  voices[source] = PlayerGrazer.thumps()
 elif Catalog.Profiles.PROFILES.has(source):
  voices[source] = Catalog.voice(source)
 elif not spec.is_empty():
  voices[source] = BirdCalls.synthesize(spec,hash(source))
 else:
  var path := "res://assets/audio/"+source
  if not ResourceLoader.exists(path,"AudioStream"):return null
  voices[source] = load(path) as AudioStream
 return voices[source]

static func controls_summary(index: int) -> String:
 var spec := actions(ROSTER[index])
 var gestures := PackedStringArray()
 for gesture in spec.gestures:gestures.append(gesture[2])
 var primary: String = {"bound":"Jump","shell":"Tuck on land / quick dive at surface","flight":"Take off / land","burst":"Tail burst","brace":"Brace"}[spec.x]
 return "X / Space   %s    ·    A / V   %s    ·    Y / F   %s    ·    B / G   %s" % [
  spec.get("primary",primary),spec.call,spec.feed," / ".join(gestures)]

func next_gesture() -> Array:
 var gestures: Array = controls.gestures
 var gesture: Array = gestures[gesture_index]
 gesture_index = (gesture_index+1)%gestures.size()
 return gesture

func configure(index: int) -> void:
 profile = ROSTER[index]
 var id: StringName = profile.id
 controls = actions(profile)
 swim_tuning = profile.get("aquatic",SWIM_TUNING.get(id,{}))
 flight_cadence = float(BirdFlight.TUNING.get(id,{}).get("beat",0.0))
 var builder
 match id:
  &"BankSquirrel", &"Chipmunk":
   rodent = PlayerRodent.new()
   rig = rodent.mount(id==&"Chipmunk")
  Checkerspot.ID:
   var root := Node3D.new()
   root.name = "PlayableCheckerspot"
   var wing := Checkerspot.new()
   wing.mount(root,hash(id))
   rig = {"node":root,"checkerspot":wing}
  Lake.CRAYFISH_ID:
   builder = Lake.new()
   rig = builder.crayfish_model()
  Pillbug.ID:
   var isopod := Pillbug.new()
   isopod.build()
   rig = {"node":isopod,"head":isopod.head}
  Jewelwing.ID:
   builder = Jewelwings.new()
   rig = builder.playable_model()
  Strider.ID:
   var skater := Strider.new()
   skater.build()
   rig = {"node":skater,"head":skater.head}
  Bumblebee.EASTERN, Bumblebee.TRICOLORED:
   var bee := Bumblebee.new()
   bee.build(id==Bumblebee.TRICOLORED,0)
   rig = {"node":bee,"head":bee.head,"wings":bee.wings}
  &"Chickadee", &"PaintedTurtle", &"Dragonfly":
   builder = Pond.new()
   rig = builder.playable_model(id)
  &"Duck", &"Goose":
   builder = Lake.new()
   rig = builder.bird_model(id==&"Goose")
   # Retain the joint landmarks for controls, paddling and reach checks.
   # Only spread the flight feathers when the folded model needs them.
   rig.original_bounds = _mesh_bounds(rig.node,Transform3D.IDENTITY)
   builder._mount_woodland_waterfowl(rig,id==&"Goose")
   if id==&"Duck":
    Lake._bind_mallard_preening(rig)
   else:
    Lake._bind_goose_warning(rig)
  &"Opossum", &"BlackRatSnake", &"Woodpecker":
   builder = Land.new()
   match id:
    &"Opossum": rig = builder.opossum_model()
    &"BlackRatSnake": rig = builder.snake_model()
    &"Woodpecker": rig = builder.woodpecker_model()
  &"WhiteTailedDeer", &"EasternCottontail", &"BeltedKingfisher":
   builder = Edge.new()
   match id:
    &"WhiteTailedDeer": rig = builder.deer_model()
    &"EasternCottontail": rig = builder.rabbit_model()
    &"BeltedKingfisher": rig = builder.kingfisher_model()
  &"GreatBlueHeron", &"Muskrat", &"SpottedSalamander":
   builder = Visitors.new()
   match id:
    &"GreatBlueHeron": rig = builder.heron_model()
    &"Muskrat": rig = builder.muskrat_model(0,true)
    &"SpottedSalamander": rig = builder.salamander_model()
  &"GreenFrog":
   builder = FrogLife.new()
   rig = builder.frog_model()
   rig.node = rig.frog
   rig.head = rig.face
   rig.tail.hide()
   rig.body.scale = Vector3(1.19,.94,1.08)
  &"GoldenRetriever":
   var dog := Retriever.new()
   dog.build_model()
   rig = {"node":dog,"head":dog.head,"tail":dog.tail}
  _:
   imported = PlayerModel.new()
   rig = imported.mount(profile,maxf(.45,call_stream(controls.voice).get_length()))
 animal = rig.node
 if builder:
  builder.remove_child(animal)
  builder.free()
 if id in [&"WhiteTailedDeer",&"EasternCottontail"]:
  grazer = PlayerGrazer.new(rig)
 if imported or grazer or rodent or id in [&"GoldenRetriever",&"PaintedTurtle",&"Opossum",Lake.CRAYFISH_ID]:
  ground_mount = Node3D.new()
  ground_mount.name = "GroundSupport"
  add_child(ground_mount)
  ground_mount.add_child(animal)
  # The ambient wildlife skips shadow passes. Let the playable body cast
  # a shadow under the feet and shell, leaving the small details alone.
  for visual in animal.find_children("*","MeshInstance3D",true,false):
   if visual.name in [&"SkinnedOpossum",&"SkinnedPaintedTurtle",&"CarapaceAndPlastron"]:
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 else:
  add_child(animal)
 var bounds: AABB = imported.bounds if imported else _mesh_bounds(animal,Transform3D.IDENTITY)
 if rig.has("original_bounds"):bounds = rig.original_bounds
 var kingfisher: KingfisherMotion = rig.get("kingfisher")
 if kingfisher and kingfisher.model:
  var fitted := kingfisher.model.transform*kingfisher.model.mesh.get_aabb()
  var foot := (kingfisher.model.transform*Vector3(0.,KingfisherMotion.CLAW_Y,0.)).y
  bounds = AABB(Vector3(fitted.position.x,foot,fitted.position.z),Vector3(fitted.size.x,fitted.end.y-foot,fitted.size.z))
 animal.scale *= float(profile.scale)
 resting_y = 0. if rodent else -bounds.position.y*animal.scale.y
 if id==Checkerspot.ID:resting_y = -float(rig.checkerspot.rest_foot)*animal.scale.y
 if id==&"PaintedTurtle":
  # Only the shell bears weight when the legs leave the ground. The
  # imported shell shares a mesh with the feet, so use its midline landmark.
  var shell := animal.get_node_or_null("CarapaceAndPlastron") as MeshInstance3D
  plastron_y = -(shell.get_aabb().position.y if shell else .00592)*animal.scale.y
 animal.position.y = resting_y
 # The authored NPCs face local -Z, while the pilot faces local +Z.
 animal.rotation.y = PI
 eye = Vector3(0,.145,-.154) if id==Lake.CRAYFISH_ID else Vector3(0,lerpf(bounds.position.y,bounds.end.y,.74),bounds.position.z-.007)
 _prepare_legs()
 if id in [&"Opossum",&"PaintedTurtle"]:
  ground_stride = GroundStride.new()
  var palms: Array = rig.paws if id==&"Opossum" else animal.get_meta("paddles")
  ground_stride.fit(animal,feet,palms,id==&"PaintedTurtle")
  if id==&"Opossum":
   Land.ImportedOpossum.fit_spine(rig)
   for ear: Node3D in rig.ears:_remember(ear)
   opossum_bedding = OpossumBedding.new(animal,rig)
   opossum_drop_voice = AudioStreamPlayer3D.new()
   opossum_drop_voice.name = "FlankContact"
   opossum_drop_voice.stream = OPOSSUM_FLANK_SOUND
   opossum_drop_voice.top_level = true
   opossum_drop_voice.volume_db = -16.
   opossum_drop_voice.max_distance = 5.
   opossum_drop_voice.unit_size = .9
   animal.add_child(opossum_drop_voice)
   opossum_groom_voice = AudioStreamPlayer3D.new()
   opossum_groom_voice.name = "GroomingBrush"
   opossum_groom_voice.stream = OPOSSUM_GROOM_SOUND
   opossum_groom_voice.top_level = true
   opossum_groom_voice.volume_db = -18.
   opossum_groom_voice.max_distance = 3.5
   opossum_groom_voice.unit_size = .70
   animal.add_child(opossum_groom_voice)
   opossum_sniff_voice = AudioStreamPlayer3D.new()
   opossum_sniff_voice.name = "GroundSniff"
   opossum_sniff_voice.stream = OPOSSUM_SNIFF_SOUND
   opossum_sniff_voice.top_level = true
   opossum_sniff_voice.volume_db = -12.
   opossum_sniff_voice.max_distance = 3.5
   opossum_sniff_voice.unit_size = .70
   animal.add_child(opossum_sniff_voice)
   opossum_paddle_voice = AudioStreamPlayer3D.new()
   opossum_paddle_voice.name = "SwimmingPaw"
   opossum_paddle_voice.stream = OPOSSUM_PADDLE_SOUND
   opossum_paddle_voice.top_level = true
   opossum_paddle_voice.max_distance = 3.5
   opossum_paddle_voice.unit_size = .75
   animal.add_child(opossum_paddle_voice)
   for palm: Node3D in palms:
    var grip_voice := AudioStreamPlayer3D.new()
    grip_voice.name = "BarkGrip"
    grip_voice.stream = OPOSSUM_BARK_STEP
    grip_voice.top_level = true
    grip_voice.max_distance = 5.
    grip_voice.unit_size = .90
    palm.add_child(grip_voice)
    opossum_grip_voices.append(grip_voice)
    var step := AudioStreamPlayer3D.new()
    step.name = "GroundFootfall"
    step.stream = OPOSSUM_GROUND_STEP
    step.top_level = true
    step.max_distance = 5.
    step.unit_size = .85
    palm.add_child(step)
    opossum_step_voices.append(step)
  if id==&"PaintedTurtle":
   turtle_crop_voice = AudioStreamPlayer3D.new()
   turtle_crop_voice.name = "PondweedBite"
   turtle_crop_voice.stream = TURTLE_CROP_SOUND
   turtle_crop_voice.top_level = true
   turtle_crop_voice.max_distance = 3.
   turtle_crop_voice.unit_size = .80
   turtle_crop_voice.volume_db = -11.
   animal.add_child(turtle_crop_voice)
   if not turtle_claw_tap:turtle_claw_tap = PlayerGrazer._footfall(false)
   for leg in ground_stride.legs:
    var joints := turtle_hind_joints if leg.hind else turtle_fore_joints
    joints.append_array([leg.socket,leg.hinge,leg.palm])
    joints.append_array(leg.palm.get_meta("web_joints",[]))
    var step := AudioStreamPlayer3D.new()
    step.name = "TurtleFootfall"
    step.top_level = true
    step.max_distance = 4.
    step.unit_size = .70
    leg.palm.add_child(step)
    turtle_step_voices.append(step)
   turtle_body_joints.append(animal)
   for joint in ["head","skull","jaw","tail"]:
    turtle_body_joints.append(animal.get_meta(joint))
 for part in rig.get("wings",[]):
  var wing: Node3D = part.shoulder if part is Dictionary else part
  if part is Dictionary:wing.hide()
  elif id==&"Chickadee":
   wing.rotation.y = -signf(wing.position.x)*1.37
   wing.rotation.z = -signf(wing.position.x)*.27
  wings.append(wing)
  _remember(wing)
 for key in ["head","tail","neck","body","jaw"]:
  var node = rig.get(key)
  if node is Node3D:_remember(node)
 if id==&"BlackRatSnake":_snake(0.0,0.0,false)
 if rig.has("model") and not imported:
  var mesh: MeshInstance3D = rig.model
  var bottom := (mesh.transform*mesh.mesh.get_aabb()).position.y
  resting_y = -bottom*animal.scale.y
  animal.position.y = resting_y

func _mesh_bounds(node: Node3D, pose: Transform3D) -> AABB:
 var bounds: AABB = pose*node.get_aabb() if node is MeshInstance3D else AABB()
 for child in node.get_children():
  if child is Node3D and child.visible:
   var piece := _mesh_bounds(child,pose*child.transform)
   if piece.has_volume():bounds = bounds.merge(piece) if bounds.has_volume() else piece
 return bounds

func _remember(node: Node3D) -> void:
 pivots[node] = {"position":node.position,"rotation":node.rotation,"scale":node.scale}

func _prepare_legs() -> void:
 feet = rig.get("feet",rig.get("legs",[])).duplicate()
 feet.append_array(rig.get("front",[]))
 feet.append_array(rig.get("hind",[]))
 for legs in [rig.get("front_legs",[]),rig.get("back_legs",[])]:
  for leg in legs:feet.append(leg.hip)
 for entry in feet:
  if entry is Node3D:
   _remember(entry)
  else:
   var foot: Node3D = entry.get("sole",entry.get("hoof"))
   _remember(foot)

# Fit a support plane across the feet. Keep the collision capsule upright
# and allow the animal to bank without tilting the controls or other players.
func _follow_ground(delta: float, grounded: bool, probe: Callable, buoyancy: float, ease_in := false) -> void:
 if not grounded or not probe.is_valid():
  _clear_ground()
  return
 var frame := global_basis.orthonormalized()
 var origin := global_position
 var size := global_basis.x.length()
 var first := not sampled_origin.is_finite()
 if first or origin.distance_squared_to(sampled_origin)>.0001*size*size or frame.z.dot(sampled_heading)<.997 or not is_equal_approx(size,sampled_size):
  sampled_origin = origin
  sampled_heading = frame.z
  sampled_size = size
  var hit: Dictionary = probe.call(origin,size)
  if hit.is_empty():
   _clear_ground()
   return
  # Sample the contact patch of this species, ignoring the far face of a step.
  var span := Vector2(.043,.08) if rodent else Vector2(.076,.181) if animal is Retriever else Vector2(.067,.095) if profile.id==&"Opossum" else Vector2(.122,.132)
  if grazer:span = Vector2(.063,.17) if grazer.deer else Vector2(.047,.091)
  var across := _grade(probe,hit,frame.x,span.x,size)
  var along := _grade(probe,hit,frame.z,span.y,size)
  var grade := Vector2(across,along).limit_length(.58)
  ground_up = Vector3(-grade.x,1.,-grade.y).normalized()
  ground_y = clampf((hit.position.y-origin.y)/size,-.044,.029)
 var blend := 1. if first and not ease_in else 1.-exp(-delta*22.)
 var up := ground_up.slerp(Vector3.UP,buoyancy)
 ground_mount.quaternion = ground_mount.quaternion.slerp(Quaternion(Vector3.UP,up),blend)
 ground_mount.position.y = lerpf(ground_mount.position.y,ground_y*(1.-buoyancy),blend)

static func _grade(probe: Callable, center: Dictionary, axis: Vector3, reach: float, size: float) -> float:
 var normal: Vector3 = center.normal
 var slope := -normal.dot(axis)/maxf(normal.y,.65)
 var run := reach*size
 var total := 0.
 var count := 0
 for side: float in [-1.,1.]:
  var end: Dictionary = probe.call(center.position+axis*run*side,size)
  if end.is_empty():continue
  var rise: float = end.position.y-center.position.y
  if absf(rise-run*side*slope)>.038*size:continue
  total += rise*side/run
  count += 1
 return total/count if count else slope

func _clear_ground() -> void:
 if not sampled_origin.is_finite():return
 sampled_origin = Vector3.INF
 ground_mount.transform = Transform3D.IDENTITY

func release_footholds() -> void:
 _clear_ground()
 if animal is Retriever:animal.release_footholds()
 if grazer:
  grazer.release()
  ground_mount.transform = Transform3D.IDENTITY
 if ground_stride:ground_stride.release()
 quiet_time = 0.0
 idle_look = Vector3.ZERO
 last_animal_heading = NAN
 opossum_meal = Vector3.INF
 opossum_chewing = false
 opossum_roll = 0.0
 opossum_drop_anchors.clear()
 if opossum_drop_voice:opossum_drop_voice.stop()
 for voice in opossum_grip_voices:voice.stop()
 for voice in opossum_step_voices:voice.stop()
 if opossum_paddle_voice:opossum_paddle_voice.stop()
 if opossum_bedding:opossum_bedding.reset()
 opossum_touchdowns = 0
 opossum_recover = 0.0
 opossum_groom = 0.
 opossum_groom_time = 0.
 if opossum_groom_voice:opossum_groom_voice.stop()
 opossum_sniff = 0.
 opossum_sniff_time = 0.
 if opossum_sniff_voice:opossum_sniff_voice.stop()
 opossum_front_float = 0.0
 opossum_rear_float = 0.0
 opossum_stroke = 0.0
 opossum_last_stroke = 0.0
 if profile.id==&"Opossum":
  paddle_effort = 0.
  ground_mount.transform = Transform3D.IDENTITY
  rig.tongue.hide()
  opossum_ear_pose.fill(Vector3.ZERO)
  for ear: Node3D in rig.ears:ear.rotation = pivots[ear].rotation
 turtle_turn_cycle = 0.
 turtle_bask = 0.
 turtle_bask_age = 0.
 turtle_bask_step_time = 0.
 turtle_bed_rest = 0.
 turtle_breath_armed = false
 turtle_breath_remaining = 0.
 turtle_breath_lift = 0.
 turtle_nose_clearance = 0.
 turtle_surface_touch = Vector3.INF
 turtle_dive_touch = Vector3.INF
 turtle_steer = 0.
 turtle_reverse_cycle = 0.
 turtle_reverse_swim = 0.
 turtle_meal = Vector3.INF
 turtle_swallow = false
 turtle_browsing = false
 if turtle_crop_voice:turtle_crop_voice.stop()
 turtle_was_shallow = false
 turtle_touchdowns = 0
 for step in turtle_step_voices:step.stop()
 turtle_bank_pose.clear()
 if profile.id==&"PaintedTurtle":ground_mount.transform = Transform3D.IDENTITY
 lily_dip = 0.
 swim_view = false
 surface_offset = 0.0

func camera_eye() -> Vector3:
 if grazer:
  var point: Vector3 = rig.head.to_global(Vector3(0,.025,-.11) if grazer.deer else Vector3(0,.012,-.043))
  if swim_view:point.y = maxf(point.y,global_position.y+(float(swim_tuning.draft)+surface_offset+.033)*global_basis.y.length())
  return point
 if imported:
  if imported.fish:
   return imported.visual.to_global(imported.fish.fit.eye)
  var point := animal.to_global(eye)
  var height := .05
  if swim_view and swim_tuning.get("surface_only",false):height += float(swim_tuning.draft)+surface_offset
  point.y = maxf(point.y,global_position.y+height*global_basis.y.length())
  return point
 if rodent:
  return rodent.rig.head.to_global(Vector3(0,.01,-.028 if rodent.rig.chip else -.047))
 if swim_view:
  # Keep the near plane clear at the surface. This is relative to the
  # collision body, so diving still carries the view underwater.
  var point := animal.position+animal.basis*eye
  point.y = maxf(point.y,float(swim_tuning.draft)+surface_offset+.033)
  return to_global(point)
 if profile.id==&"PaintedTurtle":
  var rest: Vector3 = animal.get_meta("neck_rest")
  var withdrawn: float = rig.head.position.z-rest.z
  if withdrawn>0.:
   var skull: Node3D = animal.get_meta("skull")
   var eyes := skull.to_global(Vector3(0,0,-.023))
   return animal.to_global(eye).lerp(eyes,smoothstep(0.,.060,withdrawn))
 return animal.to_global(eye)

func flight_capable() -> bool:
 return controls.get("x")=="flight" or BirdFlight.TUNING.has(profile.id)

func resting_speed() -> float:
 return float(profile.speed)

func surface_swimmer() -> bool:
 return swim_tuning.has("tip")

func alternating_paddles() -> bool:
 if imported and imported.beaver:return true
 return grazer!=null or rodent!=null or surface_swimmer() or (imported and (imported.mustelid!=null or imported.feline!=null)) or \
  profile.id in [&"Muskrat",&"PaintedTurtle",&"Opossum"] or animal is Retriever

func paddle_tips() -> PackedVector3Array:
 if animal is Strider:return animal.paddle_tips()
 if grazer:return grazer.paddle_tips()
 if animal is Retriever:
  return animal.fore_paw_tips()
 if rig.has("stroke"):
  return rig.stroke.tips()
 if imported and imported.waterfowl:
  return imported.waterfowl.tips()
 if imported and imported.beaver:
  return imported.beaver.paddle_tips()
 if imported and imported.mustelid:
  return PackedVector3Array([imported.mustelid.paw_at(0),imported.mustelid.paw_at(1)])
 if imported and imported.feline:
  return PackedVector3Array([imported.feline.paw_at(0),imported.feline.paw_at(1)])
 var tips := PackedVector3Array()
 if imported:
  for side: float in [-1.,1.]:
   tips.append(animal.to_global(Vector3(side*.12,.0,.26)*imported.span))
 elif rodent:
  for i in [0,2]:tips.append(feet[i].global_position)
 elif surface_swimmer():
  for foot: Node3D in feet:
   tips.append(foot.to_global(Vector3(signf(foot.position.x)*.03,-.093,.115)))
 elif profile.id==&"PaintedTurtle":
  return Pond.turtle_paddle_tips(animal)
 elif profile.id==&"Opossum":
  for index in [0,2]:
   var paw: Node3D = rig.paws[index]
   tips.append(paw.to_global(Vector3(0,-.008,-.024)))
 elif profile.id==&"Muskrat":
  for index in [1,3]:
   var leg: Node3D = feet[index]
   tips.append(leg.to_global(Vector3(signf(leg.position.x)*.044,-.085,-.064)))
 return tips

func animate(delta: float, movement: Vector3, mode: String, airborne: bool, action: String, remaining: float,
             flight_pose := Vector4.ZERO, swim_pose := Vector3.ZERO, floor_probe := Callable(),
             jump_sample := 0.0, climb_cycle := 0.0, surface_depth := NAN, swim_forward_intent := NAN) -> void:
 var moving := clampf(Vector2(movement.x,movement.z).length()/.52,0,1.35)
 var flying := mode=="FLY"
 var swimming := mode=="SWIM" or (mode=="WADE" and swim_tuning.is_empty() and not imported)
 var jumping := airborne and not swimming and not flying and mode!="CLIMB"
 var painted_turtle: bool = profile.id==&"PaintedTurtle"
 if painted_turtle and swim_view!=swimming:
  if swim_view or turtle_was_shallow:_capture_turtle_bank_pose()
  if not swimming:
   # Carry the last stroke into the shallows as the feet begin to plant.
   turtle_turn_cycle = fposmod(turtle_turn_cycle+swim_pose.x,1.)
 swim_view = swimming and (imported!=null or grazer!=null or rodent!=null or animal is Retriever or ground_stride!=null)
 # The buoyant collision body takes time to rise after entering the pond.
 # The non-divers lift their muzzles clear during this transient.
 surface_offset = 0.0
 if swim_view and swim_tuning.get("surface_only",false) and is_finite(surface_depth):
  surface_offset = clampf(surface_depth-float(swim_tuning.draft),0.0,.22)
 var retriever := animal as Retriever
 var opossum: bool = profile.id==&"Opossum"
 if retriever:retriever.update_water_support(delta,swimming)
 if opossum:
  opossum_front_float = move_toward(opossum_front_float,float(swimming),delta*5.7)
  opossum_rear_float = move_toward(opossum_rear_float,opossum_front_float,delta*3.55)
 var buoyancy := 0.
 if painted_turtle and is_finite(surface_depth):
  buoyancy = smoothstep(-.002,.078,surface_depth)
 if ground_mount:
  var crossing: bool = ground_stride and not ground_stride.transfer.is_empty()
  if (grazer or retriever or opossum or painted_turtle) and swimming:
   # Retire the bank's support angle as buoyancy takes the body level.
   sampled_origin = Vector3.INF
   var ease := 1.-exp(-delta*15.)
   ground_mount.quaternion = ground_mount.quaternion.slerp(Quaternion.IDENTITY,ease)
   ground_mount.position.y = lerpf(ground_mount.position.y,0.,ease)
  else:
   # Ease in the ground angle while the hindquarters still float.
   var rear_float := 0.
   if grazer:rear_float = grazer.hind_float
   elif retriever:rear_float = retriever.hind_float
   elif opossum:rear_float = opossum_rear_float
   buoyancy = maxf(buoyancy,smoothstep(0.,1.,rear_float))
   var near_bed: bool = mode in ["LAND","WADE"] or (swimming and profile.id==Lake.CRAYFISH_ID)
   _follow_ground(delta,near_bed and not airborne and not crossing,floor_probe,buoyancy,
    rear_float>0. or not turtle_bank_pose.is_empty())
 if imported:
  imported.animate(delta,movement,mode,jumping,jump_sample,climb_cycle,swim_pose,flight_pose,action,remaining,
   _waterline_height() if swimming else 0.,surface_depth,floor_probe)
  paddle_effort = imported.drive if swimming else 0.
  return
 if rig.has("checkerspot"):
  _pose_checkerspot_player(delta,moving,flying,action,remaining,flight_pose)
  return
 if profile.id==Lake.CRAYFISH_ID:
  _pose_playable_crayfish(delta,Vector2(movement.x,movement.z).length(),airborne,action,remaining)
  return
 if animal is Pillbug:
  var bug: Pillbug = animal
  var folding := _wildlife_action(remaining,Pillbug.CURL_TIME,.31) if action=="Wildlife_Brace" else 0.
  var feed := _wildlife_action(remaining,Pillbug.FEED_TIME) if action=="Wildlife_Feed" else 0.
  var scan := _wildlife_action(remaining,Pillbug.SCAN_TIME) if action=="Wildlife_Probe" else 0.
  var shuffle := _wildlife_action(remaining,Pillbug.CALL_TIME) if action=="Wildlife_Call" else 0.
  bug.sample(delta,minf(1.,moving),folding,feed,scan,shuffle,true)
  return
 if animal is Strider:
  var skater: Strider = animal
  var feed := _wildlife_action(remaining,Strider.FEED_TIME) if action=="Wildlife_Feed" else 0.
  if feed<=0. and action!="Wildlife_Feed":skater.fed = false
  var probe := _wildlife_action(remaining,Strider.PROBE_TIME) if action=="Wildlife_Probe" else 0.
  var tap := _wildlife_action(remaining,Strider.TAP_TIME) if action=="Wildlife_Call" and swimming else 0.
  var burst := clampf((Strider.BURST_TIME-remaining)/Strider.HOP_TIME,0.,1.) if action=="Wildlife_Burst" else 0.
  var jump := sin(PI*burst) if swimming else 0.
  var depth := surface_depth if is_finite(surface_depth) else float(swim_tuning.draft)
  animal.position.y = depth+animal.scale.y*Strider.SURFACE_HEIGHT+.041*jump if swimming else resting_y
  var turn := _animal_turn(global_basis.orthonormalized(),delta)
  var effort := minf(1.,swim_pose.y if swimming else moving)
  paddle_effort = effort*(1.-jump) if swimming else 0.
  var cycle := swim_pose.x if swimming else skater.phase+delta*effort*3.7
  skater.sample(delta,cycle,effort,turn,jump,swimming,feed,probe,tap,true)
  return
 if animal is Bumblebee:
  var bee: Bumblebee = animal
  var air := move_toward(bee.lift,float(flying),delta*7.0)
  var nectar := _wildlife_action(remaining,Bumblebee.FEED_TIME) if action=="Wildlife_Feed" and not flying else 0.
  var groom := _wildlife_action(remaining,Bumblebee.GROOM_TIME) if action=="Wildlife_Groom" and not flying else 0.
  var buzz := _wildlife_action(remaining,1.0) if action=="Wildlife_Call" else 0.
  if action!="Wildlife_Feed":bee.nectar_target = Vector3.INF
  bee.sample(delta,Vector4(air,flight_pose.z,flight_pose.x,flight_pose.w),nectar,groom,
   minf(1.,moving)*(1.-air),buzz,true)
  animal.position.y = resting_y+.0035*sin(bee.elapsed*18.)*air
  animal.rotation.x = flight_pose.y+.075*nectar
  animal.rotation.z = flight_pose.x*air
  return
 if rig.has("jewelwing"):
  _pose_jewelwing_player(delta,moving,flying,action,remaining,flight_pose)
  return
 if rig.has("darner"):
  _pose_darner_player(delta,moving,flying,action,remaining,flight_pose)
  return
 if rig.has("kingfisher"):
  _pose_kingfisher(delta,moving,flying,jumping,action,remaining,flight_pose)
  return
 if grazer:
  grazer.animate(delta,movement,swimming,jumping,jump_sample,swim_pose,action,remaining,floor_probe,
   _waterline_height() if swimming else 0.,mode=="LAND",surface_depth)
  paddle_effort = grazer.effort if swimming else 0.
  return
 if rodent:
  animal.position.y = _waterline_height() if swimming else resting_y
  rodent.animate(delta,movement,mode,jumping,jump_sample,climb_cycle,swim_pose,action,remaining,global_rotation.y)
  paddle_effort = rodent.effort if swimming else 0.
  return
 if retriever:
  var wading := smoothstep(.006,.145,surface_depth) if is_finite(surface_depth) else 0.
  var draft: float = swim_tuning.draft
  var water := clampf(surface_depth,draft-.04,draft+.22) if is_finite(surface_depth) else draft
  var swim_height := water-float(swim_tuning.waterline)*retriever.scale.y
  retriever.position.y = lerpf(resting_y-.067*wading,swim_height,retriever.float_weight())
  retriever.pose(delta,movement,swimming,jumping,action,remaining,swim_pose,floor_probe,jump_sample,mode=="LAND",wading)
  paddle_effort = retriever.paddling if swimming else 0.
  return
 if ground_stride:
  var quiet := mode=="LAND" and not airborne and remaining<=0 and movement.length_squared()<.001
  if mode=="CLIMB":quiet = ground_stride.bark_effort<.02 and ground_stride.transfer.is_empty()
  quiet_time = quiet_time+delta if quiet else 0.0
  var transferring: bool = opossum and (swimming or opossum_rear_float>0.)
  var bedding: bool = painted_turtle and turtle_bed_rest>0.
  if not transferring and not bedding and (swimming or (mode!="CLIMB" and (airborne or jump_sample>0.0))):ground_stride.release()
 if painted_turtle:
  turtle_touchdowns = 0
  turtle_was_shallow = not swimming and not airborne and is_finite(surface_depth) and surface_depth>-.047
  _pose_painted_turtle(delta,movement,mode,airborne,action,remaining,swim_pose,floor_probe,
   surface_depth,buoyancy,swim_forward_intent)
  if not turtle_bank_pose.is_empty():_blend_turtle_bank_pose(delta,swimming)
  if (swimming and turtle_bed_rest<.98) or turtle_was_shallow and surface_depth>0.:
   ground_stride.clear_turtle_paddles(animal,floor_probe)
  if action=="Wildlife_Feed" and remaining>0.:
   if turtle_meal.is_finite():_pose_turtle_meal(remaining)
  else:
   turtle_meal = Vector3.INF
   turtle_swallow = false
   turtle_browsing = false
  return
 if opossum:
  if action!="Wildlife_Feed" or remaining<=0.:
   opossum_meal = Vector3.INF
   opossum_chewing = false
  _pose_opossum(delta,movement,mode,jumping,action,remaining,swim_pose,climb_cycle,jump_sample,floor_probe,surface_depth)
  return
 var climbing := mode=="CLIMB"
 var activity := moving
 if swimming or climbing:activity = maxf(moving,clampf(absf(movement.y)*1.7,0,1))
 var gesture := _wildlife_action(remaining,.45) if action in ["Wildlife_Feed","Wildlife_Call","Wildlife_Play"] else 0.0
 var tilt := _wildlife_action(remaining,.72) if action=="Wildlife_HeadTilt" and not flying else 0.0
 var shake := _wildlife_action(remaining,.95) if action=="Wildlife_FeatherShake" and not flying else 0.0
 var stretch := _wildlife_action(remaining,1.10) if action=="Wildlife_WingStretch" and not flying else 0.0
 flight_seconds = flight_seconds+delta if flying else 0.0
 var cadence := flight_cadence*TAU*lerpf(.76,1.16,flight_pose.z) if flying else 4.1
 beat = fmod(beat+delta*cadence,TAU)
 var extension := 1.0
 if flying and profile.id==&"Woodpecker":
  # Several wingbeats lead into a brief bound with wings folded to the body.
  var cycle := fposmod(flight_seconds,.88)
  var folded := smoothstep(.39,.51,cycle)*(1.0-smoothstep(.74,.88,cycle))
  extension -= folded*.85*(1.0-flight_pose.w)*smoothstep(.52,1.05,movement.length())
 phase = fmod(phase+delta*activity*(11.0 if swimming else 16.0),TAU)
 if profile.id==&"BlackRatSnake":
  _snake(phase,activity,gesture>.05)
  return
 var stride := minf(activity,1.0)
 var bob := (.004+.015*stride)*stride*absf(sin(phase)) if not swimming else .006*sin(beat)
 animal.position.y = resting_y+(.008*cos(beat)*flight_pose.z if flying else bob)
 animal.rotation.x = flight_pose.y if flying else -.10*maxf(0,movement.y) if jumping else .0
 animal.rotation.z = flight_pose.x if flying else (.055 if swimming else .017)*sin(phase)*stride
 for index in feet.size():
  var part = feet[index]
  var angle := phase+float(index%2)*PI
  if feet.size()==4 and part is Node3D:
   var fore: bool = part.position.z<0.0
   var right: bool = part.position.x>0.0
   angle = phase+(PI if fore!=right else 0.0)
  var stroke := sin(angle)*stride
  if part is Node3D:
   var rest: Dictionary = pivots[part]
   var leg_pitch := lerpf(.88,-.20,flight_pose.w) if flying else stroke*(.81 if swimming else .48)-(.32 if jumping else .0)
   part.rotation = rest.rotation+Vector3(leg_pitch,0,.30*stroke*signf(part.position.x) if swimming else .0)
  else:_jointed_leg(part,angle,stride,flying,flight_pose.w)
 for index in wings.size():
  var wing: Node3D = wings[index]
  var rest: Dictionary = pivots[wing]
  var side := -1.0 if index==0 else 1.0
  var spread := flying or maxf(stretch,shake)>.04 or action=="Wildlife_Play" and gesture>.15
  var effort := flight_pose.z if flying else .7
  var stroke := sin(beat)*(.08+.80*effort)
  var flap := side*(.08+stroke+flight_pose.w*.16)
  if rig.wings[index] is Dictionary:
   wing.visible = spread
   wing.rotation = Vector3(.04,-side*.11*cos(beat)*effort,flap)
   rig.wings[index].wrist.rotation = Vector3(0,side*.20*cos(beat)*effort,side*(.12+.21*sin(beat-.55)*effort))
  else:
   var flight_yaw := 1.15 if profile.id in [&"Duck",&"Goose",&"Woodpecker"] else .0
   var flight_pitch: float = .10 if profile.id==&"Woodpecker" else rest.rotation.x
   var wide := Vector3(1.55,1,1.30) if flight_yaw>0.0 else Vector3.ONE
   wing.rotation = rest.rotation.lerp(Vector3(flight_pitch,side*flight_yaw,flap),extension) if spread else rest.rotation
   wing.scale = rest.scale*Vector3.ONE.lerp(wide,extension) if spread else rest.scale
  if stretch>0.0:
   wing.rotation = rest.rotation.lerp(Vector3(-.21,side*1.09,side*.66),stretch)
  elif shake>0.0:
   wing.rotation = rest.rotation+Vector3(0,side*.38*shake,side*(.35+.24*sin(remaining*TAU*9.0))*shake)
 var head = rig.get("head")
 if head:
  var rest: Dictionary = pivots[head]
  head.rotation = rest.rotation+Vector3(-.085*sin(phase)*stride+gesture*(.26 if action=="Wildlife_Feed" else -.28),
   .075*sin(beat)*(1.0-stride)+.18*gesture-.26*tilt,.39*tilt)
  if flying:head.rotation.x=rest.rotation.x-flight_pose.y*.66
 if profile.id==&"Chickadee" and not flying:
  # A peck pivots the breast around the ankles. Keep the toes planted.
  var peck := gesture if action=="Wildlife_Feed" else 0.
  animal.rotation.x -= .48*peck
  head.rotation.x -= 1.04*peck
  for foot: Node3D in feet:
   var compensate := Basis(Vector3.RIGHT,.48*peck)
   foot.position = compensate*Vector3(pivots[foot].position)
   foot.rotation.x += .48*peck
 if profile.id==&"GreatBlueHeron":
  var tuck := smoothstep(.05,.55,flight_seconds)*(1.0-flight_pose.w) if flying else 0.0
  _heron_neck(tuck)
 var tail = rig.get("tail")
 if tail and tail.visible:
  var rest: Dictionary = pivots[tail]
  tail.rotation = rest.rotation+Vector3(.06*sin(beat),sin(phase)*stride*.29+.26*gesture,0)
 if profile.id==&"Muskrat":
  _pose_muskrat(mode=="SWIM",movement,swim_pose,delta)
 elif not swim_tuning.is_empty():
  var feed := gesture if action=="Wildlife_Feed" and not flying else 0.0
  var call := gesture if action=="Wildlife_Call" else 0.0
  _pose_aquatic(mode=="SWIM",swim_pose,delta,feed,call,shake)
  if rig.has("model"):
   var reach := maxf(feed,swim_pose.z if mode=="SWIM" else 0.)
   Catalog.Models.pose(rig.model,.12*feed-.23*call,.09*sin(beat))
   var stroke: Catalog.Models.WaterfowlStroke = rig.stroke
   var forward := global_basis.z
   var land_step := Vector2(movement.x,movement.z).length()*delta/animal.scale.x
   if mode=="SWIM" or jumping or flying:land_step = 0.
   stroke.sample(delta,swim_pose.x,swim_pose.y,land_step,mode=="SWIM",float(flying),
    swim_pose.z if mode=="SWIM" else 0.,atan2(forward.x,forward.z))
   Catalog.Dabble.apply_reach(rig.model,rig.feed_fit,reach)
   for wing: Node3D in wings:wing.visible = flying or maxf(stretch,shake)>.04
  if rig.has("preening"):
   var preening: MallardPreening = rig.preening
   var calm := not flying and not jumping and moving<.66 and (mode!="SWIM" or swim_pose.z<.045)
   var age := MallardPreening.DURATION-remaining if calm and action==MallardPreening.ACTION and remaining>0. else INF
   preening.sample(delta,age,rig.neck,rig.head)
  if rig.has("warning"):
   var warning: GooseWarning = rig.warning
   var grounded := not flying and not jumping and (mode!="SWIM" or swim_pose.z<.045)
   var age := warning.player_age(action==GooseWarning.ACTION and remaining>0.,grounded,remaining)
   warning.sample(delta,age,0.,rig.neck,rig.head)
  if mode!="SWIM":animal.rotation.z += .065*sin(beat*9.0)*shake

func _pose_playable_crayfish(delta: float, speed: float, airborne: bool, action: String, remaining: float) -> void:
 var flipping := action=="Wildlife_Burst" and remaining>0.
 var age := Lake.CRAYFISH_FLIP_TIME-remaining if flipping else 0.
 var pose := Lake.crayfish_escape_pose(age)
 if flipping:
  if age>=Lake.CRAYFISH_STROKE_AT and not rig.get("tail_sounded",false):
   rig.tail_sounded = true
   rig.rush.play()
 else:
  rig.tail_sounded = false
 var brace := _wildlife_action(remaining,Lake.CRAYFISH_GUARD_TIME) if action=="Wildlife_Brace" else 0.
 var click := _wildlife_action(remaining,float(controls.call_time),.055) if action=="Wildlife_Call" else 0.
 var feed := _wildlife_action(remaining,Lake.CRAYFISH_FEED_TIME) if action=="Wildlife_Feed" else 0.
 var scan := _wildlife_action(remaining,Lake.CRAYFISH_SCAN_TIME,.22) if action=="Wildlife_Probe" else 0.
 var effort := smoothstep(.018,.52,speed) if not airborne and not flipping else 0.
 quiet_time += delta
 rig.stride = fposmod(float(rig.stride)+speed*delta*38.,TAU) if effort>0. else rig.stride
 Lake.pose_crayfish(rig,quiet_time,effort,maxf(brace,.46*click),pose.x,pose.y)
 animal.rotation.x = pose.z-.10*feed
 for side in 2:
  var inward := -1. if side==0 else 1.
  var lift := feed*(.65+.35*cos((Lake.CRAYFISH_FEED_TIME-remaining)*12.+side*PI))
  rig.claws[side].rotation.x += .39*lift
  rig.claws[side].rotation.y += inward*.40*lift
  rig.jaws[side].rotation.y -= inward*.29*lift
  if click>0.:
   # Close the movable fingers on the sound's two contact transients.
   var click_age := float(controls.call_time)-remaining
   var pulse := maxf(exp(-absf(click_age-.055)*81.),exp(-absf(click_age-.188)*81.))
   rig.jaws[side].rotation.y = -inward*lerpf(-.17,.42,pulse)*click
  rig.feelers[side].rotation.y += inward*.49*scan*sin(quiet_time*8.+side*.6)

func _pose_checkerspot_player(delta: float, speed: float, flying: bool, action: String,
 remaining: float, flight: Vector4) -> void:
 var wing: Checkerspot = rig.checkerspot
 wing.player_lift = move_toward(wing.player_lift,float(flying),delta*6.9)
 var effort := flight.z if flying else 0.
 var cycle := fposmod(wing.phase+TAU*delta*Checkerspot.CADENCE*lerpf(.71,1.19,effort),TAU)
 var feeding := action=="Wildlife_Feed" and remaining>0.
 if not feeding:wing.monarch.nectar_target = Vector3.INF
 var sip := _wildlife_action(remaining,Checkerspot.FEED_TIME,.23) if feeding else 0.
 var bask := _wildlife_action(remaining,Checkerspot.BASK_TIME,.21) if not flying and action=="Wildlife_Bask" else 0.
 var flick := _wildlife_action(remaining,Checkerspot.FLICK_TIME,.08) if action=="Wildlife_Call" else 0.
 wing.pose_wings(delta,cycle,wing.player_lift,flight.w,flight.x,sip,maxf(bask,.64*flick),
  Vector2(wing.seconds*23.,minf(1.,speed)),flick>.02)
 animal.position.y = resting_y+.0048*sin(wing.seconds*15.)*wing.player_lift
 animal.rotation.x = flight.y-.13*sip
 animal.rotation.z = flight.x*wing.player_lift


func _pose_jewelwing_player(delta: float, speed: float, flying: bool, action: String,
 remaining: float, flight_pose: Vector4) -> void:
 var insect: Jewelwing = rig.jewelwing
 insect.elapsed += delta
 insect.lift = move_toward(insect.lift,float(flying),delta*6.8)
 var effort := flight_pose.z if flying else 0.
 var cycle := fposmod(insect.wing_phase+TAU*delta*Jewelwing.CADENCE*lerpf(.79,1.16,effort),TAU)
 var feed := action=="Wildlife_Feed" and remaining>0.
 if not feed:insect.caught = false
 var age := Jewelwing.FEED_TIME-remaining if feed else -1.
 var fan := _wildlife_action(remaining,Jewelwing.DISPLAY_TIME,.19) if action=="Wildlife_Display" else 0.
 var flutter := _wildlife_action(remaining,Jewelwing.FLICK_TIME,.09) if action=="Wildlife_Call" else 0.
 var air := Vector4(insect.lift,effort,flight_pose.x,flight_pose.w)
 insect.sample(delta,insect.elapsed,cycle,air,age,fan,flutter,minf(1.,speed),true)
 animal.position.y = resting_y+.0058*sin(insect.elapsed*17.6)*insect.lift
 animal.rotation.x = flight_pose.y-.065*insect.scoop
 animal.rotation.z = flight_pose.x*insect.lift


func _pose_darner_player(delta: float, speed: float, flying: bool, action: String,
 remaining: float, flight_pose: Vector4) -> void:
 var darner: DarnerMotion = rig.darner
 darner.elapsed += delta
 darner.player_lift = move_toward(darner.player_lift,float(flying),delta*8.2)
 var effort := flight_pose.z if flying else 0.
 darner.wing_phase = fposmod(darner.wing_phase+TAU*delta*DarnerMotion.CADENCE*lerpf(.86,1.15,effort),TAU)
 var feed := action=="Wildlife_Feed" and remaining>0.
 if not feed:darner.reset_capture()
 var age := DarnerMotion.FEED_TIME-remaining if feed else -1.
 var scan := _wildlife_action(remaining,.96) if action=="Wildlife_Scan" else 0.
 var display := _wildlife_action(remaining,1.) if action=="Wildlife_Call" else 0.
 var air := Vector4(darner.player_lift,effort,flight_pose.x,flight_pose.w)
 var step := Vector2(darner.elapsed*20.,minf(1.,speed))
 darner.sample(delta,darner.elapsed,darner.wing_phase,air,age,scan,display,darner.caught,step)
 animal.position.y = resting_y+.007*sin(darner.wing_phase*.5)*darner.player_lift
 animal.rotation.x = flight_pose.y-.072*scan*darner.player_lift
 animal.rotation.z = flight_pose.x*darner.player_lift


func _pose_kingfisher(delta: float, speed: float, flying: bool, jumping: bool, action: String,
  remaining: float, flight_pose: Vector4) -> void:
 var bird: KingfisherMotion = rig.kingfisher
 bird.elapsed += delta
 var watch := _wildlife_action(remaining,KingfisherMotion.SCAN_TIME) if action=="Wildlife_Scan" else 0.
 var age := KingfisherMotion.FISH_TIME-remaining if action=="Wildlife_Feed" and remaining>0. and not flying and speed<.28 else -1.
 var cue := 0.
 if action=="Wildlife_Call":
  cue = Catalog.Songs.note_accent(KingfisherMotion.RATTLE.syllables,KingfisherMotion.voice().get_length()-remaining)
 var plunge := smoothstep(.09,.37,-flight_pose.y)*(1.-flight_pose.w) if flying else 0.
 var air := Vector4(flight_pose.z*(1.-.85*plunge),1.-.93*plunge,plunge,flight_pose.w) if flying else Vector4.ZERO
 bird.sample(delta,bird.elapsed,air,watch,age,false,cue,not jumping,minf(speed,1.) if not flying else 0.)
 animal.position.y = resting_y+bird.shuffle+.008*sin(bird.phase)*air.x
 animal.rotation.x = flight_pose.y if flying else 0.
 animal.rotation.z = flight_pose.x if flying else 0.


func _capture_turtle_bank_pose() -> void:
 turtle_bank_time = 0.
 turtle_bank_pose.clear()
 for joints in [turtle_body_joints,turtle_fore_joints,turtle_hind_joints]:
  for joint: Node3D in joints:
   turtle_bank_pose.append(joint.transform)

func _blend_turtle_bank_pose(delta: float, swimming: bool) -> void:
 turtle_bank_time += delta
 # Let the downhill pair start the stroke on entry. On exit the forefeet
 # reach the bank while the hindfeet finish the last stroke.
 var rear_first := swimming and ground_up.z<0.
 var durations := Vector3(.21,.23 if rear_first else .15,.15 if rear_first else .23)
 var index := 0
 var groups := [turtle_body_joints,turtle_fore_joints,turtle_hind_joints]
 for group in groups.size():
  var weight := smoothstep(0.,durations[group],turtle_bank_time)
  for joint: Node3D in groups[group]:
   joint.transform = turtle_bank_pose[index].interpolate_with(joint.transform,weight)
   index+=1
 if turtle_bank_time>=.23:turtle_bank_pose.clear()

func _pose_painted_turtle(delta: float, movement: Vector3, mode: String, airborne: bool,
                           action: String, remaining: float, stroke: Vector3, floor_probe: Callable,
                           depth: float, buoyancy: float, swim_forward_intent: float) -> void:
 turtle_surface_touch = Vector3.INF
 turtle_dive_touch = Vector3.INF
 var frame := animal.global_basis.orthonormalized()
 var turn := _animal_turn(frame,delta)
 var local := frame.transposed()*movement
 var planar := Vector2(local.x,-local.z)
 animal.rotation.y = PI
 if mode=="SWIM":
  turtle_bask = 0.
  turtle_bask_age = 0.
  turtle_bask_step_time = 0.
  var bank := 0.
  if floor_probe.is_valid() and -local.z>.035 and is_finite(depth) and depth<.135:
   # Sample the bank where the forefeet can reach it. Raise the head out
   # of the lily cover as that bottom comes within reach.
   var size := global_basis.x.length()
   var ahead := global_position-frame.z*.17*size
   var hit: Dictionary = floor_probe.call(ahead,size)
   if not hit.is_empty():
    var rise: float = (hit.position.y-ahead.y)/size
    bank = smoothstep(-.055,.028,rise)*smoothstep(.035,.24,-local.z)*(1.-smoothstep(.10,.135,depth))
  var cover := stroke.z*(1.-bank)
  lily_dip = move_toward(lily_dip,cover,delta*(6. if cover>lily_dip else 3.8))
  surface_offset = -.049*lily_dip
  turtle_steer = move_toward(turtle_steer,turn,delta*lerpf(5.6,3.2,turtle_reverse_swim))
  var forward_axis := Vector2(-frame.z.x,-frame.z.z).normalized()
  var forward_speed := forward_axis.dot(Vector2(movement.x,movement.z))
  # Start the braking sweep on the input, while the body still has
  # forward momentum. Replicas can infer backing from their movement.
  var requested_speed := swim_forward_intent if is_finite(swim_forward_intent) else forward_speed
  var reverse_intent := smoothstep(.024,.20,-requested_speed)
  var traveling := maxf(stroke.y,clampf(absf(movement.y)*1.7,0,1))
  var turning := absf(turtle_steer)*(1.0-smoothstep(.04,.24,traveling))
  var effort := maxf(maxf(traveling,.74*reverse_intent),.79*absf(turtle_steer))
  paddle_effort = move_toward(paddle_effort,effort,delta*5.0)
  var foraging := action=="Wildlife_Feed" and remaining>0. and turtle_browsing
  var browse := _wildlife_action(remaining,TURTLE_FEED_TIME) if foraging else 0.
  turtle_turn_cycle = fposmod(turtle_turn_cycle+delta*(turning*1.45+browse*.9),1.)
  var beat_angle := (stroke.x+turtle_turn_cycle)*TAU
  # Level the neck while cruising below the surface, even after the
  # descent stops. Let the feet trail briefly as momentum carries the shell.
  var dive := smoothstep(.0,.55,-movement.y)
  if is_finite(depth):dive=maxf(dive,smoothstep(.105,.215,depth))
  var coast := smoothstep(.015,.18,planar.length())*(1.-smoothstep(.0,.34,paddle_effort))
  var forward_swim := smoothstep(.035,.19,forward_speed)
  var backing := maxf(reverse_intent,smoothstep(.024,.18,-forward_speed)*(1.-coast))
  turtle_reverse_swim = move_toward(turtle_reverse_swim,backing,delta*8.)
  if turtle_reverse_swim>0.:
   turtle_reverse_cycle += delta*lerpf(1.10,1.68,reverse_intent)
  else:
   turtle_reverse_cycle = 0.
  animal.position.y = _waterline_height()+.007*cos(beat_angle*2.0)*paddle_effort
  animal.rotation.x = clampf(movement.y*.28,-.24,.22)+.021*cos(beat_angle*2.0)*paddle_effort-.085*browse
  animal.rotation.z = (.026*sin(beat_angle)*paddle_effort-.038*turtle_steer*(1.-forward_swim))*(1.-turtle_reverse_swim)
  var alert := _wildlife_action(remaining,1.05) if action=="Wildlife_Call" else 0.0
  var bite := _wildlife_action(remaining,.45)*smoothstep(.21,.33,remaining) if action=="Wildlife_Feed" else 0.0
  Pond.pose_turtle_strokes(animal,beat_angle,maxf(paddle_effort,.25*browse),maxf(lily_dip,maxf(dive,.82*alert)),
   turtle_steer,bite,coast,forward_swim,Vector2(turtle_reverse_cycle,turtle_reverse_swim))
  var neck: Node3D = rig.head
  neck.rotation.x += .19*bank
  var plunging := action=="Wildlife_Dive" and remaining>0.
  if plunging:_pose_turtle_quick_dive(TURTLE_DIVE_TIME-remaining)
  var bed_rest := action=="Wildlife_BedRest" and remaining>TURTLE_BED_EXIT
  if bed_rest or turtle_bed_rest>0.:_pose_turtle_bed_rest(delta,bed_rest,floor_probe)
  _pose_turtle_surface(delta,depth,movement.y,remaining>0. or lily_dip>.12 or turtle_bed_rest>0.,plunging)
  return
 turtle_bed_rest = 0.
 turtle_breath_armed = false
 turtle_breath_remaining = 0.
 turtle_breath_lift = 0.
 turtle_nose_clearance = 0.
 lily_dip = 0.
 turtle_steer = 0.
 turtle_reverse_cycle = 0.
 turtle_reverse_swim = 0.
 if not turtle_was_shallow:
  paddle_effort = 0.0
  turtle_turn_cycle = 0.0
 var stride := maxf(smoothstep(.012,.32,planar.length()),.55*absf(turn))
 var direction := planar.limit_length(.26)/.26+Vector2(.48*turn,0)
 var startle := action in ["Wildlife_Shell","Wildlife_Call"] and remaining>0.
 var tuck := 0.
 var fold := 0.
 var peek := 0.
 var staying := mode=="LAND" and not airborne and action=="Wildlife_Play" and remaining>TURTLE_BASK_EXIT
 var ready := staying and planar.length()<.035 and absf(turn)<.15
 var prior_bask := turtle_bask
 turtle_bask = move_toward(turtle_bask,float(ready),delta/(.75 if ready else .40))
 if ready:turtle_bask_age = fposmod(turtle_bask_age+delta,TURTLE_BASK_SCAN_CYCLE)
 elif turtle_bask==0.:turtle_bask_age = 0.
 # The feet have returned together. Start the crawl in the planted part
 # of the gait instead of resuming a half-finished swing from before the bask.
 if prior_bask>0. and turtle_bask==0.:
  ground_stride.cycle = 0.
  turtle_bask_step_time = TURTLE_BASK_STEP_TIME
 phase = ground_stride.cycle
 # The plastron takes the load first. Reverse the same pose to return
 # the rear feet to their contacts before lifting the shell for a step.
 var bask := smoothstep(.34,1.,turtle_bask)
 var settle := smoothstep(0.,.34,turtle_bask)
 if startle:
  var since: float = controls.call_time-remaining
  # Pull in the head immediately. The front feet brace as the plastron
  # settles. On emergence, pause with only the eyes beyond the rim.
  tuck = smoothstep(0.,.15,since)*(.60*smoothstep(.02,.36,remaining)+.40*smoothstep(.56,.86,remaining))
  settle = maxf(settle,smoothstep(.02,.155,since)*smoothstep(.03,.22,remaining))
  fold = smoothstep(.085,.315,since)*smoothstep(.19,.53,remaining)
  peek = smoothstep(.29,.53,remaining)*(1.-smoothstep(.55,.82,remaining))
 bask *= 1.-fold
 var feed := _wildlife_action(remaining,.45) if action=="Wildlife_Feed" else 0.0
 var bite := feed*smoothstep(.21,.33,remaining)
 if airborne:
  tuck = maxf(tuck,.75)
  fold = maxf(fold,.75)
  settle = maxf(settle,.75)
  stride = 0.0
 # Lower the plastron onto the bank before the rear legs leave the ground.
 animal.position.y = lerpf(resting_y,plastron_y,settle)+.002*absf(sin(phase*TAU))*stride
 if turtle_was_shallow:
  animal.position.y = lerpf(animal.position.y,_waterline_height(),buoyancy)
  animal.position.y += .013*sin(buoyancy*PI)
 animal.rotation.x = -.027*feed+.016*cos(phase*TAU*2.0)*stride
 animal.rotation.z = .021*sin(phase*TAU)*stride
 # Pause between slow head turns. The forefeet support the shell while the
 # hind legs extend backwards to bask.
 var watch := fposmod(quiet_time,13.7)
 var scan := smoothstep(1.4,2.8,watch)*(1.0-smoothstep(4.0,5.7,watch))
 scan -= .75*smoothstep(7.2,8.6,watch)*(1.0-smoothstep(9.5,11.2,watch))
 var relaxed_neck := 0.
 if bask>0.:
  var left := smoothstep(.73,1.30,turtle_bask_age)*(1.-smoothstep(1.73,2.17,turtle_bask_age))
  var right := smoothstep(2.40,3.03,turtle_bask_age)*(1.-smoothstep(3.43,4.18,turtle_bask_age))
  scan = bask*(.51*left-.56*right)
  # Between looks the head settles closer to the shell without lifting it.
  relaxed_neck = bask*smoothstep(4.46,5.72,turtle_bask_age)*(1.-smoothstep(7.62,9.30,turtle_bask_age))
 idle_look.y = move_toward(idle_look.y,scan,delta*5.0)
 if fold>.01 or airborne:
  ground_stride.release()
 # A direction request can turn the shell before it has traveled far.
 # Ease the pads into that first turn from their last planted positions.
 var pad_speed := lerpf(2.7,.74,turtle_bask_step_time/TURTLE_BASK_STEP_TIME) if turtle_bask_step_time>0. else 0.
 var contacts := ground_stride.walk(animal,movement,delta,floor_probe if fold<=.01 and not airborne else Callable(),
  Vector4.ZERO,0.,pad_speed)
 if planar.length()>.015 or absf(turn)>.08:turtle_bask_step_time = maxf(0.,turtle_bask_step_time-delta)
 if not airborne and mode in ["LAND","WADE"] and maxf(tuck,bask)<=.01:
  turtle_touchdowns = contacts
  # The hind claws touch down as the feet come back under the rim.
  if mode=="LAND" and prior_bask>.34 and turtle_bask<=.34:turtle_touchdowns |= (1<<1)|(1<<3)
 var look := idle_look.y*(1.-tuck)+.48*peek
 Pond.pose_turtle_land(animal,phase,stride,direction,tuck,fold,bask,feed,bite,look,relaxed_neck)
 if turtle_was_shallow and maxf(tuck,maxf(bask,feed))<=.001:
  _turtle_shallows(delta,planar.length(),turn,depth,buoyancy)

func _pose_turtle_bed_rest(delta: float, resting: bool, floor_probe: Callable) -> void:
 var size := global_basis.x.length()
 var hit: Dictionary = floor_probe.call(global_position,size) if floor_probe.is_valid() else {}
 if hit.is_empty():
  turtle_bed_rest = 0.
  return
 var gap: float = (global_position.y-hit.position.y)/size
 var ready := 1.-smoothstep(.016,.078,gap) if resting else 0.
 turtle_bed_rest = move_toward(turtle_bed_rest,ready,delta*(2.2 if resting else 3.6))
 if turtle_bed_rest<=0.:
  ground_stride.release()
  return
 var blend := smoothstep(0.,1.,turtle_bed_rest)
 var settled := smoothstep(.43,1.,turtle_bed_rest)
 var normal: Vector3 = hit.normal
 var forward := (-animal.global_basis.z).slide(normal).normalized()
 var bedding := ground_mount.global_basis.orthonormalized().transposed()*Basis.looking_at(forward,normal)
 animal.quaternion = animal.quaternion.slerp(bedding.get_rotation_quaternion(),blend)
 # Brake the last paddle, let the palms reach for the bed, then put
 # the turtle's weight on the plastron as it draws in its head.
 var bed := ground_mount.to_local(hit.position).y
 animal.position.y = lerpf(animal.position.y,bed+lerpf(resting_y,plastron_y,settled),blend)
 var joints := turtle_body_joints.slice(1)+turtle_fore_joints+turtle_hind_joints
 var paddling_pose: Array[Transform3D] = []
 for joint: Node3D in joints:paddling_pose.append(joint.transform)
 ground_stride.walk(animal,Vector3.ZERO,delta,floor_probe)
 Pond.pose_turtle_land(animal,0.,0.,Vector2.ZERO,.31*blend,0.,0.,0.,0.,0.,.39)
 for index in joints.size():
  joints[index].transform = paddling_pose[index].interpolate_with(joints[index].transform,blend)
 paddle_effort *= 1.-blend

func _pose_turtle_quick_dive(elapsed: float) -> void:
 var blend := smoothstep(0.,.13,elapsed)*(1.-smoothstep(.43,TURTLE_DIVE_TIME,elapsed))
 var tuck := smoothstep(0.,.09,elapsed)*(1.-smoothstep(.18,.47,elapsed))
 var sweep := smoothstep(.11,.36,elapsed)
 var web := smoothstep(.08,.17,elapsed)*(1.-smoothstep(.29,.43,elapsed))
 animal.rotation.x = lerpf(animal.rotation.x,-.32,blend)
 animal.rotation.z *= 1.-blend
 var neck: Node3D = rig.head
 var skull: Node3D = animal.get_meta("skull")
 neck.position += Vector3(0,-.007,.024)*tuck
 neck.rotation.x = lerpf(neck.rotation.x,-.09,blend)
 skull.rotation.x = lerpf(skull.rotation.x,.16,blend)
 var legs: Array = animal.get_meta("legs")
 var paddles: Array = animal.get_meta("paddles")
 # The hind toes spread for one sweep. The forefeet fold in ahead of the glide.
 for index in legs.size():
  var hind := index%2==1
  var side := -1.0 if index<2 else 1.0
  var socket: Node3D = legs[index]
  var paddle: Node3D = paddles[index]
  var hinge := paddle.get_parent() as Node3D
  var yaw := lerpf(.61,-.65,sweep) if hind else -.45
  var bend := lerpf(-.44,.15,sweep) if hind else .83
  socket.rotation = socket.rotation.lerp(Vector3(-.08,side*yaw,-side*.13*web),blend)
  hinge.rotation = hinge.rotation.lerp(Vector3(0,side*bend,0),blend)
  paddle.rotation = paddle.rotation.lerp(Vector3(-.10-(.92 if hind else .15)*web,0,0),blend)
  if hind:Pond.ImportedTurtle.pose_hind_web(paddle,.34*web-.11*(1.-web),blend)

func _pose_turtle_surface(delta: float, depth: float, vertical_speed: float, occupied: bool,
                          plunging: bool) -> void:
 if not is_finite(depth):return
 var neck: Node3D = rig.head
 var skull: Node3D = animal.get_meta("skull")
 var scale_y := global_basis.y.length()
 var waterline := global_position.y+depth*scale_y
 var nose := skull.to_global(TURTLE_NOSTRILS)
 var clearance := (nose.y-waterline)/scale_y
 if clearance<=-.090:turtle_breath_armed = true
 turtle_breath_remaining = maxf(0.,turtle_breath_remaining-delta)
 # Ease back into a dive or a feeding reach without pulling up the head.
 var interrupted := occupied or vertical_speed<-.055
 if interrupted:
  turtle_breath_remaining = minf(turtle_breath_remaining,.16)
 elif turtle_breath_armed and turtle_breath_remaining<=0. and clearance>-.058 and vertical_speed>.025:
  turtle_breath_remaining = TURTLE_BREATH_TIME
 var elapsed := TURTLE_BREATH_TIME-turtle_breath_remaining
 var target := 0. if interrupted else smoothstep(0.,.23,elapsed)*smoothstep(0.,.39,turtle_breath_remaining)
 turtle_breath_lift = move_toward(turtle_breath_lift,target,delta*6.0)
 if turtle_breath_lift>0.:
  var lift := turtle_breath_lift
  neck.position += Vector3(0,.006,-.014)*lift
  neck.rotation.x += .27*lift
  skull.rotation.x -= .09*lift
  var throat := animal.get_meta("throat",null) as Node3D
  if throat:
   var breath := smoothstep(.18,.37,elapsed)*(1.-smoothstep(.41,.68,elapsed))
   throat.position.y -= .004*lift*breath
  nose = skull.to_global(TURTLE_NOSTRILS)
  clearance = (nose.y-waterline)/scale_y
 # The neck starts reaching before the nose breaks the surface. Let the
 # water contact, rather than the animation clock, release the cue.
 if plunging and turtle_nose_clearance>0. and clearance<=0.:
  var contact := Vector3(nose.x,waterline,nose.z)
  turtle_dive_touch = contact
 if turtle_breath_armed and turtle_nose_clearance<0. and clearance>=0.:
  turtle_breath_armed = false
  if not interrupted and vertical_speed>=0.:
   turtle_surface_touch = nose
 turtle_nose_clearance = clearance

func play_turtle_steps(woodland: WoodlandWorld) -> void:
 if turtle_touchdowns==0:return
 var size := animal.global_basis.x.length()
 for index in turtle_step_voices.size():
  if (turtle_touchdowns & (1<<index))==0:continue
  var leg := ground_stride.legs[index]
  var pad: Vector3 = leg.palm.global_position
  # The bank blend can lift a nominal step into a stroke as the turtle floats.
  if leg.contact.is_finite() and leg.contact.distance_to(pad)>.016*size:continue
  var sole: Vector3 = pad-leg.normal*(leg.height*size)
  var depth := woodland.water_level_at(sole.x,sole.z)-sole.y
  if depth>.044*size:continue
  var wet := depth>.006*size
  var step := turtle_step_voices[index]
  step.global_position = sole+Vector3.UP*(depth if wet else 0.)
  step.stream = WoodlandWorld.POND_PLIP if wet else turtle_claw_tap
  step.volume_db = -27. if wet else -24.
  step.pitch_scale = (1.17 if wet else 1.36)+(.086 if leg.hind else 0.)+(.040 if leg.side>0. else 0.)
  step.play()

func turtle_beak_position() -> Vector3:
 var skull: Node3D = animal.get_meta("skull")
 return skull.to_global(TURTLE_BEAK)

func sound_turtle_crop() -> void:
 turtle_crop_voice.global_position = turtle_meal
 turtle_crop_voice.play()

func _pose_turtle_meal(remaining: float) -> void:
 var neck: Node3D = rig.head
 var skull: Node3D = animal.get_meta("skull")
 var jaw: Node3D = animal.get_meta("jaw")
 var elapsed := TURTLE_FEED_TIME-remaining
 var target := animal.to_local(turtle_meal)
 var from_neck := target-neck.position
 var facing := -Vector2(target.x,target.z).normalized().y
 var reach := smoothstep(.04,.245,elapsed)*(1.-smoothstep(.33,.51,elapsed))*smoothstep(.25,.63,facing)
 # Skim the floating fronds with a shallow angle at the beak. Let the
 # neck pitch farther than the skull and draw back toward the shell.
 var yaw := clampf(atan2(-from_neck.x,-from_neck.z),-.64,.64)
 var incline := clampf(atan2(from_neck.y,Vector2(from_neck.x,from_neck.z).length()),-.63,.16) if turtle_browsing else -.12
 var skull_basis := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,incline)
 var skull_target := target-skull_basis*TURTLE_BEAK
 var neck_ray := skull_target-neck.position
 var neck_yaw := clampf(atan2(-neck_ray.x,-neck_ray.z),-.80,.80)
 var neck_pitch := clampf(atan2(neck_ray.y,Vector2(neck_ray.x,neck_ray.z).length()),-.82,.95)
 var direction := Basis.from_euler(Vector3(neck_pitch,neck_yaw,0))*Vector3.FORWARD
 var shift := neck_ray-direction*skull.position.length()
 shift = shift.clamp(Vector3(-.032,-.019,-.037),Vector3(.032,.027,.054))
 var neck_pose := Quaternion(skull.position.normalized(),direction)
 neck.position += shift*reach
 neck.quaternion = neck.quaternion.slerp(neck_pose,reach)
 var local_skull := neck.basis.inverse()*skull_basis
 skull.quaternion = skull.quaternion.slerp(local_skull.get_rotation_quaternion(),reach)
 var gape := smoothstep(.07,.185,elapsed)*(1.-smoothstep(.266,.332,elapsed))
 jaw.rotation.x = -.38*gape
 if turtle_swallow:
  var gulp := smoothstep(.345,.416,elapsed)*(1.-smoothstep(.444,.535,elapsed))
  neck.position += Vector3(0,-.003,.018 if turtle_browsing else .009)*gulp
  var throat := animal.get_meta("throat",null) as Node3D
  if throat:throat.position.y -= .009*gulp

# Let the downhill end start rowing while the other feet can still push
# against the bottom. At the same depth the forefeet plant first on exit.
func _turtle_shallows(delta: float, speed: float, turn: float, depth: float, buoyancy: float) -> void:
 var grade := ground_up.z
 var lead := clampf(grade*1.9,-1.,1.)*.023
 var fore := smoothstep(.016,.084,depth+lead)
 var hind := smoothstep(.016,.084,depth-lead)
 var effort := clampf(speed/float(swim_tuning.speed),0.,1.)
 paddle_effort = move_toward(paddle_effort,effort,delta*5.)
 turtle_turn_cycle = fposmod(turtle_turn_cycle+speed*delta/float(swim_tuning.cycle),1.)
 var nodes: Array[Node3D] = []
 var weights: Array[float] = []
 var land: Array[Transform3D] = []
 for index in ground_stride.legs.size():
  var leg := ground_stride.legs[index]
  var amount := hind if leg.hind else fore
  if amount>.75:turtle_touchdowns &= ~(1<<index)
  for node: Node3D in [leg.socket,leg.hinge,leg.palm]+leg.palm.get_meta("web_joints",[]):
   nodes.append(node)
   weights.append(amount)
  if amount>.86:leg.contact=Vector3.INF
 for joint in turtle_body_joints.slice(1):
  nodes.append(joint)
  weights.append(buoyancy)
 for node in nodes:land.append(node.transform)
 Pond.pose_turtle_strokes(animal,turtle_turn_cycle*TAU,paddle_effort,0.,turn)
 for index in nodes.size():
  var node := nodes[index]
  node.transform = land[index].interpolate_with(node.transform,weights[index])
 # Lift the nose early, before the downhill pitch puts it under water.
 var neck: Node3D = rig.head
 var reach := smoothstep(-.047,.018,depth)*(1.-buoyancy)
 neck.rotation.x += (.23+.41*maxf(grade,0.))*reach
 neck.position.y += .009*reach

func _sound_bark_grips(grips: int) -> void:
 var size := animal.global_basis.x.length()
 for index in opossum_grip_voices.size():
  if (grips & (1<<index))==0:continue
  var leg := ground_stride.legs[index]
  var voice := opossum_grip_voices[index]
  voice.global_position = leg.contact-leg.normal*(.021*size)
  voice.pitch_scale = (1.08 if leg.hind else .91)+.06*leg.side
  voice.volume_db = lerpf(-25.,-18.,ground_stride.bark_effort)-(2. if leg.hind else 0.)
  voice.play()

func play_opossum_steps(woodland: WoodlandWorld, speed: float) -> void:
 var size := animal.global_basis.x.length()
 var effort := smoothstep(.04,.85,speed)
 var wet := PackedVector3Array()
 for index in opossum_step_voices.size():
  if (opossum_touchdowns & (1<<index))==0:continue
  var leg := ground_stride.legs[index]
  var pad: Vector3 = leg.palm.global_position
  if not leg.contact.is_finite() or leg.contact.distance_to(pad)>.015*size:continue
  var sole: Vector3 = leg.contact-leg.normal*(leg.height*size)
  if woodland.water_level_at(sole.x,sole.z)-sole.y>.009*size:
   wet.append(sole)
   continue
  var voice := opossum_step_voices[index]
  voice.global_position = sole
  voice.volume_db = lerpf(-24.,-15.,effort)-(1.6 if leg.hind else 0.)
  voice.pitch_scale = lerpf(.95,1.10,effort)-(.085 if leg.hind else 0.)+(.035 if leg.side>0. else 0.)
  voice.play()
 if not wet.is_empty():woodland.wading_footfalls(wet,size)

func _pose_opossum(delta: float, movement: Vector3, mode: String, jumping: bool, action: String,
                   remaining: float, stroke: Vector3, climb_cycle: float, jump_sample: float, floor_probe: Callable,
                   depth: float) -> void:
 opossum_touchdowns = 0
 var body: Node3D = rig.body
 var head: Node3D = rig.head
 var jaw: Node3D = rig.jaw
 var tail: Node3D = rig.tail
 var body_rest: Vector3 = pivots[body].position
 var frame := animal.global_basis.orthonormalized()
 var turn := _animal_turn(frame,delta)
 var local := frame.transposed()*movement
 var speed := Vector2(local.x,local.z).length()
 var climbing := mode=="CLIMB"
 var swimming := mode=="SWIM"
 var dry := mode=="LAND" and not jumping and jump_sample<=0.
 var bedding_probe := floor_probe if dry else Callable()
 opossum_bedding.advance(delta,dry and action=="Wildlife_Bedding" and remaining>0.,remaining,bedding_probe)
 var pivot := turn*(1.0-smoothstep(.025,.16,speed)) if not climbing and not swimming else 0.0
 var effort := maxf(smoothstep(.015,.69,speed),.58*absf(pivot))
 var berry := action=="Wildlife_Feed" and remaining>0. and opossum_meal.is_finite() and mode in ["LAND","WADE"]
 var feed := _wildlife_action(remaining,OPOSSUM_FEED_TIME if berry else .45) if action=="Wildlife_Feed" else 0.0
 var gape := 0.
 var threat_brace := 0.
 if action=="Wildlife_Call" and remaining>0.:
  var elapsed := OPOSSUM_CALL_DURATION-remaining
  # Settle into the paws and bare the teeth before the audible exhale.
  gape = smoothstep(.015,.075,elapsed)*(1.-smoothstep(.285,.393,elapsed))
  if mode=="LAND":
   threat_brace = smoothstep(0.,.063,elapsed)*(1.-smoothstep(.30,.43,elapsed))
   threat_brace *= 1.-smoothstep(.035,.24,speed)
 var prone := action=="Wildlife_Play" and remaining>OPOSSUM_FEINT_EXIT and effort<.3 and mode=="LAND" and not jumping
 var previous_roll := opossum_roll
 if prone and previous_roll==0.:
  for leg in ground_stride.legs:
   opossum_drop_anchors.append(leg.palm.global_position if leg.contact.is_finite() else Vector3.INF)
 opossum_roll = move_toward(opossum_roll,float(prone),delta*(2.0 if prone else 2.35))
 # Ease into the brace even if the player interrupts a partial fall.
 opossum_recover = move_toward(opossum_recover,float(not prone),delta*8.5)
 if climbing or swimming or jumping or jump_sample>0.0:opossum_roll = 0.0
 if opossum_roll==0.:
  opossum_recover = 0.
  opossum_drop_anchors.clear()
  rig.tongue.hide()
 var washing := action=="Wildlife_Groom" and remaining>OPOSSUM_GROOM_EXIT and mode=="LAND" and (
  not jumping and jump_sample<=0. and speed<.065 and absf(turn)<.18 and opossum_roll<=0.)
 var prior_groom := opossum_groom_time
 opossum_groom = move_toward(opossum_groom,float(washing),delta*(3.8 if washing else 3.35))
 if washing:opossum_groom_time += delta
 if opossum_groom<=0. or mode!="LAND" or jumping:
  opossum_groom = 0.
  opossum_groom_time = 0.
 var sniffing := action=="Wildlife_Sniff" and remaining>OPOSSUM_SNIFF_EXIT and mode=="LAND" and not jumping and jump_sample<=0.
 var prior_sniff := opossum_sniff_time
 opossum_sniff = move_toward(opossum_sniff,float(sniffing),delta*(3.9 if sniffing else 5.6))
 if sniffing:opossum_sniff_time += delta
 if opossum_sniff==0. or mode!="LAND" or jumping:
  opossum_sniff = 0.
  opossum_sniff_time = 0.
 animal.position.x = 0.0
 animal.position.z = 0.0
 head.position = pivots[head].position
 tail.position = pivots[tail].position
 for section in rig.spine:section.rotation.x = 0.
 for link in rig.tail_links:link.rotation = Vector3.ZERO
 if not ground_stride.transfer.is_empty():
  _pose_opossum_ears(delta,Vector2.ZERO,0.)
  animal.rotation = Vector3(0,PI,0)
  body.position = body_rest
  body.rotation = Vector3.ZERO
  var step := ground_stride.step_onto_bark(animal,resting_y)
  var reach := sin(PI*step)
  idle_look = idle_look.move_toward(Vector3.ZERO,delta*3.6)
  if ground_stride.transfer.headfirst:
   var t: float = ground_stride.transfer.time
   # Lift the muzzle as the forepaws land, then stretch out to sniff.
   reach = 1.84*smoothstep(.06,.34,t)*(1.-smoothstep(.42,.74,t))
  head.rotation = Vector3(lerpf(-.095,-.227,step)+.51*reach,0,0)+idle_look
  jaw.rotation.x = 0.
  tail.rotation = Vector3(0,0,0)
  Land.pose_opossum_tail(rig,lerpf(.12,.44,step))
  _support_opossum_tail(tail)
  _hook_opossum_tail(tail,Callable(),step,0.)
  return
 if opossum_roll>0:
  _pose_opossum_ears(delta,Vector2.ZERO,0.)
  ground_stride.release()
  tail.rotation = Vector3.ZERO
  Land.pose_opossum_tail(rig,.12)
  _curl_opossum(opossum_roll)
  if prone and previous_roll<OPOSSUM_FLANK_CONTACT and opossum_roll>=OPOSSUM_FLANK_CONTACT:
   var contact := ground_mount.to_local(body.global_position)
   contact.y = .012*animal.scale.y
   opossum_drop_voice.global_position = ground_mount.to_global(contact)
   opossum_drop_voice.play()
  return
 if climbing:
  if not ground_stride.prior_origin.is_finite():ground_stride.release()
  var beat_angle := ground_stride.bark_cycle*TAU
  var pull := sin(beat_angle)*ground_stride.bark_effort
  animal.rotation = Vector3(0,PI,0)
  var curl := sin(ground_stride.trunk_angle())
  var lead := -curl if ground_stride.facing_down else curl
  body.position = body_rest+Vector3(.010*pull,.004*absf(pull)-.007*curl,0)
  body.rotation = Vector3(-.026-.09*curl,.061*pull+.09*lead,-.067*pull)
  # Sniff along the bark during a pause and look out past the shoulder
  # when backing down. Let the loaded hands hold their existing grip.
  var still := fposmod(quiet_time,4.2)
  var peek := smoothstep(.06,.43,still)*(1.-smoothstep(1.12,1.75,still))
  _pose_opossum_ears(delta,Vector2(.69,.28)*peek,gape)
  var travel := ground_stride.bark_direction*ground_stride.bark_effort
  var back := maxf(0.,travel.z)
  var gaze := Vector3(.17*peek+.22*back,-.38*peek-.59*back-.43*travel.x,.11*back)
  if ground_stride.turn_time>=0.:gaze = Vector3(-.08*curl,.34*lead,0)
  idle_look = idle_look.move_toward(gaze,delta*3.6)
  var chin := .056*ground_stride.trunk_angle()/PI
  head.rotation = Vector3(-.227+.043*pull+chin+.11*gape,-.13*pull,0)+idle_look
  jaw.rotation.x = -.64*gape
  tail.rotation = Vector3(.056 if rig.has("skeleton") else -.15,-.12*pull,0)
  Land.pose_opossum_tail(rig,.44+.14*pull)
  var grips := ground_stride.climb(animal,delta,climb_cycle,floor_probe)
  if grips!=0:_sound_bark_grips(grips)
  _hook_opossum_tail(tail,floor_probe,1.,pull)
  return
 var afloat := smoothstep(0.,1.,.57*opossum_front_float+.43*opossum_rear_float)
 var vault := jump_sample if jump_sample>0.0 else .58 if jumping and afloat<=0. else 0.0
 var gather := smoothstep(0.0,.14,vault)*(1.0-smoothstep(.16,.27,vault))
 var tuck := smoothstep(.26,.47,vault)*(1.0-smoothstep(.56,.79,vault))
 var landing := smoothstep(.79,.90,vault)*(1.0-smoothstep(.91,1.0,vault))
 phase = ground_stride.cycle
 var shallow := smoothstep(.008,.076,depth) if is_finite(depth) and vault<=0. else 0.
 paddle_effort = move_toward(paddle_effort,stroke.y if swimming else 0.,delta*(6.0 if swimming else 2.9))
 var swim_advance := 0.
 if swimming:
  swim_advance = stroke.x-opossum_last_stroke
  if swim_advance<0.:swim_advance = stroke.x
  opossum_stroke = fposmod(opossum_stroke+swim_advance,1.)
  opossum_last_stroke = stroke.x
 elif afloat>0.:
  opossum_stroke = fposmod(opossum_stroke+delta*1.6*paddle_effort,1.)
 var sway := lerpf(sin(phase*TAU),sin(opossum_stroke*TAU),afloat)
 var foot_effort := lerpf(effort,maxf(.16,paddle_effort),afloat)
 var nod := sin(opossum_stroke*TAU*2.)*paddle_effort
 var bank_lift := maxf(0.,opossum_rear_float-opossum_front_float)
 var standing_pitch := clampf(-movement.y*.10,-.24,.18) if vault>0. else .18*shallow
 var wet_pitch := .258+.034*paddle_effort+.045*nod
 var water := clampf(depth,.015,.34) if is_finite(depth) else float(swim_tuning.draft)
 var swim_height := water-float(swim_tuning.waterline)*animal.scale.y
 animal.position.y = lerpf(resting_y,swim_height,afloat)
 animal.rotation.x = lerpf(standing_pitch,wet_pitch,afloat)+.14*bank_lift
 animal.rotation.z = .020*sway*foot_effort
 var pause := fposmod(quiet_time,9.7)
 var investigate := smoothstep(1.3,2.2,pause)*(1.0-smoothstep(3.6,4.3,pause))
 var listen := smoothstep(5.6,6.1,pause)*(1.0-smoothstep(7.5,8.5,pause))
 # One pinna turns ahead of the glance. The far one follows as the
 # head turns. A hiss takes priority over the listening pose.
 var near_ear := smoothstep(5.24,5.64,pause)*(1.-smoothstep(7.25,8.20,pause))
 var far_ear := smoothstep(5.68,6.22,pause)*(1.-smoothstep(7.47,8.48,pause))
 _pose_opossum_ears(delta,Vector2(far_ear*.57,near_ear)*(1.-afloat),gape,.12*afloat)
 var scent := .036*sin(pause*18.0)*investigate
 body.position = body_rest+Vector3(0,(-.007+.004*absf(sway))*foot_effort-.019*feed-.012*investigate-.043*gather-.031*landing,0)
 body.position += Vector3(0,-.022,.012)*threat_brace
 body.rotation = Vector3(.048*feed+.14*gather-.14*landing-.065*threat_brace,.045*sway*foot_effort,-.08*sway*foot_effort)
 head.rotation = Vector3(lerpf(-.095+.052*sway*foot_effort-.30*feed+.14*gape+.29*shallow,.235+.031*nod,afloat),
  .058*sway*foot_effort+.12*feed*sin(remaining*18.0),0.)
 var look := Vector3(-.24*investigate+scent+.21*listen,.22*sin(4.1*pause)*investigate-.31*listen,.055*listen)
 idle_look = idle_look.move_toward(look*(1.-maxf(gape,opossum_sniff))*(1.-afloat),delta*2.8)
 head.rotation += idle_look
 jaw.rotation.x = -(.64*gape+.22*feed*pow(maxf(0.0,sin(remaining*29.0)),2.0))
 tail.rotation = Vector3(-.09*afloat,.11*sway*foot_effort-.13*turn,0.)
 var tail_sway := sin(phase*TAU-.81)
 var scull := smoothstep(.08,.92,opossum_rear_float)*paddle_effort
 Land.pose_opossum_tail(rig,.12+.22*tail_sway*foot_effort+.14*turn,scull,opossum_stroke*TAU)
 if vault<=0.0:
  if berry:_pose_opossum_berry(remaining,body,head,jaw)
  if opossum_sniff>0.:_pose_opossum_sniff(body,head,floor_probe,prior_sniff)
  opossum_bedding.pose_head(_opossum_mouth())
  if is_finite(depth) and depth>-.008:
   # The bank can pitch the nose below the surface ahead of the body.
   # Lift at the neck first, then carry the chest if the depth demands it.
   var size := global_basis.y.length()
   var surface := global_position.y+depth*size
   var nose := Vector3(0.,-.025,-.12)
   var clearance := surface+.018*size
   var rise := maxf(0.,clearance-head.to_global(nose).y)
   head.rotation.x += minf(.49,atan2(rise,.105*size))
   animal.position.y += maxf(0.,clearance-head.to_global(nose).y)/size
  if opossum_groom>0.:
   # The haunches take weight before either forepaw lifts.
   body.position += Vector3(0,-.031,.031)*opossum_groom
   body.rotation.x += .22*opossum_groom
   rig.spine[0].rotation.x += .09*opossum_groom
   rig.spine[1].rotation.x -= .21*opossum_groom
   tail.rotation.x += .24*opossum_groom
   _support_opossum_tail(tail)
  var contacts := ground_stride.walk(animal,movement,delta,floor_probe,
   Vector4(opossum_front_float,opossum_rear_float,opossum_stroke,paddle_effort),shallow)
  if mode in ["LAND","WADE"]:opossum_touchdowns = contacts
  if swimming and opossum_front_float>.66:_sound_opossum_paddle(swim_advance,stroke.y)
  if opossum_groom>0.:_pose_opossum_groom(body,head,jaw,prior_groom)
  opossum_bedding.pose_bundle(_opossum_mouth(),ground_stride,bedding_probe)
  return
 ground_stride.release()
 for index in feet.size():
  var socket: Node3D = feet[index]
  var paw: Node3D = rig.paws[index]
  var fore := index%2==0
  var rest: Vector3 = pivots[socket].position
  paw.rotation = Vector3.ZERO
  paw.get_parent_node_3d().rotation = Vector3.ZERO
  var reach_on_descent := smoothstep(.54,.84,vault)*(1.0-landing)
  socket.position = rest+Vector3(0,.024*tuck+.025*gather+.015*landing,
   .024*tuck-.033*reach_on_descent if fore else -.032*tuck+.017*reach_on_descent)
  socket.rotation = Vector3((.31*tuck-.38*reach_on_descent) if fore else (-.29*tuck+.18*reach_on_descent),0,0)
  Land.pose_opossum_paw(paw,fore,.48*tuck+.78*reach_on_descent,maxf(.4*tuck,.4*reach_on_descent))

func _sound_opossum_paddle(advance: float, effort: float) -> void:
 if advance<=0. or advance>.30 or effort<.38:return
 var beat := 2.*(opossum_stroke-OPOSSUM_PADDLE_BEAT)
 var active := floori(beat)
 if active==floori(beat-2.*advance):return
 var palm: Node3D = rig.paws[2*posmod(active,2)]
 opossum_paddle_voice.global_position = palm.to_global(Vector3(0.,-.008,-.021))
 opossum_paddle_voice.pitch_scale = lerpf(.93,1.12,effort)
 opossum_paddle_voice.volume_db = lerpf(-33.,-24.,effort)
 opossum_paddle_voice.play()


func _pose_opossum_ears(delta: float, listening: Vector2, threat: float, swimming := 0.) -> void:
 for index in rig.ears.size():
  var ear: Node3D = rig.ears[index]
  var side := -1. if index==0 else 1.
  var attend := listening[index]*(1.-threat)
  var target := Vector3(.37*threat+.14*threat*float(index)-.15*attend+swimming,
   -.29*attend+.13*side*threat,side*(.16*threat+.055*attend))
  opossum_ear_pose[index] = opossum_ear_pose[index].move_toward(target,delta*6.2)
  ear.basis = Basis.from_euler(pivots[ear].rotation)*Basis.from_euler(opossum_ear_pose[index])

func _pose_opossum_sniff(body: Node3D, head: Node3D, floor_probe: Callable, prior: float) -> void:
 var elapsed := opossum_sniff_time
 var weight := smoothstep(0.,1.,opossum_sniff)
 # Lower the shoulders into the forefeet while the hindquarters stay high.
 body.position += Vector3(0,-.021,-.008)*weight
 body.rotation.x -= .10*weight
 rig.spine[0].rotation.x -= .08*weight
 rig.spine[1].rotation.x += .095*weight
 var sweep := sin((elapsed-.57)*TAU*.85)
 head.rotation.y += .28*sweep*weight
 head.rotation.x -= .33*weight
 var nose := _opossum_mouth()+Vector3(0,.021,-.004)
 var tip := head.to_global(nose)
 if floor_probe.is_valid():
  var size := head.global_basis.y.length()
  var hit: Dictionary = floor_probe.call(tip,size)
  if not hit.is_empty():
   var gap: float = hit.position.y+.027*size-tip.y
   # Aim the snout just above the leaves, including on sloped ground.
   head.rotation.x += clampf(atan2(gap,.135*size),-.26,.63)*weight
 for beat_time: float in OPOSSUM_SNIFF_BEATS:
  var age := elapsed-beat_time
  head.rotation.x -= .036*smoothstep(-.04,.024,age)*(1.-smoothstep(.065,.13,age))*weight
  if weight>.80 and prior<beat_time and elapsed>=beat_time:
   opossum_sniff_voice.global_position = head.to_global(nose)
   opossum_sniff_voice.pitch_scale = 1.06 if beat_time==OPOSSUM_SNIFF_BEATS[0] else .95
   opossum_sniff_voice.play()

func _pose_opossum_groom(body: Node3D, head: Node3D, jaw: Node3D, prior: float) -> void:
 var right := opossum_groom_time>=1.42
 var start := 1.43 if right else .19
 var elapsed := opossum_groom_time-start
 var side := 1. if right else -1.
 var lift := smoothstep(0.,.25,elapsed)*(1.-smoothstep(.87,1.18,elapsed))*opossum_groom
 var wipe := smoothstep(.41,.64,elapsed)*(1.-smoothstep(.67,.86,elapsed))
 var lick := smoothstep(.23,.29,elapsed)*(1.-smoothstep(.36,.42,elapsed))
 head.position += Vector3(0,.024,.038)*lift
 head.rotation = head.rotation.lerp(Vector3(lerpf(-.89,-.55,wipe),-.31*side,.10*side*wipe),lift)
 jaw.rotation.x -= .10*lick*lift
 if lift<=0.:return
 var leg := ground_stride.legs[2 if right else 0]
 var paw: Node3D = leg.palm
 var socket: Node3D = leg.socket
 var muzzle := _opossum_mouth()+Vector3(side*.023,.011,.012)
 var cheek := Vector3(side*.063,-.015,-.072)
 var face := head.transform*muzzle.lerp(cheek,wipe)
 # Bring the wrist up outside the fur with the digits angled inward.
 var hand := head.basis*Basis(Vector3.FORWARD,-.67*side)*Basis(Vector3.RIGHT,lerpf(.99,1.23,wipe))
 var fingertips := Vector3(0,-.010,-.041)
 var target := body.to_local(paw.global_position).lerp(face-hand*fingertips,lift)
 var floor_hand := body.global_basis.orthonormalized().transposed()*paw.global_basis.orthonormalized()
 socket.position += Vector3(.012*side,-.008,-.023)*lift
 GroundStride._solve(leg,target,floor_hand.slerp(hand,lift))
 leg.digits.rotation.x = -.17*lift
 leg.knuckles.rotation.x = -.27*lift
 leg.stance = false
 if prior<start+.61 and opossum_groom_time>=start+.61:
  opossum_groom_voice.global_position = paw.to_global(fingertips)
  opossum_groom_voice.pitch_scale = 1.05 if right else .95
  opossum_groom_voice.play()

# The tail hangs under gravity high on the trunk. At its base let the
# tip sweep out over the leaf litter instead of passing through the floor.
# The thick base trails the hips. The lighter tip curves around the
# side of the trunk and turns up, without carrying the animal's weight.
func _opossum_mouth() -> Vector3:
 return Vector3(0,-.076,-.151) if rig.has("skeleton") else Vector3(0,-.039,-.139)

func opossum_mouth_position() -> Vector3:
 return rig.head.to_global(_opossum_mouth())

func _pose_opossum_berry(remaining: float, body: Node3D, head: Node3D, jaw: Node3D) -> void:
 var elapsed := OPOSSUM_FEED_TIME-remaining
 var open := smoothstep(.25,.35,elapsed)*(1.-smoothstep(.407,.46,elapsed))
 var target := body.to_local(opossum_meal+Vector3.UP*(.013*global_basis.y.length()*open))
 var facing := -Vector2(target.x,target.z).normalized().y
 var reach := smoothstep(.055,.33,elapsed)*(1.-smoothstep(.466,.65,elapsed))*smoothstep(.55,.85,facing)
 var muzzle := _opossum_mouth()
 var offset := target-head.position
 var pitch := clampf(atan2(offset.y,Vector2(offset.x,offset.z).length()),-1.13,.39)
 var yaw := clampf(atan2(-offset.x,-offset.z),-.65,.65)
 var direction := Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
 var pose := Basis.looking_at(direction,Vector3.UP)*Basis.looking_at(muzzle.normalized(),Vector3.UP).inverse()
 var shift := offset-direction*muzzle.length()
 shift = shift.clamp(Vector3(-.027,-.028,-.034),Vector3(.027,.025,.054))
 head.position += shift*reach
 head.quaternion = head.quaternion.slerp(pose.get_rotation_quaternion(),reach)
 var sniff := smoothstep(.06,.12,elapsed)*(1.-smoothstep(.15,.26,elapsed))
 head.rotation.x -= .035*sniff*sin(elapsed*54.)
 var chew := 0.
 if opossum_chewing:
  var chewing := smoothstep(.47,.52,elapsed)*(1.-smoothstep(.78,.88,elapsed))
  chew = .13*chewing*pow(sin((elapsed-.47)*TAU*5.),2.)
  head.rotation.x += .055*chewing
 jaw.rotation.x = -(.26*open+chew)

func _hook_opossum_tail(tail: Node3D, probe: Callable, weight: float, pull: float) -> void:
 if ground_stride.transfer.is_empty() and not probe.is_valid():
  _support_opossum_tail(tail)
  return
 var size := animal.global_basis.x.length()
 var root_height := (tail.global_position.y-ground_stride.base_y)/size
 var low := 1.-smoothstep(.06,.36,root_height)
 # Ease the tail into the initial turn as the forepaws find the bark.
 var turn := lerpf(weight,smoothstep(0.,1.,weight),.65)
 var out := Vector3.ZERO
 if not ground_stride.transfer.is_empty():
  out = ground_stride.transfer.out.slide(Vector3.UP).normalized()
 var sideways := Vector3.UP.cross(out)
 var joint := tail
 var parent := tail.get_parent_node_3d().global_basis.orthonormalized()
 var relaxed := parent
 for index in rig.tail_links.size():
  var child: Node3D = rig.tail_links[index]
  var along: float = float(index)/(rig.tail_links.size()-1)
  var point := joint.global_position
  var normal := animal.global_basis.y.normalized()
  var distance := .05
  if not ground_stride.transfer.is_empty():
   var tree: Dictionary = ground_stride.transfer.tree
   var surface := WoodlandWorld.bark_point(tree,point,0.)
   var radial := WoodlandWorld.trunk_local_point(tree,surface)
   radial.y = 0.
   normal = tree.basis*radial.normalized()
   distance = (point-surface).dot(normal)/size
  elif probe.is_valid():
   var bark: Dictionary = probe.call(point)
   normal = bark.normal
   distance = (point-bark.position).dot(normal)/size
  var down := Vector3.DOWN.slide(normal).normalized()
  var arc := .06+2.14*smoothstep(.18,.995,along)+.09*pull*along
  # At the foot of the tree turn sideways earlier to clear the soil.
  var angle := ground_stride.trunk_angle()
  arc += lerpf(low*(1.56-.95*smoothstep(.12,.91,along)),PI-.18-.9*smoothstep(.18,.995,along),angle/PI)
  var clearance := lerpf(.035,.012,along)
  var inward := clampf((distance-clearance)/.109,-.38,.49)
  var direction := down.rotated(normal,arc)*sqrt(1.-inward*inward)-normal*inward
  var axis := child.position.normalized()
  relaxed *= joint.basis
  # Sweep across the ground at a steady angular rate as the hips turn.
  # A chord between nearly opposite headings snaps the tip past the feet.
  var dorsal := normal
  if weight<1. and ground_stride.transfer.get("headfirst",false):
   var t: float = ground_stride.transfer.time
   # Let the tip trail up the bark as the base rotates down. Unwind
   # sideways around the trunk before laying the tail on the ground.
   var free := smoothstep(.24,.88,t-.10*along)
   var sweep := sin(PI*free)
   var trail := direction.rotated(normal,.94*sweep)
   direction = (trail.slerp(relaxed*axis,free)-sideways*.25*sweep).normalized()
   var margin := lerpf(.12,.03,smoothstep(.77,1.,t))
   var limit := -tanh((distance-clearance)/margin)
   if direction.dot(normal)<limit:
    var tangent := direction.slide(normal)
    direction = tangent.normalized()*sqrt(1.-limit*limit)+normal*limit
   dorsal = animal.global_basis.y.normalized()
  elif weight<1.:
   var start := relaxed*axis
   var from := atan2(start.dot(sideways),maxf(.12,start.dot(out)))
   var to := atan2(direction.dot(sideways),direction.dot(out))
   if to<-.5:to+=TAU
   var yaw := lerpf(from,to,turn)
   var vertical := lerpf(start.y,direction.y,turn)
   direction = (out*cos(yaw)+sideways*sin(yaw))*sqrt(maxf(0.,1.-vertical*vertical))+Vector3.UP*vertical
   dorsal = Vector3.UP.slerp(normal,weight)
  var floor_y: float = ground_stride.base_y+(.021-.011*along)*size
  var min_y := clampf((floor_y-point.y)/(child.position.length()*size),-1.,.72)
  if direction.y<min_y:
   direction = direction.slide(Vector3.UP).normalized()*sqrt(1.-min_y*min_y)+Vector3.UP*min_y
  var bend := Basis.looking_at(direction,dorsal)*Basis.looking_at(axis,Vector3.UP).inverse()
  joint.basis = parent.inverse()*bend
  parent = bend
  joint = child

func _support_opossum_tail(tail: Node3D) -> void:
 if not is_finite(ground_stride.base_y):return
 var frame := tail.get_parent_node_3d().global_basis.orthonormalized()
 var end := tail.to_local(rig.tail_links[-1].global_position)
 var height := (tail.global_position.y-ground_stride.base_y)/animal.global_basis.x.length()
 var pitch := atan2(-frame.z.y,frame.y.y)+atan2(-end.y,end.z)
 var reach := Vector2(end.y,end.z).length()
 var drop := asin(clampf((height-.038)/reach,-.80,1.))
 tail.rotation.x = minf(tail.rotation.x,drop-pitch)

# Fold one forelimb first, tip over that shoulder, then draw the nose and
# feet into the belly. Rotate about the ribcage so the flank takes the load.
func _curl_opossum(amount: float) -> void:
 var body: Node3D = rig.body
 var head: Node3D = rig.head
 var tail: Node3D = rig.tail
 # Let the shoulder land before the muzzle folds into the chest.
 var push := opossum_recover*sin(amount*PI)
 var chin := smoothstep(.26+.08*opossum_recover,.98,amount)
 var fall := smoothstep(.13,.82,amount)
 var gather := smoothstep(.0,.52,amount)
 var on_side := 1.77
 var roll := on_side*fall
 var support_up := ground_mount.global_basis.y.normalized()
 var rest: Vector3 = pivots[body].position
 var center := rest.y+resting_y/animal.scale.y
 var support := lerpf(center,.095,gather)+.020*sin(fall*PI)-.005*push
 body.position = rest
 body.rotation = Vector3.ZERO
 var arch := smoothstep(.18,.96,amount)
 rig.spine[0].rotation.x = -.574*arch
 rig.spine[1].rotation.x = .578*arch
 animal.rotation.z = roll
 animal.position.y = (support-rest.y*cos(roll))*animal.scale.y
 animal.position.x = (.068*fall-rest.y*sin(roll))*animal.scale.x
 var imported := rig.has("skeleton")
 var tuck := Vector3(-.029,-.111,.030) if imported else Vector3(-.046,-.112,.039)
 head.position = pivots[head].position+tuck*chin
 tail.position = pivots[tail].position+Vector3(0,-.071,-.029)*arch
 # Rest the cheek beside the hands. On waking, close the mouth and
 # lift the nose first, with the haunches still resting on the ground.
 var local_up := body.global_basis.orthonormalized().transposed()*support_up
 var turn := Vector3(-2.17,-.85,.85) if imported else Vector3(-2.085,-.22,.81)
 var dip := smoothstep(.05,.24,amount)*(1.-smoothstep(.29,.53,amount))*(1.-opossum_recover)
 head.rotation = Vector3(-.095+.13*push-.14*dip,.12*push,0.)+turn*chin
 if imported:
  # The long muzzle turns toward the feet as the weight comes onto the
  # cheek. Allow the neck to yield where the lower ear meets the bank.
  head.rotation.z -= .24*sin(PI*chin)
  var ear := head.transform*Vector3(-.077,.081,-.028)
  head.position += local_up*maxf(.005-support-ear.dot(local_up),0.)
 # The jaw eases back after the fall. The tip droops toward the low cheek
 # and retracts before the forepaw pushes the chest off the ground.
 var jaw: Node3D = rig.jaw
 var gape := smoothstep(.37+.23*opossum_recover,.80,amount)
 jaw.rotation.x = -gape*(.53-.10*smoothstep(.80,1.,amount))
 var extension := smoothstep(.66,.97,amount)*(1.-smoothstep(.03,.54,opossum_recover))
 var tongue: MeshInstance3D = rig.tongue
 var gravity := jaw.global_basis.orthonormalized().transposed()*Vector3.DOWN
 var tongue_axis := Vector3.FORWARD+.38*extension*gravity.slide(Vector3.FORWARD)
 tongue.basis = Basis.looking_at(tongue_axis.normalized(),Vector3.UP)
 tongue.position = Vector3(0,.004,lerpf(-.063,-.099,extension))
 tongue.visible = extension>.015
 for index in ground_stride.legs.size():
  var leg := ground_stride.legs[index]
  var fold := smoothstep(.0 if leg.side<0 else .16,.66,amount)
  var socket: Node3D = leg.socket
  var target: Vector3 = leg.rest-rest
  # Stagger the wrists and ankles instead of closing all four sets of
  # claws on a single line underneath the muzzle.
  var tucked := Vector3(.027*leg.side-.034,-.178 if leg.hind else -.138,.046 if leg.hind else -.043)
  tucked.z += leg.side*(.011 if leg.hind else -.006)
  tucked.y -= leg.side*(.007 if leg.hind else .016)
  socket.position = leg.base+Vector3(0,-.042,-.030 if leg.hind else .043)*fold
  var hand := Basis(Vector3.RIGHT,(.29 if leg.hind else -1.22)*fold)*Basis(Vector3.UP,.39*leg.side*fold)
  target = target.lerp(tucked,fold)
  # Leave the lower pads down as the shoulder starts to tip.
  var brace := 0.
  if leg.side<0. and index<opossum_drop_anchors.size() and opossum_drop_anchors[index].is_finite():
   brace = (1.-opossum_recover)*(1.-smoothstep(.16,.40,amount))
   target = target.lerp(body.to_local(opossum_drop_anchors[index]),brace)
   hand = hand.slerp(Basis(Vector3.BACK,-roll),brace)
   fold *= 1.-brace
  # Reach the free forepaw down first. Stabilize the hands on the
  # support plane as the chest rolls up, then draw the hind feet under it.
  if opossum_recover>0.:
   var ready := .07 if leg.hind else .41 if leg.side>0. else .28
   var plant := opossum_recover*(1.-smoothstep(ready,ready+.37,amount))
   var foot := Basis(Vector3.UP,animal.rotation.y)*Vector3(leg.rest.x,leg.height,leg.rest.z)*animal.scale
   target = target.lerp(body.to_local(ground_mount.to_global(foot)),plant)
   if leg.hind:target += local_up*.024*sin(PI*plant)
   hand = hand.slerp(Basis(Vector3.BACK,-roll),plant)
   socket.position = socket.position.lerp(leg.base,plant)
   fold *= 1.-plant
  # During the tip the lower pair bears weight until the ribcage lands.
  var toe := hand*Vector3(0,-.018,-.047)
  var clearance := maxf(leg.height,.006-toe.dot(local_up))
  target += local_up*(1.-brace)*maxf(0.,clearance-support-target.dot(local_up))
  GroundStride._solve(leg,target,hand)
  leg.digits.rotation.x = (-.43 if leg.hind else -.66+.12*leg.side)*fold
  leg.knuckles.rotation.x = (-.91 if leg.hind else -1.12)*fold
  if leg.thumb:leg.thumb.rotation.y = -.51*leg.side*fold
 # Let each link fall to the ground before sweeping the tip in a loose hook.
 var wrap := smoothstep(.12,1.,amount)
 var joint := tail
 var parent := Basis.IDENTITY
 var relaxed := Basis.IDENTITY
 var up := local_up
 var lateral := up.cross(Vector3.BACK)
 var final_up := Vector3.UP.rotated(Vector3.BACK,-on_side)
 var contact := smoothstep(.14,.65,amount)
 for index in rig.tail_links.size():
  var child: Node3D = rig.tail_links[index]
  relaxed *= joint.basis
  var natural := relaxed*child.position.normalized()
  # Interpolate the unwrapped heading. The last joint passes pi, so
  # shortest-path interpolation would send just the tip the opposite way.
  var along: float = float(index)/(rig.tail_links.size()-1)
  var hook := 2.02+2.04*along
  var arc := lerpf(atan2(natural.dot(lateral),natural.z),hook,wrap)
  var direction := Vector3.BACK.rotated(up,arc)
  var height := ground_mount.to_local(joint.global_position).y/animal.scale.y
  # Spread the descent from the hip over several joints. Only the
  # tapered end lies fully on the ground in the finished curl.
  var span := maxf(child.position.length(),.122*(1.-along))
  var slope := clampf((.026-.016*along-height)/span,-.71,.71)
  var vertical := lerpf(natural.dot(up),slope,contact)
  direction = direction*sqrt(maxf(0.,1.-vertical*vertical))+up*vertical
  # Guide axial twist from the relaxed tail into the finished hook.
  # The source mesh doubles back near its tip, so aligning each link
  # from scratch can spin the skin even while the tip is moving slowly.
  var axis := child.position.normalized()
  var curled := Vector3.BACK.rotated(final_up,hook)
  var dorsal := Basis(Quaternion(axis,curled))*Vector3.UP.slide(axis).normalized()
  var twist := fposmod(final_up.signed_angle_to(dorsal,curled),TAU)
  var guide := Basis.looking_at(direction,up)*Basis.looking_at(axis,Vector3.UP).inverse()
  var bend := Basis(direction,twist*wrap)*guide
  joint.basis = parent.inverse()*bend
  parent = bend
  joint = child

func _animal_turn(frame: Basis, delta: float) -> float:
 var heading := atan2(-frame.z.x,-frame.z.z)
 var turn := 0.0
 if is_finite(last_animal_heading):
  turn = clampf(-angle_difference(last_animal_heading,heading)/maxf(delta,.001)*.34,-1.0,1.0)
 last_animal_heading = heading
 return turn

static func _wildlife_action(remaining: float, duration: float, edge: float = .12) -> float:
 return smoothstep(0.0,edge,remaining)*smoothstep(0.0,edge,duration-remaining)

func _waterline_height() -> float:
 return float(swim_tuning.draft)+surface_offset-float(swim_tuning.waterline)*animal.scale.y

func _pose_muskrat(swimming: bool, movement: Vector3, stroke: Vector3, delta: float) -> void:
 muskrat_swim_blend=move_toward(muskrat_swim_blend,float(swimming),delta*5.0)
 var effort := maxf(stroke.y,minf(absf(movement.y)*1.65,1.0)) if swimming else 0.0
 paddle_effort=move_toward(paddle_effort,effort,delta*6.0)
 var blend := muskrat_swim_blend
 var angle := stroke.x*TAU
 animal.position.y=lerpf(animal.position.y,_waterline_height()+.004*cos(2.0*angle)*paddle_effort,blend)
 animal.rotation.z=lerpf(animal.rotation.z,.036*sin(angle)*paddle_effort,blend)
 var head: Node3D = rig.head
 var climb_pitch := clampf(movement.y*.34,-.15,.21)
 head.rotation.x=lerpf(head.rotation.x,.08+climb_pitch,blend)
 var tail: Node3D = rig.tail
 var drift := (animal.global_basis.orthonormalized().transposed()*movement).x
 # The tail trails the path through turns, with a small sweep rather than a power stroke.
 var rudder := clampf(-drift*.59,-.54,.54)+.084*sin(angle-.6)*paddle_effort
 tail.rotation=tail.rotation.lerp(Vector3(.087,rudder,0.0),blend)
 for index in feet.size():
  var leg: Node3D = feet[index]
  var rest: Dictionary = pivots[leg]
  var side := signf(leg.position.x)
  if index%2==0:
   # Forepaws fold toward the chin and extend again while wading out.
   var tucked := Vector3(1.04,-side*.22,-side*.13)
   leg.rotation=leg.rotation.lerp(Vector3(rest.rotation)+tucked,blend)
   leg.position=Vector3(rest.position)+Vector3(-side*.035,.011,-.026)*blend
  else:
   var kick := angle+(PI if side>0.0 else 0.0)
   var recovery := maxf(-sin(kick),0.0)*paddle_effort
   var pitch := .23+.88*cos(kick)*paddle_effort
   leg.rotation=leg.rotation.lerp(Vector3(rest.rotation)+Vector3(pitch,-side*.10,side*(.08+.28*recovery)),blend)
   leg.position=Vector3(rest.position)+Vector3(0,.023*recovery,0)*blend

func _pose_aquatic(swimming: bool, stroke: Vector3, delta: float, feed: float, call: float, shake: float) -> void:
 var surface := surface_swimmer()
 if surface:
  var neck: Node3D = rig.neck
  neck.rotation = pivots[neck].rotation
  # The neck extends toward the food while the head levels the bill.
  var grazing: bool = profile.id==&"Goose"
  neck.rotation.x -= (1.32 if grazing else 1.29)*feed+.16*call
  rig.head.rotation.x += (.41 if grazing else .9)*feed
  if swimming:
   neck.rotation.x -= float(swim_tuning.reach)*stroke.z
 if not swimming:
  paddle_effort=0.0
  for foot: Node3D in feet:foot.position=pivots[foot].position
  return
 var phase_angle := stroke.x*TAU
 var target_effort := stroke.y
 paddle_effort=move_toward(paddle_effort,target_effort,delta*5.0)
 animal.position.y = _waterline_height()
 animal.position.y += .005*cos(beat)+.010*cos(phase_angle*2.0)*paddle_effort
 animal.rotation.z = .034*sin(phase_angle)*paddle_effort*(1.0-stroke.z)+.065*sin(beat*9.0)*shake
 if surface:
  animal.rotation.x = -float(swim_tuning.tip)*stroke.z+.040*cos(phase_angle*2.0)*paddle_effort
  for index in feet.size():
   var foot: Node3D = feet[index]
   var angle := phase_angle+float(index)*PI
   var reach := cos(angle)*paddle_effort+.23*cos(beat*2.0+float(index)*PI)*stroke.z
   var recovery := maxf(-sin(angle),0.0)*paddle_effort
   foot.position = pivots[foot].position+Vector3(0,.026*recovery,-.047*reach-.058*stroke.z)
   foot.rotation = pivots[foot].rotation+Vector3(.62*reach-.24*stroke.z,0,.48*recovery*signf(foot.position.x))

func _heron_neck(tuck: float) -> void:
 var neck: Node3D = rig.neck
 var head: Node3D = rig.head
 var curve := Vector3(1.0,1.0-.64*tuck,1.0-.30*tuck)
 neck.position = pivots[neck].position+Vector3(0,-.032*tuck,.047*tuck)
 neck.rotation = pivots[neck].rotation+Vector3(.94*tuck,0,0)
 rig.neck_mesh.scale = curve
 head.position = pivots[head].position*curve
 head.rotation.x -= .90*tuck

func _jointed_leg(leg: Dictionary, angle: float, stride: float, flying: bool, flare: float) -> void:
 var foot: Node3D = leg.get("sole",leg.get("hoof"))
 var base: Vector3 = pivots[foot].position
 var hip: Vector3 = leg.hip
 var destination := base+Vector3(0,maxf(0,cos(angle))*.12*stride,sin(angle)*.21*stride)
 if flying:
  var trail := Vector3(base.x,lerpf(base.y,hip.y,.66),hip.z+.53)
  destination = trail.lerp(base+Vector3(0,.025,-.045),flare)
 foot.rotation.x = float(pivots[foot].rotation.x)+(lerpf(1.13,.12,flare) if flying else 0.0)
 var knee := hip.lerp(destination,.50)+Vector3(0,0,.06+.045*stride)
 var upper: MeshInstance3D = leg.get("upper",leg.get("thigh"))
 var lower: MeshInstance3D = leg.get("lower",leg.get("shank"))
 _segment(upper,hip,knee)
 _segment(lower,knee,destination)
 foot.position = destination

func _segment(mesh: MeshInstance3D, from: Vector3, to: Vector3) -> void:
 var axis := to-from
 mesh.position = from.lerp(to,.50)
 mesh.scale.y = axis.length()+mesh.scale.x*.45
 mesh.quaternion = Quaternion(Vector3.UP,axis.normalized())

func _snake(cycle: float, moving: float, show_tongue: bool) -> void:
 var spine: Skeleton3D = rig.spine
 var track := PackedVector3Array()
 for index in spine.get_bone_count():
  var t := float(index)/(spine.get_bone_count()-1)
  var sideways := sin(t*8.8-cycle)*(.12+.08*moving)*sin(t*1.85)
  track.append(Vector3(sideways,lerpf(.008,-.012,t),t*1.28))
 for index in track.size():
  var ahead := track[maxi(0,index-1)]-track[mini(index+1,track.size()-1)]
  spine.set_bone_pose_position(index,track[index])
  spine.set_bone_pose_rotation(index,Basis.looking_at(ahead,Vector3.UP).get_rotation_quaternion())
 rig.head.position = track[0]
 rig.head.basis = Basis.looking_at(track[0]-track[1],Vector3.UP)
 rig.tongue.visible = show_tongue
