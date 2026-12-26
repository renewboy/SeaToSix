extends "res://shared/floor.gd"
## Lift the curled hem, send the crest on one of two paths and carry it upstairs.

const Shop := preload("res://floors/tide/shop.gd")
const Menagerie := preload("res://floors/tide/animals.gd")
const Breaker := preload("res://floors/tide/breaker.gd")
const Shore := preload("res://world/horizon/coast.gd")
enum Step { LIFT, PAW, CHOOSE, LAND, RELAY, RISE, HOIST, ARRIVE }
const LIP := Vector3(-0.57,0.236,0.43)
const WATERLINE := Vector3(-0.25,1.356,0.41)
const SOURCE := Vector3(1.18,1.502,0.44)
const BELL := Vector3(2.615,1.244,1.084)
const EAVE := Vector3(2.543,2.254,1.202)
const BINDING := Vector3(5.035,3.627,1.085)
const WHEELS := [Vector3(2.475,0.432,1.012),Vector3(3.610,0.432,1.012),Vector3(4.64,0.624,0.744)]
const SHADE := [Vector3(2.662,2.321,1.15),Vector3(3.78,2.321,1.15),Vector3(4.898,2.321,1.15)]
var shop := Shop.new()
var creatures := Menagerie.new()
var current := Breaker.new()
var coast := Shore.new()
var step := Step.LIFT
var age := 0.0
var holding := false
var origin := Vector2.ZERO
var progress := 0.0
var choice := ""
var route := ""
var crest := LIP
var recoil := Vector3.ZERO
var missed := false
var _note := 0
var _end := Vector3.ZERO
var _catch := 0.0
var harbour_clock := 0.
var _guide_light := OmniLight3D.new()


func build() -> void:
	environment.ambient_light_energy = 0.76
	sun.light_energy = 0.94
	sun.light_color = Color("ffdeb4")
	sun.look_at(Vector3(-0.62,-0.79,-0.53))
	sun.directional_shadow_max_distance = 15.0
	sun.shadow_bias = 0.022
	contact.set_shader_parameter("mist",0.25)
	_view()
	add_child(coast)
	coast.setup()
	# Place the end of the alley on the seaward edge of the same bay.
	coast.rotation.y = -0.845
	coast.position = Vector3(0.20,0,5.4) + coast.basis.z*61.4
	# The cloud-volume shader traces axis-aligned boxes in world space.
	var clouds := coast.get_node("Cumulus") as MultiMeshInstance3D
	for i in clouds.multimesh.instance_count:
		var xf := clouds.multimesh.get_instance_transform(i)
		xf.origin = coast.transform * xf.origin
		clouds.multimesh.set_instance_transform(i,xf)
	clouds.transform = coast.transform.affine_inverse()
	clouds.custom_aabb = AABB(Vector3(-640,-50,-590),Vector3(1320,480,1250))
	await next_frame()
	add_child(shop)
	await shop.build(self)
	await next_frame()
	add_child(creatures)
	await creatures.build(self)
	await next_frame()
	add_child(current)
	current.build()
	_guide_light.light_color = Color("67dfff")
	_guide_light.omni_range = .86
	_guide_light.light_energy = 0.0
	add_child(_guide_light)
	memory.erase("route")


func rewind() -> void:
	step = Step.LIFT
	harbour_clock = 0.
	memory.erase("route")
	holding = false
	age = 0.
	progress = 0.
	choice = ""
	route = ""
	crest = LIP
	recoil = Vector3.ZERO
	missed = false
	_note = 0
	_end = Vector3.ZERO
	_catch = 0.
	current.visible = true
	creatures.kitten.interest = 0.


func _transition(next: Step) -> void:
	step = next
	age = 0.0
	progress = 0.0
	holding = false
	_note = 0
	missed = false
	recoil = Vector3.ZERO


func _view() -> void:
	var wide := 0.0 if step == Step.LIFT else 1.0
	if step == Step.PAW:
		wide = smoothstep(1.15,3.7,age)
	var follow := 0.0
	if step == Step.LAND:
		follow = smoothstep(0.0,0.97,age)
	elif step > Step.LAND:
		follow = 1.0
	var rise := smoothstep(0.0,2.17,age) if step == Step.RISE else float(step > Step.RISE)
	var travel := smoothstep(0.0,1.7,age) if step == Step.ARRIVE else 0.0
	var position_a := Vector3(-0.82,1.71,5.88).lerp(Vector3(0.39,1.76,6.03),wide)
	var focus := Vector3(-0.107,1.66,0).lerp(Vector3(2.57,1.88,0),wide)
	position_a = position_a.lerp(Vector3(1.60,2.13,5.78),follow)
	focus = focus.lerp(Vector3(3.54,1.78,0.37),follow)
	position_a += Vector3(0.83,0.76,0.32)*rise + Vector3(0.42,0.45,-0.40)*travel
	focus += Vector3(0.52,0.46,0.09)*rise + Vector3(0.51,0.85,0.07)*travel
	lens.fov = 39.9+3.9*wide-3.2*follow+2.2*rise
	lens.look_at_from_position(position_a,focus,Vector3.UP)
	lens.force_update_transform()


func _anchor() -> Vector3:
	if step == Step.LIFT:
		return LIP
	if step == Step.CHOOSE:
		return SOURCE
	if step == Step.RELAY:
		return BELL if route == "wheels" else EAVE
	return _ready_point()


func _ready_point() -> Vector3:
	return Vector3(4.61,2.07,1.58) if route == "wheels" else Vector3(4.56,2.62,1.54)


func _target() -> Vector3:
	match step:
		Step.LIFT:
			return WATERLINE
		Step.CHOOSE:
			return EAVE if choice == "awning" or (choice.is_empty() and fmod(age,6.)>3.) else BELL
		Step.RELAY:
			return Vector3(4.68,0.81,1.11) if route == "wheels" else Vector3(4.81,2.52,1.23)
	return BINDING


func _guide() -> void:
	if completed:
		return
	var words := ""
	match step:
		Step.LIFT:
			words = "按住翘起的铁皮，往上提"
		Step.PAW:
			hint("猫爪一松，浪又弹了回来")
			return
		Step.CHOOSE:
			words = "把浪送到车铃或雨棚，松手"
			if not choice.is_empty():
				words = "松手，让车铃响起来" if choice == "wheels" else "松手，让雨棚翻个身"
		Step.RELAY:
			words = "从车铃向右划过三个车轮" if route == "wheels" else "沿雨棚向右拉起三片篷布"
		Step.HOIST:
			words = "托起水母，把浪送到竹竿" if route == "wheels" else "跟着魟鱼，把浪送到竹竿"
		_:
			hint("")
			return
	if missed and age < 1.16:
		words = "浪回来了，再试一次"
	if progress >= 0.91 and holding and (step != Step.CHOOSE or not choice.is_empty()):
		words = "松手，把浪送出去"
	var start := at(_anchor())
	hint(words,start,at(_target())-start)


func press(p: Vector2) -> void:
	if completed or step not in [Step.LIFT,Step.CHOOSE,Step.RELAY,Step.HOIST]:
		return
	var grip := at(_anchor())
	var margin := 148.0 if step == Step.LIFT else 120.0
	var handle := p.distance_to(grip) <= margin or p.distance_to(at(crest)) < 115.0
	if step == Step.LIFT:
		handle = handle or (absf(p.y-grip.y)<74.0 and absf(p.x-grip.x)<270.0)
	if step == Step.RELAY:
		handle = handle or p.distance_to(at(WHEELS[0] if route=="wheels" else SHADE[0]))<127.0
	if not handle:
		missed = false
		return
	holding = true
	recoil = Vector3.ZERO
	origin = p
	missed = false
	sound.take()
	drag(p)


func drag(p: Vector2) -> void:
	if not holding:
		return
	var shift := p-origin
	var span := at(_target())-at(_anchor())
	match step:
		Step.LIFT:
			progress = clampf(-shift.y/(-span.y*0.73),0.0,1.0)
		Step.CHOOSE:
			var previous := choice
			choice = ""
			var point := at(SOURCE)+shift
			var high := at(EAVE)
			var low := at(BELL)
			var up := point.distance_to(high)
			var down := point.distance_to(low)
			var reach := clampf(0.42*(low-high).length(),64.0,103.0)
			if shift.length() > 57.0:
				if minf(up,down) < reach:
					choice = "awning" if up < down else "wheels"
				elif shift.x > 104.0 and absf(shift.y) > 44.0 and shift.x < 460.0 and absf(shift.y)<259.0:
					choice = "awning" if shift.y < 0.0 else "wheels"
			var travel_to := high if up < down else low
			progress = clampf(shift.length()/maxf(70.0,travel_to.distance_to(at(SOURCE))),0.0,1.0)
			if previous != choice and not choice.is_empty():
				sound.ripple(1.22 if choice=="awning" else 0.92)
			# Track the fingertip in the same perspective space as the receiving object.
			var depth := SOURCE.z+.65*progress
			var pixel := point*get_viewport().get_visible_rect().size/Vector2(1600.,900.)
			var ray := lens.project_ray_normal(pixel)
			var aim := lens.global_position + ray*((depth-lens.global_position.z)/ray.z)
			_end = aim.clamp(Vector3(-.94,.39,SOURCE.z),Vector3(3.81,3.09,1.32))
			if not choice.is_empty():
				_end = _end.lerp(_target(),.44+.56*(1.-smoothstep(28.,reach,minf(up,down))))
		Step.RELAY:
			progress = clampf(shift.x/maxf(125.0,span.x*0.86),0.0,1.0)
			var n := int(floor(progress*3.0+0.12))
			if n > _note:
				sound.sing(0.89+0.14*n)
				sound.flap(0.45+0.13*n)
			_note = n
		Step.HOIST:
			progress = clampf(-shift.y/maxf(85.0,-span.y*0.85),0.0,1.0)
	_move_wave()


func release(p: Vector2) -> void:
	if not holding:
		return
	drag(p)
	holding = false
	if step == Step.CHOOSE and not choice.is_empty():
		route = choice
		var start := crest
		_transition(Step.LAND)
		recoil = start - _target_at_shop()
		sound.cue(&"bell" if route=="wheels" else &"awning")
	elif step != Step.CHOOSE and progress >= 0.85:
		sound.flap(0.91)
		sound.ripple(1.13)
		if step == Step.LIFT:
			_transition(Step.PAW)
			sound.cue(&"gate")
		elif step == Step.RELAY:
			_transition(Step.RISE)
		elif step == Step.HOIST:
			_transition(Step.ARRIVE)
	else:
		cancel()
		missed = true
		sound.ripple(0.71)


func cancel() -> void:
	if step in [Step.LIFT,Step.CHOOSE,Step.RELAY,Step.HOIST]:
		recoil = crest-_anchor()
		progress = 0.0
		choice = ""
		_note = 0
		age = 0.0
	holding = false


func _target_at_shop() -> Vector3:
	return BELL if route == "wheels" else EAVE


func _move_wave() -> void:
	var p := progress
	match step:
		Step.LIFT:
			crest = LIP.lerp(WATERLINE,p)
			crest.x += 0.13*sin(PI*p)
		Step.PAW:
			var swat := Vector3(-1.466,0.773,1.052)
			crest = WATERLINE.lerp(swat,smoothstep(0.23,1.22,age))
			crest = crest.lerp(SOURCE,smoothstep(1.30,2.80,age))
			crest.y += 0.39*sin(smoothstep(1.3,2.8,age)*PI)
		Step.CHOOSE:
			crest = _end if holding else SOURCE
		Step.LAND, Step.RELAY:
			var position_a := _target_at_shop()
			if step == Step.LAND:
				crest = position_a + Vector3(0,0.20*sin(PI*age/1.04),0.12)
			else:
				crest = position_a.lerp(_target(),p)
				crest.y += 0.169*sin(PI*p*3.)
				crest.z += 0.26*p
		Step.RISE:
			var start := Vector3(4.68,0.81,1.37) if route == "wheels" else Vector3(4.81,2.52,1.49)
			crest = start.lerp(_ready_point(),smoothstep(0.0,2.23,age))
		Step.HOIST:
			crest = _ready_point().lerp(BINDING+Vector3.BACK*0.21,p)
		Step.ARRIVE:
			crest = BINDING + Vector3(0.28*smoothstep(0.0,1.40,age),0.04,0.21)
	if not holding:
		crest += recoil*exp(-6.1*age)*cos(11.0*age)
		crest.y += 0.027*sin(clock*2.15)


func tick(dt: float) -> void:
	age += dt
	if step == Step.PAW:
		if age >= 1.19 and _note == 0:
			sound.ripple(0.83)
			_note = 1
		if age >= 3.74:
			_transition(Step.CHOOSE)
	elif step == Step.LAND and age >= 1.04:
		_transition(Step.RELAY)
	elif step == Step.RISE and age >= 2.24:
		_transition(Step.HOIST)
	elif step == Step.ARRIVE and age >= 1.67 and not completed:
		memory["route"] = route
		sound.cue(&"bamboo")
		finish()
	_view()
	_move_wave()
	var lift := progress if step == Step.LIFT else 1.0
	var charge := 0.0
	if step == Step.LAND:
		charge = 0.11*smoothstep(0.0,0.4,age)
	elif step == Step.RELAY:
		charge = progress
	elif step >= Step.RISE:
		charge = 1.0
	var up := smoothstep(0.0,2.23,age) if step == Step.RISE else float(step>Step.RISE)
	var reach := progress if step == Step.HOIST else float(step==Step.ARRIVE)
	var active := choice if step == Step.CHOOSE else route
	_catch = move_toward(_catch,float(holding),dt*8.0)
	if step == Step.CHOOSE and not choice.is_empty():
		_guide_light.position = _target()+Vector3(0,.01,.17)
	elif step == Step.LAND:
		_guide_light.position = _target_at_shop()+Vector3(0,.01,.17)
	elif holding:
		_guide_light.position = crest+Vector3(0,.0,.105)
	else:
		_guide_light.position = crest
	_guide_light.light_energy = .32*_catch + .36*smoothstep(.0,.28,progress)*float(not active.is_empty())
	var paw := smoothstep(0.43,1.19,age)*(1.-smoothstep(1.33,1.99,age)) if step==Step.PAW else 0.0
	shop.pose(clock,crest,lift,active,charge,up,reach)
	creatures.pose(clock,paw,route,charge,up,reach)
	current.pose(clock,crest,lift,step==Step.LIFT,step==Step.ARRIVE,holding)
	coast.pose(clock+harbour_clock,0.21+charge*0.65)
	_guide()
