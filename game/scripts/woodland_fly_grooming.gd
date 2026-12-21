extends RefCounted

const InsectSounds := preload("res://scripts/woodland_insect_sounds.gd")
const TIME := 1.49
const HIP := Vector3(.194,.025,.454)
const KNEE := Vector3(.218,-.237,.585)
const FOOT := Vector3(.352,-.536,.845)
const TOUCHES := [.260,.386,.512]

var visual: MeshInstance3D
var coat: ShaderMaterial
var brush: InsectSounds
var age := INF
var amount := 0.
var tips := PackedVector3Array()


func bind(mesh: MeshInstance3D) -> void:
 visual = mesh
 coat = mesh.material_override
 coat.set_shader_parameter(&"fly_hip",HIP)
 coat.set_shader_parameter(&"fly_knee",KNEE)
 tips = PackedVector3Array([Vector3(-FOOT.x,FOOT.y,FOOT.z),FOOT])
 brush = InsectSounds.new()
 brush.name = "ForelegBrush"
 brush.configure("housefly-groom",1709)
 mesh.add_child(brush)


func sample(elapsed: float) -> void:
 var previous := age
 age = elapsed
 var weight := smoothstep(.035,.195,age)*(1.-smoothstep(1.24,TIME,age))
 if is_zero_approx(weight) and is_zero_approx(amount) and not brush.playing:return
 amount = weight
 coat.set_shader_parameter(&"fly_groom",amount)
 if amount>0.:
  var rub := sin(TAU*(age-TOUCHES[0])/.126)
  var wash := smoothstep(.586,.741,age)
  for leg in 2:
   var side := 2.*float(leg)-1.
   var sweep_time := age-.055*float(leg)
   var wipe := smoothstep(.693,.853,sweep_time)*(1.-smoothstep(.87,.953,sweep_time))
   wipe += smoothstep(.946,1.082,sweep_time)*(1.-smoothstep(1.099,1.214,sweep_time))
   var rubbing := Vector3(.023,-.118+side*.055*rub,.905+side*.037*rub)
   var eye := Vector3(.225+.066*sin(PI*wipe),lerpf(-.04,.323,wipe),lerpf(.929,.796,wipe))
   _fold_leg(leg,side,rubbing.lerp(eye,wash))
 var step := age-previous if is_finite(age) and is_finite(previous) else 0.
 # A clock jump, such as entering the world mid-gesture, should not replay a brush.
 var trigger := false
 if step>0. and step<.12:
  for touch: float in TOUCHES:
   trigger = trigger or (previous<touch and age>=touch)
 if trigger:brush.position = (tips[0]+tips[1])*.5
 brush.advance_event(clampf(step,0.,.12),amount>.05 and visual.is_visible_in_tree(),trigger)


func _fold_leg(leg: int, side: float, target: Vector3) -> void:
 var upper := KNEE-HIP
 var lower := FOOT-KNEE
 var reach := target-HIP
 var direction := reach.normalized()
 var distance := clampf(reach.length(),absf(upper.length()-lower.length())+.012,upper.length()+lower.length()-.008)
 var along := (upper.length_squared()-lower.length_squared()+distance*distance)/(2.*distance)
 var bend := Vector3(.61,-.72,-.22).slide(direction).normalized()
 var knee := HIP+direction*along+bend*sqrt(maxf(0.,upper.length_squared()-along*along))
 var toe := HIP+direction*distance
 var suffix := "_left" if leg==0 else "_right"
 coat.set_shader_parameter("fly_thigh"+suffix,Basis(Quaternion(upper.normalized(),(knee-HIP).normalized())))
 coat.set_shader_parameter("fly_shin"+suffix,Basis(Quaternion(lower.normalized(),(toe-knee).normalized())))
 coat.set_shader_parameter("fly_fold"+suffix,knee)
 var planted := FOOT.lerp(toe,amount)
 tips[leg] = Vector3(side*planted.x,planted.y,planted.z)
