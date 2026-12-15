extends RefCounted
## A fixed-rate test can lag behind the audio mixer on a busy machine.
## Accept a cue that has already finished, as well as one still playing.

var player: AudioStreamPlayer3D
var stream: AudioStream
var finished := false


func _init(source: AudioStreamPlayer3D) -> void:
 player = source
 stream = source.stream
 player.stop()
 player.finished.connect(_on_finished,CONNECT_ONE_SHOT)


func observed() -> bool:
 return stream!=null and player.stream==stream and (player.playing or finished)


func played() -> bool:
 if player.finished.is_connected(_on_finished):player.finished.disconnect(_on_finished)
 return observed()


func _on_finished() -> void:
 finished = true
