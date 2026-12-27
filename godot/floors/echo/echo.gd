extends "res://shared/floor.gd"

const Concert := preload("res://floors/echo/concert.gd")
const Gallery := preload("res://floors/echo/gallery.gd")
const Chime := preload("res://shared/knock.gd")

enum { NEAR, PIPE, UPSTAIRS, FOOT, WINDOW, DOOR, BELL, MAIL, SPIRAL, LIGHT }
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
var _struck_at := 0.
var _last_release := -10.
var _contact_u := 0.
var _bells := 0
var _hold_bell := -10.
var _box := -1
var _post := 0
var _swept := false
var _station := -1
var _last_step := -10.
var _concert: Concert
var _playing_back := false
var _dwell := -1
var _greeted := false
const CONTACTS := [&"rail",&"pipe",&"upstairs",&"",&"window",&"door",&"chime"]
const MAILBOXES := [&"maila",&"mailb",&"mailc"]
var _first_station := -1
var _traversed := false


func build() -> void:
	lens.angle = 54.0
	lens.position = Gallery.EYE
	lens.rotation.x = Gallery.TILT
	lens.force_update_transform()
	environment.background_color = Color("020618")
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
	if _concert: _concert.restore(self)
	_concert = null
	gallery.landing.pointed = -1
	_playing_back = false
	_dwell = -1
	_greeted = false
	phase = WAKE
	_bells = 0
	_box = -1
	_station = -1
	_last_step = -10.
	_post = 0
	_swept = false
	_hold_bell = -10.
	_last_release = -10.
	_struck_at = 0.
	wave_edge = Vector2.ZERO
	wave_result = 0
	immediate_hint = false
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


func start_reward() -> void:
	rewind()
	completed = false
	_concert = Concert.new()
	_concert.begin(self)
	phase = COMPARE
	gallery.unlocked = [true,true,true]
	immediate_hint = true
	tick(0.)


func observe(p: Vector2, linger: float) -> void:
	if _concert and _concert.playing: return
	var key := -1
	if p.is_finite() and touched<0 and pending.is_empty() and beats.is_empty() and not _playing_back and phase in [COMPARE,SEND]:
		var box := gallery.landing.mailbox(self,p)
		if box>=0: key = MAIL+box
		else:
			var object := gallery.landing.listening.pick(self,p)
			if object in [BELL,WINDOW,DOOR]: key = object
	gallery.landing.pointed = key-MAIL if key>=MAIL else -1
	if key!=_dwell:
		_dwell = key
		_greeted = false
	if _greeted or key<0 or linger<.63: return
	_greeted = true
	var room := gallery.landing.listening
	if key>=MAIL:
		var mailbox := key-MAIL
		gallery.landing.peek[mailbox] = clock
		chime.locate(gallery.landing.mail[mailbox].position)
		chime.hit(DOOR,false,.19,.74)
	elif key==BELL:
		room.sway = .37
		room.release_bell(clock)
		chime.locate(room.contact(BELL))
		chime.hit(BELL,false,.21)
	else:
		var spot := room.contact(key)
		gallery.sound_wave(clock,spot,false,.37,key)
		chime.locate(spot)
		chime.hit(key,false,.18)
		if key==WINDOW:
			room.glass.set_shader_parameter("contact",spot)
			room.times[WINDOW] = clock
	trinket.emit(MAILBOXES[key-MAIL] if key>=MAIL else CONTACTS[key],true)


func _guide() -> void:
	if _concert: return
	match phase:
		WAKE:
			hint("轻敲铁扶手，再试试拉开它",point(NEAR))
		DISCOVER:
			hint("")
		COMPARE:
			if not gallery.unlocked[PIPE] and not gallery.unlocked[UPSTAIRS]:
				hint("窗、门、风铃，碰一碰，听听这栋楼")
			elif gallery.unlocked[PIPE] and not _heard[PIPE] or gallery.unlocked[UPSTAIRS] and not _heard[UPSTAIRS]:
				hint("敲一段自己的节奏，等亮起的栏杆回话")
			else:
				hint("另一边还很静，找找能让它亮起来的声音")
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
	return touched>=0


func _hit(kind: int, gain: float, u := .5) -> void:
	chime.hit(kind,false,gain*(.42 if _concert and _concert.playing else 1.),u)


func _trace(u: float) -> void:
	if u<0.: return
	var site := gallery.trace_point(u)
	wave_edge = at(site)
	gallery.tracer = u
	gallery.ring_at = clock
	var chamber := floori(u*13.)
	if chamber==_station or clock-_last_step<.136: return
	_last_step = clock
	if _first_station<0: _first_station = chamber
	if abs(chamber-_first_station)>=2: _traversed = true
	_station = chamber
	var source := lens.global_position.lerp(site,4.8/lens.global_position.distance_to(site))
	chime.locate(source)
	var timbre: int = [NEAR,WINDOW,BELL][chamber%3]
	_hit(timbre,.43+.29*u,u)
	if _concert: _concert.strike(clock,source,timbre,u,u)
	gallery.sound_wave(clock,source,false,.66,WINDOW)
	if chamber>=11 and not _swept and not (_concert and _concert.playing):
		_swept = true
		sound.cue(&"shell")
		if answered: gallery.secret = clock


func press(p: Vector2) -> void:
	if _playing_back or completed or phase == CLIMB or phase == DISCOVER or touched >= 0:
		return
	_struck_at = clock
	wave_result = 0
	if _concert and _concert.near_lamp(self,p):
		touched = LIGHT
		wave_kind = &"chime"
		wave_edge = _concert.lamp(self)
		origin = p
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
	_box = gallery.landing.mailbox(self,p)
	if _box>=0 and object<WINDOW and best>21.:
		touched = MAIL
		wave_kind = &"metal"
		var slot: Vector3 = gallery.landing.mail[_box].position
		wave_edge = at(slot)
		gallery.landing.notes[_box] = clock
		chime.locate(slot)
		_hit([WINDOW,BELL,DOOR][_box],.78,.33*_box)
		gallery.sound_wave(clock,slot,false,.83,WINDOW)
		hint("")
		return
	if pick<0 and phase in [COMPARE,SEND] and beats.is_empty():
		var stair := gallery.locate(self,p,63.)
		if stair>=0.:
			touched = SPIRAL
			wave_kind = &"shell"
			_station = -1
			_first_station = -1
			_traversed = false
			_trace(stair)
			hint("沿着银线，让手指走一趟楼梯")
			return
	if pick < 0:
		_guide()
		return
	touched = pick
	_contact_u = u
	wave_kind = [&"iron",&"pipe",&"iron",&"stone",&"glass",&"wood",&"chime"][pick]
	wave_edge = point(pick,u)
	origin = p
	amount = 0.0
	if pick>=WINDOW:
		var strike := gallery.landing.listening.strike(self,p,pick,clock)
		wave_edge = at(strike)
		if pick==BELL and not (_concert and _concert.playing):
			_hold_bell = clock
			_bells = 2
		gallery.sound_wave(clock,strike,false,.96,pick)
		chime.locate(strike)
		_hit(pick,.86)
		if _concert: _concert.strike(clock,strike,pick)
		hint("")
		return
	gallery.ping(clock,pick,u,false,0.73)
	chime.locate(gallery.path(pick,u))
	_hit(pick,1.,u)
	if _concert:
		_concert.strike(clock,gallery.path(pick,u),pick,u)
		return
	if pick == NEAR:
		hint("拉开，让它响得更远")
	else:
		hint("松开，听听回声" if phase!=SEND else "轻敲，或拉开送浪")


func drag(p: Vector2) -> void:
	if touched < 0:
		return
	if touched==SPIRAL:
		_trace(gallery.locate(self,p,145.))
		return
	var pull := p-origin
	if touched>=WINDOW:
		if touched==BELL:
			gallery.landing.listening.sway = clampf(pull.x/134.,-1.,1.)
			wave_edge = point(BELL)
		return
	var distance := pull.length()
	var stretch := clampf(distance/CUT,0.,1.)
	var direction := pull.normalized()
	var weight := .0
	if tide_state and tide_state.mode==tide_state.HELD:
		weight = .13*tide_state.crest+.19*tide_state.energy
		direction = direction.lerp(tide_state.direction,.16)
	var lifting := clampf(-direction.y*.46+.76, .3, 1.)
	amount = clampf(stretch*(.965+weight)*lifting,0.,1.)
	var face := lerpf(_contact_u,.97,amount)
	wave_edge = point(touched,face)
	gallery.grip = _contact_u
	gallery.bend = lens.basis*Vector3(direction.x,-direction.y,0.)*.081*amount
	if _concert: return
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
	gallery.bend = Vector3.ZERO
	if branch==LIGHT:
		if _concert and _concert.near_lamp(self,p): _concert.toggle(self)
		return
	if branch==MAIL:
		trinket.emit(MAILBOXES[_box],false)
	elif branch==SPIRAL:
		if _traversed: trinket.emit(&"spiral",false)
	elif branch in [WINDOW,DOOR,BELL] or _concert:
		trinket.emit(CONTACTS[branch],false)
	if _concert:
		_concert.commit(self,branch)
		wave_result = 0
		return
	if branch in [MAIL,SPIRAL]:
		wave_result = 1
		if branch==MAIL:
			var previous := _post
			_post |= 1<<_box
			if _post==7 and previous!=7:
				if not unlocked.has(12): discovery.emit(12)
				gallery.landing.listening.through = clock
				sound.world(&"beyond_wall",gallery.landing.listening.LAMP)
		_guide()
		return
	if branch>=WINDOW:
		wave_result = 1
		if branch==BELL:
			gallery.landing.listening.release_bell(clock)
		if branch not in _found:
			_found.append(branch)
			if _found.size()==3 and answered:
				gallery.secret = clock
				if not unlocked.has(13): discovery.emit(13)
		var receiver := UPSTAIRS if branch==DOOR else PIPE
		gallery.unlocked[receiver] = true
		_last_side = receiver
		_last_note = clock
		_guide()
		return
	if branch == NEAR:
		pulse_time = clock
		reach = .13+.87*energy
		wave_result = 1 if energy>=.78 or phase!=WAKE or origin.distance_to(p)<24. else -1
		gallery.ping(clock,NEAR,_contact_u,false,.24+.76*energy)
		if wave_result>0: trinket.emit(&"rail",false)
		if energy>.1:
			chime.ring(.19+.75*energy)
		if phase == WAKE and energy >= .78:
			reach = 1.
			_start_turn = gallery.winding
			phase = DISCOVER
			gallery.discovered = clock
			start = clock
			sound.cue(&"shell")
			_guide()
		else:
			_guide()
		return
	if not gallery.unlocked[branch]:
		wave_result = 0
		hint("还有别的东西会响，试试门窗和风铃")
		return
	var strike := origin.distance_to(p)<41.
	if not strike and not beats.is_empty():
		_queue()
		return
	if energy>=.65 and phase==SEND and branch==PIPE:
		wave_result = -1
		chime.ring(.34)
		gallery.ping(clock,PIPE,.93,true,.49)
		hint("浪弹回来了，再数数两边的回声")
		return
	if energy>=.65 and phase==SEND and branch==UPSTAIRS:
		phase = CLIMB
		wave_result = 1
		start = clock
		pulse_time = clock
		reach = 1.
		memory["rhythm"] = _answer.duplicate()
		memory["echo"] = {"first":_found.front(),"school":_found.size()==3,
			"touches":_found.duplicate(),"power":energy,"origin":_contact_u,
			"mail":_post,"traced":_swept}
		pending.clear()
		beats.clear()
		chime.ring(1.)
		if DisplayServer.get_name() != "headless" and not sound.muted:
			sound.ripple(.89)
		_guide()
		return
	if not strike:
		wave_result = -1 if phase==SEND else 0
		_guide()
		return
	# Knock bursts end on a pause, or as soon as the third tap arrives.
	trinket.emit(CONTACTS[branch],false)
	wave_result = 1
	if selected!=branch or (not beats.is_empty() and _struck_at-beats.back()>=WAIT) or clock-_struck_at>=WAIT:
		beats.clear()
		intervals.clear()
	if branch==PIPE and beats.is_empty():
		var room := gallery.landing.listening
		room.through = clock
		_through = true
		sound.world(&"through_pipe",room.PIPE)
	selected = branch
	if not beats.is_empty():
		intervals.append(_struck_at-beats.back())
	beats.append(_struck_at)
	_last_release = clock
	if beats.size() == 3:
		_queue()
	else:
		hint("还可以再敲两下" if beats.size()==1 else "停下来，等回声")


func cancel() -> void:
	if _concert: _concert.pending.clear()
	if touched==BELL:
		gallery.landing.listening.release_bell(clock)
	gallery.bend = Vector3.ZERO
	wave_result = 0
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
		if not beats.is_empty() and clock-_last_release >= WAIT and touched < 0:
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
			if not answered and _found.size()==3:
				gallery.secret = clock
				if not unlocked.has(13): discovery.emit(13)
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
	if _bells>0 and clock-_hold_bell>=.28*(3-_bells):
		_bells -= 1
		if touched in [-1,BELL] and beats.is_empty() and pending.is_empty():
			var hook := gallery.landing.listening.contact(BELL)
			gallery.sound_wave(clock,hook,false,.36+.19*_bells,BELL)
			chime.locate(hook)
			chime.hit(BELL,false,.24+.16*_bells,.24+.57*_bells)
	if _concert:
		_concert.pose(self,dt)
		return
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
			gallery.sound_wave(clock,gallery.path(_last_side,.98),false,.55,_last_side)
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
	var idle := .0 if phase == WAKE else .046
	gallery.winding = lerpf(_start_turn,1.,smoothstep(.0,1.84,clock-gallery.discovered)) if phase>=DISCOVER else .54*_charge
	gallery.current = tide_state
	var focus := maxf(maxf(_charge*.63,idle),revealed)
	focus = maxf(focus,.19*exp(-1.72*(clock-gallery.ring_at)))
	if touched in [NEAR,PIPE,UPSTAIRS]:
		wave_edge = point(touched,lerpf(_contact_u,.97,amount))
	if tide_state and touched>=0:
		focus = maxf(focus,.35*tide_state.crest*amount)
	focus = maxf(focus,.39*exp(-2.35*(clock-_last_note)))
	if climbing:
		focus = 1.
	gallery.animate(clock,dt,focus,minf(1.5,age*.54),flight,phase>=COMPARE,
		touched,_charge,clock-jump,answered)


# The epilogue can sample this room without stepping through play. Only the
# rising edge of a remembered beat emits audio, even across repeated frames.
func reprise(u: float) -> Vector2:
	_playing_back = true
	gallery.current = null
	var t := clampf(u,0.,1.)*3.4
	if _replay_beats.is_empty():
		_replay_beats.append(.68)
		for interval: float in memory.get("rhythm",[.36,.42]):
			_replay_beats.append(_replay_beats.back()+interval)
		_replay_beats.append(_replay_beats.back()+EXTRA)
		gallery.quiet()
		gallery.unlocked = [true,true,true]
		var choices: Dictionary = memory.get("echo",{})
		if choices.get("school",false):
			gallery.secret = -.61
		# The returning vibration touches the same surfaces in reverse order.
		# Leave the audio clock exclusively to the remembered knocks.
		var room := gallery.landing.listening
		var surfaces: Array = choices.get("touches",[])
		for i in surfaces.size():
			var kind: int = surfaces[surfaces.size()-1-i]
			var time := .49+.74*i
			room.times[kind] = time
			if kind==WINDOW:
				room.glass.set_shader_parameter("contact",room.contact(WINDOW))
			if kind==BELL:
				room.sway = .73
				room.release_bell(time)
		room.through = .83 if choices.get("first",DOOR)==DOOR else 1.4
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
	gallery.returning = u
	gallery.winding = 1.-.57*smoothstep(.61,1.,u)
	var stored: Dictionary = memory.get("echo",{})
	for i in 3:
		if int(stored.get("mail",0)) & (1<<i):
			gallery.landing.notes[i] = 1.31+.28*(2-i)
	var power: float = stored.get("power",1.)
	light *= (.82+.18*power)*(1.-.51*smoothstep(.66,1.,u))
	gallery.animate(t,0.,light,1.-u,0.,true,-1,0.,extra_age if extra_age>=0. else 10.,extra_age>=0.)
	return at(gallery.following)
