extends RefCounted
## Antennae and tripod contacts fitted to the atlas source's XY wing plane.
const Forms := preload("res://scripts/woodland_forms.gd")
const FOOT_Z := -.170
const WARM_TIME := 1.22
const WARM_RATE := 13.4
const FOOT_ROWS := [.132,-.015,-.156]

var model: MeshInstance3D
var legs: Array[Node3D] = []
var antennae: Array[Node3D] = []
var grip := 0.
var warmth := 0.
var foot := Vector3.ZERO


func bind(visual: MeshInstance3D) -> void:
 model = visual
 for side in [-1.,1.]:
  for index in FOOT_ROWS.size():
   var y: float = FOOT_ROWS[index]
   var stride := .065*(1.-float(index))
   var socket := Vector3(side*.086,y,.033)
   var knee := Vector3(side*.158,y+stride,-.059)
   var toe := Vector3(side*.245,y+stride*1.7,FOOT_Z)
   var leg := Node3D.new()
   leg.position = socket
   leg.name = "CecropiaLeg"
   model.add_child(leg)
   legs.append(leg)
   var tool := Forms.start()
   Forms.tube(tool,PackedVector3Array([Vector3.ZERO,knee-socket,toe-socket]),
    PackedFloat32Array([.026,.019,.008]),Color("#452921"),6,1.,.06)
   _mesh(leg,tool,"LegSegments")
   if index==1:foot = toe
  var stalk := Node3D.new()
  stalk.name = "FeatheredAntenna"
  stalk.position = Vector3(side*.061,.295,-.091)
  model.add_child(stalk)
  antennae.append(stalk)
  var fan := Forms.start()
  var tip := Vector3(side*.118,.128,-.066)
  Forms.tube(fan,PackedVector3Array([Vector3.ZERO,tip*.50,tip]),
   PackedFloat32Array([.013,.010,.002]),Color("#503a29"),6)
  for branch in 10:
   var along := .12+.079*branch
   var root := tip*along
   var length := .034*sin(PI*(.11+.80*along))
   for direction in [-1.,1.]:
    var thread := Vector3(direction*.68*length,-side*direction*.55*length,-.014)
    Forms.tube(fan,PackedVector3Array([root,root+.55*thread,root+thread]),
     PackedFloat32Array([.004,.003,.0007]),Color("#946a3e"),5)
  _mesh(stalk,fan,"AntennaCombs")


func footing() -> Vector3:
 return model.transform*Vector3(0.,foot.y,foot.z)


func sample(clock: float, lift: float, landing: float, warm: float, walk: Vector2) -> void:
 warmth = warm*(1.-lift)
 grip = maxf(1.-lift,.88*landing)
 var reach := landing*lift
 var stride := walk.y*(1.-lift)
 for index in legs.size():
  var side := -1. if index<3 else 1.
  var beat := walk.x+PI*float(index%2)
  var forward := sin(beat)*stride
  var lift_toe := maxf(0.,cos(beat))*stride
  legs[index].rotation = Vector3(-.98*lift*(1.-landing)+.39*reach+.54*forward,
   side*(.72*lift*(1.-landing)+.54*lift_toe-.27*reach),-.31*forward)
 for index in antennae.size():
  var side := -1. if index==0 else 1.
  var search := .24*sin(clock*2.4+1.20*side)*(1.-lift)
  antennae[index].rotation = Vector3(.27*lift+.11*sin(clock*6.1)*warmth,side*.19*lift,search)


static func _mesh(parent: Node3D, geometry: SurfaceTool, label: StringName) -> void:
 var part := MeshInstance3D.new()
 part.name = label
 part.mesh = Forms.finish(geometry)
 var matte := StandardMaterial3D.new()
 matte.vertex_color_use_as_albedo = true
 matte.vertex_color_is_srgb = true
 matte.roughness = .92
 matte.cull_mode = BaseMaterial3D.CULL_DISABLED
 part.material_override = matte
 parent.add_child(part)
