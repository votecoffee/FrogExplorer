extends "res://scripts/woodland_insect_flight.gd"
## The reviewed morpho geometry and existing brush-footed anatomy with a checkerspot fit.

const ID := &"BaltimoreCheckerspot"
const SOURCE := "baltimore-checkerspot-wing"
const DONOR := "blue-morpho-butterfly"
const SPAN := .135
const FEED_TIME := .96
const BASK_TIME := 1.21
const FLICK_TIME := .54
const CADENCE := 10.2
const Downloaded := preload("res://scripts/woodland_downloaded_model.gd")
const Voice := preload("res://scripts/woodland_insect_sounds.gd")

var visual: MeshInstance3D
var voice: Voice
var root: Node3D
var base_height := 0.0
var rest_foot := 0.0
var player_lift := 0.0


func mount(parent: Node3D, seed_value: int) -> bool:
 visual = Downloaded.add(parent,DONOR,SPAN,Downloaded.DORSAL_FRONT,Vector3.ONE*.5,Downloaded.WINGS)
 if not visual:return false
 root = parent
 bind(visual,DONOR)
 fit = fit.duplicate()
 fit.merge({"cadence":CADENCE,"mid":.28,"rest":1.36,"stroke":.91,"park":.016,"twist":.24,"glide_drive":.69},true)
 coat.set_shader_parameter("checkerspot_fit",true)
 base_height = visual.position.y
 rest_foot = monarch.footing().y
 voice = Voice.new()
 voice.name = "CheckerspotWingContact"
 voice.configure(SOURCE,seed_value)
 visual.add_child(voice)
 pose_wings(0.,0.,0.,0.,0.,0.,0.)
 return true


func pose_wings(delta: float, cycle: float, lift: float, landing: float, turn: float,
 sip: float, bask: float, walk := Vector2.ZERO, deliberate := false, audible := true) -> void:
 var before := phase
 sample(delta,cycle,lift,landing,turn,sip,bask,walk)
 if deliberate and lift<.2:
  var opening := bask*.38*sin(cycle)
  for side: float in [-1.,1.]:
   var key := "insect_left" if side<0. else "insect_right"
   var stroke: Vector4 = coat.get_shader_parameter(key)
   stroke.x += opening
   stroke.y += opening*.81
   coat.set_shader_parameter(key,stroke)
 if delta>0.:
  var down := cycle>=PI and (before<PI or cycle<before)
  voice.advance_event(delta,audible and root.is_visible_in_tree() and not deliberate and lift>.35,
   down,maxf(.23,lift*.69))
