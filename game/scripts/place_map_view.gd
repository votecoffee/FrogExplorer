extends Control

const Overlay = preload("res://scripts/woodland_map_overlay.gd")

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
var habitat_layer: Texture2D
var local_span := 0.0
var landmark_tags: Dictionary = {}
var habitat_anchors: Dictionary = {}
var map_center := Vector2.ZERO
var atlas: Overlay
var _labeled_atlas: Overlay
var _labeled_area := Rect2()
var _place_titles: Dictionary = {}

func set_view(area: Rect2, image: Texture2D, position_on_map: Vector2, angle: float,
  overlay: Texture2D = null, span := 0.0) -> void:
 if bounds == area and scenery == image and point.is_equal_approx(position_on_map) and is_equal_approx(heading, angle) \
  and habitat_layer == overlay and is_equal_approx(local_span, span):
  return
 bounds = area
 scenery = image
 point = position_on_map
 heading = angle
 habitat_layer = overlay
 local_span = span
 queue_redraw()

func visible_bounds() -> Rect2:
 if local_span <= 0.0 or not bounds.has_area():
  return bounds
 var extent := bounds.size.min(Vector2.ONE * local_span)
 var center := map_center if expanded else point
 return Rect2((center - extent * .5).clamp(bounds.position, bounds.end - extent), extent)

func center_on(at: Vector2) -> void:
 map_center = at
 queue_redraw()

func map_rect() -> Rect2:
 var inner := (size - Vector2.ONE * 8).max(Vector2.ZERO)
 var visible_area := visible_bounds()
 if not visible_area.has_area():
  return Rect2(Vector2.ZERO, inner)
 var extent := visible_area.size * minf(inner.x / visible_area.size.x, inner.y / visible_area.size.y)
 return Rect2((size - extent) * .5, extent)

func position_on_map(pixel: Vector2) -> Variant:
 var area := map_rect()
 var visible_area := visible_bounds()
 if visible_area.has_area() and area.has_point(pixel):
  return visible_area.position + (pixel - area.position) / area.size * visible_area.size
 return null

func map_pixel(position_on_map: Vector2) -> Vector2:
 var area := map_rect()
 var visible_area := visible_bounds()
 return area.position + (position_on_map - visible_area.position) / visible_area.size * area.size if visible_area.has_area() else area.get_center()

func set_target(next: Variant) -> void:
 if target == next:
  return
 target = next
 queue_redraw()

func set_landmarks(labels: Dictionary) -> void:
 landmarks = labels
 landmark_tags.clear()
 _place_titles.clear()
 queue_redraw()

func landmark_at(pixel: Vector2) -> Variant:
 if not map_rect().has_point(pixel):
  return null
 for location: Vector2 in landmark_tags:
  if landmark_tags[location].has_point(pixel):
   return location
 var nearest: Variant = null
 var distance := 7.0
 for location: Vector2 in _place_titles:
  var gap := map_pixel(location).distance_to(pixel)
  if gap < distance:
   nearest = location
   distance = gap
 return nearest

func place_title(location: Vector2) -> String:
 return _place_titles.get(location, "")

func _draw_map_layer(texture: Texture2D, area: Rect2) -> void:
 if texture == null:
  return
 var viewport_area := visible_bounds()
 var ratio := texture.get_size() / bounds.size
 var source := Rect2((viewport_area.position - bounds.position) * ratio, viewport_area.size * ratio)
 draw_texture_rect_region(texture, area, source)

func _draw_landmarks(area: Rect2, font: Font) -> void:
 var shown := visible_bounds()
 if atlas != _labeled_atlas or shown != _labeled_area:
  habitat_anchors = atlas.labels_in(shown) if atlas != null else {}
  _labeled_area = shown
  _labeled_atlas = atlas
 landmark_tags.clear()
 _place_titles.clear()
 var habitat_at := {}
 for site: Vector2 in habitat_anchors:
  var id: StringName = habitat_anchors[site]
  var label := Overlay.title_for(id)
  var location := site
  for landmark: Vector2 in landmarks:
   if shown.has_point(landmark) and landmarks[landmark] == label:
    location = landmark
    break
  _place_titles[location] = label
  habitat_at[location] = id
 for location: Vector2 in landmarks:
  if shown.has_point(location):
   _place_titles[location] = landmarks[location]
 var pins: Dictionary = {}
 for location: Vector2 in _place_titles:
  pins[location] = map_pixel(location)
 var usable := area.grow(-5)
 var occupied: Array[Rect2] = [Rect2(area.end.x - 30, area.position.y, 30, 25)]
 for location: Vector2 in pins:
  var pin: Vector2 = pins[location]
  var label: String = _place_titles[location]
  var is_habitat := habitat_at.has(location)
  var ink := Overlay.color_for(habitat_at[location]) if is_habitat else TARGET
  var font_size := 14 if is_habitat else 13
  var extent := Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 18, 22)
  if extent.x > usable.size.x or extent.y > usable.size.y:
   continue
  var placed := false
  for reach: float in [0.0, 12.0, 26.0, 45.0, 72.0, 102.0]:
   var directions := [Vector2.ZERO] if is_zero_approx(reach) else [
    Vector2(1,-.5), Vector2(-1,-.5), Vector2(1,.5), Vector2(-1,.5), Vector2.DOWN, Vector2.UP]
   for direction: Vector2 in directions:
    if is_zero_approx(reach) and not is_habitat:
     continue
    var center := pin + direction * reach + direction.sign() * extent * .5
    var tag := Rect2((center - extent * .5).clamp(usable.position, usable.end - extent), extent)
    if occupied.any(func(rect: Rect2) -> bool: return rect.intersects(tag.grow(3))):
     continue
    if pins.values().any(func(other: Vector2) -> bool: return other != pin and tag.grow(3).has_point(other)):
     continue
    if not tag.has_point(pin):
     draw_line(pin, pin.clamp(tag.position, tag.end), ink, 1.5, true)
    draw_rect(tag, FRAME)
    draw_rect(tag, ink, false)
    draw_string(font, tag.position + Vector2(9,16), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PLAYER)
    occupied.append(tag)
    landmark_tags[location] = tag
    placed = true
    break
   if placed:
    break
  if not landmark_tags.has(location) or not landmark_tags[location].has_point(pin):
   draw_circle(pin, 5, FRAME, true, -1, true)
   draw_circle(pin, 3, ink, true, -1, true)

func _draw() -> void:
 var area := map_rect()
 if not area.has_area():
  return
 draw_rect(area, FRAME)
 _draw_map_layer(scenery, area)
 _draw_map_layer(habitat_layer, area)
 draw_rect(area, BORDER, false, 1)
 var font := get_theme_default_font()
 if expanded:
  _draw_landmarks(area, font)

 if expanded and target is Vector2 and visible_bounds().has_point(target):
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

 var north := area.position + Vector2(area.size.x - 16, 14)
 draw_circle(north + Vector2(4.5, -4), 9, FRAME, true, -1, true)
 draw_string(font, north, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PLAYER)
