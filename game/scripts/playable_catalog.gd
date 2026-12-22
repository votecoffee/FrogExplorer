extends RefCounted
## Stable, append-only order. An absent optional download never renumbers a save or LAN slot.
const Profiles = preload("res://scripts/woodland_npc_profiles.gd")
const Models = preload("res://scripts/woodland_downloaded_model.gd")
const Birds = preload("res://scripts/woodland_bird_calls.gd")
const Songs = preload("res://scripts/woodland_hopping_bird_calls.gd")
const Mammals = preload("res://scripts/woodland_mammal_calls.gd")
const Insects = preload("res://scripts/woodland_insect_sounds.gd")
const Fish = preload("res://scripts/woodland_fish_activity.gd")
const InsectFlight = preload("res://scripts/woodland_insect_flight.gd")
const Dabble = preload("res://scripts/woodland_waterfowl_feeding.gd")
const CraneMotion := preload("res://scripts/woodland_crane_motion.gd")
const PlantFeeder := preload("res://scripts/woodland_plant_feeder.gd")
const MantisMotion := preload("res://scripts/woodland_mantis_motion.gd")
const OrbSpider := preload("res://scripts/woodland_orb_spider_motion.gd")
const CicadaMotion := preload("res://scripts/woodland_cicada_motion.gd")
const MouseMotion := preload("res://scripts/woodland_field_mouse_motion.gd")
const SquirrelMotion := preload("res://scripts/woodland_squirrel_motion.gd")
const FalconPerch := preload("res://scripts/woodland_falcon_perch.gd")
const OwlMotion := preload("res://scripts/woodland_owl_motion.gd")

# Source, ground speed multiplier, sound, feeding action, gesture. Wing cadence
# is in Hz. Small insects have a slower visible stroke than their audible buzz.
const LAND := {
 "red-squirrel":[1.62,"Trill","Turn spruce cone","Flick tail"],
 "fox-squirrel":[1.54,"Chatter","Gnaw acorn","Check behind"],
 "field-mouse":[1.35,"Squeak","Nibble seeds","Stand alert"],
 "groundhog":[1.02,"Whistle","Crop grass","Lookout"],
 "north-american-beaver":[.92,"Gnaw","Strip bark","Slap tail"],
 "north-american-porcupine":[.72,"Chatter teeth","Browse","Rattle quills"],
 Models.MustelidMotion.MartenHunt.SOURCE:[1.69,"Chatter","Pounce in the litter","Arch back"],
 "american-mink":[1.55,"Chitter","Probe bank","Look around"],
 "river-otter":[1.29,"Chirp","Bite","Roll"],
 "raccoon":[1.07,"Chitter","Probe","Feel with forepaws"],
 "striped-skunk":[1.0,"Hiss","Dig for grubs","Stamp forefeet"],
 "bobcat":[1.63,"Growl","Sniff","Stalk"],
 "canada-lynx":[1.65,"Yowl","Sniff","Stalk"],
 "black-bear":[1.42,"Huff","Eat berries","Stand and sniff"],
 "red-fox":[1.72,"Bark","Sniff","Listen for prey"],
 "wild-coyote":[1.81,"Yip","Sniff","Listen"],
 "wolf":[1.86,"Howl","Sniff","Scent the air"],
 "caribou":[1.63,"Hoof clicks","Graze","Paw ground"],
 "elk-bull":[1.69,"Bugle","Graze","Tilt antlers"],
 "bull-moose":[1.48,"Grunt","Browse","Shake head"],
}
const FLIERS := {
 "american-kestrel":[.84,"Klee","Grip and peck","Mantle",5.6],
 "bald-eagle":[1.1,"Whistle","Tear food","Spread wings",2.6],
 "barn-owl":[.78,"Screech","Take prey","Turn head",3.45],
 "eastern-screech-owl":[.86,"Trill","Tear food","Turn head",4.65],
 "peregrine-falcon":[.95,"Kak","Grip and pluck","Mantle",4.8],
 "flying-red-tailed-hawk":[1.1,"Scream","Tear food","Bank",3.1],
 "barn-swallow":[.82,"Twitter","Snap at insects","Dip",7.7],
 "hovering-hummingbird":[.64,"Hum","Sip nectar","Hover",12.5],
 "black-crow":[1.1,"Caw","Peck","Spread wings",4.6],
 "blue-jay":[.96,"Jay call","Cache an acorn","Cock head",5.9],
 "eastern-bluebird":[.92,"Warble","Peck","Cock head",7.6],
 "house-sparrow":[.97,"Chirp","Peck","Cock head",9.4],
 Models.GroundBirdMotion.CARDINAL:[.96,"Whistle","Crack seed","Raise crest and chip",7.3],
 "pileated-woodpecker":[.91,"Drum","Drive bill","Listen",5.8],
 "red-headed-woodpecker":[.88,"Drum","Drive bill","Listen",7.1],
 "sandhill-crane":[1.29,"Rattle","Probe","Wing bow",2.2],
 "quail":[1.33,"Call","Peck","Dust bath",9.7],
 "white-swan":[1.1,"Hiss","Graze","Arch wings",3.1],
 "wood-duck":[1.03,"Whistle","Skim","Shake feathers",6.5],
}
const REPTILES := {
 "diamondback-rattlesnake":[.68,"Rattle","Swallow","Raise head"],
}
const SWIMMERS := {
 "largemouth-bass":[.33,"Splash","Strike","Flick tail"],
 "channel-catfish":[.28,"Rasp","Search bottom","Fan fins"],
 "rainbow-trout":[.35,"Plip","Sip","Flash flank"],
 "common-sturgeon":[.25,"Splash","Sift bottom","Roll"],
 "northern-pike":[.42,"Swirl","Ambush strike","Hold an S-bend"],
}
const SMALL := {
 "acorn-weevil":[.53,"Tap","Drill","Sweep snout"],
 "aedes-dengue-mosquito":[.59,"Buzz","Probe","Dart",12.],
 "aphid":[.28,"Kick","Sip sap","Raise hind leg"],
 "black-garden-ant":[.75,"Foot taps","Probe","Sweep antennae"],
 "cicada":[.43,"Buzz","Sip sap","Flex wings",13.2],
 "common-earthworm":[.32,"Soil rustle","Probe soil","Contract"],
 "common-housefly":[.73,"Buzz","Taste","Groom head and forelegs",13.],
 "garden-orb-weaver-spider":[.56,"Pluck silk","Bite","Tug line"],
 "garden-snail":[.19,"Rasp","Graze","Retract"],
 "green-grasshopper":[.86,"Chirp","Chew","Rub legs"],
 "green-katydid":[.73,"Chirp","Chew","Rub wings"],
 "green-praying-mantis":[.57,"Foot taps","Strike","Clean forelegs"],
 "honey-bee":[.67,"Buzz","Sip nectar","Waggle",11.5],
 "house-cricket":[.92,"Chirp","Chew","Rub wings"],
 "jewel-beetle":[.53,"Foot taps","Nibble leaves","Tuck legs and antennae",10.],
 "luna-moth":[.51,"Wing rustle","Warm wings","Fan wings",6.9],
 "red-ladybug":[.56,"Foot taps","Bite","Lift wing covers",10.5],
 "swallowtail-butterfly":[.58,"Wing rustle","Sip nectar","Fan wings",6.2],
 "wolf-spider":[1.17,"Drum","Bite","Raise forelegs"],
}
const ALTERNATES := {"elk-bull":"cow-elk","bull-moose":"cow-moose"}
const CLIMBERS := ["red-squirrel","fox-squirrel","field-mouse","pine-marten","raccoon","black-bear",
 "north-american-porcupine","bobcat","pileated-woodpecker","red-headed-woodpecker"]
const DIVERS := ["american-mink","river-otter","north-american-beaver"]

# Share forage patches between animals with similar diets. Scores remain per player species.
static func _diet(id: String) -> StringName:
 if SWIMMERS.has(id) or id=="river-otter":return &"Aquatic"
 match id:
  "fox-squirrel","blue-jay","acorn-weevil":return &"BankSquirrel"
  "red-squirrel":return &"Cone"
  "field-mouse","house-sparrow","red-cardinal","quail","black-garden-ant":return &"Chickadee"
  "wolf","wild-coyote","bobcat","canada-lynx","pine-marten","red-fox","american-mink","diamondback-rattlesnake", \
  "american-kestrel","bald-eagle","barn-owl","eastern-screech-owl","peregrine-falcon","flying-red-tailed-hawk":return &"Scraps"
  "north-american-beaver","north-american-porcupine","cicada","aphid":return &"Bark"
  "jewel-beetle":return &"WhiteTailedDeer"
  "groundhog","elk-bull","bull-moose","caribou","green-grasshopper","green-katydid","garden-snail","house-cricket":return &"Goose"
  "wood-duck","white-swan":return &"Duck"
  "hovering-hummingbird","honey-bee","swallowtail-butterfly",InsectFlight.MONARCH,"aedes-dengue-mosquito":return &"Nectar"
  "black-bear","raccoon","black-crow","common-housefly":return &"Opossum"
  "common-earthworm":return &"Litter"
  "luna-moth",InsectFlight.CECROPIA:return &""
 return &"Grubs"

static func entries() -> Array:
 var result := []
 # Keep optional additions after previous roster slots for saved players and LAN peers.
 var groups := [["Mammal",LAND],["Bird",FLIERS],["Fish",SWIMMERS],["Invertebrate",SMALL],
  ["Reptile",REPTILES],["Bird",{"robin":[.91,"Sing","Pull earthworm","Look for worms",7.3]}],
  ["Invertebrate",{InsectFlight.CECROPIA:[.57,"Wing rustle","Warm flight muscles","Fan wings",7.55]}],
  ["Invertebrate",{InsectFlight.MONARCH:[.58,"Wing rustle","Sip nectar","Bask",8.55]}]]
 for category: Array in groups:
  var group: String = category[0]
  var types: Dictionary = category[1]
  for id: String in types:
   var actions: Array = types[id]
   var source := id
   if ALTERNATES.has(id) and not available(id):source = ALTERNATES[id]
   var profile := Profiles.profile(source)
   var span := float(profile.span)
   var climb := id in CLIMBERS or (group=="Invertebrate" and id!="common-earthworm")
   var flight := actions.size()==5
   var fish := group=="Fish"
   var dive := fish or id in DIVERS
   var dabble := Dabble.PROFILES.has(id)
   var swimming := "dabble" if dabble else "dive" if dive else "none" if flight else "surface"
   var brace := group=="Reptile" or (group=="Invertebrate" and not profile.has("hop"))
   var primary := "flight" if flight else "burst" if fish else "brace" if brace else "bound"
   var controls := {"x":primary,"climb":climb,"swim":swimming,"voice":source,"call":actions[1],
    "feed":actions[2],"feed_time":1.52 if profile.motion==Models.NIBBLE else .72,
    "gestures":[["Wildlife_Display",1.18,actions[3]]],
    "diet":_diet(id)}
   # Keep the real aspect ratio, with a readable minimum size at the default camera distance.
   if id==Models.CanidGait.FoxPounce.SOURCE:controls.primary = "Pounce / Jump"
   if id==Models.ForagerMotion.RaccoonProbe.SOURCE:
    controls.gestures[0][1] = Models.ForagerMotion.RaccoonProbe.SEARCH_TIME
   if id=="groundhog":controls.gestures[0][1] = Models.ForagerMotion.GroundhogLookout.TIME
   if id==Models.ForagerMotion.Quills.SOURCE:controls.gestures[0][1] = Models.ForagerMotion.Quills.TIME
   if id==Models.ForagerMotion.BEAR:controls.gestures[0][1] = Models.ForagerMotion.BearStand.TIME
   if id==Models.FelineMotion.LYNX:
    controls.gestures.append(["Wildlife_Listen",Models.FelineMotion.LISTEN_TIME,"Listen"])
   if id==InsectFlight.FLY:controls.gestures[0][1] = InsectFlight.FlyGrooming.TIME
   if id==InsectFlight.BEE:
    controls.gestures.append([InsectFlight.HoneyPollen.ACTION,InsectFlight.HoneyPollen.TIME,"Pack pollen in flight"])
   if id==Models.GroundBirdMotion.QUAIL:controls.gestures[0][1] = Models.GroundBirdMotion.QuailDust.TIME
   if id==Models.GroundBirdMotion.CARDINAL:controls.gestures[0][1] = Models.GroundBirdMotion.CardinalDisplay.TIME
   if id==Models.GroundBirdMotion.BLUEBIRD:
    var preen := Models.GroundBirdMotion.BluebirdPreen
    controls.gestures.append([preen.ACTION,preen.TIME,"Preen shoulder"])
   if id==CraneMotion.SOURCE:controls.gestures[0][1] = CraneMotion.BOW_TIME
   if id==InsectFlight.MOTH:controls.feed_time = InsectFlight.LUNA_WARM_TIME
   if id==InsectFlight.CECROPIA:controls.feed_time = InsectFlight.CecropiaMotion.WARM_TIME
   if id==InsectFlight.MONARCH:controls.feed_time = 1.13
   if id==CraneMotion.SOURCE:controls.feed_time = CraneMotion.FEED_TIME
   if id==Models.MustelidMotion.MinkBankProbe.SOURCE:controls.feed_time = Models.MustelidMotion.MinkBankProbe.TIME
   if id==Models.MustelidMotion.MartenHunt.SOURCE:controls.feed_time = Models.MustelidMotion.MartenHunt.TIME
   if id==Fish.Swim.BASS:controls.feed_time = Fish.Swim.BASS_FEED_TIME
   if id==Fish.Swim.PikeStrike.SOURCE:controls.feed_time = Fish.Swim.PikeStrike.TIME
   if id==Fish.Swim.Sturgeon.SOURCE:controls.feed_time = Fish.Swim.Sturgeon.FEED_TIME
   if id==Models.Diamondback.SOURCE:controls.feed_time = Models.Diamondback.FEED_TIME
   if id==Models.SoilMotion.SNAIL:controls.feed_time = Models.SoilMotion.SNAIL_MEAL
   if id==PlantFeeder.WEEVIL:controls.feed_time = PlantFeeder.WEEVIL_MEAL
   if id==PlantFeeder.APHID:controls.feed_time = PlantFeeder.APHID_MEAL
   if id==MantisMotion.SOURCE:
    controls.feed_time = MantisMotion.FEED_TIME
    controls.gestures[0][1] = MantisMotion.GROOM_TIME
   if id==OrbSpider.SOURCE:controls.feed_time = OrbSpider.FEED_TIME
   if id==CicadaMotion.SOURCE:controls.feed_time = CicadaMotion.FEED_TIME
   if id==MouseMotion.SOURCE:controls.feed_time = MouseMotion.FEED_TIME
   if FalconPerch.FITS.has(source):controls.feed_time = FalconPerch.FEED_TIME
   if OwlMotion.FITS.has(source):controls.feed_time = OwlMotion.FEED_TIME
   if source==OwlMotion.SCREECH:
    controls.gestures.append([OwlMotion.CONCEAL_ACTION,OwlMotion.CONCEAL_TIME,"Camouflage stance"])
   if Models.GroundBirdMotion.FITS.has(source):controls.feed_time = .92
   if source==Models.GroundBirdMotion.ROBIN:controls.feed_time = Models.GroundBirdMotion.ROBIN_FEED_TIME
   if source==Models.GroundBirdMotion.JAY:controls.feed_time = Models.GroundBirdMotion.JayCache.TIME
   if Models.WoodpeckerMotion.FITS.has(id):controls.feed_time = Models.WoodpeckerMotion.FEED_TIME
   if Models.CervidMotion.FITS.has(source):controls.feed_time = 2.06
   if Models.ForagerMotion.FITS.has(source):
    var skunk := Models.ForagerMotion.SkunkGrubbing
    controls.feed_time = skunk.TIME if source==skunk.SOURCE else 1.35
   var scale_factor := clampf(span,.16,.88)/span
   var size := span*scale_factor
   controls.reach = clampf(size*.40,.076,.44)
   var kind := &"cecropia-moth" if id==InsectFlight.CECROPIA else StringName(id)
   if id==InsectFlight.MONARCH:kind = &"monarch-butterfly"
   var entry := {"id":kind,"source":source,"title":profile.title,"speed":actions[0],
    "group":group,"scale":scale_factor,"climbs":climb,"controls":controls,"aquatic":{}}
   if swimming!="none":
    var draft := clampf(size*.20,.04,.14)
    entry.aquatic = {"speed":clampf(float(profile.speed)*1.9,.48,1.6),"accel":3.,"drag":2.4,
     "draft":draft,"waterline":0. if dabble or fish else span*.21,
     "cycle":clampf(size*.62,.16,.58),"surface_only":swimming=="surface"}
    if fish:
     var fit: Dictionary = Fish.Swim.FITS[id]
     var motion: Vector3 = fit.swim
     entry.aquatic.waterline = span*fit.waterline
     entry.aquatic.speed = motion.x
     entry.aquatic.accel = motion.y
     entry.aquatic.drag = motion.z
    if Models.CanidGait.FITS.has(id):
     entry.aquatic.waterline = span*Models.CanidGait.FITS[id].waterline
    if Models.MustelidMotion.FITS.has(id):
     entry.aquatic.waterline = span*Models.MustelidMotion.FITS[id].waterline
    if Models.FelineMotion.FITS.has(id):
     entry.aquatic.waterline = span*Models.FelineMotion.FITS[id].waterline
    if Models.CervidMotion.FITS.has(source):
     entry.aquatic.waterline = span*Models.CervidMotion.FITS[source].waterline
    if Models.ForagerMotion.FITS.has(source):
     entry.aquatic.waterline = span*Models.ForagerMotion.FITS[source].waterline
    if dabble:
     entry.aquatic.tip = Dabble.PROFILES[id].pitch
     entry.aquatic.reach = Dabble.PROFILES[id].bend
    if dive and not fish:entry.aquatic.speed = 1.25
    if id=="north-american-beaver":entry.aquatic.waterline = .238*span
   if flight:
    var small := group=="Invertebrate"
    var hover: bool = profile.behavior==Profiles.Behavior.HOVER
    entry.flight = {"cruise":1.65 if small else clampf(2.6+span,2.7,4.5),
     "accel":6.2 if small else 5.1,"climb":1.45 if small else 2.1,
     "sink":.0 if hover else .28,"launch":.30,"beat":actions[4]}
    if InsectFlight.FITS.has(id):
     var flight_fit: Dictionary = InsectFlight.FITS[id]
     entry.flight.cruise = flight_fit.cruise
     entry.flight.accel = flight_fit.accel
     entry.flight.sink = flight_fit.sink
     entry.flight.beat = flight_fit.cadence
    if Models.SmallBirdFlight.FITS.has(source):
     entry.flight.beat = Models.SmallBirdFlight.FITS[source].cadence
     controls.feed_time = .64 if source==Models.SmallBirdFlight.SWALLOW else .92
   result.append(entry)
 return result

static func available(source: String) -> bool:
 return ResourceLoader.exists(Models.DIRECTORY+source+".glb","PackedScene")

static func voice(source: String) -> AudioStream:
 var cue: AudioStreamWAV
 if Birds.CALLS.has(source):
  var spec: Dictionary = Birds.CALLS[source]
  cue = Birds.synthesize_hum(spec.wing_hz) if spec.has("wing_hz") else Birds.synthesize(spec,hash(source))
 elif Songs.PROFILES.has(source):
  cue = Songs._make_stream(source,"contact")
 elif source==SquirrelMotion.Fit.FOX:
  cue = Birds.synthesize(SquirrelMotion.FOX_CHATTER,hash(source))
 elif Mammals.PROFILES.has(source):
  cue = Mammals.call_audio(source)
 elif Insects.PROFILES.has(source):
  cue = Insects._synthesize(source)
 elif source==Fish.Swim.Catfish.SOURCE:
  cue = Fish.Swim.Catfish.sound()
 elif Fish.PROFILES.has(source):
  var fish: Dictionary = Fish.PROFILES[source]
  cue = fish.stream.duplicate()
  cue.mix_rate = roundi(cue.mix_rate*float(fish.rate))
 elif source==Models.Diamondback.SOURCE:
  cue = Models.Diamondback.rattle_sound()
 elif source==Models.CervidMotion.CARIBOU:
  cue = Models.CervidMotion.make_caribou_contact()
 elif Models.WoodpeckerMotion.FITS.has(source):
  cue = Models.WoodpeckerMotion.program(source,Models.WoodpeckerMotion.DRUM).stream
 else:
  return null
 if source==OrbSpider.SOURCE:
  var local := PackedByteArray()
  local.resize(roundi(Insects.ORB_PLUCK_LEAD*cue.mix_rate)*2)
  local.append_array(cue.data)
  cue.data = local
 if cue.loop_mode!=AudioStreamWAV.LOOP_DISABLED:
  # Fade the edge of a single buzz without modifying the ambient loop.
  cue.loop_mode = AudioStreamWAV.LOOP_DISABLED
  var pcm := cue.data
  var samples := pcm.size() >> 1
  for i in mini(480,samples >> 1):
   for n in [i,samples-1-i]:
    pcm.encode_s16(n*2,roundi(pcm.decode_s16(n*2)*smoothstep(0.,480.,i)))
  cue.data = pcm
 elif source==MouseMotion.SOURCE:
  # Keep the three original squeaks as a single phrase with time for the
  # mouth to close after the last note.
  var padded := cue.data
  padded.resize(roundi(.225*cue.mix_rate)*2)
  cue.data = padded
 elif cue.get_length()<.20:
  # Group short contacts into a drum, footfall or wingbeat phrase.
  var original := cue.data
  var phrase := PackedByteArray()
  var spacing := Insects.CONTACT_PHRASE_SPACING
  var count := maxi(original.size() >> 1,roundi(spacing*cue.mix_rate))
  for i in 3:
   phrase.append_array(original)
   phrase.resize((i+1)*count*2)
  cue.data = phrase
 return cue
