extends "res://shared/interior.gd"
## A living window, a strip of paper and the same date on both sides.
const BOARD := Vector3(-1.255,1.39,.027)
var tokens := preload("res://floors/summer/keepsakes.gd").new()
var desk := preload("res://floors/summer/writing.gd").new()
var pressure := Vector2(.5,0)
var pole := Node3D.new()
var tracing := ShaderMaterial.new()
var paper := ShaderMaterial.new()
var page: MeshInstance3D
var wall := ShaderMaterial.new()
var rod := Node3D.new()
var sill := Node3D.new()
var apartments := Node3D.new()
var bars := Node3D.new()
var catch_light: MeshInstance3D
var ocean_fish: Array[MeshInstance3D] = []
var amount := .202
var grab := -1.
var court := preload("res://floors/summer/courtyard.gd").new()
var mural := SubViewport.new()
var art := preload("res://floors/summer/crayon.gd").new()
var marks := preload("res://floors/summer/crayon.gd").Marks.new()
var pencil := Node3D.new()
var pencil_skin: ShaderMaterial
var ghosts: Array[MeshInstance3D] = []
var started := PackedFloat32Array([-10.,-10.,-10.])
var discovered := 0
var picked := -1
var selected := -1
var lifting_pencil := false
var old_height := -1
var gesture := &""
var last := Vector2.ZERO
var was_aligned := false
var preview := -1.
var furthest := .202
var chosen_year := .202
var lift := .0
var replaying := false
var locked := false
var phase := 0
var arrival := -1.
var trip := 0.
var origin := Vector2.ZERO


func rewind() -> void:
	tokens.reset()
	pressure = Vector2(.5,0)
	amount = .202
	grab = -1.
	gesture = &""
	started.fill(-10.)
	discovered = 0
	picked = -1
	selected = -1
	lifting_pencil = false
	preview = -1.
	furthest = .202
	chosen_year = .202
	lift = 0.
	replaying = false
	marks.reset()
	_repaint()
	locked = false
	phase = 0
	arrival = -1.
	trip = 0.


func build() -> void:
	interior(11.,4.28)
	lens.position += Vector3(-.535,.24,0)
	lens.look_at(room.position+Vector3(-.037,1.352,0))
	environment.ambient_light_color = Color("c5d6f4")
	environment.ambient_light_energy = .677
	for lamp in room.get_children():
		if lamp is OmniLight3D:
			lamp.light_energy = 1.37
			lamp.position = Vector3(1.46,2.83,1.54)
	fill_at(Vector3(-1.42,1.87,1.8),Color("ffddb0"),.79,3.1)
	contact.set_shader_parameter("influence",.86)
	sun.light_energy = 1.14
	lens.angle = 39.
	for part in [[-1.79,1.6,3.58,3.4],[1.19,.278,2.38,.556],[1.19,2.99,2.38,.87],[2.98,1.56,1.2,3.4]]:
		block(room,Vector3(part[0],part[1],-.116),Vector3(part[2],part[3],.232),ECRU,"plaster")
	await next_frame()
	block(room,Vector3(0,3.056,2.13),Vector3(7.18,.128,4.64),ECRU,"plaster")
	for i in 10:
		block(room,Vector3(0,2.987,.036+.443*i),Vector3(7.12,.022,.049),Color("be955d"))
	block(room,Vector3(.0,2.959,.026),Vector3(7.15,.074,.124),OAK)
	for side: float in [-1.,1.]:
		block(room,Vector3(3.536*side,1.53,2.25),Vector3(.13,3.26,4.78),ECRU,"plaster")
	window(1.19,2.38,.556,2.,1.,1.)
	await next_frame()
	desk.build(self)
	for y in [.191,2.59]:
		block(room,Vector3(-1.26,y,.055),Vector3(2.44,.076,.115),TEAL)
	for x in [-2.424,-.079]:
		block(room,Vector3(x,1.39,.044),Vector3(.078,2.36,.132),OAK)
	await next_frame()
	mural.size = Vector2i(1200,1200)
	mural.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(mural)
	mural.add_child(art)
	mural.add_child(marks)
	_build_pencil()
	for mat in [wall,paper]:
		var panel := QuadMesh.new()
		panel.size = Vector2(2.24,2.24)
		panel.subdivide_depth = 1
		panel.subdivide_width = 1
		mat.shader = preload("res://floors/summer/wall.gdshader")
		mat.set_shader_parameter("crayon",mural.get_texture())
		mat.set_shader_parameter("lime",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
		mat.set_shader_parameter("face_sheet",mat==paper)
		mat.set_shader_parameter("tooth",preload("res://materials/cotton_jersey_nor_gl_1k.jpg"))
		var mesh: Mesh = preload("res://floors/summer/wallpaper.gd").roll() if mat==paper else panel
		var panel_piece := piece(room,mesh,BOARD,mat)
		panel_piece.extra_cull_margin = .5
		if mat == paper:
			page = panel_piece
	await next_frame()
	room.add_child(rod)
	room.add_child(sill)
	room.add_child(bars)
	room.add_child(apartments)
	rod.add_child(pole)
	var bamboo := Craft.new()
	bamboo.rod(Vector3(-.044,0,0),Vector3(1.142,0,0),.028,Color("e4a84b"),34,.018,true)
	for i in 7:
		var knot := Vector3(.039+.169*i,0,0)
		var radius := .028-.00141*i
		bamboo.disk(knot,X,radius+.002,.009,Color("824221"),27)
		bamboo.ring(knot,X,radius,.0027,Color("ffdc8f"),TAU,0,30)
	for i in 8:
		bamboo.ring(Vector3(1.081+.007*i,0,0),X,.0198,.0037,Color("90422b"),TAU,0,24)
	piece(pole,bamboo.bake(),Vector3.ZERO,style("wood",Color.WHITE))
	await next_frame()
	var hinge := Craft.new()
	hinge.rod(Vector3(-.044,0,-.485),Vector3(-.044,0,.015),.023,IRON,24,-1,true)
	for offset in [-.474,-.171,-.013]:
		hinge.disk(Vector3(-.044,0,offset),Z,.041,.039,BRASS)
	hinge.rod(Vector3(-.044,-.077,-.456),Vector3(-.044,.077,-.456),.039,BRASS,32,-1,true)
	hinge.ring(Vector3(-.044,0,0),X,.035,.009,BRASS,TAU,0,30)
	piece(rod,hinge.bake(),Vector3.ZERO,style("metal",Color.WHITE))
	block(sill,Vector3(1.79,0,0),Vector3(1.293,.076,.302),TEAL)
	block(sill,Vector3(1.79,-.023,.151),Vector3(1.294,.023,.014),OAK)
	block(sill,Vector3(2.25,-.17,0),Vector3(.115,.434,.154),TEAL)
	block(sill,Vector3(1.85,-.191,0),Vector3(.886,.062,.071),TEAL).rotation.z = -.37
	for x in [1.43,2.26]:
		oval(sill,Vector3(x,0,.15),Vector3(.017,.017,.007),style("metal",BRASS))
	var support := Craft.new()
	for y in [.002,-.343]:
		support.rod(Vector3(2.251,y,-.367),Vector3(2.251,y,.0),.029,BRASS,24,-1,true)
		support.rod(Vector3(2.251,y-.073,-.347),Vector3(2.251,y+.073,-.347),.042,BRASS,28,-1,true)
		support.disk(Vector3(2.251,y,.075),Z,.031,.016,BRASS)
	piece(sill,support.bake(),Vector3.ZERO,style("metal",Color.WHITE))
	await next_frame()
	plant(sill,Vector3(1.57,.038,0),.131,Flora.Species.CITRUS,Flora.Form.INDIGO)
	plant(room,Vector3(.448,.5575,.166),.132,Flora.Species.LILY,Flora.Form.CLAY)
	var iron := Craft.new()
	for i in 11:
		var x := .10+.216*i
		iron.rod(Vector3(x,0,-1.17),Vector3(x,1.98,-1.17),.015,IRON,16,-1,true)
		for y in [.01,.16,1.17,1.76,1.979]:
			iron.rod(Vector3(x,y-.044,-1.17),Vector3(x,y+.044,-1.17),.021,TEAL,16)
	for y in [.01,.16,1.17,1.76,1.979]:
		iron.rod(Vector3(.03,y,-1.17),Vector3(2.35,y,-1.17),.022,TEAL,16,-1,true)
		for x in [.038,2.342]:
			iron.rod(Vector3(x,y,-1.175),Vector3(x,y,-.07),.021,IRON,16,-1,true)
	piece(bars,iron.bake(),Vector3.ZERO,style("metal",Color.WHITE))
	var path := PlaneMesh.new()
	path.subdivide_width = 78
	path.subdivide_depth = 5
	tracing.shader = preload("res://floors/summer/trace.gdshader")
	var ribbon := piece(room,path,Vector3.ZERO,tracing)
	ribbon.extra_cull_margin = 2.6
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await next_frame()
	await _neighbours()
	await next_frame()
	court.build(self)
	await next_frame()
	tokens.build(self)
	var bead := StandardMaterial3D.new()
	bead.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bead.albedo_color = Color("ffeca0")
	catch_light = oval(room,Vector3(1.155,1.35,.36),Vector3.ONE*.035,bead)
	for i in 3:
		ocean_fish.append(swimmer(i,.28 if i!=2 else .213))
		ghosts.append(swimmer(i,.29 if i!=2 else .2))
	_guide()


func _neighbours() -> void:
	for index in 2:
		await next_frame()
		var building := preload("res://world/architecture/houses.gd").new()
		apartments.add_child(building)
		building.setup(-1,7+2*index,9+2*index)
		building.rotation.y = -1.57
		building.position = Vector3(-30.8,-11.,-3.42-index*.87)
		await next_frame()
		var garden := preload("res://world/details/balconies.gd").new()
		garden.name = "Balconies"
		building.add_child(garden)
		garden.setup(building)
		var plumbing := preload("res://world/plumbing.gd").new()
		building.add_child(plumbing)
		plumbing.setup(building)


const SCHOOL := [Vector2(716,512),Vector2(443,556),Vector2(246,683)]
const OPEN := .995
const TODAY := .202
const MATCH := .55


func _build_pencil() -> void:
	room.add_child(pencil)
	var g := Craft.new()
	var axis := Vector3(.75,-.46,.55).normalized()
	g.rod(Vector3.ZERO,.033*axis,.004,Color("943926"),9,.015,true)
	g.rod(.033*axis,.069*axis,.015,ECRU,10,.024)
	g.rod(.069*axis,.313*axis,.024,Color.WHITE,7,-1,true)
	pencil_skin = style("wood",Color.WHITE).duplicate()
	piece(pencil,g.bake(),Vector3.ZERO,pencil_skin)
	pencil.hide()


func _repaint() -> void:
	marks.queue_redraw()
	mural.render_target_update_mode = SubViewport.UPDATE_ONCE


func _board_point(q: Vector2) -> Vector3:
	return BOARD+Vector3(q.x-600.,600.-q.y,0.)*(2.24/1200.)


func _coordinates(p: Vector2) -> Vector2:
	var pixel := lens.pixel(p)
	var ray := lens.project_ray_normal(pixel)
	var start := lens.position-room.position-BOARD
	var hit := start-ray*(start.z/ray.z)
	return Vector2(600,600)+Vector2(hit.x,-hit.y)*(1200./2.24)


func _paper_edge(x: float) -> float:
	var u := x/1200.
	return 1200.*(amount+.012*sin(8.*u+3.*amount)+.011*cos(4.*u)-.023*u)-55.


func _span() -> float:
	var top := room.position+BOARD+Vector3(.413,1.12,.145)
	return at(top-Y*2.24).y-at(top).y


func _guide() -> void:
	if tokens.close>=0:
		tokens.guide()
		return
	if preview==OPEN:
		hint("纸揭到底，海就在窗外")
	elif gesture==&"measure":
		hint("沿着铅笔印，比一比身高")
	elif gesture==&"draw" or selected>=0:
		hint("在旧墙上画一笔")
	elif gesture==&"calendar" and not locked:
		hint("拨动台历，看看哪一年还能看见海")
	elif gesture==&"picture":
		hint("这条鱼还记得你")
	elif phase==0:
		var start := at(room.position+BOARD+Vector3(.413,1.13-amount*2.24,.145))
		var move := Vector2(0,(MATCH-amount)*_span())
		if amount>MATCH and not locked:
			hint("把时间往回推一点，让竹竿和窗台齐平",start,move)
		elif locked:
			hint("松开手，留住这一年")
		else:
			hint("向下揭开墙纸，让旧竹竿对齐窗台",start,move)
	elif phase==1:
		var p := at(ocean_fish[2].global_position)-Vector2(31.,0)
		hint("沿竹竿把小红鱼送到橘树旁",p,at(room.position+Vector3(1.57,1.51,.66))-p)


func water_step() -> int:
	return phase


func carrying_water() -> bool:
	return grab>=0. and gesture in [&"swim",&"paper"]


func press(p: Vector2) -> void:
	if phase>=2 or grab>=0.:
		return
	if tokens.press(p):
		_guide()
		return
	origin = p
	last = p
	was_aligned = phase==1
	var q := _coordinates(p)
	var revealed := q.y<_paper_edge(q.x) and Rect2(7,5,1186,1185).has_point(q)
	var cup := at(room.position+Vector3(-2.034,.707,.661))
	if phase==1 and p.distance_to(at(ocean_fish[2].global_position)-Vector2(31,0))<119.:
		gesture = &"swim"
		selected = -1
		sound.take()
	elif (p-at(desk.date.global_position)).length()<80.:
		gesture = &"calendar"
	elif ((p-cup)/Vector2(65,97)).length()<=1.:
		gesture = &"draw"
		lifting_pencil = true
		selected = [5,0,3,2,1,0][clampi(floori((p.x-cup.x+59.)/20.),0,5)]
		marks.color = desk.PENCILS[selected]
		pencil_skin.set_shader_parameter("tint",marks.color)
	elif revealed and selected>=0:
		gesture = &"draw"
	elif revealed and q.x>926. and q.y>164. and q.y<909.:
		gesture = &"measure"
		old_height = marks.centimetres
		pencil_skin.set_shader_parameter("tint",desk.PENCILS[0])
	elif q.x>=-19. and q.x<=1230. and q.y>=-20. and q.y<=1222.:
		gesture = &"paper"
		if revealed:
			for i in 3:
				if ((q-SCHOOL[i])/Vector2(128,73)).length()<=1.:
					gesture = &"picture"
					picked = i
					break
	else:
		return
	grab = amount
	preview = -1.
	if gesture in [&"paper",&"calendar"]:
		_begin_time(q)
	elif gesture in [&"measure",&"draw"] and not lifting_pencil:
		_mark(q)
	_guide()


func _begin_time(q: Vector2) -> void:
	selected = -1
	trip = 0.
	lift = 0.
	pressure.x = clampf(q.x/1200.,0.,1.) if gesture==&"paper" else .86
	if was_aligned:
		sound.cue(&"shift_preview")
	phase = 0
	sound.take()


func _mark(q: Vector2) -> void:
	if gesture==&"measure":
		var low := floori(94.+(834.-_paper_edge(1090.))*6./98.)+1
		marks.centimetres = clampi(roundi(94.+(834.-q.y)*6./98.),maxi(90,low),135)
		q = Vector2(1136,834.-(marks.centimetres-94)*98./6.)
	elif q.y<=_paper_edge(q.x) and Rect2(9,8,1182,1170).has_point(q):
		if marks.current.is_empty() or marks.current[-1].distance_to(q)>1.9:
			marks.current.append(q)
	else:
		pencil.hide()
		return
	pencil.rotation.y = -1.87*smoothstep(885.,1020.,q.x)
	pencil.position = _board_point(q)+Z*.004
	pencil.show()
	_repaint()


func drag(p: Vector2) -> void:
	if tokens.close>=0:
		tokens.drag(p)
		return
	if grab<0.:
		return
	var delta := p-origin
	if gesture==&"picture" and delta.length()>19.:
		gesture = &"paper"
		_begin_time(_coordinates(origin))
	if gesture in [&"measure",&"draw"]:
		if lifting_pencil:
			var cup := at(room.position+Vector3(-2.034,.707,.661))
			if ((p-cup)/Vector2(72,108)).length()<1.:
				return
			lifting_pencil = false
		_mark(_coordinates(p))
		if pencil.visible and p!=last:
			sound.cue(&"pencil",minf(1.,.18+p.distance_to(last)/30.))
	elif gesture in [&"paper",&"calendar"]:
		var slide := delta.y/_span()
		if gesture==&"calendar":
			slide = (-delta.y-delta.x)/432.
		amount = clampf(grab+slide,TODAY,OPEN)
		var distance := absf(amount-MATCH)
		var matched := distance < (.081 if locked else .069)
		if matched and not locked:
			sound.ripple(1.43)
		locked = matched
		pressure.y = clampf(slide*.097,-.031,.036)
	elif gesture==&"swim":
		var width := at(room.position+Vector3(1.433,1.48,.843)).x-at(room.position+Vector3(.315,1.48,.843)).x
		trip = clampf(delta.x/width,0.,1.)
		lift = clampf(-delta.y/286.,-.122,.45)
	last = p
	tick(0.)


func _stop_hand() -> void:
	if gesture in [&"measure",&"draw"]:
		lifting_pencil = false
		sound.cue(&"pencil",0.)
		pencil.hide()
	grab = -1.
	gesture = &""


func release(p: Vector2) -> void:
	if tokens.close>=0:
		tokens.release(p)
		return
	if grab<0.:
		return
	drag(p)
	if gesture==&"draw":
		if not marks.current.is_empty():
			marks.strokes.append({"color":marks.color,"points":marks.current.duplicate()})
			marks.current.clear()
			selected = -1
			_repaint()
		elif p.distance_to(origin)>15.:
			selected = -1
	elif gesture==&"picture":
		started[picked] = clock
		discovered |= 1<<picked
		sound.ripple(1.07+.18*picked)
	elif gesture in [&"calendar",&"paper"]:
		if gesture==&"calendar" and p.distance_to(origin)<8.:
			preview = TODAY if amount>.68 else OPEN
			locked = false
		if locked:
			amount = MATCH
			phase = 1
			sound.cue(&"shift_cancel" if was_aligned else &"aligned")
		else:
			if was_aligned:
				sound.cue(&"unaligned")
			chosen_year = amount
		furthest = maxf(furthest,amount)
	elif gesture==&"swim" and trip>.76:
		phase = 2
		arrival = clock
		sound.ripple(.93)
		hint("窗外的海，原来这么近。")
	_stop_hand()
	_remember()
	tick(0.)


func _remember() -> void:
	memory["summer"] = {"drawings":marks.strokes.duplicate(true),"height":marks.centimetres,"keepsakes":tokens.seen,
		"fish":discovered,"lift":lift,"year":chosen_year,"open":furthest,"grip":pressure.x}


func cancel() -> void:
	if tokens.close>=0:
		tokens.cancel()
		return
	if grab>=0.:
		if gesture in [&"paper",&"calendar"]:
			amount = grab
			locked = was_aligned
			phase = int(was_aligned)
			if was_aligned:
				sound.cue(&"shift_cancel")
		elif gesture==&"measure":
			marks.centimetres = old_height
		elif gesture==&"draw":
			marks.current.clear()
		_repaint()
	preview = -1.
	selected = -1
	_stop_hand()
	if phase==1:
		trip = 0.
		lift = 0.
	pressure.y = 0.
	tick(0.)


func tick(dt: float) -> void:
	tokens.move_lens(dt)
	if grab<0.:
		pressure.y = move_toward(pressure.y,0.,dt*.19)
	if phase==2:
		trip = move_toward(trip,1.,dt)
		amount = lerpf(MATCH,1.06,smoothstep(.77,3.,clock-arrival))
		if clock-arrival>3.7 and not completed:
			finish()
	elif grab<0.:
		trip = move_toward(trip,0.,dt*1.72)
		lift = move_toward(lift,0.,dt*.8)
		if preview>=0.:
			amount = move_toward(amount,preview,dt*.78)
			if amount==preview:
				furthest = maxf(furthest,amount)
				chosen_year = amount
				preview = -1.
				_remember()
	sound.cue(&"paper",amount)
	_pose()
	_guide()


func _pose() -> void:
	desk.pose(clock,amount)
	page.visible = amount<1.021
	bay.pose(clock,.12)
	foliage.set_shader_parameter("weather",Vector2(clock,.29))
	court.pose(clock,amount)
	tokens.pose(clock,amount)
	for mat in [paper,wall]:
		mat.set_shader_parameter("exposed",amount)
		mat.set_shader_parameter("pressure",pressure)
	bars.position = Vector3(0,.556-2.5*smoothstep(.208,.504,amount),0)
	bars.visible = amount<.504
	for i in apartments.get_child_count():
		var tower := apartments.get_child(i)
		tower.position.y = -11.-i*3.3-3.2*court.storeys(amount,i)
		tower.pose(clock,.17)
		tower.get_node("Balconies").pose(clock,.17)
	var contact_age := amount
	if phase!=2 and not replaying:
		contact_age = lerpf(MATCH,amount,smoothstep(.068,.145,absf(amount-MATCH)))
	rod.position = Vector3(0,1.365+(MATCH-contact_age)*(.805 if contact_age>MATCH else 1.55),.664)
	pole.scale.x = maxf(.008,smoothstep(.203,.414,amount))
	rod.visible = amount>.211
	var pivot := Vector3(2.251,0,-.347)
	sill.rotation.y = 1.47*smoothstep(.747,.987,amount)
	sill.position = Vector3(0,1.346+.26*(contact_age-MATCH),.662)+pivot-sill.basis*pivot
	sill.visible = amount<.988
	catch_light.position = Vector3(1.145,1.39,.739)
	var gleam := 1.-smoothstep(.25,1.47,clock-arrival) if phase==2 else float(phase==1 or locked)
	if replaying:
		gleam = smoothstep(.07,.33,clock/2.6)*(1.-smoothstep(.52,.66,clock/2.6))
	tracing.set_shader_parameter("brightness",gleam)
	tracing.set_shader_parameter("clock",clock)
	tracing.set_shader_parameter("reach",.21+.79*trip)
	catch_light.visible = locked and phase!=2
	catch_light.scale = Vector3.ONE*(.022+.006*sin(clock*6))
	_swim()


func _swim() -> void:
	for i in 3:
		var fish := ocean_fish[i]
		var s := clampf(trip*1.35+(0.34-.135*i) if i!=2 else trip,0.,1.)
		var v := 0. if phase!=2 else smoothstep(.8+i*.4,2.3+i*.4,clock-arrival)
		var hop := .034*sin(clock*3.2+i)+(.159+lift)*sin(PI*s)
		var path := Vector3(.315+1.118*s,1.483+hop+.063*(2-i),.843+.026*cos(clock*2.49+i))
		fish.position = path.lerp(Vector3(.992+.086*i,1.54,-2.16),v)+Y*.433*sin(PI*v)
		if tide_state and not replaying:
			var shift: Vector2 = tide_state.swim(i)
			fish.position += Vector3(shift.x,-shift.y,0)*(.00169*(1.-v))
		fish.rotation.y = .73*sin(PI*v)
		fish.rotation.z = (.24+lift)*cos(s*PI)+v*.52
		fish.visible = phase>0 and v<.99
		fish.material_override.set_shader_parameter("clock",clock)
		var visitor := ghosts[i]
		var u := clampf((clock-started[i])/1.61,0.,1.)
		visitor.visible = u>0. and u<1.
		if visitor.visible:
			var bounce := sin(PI*u)
			visitor.position = _board_point(SCHOOL[i])+Vector3(.132+.324*bounce,.22*bounce,.57*bounce)
			visitor.rotation.z = .72*cos(PI*u)
			visitor.rotation.y = -PI*smoothstep(.37,.68,u)
			visitor.scale = Vector3.ONE*(.002 if i==2 else .0029)*sqrt(bounce)
			visitor.material_override.set_shader_parameter("clock",clock)


func reprise(u: float) -> Vector2:
	if not replaying:
		replaying = true
		var saved: Dictionary = memory.get("summer",{})
		marks.strokes = saved.get("drawings",[])
		marks.centimetres = saved.get("height",-1)
		lift = saved.get("lift",.0)
		pressure.x = saved.get("grip",.5)
		discovered = saved.get("fish",0)
		tokens.seen = saved.get("keepsakes",0)
		chosen_year = saved.get("year",TODAY)
		furthest = saved.get("open",MATCH)
		for i in 3:
			if discovered & (1<<i):
				started[i] = .7+.14*i
		# The patched fish answers even if the player did not wake her earlier.
		started[2] = .96
		_repaint()
	clock = u*2.6
	phase = int(u<.61)
	trip = 1.-smoothstep(.09,.55,u)
	amount = lerpf(1.06,MATCH,smoothstep(.03,.39,u))
	amount = lerpf(amount,maxf(.74,furthest),smoothstep(.57,.78,u))
	amount = lerpf(amount,chosen_year,smoothstep(.79,1.,u))
	_pose()
	var point := ocean_fish[2].position
	var drawing := _board_point(SCHOOL[2])
	if not marks.strokes.is_empty():
		var points: PackedVector2Array = marks.strokes[-1].points
		drawing = _board_point(points[roundi((points.size()-1)*smoothstep(.6,.86,u))])
	elif marks.centimetres>=0:
		drawing = _board_point(Vector2(1060,834-(marks.centimetres-94)*98./6.))
	point = point.lerp(drawing,smoothstep(.4,.73,u))
	point = point.lerp(BOARD+Vector3((pressure.x-.5)*2.24,1.12-amount*2.24,.14),smoothstep(.8,1.,u))
	return at(room.position+point)
