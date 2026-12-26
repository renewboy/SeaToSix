extends Node2D
## Pose a humpback from its nose and three minnows from their screen-space centres.

const HUMPBACK := preload("res://cast/humpback.res")
const SKIN := preload("res://cast/skin.gdshader")
const PIGMENT := preload("res://cast/grain.res")
const STAGE := Vector2i(1540, 980)
const SCALE := 1.4
const SHOAL := preload("res://cast/shoal.gd")

var _stage: SubViewport
var _whale: Sprite2D
var _density := 1.0
var _separate := false
var _skin: ShaderMaterial
var _fish: Node2D


func setup() -> void:
	_stage = SubViewport.new()
	_stage.size = STAGE
	_stage.transparent_bg = true
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_2X
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stage)

	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = STAGE.y / SCALE
	lens.position = Vector3(-500, 0, 850)
	lens.far = 1500
	_stage.add_child(lens)
	lens.current = true

	_skin = ShaderMaterial.new()
	_skin.shader = SKIN
	_skin.set_shader_parameter("pigment", PIGMENT)
	var animal := MeshInstance3D.new()
	animal.mesh = HUMPBACK
	animal.material_override = _skin
	animal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animal.custom_aabb = AABB(Vector3(-1080, -350, -340), Vector3(1100, 700, 680))
	_stage.add_child(animal)

	var composite := CanvasItemMaterial.new()
	composite.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_whale = Sprite2D.new()
	_whale.material = composite
	_whale.texture = _stage.get_texture()
	_whale.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_whale.centered = false
	_whale.offset = Vector2(-1050, -350) * SCALE
	_whale.hide()
	add_child(_whale)
	_fish = SHOAL.new()
	add_child(_fish)


func resize(density: float) -> void:
	_density = clampf(density,1.0,1.82)
	_stage.size = Vector2i(Vector2(STAGE) * _density)
	_whale.offset = Vector2(-1050, -350) * (SCALE*_density)


func pose(t: float, nose: Vector2, length_px: float, rise: float,
		presence: float, fish: Array, blink: float) -> void:
	var active := presence > 0.001 and length_px > 0.0
	_whale.visible = active and not _separate
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	if active:
		_whale.position = nose
		_whale.scale = Vector2.ONE * (length_px / (1000.0 * SCALE * _density))
		# A viewport texture stores premultiplied colour, including MSAA edges.
		var alpha := clampf(presence, 0.0, 1.0)
		_whale.self_modulate = Color(alpha, alpha, alpha, alpha)
		_skin.set_shader_parameter("clock", t)
		_skin.set_shader_parameter("rise", clampf(rise, -1.0, 1.0))
		var tick := fposmod(t + 1.6, 10.2)
		var natural := smoothstep(0.0, 0.16, tick) * (1.0 - smoothstep(0.2, 0.52, tick))
		_skin.set_shader_parameter("blink", maxf(blink, natural))
	_fish.pose(t, fish)



func arch_whale(bend: float) -> void:
	_skin.set_shader_parameter("spine_arc",bend)


# A fabric receiving the two projections separately can diffuse only the
# whale at a hem. The shoal stays in the canvas at its original resolution.
func separate_whale() -> Texture2D:
	_separate = true
	_whale.hide()
	return _stage.get_texture()


func whale_bounds() -> Vector4:
	var corner := _whale.position+_whale.offset*_whale.scale
	var extent := Vector2(_stage.size)*_whale.scale
	return Vector4(corner.x,corner.y,extent.x,extent.y)


func copy_projection(target: Sprite2D) -> void:
	# Draw the very same viewport at the cloth's optical scale during a breach.
	target.texture = _whale.texture
	target.centered = false
	target.offset = _whale.offset
	target.position = _whale.position
	target.scale = _whale.scale
