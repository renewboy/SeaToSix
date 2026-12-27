extends RefCounted
## Two keepsakes up close and a view down into the street.
const STREET := 0
const PHONE := 1
const BELOW := 2
var below := preload("res://floors/summer/sidewalk.gd").new()
const SITES := [Vector3(-1.84,1.42,.02),Vector3(1.97,1.80,.03),Vector3(0,.70,.73)]
const SIGNAL := preload("res://floors/supper/flare.gdshader")
var model := preload("res://floors/summer/miniature.gd").new()
var phone := preload("res://floors/summer/handset.gd").new()
var frame: Transform3D
var close := -1
var zoom := 0.
var leaving := false
var pressed := false
var seen := 0
var _start := Vector2.ZERO
var _year := .0
var _origin := .0
var _moved := false
var _visit := -1
var _gleams: Array[ShaderMaterial] = []
var _signal := -5.
var _host: Node


func build(stage: Node) -> void:
	_host = stage
	frame = stage.lens.transform
	stage.room.add_child(below)
	stage.room.add_child(model)
	model.position = Vector3(1.681,.559,.19)
	model.scale = Vector3.ONE*.113
	model.build(stage)
	stage.room.add_child(phone)
	phone.position = Vector3(-.935,.552,.692)
	phone.build(stage)
	for i in 3:
		var light := QuadMesh.new()
		light.size = Vector2.ONE
		var ink := ShaderMaterial.new()
		ink.shader = SIGNAL
		ink.set_shader_parameter("size",.183)
		ink.set_shader_parameter("core",.47)
		var positions := [model.position+Vector3(-.141,.24,.128),phone.position+Vector3(.0,.059,.063),Vector3(.46,1.036,.264)]
		var spot: MeshInstance3D = stage.piece(stage.room,light,positions[i],ink)
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gleams.append(ink)


func reset() -> void:
	below.hide()
	below.raised = -5.
	below.bought = -5.
	below.rung = -5.
	below.rolled = -5.
	below.tapped = -5.
	below.flavour = 1
	close = -1
	zoom = .0
	leaving = false
	pressed = false
	seen = 0
	_moved = false
	_visit = -1
	_signal = -5.
	_host.lens.transform = frame
	_host.lens.angle = 39.


func centre(i: int) -> Vector2:
	if i==BELOW:
		return _host.at(_host.room.position+Vector3(.448,.921,.166))
	return _host.at(model.to_global(Vector3(0,1.39,0)) if i==0 else phone.global_position+Vector3.UP*.045)


func amount() -> float:
	return _host._age_on_left() if close==PHONE else _host.amount


func _set_date(date: float) -> void:
	if close==PHONE and _host.moored:
		_host.childhood = date
	else:
		_host.amount = date


func press(p: Vector2) -> bool:
	if close<0:
		for index in 3:
			var radius: Vector2 = [Vector2(99,53),Vector2(53,34),Vector2(54,82)][index]
			if ((p-centre(index))/radius).length()<=1.:
				close = index
				if index!=BELOW:
					seen |= 1<<index
				else:
					below.show()
				leaving = false
				_host.sound.take()
				break
		# A press that brings the object closer has no effect on its date.
		return close>=0
	if zoom<.96 or leaving:
		return true
	pressed = true
	_start = p
	_year = amount()
	_origin = _host.chosen_year
	_moved = false
	_visit = -1
	if close==PHONE:
		if phone.hit(_host,p):
			_visit = 3
	else:
		var nearest := 195. if close==BELOW else 231.
		for i in 3:
			var where: Vector2 = below.point(i) if close==BELOW else _host.at(model.to_global(SITES[i]))
			var d := where.distance_to(p)
			if d<nearest:
				_visit = i
				nearest = d
	return true


func drag(p: Vector2) -> void:
	if not pressed:
		return
	var dx := _start.x-p.x
	if absf(dx)>13.:
		_moved = true
	if _moved:
		_set_date(clampf(_year+dx/747.,.202,.995))
		_host.preview = -1.
		_host.sound.cue(&"paper",_host.amount)
		_host._pose()


func release(p: Vector2) -> void:
	if not pressed:
		return
	drag(p)
	pressed = false
	if not _moved and _start.distance_to(p)>34.:
		_visit = -1
		return
	if _moved:
		if _host.phase==1:
			_host.sound.cue(&"unaligned")
		_host.chosen_year = amount()
		_host.furthest = maxf(_host.furthest,_host.amount)
		_host.phase = 0
		_host.locked = false
	elif _visit>=0:
		seen |= 4<<_visit
		_host.trinket.emit(_host.DETAILS[1 if _visit==3 else 5+_visit],false)
		if _visit==3:
			phone.poke()
			_host.sound.world(&"receiver",phone.global_position)
			if amount()>.68:
				_host.sound.cue(&"memory_call")
				_host.found(15)
		else:
			model.poke(_visit)
			if close==BELOW:
				below.touch(_visit,_host.clock)
				if _visit==0 and below.bought==_host.clock and below.shutter.scale.y<.36:
					_host.found(14)
			if _host.amount>.61:
				_host.sound.cue(&"familiar")
			var cue: StringName = [&"shutters",&"bamboo",&"pedal"][_visit]
			if close==BELOW:
				_host.sound.world(cue,below.to_global(below.PLACES[_visit]))
			else:
				_host.sound.world(cue,model.to_global(SITES[_visit]))
		_signal = _host.clock
	else:
		leaving = true
	_host._remember()


func cancel() -> void:
	if pressed:
		_set_date(_year)
		_host.chosen_year = _origin
		pressed = false
	elif close>=0:
		leaving = true


func guide() -> void:
	var year := str(2026-roundi(20.*clampf((amount()-.202)/.793,0.,1.)))
	if zoom<.82 or leaving:
		_host.hint("")
	elif _moved and pressed:
		_host.hint("夏天　"+year)
	elif _visit==3 and amount()>.68 and _host.clock-_signal>.77 and _host.clock-_signal<2.12:
		_host.hint("“到哪儿啦？”")
	elif _host.clock-_signal<1.31:
		_host.hint(["冰棍儿，五毛一根" if _host.amount>.49 else "这盏灯，晚上也亮着","风吹凉了一整个下午","车铃还记得这条路" if _host.amount>.61 else "沿着海边那条路","这串号码，我还记得"][maxi(_visit,0)])
	elif close==BELOW:
		_host.hint(year+" 年　左右滑动翻年份，点车和店铺，点空白回到楼上")
	else:
		_host.hint(year+" 年　左右滑动翻年份，点空白回到窗边")


func pose(t: float, current: float) -> void:
	var years := smoothstep(.25,.93,current)
	model.pose(t,years)
	below.pose(t,years)
	phone.pose(t,smoothstep(.25,.93,_host._age_on_left()))
	for i in 3:
		var glint := pow(maxf(0.,sin(t*.94+PI*i)),12.)*(1.-zoom)
		_gleams[i].set_shader_parameter("clock",t)
		_gleams[i].set_shader_parameter("opacity",glint*(.29 if seen & (1<<i) else .96))


func move_lens(dt: float) -> void:
	if close<0:
		return
	zoom = move_toward(zoom,.0 if leaving else 1.,dt*(.421 if close==BELOW else 1.34))
	var slide := smoothstep(.0,1.,zoom)
	var eye_to: Vector3
	var aim: Vector3
	if close==BELOW:
		_downstairs()
		if leaving and zoom<=0.:
			close = -1
			below.hide()
			_host.lens.transform = frame
		_host.lens.force_update_transform()
		return
	if close==STREET:
		aim = model.global_position+Vector3(0,.144,.01)
		eye_to = aim+Vector3(-.03,.235,.949)
	else:
		var elapsed: float = _host.clock-_signal
		var raised := smoothstep(.0,.53,elapsed)*(1.-smoothstep(2.,2.73,elapsed)) if _visit==3 else 0.
		var older := smoothstep(.25,.72,amount())
		aim = phone.global_position+Vector3(0,.053+(.067+.046*raised)*older,.012)
		eye_to = aim+Vector3(.057,.359,.677)
	var eye := frame.origin.lerp(eye_to,slide)
	eye.y += .204*sin(PI*slide)
	var start := frame.origin-frame.basis.z*4.32
	_host.lens.look_at_from_position(eye,start.lerp(aim,slide))
	_host.lens.angle = lerpf(39.,30.,slide)
	if leaving and zoom<=0.:
		close = -1
		_host.lens.transform = frame
	_host.lens.force_update_transform()


func _downstairs() -> void:
	var origin: Vector3 = _host.room.global_position
	var pan := smoothstep(.0,.38,zoom)
	var sweep := smoothstep(.0,.82,zoom)
	var descend := smoothstep(.48,1.,zoom)
	# The sightline passes between two uprights and above the shelf.
	var eye := (frame.origin-origin).lerp(Vector3(1.351,1.99,0.),pan)
	eye.z = lerpf(frame.origin.z-origin.z,-2.037,sweep)
	eye.x += 2.71*smoothstep(.607,.995,zoom)
	eye.y -= 7.03*descend
	eye.z += 1.671*descend
	var look := (frame.origin-origin-frame.basis.z*4.32).lerp(Vector3(1.49,1.48,-7.25),pan)
	look = look.lerp(Vector3(5.39,-10.12,-4.65),smoothstep(.49,.973,zoom))
	_host.lens.look_at_from_position(origin+eye,origin+look)
	_host.lens.angle = 39.+12.*smoothstep(.39,.91,zoom)
