extends Node3D
## Late-afternoon light beyond the alley. Distances are in metres.

const Birds := preload("res://world/horizon/birds.gd")
const Harbour := preload("res://world/horizon/harbour.gd")
const SKY := preload("res://world/horizon/air.gdshader")
const SURF := preload("res://world/horizon/waves.gdshader")
const RIPPLE_SPECTRUM := preload("res://world/horizon/ripples.res")
const CLOUD := preload("res://world/horizon/cumulus.gdshader")

var _flock := Birds.new()
var _harbour := Harbour.new()
var _materials: Array[ShaderMaterial] = []
# All windows face the same bay. Field textures are immutable; camera,
# cloud transforms and material clocks stay local to each window.
static var _field: Texture2D
static var _turbulence: ImageTexture3D


func setup() -> void:
	if not _field:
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
	water.material_override.set_shader_parameter("ripples", RIPPLE_SPECTRUM)
	water.custom_aabb = AABB(Vector3(-890, -3, -885), Vector3(1780, 6, 824))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	add_child(_harbour)
	_harbour.setup(water.material_override)


func _banks() -> void:
	# Small tile of three-dimensional turbulence shared by all cloud banks.
	if not _turbulence:
		var noise := FastNoiseLite.new()
		noise.seed = 312
		noise.frequency = 0.048
		noise.fractal_octaves = 4
		noise.fractal_gain = 0.54
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		var cells := noise.get_seamless_image_3d(64, 64, 64, false, 0.16)
		_turbulence = ImageTexture3D.new()
		_turbulence.create(cells[0].get_format(), 64, 64, 64, false, cells)
	# Each box bounds an independent volume. The largest banks are the closest.
	var banks := [
		[Vector3(-231, 146, -335), Vector3(259, 116, 116), 0.09],
		[Vector3(-86, 210, -307), Vector3(167, 141, 101), 0.57],
		[Vector3(86, 163, -320), Vector3(156, 96, 100), 0.82],
		[Vector3(-15, 177, -338), Vector3(48, 17, 16), 0.22],
		[Vector3(114, 78, -427), Vector3(226, 83, 78), 0.908],
		[Vector3(-126, 76, -420), Vector3(183, 94, 79), 0.124],
		[Vector3(-35, 41, -466), Vector3(59, 25, 41), 0.392],
		[Vector3(-114, 27, -485), Vector3(141, 34, 43), 0.786],
		[Vector3(65, 27, -421), Vector3(128, 36, 50), 0.363],
	]
	var volumes := MultiMesh.new()
	volumes.transform_format = MultiMesh.TRANSFORM_3D
	volumes.use_custom_data = true
	volumes.mesh = BoxMesh.new()
	volumes.instance_count = banks.size()
	for i in banks.size():
		var bank: Array = banks[i]
		volumes.set_instance_transform(i, Transform3D(Basis.from_scale(bank[1]), bank[0]))
		volumes.set_instance_custom_data(i, Color(bank[2], 0, 0, 1))
	var towers := MultiMeshInstance3D.new()
	towers.name = "Cumulus"
	towers.multimesh = volumes
	var vapour := ShaderMaterial.new()
	vapour.shader = CLOUD
	vapour.set_shader_parameter("turbulence", _turbulence)
	towers.material_override = vapour
	towers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(towers)
	_materials.append(vapour)
