extends Node3D
## Shared food positions are local to the woodland. A site keeps its index
## while empty so two players cannot eat the same portion.

const Forms := preload("res://scripts/woodland_forms.gd")
const TURTLE_PONDWEED := &"TurtlePondweed"
const PONDWEED_HEIGHT := .21
const FOOD := {
 &"BankSquirrel":"Acorns", &"Chipmunk":"Sunflower seeds", &"Cone":"Spruce seeds",
 &"Aquatic":"Aquatic larvae", &"Scraps":"Meat scraps", &"Bark":"Bark",
 &"Nectar":"Nectar", &"Grubs":"Grubs", &"Litter":"Leaf litter",
 &"GoldenRetriever": "Dog biscuit",
 &"Opossum": "Berries",
 &"PaintedTurtle": "Duckweed",
 TURTLE_PONDWEED: "Pondweed shoots",
 &"Chickadee": "Seeds",
 &"Duck": "Pondweed",
 &"Goose": "Grass",
 &"EasternCottontail": "Clover",
 &"WhiteTailedDeer": "Leafy shoots",
}
# Horizontal reach of the active muzzle or bill at normal player size.
const REACH := {
 &"WhiteTailedDeer":.379, &"EasternCottontail":.152,
 &"BankSquirrel":.14, &"Chipmunk":.11, &"Cone":.13, &"Aquatic":.26,
 &"Scraps":.31, &"Bark":.18, &"Nectar":.11, &"Grubs":.14, &"Litter":.12,
 &"GoldenRetriever":.30, &"Opossum":.25, &"PaintedTurtle":.22, TURTLE_PONDWEED:.22,
 &"Chickadee":.105, &"Duck":.51, &"Goose":.76,
}
const REGROW := 22.
const NECTAR_CENTER := Vector3(0.,.039,0.)
static var meshes := {}
static var pondweed_stems: ArrayMesh
var sites: Array[MeshInstance3D] = []
var by_species := {}
var timers := PackedFloat32Array()


func populate(terrain: Callable, shoreline: Callable, lily_cover: Callable) -> void:
 name = "WoodlandForage"
 # Keep the fly and scenery RNG streams untouched. Both peers build the
 # same shore patches even if one is currently underwater or far away.
 for i in 12:
  var angle := TAU*(i+.25)/12.
  var edge: Vector2 = shoreline.call(angle)
  var direction := edge.normalized()
  var kind: StringName = [&"Chickadee",&"Goose",&"Opossum"][i%3]
  var bank := edge+direction*(.34+.14*(i%2))
  # The north bank has a solid obstacle in the third berry patch.
  if i==8:bank.x += .79
  _place(kind,terrain.call(bank))
  var floating := &"PaintedTurtle" if i%2==0 else &"Duck"
  # Keep the floating patches outside the lily pads that make a turtle dive.
  var surface := Vector3(edge.x,.0,edge.y)
  var point := Vector3.ZERO
  for fraction: float in [.49,.61,.35,.72,.24]:
   point = surface*fraction+Vector3.UP*.005
   if lily_cover.call(point,Vector3.ZERO,1.35)<=.001:break
  _place(floating,Transform3D(Basis.IDENTITY,point))
 # Dog treats stay by the paths.
 for point: Vector2 in [Vector2(.87,3.29),Vector2(-2.1,3.7),Vector2(4.56,.38),Vector2(-3.3,-2.8)]:
  _place(&"GoldenRetriever",terrain.call(point))

 # Extend the existing forage ring deterministically. Site IDs and regrowth
 # timers are shared by every player, including peers without optional skins.
 var foods := [&"BankSquirrel",&"Chipmunk",&"Cone",&"Grubs",&"Bark",&"Scraps",&"Nectar",&"Litter"]
 for i in 16:
  var edge: Vector2 = shoreline.call(TAU*(i+.5)/16.)
  _place(foods[i%8],terrain.call(edge+edge.normalized()*.68))
  if i%4==0:
   _place(&"Aquatic",Transform3D(Basis.IDENTITY,Vector3(edge.x*.56,-.047,edge.y*.56)))

 # Append the grazers after all older site IDs. Each animal can approach
 # from grass above the waterline. NPC patrols keep their own crop cycles.
 for i in 12:
  var edge: Vector2 = shoreline.call(TAU*(i+.82)/12.)
  var kind: StringName = &"WhiteTailedDeer" if i%2==0 else &"EasternCottontail"
  _place(kind,terrain.call(edge+edge.normalized()*(1.18+.085*(i%3))))
 # Put the edible new growth at the top of rooted shoots, well below the duckweed.
 for i in 4:
  var edge: Vector2 = shoreline.call(TAU*(i+.42)/4.)
  var bottom: Transform3D = terrain.call(edge*.61)
  _place(TURTLE_PONDWEED,Transform3D(Basis.IDENTITY,bottom.origin+Vector3.UP*PONDWEED_HEIGHT))


static func floating(kind: StringName) -> bool:
 return kind in [&"PaintedTurtle",&"Duck",&"Aquatic",TURTLE_PONDWEED]


func _place(kind: StringName, pose: Transform3D) -> void:
 var portion := make_food(kind)
 if kind==TURTLE_PONDWEED:
  var stems := MeshInstance3D.new()
  stems.name = "PondweedStems"
  if not pondweed_stems:
   var surface := Forms.start()
   _pondweed_shoots(surface)
   pondweed_stems = _finish_food(surface)
  stems.mesh = pondweed_stems
  add_child(stems)
  stems.transform = pose
  stems.add_child(portion)
 else:
  add_child(portion)
  portion.transform = pose
 if not by_species.has(kind):by_species[kind] = []
 by_species[kind].append(sites.size())
 sites.append(portion)
 timers.append(0.)


func nearest(kind: StringName, position_world: Vector3, heading: Vector3, size: float,
  clear: Callable, exclude: Array[RID], mouth_reach := 0.) -> int:
 var best := -1
 if not REACH.has(kind):return -1
 var reach := (mouth_reach if mouth_reach>0. else float(REACH[kind]))*size
 var distance := maxf(.09*size,.35*reach)+.035
 if kind==&"WhiteTailedDeer":distance = .072*size+.052
 if kind==&"EasternCottontail":distance = .041*size+.036
 var turtle := kind==&"PaintedTurtle" or kind==TURTLE_PONDWEED
 # Catalog animals can share the berry patches with their own muzzle reach.
 var built_in_berry_reach := kind==&"Opossum" and mouth_reach<=0.
 var min_forward := 0.
 if turtle:
  distance = .072*size+.012
  min_forward = .19*size
 elif built_in_berry_reach:
  distance = .073*size+.012
  min_forward = .205*size
 elif kind==&"GoldenRetriever":
  distance = .067*size+.017
  min_forward = .245*size
 var height_limit := .15*size if turtle else .25*size
 var mouth := position_world+heading*reach
 var eye := position_world+Vector3.UP*(.16*size)
 for i: int in by_species.get(kind,[]):
  if timers[i]>0.:continue
  var point := sites[i].global_position
  var offset := point-position_world
  if offset.dot(heading)<min_forward or absf(offset.y)>height_limit:continue
  var gap := Vector2(point.x-mouth.x,point.z-mouth.z).length()
  if gap<distance and clear.call(eye,point+Vector3.UP*.024,exclude):
   distance = gap
   best = i
 return best


func hint(kind: StringName, origin: Vector3, heading: Vector3, size: float) -> String:
 var closest := INF
 var offset := Vector3.ZERO
 for i: int in by_species.get(kind,[]):
  if timers[i]>0.:continue
  var delta := sites[i].global_position-origin
  if delta.length_squared()<closest:
   closest = delta.length_squared()
   offset = delta
 if closest==INF:return "Regrowing"
 offset.y = 0.
 var forward := heading.dot(offset.normalized())
 var side := "left" if heading.cross(Vector3.UP).dot(offset)<0. else "right"
 var direction := "ahead" if forward>.94 else ("behind" if forward<-.8 else side)
 if forward>.8 and offset.length()<float(REACH[kind])*size:return "Back up"
 return "%.1f m %s"%[sqrt(closest),direction]


func eat(kind: StringName, index: int) -> bool:
 if not index in by_species.get(kind,[]) or timers[index]>0.:return false
 timers[index] = REGROW
 sites[index].hide()
 return true


func advance(delta: float) -> void:
 for i in timers.size():
  if timers[i]<=0.:continue
  timers[i] = maxf(0.,timers[i]-delta)
  if timers[i]<=0.:sites[i].show()


func sync(remaining: PackedFloat32Array) -> void:
 # New sites are appended. Preserve the shared prefix with an older peer.
 for i in mini(sites.size(),remaining.size()):
  timers[i]=remaining[i]
  sites[i].visible = timers[i]<=0.


static func make_food(kind: StringName) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 node.name = FOOD[kind].replace(" ","")
 if not meshes.has(kind):
  var surface := Forms.start()
  match kind:
   &"BankSquirrel",&"Chipmunk",&"Cone":
    for i in 5:
     var center := Vector3.RIGHT.rotated(Vector3.UP,i*2.40)*.023*sqrt(float(i))
     if kind==&"Chipmunk":
      Forms.cluster(surface,center+Vector3.UP*.005,Vector3(.007,.005,.014),i,Color("#554234"))
      Forms.cluster(surface,center+Vector3.UP*.009,Vector3(.002,.002,.012),i,Color("#e2c591"))
     elif kind==&"BankSquirrel":
      Forms.cluster(surface,center+Vector3.UP*.016,Vector3(.013,.016,.013),i,Color("#bb7931"))
      Forms.cluster(surface,center+Vector3.UP*.027,Vector3(.014,.008,.014),i,Color("#684527"))
     else:
      for ring in 5:
       Forms.cluster(surface,center+Vector3(0,.013,ring*.009),Vector3(.014,.015,.008)*(1.-ring*.1),i,Color("#a9713c"))
   &"Grubs",&"Aquatic":
    for i in 4:
     var shift := Vector3(i*.025-.04,.007,.012*sin(i*3.4))
     for j in 6:
      var pos := shift+Vector3(.009*sin(j*.7),.003*sin(j*.5),.008*j)
      Forms.cluster(surface,pos,Vector3.ONE*.006,j,Color("#765135") if j==5 else Color("#d3b46f"),6,3)
   &"Scraps":
    for i in 4:
     var center := Vector3.RIGHT.rotated(Vector3.UP,i*2.40)*.035
     Forms.cluster(surface,center+Vector3.UP*.012,Vector3(.027,.017,.024),i,Color("#903e2e").lightened(.06*i))
   &"Bark":
    for i in 4:
     var p := Vector3(i*.021-.04,.011,sin(i*2.5)*.025)
     Forms.tube(surface,[p,p+Vector3(.013,.003,.105)],[.014,.009],Color("#915835"),8,.74)
   &"Nectar",&"Litter":
    var flower := kind==&"Nectar"
    for i in 8:
     var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8.)
     var center := Vector3.UP*(.035 if flower else .007)
     Forms.leaflet(surface,center,center+axis*.059,axis.cross(Vector3.UP),.021,.011,
      Color("#cc76a9") if flower else Color("#976536").darkened(.08*(i%4)))
    if flower:
     Forms.tube(surface,[Vector3.ZERO,Vector3.UP*.035],[.003,.003],Color("#688738"),6)
     Forms.cluster(surface,NECTAR_CENTER,Vector3(.021,.012,.021),0.,Color("#f1ac35"))
   &"GoldenRetriever":
    var dough := Color("#ca8645")
    Forms.tube(surface,[Vector3(-.040,.014,0),Vector3(.040,.014,0)],[.018,.018],dough,10,.64)
    for side in [-1.,1.]:
     for end in [-1.,1.]:
      Forms.cluster(surface,Vector3(end*.04,.014,side*.014),Vector3(.020,.014,.017),end,dough)
   &"Opossum", &"Chickadee":
    var berries := kind==&"Opossum"
    for i in 11:
     var stem := Vector3.RIGHT.rotated(Vector3.UP,i*2.40)
     var center := stem*sqrt(float(i))*.016
     var size := Vector3(.013,.012,.013) if berries else Vector3(.006,.005,.013)
     var color := Color("#a12148") if berries else Color("#e4b565")
     Forms.cluster(surface,center+Vector3.UP*size.y,size,i,color.lightened(.08*(i%4)))
   TURTLE_PONDWEED:
    Forms.leaflet(surface,Vector3(0,-.031,.024),Vector3.ZERO,Vector3.RIGHT,.011,.006,Color("#9eb550"))
    Forms.leaflet(surface,Vector3(0,-.037,.028),Vector3(-.024,-.008,.013),Vector3.BACK,.010,.005,Color("#8ea74c"))
    Forms.leaflet(surface,Vector3(0,-.039,.030),Vector3(.020,-.017,.011),Vector3.BACK,.008,.005,Color("#79934e"))
   &"Duck", &"PaintedTurtle":
    for i in 24:
     var out := Vector3.RIGHT.rotated(Vector3.UP,i*2.40)
     var center := out*sqrt(float(i))*.023
     if kind==&"PaintedTurtle":
      Forms.cluster(surface,center,Vector3(.014,.003,.011),i,Color("#89b641").darkened(.06*(i%4)),6,3)
     else:
      Forms.leaflet(surface,center-out*.035,center+out*.036,out.cross(Vector3.UP),.012,.007,Color("#538246"))
   _:
    _greens(surface,kind)
  meshes[kind] = _finish_food(surface)
 node.mesh = meshes[kind]
 return node


static func _finish_food(surface: SurfaceTool) -> ArrayMesh:
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.vertex_color_is_srgb = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .91
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,material)
 return mesh


static func _pondweed_shoots(surface: SurfaceTool) -> void:
 for i in 3:
  var axis := Vector3.RIGHT.rotated(Vector3.UP,2.40*i)
  var root := Vector3.DOWN*PONDWEED_HEIGHT+axis*.035*float(i)
  var crown := axis*.028*float(i)+Vector3.DOWN*(.031+.034*i)+Vector3.BACK*.024
  var bend := root.lerp(crown,.55)+axis*.025
  Forms.tube(surface,[root,bend,crown],[.0035,.0027,.0014],Color("#658148"),5)
  for j in 5:
   var height := .28+.16*j
   var start := bend.lerp(crown,(height-.55)/.45) if height>.55 else root.lerp(bend,height/.55)
   var side := axis.cross(Vector3.UP)*(1. if j%2==0 else -1.)
   var tip := start+Vector3.UP*.023+side*(.047-.004*j)
   Forms.leaflet(surface,start,tip,axis,.017-.002*j,.009,Color("#74934c").lightened(.05*j))


static func _greens(surface: SurfaceTool, kind: StringName) -> void:
 var browse := kind==&"WhiteTailedDeer"
 for i in (8 if browse else 20):
  var out := Vector3.RIGHT.rotated(Vector3.UP,i*2.40)
  var lateral := out.cross(Vector3.UP)
  var root := out*sqrt(float(i))*(.022 if browse else .011)-Vector3.UP*.005
  var tone := Color("#729e36").darkened(.07*(i%5))
  var tip := root+Vector3.UP*(.067+.016*sin(i*4.1))+out*.02
  if kind==&"Goose":
   Forms.leaflet(surface,root,tip+out*.025,lateral,.005,.008,tone)
   continue
  if browse:tip = root+Vector3.UP*(.23+.037*sin(3.*i))+out*.055
  var width := .004 if browse else .0016
  Forms.tube(surface,[root,tip],[width,width*.64],Color("#698336"),4)
  if browse:
   for leaf in 6:
    var start := root.lerp(tip,.37+.12*leaf)
    var side := lateral*(1. if leaf%2 else -1.)
    Forms.leaflet(surface,start,start+side*.072+Vector3.UP*.032,out,.025,.009,tone)
  else:
   for leaf in 3:
    var axis := out.rotated(Vector3.UP,leaf*TAU/3.)
    Forms.leaflet(surface,tip,tip+axis*.024+Vector3.UP*.008,axis.cross(Vector3.UP),.013,.004,tone)
