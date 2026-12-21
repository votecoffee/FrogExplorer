extends RefCounted
## A short grounded search fitted to the mink's original muzzle and forepads.
const SOURCE := "american-mink"
const TIME := 1.42
const NOSE := Vector3(0.,.1095,.9542)
const NECK := Vector2(.075,.430)
const CUES := [.322,.470,.908]

static var sniff: AudioStreamWAV
var visual: MeshInstance3D
var voice: AudioStreamPlayer3D
var litter: AudioStreamWAV
var paw: Vector3
var head := Vector3.ZERO
var foreleg := Vector2.ZERO
var brace := 0.
var age := -1.
var contact := -1
var nose_floor := NAN
var player_requested := false
var player_armed := false


func bind(model: MeshInstance3D, pad: Vector3, step_sound: AudioStreamWAV) -> void:
 visual = model
 paw = pad
 litter = step_sound
 if sniff==null:sniff = _sniff()
 voice = AudioStreamPlayer3D.new()
 voice.name = "MinkBankContact"
 voice.unit_size = .20
 voice.max_distance = 2.2
 visual.add_child(voice)


func player_age(requested: bool, ready: bool, left: float) -> float:
 player_armed = requested and ready and (player_armed or not player_requested)
 player_requested = requested
 return TIME-left if player_armed else -1.


func sample(delta: float, time: float, ground: Callable) -> void:
 contact = -1
 if time<0. or time>=TIME:
  if age>=0. and age<TIME-.09:voice.stop()
  age = -1.
  head = head.move_toward(Vector3.ZERO,delta*6.)
  foreleg = foreleg.move_toward(Vector2.ZERO,delta*2.6)
  brace = move_toward(brace,0.,delta*8.)
  return
 var load := smoothstep(.04,.322,time)
 var recover := smoothstep(1.03,1.32,time)
 brace = load*(1.-recover)
 var press := _pulse(time,.470,.27,.245)
 var sweep := _pulse(time,.908,.275,.27)
 var turn := -.276*press+.362*sweep
 var stretch := .135*maxf(press,sweep)
 var wanted := .27*brace+.62*maxf(press,sweep)
 var planned := _nose(Vector3(wanted,turn,stretch))
 nose_floor = _local_floor(planned,ground)
 var offset := Vector2(NOSE.y,NOSE.z)-NECK
 var clear := clampf((nose_floor+.048-NECK.x)/offset.length(),-1.,1.)
 var permitted := maxf(0.,acos(clear)-offset.angle())
 head = Vector3(minf(wanted,permitted),turn,stretch)
 var reach := .154*brace
 var step_height := .083*_pulse(time,.196,.107,.126)+.058*_pulse(time,1.173,.128,.147)
 var toe_y := _local_floor(paw+Vector3(0.,0.,reach),ground)
 foreleg = Vector2(reach,step_height+clampf(toe_y-paw.y,-.115,.115)*brace)
 var prior := maxf(0.,age)
 age = time
 for index in CUES.size():
  var mark: float = CUES[index]
  if prior<mark and time>=mark and time-mark<.092:
   contact = index
   if visual.is_visible_in_tree():_play(index)


func _local_floor(point: Vector3, ground: Callable) -> float:
 if ground.is_valid():
  var at := visual.to_global(point)
  var hit: Dictionary = ground.call(at)
  if not hit.is_empty():
   return visual.to_local(hit.position).y
 return paw.y


func nose_at() -> Vector3:
 return _nose(head)


func _nose(pose: Vector3) -> Vector3:
 var yz := (Vector2(NOSE.y,NOSE.z)-NECK).rotated(pose.x)+NECK+Vector2(0.,pose.z)
 var xz := Vector2(NOSE.x,yz.y-NECK.y).rotated(pose.y)
 return Vector3(xz.x,yz.x,xz.y+NECK.y)


func _play(index: int) -> void:
 var sniffing := index>0
 voice.position = nose_at() if sniffing else paw+Vector3(0.,foreleg.y,foreleg.x)
 voice.stream = sniff if sniffing else litter
 voice.pitch_scale = [1.12,1.09,.94][index]
 voice.volume_db = -39. if sniffing else -42.
 voice.play()


static func _pulse(time: float, peak: float, rise: float, fall: float) -> float:
 return smoothstep(peak-rise,peak,time)*(1.-smoothstep(peak,peak+fall,time))


static func _sniff() -> AudioStreamWAV:
 const RATE := 24000
 const DURATION := .112
 var count := roundi(RATE*DURATION)
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var grain := RandomNumberGenerator.new()
 grain.seed = 1283
 var air := 0.
 var low := 0.
 for i in count:
  var t := float(i)/RATE
  air = lerpf(air,grain.randf_range(-1.,1.),.43)
  low = lerpf(low,air,.076)
  var envelope := smoothstep(.0,.016,t)*exp(-t*19.)*(1.-smoothstep(.062,DURATION,t))
  pcm.encode_s16(i*2,roundi((air-.88*low)*15800.*envelope))
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = RATE
 wave.data = pcm
 return wave
