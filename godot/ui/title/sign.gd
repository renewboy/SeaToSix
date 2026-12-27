extends SubViewport
## A single mesh with independent pivots. Artwork coordinates are unchanged
## between the cover, website and trailer.
var paint := ShaderMaterial.new()


func _ready() -> void:
	transparent_bg = true
	own_world_3d = true
	msaa_3d = MSAA_4X
	render_target_update_mode = UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .66
	camera.near = .05
	camera.far = 6.
	camera.position.z = 2.
	add_child(camera)
	camera.current = true
	var item := MeshInstance3D.new()
	item.mesh = _read_mesh()
	paint.shader = preload("res://ui/title/title.gdshader")
	paint.set_shader_parameter("letters",preload("res://ui/title/letters.webp"))
	paint.set_shader_parameter("ornaments",preload("res://ui/title/ornaments.webp"))
	item.material_override = paint
	item.custom_aabb = AABB(Vector3(-1.32,-.45,-.35),Vector3(2.64,.9,.7))
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)


func _read_mesh() -> ArrayMesh:
	var file := FileAccess.open("res://ui/title/summer.meshdata", FileAccess.READ)
	var count := file.get_32()
	var elements := file.get_32()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(12*count).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(12*count).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(8*count).to_vector2_array()
	var groups := file.get_buffer(4*count).to_float32_array()
	var slots := PackedVector2Array()
	slots.resize(count)
	for j in count:
		slots[j] = Vector2(groups[j],0.)
	arrays[Mesh.ARRAY_TEX_UV2] = slots
	arrays[Mesh.ARRAY_INDEX] = file.get_buffer(elements*4).to_int32_array()
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return shape


func sample(seconds: float, entry: float, aim := Vector3.ZERO) -> void:
	paint.set_shader_parameter("time_s",seconds)
	paint.set_shader_parameter("arrival",entry)
	paint.set_shader_parameter("aim",aim)
	render_target_update_mode = UPDATE_ONCE
