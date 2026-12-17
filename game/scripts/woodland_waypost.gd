extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BOARD_HEIGHT := .235
const BOARD_DEPTH := .046
const TIP_LENGTH := .15
const ARROW_STEP := .295

static func build(junction: Vector2, directions: Array, timber: Material) -> Node3D:
 var post := Node3D.new()
 post.set_meta("junction",junction)
 var height := 1.30+(directions.size()-1)*ARROW_STEP
 var column := BoxMesh.new()
 column.size = Vector3(.093,height+.14,.093)
 var stake := MeshInstance3D.new()
 stake.mesh = column
 stake.material_override = timber
 stake.position.y = (height-.14)*.5
 post.add_child(stake)
 for index in directions.size():
  var destination: String = directions[index][0]
  var waypoint: Vector2 = directions[index][1]
  var direction := junction.direction_to(waypoint)
  var arm := _arm(destination,timber)
  arm.position.y = height-index*ARROW_STEP-.15
  arm.rotation.y = -direction.angle()
  arm.set_meta("waypoint",waypoint)
  post.add_child(arm)
 return post

static func _arm(destination: String, timber: Material) -> MeshInstance3D:
 var length := maxf(.68,destination.length()*.055+.19)
 var arm := MeshInstance3D.new()
 arm.name = destination.validate_node_name()
 arm.mesh = _board_mesh(length)
 arm.material_override = timber
 arm.set_meta("destination",destination)
 for side: float in [-1.0,1.0]:
  var label := Label3D.new()
  label.text = destination
  label.font_size = 30
  label.pixel_size = .0027
  label.outline_size = 3
  label.modulate = Color("#f5e7c2")
  label.outline_modulate = Color("#352219")
  label.position = Vector3(length*.5,0.0,side*(BOARD_DEPTH*.5+.0015))
  label.rotation.y = PI if side<0.0 else 0.0
  arm.add_child(label)
 return arm

static func _board_mesh(length: float) -> ArrayMesh:
 var rim := PackedVector2Array([Vector2(-.048,-BOARD_HEIGHT*.5),Vector2(length,-BOARD_HEIGHT*.5),
  Vector2(length+TIP_LENGTH,0.0),Vector2(length,BOARD_HEIGHT*.5),Vector2(-.048,BOARD_HEIGHT*.5)])
 var surface := Forms.start()
 for index in rim.size():
  var a := rim[index]
  var b := rim[(index+1)%rim.size()]
  var front_a := Vector3(a.x,a.y,BOARD_DEPTH*.5)
  var front_b := Vector3(b.x,b.y,BOARD_DEPTH*.5)
  var back_a := Vector3(a.x,a.y,-BOARD_DEPTH*.5)
  var back_b := Vector3(b.x,b.y,-BOARD_DEPTH*.5)
  Forms.triangle(surface,Vector3(length*.5,0.0,front_a.z),front_b,front_a,Color.WHITE)
  Forms.triangle(surface,Vector3(length*.5,0.0,back_a.z),back_a,back_b,Color.WHITE)
  Forms.triangle(surface,front_a,front_b,back_a,Color.WHITE)
  Forms.triangle(surface,back_a,front_b,back_b,Color.WHITE)
 return Forms.finish(surface)
