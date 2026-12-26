extends "res://shared/floor.gd"

const Gallery := preload("res://floors/echo/gallery.gd")
const Chime := preload("res://shared/knock.gd")

enum { NEAR, PIPE, UPSTAIRS }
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


func build() -> void:
	lens.fov = 54.0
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
	return at(gallery.path(which,u))


func rewind() -> void:
	phase = WAKE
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
	gallery.quiet()
	_guide()


func _guide() -> void:
	match phase:
		WAKE:
			hint("按住铁扶手，向上拉开再松手",point(NEAR),Vector2(56,-159))
		DISCOVER:
			hint("回声还在往上走")
		COMPARE:
			if _heard[PIPE]:
				hint("空管只会回响。试试另一边",point(UPSTAIRS))
			else:
				hint("敲敲两边，哪边多回了一下？",point(UPSTAIRS if selected==PIPE else PIPE))
		SEND:
			hint("按住有回应的扶手，拉开，把浪送上楼",point(UPSTAIRS),Vector2(75,-154))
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
	if pick < 0:
		_guide()
		return
	if not pending.is_empty():
		return
	touched = pick
	origin = p
	amount = 0.0
	gallery.ping(clock,pick,u,false,0.65)
	chime.hit(pick,false,1.)
	if pick == NEAR:
		hint("拉开，让它响得更远")
	else:
		hint("松开，听听回声" if not answered else "轻敲，或拉开送浪")


func drag(p: Vector2) -> void:
	if touched < 0:
		return
	amount = clampf(origin.distance_to(p)/CUT,0.,1.)
	if amount <= 0.17:
		if touched == NEAR:
			hint("拉开，让它响得更远")
		else:
			hint("松开，听听回声" if not answered else "轻敲，或拉开送浪")
	else:
		if touched == NEAR:
			hint("松手，让回声爬上楼" if amount >= .78 else "再拉开一点")
		elif touched == UPSTAIRS and answered:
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
	if branch == NEAR:
		pulse_time = clock
		reach = .13+.87*energy
		if phase == WAKE and energy >= .78:
			reach = 1.
			phase = DISCOVER
			start = clock
			chime.ring(0.94)
			sound.cue(&"shell")
			_guide()
		else:
			_guide()
		return
	if energy >= .65 and answered and branch == UPSTAIRS:
		phase = CLIMB
		start = clock
		pulse_time = clock
		reach = 1.
		memory["rhythm"] = _answer.duplicate()
		pending.clear()
		beats.clear()
		chime.ring(1.)
		if DisplayServer.get_name() != "headless" and not sound.muted:
			sound.ripple(.89)
		_guide()
		return
	# Knock bursts end on a pause, or as soon as the third tap arrives.
	if selected != branch:
		beats.clear()
		intervals.clear()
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
			phase = SEND if answered else COMPARE
			_guide()


func tick(dt: float) -> void:
	if _footsteps < 2 and clock > .17 + _footsteps*.437:
		chime.step(_footsteps)
		_footsteps += 1
	if phase == DISCOVER and clock-start > 1.84:
		phase = COMPARE
		_guide()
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
	var idle := .0 if phase == WAKE else .31
	var focus := maxf(maxf(_charge,idle),revealed)
	if climbing:
		focus = 1.
	gallery.animate(clock,dt,focus,minf(1.5,age*.54),flight,phase>=COMPARE,
		touched,_charge,clock-jump,answered)
