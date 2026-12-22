extends RefCounted
## Articulate the existing wings at fitted hinges in the original GLBs.
## The three buzzing insects use compressed pose cadences for display. Their
## AudioStreamPlayer3D buzzes keep the higher acoustic wingbeat frequencies.
## Flight references: PMID 16330767, DOI 10.1371/journal.pone.0219861,
## DOI 10.1038/nature21727 and DOI 10.1098/rsif.2020.0854.
const BEE := "honey-bee"
const HoneyPollen := preload("res://scripts/woodland_honey_bee_pollen.gd")
const FLY := "common-housefly"
const FlyGrooming := preload("res://scripts/woodland_fly_grooming.gd")
const MOSQUITO := "aedes-dengue-mosquito"
const MOTH := "luna-moth"
const LUNA_WARM_TIME := 1.16
const LUNA_WARM_RATE := 12.1
const LUNA_TARSUS := Vector3(0.,.045,-.182)
const CECROPIA := "atlas-moth"
const MonarchMotion := preload("res://scripts/woodland_monarch_motion.gd")
const MONARCH := MonarchMotion.SOURCE
const CecropiaMotion := preload("res://scripts/woodland_cecropia_motion.gd")
const BUTTERFLY := "swallowtail-butterfly"
const FITS := {
 BEE:{
  "kind":1,"hinge":Vector3(.185,-.086,.123),"span":Vector2(.14,.35),"cadence":19.1,
  "stroke":.49,"mid":-.46,"rest":-.32,"spread":.44,"park":-.34,"twist":.25,
  "tint":Vector3(1.02,.99,.94),"accel":6.3,"sink":0.,"cruise":1.57,
 },
 FLY:{
  "kind":2,"hinge":Vector3(.247,.353,.008),"span":Vector2(.18,.35),"cadence":16.8,
  "stroke":.75,"mid":.08,"rest":-.21,"spread":.55,"park":-.49,"twist":.33,
  "tint":Vector3(.97,1.01,1.03),"accel":8.4,"sink":0.,"cruise":1.84,
 },
 MOSQUITO:{
  "kind":3,"hinge":Vector3(.103,.420,-.063),"span":Vector2(.063,.15),"cadence":22.1,
  "stroke":.32,"mid":.095,"rest":-.11,"spread":1.30,"park":.025,"twist":.55,
  "tint":Vector3(.98,1.0,1.03),"accel":5.0,"sink":0.,"cruise":1.38,
 },
 MOTH:{
  "kind":4,"hinge":Vector3(.091,.205,.078),"span":Vector2(.040,.189),"cadence":8.9,
  "stroke":.76,"mid":.04,"rest":-.015,"spread":.06,"park":.08,"twist":.28,
  "tint":Vector3(.89,1.04,.81),"accel":3.75,"sink":.21,"cruise":1.42,
 },
 CECROPIA:{
  "kind":6,"hinge":Vector3(.086,.134,.127),"span":Vector2(.077,.237),"cadence":7.55,
  "stroke":.82,"mid":.083,"rest":.044,"spread":.054,"park":.042,"twist":.28,
  "tint":Vector3.ONE,"accel":3.52,"sink":.245,"cruise":1.34,
 },
 MONARCH:{
  "kind":7,"hinge":Vector3(.076,.04,.080),"span":Vector2(.065,.207),"cadence":8.55,
  "stroke":1.00,"mid":.24,"rest":1.11,"spread":.045,"park":.036,"twist":.21,
  "tint":Vector3.ONE,"accel":4.27,"sink":.092,"cruise":1.57,
 },
 BUTTERFLY:{
  "kind":5,"hinge":Vector3(.071,.170,.071),"span":Vector2(.041,.167),"cadence":10.9,
  "stroke":.96,"mid":.29,"rest":1.21,"spread":.045,"park":.085,"twist":.27,
  "tint":Vector3(1.015,1.0,.94),"accel":4.75,"sink":.065,"cruise":1.53,
 },
}

var source: String
var fit: Dictionary
var coat: ShaderMaterial
var seconds := 0.
var phase := 0.
var drive := 0.
var contact := 0.
var pose := Vector2.ZERO
var cecropia: CecropiaMotion
var monarch: MonarchMotion
var pollen: HoneyPollen
var grooming: FlyGrooming
var warm_phase := 0.
var warm_tick := false
var warmth := 0.
var wing_pose := Vector2.ZERO

func bind(visual: MeshInstance3D, id: String) -> void:
 source = id
 fit = FITS[id]
 coat = visual.material_override as ShaderMaterial
 coat.set_shader_parameter("insect_profile",fit.kind)
 coat.set_shader_parameter("insect_hinge",fit.hinge)
 coat.set_shader_parameter("insect_wing_span",fit.span)
 coat.set_shader_parameter("insect_wing_tint",fit.tint)
 if source==BEE:
  pollen = HoneyPollen.new()
  pollen.bind(visual)
 elif source==FLY:
  grooming = FlyGrooming.new()
  grooming.bind(visual)
 elif source==CECROPIA:
  cecropia = CecropiaMotion.new()
  cecropia.bind(visual)
 elif source==MONARCH:
  monarch = MonarchMotion.new()
  monarch.bind(visual)
 sample(0.,0.,0.,0.,0.,0.,0.)

static func luna_footing(visual: MeshInstance3D) -> Vector3:
 return visual.transform*LUNA_TARSUS

func sample(delta: float, cycle: float, lift: float, landing: float, turn: float,
  inspect: float, display: float, walk := Vector2.ZERO, warm := 0.) -> void:
 seconds += delta
 phase = cycle
 drive = clampf(lift,0.,1.)
 contact = clampf(landing,0.,1.)*drive
 var shiver := 0.
 warm_tick = false
 if cecropia or source==MOTH:
  var previous := warm_phase
  var rate := CecropiaMotion.WARM_RATE if cecropia else LUNA_WARM_RATE
  warm_phase = fposmod(warm_phase+TAU*delta*rate,TAU)
  warmth = warm*(1.-drive)
  if cecropia:cecropia.sample(seconds,drive,landing,warm,walk)
  shiver = (.117 if cecropia else .105)*warmth*sin(warm_phase)
  warm_tick = warmth>.26 and warm_phase>=PI and (previous<PI or warm_phase<previous)
 if source==MOTH:
  # The tails twist and trail behind the hindwings. Resting shivers barely reach the tips.
  var tail_drive := drive*(1.-.68*contact)
  coat.set_shader_parameter("luna_tail_motion",Vector3(cycle,tail_drive,turn))
 var flutter := .42 + .58 * smoothstep(.10,.72,.50+.50*sin(seconds*TAU*2.17))
 var airborne := drive
 if source==BUTTERFLY:airborne *= flutter
 if monarch:
  var glide := smoothstep(.61,.82,cos(seconds*1.79))*(1.-contact)*minf(1.,2.*drive)
  airborne *= lerpf(1.,float(fit.get("glide_drive",.21)),glide)
  monarch.sample(seconds,drive,landing,inspect,walk)
 var display_flutter := .041 if monarch else .36
 var range_scale := float(fit.stroke)*(airborne+display_flutter*display*(1.-drive))*(1.-.26*contact)
 var middle := lerpf(float(fit.rest),float(fit.mid),drive)
 if source in [BUTTERFLY,MONARCH]:
  # Forewing and hindwing cup on the upstroke. The closed tips brush
  # together during a short clap before the stronger downstroke.
  middle = lerpf(middle,middle+.35,contact)
  middle -= (.97 if monarch else .62)*display*(1.-drive)
 if cecropia:middle += .31*contact-.24*display*(1.-drive)
 var sweep := lerpf(float(fit.park),float(fit.spread),drive)
 for side: float in [-1.,1.]:
  var cycle_bias := .16*side*turn
  var wave := sin(cycle+cycle_bias)
  if source==BUTTERFLY:wave = 0.78*wave+.22*(wave*wave*wave)
  var amplitude := range_scale*(1.+side*.19*turn)
  var fore := middle+amplitude*wave+shiver
  var hind_lag := .68 if source==MOTH else .49
  var hind := middle+amplitude*sin(cycle+cycle_bias-hind_lag)+.77*shiver
  var feather := float(fit.twist)*cos(cycle+cycle_bias)*airborne
  if source==MOSQUITO:feather = float(fit.twist)*tanh(2.*cos(cycle+cycle_bias))*airborne
  var stroke := Vector4(fore,hind,sweep+.22*side*turn+.095*airborne*cos(cycle),feather)
  coat.set_shader_parameter("insect_left" if side<0. else "insect_right",stroke)
  if side>0.:wing_pose = Vector2(fore,hind)
 var restless := sin(seconds*12.4)
 var antenna := inspect*(.53+.15*restless)+display*.11*sin(seconds*18.)
 coat.set_shader_parameter("insect_limbs",Vector4(drive,contact,antenna,display*restless))
 coat.set_shader_parameter("insect_step",walk)
 pose = Vector2(.18*inspect-.12*contact-.08*drive,turn*(.11 if source==MOSQUITO else .19))

func route(t: float) -> Vector3:
 # Offsets are later limited to the NPC's configured radius. Acceleration
 # changes inside the route account for hovering, darts and brief glides.
 var clock := t
 var height := .5+.5*sin(t*1.67)
 match source:
  BEE:
   clock += .20*sin(t*3.4)
   height = .46+.42*sin(t*2.1)+.095*sin(t*5.7)
  FLY:
   clock += .28*sin(t*3.4)
   height = .45+.38*sin(clock*2.25)+.13*sin(clock*4.6)
  MOSQUITO:
   clock += .17*sin(t*3.8)
   height = .42+.28*sin(t*2.45)+.19*sin(t*4.8)
  MOTH:
   clock += .15*sin(t*1.7)
   height = .51+.40*sin(t*1.25)
  CECROPIA:
   clock += .24*sin(t*1.81)
   height = .44+.32*sin(t*1.41)+.13*sin(t*4.12)
  MONARCH:
   clock += .17*sin(t*2.10)
   height = .43+.40*sin(t*1.43)+.12*sin(t*4.42)
  BUTTERFLY:
   clock += .21*sin(t*2.65)
   height = .51+.38*sin(t*1.70)+.10*sin(t*5.3)
 return Vector3(sin(clock),clampf(height,0.,1.),.68*sin(clock*1.14))
