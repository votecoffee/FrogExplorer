extends RefCounted
## The pollen stays on the original scan's outer hind tibiae through takeoff.
const ACTION := "Wildlife_Pack_Pollen"
const TIME := 1.18
const PRESSES := [.267,.487,.722,.942]
const KNEE := Vector3(.388,-.318,-.111)
const BASKET := Vector3(.559,-.515,-.298)
const BASE_LOAD := Vector3(.077,.139,.084)
const PORTION := .21

static var grain: SphereMesh
var visual: MeshInstance3D
var coat: ShaderMaterial
var pellets: Array[MeshInstance3D] = []
var loose := Vector2.ZERO
var load := Vector2.ZERO
var showing := Vector2.ZERO
var press := Vector2.ZERO
var age := -1.
var started := false
var flower_age := 0.
var stamped := -1


func bind(model: MeshInstance3D) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 # Keep the joint uniform shared by the original leg skin and the loads.
 coat.set_shader_parameter(&"bee_hind_knee",KNEE)
 if grain==null:
  grain = SphereMesh.new()
  grain.radius = 1.
  grain.height = 2.
  grain.radial_segments = 12
  grain.rings = 8
  var material := StandardMaterial3D.new()
  var dust := Image.create_empty(24,24,false,Image.FORMAT_RGB8)
  var rng := RandomNumberGenerator.new()
  rng.seed = 85119
  for y in dust.get_height():
   for x in dust.get_width():
    dust.set_pixel(x,y,Color("#c78d26").lerp(Color("#efbe57"),rng.randf_range(.04,.96)))
  material.albedo_texture = ImageTexture.create_from_image(dust)
  material.roughness = .94
  grain.material = material
 for side in 2:
  var pellet := MeshInstance3D.new()
  pellet.name = "PollenBasketLeft" if side==0 else "PollenBasketRight"
  pellet.mesh = grain
  pellet.hide()
  visual.add_child(pellet)
  pellets.append(pellet)


func gather() -> void:
 loose = (loose+Vector2.ONE*PORTION).min(Vector2.ONE-load)


func visit(delta: float, on_flower: bool) -> void:
 var previous := flower_age
 flower_age = flower_age+delta if on_flower else 0.
 if previous<.20 and flower_age>=.20:gather()


func advance(delta: float, wants: bool, can_pack: bool, drive: float, landing: float, walk: Vector2) -> void:
 var previous := age
 if not wants:started = false
 if not can_pack or not wants or not visual.is_visible_in_tree():
  age = -1.
 elif age>=0.:
  age += delta
  if age>=TIME:age = -1.
 elif not started and loose.length_squared()>.00001:
  age = 0.
  started = true
 press = Vector2.ZERO
 stamped = -1
 if age>=0.:
  for i in PRESSES.size():
   var at: float = PRESSES[i]
   var side := i%2
   var stroke := smoothstep(at-.118,at-.012,age)*(1.-smoothstep(at+.016,at+.113,age))
   press[side] = maxf(press[side],.94*stroke)
   press[1-side] = maxf(press[1-side],.32*stroke)
   if previous>=0. and previous<at and age>=at:
    var moved := minf(loose[side],PORTION*.5)
    loose[side] -= moved
    load[side] += moved
    if moved>0.:stamped = side
 coat.set_shader_parameter(&"bee_pollen_press",press)
 showing = showing.move_toward(load,delta*4.8)
 for index in pellets.size():
  var pellet := pellets[index]
  var left := index==0
  var side := -1. if left else 1.
  var point := Vector3(BASKET.x*side,BASKET.y,BASKET.z)
  var leg := smoothstep(.28,.43,absf(point.x))*(1.-smoothstep(-.40,-.28,point.y))
  var stride := walk.x+PI*float(not left)
  point.x *= 1.-leg*(.19*drive-.052*landing)
  point.y += leg*(.16*drive-.23*landing+.073*walk.y*maxf(0.,cos(stride)))
  point.z += leg*(.13*landing*.39+.097*walk.y*sin(stride))
  var knee := Vector3(KNEE.x*side,KNEE.y,KNEE.z)
  var pitch := -.13*press[index]
  var curl := -side*press[index]
  var flex := Basis(Vector3.BACK,curl)*Basis(Vector3.RIGHT,pitch)
  pellet.position = knee+flex*(point-knee)
  var size := pow(maxf(.0001,showing[index]),.55)
  pellet.basis = (flex*Basis(Vector3.RIGHT,.71)).scaled_local(BASE_LOAD*size)
  pellet.visible = showing[index]>.012
