extends RefCounted
## Islands and their buildings are static. The foliage shares one instanced draw.

const Forms := preload("res://world/horizon/forms.gd")
const SURFACES := preload("res://world/horizon/land.gdshader")
const ROCK := preload("res://materials/rock_face_03_diff_1k.jpg")
const BASALT := preload("res://materials/rock_face_03_nor_gl_1k.jpg")
const LIME := preload("res://materials/white_plaster_rough_01_diff_1k.jpg")
const WOOD := preload("res://materials/wood_table_001_diff_1k.jpg")

# Material indices encoded on the mesh, shared with land.gdshader.
const TERRAIN := 0.0
const SHINGLE := 1.0
const PLASTER := 2.0
const ROOF := 3.0
const TIMBER := 4.0
const GLASS := 5.0
const IRON := 6.0
const LAMP := 7.0
const BRICK := 8.0

const NAVY := Color("243b49")
const PINE := Color("22605e")
const IVORY := Color("fff2d6")
const CARBON := Color("303f4b")
const RUST := Color("c34c34")

var _shade := Image.create(512, 512, false, Image.FORMAT_L8)
var mesh := Forms.new()
var _random := RandomNumberGenerator.new()
var _canopies: Array[Transform3D] = []
var _colours: Array[Color] = []
var _stone := FastNoiseLite.new()
var _branches := Forms.new()
var _fronts := PackedVector4Array()
var _gables := PackedVector2Array()


func build(parent: Node3D, field: Texture2D) -> ShaderMaterial:
	_random.seed = 3029
	_stone.seed = 4622
	_stone.frequency = 0.123
	_stone.fractal_octaves = 4
	_stone.fractal_gain = 0.51
	_branches.zone = TIMBER
	var mat := ShaderMaterial.new()
	mat.shader = SURFACES
	mat.set_shader_parameter("bedrock", ROCK)
	mat.set_shader_parameter("fissures", BASALT)
	mat.set_shader_parameter("stucco", LIME)
	mat.set_shader_parameter("wood", WOOD)
	mat.set_shader_parameter("weather", field)
	# Coarse and fine leaf clusters use a periodic ridge field with full mip levels.
	var leaves := FastNoiseLite.new()
	leaves.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	leaves.frequency = 0.067
	leaves.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	leaves.fractal_octaves = 4
	var tile := leaves.get_seamless_image(256, 256, false, false, 0.15)
	tile.generate_mipmaps()
	mat.set_shader_parameter("leaves", ImageTexture.create_from_image(tile))

	_island(Vector3(-61, -1, -539), Vector3(72, 13.1, 48), 0.37)
	_island(Vector3(48, -1, -493), Vector3(39, 9.2, 42), 0.48)
	_island(Vector3(-37, -1, -364), Vector3(26, 7.1, 32), 0.88)
	_island(Vector3(36, -1, -307), Vector3(28, 10.3, 37), 0.96)
	_island(Vector3(-47, -1, -188), Vector3(20.5, 4.6, 17.4), 0.86)
	_island(Vector3(35, -1, -235), Vector3(15, 5.0, 21.4), 0.84)
	_island(Vector3(19.7, -1, -235), Vector3(13.2, 5.9, 16.8), 0.99)
	_village()
	mat.set_shader_parameter("fronts",_fronts)
	mat.set_shader_parameter("gables",_gables)
	_pier()
	_shade.generate_mipmaps()
	mat.set_shader_parameter("contact", ImageTexture.create_from_image(_shade))
	var ground := mesh.body(mat)
	ground.name = "StratifiedHeadlands"
	parent.add_child(ground)
	var branches := _branches.body(mat)
	branches.name = "SaltPines"
	parent.add_child(branches)
	return _grove(parent, mat)


func _island(center: Vector3, size: Vector3, cover: float) -> void:
	const RADIAL := 94
	const RINGS := 18
	var points := PackedVector3Array()
	var phase := _random.randf_range(0.0, TAU)
	var distance_out := -center.z
	var on_horizon := distance_out > 420.0
	var density := 0.004 if on_horizon else 0.123
	for j in RINGS:
		var radial := 1.0 - float(j) / RINGS
		for i in RADIAL:
			var a := TAU * i / float(RADIAL)
			var arm := 1.0 + 0.117 * sin(3.0*a + phase) + 0.062 * cos(7.0*a - phase)
			arm += 0.033 * sin(13.0*a + 0.5*phase)
			var radius := arm * radial
			var x := cos(a) * radius
			var z := sin(a) * radius
			var p := center + Vector3(x * size.x, 0.0, z * size.z)
			var relief := _stone.get_noise_2d(p.x, p.z) * (0.29 if on_horizon else 0.68)
			var spine := 0.68 + 0.199 * sin(4.7*x+phase) + 0.126 * cos(6.2*z-1.1*phase)
			var summit := 0.22 * exp(-6.2 * ((x + 0.28) * (x + 0.28) + z*z))
			var y := (spine + summit) * pow(1.0-radial, 0.73)
			y += (0.276 * relief + (0.034 if on_horizon else 0.089) * sin(9.83*x + phase)) * smoothstep(0.0, 0.19, 1.0-radial)
			p.y += y * size.y
			if j == 0:
				p.y = -2.53
			if j == 1:
				p.y = -0.94 + 0.56 * relief
			# Maintain a level foundation behind the quay and keep the seaward facade clear.
			var waterfront := absf(center.x-19.7) < 0.1 and p.x < 27.0
			if waterfront and p.z > -224.8:
				p.y = minf(p.y, -0.46 - 0.22 * (p.z+224.8))
			points.append(p)
			if j == 1 and z > -0.25 and not on_horizon:
				_outcrop(p, 0.65 + 0.99 * absf(relief))
			if p.y < 0.34 or (waterfront and p.z > -225.45):
				continue
			var thicket := smoothstep(-0.45, 0.3, _stone.get_noise_2d(p.x*0.67+49.3, p.z*0.63))
			if _random.randf() < density * cover * (0.42 + 1.62 * thicket):
				_tree(p, _random.randf_range(1.3, 3.4) * (0.5 + 0.53 * thicket) * (0.24 if on_horizon else 1.0))
	mesh.zone = TERRAIN
	mesh.stone(points, RADIAL, RINGS, Color("88897c"))


func _outcrop(location: Vector3, size: float) -> void:
	var turn := _random.randf_range(0.0, TAU)
	var poly := PackedVector3Array()
	for j in 4:
		for i in 9:
			var a := turn + TAU * float(i) / 9.0 + j*0.071
			var r: float = [1.39, 1.03, 0.76, 0.24][j] * size * _random.randf_range(0.88, 1.11)
			var p := location + Vector3(cos(a)*r, 0.0, sin(a)*r*0.74)
			p.y += size * (0.28*j-0.36) + _random.randf_range(-0.09, 0.09) - 0.18*(p.z-location.z)
			if j == 0:
				p.y = -2.55
			poly.append(p)
	mesh.zone = SHINGLE
	mesh.stone(poly, 9, 4, Color("9a8677").darkened(_random.randf_range(0.,0.22)))


func _shadow(root: Vector3, radius: float) -> void:
	# Orthographic canopy footprint, including a shorter dense mark beneath the trunk.
	var center := Vector2(root.x + 116.0, -root.z - 150.0) * 2.0
	var reach := ceili(5.2 * radius) + 1
	for j in range(-reach,reach+1):
		for i in range(-reach,reach+1):
			var x := int(center.x)+i
			var y := int(center.y)+j
			if x < 0 or y < 0 or x >= 512 or y >= 512:
				continue
			var p := Vector2(i,j) / maxf(0.6,2.0*radius)
			var d := p + Vector2(0.56,0.32)
			var density := 0.78*exp(-d.length_squared()) + 0.43*exp(-6.4*p.length_squared())
			var value := maxf(_shade.get_pixel(x,y).r,clampf(density,0.0,1.0))
			_shade.set_pixel(x,y,Color(value,value,value))


func _tree(root: Vector3, height: float) -> void:
	var species := _random.randf()
	var low := species < .31
	var tall := species > .91
	var h := height * (.45 if low else 1.12 if tall else 1.0)
	var spread := h * (_random.randf_range(.21,.31) if tall else _random.randf_range(.42,.69))
	var lean := h * _random.randf_range(-.35,.13)
	var fork := root + Vector3(lean*.37, h*.28, h*.031)
	var top := root + Vector3(lean,h*.66,h*.05)
	_branches.post(root-Vector3.UP*.39, fork,h*.062,h*.051,Color("594034"),7)
	_branches.post(fork, top,h*.051,h*.029,Color("4d392c"),7)
	_shadow(root, spread*1.41)
	var leaf := Color("133737").lerp(Color("82934c"),_random.randf_range(.04,.81))
	for i in range(5):
		var a := i*2.4 + root.x*.71
		var center := top
		var size := Vector3(spread*.84,h*.36,spread*.74)
		if i > 0:
			center += Vector3(cos(a)*spread*.69,-h*_random.randf_range(.051,.29),sin(a)*spread*.68)
			_branches.post(fork,center,h*.028,h*.012,Color("5c4134"),5)
			size *= Vector3(.79,_random.randf_range(.44,.93),.78)
		if tall:
			size.y *= 1.21 if i == 0 else .95
		if low:
			size *= Vector3(1.34,1.,1.31)
		var pose := Basis(Vector3.FORWARD,_random.randf_range(-.44,.47)) * Basis.from_scale(size)
		_canopies.append(Transform3D(pose, center))
		_colours.append(leaf.lightened(.067) if i == 0 else leaf.darkened(_random.randf_range(.012,.26)))


func _grove(parent: Node3D, stone: ShaderMaterial) -> ShaderMaterial:
	var crown := SphereMesh.new()
	crown.radius = 1.
	crown.height = 2.
	crown.rings = 9
	crown.radial_segments = 15
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.use_colors = true
	trees.mesh = crown
	trees.instance_count = _canopies.size()
	for i in _canopies.size():
		trees.set_instance_transform(i,_canopies[i])
		trees.set_instance_color(i,_colours[i])
	var leaves := stone.duplicate() as ShaderMaterial
	leaves.set_shader_parameter("canopy", true)
	var grove := MultiMeshInstance3D.new()
	grove.name = "WindsweptCanopies"
	grove.multimesh = trees
	grove.material_override = leaves
	grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(grove)
	return leaves


func _box(tag: float, point: Vector3, size: Vector3, tint: Color) -> void:
	mesh.zone = tag
	mesh.block(point, size, tint)


func _rod(tag: float, a: Vector3, b: Vector3, radius: float, colour: Color, sides := 9) -> void:
	mesh.zone = tag
	mesh.post(a, b, radius, radius, colour, sides)


func _village() -> void:
	# Masons laid the quay in two stages. Two landing heights meet at the steps.
	_box(BRICK,Vector3(16.4,-1.24,-219.5),Vector3(18.8,2.73,10.6),Color("75655b"))
	_box(SHINGLE,Vector3(17.0,-1.4,-223.9),Vector3(17.18,4.7,3.26),Color("696350"))
	for i in 22:
		var x := 6.98 + 0.85*i
		_outcrop(Vector3(x,-1.11,-214.2),_random.randf_range(0.56,1.13))
		_box(BRICK, Vector3(x+0.42,0.14,-214.2),Vector3(0.841,0.15,0.49),Color("ceb59a"))
	# Individual roof profiles, breezeways and the raised rear lane.
	_cottage(Vector3(9.1,0.115,-217.9),3.45,3.95,2.97,Color("e6c8a1"),Color("75554b"),true)
	_cottage(Vector3(13.54,0.115,-218.52),4.22,4.23,4.68,Color("fff0ce"),Color("ab5339"),false)
	_cottage(Vector3(17.76,0.115,-217.35),3.08,3.16,2.41,Color("cf8e65"),Color("48576a"),false)
	_cottage(Vector3(22.93,0.115,-218.74),4.38,4.04,3.79,Color("ffdbb0"),Color("ad5b42"),true)
	_cottage(Vector3(10.57,0.94,-223.6),3.66,3.41,4.29,Color("f5cfa2"),Color("9a5039"),true)
	_cottage(Vector3(18.04,0.94,-223.4),5.07,3.7,3.57,Color("efe0ca"),Color("6f5d51"),false)
	# Wooden landing, bollards and descending stone stairs, all supported to below low tide.
	for i in 8:
		_box(TIMBER,Vector3(10.88+i*0.38,0.14,-212.41),Vector3(0.368,0.16,4.07),Color("996744"))
	for x in [10.88,13.55]:
		for z in [-214.12,-212.3,-210.59]:
			_rod(TIMBER,Vector3(x,-2.41,z),Vector3(x,0.69,z),0.133,Color("574134"),12)
			_rod(IRON,Vector3(x,0.55,z),Vector3(x,0.64,z),0.151,NAVY,12)
	for j in 6:
		_box(BRICK,Vector3(18.94,-0.862-j*0.103,-214.16+j*0.33),Vector3(1.71,2.19-j*0.205,0.38),Color("aa9174"))
	# Leave a walking lane and keep the crowns ahead of the walls and eaves.
	for p in [Vector3(15.83,.125,-215.01),Vector3(20.20,.125,-215.34),Vector3(24.98,.125,-215.11)]:
		_box(BRICK,p+Vector3.UP*.106,Vector3(.85,.235,.79),Color("997860"))
		_box(BRICK,p+Vector3.UP*.239,Vector3(.91,.079,.86),Color("c59d76"))
		_box(SHINGLE,p+Vector3.UP*.276,Vector3(.742,.029,.702),Color("593824"))
		_tree(p+Vector3.UP*.285,_random.randf_range(1.04,1.65))


func _cottage(base: Vector3, width: float, depth: float, height: float, lime: Color, tile: Color, gable: bool) -> void:
	var wall := base + Vector3.UP * height * 0.5
	var f := base + Vector3.BACK * depth * 0.5
	_box(PLASTER,wall,Vector3(width,height,depth),lime)
	_box(BRICK,base+Vector3.UP*0.18,Vector3(width+0.06,0.38,depth+0.06),Color("827463"))
	# Each roof has a clay ridge, a solid fascia and a deep eave casting its own shadow.
	var side := Vector3.BACK if gable else Vector3.RIGHT
	var fall := Vector3.RIGHT if gable else Vector3.BACK
	var half_length := (depth if gable else width)*0.5
	var run := (width if gable else depth)*0.5
	var rise := run * (0.71 if gable else 0.49)
	var eave := base + Vector3.UP * height
	_fronts.append(Vector4(f.x,eave.y,f.z,width*.5))
	_gables.append(Vector2(rise if gable else 0.,height))
	for sign_value in [-1.0,1.0]:
		var along := side*(half_length+0.22)
		var ridge := eave + Vector3.UP * rise
		var verge := eave + fall*(run + 0.2)*float(sign_value) - Vector3.UP*0.08
		mesh.zone = ROOF
		mesh.quad(verge-along,verge+along,ridge+along,ridge-along,tile)
		_box(TIMBER,verge-Vector3.UP*0.059,side*(2.0*half_length+0.45)+fall*0.137+Vector3.UP*0.158,Color("633f34"))
		var end := eave + side*half_length*float(sign_value)
		mesh.zone = PLASTER
		mesh.tri(end-run*fall,end+run*fall,end+Vector3.UP*rise,lime)
		for direction in [-1.,1.]:
			var tip := ridge + along*float(sign_value)
			_rod(ROOF,tip,tip+fall*(run+0.2)*float(direction)-Vector3.UP*(rise+0.07),0.083,tile)
	_rod(ROOF,eave+Vector3.UP*rise-side*(half_length+0.24),eave+Vector3.UP*rise+side*(half_length+0.24),0.113,tile.lightened(0.15),12)
	if height > 3.1:
		var top := eave + Vector3(width*0.19,rise,depth*0.11)
		_box(PLASTER,top-Vector3.UP*.162,Vector3(0.32,1.394,0.4),lime.darkened(0.14))
		_box(ROOF,top+Vector3.UP*0.51,Vector3(0.46,0.12,0.54),tile)
	for side_sign in [-1., 1.]:
		_box(PLASTER,f + Vector3(float(side_sign)*(width*.5-.066), height*.5, .021),
			Vector3(.134,height,.092),lime.darkened(.17))
	var door := f+Vector3(-width*0.21,0.894,0.052)
	_box(TIMBER,door,Vector3(0.86,1.789,0.118),PINE)
	_box(TIMBER,door+Vector3.UP*0.904,Vector3(1.12,0.134,0.49),Color("754637"))
	_box(GLASS,door+Vector3(0,.42,.07),Vector3(.57,.46,.028),Color("24434b"))
	_box(TIMBER,door+Vector3(0,-.28,.07),Vector3(.63,.5,.028),PINE.lightened(.087))
	_box(BRICK,door+Vector3(0,-.81,.15),Vector3(1.046,.165,.29),Color("9d876d"))
	var latch := door+Vector3(.322,-.025,.066)
	_rod(IRON,latch,latch+Vector3.BACK*.055,.041,Color("c3925a"),12)
	var light := door+Vector3(.675,.732,.062)
	_box(IRON,light,Vector3(.157,.328,.14),NAVY)
	_box(LAMP,light+Vector3.BACK*.077,Vector3(.104,.221,.079),Color("ffbc62"))
	_box(TIMBER,light+Vector3.UP*.164,Vector3(.224,.053,.26),CARBON)
	if height > 3.4:
		for x in [-0.25,0.25]:
			_window(f+Vector3(x*width,height-1.04,0.0))
		var porch := f + Vector3(0,height-1.79,0.39)
		for x in [-.34,0.,.34]:
			var joint := porch+Vector3(x*width,-.02,.28)
			_rod(TIMBER,joint,joint+Vector3(0.,-.47,-.68),.062,Color("554032"),7)
		_box(TIMBER,porch,Vector3(width*0.88,0.13,0.85),Color("704433"))
		for i in range(7):
			var foot := porch + Vector3(width*(i/6.-0.5)*0.82,0.,0.36)
			_rod(IRON,foot,foot+Vector3.UP*0.71,0.037,NAVY)
		_box(TIMBER,porch+Vector3(0,0.71,0.36),Vector3(width*0.86,0.095,0.083),PINE)
		for sign_x in [-1.,1.]:
			var rail := porch + Vector3(sign_x*width*.41,.71,0)
			_box(TIMBER,rail,Vector3(.08,.095,.78),PINE)
	if gable:
		_window(f+Vector3.UP*(height+rise*0.24))
	_window(f+Vector3(width*0.222,1.26,0.0))


func _window(point: Vector3) -> void:
	var timber := PINE.lerp(Color("846344"),_random.randf_range(.0,.70))
	for side in [-1.,1.]:
		var position := point+Vector3(float(side)*.485,0,.074)
		_box(TIMBER,position,Vector3(.182,.944,.109),timber.darkened(.17))
		for j in 4:
			_box(TIMBER,position+Vector3(0,.191*j-.267,.053),Vector3(.185,.043,.039),timber)
	var shine := Color("ffcb78") if _random.randf() < 0.24 else Color("315464")
	_box(TIMBER,point+Vector3.BACK*0.049,Vector3(0.804,0.936,0.12),timber)
	_box(GLASS,point+Vector3.BACK*0.11,Vector3(0.638,0.786,0.043),shine)
	_box(TIMBER,point+Vector3.BACK*0.134,Vector3(0.063,0.799,0.046),IVORY)
	if point.y < 2. or point.x > 18.:
		_box(TIMBER,point+Vector3(0,.107,.134),Vector3(.652,.047,.042),IVORY)
	_box(PLASTER,point+Vector3(0,-0.46,0.096),Vector3(0.944,0.117,0.26),IVORY)


func _pier() -> void:
	var foot := Vector3(-7.35,-0.14,-176.)
	var granite := Color("81766e")
	_box(BRICK,foot+Vector3(-14.6,-0.915,0),Vector3(32.2,2.15,2.67),granite)
	for i in 29:
		var x := 1.04 - 1.09*i
		for j in 3:
			var joint := 0.38*(j%2)
			var hue := granite.lightened(_random.randf_range(0.0,0.26))
			_box(SHINGLE,foot+Vector3(x-joint,-0.819+0.409*j,1.316),Vector3(1.075,0.39,0.28),hue)
		_box(BRICK,foot+Vector3(x,0.291,1.293),Vector3(1.082,0.19,0.48),Color("d3b799"))
		if i%2 == 0:
			var post := foot+Vector3(x,0.31,1.36)
			_rod(IRON,post,post+Vector3.UP*0.73,0.062,Color("485a58"))
			_rod(IRON,post,post+Vector3.UP*0.15,0.107,CARBON)
			if i == 0:
				for j in [-1.,1.]:
					var gate := foot + Vector3(0.54*j,0.31,1.36)
					_rod(IRON,gate,gate+Vector3.UP*.73,.062,CARBON)
					for y in [0.35,0.69]:
						var next := post+Vector3(-2.18 if j<0 else 0.,0.,0.)
						_rod(IRON,gate+Vector3.UP*float(y),next+Vector3.UP*float(y),.043,NAVY)
			elif i < 28:
				for y in [0.35,0.69]:
					_rod(IRON,post+Vector3.UP*float(y),post+Vector3(-2.18,y,0),0.043,Color("495d60"),8)
	for i in range(81):
		var radius := _random.randf_range(0.34,0.95)
		_outcrop(foot+Vector3(_random.randf_range(-29.,1.58),-0.84,_random.randf_range(1.39,2.57)),radius)
	for x in [-5.34,-12.95,-20.47]:
		var pole := foot + Vector3(x,0.127,0.48)
		_rod(IRON,pole,pole+Vector3.UP*2.74,0.068,CARBON,12)
		_rod(IRON,pole,pole+Vector3.UP*0.67,0.125,PINE,12)
		for k in range(7):
			var a := k*PI/7.0
			var b := (k+1)*PI/7.0
			_rod(IRON,pole+Vector3(0.246*(1.-cos(a)),2.74+0.246*sin(a),0),pole+Vector3(0.246*(1.-cos(b)),2.74+0.246*sin(b),0),0.042,CARBON,7)
		var lamp := pole+Vector3(0.492,2.74,0)
		_rod(IRON,lamp-Vector3.UP*.29,lamp-Vector3.UP*.24,.161,CARBON,12)
		for blade in 4:
			var edge := lamp + .146*Vector3(cos(blade*PI*.5),0.,sin(blade*PI*.5))
			_rod(IRON,edge,edge-Vector3.UP*.26,.014,CARBON,6)
		_rod(LAMP,lamp,lamp-Vector3.UP*0.27,0.145,Color("ffbb56"),12)
		mesh.zone = IRON
		mesh.post(lamp-Vector3.UP*0.037,lamp+Vector3.UP*0.106,0.267,0.065,CARBON,16)
	_beacon(foot)


func _beacon(foot: Vector3) -> void:
	# Ring profile with projecting courses, a corbelled gallery and copper cap.
	var rings := [
		[0.08,0.38,1.42,1.42,BRICK,Color("544f4d")],
		[0.38,0.54,1.42,1.23,BRICK,Color("c6b39b")],
		[0.54,0.98,1.22,1.17,BRICK,Color("999082")],
		[0.98,1.11,1.27,1.16,PLASTER,IVORY],
		[1.11,2.94,1.14,0.954,PLASTER,IVORY],
		[2.94,4.09,0.954,0.837,PLASTER,RUST],
		[4.09,5.63,0.837,0.687,PLASTER,IVORY],
		[5.63,5.83,0.733,1.031,BRICK,Color("b59e83")],
		[5.83,5.97,1.081,1.081,IRON,CARBON],
		[5.97,6.27,0.667,0.601,IRON,PINE],
		[6.27,7.05,0.589,0.589,LAMP,Color("ffbd60")],
		[7.05,7.18,0.827,0.827,IRON,CARBON],
		[7.18,7.43,0.821,0.676,ROOF,RUST],
		[7.43,7.63,0.676,0.451,ROOF,RUST],
		[7.63,7.72,0.451,0.111,ROOF,RUST],
		[7.72,8.08,0.085,0.048,IRON,NAVY],
	]
	for row in rings:
		mesh.zone = row[4]
		mesh.post(foot+Vector3.UP*row[0],foot+Vector3.UP*row[1],row[2],row[3],row[5], 72)
	for j in 12:
		var p := Vector3(cos(j*TAU/12.),0,sin(j*TAU/12.))
		_rod(IRON,foot+p*0.59+Vector3.UP*6.22,foot+p*0.59+Vector3.UP*7.1,0.037,CARBON,8)
		_rod(IRON,foot+p*1.01+Vector3.UP*5.92,foot+p*1.01+Vector3.UP*6.61,0.032,NAVY,8)
		_rod(IRON,foot+p*0.68+Vector3.UP*5.36,foot+p*0.94+Vector3.UP*5.84,0.07,Color("735144"),8)
	for x in [-.066,.066]:
		_box(TIMBER,foot+Vector3(x,2.12,1.202),Vector3(.021,.36,.054),PINE)
	for y in [6.23,6.58]:
		for j in 32:
			var p := Vector3(cos(j*TAU/32.),y,sin(j*TAU/32.))
			var q := Vector3(cos((j+1)*TAU/32.),y,sin((j+1)*TAU/32.))
			_rod(IRON,foot+p,foot+q,0.041,NAVY,7)
	_box(TIMBER,foot+Vector3(0.,1.78,1.066),Vector3(0.587,1.44,0.218),PINE)
	_box(BRICK,foot+Vector3(0.,2.56,1.04),Vector3(0.801,0.133,0.416),Color("b27858"))
	_box(GLASS,foot+Vector3(0.,4.86,0.76),Vector3(0.26,0.535,0.143),NAVY)
	_box(PLASTER,foot+Vector3(0.,4.589,0.762),Vector3(0.438,0.086,0.236),IVORY)
	for j in 5:
		_box(BRICK,foot+Vector3(0,1.01-.153*j,1.126+.073*j),
			Vector3(.86, .175, .23),Color("beae93"))
	_box(GLASS,foot+Vector3(0,2.107,1.18),Vector3(.363,.381,.031),Color("fdb75e"))
	_box(TIMBER,foot+Vector3(0,1.492,1.18),Vector3(.421,.594,.031),Color("39655f"))
	_rod(IRON,foot+Vector3.UP*5.57,foot+Vector3.UP*5.65,.766,CARBON,36)
