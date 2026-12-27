extends RefCounted
## A harbour with four continuously adjustable destinations. The boat keeps
## its place on the visible beam, including when the far rim moves.
const U := Vector3.UP
const Z := Vector3.BACK
const SPOON := 3
const HARBOUR := 4
const SKIFF := 5
const SHADE := 6
const MOON := 10
const ROUTES := ["抬起青花碗的边，让青光照回盆里","轻抬碟子，让红光照回盆里","滑动杯子，让蓝光照回盆里","转动勺子，让金光照回盆里"]
var night := preload("res://floors/supper/night.gd").new()
var _express := -1
var _sailed := false
var _invited := false
const HEIGHTS := [.066,.096,.091,.139]
const TONES := [Vector3(.14,.84,.72),Vector3(1.,.25,.29),Vector3(.18,.57,1.),Vector3(1.,.53,.129)]
var turn := .72
var grab := -1
var active := 3
var requested := 3
var voyage := .0
var reached := 0
var connected := [true,true,true,true]
var _source := Vector3.ZERO
var _end := Vector3.ZERO
var _pressed := Vector2.ZERO
var _before := .0
var _spin := Vector3.ZERO
var _stride := 1.
var _home := true
var _arrival := -9.
var _title := 0.
var _yaw := 0.
var _previous_heading := 1.
var _previous_travel := 0.
var _steering := false


func begin(f: Node) -> void:
	f._table.add_child(night)
	night.build(f)
	f._optics.tilt = Vector2.ONE
	f._optics.slide = .020
	for i in 3:
		var paint: ShaderMaterial = f._optics.beams[i].material_override
		paint.set_shader_parameter("rise",HEIGHTS[i])
		paint.set_shader_parameter("tone",TONES[i])
	var beam: ShaderMaterial = f._ribbons[0].material_override
	beam.set_shader_parameter("width",.021)
	beam.set_shader_parameter("rise",HEIGHTS[SPOON])
	beam.set_shader_parameter("filament",true)
	beam.set_shader_parameter("tone",TONES[SPOON])


func restore(f: Node) -> void:
	night.restore(f)
	var beam: ShaderMaterial = f._ribbons[0].material_override
	beam.set_shader_parameter("start",f.DRIFT)
	beam.set_shader_parameter("end",f.HARBOUR)
	beam.set_shader_parameter("width",.053)
	beam.set_shader_parameter("rise",.073)
	beam.set_shader_parameter("filament",false)
	beam.set_shader_parameter("bow",-1.)
	for i in 3:
		var mat: ShaderMaterial = f._optics.beams[i].material_override
		mat.set_shader_parameter("rise",[.057,.091,.039][i])
		mat.set_shader_parameter("tone",Vector3(1.,.473,.119))
		mat.set_shader_parameter("bow",-1.)


func press(f: Node, p: Vector2) -> void:
	if grab>=0: return
	_before = turn
	_pressed = p
	_spin = f._optics.spin
	f.wave_result = 0
	var lamp := night.pick(f,p)
	if lamp>=0:
		grab = SHADE+lamp
		f.wave_edge = night.point(f,lamp)
		f.wave_kind = &"glass"
		return
	var mast: Vector2 = f.at(f._boat.global_position+U*.029)
	if voyage>.113 and p.distance_to(mast)<53.:
		grab = SKIFF
		_previous_heading = _stride
		_previous_travel = voyage
		_steering = false
		f.wave_edge = mast
		f.wave_kind = &"skiff"
		f.sound.cue(&"skiff")
	elif p.distance_to(f._grip())<79.:
		grab = SPOON
		f.wave_kind = &"spoon"
		f.wave_edge = f._grip()
		f.sound.cue(&"spoon")
	elif f._optics.press(f,p):
		grab = f._optics._finger
	elif p.distance_to(f.at(f.HOME+f.HARBOUR))<138.:
		grab = HARBOUR
		f.wave_kind = &"skiff"
		f.wave_edge = f.at(f.HOME+f.HARBOUR)
		f.sound.ripple(1.2)


func drag(f: Node, p: Vector2) -> void:
	if grab<0 or grab==HARBOUR or grab>=SHADE: return
	var delta := p-_pressed
	if grab==SKIFF:
		if not _steering and delta.length()<6.: return
		_steering = true
		var best := INF
		var where := voyage
		var previous: Vector2 = f.at(f.HOME+_path(f,.0)+U*.029)
		for i in range(1,29):
			var end: Vector2 = f.at(f.HOME+_path(f,i/28.)+U*.029)
			var line := end-previous
			var span := clampf((p-previous).dot(line)/maxf(.01,line.length_squared()),0.,1.)
			var miss := p.distance_to(previous+line*span)
			if miss<best:
				best = miss
				where = (i-1+span)/28.
			previous = end
		if absf(where-voyage)>.006: _stride = signf(where-voyage)
		voyage = where
		f.tick(0.)
		return
	if grab==SPOON:
		turn = clampf(_before+delta.x/217.,.0,1.)
	else:
		f._optics.drag(f,p)
		f._optics.spin[grab] = clampf(_spin[grab]+(delta.y if grab==2 else delta.x)*.004,-.69,.69)
	var hit: bool = connected[grab]
	f.tick(0.)
	if not hit and connected[grab]: f.sound.cue(&"glint")


func release(f: Node, p: Vector2) -> void:
	if grab<0: return
	drag(f,p)
	if grab<SPOON: f._optics.release()
	if grab>=SHADE:
		var lamp := grab-SHADE
		grab = -1
		if night.pick(f,p)!=lamp: return
		_title = f.clock
		if lamp==4 and reached==15:
			night.sing(f)
			_invited = true
		else:
			if lamp==4: lamp = _next_dark()
			night.knock(f.clock,lamp)
			if reached&(1<<lamp): night.launch(f,lamp,f._boat.position,.81)
			f.sound.cue(&"glint")
			_express = lamp
			requested = lamp
			if active!=requested and not _home: _stride = -1.
			elif connected[requested]: _stride = 1.
			_sailed = true
		f.tick(0.)
		return
	_sailed = true
	_express = -1
	if grab==SKIFF:
		if not _steering: _stride *= -1.
	else:
		requested = (requested+1)%4 if grab==HARBOUR else grab
		if _home: active = requested
		elif requested!=active: _stride = -1.
	grab = -1
	f.wave_result = 0
	_title = f.clock
	f.tick(0.)


func cancel(f: Node) -> void:
	if grab<0: return
	turn = _before
	f._optics.spin = _spin
	if grab<SPOON: f._optics.release(true)
	if grab==SKIFF:
		voyage = _previous_travel
		_stride = _previous_heading
	grab = -1
	f.wave_result = 0
	f.tick(0.)


func _path(f: Node, u: float) -> Vector3:
	var lift: float = HEIGHTS[active]
	var start: Vector3 = _source if active==SPOON else f._optics.origins[active]
	var target: Vector3 = _end if active==SPOON else f._optics.spots[active]
	var sea: Vector3 = f.HARBOUR.lerp(target,smoothstep(.0,.166,u))
	var swell := .005*sin(19.*(1.-u)-f.clock*3.)*sin(PI*u)
	return f._arc(sea,start,u,lift)+U*swell


func _next_dark() -> int:
	for i in 4:
		var lamp := (active+i)%4
		if not reached&(1<<lamp): return lamp
	return 4


func pose(f: Node, dt: float) -> void:
	_source = f._spoon.transform*Vector3(-.002,-.019,-.013)
	_end = f.HARBOUR+Z*(turn-.72)*.19
	connected[SPOON] = absf(_end.z-f.HARBOUR.z)<.033
	var band: ShaderMaterial = f._ribbons[0].material_override
	band.set_shader_parameter("start",_source)
	band.set_shader_parameter("end",_end)
	f._flow(0,1.,.92 if connected[SPOON] else .47)
	for i in 3:
		connected[i] = f._optics.caught[i]
		var mat: ShaderMaterial = f._optics.beams[i].material_override
		mat.set_shader_parameter("strength",.96 if i==active else .76 if connected[i] else .31)
	if grab==SPOON: f.wave_edge = f._grip()
	if _home:
		if grab<0 and f.clock-_arrival>.42 and (_express<0 or connected[_express]):
			for n in 4:
				var candidate := (requested+n)%4
				if connected[candidate]:
					active = candidate
					_stride = 1.
					_home = false
					break
	elif not connected[active]:
		_stride = -1.
	if not _home and grab!=SKIFF:
		var velocity := 1.08 if _express>=0 else (.51 if active!=SPOON else .41)
		voyage = clampf(voyage+_stride*velocity*dt,.0,1.)
		if voyage>=1. and _stride>0.:
			_stride = -1.
			reached |= 1<<active
			night.arrive(f,self,active)
			if active==_express: _express = -1
			if reached==15 and _sailed and not _invited:
				_invited = true
				night.sing(f)
			if not night.playing:
				f.sound.point(f.at(f.HOME+_path(f,1.)))
				f.sound.cue(&"cup" if active==2 else &"glint")
		if voyage<=0. and _stride<0.:
			_home = true
			_arrival = f.clock
			if requested==active: requested = (active+1)%4
	for i in 4:
		var glow: ShaderMaterial = band if i==SPOON else f._optics.beams[i].material_override
		glow.set_shader_parameter("bow",1.-voyage if i==active else -1.)
		f._lights[i].material_override.set_shader_parameter("opacity",.36 if connected[i] else .23)
	var ship := _path(f,voyage)
	var travel: Vector3 = _path(f,1.)-f.HARBOUR
	var aim := atan2(-travel.z,travel.x)
	if _stride<0.: aim += PI
	var hover := .0017*sin(2.81*f.clock)
	f._boat.visible = true
	f._boat.position = ship+U*hover
	f._boat.scale = Vector3.ONE*.0138
	if grab==SKIFF: f.wave_edge = f.at(f._boat.global_position+U*.029)
	_yaw = lerp_angle(_yaw,aim,1.-exp(-dt*8.))
	f._boat.rotation = Vector3(.056*sin(f.clock*3.1),_yaw,.116*sin(f.clock*2.6))
	f._sail.set_shader_parameter("raised",1.)
	f._broth[1].set_shader_parameter("depth",.96)
	f._broth[1].set_shader_parameter("launch",1.-smoothstep(.0,.23,voyage))
	f._broth[1].set_shader_parameter("bow",Vector2(ship.x-f.BASIN.x,ship.z-f.BASIN.z)/.149)
	for i in 3:
		var fish: MeshInstance3D = f._fish[i]
		var u := clampf(voyage-_stride*(.067+.064*i)*sin(PI*voyage),.0,1.)
		var t: float = f.clock*1.77+TAU*i/3.
		fish.visible = true
		fish.position = _path(f,u)+Vector3(.041*cos(t),.012+.007*sin(2.63*t),.031*sin(t))
		fish.scale = Vector3.ONE*(.00027 if i==2 else .00034)
		fish.rotation = Vector3(.0,-t-PI*.5,.22*sin(t*2.63))
	night.pose(f,self,dt)
	if grab>=SHADE:
		f.hint("松手让船开向这里" if grab<MOON else "听，月亮落在水面上")
	elif grab==SKIFF:
		f.hint("沿光来回拖船，轻点船帆让它掉头")
	elif grab>=0 and grab<HARBOUR:
		f.hint("接上了，松手让船过来" if connected[grab] else "让这束光碰到盆里的亮点")
	elif night.playing:
		f.hint("点月亮，让海静下来" if night.elapsed<2.6 else "")
	elif _express>=0 and not connected[_express]:
		f.hint(ROUTES[_express],f._grip() if _express==3 else f.optic_point(_express))
	elif not connected.has(true):
		f.hint("光散了。试着把一束光送回盆里")
	elif reached==15 and (not _invited or fposmod(f.clock-_title,13.)<5.):
		f.hint("四盏灯都亮了。点月亮，让鱼群跳一支舞",night.point(f,4))
	elif reached!=15 and fposmod(f.clock-_title,13.)<4.8:
		f.hint("点一盏灯，船会沿着同色的光去点亮它",night.point(f,_next_dark()))
	elif fposmod(f.clock-_title,13.)<8.7:
		f.hint("转勺，倾碗，抬碟，滑动玻璃杯。点点水面换航道")
	else:
		f.hint("沿光来回拖船，轻点船帆让它掉头")
