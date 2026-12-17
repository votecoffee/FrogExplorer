extends Control

const MODES := ["timed", "always", "off"]
const MODE_NAMES := ["Timed · 5 seconds", "Always show nearby", "Off"]
const DURATION := 5.0
const EXIT_MARGIN := .40
const SCAN_INTERVAL := .12
const FONT_SIZE := 18
const INK := Color("#fff7e2")
const OUTLINE := Color("#121c16")

var mode := "timed"
var sightings := {}
var ordered: Array = []
var captions: Array[Dictionary] = []
var age := 0.0
var next_scan := 0.0
var reveal_until := 0.0

func _init() -> void:
 name = "SpeciesLabels"
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 clip_contents = true

func set_mode(value: String) -> void:
 var next := value if value in MODES else "timed"
 if mode == next:
  return
 mode = next
 clear()

func reveal() -> void:
 reveal_until = age + DURATION
 next_scan = age
 for sighting: Dictionary in sightings.values():
  sighting.expires = reveal_until

func clear() -> void:
 sightings.clear()
 ordered.clear()
 age = 0.0
 next_scan = 0.0
 reveal_until = 0.0
 _clear_captions()

func _clear_captions() -> void:
 if not captions.is_empty():
  captions.clear()
  queue_redraw()

func update(delta: float, pilot: FrogPilot, camera: Camera3D, can_observe: bool) -> void:
 var world := pilot.woodland
 if world.field_guide == null:
  clear()
  return
 if not can_observe:
  _clear_captions()
  return
 age += delta
 if mode == "off" and age >= reveal_until:
  sightings.clear()
  ordered.clear()
  _clear_captions()
  return
 if age >= next_scan:
  next_scan = age + SCAN_INTERVAL
  _scan(pilot)
 _project(world, camera)

func _scan(pilot: FrogPilot) -> void:
 var world := pilot.woodland
 var point := world.to_local(pilot.global_position)
 point.y += minf(.20, .11*pilot.metrics.factor)
 var radius := clampf(.96 + .56*sqrt(pilot.metrics.factor), 1.07, 2.20)
 var nearby := {}
 for row in world.field_guide.nearby_subjects(point, world.global_position, radius+EXIT_MARGIN):
  var previous: Dictionary = sightings.get(row.id, {})
  if previous.is_empty() and row.gap >= radius*radius:
   continue
  row.inside = row.gap < radius*radius
  row.expires = reveal_until if reveal_until > age else previous.get("expires", INF)
  nearby[row.id] = row
 sightings = nearby
 ordered = sightings.values()
 ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
  return a.gap < b.gap if a.gap != b.gap else a.id < b.id)

func _project(world: Node3D, camera: Camera3D) -> void:
 var needs_redraw := not captions.is_empty()
 captions.clear()
 var font := ThemeDB.fallback_font
 var viewport_size := camera.get_viewport().get_visible_rect().size
 if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
  return
 for row: Dictionary in ordered:
  if not row.inside or (mode != "always" and age >= row.expires):
   continue
  var anchor := subject_base(row.subject, world)
  if not anchor.is_finite():
   continue
  anchor.y += minf(1.25, subject_height(row.subject))
  if camera.is_position_behind(anchor):
   continue
  var at := camera.unproject_position(anchor)*size/viewport_size
  if not Rect2(Vector2.ZERO, size).has_point(at):
   continue
  if is_inf(row.expires):
   row.expires = age + DURATION
  var caption: String = row.subject.name
  var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
  var baseline := at - Vector2(width*.5, 5)
  var box := Rect2(baseline - Vector2(3, FONT_SIZE), Vector2(width+6, FONT_SIZE+7))
  if captions.any(func(other: Dictionary) -> bool: return box.intersects(other.box)):
   continue
  captions.append({"text":caption, "at":baseline, "box":box})
 if needs_redraw or not captions.is_empty():
  queue_redraw()

func _draw() -> void:
 var font := ThemeDB.fallback_font
 for caption in captions:
  draw_string_outline(font, caption.at, caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 5, OUTLINE)
  draw_string(font, caption.at, caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)

static func subject_base(subject: Dictionary, world: Node3D) -> Vector3:
 if not subject.has("node"):
  return world.to_global(subject.base)
 var animal: Variant = subject.node
 return animal.global_position if is_instance_valid(animal) and animal.is_visible_in_tree() else Vector3.INF

static func subject_height(subject: Dictionary) -> float:
 return maxf(.035, float(subject.get("height", 1.85*float(subject.get("center", 0.0)))))

static func species_at(pilot: FrogPilot, camera: Camera3D, cursor: Vector2) -> String:
 var world := pilot.woodland
 if world.field_guide == null:
  return ""
 var camera_at := camera.project_ray_origin(cursor)
 var direction := camera.project_ray_normal(cursor)
 var reach := clampf(10.0 + camera_at.distance_to(pilot.global_position)*1.5, 16.0, 52.0)
 var ray := PhysicsRayQueryParameters3D.create(camera_at, camera_at+direction*reach, 1, [pilot.get_rid()])
 var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
 var obstacle := INF if hit.is_empty() else direction.dot(Vector3(hit.position)-camera_at)
 var eye_right := camera.global_basis.x.normalized()
 var best := ""
 var best_score := INF
 for row in world.field_guide.nearby_subjects(world.to_local(camera_at), world.global_position, reach):
  var subject: Dictionary = row.subject
  var base := subject_base(subject, world)
  var height := subject_height(subject)
  var top := base + Vector3.UP*height
  if not base.is_finite() or camera.is_position_behind(base) or camera.is_position_behind(top):
   continue
  var bottom_screen := camera.unproject_position(base)
  var top_screen := camera.unproject_position(top)
  var straight := top_screen-bottom_screen
  var fraction := 0.5
  if straight.length_squared()>0.001:
   fraction = clampf((cursor-bottom_screen).dot(straight)/straight.length_squared(), 0.0, 1.0)
  var axis_point := base.lerp(top, fraction)
  var width := float(subject.get("width", maxf(.025, height*.57)))
  var depth := direction.dot(axis_point-camera_at)
  if depth <= camera.near or depth > minf(reach, obstacle+width+.09):
   continue
  var center := camera.unproject_position(axis_point)
  var radius := camera.unproject_position(axis_point+eye_right*width).distance_to(center)
  var miss := maxf(0.0, cursor.distance_to(center)-radius)
  var score := miss + .01*depth
  if miss <= 8.0 and score < best_score:
   best_score = score
   best = subject.name
 return best
