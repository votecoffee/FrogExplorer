extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"DelicateFernMoss"
const TONES := [Color("#638540"),Color("#849f4e"),Color("#8c7f43")]
const SHOOTS := 12
const GOLDEN_ANGLE := 2.399963

static func mat(variant: int, skin: Material) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 91001+variant*641
 for index in SHOOTS:
  var polar := index*GOLDEN_ANGLE+rng.randf_range(-.16,.16)
  var spread := sqrt((float(index)+.5)/SHOOTS)
  var heading := Vector3(cos(polar),0,sin(polar))
  var foot := heading*lerpf(.006,.063,spread)*(.86+.14*sin(polar*3.0))
  var axis := heading.rotated(Vector3.UP,rng.randf_range(-1.67,1.67))
  var length := rng.randf_range(.034,.061)*lerpf(1.0,.72,spread)
  var height := rng.randf_range(.012,.023)*lerpf(1.0,.76,spread)
  var tone: Color = TONES[variant].lightened(rng.randf_range(-.11,.13))
  _creeping_shoots(surface,foot,axis,length,tone.darkened(.23),polar)
  _shoot(surface,foot,axis,length,height,tone,rng)
  if variant==2 and index in [1,3,6]:
   _sporophyte(surface,foot+axis*.013,heading,rng.randf_range(.021,.033))
 surface.set_material(skin)
 return Forms.finish(surface)

static func _creeping_shoots(surface: SurfaceTool, foot: Vector3, axis: Vector3, length: float,
 tone: Color, phase: float) -> void:
 for arm in 4:
  var fork := axis.rotated(Vector3.UP,phase+arm*1.47)
  var span := length*(.35+.27*pow(.5+.5*cos(arm*2.56+phase),1.2))
  var across := fork.cross(Vector3.UP)
  var base := foot+fork*.004-Vector3.UP*.002
  var tip := base+fork*span+Vector3.UP*(.0050+.0028*cos(phase+arm))
  Forms.leaflet(surface,base,tip,across,.00053,.00044,tone)
  for node in 4:
   var reach := .17+node*.207
   var p := base.lerp(tip,reach)+Vector3.UP*.0024
   for sign_x: float in [-1.0,1.0]:
    var out := (across*sign_x+fork*.59+Vector3.UP*.38).normalized()
    var end := p+out*(span*lerpf(.33,.19,reach))
    var blade_edge := out.cross(Vector3.UP)*(.00106-.00043*reach)
    var ridge := p.lerp(end,.48)+Vector3.UP*.00041
    Forms.triangle(surface,p,ridge+blade_edge,end,tone.lightened(.17*reach))
    Forms.triangle(surface,p,end,ridge-blade_edge,tone.darkened(.06))

static func _shoot(surface: SurfaceTool, foot: Vector3, axis: Vector3, length: float,
 height: float, tone: Color, rng: RandomNumberGenerator) -> void:
 var side := Vector3.UP.cross(axis)
 var bend := side*rng.randf_range(-.009,.009)
 var stem := PackedVector3Array()
 var radii := PackedFloat32Array()
 for node in 7:
  var t := float(node)/6.0
  var spine := foot+axis*(length*t)+bend*t*t
  spine.y += -.005+height*(.65*sin(t*2.26)+.43*t)
  stem.append(spine)
  radii.append(lerpf(.00080,.00024,t))
 Forms.tube(surface,stem,radii,tone.darkened(.31),4)
 for node in range(1,stem.size()-1):
  var taper := float(node)/stem.size()
  var reach := length*lerpf(.36,.107,taper)*rng.randf_range(.84,1.08)
  for bank: float in [-1.0,1.0]:
   var start := stem[node].lerp(stem[node+1],.14 if bank>0.0 else 0.0)
   var branch := (side*bank+axis*(.34+.19*taper)).normalized()
   _pinna(surface,start,branch,reach,tone.lightened(.12*taper))

static func _pinna(surface: SurfaceTool, start: Vector3, heading: Vector3, length: float,
 tone: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var tip := start+heading*length+Vector3.UP*(length*.14)
 Forms.leaflet(surface,start,tip,across,.00064,.00061,tone.darkened(.16))
 for index in 4:
  var step := .16+float(index)*.213
  var at := start.lerp(tip,step)+Vector3.UP*.00041
  for bank: float in [-1.0,1.0]:
   var blade := (across*bank+heading*.42+Vector3.UP*.22).normalized()
   var end := at+blade*(length*lerpf(.36,.15,step))
   var edge := blade.cross(Vector3.UP)*(.00115*(1.0-.57*step))
   var mid := at.lerp(end,.44)+Vector3.UP*.00048
   Forms.triangle(surface,at,mid+edge,end,tone.lightened(.18*step))
   Forms.triangle(surface,at,end,mid-edge,tone.darkened(.07))

static func _sporophyte(surface: SurfaceTool, foot: Vector3, heading: Vector3, height: float) -> void:
 var joint := foot+Vector3.UP*(height*.58)+heading*.002
 var bend := foot+Vector3.UP*height+heading*.005
 var capsule := bend+heading*.0014-Vector3.UP*.0011
 Forms.tube(surface,[foot,joint,bend,capsule],[.00046,.00041,.00035,.00026],Color("#925f32"),5)
 Forms.cluster(surface,capsule+heading*.0012-Vector3.UP*.0008,Vector3(.00163,.0010,.00121),
  heading.x,Color("#a27c43"),7,4,.11)
