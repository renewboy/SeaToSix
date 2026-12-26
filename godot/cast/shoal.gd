extends Node2D
## Render all three swimmers in separate rows of one small transparent viewport.

const MINNOW := preload("res://cast/minnow.res")
const SCALES := preload("res://cast/minnow.gdshader")
const LENGTHS := [75.0, 67.0, 56.0]
const TILE := Vector2i(232, 120)

var _pool: SubViewport
var _skins: Array[ShaderMaterial] = []
var _sprites: Array[Sprite2D] = []


func _init() -> void:
	_pool = SubViewport.new()
	_pool.size = TILE * Vector2i(1, 3)
	_pool.transparent_bg = true
	_pool.own_world_3d = true
	_pool.msaa_3d = Viewport.MSAA_2X
	_pool.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_pool)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = _pool.size.y * 0.5
	lens.position = Vector3(-50, 0, 100)
	_pool.add_child(lens)
	lens.current = true

	var composite := CanvasItemMaterial.new()
	composite.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	for i in LENGTHS.size():
		var skin := ShaderMaterial.new()
		skin.shader = SCALES
		skin.set_shader_parameter("ordinal", i)
		_skins.append(skin)
		var model := MeshInstance3D.new()
		model.mesh = MINNOW
		model.material_override = skin
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.position = Vector3(0, 60.0 * (1 - i), 0)
		_pool.add_child(model)

		var sprite := Sprite2D.new()
		sprite.material = composite
		sprite.texture = _pool.get_texture()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0, i * TILE.y, TILE.x, TILE.y)
		sprite.scale = Vector2.ONE * (LENGTHS[i] / 200.0)
		sprite.hide()
		add_child(sprite)
		_sprites.append(sprite)


func pose(t: float, positions: Array) -> void:
	_pool.render_target_update_mode = SubViewport.UPDATE_DISABLED if positions.is_empty() else SubViewport.UPDATE_ALWAYS
	for i in _sprites.size():
		var fish := _sprites[i]
		fish.visible = i < positions.size()
		if fish.visible:
			_skins[i].set_shader_parameter("clock", t)
			fish.position = positions[i]
			fish.rotation = -0.1 + 0.14 * sin(t * 2.5 + 1.95 * i) + 0.052 * sin(t * 7.0 + i)
