extends "res://shared/floor.gd"
## Lift the curled hem, choose a street crossing and carry the crest upstairs.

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
const WIRE := Vector3(-1.71,2.86,.757)
const FRUIT := Vector3(-3.09,.532,.66)
const FLOATS := [Vector3(-2.47,.32,1.78),Vector3(-.48,.352,2.22),Vector3(1.61,.28,2.39)]
const LANDINGS := {"wheels":BELL,"awning":EAVE,"fruit":FRUIT,"wire":WIRE}
const STITCH := {"wheels":0,"awning":1,"wire":2,"fruit":3}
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
var _wire_u := .08
var _pull_force := .45
var _last_note := -9.
var _wire_left := false
var routes: Array[Dictionary] = []
var _seen: Dictionary = {}
var _answer_sent := false
var rewarding := false
var concert: RefCounted
var parade: Node3D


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
	if concert:
		concert.stop(self)
	rewarding = false
	concert = null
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
	_wire_u = .08
	_pull_force = .45
	_last_note = -9.
	_wire_left = false
	routes.clear()
	_seen.clear()
	_answer_sent = false
	memory.erase("street_routes")
	shop._bell_time = -20.
	shop._look_out = -20.
	shop.quiet()
	shop.stitched = Vector4(-8.,-8.,-8.,-8.)
	shop.fly_tags(clock,{})
	shop.flotilla(0.,false,0.,0.,0.,0.)
	wave_result = 0
	wave_edge = Vector2.ZERO
	wave_kind = &""
	current.visible = true
	creatures.kitten.interest = 0.


func open_call() -> void:
	if step!=Step.CALL or phone_call.active:
		return
	memory["watermelon"] = true
	phone_call.active = true
	phone_call.show()
	tick(0.)


func fork_points() -> PackedVector2Array:
	if step!=Step.CHOOSE or (rewarding and concert.live):
		return PackedVector2Array()
	var wire := _landing("wire") if fork_selected()==2 else street.sparrows.line_at(.145)
	var lip: Vector3 = shop.awnings[0].axle.to_global(Vector3(-.1,-.51,1.017))
	return PackedVector2Array([at(BELL),at(lip),at(wire),at(FRUIT+Vector3.UP*.055)])


func fork_selected() -> int:
	if rewarding:
		return concert.selected
	return STITCH.get(choice,-1) if step==Step.CHOOSE else -1


func fork_hints() -> PackedInt32Array:
	if step!=Step.CHOOSE or (rewarding and concert.live):
		return PackedInt32Array()
	if rewarding:
		return PackedInt32Array([0,1,2,3])
	# Only the wire is suggested. Another landing responds when reached.
	return PackedInt32Array([STITCH.get(choice,STITCH.wire)])


func can_ascend() -> bool:
	return not rewarding and (completed or not routes.is_empty())


func prepare_ascent() -> void:
	# A return visit may be left at any time. Start the rise at the last
	# committed knot without finishing the branch currently being tried.
	if not can_ascend() or completed:
		return
	cancel()
	var knot: Dictionary = routes.back()
	route = knot.path
	_wire_u = knot.wire
	_wire_left = _wire_u>.56
	_pull_force = knot.power
	choice = ""
	midstream = false
	_transition(Step.ARRIVE)
	completed = true
	age = 2.
	tick(0.)


func revisit_fork() -> void:
	cancel()
	shop.quiet()
	if phone_call.active:
		sound.cue(&"skip_call")
	_land_wave()
	completed = false
	rewarding = false
	concert = null
	choice = ""
	route = ""
	midstream = false
	_wire_u = .08
	_wire_left = false
	_answer_sent = false
	_transition(Step.CHOOSE)
	tick(0.)


func start_reward() -> void:
	revisit_fork()
	rewarding = true
	if not parade:
		parade = preload("res://floors/tide/parade.gd").new()
		add_child(parade)
		parade.build()
	concert = preload("res://floors/tide/concert.gd").new()
	concert._rest = SOURCE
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
	if completed and step==Step.ARRIVE:
		var away := smoothstep(.0,1.,progress)
		travel *= 1.-away
		rise *= 1.-away
		follow *= 1.-away
	var position_a := Vector3(-0.82,1.71,5.88).lerp(Vector3(-.19,1.92,7.33),wide)
	var focus := Vector3(-0.107,1.592,0).lerp(Vector3(.34,1.757,0),wide)
	var walk_to := Vector3(1.60,2.13,5.78)
	var look_at_stop := Vector3(3.54,1.78,.37)
	if route=="wire":
		walk_to = Vector3(-.62,1.89,5.13)
		look_at_stop = Vector3(0.,2.95,.61)
	elif route=="fruit":
		walk_to = Vector3(-1.46,3.84,6.21)
		look_at_stop = Vector3(-.66,.68,1.45)
	position_a = position_a.lerp(walk_to,follow)
	focus = focus.lerp(look_at_stop,follow)
	position_a = position_a.lerp(Vector3(1.60,2.13,5.78),rise)
	focus = focus.lerp(Vector3(3.54,1.78,.37),rise)
	position_a += Vector3(0.83,0.76,0.32)*rise + Vector3(0.42,0.45,-0.40)*travel
	focus += Vector3(0.52,0.46,0.09)*rise + Vector3(0.51,0.85,0.07)*travel
	if step==Step.PAW:
		var glance := sin(PI*smoothstep(.0,2.45,age))
		position_a.x-=.18*glance
		focus.x-=.85*glance
	lens.angle = 42.13+1.67*wide-3.2*follow+2.2*rise
	if rewarding:
		position_a = Vector3(.22,2.62,8.34)
		focus = Vector3(.63,1.53,.91)
		lens.angle = 45.6
	lens.look_at_from_position(position_a,focus,Vector3.UP)
	lens.force_update_transform()


func _anchor() -> Vector3:
	if step==Step.ARRIVE:
		return BINDING+Vector3(.28,.04,.21)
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
	if route=="fruit":
		return FLOATS[i]
	if route=="wire":
		return _wire_position(float(i)*.5)
	if route=="wheels":
		var offsets := [Vector3(.334,.205,.173),Vector3(.051,.417,.208),Vector3(.04,.186,.626)]
		return WHEELS[i]+offsets[i]
	return SHADE[i]+Vector3(.02,.47,.314)


func _wire_position(q: float) -> Vector3:
	var u := lerpf(_wire_u,.026 if _wire_left else .974,q)
	var bow := .65*(1.-smoothstep(0.,.62,q))
	return street.sparrows.line_at(u)+Vector3.DOWN*bow


func _ready_point() -> Vector3:
	if route=="wire":
		return Vector3(3.763,3.612,1.146)
	if route=="fruit":
		return Vector3(3.68,1.96,1.61)
	return Vector3(4.61,2.07,1.58) if route == "wheels" else Vector3(4.56,2.62,1.54)


func _target() -> Vector3:
	match step:
		Step.LIFT:
			return WATERLINE
		Step.CHOOSE:
			return SOURCE if choice.is_empty() else _landing(choice)
		Step.WIND:
			return _relay_point(0)
		Step.RELAY:
			return _relay_point(2)
	return BINDING


func _guide() -> void:
	if completed:
		var count := 0
		for key: String in STITCH:
			count+=int(unlocked.has(STITCH[key]) or _seen.has(key))
		var invitation := "把浪拉回街口，也许还能找到别的路" if count<4 else "街口的风都到齐了，去绣册里合奏吧"
		hint("让浪回到街口" if holding else invitation)
		return
	var words := ""
	match step:
		Step.LIFT:
			words = "按住翘起的铁皮，往上提"
		Step.PAW:
			hint("猫爪一松，浪又弹了回来" if age>1.52 else "")
			return
		Step.CHOOSE:
			words = "把浪送上电线吧。也许还有别的路。"
			if not choice.is_empty():
				words = {"wheels":"车铃接住了","awning":"雨棚兜住了风","wire":"麻雀在等你","fruit":"橘子浮起来了"}[choice]
		Step.WIND:
			words = {"wheels":"轮子里有一把小伞","awning":"篷边在动","wire":"把电线当作琴弦","fruit":"橘子想出海"}[route]
		Step.RELAY:
			words = {"wheels":"还有一只车轮没醒","awning":"让风吹过这一排雨棚","wire":"麻雀会跟着浪走","fruit":"让浪穿过一片橘子海"}[route]
			if midstream:
				words = "再送一程"
		Step.HOIST:
			words = "竹竿上有一双空夹子"
		_:
			hint("")
			return
	if missed and age < 1.16:
		words = "浪回来了，再试一次"
	if progress >= .85 and holding and aligned and step!=Step.CHOOSE:
		words = "松手，把浪送出去"
	var start := at(_anchor())
	hint(words,start,Vector2.ZERO if step==Step.CHOOSE else at(_target())-start)


func carrying_water() -> bool:
	return holding


func observe(p: Vector2, linger: float) -> void:
	if phone_call.active or holding or street.rolling or street.petting or rewarding or step not in [Step.LIFT,Step.CHOOSE,Step.WIND,Step.RELAY]:
		shop.brush(Vector2.INF,0.)
		return
	shop.brush(p,linger)


func press(p: Vector2) -> void:
	wave_result = 0
	wave_edge = p
	if rewarding:
		holding = true
		wave_kind = &"concert"
		origin = p
		concert.trail(self,p,true)
		return
	if phone_call.active:
		if p.distance_to(phone_call.SKIP)<110.:
			skip_call()
		else:
			phone_call.press(p)
			if not phone_call.picking_up and not phone_call.answered:
				if street.press(p) and not street.petting and not street.rolling:
					shop.touched(shop.SPARROWS)
		return
	if step in [Step.LIFT,Step.CHOOSE,Step.WIND,Step.RELAY] and p.distance_to(at(_anchor()))>124.:
		if shop.nudge(p):
			wave_kind = &"street"
			return
	if step in [Step.LIFT,Step.CHOOSE]:
		var case_center := at(shop.citrus[3].global_position)
		if ((p-case_center)/Vector2(88.,55.)).length()<1.:
			wave_kind = &"fruit"
			shop.splash(clock,signf(p.x-case_center.x))
			shop.touched(shop.CRATE)
			return
	if step in [Step.LIFT,Step.CHOOSE] and street.press(p):
		wave_kind = &"wire" if not street.rolling and not street.petting else &"street"
		if wave_kind==&"wire":
			shop.touched(shop.SPARROWS)
		hint("")
		return
	if not completed and step not in [Step.LIFT,Step.CHOOSE,Step.WIND,Step.RELAY,Step.HOIST]:
		return
	var grip := at(_anchor())
	var margin := 148.0 if step == Step.LIFT else 120.0
	var handle := p.distance_to(grip) <= margin or p.distance_to(at(crest)) < 115.0
	if step == Step.LIFT:
		handle = handle or (absf(p.y-grip.y)<74.0 and absf(p.x-grip.x)<270.0)
	if step in [Step.WIND,Step.RELAY]:
		var i := 1 if midstream else 0
		if route in ["wheels","awning"]:
			handle = handle or p.distance_to(at(WHEELS[i] if route=="wheels" else SHADE[i]))<129.
	if not handle:
		missed = false
		return
	holding = true
	_retreat = 0.
	recoil = Vector3.ZERO
	origin = p
	wave_kind = &"shutter" if step in [Step.LIFT,Step.CHOOSE] else (&"bamboo" if step>=Step.HOIST else StringName(route))
	wave_edge = grip
	missed = false
	sound.take()
	drag(p)


func drag(p: Vector2) -> void:
	if rewarding:
		if holding:
			concert.trail(self,p,false)
		return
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
		Step.ARRIVE:
			progress = clampf(maxf(shift.y,-shift.x*.85)/325.,0.,1.)
			_offset = Vector3.ZERO
			aligned = progress>=.8
			_view()
		Step.LIFT:
			progress = clampf(-shift.y/(-span.y*0.73),0.0,1.0)
			aligned = absf(shift.x)<225.
			_offset = Vector3.ZERO
		Step.CHOOSE:
			var previous := choice
			choice = ""
			var point := at(SOURCE)+shift
			_wire_u = street.sparrows.along_wire(self,point)
			_wire_left = _wire_u>.56
			var closest := INF
			var travel_to := Vector2.ZERO
			for material: String in LANDINGS:
				var aperture: Vector2 = {"wheels":Vector2(79,68),"awning":Vector2(99,63),
						"fruit":Vector2(85,61),"wire":Vector2(70,58)}[material]
				var target := at(_landing(material))
				var distance := ((point-target)/aperture).length()
				if distance<closest:
					closest = distance
					travel_to = target
					if distance<1. and shift.length()>57.:
						choice = material
			aligned = not choice.is_empty()
			wave_kind = StringName(choice) if aligned else &"shutter"
			_offset = Vector3.ZERO
			progress = clampf(shift.length()/maxf(70.0,travel_to.distance_to(at(SOURCE))),0.0,1.0)
			if previous != choice and not choice.is_empty():
				sound.point(travel_to)
				sound.ripple({"wheels":.92,"awning":1.22,"wire":1.43,"fruit":.77}[choice])
				if choice=="fruit":
					shop.splash(clock)
			# Track the fingertip in the same perspective space as the receiving object.
			var depth := SOURCE.z+.65*progress
			var pixel := lens.pixel(point)
			var ray := lens.project_ray_normal(pixel)
			var aim := lens.global_position + ray*((depth-lens.global_position.z)/ray.z)
			_end = aim.clamp(Vector3(-3.95,.39,SOURCE.z),Vector3(3.81,3.09,1.32))
			if not choice.is_empty():
				_end = _end.lerp(_target(),1.-.44*smoothstep(.32,1.,closest))
		Step.WIND, Step.RELAY, Step.HOIST:
			progress = clampf(along/maxf(44.,span.length()*.94),0.,1.)
			var miss := absf(cross)
			aligned = miss<minf(tolerance,61.+span.length()*.19) and along<span.length()+146.
			var n := int(progress>=.84)
			if step==Step.RELAY and not midstream and progress>=.39:
				n += 1
			if n>_note and aligned:
				if step==Step.HOIST:
					sound.ripple(1.19)
				else:
					var rung := 1 if step==Step.WIND else 1+int(midstream)+n
					if route in ["wire","fruit"]:
						_chime(rung)
					else:
						sound.sing(.89+.14*rung)
						sound.flap(.45+.13*rung)
				_note = n
	_move_wave()
	wave_edge = at(crest)
	if aligned and progress>=.85 and step!=Step.ARRIVE:
		wave_edge = at(_target())


func _chime(rung: int) -> void:
	if clock-_last_note<.105:
		return
	_last_note = clock
	sound.point(at(_relay_point(clampi(rung-1,0,2))))
	if route=="wire":
		sound.world(&"wings",crest)
		sound.ripple(1.08+.14*rung)
	else:
		sound.cue(&"fruit")
		sound.ripple(.68+.085*rung)


func release(p: Vector2) -> void:
	if rewarding:
		if holding:
			concert.trail(self,p,false)
			concert.let_go(self)
			holding = false
		return
	if shop.release_nudge(p):
		return
	if street.rolling or street.petting:
		var slot := shop.CAT if street.petting else shop.ORANGE
		street.release(p)
		shop.touched(slot)
		return
	if phone_call.active:
		phone_call.release(p)
		return
	if not holding:
		return
	drag(p)
	holding = false
	wave_result = 1
	_pull_force = float(tide_state.energy) if tide_state else progress
	if step==Step.ARRIVE:
		if aligned:
			completed = false
			route = ""
			midstream = false
			choice = ""
			_answer_sent = false
			_transition(Step.CHOOSE)
			wave_edge = at(SOURCE)
			sound.ripple(.79)
		else:
			progress = 0.
			wave_result = 0
		tick(0.)
	elif step == Step.CHOOSE and not choice.is_empty():
		route = choice
		var start := crest
		_transition(Step.LAND)
		recoil = start - _target_at_shop()
		sound.cue({"wheels":&"bell","awning":&"awning","wire":&"wire","fruit":&"buoys"}[route])
	elif step==Step.RELAY and aligned and not midstream and progress>=.39 and progress<.85:
		var rest := crest
		midstream = true
		_transition(Step.RELAY)
		wave_edge = at(_anchor())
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
		wave_result = -1
		missed = true
		sound.ripple(0.71)


func cancel() -> void:
	wave_result = 0
	shop.cancel_nudge()
	if rewarding:
		concert.let_go(self)
		concert.stop(self)
		holding = false
		return
	if completed and step==Step.ARRIVE:
		progress = 0.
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


func _landing(material: String) -> Vector3:
	if material=="wire":
		return street.sparrows.line_at(_wire_u)
	return LANDINGS[material]


func _target_at_shop() -> Vector3:
	return _landing(route)


func _move_wave() -> void:
	var p := progress
	match step:
		Step.LIFT:
			crest = LIP.lerp(WATERLINE,p)
			crest.x += 0.13*sin(PI*p)
		Step.PAW:
			var swat := Vector3(-1.471,.699,.921)
			crest = WATERLINE.lerp(swat,smoothstep(0.23,1.22,age))
			crest = crest.lerp(SOURCE,smoothstep(1.30,2.80,age))
			crest.y += (.24+.24*_pull_force)*sin(smoothstep(1.3,2.8,age)*PI)
		Step.CHOOSE:
			crest = _end if holding else SOURCE
		Step.LAND:
			crest = _target_at_shop()+Vector3(0,.20,.12)*sin(PI*clampf(age/1.04,.0,1.))
		Step.WIND:
			crest = _anchor().lerp(_target(),p)
			if route!="wire":
				crest.x += .129*sin(PI*p) if route=="wheels" else .017*sin(PI*p)
				crest.z += .079*sin(PI*p)
			if route=="fruit":
				crest.y+=.42*sin(PI*p)
		Step.RELAY:
			var q := 1.+p if midstream else 2.*p
			var index := mini(1,int(q))
			crest = _relay_point(index).lerp(_relay_point(index+1),q-index)
			crest.y += .137*sin(PI*(q-index))
			if route=="wire":
				crest = _wire_position(q*.5)
		Step.RISE:
			var ascent := smoothstep(0.0,2.23,age)
			crest = _relay_point(2).lerp(_ready_point(),ascent)
			if route in ["wire","fruit"]:
				crest.y += (.23+.35*_pull_force)*sin(PI*ascent)
		Step.HOIST:
			crest = _ready_point().lerp(BINDING+Vector3.BACK*0.21,p)
		Step.ARRIVE:
			crest = BINDING + Vector3(0.28*smoothstep(0.0,1.40,age),0.04,0.21)
			if completed:
				crest = crest.lerp(SOURCE,smoothstep(.0,1.,progress))
				crest.y+=.44*sin(progress*PI)
	if holding:
		crest += _offset
	else:
		crest += recoil*exp(-6.1*age)*cos(11.0*age)
		crest.y += 0.027*sin(clock*2.15)


func tick(dt: float) -> void:
	street.pose(clock,dt)
	shop.fly_tags(clock,unlocked)
	if rewarding:
		_view()
		concert.perform(self,dt)
		return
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
		memory["wire_from"] = _wire_u
		for i in routes.size():
			if routes[i].path==route:
				routes.remove_at(i)
				break
		routes.append({"path":route,"wire":_wire_u,"power":_pull_force})
		memory["street_routes"] = routes.duplicate(true)
		_seen[route] = true
		sound.cue(&"bamboo")
		finish()
		var id: int = STITCH[route]
		if not unlocked.has(id):
			shop.stitched[id] = clock
			discovery.emit(id)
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
	var strength := float(tide_state.energy) if holding and tide_state else _pull_force
	if active=="wire":
		var q := clampf((charge*3.-1.)*.5,0.,1.)
		var pluck := smoothstep(.11,1./3.,charge)*(1.-smoothstep(0.,.62,q))
		street.sparrows.conduct(clock,_wire_u,lerpf(_wire_u,.026 if _wire_left else .974,q),pluck,charge,up,strength)
	else:
		street.sparrows.rest_line()
	shop.flotilla(clock,active=="fruit",charge,up,reach,strength)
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
	if step==Step.CHOOSE and holding and choice.is_empty():
		street.sparrows.cable.set_shader_parameter("load",Vector3(.145,.0,.52))
	if shop.hover==shop.CAT and not street.petting:
		creatures.kitten.stroke = .42*sin(clock*2.41)
		creatures.kitten.petted = maxf(.25,street.nuzzle)
	creatures.pose(clock,paw,route,charge,up,reach)
	if not _seen.is_empty() and step in [Step.RELAY,Step.RISE]:
		_reply(charge,up)
	current.school = tide_state
	current.pose(clock,crest,lift,step==Step.LIFT,step==Step.ARRIVE,holding)
	if step==Step.PAW:
		current.wave.scale*=1.-.722*smoothstep(.58,1.14,age)*(1.-smoothstep(1.47,2.22,age))
	coast.pose(clock+harbour_clock,0.21+charge*0.65)
	_guide()


func _reply(charge: float, up: float) -> void:
	# Keep previously visited objects alive. New waves can wake a neighbour
	# across the street, even if the player has already tried that material.
	var lift := smoothstep(.46,.93,charge)*(1.-up)
	if _seen.has("awning") and route!="awning":
		for i in 3:
			shop.awnings[i].pose(clock,.0,lift*(.49+.31*sin(clock*3.8-i)))
	if _seen.has("wheels") and route!="wheels":
		shop.bell.rotation.z = .134*sin(clock*21.)*lift
	if _seen.has("fruit") and route!="fruit":
		shop.flotilla(clock,true,.68*charge,up,0.,_pull_force)
	if lift>.25 and not _answer_sent:
		_answer_sent = true
		if _seen.has("wire") and route!="wire":
			street.sparrows.rise(self,.8)
		if _seen.has("wheels") and route!="wheels":
			sound.world(&"pedal",BELL)
		if _seen.has("fruit") and route!="fruit":
			shop.splash(clock)
		if _seen.size()>=3:
			street.chirrup()
