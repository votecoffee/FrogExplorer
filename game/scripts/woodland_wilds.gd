extends RefCounted

const Land = preload("res://scripts/woodland_landforms.gd")
const Trails = preload("res://scripts/woodland_trails.gd")
const WATER = preload("res://shaders/water.gdshader")
const LAKE_RECT := Rect2(Land.MOUNTAIN_LAKE-Vector2(32,25),Vector2(64,50))
const DEPTH := 4.6
const LAKE_SUBDIVISIONS := Vector2i(84,66)

static func build(parent: Node3D, terrain: Callable) -> ShaderMaterial:
 var features := Node3D.new()
 features.name = "NorthernWoodland"
 parent.add_child(features)
 var water := _lake(features,terrain)
 _tower(features,terrain)
 _wetland_walk(features,terrain)
 parent._add_sign(Land.FIRE_TOWER_TRAIL+Vector2(-.1,-.8),
  "Adirondack Fire Tower\nStairs to the observation cab")
 parent._add_sign(Land.OAK_OPENING_CENTER+Vector2(-1.1,.7),
  "Oak Opening\nSunny grassland among scattered white oaks")
 parent._add_sign(Land.MOUNTAIN_APPROACH[5]+Vector2(.4,1.2),
  "Adirondack Meadow\nLeave room for wildlife beyond the trail")
 return water

static func _lake(parent: Node3D, terrain: Callable) -> ShaderMaterial:
 var depth := Image.create_empty(256,200,false,Image.FORMAT_R8)
 for row in depth.get_height():
  for column in depth.get_width():
   var uv := (Vector2(column,row)+Vector2.ONE*.5)/Vector2(depth.get_size())
   var point := LAKE_RECT.position+uv*LAKE_RECT.size
   if not Land.mountain_lake_contains(point):
    continue
   var bottom: Transform3D = terrain.call(point)
   var fraction := clampf((Land.MOUNTAIN_LAKE_LEVEL-bottom.origin.y)/DEPTH,0.0,1.0)
   depth.set_pixel(column,row,Color(sqrt(fraction),0,0))
 var plane := PlaneMesh.new()
 plane.size = LAKE_RECT.size
 plane.subdivide_width = LAKE_SUBDIVISIONS.x
 plane.subdivide_depth = LAKE_SUBDIVISIONS.y
 var water := MeshInstance3D.new()
 water.name = "MountainLakeSurface"
 water.mesh = plane
 water.position = Vector3(Land.MOUNTAIN_LAKE.x,Land.MOUNTAIN_LAKE_LEVEL+.003,Land.MOUNTAIN_LAKE.y)
 water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var material := ShaderMaterial.new()
 material.shader = WATER
 material.set_shader_parameter("bed_depth",ImageTexture.create_from_image(depth))
 material.set_shader_parameter("pond_half_extent",LAKE_RECT.size*.5)
 material.set_shader_parameter("ripple_origin",Land.MOUNTAIN_LAKE)
 material.set_shader_parameter("depth_range",DEPTH)
 material.set_shader_parameter("shallow_color",Color(.24,.33,.26))
 material.set_shader_parameter("deep_color",Color(.056,.145,.143))
 material.set_shader_parameter("wave_scale",Land.MOUNTAIN_LAKE_WAVE)
 material.set_shader_parameter("wind_strength",.42)
 var cove := Land.MOUNTAIN_COVE_LANDING-Land.MOUNTAIN_LAKE-Vector2(2.0,0.0)
 material.set_shader_parameter("sheltered_water",Vector4(cove.x,cove.y,8.0,6.0))
 water.material_override = material
 parent.add_child(water)
 return material

static func _tower(parent: Node3D, terrain: Callable) -> void:
 var tower := Node3D.new()
 tower.name = "AdirondackFireTower"
 parent.add_child(tower)
 var base: Transform3D = terrain.call(Land.FIRE_TOWER)
 tower.position = base.origin
 tower.rotation.y = -.16
 var metal := _material(Color("#526163"),.71)
 var wood := _material(Color("#997953"),.9)
 var roof := _material(Color("#536057"),.76)
 const RISE := 1.74
 const FLIGHTS := 5
 const HALF_RUN := 1.82
 const DECK := FLIGHTS*RISE
 var corners := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
 for index in corners.size():
  var corner: Vector2 = corners[index]
  var next: Vector2 = corners[(index+1)%corners.size()]
  _beam(tower,_leg(corner,-.54),_leg(corner,DECK+.14),.143,metal)
  for bay in 4:
   var lower := bay*DECK/4.0
   var upper := (bay+1)*DECK/4.0
   _beam(tower,_leg(corner,lower),_leg(next,upper),.075,metal)
   _beam(tower,_leg(next,lower),_leg(corner,upper),.075,metal)
   _beam(tower,_leg(corner,upper),_leg(next,upper),.098,metal)

 var access := Vector3(2.58,-.045,-.76)
 _ramp(tower,access,Vector3(HALF_RUN,0,-.76),.98,wood,metal)
 for flight in FLIGHTS:
  var side := 1.0 if flight%2==0 else -1.0
  var first := Vector3(side*HALF_RUN,flight*RISE,-.76*side)
  var last := Vector3(-side*HALF_RUN,(flight+1)*RISE,first.z)
  _ramp(tower,first,last,1.06,wood,metal)
  var landing := Vector3(last.x-side*.40,last.y-.07,0)
  _block(tower,landing,Vector3(.82,.14,2.58),wood,true)
  var guard_x := last.x-side*.78
  _beam(tower,Vector3(guard_x,last.y+.75,-1.24),Vector3(guard_x,last.y+.75,1.24),.060,metal)
  for z: float in [-1.24,1.24]:
   _beam(tower,Vector3(guard_x,last.y-.1,z),Vector3(guard_x,last.y+.76,z),.064,metal)

 # The opening in the cab floor admits the last flight from below.
 _block(tower,Vector3(.70,DECK-.07,.30),Vector3(1.45,.14,2.80),wood,true)
 _block(tower,Vector3(-.78,DECK-.07,1.05),Vector3(1.57,.14,.61),wood,true)
 _block(tower,Vector3(.07,DECK-.07,-1.46),Vector3(2.96,.14,.45),wood,true)
 _block(tower,Vector3(-1.74,DECK-.07,-.77),Vector3(.94,.14,1.02),wood,true)
 _block(tower,Vector3(-1.49,DECK-.07,.13),Vector3(.45,.14,1.54),wood,true)
 _block(tower,Vector3(-1.43,DECK+.40,.43),Vector3(.09,.81,1.93),wood,true)
 _block(tower,Vector3(1.43,DECK+.40,0),Vector3(.09,.81,2.8),wood,true)
 for side: float in [-1.0,1.0]:
  _block(tower,Vector3(0,DECK+.40,side*1.36),Vector3(2.88,.81,.09),wood,true)
  for front: float in [-1.0,1.0]:
   _block(tower,Vector3(side*1.43,DECK+1.17,front*1.35),Vector3(.13,2.24,.13),metal,false)
  var roof_slope := Basis(Vector3.FORWARD,side*-.29)
  _block(tower,Vector3(side*.80,DECK+2.31,0),Vector3(1.76,.13,3.28),roof,false,roof_slope)
 _beam(tower,Vector3(0,DECK+2.56,-1.72),Vector3(0,DECK+2.56,1.72),.13,roof)

static func _leg(corner: Vector2, height: float) -> Vector3:
 var spread := lerpf(2.52,1.63,clampf(height/8.7,0.0,1.0))
 return Vector3(corner.x*spread,height,corner.y*spread)

static func _ramp(parent: Node3D, start: Vector3, finish: Vector3, width: float,
 wood: Material, rail: Material) -> void:
 var axis := Basis.looking_at(finish-start)
 var length := start.distance_to(finish)
 _block(parent,(start+finish)*.5-axis.y*.075,Vector3(width,.15,length+.03),wood,true,axis)
 for step in maxi(1,roundi(length/.29)):
  var center := start.lerp(finish,(step+.5)/maxi(1,roundi(length/.29)))
  _block(parent,center+axis.y*.006,Vector3(width+.05,.030,.15),wood,false,axis)
 for side: float in [-1.0,1.0]:
  var rim := axis.x*side*(width*.5)
  _beam(parent,start+rim+Vector3.UP*.76,finish+rim+Vector3.UP*.76,.061,rail)
  for t: float in [.04,.51,.97]:
   var foot := start.lerp(finish,t)+rim
   _beam(parent,foot,foot+Vector3.UP*.77,.069,rail)

static func _wetland_walk(parent: Node3D, terrain: Callable) -> void:
 var boardwalk := Node3D.new()
 boardwalk.name = "WetlandBoardwalk"
 parent.add_child(boardwalk)
 var wood := _material(Color("#927c5b"),.93)
 var edge := _material(Color("#625546"),.96)
 for index in [2,3,7]:
  var a: Vector2 = Trails.WETLAND_LOOP[index-1]
  var b: Vector2 = Trails.WETLAND_LOOP[index]
  var count := ceili(a.distance_to(b)/.34)
  var side := a.direction_to(b).orthogonal()
  var yaw := -atan2(side.y,side.x)
  for step in count:
   var point := a.lerp(b,(step+.5)/count)
   var floor: Transform3D = terrain.call(point)
   var axis := Basis(Vector3.UP,yaw)
   _block(boardwalk,floor.origin+Vector3.UP*.022,Vector3(1.32,.06,a.distance_to(b)/count-.026),
    wood,true,axis)
   if step%8==0:
    for bank: float in [-1.0,1.0]:
     var at := floor.origin+Vector3(side.x,0,side.y)*.75*bank
     _block(boardwalk,at-Vector3.UP*.26,Vector3(.15,.65,.15),edge,false)

static func _material(color: Color, roughness: float) -> StandardMaterial3D:
 var skin := StandardMaterial3D.new()
 skin.albedo_color = color
 skin.roughness = roughness
 return skin

static func _beam(parent: Node3D, a: Vector3, b: Vector3, thickness: float, skin: Material) -> void:
 var axis := b-a
 var up := Vector3.RIGHT if absf(axis.normalized().dot(Vector3.UP))>.96 else Vector3.UP
 _block(parent,(a+b)*.5,Vector3(thickness,thickness,axis.length()),skin,false,Basis.looking_at(axis,up))

static func _block(parent: Node3D, at: Vector3, size: Vector3, skin: Material,
 solid: bool, axes := Basis.IDENTITY) -> void:
 var beam := MeshInstance3D.new()
 var mesh := BoxMesh.new()
 mesh.size = size
 beam.mesh = mesh
 beam.material_override = skin
 beam.transform = Transform3D(axes,at)
 parent.add_child(beam)
 if solid:
  beam.create_trimesh_collision()
