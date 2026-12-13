extends RefCounted

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const Forms := preload("res://scripts/woodland_forms.gd")
static var spruce_cone: ArrayMesh
const PROFILES := {
 "red-squirrel": {
  "head":Vector4(-.15,-.060,.20,.52),"joint":Vector2(.175,.45),"muzzle":Vector2(-.024,.854),
  "food":Vector3(0,-.236,.858),"lift":.067,"nod":.072,
 },
 "fox-squirrel": {
  "head":Vector4(-.10,.15,.20,.57),"joint":Vector2(.13,.51),"muzzle":Vector2(-.048,.84),
  "food":Vector3(0,-.202,.841),"lift":.13,"nod":.28,
 },
 "north-american-beaver": {
  "head":Vector4(.30,.62,.24,.69),"joint":Vector2(.52,.51),"muzzle":Vector2(.46,.87),
  "food":Vector3(.018,.235,.739),"lift":.034,"nod":.095,
 },
}


static func mount(visual: MeshInstance3D) -> Dictionary:
 var source: String = visual.get_meta(&"source_model")
 var profile: Dictionary = PROFILES[source]
 var coat := visual.material_override as ShaderMaterial
 coat.set_shader_parameter(&"nibble_head",profile.head)
 coat.set_shader_parameter(&"nibble_joint",profile.joint)
 coat.set_shader_parameter(&"nibble_muzzle",profile.muzzle)
 var food := Node3D.new()
 food.name = "HeldAcorn"
 visual.add_child(food)
 food.position = profile.food
 if source=="red-squirrel":
  food.name = "HeldSpruceCone"
  coat.set_shader_parameter(&"cone_feeder",true)
  _cone(food)
 elif source=="north-american-beaver":
  food.name = "HeldTwig"
  _sprig(food)
 else:
  _acorn(food)
 return {"model":visual,"food":food,"cone":source=="red-squirrel","last_roll":0.,
  "profile":profile,"lift_paws":source!="north-american-beaver"}


static func animate(actor: Dictionary, time: float, focus := 1.0) -> int:
 var beat := fposmod(time,8.1)
 var feeding := focus*smoothstep(.48,1.42,beat)*(1.0-smoothstep(5.25,6.30,beat))
 var cone: bool = actor.cone
 var jaw_phase := time*33.0+.38*sin(time*6.2)
 # Pause between runs of bites to roll the cone to a fresh row of scales.
 var roll := 0.
 var bite_weight := 1.
 if cone:
  var row := clampf((beat-1.42)/.77,0.,5.)
  var phase := fposmod(row,1.)
  roll = (floorf(row)+smoothstep(.68,.98,phase))*TAU/5.
  feeding *= 1.-.23*sin(PI*smoothstep(.65,1.,phase))
  bite_weight = 1.-smoothstep(.54,.69,phase)
 var chew := (.52+.48*sin(jaw_phase))*feeding*bite_weight
 var profile: Dictionary = actor.profile
 var model: MeshInstance3D = actor.model
 Models.pose(model,feeding*float(profile.nod)+.029*sin(time*2.8)+.022*chew,chew)
 var coat := model.material_override as ShaderMaterial
 var lift: float = feeding*profile.lift
 coat.set_shader_parameter(&"lift_forepaws",lift if actor.lift_paws else 0.0)
 var food: Node3D = actor.food
 food.position = profile.food+Vector3(0,lift,.006*sin(time*15.0)*feeding)
 food.rotation.x = .10*feeding+.034*chew
 food.rotation.z = .058*sin(time*2.9)*feeding
 if cone:
  food.rotation.y += angle_difference(actor.last_roll,roll)*focus
  actor.last_roll = roll
  coat.set_shader_parameter(&"idle_time",time)
 # Count jaw closures so the nibble sound follows the existing motion.
 return floori((jaw_phase+PI*.5)/TAU)


# Each scale overlaps the row above. Share one small mesh across residents.
static func _cone(food: Node3D) -> void:
 if spruce_cone==null:
  var surface := Forms.start()
  Forms.tube(surface,PackedVector3Array([Vector3.DOWN*.15,Vector3.DOWN*.08,Vector3.UP*.07,Vector3.UP*.13]),
   PackedFloat32Array([.011,.060,.046,.008]),Color("#714128"),10)
  for i in 64:
   var h := i/63.
   var angle := i*2.39996
   var out := Vector3(cos(angle),0,sin(angle))
   var center := Vector3.UP*lerpf(-.128,.092,h)
   var radius := .023+.061*pow(sin(PI*(.10+.89*h)),.70)
   var tone := Color("#8b502e").lerp(Color("#d8a863"),.48+.32*cos(i*3.8))
   Forms.leaflet(surface,center+out*radius*.48,center+out*radius+Vector3.UP*.050,
    out.cross(Vector3.UP),radius*.46,.011,tone)
  spruce_cone = Forms.finish(surface)
  var bark := StandardMaterial3D.new()
  bark.vertex_color_use_as_albedo = true
  bark.vertex_color_is_srgb = true
  bark.cull_mode = BaseMaterial3D.CULL_DISABLED
  bark.roughness = .92
  spruce_cone.surface_set_material(0,bark)
 var cone := MeshInstance3D.new()
 cone.mesh = spruce_cone
 cone.scale.y = .80
 food.add_child(cone)


static func _acorn(food: Node3D) -> void:
 var shape := SphereMesh.new()
 shape.radius = 1.0
 shape.height = 2.0
 shape.radial_segments = 12
 shape.rings = 6
 var nut := _part(food,shape,Color("#8c5327"))
 nut.scale = Vector3(.071,.067,.098)
 var cap := _part(food,shape,Color("#56422e"))
 cap.scale = Vector3(.078,.073,.047)
 cap.position.z = -.051
 _twig(food,Vector3(0,0,-.084),Vector3(.014,.019,-.106),.011,Color("#644930"))


static func _sprig(food: Node3D) -> void:
 var bark := Color("#624630")
 _twig(food,Vector3(-.26,-.29,-.19),Vector3(.094,.25,.147),.032,bark)
 _twig(food,Vector3(-.12,-.081,-.058),Vector3(-.276,.017,.109),.017,bark)
 _twig(food,Vector3(-.036,.09,.022),Vector3(.126,.141,.00),.014,bark)
 _twig(food,Vector3(.088,.237,.139),Vector3(.106,.268,.157),.022,Color("#ac875a"))


static func _twig(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
 var axis := to-from
 var stem := CylinderMesh.new()
 stem.radial_segments = 7
 stem.height = axis.length()
 stem.bottom_radius = radius
 stem.top_radius = radius*.76
 var piece := _part(parent,stem,color)
 piece.position = (from+to)*.5
 piece.basis = Basis(Quaternion(Vector3.UP,axis.normalized()))


static func _part(parent: Node3D, mesh: Mesh, color: Color) -> MeshInstance3D:
 var material := StandardMaterial3D.new()
 material.albedo_color = color
 material.roughness = .90
 var part := MeshInstance3D.new()
 part.mesh = mesh
 part.material_override = material
 parent.add_child(part)
 return part
