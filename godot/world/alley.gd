extends Node2D
## The shared camera texture drives both the background and light transmitted through cotton.
const Houses := preload("res://world/architecture/houses.gd")
const Garden := preload("res://world/details/balconies.gd")
const Coast := preload("res://world/horizon/coast.gd")
const ORIGIN := Vector3(0,8.6,0)
const FRAME := Vector3(14,25,0)
var view := SubViewport.new()
var lens := Camera3D.new()
var coast := Coast.new()
var details := Garden.new()
var houses := Houses.new()
var linen := preload("res://world/near_line.gd").new()
var paint := ShaderMaterial.new()
var sun := DirectionalLight3D.new()


func setup() -> void:
	view.size = Vector2i(1600,900)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_2X
	add_child(view)
	var world := WorldEnvironment.new()
	var light := Environment.new()
	light.background_mode = Environment.BG_COLOR
	light.background_color = Color("a4c9fa")
	light.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	light.ambient_light_color = Color("b8d9f6")
	light.ambient_light_energy = 0.78
	world.environment = light
	view.add_child(world)
	lens.fov = 52.0
	lens.near = 0.1
	lens.far = 1200.0
	lens.position = ORIGIN
	lens.rotation_degrees = FRAME
	view.add_child(lens)
	lens.current = true
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 54.0
	sun.light_color = Color("ffdfa8")
	sun.light_energy = 1.2
	sun.shadow_bias = 0.036
	sun.shadow_normal_bias = 0.95
	view.add_child(sun)
	sun.look_at(Vector3(-0.8,-0.65,0.40))
	view.add_child(coast)
	coast.setup()
	view.add_child(houses)
	houses.setup()
	view.add_child(details)
	details.setup(houses)
	view.add_child(linen)
	linen.setup(lens)
	_wharf()
	var promenade := preload("res://world/details/quay.gd").new()
	view.add_child(promenade)
	promenade.setup()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.158
	noise.fractal_octaves = 4
	var pigment := noise.get_seamless_image(256,256)
	pigment.generate_mipmaps()
	paint.shader = preload("res://world/evening.gdshader")
	paint.set_shader_parameter("paper", ImageTexture.create_from_image(pigment))
	var stage := Sprite2D.new()
	stage.material = paint
	stage.texture = view.get_texture()
	stage.centered = false
	add_child(stage)


func pose(t: float, drift: Vector2, swell: float, look := 0.0) -> void:
	lens.position = ORIGIN + Vector3(drift.x*(0.012+0.041*look), -drift.y*0.012 + 3.0*look, 0.08*sin(t*0.43)-look*34.0)
	lens.rotation_degrees = FRAME.lerp(Vector3(1.6,1.0,0),look) + Vector3(-(0.01+look*0.56)*drift.y + swell*0.45, -(0.019+look*0.79)*drift.x, 0)
	paint.set_shader_parameter("clock", t)
	paint.set_shader_parameter("breeze",swell)
	paint.set_shader_parameter("distance_out",look)
	linen.pose(t, swell)
	details.pose(t, swell)
	houses.pose(t,swell)
	coast.pose(t, swell)

func _wharf() -> void:
	var ground := preload("res://world/details/surface.gd").new()
	var sand := Color("cc9574")
	ground.box(Vector3(0,-0.56,-34), Vector3(21,1.04,69.9), sand)
	for x in [-3.55,2.44]:
		ground.box(Vector3(x,0.015,-34),Vector3(1.7,0.08,69.6),Color("f1c692"))
	for j in range(34):
		var line := -68.0 + j*2
		ground.box(Vector3(-0.54,0.0,line),Vector3(4.19,0.032,1.9),Color("bd967e").lightened(0.14*sin(j*21.9)))
	for j in 6:
		var pos := Vector3(-5+j*1.76,0.15,-68.42)
		ground.rod(pos,pos+Vector3.UP*0.69,0.088,Color("516373"))
		if j < 5:
			var beam := pos+Vector3.UP*0.69
			ground.rod(beam,beam+Vector3.RIGHT*1.76,0.05,Color("475668"))
	var street := MeshInstance3D.new()
	street.mesh = ground.bake()
	var paving := StandardMaterial3D.new()
	paving.vertex_color_use_as_albedo = true
	paving.cull_mode = BaseMaterial3D.CULL_DISABLED
	street.material_override = paving
	view.add_child(street)
