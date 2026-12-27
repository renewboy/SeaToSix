extends Node
## Dry material contacts, the responding surface, and a diffuse reflection
## from the other wall have independent positions in the spiral.
enum { RAIL, PIPE, IRON, FOOT, PANE, DOOR, CHIME, KNUCKLE, PIPE_RETURN, IRON_RETURN,
		SECOND_STEP, EXTRA_TAP, PIPE_AIR, IRON_AIR }
const IMPACTS := [
	preload("res://sound/detail/banister.wav"),
	preload("res://sound/detail/drain.wav"),
	preload("res://sound/detail/iron_tap.wav"),
	preload("res://sound/detail/step.wav"),
	preload("res://sound/detail/glass_tap.wav"),
	preload("res://sound/detail/door.wav"),
	preload("res://sound/detail/chimes.wav"),
	preload("res://sound/detail/board.wav"),
	preload("res://sound/detail/hollow.wav"),
	preload("res://sound/detail/landing.wav"),
	preload("res://sound/detail/sole.wav"),
	preload("res://sound/detail/board_soft.wav"),
	preload("res://sound/detail/hollow_air.wav"),
	preload("res://sound/detail/landing_air.wav"),
]

var _contact := Vector3.ZERO
var _bedroom := false
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0


func prepare(bedroom := false) -> void:
	if not _voices.is_empty():
		return
	_bedroom = bedroom
	for i in (4 if bedroom else 12):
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
			if (i in [KNUCKLE,EXTRA_TAP]) == bedroom and not AudioServer.is_stream_registered_as_sample(IMPACTS[i]):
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
	elif index in [FOOT,SECOND_STEP]:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera:
			source = camera.global_transform*Vector3(.19 if _next%2 else -.19,-1.5,-.6)
	elif index in [PIPE_RETURN,IRON_RETURN]:
		source += Vector3(-.71 if index==PIPE_RETURN else .78,.86,-1.14)
	elif index in [PIPE_AIR,IRON_AIR]:
		# Project diffuse sound onto the far masonry. More of the distant
		# stairwell is audible when the upper flights open.
		var open: float = get_parent().gallery.winding
		source.x = 1.85 if _contact.x<0. else -1.85
		source += Vector3(0,1.04+2.13*open,-.71-.94*open)
		level += 7.*open
	voice.global_position = source
	voice.stream = IMPACTS[index]
	voice.volume_db = level+linear_to_db(power)
	voice.pitch_scale = pitch
	voice.play()


func hit(which: int, echo: bool, power: float, position := .5) -> void:
	if echo:
		_play(PIPE_RETURN if which == PIPE else IRON_RETURN,-9.,.963,power)
		_play(PIPE_AIR if which == PIPE else IRON_AIR,-24.,.963,power)
	else:
		_play(which,-7.,.965+.07*position,power)
		if which in [PIPE,IRON,RAIL]:
			_play(PIPE_AIR if which==PIPE else IRON_AIR,-27.,.98,power)


func knuckle(extra: bool, power := 1.) -> void:
	_play(EXTRA_TAP if extra else KNUCKLE,-4.,.98 if extra else 1.,power*(.49 if extra else 1.))


func step(index: int) -> void:
	_play(SECOND_STEP if index else FOOT,-13.,.98,1.)


func ring(power: float) -> void:
	_play(RAIL,-9.,.74,power)
