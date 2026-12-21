extends Control

const FRAME := Color("#0d201f")
const BORDER := Color("#6d8779")
const PLAYER := Color("#f6f5da")
const TARGET := Color("#ffca75")
const TRAIL_COLOR := Color("#f5de9b")
const PIN_COLOR := Color("#f7d591")

var bounds := Rect2()
var scenery: Texture2D
var point := Vector2.ZERO
var heading := 0.0
var target: Variant
var expanded := false
var landmarks := {}
var shoreline_north := false
var habitat_layer: Texture2D
var trails: Array = []

func set_view(area: Rect2, image: Texture2D, position_on_map: Vector2, angle: float,
  overlay: Texture2D = null) -> void:
 if bounds == area and scenery == image and point.is_equal_approx(position_on_map) and is_equal_approx(heading, angle) \
  and habitat_layer == overlay:
  return
 bounds = area
 scenery = image
 point = position_on_map
 heading = angle
 habitat_layer = overlay
 queue_redraw()

func map_rect() -> Rect2:
 var inner := (size - Vector2.ONE * 8).max(Vector2.ZERO)
 if not bounds.has_area():
  return Rect2(Vector2.ZERO, inner)
 var dimensions := Vector2(bounds.size.y,bounds.size.x) if shoreline_north else bounds.size
 var extent := dimensions * minf(inner.x / dimensions.x, inner.y / dimensions.y)
 return Rect2((size - extent) * .5, extent)

func position_on_map(pixel: Vector2) -> Variant:
 var area := map_rect()
 if bounds.has_area() and area.has_point(pixel):
  var uv := (pixel-area.position)/area.size
  if shoreline_north:
   uv = Vector2(1.0-uv.y,uv.x)
  return bounds.position + uv*bounds.size
 return null

func map_pixel(position_on_map: Vector2) -> Vector2:
 var area := map_rect()
 if not bounds.has_area():
  return area.get_center()
 var uv := (position_on_map-bounds.position)/bounds.size
 if shoreline_north:
  uv = Vector2(uv.y,1.0-uv.x)
 return area.position + uv*area.size

func world_direction(map_direction: Vector2) -> Vector2:
 return Vector2(-map_direction.y,map_direction.x) if shoreline_north else map_direction

func set_target(next: Variant) -> void:
 if target == next:
  return
 target = next
 queue_redraw()

func set_landmarks(labels: Dictionary) -> void:
 landmarks = labels
 queue_redraw()

func set_trails(routes: Array) -> void:
 trails = routes
 queue_redraw()

func landmark_at(pixel: Vector2) -> Variant:
 if not map_rect().has_point(pixel):
  return null
 var nearest: Variant = null
 var distance := 7.0
 for location: Vector2 in landmarks:
  if not bounds.has_point(location):
   continue
  var gap := map_pixel(location).distance_to(pixel)
  if gap < distance:
   nearest = location
   distance = gap
 return nearest

func _draw_trails() -> void:
 var strokes: Array[PackedVector2Array] = []
 for route: Array in trails:
  var pixels := PackedVector2Array()
  for at: Vector2 in route:
   pixels.append(map_pixel(at))
  strokes.append(pixels)
 for pixels in strokes:
  draw_polyline(pixels,FRAME,4.6 if expanded else 2.6,true)
 for pixels in strokes:
  draw_polyline(pixels,TRAIL_COLOR,2.2 if expanded else 1.2,true)

func _draw_landmarks() -> void:
 for location: Vector2 in landmarks:
  if not bounds.has_point(location):
   continue
  var pin := map_pixel(location)
  draw_circle(pin,5,FRAME,true,-1,true)
  draw_circle(pin,3.2,PIN_COLOR,true,-1,true)

func _marker_position(location: Vector2, area: Rect2) -> Vector2:
 var inset := area.grow(-minf(9.0,minf(area.size.x,area.size.y)*.25))
 return map_pixel(location).clamp(inset.position,inset.end)

func _draw() -> void:
 var area := map_rect()
 if not area.has_area():
  return
 draw_rect(area, FRAME)
 var image_area := area
 if shoreline_north:
  var rotated := Vector2(area.size.y,area.size.x)
  draw_set_transform(area.get_center(),-PI*.5)
  image_area = Rect2(-rotated*.5,rotated)
 if scenery != null:
  draw_texture_rect(scenery,image_area,false)
 if habitat_layer != null:
  draw_texture_rect(habitat_layer,image_area,false)
 if shoreline_north:
  draw_set_transform(Vector2.ZERO)
 _draw_trails()
 draw_rect(area, BORDER, false, 1)
 var font := get_theme_default_font()
 if expanded:
  _draw_landmarks()

 if expanded and target is Vector2 and bounds.has_point(target):
  var cursor := map_pixel(target)
  draw_arc(cursor, 10, 0, TAU, 24, FRAME, 4, true)
  draw_arc(cursor, 10, 0, TAU, 24, TARGET, 1.6, true)
  draw_circle(cursor, 2, TARGET, true, -1, true)

 var player := _marker_position(point,area)
 var direction := Vector2(sin(heading), cos(heading))
 if shoreline_north:
  direction = Vector2(direction.y,-direction.x)
 var side := direction.orthogonal()
 var radius := 7.0 if expanded else 5.0
 draw_circle(player, radius + 3.0, FRAME, true, -1, true)
 draw_circle(player, radius, PLAYER, true, -1, true)
 draw_colored_polygon(PackedVector2Array([player + direction * (radius + 2), player - direction * 2 + side * 2.7,
  player - direction * 2 - side * 2.7]), FRAME)

 var north := area.position + Vector2(area.size.x - 16, 14)
 draw_circle(north + Vector2(4.5, -4), 9, FRAME, true, -1, true)
 draw_string(font, north, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PLAYER)
