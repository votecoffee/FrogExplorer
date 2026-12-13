extends RefCounted

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const PROFILES := {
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
 food.name = "HeldTwig" if source=="north-american-beaver" else "HeldAcorn"
 visual.add_child(food)
 food.position = profile.food
 if source=="north-american-beaver":
  _sprig(food)
 else:
  _acorn(food)
 return {"model":visual,"food":food,"profile":profile,"lift_paws":source!="north-american-beaver"}


static func animate(actor: Dictionary, time: float, focus := 1.0) -> int:
 var beat := fposmod(time,8.1)
 var feeding := focus*smoothstep(.48,1.42,beat)*(1.0-smoothstep(5.25,6.30,beat))
 var jaw_phase := time*33.0+.38*sin(time*6.2)
 var chew := (.52+.48*sin(jaw_phase))*feeding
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
 # Count jaw closures so the nibble sound follows the existing motion.
 return floori((jaw_phase+PI*.5)/TAU)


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
