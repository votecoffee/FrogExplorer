extends Node3D

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const Profiles := preload("res://scripts/woodland_npc_profiles.gd")
const SOURCE := Models.CervidMotion.CARIBOU

var gait: Models.CervidMotion
var last_position: Vector3

@onready var hoof: AudioStreamPlayer3D = $Hoofstep


func _ready() -> void:
 var fit := Profiles.profile(SOURCE)
 var visual := Models.add(self,SOURCE,fit.span,fit.rotation,fit.anchor,fit.motion)
 if not visual:
  set_process(false)
  return
 gait = Models.CervidMotion.new()
 gait.bind(visual,SOURCE,hoof)
 last_position = global_position


func _process(delta: float) -> void:
 var shift := global_position-last_position
 last_position = global_position
 var distance := Vector2(shift.x,shift.z).length()
 # A placement or teleport does not count as a step.
 gait.sample(delta,distance if distance<.47 else 0.,true,0.,0.)
 gait.footfall()
