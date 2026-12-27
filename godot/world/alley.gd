extends Node2D
## The shared camera texture drives both the background and light transmitted through cotton.
const Kit := preload("res://shared/stage.gd")
const Houses := preload("res://world/architecture/houses.gd")
const Garden := preload("res://world/details/balconies.gd")
const Coast := preload("res://world/horizon/coast.gd")
const ORIGIN := Vector3(0,8.6,0)
const FRAME := Vector3(14,25,0)
var view := SubViewport.new()
var lens := preload("res://shared/lens.gd").new()
var coast := Coast.new()
var details := Garden.new()
var houses := Houses.new()
var drainage := preload("res://world/plumbing.gd").new()
var linen := preload("res://world/near_line.gd").new()
var paint := ShaderMaterial.new()
var stage := Sprite2D.new()
var sun := DirectionalLight3D.new()
var contact: ShaderMaterial


func setup() -> void:
	view.size = Vector2i(1600,900)
	view.own_world_3d = true
	view.audio_listener_enable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_2X
	add_child(view)
	Kit.daylight(view,sun)
	lens.angle = 52.0
	lens.near = 0.1
	lens.far = 1200.0
	lens.position = ORIGIN
	lens.rotation_degrees = FRAME
	view.add_child(lens)
	lens.current = true
	view.add_child(coast)
	coast.setup()
	view.add_child(houses)
	houses.setup()
	view.add_child(details)
	details.setup(houses)
	view.add_child(linen)
	linen.setup()
	_wharf()
	view.add_child(drainage)
	drainage.setup(houses)
	var promenade := preload("res://world/details/quay.gd").new()
	view.add_child(promenade)
	promenade.setup()
	# The contact pass works on the depth of the street only. UI, cotton and
	# the creatures use independent views and keep their native sharpness.
	contact = Kit.occlusion(lens)
	# The cotton shader shades its two thin, backlit layers together.
	contact.set_shader_parameter("relief_center",linen.near_clothes.get_center())
	contact.set_shader_parameter("relief_extent",linen.near_clothes.size*.5)
	paint.shader = preload("res://world/evening.gdshader")
	stage.material = paint
	stage.texture = view.get_texture()
	stage.centered = false
	add_child(stage)


func resize(extent: Vector2i, frame := Vector2(1600,900)) -> void:
	Kit.fit(view,stage,extent)
	var ratio := frame/Vector2(1600,900)
	var size := Vector2(view.size)*ratio
	size *= minf(1., (2880. if OS.has_feature("web") else 3840.)/maxf(size.x,size.y))
	view.size = Vector2i(size.round())
	stage.scale = frame/Vector2(view.size)
	lens.fit(frame)


func pose(t: float, drift: Vector2, swell: float, look := 0.0) -> void:
	# Rise above the two lines, pass the sunny balconies and descend toward the quay.
	var lift := smoothstep(0.025,0.45,look)
	var bay := smoothstep(0.61,1.0,look)
	var offset := Vector3(drift.x*(0.012+0.035*look), -drift.y*0.012, 0.08*sin(t*0.43))
	lens.position = ORIGIN + Vector3(-0.48*bay, 3.0*lift-1.8*bay,-55.0*look) + offset
	var direction := FRAME.lerp(Vector3(1.6,1.0,0), smoothstep(0,0.68,look))
	direction = direction.lerp(Vector3(-6.4,0,0),bay)
	lens.rotation_degrees = direction + Vector3(-(0.01+look*0.56)*drift.y + swell*0.45, -(0.019+look*0.79)*drift.x, 0)
	linen.pose(t, swell)
	details.pose(t, swell)
	houses.pose(t,swell)
	coast.pose(t, swell)

func _wharf() -> void:
	var ground := preload("res://world/details/surface.gd").new()
	ground.box(Vector3(0,-0.56,-34), Vector3(21,1.04,69.9), Color("977760"))
	for x in [-4.80,3.745]:
		ground.box(Vector3(x,0.015,-34),Vector3(4.315,0.08,69.6),Color("ddbb92"))
	ground.box(Vector3(-0.54,0.0,-34),Vector3(4.19,0.032,69.6),Color("a58871"))
	var stone := Color("c4a27c")
	var iron := Color("375059")
	ground.box(Vector3(-0.6,0.06,-68.43),Vector3(9.2,0.175,0.37),stone)
	for j in 7:
		var pos := Vector3(-5+j*1.46,0.126,-68.42)
		ground.rod(pos,pos+Vector3.UP*0.779,0.058,iron,10,0.046,true)
		ground.rod(pos,pos+Vector3.UP*0.075,0.114,iron,10,0.102,true)
		ground.rod(pos+Vector3.UP*0.76,pos+Vector3.UP*0.80,0.065,Color("996330"),10,0.053,true)
		if j < 6:
			for h in [0.31, 0.72]:
				var beam: Vector3 = pos + Vector3.UP*h
				ground.rod(beam,beam+Vector3.RIGHT*1.46,0.030 if h<0.65 else 0.048,iron,8)
	var street := MeshInstance3D.new()
	street.mesh = ground.bake()
	var paving := ShaderMaterial.new()
	paving.shader = preload("res://world/paving.gdshader")
	paving.set_shader_parameter("fines",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	paving.set_shader_parameter("rough_normal",preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"))
	street.material_override = paving
	view.add_child(street)
