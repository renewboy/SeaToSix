extends "res://shared/floor.gd"
## Lift the curled hem, send the crest on one of two paths and carry it upstairs.

const Shop := preload("res://floors/tide/shop.gd")
const Menagerie := preload("res://floors/tide/animals.gd")
const Breaker := preload("res://floors/tide/breaker.gd")
const Shore := preload("res://world/horizon/coast.gd")
enum Step { CALL, LIFT, PAW, CHOOSE, LAND, WIND, RELAY, RISE, HOIST, ARRIVE }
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
var street := preload("res://floors/tide/byshop.gd").new()
var step := Step.CALL
var phone_call := preload("res://floors/tide/telephone.gd").new()
var flood := preload("res://floors/tide/shorebreak.gd").new()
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
var midstream := false
var aligned := false
var _retreat := .0
var _offset := Vector3.ZERO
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
	await next_frame()
	add_child(street)
	street.build(self)
	await next_frame()
	add_child(flood)
	flood.build(LIP)
	lens.add_child(phone_call)
	phone_call.build(self)
	_guide_light.light_color = Color("67dfff")
	_guide_light.omni_range = .86
	_guide_light.light_energy = 0.0
	add_child(_guide_light)
	memory.erase("route")


func rewind() -> void:
	step = Step.CALL
	street.reset()
	shop.bobbing = -10.
	shop._buoys(0.)
	phone_call.reset()
	flood.hide()
	current.wave.rotation = Vector3.ZERO
	shop.wash.set_shader_parameter("landed",1.)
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
	midstream = false
	aligned = false
	_retreat = .0
	_offset = Vector3.ZERO
	_end = Vector3.ZERO
	_catch = 0.
	current.visible = true
	creatures.kitten.interest = 0.


func open_call() -> void:
	if step!=Step.CALL or phone_call.active:
		return
	memory["watermelon"] = true
	phone_call.active = true
	phone_call.show()
	tick(0.)


func skip_call() -> void:
	if not phone_call.active:
		return
	sound.cue(&"skip_call")
	_land_wave()
	tick(0.)


func _land_wave() -> void:
	street.cancel()
	phone_call.reset()
	flood.hide()
	current.show()
	current.wave.rotation = Vector3.ZERO
	shop.wash.set_shader_parameter("landed",1.)
	_transition(Step.LIFT)


func _opening(dt: float) -> void:
	_view()
	if phone_call.active:
		phone_call.advance(dt)
	var stamp := phone_call.time-phone_call.SWELL if phone_call.answered else -1.
	var arrival := smoothstep(2.17,2.87,stamp)
	crest = flood.pose(stamp)
	if phone_call.active:
		phone_call.frame(dt,crest)
	if stamp>=.32 and _note==0:
		_note = 1
		sound.point(at(crest))
		sound.cue(&"wake")
	shop.wash.set_shader_parameter("landed",arrival)
	shop.pose(clock,crest,.0,"",.0,.0,.0)
	creatures.pose(clock,.0,"",.0,.0,.0)
	current.visible = stamp>.05
	if current.visible:
		current.pose(clock,crest,0.,true,false,false)
		current.wave.rotation.y = PI*(1.-smoothstep(2.24,2.88,stamp))
		current.wave.scale *= (1.1-.1*arrival)*smoothstep(.0,.74,stamp)
	coast.pose(clock+harbour_clock,.21+.34*sin(PI*clampf(stamp/2.9,0.,1.)))
	_guide_light.light_energy = 0.


func _transition(next: Step) -> void:
	step = next
	age = 0.0
	progress = 0.0
	holding = false
	_note = 0
	aligned = false
	_retreat = .0
	_offset = Vector3.ZERO
	missed = false
	recoil = Vector3.ZERO


func _view() -> void:
	var wide := 0.0 if step <= Step.LIFT else 1.0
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
	var focus := Vector3(-0.107,1.592,0).lerp(Vector3(2.57,1.88,0),wide)
	position_a = position_a.lerp(Vector3(1.60,2.13,5.78),follow)
	focus = focus.lerp(Vector3(3.54,1.78,0.37),follow)
	position_a += Vector3(0.83,0.76,0.32)*rise + Vector3(0.42,0.45,-0.40)*travel
	focus += Vector3(0.52,0.46,0.09)*rise + Vector3(0.51,0.85,0.07)*travel
	if step==Step.PAW:
		var glance := sin(PI*smoothstep(.0,2.45,age))
		position_a.x-=.18*glance
		focus.x-=.85*glance
	lens.angle = 42.13+1.67*wide-3.2*follow+2.2*rise
	lens.look_at_from_position(position_a,focus,Vector3.UP)
	lens.force_update_transform()


func _anchor() -> Vector3:
	if step == Step.LIFT:
		return LIP
	if step == Step.CHOOSE:
		return SOURCE
	if step == Step.WIND:
		return _target_at_shop()
	if step == Step.RELAY:
		return _relay_point(1 if midstream else 0)
	return _ready_point()


# The first turn catches in the front spokes, or in the raised lip of the
# first awning. A resting crest stays at the last object which accepted it.
func _relay_point(i: int) -> Vector3:
	if route=="wheels":
		var offsets := [Vector3(.334,.205,.173),Vector3(.051,.417,.208),Vector3(.04,.186,.626)]
		return WHEELS[i]+offsets[i]
	return SHADE[i]+Vector3(.02,.47,.314)


func _ready_point() -> Vector3:
	return Vector3(4.61,2.07,1.58) if route == "wheels" else Vector3(4.56,2.62,1.54)


func _target() -> Vector3:
	match step:
		Step.LIFT:
			return WATERLINE
		Step.CHOOSE:
			return EAVE if choice == "awning" or (choice.is_empty() and fmod(age,6.)>3.) else BELL
		Step.WIND:
			return _relay_point(0)
		Step.RELAY:
			return _relay_point(2)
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
		Step.WIND:
			words = "从车铃往下拨，让前轮转起来" if route == "wheels" else "托起第一片篷布，兜住风"
		Step.RELAY:
			if midstream:
				words = "从这里接着往右，送给最后一只车轮" if route=="wheels" else "接着往右，拉起最后一片篷布"
			else:
				words = "让车轮接力，把浪拨到最右边" if route=="wheels" else "顺着风向右，掀起另外两片篷布"
		Step.HOIST:
			words = "托起水母，把浪送到竹竿" if route == "wheels" else "跟着魟鱼，把浪送到竹竿"
		_:
			hint("")
			return
	if missed and age < 1.16:
		words = "浪回来了，再试一次"
	if progress >= .85 and holding and aligned:
		words = "松手，把浪送出去"
	var start := at(_anchor())
	hint(words,start,at(_target())-start)


func water_step() -> int:
	return step*2+int(midstream)


func carrying_water() -> bool:
	return holding


func press(p: Vector2) -> void:
	if phone_call.active:
		if p.distance_to(phone_call.SKIP)<110.:
			skip_call()
		else:
			phone_call.press(p)
			if not phone_call.picking_up and not phone_call.answered:
				street.press(p)
		return
	if step in [Step.LIFT,Step.CHOOSE]:
		var case_center := at(shop.citrus[3].global_position)
		if ((p-case_center)/Vector2(88.,55.)).length()<1.:
			shop.splash(clock,signf(p.x-case_center.x))
			return
	if step in [Step.LIFT,Step.CHOOSE] and street.press(p):
		hint("")
		return
	if completed or step not in [Step.LIFT,Step.CHOOSE,Step.WIND,Step.RELAY,Step.HOIST]:
		return
	var grip := at(_anchor())
	var margin := 148.0 if step == Step.LIFT else 120.0
	var handle := p.distance_to(grip) <= margin or p.distance_to(at(crest)) < 115.0
	if step == Step.LIFT:
		handle = handle or (absf(p.y-grip.y)<74.0 and absf(p.x-grip.x)<270.0)
	if step in [Step.WIND,Step.RELAY]:
		var i := 1 if midstream else 0
		handle = handle or p.distance_to(at(WHEELS[i] if route=="wheels" else SHADE[i]))<129.
	if not handle:
		missed = false
		return
	holding = true
	_retreat = 0.
	recoil = Vector3.ZERO
	origin = p
	missed = false
	sound.take()
	drag(p)


func drag(p: Vector2) -> void:
	if street.rolling or street.petting:
		street.drag(p)
		return
	if phone_call.active:
		phone_call.drag(p)
		return
	if not holding:
		return
	var shift := p-origin
	var span := at(_target())-at(_anchor())
	var direction := span.normalized()
	var cross := direction.cross(shift)
	var along := shift.dot(direction)
	var tolerance := 146. if step==Step.RELAY else 128.
	aligned = absf(cross)<tolerance
	_offset = Vector3(-direction.y,-direction.x,.0)*clampf(cross*.003,-.54,.54)*smoothstep(48.,tolerance,absf(cross))
	match step:
		Step.LIFT:
			progress = clampf(-shift.y/(-span.y*0.73),0.0,1.0)
			aligned = true
			_offset = Vector3.ZERO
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
			aligned = not choice.is_empty()
			_offset = Vector3.ZERO
			var travel_to := high if up < down else low
			progress = clampf(shift.length()/maxf(70.0,travel_to.distance_to(at(SOURCE))),0.0,1.0)
			if previous != choice and not choice.is_empty():
				sound.ripple(1.22 if choice=="awning" else 0.92)
			# Track the fingertip in the same perspective space as the receiving object.
			var depth := SOURCE.z+.65*progress
			var pixel := lens.pixel(point)
			var ray := lens.project_ray_normal(pixel)
			var aim := lens.global_position + ray*((depth-lens.global_position.z)/ray.z)
			_end = aim.clamp(Vector3(-.94,.39,SOURCE.z),Vector3(3.81,3.09,1.32))
			if not choice.is_empty():
				_end = _end.lerp(_target(),.44+.56*(1.-smoothstep(28.,reach,minf(up,down))))
		Step.WIND, Step.RELAY, Step.HOIST:
			progress = clampf(along/maxf(76.,span.length()*.91),0.,1.)
			var n := int(progress>=.84)
			if step==Step.RELAY and not midstream and progress>=.39:
				n += 1
			if n>_note and aligned:
				if step==Step.HOIST:
					sound.ripple(1.19)
				else:
					var rung := 1 if step==Step.WIND else 1+int(midstream)+n
					sound.sing(.89+.14*rung)
					sound.flap(.45+.13*rung)
				_note = n
	_move_wave()


func release(p: Vector2) -> void:
	if street.rolling or street.petting:
		street.release(p)
		return
	if phone_call.active:
		phone_call.release(p)
		return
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
	elif step==Step.RELAY and aligned and not midstream and progress>=.39 and progress<.85:
		var rest := crest
		midstream = true
		_transition(Step.RELAY)
		recoil = rest - _anchor()
		sound.ripple(.98)
	elif step != Step.CHOOSE and aligned and progress >= .85:
		sound.flap(0.91)
		sound.ripple(1.13)
		if step == Step.LIFT:
			_transition(Step.PAW)
			sound.cue(&"gate")
		elif step == Step.WIND:
			_transition(Step.RELAY)
		elif step == Step.RELAY:
			_transition(Step.RISE)
		elif step == Step.HOIST:
			_transition(Step.ARRIVE)
	else:
		cancel()
		missed = true
		sound.ripple(0.71)


func cancel() -> void:
	street.cancel()
	if phone_call.active:
		phone_call.cancel()
		return
	if step in [Step.LIFT,Step.CHOOSE,Step.WIND,Step.RELAY,Step.HOIST]:
		recoil = crest-_anchor()
		_offset = Vector3.ZERO
		_retreat = progress
		aligned = false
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
		Step.LAND:
			crest = _target_at_shop()+Vector3(0,.20,.12)*sin(PI*clampf(age/1.04,.0,1.))
		Step.WIND:
			crest = _anchor().lerp(_target(),p)
			crest.x += .129*sin(PI*p) if route=="wheels" else .017*sin(PI*p)
			crest.z += .079*sin(PI*p)
		Step.RELAY:
			var q := 1.+p if midstream else 2.*p
			var index := mini(1,int(q))
			crest = _relay_point(index).lerp(_relay_point(index+1),q-index)
			crest.y += .137*sin(PI*(q-index))
		Step.RISE:
			crest = _relay_point(2).lerp(_ready_point(),smoothstep(0.0,2.23,age))
		Step.HOIST:
			crest = _ready_point().lerp(BINDING+Vector3.BACK*0.21,p)
		Step.ARRIVE:
			crest = BINDING + Vector3(0.28*smoothstep(0.0,1.40,age),0.04,0.21)
	if holding:
		crest += _offset
	else:
		crest += recoil*exp(-6.1*age)*cos(11.0*age)
		crest.y += 0.027*sin(clock*2.15)


func tick(dt: float) -> void:
	street.pose(clock,dt)
	if step==Step.CALL:
		_opening(dt)
		if not phone_call.answered or phone_call.time<phone_call.END:
			return
		_land_wave()
	age += dt
	if step == Step.PAW:
		if age>=.19 and age-dt<.19:
			street.sparrows.rise(self,.0)
		if age>=.92 and age-dt<.92:
			shop.splash(clock)
		if age >= 1.19 and _note == 0:
			sound.ripple(0.83)
			_note = 1
		if age >= 3.74:
			_transition(Step.CHOOSE)
	elif step == Step.LAND and age >= 1.04:
		_transition(Step.WIND)
	elif step == Step.RISE and age >= 2.24:
		_transition(Step.HOIST)
	elif step == Step.ARRIVE and age >= 1.67 and not completed:
		memory["route"] = route
		sound.cue(&"bamboo")
		finish()
	_view()
	_move_wave()
	var motion := progress+_retreat*exp(-6.1*age)*maxf(0.,cos(11.*age))
	var lift := motion if step == Step.LIFT else 1.0
	var charge := 0.0
	if step == Step.LAND:
		charge = 0.11*smoothstep(0.0,0.4,age)
	elif step==Step.WIND:
		charge = lerpf(.11,1./3.,motion)
	elif step == Step.RELAY:
		charge = lerpf(2./3. if midstream else 1./3.,1.,motion)
	elif step >= Step.RISE:
		charge = 1.0
	var up := smoothstep(0.0,2.23,age) if step == Step.RISE else float(step>Step.RISE)
	var reach := motion if step == Step.HOIST else float(step==Step.ARRIVE)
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
	current.school = tide_state
	current.pose(clock,crest,lift,step==Step.LIFT,step==Step.ARRIVE,holding)
	coast.pose(clock+harbour_clock,0.21+charge*0.65)
	_guide()
