extends Node3D

const Forms = preload("res://scripts/woodland_forms.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")

var oval := SphereMesh.new()
var palette := {}
var field_animals: Array[Dictionary] = []

func _init() -> void:
 oval.radial_segments = 9
 oval.rings = 5

func _new_animal(label: String, index: int) -> Node3D:
 var animal := Node3D.new()
 animal.name = "%s_%02d"%[label,index+1]
 add_child(animal)
 if FieldGuide.ANIMAL_NAMES.has(label):
  _field_tag(animal,label,.67 if label=="WhiteTailedDeer" else .045)
 return animal

func _field_tag(animal: Node3D, species: String, center: float = .045) -> void:
 field_animals.append({"node":animal,"name":FieldGuide.ANIMAL_NAMES[species],"center":center})

func _pivot(parent: Node3D, point: Vector3) -> Node3D:
 var joint := Node3D.new()
 joint.position = point
 parent.add_child(joint)
 return joint

func _piece(parent: Node3D, color: Color, at: Vector3, size: Vector3) -> MeshInstance3D:
 if not palette.has(color):
  var material := StandardMaterial3D.new()
  material.albedo_color = color
  material.roughness = .92
  palette[color] = material
 var piece := MeshInstance3D.new()
 piece.mesh = oval
 piece.material_override = palette[color]
 piece.position = at
 piece.scale = size
 piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(piece)
 return piece

func _link(parent: Node3D, color: Color, start: Vector3, end: Vector3, width: float) -> MeshInstance3D:
 var axis := end-start
 var piece := _piece(parent,color,(start+end)*.5,Vector3(width,axis.length()+width*.5,width))
 piece.quaternion = Quaternion(Vector3.UP,axis.normalized())
 return piece

func _taper(parent: Node3D, path: PackedVector3Array, radii: PackedFloat32Array, color: Color,
            sides: int = 8) -> void:
 var surface := Forms.start()
 Forms.tube(surface,path,radii,color,sides)
 _colored_detail(parent,surface)

func _colored_detail(parent: Node3D, surface: SurfaceTool, roughness: float = .88, double_sided: bool = false) -> void:
 var mesh := MeshInstance3D.new()
 mesh.mesh = Forms.finish(surface)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.roughness = roughness
 if double_sided:material.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.material_override = material
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(mesh)

func _yaw(direction: Vector2) -> float:
 return atan2(-direction.x,-direction.y)

func _face(node: Node3D, direction: Vector2) -> void:
 if direction.length_squared()>.0000001:
  node.rotation.y = _yaw(direction)

static func nearest_frog(point: Vector3, positions: PackedVector3Array, radius: float) -> Vector3:
 var nearest := radius*radius
 var selected := Vector3.INF
 for frog in positions:
  var distance := point.distance_squared_to(frog)
  if distance<nearest:
   nearest = distance
   selected = frog
 return selected

func _flat_sprite(parent: Node3D, texture: Texture2D, pixel_size: float,
                  frames: int = 1, threshold: float = .25) -> Sprite3D:
 var sprite := Sprite3D.new()
 sprite.texture = texture
 sprite.pixel_size = pixel_size
 sprite.axis = Vector3.AXIS_Y
 sprite.hframes = frames
 sprite.shaded = true
 sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
 sprite.alpha_scissor_threshold = threshold
 parent.add_child(sprite)
 return sprite

func _winged_rig(label: String, index: int, texture: Texture2D, color: Color, size: float = 1.0) -> Dictionary:
 var insect := _new_animal(label,index)
 var wing_pivots: Array[Node3D] = []
 _piece(insect,color.darkened(.12),Vector3(0,-.002,.020),Vector3(.010,.011,.046))
 _piece(insect,color,Vector3(0,.003,-.007),Vector3(.017,.018,.035))
 _piece(insect,color,Vector3(0,.002,-.026),Vector3.ONE*.015)
 for side: float in [-1.0,1.0]:
  var hinge := _pivot(insect,Vector3(side*.005,.007,0))
  var wing := _flat_sprite(hinge,texture,.075/texture.get_width(),1,.31)
  wing.position.x = .033*side
  wing.flip_h = side<0
  wing_pivots.append(hinge)
  var elbow := Vector3(side*.012,.009,-.045)
  var tip := Vector3(side*.018,.013,-.056)
  _link(insect,color,Vector3(side*.004,.006,-.029),elbow,.0015)
  _link(insect,color,elbow,tip,.0013)
  _piece(insect,color,tip,Vector3.ONE*.0033)
 insect.scale = Vector3.ONE*size
 return {"node":insect,"wings":wing_pivots}

func _flap(wings: Array[Node3D], angle: float) -> void:
 wings[0].rotation.z = -angle
 wings[1].rotation.z = angle
