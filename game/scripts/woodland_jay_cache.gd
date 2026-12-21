extends RefCounted

const Forms := preload("res://scripts/woodland_forms.gd")
const TIME := 1.76
const PICK := .242
const PLACE := 1.002
const COVER := 1.412
const PICK_TURN := .27
const CACHE_TURN := -.25
const PICK_POSE := Vector4(.295,0.,PICK_TURN,.995)
const PLACE_POSE := Vector4(.295,0.,CACHE_TURN,.995)
const LEAF_POSE := Vector4(.281,0.,PICK_TURN,.975)

static var leaf_mesh: ArrayMesh
var visual: MeshInstance3D
var nut: Node3D
var leaf: MeshInstance3D
var tap: AudioStreamPlayer3D
var rustle: AudioStreamPlayer3D
var pickup: Vector3
var cache: Vector3
var leaf_start: Vector3
var age := -1.
var carry := 0.
var cover := 0.


static func motion(elapsed: float) -> Vector3:
 var pick := _dip(elapsed,PICK,.165,.254)
 var place := _dip(elapsed,PLACE,.173,.113)
 var rake := smoothstep(1.164,1.316,elapsed)*(1.-smoothstep(1.535,1.688,elapsed))
 var dip := maxf(maxf(pick,place),.975*rake)
 var turn := lerpf(PICK_TURN,CACHE_TURN,smoothstep(.511,.844,elapsed))
 turn = lerpf(turn,PICK_TURN,smoothstep(1.105,1.255,elapsed))
 turn = lerpf(turn,CACHE_TURN,smoothstep(1.322,1.537,elapsed))
 var jaws := .26*_dip(elapsed,PICK-.011,.072,.090)+.27*_dip(elapsed,PLACE,.067,.103)
 var glance := .065*sin((elapsed-.46)*9.5)*smoothstep(.47,.53,elapsed)*(1.-smoothstep(.76,.85,elapsed))
 return Vector3(dip,turn+glance,jaws)


func bind(model: MeshInstance3D, acorn: Node3D, from: Vector3, to: Vector3, litter: Vector3,
  tick_sound: AudioStreamWAV, leaf_sound: AudioStreamWAV) -> void:
 visual = model
 nut = acorn
 pickup = from
 cache = to
 leaf_start = litter
 leaf = MeshInstance3D.new()
 leaf.name = "CacheLeaf"
 leaf.mesh = _litter_leaf()
 visual.add_child(leaf)
 leaf.hide()
 tap = _emitter("AcornContact",tick_sound,-35.,.78)
 rustle = _emitter("CoverWithLeaf",leaf_sound,-38.,1.46)


func sample(elapsed: float, active: bool, bill: Vector3, skull: Vector4) -> void:
 var previous := age
 age = elapsed if active else -1.
 nut.visible = active and age<1.55
 leaf.visible = active
 carry = 0.
 cover = 0.
 if not active:
  if tap.playing:tap.stop()
  if rustle.playing:rustle.stop()
  return
 var grip := Basis(Vector3.UP,-skull.z)*Basis(Vector3.RIGHT,skull.x+skull.w)
 var lift := smoothstep(PICK-.027,PICK+.067,age)
 var release := smoothstep(PLACE-.015,PLACE+.053,age)
 carry = lift*(1.-release)
 var tip := bill+grip*Vector3(0.,-.016,.014)
 cover = smoothstep(1.313,1.551,age)
 var seat := cache-Vector3.UP*(.037*smoothstep(PLACE+.022,PLACE+.188,age)+.045*cover)
 nut.position = pickup.lerp(tip,lift).lerp(seat,release)
 nut.quaternion = Quaternion.IDENTITY.slerp(grip.get_rotation_quaternion(),carry)
 var center := Vector3(cache.x,leaf_start.y,cache.z)
 leaf.position = leaf_start.lerp(center,cover)+Vector3.UP*(.016*sin(PI*cover))
 leaf.rotation = Vector3(.24*sin(PI*cover),lerpf(.53,-.26,cover),.13*sin(PI*cover))
 if previous<0. or age-previous>.11 or not visual.is_visible_in_tree():return
 if previous<PICK and age>=PICK:
  tap.position = pickup
  tap.play()
 if previous<PLACE and age>=PLACE:
  tap.position = cache
  tap.play()
 if previous<COVER and age>=COVER:
  rustle.position = leaf.position
  rustle.play()


func _emitter(label: String, stream: AudioStreamWAV, gain: float, pitch: float) -> AudioStreamPlayer3D:
 var sound := AudioStreamPlayer3D.new()
 sound.name = label
 sound.stream = stream
 sound.volume_db = gain
 sound.pitch_scale = pitch
 sound.max_distance = 2.6
 sound.unit_size = .44
 visual.add_child(sound)
 return sound


static func _litter_leaf() -> ArrayMesh:
 if leaf_mesh:return leaf_mesh
 var surface := Forms.start()
 var stem := Vector3(-.026,0.,-.131)
 var tip := Vector3(.026,.012,.125)
 Forms.leaflet(surface,stem,tip,Vector3.RIGHT,.085,.019,Color("#80512b"))
 Forms.tube(surface,PackedVector3Array([stem,Vector3(0.,.013,-.014),tip]),
  PackedFloat32Array([.0033,.0024,.0007]),Color("#ad8353"),5)
 leaf_mesh = Forms.finish(surface)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.vertex_color_is_srgb = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .94
 leaf_mesh.surface_set_material(0,material)
 return leaf_mesh


static func _dip(t: float, center: float, rise: float, fall: float) -> float:
 return smoothstep(center-rise,center,t)*(1.-smoothstep(center+.020,center+fall,t))
