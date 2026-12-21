extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"Hobblebush"
const BASE_BARK := Color("#706754")
const NEW_WOOD := Color("#8d7050")
const PETIOLE := Color("#9c9b59")
const MARGIN := [
 Vector2(0,0),Vector2(.29,-.10),Vector2(.63,-.075),Vector2(.88,.046),
 Vector2(.99,.223),Vector2(.95,.401),Vector2(.78,.582),Vector2(.60,.714),
 Vector2(.29,.866),Vector2(0,1)
]

static func shrub(seed: int, layered: bool, fruiting: bool, ground_at: Callable,
 stems: Material, leaves: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var wood := Forms.start()
 var blades := Forms.start()
 var root_tip := Vector3.INF
 var fruit_sample := Vector3.INF
 for index in 6:
  var angle := index*TAU/6.0+rng.randf_range(-.20,.20)
  var ray := Vector3(cos(angle),0,sin(angle))
  var ground_layer := layered and index==0
  if ground_layer:
   ray = Vector3.RIGHT
  var reach := 1.48 if ground_layer else rng.randf_range(.69,1.17)
  var height := rng.randf_range(.83,1.44)
  var drift := Vector3.UP.cross(ray)*rng.randf_range(-.19,.21)
  var path := PackedVector3Array()
  var thickness := PackedFloat32Array()
  var base: float = ground_at.call(ray*.049)
  for row in 13:
   var t := row/12.0
   var point := ray*(.049+reach*t)+drift*t*t
   var arch := height*sin(t*(PI if ground_layer else 2.17))
   if ground_layer:
    point.y = float(ground_at.call(point))+arch+lerpf(-.041,-.008,t)
   else:
    point.y = base+arch+.26*t-.041
   path.append(point)
   thickness.append(lerpf(.033,.005,t)*rng.randf_range(.92,1.10))
  Forms.tube(wood,path,thickness,BASE_BARK.lightened(rng.randf_range(-.10,.07)),10,.92,.11)
  if ground_layer:
   root_tip = path[-1]
   _daughter(wood,blades,root_tip,ray,rng)
  for fork in 3:
   var joint := path[4+fork*3]
   var tangent := joint.direction_to(path[5+fork*3])
   var hand := 1.0 if (index+fork)%2==0 else -1.0
   var limb := ray.rotated(Vector3.UP,hand*rng.randf_range(.57,1.05))
   var end := joint+limb*rng.randf_range(.20,.32)+Vector3.UP*rng.randf_range(.13,.25)
   var elbow := joint.lerp(end,.49)+tangent*.032
   Forms.tube(wood,PackedVector3Array([joint,elbow,end]),
    PackedFloat32Array([.011,.0060,.0022]),NEW_WOOD,7,.93,.12)
   for pair in 2:
    var node := elbow.lerp(end,.12+.58*pair)
    var heading := limb.rotated(Vector3.UP,hand*.52*pair)
    _leaf_pair(wood,blades,node,heading,rng)
   if fruiting and fork==2 and not ground_layer:
    var sample := _fruit_cyme(wood,end,limb,rng)
    if fruit_sample==Vector3.INF:
     fruit_sample = sample
 var mesh := Forms.finish(wood)
 Forms.finish(blades,mesh)
 mesh.surface_set_material(0,stems)
 mesh.surface_set_material(1,leaves)
 if root_tip!=Vector3.INF:
  mesh.set_meta(&"layer_tip",root_tip)
 if fruit_sample!=Vector3.INF:
  mesh.set_meta(&"fruit_cluster",fruit_sample)
 return mesh

static func _daughter(wood: SurfaceTool, blades: SurfaceTool, soil: Vector3,
 ray: Vector3, rng: RandomNumberGenerator) -> void:
 # The daughter shoot rises from the buried tip of the parent branch.
 var knee := soil+ray*.035+Vector3.UP*.127
 var tip := knee+ray*.039+Vector3.UP*.226
 Forms.tube(wood,PackedVector3Array([soil-Vector3.UP*.039,knee,tip]),
  PackedFloat32Array([.014,.010,.003]),NEW_WOOD,8)
 _leaf_pair(wood,blades,knee.lerp(tip,.37),ray,rng,.68)
 _leaf_pair(wood,blades,knee.lerp(tip,.89),ray.rotated(Vector3.UP,PI*.48),rng,.60)

static func _leaf_pair(wood: SurfaceTool, blades: SurfaceTool, node: Vector3, shoot: Vector3,
 rng: RandomNumberGenerator, scale := 1.0) -> void:
 var tint := Color("#4d702e").lerp(Color("#789045"),rng.randf_range(.08,.70))
 for hand: float in [-1.0,1.0]:
  var axis := shoot.rotated(Vector3.UP,hand*rng.randf_range(1.03,1.43))
  axis.y = rng.randf_range(-.25,.18)
  axis = axis.normalized()
  var cross := Vector3.UP.cross(axis).normalized().rotated(axis,rng.randf_range(-.45,.48))
  var length := scale*rng.randf_range(.123,.193)
  var blade_base := node+axis*length*rng.randf_range(.24,.51)+Vector3.UP*.010
  Forms.tube(wood,PackedVector3Array([node,node.lerp(blade_base,.56)+Vector3.UP*.008,blade_base]),
   PackedFloat32Array([.0026*scale,.0021*scale,.0013*scale]),PETIOLE,5)
  _leaf_blade(blades,blade_base,axis,cross,length,tint.lightened(rng.randf_range(-.07,.095)))

static func _leaf_blade(surface: SurfaceTool, base: Vector3, axis: Vector3, cross: Vector3,
 length: float, tone: Color) -> void:
 var normal := axis.cross(cross).normalized()
 var strips := (MARGIN.size()-1)*4
 for hand: float in [-1.0,1.0]:
  var last := PackedVector3Array([base,base,base])
  for row in range(1,strips+1):
   var rank := float(row)/strips
   var edge_id := mini(floori(row/4.0),MARGIN.size()-2)
   var edge: Vector2 = MARGIN[edge_id].lerp(MARGIN[edge_id+1],float(row-edge_id*4)/4.0)
   if row%2==0 and row>4 and row<strips-2:
    edge.x *= .924
    edge.y += .008
   var width := hand*length*edge.x*.425*(.96 if hand<0 else 1.0)
   var mid := base+axis*length*rank+normal*length*(.11*sin(PI*rank)-.09*rank*rank)
   var edge_point := base+axis*length*edge.y+cross*width
   var pleat := length*.019*edge.x*cos(rank*TAU*8.0)
   var transition := mid.lerp(edge_point,.55)+normal*(.014*length+pleat)
   if row==strips:
    edge_point = mid
    transition = mid
   var next := PackedVector3Array([mid,transition,edge_point])
   for strip in 2:
    var u := .5+hand*strip*.25
    var step := Vector2(hand*.25,0)
    var v := float(row-1)/strips
    var a := Vector2(u,v)
    var b := a+step
    var c := Vector2(u,rank)
    var d := c+step
    var tint := tone.darkened(.066*strip).lightened(.026*cos(rank*TAU*8.0))
    if hand>0.0:
     if row>1:
      Forms.leaf_triangle(surface,last[strip],last[strip+1],next[strip],a,b,c,tint)
     if row<strips:
      Forms.leaf_triangle(surface,next[strip],last[strip+1],next[strip+1],c,b,d,tint)
    else:
     if row>1:
      Forms.leaf_triangle(surface,last[strip],next[strip],last[strip+1],a,c,b,tint)
     if row<strips:
      Forms.leaf_triangle(surface,next[strip],next[strip+1],last[strip+1],c,d,b,tint)
   last = next

static func _fruit_cyme(wood: SurfaceTool, shoot: Vector3, direction: Vector3,
 rng: RandomNumberGenerator) -> Vector3:
 var stalk := Color("#995354")
 var neck := shoot+direction*.055+Vector3.UP*.032
 var crown := neck+direction*.036+Vector3.UP*.026
 Forms.tube(wood,PackedVector3Array([shoot,neck,crown]),PackedFloat32Array([.004,.0027,.0020]),stalk,6)
 for fork in 6:
  var angle := fork*TAU/6+rng.randf_range(-.25,.25)
  var ray := Vector3(cos(angle),0,sin(angle))
  var arm := crown+ray*rng.randf_range(.031,.052)+Vector3.UP*rng.randf_range(.005,.024)
  Forms.tube(wood,PackedVector3Array([crown,arm]),PackedFloat32Array([.0018,.0012]),stalk,5)
  for drupe in rng.randi_range(3,5):
   var pedicel := ray.rotated(Vector3.UP,(drupe-1.6)*.69)*rng.randf_range(.009,.022)
   var tip := arm+pedicel+Vector3.UP*rng.randf_range(-.003,.015)
   Forms.tube(wood,PackedVector3Array([arm,tip]),PackedFloat32Array([.0011,.0007]),stalk,5)
   var size := rng.randf_range(.0038,.0054)
   var ripe := rng.randf()<.36
   var color := Color("#392838").lerp(Color("#58314b"),rng.randf()) if ripe else \
    Color("#a22e27").lerp(Color("#cf5a48"),rng.randf())
   Forms.cluster(wood,tip+Vector3.UP*size*.58,Vector3(.86,1.13,.86)*size,angle,color,8,5,.28)
 return crown
