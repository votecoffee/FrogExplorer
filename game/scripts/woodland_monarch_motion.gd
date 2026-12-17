extends RefCounted
## Native monarch anatomy and scale patterns fitted to the local morpho scan.
const SOURCE := "blue-morpho-butterfly"
const SPAN := .098
const Forms := preload("res://scripts/woodland_forms.gd")
const FOOT_Z := -.158
const MOUTH := Vector3(0.,.205,.006)
const PROBE_LINKS := 12

var model: MeshInstance3D
var legs: Array[Node3D] = []
var antennae: Array[Node3D] = []
var probe: Array[MeshInstance3D] = []
var nectar_target := Vector3.INF
var tip := Vector3.ZERO
var grip := 0.
var reach := 0.


static func fitted_mesh(mesh: Mesh) -> Mesh:
 var arrays := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var fitted := PackedVector3Array()
 var revised := PackedVector3Array()
 var weights := PackedColorArray()
 var omit := PackedByteArray()
 omit.resize(vertices.size())
 for index in vertices.size():
  var v := vertices[index]
  var side := absf(v.x)
  var wing := smoothstep(.065,.207,side)
  var rear := v.y<-.045 or (v.y<.048 and v.z<.156)
  # The scan has a second curled hindwing surface underneath the dorsal plane.
  var duplicate := side>.095 and v.y<-.215 and v.z<.084+.065*v.y
  var old_tip := side<.104 and v.y>.155 and v.z>.284
  omit[index] = int(duplicate or old_tip)
  var centerline := .159+.139*v.y if rear else .238-.270*v.y
  var shell := .078+.62*(v.z-centerline)-.016*float(rear)*wing
  var body := .069+.76*(v.z-(.138+.61*clampf(v.y,-.44,.23)))
  var overlap := .049*clampf((.30+v.y)/.30,0.,1.)*clampf((side-.12)/.50,0.,1.)*float(rear)
  fitted.append(Vector3(v.x,.734*v.y+overlap,lerpf(body,shell,wing)))
  var up := Vector3(0.,0.,signf(normals[index].z))
  revised.append(normals[index].lerp(up,.68*wing).normalized())
  weights.append(Color(float(rear),wing,0.,1.))
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_FLOAT)
 for corner in range(0,indices.size(),3):
  var a := indices[corner]
  var b := indices[corner+1]
  var c := indices[corner+2]
  if omit[a]!=0 or omit[b]!=0 or omit[c]!=0:continue
  for i in [a,b,c]:
   surface.set_normal(revised[i])
   surface.set_uv(uvs[i])
   surface.set_custom(0,weights[i])
   surface.add_vertex(fitted[i])
 surface.index()
 surface.generate_tangents()
 surface.set_material(mesh.surface_get_material(0))
 return surface.commit()


func bind(visual: MeshInstance3D) -> void:
 model = visual
 for side: float in [-1.,1.]:
  # Monarchs walk on the middle and hind legs. The short brush legs stay tucked.
  for row in 3:
   var y := .074-.096*row
   var root := Vector3(side*.058,y,.027)
   var knee := Vector3(side*(.148 if row==0 else .193),y-.029,-.048)
   var toe := Vector3(side*(.116 if row==0 else .193),y+.085-.064*row,-.072 if row==0 else FOOT_Z)
   var joint := Node3D.new()
   joint.name = "BrushLeg" if row==0 else "WalkingLeg"
   joint.position = root
   model.add_child(joint)
   legs.append(joint)
   var leg := Forms.start()
   Forms.tube(leg,PackedVector3Array([Vector3.ZERO,knee-root,toe-root]),
    PackedFloat32Array([.017,.013,.005]),Color("#352b29"),6,1.,.05)
   _part(joint,Forms.finish(leg),"LegCuticle",Color.WHITE)
  var antenna := Node3D.new()
  antenna.name = "ClubbedAntenna"
  antenna.position = Vector3(side*.037,.146,.073)
  model.add_child(antenna)
  antennae.append(antenna)
  var end := Vector3(side*.122,.222,.061)
  var stem := Forms.start()
  Forms.tube(stem,PackedVector3Array([Vector3.ZERO,Vector3(side*.057,.084,.026),end]),
   PackedFloat32Array([.011,.008,.009]),Color("#201a19"),6)
  Forms.cluster(stem,end,Vector3(.013,.023,.014),.5,Color("#282020"),6,4,.16)
  _part(antenna,Forms.finish(stem),"AntennaClub",Color.WHITE)
 var conduit := CylinderMesh.new()
 conduit.top_radius = .005
 conduit.bottom_radius = .006
 conduit.height = 1.
 conduit.radial_segments = 6
 for link in PROBE_LINKS:
  probe.append(_part(model,conduit,"Proboscis",Color("#463329")))


func footing() -> Vector3:
 return model.transform*Vector3(0.,0.,FOOT_Z)


func sample(clock: float, lift: float, landing: float, sip: float, walking: Vector2) -> void:
 grip = maxf(1.-lift,.94*landing)
 reach = sip * (1.-lift)
 var tuck := lift*(1.-landing)
 for i in legs.size():
  var side := -1. if i<3 else 1.
  var stride := walking.y*(1.-lift)*float(i%3!=0)
  var wave := walking.x+PI*float(i%2)
  legs[i].rotation = Vector3(.43*tuck+.44*stride*sin(wave),side*(-.67*tuck+.38*stride*maxf(0.,cos(wave))),.10*stride*sin(wave))
 for i in antennae.size():
  var side := -1. if i==0 else 1.
  antennae[i].rotation = Vector3(.36*lift-.19*reach,side*.15*lift,side*.31*sin(clock*3.25+i*.34)*(1.-lift))
 var endpoint := Vector3(0.,.451,-.288)
 if reach>.015 and nectar_target.is_finite() and model.is_inside_tree():
  var toward := model.to_local(nectar_target)-MOUTH
  var length := toward.length()
  if length<1.21:endpoint = MOUTH+toward.limit_length(.99)
 var before := MOUTH
 for i in PROBE_LINKS:
  var t := float(i+1)/PROBE_LINKS
  var coil := MOUTH+Vector3(0.,.038*sin(t*TAU*1.38),-.051*(1.-cos(t*TAU*1.38)))
  var extended := MOUTH.bezier_interpolate(MOUTH+Vector3(0.,.182,.007),endpoint+Vector3(0.,.04,.088),endpoint,t)
  var point := coil.lerp(extended,reach)
  var segment := point-before
  var frame := Basis(Quaternion(Vector3.UP,segment.normalized())).scaled_local(Vector3(1.,segment.length()+.002,1.))
  probe[i].transform = Transform3D(frame,before.lerp(point,.5))
  before = point
 tip = before


static func _part(parent: Node3D, shape: Mesh, label: StringName, tint: Color) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.name = label
 part.mesh = shape
 var coat := StandardMaterial3D.new()
 coat.albedo_color = tint
 coat.vertex_color_use_as_albedo = tint==Color.WHITE
 coat.vertex_color_is_srgb = true
 coat.roughness = .88
 part.material_override = coat
 parent.add_child(part)
 return part
