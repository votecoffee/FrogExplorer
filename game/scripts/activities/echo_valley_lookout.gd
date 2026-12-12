extends Node3D

const DECK_HEIGHT := 1.08
const RAMP_ENTRY := Vector3(0, 0, -9.18)
const SPAN_NEAR := -12.34
const SPAN_FAR := -14.96
const SPAN_CENTER := Vector3(0, DECK_HEIGHT, (SPAN_NEAR + SPAN_FAR) * .5)
const READING_BENCH := Vector3(0, DECK_HEIGHT, -17.6)

var span: Node3D
var missing_span: Node3D
var span_collision: CollisionShape3D

func build(world, path: Material) -> void:
 var deck: Material = world.material("echo_bridge_deck", Color("#987451"))
 var grain: Material = world.material("echo_bridge_plank", Color("#b2946e"))
 var framing: Material = world.material("echo_bridge_post", Color("#624b38"))
 var masonry: Material = world.material("echo_bridge_footing", Color("#526660"))
 var lantern: Material = world._light("echo_lookout_lantern", Color("#ffcc80"))
 world._box(Vector3(0, .016, -8.68), Vector3(2.25, .032, 1.38), path, 0, false, self)

 # Local +Z runs downhill. The walkable surface is the pivot plane.
 var ramp_end := Vector3(0, DECK_HEIGHT, -11.75)
 var ramp := Node3D.new()
 add_child(ramp)
 ramp.position = RAMP_ENTRY.lerp(ramp_end, .5)
 ramp.rotation.x = atan2(DECK_HEIGHT, RAMP_ENTRY.z - ramp_end.z)
 var ramp_length := RAMP_ENTRY.distance_to(ramp_end)
 world._box(Vector3(0, -.095, 0), Vector3(1.9, .19, ramp_length), deck, 0, true, ramp)
 _boards(world, ramp, Vector3.ZERO, 1.90, ramp_length, 10, grain)
 _side_rails(world, ramp, Vector3.ZERO, .91, ramp_length, 4, framing)
 var landing := Vector3(0, DECK_HEIGHT, -12.035)
 world._box(landing - Vector3.UP * .08, Vector3(1.9, .16, .64), deck, 0, true, self)
 _boards(world, self, landing, 1.90, .62, 3, grain)

 var overlook := Vector3(0, DECK_HEIGHT, -16.72)
 world._box(overlook - Vector3.UP * .08, Vector3(4.0, .16, 3.58), deck, 0, true, self)
 _boards(world, self, overlook, 4.0, 3.58, 14, grain)
 _side_rails(world, self, overlook, 1.95, 3.58, 5, framing)
 world._box(Vector3(0, DECK_HEIGHT + .44, -18.46), Vector3(3.96, .09, .10), framing, 0, false, self)
 for x in [-1.38, 1.38]:
  for z in [-15.37, -18.07]:
   _pier(world, Vector3(x, 0, z), framing, masonry)
 _pier(world, Vector3(-.73, 0, -12.03), framing, masonry)
 _pier(world, Vector3(.73, 0, -12.03), framing, masonry)

 span = Node3D.new()
 add_child(span)
 var length := SPAN_NEAR - SPAN_FAR
 var contact := StaticBody3D.new()
 span.add_child(contact)
 contact.position = SPAN_CENTER - Vector3.UP * .073
 span_collision = CollisionShape3D.new()
 span_collision.disabled = true
 var box := BoxShape3D.new()
 box.size = Vector3(1.81, .146, length)
 span_collision.shape = box
 contact.add_child(span_collision)
 world._box(contact.position, Vector3(1.81, .146, length), deck, 0, false, span)
 _boards(world, span, SPAN_CENTER, 1.81, length, 11, grain)
 _side_rails(world, span, SPAN_CENTER, .87, length, 5, framing)
 span.hide()

 missing_span = Node3D.new()
 add_child(missing_span)
 for side in [-1, 1]:
  var stub: MeshInstance3D = world._box(Vector3(side * .55, DECK_HEIGHT - .10, SPAN_NEAR - .13),
   Vector3(.19, .11, .43), framing, 0, false, missing_span)
  stub.rotation.x = -.31
 world._label("Footbridge out", Vector3(0, DECK_HEIGHT + 1.15, SPAN_NEAR - .16), .013, missing_span)
 world._label("Light all three crystals", Vector3(0, DECK_HEIGHT + .82, SPAN_NEAR - .16), .010, missing_span)

 var bench := Vector3(0, DECK_HEIGHT, -18.15)
 world._box(bench + Vector3.UP * .21, Vector3(1.72, .12, .41), deck, 0, false, self)
 world._box(bench + Vector3(.0, .38, -.16), Vector3(1.72, .28, .085), framing, 0, false, self)
 for side in [-1, 1]:
  world._box(bench + Vector3(side * .65, .105, 0), Vector3(.115, .21, .31), framing, 0, false, self)
  var post := Vector3(side * 1.64, DECK_HEIGHT, -17.94)
  world._box(post + Vector3.UP * .60, Vector3(.12, 1.20, .12), framing, 0, false, self)
  world._box(post + Vector3.UP * 1.29, Vector3(.26, .24, .26), lantern, 0, false, self)
  world._box(post + Vector3.UP * 1.44, Vector3(.32, .08, .32), framing, 0, false, self)
 world._label("Lantern Lookout", Vector3(0, DECK_HEIGHT + 1.48, -18.3), .013, self)

func set_restored(restored: bool) -> void:
 if span.visible == restored:
  return
 span.visible = restored
 missing_span.visible = not restored
 span_collision.set_deferred("disabled", not restored)

func _boards(world, parent: Node3D, center: Vector3, width: float, length: float, count: int, mat: Material) -> void:
 var pitch := length / count
 for index in count:
  var z := (index + .5) * pitch - length * .5
  world._box(center + Vector3(0, .003, z), Vector3(width, .02, pitch - .019), mat, 0, false, parent)

func _side_rails(world, parent: Node3D, center: Vector3, x: float, length: float, posts: int, mat: Material) -> void:
 for side in [-1, 1]:
  var side_at: Vector3 = center + Vector3.RIGHT * x * side
  world._box(side_at + Vector3.UP * .43, Vector3(.11, .10, length), mat, 0, false, parent)
  for index in posts:
   var z := lerpf(-length * .5 + .05, length * .5 - .05, float(index) / (posts - 1))
   world._box(side_at + Vector3(0, .24, z), Vector3(.11, .52, .11), mat, 0, false, parent)

func _pier(world, at: Vector3, post: Material, masonry: Material) -> void:
 world._box(at + Vector3.UP * .115, Vector3(.45, .23, .45), masonry, 0, false, self)
 world._box(at + Vector3.UP * .56, Vector3(.24, 1.00, .24), post, 0, false, self)
