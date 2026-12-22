extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Trails = preload("res://scripts/woodland_trails.gd")
const WOOD = preload("res://shaders/woodland_boardwalk.gdshader")
const SIDES := [-1.0,1.0]
const PLANK_DEPTH := .052
const DECK_TONE := Color("#897557")
const FRAME_TONE := Color("#635840")

static func build(parent: Node3D, terrain: Callable) -> void:
 var boardwalk := Node3D.new()
 boardwalk.name = "WetlandBoardwalk"
 parent.add_child(boardwalk)
 var wood := ShaderMaterial.new()
 wood.shader = WOOD
 var iron := StandardMaterial3D.new()
 iron.albedo_color = Color("#473e35")
 iron.metallic = .37
 iron.roughness = .83
 var loop := Trails.WETLAND_LOOP
 _span(boardwalk,"CedarCrossing",loop.slice(1,4),terrain,wood,iron)
 _span(boardwalk,"BogCrossing",loop.slice(6,8),terrain,wood,iron)
 _span(boardwalk,"BogOverlook",Trails.CONNECTORS.bog_overlook,terrain,wood,iron,true)

static func _span(parent: Node3D, title: String, route: Array, terrain: Callable,
 wood: Material, iron: Material, overlook := false) -> void:
 var span := Node3D.new()
 span.name = title
 parent.add_child(span)
 var boards := Forms.start()
 var pins := Forms.start()
 var collision := PackedVector3Array()
 var rng := RandomNumberGenerator.new()
 rng.seed = 6262+title.length()
 var landing_y: float = terrain.call(route[-2]).origin.y+.16
 for index in range(1,route.size()):
  var a: Vector2 = route[index-1]
  var b: Vector2 = route[index]
  var divisions := ceili(a.distance_to(b)/.19)
  var landing: bool = overlook and index==route.size()-1
  var left := -a.direction_to(b).orthogonal()
  var start_left := _cross_axis(route,index-1,left)
  var stop_left := _cross_axis(route,index,left)
  var rise := a.distance_to(b)
  var rows: Array[Vector3] = []
  var rims: Array[Vector3] = []
  for row in range(divisions+1):
   var t := float(row)/divisions
   var p := a.lerp(b,t)
   var y: float = terrain.call(p).origin.y
   var rim := left
   if row==0:
    rim = start_left
   elif row==divisions:
    rim = stop_left
   var half_width := .66
   if overlook:
    y = landing_y if landing else lerpf(float(terrain.call(a).origin.y)+.032,landing_y,t)
    half_width = lerpf(.42,.65,minf(1.0,t*2.8)) if landing else .42
   else:
    var at_entry := rise*t if index==1 else 1.0
    var at_exit := rise*(1.0-t) if index==route.size()-1 else 1.0
    y += lerpf(.036,.105,smoothstep(0.0,.82,minf(at_entry,at_exit)))
   rows.append(Vector3(p.x,y,p.y))
   rims.append(Vector3(rim.x,0,rim.y)*half_width)
  for row in divisions:
   var l0 := rows[row]+rims[row]
   var r0 := rows[row]-rims[row]
   var l1 := rows[row+1]+rims[row+1]
   var r1 := rows[row+1]-rims[row+1]
   collision.append_array(PackedVector3Array([l0,r0,r1,l0,r1,l1]))
   var gap := .018
   var a0 := l0.lerp(l1,gap)
   var a1 := r0.lerp(r1,gap)
   var b0 := l1.lerp(l0,gap)
   var b1 := r1.lerp(r0,gap)
   var top := PackedVector3Array([a0,a1,b1,b0])
   var tone := DECK_TONE.lerp(Color("#b09b7b"),rng.randf_range(0.0,.66))
   tone = tone.darkened(rng.randf_range(0.0,.16))
   _lumber(boards,top,Vector3.DOWN*PLANK_DEPTH,tone,rng.randf_range(0,60),true)
   for edge: float in [.17,.83]:
    var head := (a0.lerp(a1,edge)+b0.lerp(b1,edge))*.5
    _pin(pins,head+Vector3.UP*.0018)
  _frame(boards,rows,rims,terrain,landing)
  if landing:
   _guard(boards,collision,rows,rims)

 _mesh(span,"WeatheredTimber",boards,wood)
 _mesh(span,"Fasteners",pins,iron)
 var deck := StaticBody3D.new()
 deck.name = "WalkableDeck"
 span.add_child(deck)
 var shape := CollisionShape3D.new()
 var faces := ConcavePolygonShape3D.new()
 faces.set_faces(collision)
 shape.shape = faces
 deck.add_child(shape)

# Share the angle bisector at bends so the two sections meet edge to edge.
static func _cross_axis(route: Array, index: int, left: Vector2) -> Vector2:
 if index==0 or index==route.size()-1:
  return left
 var a: Vector2 = route[index-1]
 var b: Vector2 = route[index]
 var c: Vector2 = route[index+1]
 var miter := -(a.direction_to(b)+b.direction_to(c)).orthogonal().normalized()
 return miter/miter.dot(left)

static func _frame(boards: SurfaceTool, rows: Array[Vector3], rims: Array[Vector3],
 terrain: Callable, landing: bool) -> void:
 for side: float in SIDES:
  for row in range(1,rows.size()):
   var a := rows[row-1]+rims[row-1]*.66-Vector3.UP*.091
   var b := rows[row]+rims[row]*.66-Vector3.UP*.091
   _beam(boards,a,b,Vector2(.090,.084),FRAME_TONE,float(row)*.29)
 var support_stride := maxi(1,roundi(float(rows.size()-3)/ceilf(float(rows.size()-3)/8.0)))
 for row in range(1,rows.size()-1,support_stride):
  var center := rows[row]-Vector3.UP*.144
  _beam(boards,center-rims[row]*.91,center+rims[row]*.91,Vector2(.105,.11),FRAME_TONE,row*3.0)
  for side: float in SIDES:
   var cap := center+rims[row]*.66*side
   var bed: Transform3D = terrain.call(Vector2(cap.x,cap.z))
   var foot := Vector3(cap.x,minf(bed.origin.y,cap.y)-.13,cap.z)
   _beam(boards,foot,cap,Vector2(.098,.090),FRAME_TONE,row*3.0+side)
 if landing:
  var end := rows[-1]-Vector3.UP*.14
  _beam(boards,end-rims[-1],end+rims[-1],Vector2(.10,.12),FRAME_TONE,14.0)

static func _guard(boards: SurfaceTool, collision: PackedVector3Array,
 rows: Array[Vector3], rims: Array[Vector3]) -> void:
 var near := 1
 var outer := rows.size()-1
 var next := rows[outer-1]
 var edge := rows[outer].lerp(next,.23)
 var corners: Array[Vector3] = []
 for side: float in SIDES:
  var entry := rows[near]+rims[near]*side*.94
  var corner := edge+rims[outer]*side*.94
  corners.append(corner)
  for foot: Vector3 in [entry,corner]:
   _beam(boards,foot-Vector3.UP*.15,foot+Vector3.UP*.55,Vector2(.072,.072),FRAME_TONE,30.0+side)
  _rail(boards,collision,entry,corner)
 _rail(boards,collision,corners[0],corners[1])

static func _rail(boards: SurfaceTool, collision: PackedVector3Array, a: Vector3, b: Vector3) -> void:
 var cap := Vector3.UP*.53
 _beam(boards,a+cap,b+cap,Vector2(.087,.056),DECK_TONE,36.0)
 _beam(boards,a+Vector3.UP*.061,b+Vector3.UP*.061,Vector2(.053,.073),FRAME_TONE,41.0)
 # A two-sided face keeps walkers from slipping between the rails.
 collision.append_array(PackedVector3Array([a,b,b+cap,a,b+cap,a+cap,b,a,b+cap,a,a+cap,b+cap]))

static func _beam(surface: SurfaceTool, a: Vector3, b: Vector3, size: Vector2,
 tone: Color, phase: float) -> void:
 var axis := a.direction_to(b)
 var up := Vector3.UP if absf(axis.y)<.95 else Vector3.FORWARD
 var side := axis.cross(up).normalized()
 var normal := side.cross(axis)
 var half := side*size.x*.5
 var top := normal*size.y*.5
 _lumber(surface,PackedVector3Array([a+half+top,a-half+top,b-half+top,b+half+top]),
  -normal*size.y,tone,phase,false)

# The top and sides carry long grain while the two sawn ends carry rings.
static func _lumber(surface: SurfaceTool, top: PackedVector3Array, down: Vector3,
 tone: Color, phase: float, across: bool) -> void:
 _quad(surface,top,tone,phase,across)
 var bottom := PackedVector3Array()
 for corner in top:
  bottom.append(corner+down)
 for i in 4:
  var j := (i+1)%4
  var end := (i%2==1)==across
  _quad(surface,PackedVector3Array([top[j],top[i],bottom[i],bottom[j]]),
   tone.darkened(.12),phase,true,end)
 _quad(surface,PackedVector3Array([bottom[3],bottom[2],bottom[1],bottom[0]]),tone.darkened(.20),phase,across)

static func _quad(surface: SurfaceTool, corners: PackedVector3Array, tone: Color, phase: float,
 across: bool, end := false) -> void:
 var uv := [Vector2.ZERO,Vector2(corners[0].distance_to(corners[1]),0),
  Vector2(corners[3].distance_to(corners[2]),corners[1].distance_to(corners[2])),
  Vector2(0,corners[0].distance_to(corners[3]))]
 surface.set_color(tone)
 surface.set_uv2(Vector2(phase,float(end)))
 surface.set_normal((corners[2]-corners[0]).cross(corners[1]-corners[0]).normalized())
 for index: int in [0,1,2,0,2,3]:
  var coord: Vector2 = uv[index]
  surface.set_uv(coord if across else Vector2(coord.y,coord.x))
  surface.add_vertex(corners[index])

static func _pin(surface: SurfaceTool, center: Vector3) -> void:
 surface.set_normal(Vector3.UP)
 for index in 6:
  var a := Vector2.from_angle(index*TAU/6.0)*.008
  var b := Vector2.from_angle((index+1)*TAU/6.0)*.008
  surface.add_vertex(center)
  surface.add_vertex(center+Vector3(a.x,0,a.y))
  surface.add_vertex(center+Vector3(b.x,0,b.y))

static func _mesh(parent: Node3D, title: String, surface: SurfaceTool, material: Material) -> void:
 var instance := MeshInstance3D.new()
 instance.name = title
 surface.index()
 instance.mesh = surface.commit()
 instance.material_override = material
 parent.add_child(instance)
