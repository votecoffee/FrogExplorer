extends RefCounted
## Perch motion measured against the original textured falcon meshes.
const KESTREL := "american-kestrel"
const PEREGRINE := "peregrine-falcon"
const FEED_TIME := 1.29
const Feeding := preload("res://scripts/woodland_feeding.gd")
const Foley := preload("res://scripts/woodland_rodent.gd")
const FITS := {
 KESTREL: {
  "joint":Vector2(.53,.52),"bill":Vector2(.605,.882),
  "grip":Vector3(.195,-.550,.374),"lift":.254,"reach":.212,"pitch":1.38,
  "contacts":Vector2(.41,.77),"look":.83,"call":.30,"interval":22.,
 },
 PEREGRINE: {
  "joint":Vector2(.55,.60),"bill":Vector2(.589,.938),
  "grip":Vector3(.197,-.550,.405),"lift":.228,"reach":.202,"pitch":1.36,
  "contacts":Vector2(.49,.92),"look":.63,"call":.36,"interval":27.,
 },
}

static var bite_stream: AudioStreamWAV
var model: MeshInstance3D
var coat: ShaderMaterial
var fit: Dictionary
var kestrel: bool
var morsel: MeshInstance3D
var foley: AudioStreamPlayer3D
var prior_meal := -1.
var next_meal := 14.
var meal_start := -INF
var mouth := Vector3.ZERO
var pose := Vector4.ZERO
var body := Vector3.ZERO
var jaw_hit := false
var foot := Vector2.ZERO


func bind(mesh: MeshInstance3D, source: String) -> void:
 model = mesh
 coat = mesh.material_override as ShaderMaterial
 fit = FITS[source]
 kestrel = source==KESTREL
 var joint: Vector2 = fit.joint
 var tip: Vector2 = fit.bill
 coat.set_shader_parameter(&"falcon_face",Vector4(joint.x,joint.y,tip.x,tip.y))
 var food := SphereMesh.new()
 food.radius = .062 if kestrel else .078
 food.height = .164 if kestrel else .196
 food.radial_segments = 9
 food.rings = 5
 morsel = Feeding._part(model,food,Color("#746041") if kestrel else Color("#9a8170"))
 morsel.name = "FalconMorsel"
 morsel.rotation = Vector3(.79,0.,.92)
 morsel.hide()
 if bite_stream==null:
  bite_stream = Foley.Voice.synthesize(Foley.CHEW,491)
 foley = AudioStreamPlayer3D.new()
 foley.name = "FalconBillContact"
 foley.stream = bite_stream
 foley.pitch_scale = 1.57 if kestrel else 1.21
 foley.volume_db = -33. if kestrel else -32.
 foley.unit_size = .4
 foley.max_distance = 3.4
 model.add_child(foley)


func resident_feeding(clock: float) -> bool:
 return clock-meal_start<FEED_TIME


func resident(clock: float, wary: float, disturbed: bool, calling: bool, cue: float) -> void:
 if disturbed or calling:
  meal_start = -INF
 if clock>=next_meal and not disturbed and not calling:
  meal_start = clock
  next_meal = clock+float(fit.interval)
 var age := clock-meal_start if resident_feeding(clock) else -1.
 sample(clock,1.,age,0.,cue,wary)


func sample(clock: float, grounded: float, meal: float, mantle: float, cue: float,
  wary: float, floor_stance := false) -> void:
 var contacts: Vector2 = fit.contacts
 var attack := .16 if kestrel else .23
 var release := .135 if kestrel else .21
 var first := _pulse(meal,contacts.x,attack,release)
 var second := _pulse(meal,contacts.y,attack*.75,release)
 var bow := maxf(first,second)
 var grip_lift := smoothstep(.04,.24,meal)*(1.-smoothstep(contacts.y+.04,FEED_TIME-.057,meal))*grounded
 var swallow := _pulse(meal,contacts.y+.20,.06,.16)*grounded
 var look_phase := sin(clock*(2.27 if kestrel else 1.47))+.29*sin(clock*3.65)
 var look := smoothstep(.12,.76,absf(look_phase))*signf(look_phase)*float(fit.look)
 var scan := clampf(look+.77*wary,-1.04,1.04)*(1.-maxf(mantle,cue)*.71)
 var grip: Vector3 = fit.grip
 foot = Vector2(fit.lift,fit.reach)*grip_lift
 morsel.position = grip+Vector3(0.,foot.x,foot.y)+Vector3(0.,.030,.010)
 var pull := first if kestrel else maxf(first,_pulse(meal,contacts.y+.065,.11,.16))
 morsel.rotation.x = .79+.25*pull
 morsel.scale = Vector3(.76,.54,.85)*(1.-.67*smoothstep(contacts.x+.04,contacts.y+.19,meal))
 morsel.visible = meal>=.04 and meal<FEED_TIME-.08 and grounded>.88
 var joint: Vector2 = fit.joint
 var tip: Vector2 = fit.bill
 var twist := -asin(clampf(grip.x/(tip.y-joint.y),0.,.9))
 var pitch := float(fit.pitch)
 var target := grip+Vector3(0.,float(fit.lift)+.041,float(fit.reach)+.014)
 var shift := target-_bill_at(joint,tip,pitch,twist)
 var open_bill := maxf(_pulse(meal,contacts.x-.073,.052,.062),_pulse(meal,contacts.y-.071,.046,.064))
 pose = Vector4(
  lerpf(.052*sin(clock*3.15)-.13*cue+.235*mantle-.16*swallow,pitch,bow)*grounded,
  lerpf(scan,twist,bow)*grounded,
  (.062*open_bill+.22*float(fit.call)*cue)*grounded,
  grounded
 )
 var pump := 0.
 if kestrel:
  var cycle := fposmod(clock,4.3)
  pump = -.16*(_pulse(cycle,1.04,.19,.25)+.74*_pulse(cycle,1.44,.13,.22))
 # A flat landing clears the tail tip while a resident can let its tail hang below the perch.
 var tail_clearance := .36 if floor_stance else 0.
 body = Vector3((shift.y*bow-.12*mantle)*grounded,shift.z*bow*grounded,
  (tail_clearance+pump*(1.-bow))*grounded)
 coat.set_shader_parameter(&"falcon_pose",pose)
 coat.set_shader_parameter(&"falcon_body",body)
 coat.set_shader_parameter(&"falcon_foot",foot)
 mouth = _bill_at(joint,tip,pose.x,pose.y)+Vector3(0.,body.x,body.y)
 jaw_hit = morsel.visible and (_crossed(meal,contacts.x) or _crossed(meal,contacts.y))
 if jaw_hit and model.is_visible_in_tree():
  foley.position = mouth
  foley.play()
 prior_meal = meal


func _crossed(age: float, contact: float) -> bool:
 return prior_meal>=0. and prior_meal<contact and age>=contact and age-contact<.094


static func _pulse(age: float, peak: float, buildup: float, release: float) -> float:
 return smoothstep(peak-buildup,peak,age)*(1.-smoothstep(peak+.014,peak+release,age))


static func _bill_at(joint: Vector2, tip: Vector2, pitch: float, yaw: float) -> Vector3:
 var turn := Vector2(0.,tip.y-joint.y).rotated(yaw)
 var bill := Vector2(tip.x-joint.x,turn.y).rotated(pitch)+joint
 return Vector3(turn.x,bill.x,bill.y)
