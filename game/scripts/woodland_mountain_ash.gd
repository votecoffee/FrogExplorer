extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"AmericanMountainAsh"
const BARK := Color(.37,.335,.301)
const TWIG := Color(.35,.219,.15)
const RACHIS := Color(.45,.49,.237)

static func mesh_for(forked: bool, bark: Material, leaves: Material, fruit: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 410383 + (51 if forked else 0)
 var wood := Forms.start()
 var blades := Forms.start()
 var pomes := Forms.start()
 var trunk := PackedVector3Array([Vector3(0,-.08,0),Vector3(.03,.61,-.02),
  Vector3(-.05,1.32,.01),Vector3(-.17,1.92,.06),Vector3(-.26,2.46,.11),Vector3(-.22,2.92,.14)])
 Forms.tube(wood,trunk,PackedFloat32Array([.086,.067,.052,.036,.019,.002]),BARK,12,.93,.085,true)
 if forked:
  var fork := PackedVector3Array([trunk[1],Vector3(.21,1.47,-.04),
   Vector3(.37,2.07,-.05),Vector3(.51,2.63,-.10)])
  Forms.tube(wood,fork,PackedFloat32Array([.048,.031,.015,.002]),BARK,10,.94,.08,true)
  _leader(wood,blades,pomes,fork,6,.74,rng)
 _leader(wood,blades,pomes,trunk.slice(1),9,1.0,rng)
 var mesh := Forms.finish(wood)
 Forms.finish(blades,mesh)
 Forms.finish(pomes,mesh)
 mesh.surface_set_material(0,bark)
 mesh.surface_set_material(1,leaves)
 mesh.surface_set_material(2,fruit)
 return mesh

static func _leader(wood: SurfaceTool, blades: SurfaceTool, pomes: SurfaceTool,
 stem: PackedVector3Array, branches: int, spread: float, rng: RandomNumberGenerator) -> void:
 var phase := rng.randf_range(-PI,PI)
 for index in branches:
  var t := (index+.61)/branches
  var rank := t*(stem.size()-1)
  var section := int(rank)
  var root := stem[section].lerp(stem[section+1],rank-section)
  var angle := phase+index*2.399963
  var reach := spread*1.04*pow(sin(PI*(.11+.84*t)),.74)*rng.randf_range(.79,1.11)
  var out := Vector3(cos(angle),0,sin(angle))
  var turn := out.rotated(Vector3.UP,rng.randf_range(-.33,.33))
  var bend := root+out*reach*.22+Vector3.UP*(.078+.08*t)
  var elbow := bend+out*reach*.27+Vector3.UP*(.074+.08*t)
  var end := elbow+turn*reach*.53+Vector3.UP*rng.randf_range(.14,.29)
  var width := .008+.019*(1.0-t)
  Forms.tube(wood,PackedVector3Array([root,bend,elbow,end]),
   PackedFloat32Array([width,width*.83,width*.57,.0023]),BARK.lerp(TWIG,.28),8,.95,.1,true)
  for shoot in 2:
   var joint := elbow.lerp(end,.24+.60*shoot)
   var bearing := turn.rotated(Vector3.UP,rng.randf_range(.46,.88)*(1 if shoot==0 else -1))
   var twig_tip := joint+bearing*rng.randf_range(.19,.35)+Vector3.UP*rng.randf_range(.14,.32)
   Forms.tube(wood,PackedVector3Array([joint,twig_tip]),PackedFloat32Array([.0054,.0017]),TWIG,6)
   for leaf in 4:
    var node := joint.lerp(twig_tip,.16+.25*leaf)
    var yaw := rng.randf_range(.67,1.13)*(1 if leaf%2==0 else -1)
    var heading := bearing.rotated(Vector3.UP,yaw)
    heading.y = rng.randf_range(-.28,.23)
    _compound(wood,blades,node,heading.normalized(),rng)
   if shoot==1 and (index%3==0 or index==branches-2):
    _fruit_head(wood,pomes,twig_tip,bearing,rng)

static func _compound(wood: SurfaceTool, blades: SurfaceTool, base: Vector3,
 heading: Vector3, rng: RandomNumberGenerator) -> void:
 var length := rng.randf_range(.19,.265)
 var cross := Vector3.UP.cross(heading).normalized()
 cross = cross.rotated(heading,rng.randf_range(-.45,.45))
 var up := heading.cross(cross)
 var shoulder := base+heading*length*.47+up*.014
 var end := base+heading*length-up*.012
 Forms.tube(wood,PackedVector3Array([base,shoulder,end]),PackedFloat32Array([.0016,.0011,.0006]),RACHIS,5)
 var pairs := rng.randi_range(5,7)
 var shade := Color(.222,.408,.143).lerp(Color(.386,.489,.170),rng.randf_range(0,.56))
 for index in pairs:
  var rank := float(index)/(pairs-1)
  var t := lerpf(.21,.91,rank)
  var node := base.lerp(shoulder,t/.47) if t<.47 else shoulder.lerp(end,(t-.47)/.53)
  for side: float in [-1.0,1.0]:
   var size := length*(.27+.065*sin(PI*rank)-.09*rank)*rng.randf_range(.89,1.10)
   var axis := (cross*side+heading*(.36+.44*rank)-up*rng.randf_range(.02,.26)).normalized()
   _blade(blades,node+heading*side*.0018,axis,up,size,shade)
 _blade(blades,end,(heading-up*.10).normalized(),up,length*.26,shade.lightened(.035))

static func _blade(surface: SurfaceTool, base: Vector3, axis: Vector3, up: Vector3,
 length: float, shade: Color) -> void:
 var across := up.cross(axis).normalized()
 var previous := PackedVector3Array([base,base,base])
 var segments := 20
 for row in range(1,segments+1):
  var t := float(row)/segments
  var outline := length*.146*pow(sin(PI*t),.82)*lerpf(1.35,.57,t)
  # Leading edges climb to a tooth, then drop into a shallow, forward-facing notch.
  var notch := row>3 and row<18 and row%2==0
  var spine := base+axis*length*t+up*length*.065*sin(PI*t)
  var tooth := spine+axis*(length*.018 if notch else length*.025)
  if row==segments:
   tooth = spine
  var flank := up*outline*.36
  var edge := outline*(.73 if notch else 1.0)
  var next := PackedVector3Array([tooth-across*edge-flank,spine,tooth+across*edge*.96-flank])
  var before := float(row-1)/segments
  for side in 2:
   var u := float(side)*.5
   var a := Vector2(u,before)
   var b := Vector2(u+.5,before)
   var c := Vector2(u,t)
   var d := Vector2(u+.5,t)
   var tint := shade.darkened(.065) if side==0 else shade
   if row>1:
    Forms.leaf_triangle(surface,previous[side],previous[side+1],next[side],a,b,c,tint)
   if row<segments:
    Forms.leaf_triangle(surface,next[side],previous[side+1],next[side+1],c,b,d,tint)
  previous = next

static func _fruit_head(wood: SurfaceTool, pomes: SurfaceTool, base: Vector3,
 bearing: Vector3, rng: RandomNumberGenerator) -> void:
 var neck := base+bearing*.052+Vector3.UP*.051
 var top := neck+bearing*.027+Vector3.UP*.038
 var stalk := Color(.52,.19,.119)
 Forms.tube(wood,PackedVector3Array([base,neck,top]),PackedFloat32Array([.0031,.0023,.0014]),stalk,6)
 for fork in rng.randi_range(5,7):
  var angle := fork*2.399963+rng.randf_range(-.27,.27)
  var radial := Vector3(cos(angle),0,sin(angle))
  var joint := neck.lerp(top,rng.randf_range(.09,.91))
  var arm := joint+radial*rng.randf_range(.018,.043)+Vector3.UP*rng.randf_range(.015,.043)
  Forms.tube(wood,PackedVector3Array([joint,arm]),PackedFloat32Array([.0016,.00105]),stalk,5)
  for pome in rng.randi_range(4,6):
   var offset := radial.rotated(Vector3.UP,.90*pome-.96)*rng.randf_range(.009,.028)
   var stem := arm+offset+Vector3.UP*rng.randf_range(.004,.020)
   var axis := (stem-arm).normalized()
   var size := rng.randf_range(.0039,.0051)
   var center := stem+axis*size*.78
   var tone := Color(.49,.054,.031).lerp(Color(.922,.230,.061),rng.randf())
   Forms.tube(wood,PackedVector3Array([arm,stem]),PackedFloat32Array([.0011,.0007]),stalk,5)
   Forms.cluster(pomes,center,Vector3(1.03,.95,1.0)*size,angle,tone,8,5,.26)
   Forms.cluster(pomes,center+axis*size*.89,Vector3.ONE*size*.265,angle,Color(.246,.077,.049),5,3,.14)
