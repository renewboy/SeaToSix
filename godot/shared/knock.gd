extends Node
## Stereo impacts with their early reflections baked in. The bedroom has a short, dry tail.

enum { RAIL, PIPE, IRON, FOOT, PANE, DOOR, CHIME, KNUCKLE, PIPE_RETURN, IRON_RETURN }
const IMPACTS := [
	preload("res://floors/echo/rail.res"),
	preload("res://floors/echo/pipe.res"),
	preload("res://floors/echo/iron.res"),
	preload("res://floors/echo/foot.res"),
	preload("res://floors/echo/pane.res"),
	preload("res://floors/echo/door.res"),
	preload("res://floors/echo/chime.res"),
	preload("res://floors/echo/knuckle.res"),
	preload("res://floors/echo/pipe_answer.res"),
	preload("res://floors/echo/iron_answer.res")
]

var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func prepare(bedroom := false) -> void:
	if DisplayServer.get_name() == "headless" or not _voices.is_empty():
		return
	for i in (4 if bedroom else 9):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_voices.append(player)
	if OS.has_feature("web"):
		for i in IMPACTS.size():
			if (i == KNUCKLE) == bedroom and not AudioServer.is_stream_registered_as_sample(IMPACTS[i]):
				AudioServer.register_stream_as_sample(IMPACTS[i])


func silence() -> void:
	for voice in _voices:
		voice.stop()
	_next = 0


func _exit_tree() -> void:
	silence()


func _play(index: int, level: float, pitch: float, power: float) -> void:
	if _voices.is_empty() or power <= 0.:
		return
	var voice := _voices[_next]
	_next = (_next+1)%_voices.size()
	voice.stream = IMPACTS[index]
	voice.volume_db = level+linear_to_db(power)
	voice.pitch_scale = pitch
	voice.play()


func hit(which: int, echo: bool, power: float, position := .5) -> void:
	if echo:
		_play(PIPE_RETURN if which == PIPE else IRON_RETURN,-12.,.937,power)
	else:
		_play(which,-8.,.965+.07*position,power)


func knuckle(extra: bool, power := 1.) -> void:
	_play(KNUCKLE,-6.,.946 if extra else 1.,power*(.54 if extra else 1.))


func step(index: int) -> void:
	_play(FOOT,-15.,1.09 if index else .94,1.)


func ring(power: float) -> void:
	_play(RAIL,-9.,.74,power)
