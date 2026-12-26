extends "res://shared/floor.gd"

const Gallery := preload("res://floors/echo/gallery.gd")
const Chime := preload("res://shared/knock.gd")

enum { NEAR, PIPE, UPSTAIRS, FOOT, WINDOW, DOOR, BELL }
enum { WAKE, DISCOVER, COMPARE, SEND, CLIMB }
const CUT := 158.0
const WAIT := 0.84
const EXTRA := 0.56

var gallery := Gallery.new()
var chime := Chime.new()
var phase := WAKE
var touched := -1
var selected := -1
var answered := false
var amount := 0.0
var origin := Vector2.ZERO
var start := 0.0
var reach := 0.0
var pulse_time := -8.0
var reply_time := -8.0
var jump := -8.0
var beats: Array[float] = []
var intervals: Array[float] = []
var pending: Array[float] = []
var taps_returned := 0
var _footsteps := 0
var _heard := [false, false, false]
var _answer: Array[float] = []
var _charge := 0.0
var _found: Array[int] = []
var _replay_beats: Array[float] = []
var _replay_index := 0
var _replay_time := -1.
var _last_note := -10.
var _last_side := -1
var _start_turn := 0.
var _through := false


func water_step() -> int:
	return phase*100+_found.size()*10+beats.size()


func build() -> void:
	lens.angle = 54.0
	lens.position = Gallery.EYE
	lens.rotation.x = Gallery.TILT
	lens.force_update_transform()
	environment.background_color = Color("031127")
	environment.ambient_light_color = Color("5197c4")
	environment.ambient_light_energy = 0.23
	contact.set_shader_parameter("mist", 0.0)
	contact.set_shader_parameter("influence", 0.83)
	sun.light_color = Color("b9e7ff")
	sun.light_energy = 0.48
	sun.look_at(Vector3(-0.73,-0.69,0.54))
	add_child(gallery)
	await gallery.build(self)
	await next_frame()
	add_child(chime)
	await next_frame()
	chime.prepare()
	_guide()


func point(which: int, u := 0.62) -> Vector2:
	if which>=WINDOW:
		return at(gallery.landing.listening.contact(which))
	return at(gallery.path(which,u))


func rewind() -> void:
	phase = WAKE
	_through = false
	_start_turn = 0.
	touched = -1
	selected = -1
	answered = false
	amount = 0.
	start = 0.
	reach = 0.
	pulse_time = -8.
	reply_time = -8.
	jump = -8.
	beats.clear()
	intervals.clear()
	pending.clear()
	_answer.clear()
	taps_returned = 0
	_footsteps = 0
	_heard.fill(false)
	_charge = 0.
	chime.silence()
	_found.clear()
	_replay_beats.clear()
	_replay_index = 0
	_replay_time = -1.
	_last_note = -10.
	_last_side = -1
	gallery.quiet()
	_guide()


func _guide() -> void:
	match phase:
		WAKE:
			hint("按住铁扶手，向上拉开再松手",point(NEAR),Vector2(56,-159))
		DISCOVER:
			hint("回声还在往上走")
		COMPARE:
			if not gallery.unlocked[PIPE] and not gallery.unlocked[UPSTAIRS]:
				hint("轻敲窗玻璃或木门，看看光往哪儿走",point(WINDOW))
			elif gallery.unlocked[PIPE] and not _heard[PIPE]:
				hint("敲敲窗下的空管，等它回声",point(PIPE))
			elif gallery.unlocked[UPSTAIRS] and not _heard[UPSTAIRS]:
				hint("敲敲门边的扶手，听它怎么回",point(UPSTAIRS))
			elif not gallery.unlocked[PIPE]:
				hint("再碰一下窗玻璃，或拨一拨风铃",point(WINDOW))
			else:
				hint("再敲敲木门，看看光往哪儿走",point(DOOR))
		SEND:
			hint("哪边多回了一下？拉开那边，松手送浪")
		CLIMB:
			hint("")


func _closest(p: Vector2, branch: int) -> Vector2:
	var answer := Vector2(10000,0)
	var a := point(branch,0.)
	for i in range(1,17):
		var b := point(branch,float(i)/16.)
		var u := clampf((p-a).dot(b-a)/maxf(0.01,a.distance_squared_to(b)),0.,1.)
		var d := p.distance_to(a.lerp(b,u))
		if d < answer.x:
			answer = Vector2(d,(i-1+u)/16.)
		a = b
	return answer


func carrying_water() -> bool:
	return touched in [NEAR,PIPE,UPSTAIRS]


func press(p: Vector2) -> void:
	if completed or phase == CLIMB or phase == DISCOVER or touched >= 0:
		return
	var best := 79.0
	var pick := -1
	var u := 0.5
	for side in range(1 if phase == WAKE else 3):
		var hit := _closest(p,side)
		if hit.x < best:
			pick = side
			best = hit.x
			u = hit.y
	if not pending.is_empty():
		return
	var object := gallery.landing.listening.pick(self,p)
	if object>=WINDOW:
		pick = object
	elif object==PIPE and phase!=WAKE:
		pick = PIPE
		u = 1.
	if pick < 0:
		_guide()
		return
	touched = pick
	origin = p
	amount = 0.0
	if pick>=WINDOW:
		var strike := gallery.landing.listening.strike(self,p,pick,clock)
		gallery.sound_wave(clock,strike,false,.96,pick)
		chime.locate(strike)
		chime.hit(pick,false,.86)
		hint("")
		return
	gallery.ping(clock,pick,u,false,0.73)
	chime.locate(gallery.path(pick,u))
	chime.hit(pick,false,1.,u)
	if pick == NEAR:
		hint("拉开，让它响得更远")
	else:
		hint("松开，听听回声" if phase!=SEND else "轻敲，或拉开送浪")


func drag(p: Vector2) -> void:
	if touched < 0:
		return
	if touched>=WINDOW:
		return
	amount = clampf(origin.distance_to(p)/CUT,0.,1.)
	if amount <= 0.17:
		if touched == NEAR:
			hint("拉开，让它响得更远")
		else:
			hint("松开，听听回声" if phase!=SEND else "轻敲，或拉开送浪")
	else:
		if touched == NEAR:
			hint("松手，让回声爬上楼" if amount >= .78 else "再拉开一点")
		elif phase==SEND:
			hint("松手，送它上楼" if amount >= .65 else "再拉开一点")
		elif touched > NEAR:
			hint("先轻敲，等它回应")


func release(p: Vector2) -> void:
	if touched < 0:
		return
	drag(p)
	var branch := touched
	touched = -1
	var energy := amount
	amount = 0.
	if branch>=WINDOW:
		if branch not in _found:
			_found.append(branch)
			if _found.size()==3:
				gallery.secret = clock
		var receiver := UPSTAIRS if branch==DOOR else PIPE
		gallery.unlocked[receiver] = true
		_last_side = receiver
		_last_note = clock
		_guide()
		return
	if branch == NEAR:
		pulse_time = clock
		reach = .13+.87*energy
		if phase == WAKE and energy >= .78:
			reach = 1.
			_start_turn = gallery.winding
			phase = DISCOVER
			gallery.discovered = clock
			start = clock
			chime.ring(0.94)
			sound.cue(&"shell")
			_guide()
		else:
			_guide()
		return
	if not gallery.unlocked[branch]:
		hint("先敲窗玻璃，或拨一拨风铃" if branch==PIPE else "先敲敲木门",point(WINDOW if branch==PIPE else DOOR))
		return
	if energy>=.65 and phase==SEND and branch==PIPE:
		chime.ring(.34)
		gallery.ping(clock,PIPE,.93,true,.49)
		hint("这边只有回声。再听听另一边",point(UPSTAIRS))
		return
	if energy>=.65 and phase==SEND and branch==UPSTAIRS:
		phase = CLIMB
		start = clock
		pulse_time = clock
		reach = 1.
		memory["rhythm"] = _answer.duplicate()
		memory["echo"] = {"first":_found.front(),"school":_found.size()==3}
		pending.clear()
		beats.clear()
		chime.ring(1.)
		if DisplayServer.get_name() != "headless" and not sound.muted:
			sound.ripple(.89)
		_guide()
		return
	if energy>=.26:
		_guide()
		return
	# Knock bursts end on a pause, or as soon as the third tap arrives.
	if selected!=branch or (not beats.is_empty() and clock-beats.back()>=WAIT):
		beats.clear()
		intervals.clear()
	if branch==PIPE and beats.is_empty():
		var room := gallery.landing.listening
		room.through = clock
		_through = true
		sound.world(&"through_pipe",room.PIPE)
	selected = branch
	if not beats.is_empty():
		intervals.append(clock-beats.back())
	beats.append(clock)
	if beats.size() == 3:
		_queue()
	else:
		hint("还可以再敲两下" if beats.size()==1 else "停下来，等回声")


func cancel() -> void:
	touched = -1
	amount = 0.
	if not completed:
		_guide()


func _queue() -> void:
	reply_time = clock + .42
	taps_returned = 0
	for beat in beats:
		pending.append(reply_time+beat-beats.front())
	if selected == UPSTAIRS:
		pending.append(pending.back()+EXTRA)
	hint("看，栏杆也在回应")


func _respond() -> void:
	if pending.is_empty():
		if not beats.is_empty() and clock-beats.back() >= WAIT and touched < 0:
			_queue()
		return
	while not pending.is_empty() and clock >= pending.front():
		var extra := taps_returned == beats.size()
		gallery.ping(clock,selected,.83,true,.55 if extra else 1.)
		chime.locate(gallery.path(selected,.83))
		chime.hit(selected,true,.54 if extra else 1.)
		taps_returned += 1
		pending.pop_front()
		if extra:
			answered = true
			jump = clock
			_answer = intervals.duplicate()
			memory["rhythm"] = _answer.duplicate()
		if pending.is_empty():
			_heard[selected] = true
			beats.clear()
			intervals.clear()
			phase = SEND if _heard[PIPE] and answered else COMPARE
			_guide()


func tick(dt: float) -> void:
	if _through and clock-gallery.landing.listening.through>=.46:
		_through = false
		sound.world(&"beyond_wall",gallery.landing.listening.LAMP)
	if _footsteps < 2 and clock > .17 + _footsteps*.437:
		chime.step(_footsteps)
		_footsteps += 1
	if phase == DISCOVER and clock-start > 1.84:
		phase = COMPARE
		_guide()
	if _last_side>=0 and clock-_last_note >= .61:
		if beats.is_empty() and touched<0:
			gallery.ping(clock,_last_side,.98,true,.57)
		_last_side = -1
	if phase == COMPARE or phase == SEND:
		_respond()
	if phase == CLIMB and clock-start > 4.34 and not completed:
		finish()
	_charge = lerpf(_charge,amount,1.-exp(-dt*13.))
	var age := clock-pulse_time
	var climbing := phase == CLIMB
	var flight := smoothstep(0.24,4.16,clock-start) if climbing else 0.
	var push := minf(reach,(age+.13)*.55)
	var revealed := push * (1.0-smoothstep(2.68,6.15,age))
	var idle := .0 if phase == WAKE else .074
	gallery.winding = lerpf(_start_turn,1.,smoothstep(.0,1.84,clock-gallery.discovered)) if phase>=DISCOVER else .54*_charge
	gallery.current = tide_state
	var focus := maxf(maxf(_charge*.63,idle),revealed)
	focus = maxf(focus,.39*exp(-2.35*(clock-_last_note)))
	if climbing:
		focus = 1.
	gallery.animate(clock,dt,focus,minf(1.5,age*.54),flight,phase>=COMPARE,
		touched,_charge,clock-jump,answered)


# The epilogue can sample this room without stepping through play. Only the
# rising edge of a remembered beat emits audio, even across repeated frames.
func reprise(u: float) -> Vector2:
	gallery.current = null
	var t := clampf(u,0.,1.)*2.6
	if _replay_beats.is_empty():
		_replay_beats.append(.17)
		for interval: float in memory.get("rhythm",[.36,.42]):
			_replay_beats.append(_replay_beats.back()+interval)
		_replay_beats.append(_replay_beats.back()+EXTRA)
		if _replay_beats.back()>2.32:
			var ratio: float = 2.15/(_replay_beats.back()-.17)
			for i in range(1,_replay_beats.size()):
				_replay_beats[i] = .17+(_replay_beats[i]-.17)*ratio
		gallery.quiet()
		gallery.unlocked = [true,true,true]
		if memory.get("echo",{}).get("school",false):
			gallery.secret = -.61
	if t<_replay_time:
		gallery.quiet()
		_replay_index = 0
	while _replay_index<_replay_beats.size() and t>=_replay_beats[_replay_index]:
		var beat := _replay_beats[_replay_index]
		var extra := _replay_index==_replay_beats.size()-1
		var gain := .54 if extra else 1.
		gallery.ping(beat,UPSTAIRS,.83,true,gain)
		if beat>_replay_time and t-beat<.16:
			chime.locate(gallery.path(UPSTAIRS,.83))
			chime.hit(UPSTAIRS,true,gain)
		_replay_index += 1
	_replay_time = t
	var extra_age: float = t-_replay_beats.back()
	var light := .22+.78*smoothstep(0.,1.04,t)
	gallery.winding = .66+.34*smoothstep(0.,.87,t)
	gallery.animate(t,0.,light,t*.711,0.,true,-1,0.,extra_age if extra_age>=0. else 10.,extra_age>=0.)
	return at(gallery.following)
