extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const COAT = preload("res://shaders/woodland_animal_surface.gdshader")
enum { FUR, SCALES, FEATHERS, SKIN, AMPHIBIAN, SHELL, PAINTED_TURTLE }

class LimbJoint extends Node3D:
 var rig: Skeleton3D
 var bone := -1

 func bind_joint(skeleton: Skeleton3D, index: int) -> void:
  rig = skeleton
  bone = index
  set_notify_local_transform(true)

 func _notification(what: int) -> void:
  if what==NOTIFICATION_LOCAL_TRANSFORM_CHANGED and is_instance_valid(rig):
   rig.set_bone_pose_position(bone,position)
   rig.set_bone_pose_rotation(bone,quaternion)

static func material(type: int, stripes: bool = false, density: float = 1.0) -> ShaderMaterial:
 var surface := ShaderMaterial.new()
 surface.shader = COAT
 surface.set_shader_parameter("surface_type",type)
 surface.set_shader_parameter("chipmunk_stripes",stripes)
 surface.set_shader_parameter("pattern_scale",density)
 return surface

static func loft(parent: Node3D, rows: Array[Vector4], upper: Color, lower: Color,
                 surface: Material, sides: int = 24, lower_profile: float = 1.0) -> MeshInstance3D:
 # Each ring specifies its z, vertical center, half-width and half-height.
 var tool := Forms.start()
 var range_z := rows[-1].x-rows[0].x
 for ring in range(rows.size()-1):
  for side in sides:
   for sample: Vector2i in [Vector2i(ring,side),Vector2i(ring,side+1),Vector2i(ring+1,side),
    Vector2i(ring,side+1),Vector2i(ring+1,side+1),Vector2i(ring+1,side)]:
    var row := rows[sample.x]
    var low := rows[maxi(sample.x-1,0)]
    var high := rows[mini(sample.x+1,rows.size()-1)]
    var around := float(sample.y)/sides
    var x := sin(around*TAU)
    var y := cos(around*TAU)
    var height_scale := lower_profile if y<0.0 else 1.0
    var dx := x*(high.z-low.z)/(high.x-low.x)
    var dy := (high.y-low.y+y*height_scale*(high.w-low.w))/(high.x-low.x)
    var nx := x*row.w
    var ny := y*row.z/height_scale
    tool.set_normal(Vector3(nx,ny,-dx*nx-dy*ny).normalized())
    tool.set_uv(Vector2(around,(row.x-rows[0].x)/range_z))
    var belly := smoothstep(-.12,.75,-y)
    tool.set_color(upper.lerp(lower,belly))
    tool.add_vertex(Vector3(row.z*x,row.y+row.w*y*height_scale,row.x))
 tool.index()
 var model := MeshInstance3D.new()
 model.mesh = tool.commit()
 model.material_override = surface
 model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(model)
 return model

static func limb_frame(base: Vector3, tip: Vector3) -> Transform3D:
 var along := (tip-base).normalized()
 var guide := Vector3.FORWARD if absf(along.x)>.91 else Vector3.RIGHT
 var across := guide.slide(along).normalized()
 return Transform3D(Basis(across,along.cross(across),along),base)

static func jointed_limb(root: Node3D, mesh: MeshInstance3D, middle: Vector3, distal: Vector3,
                         labels: PackedStringArray) -> Node3D:
 # The root stays under the animal's existing shoulder or hip control.
 var skeleton := Skeleton3D.new()
 skeleton.name = "LimbSkeleton"
 root.add_child(skeleton)
 for label in labels:
  skeleton.add_bone(label)
 skeleton.set_bone_parent(1,0)
 skeleton.set_bone_parent(2,1)
 skeleton.set_bone_rest(1,Transform3D(Basis.IDENTITY,middle))
 skeleton.set_bone_rest(2,Transform3D(Basis.IDENTITY,distal-middle))
 skeleton.reset_bone_poses()
 skin_limb(mesh,PackedVector3Array([Vector3.ZERO,middle,distal]),0)
 mesh.skeleton = mesh.get_path_to(skeleton)
 mesh.skin = skeleton.create_skin_from_rest_transforms()
 var hinge := LimbJoint.new()
 hinge.name = labels[1]
 hinge.position = middle
 root.add_child(hinge)
 var foot := LimbJoint.new()
 foot.name = labels[2]
 foot.position = distal-middle
 hinge.add_child(foot)
 hinge.bind_joint(skeleton,1)
 foot.bind_joint(skeleton,2)
 return foot

static func skin_limb(mesh: MeshInstance3D, anchors: PackedVector3Array, first_bone: int) -> void:
 # Each whole unit along the source loft is a joint station.
 var last := anchors.size()-1
 var frames: Array[Basis] = []
 var lengths := PackedFloat32Array()
 for index in last:
  frames.append(limb_frame(anchors[index],anchors[index+1]).basis)
  lengths.append(anchors[index].distance_to(anchors[index+1]))
 var arrays := mesh.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var bones := PackedInt32Array()
 var weights := PackedFloat32Array()
 for index in vertices.size():
  var point := vertices[index]
  var segment := clampi(floori(point.z),0,last-1)
  var joint := clampi(roundi(point.z),1,last)
  var blend := smoothstep(joint-.25,joint+.25,point.z)
  var before := joint-1
  var after := mini(joint,last-1)
  var frame := frames[before].slerp(frames[after],blend)
  var center := anchors[segment].lerp(anchors[segment+1],point.z-segment)
  vertices[index] = center+frame*Vector3(point.x,point.y,0)
  var normal := normals[index]
  normal.z /= lerpf(lengths[before],lengths[after],blend)
  normals[index] = (frame*normal).normalized()
  bones.append_array([first_bone+before,first_bone+joint,0,0])
  weights.append_array([1.0-blend,blend,0.0,0.0])
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 var skinned := ArrayMesh.new()
 skinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.mesh = skinned

static func furred_tail(parent: Node3D, rings: Array[Vector4], back: Color, underside: Color,
                        tips: Color, strand_length: float, count: int) -> void:
 loft(parent,rings,back,underside,material(FUR,false,1.06),28)
 var surface := Forms.start()
 var random := RandomNumberGenerator.new()
 random.seed = 2827+count
 # Share one mesh over the whole plume so the fringe moves with its animated pivot.
 for strand in count:
  var section := random.randi_range(0,rings.size()-2)
  var ring := rings[section].lerp(rings[section+1],random.randf())
  var angle := random.randf()*TAU
  var outward := Vector3(sin(angle),cos(angle),0)
  var tangent := Vector3(cos(angle),-sin(angle),0)
  var length := strand_length*random.randf_range(.49,1.2)*smoothstep(.006,.043,ring.z)
  var root := Vector3(ring.z*outward.x,ring.y+ring.w*outward.y,ring.x)-outward*.001
  var tip := root+outward*length+Vector3(0,length*.24,length*.93)
  var tone := back.lerp(underside,smoothstep(-.15,.8,-outward.y)).darkened(random.randf_range(0,.17))
  surface.set_normal(outward)
  surface.set_color(tone)
  surface.add_vertex(root-tangent*strand_length*.075)
  surface.add_vertex(root+tangent*strand_length*.075)
  surface.set_color(tips.lerp(tone,random.randf_range(.14,.64)))
  surface.add_vertex(tip)
 surface.index()
 var fringe := MeshInstance3D.new()
 fringe.name="TailFringe"
 fringe.mesh=surface.commit()
 fringe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var coat := StandardMaterial3D.new()
 coat.vertex_color_use_as_albedo=true
 coat.cull_mode=BaseMaterial3D.CULL_DISABLED
 coat.roughness=.92
 fringe.material_override=coat
 parent.add_child(fringe)

static func snake_body(parent: Node3D, ring_count: int, upper: Color, lower: Color) -> Skeleton3D:
 const SIDES := 12
 var ring_spacing := 1.343/(ring_count-1)
 var skeleton := Skeleton3D.new()
 skeleton.name = "Spine"
 parent.add_child(skeleton)
 var skin := Skin.new()
 for ring in ring_count:
  skeleton.add_bone("ring_%02d"%ring)
  var rest := Transform3D(Basis.IDENTITY,Vector3(0,0,ring_spacing*ring))
  skeleton.set_bone_rest(ring,rest)
  skin.add_bind(ring,rest.affine_inverse())
 skeleton.reset_bone_poses()
 var surface := SurfaceTool.new()
 surface.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for ring in range(ring_count-1):
  for side in SIDES:
   for point: Vector2i in [Vector2i(ring,side),Vector2i(ring,side+1),Vector2i(ring+1,side),
    Vector2i(ring,side+1),Vector2i(ring+1,side+1),Vector2i(ring+1,side)]:
    var progress := float(point.x)/(ring_count-1)
    var width := (.024+.011*sin(progress*PI))*lerpf(1.0,.018,smoothstep(.56,1.0,progress))
    var around := float(point.y)/SIDES
    var radial := Vector2(sin(around*TAU),cos(around*TAU))
    surface.set_bones(PackedInt32Array([point.x,0,0,0]))
    surface.set_weights(PackedFloat32Array([1,0,0,0]))
    surface.set_color(upper.lerp(lower,smoothstep(.32,.92,-radial.y)))
    surface.set_normal(Vector3(radial.x*.79,radial.y,0).normalized())
    surface.set_uv(Vector2(around,progress))
    surface.add_vertex(Vector3(width*radial.x,width*.79*radial.y,ring_spacing*point.x))
 surface.index()
 var body := MeshInstance3D.new()
 body.name = "ScaledBody"
 body.mesh = surface.commit()
 body.material_override = material(SCALES)
 body.skin = skin
 body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 body.extra_cull_margin = 1.85
 parent.add_child(body)
 body.skeleton = body.get_path_to(skeleton)
 return skeleton
