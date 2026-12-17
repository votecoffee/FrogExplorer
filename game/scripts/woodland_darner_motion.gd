extends RefCounted
## Poses the existing pond darner's four wing hinges and six legs.
const InsectSounds := preload("res://scripts/woodland_insect_sounds.gd")
const ID := &"Dragonfly"
const SOURCE := "green-darner-wing"
const FEED_TIME := .86
const IMPACT := .17
const BASKET := Vector3(0.,-.023,-.048)
const CATCH_RADIUS := .23
const CADENCE := 17.75

var node: Node3D
var head: Node3D
var abdomen: Node3D
var wings: Array[Node3D]
var legs: Array[Dictionary]
var wing_voice: InsectSounds
var prey: Node3D
var elapsed := 0.
var wing_phase := 0.
var player_lift := 0.
var bowl := 0.
var grip := 1.
var caught := false
var wing_load := 0.
var strokes := Vector4.ZERO


func bind(body: Node3D, skull: Node3D, tail: Node3D, feathers: Array[Node3D], limbs: Array[Dictionary]) -> void:
 node = body
 head = skull
 abdomen = tail
 wings = feathers
 legs = limbs
 prey = Node3D.new()
 prey.name = "CaughtFly"
 node.add_child(prey)
 _prey_piece(Vector3(.017,.011,.026),Color("#403a32"),Vector3.ZERO)
 _prey_piece(Vector3(.020,.003,.016),Color("#929879"),Vector3(.009,.006,.002))
 _prey_piece(Vector3(.020,.003,.016),Color("#929879"),Vector3(-.009,.006,.002))
 prey.hide()


func _prey_piece(dimensions: Vector3, tint: Color, point: Vector3) -> void:
 var bead := SphereMesh.new()
 bead.radial_segments = 7
 bead.rings = 4
 var piece := MeshInstance3D.new()
 piece.mesh = bead
 var surface := StandardMaterial3D.new()
 surface.albedo_color = tint
 surface.roughness = .91
 piece.material_override = surface
 prey.add_child(piece)
 piece.position = point
 piece.scale = dimensions


func reset_capture() -> void:
 caught = false


func attach_voice(voice: InsectSounds) -> void:
 wing_voice = voice
 node.add_child(voice)


# Flight channels are drive, acceleration, turn, and flare. The paired hinges
# counterstroke during the hover and narrow the phase gap on a straight run.
func sample(delta: float, time: float, phase: float, flight: Vector4, age: float,
 scan: float, cue: float, show_prey: bool, step := Vector2.ZERO, audible := true) -> void:
 var lift := flight.x
 var thrust := flight.y
 var bank := flight.z
 var flare := flight.w
 var net := smoothstep(.033,IMPACT,age)*(1.-smoothstep(IMPACT+.025,.54,age))
 var transfer := smoothstep(IMPACT,.58,age)
 var chew := smoothstep(.50,.63,age)*(1.-smoothstep(.74,FEED_TIME,age))
 bowl = net*(.36+.64*lift)
 grip = 1.-lift
 wing_load = lerpf(wing_load,lift,1.-exp(-delta*6.7)) if delta>0. else lift
 var beat := phase + .16*sin(phase)
 var lag := lerpf(2.64,.72,thrust)*(1.-.21*flare)
 var motion := maxf(lift,.53*cue)
 for i in wings.size():
  var side := -1. if i<2 else 1.
  var rear := float(i%2)
  var cycle := beat-rear*lag+.14*side*bank
  var strength := motion*(.73+.24*thrust)*(1.+side*.18*bank)*(1.-.21*flare)
  var swing := side*(lerpf(-.080,.065,motion)+strength*(.82*sin(cycle)+.18*sin(2.*cycle+.84)))
  var pivot := wings[i]
  pivot.rotation = Vector3((-.16+.24*cos(cycle-.56))*motion+.18*flare,
   side*(lerpf(-.19,.047+rear*.068,motion)+.17*motion*cos(cycle)-.28*flare),swing)
  strokes[i] = swing
 for i in legs.size():
  var limb: Dictionary = legs[i]
  var side := -1. if i<3 else 1.
  var fore := 1.-float(i%3)*.27
  var tripod := step.x+PI*float(i%2)
  var stance := step.y*(1.-lift)
  var hip: Node3D = limb.hip
  var knee: Node3D = limb.knee
  hip.rotation = Vector3(.64*lift+.42*bowl*fore-.31*flare+.31*sin(tripod)*stance,
   side*(-.21*lift-.69*bowl*fore+.31*flare),side*(.15*lift-.22*bowl))
  knee.rotation = Vector3(-.52*lift-.76*bowl*fore+.26*flare-.39*maxf(0.,cos(tripod))*stance,
   -side*.37*bowl,0.)
 head.rotation = Vector3(-.07*lift-.11*scan+.065*sin(time*31.)*chew,
  .10*sin(time*2.51)*(1.-lift)+.36*scan*sin(time*6.4)-.22*bank,.20*scan*cos(time*4.2))
 abdomen.rotation = Vector3(.12*lift+.13*flare-.18*thrust+.15*bowl,
  -.18*bank-.055*sin(time*2.81)*lift,.12*bank)
 var align := BASKET.lerp(Vector3(.001,-.009,-.058),transfer)
 prey.position = align
 prey.rotation = Vector3(.53*transfer,-.43*transfer,.29*sin(time*36.)*(1.-transfer))
 prey.scale = Vector3.ONE*(1.-.9*smoothstep(.66,.82,age))
 prey.visible = show_prey and age>=IMPACT and age<.83
 if is_instance_valid(wing_voice):
  wing_voice.advance(delta,audible and node.is_visible_in_tree() and wing_load>.14 and cue<.025,
   clampf(.18+.47*thrust+.20*wing_load+.18*bowl,0.,1.))
