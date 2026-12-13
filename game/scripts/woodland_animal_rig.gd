extends Node3D

const Forms = preload("res://scripts/woodland_forms.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")

var oval := SphereMesh.new()
var palette := {}
var field_animals: Array[Dictionary] = []
var wildlife_habitats: RefCounted

func _init() -> void:
 oval.radial_segments = 9
 oval.rings = 5

func _new_animal(label: String, index: int) -> Node3D:
 var animal := Node3D.new()
 animal.name = "%s_%02d"%[label,index+1]
 add_child(animal)
 if not FieldGuide.animal_name(label).is_empty():
  _field_tag(animal,label,.67 if label=="WhiteTailedDeer" else .045)
 return animal

func _field_tag(animal: Node3D, species: String, center: float = .045) -> void:
 field_animals.append({"node":animal,"name":FieldGuide.animal_name(species),"center":center,"species":species})

func _respect_habitats() -> void:
 if wildlife_habitats!=null:
  for resident in field_animals:
   wildlife_habitats.update(resident)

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

func _rodent_leg(parent: Node3D, socket: Vector3, reach: float, hind: bool, fur: Color, paw: Color) -> Node3D:
 var limb := _pivot(parent,socket)
 limb.set_meta("rest_position",socket)
 var side := signf(socket.x)
 var hock := Vector3(side*.16,-.49,.23 if hind else -.10)*reach
 var heel := Vector3(side*.18,-.94,-.17)*reach
 var lower_fur := fur.darkened(.09)
 _link(limb,fur,Vector3.UP*reach*.24,hock+Vector3.DOWN*reach*.11,reach*(.38 if hind else .28))
 _link(limb,lower_fur,hock+Vector3.UP*reach*.15,heel+Vector3.DOWN*reach*.045,reach*.24)
 _piece(limb,lower_fur,hock,Vector3(.24,.28,.25)*reach)
 var palm := heel+Vector3(0,-.025,-.14)*reach
 _piece(limb,paw,palm,Vector3(.30,.18,.49 if hind else .33)*reach)
 var mesh := Forms.start()
 var digits := 5 if hind else 4
 for digit in digits:
  var fan := (float(digit)/(digits-1)-.5)*2.0
  var base := palm+Vector3(fan*.098,-.03,-.12)*reach
  var toe := base+Vector3(fan*.076,-.02,(-.25 if hind else -.20)+.064*absf(fan))*reach
  Forms.tube(mesh,[base,base.lerp(toe,.59),toe],[.047*reach,.036*reach,.025*reach],paw,6)
  Forms.tube(mesh,[toe,toe+Vector3(fan*.02,-.023,-.067)*reach],[.022*reach,.007*reach],
   Color("#554638"),5)
 _colored_detail(limb,mesh,.76)
 return limb

func _pose_rodent_bounds(legs: Array, cycle: float, effort: float, body_lift: float, reach: float) -> void:
 for index in legs.size():
  var paw: Node3D = legs[index]
  var rest: Vector3 = paw.get_meta("rest_position")
  var progress := fposmod(cycle+float(index%2)*.53+float(index>=2)*.042,1.0)
  var planted := minf(progress/.60,1.0)
  var swing := smoothstep(.60,1.0,progress)
  var fore_aft := reach*(-.44+.88*planted-.88*swing)
  paw.position=rest+Vector3(0,reach*.29*sin(swing*PI)*effort-body_lift,fore_aft*effort)
  paw.rotation.x = .51*effort*sin(progress*TAU)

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
