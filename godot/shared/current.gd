extends RefCounted
## One pulse travels with the book. Coordinates are in the 1600 x 900 frame.
## The room supplies the underwater route, the school steers relative to it.
enum { REST, HELD, CAST, REBOUND }
enum { TRAIL, INVESTIGATE, LOST, GUIDE, CIRCLE }
const DELAYS := [.08,.21,.59]
var direction := Vector2.RIGHT
var energy := .42
var trust := .16
var position := Vector2.ZERO
var speed := Vector2.ZERO
var mode := REST
var behaviour := TRAIL
var crest := .0
var losses := 0
var passes := 0
var seconds := 0.
var period := .0
var route := PackedVector2Array()
## One curve per successful transfer. The contact points, including reversals,
## are in the same projected space as the fingers and the return cameras.
var strokes: Array[Dictionary] = []
var hand := Vector2.ZERO
var _grip := Vector2.ZERO
var _curve := PackedVector2Array()
var _greetings := PackedVector2Array()
var _from := Vector2.ZERO
var _start := Vector2.ZERO
var _was := .42
var _heading := Vector2.RIGHT
var _timer := 0.
var _pause := 0.
var _speed := 0.
var _last := Vector2.ZERO
var _attended := false
var _helped := false
var _target := Vector2.ZERO
var _tether := Vector2.ZERO
var _failure := 0.
var _fish := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _vel := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]


func moor() -> void:
	cancel()
	losses = 0
	passes = 0
	_attended = false
	_helped = false
	_failure = 0.
	_target = Vector2.ZERO
	_tether = Vector2.ZERO
	behaviour = TRAIL
	route.clear()
	strokes.clear()
	_greetings.clear()
	_fish.fill(Vector2.ZERO)
	_vel.fill(Vector2.ZERO)


func catch_edge(p: Vector2, finger := Vector2.INF) -> void:
	_start = p
	_grip = p if finger==Vector2.INF else finger
	hand = _grip
	_curve = PackedVector2Array([p])
	_last = p
	_was = energy
	_heading = direction
	position = p
	speed = Vector2.ZERO
	_timer = 0.
	_speed = 0.
	crest = 0.
	_pause = 0.
	mode = HELD


func pull(p: Vector2, finger := Vector2.INF) -> void:
	if mode!=HELD:
		return
	hand = p if finger==Vector2.INF else finger
	var leg := p-_start
	var tension := hand-_grip
	if leg.length()<8.:
		leg = tension
	if leg.length()>5.:
		direction = leg.normalized()
	position = p
	var force := smoothstep(4.,330.,.68*leg.length()+.32*tension.length())
	energy = clampf(.26*_was+.56*force+.18*_speed,0.,1.)
	crest = force
	if p.distance_squared_to(_curve[-1])>144.:
		if _curve.size()>=96:
			var reduced := PackedVector2Array()
			for i in range(0,_curve.size(),2):
				reduced.append(_curve[i])
			_curve = reduced
		_curve.append(p)


func release(accepted: bool, material := &"") -> void:
	if mode!=HELD:
		return
	_timer = 0.
	_from = position
	if accepted:
		_failure = 0.
		passes += 1
		losses = 0
		mode = CAST
		if hand.distance_to(_grip)<12.:
			energy = .27+.43*_was
		speed = direction*(108.+317.*energy)
		route.append(Vector2(direction.angle(),energy))
		if _curve[-1]!=position:
			_curve.append(position)
		strokes.append({"points":_curve,"kind":material,"energy":energy})
		if route.size()>64:
			route.remove_at(0)
			strokes.pop_front()
	else:
		if maxf(position.distance_to(_start),hand.distance_to(_grip))>14.:
			losses += 1
			_failure = 2.47
		mode = REBOUND
		energy = _was
		direction = _heading


func cancel() -> void:
	if mode==HELD:
		energy = _was
		direction = _heading
	_pause = 0.
	_timer = 0.
	crest = 0.
	mode = REST
	speed = Vector2.ZERO


func swim(i: int) -> Vector2:
	return _fish[i]


func _water(dt: float) -> void:
	_timer += dt
	if mode==HELD:
		var sample := (position-_last)/maxf(dt,.002)
		speed = speed.lerp(sample.limit_length(1700.),1.-exp(-14.*dt))
		_speed = lerpf(_speed,smoothstep(12.,920.,speed.length()),1.-exp(-8.*dt))
		_last = position
		pull(position,hand)
	elif mode==CAST:
		position += speed*dt
		speed *= exp(-3.4*dt)
		crest = energy*(1.-smoothstep(.06,.72,_timer))
		if _timer>=.72:
			mode = REST
	elif mode==REBOUND:
		position = _from.lerp(_start,1.-cos(_timer*7.8)*exp(-6.*_timer))
		crest = (1.-smoothstep(.0,.53,_timer))*.72
		if _timer>=.53:
			mode = REST
			position = _start


# Returns true once when the red fish recognises a hand held near her.
func advance(dt: float, idle: float, cursor: Vector2, red: Vector2, guide: Vector2) -> bool:
	dt = clampf(dt,0.,.08)
	seconds += dt
	_failure = maxf(0.,_failure-dt)
	_water(dt)
	if guide!=Vector2.ZERO and guide.distance_to(_target)>132.:
		_target = guide
		_attended = false
		_helped = false
		_pause = 0.
	var near := red!=Vector2.ZERO and red.distance_to(cursor)<96.
	if near and speed.length()<110. and _failure<=0.:
		_pause += dt
	else:
		_pause = 0.
	var greeted := _pause>.53 and not _attended
	if greeted:
		_attended = true
		# The guide moves when a sail, fish or curtain moves. Reward a
		# deliberate visit only once in each part of the room.
		var fresh := true
		for visited in _greetings:
			if visited.distance_to(red)<180.:
				fresh = false
				break
		if fresh:
			_greetings.append(red)
			trust = minf(1.,trust+.11)
		else:
			greeted = false
	if behaviour==CIRCLE and period<1.37 and speed.length()<110.:
		pass
	elif greeted:
		_switch(CIRCLE)
	elif mode==HELD:
		_switch(TRAIL)
	elif _failure>1.52:
		_switch(LOST)
	elif guide!=Vector2.ZERO and (idle>3.28 or losses>0) and not _helped:
		_switch(GUIDE)
		if period>2.65:
			_helped = true
	elif near:
		_switch(INVESTIGATE)
	else:
		_switch(TRAIL)
	period += dt
	var hand := (cursor-red).limit_length(64.)
	var lead := (guide-red).limit_length(80.) if red!=Vector2.ZERO else Vector2.ZERO
	match behaviour:
		CIRCLE: _tether = Vector2(39.*sin(period*4.57),-23.*sin(period*9.14))
		LOST: _tether = -direction*51.+Vector2.DOWN*26.
		INVESTIGATE: _tether = hand*(.35+.54*trust)
		GUIDE: _tether = lead*(.34+.32*trust+.24*sin(period*5.1))
		_: _tether = Vector2.ZERO
	for i in 3:
		var lag: float = DELAYS[i]*(1.-trust*.39 if i==2 else 1.)
		var a := seconds*2.35-lag*4.1
		var quick := speed.limit_length(840.)*(.008+.151*lag)
		var aim := Vector2(8.*cos(a*1.14),6.*sin(a)) - quick
		if mode==CAST:
			var jump := sin(PI*clampf((_timer-lag)/.51,0.,1.))
			aim += (direction*22.+Vector2.UP*53.)*jump*energy
		if i==2:
			aim += _tether
		elif behaviour==LOST or behaviour==CIRCLE:
			aim += _tether*(.31 if i==1 else -.22)
		# Exact critically damped spring. The leaders can turn faster than
		# the patched tail even at low frame rates.
		var w := 23./(1.+3.1*lag)
		var d: Vector2 = _fish[i]-aim
		var a1: Vector2 = _vel[i]+d*w
		var decay := exp(-w*dt)
		_fish[i] = aim+(d+a1*dt)*decay
		_vel[i] = (_vel[i]-a1*dt*w)*decay
	return greeted


func _switch(next: int) -> void:
	if behaviour!=next:
		behaviour = next
		period = 0.
