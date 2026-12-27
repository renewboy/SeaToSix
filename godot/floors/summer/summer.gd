extends "res://shared/interior.gd"
## Paper and calendar move the street together until the fish holds the
## childhood half in place. Either pane then keeps its own date.
const BOARD := Vector3(-1.255,1.39,.027)
var tokens := preload("res://floors/summer/keepsakes.gd").new()
var desk := preload("res://floors/summer/writing.gd").new()
var pressure := Vector2(.5,0)
var pole := Node3D.new()
var tracing := ShaderMaterial.new()
var paper := ShaderMaterial.new()
var page: MeshInstance3D
var wall := ShaderMaterial.new()
var title := SubViewport.new()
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
var moored := false
var childhood := .202
var rail_y := 1.89
var last_rail := 1.89
var ink_drag := Vector2.ZERO
var ink_pull := .0
var awakened := -10.
var shore_side := -1
var crossing := .0
var mark_strength := .0
var recalled := 0
var keeps := 0
var rekindled := -10.
var trying := -10.
var first_summer := -1.
var source := Vector2(1042,401)
var chirped := false
var sampling := false
var blind := preload("res://floors/summer/shade.gd").new()
var grille := Node3D.new()
var years: Array[Label3D] = []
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
var rewarding := false
var lily: MeshInstance3D
var walk
var _linger := -1
var _noticed := false
const DETAILS := [&"model",&"phone",&"lily",&"shade",&"tree",&"shop",&"mat",&"bike"]
const COLOURS := [&"pencilred",&"pencilblue",&"pencilyellow",&"pencilgreen",&"pencilbrown",&"pencilcyan"]
var _open_item := -1
var _gust := -8.


func rewind() -> void:
	if walk:
		walk.leave()
		walk = null
	rewarding = false
	_linger = -1
	_open_item = -1
	_noticed = false
	_gust = -8.
	tokens.reset()
	moored = false
	childhood = TODAY
	rail_y = 1.89
	last_rail = rail_y
	ink_pull = 0.
	ink_drag = Vector2.ZERO
	awakened = -10.
	shore_side = -1
	crossing = .0
	mark_strength = .0
	recalled = 0
	keeps = 0
	rekindled = -10.
	source = Vector2(1042,401)
	trying = -10.
	first_summer = -1.
	chirped = false
	sampling = false
	blind.pull = 0.
	blind.last = -10.
	immediate_hint = false
	pencil.hide()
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
	mural.disable_3d = true
	mural.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(mural)
	# Cache the fixed pencil texture. Drawing a new line or following it
	# downstairs should only issue draw calls for the player's marks.
	var paper_base := SubViewport.new()
	paper_base.size = mural.size
	paper_base.disable_3d = true
	paper_base.render_target_update_mode = SubViewport.UPDATE_ONCE
	mural.add_child(paper_base)
	paper_base.add_child(art)
	var picture := Sprite2D.new()
	picture.centered = false
	picture.texture = paper_base.get_texture()
	mural.add_child(picture)
	mural.add_child(marks)
	title.size = Vector2i(896,132)
	title.render_target_update_mode = SubViewport.UPDATE_ONCE
	title.transparent_bg = true
	title.disable_3d = true
	add_child(title)
	var printed := Label.new()
	printed.size = title.size
	printed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	printed.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	printed.add_theme_font_override("font",preload("res://ui/display.ttf"))
	printed.add_theme_font_size_override("font_size",94)
	printed.text = "把墙往回翻二十年"
	title.add_child(printed)
	_build_pencil()
	for mat in [wall,paper]:
		var panel := QuadMesh.new()
		panel.size = Vector2(2.24,2.24)
		panel.subdivide_depth = 1
		panel.subdivide_width = 1
		mat.shader = preload("res://floors/summer/wall.gdshader")
		mat.set_shader_parameter("crayon",mural.get_texture())
		mat.set_shader_parameter("lettering",title.get_texture())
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
	room.add_child(grille)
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
	lily = plant(room,Vector3(.448,.5575,.166),.132,Flora.Species.LILY,Flora.Form.CLAY)
	# Two grilles run independently in guides at the jambs and centre post.
	for side in 2:
		var iron := Craft.new()
		var x0 := .034+1.16*side
		for i in 6:
			var x := x0+.055+.204*i
			iron.rod(Vector3(x,0,-1.17),Vector3(x,1.98,-1.17),.015,IRON,16,-1,true)
			for y in [.01,.16,1.17,1.76,1.979]:
				iron.rod(Vector3(x,y-.038,-1.17),Vector3(x,y+.038,-1.17),.021,TEAL,16)
		for y in [.01,.16,1.17,1.76,1.979]:
			iron.rod(Vector3(x0,y,-1.17),Vector3(x0+1.14,y,-1.17),.022,TEAL,16,-1,true)
			iron.rod(Vector3(.038+side*2.304,y,-1.175),Vector3(.038+side*2.304,y,-.07),.021,IRON,16,-1,true)
		piece(bars if side==0 else grille,iron.bake(),Vector3.ZERO,style("metal",Color.WHITE))
		var tag := Label3D.new()
		room.add_child(tag)
		tag.font = preload("res://ui/letter.ttf")
		tag.font_size = 86
		tag.pixel_size = .0013
		tag.position = Vector3(.622+1.035*side,2.467,.151)
		tag.outline_size = 0
		tag.modulate = Color("7c4124")
		years.append(tag)
		block(room,tag.position-Z*.018,Vector3(.412,.148,.03),Color("ffe0a0"),"wood",.012)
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
	room.add_child(blind)
	blind.build(self)
	await next_frame()
	tokens.build(self)
	await next_frame()
	await tokens.below.build(self,tokens.model.parts)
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
		building.rotation.y = -PI*.5
		building.position = Vector3(-34.96,-11.,-3.42)
		await next_frame()
		var garden := preload("res://world/details/balconies.gd").new()
		garden.name = "Balconies"
		building.add_child(garden)
		garden.setup(building)
		await next_frame()
		var plumbing := preload("res://world/plumbing.gd").new()
		building.add_child(plumbing)
		plumbing.setup(building)


const SCHOOL := [Vector2(716,512),Vector2(443,556),Vector2(246,683)]
const OPEN := .995
const TODAY := .202
const TARGET_Y := 1.365
const INK_RADIUS := 78.
const JOIN_GAP := .059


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


func paper_point() -> Vector2:
	return at(room.position+BOARD+Vector3(.413,1.13-amount*2.24,.145))


func ink_point(i: int) -> Vector2:
	return at(room.position+_board_point(SCHOOL[i]))


func pole_point() -> Vector2:
	return at(pole.to_global(Vector3(1.142,.019,0)))


func sill_point() -> Vector2:
	return at(sill.to_global(Vector3(1.144,.038,0)))


func school_point() -> Vector2:
	return at(ocean_fish[2].global_position)-Vector2(31,0)


func orange_point() -> Vector2:
	return at(sill.to_global(Vector3(1.575,.177,.06)))


func _awake() -> bool:
	return keeps>0 or marks.centimetres>0 or not marks.strokes.is_empty()


func _wake(at_pixel: Vector2) -> void:
	source = at_pixel
	rekindled = clock
	sound.point(ink_point(2))
	sound.ripple(1.19)


func _guide() -> void:
	immediate_hint = false
	if tokens.close>=0:
		tokens.guide()
		return
	if phase==2:
		return
	if gesture==&"shade":
		hint("好凉快，竹帘里还留着风" if amount>.79 else "卷帘后的海，藏在哪一年？")
	elif gesture==&"measure":
		hint("沿着铅笔印，比一比身高")
	elif gesture==&"draw" or selected>=0:
		hint("在旧墙上画一笔")
	elif gesture==&"picture":
		hint("这条鱼还记得你")
	elif gesture==&"ink":
		if not _awake():
			hint("试试铅笔印、彩笔，还有窗台的小街")
		else:
			hint("小红鱼在找晾衣竿" if ink_pull<.95 else "松手，让它守住这一年")
	elif phase==1:
		hint("小红鱼在等你带它过桥",school_point())
	elif not moored:
		if amount>.94:
			if not _awake():
				var which := floori(maxf(0.,clock-first_summer)/4.6)%5
				var p: Vector2 = [at(room.position+_board_point(Vector2(1042,401))),
					at(room.position+Vector3(-2.034,.707,.661)),tokens.centre(1),tokens.centre(0),at(blind.tip())][which]
				immediate_hint = true
				hint(["量量那年夏天的身高，小红鱼就醒了","也可以给那年夏天画上一笔",
					"红色座机里，会有谁的声音？","窗台的小街上，还能买到冰棍吗？","拉拉竹帘下面的红穗子"][which],p)
			elif clock-rekindled<2.4 and marks.centimetres>0 and not moored:
				immediate_hint = true
				hint("那年夏天，我有 "+str(marks.centimetres)+" 厘米高",ink_point(2))
			elif clock-trying<3.1 or clock-first_summer>12.:
				immediate_hint = true
				hint("把歪尾巴的小鱼牵到窗前的竹竿上",ink_point(2))
			else:
				hint("蜡笔画里的小红鱼醒了",ink_point(2))
		elif amount>.63:
			hint("哪一年，外婆的窗户还能看见海？",paper_point())
		else:
			if fposmod(clock,15.)>8.3:
				hint("轻点窗台的百合花，探头看看楼下",tokens.centre(tokens.BELOW))
			else:
				hint("试试墙纸的卷边，或是窗台上的日历",paper_point())
	elif gesture==&"rod":
		hint("接住了，松手吧" if locked else "竿头要有个落脚的地方")
	elif childhood<.78:
		hint("左边的窗里，晾衣竿藏在哪一年？",at(room.position+Vector3(.59,1.85,0)))
	elif amount>.31:
		hint("旧竹竿留住了夏天。另一扇窗呢？",at(desk.date.global_position))
	else:
		hint("让竹竿搭上今天的窗台",pole_point())


func _age_on_left() -> float:
	return childhood if moored else amount


func _dates_meet() -> bool:
	return moored and _age_on_left()>.77 and amount<.32


func _touching() -> bool:
	if not _dates_meet() or not rod.visible or not sill.visible:
		return false
	var end := pole.to_global(Vector3(1.142,.019,0))
	var lip := sill.to_global(Vector3(1.144,.038,0))
	return end.distance_to(lip)<JOIN_GAP


func _seam() -> void:
	var contact_now := _touching()
	if contact_now and not locked:
		sound.point(pole_point())
		sound.ripple(1.43)
	locked = contact_now


func preview_count() -> int:
	return 8


func prepare_view(frame: int) -> void:
	# The street is behind the sill and outside both normal camera frusta.
	if frame<5:
		tokens.below.show()
		tokens.close = tokens.BELOW
		tokens.zoom = [.3,.6,.84,1.,1.][frame]
		amount = OPEN if frame==4 else TODAY
		tokens.move_lens(0.)
	elif frame<7:
		tokens.below.hide()
		tokens.close = frame-5
		tokens.zoom = 1.
		tokens.move_lens(0.)
	else:
		rewind()
	_pose()


func start_reward() -> void:
	_begin_walk(false)


func start_childhood() -> void:
	_begin_walk(true)


func _begin_walk(child: bool) -> void:
	rewind()
	completed = false
	rewarding = true
	amount = OPEN
	childhood = OPEN
	first_summer = clock
	walk = preload("res://floors/summer/walk.gd").new()
	walk.enter(self,child)


func _nearby(p: Vector2) -> int:
	if not p.is_finite() or phase==2 or replaying:
		return -1
	if tokens.close>=0:
		if tokens.zoom<.96 or tokens.leaving or tokens.pressed:
			return -1
		if tokens.close==tokens.PHONE:
			return 1 if tokens.phone.hit(self,p) else -1
		for i in 3:
			var at_site: Vector2 = tokens.below.point(i) if tokens.close==tokens.BELOW else at(tokens.model.to_global(tokens.SITES[i]))
			if at_site.distance_to(p)<146.:
				return 5+i
		return -1
	if p.distance_to(at(blind.tip()))<55.:
		return 3
	for i in 3:
		if p.distance_to(tokens.centre(i))<([90.,55.,65.][i] as float):
			return i
	var crown := court.tree.to_global(Vector3(0,12.53,0))
	if p.distance_to(at(crown))<144. and amount<.64:
		return 4
	return -1


func observe(p: Vector2, linger: float) -> void:
	if rewarding:
		walk.survey(p,linger)
		return
	var which := _nearby(p) if grab<0. else -1
	if which!=_linger:
		_linger = which
		_noticed = false
	if which<0 or _noticed or linger<.77:
		return
	_noticed = true
	sound.point(p)
	match which:
		0:
			tokens.model.poke(2)
			sound.ripple(.91)
		1:
			tokens.phone.peep(clock)
			sound.world(&"receiver",tokens.phone.global_position)
		2,4:
			_gust = clock
			sound.flap(.31)
		3:
			blind.last = clock
			sound.world(&"bamboo",blind.tip())
		5,6,7:
			var slot := which-5
			if tokens.close==tokens.BELOW:
				if slot==0:
					tokens.below.raised = clock
				elif slot==1:
					tokens.below.rung = clock
				else:
					tokens.below.tapped = clock
			else:
				tokens.model.poke(slot)
			sound.ripple(1.12+.13*slot)
	trinket.emit(DETAILS[which],true)


func carrying_water() -> bool:
	if rewarding:
		return false
	return grab>=0. or tokens.pressed or (tokens.close>=0 and not tokens.leaving)


func press(p: Vector2) -> void:
	if rewarding:
		walk.press(p)
		return
	if phase>=2 or grab>=0.:
		return
	var open := tokens.close<0
	if tokens.press(p):
		_open_item = tokens.close if open else -1
		sampling = tokens.pressed
		wave_kind = &"handset" if tokens.close==1 else &"street"
		wave_edge = p
		_guide()
		return
	origin = p
	last = p
	was_aligned = phase==1
	var q := _coordinates(p)
	var revealed := q.y<_paper_edge(q.x) and Rect2(7,5,1186,1185).has_point(q)
	var cup := at(room.position+Vector3(-2.034,.707,.661))
	if phase==1 and p.distance_to(school_point())<98.:
		gesture = &"swim"
		selected = -1
		sound.take()
	elif not moored and p.distance_to(at(blind.tip()))<58.:
		gesture = &"shade"
		blind.old_pull = blind.pull
		selected = -1
		sound.take()
	elif moored and rod.visible and p.distance_to(pole_point())<97.:
		gesture = &"rod"
		last_rail = rail_y
		selected = -1
	elif (p-at(desk.date.global_position)).length()<70.:
		gesture = &"calendar"
	elif p.x>at(room.position+Vector3(.06,1.7,.0)).x and p.y>128. and p.y<611. and p.x<at(room.position+Vector3(2.37,1.7,0)).x:
		gesture = &"window"
		shore_side = int(p.x>at(room.position+Vector3(1.19,1.7,.0)).x)
	elif ((p-cup)/Vector2(65,97)).length()<=1.:
		gesture = &"draw"
		lifting_pencil = true
		selected = [5,0,3,2,1,0][clampi(floori((p.x-cup.x+59.)/20.),0,5)]
		marks.color = desk.PENCILS[selected]
		pencil_skin.set_shader_parameter("tint",marks.color)
	elif revealed and selected<0 and p.distance_to(ink_point(2))<61. and amount>.94 and not moored:
		gesture = &"ink"
		ink_drag = ink_point(2)
		ink_pull = 0.
		sound.take()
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
	grab = childhood if gesture==&"window" and shore_side==0 and moored else amount
	wave_kind = gesture
	wave_edge = p
	preview = -1.
	if gesture in [&"paper",&"calendar",&"window",&"rod"]:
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
	if rewarding:
		walk.drag(p)
		return
	if tokens.close>=0:
		tokens.drag(p)
		wave_edge = p
		return
	if grab<0.:
		return
	var delta := p-origin
	wave_edge = p
	if gesture==&"picture" and delta.length()>19.:
		gesture = &"paper"
		wave_kind = gesture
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
	elif gesture in [&"paper",&"calendar",&"window"]:
		var slide := delta.y/_span()
		if gesture==&"calendar":
			slide = (-delta.y-delta.x)/432.
		elif gesture==&"window":
			slide = delta.y/349.
		var year := clampf(grab+slide,TODAY,OPEN)
		if year>.94:
			year = OPEN
		if gesture==&"window" and shore_side==0 and moored:
			childhood = year
		else:
			amount = year
		pressure.y = clampf(slide*.097,-.031,.036)
		if gesture==&"paper":
			wave_edge = paper_point()
		elif gesture==&"calendar":
			wave_edge = at(desk.date.global_position)
	elif gesture==&"shade":
		var length := at(blind.global_position-Y*.904).y-at(blind.global_position).y
		blind.pull = clampf(blind.old_pull+delta.y/length,.0,1.)
	elif gesture==&"rod":
		var scale_y := at(room.position+Vector3(1.142,1.8,.664)).y-at(room.position+Vector3(1.142,.8,.664)).y
		rail_y = clampf(last_rail+delta.y/scale_y,.954,2.06)
	elif gesture==&"ink":
		if not _awake():
			wave_edge = ink_point(2)
			return
		ink_drag = ink_point(2)+delta
		var reach := ink_point(2).distance_to(pole_point())
		ink_pull = clampf(1.-ink_drag.distance_to(pole_point())/reach,0.,1.)
		wave_edge = ink_drag
	elif gesture==&"swim":
		var target := orange_point()
		trip = clampf((p.x-origin.x)/(target.x-origin.x+1.),0.,1.)
		lift = clampf(-delta.y/286.,-.122,.45)
	last = p
	tick(0.)
	if gesture in [&"paper",&"calendar",&"window",&"rod"]:
		_seam()
		if gesture==&"rod":
			wave_edge = pole_point()
		_guide()
	elif gesture==&"shade":
		wave_edge = at(blind.tip())
	elif gesture==&"swim":
		wave_edge = school_point()


func _stop_hand() -> void:
	if gesture in [&"measure",&"draw"]:
		lifting_pencil = false
		sound.cue(&"pencil",0.)
		pencil.hide()
	grab = -1.
	gesture = &""


func release(p: Vector2) -> void:
	if rewarding:
		walk.release(p)
		return
	if tokens.close>=0:
		tokens.release(p)
		if _open_item in [tokens.STREET,tokens.BELOW] and not tokens.leaving:
			trinket.emit(DETAILS[_open_item],false)
		_open_item = -1
		wave_result = int(not tokens.leaving)
		if sampling and tokens._visit>=0 and not tokens._moved and tokens.amount()>.68:
			keeps |= 1<<tokens._visit
			_wake(Vector2(315,1092) if tokens.close==1 else Vector2(905,916))
			_remember()
		sampling = false
		return
	if grab<0.:
		return
	drag(p)
	wave_result = 1
	if gesture==&"shade":
		blind.last = clock
		if absf(blind.pull-blind.old_pull)>.08:
			sound.cue(&"pin")
			trinket.emit(&"shade",false)
		if blind.pull>.71 and amount>.79:
			keeps |= 2
			_wake(Vector2(856,64))
	elif gesture==&"measure":
		trinket.emit(&"measure",false)
		_wake(Vector2(1111,834.-(marks.centimetres-94)*98./6.))
	elif gesture==&"draw":
		if not marks.current.is_empty():
			_wake(marks.current[-1])
			marks.strokes.append({"color":marks.color,"points":marks.current.duplicate()})
			if marks.current.size()>1: trinket.emit(COLOURS[selected],false)
			marks.current.clear()
			selected = -1
			_repaint()
		elif p.distance_to(origin)>15.:
			selected = -1
	elif gesture==&"ink":
		trying = clock
		if not _awake():
			wave_result = 0
			first_summer = clock
			_stop_hand()
			_guide()
			return
		started[2] = clock
		discovered |= 4
		if ink_drag.distance_to(pole_point())<=INK_RADIUS:
			moored = true
			childhood = amount
			chosen_year = amount
			rail_y = rod.position.y
			awakened = clock
			sound.point(pole_point())
			sound.cue(&"take_in")
			sound.ripple(1.13)
		else:
			wave_result = -1 if p.distance_to(origin)>19. else 1
			if wave_result>0: trinket.emit(&"fish",false)
			sound.ripple(1.26)
	elif gesture==&"picture":
		started[picked] = clock
		trinket.emit(&"fish",false)
		discovered |= 1<<picked
		sound.ripple(1.07+.18*picked)
	elif gesture in [&"calendar",&"paper",&"window",&"rod"]:
		if gesture==&"calendar" and p.distance_to(origin)<8.:
			trinket.emit(&"calendar",false)
			preview = TODAY if amount>.68 else OPEN
			locked = false
		if locked:
			rail_y = TARGET_Y
			phase = 1
			sound.cue(&"shift_cancel" if was_aligned else &"aligned")
		else:
			if was_aligned:
				sound.cue(&"unaligned")
			chosen_year = amount
		furthest = maxf(furthest,amount)
	elif gesture==&"swim":
		var bridge := _touching() and school_point().distance_to(orange_point())<91.
		if bridge and p.distance_to(orange_point())<116.:
			phase = 2
			arrival = clock
			crossing = amount
			mark_strength = tide_state.energy if tide_state else .5
			sound.ripple(.93)
			hint("窗外的海，原来这么近。")
		else:
			wave_result = -1
	_stop_hand()
	_remember()
	tick(0.)


func _remember() -> void:
	if rewarding or replaying:
		return
	memory["summer"] = {"drawings":marks.strokes.duplicate(true),"height":marks.centimetres,"keepsakes":tokens.seen,
		"fish":discovered,"lift":lift,"year":chosen_year,"open":furthest,"grip":pressure.x,"past":childhood,"energy":mark_strength,"visits":keeps}


func found(id: int) -> void:
	if not replaying and not rewarding and not unlocked.has(id):
		discovery.emit(id)


func cancel() -> void:
	_open_item = -1
	if rewarding:
		walk.cancel()
		return
	if tokens.close>=0:
		tokens.cancel()
		return
	if grab>=0.:
		if gesture in [&"paper",&"calendar",&"window",&"rod"]:
			if gesture==&"window" and shore_side==0 and moored:
				childhood = grab
			elif gesture==&"rod":
				rail_y = last_rail
			else:
				amount = grab
			locked = was_aligned
			phase = int(was_aligned)
			if was_aligned:
				sound.cue(&"shift_cancel")
		elif gesture==&"shade":
			blind.pull = blind.old_pull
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
	if rewarding:
		sound.cue(&"paper",1.)
		_pose()
		walk.pose(dt)
		return
	tokens.move_lens(dt)
	if grab<0.:
		pressure.y = move_toward(pressure.y,0.,dt*.19)
	if phase==2:
		trip = move_toward(trip,1.,dt)
		amount = lerpf(crossing,1.06,smoothstep(.77,3.,clock-arrival))
		childhood = maxf(childhood,amount)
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
	if amount>.94 and first_summer<0.:
		first_summer = clock
	if amount>.94 and _awake() and not moored and not chirped and tokens.close<0 and grab<0.:
		chirped = true
		started[2] = clock
	sound.cue(&"paper",.48*_age_on_left()+.52*amount)
	_pose()
	_guide()


func _pose() -> void:
	desk.pose(clock,amount)
	page.visible = amount<1.021
	bay.pose(clock,.12)
	var wind := sin(PI*clampf((clock-_gust)/1.96,0.,1.))
	var interest := 1. if _linger in [2,4] else .0
	foliage.set_shader_parameter("weather",Vector2(clock,.29+wind*3.46+.49*interest))
	lily.rotation.z = .024*interest*sin(clock*3.73)+.055*wind*sin((clock-_gust)*10.)
	court.tree.rotation.z = (.002*interest+.006*wind)*sin(clock*2.22)
	court.pose(clock,_age_on_left())
	tokens.pose(clock,amount)
	for mat in [paper,wall]:
		mat.set_shader_parameter("exposed",amount)
		mat.set_shader_parameter("pressure",pressure)
	wall.set_shader_parameter("chalk_from",source/1200.)
	wall.set_shader_parameter("awakening",clock-rekindled)
	wall.set_shader_parameter("sleeping",float(not _awake()))
	var past := _age_on_left()
	var spare := 1.-smoothstep(.0,.72,clock-awakened) if moored else 1.
	if replaying and keeps&2:
		blind.pull = smoothstep(1.22,1.77,clock)*(1.-smoothstep(1.78,2.45,clock))
		spare = 1.
	blind.pose(clock,past,spare)
	if _linger==3:
		blind.roll.rotation.x += .064*sin(6.*clock)
	sun.light_energy = 1.14-.48*blind.pull*spare*smoothstep(.47,.82,past)
	for i in 2:
		var local_time := past if i==0 else amount
		var gate := bars if i==0 else grille
		var open := smoothstep(.208,.504,local_time)
		if tokens.close==tokens.BELOW:
			open = maxf(open,smoothstep(.1,.34,tokens.zoom))
		gate.position = Vector3(0,.556-2.5*open,0)
		gate.visible = open<1.
		var tower := apartments.get_child(i)
		tower.position.y = -11.-3.2*court.storeys(local_time,i)
		tower.pose(clock,.17)
		tower.get_node("Balconies").pose(clock,.17)
		years[i].text = str(2026-roundi(20.*clampf((local_time-TODAY)/(OPEN-TODAY),0.,1.)))
	rod.position = Vector3(0,rail_y,.664)
	pole.scale.x = maxf(.008,smoothstep(.49,.737,past))
	rod.visible = past>.49
	var pivot := Vector3(2.251,0,-.347)
	sill.rotation.y = 1.47*smoothstep(.32,.71,amount)
	sill.position = Vector3(0,1.346,.662)+pivot-sill.basis*pivot
	sill.visible = amount<.72
	catch_light.position = Vector3(1.145,1.39,.739)
	var gleam := 1.-smoothstep(.25,1.47,clock-arrival) if phase==2 else float(phase==1 or locked)
	if replaying:
		gleam = smoothstep(.07,.33,clock/2.6)*(1.-smoothstep(.52,.66,clock/2.6))
	tracing.set_shader_parameter("brightness",gleam)
	tracing.set_shader_parameter("crest",tide_state.crest if tide_state else mark_strength)
	tracing.set_shader_parameter("returning",float(replaying))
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
		var energy: float = tide_state.energy if tide_state else .5
		var hop := .034*sin(clock*3.2+i)+(.112+.08*energy+lift)*sin(PI*s)*(1.-smoothstep(1.42,1.89,rail_y))
		var path := Vector3(.315+1.274*s,rail_y+.118+hop+.046*(2-i),.843+.026*cos(clock*2.49+i))
		if moored and not replaying and phase!=2:
			var span := smoothstep(0.,.79,clock-awakened-.08*float(2-i))
			path = Vector3(1.123,rail_y+.047,.744).lerp(path,span)
			path.y += .106*sin(PI*span)
		fish.position = path.lerp(Vector3(.992+.086*i,1.54,-2.16),v)+Y*.433*sin(PI*v)
		if tide_state and not replaying:
			var shift: Vector2 = tide_state.swim(i).limit_length(38.)
			fish.position += Vector3(shift.x,-shift.y,0)*(.00169*(1.-v))
		fish.rotation.y = .73*sin(PI*v)
		fish.rotation.z = (.24+lift)*cos(s*PI)+v*.52
		fish.visible = (phase>0 or (moored and rod.visible)) and v<.99 and not (replaying and phase==0)
		fish.material_override.set_shader_parameter("clock",clock)
		var visitor := ghosts[i]
		var u := clampf((clock-started[i])/1.61,0.,1.)
		visitor.visible = u>0. and u<1. and (not moored or replaying)
		if gesture==&"ink" and _awake():
			var t := ink_pull if i==2 else smoothstep(.06+.17*i,.91+.085*i,ink_pull)
			visitor.visible = true
			var goal := ink_point(i).lerp(ink_drag,t) if i!=2 else ink_drag
			var depth := lens.to_local(room.position+_board_point(SCHOOL[i])).z
			var near_depth := lens.to_local(pole.global_position).z
			visitor.position = lens.project_position(lens.pixel(goal),-lerpf(depth,near_depth,t))-room.position
			visitor.position += Vector3(.071,.092*sin(PI*t),.03)
			visitor.rotation = Vector3(0,0,.19*sin(clock*3.+i))
			visitor.scale = Vector3.ONE*(.002 if i==2 else .0029)
			visitor.material_override.set_shader_parameter("clock",clock)
		elif visitor.visible:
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
		keeps = saved.get("visits",0)
		chosen_year = saved.get("year",TODAY)
		furthest = saved.get("open",OPEN)
		moored = true
		childhood = saved.get("past",OPEN)
		mark_strength = saved.get("energy",.48)
		rail_y = TARGET_Y
		for i in 3:
			if discovered & (1<<i):
				started[i] = .7+.14*i
		# The patched fish answers even if the player did not wake her earlier.
		started[2] = .96
		_repaint()
	clock = u*2.6
	phase = int(u<.61)
	trip = 1.-smoothstep(.09,.55,u)
	amount = lerpf(1.06,TODAY,smoothstep(.03,.34,u))
	rail_y = TARGET_Y+.042*sin(PI*trip)*(.5+mark_strength)+.525*smoothstep(.43,.72,u)
	childhood = lerpf(OPEN,chosen_year,smoothstep(.79,1.,u))
	amount = lerpf(amount,maxf(.74,furthest),smoothstep(.57,.78,u))
	amount = lerpf(amount,chosen_year,smoothstep(.79,1.,u))
	_pose()
	if u>=.19 and recalled==0:
		recalled = 1
		sound.point(pole_point())
		sound.cue(&"return_paper")
	if u>=.57 and recalled==1:
		recalled = 2
		if keeps & 8:
			tokens.phone.poke()
		for spot in 3:
			if keeps & (1<<spot):
				tokens.model.poke(spot)
		sound.point(ink_point(2))
		sound.cue(&"return_draw")
	var point := ocean_fish[2].position
	if u>.17 and u<.49:
		point = point.lerp(Vector3(1.14,rail_y+.037,.75),sin(PI*(u-.17)/.32))
	if u>.45 and u<.94:
		var trace := smoothstep(.47,.86,u)
		var segments: int = 2 if marks.strokes.is_empty() else marks.strokes[-1].points.size()-1
		if marks.retrace<0. or roundi(segments*marks.retrace)!=roundi(segments*trace):
			marks.retrace = trace
			_repaint()
	var drawing := _board_point(SCHOOL[2])
	if not marks.strokes.is_empty():
		var points: PackedVector2Array = marks.strokes[-1].points
		drawing = _board_point(points[roundi((points.size()-1)*smoothstep(.6,.86,u))])
	elif marks.centimetres>=0:
		drawing = _board_point(Vector2(1060,834-(marks.centimetres-94)*98./6.))
	point = point.lerp(drawing,smoothstep(.4,.73,u))
	point = point.lerp(BOARD+Vector3((pressure.x-.5)*2.24,1.12-amount*2.24,.14),smoothstep(.8,1.,u))
	return at(room.position+point)
