extends RefCounted
## Preserve the seated Downloads mesh and pack a fitted locomotion pose in
## custom vertex channels. Both poses share the original textured geometry.
const FOX := "fox-squirrel"
const RED := "red-squirrel"
const FITS := {
 FOX: {
  "hip":Vector3(0.,-.589,-.252),"rump":Vector3(0.,-.525,-.407),"floor":-.946,
  "fore":Vector3(.151,-.293,.849),"hind":Vector3(.297,-.925,.459),
  "land_front":Vector3(.153,-.905,.706),"land_hind":Vector3(.239,-.918,-.246),
  "hind_joint":Vector3(.288,-.566,-.115),"hind_ankle":Vector3(.285,-.871,.214),
  "hind_bend":Vector3(.235,-.830,-.454),"tail_angle":-1.49,
  "width":.95,"slope":.534,"stride":Vector2(.61,.96),
  "cadence":Vector2(1.63,5.20),"run":Vector4(0.,.120,.508,.645),
 },
 RED: {
  "hip":Vector3(0.,-.520,-.263),"rump":Vector3(0.,-.589,-.405),"floor":-.852,
  "fore":Vector3(.132,-.236,.778),"hind":Vector3(.299,-.835,.453),
  "land_front":Vector3(.146,-.820,.642),"land_hind":Vector3(.228,-.831,-.235),
  "hind_joint":Vector3(.281,-.523,-.129),"hind_ankle":Vector3(.278,-.774,.223),
  "hind_bend":Vector3(.226,-.745,-.432),"tail_angle":-1.54,
  "width":.92,"slope":.551,"stride":Vector2(.56,.896),
  "cadence":Vector2(1.89,5.84),"run":Vector4(0.,.085,.520,.616),
 },
}


static func fitted_mesh(mesh: Mesh, source: String) -> Mesh:
 var fit: Dictionary = FITS[source]
 var arrays := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var walk_data := PackedFloat32Array()
 var normal_data := PackedFloat32Array()
 var gait_data := PackedFloat32Array()
 var brush_skin := _brush_weights(vertices,arrays[Mesh.ARRAY_INDEX])
 var hip: Vector3 = fit.hip
 var rump: Vector3 = fit.rump
 var forward := Basis(Vector3.RIGHT,float(fit.slope))
 var front_delta: Vector3 = fit.land_front-_body(fit.fore,hip,forward,float(fit.width))
 var ankle: Vector3 = fit.hind_ankle
 var hind: Vector3 = fit.hind
 var new_ankle: Vector3 = fit.hind_bend
 var new_hind: Vector3 = fit.land_hind
 var calf := Quaternion((hind-ankle).normalized(),(new_hind-new_ankle).normalized())
 var calf_scale := (new_hind-new_ankle).length()/(hind-ankle).length()
 var joint: Vector3 = fit.hind_joint
 var new_joint := _body(joint,hip,forward,float(fit.width))
 var thigh := Quaternion((ankle-joint).normalized(),(new_ankle-new_joint).normalized())
 var thigh_scale := (new_ankle-new_joint).length()/(ankle-joint).length()
 var tail_base := _body(rump,hip,forward,float(fit.width))
 var fold_base := _body(Vector3(0.,.244,-.20),hip,forward,float(fit.width))
 for i in vertices.size():
  var source_point := vertices[i]
  var lateral := absf(source_point.x)
  var side := signf(source_point.x)
  var body_source := source_point
  if source==RED:
   body_source.y -= maxf(0.,source_point.y-.43)*.62*smoothstep(.12,.29,source_point.z)
  var trunk := _body(body_source,hip,forward,float(fit.width))
  # Hold the rib cage and belly just above the soles, even during a crouch.
  var raised := float(fit.floor)+.191
  var belly := trunk.y-raised
  trunk.y = raised+.5*(belly+sqrt(belly*belly+.004))
  var front := smoothstep(.014,.072,lateral)*(1.-smoothstep(.198,.296,lateral))*\
   smoothstep(.424,.737,source_point.z)*(1.-smoothstep(-.171,-.086,source_point.y))
  var on_ankle := smoothstep(.152,.322,source_point.z)*(1.-smoothstep(float(fit.floor)+.104,float(fit.floor)+.225,source_point.y))
  var rear := (smoothstep(.112,.223,lateral)*smoothstep(-.358,-.148,source_point.z)*
   (1.-smoothstep(float(fit.floor)+.045,float(fit.floor)+.372,source_point.y)))
  var local := Vector3(lateral,source_point.y,source_point.z)
  var lower := _limb(local,ankle,hind,new_ankle,calf,calf_scale)
  var upper := _limb(local,joint,ankle,new_joint,thigh,thigh_scale)
  var trailing := upper.lerp(lower,on_ankle)*Vector3(side,1.,1.)
  var reaching := _body(source_point,hip,forward,float(fit.width))+front_delta*Vector3(side,1.,1.)
  var moved := trunk.lerp(reaching,front).lerp(trailing,rear)
  var tail := brush_skin[i]
  var weight := maxf(front,rear)*(1.-tail)
  var leg := (0 if front>=rear else 2)+int(side>0.)
  var feather := 0.
  var rear_normal := thigh.slerp(calf,on_ankle)*(normals[i]*Vector3(side,1.,1.))
  var normal := (forward*normals[i]).lerp(rear_normal*Vector3(side,1.,1.),rear)
  if tail>.01:
   var offset := source_point-rump
   var distance := Vector2(offset.y,offset.z).length()
   var settle := smoothstep(.02,.62,distance)
   var pitch := lerpf(float(fit.slope),float(fit.tail_angle),settle)
   var plume := tail_base+offset.rotated(Vector3.RIGHT,pitch)
   if source==RED:
    # This mesh joins the brush to the shoulder as well as the dock.
    # Bend the free end above that seam so the fur stays together.
    var fold := -.91*smoothstep(.221,.795,source_point.y)
    plume = fold_base+(_body(source_point,hip,forward,float(fit.width))-fold_base).rotated(Vector3.RIGHT,fold)
    plume.x *= .86
    pitch = float(fit.slope)+fold
   else:
    plume.x *= .95
    plume.y += .135*settle
   moved = moved.lerp(plume,tail)
   feather = tail*smoothstep(.09,1.48,distance)
   normal = normal.lerp(normals[i].rotated(Vector3.RIGHT,pitch),tail)
  normal = normal.normalized()
  walk_data.append_array(PackedFloat32Array([moved.x,moved.y,moved.z,feather]))
  normal_data.append_array(PackedFloat32Array([normal.x,normal.y,normal.z,tail]))
  gait_data.append_array(PackedFloat32Array([float(leg),weight,0.,0.]))
 arrays[Mesh.ARRAY_CUSTOM0] = walk_data
 arrays[Mesh.ARRAY_CUSTOM1] = normal_data
 arrays[Mesh.ARRAY_CUSTOM2] = gait_data
 var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
 flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
 flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
 var result := ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
 result.surface_set_material(0,mesh.surface_get_material(0))
 return result


static func _limb(point: Vector3, start: Vector3, end: Vector3, anchor: Vector3, twist: Quaternion, length_scale: float) -> Vector3:
 var axis := (end-start).normalized()
 var offset := point-start
 return anchor+twist*(offset+axis*offset.dot(axis)*(length_scale-1.))


static func _brush_weights(vertices: PackedVector3Array, indices: PackedInt32Array) -> PackedFloat32Array:
 # Distance along connected triangles separates the brush from the
 # shoulder even where they overlap in profile. Weld UV-seam duplicates.
 var links: Array[Array] = []
 var clean := PackedInt32Array()
 clean.resize(vertices.size())
 var points := {}
 var brush := PackedInt32Array()
 var body := PackedInt32Array()
 for i in vertices.size():
  var point := vertices[i]
  var key := Vector3i((point*100000.).round())
  if points.has(key):
   clean[i] = points[key]
   continue
  var index := links.size()
  clean[i] = index
  points[key] = index
  links.append([])
  if point.z<-.474 or (point.y>.41 and point.z<-.095):
   brush.append(index)
  elif point.z>.146 or (absf(point.x)>.274 and point.y<-.241 and point.z>-.271):
   body.append(index)
 for i in range(0,indices.size(),3):
  var a := clean[indices[i]]
  var b := clean[indices[i+1]]
  var c := clean[indices[i+2]]
  links[a].append(b)
  links[b].append(c)
  links[c].append(a)
  links[a].append(c)
  links[b].append(a)
  links[c].append(b)
 var from_brush := _surface_steps(links,brush)
 var from_body := _surface_steps(links,body)
 var weights := PackedFloat32Array()
 weights.resize(vertices.size())
 for i in weights.size():
  var b := from_brush[clean[i]]
  var a := from_body[clean[i]]
  if a<0 or b<0:continue
  weights[i] = smoothstep(.30,.72,float(a)/maxf(1.,float(a+b)))
 return weights


static func _surface_steps(links: Array[Array], seeds: PackedInt32Array) -> PackedInt32Array:
 var distances := PackedInt32Array()
 distances.resize(links.size())
 distances.fill(-1)
 var queue := seeds.duplicate()
 for seed in seeds:distances[seed] = 0
 var index := 0
 while index<queue.size():
  var center := queue[index]
  index += 1
  for near: int in links[center]:
   if distances[near]>=0:continue
   distances[near] = distances[center]+1
   queue.append(near)
 return distances


static func _body(point: Vector3, pivot: Vector3, rotation: Basis, width: float) -> Vector3:
 var level := rotation*(point-pivot)+pivot
 level.x *= width
 return level
