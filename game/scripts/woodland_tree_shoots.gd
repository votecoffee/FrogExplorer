extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BLADES = preload("res://data/woodland_tree_blades.json")
const PINE := &"EasternWhitePine"
const HEMLOCK := &"EasternHemlock"
const FIR := &"BalsamFir"
const CEDAR := &"NorthernWhiteCedar"
const HICKORY := &"ShagbarkHickory"
const OAK := &"WhiteOak"
const WILLOW := &"BlackWillow"
const MAPLES := [&"RedMaple",&"SugarMaple"]

static var _shapes: Dictionary[StringName, Dictionary] = {}

static func append(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, heading: Vector3,
                   species: StringName, base_tone: Color, rng: RandomNumberGenerator) -> Vector3:
 var direction := heading.normalized()
 var reference := Vector3.UP if absf(direction.y)<.86 else Vector3.RIGHT
 var across := direction.cross(reference).normalized()
 var tone := base_tone.lerp(Color(.44,.51,.24),rng.randf_range(.03,.13))
 var twig := Color("#766547")
 if species in MAPLES:
  twig = Color("#6d4839") if species==&"RedMaple" else Color("#80654d")
 elif species==WILLOW:
  twig = twig.lerp(Color("#936d43"),.68)
 var reach := rng.randf_range(.28,.43)
 if species in [HEMLOCK,FIR,CEDAR]:
  reach *= .76
 var elbow := root+direction*reach*.48+Vector3.UP*.024
 var tip := root+direction*reach+Vector3.UP*.018+across*rng.randf_range(-.049,.049)
 var radii := PackedFloat32Array([.009,.005,.0014])
 if species==WILLOW:
  elbow.y -= .038
  tip.y -= .091
  radii = [.0044,.0026,.0009]
 Forms.tube(wood,[root,elbow,tip],radii,twig,5,1.0,.025)
 match species:
  PINE: _fascicles(leaves,elbow,tip,direction,across,tone,rng)
  HEMLOCK,FIR: _needle_ranks(leaves,root,elbow,tip,direction,across,tone,species==FIR,rng)
  CEDAR: _cedar_fan(wood,leaves,root,elbow,tip,direction,across,tone,twig,rng)
  _: _broad_leaves(wood,leaves,root,elbow,tip,direction,across,tone,twig,species,rng)
 return tip if species==HEMLOCK else elbow.lerp(tip,.50)

static func finish(wood: SurfaceTool, leaves: SurfaceTool, fruit: SurfaceTool) -> ArrayMesh:
 var mesh := Forms.finish(wood)
 Forms.finish(leaves,mesh)
 if fruit!=null:
  Forms.finish(fruit,mesh)
 return mesh

static func _shoot_position(root: Vector3, elbow: Vector3, tip: Vector3, t: float) -> Vector3:
 return root.lerp(elbow,t*2.0) if t<.5 else elbow.lerp(tip,(t-.5)*2.0)

static func _broad_leaves(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, elbow: Vector3,
                         tip: Vector3, forward: Vector3, across: Vector3, tone: Color, twig: Color,
                         species: StringName, rng: RandomNumberGenerator) -> void:
 var profile := _shape(species)
 var opposite := species in MAPLES
 var nodes := 3 if opposite or species==HICKORY else 7 if species==WILLOW else 6
 var stalk := twig.lerp(tone,.61)
 for node in nodes:
  var t := lerpf(.17,.95,float(node)/(nodes-1))
  if species==OAK:
   # New oak leaves crowd toward the end of the twig.
   t = lerpf(.24,.98,pow(float(node)/(nodes-1),.70))
  var joint := _shoot_position(root,elbow,tip,t)
  var side_direction := -1.0 if node%2==0 else 1.0
  var sides := [-1.0,1.0] if opposite else [side_direction]
  for side: float in sides:
   var outward := (forward*rng.randf_range(.22,.78)+across*side+Vector3.UP*rng.randf_range(-.31,.28)).normalized()
   var length := float(profile.length)*rng.randf_range(.76,1.16)
   var roll := rng.randf_range(-.55,.55)
   var tint := tone.lightened(rng.randf_range(.08,.30)).darkened(rng.randf_range(.0,.15))
   if species==HICKORY:
    _compound_leaf(wood,leaves,profile,joint,outward,length,roll,tint,stalk)
    continue
   var base := joint+outward*length*float(profile.petiole)+Vector3.UP*(.0015 if species==WILLOW else .009)
   Forms.tube(wood,[joint,base],[.0018,.0009],stalk,4,1.0,0)
   _blade(leaves,profile,base,outward,length,roll,tint)

static func _compound_leaf(wood: SurfaceTool, leaves: SurfaceTool, profile: Dictionary, joint: Vector3,
                           forward: Vector3, length: float, roll: float, tone: Color, stalk: Color) -> void:
 var frame := forward.cross(Vector3.UP).normalized().rotated(forward,roll)
 var top := joint+forward*length*1.53+Vector3.UP*.011
 Forms.tube(wood,[joint,joint.lerp(top,.62),top],[.0021,.0012,.0007],stalk,4,1.0,0)
 for station in 2:
  var junction := joint.lerp(top,.38+.31*station)
  for side: float in [-1.0,1.0]:
   var wing := (forward*(.26+.23*station)+frame*side).normalized()
   var base := junction+wing*.008
   Forms.tube(wood,[junction,base],[.00095,.00061],stalk,4,1.0,0)
   _blade(leaves,profile,base,wing,length*(.60+.26*station),roll*.6,tone)
 _blade(leaves,profile,top,forward,length,roll,tone.lightened(.06))

static func _shape(species: StringName) -> Dictionary:
 if _shapes.has(species):
  return _shapes[species]
 var profile: Dictionary = BLADES.data[species].duplicate()
 var points := PackedVector2Array()
 for coordinate: Array in profile.outline:
  var point := Vector2(float(coordinate[1]),float(coordinate[0]))
  if points.is_empty() or not point.is_equal_approx(points[-1]):
   points.append(point)
 # Close each half on the midrib to keep the fold in the triangulated blade.
 points.append(Vector2(0,.70))
 points.append(Vector2(0,.43))
 points.append(Vector2(0,.18))
 profile.points = points
 profile.triangles = Geometry2D.triangulate_polygon(points)
 _shapes[species] = profile
 return profile

static func _blade(leaves: SurfaceTool, profile: Dictionary, base: Vector3,
                   forward: Vector3, length: float, roll: float, tone: Color) -> void:
 var side_axis := forward.cross(Vector3.UP).normalized().rotated(forward,roll)
 var normal := side_axis.cross(forward)
 var width := float(profile.half_width)*length
 var bow: float = profile.get("bow",0.0)*length
 var points: PackedVector2Array = profile.points
 var indices: PackedInt32Array = profile.triangles
 leaves.set_uv(Vector2(1,0))
 for side: float in [1.0,-1.0]:
  leaves.set_color(tone.darkened(.075 if side<0.0 else 0.0))
  for index in range(0,indices.size(),3):
   for corner in 3:
    var point := points[indices[index+(corner if side>0.0 else 2-corner)]]
    var camber := sin(PI*point.y)*length*(.092-.085*point.x)-point.y*point.y*length*.055
    leaves.set_uv2(Vector2(.5+side*point.x*.49,point.y))
    var sweep := bow*point.y*point.y
    leaves.add_vertex(base+forward*length*point.y+side_axis*(width*point.x*side+sweep)+normal*camber)

static func _fascicles(leaves: SurfaceTool, elbow: Vector3, tip: Vector3, forward: Vector3,
                       across: Vector3, tone: Color, rng: RandomNumberGenerator) -> void:
 for bundle in 10:
  var joint := elbow.lerp(tip,.04+.096*bundle)
  var outward := across.rotated(forward,bundle*2.4)
  var side := forward.cross(outward)
  for index in 5:
   var step := index-2.0
   var aim := (forward*.54+outward+side*step*.25).normalized()
   _needle(leaves,joint,aim,rng.randf_range(.080,.126),.0011,
    tone.lightened(rng.randf_range(.13,.34)))

static func _needle_ranks(leaves: SurfaceTool, root: Vector3, elbow: Vector3, tip: Vector3,
                          forward: Vector3, across: Vector3, tone: Color, fir: bool, rng: RandomNumberGenerator) -> void:
 for row in 17:
  var t := .13+.05*row
  for side: float in [-1.0,1.0]:
   var joint := _shoot_position(root,elbow,tip,t+side*.012)
   var aim := (across*side+forward*(.72 if fir else .36)+Vector3.UP*rng.randf_range(-.15,.17)).normalized()
   var length := rng.randf_range(.017,.027) if fir else rng.randf_range(.010,.018)
   _needle(leaves,joint,aim,length,.0015 if fir else .00115,tone.lightened(rng.randf_range(.19,.39)))
  if fir and row%2==0:
   _needle(leaves,_shoot_position(root,elbow,tip,t), (forward+Vector3.UP*.47).normalized(),.022,.00135,tone.lightened(.31))

static func _cedar_fan(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, elbow: Vector3, tip: Vector3,
                       forward: Vector3, across: Vector3, tone: Color, twig: Color, rng: RandomNumberGenerator) -> void:
 for branch in 8:
  var side := -1.0 if branch%2==0 else 1.0
  var t := .14+.10*branch
  var foot := _shoot_position(root,elbow,tip,t)
  var heading := (forward*.78+across*side).normalized()
  var end := foot+heading*rng.randf_range(.069,.128)*(1.0-.35*t)
  Forms.tube(wood,[foot,end],[.0025,.00072],twig.lerp(tone,.66),4,1.0,0)
  var lateral := heading.cross(Vector3.UP).normalized()
  for row in 11:
   var joint := foot.lerp(end,.06+row*.084)
   for offset: float in [-1.0,1.0]:
    var aim := (heading+lateral*offset*.33).normalized()
    _needle(leaves,joint,aim,.0091,.0020,tone.lightened(rng.randf_range(.15,.32)))

static func _needle(leaves: SurfaceTool, root: Vector3, direction: Vector3,
                    length: float, width: float, tone: Color) -> void:
 var reference := Vector3.UP if absf(direction.y)<.86 else Vector3.RIGHT
 leaves.set_uv(Vector2(.29,0))
 Forms.leaflet(leaves,root,root+direction*length,direction.cross(reference),width,length*.057,tone)
