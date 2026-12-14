extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"RoundLeavedSundew"
const RED_STEM := Color("#a7534b")
const GLAND := Color("#aa3a55")
const DEWDROP := Color("#adc3b8")
const SIDES := 18
enum { GREEN, RED, BLOOM, FRUIT }

static var rosettes: Dictionary[int,ArrayMesh] = {}
static var foliage := _foliage_material()
static var droplets := _dew_material()

static func _foliage_material() -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.vertex_color_is_srgb = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .53
 material.metallic_specular = .29
 return material

static func _dew_material() -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.vertex_color_is_srgb = true
 material.roughness = .16
 material.metallic_specular = .78
 material.metallic = .08
 return material

static func rosette(variant: int) -> ArrayMesh:
 if rosettes.has(variant):
  return rosettes[variant]
 var rng := RandomNumberGenerator.new()
 rng.seed = 388671+variant*137
 var plant := Forms.start()
 var dew := Forms.start()
 var phase := rng.randf_range(0.0,TAU)
 var crown := Vector3.UP*rng.randf_range(.009,.014)
 Forms.tube(plant,[Vector3.ZERO,crown*.57,crown],[.002,.0016,.0015],RED_STEM.darkened(.20),6)
 for index in 7+variant%2:
  var bearing := Vector3.RIGHT.rotated(Vector3.UP,phase+index*2.399963+rng.randf_range(-.17,.17))
  var young := index>4
  var distance := rng.randf_range(.023,.041)*(.70 if young else 1.0)
  var height := rng.randf_range(.004,.013)+(.009 if young else 0.0)
  var roundness := rng.randf_range(.0051,.0075)*(.85 if young else 1.0)
  var axis := (bearing+Vector3.UP*(rng.randf_range(-.16,.48)+(.32 if young else 0.0))).normalized()
  var side := axis.cross(Vector3.UP).normalized()
  var hub := crown+bearing*distance+Vector3.UP*height
  var attachment := hub-axis*roundness*.83
  var midrib := crown.lerp(attachment,.49)+Vector3.UP*.0007
  var tint := Color("#729145").lerp(Color("#985143"),rng.randf_range(.13,.46)+(.34 if variant==RED else .0))
  Forms.tube(plant,[crown,midrib,attachment],[.00103,.00078,.00072],
   tint.lerp(RED_STEM,.52),6,.71)
  _petiole_hairs(plant,crown,midrib,attachment,side)
  _blade(plant,dew,Transform3D(Basis(axis,side.cross(axis),side),hub),roundness,tint,rng)
 if variant==BLOOM or variant==FRUIT:
  _flower_stem(plant,crown,phase,rng.randf_range(.078,.116),variant==FRUIT)
 var mesh := Forms.finish(plant)
 mesh.surface_set_material(0,foliage)
 Forms.finish(dew,mesh)
 mesh.surface_set_material(1,droplets)
 rosettes[variant] = mesh
 return mesh

static func _petiole_hairs(surface: SurfaceTool, start: Vector3, middle: Vector3, tip: Vector3, side: Vector3) -> void:
 for index in 6:
  var place := middle.lerp(tip,(index+.5)/6.0) if index>=2 else start.lerp(middle,(index+1)/3.0)
  var tilt := side*(.00037 if index%2==0 else -.00037)
  var anchor := place+Vector3.UP*.00054
  Forms.triangle(surface,anchor-side*.00012,anchor+side*.00012,anchor+tilt+Vector3.UP*.00086,
   RED_STEM.lightened(.26))

static func _blade_point(frame: Transform3D, radius: float, disk: Vector2) -> Vector3:
 var rim := disk.length_squared()
 var bowl := (.13*rim+.09*maxf(0.0,disk.x)*rim)*radius
 return frame*Vector3(disk.x*radius*.83,bowl,disk.y*radius*1.09)

static func _blade(surface: SurfaceTool, dew: SurfaceTool, frame: Transform3D,
 radius: float, tint: Color, rng: RandomNumberGenerator) -> void:
 for index in SIDES:
  var angle := index*TAU/SIDES
  var from := Vector2.from_angle(angle)
  var to := Vector2.from_angle((index+1)*TAU/SIDES)
  var margin := _blade_point(frame,radius,from)
  var next := _blade_point(frame,radius,to)
  var middle := _blade_point(frame,radius,from*.50)
  var next_middle := _blade_point(frame,radius,to*.50)
  var lip := tint.lerp(RED_STEM,.25+.15*cos(angle)*cos(angle))
  Forms.triangle(surface,frame.origin,middle,next_middle,tint.lightened(.042*sin(angle*3.0)))
  Forms.triangle(surface,middle,margin,next_middle,lip)
  Forms.triangle(surface,margin,next,next_middle,lip.lightened(.064))
  var radial := (frame.basis.x*from.x+frame.basis.z*from.y).normalized()
  _tentacle(surface,dew,margin,radial,frame.basis.y,rng.randf_range(.0032,.0052))
  if index%2==0:
   var between := from.lerp(to,.50).normalized()
   var bearing := (frame.basis.x*between.x+frame.basis.z*between.y).normalized()
   _tentacle(surface,dew,_blade_point(frame,radius,between*.88),bearing,frame.basis.y,.00330)
 for index in 18:
  var spot := Vector2.from_angle(index*2.399963)*sqrt((index+.5)/18.0)*.83
  var radial := (frame.basis.x*spot.x+frame.basis.z*spot.y).normalized()
  _tentacle(surface,dew,_blade_point(frame,radius,spot),radial,frame.basis.y,rng.randf_range(.0011,.0029))

static func _tentacle(surface: SurfaceTool, dew: SurfaceTool, base: Vector3,
 outward: Vector3, up: Vector3, reach: float) -> void:
 var knee := base+up*reach*.46+outward*reach*.25
 var gland := base+up*reach*.82+outward*reach*.64
 var cap := clampf(reach*.128,.00019,.00057)
 Forms.tube(surface,[base,knee,gland],[cap*.35,cap*.28,cap*.35],GLAND,3,1.0,0.0)
 if reach>=.0032:
  Forms.cluster(surface,gland,Vector3.ONE*cap*.66,1.45,GLAND.darkened(.05),5,2,.12)
 var drop := gland+up*cap*.52
 Forms.cluster(dew,drop,Vector3(cap*.83,cap,cap*.83),2.3,
  DEWDROP.lerp(GLAND,.18),5,3,.06)

static func _flower_stem(surface: SurfaceTool, foot: Vector3, phase: float,
 height: float, fruiting: bool) -> void:
 var direction := Vector3.RIGHT.rotated(Vector3.UP,phase+.73)
 var crest := foot+Vector3.UP*height+direction*.0095
 var elbow := crest-Vector3.UP*.017
 var tip := crest+direction*.0085-Vector3.UP*.006
 Forms.tube(surface,[foot,foot+Vector3.UP*height*.42,elbow,crest,tip],
  [.00105,.00090,.00070,.00057,.00028],RED_STEM,6)
 for rank in 5:
  var t := rank/4.0
  var node := elbow.lerp(crest,t/.6) if t<.6 else crest.lerp(tip,(t-.6)/.4)
  var lateral := direction.rotated(Vector3.UP,(1.0-2.0*float(rank%2))*.75)
  var base := node+lateral*(.0048-.0023*t)+Vector3.UP*.0026
  Forms.tube(surface,[node,node.lerp(base,.45)-Vector3.UP*.0011,base],
   [.00041,.00034,.00024],RED_STEM.darkened(.05),5)
  if fruiting and rank<3:
   _capsule(surface,base,lateral,rank)
  elif rank==1 and not fruiting:
   _flower(surface,base,lateral)
  else:
   Forms.cluster(surface,base+Vector3.UP*.0012,Vector3(.00118,.00180,.00122)*(1.0-.24*t),
    float(rank),Color("#914945"),7,4,.19)

static func _flower(surface: SurfaceTool, base: Vector3, heading: Vector3) -> void:
 const WHITE := Color("#f0edde")
 var face := (Vector3.UP+heading*.36).normalized()
 var side := heading.cross(face).normalized()
 var center := base+face*.0012
 for petal in 5:
  var radial := side.rotated(face,petal*TAU/5.0)
  var tangent := face.cross(radial)
  var shoulder := center+radial*.0023
  var tip := center+radial*.0032+face*.00042
  var lip_a := shoulder+tangent*.00108+face*.00030
  var lip_b := shoulder-tangent*.00108+face*.00025
  Forms.triangle(surface,center,lip_a,shoulder,WHITE.darkened(.08))
  Forms.triangle(surface,center,shoulder,lip_b,WHITE)
  Forms.triangle(surface,shoulder,lip_a,tip,WHITE)
  Forms.triangle(surface,shoulder,tip,lip_b,WHITE.lightened(.15))
  var anther := center+radial*.00105+face*.00067
  Forms.tube(surface,[center,anther],[.00012,.000085],WHITE,4)
  Forms.cluster(surface,anther,Vector3(.00028,.00018,.00021),.4,Color("#c3a252"),5,2)
 Forms.cluster(surface,center+face*.00038,Vector3(.00046,.00045,.00043),.5,
  Color("#b1a266"),6,3,.10)

static func _capsule(surface: SurfaceTool, base: Vector3, heading: Vector3, stage: int) -> void:
 var cup := Color("#855844") if stage==0 else Color("#8b924e")
 var face := (Vector3.UP+heading*.38).normalized()
 var center := base+face*.0015
 if stage>0:
  Forms.cluster(surface,center,Vector3(.00135,.00215,.00131),.2,cup,7,4,.12)
 else:
  for valve in 3:
   var radial := heading.rotated(Vector3.UP,valve*TAU/3.0)
   var edge := radial.cross(face)*.00039
   var middle := center+radial*.00135
   var rim := center+radial*.00205+face*.0018
   Forms.triangle(surface,base,middle-edge,middle+edge,cup.darkened(.16))
   Forms.triangle(surface,middle-edge,rim,middle+edge,cup.lightened(.16))
 for sepal in 5:
  var tip := center+heading.rotated(Vector3.UP,sepal*TAU/5.0)*.00131+face*.0014
  Forms.leaflet(surface,base,tip,heading.cross(face),.00041,.00022,Color("#714b3c"))
