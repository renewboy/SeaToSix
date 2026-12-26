extends Node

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
enum Phase { COVER, BREEZE, SEAM, ARRIVAL, BRIDGE, CARRY, SURF, WAIT, RETURN, PLAY }

var tide_state: RefCounted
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
var looking := false
var paused_camera := false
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


func _process(dt: float) -> void:
	_frame(minf(dt, 0.08))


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
	match phase:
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
			if hold != 3:
				kerchief = kerchief.lerp(CROSSING, 1.0-exp(-dt*6.0))
			if _touches_both(kerchief):
				# A held scarf keeps the eye in reach. Stroke along the seam
				# to feed more cloth under it. Releasing lets the tide carry on.
				var flow := 1.
				if hold==3:
					flow = clampf(pull.x/42.,-1.42,1.8)*(1.-smoothstep(17.,42.,absf(pull.y)))
				travel = clampf(travel + dt*flow / 4.5,0.,1.)
				if travel>.78:
					_eye_pause += dt
				else:
					_eye_pause = 0.
				if travel > 0.94 and blink_time < clock - 3.0:
					blink_time = clock
				if _pending_course!=0. and _eye_pause>=.43:
					_breach(_pending_course)
		Phase.SURF:
			if elapsed >= SURF_SECONDS:
				_next(Phase.WAIT)
		Phase.RETURN:
			if elapsed >= 4.6:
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
				mid += clampf(pull.x, -118.0, 20.0)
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
		tug[i] = tug[i].lerp(goal,1.0-exp(-dt*(22.0 if i==hold else 8.0)))
		var wave := Vector3(pulse_x, 220.0, pulse_height)
		if phase == Phase.COVER or phase == Phase.PLAY:
			if pulse_x < -300 or pulse_x > 1930:
				wave = Vector3(fposmod(clock*202,2300.0)-350.0, 280.0, 39)
		elif phase == Phase.BREEZE and hold < 0:
			wave = Vector3(312 + 121*sin(clock*2), 154, (33+19*sin(clock*3))*smoothstep(0.,1.,clock-launch) if vest_sent else 5.+31.*vest_lift)
		elif phase == Phase.BRIDGE:
			wave = Vector3(914+28*sin(clock*2), 156, 22)
		elif phase == Phase.CARRY:
			wave = Vector3(959+travel*337, 178, 42)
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
	var length := 1170.0
	var pitch := -0.76 + sway*0.13
	var visibility := 1.0
	var lead := Vector2(1370,492)
	var red := Vector2(400,534)
	var fish := []
	var flick := Vector2(19*sin(clock*1.43),16*cos(clock*1.86))
	match phase:
		Phase.COVER:
			# The first glimpse is a great passing shadow. The whole animal
			# only fits the alley after the player has joined the sheets.
			var dawn := fposmod(clock+5.1,24.)/24.
			visibility = smoothstep(.01,.14,dawn)*(1.-smoothstep(.84,.99,dawn))*.78
			nose = Vector2(-240.+5640.*dawn,403.-96.*sin(PI*dawn)+23.*sway)
			length = 3020.
			pitch = -.42+.58*sin(TAU*dawn)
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
			length = lerpf(2370.,1170.,opening)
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
			nose = Vector2(1000+350*travel, 354-19*travel+0.88*(kerchief.y-CROSSING.y))
			# Follow the scalloped top edge as the eye moves onto the kerchief.
			nose.y += 22.*smoothstep(.0,.66,travel)
			if hold==3 and _touches_both(kerchief):
				var steering := smoothstep(16.,52.,absf(pull.y))
				nose.x += steering*clampf(pull.x,-59.,59.)*.98
				nose.y += steering*clampf(pull.y,-192.,192.)*.32
			carried_nose = nose
			pitch = -0.24 + (kerchief.y-CROSSING.y)*0.0018
			_carried_pitch = pitch
			lead = Vector2(932,286).lerp(Vector2(1455,286), smoothstep(0.0,0.87,travel))
			lead.y += 148 * sin(smoothstep(0.0,0.87,travel) * PI)
			exit_lead = lead
			red = Vector2(251,492)
		Phase.SURF:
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
				shirt.fly(elapsed,absf(course),reach,carried_nose,resting,clock)
				if shirt.animal.visible:
					visibility = 0.
				pitch = lerpf(pitch,lerpf(.89,-.78,smoothstep(1.44,3.79,elapsed)),strength)
				lead.y += 97.*arc
				backwash = strength
			red = Vector2(251,492)
		Phase.WAIT:
			red = Vector2(251,492)
			if hold == 0:
				red = fish_start + Vector2(clampf(pull.x,-90,1080),clampf(pull.y,-192,50)) - flick
				red.y -= 136.0 * sin(PI*clampf((red.x-248)/1080.0,0,1))
			nose.y += 46+14*sin(clock*1.4)
		Phase.RETURN, Phase.PLAY:
			if phase == Phase.RETURN:
				red = last_rescue.lerp(Vector2(1220,471), smoothstep(0.0,2.8,elapsed))
				red.y -= sin(smoothstep(0,2.8,elapsed)*PI)*116
				nose.y += 46*(1-smoothstep(0,1.75,elapsed))-38*sin(PI*smoothstep(0,4.6,elapsed))
			else:
				red = Vector2(1220,471) + Vector2(87*sin(elapsed*0.41),18*sin(elapsed))
				if hold >= 0:
					nose.y += clampf(pull.y*0.26,-45,64)
					pitch += clampf(pull.y*0.002,-0.34,0.43)
				nose.y -= 29*spring
	if phase != Phase.SURF or course<=0.:
		shirt.animal.hide()
	late_fish = red+flick
	if phase!=Phase.COVER:
		if phase==Phase.WAIT and hold<0:
			var to_finger := pointer-late_fish
			var interest := .33+.29*float(tide_state.trust) if tide_state else .43
			var curiosity := (1.-smoothstep(94.,253.,to_finger.length()))*interest
			late_fish += to_finger.limit_length(105.)*curiosity
			late_fish.x += 73.*sin(clampf((clock-_poke)/1.6,0.,1.)*PI)
		fish = [lead+Vector2(32*sway,12*sin(clock*2)), lead+Vector2(-82+14*sin(clock),-26+19*sin(clock*1.94)), late_fish]
		for n in fish.size():
			if tide_state and (n!=2 or phase!=Phase.WAIT or hold<0):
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
	_wake.pose(elapsed if phase == Phase.SURF else -1.,course<0.,strength,ocean,absf(course),reach)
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
	var v := clampf((center.y-160.0)/498.0,0,1)
	var left: Vector2 = sheets[1].point(Vector2(1,v))
	var right: Vector2 = sheets[2].point(Vector2(0,v))
	return minf(left.x+12.-(center.x-122.),center.x+111.-(right.x-12.))


func _touches_both(center: Vector2) -> bool:
	return _contact_width(center)>=0. and absf(center.y-CROSSING.y)<115


func _pick(at: Vector2) -> int:
	if phase == Phase.BRIDGE or phase == Phase.CARRY:
		return 3 if _in_cloth(3,at) else -1
	if phase == Phase.WAIT:
		return 0 if at.distance_to(late_fish) < 118 or _in_cloth(0,at) else -1
	for i in 3:
		if _in_cloth(i,at):
			return i
	return -1


func _shirt_point() -> Vector2:
	var spot := scenery.linen.grip()
	var unit := scenery.lens.unproject_position(spot)/Vector2(scenery.view.size)
	return (unit-Vector2(.5,.5))*(Vector2(1600,900)+2.*margin)+Vector2(800,450)


func water_step() -> int:
	return phase*10+int(vest_sent)+int(_pending_course!=0.)*2


func carrying_water() -> bool:
	return hold>=0 or vest_held


func press(at: Vector2) -> void:
	pointer = at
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
	if phase==Phase.BREEZE and not vest_sent:
		if at.distance_to(_shirt_point())<152.:
			vest_held = true
			start = at
			pull = Vector2.ZERO
			idle = 0.
			sound.take()
		else:
			hud.response(at,false)
			idle = 4.
		return
	if phase in [Phase.SEAM,Phase.ARRIVAL,Phase.BRIDGE,Phase.PLAY] and at.distance_to(sheets[0].peg(true))<48.:
		clip_found = true
		clip_at = clock
		sound.cue(&"pin")
		blink_time = clock
		return
	hold = _pick(at)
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
	sound.take()
	if phase in [Phase.BRIDGE, Phase.CARRY, Phase.PLAY]:
		blink_time = clock


func drag(at: Vector2) -> void:
	pointer = at
	if vest_held:
		pull = at-start
		var ready := pull.y < -71.
		if ready and not latch:
			sound.ripple(1.12)
			hud.response(at,true)
		latch = ready
		return
	if hold < 0:
		return
	pull = at - start
	var near := false
	match phase:
		Phase.BREEZE:
			near = hold == 0 and pull.y < -54
		Phase.SEAM:
			near = hold == 1 and pull.x < -82
		Phase.BRIDGE:
			kerchief = (anchor+pull).clamp(Vector2(115,84),Vector2(1485,793))
			near = _touches_both(kerchief)
		Phase.CARRY:
			# A long stroke keeps stretching the cloth after its centre reaches
			# the limit. Lateral tension sets the landing point.
			kerchief = (anchor + Vector2(pull.x*.86,pull.y)).clamp(CROSSING - Vector2(150,90), CROSSING + Vector2(150,90))
			near = absf(pull.y)>43 and _touches_both(kerchief)
		Phase.WAIT:
			near = pull.x>173
	if near and not latch:
		sound.ripple(1.28)
		hud.response(at,true)
	latch = near


func _crest(x: float, height: float, speed: float) -> void:
	pulse_x = x
	pulse_height = height
	pulse_speed = speed
	splash = 1.0


func _breach(direction: float) -> void:
	course = direction
	reach = _pending_reach
	_pending_course = 0.
	sound.cue(&"jump" if course<0. else &"dive")
	_crest(675,51,438)
	sound.sing(1.10 if course<0. else .78)
	_next(Phase.SURF)


func release(at: Vector2) -> void:
	if vest_held:
		drag(at)
		vest_held = false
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
			hud.response(at,false)
		latch = false
		pull = Vector2.ZERO
		return
	if hold < 0:
		return
	drag(at)
	var success := latch
	var strength := clampf(pull.length()/126.0,0,1)
	var panel := hold
	hold = -1
	if strength>0.19:
		sound.flap(strength)
	if success:
		match phase:
			Phase.BREEZE:
				_broadcast = clock
				_wind = .58+.42*strength
				_crest(160, 66.+39.*strength, 285.+71.*strength)
				sound.music()
				_next(Phase.SEAM)
			Phase.SEAM:
				_crest(450, 83, 380)
				sound.sing(0.86)
				_next(Phase.ARRIVAL)
			Phase.BRIDGE:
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
				if _eye_pause>=.43:
					_breach(direction)
				else:
					_pending_course = direction
			Phase.WAIT:
				last_rescue = fish_start + Vector2(clampf(pull.x,-90,1080),clampf(pull.y,-192,50))
				last_rescue.y -= 136.0 * sin(PI*clampf((last_rescue.x-248)/1080.0,0,1))
				_crest(late_fish.x, 90, 442)
				sound.music()
				sound.sing(1.0)
				_next(Phase.RETURN)
	elif phase==Phase.WAIT:
		_poke = clock
		sound.ripple(1.37)
	elif phase == Phase.PLAY:
		_crest(at.x, 40+strength*91, 372)
		spring = 1
		if panel == 2:
			sound.ripple(0.92)
	else:
		hud.response(at,false)
		idle = 4.5
	latch = false
	pull = Vector2.ZERO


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
		Phase.BREEZE:
			hud.message = "松手，把浪抖出来" if latch else "捏住左边的床单，向上抖一抖"
			hud.guide = sheets[0].point(Vector2(0.70,0.84))
			hud.direction = Vector2(0,-78)
			if not vest_sent:
				hud.message = "松手，让小鱼游上去" if latch else "捏住左下的白衬衫，把浪抖上去"
				hud.guide = _shirt_point()
				hud.direction = Vector2(44,-127)
		Phase.SEAM:
			hud.message = "接住了，松手" if latch else "把中间的床单往左拉，接住浪"
			hud.guide = sheets[1].point(Vector2(0.32,0.69))
			hud.direction = Vector2(-124,0)
		Phase.BRIDGE:
			hud.message = "松手，让鲸游过来" if latch else "把绣鱼的手帕拉到两块布之间"
			hud.guide = kerchief + Vector2(-50,49)
			hud.direction = (CROSSING-hud.guide)*0.37
			if hold == 3:
				hud.glow = 0.90
				hud.direction = Vector2.ZERO
				hud.guide = CROSSING
			hud.target = CROSSING
		Phase.CARRY:
			hud.message = "抬高手帕跃起，压低钻进袖口"
			if latch:
				hud.message = "松手，往上跃" if pull.y<0 else "松手，从领口跃出来"
			hud.guide = CROSSING+Vector2(-76,8)
			hud.glow *= smoothstep(4.18,4.78,idle)
			hud.direction = Vector2(0,-64 if fmod(idle,5.0)<2.5 else 64)
			if hold == 3 and not _touches_both(kerchief):
				hud.message = "别松开两边，鲸还在等你"
			elif travel < 0.92:
				hud.message = "往右牵，陪鲸游过去" if hold==3 else ""
		Phase.WAIT:
			hud.message = "慢点儿，还有一条呢。" if elapsed<2.8 else "牵着小红鱼，往右送一程"
			if latch:
				hud.message = "松手吧，它追上了"
			hud.guide = late_fish + Vector2(-12,29)
			hud.direction = Vector2(196,0)
		_:
			hud.message = ""
			hud.glow = 0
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
		kerchief = CROSSING
		carried_nose = Vector2(1320,360)
		exit_lead = Vector2(1389,274)
		_carried_pitch = -.24
	if u>=.091 and not _surf_heard:
		_surf_heard = true
		sound.cue(&"jump" if course<0. else &"dive")
	var t := clampf(u,0.,1.)
	clock = 2.6*t
	elapsed = t*4.52
	offsets[2] = Vector2(113,-10)*(1.-smoothstep(.0,.91,elapsed))
	kerchief = CROSSING.lerp(HOME,smoothstep(.98,2.06,elapsed))
	rig.skitter = t if clip_found else 1.
	_update_cloth(0.)
	_swim()
	rig.refresh()
	scenery.pose(clock,Vector2.ZERO,.32*sin(PI*t))
	return Vector2(1336.-1089.*t,418.+sin(PI*t)*(-189. if course<0. else 179.))


func _cancel() -> void:
	vest_held = false
	hold = -1
	finger = -1
	pull = Vector2.ZERO
	latch = false
	if phase == Phase.CARRY:
		_pending_course = 0.
		kerchief = CROSSING


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()
