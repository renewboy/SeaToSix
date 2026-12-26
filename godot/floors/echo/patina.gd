extends RefCounted

const SURFACE := preload("res://floors/echo/wear.gdshader")
const PIGMENTS := [
	preload("res://materials/white_plaster_rough_01_diff_1k.jpg"),
	preload("res://materials/wood_table_001_diff_1k.jpg"),
	preload("res://materials/white_plaster_rough_01_diff_1k.jpg"),
	preload("res://materials/rock_face_03_diff_1k.jpg")]
const RELIEF := [
	preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"),
	preload("res://materials/wood_table_001_nor_gl_1k.jpg"),
	preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"),
	preload("res://materials/rock_face_03_nor_gl_1k.jpg")]

var salt: Texture2D
var _coat: Array[ShaderMaterial] = []


func _init() -> void:
	var mix_noise := FastNoiseLite.new()
	mix_noise.seed = 3907
	mix_noise.frequency = .052
	mix_noise.fractal_octaves = 5
	mix_noise.fractal_gain = .56
	var tile := mix_noise.get_seamless_image(384,384,false,false,.137)
	tile.generate_mipmaps()
	salt = ImageTexture.create_from_image(tile)
	for i in range(4):
		var brush := ShaderMaterial.new()
		brush.shader = SURFACE
		brush.set_shader_parameter("albedo",PIGMENTS[i])
		brush.set_shader_parameter("emboss",RELIEF[i])
		brush.set_shader_parameter("salt",salt)
		brush.set_shader_parameter("rust",PIGMENTS[3])
		brush.set_shader_parameter("material_id",i)
		_coat.append(brush)


func material(index: int) -> ShaderMaterial:
	return _coat[index]


func light(strength: float) -> void:
	for brush in _coat:
		brush.set_shader_parameter("power",strength)


func reveal(hit: Vector4, previous: Vector4, color: Vector3, door: float) -> void:
	for brush in _coat:
		brush.set_shader_parameter("wave",hit)
		brush.set_shader_parameter("previous",previous)
		brush.set_shader_parameter("timbre",color)
		brush.set_shader_parameter("door",door)
