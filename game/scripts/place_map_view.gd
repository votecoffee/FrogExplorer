extends Control

const Overlay = preload("res://scripts/woodland_map_overlay.gd")

const FRAME := Color("#0d201f")
const BORDER := Color("#6d8779")
const PLAYER := Color("#f6f5da")
const TARGET := Color("#ffca75")
const TRAIL_COLOR := Color("#f5de9b")
const LABEL_DIRECTIONS := [Vector2(1,-1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1),
 Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]

var bounds := Rect2()
var scenery: Texture2D
var point := Vector2.ZERO
var heading := 0.0
var target: Variant
var expanded := false
var landmarks := {}
var habitat_layer: Texture2D
var trails: Array = []
var landmark_tags: Dictionary = {}
var atlas: Overlay
var _place_titles: Dictionary = {}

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
 landmark_tags.clear()
 _place_titles.clear()
 queue_redraw()

func set_trails(routes: Array) -> void:
 trails = routes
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

func _draw_landmarks(area: Rect2, font: Font) -> void:
 landmark_tags.clear()
 _place_titles.clear()
 var habitat_at := {}
 if atlas != null:
  for site: Vector2 in atlas.anchors:
   var id: StringName = atlas.anchors[site]
   var label := Overlay.title_for(id)
   var location := site
   for landmark: Vector2 in landmarks:
    if landmarks[landmark] == label:
     location = landmark
     break
   _place_titles[location] = label
   habitat_at[location] = id
 for location: Vector2 in landmarks:
  if bounds.has_point(location):
   _place_titles[location] = landmarks[location]
 var pins := {}
 for location: Vector2 in _place_titles:
  pins[location] = map_pixel(location)
 # Keep outlying labels close to their pins before spreading the congested center.
 var sites := pins.keys()
 var center := area.get_center()
 sites.sort_custom(func(a: Vector2, b: Vector2) -> bool:
  return center.distance_squared_to(pins[a]) > center.distance_squared_to(pins[b]))
 var pin_positions := pins.values()
 var usable := area.grow(-5)
 var occupied: Array[Rect2] = [Rect2(area.end.x - 30,area.position.y,30,25),
  Rect2(_marker_position(point,area)-Vector2.ONE*9,Vector2.ONE*18)]
 var font_size := clampi(roundi(usable.size.x/37.0),10,14)
 for location: Vector2 in sites:
  var pin: Vector2 = pins[location]
  var label: String = _place_titles[location]
  var extent := Vector2(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+14,font_size+8)
  if extent.x > usable.size.x or extent.y > usable.size.y:
   continue
  var tag := _label_rect(pin,extent,usable,occupied,pin_positions)
  if tag.has_area():
   occupied.append(tag)
   landmark_tags[location] = tag
 for location: Vector2 in pins:
  var pin: Vector2 = pins[location]
  var ink := Overlay.color_for(habitat_at[location]) if habitat_at.has(location) else TARGET
  var tag: Rect2 = landmark_tags.get(location,Rect2())
  if tag.has_area():
   draw_line(pin,pin.clamp(tag.position,tag.end),ink,1.25,true)
  draw_circle(pin,4,FRAME,true,-1,true)
  draw_circle(pin,2.4,ink,true,-1,true)
 for location: Vector2 in landmark_tags:
  var tag: Rect2 = landmark_tags[location]
  var ink := Overlay.color_for(habitat_at[location]) if habitat_at.has(location) else TARGET
  draw_rect(tag,FRAME)
  draw_rect(tag,ink,false)
  draw_string(font,tag.position+Vector2(7,tag.size.y*.5+font.get_ascent(font_size)*.44),
   _place_titles[location],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,PLAYER)

func _label_rect(pin: Vector2, extent: Vector2, usable: Rect2, occupied: Array[Rect2], pins: Array) -> Rect2:
 for reach: float in [5.0,16.0,30.0,47.0,68.0,93.0,124.0]:
  for direction: Vector2 in LABEL_DIRECTIONS:
   var center := pin+direction.normalized()*reach+direction*extent*.5
   var tag := Rect2((center-extent*.5).clamp(usable.position,usable.end-extent),extent)
   if _tag_fits(tag,pin,occupied,pins):
    return tag
 # Dense clusters can use any free slot while retaining a leader to the habitat.
 var nearest := INF
 var best := Rect2()
 for y in range(ceili(usable.position.y),floori(usable.end.y-extent.y)+1,6):
  for x in range(ceili(usable.position.x),floori(usable.end.x-extent.x)+1,8):
   var candidate := Rect2(Vector2(x,y),extent)
   var distance := pin.distance_squared_to(candidate.get_center())
   if distance < nearest and _tag_fits(candidate,pin,occupied,pins):
    nearest = distance
    best = candidate
 return best

func _tag_fits(tag: Rect2, pin: Vector2, occupied: Array[Rect2], pins: Array) -> bool:
 var padded := tag.grow(2)
 for other in occupied:
  if padded.intersects(other):
   return false
 for other: Vector2 in pins:
  if other != pin and padded.has_point(other):
   return false
 return true

func _marker_position(location: Vector2, area: Rect2) -> Vector2:
 var inset := area.grow(-minf(9.0,minf(area.size.x,area.size.y)*.25))
 return map_pixel(location).clamp(inset.position,inset.end)

func _draw() -> void:
 var area := map_rect()
 if not area.has_area():
  return
 draw_rect(area, FRAME)
 if scenery != null:
  draw_texture_rect(scenery,area,false)
 if habitat_layer != null:
  draw_texture_rect(habitat_layer,area,false)
 _draw_trails()
 draw_rect(area, BORDER, false, 1)
 var font := get_theme_default_font()
 if expanded:
  _draw_landmarks(area, font)

 if expanded and target is Vector2 and bounds.has_point(target):
  var cursor := map_pixel(target)
  draw_arc(cursor, 10, 0, TAU, 24, FRAME, 4, true)
  draw_arc(cursor, 10, 0, TAU, 24, TARGET, 1.6, true)
  draw_circle(cursor, 2, TARGET, true, -1, true)

 var player := _marker_position(point,area)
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
