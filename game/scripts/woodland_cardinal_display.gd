extends RefCounted
## Crest root and tip on the cardinal's textured source mesh.
const SOURCE := "red-cardinal"
const TIME := 1.25
const CHIP_AT := .258
const CREST := Vector4(.704,.437,.683,.886)
const TIP := Vector2(.946,.473)
const Songs := preload("res://scripts/woodland_hopping_bird_calls.gd")

var visual: MeshInstance3D
var voice: AudioStreamPlayer3D
var height := .055
var glance := 0.
var nod := 0.
var note := 0.
var age := -1.
var starts_chip := false
var requested := false
var armed := false


func bind(model: MeshInstance3D) -> void:
 visual = model


func player_age(wants_display: bool, grounded: bool, remaining: float) -> float:
 armed = wants_display and grounded and (armed or not requested)
 requested = wants_display
 return TIME-remaining if armed else -1.


func sample(delta: float, elapsed: float, alert: bool, in_flight: bool, call_lift: float) -> void:
 var showing := elapsed>=0. and elapsed<TIME and not in_flight and visual.is_visible_in_tree()
 var lift := _window(elapsed,.035,.224,.718,1.213) if showing else 0.
 var target := maxf(lift,1. if alert else .055+.24*call_lift)
 if in_flight:target = .015
 height = move_toward(height,target,delta*(9.5 if target>height else 3.8))
 var first := _window(elapsed,.09,.274,.302,.491)
 var second := _window(elapsed,.379,.605,.674,.913)
 glance = -.35*first+.42*second if showing else 0.
 nod = -.104*lift+.086*second if showing else 0.
 var since_chip := elapsed-CHIP_AT
 var sequence: Array = Songs.PROFILES[SOURCE].alarm
 note = Songs.note_accent(sequence,since_chip) if showing else 0.
 starts_chip = (showing and age>=0. and age<CHIP_AT and since_chip>=0.
  and elapsed-age<=maxf(.027,delta*1.65))
 age = elapsed if showing else -1.
 if voice and (not showing or since_chip>voice.stream.get_length()) and voice.playing:
  voice.stop()


func sound_from(bill: Vector3) -> void:
 if starts_chip:
  if voice==null:
   voice = AudioStreamPlayer3D.new()
   voice.name = "CardinalAlarmChip"
   voice.stream = Songs.alarm_audio(SOURCE)
   voice.unit_size = .74
   voice.max_distance = 9.5
   voice.volume_db = -27.
   if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
   visual.add_child(voice)
  voice.position = bill
  voice.play()
 elif voice and voice.playing:
  voice.position = bill


func tip_at() -> Vector2:
 var root := Vector2(CREST.x,CREST.y)
 var fold := 1.-height
 var raised_tip := (TIP-root).rotated(.10*height)+root
 var length := TIP.x-root.x
 var rest := Vector2(root.x+.046+.185*length,raised_tip.y-.59*length-.018)
 return raised_tip.lerp(rest,fold)


static func _window(time: float, start: float, up: float, down: float, finish: float) -> float:
 return smoothstep(start,up,time)*(1.-smoothstep(down,finish,time))
