extends "res://scripts/woodland_animal_rig.gd"
## A pill bug fitted to the original Woodland sprite's form and slate bands.

const Sound := preload("res://scripts/woodland_insect_sounds.gd")
const ID := &"RolyPoly"
const SOURCE := "pill-bug-litter"
const CURL_TIME := 1.86
const CALL_TIME := .62
const FEED_TIME := .90
const SCAN_TIME := 1.08
const SECTORS := 9
const BALL_RADIUS := .0176
const RADIUS := .011
const ARC := TAU/SECTORS
const SPACING := RADIUS*ARC
const HEIGHT := .0079
const SHELL := preload("res://shaders/pillbug_plate.gdshader")

static var plates_material: ShaderMaterial
var plates: Array[Node3D] = []
var shells: Array[MeshInstance3D] = []
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var antennae: Array[Node3D] = []
var palps: Array[Node3D] = []
var head: Node3D
var rustle: Sound
var curl := 0.
var gait := 0.
var age := 0.
var previous_beat := 0
var feed_blend := 0.


func build() -> void:
 if not plates_material:
  plates_material = ShaderMaterial.new()
  plates_material.shader = SHELL
 var soft := Color("#635349")
 var feeler := Color("#413632")
 for segment in SECTORS:
  var mount := _pivot(self,Vector3(0.,HEIGHT,(segment-4)*SPACING))
  mount.name = "Plate%02d"%(segment+1)
  plates.append(mount)
  _add_plate(mount,segment)
  if segment>=1 and segment<=7:
   for side: float in [-1.,1.]:
    var hip := _pivot(mount,Vector3(side*.0091,-.00124,-.0002))
    var knee := _pivot(hip,Vector3(side*.0058,-.00212,.0008))
    _taper(hip,[Vector3.ZERO,knee.position],[.00105,.00071],soft,6)
    _taper(knee,[Vector3.ZERO,Vector3(side*.0026,-.00335,.0013),Vector3(side*.0031,-.00454,.0001)],
     [.00072,.00048,.00017],feeler,6)
    hips.append(hip)
    knees.append(knee)
 head = _pivot(plates[0],Vector3(0.,-.0014,-.0028))
 var face := Forms.start()
 Forms.cluster(face,Vector3(0.,.0010,.0004),Vector3(.0092,.0034,.00443),.19,Color("#47434b"),12,7,.12)
 for side: float in [-1.,1.]:
  for i in 7:
   var bead := Vector3(side*(.0078+.00032*(i%3)),.0016+.00050*floori(i/3.0),-.0018+.00069*(i%3))
   Forms.cluster(face,bead,Vector3.ONE*.00054,0.,Color("#252220"),6,4)
  var antenna := _pivot(head,Vector3(side*.0038,.00012,-.0031))
  _taper(antenna,[Vector3.ZERO,Vector3(side*.0035,-.0008,-.0042),Vector3(side*.0081,.0012,-.0085),
   Vector3(side*.0104,.0006,-.011)],[.00067,.00054,.00032,.00011],feeler,7)
  antennae.append(antenna)
  var palp := _pivot(head,Vector3(side*.0021,-.0016,-.0028))
  _taper(palp,[Vector3.ZERO,Vector3(-side*.00027,-.0014,-.0025)],
   [.00076,.00040],soft,7)
  palps.append(palp)
 _colored_detail(head,face,.74)
 var rear := Forms.start()
 for side: float in [-1.,1.]:
  Forms.cluster(rear,Vector3(side*.0044,-.0003,.0025),Vector3(.0031,.0019,.0034),.29,feeler,8,5)
 _colored_detail(plates.back(),rear,.81)
 rustle = Sound.new()
 rustle.name = "LitterContact"
 rustle.configure(SOURCE,hash(name))
 add_child(rustle)
 sample(0.,0.,0.,0.,0.,0.,false)


func _add_plate(mount: Node3D, segment: int) -> void:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var width: float = [.0128,.0170,.0187,.0198,.0200,.0199,.0188,.0170,.0137][segment]
 var slate := Color("#55525d").lightened(.04*sin(segment*.82))
 for row in 5:
  for column in 12:
   var low := Vector2(float(column)/12.,float(row)/5.)
   var high := Vector2(float(column+1)/12.,float(row+1)/5.)
   for uv: Vector2 in [low,Vector2(high.x,low.y),Vector2(low.x,high.y),
    Vector2(low.x,high.y),Vector2(high.x,low.y),high]:
    var side := uv.x*2.-1.
    var arch := sqrt(maxf(.0004,1.-side*side))
    var hem := (uv.y*2.-1.)*.00402
    var contour := 1.-.075*(uv.y-.55)*(uv.y-.55)
    var point := Vector3(side*width*contour,.0092*arch-.0015,
     hem+.0018*side*side*(1. if segment<8 else -.5))
    surface.set_uv(uv)
    surface.set_normal(Vector3(side*.58,arch,.06*(uv.y-.5)).normalized())
    surface.set_color(slate.darkened(.29*absf(side)+.12*(1.-uv.y)).lightened(.044*sin(side*43.+segment*2.9)))
    surface.add_vertex(point)
 var mesh := MeshInstance3D.new()
 mesh.mesh = surface.commit()
 mesh.material_override = plates_material
 mesh.extra_cull_margin = .014
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mount.add_child(mesh)
 shells.append(mesh)


func sample(delta: float, stride: float, guard: float, feed: float, scan: float,
 shuffle: float, audible: bool) -> void:
 age += delta
 curl = clampf(guard,0.,1.)
 feed_blend = feed*(1.-curl)
 gait += delta*(2.2+5.6*stride)*stride*(1.-curl)
 var arc_radius := RADIUS/maxf(.001,curl)
 var crown := lerpf(HEIGHT,BALL_RADIUS+RADIUS,curl)
 for i in SECTORS:
  var band := float(i)-4.
  var bend := ARC*curl*band
  var pitch := .098*feed_blend*(1.-smoothstep(0.,4.,float(i)))
  var center := Vector3(0.,crown+arc_radius*(cos(bend)-1.),arc_radius*sin(bend))
  if curl<.001:center.z = SPACING*band
  if i<3:center.y -= .0024*feed_blend*(1.-float(i)/3.)
  plates[i].position = center
  plates[i].rotation.x = bend-pitch
  shells[i].set_instance_shader_parameter(&"curl",curl)
 for i in hips.size():
  var side := -1. if i%2==0 else 1.
  var phase := TAU*(gait-.148*floori(float(i)/2.)+.49*(i%2))
  var sweep := sin(phase)*stride*(1.-curl)
  var rising := maxf(0.,cos(phase))*stride*(1.-curl)
  var rake := shuffle*(1.-curl)*float(i<2)
  hips[i].rotation = Vector3(.37*sweep-.32*rake*sin(age*29.),side*.13*sweep,-side*1.41*curl)
  knees[i].rotation = Vector3(-.51*rising+.49*curl,side*.22*curl,side*.24*rising)
 for i in 2:
  var side := float(2*i-1)
  antennae[i].rotation = Vector3(-1.45*curl-.18*feed_blend,.34*side*scan+.14*sin(age*5.3+i)*(1.-curl),.22*side*curl)
  palps[i].rotation.x = feed_blend*(.23+.39*sin(age*37.+i*.7))
 var beat := floori(gait*3.)
 if delta>0.:
  rustle.advance_event(delta,audible and is_visible_in_tree() and curl<.25,
   stride>.11 and beat!=previous_beat,lerpf(.12,.62,stride))
 previous_beat = beat
