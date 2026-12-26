extends "res://shared/interior.gd"
## A living window, a strip of paper and the same date on both sides.
const BOARD := Vector3(-1.255,1.39,.027)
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


func build() -> void:
	interior(11.,3.89)
	sun.light_energy = 1.14
	lens.fov = 39.
	for part in [[-1.4,1.6,2.84,3.4],[1.19,.278,2.38,.556],[1.19,2.99,2.38,.87],[2.62,1.56,.51,3.4]]:
		block(room,Vector3(part[0],part[1],-.116),Vector3(part[2],part[3],.232),ECRU,"plaster")
	window(1.19,2.38,.556,2.,1.)
	for y in [.191,2.59]:
		block(room,Vector3(-1.26,y,.055),Vector3(2.44,.076,.115),TEAL)
	for x in [-2.424,-.079]:
		block(room,Vector3(x,1.39,.044),Vector3(.078,2.36,.132),OAK)
	var mural := SubViewport.new()
	mural.size = Vector2i(1200,1200)
	mural.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(mural)
	mural.add_child(preload("res://floors/summer/crayon.gd").new())
	for mat in [wall,paper]:
		var panel := QuadMesh.new()
		panel.size = Vector2(2.24,2.24)
		panel.subdivide_depth = 178 if mat == paper else 1
		panel.subdivide_width = 75 if mat == paper else 1
		mat.shader = preload("res://floors/summer/wall.gdshader")
		mat.set_shader_parameter("crayon",mural.get_texture())
		mat.set_shader_parameter("lime",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
		mat.set_shader_parameter("face_sheet",mat==paper)
		var panel_piece := piece(room,panel,BOARD,mat)
		panel_piece.extra_cull_margin = .5
		if mat == paper:
			page = panel_piece
	room.add_child(rod)
	room.add_child(sill)
	room.add_child(bars)
	for y in [.32,2.47]:
		block(room,Vector3(-1.26,y,.07),Vector3(2.37,.024,.037),BRASS,"metal")
	block(room,Vector3(2.258,1.38,.31),Vector3(.07,1.67,.09),TEAL)
	block(room,Vector3(2.258,1.38,.37),Vector3(.039,1.66,.025),BRASS,"metal")
	for y in [.615,2.165]:
		block(room,Vector3(2.258,y,.159),Vector3(.086,.116,.29),TEAL)
		oval(room,Vector3(2.258,y,.389),Vector3(.023,.023,.011),style("metal",BRASS))
	room.add_child(apartments)
	var bamboo := Craft.new()
	bamboo.rod(Vector3(-.16,0,0),Vector3(1.15,0,0),.026,Color("da9b49"),24,.019,true)
	for i in 7:
		bamboo.disk(Vector3(-.116+.196*i,0,0),X,.029,.011,Color("ab6531"),24)
	bamboo.rod(Vector3(-.068,0,-.48),Vector3(-.068,0,.033),.032,IRON,20,-1,true)
	bamboo.ring(Vector3(-.067,0,0),X,.036,.011,BRASS)
	piece(rod,bamboo.bake(),Vector3.ZERO,style("wood",Color.WHITE))
	block(sill,Vector3(1.79,0,0),Vector3(1.293,.076,.302),TEAL)
	block(sill,Vector3(2.26,-.17,0),Vector3(.118,.434,.14),TEAL)
	block(sill,Vector3(1.834,-.19,.015),Vector3(.867,.058,.07),TEAL).rotation.z = -.368
	for x in [1.43,2.26]:
		oval(sill,Vector3(x,0,.15),Vector3(.017,.017,.007),style("metal",BRASS))
	plant(sill,Vector3(1.563,.038,0),.138,Flora.Species.CITRUS,Flora.Form.INDIGO)
	plant(room,Vector3(.49,.557,.163),.151,Flora.Species.LILY,Flora.Form.CLAY)
	var iron := Craft.new()
	for i in 11:
		var x := .10+.216*i
		iron.rod(Vector3(x,0,-.114),Vector3(x,1.98,-.114),.015,IRON,12,-1,true)
	for y in [.16,1.17,1.76]:
		iron.rod(Vector3(.05,y,-.114),Vector3(2.33,y,-.114),.022,TEAL,12,-1,true)
	piece(bars,iron.bake(),Vector3.ZERO,style("metal",Color.WHITE))
	_neighbours()
	var bead := StandardMaterial3D.new()
	bead.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bead.albedo_color = Color("ffeca0")
	catch_light = oval(room,Vector3(1.155,1.35,.36),Vector3.ONE*.035,bead)
	for i in 3:
		ocean_fish.append(swimmer(i,.28 if i!=2 else .213))
	_guide()


func _neighbours() -> void:
	for index in 2:
		var building := preload("res://world/architecture/houses.gd").new()
		apartments.add_child(building)
		building.setup(-1,7+2*index,9+2*index)
		building.rotation.y = -1.57
		building.position = Vector3(-30.8,-11.,-3.42-index*.87)
		var garden := preload("res://world/details/balconies.gd").new()
		garden.name = "Balconies"
		building.add_child(garden)
		garden.setup(building)
		var plumbing := preload("res://world/plumbing.gd").new()
		building.add_child(plumbing)
		plumbing.setup(building)


func _guide() -> void:
	if phase==0:
		var start := at(room.position+BOARD+Vector3(.42,1.18-amount*2.24,.19))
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
		if locked:
			amount = .55
		_guide()
	elif phase==1:
		trip = clampf((p.x-origin.x)/417.,0.,1.)


func release(p: Vector2) -> void:
	if grab<0.:
		return
	drag(p)
	grab = -1.
	if phase==0 and locked:
		amount = .55
		phase = 1
		sound.flap(.53)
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
	_guide()


func tick(dt: float) -> void:
	if phase==0 and grab<0.:
		_guide()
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
	for mat in [paper,wall]:
		mat.set_shader_parameter("exposed",amount)
	bars.position = Vector3(0,.556,0)
	bars.scale.y = maxf(.004,1.-smoothstep(.17,.53,amount))
	bars.visible = amount<.53
	for i in apartments.get_child_count():
		var tower := apartments.get_child(i)
		tower.position.y = -11.-i*3.3-11.7*smoothstep(.20+i*.04,.63+i*.045,amount)
		tower.pose(clock,.17)
		tower.get_node("Balconies").pose(clock,.17)
	rod.position = Vector3(0,1.375+(.55-amount)*1.55,.478)
	rod.scale.x = maxf(.03,smoothstep(.12,.41,amount))
	rod.visible = amount>.186 and amount<.967
	sill.position = Vector3(0,1.346+.26*(amount-.55),.40)
	sill.position.x = 1.83*smoothstep(.71,.98,amount)
	sill.visible = amount<.975
	catch_light.visible = locked and phase!=2
	catch_light.scale = Vector3.ONE*(.036+.01*sin(clock*6))
	for i in 3:
		var fish := ocean_fish[i]
		var s := clampf(trip*1.35+(0.34-.135*i) if i!=2 else trip,0.,1.)
		var v := 0. if phase!=2 else smoothstep(.8+i*.4,2.3+i*.4,clock-arrival)
		fish.position = Vector3(.287+1.41*s+v*.74,1.52+.269*sin(PI*s)+.06*i+.036*sin(clock*3.+i)+v*.68,.768-v*.39)
		fish.rotation.z = .24*cos(s*PI)+v*.52
		fish.visible = phase>0 and v<.99
		fish.material_override.set_shader_parameter("clock",clock)
	if phase==1:
		_guide()
