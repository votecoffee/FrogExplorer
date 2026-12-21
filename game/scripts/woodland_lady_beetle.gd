extends RefCounted
## Fits the two spotted covers from the reviewed red-ladybug.glb. The hindwings
## fold underneath them, following the order described by Saito et al. (2017).
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const SOURCE := "red-ladybug"
const FLIGHT_SOUND := "lady-beetle-flight"
const ESCAPE_PREP := .17
const COVER_HINGE := Vector3(.18,.285,.405)
const WING_HINGE := Vector3(.184,.083,.326)
const TIP_HINGE := Vector3(.76,-.015,-.165)
const TAIL := Vector3(1.52,-.032,-.07)
const ROOT_EDGE := [Vector3(0.,0.,.021),Vector3(.228,.012,.146),Vector3(.489,.015,.122),
 Vector3(.76,-.015,.059),Vector3(.76,-.015,-.165),Vector3(.596,-.03,-.333),Vector3(.317,-.032,-.295),Vector3(0.,0.,-.069)]
const TIP_EDGE := [Vector3(0.,0.,.224),Vector3(.274,.013,.294),Vector3(.493,.013,.216),
 Vector3(.76,-.017,.095),Vector3(.666,-.025,-.043),Vector3(.343,-.027,-.126),
 Vector3(.152,-.019,-.135),Vector3.ZERO]

static var fitted: Array[ArrayMesh] = []
var visual: MeshInstance3D
var coat: ShaderMaterial
var covers: Array[MeshInstance3D] = []
var shoulders: Array[Node3D] = []
var tips: Array[Node3D] = []
var abdomen: MeshInstance3D
var voice: Sounds
var transition := 0.0
var cover_open := 0.0
var spread := 0.0
var extension := 0.0
var phase := 0.0
var stroke := Vector2.ZERO


func bind(model: MeshInstance3D) -> void:
 visual = model
 coat = model.material_override
 if fitted.is_empty():fitted = _separate_covers(model.mesh)
 visual.mesh = fitted[0]
 var shell := (fitted[1].surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
 shell.cull_mode = BaseMaterial3D.CULL_DISABLED
 shell.roughness = .42
 shell.metallic = .0
 shell.roughness_texture = null
 shell.metallic_texture = null
 var membrane := StandardMaterial3D.new()
 membrane.albedo_color = Color(.68,.57,.41,.56)
 membrane.roughness = .55
 membrane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 membrane.cull_mode = BaseMaterial3D.CULL_DISABLED
 var vein := StandardMaterial3D.new()
 vein.albedo_color = Color("#76624d")
 vein.roughness = .78
 for side: float in [-1.,1.]:
  var cover := MeshInstance3D.new()
  cover.name = "LeftWingCover" if side<0. else "RightWingCover"
  cover.mesh = fitted[covers.size()+1]
  cover.material_override = shell
  cover.position = Vector3(side*COVER_HINGE.x,COVER_HINGE.y,COVER_HINGE.z)
  visual.add_child(cover)
  covers.append(cover)
  var wing := _panel(visual,ROOT_EDGE,membrane,side)
  wing.name = "HindwingLeft" if side<0. else "HindwingRight"
  wing.position = _reflect(WING_HINGE,side)
  var tip := _panel(wing,TIP_EDGE,membrane,side)
  tip.name = "FoldingTip"
  tip.position = _reflect(TIP_HINGE,side)
  _vein(wing,Vector3(0.,.006,-.008),Vector3(.327,.021,.064),vein,side,.013)
  _vein(wing,Vector3(.327,.021,.064),TIP_HINGE+Vector3(0.,.009,.143),vein,side,.011)
  _vein(wing,Vector3(.327,.021,.064),Vector3(.583,-.015,-.242),vein,side,.008)
  _vein(tip,Vector3(0.,.010,.143),Vector3(.45,.018,.167),vein,side,.009)
  _vein(tip,Vector3(.165,.019,.158),Vector3(.328,-.020,-.103),vein,side,.006)
  _vein(tip,Vector3(.45,.018,.167),TAIL-TIP_HINGE,vein,side,.006)
  shoulders.append(wing)
  tips.append(tip)
 var belly := StandardMaterial3D.new()
 belly.albedo_color = Color("#29231e")
 belly.roughness = .69
 abdomen = MeshInstance3D.new()
 abdomen.name = "AbdomenUnderWingCovers"
 var oval := SphereMesh.new()
 oval.radial_segments = 24
 oval.rings = 12
 abdomen.mesh = oval
 abdomen.material_override = belly
 abdomen.position = Vector3(0.,-.096,-.21)
 abdomen.scale = Vector3(1.06,.39,1.24)
 visual.add_child(abdomen)
 voice = Sounds.new()
 voice.name = "HindwingBuzz"
 voice.configure(FLIGHT_SOUND,hash(model.name))
 visual.add_child(voice)
 sample(0.,false,0.,0.,0.)


func sample(delta: float, flying: bool, effort: float, turn: float, inspect: float, preparing := false) -> void:
 var target := 1. if flying else .34 if preparing else .20*inspect
 transition = move_toward(transition,target,delta*(4.6 if flying else 3.65))
 cover_open = smoothstep(.02,.48,transition)
 spread = smoothstep(.25,.79,transition)
 extension = smoothstep(.44,.98,transition)
 phase = fposmod(phase+TAU*delta*lerpf(10.1,15.4,effort),TAU)
 var flapping := smoothstep(.32,.73,spread)
 var tuck := smoothstep(.45,.85,spread) if flying else 0.
 coat.set_shader_parameter("lady_beetle_tuck",tuck)
 for index in 2:
  var side := -1. if index==0 else 1.
  var outward := -side
  covers[index].basis = Basis(Vector3.UP,outward*.72*cover_open)*Basis(Vector3.RIGHT,.56*cover_open)*Basis(Vector3.BACK,side*.32*cover_open)
  shoulders[index].visible = spread>.025
  var flap := .65*flapping*sin(phase+side*.16*turn)*(1.+side*.16*turn)
  stroke[index] = flap
  shoulders[index].basis = Basis(Vector3.UP,side*lerpf(1.46,.12,spread))*Basis(Vector3.BACK,side*(.15+flap))
  tips[index].basis = Basis(Vector3.UP,side*lerpf(2.53,0.,extension))*Basis(Vector3.BACK,side*flapping*.17*cos(phase-.48))
 abdomen.visible = cover_open>.04
 voice.advance(delta,flying and spread>.42 and visual.is_visible_in_tree(),spread*lerpf(.52,1.,effort))


static func _reflect(point: Vector3, side: float) -> Vector3:
 return Vector3(side*point.x,point.y,point.z)


static func _panel(parent: Node3D, edge: Array, material: Material, side: float) -> MeshInstance3D:
 var mesh := SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var center := Vector3.ZERO
 for point: Vector3 in edge:center += point
 center /= edge.size()
 for index in edge.size():
  mesh.add_vertex(_reflect(center,side))
  mesh.add_vertex(_reflect(edge[index],side))
  mesh.add_vertex(_reflect(edge[(index+1)%edge.size()],side))
 mesh.generate_normals()
 var panel := MeshInstance3D.new()
 panel.mesh = mesh.commit()
 panel.material_override = material
 panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(panel)
 return panel


static func _vein(parent: Node3D, a: Vector3, b: Vector3, material: Material, side: float, radius: float) -> void:
 var segment := CylinderMesh.new()
 segment.top_radius = radius*.56
 segment.bottom_radius = radius
 segment.height = a.distance_to(b)
 segment.radial_segments = 5
 segment.rings = 1
 var rib := MeshInstance3D.new()
 rib.mesh = segment
 rib.material_override = material
 rib.position = _reflect((a+b)*.5,side)
 rib.quaternion = Quaternion(Vector3.UP,_reflect(b-a,side).normalized())
 rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(rib)


static func _separate_covers(source: Mesh) -> Array[ArrayMesh]:
 var arrays := source.surface_get_arrays(0)
 var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var texcoords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var body_faces := PackedInt32Array()
 var cutters: Array[SurfaceTool] = [SurfaceTool.new(),SurfaceTool.new()]
 for shell in cutters:shell.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(0,indices.size(),3):
  var a := indices[i]
  var b := indices[i+1]
  var c := indices[i+2]
  var center := (positions[a]+positions[b]+positions[c])/3.
  # The source has a continuous dorsal surface. Preserve every triangle
  # along the painted rim, and cut crossing triangles at the center seam.
  if center.y<-.177 or center.z>.427+.145*(center.y+.151):
   body_faces.append_array(PackedInt32Array([a,b,c]))
   continue
  var triangle := [
   [positions[a],normals[a],texcoords[a]],
   [positions[b],normals[b],texcoords[b]],
   [positions[c],normals[c],texcoords[c]]
  ]
  for index in 2:
   var side := -1. if index==0 else 1.
   _cut_seam(cutters[index],triangle,side)
 arrays[Mesh.ARRAY_INDEX] = body_faces
 var body := ArrayMesh.new()
 var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
 body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},format)
 body.surface_set_material(0,source.surface_get_material(0))
 var result: Array[ArrayMesh] = [body]
 for shell in cutters:
  shell.index()
  shell.generate_tangents()
  shell.set_material(source.surface_get_material(0))
  result.append(shell.commit())
 return result


static func _cut_seam(shell: SurfaceTool, triangle: Array, side: float) -> void:
 var clipped: Array = []
 var previous: Array = triangle.back()
 for current: Array in triangle:
  var a: float = previous[0].x
  var b: float = current[0].x
  if (side*a<0.)!=(side*b<0.):
   var cut := a/(a-b)
   clipped.append([previous[0].lerp(current[0],cut),previous[1].lerp(current[1],cut).normalized(),previous[2].lerp(current[2],cut)])
  if side*b>=0.:clipped.append(current)
  previous = current
 for index in range(1,clipped.size()-1):
  for corner: Array in [clipped[0],clipped[index],clipped[index+1]]:
   shell.set_uv(corner[2])
   shell.set_normal(corner[1])
   shell.add_vertex(corner[0]-_reflect(COVER_HINGE,side))
