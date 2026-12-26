extends Node

const SURF = preload("res://sound/courtyard.mp3")
const SCORE = preload("res://sound/sea_light.mp3")
const CALL = preload("res://sound/call.mp3")
const CLOTH = preload("res://sound/billow.wav")
const GRIP = preload("res://sound/fold.wav")
const LEAP = preload("res://sound/leap.wav")

var muted := false
var surf: AudioStreamPlayer
var piano: AudioStreamPlayer
var breath: AudioStreamPlayer
var score_target := -5.0


func _ready() -> void:
	surf = _voice(SURF, -3.0)
	piano = _voice(SCORE, -5.5)
	breath = _voice(CALL, -9.0)


func _voice(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.volume_db = db
	add_child(voice)
	return voice


func begin() -> void:
	if not surf.playing:
		surf.play()
	piano.stop()
	breath.stop()
	piano.volume_db = -6
	score_target = -6


func music() -> void:
	if not piano.playing:
		piano.play()


func sing(pitch: float) -> void:
	breath.pitch_scale = pitch
	breath.play()


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)


func _process(dt: float) -> void:
	var level := score_target - (3.0 if breath.playing else 0.0)
	piano.volume_db = move_toward(piano.volume_db, level, 4.0 * dt)


func _one(stream: AudioStream, db: float, pitch: float) -> void:
	var source := _voice(stream, db)
	source.finished.connect(source.queue_free)
	source.pitch_scale = pitch
	source.play()


func take() -> void:
	_one(GRIP, -11.0, randf_range(0.99, 1.14))


func flap(strength: float) -> void:
	_one(CLOTH, -13.5 + 6.5 * strength, randf_range(0.94, 1.05) - 0.16 * strength)


func ripple(tone: float = 1.0) -> void:
	_one(LEAP, -8.0, tone)
