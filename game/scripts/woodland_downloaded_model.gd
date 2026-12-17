extends RefCounted

const CanidGait := preload("res://scripts/woodland_canid_gait.gd")
const ArthropodGait := preload("res://scripts/woodland_arthropod_gait.gd")
const WaterfowlStroke := preload("res://scripts/woodland_waterfowl_stride.gd")
const MustelidMotion := preload("res://scripts/woodland_mustelid_motion.gd")
const FelineMotion := preload("res://scripts/woodland_feline_motion.gd")
const WoodpeckerMotion := preload("res://scripts/woodland_woodpecker_motion.gd")
const SmallBirdFlight := preload("res://scripts/woodland_small_bird_flight.gd")
const GroundBirdMotion := preload("res://scripts/woodland_ground_bird_motion.gd")
const Diamondback := preload("res://scripts/woodland_diamondback.gd")
const SoilMotion := preload("res://scripts/woodland_soil_motion.gd")
const CervidMotion := preload("res://scripts/woodland_cervid_motion.gd")
const ForagerMotion := preload("res://scripts/woodland_forager_motion.gd")
const GroundhogSkin := preload("res://scripts/woodland_groundhog_skin.gd")
const MouseSkin := preload("res://scripts/woodland_field_mouse_mesh.gd")
const MonarchMotion := preload("res://scripts/woodland_monarch_motion.gd")
const SquirrelSkin := preload("res://scripts/woodland_squirrel_mesh.gd")
const Surface := preload("res://shaders/woodland_downloaded_model.gdshader")
const DIRECTORY := "res://assets/local_woodland_models/"
const SOURCE_FORWARD := Vector3(0, PI, 0)
const DORSAL_FRONT := Vector3(-PI/2.0, 0, 0)
const FISH := 1
const WINGS := 2
const WORM := 3
const WATERFOWL := 4
const BODY := 5
const CRAWL := 6
const WALK := 7
const AERIAL := 8
const PECK := 9
const OTTER := 10
const WADER := 11
const NIBBLE := 12
const SNAIL := 13
const CARIBOU := 14
const HOPPER := 15
const SNAKE := 16

# Returning to Woodland Pond reuses the imported meshes and textures.
static var source_meshes: Dictionary[String,Mesh] = {}

# Godot imports the source GLBs as PackedScenes. The retained mesh keeps its
# original UVs and textures, while each actor gets its own pose parameters.
static func add(parent: Node3D, source: String, span: float, rotation: Vector3,
  anchor: Vector3, motion: int = 0) -> MeshInstance3D:
 var path := DIRECTORY+source+".glb"
 if not ResourceLoader.exists(path, "PackedScene"):
  return null
 var mesh := _source_mesh(path)
 if mesh == null or mesh.get_surface_count()!=1:
  return null
 var base := mesh.surface_get_material(0) as StandardMaterial3D
 if base == null or base.albedo_texture == null:
  return null
 var visual := MeshInstance3D.new()
 visual.name = "DownloadedModel"
 visual.mesh = mesh
 visual.set_meta(&"source_model", source)
 var basis := Basis.from_euler(rotation)
 var bounds := Transform3D(basis,Vector3.ZERO)*mesh.get_aabb()
 var measured_span := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
 var pivot := bounds.position+bounds.size*anchor
 if source==MouseSkin.SOURCE:
  measured_span = MouseSkin.SOURCE_SPAN
  pivot = basis*MouseSkin.CENTER
 var uniform_scale := span/measured_span
 visual.transform = Transform3D(basis.scaled(Vector3.ONE*uniform_scale),-pivot*uniform_scale)
 if motion != 0:
  var coat := ShaderMaterial.new()
  coat.shader = Surface
  coat.set_shader_parameter(&"color_map", base.albedo_texture)
  if base.normal_enabled and base.normal_texture:
   coat.set_shader_parameter(&"normal_map", base.normal_texture)
  coat.set_shader_parameter(&"motion", motion)
  if motion==WALK and CanidGait.FITS.has(source) and base.roughness_texture:
   coat.set_shader_parameter(&"canid_roughness_map",base.roughness_texture)
   coat.set_shader_parameter(&"canid_roughness_channel",base.roughness_texture_channel)
  coat.set_shader_parameter(&"rear_wing_mask",source in ["common-housefly","aedes-dengue-mosquito"])
  coat.set_shader_parameter(&"red_headed_plumage",source=="red-headed-woodpecker")
  if source=="white-swan":
   coat.set_shader_parameter(&"albedo_gain",.73)
  coat.set_shader_parameter(&"floor_y",mesh.get_aabb().position.y)
  visual.material_override = coat
  var spring: Vector3 = ArthropodGait.FITS.get(source,{}).get("spring",Vector3.ZERO)
  var extra_bounds := motion in [WINGS,AERIAL] or spring!=Vector3.ZERO or source=="striped-skunk"
  var long_pose := source in ["groundhog",MouseSkin.SOURCE] or SquirrelSkin.FITS.has(source)
  var padding := 1.26 if long_pose else (.80 if extra_bounds else .38)
  visual.custom_aabb = mesh.get_aabb().grow(padding)
 parent.add_child(visual)
 return visual

static func _source_mesh(path: String) -> Mesh:
 if source_meshes.has(path):
  return source_meshes[path]
 var scene := load(path) as PackedScene
 if scene == null:
  return null
 var data := scene.get_state()
 for index in data.get_node_count():
  for property in data.get_node_property_count(index):
   if data.get_node_property_name(index, property)==&"mesh":
    var mesh := data.get_node_property_value(index, property) as Mesh
    if mesh != null:
     var source := path.get_file().get_basename()
     mesh = _clean_downloaded_mesh(mesh,source)
     if source==SoilMotion.WORM:mesh = SoilMotion.fit_worm(mesh)
     if source==MonarchMotion.SOURCE:mesh = MonarchMotion.fitted_mesh(mesh)
     if source=="groundhog":
      mesh = GroundhogSkin.fitted_mesh(mesh)
     if source==MouseSkin.SOURCE:
      mesh = MouseSkin.fitted_mesh(mesh)
     if SquirrelSkin.FITS.has(source):
      mesh = SquirrelSkin.fitted_mesh(mesh,source)
     if ArthropodGait.FITS.has(source):
      mesh = ArthropodGait.fitted_mesh(mesh,source)
     source_meshes[path] = mesh
     return mesh
 return null

static func _clean_downloaded_mesh(mesh: Mesh, source: String) -> Mesh:
 if source not in ["american-kestrel","atlas-moth","barn-owl","peregrine-falcon","north-american-beaver","house-cricket",GroundBirdMotion.BLUEBIRD] or mesh.get_surface_count()!=1:
  return mesh
 var arrays := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var clipped := PackedByteArray()
 clipped.resize(vertices.size())
 # These cuts describe the fixed geometry of the hashed Downloads models.
 for index in vertices.size():
  var point := vertices[index]
  match source:
   "atlas-moth":
    # Replace the stock antenna tips with fitted combs. The head and roots keep their original mesh.
    clipped[index] = int(point.y>.300 and point.z<.033 and absf(point.x)<.193)
   "american-kestrel":
    if point.y<-.641:
     vertices[index] += Vector3(0,.238,.092)
   "peregrine-falcon":
    if point.z<-.630:
     vertices[index] += Vector3(0,.226,.151)
   "barn-owl":
    # The base, upright and display peg are fused to the toes in the source mesh.
    var base := point.y<-.89 and point.z>-.27
    var post := point.y<-.43 and point.z>.12 and point.z<.24 and absf(point.x)<.075
    var peg := point.y<-.352 and point.z>.098 and point.z<.369 and absf(point.x)<.229
    clipped[index] = int(base or post or peg)
   "north-american-beaver":
    var base := point.y<-.772 and point.z>.045
    var bracket := point.y<-.63 and point.z>.17 and absf(point.x)<.31
    clipped[index] = int(base or bracket)
    if point.z<-.40 and point.y<-.632:
     point.y = lerpf(-.632,point.y,.34)
    # Flatten and round out the original taper behind the furred tail root.
    var paddle := (1.-smoothstep(-.76,-.49,point.z))*(1.-smoothstep(-.425,-.337,point.y))
    if paddle>0.:
     var along := clampf((-point.z-.57)/.383,0.,1.)
     var width := 1.+paddle*sin(PI*along)*(.20+2.02*along)
     var thickness := 1.-.77*paddle
     point.x *= width
     point.y = -.599+(point.y+.599)*thickness
     point.z -= .29*smoothstep(.03,.96,along)*paddle
     var normal := normals[index]
     normals[index] = Vector3(normal.x/width,normal.y/thickness,normal.z).normalized()
    vertices[index] = point
   GroundBirdMotion.BLUEBIRD:
    # A low sliver under the rear toes is disconnected from the bird.
    clipped[index] = int(point.y<-.870 and point.z<.15)
   "house-cricket":
    # A second pair of antenna copies floats above this source. Keep the
    # shorter originals, align their cut ends to the head roots and join them.
    clipped[index] = int(point.y>=.20 and (point.z>.012 or (point.y>.80 and point.z>-.045)))
    if clipped[index]==0 and point.y>=.286 and point.z>-.262 and point.z<.012 and absf(point.x)>.105:
     vertices[index] += Vector3(0,.044,-.071)
 var result := SurfaceTool.new()
 result.begin(Mesh.PRIMITIVE_TRIANGLES)
 for corner in range(0,indices.size(),3):
  var a := indices[corner]
  var b := indices[corner+1]
  var c := indices[corner+2]
  if clipped[a]!=0 or clipped[b]!=0 or clipped[c]!=0:
   continue
  for index in [a,b,c]:
   result.set_normal(normals[index])
   result.set_uv(uvs[index])
   result.add_vertex(vertices[index])
 if source=="house-cricket":
  _join_cricket_antennae(result,vertices,uvs)
 if source=="atlas-moth":
  _close_atlas_windows(result,vertices,uvs)
 result.index()
 result.generate_tangents()
 result.set_material(mesh.surface_get_material(0))
 return result.commit()


# Atlas moths have open triangular windows in the downloaded scan. Cecropia
# moths have opaque scales here. Span each hindwing aperture inside its rim.
static func _close_atlas_windows(surface: SurfaceTool, vertices: PackedVector3Array, uvs: PackedVector2Array) -> void:
 const RIM := [Vector2(.306,-.004),Vector2(.260,-.083),Vector2(.261,-.109),
  Vector2(.351,-.110),Vector2(.352,-.093),Vector2(.320,-.020)]
 const CENTER := Vector2(.305,-.078)
 for side in [-1.,1.]:
  for face in [-1.,1.]:
   var z := .101 if face>0. else .079
   var normal := Vector3(0.,0.,face)
   var texture_point := Vector3(side*.355,-.113,z)
   var uv := Vector2.ZERO
   var closest := INF
   for i in vertices.size():
    var distance := vertices[i].distance_squared_to(texture_point)
    if distance<closest:
     closest = distance
     uv = uvs[i]
   for index in RIM.size():
    var a: Vector2 = RIM[index]
    var b: Vector2 = RIM[(index+1)%RIM.size()]
    var corners := [CENTER,b,a] if side*face>0. else [CENTER,a,b]
    for point: Vector2 in corners:
     surface.set_normal(normal)
     surface.set_uv(uv+(point-CENTER)*.026)
     surface.add_vertex(Vector3(side*point.x,point.y,z))


static func _join_cricket_antennae(surface: SurfaceTool, vertices: PackedVector3Array, uvs: PackedVector2Array) -> void:
 const CORNERS := [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(1,0)]
 for side: float in [-1.,1.]:
  var start := Vector3(side*.105,.295,-.324)
  var end := Vector3(side*.115,.357,-.314)
  var axis := (end-start).normalized()
  var right := Vector3.UP.cross(axis).normalized()
  var up := axis.cross(right)
  var distance := INF
  var sample := Vector2.ZERO
  for index in vertices.size():
   var from_stem := start.distance_squared_to(vertices[index])
   if from_stem<distance:
    distance = from_stem
    sample = uvs[index]
  for ring in 2:
   for segment in 8:
    for corner: Vector2i in CORNERS:
     var along := (ring+corner.x)*.5
     var around := (segment+corner.y)/8.
     var radial := cos(TAU*around)*right+sin(TAU*around)*up
     surface.set_normal(radial)
     surface.set_uv(sample+Vector2(around-.5,along-.5)*.0013)
     surface.add_vertex(start.lerp(end,along)+radial*lerpf(.011,.008,along))


static func pose(visual: MeshInstance3D, amount: float, second: float = 0.0) -> void:
 var coat := visual.material_override as ShaderMaterial
 coat.set_shader_parameter(&"amount", amount)
 coat.set_shader_parameter(&"second", second)
