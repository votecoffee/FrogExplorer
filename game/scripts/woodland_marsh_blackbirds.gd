extends "res://scripts/woodland_animal_rig.gd"

const Wetlands = preload("res://scripts/woodland_wetlands.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const COAT = preload("res://shaders/woodland_blackbird_feathers.gdshader")
const SONG = preload("res://assets/audio/red_winged_blackbird_song.ogg")
const HABITAT := &"woodland_marsh"
const SONG_PERIOD := 23.0
const SONG_START := 3.0
const INK := Color("#252422")

var perches: Array[Dictionary] = []
var residents: Array[Dictionary] = []
var ambience_bus: StringName
var elapsed := 0.35
var voice: AudioStreamPlayer3D
var sung_cycle := -1

func _ready() -> void:
 for perch in perches:
  _add_blackbird(perch)
 _process(0.0)

func _process(delta: float) -> void:
 elapsed += delta
 var beat := fposmod(elapsed,SONG_PERIOD)-SONG_START
 var singing := beat>=0.0 and beat<SONG.get_length()
 if voice and singing:
  var cycle := floori(elapsed/SONG_PERIOD)
  if cycle!=sung_cycle:
   sung_cycle = cycle
   if DisplayServer.get_name()!="headless":
    voice.play(beat)

 for resident in residents:
  _pose_blackbird(resident,beat if resident.perch.male else -1.0)
 _respect_habitats()

func _feathers(plumage: int) -> ShaderMaterial:
 var material := ShaderMaterial.new()
 material.shader = COAT
 material.set_shader_parameter("plumage",plumage)
 return material

func _add_blackbird(perch: Dictionary) -> void:
 var male: bool = perch.male
 var bird := _new_animal("RedWingedBlackbird",residents.size())
 bird.set_meta("sex",&"male" if male else &"female")
 field_animals.back().center = .087 if male else .071
 field_animals.back().habitat_id = HABITAT
 var frame := _pivot(bird,Vector3.ZERO)
 frame.scale = Vector3.ONE*(1.0 if male else .81)
 var chest := _pivot(frame,Vector3(0,.071,-.026))
 var back := Color("#252733") if male else Color("#514035")
 var breast := Color("#22222b") if male else Color("#b59b7d")
 Meshes.loft(chest,[
  Vector4(-.048,.008,.001,.002),Vector4(-.039,.005,.014,.014),Vector4(-.027,.003,.025,.022),
  Vector4(-.011,.001,.030,.028),Vector4(.011,.000,.027,.026),Vector4(.030,.004,.018,.018),
  Vector4(.047,.010,.008,.008),Vector4(.052,.011,.002,.002)
 ],back,breast,_feathers(0 if male else 2),28)
 var head := _pivot(chest,Vector3(0,.029,-.032))
 Meshes.loft(head,[
  Vector4(-.023,.001,.001,.001),Vector4(-.019,.0025,.010,.0085),Vector4(-.012,.0045,.015,.014),
  Vector4(-.003,.004,.0175,.0165),Vector4(.008,.002,.016,.015),Vector4(.019,-.008,.010,.010),
  Vector4(.025,-.011,.001,.001)
 ],back.darkened(.06),breast.darkened(.11),_feathers(0 if male else 3),30)
 var bill := Color("#302e2a") if male else Color("#655542")
 _taper(head,[Vector3(0,.000,-.018),Vector3(0,-.0005,-.028),Vector3(0,-.0047,-.046)],
  [.0071,.0043,.0005],bill,8)
 var jaw := _pivot(head,Vector3(0,-.0051,-.0185))
 _taper(jaw,[Vector3.ZERO,Vector3(0,-.0033,-.012),Vector3(0,-.0003,-.027)],
  [.0054,.0027,.00035],bill.lightened(.13),8)

 var tail := _pivot(chest,Vector3(0,.010,.041))
 var wings: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var eye := _piece(head,Color("#17140f"),Vector3(side*.0145,.005,-.0116),Vector3(.0043,.0057,.0061))
  var glass := eye.material_override.duplicate() as StandardMaterial3D
  glass.roughness = .26
  eye.material_override = glass
  _gripping_foot(frame,side)
  wings.append(_wing(chest,side,back,male))
 for i in 8:
  var spread := (float(i)-3.5)/3.5
  var feather := _pivot(tail,Vector3(spread*.005,0,0))
  var tip := Vector3(spread*.012,-absf(spread)*.003,.080-absf(spread)*.008)
  var surface := Forms.start()
  Forms.leaflet(surface,Vector3.ZERO,tip,Vector3.RIGHT,.005,.001,back.darkened(.15+.08*absf(spread)))
  _colored_detail(feather,surface,.80,true)
 residents.append({"bird":bird,"chest":chest,"head":head,"jaw":jaw,"tail":tail,"wings":wings,"perch":perch})

 if male:
  voice = AudioStreamPlayer3D.new()
  voice.name = "CattailSong"
  voice.stream = SONG
  voice.bus = ambience_bus
  voice.max_distance = 18.0
  voice.unit_size = 2.8
  voice.volume_db = -15.0
  head.add_child(voice)

func _wing(chest: Node3D, side: float, tone: Color, male: bool) -> Node3D:
 var wing := _pivot(chest,Vector3(side*.022,.007,-.016))
 Meshes.loft(wing,[
  Vector4(-.013,-.001,.001,.002),Vector4(-.009,.001,.006,.007),Vector4(.004,.004,.011,.014),
  Vector4(.020,.004,.011,.015),Vector4(.042,.001,.008,.011),Vector4(.063,-.002,.004,.006),
  Vector4(.076,-.003,.0006,.0007)
 ],tone.lightened(.035),tone,_feathers(1 if male else 4),26)
 var feathers := Forms.start()
 for row in 9:
  var start := Vector3(side*(.007+.0002*row),.014-.003*row,.022+.0018*row)
  var tip := Vector3(side*(.0035+.0003*row),.008-.0021*row,.092-.0043*row)
  Forms.leaflet(feathers,start,tip,Vector3(side*.12,1,0),.0035,.00065,tone.lightened(.05*(row%2)).darkened(.19))
 _colored_detail(wing,feathers,.80,true)
 return wing

func _gripping_foot(frame: Node3D, side: float) -> void:
 var grip := Vector3(side*.008,0.008+side*.005,.001)
 var heel := Vector3(side*.015,.030,-.012)
 _taper(frame,[Vector3(side*.018,.066,-.027),heel,grip],[.0031,.0020,.00145],INK,7)
 for toe: float in [-1,0,1]:
  var base := grip+Vector3(0,-.0019*toe,-.0014*toe)
  var knuckle := Vector3(side*.0052,base.y-.001,-.0044-.0007*toe)
  var tip := Vector3(-side*.00065,base.y-.0019,-.0048-.0011*toe)
  _taper(frame,[base,knuckle,tip],[.00112,.00083,.00040],INK,6)
  _taper(frame,[tip,tip+Vector3(-side*.002,-.0006,.002)],[.00048,.00008],INK.darkened(.24),5)
 _taper(frame,[grip,Vector3(side*.0050,grip.y+.001,.0056),Vector3(-side*.0015,grip.y-.001,.0044)],
  [.00128,.00084,.00019],INK,6)

func _pose_blackbird(resident: Dictionary, beat: float) -> void:
 var perch: Dictionary = resident.perch
 var male: bool = perch.male
 var t := elapsed + (0.0 if male else 2.86)
 var swell := 0.0
 if beat>=-.22:
  swell = smoothstep(-.22,.12,beat)*(1.0-smoothstep(SONG.get_length()-.14,SONG.get_length()+.19,beat))
 var bend := Basis.from_euler(Vector3(.014*sin(t*1.4)-.010*swell,0,.013*sin(t*1.17+.93)))
 var root: Vector3 = perch.root
 var sway := Transform3D(bend,root-bend*root)
 var stalk: Node3D = perch.plant
 stalk.transform = sway
 var bird: Node3D = resident.bird
 var facing := (Wetlands.REED_LOOKOUT-Wetlands.REED_BED).normalized() if male else Vector2(-.82,.57)
 bird.transform = sway*Transform3D(Basis(Vector3.UP,_yaw(facing)),perch.grip)
 var chest: Node3D = resident.chest
 chest.rotation.x = .49+.20*swell+.018*sin(t*2.0)
 chest.scale = Vector3(1.0+.15*swell,1.0+.13*swell,1.0+.035*swell)
 var head: Node3D = resident.head
 head.rotation.y = .23*sin(t*1.12)+.10*sin(t*3.7)
 head.rotation.x = -.39+.20*swell+.058*sin(t*2.3)
 var jaw: Node3D = resident.jaw
 jaw.rotation.x = -.36*swell*(.45+.55*pow(sin(beat*TAU*7.4),2.0))
 var tail: Node3D = resident.tail
 tail.rotation.x = .15+.13*swell+.027*sin(t*2.2)
 for index in tail.get_child_count():
  tail.get_child(index).rotation.y = (index-3.5)*.052*swell
 var wings: Array[Node3D] = resident.wings
 for index in wings.size():
  var side := -1.0 if index==0 else 1.0
  wings[index].rotation.z = side*(-.29+.93*swell)
  wings[index].rotation.y = side*(-.09+.45*swell)
