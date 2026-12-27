extends Node

signal discovery(id: int)
signal trinket(key: StringName, lingered: bool)
signal sea_visit(milestone: int)

var unlocked: Dictionary = {}
var rewarding := false

const Linen := preload("res://cloth/linen.gd")
const Ocean := preload("res://cast/ocean.gd")
const Alley := preload("res://world/alley.gd")
const Rig := preload("res://world/laundry_line.gd")
const Breeze := preload("res://ui/breeze.gd")
const Shore := preload("res://sound/shore.gd")
const PANELS := [Rect2(129, 176, 459, 484), Rect2(579, 141, 490, 570),
		Rect2(1065, 185, 460, 469), Rect2(1146, 8, 245, 202)]
const HOME := Vector2(1268.5, 109)
const CROSSING := Vector2(1102, 416)
const SURF_SECONDS := 4.62
const EYE_AT := .313
const BODY := 1170.
const FAR_LENGTH := 248.
const CHIME := 8
const EMBROIDERY := 9
enum Phase { COVER, BREEZE, SEAM, ARRIVAL, BRIDGE, CARRY, SURF, WAIT, RETURN, PLAY, POD }

var tide_state: RefCounted
var wave_result := 0
var wave_edge := Vector2.ZERO
var wave_kind := &""
var phase := Phase.COVER
var shirt := preload("res://cloth/shirt.gd").new()
var neighbours := Linen.new()
var reach := 0.
var _lift_shirt := 0.
var _broadcast := -12.
var _wind := 0.
var _pending_reach := 0.
var elapsed := 0.0
var clock := 0.0
var idle := 0.0
var pull := Vector2.ZERO
var hold := -1
var finger := -1
var start := Vector2.ZERO
var pointer := Vector2(800, 450)
var anchor := Vector2.ZERO
var latch := false
var kerchief := HOME
var tug := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var offsets := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var travel := 0.0
var course := 0.0
var spring := 0.0
var carried_nose := Vector2.ZERO
var exit_lead := Vector2.ZERO
var late_fish := Vector2.ZERO
var fish_start := Vector2.ZERO
var pulse_x := -600.0
var pulse_height := 0.0
var pulse_speed := 0.0
var blink_time := -2.0
var last_rescue := Vector2.ZERO
var looking := false:
	set(value):
		if value!=looking:
			_sea_marks = 0
			_sea_seconds = 0.
			voyage_time = 0.
		looking = value
var paused_camera := false
var _sea_marks := 0
var _sea_seconds := 0.
var _away := false
var lift := 0.0
var dolly := 0.0
var ink := SubViewport.new()
var laundry := SubViewport.new()
var projection := Sprite2D.new()
var penumbra := Sprite2D.new()
var scattering := ShaderMaterial.new()
var navigation := Label.new()
var voyage_time := 0.0
var margin := Vector2.ZERO
var scenery := Alley.new()
var ocean := Ocean.new()
var sail := preload("res://cast/sailcloth.gd").new()
var rig := Rig.new()
var _wake := preload("res://cast/wake.gd").new()
var _carried_pitch := -0.24
var hud := Breeze.new()
var sound := Shore.new()
var sheets := []
var drift := Vector2.ZERO
var splash := 0.0
var vest_held := false
var vest_sent := false
var incoming := .45
var vest_lift := 0.
var launch := -10.
var clip_found := false
var clip_at := -10.
var _pulley := false
var _poke := -10.
var _waving_back := false
var _surf_heard := false
var _eye_pause := 0.
var _pending_course := .0
var _flow_seconds := 5.
var _carry_length := BODY
var _tail_passed := false
var _unmoored := false
var _last_bridge := CROSSING
var _misfires := 0
var _rescuing := false
var _encore := false
var rescued_red := false
var _seam := Vector2.ZERO
var _silver := Vector2.ZERO
var _travel_on_press := 0.
var _manual_surf := false
var _pod_at := -10.
var _pod_origin := 800.
var _pod_cast := Vector2.ZERO
var fountain: Node3D
var _watched := -1
var _pressed_trinket := -1
var _greeted := false
var _chime_at := -8.
var _thread_at := -8.



func _ready() -> void:
	var sky := CanvasLayer.new()
	sky.layer = -10
	add_child(sky)
	sky.add_child(scenery)
	scenery.setup()

	ink.size = Vector2i(1600, 900)
	ink.transparent_bg = true
	ink.disable_3d = true
	ink.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(ink)
	ink.add_child(ocean)
	scenery.linen.print_water(ink.get_texture())
	ocean.setup()
	ink.add_child(sail)
	sail.stow()
	var whale := ocean.separate_whale()

	laundry.size = ink.size
	laundry.own_world_3d = true
	laundry.msaa_3d = Viewport.MSAA_2X
	laundry.transparent_bg = true
	laundry.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(laundry)
	projection.centered = false
	projection.texture = laundry.get_texture()
	scattering.shader = preload("res://cloth/seams.gdshader")
	scattering.set_shader_parameter("whale",whale)
	penumbra.material = scattering
	add_child(penumbra)
	add_child(projection)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(8, -4.5, 20)
	camera.size = 9.0
	laundry.add_child(camera)
	camera.current = true
	for i in PANELS.size():
		var cloth := Linen.new()
		laundry.add_child(cloth)
		cloth.setup(PANELS[i], i, ink.get_texture(), whale)
		cloth.set_backdrop(scenery.view.get_texture())
		sheets.append(cloth)
	laundry.add_child(neighbours)
	neighbours.setup(Rect2(1000,170,236,436),0,ink.get_texture(),whale)
	neighbours.set_backdrop(scenery.view.get_texture())
	laundry.add_child(shirt)
	shirt.setup()
	var label := SubViewport.new()
	label.size = Vector2i(490,404)
	label.transparent_bg = true
	label.disable_3d = true
	label.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(label)
	label.add_child(preload("res://ui/thread.gd").new())
	sheets[3].set_sewing(label.get_texture())
	var front := CanvasLayer.new()
	front.layer = 4
	add_child(front)
	laundry.add_child(rig)
	rig.setup(sheets)
	laundry.add_child(_wake)
	_wake.setup(scenery.houses)
	front.add_child(hud)
	navigation.text = "‹  回晾衣巷"
	navigation.size = Vector2(211,60)
	navigation.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	navigation.add_theme_color_override("font_shadow_color",Color("123143cc"))
	navigation.add_theme_constant_override("shadow_offset_y",2)
	navigation.add_theme_constant_override("shadow_outline_size",2)
	navigation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	navigation.add_theme_font_override("font",Breeze.LETTER)
	navigation.add_theme_font_size_override("font_size",26)
	navigation.add_theme_color_override("font_color",Breeze.WHITE)
	navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	navigation.hide()
	front.add_child(navigation)
	add_child(sound)
	get_window().size_changed.connect(_resize_views)
	_resize_views()
	_frame(0.0)


func _resize_views() -> void:
	# The world, the moving linen, and the projected swimmers have independent
	# render targets. Fit all three to the actual drawable, including HiDPI.
	var extent := Alley.Kit.resolution(get_window().size)
	var density := extent.x/1600.0
	var frame := get_viewport().get_visible_rect().size
	margin = (frame-Vector2(1600,900))*.5
	scenery.resize(extent,frame)
	hud.position = margin
	hud.fit_frame(margin)
	navigation.position = Vector2(24.,30.)
	ink.size = extent
	ink.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE*density)
	laundry.size = Vector2i((frame*density).round())
	var ortho := laundry.get_camera_3d()
	if ortho:
		ortho.size = frame.y*.01
	rig.margin = margin
	scenery.linen.frame(frame)
	projection.scale = Vector2.ONE / density
	ocean.resize(density)



func _next(value: Phase) -> void:
	phase = value
	_misfires = 0
	_rescuing = false
	elapsed = 0.0
	idle = 0.0
	hold = -1
	latch = false
	pull = Vector2.ZERO


func enter_room(cover: bool) -> void:
	_cancel()
	pointer = Vector2(800.,450.)
	drift = Vector2.ZERO
	clock = 0.
	_restart(not cover)
	if cover:
		_next(Phase.COVER)
	_frame(0.)


func _restart(with_sound := true) -> void:
	ocean.scatter()
	if fountain:
		fountain.reset()
		fountain.hide()
	_watched = -1
	_pressed_trinket = -1
	_greeted = false
	_chime_at = -8.
	_thread_at = -8.
	rig.watched = -1
	rig.skitter_from = 1
	rewarding = false
	_manual_surf = false
	looking = false
	paused_camera = false
	dolly = 0.0
	lift = 0.0
	_next(Phase.BREEZE)
	if with_sound:
		sound.begin()
	pulse_speed = 0.0
	vest_held = false
	vest_sent = false
	vest_lift = 0.
	_pending_reach = 0.
	reach = 0.
	_lift_shirt = 0.
	_broadcast = -12.
	_wind = 0.
	launch = -10.
	clip_found = false
	clip_at = -10.
	_pulley = false
	_poke = -10.
	_waving_back = false
	_surf_heard = false
	_eye_pause = 0.
	_flow_seconds = 5.
	_carry_length = BODY
	_tail_passed = false
	_unmoored = false
	_last_bridge = CROSSING
	_misfires = 0
	_rescuing = false
	_encore = false
	rescued_red = false
	wave_result = 0
	wave_edge = Vector2.ZERO
	wave_kind = &""
	_travel_on_press = 0.
	sail.stow()
	_pending_course = 0.
	kerchief = HOME
	hud.flare = -1
	travel = 0.0
	course = 0.0
	spring = 0.0
	splash = 0.0
	pulse_x = -600.0
	blink_time = -2.0
	for i in 4:
		offsets[i] = Vector2.ZERO
		tug[i] = Vector2.ZERO


func start_reward() -> void:
	_cancel()
	_restart()
	rewarding = true
	vest_sent = true
	ocean.gather()
	if not fountain:
		fountain = preload("res://cast/fountain.gd").new()
		laundry.add_child(fountain)
		fountain.build()
	fountain.turns = 0
	fountain.show()
	_pod_cast = Vector2.ZERO
	_pod_at = -10.
	_pod_origin = 800.
	_next(Phase.POD)
	_frame(0.)


func _process(dt: float) -> void:
	_frame(minf(dt, 0.08))


func _observe_sea(dt: float) -> void:
	if not looking or _away or not can_process() or dt<=0.:
		return
	if not paused_camera:
		_sea_seconds += dt
	var reached := int(lift>=1.) | (int(dolly>=1.)<<1) | (int(_sea_seconds>=20.-.00001)<<2)
	for i in 3:
		if (reached & ~_sea_marks) & (1<<i):
			_sea_marks |= 1<<i
			sea_visit.emit(i)


func _frame(dt: float) -> void:
	clock += dt
	if looking:
		voyage_time += dt
	elif dolly <= 0.0:
		voyage_time = 0.0
	navigation.visible = looking
	navigation.modulate.a = smoothstep(1.22,2.04,voyage_time) * (.85+.13*float((pointer+margin).distance_to(navigation.position+navigation.size*.5)<108.))
	if not looking or not paused_camera:
		dolly = move_toward(dolly, 1.0 if looking else 0.0, dt * (0.064 if looking else 1.15))
	sound.sea_view(dolly)
	lift = move_toward(lift, 1.0 if looking or dolly > 0.17 else 0.0, dt * (1.12 if looking else 2.6))
	_observe_sea(dt)
	if lift>0.0 or dolly>0.0:
		projection.position.y = -(786.0+margin.y)*smoothstep(0,1,lift)
		if lift>=1.:
			penumbra.hide()
		hud.modulate.a = 1.0 - smoothstep(0,0.51,lift)
		if lift > 0.0:
			var aim := (pointer-Vector2(800,450)).clamp(Vector2(-800,-450),Vector2(800,450))
			drift = drift.lerp(aim*0.017,1.0-exp(-dt*3.2))
			scenery.pose(clock,drift,splash,smoothstep(0,1,dolly))
			if lift < 1.0:
				_update_cloth(dt)
				_swim()
				rig.refresh()
			return
	projection.position = Vector2.ZERO
	hud.modulate.a = 1.0
	elapsed += dt
	if hold < 0 and not vest_held:
		idle += dt
	pulse_x += pulse_speed * dt
	splash = move_toward(splash, 0.0, 0.6 * dt)
	spring = move_toward(spring, 0.0, 0.85 * dt)
	var breeze := Vector2(4.0*sin(clock*0.34), 2.0*sin(clock*0.6))
	drift = drift.lerp(breeze + (pointer-Vector2(800,450))*0.017, 1.0-exp(-dt*2.3))
	_flow(dt)
	_update_cloth(dt)
	if hold>=0:
		_sense_edge()
	sail.sail(dt,clock,sheets,phase==Phase.PLAY,splash)
	_swim()
	scenery.pose(clock, drift, splash)
	rig.refresh()
	_overlay()


func _flow(dt: float) -> void:
	var lift_goal := clampf(-pull.y/138.,0.,1.) if vest_held else .0
	vest_lift = lerpf(vest_lift,lift_goal,1.-exp(-dt*19.))
	var gust := sin(PI*clampf((clock-launch)/1.27,0.,1.))
	scenery.linen.take(vest_lift+gust*.76,phase==Phase.BREEZE and (not vest_sent or clock-launch<1.1))
	scenery.linen.relay(clock-_broadcast,_wind)
	rig.skitter = clampf((clock-clip_at)/2.7,0.,1.)
	rig.tick = clock
	match phase:
		Phase.POD:
			fountain.advance(self,dt)
			if fountain.showing:
				splash = maxf(splash,fountain.level*.94)
		Phase.ARRIVAL:
			if elapsed>3.59 and not _pulley:
				_pulley = true
				sound.point(Vector2(1200,180))
				sound.cue(&"take_in")
				_crest(981,56,489)
			if elapsed >= 5.2:
				_next(Phase.BRIDGE)
		Phase.CARRY:
			# The whale can only travel along continuous cloth. Let its eye linger
			# in the handkerchief while the player chooses the exit direction.
			if hold != 3 and not _unmoored:
				kerchief = kerchief.lerp(CROSSING, 1.0-exp(-dt*6.0))
			if not _unmoored and _touches_both(kerchief):
				_last_bridge = kerchief
				# A held scarf keeps the eye in reach. Stroke along the seam
				# to feed more cloth under it. Releasing lets the tide carry on.
				var flow := 1.
				if hold==3:
					flow = clampf(pull.x/42.,-1.42,1.8)*(1.-smoothstep(17.,42.,absf(pull.y)))
				var next := clampf(travel + dt*flow/_flow_seconds,0.,1.)
				# Keep the eye on the small piece until its eyelids have opened.
				# Reversing across the eye lets the player meet it again.
				if next<EYE_AT:
					_eye_pause = 0.
				elif _eye_pause<.59:
					next = EYE_AT
					_eye_pause += dt
					blink_time = clock-_eye_pause
				travel = next
				if travel>=1. and not _tail_passed:
					_tail_passed = true
					sound.point(kerchief)
					sound.cue(&"fluke")
					_crest(kerchief.x,63.,486.)
				if _pending_course!=0. and travel>=1.:
					# The previous frame still held the flukes in the scarf.
					_swim()
					_breach(_pending_course)
		Phase.SURF:
			if elapsed >= SURF_SECONDS:
				if _manual_surf:
					_discover(4 if course<0. else 5)
				_manual_surf = false
				_next(Phase.PLAY if _encore else Phase.WAIT)
				_encore = false
		Phase.RETURN:
			if elapsed >= 4.6:
				if rescued_red:
					_discover(6)
				_next(Phase.PLAY)


func _update_cloth(dt: float) -> void:
	var blend := 1.0 - exp(-dt*9.0)
	var right := 0.0
	var mid := 0.0

	if phase >= Phase.BREEZE and phase <= Phase.CARRY:
		right = 113.0
		if phase <= Phase.SEAM:
			mid = 105.0
			if hold == 1:
				mid += clampf(pull.x, -166.0, 20.0)
	if phase==Phase.ARRIVAL:
		right += 14.*sin(PI*smoothstep(3.63,4.76,elapsed))
	if phase == Phase.SURF:
		right = 113.0 * (1.0-smoothstep(0.0,0.91,elapsed))
		kerchief = kerchief.lerp(HOME, (1.0-exp(-dt*3.5))*smoothstep(1.03,1.74,elapsed))
	elif phase == Phase.BRIDGE and hold < 0:
		kerchief = kerchief.lerp(HOME, 1.0-exp(-dt*7.0))
	if phase == Phase.BREEZE:
		mid *= smoothstep(0.0,0.92,elapsed)
		right *= smoothstep(0.0,0.92,elapsed)
	offsets[1] = offsets[1].lerp(Vector2(mid, 0.05*mid),blend)
	offsets[2] = offsets[2].lerp(Vector2(right, -right*0.09),blend)
	offsets[3] = kerchief - HOME
	_extra_linen(dt)
	rig.kerchief_loose = clampf(kerchief.distance_to(HOME)/100,0.0,1.0)
	# The floor title belongs to the hanging sign. Only the fish travels.
	sheets[3].set_lettering(.0 if phase==Phase.COVER else 1.-smoothstep(1.,5. if hold==3 else 19.,offsets[3].length()))
	var power := 0.23 + 0.35*splash
	if phase >= Phase.BREEZE and phase <= Phase.SEAM:
		power = 0.035 + 0.45*splash
	for i in 4:
		var goal := Vector2.ZERO
		if i == hold and i < 3:
			goal = Vector2(clampf(pull.x*0.56,-96,96),clampf(pull.y*0.7,-103,74))
			if phase == Phase.SEAM:
				goal.x *= 0.14
			elif phase == Phase.WAIT:
				goal *= 0.32
		if i == 3 and phase == Phase.CARRY:
			goal.y = (kerchief.y - CROSSING.y) * 0.12
		elif i==3 and phase not in [Phase.BRIDGE,Phase.SURF]:
			var echo := clock-_thread_at
			goal.x = 24.*sin(8.7*echo)*exp(-1.5*echo)
			goal.y = -14.*absf(sin(5.1*echo))*exp(-1.29*echo)
			if _watched==EMBROIDERY:
				goal.x+=7.*sin(clock*4.38)
		tug[i] = tug[i].lerp(goal,1.0-exp(-dt*(22.0 if i==hold else 8.0)))
		var wave := Vector3(pulse_x, 220.0, pulse_height)
		if phase in [Phase.COVER,Phase.PLAY,Phase.POD]:
			if pulse_x < -300 or pulse_x > 1930:
				wave = Vector3(fposmod(clock*202,2300.0)-350.0, 280.0, 39)
			if phase==Phase.POD and hold>=0:
				wave = Vector3(start.x+pull.x*.64,315.,clampf(-pull.y*.55,-76.,117.))
		elif phase == Phase.BREEZE and hold < 0:
			wave = Vector3(312 + 121*sin(clock*2), 154, (33+19*sin(clock*3))*smoothstep(0.,1.,clock-launch) if vest_sent else 5.+31.*vest_lift)
		elif phase == Phase.BRIDGE:
			wave = Vector3(914+28*sin(clock*2), 156, 22)
		elif phase == Phase.CARRY:
			wave = Vector3(959+travel*337, 178, 36.+13.*sin(PI*travel))
		elif phase == Phase.SURF:
			var passing := sin(PI*elapsed/SURF_SECONDS)
			var position_x := 498.+elapsed*238.
			if course<0.0:
				wave = Vector3(position_x,310.,(50.+54.*absf(course))*passing)
			else:
				wave = Vector3(position_x,352.,-(47.+47.*absf(course))*passing)
		if phase == Phase.SEAM and pulse_x > 508:
			wave = Vector3(508 + 11*sin(clock*2.9), 172, 44 + 16*sin(clock*2.23))
		if i == 3:
			wave.z *= 0.17
		var filling := 0.0
		if phase == Phase.BREEZE and i == 0:
			filling = .78*smoothstep(.07,.89,clock-launch) if vest_sent else .065+.23*vest_lift
		elif phase == Phase.COVER and i<3:
			filling = .89+.1*sin(clock*.87+i)
		elif phase==Phase.POD:
			filling = .45+.13*sin(clock*1.35+i)+.33*splash
		elif phase == Phase.SEAM:
			filling = 0.82 if i == 0 else (0.8 * (1.0 - smoothstep(15, 74, mid)) if i == 1 else 0.0)
		elif phase == Phase.ARRIVAL:
			filling = 0.84 * (1.0 - smoothstep(0.28, 3.9, elapsed)) if i < 2 else 0
		elif phase == Phase.PLAY or phase == Phase.RETURN:
			filling = 0.72 * splash
		elif phase == Phase.SURF and i < 3:
			filling = sin(PI*elapsed/SURF_SECONDS)*(.36 if course<0.0 else .87)
		elif phase == Phase.BRIDGE and i == 3 and latch:
			filling = 0.52
		elif phase == Phase.CARRY:
			filling = (1.-smoothstep(0.,58.,absf(kerchief.y-CROSSING.y)))*.22 if i==3 else .28*smoothstep(.2,.8,travel)*float(i==2)
		sheets[i].tint(filling)
		sheets[i].pose(clock,offsets[i],tug[i],wave,power)


func _extra_linen(dt: float) -> void:
	# A separate length of cotton spans the gap. Its pegs close together as
	# the neighbour reels it in, then disappear with the bundled sheet.
	neighbours.visible = (phase==Phase.BREEZE and vest_sent) or phase==Phase.SEAM or (phase==Phase.ARRIVAL and elapsed<4.91)
	if neighbours.visible:
		var haul := smoothstep(3.59,4.88,elapsed) if phase==Phase.ARRIVAL else 0.
		var unfurl := smoothstep(.1,1.33,clock-launch)
		var gather := 1.-unfurl+smoothstep(.0,.63,haul)
		var depart := (1.-unfurl)+smoothstep(.22,.99,haul)
		var shift := Vector2(149.*gather+(601.+margin.x)*depart,-114.*depart)
		var crest := Vector3(pulse_x,150.,pulse_height+sin(PI*haul)*106.)
		neighbours.pose(clock,shift,Vector2.ZERO,crest,.11+.3*splash)
		neighbours.take_in(gather)
		neighbours.tint(.64*sin(PI*haul)+.42*exp(-pow((pulse_x-1110.)/250.,2.)))
	rig.moving_line(0,neighbours.visible,neighbours.peg(false),neighbours.peg(true),1.24)
	if phase==Phase.CARRY:
		var intent := pull.y if hold==3 else _pending_course*180.
		var up := smoothstep(4.,66.,intent)*.90
		_lift_shirt = lerpf(_lift_shirt,up,1.-exp(-dt*13.))
	elif phase==Phase.SURF and course>0.:
		_lift_shirt = lerpf(_lift_shirt,1.,1.-exp(-dt*15.))
		if elapsed>.48 or _waving_back:
			_lift_shirt = 1.-smoothstep(3.12,3.79,elapsed)
	else:
		_lift_shirt = move_toward(_lift_shirt,0.,dt*4.)
	shirt.hoist(_lift_shirt,clock,margin)
	var centre := Vector2(shirt.blouse.position.x,-shirt.blouse.position.y)*100.
	rig.moving_line(1,shirt.blouse.visible,centre-Vector2(142,0),centre+Vector2(142,0),shirt.DEPTH)


func _swim() -> void:
	var sway := sin(clock*0.79)
	var bend := 0.0
	var strength := 0.0
	var backwash := 0.0
	var nose := Vector2(1447+17*sway, 276+13*sin(clock*0.93))
	var length := BODY
	var pitch := -0.76 + sway*0.13
	var visibility := 1.0
	var lead := Vector2(1370,492)
	var red := Vector2(400,534)
	var fish := []
	var flick := Vector2(19*sin(clock*1.43),16*cos(clock*1.86))
	match phase:
		Phase.POD:
			var contact := start.x if hold>=0 else _pod_origin
			var tow := (pull/191.).limit_length(1.) if hold>=0 else Vector2.ZERO
			var age := clock-_pod_at
			var bounce := sin(PI*clampf(age/2.48,0.,1.))
			var answer: float = fountain.level
			tow.y += .35*answer*sin(fountain.age*4.)
			ocean.school(clock,contact,age,_pod_cast,tow)
			nose = Vector2(1406.,376.)
			length = 1240.
			pitch = -.18+.23*cos(clock)-.3*tow.y
			bend = .22*sin(clock)-.5*tow.y-.64*_pod_cast.y*bounce
			strength = clampf(.56*bounce*_pod_cast.length(),0.,.78)
			lead = Vector2(1259.+117.*sway,420.+54.*sin(clock*1.84))
			red = Vector2(481.+119.*sin(clock*1.13),503.+36.*sway)
			if hold>=0:
				red = red.lerp(pointer.clamp(Vector2(200,275),Vector2(1400,526)),smoothstep(.0,.91,pull.length()/147.))
		Phase.COVER:
			visibility = 0.
			var school := fposmod(clock+3.5,13.6)/13.6
			var across := Vector2(-125.+2020.*school,445.+32.*sin(clock*1.6))
			fish = [across,across+Vector2(-77.,-29.),across+Vector2(-194.+39.*sway,15.)]
		Phase.BREEZE, Phase.SEAM:
			visibility = 0.0
			var push := clampf(-pull.y*0.54, -42, 80) if hold == 0 else 0.0
			lead = Vector2(384,428-push) if phase == Phase.BREEZE else Vector2(384,420).lerp(Vector2(488,408),smoothstep(0,0.92,elapsed))
			red = Vector2(238, 461-push)
			if phase==Phase.BREEZE:
				var ride := (clock-launch) if vest_sent else 0.
				var edge := 731.-67.*vest_lift
				lead = Vector2(218.,edge).lerp(lead,smoothstep(0.,.83,ride))
				red = Vector2(169.,edge+39.).lerp(red,smoothstep(.32,1.24,ride))
			elif phase==Phase.SEAM:
				# A large blinking eye moves towards the held edge.
				var seek := smoothstep(.03,.91,elapsed)
				visibility = seek*.94
				length = 2370.
				nose = Vector2(820.+16.*sway,283.+22.*sin(clock))
				pitch = -.12
		Phase.ARRIVAL:
			var a := smoothstep(0.0,5.1,elapsed)
			var opening := smoothstep(0.,3.64,elapsed)
			length = lerpf(2370.,BODY,opening)
			pitch = lerpf(-.12,-.24,opening)
			nose = Vector2(820.+16.*sway,283.+22.*sin(clock)).lerp(Vector2(1000,354),a)
			nose.y -= 32.*sin(PI*a)
			visibility = .94+.06*a
			lead = Vector2(490,408).lerp(Vector2(932,286), smoothstep(0.0,2.8,elapsed))
			red = Vector2(251,492)
		Phase.BRIDGE:
			nose = Vector2(1000+8*sway, 354+10*sin(clock))
			pitch = -0.24
			lead = Vector2(932,286)
			red = Vector2(251,492)
		Phase.CARRY:
			# The head keeps its full scale until the eye has crossed. The
			# swimmer then sounds into the far sheet, drawing each successive
			# part of the back and finally both flukes through the same seam.
			var depth := smoothstep(.36,1.,travel)
			length = lerpf(BODY,FAR_LENGTH,depth)
			var along := 446.*smoothstep(0.,.47,travel)+62.*travel
			var bridge := CROSSING if _waving_back else _last_bridge
			nose = Vector2(1000.+along,354.+31.*depth+.88*(bridge.y-CROSSING.y))
			nose.x += (bridge.x-CROSSING.x)*sin(PI*travel)
			nose.y += 38.*sin(depth*PI)
			if hold==3 and _touches_both(kerchief):
				var steering := smoothstep(16.,52.,absf(pull.y))
				nose.x += steering*clampf(pull.x,-35.,35.)*.65*depth
				nose.y += steering*clampf(pull.y,-192.,192.)*.18*depth
			carried_nose = nose
			_carry_length = length
			pitch = -0.24 + (bridge.y-CROSSING.y)*0.0018
			_carried_pitch = pitch
			lead = Vector2(932,286).lerp(Vector2(1455,286), smoothstep(0.0,0.43,travel))
			lead.y += 148 * sin(smoothstep(0.0,0.43,travel) * PI)
			exit_lead = lead
			red = Vector2(251,492)
			if _waving_back and rescued_red:
				red = red.lerp(Vector2(1190.,492.),smoothstep(.14,.85,travel))
		Phase.SURF:
			length = lerpf(_carry_length,BODY,smoothstep(0.,1.08,elapsed))
			var u := elapsed/SURF_SECONDS
			var phase_angle := TAU*u
			var arc := maxf(0.,sin(PI*u))
			var direction := smoothstep(0.,1.,u)
			var power := .34+.93*absf(course)
			strength = smoothstep(.06,1.0,elapsed)*(1.-smoothstep(3.18,4.46,elapsed))
			var resting := nose+Vector2(0,46+14*sin(clock*1.4))
			nose = carried_nose.lerp(resting,direction)
			pitch = lerpf(_carried_pitch,pitch,direction)
			lead = exit_lead.lerp(lead,direction)
			if course < 0.0:
				# The head clears the line first. The flukes rise as it re-enters.
				bend = .86*power*strength
				nose.x += (-83.+129.*reach)*arc+104.*sin(phase_angle)
				nose.y -= (146.*arc+41.*sin(phase_angle))*power
				pitch = lerpf(pitch,lerpf(-1.,.62,smoothstep(1.4,3.52,elapsed)),strength)
				lead.y -= 88.*arc*power
			else:
				# A deep, clockwise sounding followed by a surge through the near line.
				bend = -strength*power
				nose = resting
				var end := Vector2(1508.,385.) if _waving_back else resting
				shirt.fly(elapsed,absf(course),reach,carried_nose,end,clock,_carry_length,FAR_LENGTH if _waving_back else BODY)
				if shirt.animal.visible:
					visibility = 0.
				pitch = lerpf(pitch,lerpf(.89,-.78,smoothstep(1.44,3.79,elapsed)),strength)
				lead.y += 97.*arc
				backwash = strength
			red = Vector2(251,492)
			if (_encore or _waving_back) and rescued_red:
				red = Vector2(1168.,493.-61.*arc*power)
		Phase.WAIT:
			red = Vector2(251,492)
			nose.y += 46+14*sin(clock*1.4)
			if hold==2:
				lead += pull.limit_length(150.)*.64
		Phase.RETURN, Phase.PLAY:
			if phase == Phase.RETURN:
				red = last_rescue.lerp(Vector2(1220,471), smoothstep(0.0,2.8,elapsed))
				red.y -= sin(smoothstep(0,2.8,elapsed)*PI)*116
				nose.y += 46*(1-smoothstep(0,1.75,elapsed))-38*sin(PI*smoothstep(0,4.6,elapsed))
			else:
				red = Vector2(1220,471) + Vector2(87*sin(elapsed*0.41),18*sin(elapsed)) if rescued_red else Vector2(251,492)
				if sail.visible:
					var escort := sail.position+Vector2(71.,-39.+9.*sin(clock*2.8))
					lead = lead.lerp(escort,.7+.3*spring)
					if rescued_red:
						red = sail.position+Vector2(-119.-20.*sin(clock),13.)
				if hold >= 0:
					nose.y += clampf(pull.y*0.26,-45,64)
					pitch += clampf(pull.y*0.002,-0.34,0.43)
				nose.y -= 29*spring
	if _waving_back and phase==Phase.SURF:
		var sound_into_sheet := smoothstep(3.79,4.6,elapsed)
		length = lerpf(length,FAR_LENGTH,sound_into_sheet)
		nose = nose.lerp(Vector2(1508.,385.),sound_into_sheet)
		lead = lead.lerp(Vector2(1455.,286.),sound_into_sheet)
		pitch = lerpf(pitch,-.24,sound_into_sheet)
	if phase != Phase.SURF or course<=0.:
		shirt.animal.hide()
	late_fish = red+flick
	if phase!=Phase.COVER:
		if _rescuing and hold==0:
			late_fish = _tow_red()
		elif phase in [Phase.WAIT,Phase.PLAY] and not rescued_red and hold<0:
			var to_finger := pointer-late_fish
			var interest := .33+.29*float(tide_state.trust) if tide_state else .43
			var curiosity := (1.-smoothstep(94.,253.,to_finger.length()))*interest
			late_fish += to_finger.limit_length(105.)*curiosity
			late_fish.x += 73.*sin(clampf((clock-_poke)/1.6,0.,1.)*PI)
		_silver = lead
		fish = [lead+Vector2(32*sway,12*sin(clock*2)), lead+Vector2(-82+14*sin(clock),-26+19*sin(clock*1.94)), late_fish]
		for n in fish.size():
			if tide_state and (n!=2 or not _rescuing):
				fish[n] += tide_state.swim(n)
			if phase==Phase.BREEZE and (not vest_sent or clock-launch<1.24):
				continue
			if fish[n].x < 515.0 or fish[n].x > 1180.0:
				var index := 0 if fish[n].x < 515.0 else 2
				var u := clampf((fish[n].x - PANELS[index].position.x - offsets[index].x + 29.0)/PANELS[index].size.x,0.0,1.0)
				var rim: Vector2 = sheets[index].point(Vector2(u,1.0))
				fish[n].y = minf(fish[n].y,rim.y - 31.0)
	if not fish.is_empty():
		late_fish = fish[2]
	var eye_dt := clock - blink_time
	var blink := smoothstep(0,0.12,eye_dt) * (1-smoothstep(0.23,0.57,eye_dt))
	ocean.arch_whale(bend)
	ocean.pose(clock,nose,length,pitch,visibility,fish,blink)
	if phase==Phase.POD:
		ocean.follow_linen(sheets)
	var bounds := ocean.whale_bounds()
	var opening := smoothstep(12.,104.,offsets[2].x-offsets[1].x)
	for i in sheets.size():
		var presence := visibility
		if i!=0 and phase==Phase.SEAM:
			presence = 0.
		if i!=0 and phase==Phase.ARRIVAL:
			presence *= smoothstep(.0,1.92,elapsed)
		sheets[i].project_whale(bounds,presence,opening)
	if neighbours.visible:
		neighbours.project_whale(bounds,visibility if phase==Phase.ARRIVAL else 0.,0.)
	_cast_between(bounds,visibility,opening,strength)
	if phase==Phase.POD:
		var age := clock-_pod_at
		fountain.paint(ocean,sheets)
		_wake.pose(age if age<3.61 else -1.,_pod_cast.y<0.,strength,ocean,absf(_pod_cast.y),_pod_cast.x)
	else:
		_wake.pose(elapsed if phase == Phase.SURF else -1.,course<0.,strength,ocean,absf(course),reach)
	if _wake.clock<0. and _wake.chime:
		var age := clock-_chime_at
		var sway_chime := exp(-1.41*age)+(.23 if _watched==CHIME else .0)
		_wake.chime.ring(age,sway_chime)
	scenery.linen.light_from_below(lerpf(-1.11,-3.91,smoothstep(.75,3.43,elapsed)),backwash)


# Leave the real air and the buildings visible through the hems. The
# translucent projection behind the cotton is limited to two vertical strips.
func _gap(left: int) -> Vector4:
	var a: Vector2 = sheets[left].point(Vector2(1.,0.))
	var b: Vector2 = sheets[left+1].point(Vector2(0.,0.))
	var c: Vector2 = sheets[left].point(Vector2(1.,1.))
	var d: Vector2 = sheets[left+1].point(Vector2(0.,1.))
	return Vector4(minf(a.x,c.x)-54.,maxf(a.y,b.y)-8.,maxf(b.x,d.x)+54.,minf(c.y,d.y)+8.)


func _cast_between(bounds: Vector4, opacity: float, opening: float, breach: float) -> void:
	penumbra.visible = opacity>.001 and lift<1. and phase!=Phase.SEAM
	if not penumbra.visible:
		return
	ocean.copy_projection(penumbra)
	penumbra.position+=margin+projection.position
	var overlap := 1.
	if phase==Phase.BRIDGE or phase==Phase.ARRIVAL:
		overlap = 0.
	elif phase==Phase.CARRY:
		# Release the shadow as either corner loses the neighbouring sheet.
		overlap = smoothstep(0.,26.,_contact_width(kerchief))*smoothstep(0.,.31,elapsed)
	var top: Vector2 = sheets[3].point(Vector2(.5,0.))
	var bottom: Vector2 = sheets[3].point(Vector2(.5,1.))
	scattering.set_shader_parameter("whale_bounds",bounds)
	scattering.set_shader_parameter("presence",opacity*(1.-.68*breach))
	scattering.set_shader_parameter("first_gap",_gap(0))
	scattering.set_shader_parameter("second_gap",_gap(1))
	scattering.set_shader_parameter("overlap",overlap)
	scattering.set_shader_parameter("connected",opening)
	scattering.set_shader_parameter("scarf",Vector2(top.y,bottom.y))


func _in_cloth(i: int, at: Vector2) -> bool:
	var zone: Rect2 = PANELS[i]
	zone.position += offsets[i]
	if not zone.grow(64).has_point(at):
		return false
	var v := clampf((at.y - zone.position.y) / zone.size.y,0,1)
	var a: Vector2 = sheets[i].point(Vector2(0,v))
	var b: Vector2 = sheets[i].point(Vector2(1,v))
	var u := clampf(inverse_lerp(a.x,b.x,at.x),0,1)
	var top: Vector2 = sheets[i].point(Vector2(u,0))
	var hem: Vector2 = sheets[i].point(Vector2(u,1))
	return at.x >= a.x-28 and at.x <= b.x+28 and at.y >= top.y-27 and at.y <= hem.y+54


func _contact_width(center: Vector2) -> float:
	var delta: Vector2 = center-HOME-offsets[3]
	var a: Vector2 = sheets[3].point(Vector2(0.,.49))+delta
	var b: Vector2 = sheets[3].point(Vector2(1.,.49))+delta
	var left: float = sheets[1].edge_at_y(1.,a.y)
	var right: float = sheets[2].edge_at_y(0.,b.y)
	return minf(left-a.x,b.x-right)


func _touches_both(center: Vector2) -> bool:
	return absf(center.y-CROSSING.y)<115 and _contact_width(center)>=0.


func _cloth_meets() -> bool:
	var y := clampf(start.y+pull.y*.46,260.,510.)
	var widest := -INF
	for offset: float in [-38.,0.,38.]:
		var h := y+offset
		var from: float = sheets[0].edge_at_y(1.,h)
		var to: float = sheets[1].edge_at_y(0.,h)
		if from-to>widest:
			_seam = Vector2((from+to)*.5,h)
			widest = from-to
	wave_edge = _seam
	return widest>=0.


func _tow_red() -> Vector2:
	var p := fish_start + Vector2(clampf(pull.x,-90.,1080.),clampf(pull.y,-192.,50.))
	p.y -= 136.0 * sin(PI*clampf((p.x-248)/1080.0,0,1))
	return p


func _pick(at: Vector2) -> int:
	if phase == Phase.BRIDGE or phase == Phase.CARRY:
		return 3 if _in_cloth(3,at) else -1
	if phase in [Phase.WAIT,Phase.PLAY] and not rescued_red and at.distance_to(late_fish)<91.:
		_rescuing = true
		return 0
	if phase==Phase.PLAY and sail.take(at):
		return sail.berth
	if phase == Phase.WAIT:
		return 2 if at.distance_to(_silver)<140. or _in_cloth(2,at) else -1
	if phase not in [Phase.BREEZE,Phase.SEAM,Phase.PLAY,Phase.POD]:
		return -1
	if phase==Phase.POD:
		var bead: int = fountain.pick(at)
		if bead>=0:
			return bead
	for i in 3:
		if _in_cloth(i,at):
			return i
	return -1


func _shirt_point() -> Vector2:
	var spot := scenery.linen.grip()
	var unit := scenery.lens.unproject_position(spot)/Vector2(scenery.view.size)
	return (unit-Vector2(.5,.5))*(Vector2(1600,900)+2.*margin)+Vector2(800,450)


func carrying_water() -> bool:
	return hold>=0 or vest_held


func at_chime(p: Vector2) -> bool:
	if not _wake.chime or p.x<152. or looking or lift>.0:
		return false
	var point: Vector3 = _wake.chime.to_global(Vector3.DOWN*.28)
	var uv := scenery.lens.unproject_position(point)/Vector2(scenery.view.size)
	var center := (uv-Vector2(.5,.5))*(Vector2(1600,900)+2.*margin)+Vector2(800,450)
	return ((p-center)/Vector2(52.,65.)).length()<1.


func _trinket(p: Vector2) -> int:
	if not p.is_finite() or phase in [Phase.COVER,Phase.SURF] or looking or lift>.0:
		return -1
	if at_chime(p):
		return CHIME
	# The handkerchief hangs in front of the neighbouring pegs. Grabbing
	# its scalloped hem must never reach through and take a hidden clamp.
	if phase==Phase.BRIDGE and _in_cloth(3,p):
		return -1
	if phase not in [Phase.BRIDGE,Phase.CARRY] and p.distance_to(sheets[3].point(Vector2(.694,.682)))<48.:
		return EMBROIDERY
	if phase in [Phase.SEAM,Phase.ARRIVAL,Phase.BRIDGE,Phase.PLAY,Phase.POD,Phase.WAIT]:
		var best := 48.
		var slot := -1
		for i in 6:
			var peg: Vector2 = sheets[i/2].peg(i%2==1)
			var distance := p.distance_to(peg)
			if distance<best and peg.x<1600.+margin.x and not _in_cloth(3,peg):
				slot = i
				best = distance
		return slot
	return -1


func _touch_trinket(thing: int, p: Vector2, deliberate: bool) -> void:
	sound.point(p)
	var key: StringName
	if thing==CHIME:
		key = &"chime"
		_chime_at = clock
		_wake.strike.pitch_scale = 1.13 if deliberate else .92
		_wake.strike.volume_db = -12. if deliberate else -17.
		_wake.strike.play()
	elif thing==EMBROIDERY:
		key = &"embroidery"
		_thread_at = clock
		blink_time = clock
		sound.cue(&"thread")
		sound.ripple(1.3)
	else:
		key = StringName("peg%d"%thing)
		if (deliberate or _pressed_trinket>=0) and not rewarding:
			clip_found = true
		clip_at = clock
		rig.skitter_from = thing
		sound.cue(&"pin")
		blink_time = clock
	_pressed_trinket = -1
	if not _waving_back:
		trinket.emit(key,not deliberate)


func observe(p: Vector2, linger: float) -> void:
	var thing := -1 if carrying_water() else _trinket(p)
	if _pressed_trinket!=thing:
		_pressed_trinket = -1
	if thing!=_watched:
		_greeted = false
		_watched = thing
		rig.watched = thing
	if thing>=0 and not _greeted and linger>.82:
		_greeted = true
		_touch_trinket(thing,p,false)


func press(at: Vector2) -> void:
	pointer = at
	wave_result = 0
	wave_edge = at
	wave_kind = &"cotton"
	_rescuing = false
	if looking or dolly>0.0:
		looking = false
		paused_camera = false
		return
	if phase in [Phase.PLAY, Phase.COVER] and at.distance_to(Breeze.SHORE) < 95:
		looking = true
		if not sound.surf.playing:
			sound.begin()
		pointer = Vector2(800,450)
		return
	if at.distance_to(Breeze.MUTE)<40:
		sound.set_muted(not sound.muted)
		return
	if phase == Phase.COVER or (phase!=Phase.PLAY and at.distance_to(Breeze.AGAIN)<40) or (phase == Phase.PLAY and at.distance_to(Breeze.REPLAY)<126):
		_restart()
		return
	var thing := _trinket(at)
	if thing>=0:
		_watched = thing
		_greeted = false
		_pressed_trinket = thing
		start = at
		rig.watched = thing
		wave_kind = &"chime" if thing==CHIME else &"thread"
		return
	if phase==Phase.BREEZE and not vest_sent:
		if at.distance_to(_shirt_point())<152.:
			vest_held = true
			wave_kind = &"shirt"
			wave_edge = _shirt_point()
			start = at
			pull = Vector2.ZERO
			idle = 0.
			sound.take()
		else:
			hud.response(at,false)
			idle = 4.
		return
	hold = _pick(at)
	if _rescuing:
		wave_kind = &"red"
		wave_edge = late_fish
	elif sail.towing:
		wave_kind = &"sail"
		wave_edge = sail.position
	elif hold==3:
		wave_kind = &"kerchief"
		wave_edge = kerchief
	if hold==3 and phase==Phase.CARRY:
		_pending_course = 0.
	if hold < 0:
		idle = maxf(4.0,idle)
		hud.response(at,false)
		return
	latch = false
	idle = 0
	start = at
	anchor = kerchief
	fish_start = late_fish
	pull = Vector2.ZERO
	_travel_on_press = travel
	sound.take()
	if phase in [Phase.BRIDGE, Phase.PLAY]:
		blink_time = clock


func drag(at: Vector2) -> void:
	pointer = at
	if vest_held:
		pull = at-start
		wave_edge = _shirt_point()+pull.limit_length(164.)
		var ready := pull.y < -71. and absf(pull.x)<144.
		if ready and not latch:
			sound.ripple(1.12)
			hud.response(at,true)
		latch = ready
		return
	if hold < 0:
		return
	pull = at - start
	_sense_edge()


func _sense_edge() -> void:
	wave_edge = start+pull
	var near := false
	match phase:
		Phase.POD:
			wave_edge = start+pull.limit_length(260.)*.71
			near = pull.length()>59.
		Phase.BREEZE:
			wave_edge = sheets[0].hem()
			near = hold == 0 and pull.y < -54 and absf(pull.x)<150.
		Phase.SEAM:
			near = hold==1 and _cloth_meets()
		Phase.BRIDGE:
			kerchief = (anchor+pull).clamp(Vector2(115,84),Vector2(1485,793))
			wave_edge = kerchief
			near = _touches_both(kerchief)
		Phase.CARRY:
			# A long stroke keeps stretching the cloth after its centre reaches
			# the limit. Lateral tension sets the landing point.
			kerchief = (anchor + Vector2(pull.x*.86,pull.y)).clamp(CROSSING - Vector2(150,90), CROSSING + Vector2(150,90))
			wave_edge = kerchief
			near = (_unmoored or absf(pull.y)>43) and _touches_both(kerchief)
		Phase.WAIT,Phase.PLAY:
			if sail.towing:
				near = sail.tow(pull,sheets)
				wave_edge = sail.position
			elif _rescuing:
				wave_edge = _tow_red()
				near = _in_cloth(1,wave_edge) or _in_cloth(2,wave_edge)
			elif phase==Phase.WAIT:
				wave_edge = _silver+pull.limit_length(150.)*.64
				near = hold==2 and pull.y< -73.
			else:
				wave_edge = sheets[hold].hem()
				near = pull.length()>22.
	if near and not latch:
		sound.ripple(1.28)
		hud.response(wave_edge,true)
	latch = near


func _crest(x: float, height: float, speed: float) -> void:
	pulse_x = x
	pulse_height = height
	pulse_speed = speed
	splash = 1.0


func _discover(id: int) -> void:
	if not _waving_back and not rewarding and not unlocked.has(id):
		discovery.emit(id)


func _breach(direction: float, manual := true) -> void:
	_manual_surf = manual
	course = direction
	reach = _pending_reach
	_pending_course = 0.
	sound.cue(&"jump" if course<0. else &"dive")
	_crest(675,51,438)
	sound.sing(1.10 if course<0. else .78)
	_next(Phase.SURF)


func release(at: Vector2) -> void:
	if _pressed_trinket>=0:
		if at.distance_to(start)<38. and _trinket(at)==_pressed_trinket:
			_greeted = true
			_touch_trinket(_pressed_trinket,at,true)
		_pressed_trinket = -1
		return
	if vest_held:
		drag(at)
		vest_held = false
		wave_result = 1 if latch else -1
		if latch:
			vest_sent = true
			launch = clock
			_broadcast = clock
			_wind = .62+.38*clampf(-pull.y/208.,0.,1.)
			var force := float(tide_state.energy) if tide_state else incoming
			_crest(165.,55.+24.*force,244.)
			sound.flap(.74)
			idle = 0.
		else:
			_misfires += 1
			hud.response(at,false)
		latch = false
		pull = Vector2.ZERO
		return
	if hold < 0:
		return
	drag(at)
	var success := latch
	var force := float(tide_state.energy) if tide_state else incoming
	var strength := clampf(.79*pull.length()/126.0+.21*force,0,1)
	var panel := hold
	hold = -1
	wave_result = 1 if success else -1
	if pull.length()>20.:
		sound.flap(strength)
	if phase==Phase.POD:
		wave_result = 0
		fountain.cast(self,panel,pull)
		_pod_cast = (pull/184.).limit_length(1.)
		_pod_at = clock
		_pod_origin = start.x
		var direction := signf(pull.x) if absf(pull.x)>24. else (1. if start.x<800. else -1.)
		_crest(start.x,17.-94.*_pod_cast.y,direction*(421.+199.*strength))
		if success and not fountain.showing:
			sound.sing(.86+.21*strength)
		elif not success:
			sound.ripple(1.09+.14*panel)
		latch = false
		pull = Vector2.ZERO
		return
	if phase==Phase.CARRY:
		if not _touches_both(kerchief):
			_unmoored = true
			_pending_course = 0.
			_misfires += 1
			hud.response(wave_edge,false)
			pull = Vector2.ZERO
			latch = false
			return
		if _unmoored:
			_unmoored = false
			_last_bridge = kerchief
			wave_result = 1
			latch = false
			pull = Vector2.ZERO
			return
	if sail.towing:
		var passed := sail.dock(pull)
		if passed:
			sound.cue(&"skiff")
			_crest(sail.position.x,78.+27.*strength,signf(pull.x)*374.)
			if sail.berth==2:
				_discover(7)
				var steering := sail.signed_course
				if absf(steering)<.28:
					steering = -.79 if sail.arrivals%2 else .83
				_repeat_surf(steering,false)
		else:
			hud.response(at,false)
			wave_result = -1 if pull.length()>22. else 0
		latch = false
		pull = Vector2.ZERO
		return
	if phase==Phase.CARRY and not success and _touches_both(kerchief):
		wave_result = 1 if absf(_travel_on_press-travel)>.012 else 0
		pull = Vector2.ZERO
		latch = false
		return
	if success:
		match phase:
			Phase.BREEZE:
				_broadcast = clock
				_wind = .58+.42*strength
				_crest(160, 66.+39.*strength, 285.+71.*strength)
				sound.music()
				_next(Phase.SEAM)
			Phase.SEAM:
				_crest(_seam.x, 61.+32.*strength, 320.+103.*force)
				sound.sing(0.86)
				_next(Phase.ARRIVAL)
			Phase.BRIDGE:
				_flow_seconds = 5.31-.68*force
				kerchief = CROSSING
				_crest(850, 55, 375)
				travel = 0
				carried_nose = Vector2(1000,354)
				exit_lead = Vector2(932,286)
				_next(Phase.CARRY)
			Phase.CARRY:
				var direction := clampf(pull.y/187.,-1.,1.)
				_pending_reach = clampf(pull.x/64.,-1.,1.)
				if tide_state:
					_pending_reach = lerpf(_pending_reach,tide_state.direction.x,.16)
				if travel>=1.:
					_breach(direction)
				else:
					_pending_course = direction
			Phase.WAIT,Phase.PLAY:
				if _rescuing:
					rescued_red = true
					last_rescue = _tow_red()
					_crest(last_rescue.x, 90, 442)
					sound.music()
					sound.sing(1.0)
					_next(Phase.RETURN)
				elif phase==Phase.WAIT:
					_crest(_silver.x, 58., 320.)
					_next(Phase.PLAY)
				elif panel==2 and absf(pull.y)>106.:
					_repeat_surf(clampf(pull.y/187.,-1.,1.))
				else:
					if panel==0 and pull.y< -34. and sail.berth<0:
						sail.unfold(sheets)
						sound.cue(&"skiff")
					_crest(wave_edge.x, 40+strength*91, 372)
					spring = 1
					if panel==2:
						sound.ripple(.92)
	elif _rescuing:
		_poke = clock
		sound.ripple(1.37)
		if pull.length()<20.:
			wave_result = 0
	elif phase==Phase.PLAY:
		wave_result = 0
	else:
		hud.response(at,false)
		idle = 4.5
	if wave_result<0:
		_misfires += 1
	_rescuing = false
	latch = false
	pull = Vector2.ZERO


func _repeat_surf(direction: float, manual := true) -> void:
	_encore = true
	carried_nose = ocean._whale.position
	_carry_length = BODY
	exit_lead = _silver
	_pending_reach = clampf(pull.x/85.,-1.,1.)
	_breach(direction,manual)


func _overlay() -> void:
	hud.title = phase == Phase.COVER
	hud.done = phase == Phase.PLAY
	hud.cursor = pointer
	hud.muted = sound.muted
	hud.clock = clock
	hud.curtain = 1.0-smoothstep(0,0.86,elapsed) if phase == Phase.BREEZE and not hud.journey else 0
	# A gesture earns immediate feedback. Wait before giving away a solution.
	hud.text_alpha = smoothstep(4.13,4.81,idle) if hold<0 and not vest_held else 1.
	if phase == Phase.WAIT and elapsed < 2.8:
		hud.text_alpha = smoothstep(.12,.56,elapsed)*(1.-smoothstep(2.39,2.8,elapsed))
	if phase == Phase.CARRY and hold<0:
		hud.text_alpha = smoothstep(4.13,4.81,idle-4.2)
	hud.target = Vector2.ZERO
	hud.direction = Vector2.ZERO
	hud.glow = smoothstep(.55,1.41,idle) if hold < 0 else 0.0
	match phase:
		Phase.POD:
			hud.glow = 0.
			hud.text_alpha = 1.
			hud.message = fountain.prompt(hold>=0)
		Phase.BREEZE:
			hud.message = "松手，把浪抖出来" if latch else "床单里有鱼在等风"
			hud.guide = sheets[0].point(Vector2(0.70,0.84))
			hud.direction = Vector2(0,-78)
			if not vest_sent:
				hud.message = "松手，让小鱼游上去" if latch else "白衬衫里有一朵浪"
				hud.guide = _shirt_point()
				hud.direction = Vector2(44,-127)
		Phase.SEAM:
			hud.message = "接住了，松手" if latch else "两块布，隔着一缕风"
			hud.guide = sheets[1].point(Vector2(0.32,0.69))
			hud.direction = Vector2(-124,0)
		Phase.BRIDGE:
			hud.message = "松手，让鲸游过来" if latch else "少了一块布，鲸过不去"
			hud.guide = kerchief + Vector2(-50,49)
			hud.direction = (CROSSING-hud.guide)*0.37
			if hold == 3:
				hud.guide = kerchief
				hud.direction = Vector2.ZERO
		Phase.CARRY:
			hud.message = "它还想在手帕里玩一会儿"
			if latch:
				hud.message = "松手，往上跃" if pull.y<0 else "松手，从领口跃出来"
			hud.guide = CROSSING+Vector2(-76,8)
			hud.glow *= smoothstep(4.18,4.78,idle)
			hud.direction = Vector2(0,-64 if fmod(idle,5.0)<2.5 else 64)
			if _unmoored:
				hud.guide = kerchief
				hud.direction = CROSSING-kerchief
				hud.glow = smoothstep(1.4,2.8,idle)
				hud.message = "接住了，松手" if latch else "两边的布分开了，鲸在等你"
			elif hold == 3 and not _touches_both(kerchief):
				hud.message = "别松开两边，鲸还在等你"
			elif travel < 1. and not latch:
				hud.message = "你停下，它也停下" if hold==3 else ""
		Phase.WAIT:
			hud.message = "慢点儿，还有一条呢。" if elapsed<2.8 else "银鱼想走了，小红鱼还在这儿"
			if latch:
				hud.message = "松手吧，它追上了" if _rescuing else "先让银鱼去探路吧"
			hud.guide = late_fish + Vector2(-12,29)
			hud.direction = Vector2(196,0)
		Phase.PLAY:
			hud.glow = 0.
			if sail.towing:
				hud.message = "风接住了帆，松手吧。" if latch else "一次只能越过一道缝。"
			elif sail.berth==0:
				hud.message = "把小船拖到中间的布上，松手。"
			elif sail.berth==1:
				hud.message = "再牵一次小船，送它去右边。"
			elif not rescued_red:
				hud.message = "小红鱼还在左边等你。"
			elif sail.berth==2:
				hud.message = "把小船送回去，或再抖抖鲸身下的布。"
			else:
				hud.message = "往上抖抖左边的布，看看藏着什么。"
		_:
			hud.message = ""
			hud.glow = 0
	# The first ring only locates a movable object. Let several separate
	# failed attempts precede a direction and keep both exits available.
	var assist := _misfires>=3 and elapsed>12.
	if not assist:
		hud.direction = Vector2.ZERO
		hud.glow *= smoothstep(1.44,2.58,idle)
	elif phase==Phase.BRIDGE:
		hud.target = CROSSING
		if not latch:
			hud.message = "把绣鱼的手帕拉到两块布之间"
	elif phase==Phase.CARRY and not latch and not _unmoored:
		hud.message = "抬高手帕跃起，压低钻进袖口"
	elif phase==Phase.SEAM and not latch:
		hud.message = "把中间的床单往左拉，接住浪"
	elif phase==Phase.BREEZE and not latch:
		hud.message = "捏住左边的床单，向上抖一抖" if vest_sent else "捏住左下的白衬衫，把浪抖上去"
	elif phase==Phase.WAIT and not latch:
		hud.message = "牵着小红鱼，往右送一程"
	hud.layout()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V or (looking and event.keycode == KEY_ESCAPE):
			_cancel()
			looking = not looking
			paused_camera = false
			if looking and not sound.surf.playing:
				sound.begin()
			pointer = Vector2(800,450)
		elif looking and event.keycode == KEY_SPACE:
			paused_camera = not paused_camera
		elif event.keycode == KEY_M:
			sound.set_muted(not sound.muted)
		elif event.keycode == KEY_R or (phase==Phase.COVER and event.keycode==KEY_SPACE):
			_restart()
		elif event.keycode == KEY_ESCAPE:
			_cancel()
	elif looking and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# Scrub the dolly without freezing waves, laundry or the propellers.
		paused_camera = true
		var sign_z := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
		dolly = clampf(dolly + sign_z*minf(absf(event.factor),2.0)*0.015, 0.0, 1.0)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and finger == -1:
		if event.pressed:
			press(event.position)
		else:
			release(event.position)
	elif event is InputEventMouseMotion and finger == -1:
		drag(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and finger == -1:
			finger = event.index
			press(event.position)
		elif event.index == finger and not event.pressed:
			finger = -1
			if event.canceled:
				_cancel()
			else:
				release(event.position)
	elif event is InputEventScreenDrag and event.index == finger:
		drag(event.position)


func reprise(u: float) -> Vector2:
	# Re-enter the real breach or dive, from the same sewn corner.
	if not _waving_back:
		_waving_back = true
		_next(Phase.SURF)
		offsets[1] = Vector2.ZERO
		kerchief = CROSSING
		carried_nose = Vector2(1320,360)
		exit_lead = Vector2(1389,274)
		_carried_pitch = -.24
	if u>=.091 and not _surf_heard:
		_surf_heard = true
		sound.cue(&"jump" if course<0. else &"dive")
	var t := clampf(u,0.,1.)
	clock = 4.52*t
	# Return from the chosen arc to the far cloth, then swim back through
	# the player's embroidered bridge. The glint follows the blue folds.
	var passing := smoothstep(.63,.966,t)
	var reopen := smoothstep(.486,.618,t)
	var fold_back := smoothstep(.938,1.,t)
	if t<.625:
		phase = Phase.SURF
		elapsed = t*SURF_SECONDS/.625
	else:
		phase = Phase.CARRY
		elapsed = .53+(t-.625)*4.52
		travel = 1.-passing
		if absf(travel-EYE_AT)<.095:
			blink_time = clock-.14
	offsets[2] = Vector2(113,-10)*maxf(reopen,1.-smoothstep(.0,.91,elapsed))
	kerchief = CROSSING.lerp(HOME,smoothstep(.98,2.06,elapsed)*(1.-reopen)+fold_back)
	rig.skitter = t if clip_found else 1.
	_update_cloth(0.)
	_swim()
	if sail.arrivals>0:
		sail.berth = 2
		sail.show()
		sail.position = Vector2(1330.,500.).lerp(Vector2(344.,508.),smoothstep(.54,.98,t))
		sail.position.y -= 107.*sin(PI*passing)
		sail.rotation = .12*sin(TAU*5.*t)
		sail.scale = Vector2(-1.,1.)*smoothstep(.0,.17,t)
		sail.queue_redraw()
	rig.refresh()
	scenery.pose(clock,Vector2.ZERO,.32*sin(PI*t))
	var beam := Vector2(1336.-234.*reopen,418.+sin(PI*minf(1.,t/.625))*(-189. if course<0. else 179.))
	return beam.lerp(Vector2(245.,497.),smoothstep(.71,1.,t))


func _cancel() -> void:
	if rewarding and fountain and fountain.showing:
		sound.cue(&"show_stop")
		fountain.reset()
	_pressed_trinket = -1
	_greeted = true
	wave_result = 0
	_rescuing = false
	sail.towing = false
	sail.destination = -1
	if phase==Phase.CARRY:
		_pending_course = 0.
		if _unmoored:
			if hold==3:
				kerchief = anchor
		else:
			kerchief = CROSSING
	vest_held = false
	hold = -1
	finger = -1
	pull = Vector2.ZERO
	latch = false


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true
		_cancel()
