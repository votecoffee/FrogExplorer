extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const FERN := &"ChristmasFern"
const BLUEBERRY := &"LowbushBlueberry"
const CABBAGE := &"SkunkCabbage"
const SEDGE := &"TussockSedge"
const CATTAIL := &"BroadleafCattail"
const IRIS := &"NorthernBlueFlag"
const DRY_SEDGE := &"PennsylvaniaSedge"
const SPECIES := [FERN,BLUEBERRY,CABBAGE,SEDGE,CATTAIL,IRIS,DRY_SEDGE]
const SOIL_TONE := Color(.165,.115,.073)

static func material() -> ShaderMaterial:
 var leaves := ShaderMaterial.new()
 leaves.shader = preload("res://shaders/woodland_foliage.gdshader")
 return leaves

static func canopy_material(pattern: Texture2D) -> ShaderMaterial:
 var leaves := material()
 leaves.set_shader_parameter("canopy",true)
 leaves.set_shader_parameter("wind_strength",.19)
 leaves.set_shader_parameter("crown_leaves",pattern)
 return leaves

static func distant_material() -> StandardMaterial3D:
 var leaves := StandardMaterial3D.new()
 leaves.vertex_color_use_as_albedo = true
 leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
 leaves.roughness = .91
 return leaves

static func crown_texture() -> ImageTexture:
 # A repeating grayscale pattern of overlapping leaves. The canopy meshes supply tint.
 const SIZE := 192
 var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 image.fill(Color(0,0,0,0))
 var rng := RandomNumberGenerator.new()
 rng.seed = 29721
 for index in 424:
  var center := Vector2i(rng.randi_range(0,SIZE-1),rng.randi_range(0,SIZE-1))
  var length := rng.randf_range(5.2,10.3)
  var width := length*rng.randf_range(.39,.65)
  var direction := Vector2.from_angle(rng.randf_range(0,TAU))
  var across := direction.orthogonal()
  var tone := rng.randf_range(.53,.99)
  var extent := ceili(length)+1
  for y in range(-extent,extent+1):
   for x in range(-extent,extent+1):
    var pixel := Vector2(x,y)+Vector2(.5,.5)
    var along := pixel.dot(direction)/length
    var across_leaf := pixel.dot(across)/width
    var edge := absf(across_leaf)+along*along
    if edge>=1.0:
     continue
    var margin := 1.0-smoothstep(.80,1.0,edge)
    var vein := (1.0-smoothstep(.015,.13,absf(across_leaf)))*.13
    var shade := clampf(tone*(.89+.14*across_leaf)+vein,0.0,1.0)
    var at := Vector2i(posmod(center.x+x,SIZE),posmod(center.y+y,SIZE))
    var previous := image.get_pixelv(at)
    image.set_pixelv(at,previous.blend(Color(shade,shade,shade,margin)))
 image.generate_mipmaps()
 return ImageTexture.create_from_image(image)

static func mesh_for(species: StringName, leaves: Material) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 202067+SPECIES.find(species)*137
 match species:
  FERN: _fern(surface,rng)
  BLUEBERRY: _blueberry(surface,rng)
  CABBAGE: _cabbage(surface,rng)
  SEDGE: _sedge(surface,rng)
  CATTAIL: _cattail(surface,rng)
  IRIS: _iris(surface,rng)
  DRY_SEDGE: _dry_sedge(surface,rng)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,leaves)
 return mesh

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _ribbon(surface: SurfaceTool, path: PackedVector3Array, width: float,
                    across: Vector3, tone: Color, ribbed: bool = false) -> void:
 var left := PackedVector3Array()
 var right := PackedVector3Array()
 var ends := path.size()-1
 for row in path.size():
  var t := float(row)/ends
  var spread := width*(.05+.95*pow(sin(PI*t),.64))*(1.16-.41*t)
  var pleat := sin(row*2.8)*width*.12 if ribbed else 0.0
  var center := path[row]-Vector3.UP*(spread*.15+pleat)
  left.append(center-across*spread)
  right.append(center+across*spread)
 for row in ends:
  var tint := tone.lightened(.12+(.03*sin(row*2.8) if ribbed else 0.0))
  Forms.triangle(surface,left[row],left[row+1],path[row],tone)
  Forms.triangle(surface,left[row+1],path[row+1],path[row],tone)
  Forms.triangle(surface,path[row],path[row+1],right[row],tint)
  Forms.triangle(surface,path[row+1],right[row+1],right[row],tint)

static func _fern(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.roots(surface,Vector3.ZERO,.048,4,17,Callable(),SOIL_TONE)
 for stem in 8:
  var direction := _radial(stem*2.4+rng.randf_range(-.12,.12))
  var across := Vector3(-direction.z,0,direction.x)
  var length := rng.randf_range(.40,.75)
  var rise := rng.randf_range(.22,.48)
  var axis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for row in 13:
   var t := row/12.0
   axis.append(direction*pow(t,1.19)*length+Vector3.UP*(sin(t*2.10)*rise+.015))
   radii.append(lerpf(.009,.0014,t))
  Forms.tube(surface,axis,radii,Color(.32,.35,.13),4)
  for row in range(2,12):
   var size := (.064+.021*sin(row*.47))*lerpf(1.0,.33,smoothstep(5,12,row))
   for side in [-1,1]:
    var base: Vector3 = axis[row]+direction*side*.007
    var tip: Vector3 = base+across*side*size+direction*size*.45-Vector3.UP*size*.16
    var tone := Color(.122,.306,.080).lerp(Color(.19,.39,.10),rng.randf())
    Forms.leaflet(surface,base,tip,direction,size*.235,.008,tone)
    if row<9:
     var auricle: Vector3 = base+across*side*size*.29-direction*size*.28
     Forms.leaflet(surface,base,auricle,across,.010,.003,tone)

static func _blueberry(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.roots(surface,Vector3.ZERO,.07,5,19,Callable(),SOIL_TONE)
 for stem in 7:
  var outward := _radial(stem*2.4)
  var side := Vector3(-outward.z,0,outward.x)
  var top := outward*rng.randf_range(.13,.34)+Vector3.UP*rng.randf_range(.34,.68)
  var bend := top*.56+outward*.075
  Forms.tube(surface,[Vector3.DOWN*.035,bend,top],[.015,.009,.0026],Color(.28,.20,.13),5)
  for row in 8:
   var zig := float(row%2*2-1)
   var base := bend.lerp(top,float(row)/8.0)
   var direction := (side*zig+outward*.42+Vector3.UP*.36).normalized()
   Forms.leaflet(surface,base,base+direction*rng.randf_range(.060,.105),outward,.026,.005,Color(.26,.37,.13))
  for fruit in 4:
   var point := top*.91+side*float(fruit%2*2-1)*(.016+fruit*.009)-Vector3.UP*fruit*.023
   Forms.cluster(surface,point,Vector3(.016,.014,.016),float(fruit),Color(.20,.27,.43),6,3)

static func _cabbage(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.roots(surface,Vector3.DOWN*.012,.08,4,23,Callable(),SOIL_TONE)
 for stem in 6:
  var direction := _radial(stem*2.4)
  var across := Vector3(-direction.z,0,direction.x)
  var height := rng.randf_range(.25,.43)
  var reach := rng.randf_range(.27,.43)
  var start := direction*.055+Vector3.UP*height*.46
  var tip := start+Vector3.UP*height*.45+direction*reach
  Forms.tube(surface,[Vector3.DOWN*.022,start,start.lerp(tip,.36)],[.017,.012,.004],Color(.23,.35,.096),5)
  var strip := PackedVector3Array()
  for row in 9:
   var t := row/8.0
   strip.append(start.lerp(tip,t)+Vector3.UP*sin(t*PI)*.14)
  _ribbon(surface,strip,.145,across,Color(.19,.37,.092),true)

static func _sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.cluster(surface,Vector3(0,.013,0),Vector3(.14,.063,.125),.19,SOIL_TONE,8,4)
 Forms.roots(surface,Vector3(0,.025,0),.085,7,27,Callable(),Color(.25,.19,.108))
 for blade in 27:
  var direction := _radial(blade*2.4+.12)
  var height := rng.randf_range(.145,.37)
  var length := rng.randf_range(.11,.39)
  _blade(surface,direction,Vector3.ZERO,height,length,.016,Color(.29,.40,.107).darkened(rng.randf_range(0,.23)),true)

static func _dry_sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 for blade in 9:
  var direction := _radial(blade*2.4)
  var height := rng.randf_range(.12,.22)
  var reach := rng.randf_range(.088,.26)
  var base := direction*.023-Vector3.UP*.01
  var tone := Color(.32,.41,.16).darkened(rng.randf_range(.0,.17))
  _blade(surface,direction,base,height,reach,.009,tone,true)

static func _cattail(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.roots(surface,Vector3.DOWN*.042,.065,4,31,Callable(),Color(.29,.22,.14))
 for index in 3:
  var direction := _radial(index*2.4)
  var root := direction*.105-Vector3.UP*.03
  var tip := root+Vector3.UP*rng.randf_range(.90,1.38)+direction*.085
  Forms.tube(surface,[root,root.lerp(tip,.58),tip],[.018,.012,.006],Color(.35,.40,.12),5)
  Forms.tube(surface,[tip-Vector3.UP*.18,tip-Vector3.UP*.153,tip+Vector3.UP*.11,tip+Vector3.UP*.133],
   [.014,.032,.026,.008],Color(.30,.145,.057),8)
  for blade in 4:
   var leaf_tip := direction.rotated(Vector3.UP,blade*1.45)
   _blade(surface,leaf_tip,root,rng.randf_range(.31,.91),rng.randf_range(.13,.42),.030,Color(.26,.40,.13),false)

static func _iris(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.roots(surface,Vector3.DOWN*.028,.051,4,43,Callable(),SOIL_TONE)
 for blade in 9:
  var angle := float(blade%2)*PI+(blade/2)*.18
  var direction := _radial(angle)
  _blade(surface,direction,Vector3.ZERO,rng.randf_range(.23,.57),rng.randf_range(.12,.28),.032,Color(.22,.37,.19),false)
 for stem in 2:
  var tip := Vector3(.13*stem,.52+stem*.17,.065*stem)
  Forms.tube(surface,[Vector3.ZERO,tip*.55,tip],[.012,.009,.006],Color(.21,.34,.15),5)
  for petal in 3:
   var direction := _radial(petal*TAU/3+.38*stem)
   var across := Vector3(-direction.z,0,direction.x)
   _ribbon(surface,[tip,tip+direction*.047+Vector3.UP*.020,tip+direction*.088+Vector3.UP*.002,tip+direction*.115-Vector3.UP*.036],
    .027,across,Color(.295,.24,.61))
   Forms.leaflet(surface,tip+direction*.018,tip+direction*.057+Vector3.UP*.006,across,.010,.005,Color(.75,.69,.28))
   Forms.leaflet(surface,tip,tip+direction.rotated(Vector3.UP,1.05)*.039+Vector3.UP*.068,across,.024,.005,Color(.44,.40,.76))

static func _blade(surface: SurfaceTool, direction: Vector3, base: Vector3, height: float, length: float,
                   width: float, tone: Color, droop: bool) -> void:
 var path := PackedVector3Array()
 for row in 6:
  var t := row/5.0
  var rise := sin(t*(2.43 if droop else 1.68))*height
  path.append(base+direction*pow(t,1.9)*length+Vector3.UP*rise)
 _ribbon(surface,path,width,Vector3(-direction.z,0,direction.x),tone)
