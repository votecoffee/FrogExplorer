extends RefCounted
## Shoulder and foot landmarks are in the reviewed GLBs' source coordinates.
## Wing outlines follow the Cornell Lab identification accounts for each species.
const Forms := preload("res://scripts/woodland_forms.gd")
const HAWK := "flying-red-tailed-hawk"
# The perched scans retain their original folded feathers and textures. Exposed
# flight feathers are fitted to the shoulders and toned from the scans' plumage.
const FITS := {
 "american-kestrel":{
  "shoulder":Vector3(.26,.19,.17),"wingspan":2.04,"wrist":.53,"lean":-.65,
  "ankle":Vector3(-.27,-.05,-.37),"top":Color("#6e7884"),"under":Color("#c7b7a0"),
  "bars":.44,"flap":.76,"glide":.17,"sweep":.14,"flare":.44,"strokes":5.6,
  "outline":[Vector3(0,-.15,.28),Vector3(.26,-.17,.35),Vector3(.52,-.13,.33),
   Vector3(.75,-.035,.29),Vector3(1,.18,.207)],
 },
 "peregrine-falcon":{
  "shoulder":Vector3(.25,.14,.26),"wingspan":2.37,"wrist":.54,"lean":-.71,
  "ankle":Vector3(-.25,.015,-.38),"top":Color("#535e6c"),"under":Color("#cbbfaf"),
  "bars":.51,"flap":.68,"glide":.12,"sweep":.23,"flare":.49,"strokes":4.7,
  "outline":[Vector3(0,-.18,.32),Vector3(.24,-.18,.42),Vector3(.53,-.16,.36),
   Vector3(.77,-.07,.28),Vector3(1,.22,.245)],
 },
 "bald-eagle":{
  "shoulder":Vector3(.31,.19,.31),"wingspan":2.51,"wrist":.56,"lean":-.73,
  "ankle":Vector3(-.28,.06,-.46),"top":Color("#574131"),"under":Color("#594a3f"),
  "bars":.10,"flap":.85,"glide":.88,"sweep":.10,"flare":.71,"strokes":2.6,
  "outline":[Vector3(0,-.20,.32),Vector3(.24,-.21,.45),Vector3(.53,-.16,.46),
   Vector3(.76,-.11,.37),Vector3(1,.048,.19)],
 },
 "barn-owl":{
  "shoulder":Vector3(.237,.170,.236),"wingspan":2.79,"wrist":.55,"lean":-.54,
  "ankle":Vector3(-.338,.303,-.472),"top":Color("#a78868"),"under":Color("#eddfc4"),
  "bars":.25,"flap":.73,"glide":.61,"sweep":.09,"flare":.61,"strokes":3.45,
  "outline":[Vector3(0,-.142,.304),Vector3(.26,-.167,.399),Vector3(.55,-.147,.389),
   Vector3(.79,-.073,.338),Vector3(1,.089,.244)],
 },
 "eastern-screech-owl":{
  "shoulder":Vector3(.316,.053,.144),"wingspan":2.33,"wrist":.50,"lean":-.55,
  "ankle":Vector3(-.684,.155,-.818),"top":Color("#79695a"),"under":Color("#baaa93"),
  "bars":.54,"flap":.67,"glide":.32,"sweep":.14,"flare":.57,"strokes":4.65,
  "outline":[Vector3(0,-.159,.337),Vector3(.25,-.191,.444),Vector3(.50,-.153,.419),
   Vector3(.78,-.103,.377),Vector3(1,.093,.237)],
 },
 "flying-red-tailed-hawk":{
  "lean":0.,"ankle":Vector3(-.14,-.095,-.16),"flap":.66,"glide":.79,
  "sweep":.09,"flare":.55,"strokes":3.1,
 },
}

static var flight_meshes: Dictionary[String, ArrayMesh] = {}

var fit: Dictionary
var source: String
var body: MeshInstance3D
var coat: ShaderMaterial
var bind_pose: Transform3D
var shoulders: Array[Node3D] = []
var wrists: Array[Node3D] = []
var time := 0.
var wingbeat := 0.
var spread := 0.
var tuck := 0.
var reef := 0.

func fit_model(root: Node3D, model: MeshInstance3D, id: String, span: float) -> void:
 source = id
 fit = FITS[id]
 body = model
 bind_pose = model.transform
 coat = model.material_override
 configure_coat(coat,source)
 if source==HAWK:return
 var shoulder: Vector3 = fit.shoulder
 var point := bind_pose*shoulder
 var wing_length: float = fit.wingspan*span*.5-absf(point.x)
 var center: Vector3 = bind_pose*Vector3(0.,shoulder.y,shoulder.z)
 for side: float in [-1.,1.]:
  var joint := Node3D.new()
  joint.name = "LeftShoulder" if side<0. else "RightShoulder"
  joint.position = center + Vector3.RIGHT*absf(point.x)*side
  root.add_child(joint)
  shoulders.append(joint)
  var wrist := Node3D.new()
  wrist.name = "Wrist"
  wrist.position = _wrist(side)*wing_length
  joint.add_child(wrist)
  wrists.append(wrist)
  _panel(joint,side,wing_length,false)
  _panel(wrist,side,wing_length,true)
  joint.hide()

func _edge(u: float) -> Vector2:
 var points: Array = fit.outline
 for i in range(1,points.size()):
  var prev: Vector3 = points[i-1]
  var next: Vector3 = points[i]
  if u<=next.x:
   return Vector2(prev.y,prev.z).lerp(Vector2(next.y,next.z),inverse_lerp(prev.x,next.x,u))
 var last: Vector3 = points.back()
 return Vector2(last.y,last.z)

func _wrist(side: float) -> Vector3:
 var u: float = fit.wrist
 var edge := _edge(u)
 return Vector3(u*side,.02,lerpf(edge.x,edge.y,.38))

func _panel(parent: Node3D, side: float, length: float, outer: bool) -> void:
 var key := "%s/%d/%d"%[source,int(side),int(outer)]
 if not flight_meshes.has(key):
  flight_meshes[key] = _make_panel(side,outer)
 var mount := MeshInstance3D.new()
 mount.name = "FlightFeathers"
 mount.mesh = flight_meshes[key]
 mount.scale = Vector3.ONE*length
 parent.add_child(mount)

func _make_panel(side: float, outer: bool) -> ArrayMesh:
 var tool := Forms.start()
 var wrist: float = fit.wrist
 var first := wrist-.047 if outer else -.054
 var last := 1.0 if outer else wrist+.041
 var offset := _wrist(side)-Vector3.UP*.007 if outer else Vector3.ZERO
 var upper: Color = fit.top
 var under: Color = fit.under
 var bars: float = fit.bars
 const NUM_SPAN := 18
 const NUM_CHORD := 13
 for underside in [false,true]:
  for u_index in NUM_SPAN:
   var u := lerpf(first,last,float(u_index)/NUM_SPAN)
   var next := lerpf(first,last,float(u_index+1)/NUM_SPAN)
   for chord in NUM_CHORD:
    var v := float(chord)/NUM_CHORD
    var w := float(chord+1)/NUM_CHORD
    # The airfoil ends beneath the layered coverts. Exposed flight
    # feathers form the trailing edge and the tips of the wing.
    var a := _surface_point(side,u,.80*v,underside)-offset
    var b := _surface_point(side,next,.80*v,underside)-offset
    var c := _surface_point(side,next,.80*w,underside)-offset
    var d := _surface_point(side,u,.80*w,underside)-offset
    var color := upper.lightened(.018*sin(26.*u+.21*chord))
    if underside:
     var stripe := smoothstep(.13,.84,sin(TAU*(3.1*v+.57*u)))*smoothstep(.25,.50,v)
     color = under.darkened(stripe*bars+.13*smoothstep(.68,1.,u))
    if underside!=(side>0.):
     Forms.triangle(tool,a,b,c,color)
     Forms.triangle(tool,a,c,d,color)
    else:
     Forms.triangle(tool,a,c,b,color)
     Forms.triangle(tool,a,d,c,color)

 # Leave narrow separations only at the exposed ends of the primaries.
 var feathers := 9 if outer else 7
 for i in feathers:
  var u := lerpf(wrist,.985,(i+.43)/feathers) if outer else lerpf(.042,wrist,(i+.41)/feathers)
  var rear := _edge(u).y
  var eagle_primary := source=="bald-eagle" and outer
  var reach := (.083+.057*sin(PI*(i+.35)/feathers)) if eagle_primary else .039
  var base := _surface_point(side,u,.48,false)-offset
  base.y += .004
  var fan := (.041+.050*smoothstep(.58,.96,u)) if outer else .015
  var tip := Vector3((u+fan)*side,-.009,rear+reach)-offset
  var dark := .08+.04*sin(i*1.9)
  var width := .049 if eagle_primary else .047 if outer else .045
  _feather(tool,base,tip,width,upper.darkened(dark),under.darkened(.11+.09*(i%3)),eagle_primary)
 var mesh := Forms.finish(tool)
 var plumage := StandardMaterial3D.new()
 plumage.vertex_color_use_as_albedo = true
 plumage.vertex_color_is_srgb = true
 plumage.cull_mode = BaseMaterial3D.CULL_DISABLED
 plumage.roughness = .92
 mesh.surface_set_material(0,plumage)
 return mesh

func _surface_point(side: float, u: float, chord: float, underside: bool) -> Vector3:
 var edge := _edge(u)
 var taper := 1.-.72*smoothstep(.42,1.,u)
 var airfoil := sin(PI*pow(chord,.73))*taper
 var y := .016*sin(PI*maxf(0.,u))+airfoil*(-.022 if underside else .059)
 return Vector3(u*side,y,lerpf(edge.x,edge.y,chord))

static func _feather(tool: SurfaceTool, base: Vector3, tip: Vector3, width: float,
  top: Color, under: Color, fingered: bool) -> void:
 var side := (tip-base).cross(Vector3.UP).normalized()*width
 var outline := [Vector2(0.,.37),Vector2(.38,.96),Vector2(.80,.88),
  Vector2(.965,.47 if fingered else .71),Vector2(1.,.08)]
 for i in range(1,outline.size()):
  var p: Vector2 = outline[i-1]
  var q: Vector2 = outline[i]
  var a := base.lerp(tip,p.x)
  var b := base.lerp(tip,q.x)
  # The raised shaft and overlapping vane edges keep the wing textured in
  # silhouette and grazing light. Offset the underside at the exposed edge.
  var ridge_a := a+Vector3.UP*.009*sin(p.x*PI)
  var ridge_b := b+Vector3.UP*.009*sin(q.x*PI)
  Forms.triangle(tool,a-side*p.y,b-side*q.y,ridge_b,top)
  Forms.triangle(tool,a-side*p.y,ridge_b,ridge_a,top.lightened(.05))
  Forms.triangle(tool,ridge_a,ridge_b,b+side*q.y,top)
  Forms.triangle(tool,ridge_a,b+side*q.y,a+side*p.y,top.darkened(.06))
  var below := Vector3.DOWN*.006
  var mark := under.darkened(.13 if i==3 else 0.)
  Forms.triangle(tool,a-side*p.y+below,b+side*q.y+below,b-side*q.y+below,mark)
  Forms.triangle(tool,a-side*p.y+below,a+side*p.y+below,b+side*q.y+below,mark.lightened(.035))

func animate(delta: float, airborne: float, flight: Vector4, speed_ratio: float,
  display: float, forage: float) -> void:
 time += delta
 var flare := flight.w*airborne
 var requested_reef := 0.
 if source=="peregrine-falcon":
  requested_reef = smoothstep(.08,.24,-flight.y)*smoothstep(.43,.82,speed_ratio)*(1.-flare)*airborne
 reef = move_toward(reef,requested_reef,delta*3.8)
 spread = move_toward(spread,maxf(airborne*(1.-.44*reef),display*.68),delta*6.4)
 tuck = move_toward(tuck,airborne*(1.-flare),delta*4.8)
 var pace: float = fit.strokes
 wingbeat = fposmod(wingbeat+TAU*delta*pace*lerpf(.82,1.15,flight.z),TAU)
 var cruise := smoothstep(.46,.85,speed_ratio)
 var soar := float(fit.glide)*cruise*(1.-smoothstep(.06,.20,flight.y))
 var effort := lerpf(flight.z,.62,flare)*airborne
 var burst := smoothstep(.35,.81,.5+.5*sin(time*2.05))
 var thrust := effort*(1.-.84*reef)
 thrust *= lerpf(1.,.13+.87*burst,soar)
 if source=="american-kestrel":
  thrust = maxf(thrust,.53*(1.-cruise)*airborne*(1.-flare))
 var phase := wingbeat+.19*sin(wingbeat)
 var main := sin(phase)*float(fit.flap)*thrust
 var outer := sin(phase-.82)*.54*thrust
 var sweep := float(fit.sweep)+.53*reef+.19*thrust*cos(phase)-.24*flare
 var landing := float(fit.flare)*flare
 var tail_fan := maxf(.43*flare,.16*absf(flight.x))
 var look := .085*sin(time*2.1)*(1.-airborne)
 _body_pose(airborne,flare,flight.x,tail_fan,look,forage)
 if source==HAWK:
  var fold := 1.-spread
  coat.set_shader_parameter("raptor_wing",Vector4(main+.07*airborne-.19*fold,outer+.16*fold,
   sweep+.97*fold,fold))
  return
 var shoulder: Vector3 = fit.shoulder
 var pivot := bind_pose*Vector3(0.,shoulder.y,shoulder.z)
 var tilt := Basis(Vector3.RIGHT,float(fit.lean)*airborne)
 body.transform = Transform3D(tilt,pivot-tilt*pivot)*bind_pose
 for index in shoulders.size():
  var side := -1. if index==0 else 1.
  var joint := shoulders[index]
  joint.visible = spread>.027
  joint.scale = Vector3.ONE*maxf(.001,spread)
  var folded := (1.-spread)*1.12
  var roll := main+.058+landing+display*.44 - side*flight.x*.16
  joint.rotation = Vector3(-.08*thrust*cos(phase)+.15*flare,
   -side*(sweep+folded),side*roll)
  wrists[index].rotation = Vector3(.06*thrust*cos(phase-.72),
   -side*(.28*reef+.12*thrust*cos(phase-.61)),side*(outer-.20*flare))

func _body_pose(airborne: float, flare: float, bank: float, tail_fan: float, look: float, forage: float) -> void:
 coat.set_shader_parameter("raptor_talons",Vector2(tuck,flare))
 coat.set_shader_parameter("raptor_head",Vector2(float(fit.lean)*airborne*.82+.31*forage,look-bank*.58))
 coat.set_shader_parameter("raptor_tail",Vector2(bank*.52,tail_fan))

static func configure_coat(coat: ShaderMaterial, source: String) -> void:
 coat.set_shader_parameter("raptor_ankle",FITS[source].ankle)
 coat.set_shader_parameter("raptor_native_wings",source==HAWK)

static func npc_pose(coat: ShaderMaterial, source: String, seconds: float, alert: float) -> void:
 # A perched bird moves its head without dragging the breast or feet.
 var scan := .26*sin(seconds*1.76)+.10*sin(seconds*4.18)
 if source==HAWK:
  var ripple := .065*sin(seconds*4.3)+.22*alert*sin(seconds*21.6)
  coat.set_shader_parameter("raptor_wing",Vector4(.08+ripple,-.043+.72*ripple,.05+.16*alert,0.))
  coat.set_shader_parameter("raptor_talons",Vector2(.80,0.))
  coat.set_shader_parameter("raptor_tail",Vector2(.10*sin(seconds*1.38),.145+.08*alert))
  scan *= .38
 coat.set_shader_parameter("raptor_head",Vector2(.035*sin(seconds*3.7),scan))
