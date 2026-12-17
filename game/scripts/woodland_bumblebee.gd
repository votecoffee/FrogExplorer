extends "res://scripts/woodland_animal_rig.gd"
## The Woodland bumble bee model, with joints for the resident and player poses.

const Voice := preload("res://scripts/woodland_insect_sounds.gd")
const EASTERN := &"CommonEasternBumbleBee"
const TRICOLORED := &"TricoloredBumbleBee"
const SOURCE := "bumble-bee-flight"
const FEED_TIME := .88
const GROOM_TIME := 1.23
const CADENCE := 21.0
const HEAD_POINT := Vector3(0.,-.0002,-.0059)
const MOUTH_POINT := Vector3(0.,-.00137,-.00217)
const PROBE_LENGTH := .0097

var head: Node3D
var wings: Array[Node3D] = []
var feet: Array[Dictionary] = []
var antennae: Array[Node3D] = []
var proboscis: Node3D
var pollen: Array[Node3D] = []
var voice: Voice
var phase := 0.0
var elapsed := 0.0
var lift := 0.0
var grip := 1.0
var brush := 0.0
var sip := 0.0
var nectar_target := Vector3.INF


func build(hanging: bool, index: int) -> void:
 var body := Forms.start()
 var dark := Color("#2d2825")
 var yellow := Color("#e2cc8e") if hanging else Color("#d7b056").lightened(index*.08)
 var thorax := Vector3(.0041,.0037,.0046)
 var abdomen := Vector3(0,-.00045,.0089)
 var belly := Vector3(.0045,.0037,.0069)
 Forms.cluster(body,Vector3.ZERO,thorax,.14,yellow,12,6)
 if hanging:
  var bands: Array[Color] = [yellow,Color("#c65a2d"),Color("#d46832"),yellow.lightened(.04),dark]
  _banded_bee_abdomen(body,abdomen,belly,bands)
  _bee_pile(body,abdomen,belly,dark,.22,460,bands,1.40)
  # The black saddle crosses between the wing bases and tapers toward the abdomen.
  Forms.cluster(body,Vector3(0,.00280,.00007),Vector3(.00374,.00114,.00124),.21,dark,11,5)
  Forms.cluster(body,Vector3(0,.00263,.00133),Vector3(.00138,.00102,.00214),.73,dark,9,5)
  _bee_pile(body,Vector3.ZERO,thorax,yellow,0.0,460,[],1.56)
 else:
  Forms.cluster(body,abdomen,belly,.42,dark,12,6)
  Forms.tube(body,[Vector3(0,-.00026,.0029),Vector3(0,-.00026,.0042),Vector3(0,-.00026,.00615)],
   [.0028,.00384,.00427],yellow.darkened(.06),12,.85,.025)
  _bee_pile(body,Vector3.ZERO,thorax,yellow,0.0,240)
  _bee_pile(body,abdomen,belly,dark,.22,78)
  _bee_pile(body,Vector3(0,-.0002,.0045),Vector3(.0039,.00345,.0019),yellow,.49,31)
 _colored_detail(self,body,.81,true)
 head = _pivot(self,HEAD_POINT)
 head.name = "Head"
 var face := Forms.start()
 Forms.cluster(face,Vector3.ZERO,Vector3(.0031,.0028,.0031),.12,dark,10,5)
 if hanging:
  _bee_pile(face,Vector3(0,.00057,-.00113),Vector3(.00247,.00181,.0017),yellow,.74,82)
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.00255,.00046,-.00050)
  Forms.cluster(face,eye,Vector3(.00093,.00158,.00155),.28,dark.darkened(.39),7,4)
  var feeler := _pivot(head,Vector3(side*.00085,.00145,-.00240))
  _taper(feeler,[Vector3.ZERO,Vector3(side*.00070,.00185,-.0010),
   Vector3(side*.0024,.00148,-.0031)],[.00039,.00033,.00018],dark,5)
  antennae.append(feeler)
  for pair in 3:
   _add_leg(side,pair,dark)
  wings.append(_bee_wings(side))
 _colored_detail(head,face,.74,true)
 proboscis = _pivot(head,MOUTH_POINT)
 proboscis.name = "Proboscis"
 _taper(proboscis,[Vector3.ZERO,Vector3(0.,.0,-.0046),Vector3(0.,0.,-PROBE_LENGTH)],
  [.00049,.00032,.00013],Color("#5e3c26"),7)
 proboscis.hide()
 voice = Voice.new()
 voice.name = "WingBuzz"
 voice.configure(SOURCE,hash([index,hanging]))
 add_child(voice)


func _add_leg(side: float, pair: int, dark: Color) -> void:
 var hip := _pivot(self,Vector3(side*.002,-.00060,-.00240+pair*.00240))
 var knee := Vector3(side*(.00295 if pair==0 else .00335),-.0014,-.00125+pair*.00135)
 _taper(hip,[Vector3.ZERO,knee],[.00053,.00063],dark,6)
 var shin := _pivot(hip,knee)
 var ankle := Vector3(-side*.00135,-.0028,-.00039+pair*.00046)
 var toe := ankle+Vector3(side*.0007,-.00056,-.0009+pair*.00071)
 _taper(shin,[Vector3.ZERO,ankle,toe],[.00063,.00035,.00012],dark,6)
 var tip := _pivot(shin,toe)
 feet.append({"hip":hip,"shin":shin,"tip":tip,"side":side,"pair":pair,
  "upper":knee,"lower":toe})
 if pair==2:
  var basket := ankle*.54
  _piece(shin,dark.darkened(.2),basket,Vector3(.00158,.00280,.00243))
  var load := _piece(shin,Color("#d49239"),basket+Vector3(side*.00068,.00012,.00019),
   Vector3(.00188,.00233,.00291))
  load.hide()
  pollen.append(load)


# The two membranes on each side share a stroke. Their hooks link the
# fore- and hindwing, unlike the independently driven wings of a darner.
func sample(delta: float, air: Vector4, nectar: float, groom: float,
 stride: float, display: float, audible: bool) -> void:
 elapsed += delta
 lift = air.x
 var effort := air.y
 var bank := air.z
 var landing := air.w
 grip = (1.-lift)*(1.-.35*groom)
 brush = groom
 sip = nectar
 phase = fposmod(phase+TAU*delta*CADENCE*lerpf(.91,1.12,effort),TAU)
 var wave := sin(phase)+.18*sin(phase*2.0+.45)
 var extension := maxf(landing,.46*nectar)
 for i in 2:
  var side := float(2*i-1)
  var hinge := wings[i]
  hinge.rotation = Vector3(.22*cos(phase-.45)*lift,
   -side*lerpf(1.13,.15,lift)+side*.085*wave*lift,
   side*(.08+wave*.76*lift*(1.+side*.21*bank)+.034*display*sin(phase)))
  antennae[i].rotation = Vector3(.35*nectar-.20*landing+.42*groom,
   side*(.18*sin(elapsed*5.7+float(i))+.22*groom),0.)
 for leg in feet:
  var side: float = leg.side
  var pair: int = leg.pair
  var swing := sin(elapsed*24.+PI*float((pair+int(side>0.))%2))
  var swipe := groom*float(pair==0)
  var hip: Node3D = leg.hip
  var shin: Node3D = leg.shin
  hip.rotation = Vector3((.38-.10*pair)*lift-.46*extension+.18*swing*stride-.60*swipe,
   side*(-.18*lift+.11*extension-.39*swipe),side*(.28*lift-.18*extension))
  shin.rotation = Vector3(-.71*lift+.65*extension+.22*maxf(0.,swing)*stride+
   swipe*(.54+.30*sin(elapsed*27.)),side*.18*lift,0.)
  if pair==0 and nectar>.025 and nectar_target.is_finite():
   _grip_bloom(leg,to_local(nectar_target)+Vector3(side*.00210,0.,.00082),nectar)
 head.rotation = Vector3(-.44*nectar+.27*landing-.18*groom,
  -.25*bank+.072*sin(elapsed*5.3)*(1.-nectar),.07*sin(elapsed*7.1)*groom)
 proboscis.visible = nectar>.025
 if proboscis.visible:
  var reach := Vector3(0.,-.008,-.003)
  if nectar_target.is_finite():
   reach = head.to_local(nectar_target)-MOUTH_POINT
  if reach.length_squared()>.00000001:
   var direction := reach.normalized()
   var up := Vector3.BACK if absf(direction.dot(Vector3.UP))>.94 else Vector3.UP
   proboscis.basis = Basis.looking_at(direction,up).scaled(Vector3.ONE*clampf(reach.length()/PROBE_LENGTH,.2,1.12)*nectar)
 voice.advance(delta,audible and lift>.16 and display<.025 and is_visible_in_tree(),
  clampf(.27+.50*effort+.20*landing,0.,1.))


func _grip_bloom(leg: Dictionary, target: Vector3, amount: float) -> void:
 var hip: Node3D = leg.hip
 var shin: Node3D = leg.shin
 var upper: Vector3 = leg.upper
 var lower: Vector3 = leg.lower
 var reach := target-hip.position
 var direction := reach.normalized() if reach.length_squared()>1e-10 else Vector3.FORWARD
 var a := upper.length()
 var b := lower.length()
 var distance := clampf(reach.length(),absf(a-b)+.00005,a+b-.00005)
 var along := (a*a-b*b+distance*distance)/(2.*distance)
 var outward := Vector3(float(leg.side),-.27,.04).slide(direction).normalized()
 var knee := direction*along+outward*sqrt(maxf(0.,a*a-along*along))
 var upper_pose := Quaternion(upper.normalized(),knee.normalized())
 var ankle := upper_pose.inverse()*(direction*distance-knee)
 var lower_pose := Quaternion(lower.normalized(),ankle.normalized())
 hip.quaternion = hip.quaternion.slerp(upper_pose,amount)
 shin.quaternion = shin.quaternion.slerp(lower_pose,amount)


func _banded_bee_abdomen(surface: SurfaceTool, center: Vector3, radii: Vector3, bands: Array[Color]) -> void:
 for band in bands.size():
  var span := PackedVector3Array()
  var widths := PackedFloat32Array()
  for ring in 6:
   var station := 2.0*(band+float(ring)/5.0)/bands.size()-1.0
   span.append(center+Vector3.BACK*radii.z*station)
   widths.append(radii.x*sqrt(maxf(.001,1.0-station*station)))
  Forms.tube(surface,span,widths,bands[band],20,radii.y/radii.x,0.0)

func _bee_pile(surface: SurfaceTool, center: Vector3, radii: Vector3, tone: Color,
               phase: float, count: int, bands: Array[Color] = [], length_scale := 1.0) -> void:
 for hair in count:
  var y := 1.0-2.0*(hair+.5)/count
  var azimuth := hair*2.399963+phase
  var rim := sqrt(1.0-y*y)
  var normal := Vector3(cos(azimuth)*rim,y,sin(azimuth)*rim)
  var root := center+normal*radii*.95
  var axis := Vector3(-sin(azimuth),.16,cos(azimuth))*.00018
  var tip := root+normal*((.00047+.00015*sin(hair*3.72))*length_scale)+Vector3(0,0,.00025)
  var color := tone if bands.is_empty() else bands[mini(int((normal.z+1.0)*.5*bands.size()),bands.size()-1)]
  var shade := color.lightened(.14*sin(hair*2.14))
  Forms.triangle(surface,root-axis,root+axis,tip,shade)

func _bee_wings(side: float) -> Node3D:
 var hinge := _pivot(self,Vector3(side*.0021,.0022,-.00045))
 var membrane := Forms.start()
 var veins := Forms.start()
 for rear in 2:
  var root := Vector3(0,-rear*.00026,rear*.0013)
  var span := .0101 if rear==0 else .0075
  var sweep := .0040+rear*.0024
  var points := PackedVector3Array([root,
   root+Vector3(side*span*.34,.00036,-.00065),
   root+Vector3(side*span*.73,.00085,sweep*.23),
   root+Vector3(side*span,.00122,sweep*.86),
   root+Vector3(side*span*.74,.00061,sweep*1.23),
   root+Vector3(side*span*.32,.00030,sweep*.84)])
  var center := root+Vector3(side*span*.51,.00074,sweep*.56)
  for point in points.size():
   Forms.triangle(membrane,points[point],points[(point+1)%points.size()],center,Color.WHITE)
  for point in [2,3,4]:
   Forms.tube(veins,[root,center,points[point]],[.000099,.000073,.000039],Color("#817365"),3,.7,0.0)
 var wing := MeshInstance3D.new()
 wing.mesh = Forms.finish(membrane)
 var membrane_material := StandardMaterial3D.new()
 membrane_material.albedo_color = Color(.74,.68,.60,.50)
 membrane_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 membrane_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 membrane_material.roughness = .46
 wing.material_override = membrane_material
 wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hinge.add_child(wing)
 _colored_detail(hinge,veins,.54,true)
 return hinge
