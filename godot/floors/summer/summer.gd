extends "res://shared/interior.gd"
## A living window, a strip of paper and the same date on both sides.
const BOARD := Vector3(-1.255,1.39,.027)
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
var anchor_y := 0.
var locked := false
var phase := 0
var arrival := -1.
var trip := 0.
var origin := Vector2.ZERO


func rewind() -> void:
	pressure = Vector2(.5,0)
	amount = .202
	grab = -1.
	anchor_y = 0.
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
	lens.fov = 39.
	for part in [[-1.79,1.6,3.58,3.4],[1.19,.278,2.38,.556],[1.19,2.99,2.38,.87],[2.98,1.56,1.2,3.4]]:
		block(room,Vector3(part[0],part[1],-.116),Vector3(part[2],part[3],.232),ECRU,"plaster")
	await next_frame()
	window(1.19,2.38,.556,2.,1.)
	await next_frame()
	desk.build(self)
	for y in [.191,2.59]:
		block(room,Vector3(-1.26,y,.055),Vector3(2.44,.076,.115),TEAL)
	for x in [-2.424,-.079]:
		block(room,Vector3(x,1.39,.044),Vector3(.078,2.36,.132),OAK)
	await next_frame()
	var mural := SubViewport.new()
	mural.size = Vector2i(1200,1200)
	mural.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(mural)
	mural.add_child(preload("res://floors/summer/crayon.gd").new())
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
	var bead := StandardMaterial3D.new()
	bead.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bead.albedo_color = Color("ffeca0")
	catch_light = oval(room,Vector3(1.155,1.35,.36),Vector3.ONE*.035,bead)
	for i in 3:
		ocean_fish.append(swimmer(i,.28 if i!=2 else .213))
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


func _guide() -> void:
	if phase==0:
		var start := at(room.position+BOARD+Vector3(.413,1.13-amount*2.24,.256))
		if amount>.55 and not locked:
			hint("把时间往回推一点，让竹竿和窗台齐平",start,Vector2(0,(.55-amount)*763.))
		elif locked:
			hint("松开手，留住这一年")
		else:
			hint("向下揭开墙纸，让旧竹竿对齐窗台",start,Vector2(0,(.55-amount)*763.))
	elif phase==1:
		hint("沿竹竿把小红鱼送到橘树旁",at(ocean_fish[2].global_position),Vector2(396,0))


func press(p: Vector2) -> void:
	if phase==0 and p.x<866.:
		grab = amount
		anchor_y = p.y
		pressure.x = clampf((p.x-44.)/685.,0.,1.)
		sound.take()
	elif phase==1 and p.distance_to(at(ocean_fish[2].global_position))<134.:
		origin = p
		grab = 1.
		sound.take()


func drag(p: Vector2) -> void:
	if grab<0.:
		return
	if phase==0:
		amount = clampf(grab+(p.y-anchor_y)/763.,.168,.995)
		var matched := absf(amount-.55)<.086
		if matched and not locked:
			sound.ripple(1.43)
		locked = matched
		pressure.y = clampf((p.y-anchor_y)*.00022,-.04,.043)
		if locked:
			amount = .55
		_guide()
	elif phase==1:
		trip = clampf((p.x-origin.x)/417.,0.,1.)
	tick(0.)


func release(p: Vector2) -> void:
	if grab<0.:
		return
	drag(p)
	grab = -1.
	if phase==0 and locked:
		amount = .55
		phase = 1
		sound.cue(&"aligned")
		tick(0.)
		_guide()
	elif phase==1 and trip>.76:
		phase = 2
		arrival = clock
		sound.ripple(.93)
		hint("窗外的海，原来这么近。")


func cancel() -> void:
	if grab>=0. and phase==0:
		amount = grab
		locked = false
	grab = -1.
	if phase==1: trip=0.
	pressure.y=0.
	tick(0.)
	_guide()


func tick(dt: float) -> void:
	if phase==0 and grab<0.:
		_guide()
	if grab < 0.:
		pressure.y = move_toward(pressure.y,0.,dt*.19)
	desk.pose(clock,amount)
	page.visible = amount<1.021
	bay.pose(clock,.12)
	foliage.set_shader_parameter("weather",Vector2(clock,.29))
	if phase==2:
		trip = move_toward(trip,1.,dt)
		amount = lerpf(.55,1.06,smoothstep(.77,3.,clock-arrival))
		if clock-arrival>3.7 and not completed:
			finish()
	elif grab<0.:
		trip = move_toward(trip,0.,dt*1.72)
	sound.cue(&"paper",amount)
	for mat in [paper,wall]:
		mat.set_shader_parameter("exposed",amount)
		mat.set_shader_parameter("pressure",pressure)
	bars.position = Vector3(0,.556,0)
	bars.scale.y = maxf(.004,1.-smoothstep(.17,.53,amount))
	bars.visible = amount<.53
	for i in apartments.get_child_count():
		var tower := apartments.get_child(i)
		tower.position.y = -11.-i*3.3-11.7*smoothstep(.20+i*.04,.63+i*.045,amount)
		tower.pose(clock,.17)
		tower.get_node("Balconies").pose(clock,.17)
	rod.position = Vector3(0,1.365+(.55-amount)*1.55,.664)
	pole.scale.x = maxf(.03,smoothstep(.12,.41,amount))
	rod.visible = amount>.186 and amount<.967
	sill.position = Vector3(0,1.346+.26*(amount-.55),.662)
	sill.position.y -= .64*smoothstep(.71,.987,amount)
	sill.visible = amount<.975
	catch_light.position = Vector3(1.145,1.39,.739)
	var gleam := 1.-smoothstep(.25,1.47,clock-arrival) if phase==2 else float(phase==1 or locked)
	tracing.set_shader_parameter("brightness",gleam)
	tracing.set_shader_parameter("clock",clock)
	tracing.set_shader_parameter("reach",.21+.79*trip)
	catch_light.visible = locked and phase!=2
	catch_light.scale = Vector3.ONE*(.022+.006*sin(clock*6))
	for i in 3:
		var fish := ocean_fish[i]
		var s := clampf(trip*1.35+(0.34-.135*i) if i!=2 else trip,0.,1.)
		var v := 0. if phase!=2 else smoothstep(.8+i*.4,2.3+i*.4,clock-arrival)
		var hop := .034*sin(clock*3.2+i)+.159*sin(PI*s)
		var path := Vector3(.315+1.118*s,1.483+hop+.063*(2-i),.843+.026*cos(clock*2.49+i))
		fish.position = path.lerp(Vector3(.992+.086*i,1.54,-2.16),v)+Y*.433*sin(PI*v)
		fish.rotation.y = .73*sin(PI*v)
		fish.rotation.z = .24*cos(s*PI)+v*.52
		fish.visible = phase>0 and v<.99
		fish.material_override.set_shader_parameter("clock",clock)
	if phase==1:
		_guide()
