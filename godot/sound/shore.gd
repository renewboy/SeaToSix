extends Node
## One soundstage follows its chapter. The journey fades it before unmounting it.
const SURF := preload("res://sound/courtyard.mp3")
const SCORE := preload("res://sound/sea_light.mp3")
const CALL := preload("res://sound/call.mp3")
const CLOTH := preload("res://sound/billow.wav")
const GRIP := preload("res://sound/hand.wav")
const TOSS := preload("res://sound/toss.wav")
const DROP := preload("res://sound/water.wav")
const HARBOUR := preload("res://sound/harbour.mp3")
const HOME := preload("res://sound/home.mp3")
const SEA := preload("res://sound/sea.mp3")
const FAN := preload("res://sound/fan.mp3")
const PAPER := preload("res://sound/paper.wav")
const GATE := preload("res://sound/gate.wav")
const BELL := preload("res://sound/bell.wav")
const AWNING := preload("res://sound/awning.wav")
const JUMP := preload("res://sound/jump.wav")
const DIVE := preload("res://sound/dive.wav")
const SPOON := preload("res://sound/spoon.wav")
const STICKS := preload("res://sound/sticks.wav")
const EDGE := preload("res://sound/paper_edge.wav")
const SHELL := preload("res://sound/shell.wav")
const SILENT := -70.
const EXIT := .30
var muted := false
var surf: AudioStreamPlayer
var piano: AudioStreamPlayer
var breath: AudioStreamPlayer
var score_target := -5.
var _sea: AudioStreamPlayer
var _room: AudioStreamPlayer
var _paper: AudioStreamPlayer
var _effects: Array[AudioStreamPlayer] = []
var _voices: Array[AudioStreamPlayer] = []
var _cooldown := {}
var _age := 0.
var _floor := 2
var _ending := false
var _bell_route := false
var _camera := 0.
var _exposure := -1.
var _paper_move := 0.
var _aligned := false
var _leaving := false
var _duck := 0.
var _listening := false
var _memory := -1.
var _whale_time := -1.
var _home_pitch := .96
var _score_end := INF
var _call_end := INF


# Web Audio decodes these long clips on first use. Do that work during the
# existing load, before the lens reaches the sea and the first score cue.
static func warm_bay() -> void:
	for sound: AudioStream in [SURF,SEA,FAN,HARBOUR,SCORE,CALL,HOME]:
		if not AudioServer.is_stream_registered_as_sample(sound):
			AudioServer.register_stream_as_sample(sound)


func _ready() -> void:
	# Players are scene-owned, including the short foley pool. No timers survive
	# a replay. A finger crossing a threshold repeatedly cannot pile up voices.
	surf = _voice(SURF)
	piano = _voice(SCORE)
	breath = _voice(CALL)
	_sea = _voice(SEA)
	_room = _voice(FAN)
	_paper = _voice(PAPER)
	for i in 6:
		_effects.append(_voice(null))


func _voice(stream: AudioStream) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.volume_db = SILENT
	add_child(voice)
	_voices.append(voice)
	return voice


func _exit_tree() -> void:
	for v in _voices:
		v.stop()


func _start(voice: AudioStreamPlayer) -> void:
	if not voice.playing:
		voice.volume_db = -48.
		voice.play()


func enter(index: int, ending := false, in_transit := false) -> void:
	_floor = index
	_ending = ending
	_age = 0.
	if index in [1,3] or ending:
		_start(surf)
	if index!=4:
		_start(_sea)
	if index>=3 and not ending:
		_start(_room)
	if not in_transit:
		start_scene_music()


# These are heard where the camera passes the physical source.
func passing(destination: int) -> void:
	match destination:
		1: _hit(CLOTH,-16.,.91)
		2: _hit(CLOTH,-16.,1.04)
		3: _hit(CLOTH,-19.,1.16)
		4: _hit(SHELL,-15.,.93)
		5: _hit(EDGE,-16.,.94)
		6: _hit(GRIP,-16.,.91)
		7: _hit(DROP,-12.,1.09)


func start_scene_music() -> void:
	if _ending:
		_score(HARBOUR,0.,.96,-4.,5.12)
	elif _floor==3:
		_score(HARBOUR,11.1,.914,-6.)


func begin() -> void:
	# The alley and free-look camera share the same continuous sound bed.
	_floor = 2
	_start(surf)
	_start(_sea)
	piano.stop()
	breath.stop()
	for voice in _effects:
		voice.stop()
	_cooldown.clear()
	_duck = 0.
	_camera = 0.


func leave(fade_seconds := EXIT) -> void:
	if _leaving:
		return
	_leaving = true
	var fade: Tween
	for v in _voices:
		if v.playing:
			if not fade:
				fade = create_tween().set_parallel(true)
			fade.tween_property(v,"volume_db",SILENT,fade_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func sea_view(amount: float) -> void:
	_camera = clampf(amount,0.,1.)


func _score(stream: AudioStream, start: float, rate: float, db: float, seconds := INF) -> void:
	if _leaving:
		return
	piano.stream = stream
	piano.pitch_scale = rate
	piano.volume_db = db-16.
	score_target = db
	_score_end = _age+seconds
	piano.play(start)


func music() -> void:
	if not piano.playing:
		_score(SCORE,0.,1.,-3.5)


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),value)


func _hit(stream: AudioStream, db: float, rate := 1., spacing := .094) -> void:
	if _leaving or _age < _cooldown.get(stream,-1.):
		return
	_cooldown[stream] = _age + spacing
	for voice in _effects:
		if not voice.playing:
			voice.stream = stream
			voice.volume_db = db
			voice.pitch_scale = rate
			voice.play()
			_duck = maxf(_duck,.39)
			return


func _song(pitch: float, db: float, duration: float) -> void:
	breath.pitch_scale = pitch
	breath.volume_db = db
	breath.play()
	_call_end = _age+duration


func sing(pitch: float) -> void:
	if _floor==1:
		# The shop relays the local material from wheel to wheel or canopy to canopy.
		_hit(BELL if _bell_route else TOSS,-9. if _bell_route else -12.,pitch,.139)
	elif _floor==6:
		_home_pitch = pitch
	elif _floor==2:
		_song(pitch,-12.,4.27)


func take() -> void:
	if _floor==1:
		_hit(STICKS,-13.,.77)
	elif _floor==5 and not _aligned:
		_hit(EDGE,-14.,1.16)
	elif _floor in [3,5]:
		_hit(DROP,-14.,1.29)
	else:
		_hit(GRIP,-10.,randf_range(.99,1.075))


func flap(strength: float) -> void:
	var power := clampf(strength,0.,1.)
	if _floor==3:
		_hit(DROP,-16.,.76)
	elif _floor==6:
		# A short attack clears the bedding for the first knuckle tap at +0.43 s.
		_hit(TOSS,-12.+power*5.,1.04)
	elif _floor==1:
		if not _bell_route:
			_hit(TOSS,-16.+4.*power,.89)
	else:
		_hit(CLOTH,-15.+6.*power,1.1-.23*power,.28)


func ripple(tone := 1.) -> void:
	if _floor==4:
		_hit(SHELL,-9.,.86)
	elif _ending:
		_hit(DROP,-9.,tone)
	else:
		_hit(DROP,-10.,tone,.15)


func cue(event: StringName, value := 1.) -> void:
	if _leaving:
		return
	match event:
		&"gate":
			_hit(GATE,-9.)
			_score(HARBOUR,0.,1.,-5.)
		&"bell", &"return_bell":
			_bell_route = true
			_hit(BELL,-4.,.93 if _ending else 1.)
		&"awning", &"return_awning":
			_bell_route = false
			_hit(AWNING,-6.,.95 if _ending else 1.)
		&"bamboo":
			_hit(STICKS,-6.,.97)
		&"jump":
			_hit(JUMP,-4.,1.03)
		&"dive":
			_hit(DIVE,-4.,.95)
		&"spoon":
			_hit(SPOON,-8.,1.04,.24)
		&"sticks":
			_hit(STICKS,-6.,1.06)
			_score_end = _age+2.25
		&"plate":
			_hit(SPOON,-10.,.73)
		&"shell":
			_hit(SHELL,-7.,1.32)
		&"paper":
			if _floor==5:
				if _exposure>=0.:
					_paper_move += absf(value-_exposure)
				_exposure = value
		&"aligned":
			_aligned = true
			_hit(STICKS,-7.,.84)
			_score(SCORE,30.78,.961,-3.,9.6)
		&"listen":
			_listening = true
		&"memory":
			_listening = false
			_memory = _age
			_whale_time = _age+.57
			if not piano.playing:
				_score(HOME,0.,1.,-3.)
		&"fold":
			_whale_time = -1.
			_score_end = _age+2.34
			_hit(GRIP,-9.,.855)


func _level(v: AudioStreamPlayer, target: float, dt: float, speed := 8.) -> void:
	if v.playing:
		var gain := lerpf(db_to_linear(v.volume_db),db_to_linear(target),1.-exp(-dt*speed))
		v.volume_db = maxf(SILENT,linear_to_db(gain))


func _process(dt: float) -> void:
	if _leaving:
		return
	_age += dt
	_duck = maxf(0.,_duck-dt)
	if _whale_time>=0. and _age>=_whale_time:
		_whale_time = -1.
		_song(_home_pitch,-17.,4.5)
	if breath.playing:
		if _age>=_call_end:
			breath.stop()
		elif _age>_call_end-.61:
			breath.volume_db = move_toward(breath.volume_db,SILENT,dt*82.)
	if piano.playing:
		var under := 4. if breath.playing else 3.*smoothstep(0.,.33,_duck)
		if _age >= _score_end:
			piano.stop()
		else:
			var release := 41.*smoothstep(_score_end-1.36,_score_end,_age) if is_finite(_score_end) else 0.
			_level(piano,score_target-under-release-4.*_camera,dt,14.)
	if _floor==5:
		# Measure travel, not wall-clock time. A held curl falls silent.
		var speed := clampf(_paper_move/maxf(.005,dt),0.,1.)
		_paper_move = 0.
		if speed>.005 and not _aligned:
			_start(_paper)
			_paper.pitch_scale = .77+.41*speed
			_level(_paper,-18.+9.*sqrt(speed),dt,27.)
		elif _paper.playing:
			_level(_paper,SILENT,dt,32.)
			if _paper.volume_db < -55.:
				_paper.stop()
	var air := -10.
	var sea := -12.
	var room := -12.
	if _ending or _floor==1:
		air = -5.
		sea = -10.
	elif _floor==2:
		air = -3.-13.*_camera
		sea = -10.+12.*_camera
	elif _floor==3:
		sea = -10.
		room = -7.
	elif _floor==4:
		room = -15.
	elif _floor==5:
		sea = -19.+17.*smoothstep(.2,.68,_exposure)
		room = -5.-9.*smoothstep(.2,.68,_exposure)
	elif _floor==6:
		sea = -17. if _listening else -10.
		room = -12. if _listening else -6.
		if _memory>=0.:
			sea += 6.*smoothstep(.0,1.2,_age-_memory)*(1.-smoothstep(4.6,6.6,_age-_memory))
	_level(surf,air,dt)
	_level(_sea,sea,dt)
	_level(_room,room,dt)
