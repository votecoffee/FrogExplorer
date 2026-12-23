extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"VariegatedHorsetail"
enum Form { VEGETATIVE, YOUNG_CONES, RIPE_CONES }
const GREEN := Color("#607943")
const SHEATH := Color("#39392f")
const MARGIN := Color("#e3debf")
const CONE := Color("#ae8953")

static func cluster(form: Form, skin: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 61033+int(form)*173
 var surface := Forms.start()
 for index in 8:
  var angle := index*2.399963+rng.randf_range(-.36,.36)
  var direction := Vector3(cos(angle),0,sin(angle))
  var foot := direction*rng.randf_range(.015,.103)-Vector3.UP*.004
  var height := rng.randf_range(.165,.38)
  var lean := rng.randf_range(.016,.096)
  var span := rng.randf_range(.030,.046)
  var joints := maxi(4,roundi(height/span))
  var radius := rng.randf_range(.00131,.00183)
  var shade := GREEN.lerp(Color("#87964d"),rng.randf_range(.06,.69))
  var points := PackedVector3Array()
  var radii := PackedFloat32Array()
  for joint in joints+1:
   var t := float(joint)/joints
   points.append(foot+Vector3.UP*(height*t)+direction*(lean*t*t))
   radii.append(radius*(1.0-.34*t))
  _ribbed_stem(surface,points,radii,shade,angle)
  for joint in range(1,joints+1):
   var axis := points[joint-1].direction_to(points[mini(joints,joint+1)])
   _sheath(surface,points[joint],axis,radii[joint],shade,angle+joint*.13)
  if form!=Form.VEGETATIVE and index%3!=2:
   var axis := points[-2].direction_to(points[-1])
   _cone(surface,points[-1],axis,rng.randf_range(.006,.0094),form==Form.YOUNG_CONES,angle)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _ribbed_stem(surface: SurfaceTool, points: PackedVector3Array, radii: PackedFloat32Array,
 tone: Color, phase: float) -> void:
 const SIDES := 24
 var prior := PackedVector3Array()
 for node in points.size():
  var axis := (points[mini(node+1,points.size()-1)]-points[maxi(node-1,0)]).normalized()
  var across := axis.cross(Vector3.FORWARD).normalized()
  var ring := PackedVector3Array()
  for side in SIDES:
   var bearing := phase+TAU*side/SIDES
   var width := radii[node]*(.87 if side%3==0 else 1.0)
   ring.append(points[node]+across.rotated(axis,bearing)*width)
  if node>0:
   for side in SIDES:
    var next := (side+1)%SIDES
    var shade := tone.lightened(.08) if side%3==1 else tone.darkened(.15)
    Forms.triangle(surface,prior[side],ring[side],ring[next],shade)
    Forms.triangle(surface,prior[side],ring[next],prior[next],shade)
  prior = ring

static func _sheath(surface: SurfaceTool, node: Vector3, axis: Vector3, radius: float,
 green: Color, phase: float) -> void:
 var y := axis.cross(Vector3.FORWARD).normalized()
 var flare := radius*1.43
 Forms.tube(surface,[node-axis*.0035,node-axis*.0022,node-axis*.0008,node+axis*.0004],
  [radius*1.034,radius*1.13,flare*.96,flare],green.darkened(.14),8,1.0,.06)
 Forms.tube(surface,[node-axis*.0014,node+axis*.00062],
  [flare*.94,flare],SHEATH,8,1.0,.05)
 for tooth in 8:
  var direction := y.rotated(axis,phase+TAU*tooth/8.0)
  var along := direction.cross(axis)
  var seat := node+direction*(flare*.96)+axis*.00008
  var shoulder := seat+axis*.00106+direction*.00024
  var tip := shoulder+axis*(.00135+.00039*sin(phase+tooth*2.6))+direction*.00033
  var wing := along*flare*.37
  Forms.triangle(surface,seat-wing,tip,seat+wing,MARGIN.darkened(.14+.08*cos(tooth*1.9)))
  var ridge := seat+direction*.00017+axis*.00015
  Forms.triangle(surface,ridge-wing*.64,tip.lerp(shoulder,.32)+direction*.00016,
   ridge+wing*.64,SHEATH)

static func _cone(surface: SurfaceTool, base: Vector3, axis: Vector3, length: float,
 young: bool, phase: float) -> void:
 var tip := base+axis*length
 var brown := Color("#847047") if young else CONE
 Forms.tube(surface,[base+axis*.001,base.lerp(tip,.29),base.lerp(tip,.57),base.lerp(tip,.83),tip],
  [.00084,.00175,.00164,.00102,.00013],brown.darkened(.26),8)
 var across := axis.cross(Vector3.FORWARD).normalized()
 for ring in 4:
  var t := .32+.132*ring
  var width := lerpf(.00162,.00067,smoothstep(.48,.92,t))
  for cell in 7:
   var angle := TAU*cell/7.0+phase+.35*ring
   var radial := across.rotated(axis,angle)
   var across_scale := radial.cross(axis)
   var knob := base.lerp(tip,t)+radial*width
   var mid := knob+radial*.00033
   var tint := brown.lerp(Color("#ccb17b"),.15+.18*sin(ring*2.94+cell*2.3))
   var rim := PackedVector3Array()
   for side in 6:
    var wedge := TAU*side/6.0
    rim.append(knob+axis*(sin(wedge)*length*.079)+across_scale*(cos(wedge)*width*.46))
   for side in 6:
    Forms.triangle(surface,mid,rim[side],rim[(side+1)%6],tint)
 if young:
  for margin in 7:
   var facing := across.rotated(axis,phase+TAU*margin/7.0)
   var flank := facing.cross(axis)*.00047
   var foot := base+facing*.00107
   var knee := base.lerp(tip,.40)+facing*.00189
   var end := base.lerp(tip,.88)+facing*.00109
   Forms.triangle(surface,foot,knee-flank,knee+flank,SHEATH)
   Forms.triangle(surface,knee-flank,end,knee+flank,MARGIN.darkened(.17))
