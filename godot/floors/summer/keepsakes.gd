extends RefCounted
## Look closely at two real objects without leaving the time wall.
const STREET := 0
const PHONE := 1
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
	stage.room.add_child(model)
	model.position = Vector3(1.681,.559,.19)
	model.scale = Vector3.ONE*.113
	model.build(stage)
	stage.room.add_child(phone)
	phone.position = Vector3(-.935,.552,.692)
	phone.build(stage)
	for i in 2:
		var light := QuadMesh.new()
		light.size = Vector2.ONE
		var ink := ShaderMaterial.new()
		ink.shader = SIGNAL
		ink.set_shader_parameter("size",.183)
		ink.set_shader_parameter("core",.47)
		var spot: MeshInstance3D = stage.piece(stage.room,light,model.position+Vector3(-.141,.24,.128) if i==STREET else phone.position+Vector3(.0,.059,.063),ink)
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gleams.append(ink)


func reset() -> void:
	close = -1
	zoom = .0
	leaving = false
	pressed = false
	seen = 0
	_signal = -5.
	_host.lens.transform = frame
	_host.lens.angle = 39.


func centre(i: int) -> Vector2:
	return _host.at(model.to_global(Vector3(0,1.39,0)) if i==0 else phone.global_position+Vector3.UP*.045)


func press(p: Vector2) -> bool:
	if close<0:
		for index in 2:
			var radius := Vector2(99,53) if index==STREET else Vector2(53,34)
			if ((p-centre(index))/radius).length()<=1.:
				close = index
				seen |= 1<<index
				leaving = false
				_host.sound.take()
				break
		# A press that brings the object closer has no effect on its date.
		return close>=0
	if zoom<.96 or leaving:
		return true
	pressed = true
	_start = p
	_year = _host.amount
	_origin = _host.chosen_year
	_moved = false
	_visit = -1
	if close==PHONE:
		if ((p-centre(PHONE))/Vector2(448,322)).length()<1.:
			_visit = 3
	else:
		var nearest := 231.
		for i in 3:
			var where: Vector2 = _host.at(model.to_global(SITES[i]))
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
		_host.amount = clampf(_year+dx/747.,.202,.995)
		_host.preview = -1.
		_host.sound.cue(&"paper",_host.amount)
		_host._pose()


func release(p: Vector2) -> void:
	if not pressed:
		return
	drag(p)
	pressed = false
	if _moved:
		if _host.phase==1:
			_host.sound.cue(&"unaligned")
		_host.chosen_year = _host.amount
		_host.furthest = maxf(_host.furthest,_host.amount)
		_host.phase = 0
		_host.locked = false
	elif _visit>=0:
		seen |= 4<<_visit
		if _visit==3:
			phone.poke()
			_host.sound.world(&"receiver",phone.global_position)
			if _host.amount>.68:
				_host.sound.cue(&"memory_call")
		else:
			model.poke(_visit)
			if _host.amount>.61:
				_host.sound.cue(&"familiar")
			var cue: StringName = [&"shutters",&"bamboo",&"pedal"][_visit]
			_host.sound.world(cue,model.to_global(SITES[_visit]))
		_signal = _host.clock
	else:
		leaving = true
	_host._remember()


func cancel() -> void:
	if pressed:
		_host.amount = _year
		_host.chosen_year = _origin
		pressed = false
	elif close>=0:
		leaving = true


func guide() -> void:
	var year := str(2026-roundi(20.*clampf((_host.amount-.202)/.793,0.,1.)))
	if zoom<.82 or leaving:
		_host.hint("")
	elif _moved and pressed:
		_host.hint("夏天　"+year)
	elif _visit==3 and _host.amount>.68 and _host.clock-_signal>.77 and _host.clock-_signal<2.12:
		_host.hint("“到哪儿啦？”")
	elif _host.clock-_signal<1.31:
		_host.hint(["冰棍儿，五毛一根" if _host.amount>.49 else "这盏灯，晚上也亮着","风吹凉了一整个下午","车铃还记得这条路" if _host.amount>.61 else "沿着海边那条路","这串号码，我还记得"][maxi(_visit,0)])
	else:
		_host.hint(year+" 年　左右滑动翻年份，点空白回到窗边")


func pose(t: float, amount: float) -> void:
	var years := smoothstep(.25,.93,amount)
	model.pose(t,years)
	phone.pose(t,years)
	for i in 2:
		var glint := pow(maxf(0.,sin(t*.94+PI*i)),12.)*(1.-zoom)
		_gleams[i].set_shader_parameter("clock",t)
		_gleams[i].set_shader_parameter("opacity",glint*(.29 if seen & (1<<i) else .96))


func move_lens(dt: float) -> void:
	if close<0:
		return
	zoom = move_toward(zoom,.0 if leaving else 1.,dt*1.34)
	var slide := smoothstep(.0,1.,zoom)
	var eye_to: Vector3
	var aim: Vector3
	if close==STREET:
		aim = model.global_position+Vector3(0,.144,.01)
		eye_to = aim+Vector3(-.03,.235,.949)
	else:
		var elapsed: float = _host.clock-_signal
		var raised := smoothstep(.0,.53,elapsed)*(1.-smoothstep(2.,2.73,elapsed)) if _visit==3 else 0.
		var older := smoothstep(.25,.72,_host.amount)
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
