extends Control

const FRAME := Color("#0d201f")
const BORDER := Color("#6d8779")
const PLAYER := Color("#f6f5da")
const TARGET := Color("#ffca75")

var bounds := Rect2()
var scenery: Texture2D
var point := Vector2.ZERO
var heading := 0.0
var target: Variant
var expanded := false
var landmarks := {}

func set_view(area: Rect2, image: Texture2D, position_on_map: Vector2, angle: float) -> void:
 if bounds == area and scenery == image and point.is_equal_approx(position_on_map) and is_equal_approx(heading, angle):
  return
 bounds = area
 scenery = image
 point = position_on_map
 heading = angle
 queue_redraw()

func map_rect() -> Rect2:
 var inner := (size - Vector2.ONE * 8).max(Vector2.ZERO)
 if not bounds.has_area():
  return Rect2(Vector2.ZERO, inner)
 var extent := bounds.size * minf(inner.x / bounds.size.x, inner.y / bounds.size.y)
 return Rect2((size - extent) * .5, extent)

func position_on_map(pixel: Vector2) -> Variant:
 var area := map_rect()
 if bounds.has_area() and area.has_point(pixel):
  return bounds.position + (pixel - area.position) / area.size * bounds.size
 return null

func map_pixel(position_on_map: Vector2) -> Vector2:
 var area := map_rect()
 return area.position + (position_on_map - bounds.position) / bounds.size * area.size if bounds.has_area() else area.get_center()

func set_target(next: Variant) -> void:
 if target == next:
  return
 target = next
 queue_redraw()

func set_landmarks(labels: Dictionary) -> void:
 landmarks = labels
 queue_redraw()

func _draw() -> void:
 var area := map_rect()
 if not area.has_area():
  return
 draw_rect(area, FRAME)
 if scenery != null:
  draw_texture_rect(scenery, area, false)
 draw_rect(area, BORDER, false, 1)

 if expanded and target is Vector2 and bounds.has_point(target):
  var cursor := map_pixel(target)
  draw_arc(cursor, 10, 0, TAU, 24, FRAME, 4, true)
  draw_arc(cursor, 10, 0, TAU, 24, TARGET, 1.6, true)
  draw_circle(cursor, 2, TARGET, true, -1, true)

 var inset := area.grow(-minf(9.0, minf(area.size.x, area.size.y) * .25))
 var player := map_pixel(point).clamp(inset.position, inset.end)
 var direction := Vector2(sin(heading), cos(heading))
 var side := direction.orthogonal()
 var radius := 7.0 if expanded else 5.0
 draw_circle(player, radius + 3.0, FRAME, true, -1, true)
 draw_circle(player, radius, PLAYER, true, -1, true)
 draw_colored_polygon(PackedVector2Array([player + direction * (radius + 2), player - direction * 2 + side * 2.7,
  player - direction * 2 - side * 2.7]), FRAME)

 var font := get_theme_default_font()
 if expanded:
  for location: Vector2 in landmarks:
   var point_on_map := map_pixel(location)
   var label: String = landmarks[location]
   var span := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
   var tag := Rect2(point_on_map+Vector2(-span-23,10),Vector2(span+12,20))
   draw_line(point_on_map,tag.position+Vector2(tag.size.x,5),PLAYER,1.5,true)
   draw_rect(tag,FRAME)
   draw_rect(tag,BORDER,false)
   draw_string(font,tag.position+Vector2(6,14),label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,PLAYER)
 var north := area.position + Vector2(area.size.x - 16, 14)
 draw_circle(north + Vector2(4.5, -4), 9, FRAME, true, -1, true)
 draw_string(font, north, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PLAYER)
