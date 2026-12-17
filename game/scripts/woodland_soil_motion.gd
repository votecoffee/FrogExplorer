extends RefCounted

const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const WORM := "common-earthworm"
const SNAIL := "garden-snail"
const SNAIL_MEAL := 1.20
const CYCLE := 1.24
const RASP := Vector2(.30,.72)
# Tail to head, fitted to the XZ center of the original Downloads mesh.
const CURVE := [
 Vector2(-.782,-.933),Vector2(-.611,-.865),Vector2(-.446,-.850),Vector2(-.25,-.844),
 Vector2(-.04,-.845),Vector2(.18,-.842),Vector2(.386,-.824),Vector2(.556,-.766),
 Vector2(.661,-.661),Vector2(.693,-.563),Vector2(.664,-.487),Vector2(.601,-.445),
 Vector2(.497,-.431),Vector2(.332,-.448),Vector2(.110,-.451),Vector2(-.094,-.432),
 Vector2(-.252,-.353),Vector2(-.328,-.217),Vector2(-.338,-.079),Vector2(-.299,.067),
 Vector2(-.199,.182),Vector2(-.061,.261),Vector2(.111,.304),Vector2(.309,.305),
 Vector2(.456,.312),Vector2(.580,.356),Vector2(.669,.451),Vector2(.694,.558),
 Vector2(.666,.665),Vector2(.602,.757),Vector2(.482,.826),Vector2(.350,.879),
 Vector2(.204,.940),
]
const BODY_LENGTH := 1.895

var coat: ShaderMaterial
var visual: MeshInstance3D
var voice: Sounds
var source: String
var resident := false
var clock := 0.
var phase := 0.
var effort := 0.
var retract := 0.
var feelers := Vector2.ZERO
var graze := 0.
var feeding_age := 0.
var prior_meal := -1.
var contact := -1
var tone_point := Vector3.ZERO
var floor_y := 0.
var state := Vector4.ZERO


func bind(model: MeshInstance3D, kind: String, emitter: Sounds = null) -> void:
 visual = model
 coat = visual.material_override as ShaderMaterial
 floor_y = visual.mesh.get_aabb().position.y
 source = kind
 resident = is_instance_valid(emitter)
 voice = emitter
 if not resident:
  voice = Sounds.new()
  voice.name = "SoilContact"
  voice.configure(source,hash(source))
  voice.full_volume = -34. if source==WORM else -32.
  voice.unit_size = .24
  voice.max_distance = 2.6
  model.add_child(voice)


func worm_pace() -> float:
 return 1.-.70*cos(TAU*phase)


func sample(delta: float, distance: float, supported: bool, withdrawal: float, food: float,
  cue: float, meal_age := -1., resting := false) -> void:
 clock += delta
 var speed := distance/(maxf(.001,delta)*visual.basis.x.length()*BODY_LENGTH)
 var moving := supported and speed>.043
 effort = move_toward(effort,smoothstep(.035,.22,speed) if moving else 0.,delta*6.5)
 retract = move_toward(retract,withdrawal,delta*(6.5 if withdrawal>retract else 1.8))
 var previous := phase
 var advance := delta*(CYCLE if resident else clampf(speed*2.6,.45,2.7)) if moving else 0.
 phase = fposmod(phase+advance,1.)
 contact = -1
 var audible := supported and visual.is_visible_in_tree()
 if source==WORM:
  _worm(delta,moving,previous,advance,food,cue,audible)
 else:
  _snail(delta,food,cue,meal_age,resting,audible)


func _worm(delta: float, moving: bool, previous: float, advance: float, food: float, cue: float, audible: bool) -> void:
 if moving:
  var front := fposmod(.18-previous,1.)
  var rear := fposmod(.68-previous,1.)
  if front>0. and front<=advance:contact = 0
  if rear>0. and rear<=advance:contact = 1
 var probe := food*(.67+.33*sin(TAU*2.8*clock))
 state = Vector4(phase*TAU,effort,retract,maxf(probe,.44*cue))
 graze = probe
 coat.set_shader_parameter(&"worm_fitted",state)
 var point := .59 if contact==0 else -.47
 var u := point/BODY_LENGTH+.5
 var shift := .087*effort*sin(state.x+TAU*1.31*u)
 var side := .069*sin(5.6*u+state.x)*effort+.15*sin(4.2*u)*retract
 tone_point = Vector3(side,floor_y,point*(1.-.31*retract)+shift)
 if contact>=0:voice.global_position = visual.to_global(tone_point)
 voice.advance_event(delta,audible and moving,contact>=0,.74)


func _snail(delta: float, food: float, cue: float, meal_age: float, resting: bool, audible: bool) -> void:
 var shown := audible and retract<.10
 var allowed := shown and (resting if resident else meal_age>=0. and effort<.22)
 var prior := feeding_age if resident else prior_meal
 feeding_age = fposmod(feeding_age+delta,1.24) if resting and allowed else 0.
 var age := feeding_age if resident else meal_age
 var rasp := maxf(_stroke(age,RASP.x),_stroke(age,RASP.y)) if allowed else 0.
 var started := allowed and prior>=0. and age-prior<.13 and (
  (prior<RASP.x and age>=RASP.x) or (prior<RASP.y and age>=RASP.y))
 prior_meal = meal_age if allowed else -1.
 var meal := .92*rasp+.08*food if allowed else 0.
 graze = maxf(meal,cue)*(1.-retract) if shown else 0.
 feelers = Vector2(smoothstep(.025,.59,retract),smoothstep(.115,.65,retract))
 var scan := sin(clock*2.35)*.125*(1.-retract)
 var withdraw := smoothstep(.37,.986,retract)
 state = Vector4(phase*TAU,effort*(1.-retract),scan,withdraw)
 coat.set_shader_parameter(&"snail_fitted",state)
 coat.set_shader_parameter(&"snail_feelers",feelers)
 coat.set_shader_parameter(&"snail_graze",graze)
 coat.set_shader_parameter(&"snail_retract",retract)
 var bill := (Vector2(-.168,.910)-Vector2(-.377,.32)).rotated(.70*graze)+Vector2(-.377,.32)
 tone_point = Vector3(0.,bill.x-.026*graze,bill.y)
 if started:
  contact = 0
  voice.global_position = visual.to_global(tone_point)
 voice.advance_event(delta,allowed,started,.91)


static func _stroke(age: float, peak: float) -> float:
 return smoothstep(peak-.21,peak,age)*(1.-smoothstep(peak+.055,peak+.232,age))


## Straighten the original baked S along its centerline, retaining the photographed rings and clitellum.
static func fit_worm(mesh: Mesh) -> Mesh:
 var arrays := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var lengths := PackedFloat32Array([0.])
 for i in range(1,CURVE.size()):
  lengths.append(lengths[i-1]+CURVE[i-1].distance_to(CURVE[i]))
 var scale := BODY_LENGTH/lengths[-1]
 const GIRTH := .62
 for i in vertices.size():
  var position := vertices[i]
  var point := Vector2(position.x,position.z)
  var closest := INF
  var frame := Vector2.DOWN
  var center := Vector2.ZERO
  var arc := 0.
  for j in CURVE.size()-1:
   var a: Vector2 = CURVE[j]
   var b: Vector2 = CURVE[j+1]
   var segment := b-a
   var along := clampf((point-a).dot(segment)/segment.length_squared(),0.,1.)
   var on_curve := a.lerp(b,along)
   var distance := on_curve.distance_squared_to(point)
   if distance>=closest:continue
   closest = distance
   center = on_curve
   arc = lerpf(lengths[j],lengths[j+1],along)
   var before: Vector2 = CURVE[maxi(0,j-1)]
   var after: Vector2 = CURVE[mini(j+2,CURVE.size()-1)]
   frame = (b-before).normalized().lerp((after-a).normalized(),along).normalized()
  var right := Vector2(frame.y,-frame.x)
  var radial := point-center
  var z := (arc+radial.dot(frame))*scale-BODY_LENGTH*.5
  vertices[i] = Vector3(GIRTH*radial.dot(right),GIRTH*position.y,z)
  var normal := normals[i]
  var plane := Vector2(normal.x,normal.z)
  normals[i] = Vector3(plane.dot(right)/GIRTH,normal.y/GIRTH,plane.dot(frame)/scale).normalized()
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 var straight := ArrayMesh.new()
 straight.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var tools := SurfaceTool.new()
 tools.create_from(straight,0)
 tools.generate_tangents()
 tools.set_material(mesh.surface_get_material(0))
 return tools.commit()
