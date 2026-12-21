extends RefCounted
## Articulates the existing creek model for residents and the selectable jewelwing.
const Voice := preload("res://scripts/woodland_insect_sounds.gd")
const ID := &"EbonyJewelwing"
const SOURCE := "ebony-jewelwing-wing"
const BASKET := Vector3(0.,-.0035,-.0088)
const CATCH_RADIUS := .16
const IMPACT := .155
const FEED_TIME := .78
const FLICK_TIME := .54
const DISPLAY_TIME := 1.19
const CADENCE := 13.8

var body: Node3D
var head: Node3D
var abdomen: Node3D
var wings: Array[Node3D]
var legs: Array[Dictionary]
var prey: Node3D
var sound: Voice
var male := true
var caught := false
var strokes := Vector4.ZERO
var fold := 1.
var tuck := 0.
var scoop := 0.
var elapsed := 0.
var wing_phase := 0.
var lift := 0.


func sample(delta: float, motion_clock: float, cycle: float, air: Vector4, hunt: float,
 display: float, flick: float, step: float, audible: bool) -> void:
 # Flight channels are lift, effort, bank and landing flare.
 var drive := air.x
 var thrust := air.y
 var steer := air.z
 var reach := air.w
 var held := caught and hunt>=IMPACT and hunt<FEED_TIME-.046
 var transfer := smoothstep(IMPACT,.52,hunt)
 scoop = smoothstep(.025,IMPACT,hunt)*(1.-smoothstep(.39,.63,hunt))
 tuck = drive*(1.-.76*scoop)*(1.-.76*reach)
 fold = 1.-maxf(drive,maxf(display,.61*flick))
 for i in 4:
  var side := -1. if i<2 else 1.
  var rear := float(i%2)
  var beat := cycle-rear*lerpf(.74,.35,thrust)+.21*steer*side
  var amplitude := (.58+.27*thrust)*(1.+.17*side*steer)*(1.-.25*reach)
  var sweep := amplitude*(sin(beat)+.19*sin(2.*beat+.6))
  var pitch := .27*drive*cos(beat-.42)+.18*reach
  var hand := wings[i]
  var spread := maxf(drive,maxf(display,.61*flick))
  var upright := lerpf(1.45-.075*rear,.10,spread)
  var show := .15*display*(rear-.6)+flick*.35*sin(motion_clock*38.-rear*.5)
  hand.rotation = Vector3(pitch-.11*display*rear,
   side*lerpf(.027,.96-.17*rear,spread)+side*.18*drive*cos(beat),side*(upright+drive*sweep+show))
  strokes[i] = hand.rotation.z
 for i in legs.size():
  var leg: Dictionary = legs[i]
  var side := -1. if i<3 else 1.
  var rank := float(i%3)
  var walk := step*sin(motion_clock*21.+PI*(i%2))*(1.-drive)
  var fore := 1.-rank*.27
  var socket: Node3D = leg.hip
  var joint: Node3D = leg.knee
  var toe: Node3D = leg.toe
  socket.rotation = Vector3(-.41*tuck-.34*scoop*fore+.17*reach+.31*walk,
   side*(-.32*tuck+.48*scoop*fore),side*(.30*tuck-.15*reach))
  joint.rotation = Vector3(.75*tuck-.56*scoop*fore-.27*reach-.21*maxf(0.,walk),
   side*.19*scoop,0.)
  toe.rotation.x = -.65*tuck+.40*scoop
 head.rotation = Vector3(.17*reach-.34*scoop-.19*flick,-.20*steer+.11*sin(motion_clock*3.6)*(1.-drive),0.)
 abdomen.rotation = Vector3(.11*drive-.17*thrust+.22*display,-.27*steer*drive,.07*flick)
 prey.visible = held
 if held:
  prey.position = BASKET.lerp(Vector3(0.,-.0018,-.0106),transfer)
  prey.rotation = Vector3(.38*transfer,-.46*transfer,.23*sin(motion_clock*36.)*(1.-transfer))
  prey.scale = Vector3.ONE*(1.-.83*smoothstep(.55,.70,hunt))
 if delta>0.:
  var downstroke := sin(cycle)>=0. and sin(wing_phase)<0.
  sound.advance_event(delta,audible and body.is_visible_in_tree() and maxf(drive,display*.48)>.36 and flick<.04,
   downstroke,clampf(.23+.61*thrust+.11*reach,0.,1.))
 wing_phase = cycle
