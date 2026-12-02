## Plays the sounds tools/build_sfx.py wrote, when the core's signals fire. It only
## listens: the core never knows this node exists (dependency inversion).
class_name Sound
extends Node

## Game event -> the file build_sfx.py writes for it.
const FILES := {
	"eat": "res://sfx/eat.wav",
	"powerup": "res://sfx/powerup.wav",
	"expire": "res://sfx/expire.wav",
	"crash": "res://sfx/crash.wav",
}

var _streams := {}  # event -> AudioStream, loaded once
var _player := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_player)
	for event in FILES:
		_streams[event] = load(FILES[event])


## Hook up a session's signals. Call again with the new session after a restart.
func listen(session: Session) -> void:
	session.ate_fruit.connect(play.bind("eat"))
	session.powerup_collected.connect(func(_powerup): play("powerup"))
	session.powerup_expired.connect(func(_powerup): play("expire"))
	session.crashed.connect(play.bind("crash"))


func play(event: String) -> void:
	_player.stream = _streams[event]
	_player.play()
