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

var _contact := Vector3.ZERO
var _bedroom := false
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0


func prepare(bedroom := false) -> void:
	if not _voices.is_empty():
		return
	_bedroom = bedroom
	for i in (4 if bedroom else 9):
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 1.55 if bedroom else 4.85
		player.max_db = .0
		player.panning_strength = 1.35
		player.attenuation_filter_cutoff_hz = 5200.
		player.attenuation_filter_db = -9.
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


func locate(point: Vector3) -> void:
	_contact = point


func _play(index: int, level: float, pitch: float, power: float) -> void:
	if _voices.is_empty() or power <= 0.:
		return
	var voice := _voices[_next]
	_next = (_next+1)%_voices.size()
	var source := _contact
	if _bedroom:
		source = get_parent().room.global_position+Vector3(-.52,1.01,1.22)
	elif index==FOOT:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera:
			source = camera.global_transform*Vector3(.19 if _next%2 else -.19,-1.5,-.6)
	elif index in [PIPE_RETURN,IRON_RETURN]:
		source += Vector3(-.71 if index==PIPE_RETURN else .78,.86,-1.14)
	voice.global_position = source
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
