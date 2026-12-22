extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Trees = preload("res://scripts/woodland_trees.gd")

static func mesh() -> ArrayMesh:
 var surface := Forms.start()
 var random := RandomNumberGenerator.new()
 random.seed = 23428
 var stem := PackedVector3Array([
  Vector3(.0,-.009,.0),Vector3(.004,.057,-.008),Vector3(.010,.113,-.011),
  Vector3(.014,.167,-.009),Vector3(.019,.214,-.006),Vector3(.023,.252,-.003)
 ])
 Forms.tube(surface,stem,[.0042,.0036,.0029,.0021,.0014,.00057],Color("#624632"),7)
 var tone := Color("#486a32")
 for tier in 5:
  var blend := float(tier)/4.0
  var foot := stem[tier].lerp(stem[tier+1],.89)
  var reach := lerpf(.86,.42,blend)
  var shade := tone.lerp(Color("#78964c"),blend*.48)
  for spray: int in [0,1]:
   var azimuth := tier*2.36+spray*2.64+random.randf_range(-.13,.13)
   var axis := Vector3(cos(azimuth),.17+.34*blend,sin(azimuth))
   Trees.Shoots.append(surface,surface,foot,axis,Trees.CEDAR,shade,random,reach*(1.0-.13*spray))
   if tier<3 and spray==0:
    var fork := axis.rotated(Vector3.UP,-.44)
    Trees.Shoots.append(surface,surface,foot+axis*.038,fork+Vector3.UP*.19,Trees.CEDAR,shade,random,reach*.49)
 Trees.Shoots.append(surface,surface,stem[4].lerp(stem[5],.75),Vector3(.31,.90,.18),
  Trees.CEDAR,tone.lightened(.10),random,.38)
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .89
 surface.set_material(skin)
 return Forms.finish(surface)
