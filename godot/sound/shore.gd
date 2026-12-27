extends Node
## One soundstage follows its chapter. The journey fades it before unmounting it.
const SURF := preload("res://sound/courtyard.mp3")
const COVER := preload("res://sound/cover.mp3")
const SCORE := preload("res://sound/sea_light.mp3")
const CALL := preload("res://sound/call.mp3")
const CLOTH := preload("res://sound/billow.wav")
const GRIP := preload("res://sound/hand.wav")
const TOSS := preload("res://sound/toss.wav")
const DROP := preload("res://sound/water.wav")
const HARBOUR := preload("res://sound/harbour.mp3")
const HOME := preload("res://sound/home.mp3")
const PERFORMANCES := {
	&"street_show": [preload("res://sound/shows/street.mp3"),-5.2],
	&"pod_show": [preload("res://sound/shows/pod.mp3"),-9.5],
	&"harbour_show": [preload("res://sound/shows/harbour.mp3"),-4.],
	&"hall_show": [preload("res://sound/shows/hall.mp3"),-6.]
}
const SPOUT := preload("res://sound/shows/spout.mp3")
const BILLOW := preload("res://sound/shows/cloth.mp3")
const ASCENT := preload("res://sound/shows/ascent.mp3")
const SEA := preload("res://sound/sea.mp3")
const FAN := preload("res://sound/fan.mp3")
const PENCIL := preload("res://sound/detail/pencil.mp3")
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
const LINES := {
	&"where_phone": preload("res://sound/detail/where_phone.mp3"),
	&"no_sea": preload("res://sound/detail/no_sea.mp3"),
	&"big_surf": preload("res://sound/detail/big_surf.mp3"),
	&"carry_sea": preload("res://sound/detail/carry_sea.mp3"),
	&"two_melons": preload("res://sound/detail/two_melons.mp3"),
	&"arrived": preload("res://sound/detail/arrived.mp3"),
	&"egg_line": preload("res://sound/detail/egg_line.mp3"),
	&"both": preload("res://sound/detail/both.mp3"),
	&"welcome": preload("res://sound/detail/welcome.mp3"),
	&"wait_fish": preload("res://sound/detail/wait_fish.mp3"),
	&"where": preload("res://sound/detail/where.mp3"),
}
const LANE := preload("res://sound/detail/lane.mp3")
const WINDOWS := preload("res://sound/detail/windows.mp3")
const CHANNEL := preload("res://sound/detail/channel.mp3")
const SETTING := preload("res://sound/detail/setting.mp3")
const SEWN := preload("res://sound/detail/sewn.mp3")
const FINGERS := preload("res://sound/detail/fingers.wav")
const HEM := preload("res://sound/detail/hem.wav")
const SPRAY := preload("res://sound/detail/spray.wav")
const POUR := preload("res://sound/detail/pour.wav")
const GLASS_TAP := preload("res://sound/detail/glass_tap.wav")
const THREAD := preload("res://sound/detail/thread.wav")
const TOGETHER := preload("res://sound/detail/together.wav")
const GUITAR := preload("res://sound/detail/guitar.mp3")
const GLASS := preload("res://sound/detail/glass.mp3")
const KEYS := preload("res://sound/detail/keys.mp3")
const FOLEY := {
	&"phone": [preload("res://sound/detail/phone.mp3"),-7.,1.],
	&"sparrows": [preload("res://sound/detail/sparrows.mp3"),-6.,1.],
	&"horn": [preload("res://sound/detail/horn.mp3"),-5.,1.],
	&"fruit": [preload("res://sound/detail/fruit.mp3"),-7.,1.],
	&"cat": [preload("res://sound/detail/cat.mp3"),-6.,1.],
	&"lid": [preload("res://sound/detail/lid.mp3"),-6.,1.],
	&"steam": [preload("res://sound/detail/steam.mp3"),-7.,1.],
	&"melon": [preload("res://sound/detail/melon.mp3"),-13.,1.],
	&"boil": [preload("res://sound/detail/boil.mp3"),-7.,1.],
}
const SILENT := -70.
const EXIT := .30
var muted := false
var surf: AudioStreamPlayer
var piano: AudioStreamPlayer
var breath: AudioStreamPlayer
var score_target := -5.
var _sea: AudioStreamPlayer
var line: AudioStreamPlayer
var motif: AudioStreamPlayer
var _lane: AudioStreamPlayer
var _fade_line: Tween
var _duck_line := 0.
var _touch := .5
var _room: AudioStreamPlayer
var _pencil: AudioStreamPlayer
var _sketch: AudioStreamMP3
var _chalk := 0.
var _paper: AudioStreamPlayer
var _effects: Array[AudioStreamPlayer2D] = []
var _voices: Array[AudioStreamPlayer] = []
var _sources: Array[AudioStreamPlayer3D] = []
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
var _call_back := -1.
var _recognised := false
var _sailing := false
var _motif_end := INF
var _fan: AudioStreamPlayer3D
var _whale_time := -1.
var _home_pitch := .96
var _score_end := INF
var _call_end := INF
var _performing := false
var _beat_time := 0.
var _audio_cursor := 0.
var _cursor_usec := 0
var _pause_usec := 0
var _output_delay := 0.


# Register one long clip per frame while the browser's loader is visible.
const STARTUP := [COVER,SURF,SEA,FAN,HARBOUR,SCORE,CALL,HOME,LANE,GUITAR,GLASS,KEYS,WINDOWS,
	CHANNEL,SETTING,SEWN,LINES[&"where_phone"],LINES[&"big_surf"],LINES[&"no_sea"],LINES[&"carry_sea"]]


func _ready() -> void:
	# Players are scene-owned, including the short foley pool. No timers survive
	# a replay. A finger crossing a threshold repeatedly cannot pile up voices.
	surf = _voice(SURF)
	piano = _voice(SCORE)
	piano.finished.connect(_music_ended)
	breath = _voice(CALL)
	_sea = _voice(SEA)
	_room = _voice(FAN)
	_pencil = _voice(PENCIL)
	_paper = _voice(PAPER)
	line = _voice(null)
	motif = _voice(null)
	_lane = _voice(LANE)
	for i in 6:
		var fx := AudioStreamPlayer2D.new()
		fx.max_distance = 7500.
		fx.panning_strength = .77
		add_child(fx)
		_effects.append(fx)


func _voice(stream: AudioStream) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.volume_db = SILENT
	add_child(voice)
	_voices.append(voice)
	return voice


func _exit_tree() -> void:
	for v in _voices+_effects+_sources:
		v.stop()


func _start(voice: AudioStreamPlayer) -> void:
	if not voice.playing:
		voice.volume_db = -48.
		voice.play()


func enter(index: int, ending := false, in_transit := false) -> void:
	_floor = index
	_ending = ending
	_age = 0.
	if index==1 or ending:
		_start(_lane)
	elif index in [3,5,6]:
		_lane.stream = WINDOWS
		_lane.volume_db = -58.
		_lane.play(3.57*index)
	if index in [0,1,3] or ending:
		_start(surf)
	if index!=4:
		_start(_sea)
	if index==6 and not ending and get_parent() is Node3D:
		if not _fan:
			_fan = AudioStreamPlayer3D.new()
			add_child(_fan)
			_fan.stream = FAN
			_fan.unit_size = 3.65
			_fan.volume_db = -54.
			_fan.panning_strength = 1.46
			_fan.max_db = .0
			_fan.global_position = get_parent().room.global_position+Vector3(.801,1.252,.426)
		_fan.play()
	elif index>=3 and not ending:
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
	elif _floor==0:
		_score(COVER,0.,1.,-8.5)
	elif _floor==3:
		_score(HARBOUR,11.1,.914,-6.)


func begin() -> void:
	# The alley and free-look camera share the same continuous sound bed.
	_floor = 2
	if _lane.stream!=WINDOWS:
		_lane.stream = WINDOWS
		_start(_lane)
	_start(surf)
	_start(_sea)
	piano.stop()
	breath.stop()
	for voice in _effects:
		voice.stop()
	line.stop()
	motif.stop()
	_cooldown.clear()
	_duck = 0.
	_camera = 0.


func leave(fade_seconds := EXIT) -> void:
	if _leaving:
		return
	_leaving = true
	if _fan and _fan.playing:
		create_tween().tween_property(_fan,"volume_db",SILENT,fade_seconds)
	var fade: Tween
	for v in _voices+_effects+_sources:
		if v.playing:
			if not fade:
				fade = create_tween().set_parallel(true)
			fade.tween_property(v,"volume_db",SILENT,fade_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func sea_view(amount: float) -> void:
	_camera = clampf(amount,0.,1.)


func _score(stream: AudioStream, start: float, rate: float, db: float, seconds := INF) -> void:
	if _leaving:
		return
	_performing = false
	piano.stream = stream
	piano.pitch_scale = rate
	piano.volume_db = db-16.
	score_target = db
	_score_end = _age+seconds
	piano.play(start)


func _music_ended() -> void:
	if _performing:
		_beat_time = piano.stream.get_length()
	_performing = false


func _notification(what: int) -> void:
	if what==NOTIFICATION_PAUSED and _performing:
		_pause_usec = Time.get_ticks_usec()
	elif what==NOTIFICATION_UNPAUSED and _pause_usec>0:
		_cursor_usec += Time.get_ticks_usec()-_pause_usec
		_pause_usec = 0


func _audible_time(position: float, now_usec: int) -> float:
	# The Web sample cursor comes in blocks, and without an AudioWorklet
	# it can stay at zero. Bridge gaps from the last sample, never from the
	# simulation delta (limited to 80 ms per frame on a slow device).
	if position>_audio_cursor:
		_audio_cursor = position
		_cursor_usec = now_usec
	var since := (now_usec-_cursor_usec)*.000001
	_beat_time = maxf(_beat_time,_audio_cursor+since-_output_delay)
	return _beat_time


func show_time(fallback: float) -> float:
	if DisplayServer.get_name()=="headless" or not get_parent().is_processing():
		return fallback
	if not _performing or not piano.playing:
		return maxf(_beat_time,fallback)
	if _pause_usec>0 or piano.stream_paused:
		return _beat_time
	var position := piano.get_playback_position()
	if not OS.has_feature("web"):
		position += AudioServer.get_time_since_last_mix()
	return _audible_time(position,Time.get_ticks_usec())


func music() -> void:
	if not piano.playing:
		_score(SCORE,0.,1.,-3.5)


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),value)


func point(at: Vector2) -> void:
	_touch = clampf(at.x/1600.,.04,.96)


func transfer(kind: StringName, result: int, power: float, at: Vector2) -> void:
	point(at)
	if _leaving or _floor==4 or _ending or kind==&"":
		return
	if kind==&"gather" and result>0:
		_hit(HEM,-10.)
	elif result<0:
		var back := GRIP if kind in [&"linen",&"cotton",&"kerchief",&"thread",&"fold"] else FINGERS
		_hit(back,-20.+power*4.,.81+.12*power,.24)
	elif power>.43 and kind in [&"red",&"kerchief",&"swim",&"shirt",&"wheels",&"awning",&"skiff"]:
		_hit(FINGERS,-25.+power*8.,.89+.27*power,.27)


func _phrase(stream: AudioStream, db: float, speed := 1.) -> void:
	_motif_end = INF
	motif.stream = stream
	motif.pitch_scale = speed
	motif.volume_db = db
	motif.play()


func hush() -> void:
	if line.playing and (not _fade_line or not _fade_line.is_valid()):
		_fade_line = create_tween()
		_fade_line.tween_property(line,"volume_db",SILENT,.16)
		_fade_line.tween_callback(line.stop)


func _speak(key: StringName) -> void:
	if _fade_line and _fade_line.is_valid():
		_fade_line.kill()
	line.stream = LINES[key]
	line.volume_db = -3.
	line.play()


func world(event: StringName, point_3d: Vector3) -> void:
	if _leaving:
		return
	var clip: AudioStream
	var db := -9.
	var rate := 1.
	match event:
		&"through_pipe":
			clip = preload("res://sound/detail/pipe_flow.mp3")
		&"beyond_wall":
			clip = preload("res://sound/detail/neighbour.mp3")
			db = -6.
		&"receiver":
			clip = FOLEY[&"phone"][0]
			rate = .81
		&"pedal":
			clip = BELL
			rate = .86
		&"shutters":
			clip = GATE
			rate = 1.25
		&"bamboo":
			clip = STICKS
		&"splash":
			clip = DROP
			rate = 1.24
		&"paws":
			clip = FOLEY[&"cat"][0]
		&"wings":
			clip = FOLEY[&"sparrows"][0]
		&"soup":
			clip = SPOON
		_:
			return
	if _age<_cooldown.get(clip,-1.):
		return
	_cooldown[clip] = _age+.31
	var v: AudioStreamPlayer3D
	for source in _sources:
		if not source.playing:
			v = source
			break
	if not v:
		if _sources.size()>=5:
			return
		v = AudioStreamPlayer3D.new()
		v.panning_strength = 1.46
		v.max_db = .0
		v.attenuation_filter_cutoff_hz = 4200.
		_sources.append(v)
		add_child(v)
	v.unit_size = 5.6 if _floor==4 else 3.85
	v.global_position = point_3d
	v.stream = clip
	v.pitch_scale = rate
	v.volume_db = db
	v.play()


func _hit(stream: AudioStream, db: float, rate := 1., spacing := .094) -> void:
	if _leaving or _age < _cooldown.get(stream,-1.):
		return
	_cooldown[stream] = _age + spacing
	for voice in _effects:
		if not voice.playing:
			voice.position = get_viewport().get_visible_rect().size*Vector2(.5+(_touch-.5)*.8,.5)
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
	if PERFORMANCES.has(event):
		var part: Array = PERFORMANCES[event]
		motif.stop()
		if event==&"hall_show":
			# Finish the spiral gesture before the arranged first downbeat.
			for effect in _effects:
				if effect.stream==SHELL:
					effect.stop()
			_duck = 0.
		_score(part[0],.0,1.,part[1])
		piano.volume_db = score_target
		_beat_time = 0.
		_audio_cursor = 0.
		_cursor_usec = Time.get_ticks_usec()
		_pause_usec = 0
		_output_delay = AudioServer.get_output_latency()
		_performing = true
		return
	if LINES.has(event):
		_speak(event)
		if event==&"carry_sea":
			_phrase(GUITAR,-7.)
		return
	if event==&"horn" and _floor==3 and not _sailing:
		_sailing = true
		_phrase(CHANNEL,-8.)
		_score_end = _age+2.6
	if FOLEY.has(event):
		var fx: Array = FOLEY[event]
		_hit(fx[0],fx[1],fx[2],.46)
		if event==&"steam":
			_hit(FOLEY[&"boil"][0],-12.,.86)
		return
	match event:
		&"show_stop":
			if _performing:
				_performing = false
				_score_end = _age+.24
		&"spout":
			_hit(SPOUT,-11.5,clampf(value,.81,1.18),.21)
		&"sheet_pass":
			_phrase(BILLOW,-8.)
		&"fly_home":
			_score(ASCENT,0.,1.,-3.)
		&"cup":
			_hit(GLASS_TAP,-12.,.95)
		&"glint":
			_hit(FINGERS,-14.,1.09)
		&"sunrise":
			_score(SETTING,0.,1.,-6.)
			_motif_end = _age+.81
		&"return_paper":
			_hit(EDGE,-11.,.87)
		&"return_draw":
			if not _sketch:
				_sketch = PENCIL.duplicate() as AudioStreamMP3
				_sketch.loop = false
			_hit(_sketch,-13.,.91)
		&"return_steam":
			_hit(FOLEY[&"steam"][0],-12.,.96)
			_hit(STICKS,-13.,.92)
		&"return_onion":
			_hit(POUR,-12.,.91)
			_hit(SPOON,-15.,.83)
		&"wire", &"return_wire":
			_bell_route = false
			_hit(FOLEY[&"sparrows"][0],-9. if _ending else -7.,.94)
			_hit(HEM,-15.,1.23)
		&"buoys", &"return_buoys":
			_bell_route = false
			_hit(FOLEY[&"fruit"][0],-9.,.95)
			_hit(POUR,-12.,1.15)
		&"fluke":
			_hit(SPRAY,-12.,.93)
		&"little_bell":
			_hit(preload("res://sound/detail/shopbell.wav"),-11.)
		&"thread":
			_hit(THREAD,-11.)
		&"ebb":
			_phrase(SEWN,-8.)
		&"familiar":
			# A second voice is heard only when the player lingers. Draw the
			# existing score down before the new phrase takes the foreground.
			if not _recognised and not motif.playing:
				_recognised = true
				if _floor==2:
					_phrase(GLASS,-11.,.89)
				elif _floor==5:
					_phrase(GUITAR,-10.,.84)
		&"memory_call":
			if _call_back<0. and not line.playing:
				_call_back = _age+.81
		&"take_in":
			_hit(CLOTH,-7.,1.26)
			_hit(STICKS,-14.,1.21)
		&"pin":
			_hit(STICKS,-10.,1.38)
		&"skip_call":
			line.stop()
			motif.stop()
			for voice in _effects:
				if voice.stream==FOLEY[&"phone"][0]:
					voice.stop()
		&"wake", &"home_swell":
			_hit(DIVE,-13.,1.19)
		&"home_tide":
			_hit(JUMP,-11.,.91)
		&"summon", &"home_shell":
			_hit(SHELL,-12.,1.09)
		&"bridge":
			_hit(STICKS,-11.,1.18)
			if not motif.playing:
				_phrase(GLASS,-7.)
		&"skiff":
			_hit(DROP,-11.,.89)
		&"home_touch":
			_hit(TOGETHER,-8.,.93)
			_phrase(KEYS,-7.)
		&"gate":
			line.stop()
			motif.stop()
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
			_motif_end = _age+1.58
		&"plate":
			_hit(SPOON,-10.,.73)
		&"shell":
			_hit(SHELL,-7.,1.32)
		&"pencil":
			_chalk = clampf(value,0.,1.)
		&"shift_preview":
			_aligned = false
		&"shift_cancel":
			_aligned = true
			_paper_move = 0.
		&"unaligned":
			_aligned = false
			_score_end = minf(_score_end,_age+.61)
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
			hush()
		&"memory":
			_listening = false
			_memory = _age
			_whale_time = _age+.57
			if not piano.playing:
				_score(HOME,0.,1.,-3.)
		&"fold":
			_whale_time = -1.
			_score_end = _age+2.34
			_hit(preload("res://sound/fold.wav"),-10.,.98)


func _level(v: Node, target: float, dt: float, speed := 8.) -> void:
	if v.playing:
		var gain := lerpf(db_to_linear(v.volume_db),db_to_linear(target),1.-exp(-dt*speed))
		v.volume_db = maxf(SILENT,linear_to_db(gain))


func _process(dt: float) -> void:
	if _leaving:
		return
	_age += dt
	if _call_back>=0. and _age>=_call_back:
		_call_back = -1.
		_speak(&"where_phone")
		line.volume_db = -11.
	_duck_line = move_toward(_duck_line,float(line.playing),dt*(14. if line.playing else 2.8))
	if _lane.playing:
		var neighbours := -10.
		if _lane.stream==WINDOWS:
			neighbours = -11.-14.*_camera if _floor==2 else -13.
			if _floor==5:
				neighbours = -16.+9.*smoothstep(.26,.91,_exposure)
			if _floor==6:
				neighbours = -24. if _listening or _memory>=0. else -16.
		_level(_lane,neighbours-6.*_duck_line,dt,2.)
	if motif.playing and _age>=_motif_end-.8:
		_level(motif,SILENT,dt,9.)
		if _age>=_motif_end:
			motif.stop()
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
		if _performing:
			under*=.32
		if motif.playing:
			under = maxf(under,10.)
		if _age >= _score_end:
			piano.stop()
		else:
			var release := 41.*smoothstep(_score_end-1.36,_score_end,_age) if is_finite(_score_end) else 0.
			_level(piano,score_target-under-release-4.*_camera-7.*_duck_line,dt,2.9 if _floor==0 else 14.)
	if _floor==5:
		if _chalk>.01:
			_start(_pencil)
			_pencil.pitch_scale = .77+.42*_chalk
			_level(_pencil,-15.+10.*sqrt(_chalk),dt,20.)
			_chalk = maxf(0.,_chalk-3.3*dt)
		elif _pencil.playing:
			_level(_pencil,SILENT,dt,31.)
			if _pencil.volume_db< -49.:
				_pencil.stop()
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
	if _floor==0:
		air = -14.+6.*_camera
		sea = -13.+13.*_camera
	elif _ending or _floor==1:
		air = -5.
		sea = -10.
	elif _floor==2:
		air = -3.-13.*_camera
		sea = -10.+12.*_camera
	elif _floor==3:
		sea = -10.
		room = -7.
	elif _floor==4:
		room = -28. if _performing else -15.
	elif _floor==5:
		sea = -19.+17.*smoothstep(.2,.68,_exposure)
		room = -5.-9.*smoothstep(.2,.68,_exposure)
	elif _floor==6:
		sea = -17. if _listening else -10.
		room = -12. if _listening else -6.
		if _memory>=0.:
			sea += 6.*smoothstep(.0,1.2,_age-_memory)*(1.-smoothstep(4.6,6.6,_age-_memory))
	_level(surf,air-5.*_duck_line,dt)
	_level(_sea,sea-6.*_duck_line,dt)
	_level(_room,room-4.*_duck_line,dt)
	if _fan:
		_level(_fan,room-4.*_duck_line,dt)
