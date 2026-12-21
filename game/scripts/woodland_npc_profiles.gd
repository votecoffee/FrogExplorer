extends RefCounted

const Models := preload("res://scripts/woodland_downloaded_model.gd")
enum Behavior { WALK, HOP, FEED, PERCH, PECK, HOST, WEB, FLIGHT, HOVER, GLIDE, FISH, SURFACE, DIVE, WADE }

# Values are display name, modeled span in meters, behavior, mesh pose, speed and roaming radius.
# Optional overrides fit the contact point and forward direction of the original mesh.
const PROFILES := {
 "acorn-weevil": ["Acorn weevil",.027,Behavior.WALK,Models.CRAWL,.018,.16],
 "aedes-dengue-mosquito": ["Mosquito",.021,Behavior.HOVER,Models.AERIAL,2.3,.21,{"sweep":.12}],
 "american-kestrel": ["American kestrel",.32,Behavior.PERCH,Models.BODY,0,0,{"anchor":Vector3(.5,.047,.39)}],
 "american-mink": ["American mink",.58,Behavior.WALK,Models.WALK,.68,2.2],
 "aphid": ["Aphid",.018,Behavior.HOST,Models.CRAWL,0,0,{"anchor":Vector3(.5,0,.46)}],
 "atlas-moth": ["Cecropia moth",.145,Behavior.FLIGHT,Models.WINGS,1.18,.94,{"anchor":Vector3(.5,.5,.5),"rotation":Models.DORSAL_FRONT}],
 "bald-eagle": ["Bald eagle",.83,Behavior.PERCH,Models.BODY,0,0,{"anchor":Vector3(.5,0,.29)}],
 "barn-owl": ["Barn owl",.38,Behavior.PERCH,Models.BODY,0,0,{"anchor":Vector3(.5,.221,.317)}],
 "barn-swallow": ["Barn swallow",.34,Behavior.FLIGHT,Models.AERIAL,.85,6.0],
 "black-bear": ["American black bear",1.68,Behavior.WALK,Models.WALK,.74,5.5],
 "black-crow": ["Crow",.47,Behavior.WALK,Models.BODY,.82,1.6,{"hop":.084,"hop_speed":1.12}],
 "black-garden-ant": ["Ant",.021,Behavior.WALK,Models.CRAWL,.045,.26],
 "blue-morpho-butterfly": ["Monarch butterfly",.098,Behavior.HOVER,Models.WINGS,1.44,1.02,{"anchor":Vector3(.5,.5,.5),"rotation":Models.DORSAL_FRONT}],
 "blue-jay": ["Blue jay",.32,Behavior.HOP,Models.BODY,.92,1.0,{"hop":.087,"anchor":Vector3(.5,.147,.5)}],
 "bobcat": ["Bobcat",.84,Behavior.WALK,Models.WALK,.69,4.0],
 "bull-moose": ["Moose",2.41,Behavior.WALK,Models.WALK,.82,5.5],
 "canada-goose": ["Canada goose",.95,Behavior.SURFACE,Models.WATERFOWL,.62,3.7,{"anchor":Vector3(.5,.27,.47)}],
 "canada-lynx": ["Canada lynx",.91,Behavior.WALK,Models.WALK,.59,3.9],
 "caribou": ["Caribou",2.18,Behavior.WALK,Models.CARIBOU,.78,5.3],
 "channel-catfish": ["Channel catfish",.72,Behavior.FISH,Models.FISH,.44,4.6,{"depth":0.0}],
 "cicada": ["Cicada",.047,Behavior.HOST,Models.CRAWL,0,0],
 "common-earthworm": ["Earthworm",.069,Behavior.WALK,Models.WORM,.019,.18],
 "common-kingfisher": ["Belted kingfisher",.39,Behavior.PERCH,Models.BODY,0.,0.,{"anchor":Vector3(.5,.169,.49)}],
 "common-housefly": ["Fly",.050,Behavior.HOVER,Models.AERIAL,2.6,.38,{"anchor":Vector3(.5,.31,.49),"sweep":.40}],
 "common-sturgeon": ["Sturgeon",.91,Behavior.FISH,Models.FISH,.44,5.3,{"depth":0.0}],
 "cow-elk": ["Elk",1.93,Behavior.WALK,Models.WALK,.82,4.9],
 "cow-moose": ["Moose",2.26,Behavior.WALK,Models.WALK,.78,4.8],
 "diamondback-rattlesnake": ["Eastern diamondback rattlesnake",.46,Behavior.WALK,Models.SNAKE,.27,1.24],
 "eastern-bluebird": ["Eastern bluebird",.21,Behavior.HOP,Models.BODY,.81,1.2,{"hop":.054,"hop_stride":.19}],
 "eastern-screech-owl": ["Eastern screech owl",.24,Behavior.PERCH,Models.BODY,0,0,{"anchor":Vector3(.5,.07,.40)}],
 "elk-bull": ["Elk",2.06,Behavior.WALK,Models.WALK,.90,5.7],
 "field-mouse": ["Field mouse",.119,Behavior.WALK,Models.WALK,.31,.8],
 "flying-red-tailed-hawk": ["Red-tailed hawk",1.34,Behavior.GLIDE,Models.BODY,.40,8.0],
 "fox-squirrel": ["Eastern fox squirrel",.48,Behavior.FEED,Models.NIBBLE,0,0],
 "garden-orb-weaver-spider": ["Yellow garden spider",.075,Behavior.WEB,Models.CRAWL,0,.039],
 "garden-snail": ["Garden snail",.056,Behavior.WALK,Models.SNAIL,.013,.14],
 "green-grasshopper": ["Grasshopper",.068,Behavior.HOP,Models.HOPPER,1.35,.50,{"hop":.13}],
 "green-katydid": ["Katydid",.066,Behavior.WALK,Models.CRAWL,.035,.24,{"rotation":Vector3.ZERO,"hop":.086,"hop_speed":1.05}],
 "green-praying-mantis": ["Praying mantis",.094,Behavior.WALK,Models.CRAWL,.037,.22],
 "groundhog": ["Groundhog",.53,Behavior.WALK,Models.WALK,.37,1.3],
 "honey-bee": ["Honey bee",.027,Behavior.HOVER,Models.AERIAL,1.65,.23],
 "house-cricket": ["House cricket",.058,Behavior.WALK,Models.CRAWL,.098,.41,{"rotation":Vector3.ZERO,"hop":.078,"hop_speed":1.10}],
 "house-sparrow": ["House sparrow",.17,Behavior.HOP,Models.BODY,.74,.82,{"hop":.041,"hop_stride":.147}],
 "hovering-hummingbird": ["Ruby-throated hummingbird",.13,Behavior.HOVER,Models.AERIAL,1.53,.42,{"wing_rate":82.0,"perch_foot":.24,"perch_sweep":1.61,"perch_fold":.87}],
 "jewel-beetle": ["Jewel beetle",.036,Behavior.WALK,Models.CRAWL,.032,.20,{"hop":.079,"hop_stride":.185,"hop_speed":.34}],
 "largemouth-bass": ["Largemouth bass",.59,Behavior.FISH,Models.FISH,.63,4.5,{"depth":1.22}],
 "luna-moth": ["Luna moth",.155,Behavior.FLIGHT,Models.WINGS,1.4,1.3,{"anchor":Vector3(.5,.5,.48),"rotation":Models.DORSAL_FRONT,"wing_rate":TAU*9.0,"perch_foot":0.0}],
 "mallard-duck": ["Mallard",.86,Behavior.SURFACE,Models.WATERFOWL,.57,3.3,{"anchor":Vector3(.5,.28,.47)}],
 "north-american-beaver": ["North American beaver",.87,Behavior.FEED,Models.NIBBLE,0,0],
 "north-american-porcupine": ["North American porcupine",.78,Behavior.WALK,Models.WALK,.38,2.0],
 "northern-pike": ["Northern pike",.84,Behavior.FISH,Models.FISH,.48,5.2,{"depth":1.35}],
 "peregrine-falcon": ["Peregrine falcon",.46,Behavior.PERCH,Models.BODY,0,0,{"anchor":Vector3(.5,.028,.392)}],
 "pileated-woodpecker": ["Pileated woodpecker",.43,Behavior.PECK,Models.PECK,0,0,{"anchor":Vector3(.5,.40,.50),"rotation":Vector3(-.18,PI,0)}],
 "pine-marten": ["Pine marten",.67,Behavior.WALK,Models.WALK,.69,2.5],
 "quail": ["Quail",.24,Behavior.WALK,Models.BODY,.42,1.4],
 "raccoon": ["Raccoon",.80,Behavior.WALK,Models.WALK,.54,2.3],
 "rainbow-trout": ["Rainbow trout",.47,Behavior.FISH,Models.FISH,.75,3.7,{"depth":2.35}],
 "red-cardinal": ["Northern cardinal",.24,Behavior.HOP,Models.BODY,.78,1.1,{"hop":.064,"hop_stride":.22}],
 "red-fox": ["Red fox",1.06,Behavior.WALK,Models.WALK,.79,3.5,{"hop":.49,"pounce":.68}],
 "red-headed-woodpecker": ["Red-headed woodpecker",.245,Behavior.PECK,Models.PECK,0,0,{"anchor":Vector3(.5,.54,.50),"rotation":Vector3(-.075,PI,0)}],
 "red-ladybug": ["Lady beetle",.022,Behavior.WALK,Models.CRAWL,.026,.16,{"hop":.064,"hop_stride":.14,"hop_speed":.29}],
 "red-squirrel": ["American red squirrel",.235,Behavior.FEED,Models.NIBBLE,0,0],
 "river-otter": ["North American river otter",1.07,Behavior.DIVE,Models.OTTER,.86,4.1,{"anchor":Vector3(.5,.49,.52)}],
 "robin": ["American robin",.255,Behavior.WALK,Models.BODY,1.04,1.9,{"hop":.064,"hop_speed":1.95,"hop_stride":.33}],
 "sandhill-crane": ["Sandhill crane",1.14,Behavior.WADE,Models.WADER,.34,2.0,{"anchor":Vector3(.5,0,.49)}],
 "striped-skunk": ["Striped skunk",.59,Behavior.WALK,Models.WALK,.48,1.7],
 "swallowtail-butterfly": ["Eastern tiger swallowtail",.135,Behavior.HOVER,Models.WINGS,1.5,1.1,{"anchor":Vector3(.5,.5,.47),"rotation":Models.DORSAL_FRONT,"wing_rate":TAU*11.0,"perch_foot":0.0,"perch_fold":-1.23}],
 "white-swan": ["Mute swan",1.20,Behavior.SURFACE,Models.WATERFOWL,.51,4.1,{"anchor":Vector3(.5,.12,.47)}],
 "wild-coyote": ["Coyote",1.14,Behavior.WALK,Models.WALK,.77,4.4,{"hop":.33,"pounce":.69}],
 "wolf": ["Gray wolf",1.36,Behavior.WALK,Models.WALK,.88,4.4],
 "wolf-spider": ["Wolf spider",.071,Behavior.WALK,Models.CRAWL,.15,.38],
 "wood-duck": ["Wood duck",.86,Behavior.SURFACE,Models.WATERFOWL,.53,2.6,{"anchor":Vector3(.5,.28,.47)}],
}

static func profile(source: String) -> Dictionary:
 var entry: Array = PROFILES.get(source,[])
 if entry.is_empty():
  return {}
 var behavior: Behavior = entry[2]
 var anchor := Vector3(.5,0,.5)
 if behavior==Behavior.FISH:
  anchor = Vector3(.5,.5,.53)
 elif behavior in [Behavior.HOVER,Behavior.FLIGHT,Behavior.GLIDE]:
  anchor = Vector3.ONE*.5
 var result := {"title":entry[0],"span":entry[1],"behavior":behavior,"motion":entry[3],
  "speed":entry[4],"radius":entry[5],"anchor":anchor,"rotation":Models.SOURCE_FORWARD}
 if entry.size()>6:
  result.merge(entry[6],true)
 return result
