extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BLOOM_UV := -2.13
const CALYX_UV := -2.14

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var dried := variant==2
 var phase := rng.randf_range(0.0,TAU)
 var height := rng.randf_range(.81,1.07)
 var nectar := PackedVector3Array()
 for stem in (3 if variant==1 else 2):
  var turn := phase+stem*2.399963
  var direction := _ray(turn)
  var foot := direction*(.022*stem)-Vector3.UP*.015
  var lean := direction*rng.randf_range(.038,.109)*(.76+.34*stem)
  var top := foot+Vector3.UP*(height*(1.0-.125*stem))+lean
  var tint := Color("#648252").lerp(Color("#8a7653"),.76 if dried else .13*stem)
  var points := PackedVector3Array()
  var radii := PackedFloat32Array()
  for node in 8:
   var t := node/7.0
   points.append(foot.lerp(top,t)-lean*(t-t*t))
   radii.append(lerpf(.0041,.0020,t))
  # The upright mint-family stems are square, with opposite pairs at the nodes.
  Forms.tube(surface,points,radii,tint,4,1.0,.0)
  for node in range(1,7):
   if dried and node<3:
    continue
   var facing := _ray(turn+node*PI*.5+rng.randf_range(-.16,.16))
   var size := rng.randf_range(.121,.156)*(1.13-.094*node)*(1.0-.11*stem)
   var green := Color("#4d703b").lerp(Color("#79975e"),rng.randf_range(.13,.61))
   if dried:
    green = green.lerp(Color("#817143"),.62)
   _leaf(surface,points[node],facing,size,green)
   _leaf(surface,points[node],-facing,size*rng.randf_range(.87,1.04),green.darkened(.045))
  var mouth := _head(surface,rng,top,turn,rng.randf_range(.87,1.06),variant)
  if not dried:
   nectar.append(mouth)
 return nectar

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _leaf(surface: SurfaceTool, node: Vector3, direction: Vector3, length: float, tint: Color) -> void:
 var petiole := node+(direction*.13+Vector3.UP*.058)*length
 Forms.tube(surface,[node,petiole],[.0017,.0010],tint.lightened(.12),4)
 var side := direction.cross(Vector3.UP)
 var last := PackedVector3Array()
 var rows := 22
 for row in rows+1:
  var t := float(row)/rows
  var rib := petiole+length*(direction*t+Vector3.UP*(.18*sin(PI*t)-.20*t*t))
  var blade := pow(maxf(0.0,sin(PI*t)),.86)*(1.25-.53*t)
  var width := length*.207*blade
  var edge := rib-Vector3.UP*width*.32
  var serration := .81 if row%2==0 else 1.0
  var band := PackedVector3Array([edge-side*width*serration,rib,edge+side*width*serration*.95])
  if row>0:
   var previous := float(row-1)/rows
   var old_mid := Vector2(.5,previous)
   var mid := Vector2(.5,t)
   Forms.leaf_triangle(surface,last[0],last[1],band[0],Vector2(0,previous),old_mid,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],band[1],band[0],old_mid,mid,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],last[2],band[1],old_mid,Vector2(1,previous),mid,tint.darkened(.06))
   Forms.leaf_triangle(surface,last[2],band[2],band[1],Vector2(1,previous),Vector2(1,t),mid,tint.darkened(.06))
  last = band

static func _head(surface: SurfaceTool, rng: RandomNumberGenerator, top: Vector3,
 phase: float, size: float, variant: int) -> Vector3:
 if variant==2:
  _dry_head(surface,top,phase,size)
  return Vector3.ZERO
 var bract := Color("#576c46").lerp(Color("#83728a"),.21+.24*variant)
 for index in 8:
  var direction := _ray(phase+index*TAU/8.0)
  var reach := rng.randf_range(.013,.027)*size
  var tip := top+direction*reach-Vector3.UP*(reach*.21)
  Forms.leaflet(surface,top,tip,direction.cross(Vector3.UP),reach*.21,reach*.12,bract)
 # Outer flowers arc out. Shorter, more upright flowers and buds fill the center.
 var nectar := Vector3.ZERO
 for rank in 3:
  var count := 19-rank*5
  for index in count:
   var ray := _ray(phase+index*TAU/count+.68*rank+rng.randf_range(-.071,.071))
   var root := top+(Vector3.UP*(.005+.004*rank)+ray*(.013-.0045*rank))*size
   var calyx_tip := root+(Vector3.UP*(.004+.0014*rank)+ray*(.006-.0019*rank))*size
   var vigor := size*rng.randf_range(.84,1.19)
   var tone := (.5+.5*sin(index*2.51+rank*1.73))*.31
   var calyx := Color("#596843").lerp(Color("#766479"),tone)
   Forms.tube(surface,[root,calyx_tip],[.00108*vigor,.00123*vigor],calyx,6)
   if rank!=2 or (variant==1 and index%3==0):
    var petals := Color("#aa76ac").lerp(Color("#cba0cc"),tone+.28*variant)
    var mouth := _flower(surface,calyx_tip,ray,vigor,rank,petals)
    if rank==0 and index==0:
     nectar = mouth
   else:
    var bud := calyx_tip+(ray*.002+Vector3.UP*.006)*vigor
    Forms.tube(surface,[calyx_tip,bud],[.00132*vigor,.00023*vigor],Color("#b484b5"),5)
 surface.set_uv2(Vector2(-1,-1))
 return nectar

static func _dry_head(surface: SurfaceTool, top: Vector3, phase: float, size: float) -> void:
 var center := top+Vector3.UP*(.008*size)
 surface.set_uv2(Vector2(.5,CALYX_UV))
 Forms.cluster(surface,center,Vector3(.012,.008,.012)*size,phase,Color("#634f3f"),9,5)
 # Persistent, tightly packed calyces radiate across the shoulder and the top.
 for index in 66:
  var rise := -.27+1.27*(index+.5)/66.0
  var ray := _ray(phase+index*2.399963)*sqrt(1.0-rise*rise)+Vector3.UP*rise
  var root := center+ray*Vector3(.009,.005,.009)*size
  var tip := root+ray*(.0063+.0012*sin(index*3.61))*size
  var tint := Color("#78654f").lerp(Color("#a79977"),.45+.29*sin(phase+index*2.12))
  Forms.tube(surface,[root,tip-ray*.0015*size,tip],[.00099*size,.00128*size,.00151*size],tint,7)
  _calyx_teeth(surface,root,tip,size,tint)
 surface.set_uv2(Vector2(-1,-1))
 for index in 4:
  var ray := _ray(phase+index*1.69)
  var tip := top+(ray*.010-Vector3.UP*.013)*size
  Forms.leaflet(surface,top,tip,ray.cross(Vector3.UP),.0019*size,.0014*size,Color("#7f6c49"))

static func _calyx_teeth(surface: SurfaceTool, root: Vector3, tip: Vector3,
 vigor: float, tint: Color) -> void:
 var axis := (tip-root).normalized()
 var cross := axis.cross(Vector3.RIGHT).normalized()
 for tooth in 5:
  var out := cross.rotated(axis,tooth*TAU/5.0)
  var end := tip+out*.00115*vigor
  var half := axis.cross(out)*.00057*vigor
  Forms.triangle(surface,end-half,end+half,end+(axis*.0012+out*.00048)*vigor,tint.lightened(.17))

static func _flower(surface: SurfaceTool, start: Vector3, ray: Vector3,
 size: float, rank: int, tone: Color) -> Vector3:
 var side := ray.cross(Vector3.UP)
 var base := start+(ray*.003+Vector3.UP*(.004+.0015*rank))*size
 var arch := start+(ray*(.009-.0015*rank)+Vector3.UP*(.006+.004*rank))*size
 var mouth := arch+(ray*(.0068-.0016*rank)+Vector3.UP*(.001+.0037*rank))*size
 surface.set_uv2(Vector2(.5,BLOOM_UV))
 Forms.tube(surface,[start,base,arch,mouth],[.00101*size,.00103*size,.00138*size,.00167*size],tone,8)
 var hood := mouth+(ray*.0053+Vector3.UP*.0034)*size
 var apex := mouth.lerp(hood,.56)+Vector3.UP*.0017*size
 Forms.tube(surface,[mouth,apex,hood],[.00113*size,.00091*size,.00032*size],tone.lightened(.12),7,.78)
 var lip := mouth+(ray*.0039-Vector3.UP*.0017)*size
 var curve := lip+(ray*.0029-Vector3.UP*.0020)*size
 var rim := curve+(ray*.0013-Vector3.UP*.0003)*size
 var spread := side*.00154*size
 Forms.triangle(surface,mouth-spread*.76,mouth+spread*.76,lip,tone.lightened(.025))
 for sign: float in [-1.0,1.0]:
  var shoulder := lip+spread*sign
  var flank := curve+spread*.91*sign
  Forms.triangle(surface,lip,mouth+spread*.76*sign,shoulder,tone.lightened(.04))
  Forms.triangle(surface,lip,shoulder,flank,tone.lightened(.08))
  Forms.triangle(surface,lip,flank,curve,tone.lightened(.10))
  Forms.triangle(surface,curve,flank,rim+spread*.51*sign,tone.lightened(.13))
  Forms.triangle(surface,curve,rim+spread*.51*sign,rim,tone.lightened(.12))
 for side_sign: float in [-1.0,1.0]:
  var filament := mouth+side*(.00040*size*side_sign)
  var elbow := filament+(ray*.0022+Vector3.UP*.0035)*size
  var anther := elbow+(ray*.0034+Vector3.UP*.0041)*size
  Forms.tube(surface,[filament,elbow,anther],[.00013*size,.00011*size,.00018*size],tone.lightened(.29),4)
 surface.set_uv2(Vector2(-1,-1))
 return mouth
