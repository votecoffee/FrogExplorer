extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"StripedMaple"
const TRUNK := Color("#576c4b")
const BRANCH := Color("#667b46")
const TWIG := Color("#807451")
const PETIOLE := Color("#949957")
# Upper-pointing lateral lobes, shallow sinuses, and a short heart-shaped base.
const LEAF_MARGIN := [
 Vector2(0,0),Vector2(.23,-.046),Vector2(.46,-.022),Vector2(.65,.079),
 Vector2(.79,.207),Vector2(.89,.349),Vector2(.95,.496),Vector2(1.02,.676),
 Vector2(.85,.660),Vector2(.67,.600),Vector2(.553,.630),Vector2(.488,.764),
 Vector2(.32,.862),Vector2(.14,.945),Vector2(0,1.026)
]

static func sapling(variant: int, bark: Material, foliage: Material, seed_wings: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 682071+variant*137
 var wood := Forms.start()
 var leaves := Forms.start()
 var fruit := Forms.start()
 var blade := _leaf_profile()
 var stem := PackedVector3Array([Vector3(0,-.095,0),Vector3(-.035,.45,.014),
  Vector3(.012,1.04,-.027),Vector3(.045,1.65,.045),Vector3(-.074,2.21,.088),
  Vector3(-.205,2.77,.134),Vector3(-.29,3.29,.200),Vector3(-.22,3.64,.241)])
 var mature := variant!=2
 Forms.tube(wood,stem,PackedFloat32Array([.086,.065,.059,.044,.032,.022,.011,.003]),
  TRUNK,18,.93,.085,true)
 var samples := PackedVector3Array()
 if variant==1:
  var fork := PackedVector3Array([stem[2],Vector3(.28,1.56,-.18),Vector3(.52,2.16,-.30),
   Vector3(.69,2.61,-.44),Vector3(.74,3.08,-.49)])
  Forms.tube(wood,fork,PackedFloat32Array([.045,.033,.022,.012,.003]),TRUNK.lightened(.025),14,.91,.088,true)
  _crown(wood,leaves,fruit,fork,blade,.67,4,1,rng,samples)
 _crown(wood,leaves,fruit,stem.slice(2),blade,1.0,6,3 if mature else 0,rng,samples)
 var mesh := Forms.finish(wood)
 Forms.finish(leaves,mesh)
 mesh.surface_set_material(0,bark)
 mesh.surface_set_material(1,foliage)
 if not samples.is_empty():
  Forms.finish(fruit,mesh)
  mesh.surface_set_material(2,seed_wings)
  mesh.set_meta(&"samara_racemes",samples)
 return mesh

static func _crown(wood: SurfaceTool, leaves: SurfaceTool, fruit: SurfaceTool, leader: PackedVector3Array,
 blade: Array, spread: float, tiers: int, racemes: int, rng: RandomNumberGenerator,
 samples: PackedVector3Array) -> void:
 var angle := rng.randf_range(-PI,PI)
 for tier in tiers:
  var t := (tier+.26)/tiers
  var along := t*(leader.size()-1)
  var lower := floori(along)
  var node := leader[lower].lerp(leader[lower+1],along-lower)
  var ray := Vector3(cos(angle),0,sin(angle))
  angle += 1.49+rng.randf_range(-.22,.22)
  var reach := spread*lerpf(.95,.39,t)*rng.randf_range(.90,1.13)
  for side: float in [-1.0,1.0]:
   # Individual gaps retain the opposite branching pattern without a rigid silhouette.
   if tier==0 and side<0.0 and spread<.90:
    continue
   var outward := ray*side
   var turn := outward.rotated(Vector3.UP,rng.randf_range(-.37,.37))
   var hook := node+outward*reach*.37+Vector3.UP*reach*.25
   var shoulder := hook+turn*reach*.39+Vector3.UP*reach*.19
   var end := shoulder+turn*reach*.32+Vector3.UP*(.31-.15*t)
   var thickness := spread*lerpf(.027,.008,t)
   Forms.tube(wood,[node,hook,shoulder,end],[thickness,thickness*.71,thickness*.47,.0024],
    BRANCH.lerp(TRUNK,.28),10,.92,.087,true)
   for shoot in 2:
    var origin := hook.lerp(shoulder,.27+.56*shoot)
    var direction := turn.rotated(Vector3.UP,rng.randf_range(.57,.99)*(1.0 if shoot==0 else -1.0))
    var tip := origin+direction*rng.randf_range(.18,.32)+Vector3.UP*rng.randf_range(.095,.23)
    Forms.tube(wood,[origin,tip],[.0068,.0023],TWIG.lerp(BRANCH,.54),7,.95,.09,true)
    for pair in 3:
     var attachment := origin.lerp(tip,.24+.34*pair)
     var heading := direction.rotated(Vector3.UP,pair*1.39)
     _leaf_pair(wood,leaves,blade,attachment,heading,rng)
   _leaf_pair(wood,leaves,blade,shoulder.lerp(end,.76),turn,rng)
   if racemes>0 and tier in [1,2,3,4] and ((tier%2)==0)==(side<0.0):
    samples.append(_raceme(fruit,end,turn,rng))
    racemes -= 1

static func _leaf_profile() -> Array:
 var points := PackedVector2Array()
 for edge in LEAF_MARGIN.size()-1:
  var start: Vector2 = LEAF_MARGIN[edge]
  var finish: Vector2 = LEAF_MARGIN[edge+1]
  for step in 4:
   var point := start.lerp(finish,step/4.0)
   if step==2 and edge>=1:
    point.x *= .955
    point.y += .007
   points.append(point)
 points.append(LEAF_MARGIN[-1])
 points.append_array(PackedVector2Array([Vector2(0,.73),Vector2(0,.48),Vector2(0,.20)]))
 var indices := Geometry2D.triangulate_polygon(points)
 # Split selected interior faces so the blade can cup along its veins.
 for inside: Vector2 in [Vector2(.38,.19),Vector2(.60,.35),Vector2(.32,.46),Vector2(.70,.515),
  Vector2(.37,.64),Vector2(.12,.79)]:
  for offset in range(0,indices.size(),3):
   var a := indices[offset]
   var b := indices[offset+1]
   var c := indices[offset+2]
   var start := points[a]
   var middle := points[b]
   var end := points[c]
   if minf((middle-start).cross(inside-start),minf((end-middle).cross(inside-middle),
    (start-end).cross(inside-end)))>.00001:
    var slot := points.size()
    points.append(inside)
    indices[offset+2] = slot
    indices.append_array(PackedInt32Array([b,c,slot,c,a,slot]))
    break
 return [points,indices]

static func _leaf_pair(wood: SurfaceTool, leaves: SurfaceTool, blade: Array, node: Vector3,
 heading: Vector3, rng: RandomNumberGenerator) -> void:
 var green := Color("#4e7134").lerp(Color("#779247"),rng.randf_range(0.0,.80))
 for side: float in [-1.0,1.0]:
  var out := heading.rotated(Vector3.UP,side*rng.randf_range(1.11,1.49))
  out.y = rng.randf_range(-.20,.33)
  out = out.normalized()
  var length := rng.randf_range(.111,.184)
  var root := node+out*length*rng.randf_range(.28,.42)+Vector3.UP*.024
  Forms.tube(wood,[node,node.lerp(root,.59)+Vector3.UP*.006,root],[.0019,.0015,.00084],PETIOLE,5)
  var across := Vector3.UP.cross(out).normalized().rotated(out,rng.randf_range(-.34,.34))
  _blade(leaves,blade,root,out,across,length,green.lightened(rng.randf_range(-.065,.085)))

static func _blade(surface: SurfaceTool, blade: Array, root: Vector3, axis: Vector3,
 across: Vector3, length: float, tone: Color) -> void:
 var points: PackedVector2Array = blade[0]
 var indices: PackedInt32Array = blade[1]
 var up := axis.cross(across).normalized()
 for side: float in [-1.0,1.0]:
  surface.set_color(tone.darkened(.065 if side<0.0 else 0.0))
  for index in range(0,indices.size(),3):
   for corner in 3:
    var p := points[indices[index+(2-corner if side<0.0 else corner)]]
    var camber := length*(sin(PI*p.y)*(.067-.034*p.x*p.x)-.083*p.y*p.y
     +.012*p.x*p.x*sin(p.y*17.4+side))
    var uv := Vector2(.5+side*p.x*.476,clampf(p.y,0.0,1.0))
    surface.set_uv2(uv)
    surface.add_vertex(root+axis*p.y*length+across*side*p.x*length*.465+up*camber)
 surface.set_uv2(Vector2(-1,-1))

static func _raceme(surface: SurfaceTool, at: Vector3, outward: Vector3,
 rng: RandomNumberGenerator) -> Vector3:
 var across := Vector3.UP.cross(outward).normalized()
 var length := rng.randf_range(.106,.168)
 var stalk := Color("#8b884a")
 var middle := at+outward*.058+Vector3.DOWN*length*.32
 var end := middle+outward*.012+Vector3.DOWN*length*.68
 Forms.tube(surface,[at,middle,end],[.0019,.00145,.00073],stalk,6)
 for index in rng.randi_range(6,9):
  var fraction := (index+.52)/9.0
  var point := at.lerp(middle,fraction/.32) if fraction<.32 else middle.lerp(end,(fraction-.32)/.68)
  var flip := 1.0 if index%2==0 else -1.0
  var horizontal := across.rotated(Vector3.UP,index*.35)
  var joint := point+horizontal*flip*.012+Vector3.DOWN*(.010+.006*fraction)
  Forms.tube(surface,[point,joint],[.0011,.0007],stalk,5)
  var tone := Color("#a0aa60").lerp(Color("#c3ab65"),rng.randf_range(0.0,.80))
  for hand: float in [-1.0,1.0]:
   var wing := (horizontal*hand+Vector3.DOWN*.29+outward*.08).normalized()
   _samara(surface,joint,wing,outward,rng.randf_range(.81,1.10),tone)
 return middle

static func _samara(surface: SurfaceTool, joint: Vector3, wing: Vector3, outward: Vector3,
 size: float, tone: Color) -> void:
 var across := outward.cross(wing).normalized()
 var seed := joint+wing*.0045*size
 Forms.cluster(surface,seed,Vector3(.0032,.0038,.0025)*size,wing.x,tone.darkened(.24),7,4,.28)
 var shoulder := joint+wing*.017*size
 var leading := shoulder+across*.0042*size
 var trailing := shoulder-across*.0040*size
 var tip := joint+(wing*.024+across*.0017)*size
 var crease := shoulder+outward*.0012*size
 Forms.triangle(surface,seed,leading,crease,tone.lightened(.099))
 Forms.triangle(surface,seed,crease,trailing,tone.darkened(.12))
 Forms.triangle(surface,crease,leading,tip,tone)
 Forms.triangle(surface,trailing,crease,tip,tone.lightened(.057))
