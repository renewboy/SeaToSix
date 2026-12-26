extends SubViewport
## Project the existing models onto the tide, the laundry and the wet quay.
const Ocean := preload("res://cast/ocean.gd")
const Kitten := preload("res://floors/tide/kitten.gd")
const Stage := preload("res://shared/stage.gd")
const Shoal := preload("res://cast/shoal.gd")
var _whale: Ocean
var _cat: Kitten
var _skins: Array[ShaderMaterial] = []


func prepare(index: int, plate: ShaderMaterial) -> void:
	own_world_3d = true
	transparent_bg = true
	if index == 2:
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		_whale = Ocean.new()
		add_child(_whale)
		_whale.setup()
		plate.set_shader_parameter("swimmer", _whale.separate_whale())
		return
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	msaa_3d = Viewport.MSAA_2X
	if index in [1, 4]:
		size = Vector2i(360, 540)
		camera.size = 180.0
		camera.position = Vector3(-50.0, 0.0, 100.0)
		for i in 3:
			var model := MeshInstance3D.new()
			var skin := ShaderMaterial.new()
			skin.shader = Shoal.SCALES
			skin.set_shader_parameter("ordinal", i)
			_skins.append(skin)
			model.mesh = Shoal.MINNOW
			model.material_override = skin
			model.position = Vector3(0.0, 60.0 * (1 - i), 0.0)
			add_child(model)
	else:
		size = Vector2i(1600, 972)
		_cat = Kitten.new()
		add_child(_cat)
		_cat.build()
		_cat.position = Vector3.ZERO
		_cat.scale = Vector3.ONE
		camera.size = 0.76
		var center := Vector3(0.0, 0.295, 0.03)
		camera.look_at_from_position(center + Vector3(-0.21, 0.12, 2.4), center)
		var sun := DirectionalLight3D.new()
		var light := Stage.daylight(self, sun)
		light.background_color = Color(0.0, 0.0, 0.0, 0.0)
		light.ambient_light_energy = 0.65
		sun.directional_shadow_max_distance = 4.2
		sun.light_color = Color("ffdfb8")
		sun.light_energy = 0.84
		sun.look_at(Vector3(-0.82, -0.74, -0.68))
	plate.set_shader_parameter("swimmer", get_texture())


func pose(moment: float, elapsed: float) -> void:
	if _whale:
		var wink := smoothstep(1.28, 1.41, moment) * (1.0 - smoothstep(1.44, 1.63, moment))
		_whale.pose(elapsed, Vector2.ZERO, 1000.0, 0.12 * sin(moment * 1.7), 1.0, [], wink)
	elif _cat:
		var reach := smoothstep(0.15, 0.52, moment) - smoothstep(0.54, 1.28, moment)
		var gold := smoothstep(0.48, 1.41, moment)
		_cat.pose(elapsed + 0.19, reach, Vector3(-1.3, 0.79 - 0.71 * gold, 1.4), gold)
	else:
		for skin in _skins:
			skin.set_shader_parameter("clock", elapsed)
