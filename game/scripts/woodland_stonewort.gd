extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"Stonewort"
const MIN_CLEARANCE := .027
const MORPHS := 3

static func clump(index: int, material: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 83291+index*359
 var surface := Forms.start()
 var stem_count := 2+index%2
 for stem in stem_count:
  var angle := rng.randf_range(0.0,TAU)
  var lean := Vector3(cos(angle),0,sin(angle))
  var base := lean*rng.randf_range(.012,.028)
  var curve := lean*rng.randf_range(.026,.061)
  var height := rng.randf_range(.135,.218)
  var joints := 4+stem%2
  var stem_color := Color("#9b9d78").lerp(Color("#678057"),rng.randf_range(.12,.82))
  var axis := PackedVector3Array([base-Vector3.UP*.032])
  var radii := PackedFloat32Array([.0038])
  for node in range(joints+1):
   var rise := float(node)/joints
   axis.append(base+curve*rise*rise+Vector3.UP*height*rise)
   radii.append(lerpf(.0033,.0014,rise))
  Forms.tube(surface,axis,radii,stem_color,5)
  for node in range(2,axis.size()):
   var rise := float(node-1)/joints
   var span := lerpf(.040,.066,sin(PI*rise*.94))*lerpf(1.0,.51,pow(rise,2.5))
   var branch_color := stem_color.lerp(Color("#526e3c"),rise*.82).darkened(.04)
   _whorl(surface,axis[node],span,angle+node*.46,branch_color,rng)
 var result := Forms.finish(surface)
 result.surface_set_material(0,material)
 return result

static func _whorl(surface: SurfaceTool, joint: Vector3, span: float, angle: float,
 tone: Color, rng: RandomNumberGenerator) -> void:
 var count := rng.randi_range(5,7)
 for branch in count:
  var phase := angle+branch*TAU/count+rng.randf_range(-.095,.095)
  var radial := Vector3(cos(phase),0,sin(phase))
  var length := span*rng.randf_range(.71,1.19)
  var elbow := joint+(radial+Vector3.UP*.23)*length*.52
  var tip := joint+(radial+Vector3.UP*.53)*length
  var shade := tone.lightened(rng.randf_range(-.10,.17))
  Forms.tube(surface,PackedVector3Array([joint,elbow,tip]),
   PackedFloat32Array([.00175,.00123,.00057]),shade,4)
  if branch%3==0:
   var tine := elbow+(radial*.36+Vector3.UP*.57+radial.cross(Vector3.UP)*.28)*length
   Forms.tube(surface,PackedVector3Array([elbow,tine]),
    PackedFloat32Array([.0010,.00038]),shade,4)
