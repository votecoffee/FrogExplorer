extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const Stone = preload("res://scripts/woodland_stone.gd")
const REST_TIME := 10.7
const DEPART_TIME := 3.1
const SWIM_TIME := 19.6
const RETURN_TIME := 4.15
const CYCLE := REST_TIME+DEPART_TIME+SWIM_TIME+RETURN_TIME
const STAND_HEIGHT := .145
const PERCH_PITCH := .24
const FLOAT_HEIGHT := -.032
const BACK := Color("#383330")
const DARK := Color("#222426")
const AMBER := Color("#dc8730")
const FEET := Color("#45413c")

var terrain_at: Callable
var water_at: Callable
var cormorants: Array[Dictionary] = []
var elapsed := 0.0

func _ready() -> void:
 for index in 2:
  var x := 164.5+index*3.15
  var water_point := Vector2(x,Landforms.open_shore_z(x)-4.4-index*.84)
  var perch := _perch_rock(water_point,index)
  _add_cormorant(index,perch)
 _process(0.0)

func _perch_rock(point: Vector2, index: int) -> Vector3:
 var bed := _height(point)
 var rock := MeshInstance3D.new()
 rock.name = "CormorantRock_%02d" % [index+1]
 rock.mesh = Stone.rock_mesh(1,5.26+index*3.37)
 var bounds := rock.mesh.get_aabb()
 var base := bed-.18
 var crown := .54+index*.09
 var y_scale := (crown-base)/bounds.size.y
 var basis := Basis(Vector3.UP,.29-index*.78).scaled_local(Vector3(2.07-index*.20,y_scale,1.65+index*.28))
 rock.transform = Transform3D(basis,Vector3(point.x,base-bounds.position.y*y_scale,point.y))
 rock.material_override = Stone.material(1,.13,global_position.y+bed,global_position.y)
 add_child(rock)
 rock.create_trimesh_collision()
 # Find the landing height on the same mesh used for terrain collision.
 var above := rock.transform.affine_inverse()*Vector3(point.x,crown+.3,point.y)
 var faces := rock.mesh.get_faces()
 var top := _rock_top(above,faces)
 return rock.transform*top

func _rock_top(above: Vector3, faces: PackedVector3Array) -> Vector3:
 var highest := Vector3(above.x,-INF,above.z)
 for face in range(0,faces.size(),3):
  var hit: Variant = Geometry3D.ray_intersects_triangle(above,Vector3.DOWN,faces[face],faces[face+1],faces[face+2])
  if hit is Vector3 and hit.y>highest.y:
   highest = hit
 return highest

func _add_cormorant(index: int, perch: Vector3) -> void:
 var bird := _new_animal("DoubleCrestedCormorant",index)
 field_animals.back().habitat_id = &"lake_ontario_shore"
 bird.scale = Vector3.ONE*(.91+index*.07)
 var body := _pivot(bird,Vector3.ZERO)
 var mantle := Meshes.material(Meshes.FEATHERS,false,1.51)
 mantle.set_shader_parameter("feather_bars",true)
 mantle.set_shader_parameter("feather_bar_strength",.63)
 var feathers := Meshes.material(Meshes.FEATHERS,false,1.27)
 Meshes.loft(body,[
  Vector4(-.235,.025,.008,.014),Vector4(-.195,.040,.055,.078),
  Vector4(-.118,.032,.096,.104),Vector4(.033,.035,.112,.095),
  Vector4(.155,.023,.091,.072),Vector4(.257,.020,.056,.038),
  Vector4(.325,.021,.014,.013)
 ],BACK,DARK,mantle,28)
 var tail := Forms.start()
 for index_feather in 9:
  var spread := (index_feather-4)*.013
  Forms.leaflet(tail,Vector3(spread*.42,.027,.235),Vector3(spread,.018,.469-.012*absf(index_feather-4)),
   Vector3.RIGHT,.011,.005,DARK.lightened(.025*absf(index_feather-4)))
 _colored_detail(body,tail,.79,true)
 var neck := _pivot(body,Vector3(0,.043,-.166))
 _taper(neck,[Vector3(0,-.034,.045),Vector3(0,.042,.005),Vector3(0,.106,-.006),Vector3(0,.168,.031)],
  [.076,.054,.041,.033],DARK,13)
 var bend := _pivot(neck,Vector3(0,.159,.027))
 _taper(bend,[Vector3(0,-.026,-.009),Vector3(0,.026,.007),Vector3(0,.083,-.019),Vector3(0,.115,-.058)],
  [.035,.031,.032,.034],DARK,13)
 var head := _pivot(bend,Vector3(0,.111,-.066))
 Meshes.loft(head,[
  Vector4(-.070,-.005,.016,.018),Vector4(-.041,.014,.032,.035),
  Vector4(-.008,.019,.037,.040),Vector4(.029,.010,.034,.031),
  Vector4(.061,-.008,.017,.020),Vector4(.070,-.018,.006,.009)
 ],DARK,DARK,feathers,24)
 var mandible := Color("#666056")
 Meshes.loft(head,[
  Vector4(-.160,-.014,.003,.004),Vector4(-.149,-.006,.008,.009),
  Vector4(-.109,-.003,.012,.011),Vector4(-.060,-.005,.019,.017)
 ],mandible,DARK,Meshes.material(Meshes.SKIN),16)
 _taper(head,[Vector3(0,-.006,-.144),Vector3(0,-.011,-.157),Vector3(0,-.026,-.156)],
  [.008,.006,.0008],mandible,7)
 Meshes.loft(head,[
  Vector4(-.112,-.015,.008,.004),Vector4(-.071,-.019,.020,.010),
  Vector4(-.043,-.027,.029,.017),Vector4(-.017,-.040,.018,.014),
  Vector4(.003,-.038,.007,.004)
 ],AMBER,AMBER.darkened(.14),Meshes.material(Meshes.SKIN),18)
 var wings: Array[Dictionary] = []
 var legs: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var gaze := Vector3(side*.030,.028,-.037)
  _piece(head,Color("#418f8d"),gaze,Vector3(.0095,.012,.012))
  _piece(head,DARK,gaze+Vector3(side*.0042,0,-.001),Vector3(.005,.006,.006))
  for plume in 4:
   var root := Vector3(side*.021,.041+plume*.002,.015)
   var tip := root+Vector3(side*(.013+.004*plume),.031-.002*plume,.043+.009*plume)
   _taper(head,[root,root.lerp(tip,.52)+Vector3.UP*.012,tip],[.0016,.0013,.00032],DARK,4)
  wings.append(_wing(body,side,mantle))
  legs.append(_foot(bird,side))
 var anchor := Vector2(perch.x,perch.z)
 var radii := Vector2(2.35+index*.20,3.65+index*.32)
 var center := anchor+Vector2(index*.66,-9.24-index*.56)
 cormorants.append({"node":bird,"perch":perch,"body":body,"neck":neck,"bend":bend,"legs":legs,"wings":wings,
  "phase":2.4+index*18.3,"center":center,"radii":radii,"entry":center+Vector2(0,radii.y)})

func _foot(bird: Node3D, side: float) -> Node3D:
 var foot := _pivot(bird,Vector3(side*.063,-.007,.187))
 var surface := Forms.start()
 var heel := Vector3(side*.010,-.122,.056)
 Forms.tube(surface,[Vector3.ZERO,Vector3(side*.015,-.062,.035),heel],[.012,.009,.007],FEET,6)
 var toes := PackedVector3Array()
 for index in 4:
  var spread := (index-1.5)*.021
  var tip := Vector3(side*(.012+spread),-.138,.005-.025*sin(index*PI/3.0))
  toes.append(tip)
  Forms.tube(surface,[heel,heel.lerp(tip,.73),tip],[.0035,.0027,.0015],FEET.lightened(.10),4)
 for index in range(1,toes.size()):
  Forms.triangle(surface,heel,toes[index-1],toes[index],FEET)
 _colored_detail(foot,surface,.69,true)
 return foot

func _wing(body: Node3D, side: float, mantle: Material) -> Dictionary:
 var fold := _pivot(body,Vector3(side*.069,.057,.045))
 Meshes.loft(fold,[
  Vector4(-.165,.018,.005,.010),Vector4(-.128,.015,.045,.029),
  Vector4(-.045,.006,.048,.035),Vector4(.068,-.003,.044,.027),
  Vector4(.177,-.018,.026,.018),Vector4(.246,-.022,.005,.004)
 ],BACK,DARK,mantle,20)
 var shoulder := _pivot(body,Vector3(side*.072,.064,-.079))
 var inner := Forms.start()
 var elbow := Vector3(side*.248,.012,.031)
 var wrist := _pivot(shoulder,elbow)
 for index in 9:
  var t := index/8.0
  var root := Vector3(side*.248*t,.014*sin(t*PI),-.027+.056*t)
  var tip := root+Vector3(side*(.032+.043*t),-.016,.154-.046*t)
  Forms.leaflet(inner,root,tip,Vector3.RIGHT,.027,.012,
   BACK.lightened(.10*(.5+.5*sin(index*1.34))))
 # The leading web joins the shoulder and wrist above the layered secondaries.
 Forms.triangle(inner,Vector3(0,-.003,.010),Vector3(side*.123,.021,-.036),elbow,BACK)
 Forms.triangle(inner,Vector3(0,-.003,.010),elbow,Vector3(side*.108,.018,.122),BACK)
 _colored_detail(shoulder,inner,.85,true)
 var outer := Forms.start()
 for index in 10:
  var t := index/9.0
  var root := Vector3(side*.124*t,-.004*t,.048*t)
  var reach := .042+.250*sin(t*PI*.69)
  var tip := Vector3(side*reach,-.009-.020*t,.162-.11*t)
  Forms.leaflet(outer,root,tip,Vector3(side*.31,0,.95),lerpf(.021,.011,t),.006,DARK.lightened(.09*(1.0-t)))
 Forms.triangle(outer,Vector3.ZERO,Vector3(side*.144,.002,.019),Vector3(side*.230,-.015,.075),BACK)
 Forms.triangle(outer,Vector3.ZERO,Vector3(side*.230,-.015,.075),Vector3(side*.085,-.003,.109),BACK)
 _colored_detail(wrist,outer,.89,true)
 return {"folded":fold,"shoulder":shoulder,"wrist":wrist}

func _height(point: Vector2) -> float:
 var pose: Transform3D = terrain_at.call(point)
 return pose.origin.y

func _process(delta: float) -> void:
 elapsed += delta
 for cormorant in cormorants:
  var phase := fposmod(elapsed+float(cormorant.phase),CYCLE)
  if phase<REST_TIME:
   _dry_wings(cormorant,phase)
  elif phase<REST_TIME+DEPART_TIME:
   _transfer(cormorant,(phase-REST_TIME)/DEPART_TIME,false)
  elif phase<CYCLE-RETURN_TIME:
   _dive(cormorant,(phase-REST_TIME-DEPART_TIME)/SWIM_TIME)
  else:
   _transfer(cormorant,(phase-CYCLE+RETURN_TIME)/RETURN_TIME,true)
 _respect_habitats()

func _dry_wings(cormorant: Dictionary, phase: float) -> void:
 var bird: Node3D = cormorant.node
 var perch: Vector3 = cormorant.perch
 var turn := smoothstep(.6,3.3,phase)
 bird.rotation = Vector3(0,lerp_angle(_yaw(Vector2(1.20,1.80)),0.0,turn),0)
 bird.position = perch+Vector3.UP*(STAND_HEIGHT*bird.scale.y)
 cormorant.body.rotation.x = PERCH_PITCH
 var spread := smoothstep(.45,1.8,phase)*(1.0-smoothstep(8.55,10.48,phase))
 cormorant.neck.rotation = Vector3(-.04+.035*sin(elapsed*1.65),.22*sin(elapsed*.76),0)
 cormorant.bend.rotation.x = .14
 _pose_wings(cormorant,spread,.46+sin(elapsed*2.14)*.076,.24)
 _pose_legs(cormorant,0.0,0.0)

func _transfer(cormorant: Dictionary, t: float, returning: bool) -> void:
 var bird: Node3D = cormorant.node
 var on_rock: Vector3 = cormorant.perch
 var rock := Vector2(on_rock.x,on_rock.z)
 var entry: Vector2 = cormorant.entry
 var start := entry if returning else rock
 var a := entry+Vector2(-1.8,0) if returning else rock+Vector2(.0,-1.9)
 var finish := rock if returning else entry
 var b := rock-Vector2(1.20,1.80) if returning else entry+Vector2(1.64,0)
 var progress := t*t*(3.0-2.0*t)
 var point := start.bezier_interpolate(a,b,finish,progress)
 var heading := start.bezier_derivative(a,b,finish,progress)
 var stand := on_rock.y+STAND_HEIGHT*bird.scale.y
 var float_y := FLOAT_HEIGHT
 var arc := sin(t*PI)
 var altitude := lerpf(stand,float_y,t) if not returning else lerpf(float_y,stand,t)
 var raise := .99 if returning else .69
 bird.position = Vector3(point.x,altitude+arc*raise,point.y)
 var perched_pitch := PERCH_PITCH*(t if returning else 1.0-t)
 bird.rotation = Vector3(-.11*sin(t*TAU),_yaw(heading),.09*sin(t*TAU))
 cormorant.body.rotation.x = perched_pitch
 cormorant.neck.rotation = Vector3(-.51*arc,.0,0)
 cormorant.bend.rotation.x = -.12*arc
 _pose_legs(cormorant,0.0,arc)
 _pose_wings(cormorant,smoothstep(.0,.30,arc),.15+.62*sin(elapsed*TAU*3.13))

func _dive(cormorant: Dictionary, t: float) -> void:
 var bird: Node3D = cormorant.node
 var radius: Vector2 = cormorant.radii
 var center: Vector2 = cormorant.center
 var angle := PI*.5+TAU*(t-.034*sin(t*TAU))
 var point := center+Vector2.from_angle(angle)*radius
 var heading := Vector2(-sin(angle)*radius.x,cos(angle)*radius.y)
 var tuck := smoothstep(.19,.35,t)
 var rise := smoothstep(.66,.86,t)
 var underwater := tuck*(1.0-rise)
 var water: float = water_at.call(point)
 var floor_height := _height(point)
 var depth := clampf(water-floor_height-.42,0.0,2.29)
 var y := water+lerpf(FLOAT_HEIGHT,-depth,underwater)
 bird.position = Vector3(point.x,y,point.y)
 bird.rotation = Vector3(-.32*sin(tuck*PI)+.25*sin(rise*PI),_yaw(heading),.017*sin(elapsed*3.3))
 cormorant.body.rotation.x = .018*sin(elapsed*2.1)
 cormorant.neck.rotation = Vector3(-.88*underwater-.10*sin(t*PI),.063*sin(elapsed*1.7),0)
 cormorant.bend.rotation.x = -.15*underwater
 _pose_legs(cormorant,.53+.47*underwater,0.0)
 _pose_wings(cormorant,0.0,0.0)

func _pose_legs(cormorant: Dictionary, stroke: float, tuck: float) -> void:
 for index in 2:
  var foot: Node3D = cormorant.legs[index]
  foot.position.y = -.007+.044*tuck
  foot.rotation.x = -1.09*tuck+stroke*(-.53+.61*sin(elapsed*8.7+index*.67))

func _pose_wings(cormorant: Dictionary, spread: float, flap: float, pitch := 0.0) -> void:
 for index in 2:
  var side := float(index*2-1)
  var wing: Dictionary = cormorant.wings[index]
  wing.folded.visible = spread<.32
  wing.shoulder.visible = spread>=.32
  wing.shoulder.scale.x = lerpf(.62,1.0,spread)
  wing.shoulder.rotation.x = pitch*spread
  wing.shoulder.rotation.y = -side*(.13+.62*(1.0-spread))
  wing.shoulder.rotation.z = side*flap*spread
  wing.wrist.rotation.y = -side*.21
  wing.wrist.rotation.z = side*(.08-.27*flap)
