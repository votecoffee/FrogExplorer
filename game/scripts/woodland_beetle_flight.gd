extends RefCounted
## Fit each source's textured wing covers. The hindwings fold underneath them,
## following the deployment order documented by Saito et al. (2017).
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const LADY_BEETLE := "red-ladybug"
const JEWEL_BEETLE := "jewel-beetle"
const JEWEL_DEFENSE_TIME := .54
const FITS := {
 LADY_BEETLE:{
  "cover":Vector3(.18,.285,.405),"wing":Vector3(.184,.083,.326),
  "rim":Vector3(-.177,.448895,.145),"turn":Vector3(.56,.72,.32),
  "abdomen":Vector3(0.,-.096,-.21),"abdomen_size":Vector3(1.06,.39,1.24),
  "wing_size":Vector3.ONE,"cover_material":Vector2(.42,0.),
  "deploy_rate":4.6,"cadence":Vector2(10.1,15.4),"prepare":.17,"sound":"lady-beetle-flight",
 },
 JEWEL_BEETLE:{
  "cover":Vector3(.134,.183,.225),"wing":Vector3(.116,.122,.193),
  "rim":Vector3(.034,.202,.10),"turn":Vector3(.66,.66,.29),
  "abdomen":Vector3(0.,-.018,-.345),"abdomen_size":Vector3(.72,.23,1.09),
  "wing_size":Vector3(1.02,.93,.82),"cover_material":Vector2(.33,.31),
  "deploy_rate":6.3,"cadence":Vector2(12.1,16.8),"prepare":.135,"sound":"jewel-beetle-flight",
 },
}
const TIP_HINGE := Vector3(.76,-.015,-.165)
const TAIL := Vector3(1.52,-.032,-.07)
const ROOT_EDGE := [Vector3(0.,0.,.021),Vector3(.228,.012,.146),Vector3(.489,.015,.122),
 Vector3(.76,-.015,.059),Vector3(.76,-.015,-.165),Vector3(.596,-.03,-.333),Vector3(.317,-.032,-.295),Vector3(0.,0.,-.069)]
const TIP_EDGE := [Vector3(0.,0.,.224),Vector3(.274,.013,.294),Vector3(.493,.013,.216),
 Vector3(.76,-.017,.095),Vector3(.666,-.025,-.043),Vector3(.343,-.027,-.126),
 Vector3(.152,-.019,-.135),Vector3.ZERO]

static var fitted_meshes: Dictionary[String,Array] = {}
var source: String
var fit: Dictionary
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
var defense := 0.


func bind(model: MeshInstance3D, id: String) -> void:
 source = id
 fit = FITS[id]
 visual = model
 coat = model.material_override
 if not fitted_meshes.has(id):fitted_meshes[id] = _separate_covers(model.mesh,fit.rim,fit.cover)
 var fitted := fitted_meshes[id]
 var cover_hinge: Vector3 = fit.cover
 visual.mesh = fitted[0]
 var source_cover: Mesh = fitted[1]
 var shell := source_cover.surface_get_material(0).duplicate() as StandardMaterial3D
 shell.cull_mode = BaseMaterial3D.CULL_DISABLED
 shell.roughness = fit.cover_material.x
 shell.metallic = fit.cover_material.y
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
  cover.position = _reflect(cover_hinge,side)
  visual.add_child(cover)
  covers.append(cover)
  var wing := _panel(visual,ROOT_EDGE,membrane,side)
  wing.name = "HindwingLeft" if side<0. else "HindwingRight"
  wing.position = _reflect(fit.wing,side)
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
 abdomen.position = fit.abdomen
 abdomen.scale = fit.abdomen_size
 visual.add_child(abdomen)
 voice = Sounds.new()
 voice.name = "HindwingBuzz"
 voice.configure(fit.sound,hash(source))
 visual.add_child(voice)
 sample(0.,false,0.,0.,0.)


func sample(delta: float, flying: bool, effort: float, turn: float, gesture: float, preparing := false) -> void:
 var jewel := source==JEWEL_BEETLE
 var idle_open := 0. if jewel else .20*gesture
 var target := 1. if flying else (.34 if preparing else idle_open)
 transition = move_toward(transition,target,delta*(float(fit.deploy_rate) if flying else 3.65))
 cover_open = smoothstep(.02,.48,transition)
 spread = smoothstep(.25,.79,transition)
 extension = smoothstep(.44,.98,transition)
 var cadence: Vector2 = fit.cadence
 phase = fposmod(phase+TAU*delta*lerpf(cadence.x,cadence.y,effort),TAU)
 var flapping := smoothstep(.32,.73,spread)
 var flight_tuck := smoothstep(.45,.85,spread) if flying else 0.
 var protection := gesture if jewel and not flying and not preparing else 0.
 defense = move_toward(defense,protection,delta*9.)
 coat.set_shader_parameter("beetle_tuck",maxf(flight_tuck,defense))
 coat.set_shader_parameter("beetle_feeler_tuck",defense)
 var cover_turn: Vector3 = fit.turn
 for index in 2:
  var side := -1. if index==0 else 1.
  var outward := -side
  covers[index].basis = Basis(Vector3.UP,outward*cover_turn.y*cover_open)*Basis(Vector3.RIGHT,cover_turn.x*cover_open)*Basis(Vector3.BACK,side*cover_turn.z*cover_open)
  shoulders[index].visible = spread>.025
  var flap := .65*flapping*sin(phase+side*.16*turn)*(1.+side*.16*turn)
  stroke[index] = flap
  shoulders[index].basis = (Basis(Vector3.UP,side*lerpf(1.46,.12,spread))*Basis(Vector3.BACK,side*(.15+flap))).scaled_local(fit.wing_size)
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


static func _separate_covers(source_mesh: Mesh, rim: Vector3, hinge: Vector3) -> Array[ArrayMesh]:
 var arrays := source_mesh.surface_get_arrays(0)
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
  if center.y<rim.x or center.z>rim.y+rim.z*center.y:
   body_faces.append_array(PackedInt32Array([a,b,c]))
   continue
  var triangle := [
   [positions[a],normals[a],texcoords[a]],
   [positions[b],normals[b],texcoords[b]],
   [positions[c],normals[c],texcoords[c]]
  ]
  for index in 2:
   var side := -1. if index==0 else 1.
   _cut_seam(cutters[index],triangle,side,hinge)
 arrays[Mesh.ARRAY_INDEX] = body_faces
 var body := ArrayMesh.new()
 var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
 body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},format)
 body.surface_set_material(0,source_mesh.surface_get_material(0))
 var result: Array[ArrayMesh] = [body]
 for shell in cutters:
  shell.index()
  shell.generate_tangents()
  shell.set_material(source_mesh.surface_get_material(0))
  result.append(shell.commit())
 return result


static func _cut_seam(shell: SurfaceTool, triangle: Array, side: float, hinge: Vector3) -> void:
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
   shell.add_vertex(corner[0]-_reflect(hinge,side))
