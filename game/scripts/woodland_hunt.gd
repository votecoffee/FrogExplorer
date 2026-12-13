extends RefCounted

const Guide = preload("res://scripts/woodland_field_guide.gd")
const ROUND_SIZE := 6
const GROUPS := [
 # Use recurring, reachable subjects with a guide entry. References and
 # short-lived life stages never make a round impossible to finish.
 ["Tussock sedge","Broadleaf cattail","Butterfly weed","Common milkweed","Paper birch",
  "Balsam fir","Sugar maple","American beech","Eastern hemlock","Black willow","Eastern cottonwood",
  "American beachgrass","Little bluestem","New England aster","Sensitive fern","Northern blue flag",
  "Red-osier dogwood","American water-willow","Virginia mountain mint","White turtlehead"],
 ["Field cricket","Monarch butterfly","Eastern tiger swallowtail","Common eastern bumble bee",
  "Luna moth","Common green darner","Water strider","Hairy-necked tiger beetle"],
 ["Painted turtle","Mallard","Canada goose","Eastern chipmunk","Eastern gray squirrel",
  "Black-capped chickadee","Belted kingfisher","Downy woodpecker","Eastern cottontail","Ring-billed gull"],
]

var targets: Array[String] = []
var found := {}
var rng := RandomNumberGenerator.new()

func _init() -> void:
 rng.randomize()

func start(guide: Guide) -> bool:
 var chosen: Array[String] = []
 for group: Array in GROUPS:
  var pool := group.filter(guide.has_subject)
  if pool.size()<2:return false
  for pick in 2:
   var index := rng.randi_range(0,pool.size()-1)
   chosen.append(pool[index])
   pool.remove_at(index)
 targets = chosen
 found.clear()
 return true

func complete() -> bool:
 return not targets.is_empty() and found.size()==targets.size()

func observe(guide: Guide, point: Vector3, origin: Vector3, radius: float) -> Array[String]:
 var noticed: Array[String] = []
 if targets.is_empty() or complete():return noticed
 for common in guide.nearby(point,origin,radius):
  if common in targets and not found.has(common):
   found[common] = true
   noticed.append(common)
 return noticed

func snapshot() -> Dictionary:
 if targets.is_empty():return {}
 return {"targets":targets.duplicate(),"found":found.keys()}

func restore(data: Variant, guide: Guide) -> void:
 targets.clear()
 found.clear()
 if not data is Dictionary or not data.get("targets") is Array or not data.get("found") is Array:return
 if data.targets.size()!=ROUND_SIZE:return
 var allowed: Array = GROUPS[0]+GROUPS[1]+GROUPS[2]
 for name in data.targets:
  if not name is String or name not in allowed or name in targets or not guide.has_subject(name):
   targets.clear()
   return
  targets.append(name)
 for name in data.found:
  if name in targets:found[name] = true
