extends MeshInstance3D

const LIFETIME := .87

static var shared_mesh: TorusMesh
var surface := StandardMaterial3D.new()
var reach := .25
var age := INF


func _ready() -> void:
 if shared_mesh==null:
  shared_mesh = TorusMesh.new()
  shared_mesh.inner_radius = .94
  shared_mesh.outer_radius = 1.0
  shared_mesh.rings = 36
  shared_mesh.ring_segments = 6
 surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 top_level = true
 mesh = shared_mesh
 material_override = surface
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hide()


func strike(point: Vector3) -> void:
 global_position = point+Vector3.UP*.008
 age = 0.0


func advance(delta: float, wet: bool) -> void:
 if not wet:
  age = INF
 var life := age/LIFETIME
 visible = life<1.0
 if visible:
  var spread := reach*lerpf(.32,1.0,life)
  scale = Vector3(spread,.08,spread)
  surface.albedo_color = Color(.66,.82,.79,.48*(1.0-life))
 age += delta
