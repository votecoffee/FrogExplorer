extends RefCounted

# Speeds are tuned for the explorer's scale. Wing cadence is independent of frame rate.
const TUNING := {
 &"Chickadee":{"cruise":2.7,"accel":6.3,"climb":2.1,"sink":.38,"launch":.25,"beat":8.5},
 &"Duck":{"cruise":3.7,"accel":4.5,"climb":1.65,"sink":.32,"launch":.42,"beat":5.7},
 &"Goose":{"cruise":4.2,"accel":3.5,"climb":1.5,"sink":.27,"launch":.55,"beat":4.3},
 &"GreatBlueHeron":{"cruise":3.25,"accel":3.6,"climb":1.7,"sink":.22,"launch":.5,"beat":1.8},
 &"Woodpecker":{"cruise":2.95,"accel":5.1,"climb":1.9,"sink":.39,"launch":.31,"beat":7.4},
 &"BeltedKingfisher":{"cruise":3.8,"accel":6.0,"climb":2.2,"sink":.36,"launch":.29,"beat":7.0},
 &"Dragonfly":{"cruise":2.72,"accel":9.1,"climb":1.35,"sink":0.0,"launch":.23,"beat":17.75,"coast_drag":7.4},
}

var profile: Dictionary = {}
var launch_remaining := 0.0
var approaching := false
# Bank, pitch, wing effort, and landing flare. LAN clients interpolate these values.
var pose := Vector4.ZERO

func configure(id: StringName, tuning := {}) -> void:
 profile = TUNING.get(id,tuning)
 reset()

func reset() -> void:
 launch_remaining = 0.0
 approaching = false
 pose = Vector4.ZERO

func launch() -> float:
 reset()
 launch_remaining = profile.launch
 pose.z = 1.0
 return float(profile.climb)*.68

func step(previous: Vector3, target: Vector3, lift: float, turn: float, clearance: float, size: float, delta: float) -> Vector3:
 launch_remaining = maxf(0,launch_remaining-delta)
 var climb := float(profile.climb)
 var cruise := float(profile.cruise)*size
 var horizontal := Vector2(previous.x,previous.z)
 var desired := Vector2(target.x,target.z).limit_length(cruise)
 var flare := 1.0-smoothstep(.06,.85,clearance/size) if approaching else 0.0
 var sink := float(profile.sink)
 var vertical := -sink
 if approaching:
  # Keep some steering authority and progressively slow the descent near the surface.
  desired = desired.limit_length(cruise*.48)
  vertical = lerpf(-1.35,-.34,flare)
 elif launch_remaining>0.0:
  vertical = maxf(lift,.62)*climb
 elif absf(lift)>.04:
  vertical = lift*(climb if lift>0.0 else climb*.85)
 if desired.is_zero_approx():
  horizontal *= exp(-(2.4 if approaching else float(profile.get("coast_drag",.58)))*delta)
  if horizontal.length()<.025*size:horizontal=Vector2.ZERO
 else:
  horizontal = horizontal.move_toward(desired,float(profile.accel)*size*delta)
 var y := move_toward(previous.y,vertical*size,5.2*size*delta)
 var power := clampf(maxf(desired.length()/cruise*.83,maxf(lift,0.0)),.10,1.0)
 if launch_remaining>0.0:power=1.0
 if approaching:power=lerpf(.22,.55,flare)
 var pitch := clampf(y/(climb*size)*.29,-.28,.36)
 pose = pose.lerp(Vector4(turn*.43*(1.0-flare*.65),pitch+flare*.22,power,flare),1.0-exp(-delta*12))
 return Vector3(horizontal.x,y,horizontal.y)
