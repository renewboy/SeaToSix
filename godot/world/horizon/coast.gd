extends Node3D
## Late-afternoon light beyond the alley. Distances are in metres.

const Birds := preload("res://world/horizon/birds.gd")
const Harbour := preload("res://world/horizon/harbour.gd")
const SKY := preload("res://world/horizon/air.gdshader")
const SURF := preload("res://world/horizon/waves.gdshader")
const CLOUD := preload("res://world/horizon/cumulus.gdshader")

var _flock := Birds.new()
var _harbour := Harbour.new()
var _materials: Array[ShaderMaterial] = []
var _field: Texture2D
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	_rng.seed = 865
	var noise := FastNoiseLite.new()
	noise.seed = 671
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.034
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.52
	var image := noise.get_seamless_image(384, 384, false, false, 0.13)
	image.generate_mipmaps()
	_field = ImageTexture.create_from_image(image)
	_sky()
	_banks()
	_sea()
	add_child(_flock)
	_flock.setup()
	pose(0.0, 0.0)


func pose(t: float, wind: float) -> void:
	_harbour.pose(t, wind)
	_flock.pose(t, wind)
	for mat in _materials:
		mat.set_shader_parameter("clock", t)
		mat.set_shader_parameter("wind", wind)


func _paint(shader: Shader) -> ShaderMaterial:
	var brush := ShaderMaterial.new()
	brush.shader = shader
	brush.set_shader_parameter("field", _field)
	_materials.append(brush)
	return brush


func _sky() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 980.0
	sphere.height = 1960.0
	var air := MeshInstance3D.new()
	air.name = "Daylight"
	air.mesh = sphere
	air.material_override = _paint(SKY)
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)


func _sea() -> void:
	var surface := PlaneMesh.new()
	surface.size = Vector2.ONE
	surface.subdivide_width = 179
	surface.subdivide_depth = 187
	var water := MeshInstance3D.new()
	water.name = "Strait"
	water.mesh = surface
	water.material_override = _paint(SURF)
	water.custom_aabb = AABB(Vector3(-890, -3, -885), Vector3(1780, 6, 824))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	add_child(_harbour)
	_harbour.setup(water.material_override)


func _banks() -> void:
	var lobes: Array[Transform3D] = []
	var settings: Array[Color] = []
	# Tall sea-breeze towers, high fragments, then peach banks against the horizon.
	_bank(lobes, settings, Vector3(-264, 103, -335), 275.0, 89.0)
	_bank(lobes, settings, Vector3(-79, 174, -307), 139.0, 86.0, [0.09, 0.31, 0.73, 0.95, 0.54, 0.33, 0.45, 0.22, 0.13])
	_bank(lobes, settings, Vector3(93, 125, -320), 144.0, 67.0)
	_bank(lobes, settings, Vector3(-12, 169, -338), 29.0, 12.0, [0.24, 0.43, 0.89, 0.54, 0.35, 0.26, 0.09, 0.08, 0.14])
	_bank(lobes, settings, Vector3(85, 57, -427), 155.0, 48.0)
	_bank(lobes, settings, Vector3(-153, 41, -420), 224.0, 64.0)
	_bank(lobes, settings, Vector3(-14, 33, -466), 92.0, 18.0)
	_bank(lobes, settings, Vector3(-61, 13, -485), 143.0, 22.0, [0.12, 0.3, 0.41, 0.67, 0.84, 0.41, 0.42, 0.29, 0.17])
	_bank(lobes, settings, Vector3(61, 13, -421), 146.0, 24.0, [0.09, 0.19, 0.33, 0.28, 0.49, 0.47, 0.74, 0.35, 0.08])
	var overcast := MultiMesh.new()
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 19
	puff.rings = 11
	overcast.transform_format = MultiMesh.TRANSFORM_3D
	overcast.use_custom_data = true
	overcast.mesh = puff
	overcast.instance_count = lobes.size()
	for i in lobes.size():
		overcast.set_instance_transform(i, lobes[i])
		overcast.set_instance_custom_data(i, settings[i])
	var towers := MultiMeshInstance3D.new()
	towers.name = "Cumulus"
	towers.multimesh = overcast
	towers.material_override = _paint(CLOUD)
	towers.custom_aabb = AABB(Vector3(-565, -10, -560), Vector3(935, 340, 335))
	towers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(towers)


func _bank(lobes: Array[Transform3D], data: Array[Color], base: Vector3, span: float, height: float, profile: Array = []) -> void:
	var seed_phase := _rng.randf()
	var count := 9 if profile.is_empty() else profile.size()
	for i in count:
		var u := i / float(count - 1)
		var hn := pow(sin(PI * (u * 0.94 + 0.03)), 1.38) * _rng.randf_range(0.53, 1.0) + 0.12
		if not profile.is_empty():
			hn = profile[i]
		var arc := 0.068 * sin(3.7 * PI * u + seed_phase * TAU)
		var a := Vector3(span * (u - 0.5), height * (0.41 * hn + arc + _rng.randf_range(-0.079, 0.079)), height * _rng.randf_range(-0.13, 0.14))
		var size := Vector3(span * _rng.randf_range(0.069, 0.141), height * 0.47 * hn, height * 0.31 * hn)
		size.x *= 0.39 + 0.61 * smoothstep(0.07, 0.49, hn)
		var center := base + a
		lobes.append(Transform3D(Basis.from_scale(size), center))
		data.append(Color(base.y, height, seed_phase, 1.0))
		for j in 4:
			var angle := (0.13 + 0.78 * j / 3.0 + _rng.randf_range(-0.08, 0.08)) * PI
			var pos := center + size * Vector3(cos(angle) * 0.85, sin(angle) * 0.86, _rng.randf_range(0.28, 0.61))
			var radius := size.y * _rng.randf_range(0.21, 0.56)
			var dims := Vector3(radius * _rng.randf_range(1.1, 1.62), radius, radius)
			lobes.append(Transform3D(Basis.from_scale(dims), pos))
			data.append(Color(base.y, height, seed_phase, 1.0))
			if j % 2 == 1:
				var tuft := pos + dims * Vector3(0.81 * cos(angle * 1.13), 0.81 * sin(angle * 1.13), 0.38)
				var w := 0.23 + 0.16 * sin(angle * 8.3)
				lobes.append(Transform3D(Basis.from_scale(dims * w), tuft))
				data.append(Color(base.y, height, seed_phase, 1.0))
