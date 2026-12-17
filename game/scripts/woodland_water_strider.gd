extends "res://scripts/woodland_animal_rig.gd"
## A water strider fitted to the original Woodland sprite's proportions.

const Voice := preload("res://scripts/woodland_insect_sounds.gd")
const ID := &"WaterStrider"
const SOURCE := "water-strider-contact"
const SURFACE_HEIGHT := .013
const HOP_TIME := .24
const BURST_TIME := .44
const FEED_TIME := .76
const TAP_TIME := .62
const PROBE_TIME := .88
const STROKE_CONTACT := .12
const BODY := Color("#39312a")
const LEGS := Color("#3b3027")

static var dimple_material: ShaderMaterial
static var dimple_mesh: QuadMesh

var feet: Array[Dictionary] = []
var antennae: Array[Node3D] = []
var head: Node3D
var prey: Node3D
var voice: Voice
var phase := 0.
var hop := 0.
var press := 0.
var fed := false
var surface := false
var tapping := false
var ripple_points := PackedVector3Array()


func build() -> void:
 var shell := Forms.start()
 Forms.cluster(shell,Vector3(0.,.0009,.002),Vector3(.0053,.0036,.0097),.31,BODY.lightened(.11),12,7,.14)
 Forms.cluster(shell,Vector3(0.,.0001,.011),Vector3(.00395,.0036,.0112),.57,BODY,11,7,.12)
 for side: float in [-1.,1.]:
  var edge := side*.00255
  Forms.tube(shell,[Vector3(edge,.0030,-.0047),Vector3(edge,.0042,.0043),
   Vector3(edge*.74,.0034,.0112),Vector3(edge*.25,.0011,.0195)],
   [.00023,.00045,.00034,.000074],Color("#8c7451"),5,.7,.03)
 _colored_detail(self,shell,.60)
 head = _pivot(self,Vector3(0.,.0005,-.011))
 var face := Forms.start()
 Forms.cluster(face,Vector3.ZERO,Vector3(.00335,.00265,.00386),.28,BODY.darkened(.22),12,6)
 Forms.tube(face,[Vector3(0.,-.0009,-.0022),Vector3(0.,-.0031,-.0039),
  Vector3(0.,-.0041,-.0056)],[.00046,.00032,.00011],LEGS.lightened(.22),6)
 for side: float in [-1.,1.]:
  Forms.cluster(face,Vector3(side*.00286,.00087,-.00018),Vector3(.00092,.00115,.00152),.54,
   Color("#221e1c"),8,5)
  var hinge := _pivot(head,Vector3(side*.0013,.00135,-.00240))
  _taper(hinge,[Vector3.ZERO,Vector3(side*.0027,.0010,-.0047),Vector3(side*.0057,.0017,-.0103),
   Vector3(side*.0079,.0012,-.0141)],[.00028,.000205,.000136,.000055],LEGS,5)
  antennae.append(hinge)
  for pair in 3:
   _build_leg(pair,side)
 _colored_detail(head,face,.54)
 prey = _pivot(head,Vector3(0.,-.0037,-.0057))
 prey.name = "HeldLarva"
 var larva := Forms.start()
 for segment in 5:
  var tint := Color("#8f7752") if segment==4 else Color("#c8b393")
  Forms.cluster(larva,Vector3((segment-2.)*.00085,-.00018*(segment%2),-.00045*segment),
   Vector3(.00123,.00099,.00116),.1,tint,7,4)
 _colored_detail(prey,larva,.76)
 prey.hide()
 voice = Voice.new()
 voice.name = "WaterContact"
 voice.configure(SOURCE,hash(name))
 add_child(voice)


func _build_leg(pair: int, side: float) -> void:
 var socket := Vector3(side*.0029,.00030,-.011+float(pair)*.0093)
 var upper := _pivot(self,socket)
 var lower := _pivot(self,socket)
 var pad := _pivot(self,socket)
 _taper(upper,[Vector3.ZERO,Vector3.FORWARD*.72,Vector3.FORWARD],
  [.00068,.00049,.00034],LEGS.lightened(.09),7)
 _taper(lower,[Vector3.ZERO,Vector3.FORWARD*.66,Vector3.FORWARD],
  [.00038,.00028,.000135],LEGS,6)
 var tarsus := _pivot(pad,Vector3.ZERO)
 _taper(tarsus,[Vector3.ZERO,Vector3.FORWARD*.68,Vector3.FORWARD],
  [.00023,.00017,.000067],BODY.darkened(.25),6)
 var film := MeshInstance3D.new()
 film.name = "Meniscus"
 if not dimple_mesh:
  dimple_mesh = QuadMesh.new()
  dimple_mesh.size = Vector2(.012,.0084)
  dimple_material = ShaderMaterial.new()
  dimple_material.shader = preload("res://shaders/strider_meniscus.gdshader")
  dimple_material.render_priority = 3
 film.mesh = dimple_mesh
 film.material_override = dimple_material
 film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 film.rotation.x = -PI*.5
 pad.add_child(film)
 feet.append({"socket":socket,"upper":upper,"lower":lower,"toe":tarsus,"pad":pad,
  "film":film,"side":side,"pair":pair})


func _aim_piece(piece: Node3D, from: Vector3, to: Vector3) -> void:
 var direction := to-from
 piece.position = from
 piece.basis = Basis.looking_at(direction,Vector3.RIGHT if absf(direction.normalized().y)>.94 else Vector3.UP)
 piece.scale = Vector3(1.,1.,direction.length())


# Midlegs push against the film together, then lift into a faster return.
# The shorter forelegs and long trailing hindlegs stay down through the push.
func sample(delta: float, clock: float, effort: float, steering: float, airborne: float,
 water: bool, feed: float, probe: float, tap: float, audible: bool) -> void:
 var previous := phase
 var landed := hop>.04 and airborne<=.04
 phase = clock
 hop = airborne
 surface = water
 var t := fposmod(clock,1.)
 var rewind := smoothstep(.35,.72,t)
 var shove := smoothstep(.03,.30,t)*(1.-rewind)*effort
 var recovery := sin(PI*rewind)
 var pulse := tap>.12 and not tapping
 tapping = tap>.12
 var pulses := sin(tap*TAU*1.35)
 press = shove*(1.-hop)
 ripple_points.clear()
 var stroke := effort>.11 and floori(clock-STROKE_CONTACT)>floori(previous-STROKE_CONTACT)
 for foot in feet:
  var side: float = foot.side
  var pair: int = foot.pair
  var mid := float(pair==1)
  var fore := float(pair==0)
  var steer := steering*side
  var swing := shove*(1.+.28*steer)*mid
  var length := lerpf([.022,.042,.037][pair],.020+.004*pair,hop)
  var move := 0. if water else .005*effort*sin(TAU*t+PI*(pair+float(side>0.)))
  var tip := Vector3(side*length,-SURFACE_HEIGHT+.011*hop,
   [-.028,-.003,.030][pair]+.033*swing+move-.009*steer*(1.-mid))
  tip.y += mid*(.010*recovery*effort-.0025*tap*maxf(0.,pulses))
  tip.x = lerpf(tip.x,side*.0047,feed*fore)
  tip.y += .007*feed*fore
  tip.z = lerpf(tip.z,-.0160,feed*fore)
  var socket: Vector3 = foot.socket
  var knee := socket.lerp(tip,.56)+Vector3(0.,.0046+.003*mid,-.0032-.0030*mid)
  var toe_tip := tip+Vector3(side*.0018,.00026,-.0034+.006*float(pair>0))
  _aim_piece(foot.upper,socket,knee)
  _aim_piece(foot.lower,knee,tip)
  var pad: Node3D = foot.pad
  pad.position = tip
  _aim_piece(foot.toe,Vector3.ZERO,toe_tip-tip)
  var film: MeshInstance3D = foot.film
  film.position.y = -SURFACE_HEIGHT+.0012-tip.y
  film.visible = water and hop<.025 and absf(tip.y+SURFACE_HEIGHT)<.0035
  if delta>0. and film.visible and mid>0. and (stroke or landed or pulse):
   ripple_points.append(film.global_position)
 head.rotation.x = -.45*feed+.18*probe
 head.rotation.y = -.26*steering+.18*probe*sin(clock*3.2)
 for side in 2:
  antennae[side].rotation = Vector3(.36*probe,.11*sin(clock*4.6+float(side))+.36*probe*float(2*side-1),0.)
 prey.visible = fed and feed>.08
 if delta>0.:
  voice.advance_event(delta,audible and is_visible_in_tree() and water,
   not ripple_points.is_empty(),.18+.72*maxf(effort,float(landed)))


func paddle_tips() -> PackedVector3Array:
 return PackedVector3Array([feet[1].pad.global_position,feet[4].pad.global_position])
