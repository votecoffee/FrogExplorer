extends RefCounted
## Foreclaw landmarks on the original striped skunk scan.
const SOURCE := "striped-skunk"
const TIME := 1.94
const RAKES := [.424,.828,1.232]
const CLAWS := [Vector3(-.167,-.765,.625),Vector3(.142,-.760,.625)]
const BirdCalls := preload("res://scripts/woodland_bird_calls.gd")
const SCRAPE := {
 "syllables":[[.0,.071,362,784,203],[.039,.091,418,625,209]],
 "harmonics":Vector4(.055,.013,0.,0.),"roughness":.85,"bright_noise":true,
}

static var scrape: AudioStreamWAV
var visual: MeshInstance3D
var voice: AudioStreamPlayer3D
var sole: Vector2
var paths: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var age := -1.
var searching := 0.
var inspecting := 0.
var contact := -1
var requested := false
var armed := false
var resident_elapsed := -1.


func bind(model: MeshInstance3D, floor_y: float, paw_z: float) -> void:
 visual = model
 sole = Vector2(floor_y,paw_z)
 if scrape==null:scrape = BirdCalls.synthesize(SCRAPE,1047)
 voice = AudioStreamPlayer3D.new()
 voice.name = "ForeclawScrape"
 voice.stream = scrape
 voice.unit_size = .45
 voice.max_distance = 3.4
 voice.volume_db = -31.
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 visual.add_child(voice)


func player_age(wants_to_dig: bool, ready: bool, remaining: float) -> float:
 armed = wants_to_dig and ready and (armed or not requested)
 requested = wants_to_dig
 return TIME-remaining if armed else -1.


func resident_age(delta: float, ready: bool) -> float:
 if ready:resident_elapsed = maxf(0.,resident_elapsed+delta)
 else:resident_elapsed = -1.
 return resident_elapsed


func sample(delta: float, time: float) -> void:
 contact = -1
 paths.fill(Vector3.ZERO)
 if time<0. or time>=TIME:
  if age>=0.:voice.stop()
  age = -1.
  searching = move_toward(searching,0.,delta*10.)
  inspecting = move_toward(inspecting,0.,delta*12.)
  return
 var previous := age
 age = time
 searching = smoothstep(.047,.287,time)*(1.-smoothstep(1.584,TIME,time))
 inspecting = smoothstep(1.371,1.518,time)*(1.-smoothstep(1.620,1.751,time))
 for index in RAKES.size():
  var onset: float = RAKES[index]
  var since := time-onset
  if since<-.21 or since>=.19:continue
  var foot := index%2
  var reach := smoothstep(-.210,-.025,since)
  var pull := smoothstep(.002,.146,since)
  var settle := 1.-smoothstep(.120,.190,since)
  var clear := smoothstep(-.210,-.125,since)*(1.-smoothstep(-.085,-.010,since))
  var release := smoothstep(.109,.151,since)
  var curl := (-.29*reach+.88*pull)*settle
  var press := smoothstep(-.06,-.006,since)*(1.-smoothstep(.10,.16,since))
  var tip: Vector3 = CLAWS[foot]
  var tip_height := (Vector2(tip.y,tip.z)-sole).rotated(curl).x
  paths[foot] = Vector3((.258*reach-.462*pull)*settle,
   .159*clear+.081*release*settle-tip_height*press,curl)
  if previous>=0. and previous<onset and time>=onset and time-previous<=maxf(.026,delta*1.55):
   contact = index


func claw_at(foot: int) -> Vector3:
 var tip: Vector3 = CLAWS[foot]
 var path := paths[foot]
 var plane := (Vector2(tip.y,tip.z)-sole).rotated(path.z)+sole+Vector2(path.y,path.x)
 return visual.to_global(Vector3(tip.x,plane.x,plane.y))


func play_contact(ground: Callable) -> void:
 if contact<0 or not visual.is_visible_in_tree():return
 var at := claw_at(contact%2)
 if ground.is_valid():
  var support: Dictionary = ground.call(at)
  if support.is_empty():return
  var surface: Vector3 = support.position
  if absf(surface.y-at.y)>.19*visual.global_basis.y.length():return
  at = surface
 voice.global_position = at
 voice.pitch_scale = [.93,1.04,.98][contact]
 voice.play()
