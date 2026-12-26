extends SceneTree
## Convert the procedural geometry and RGBA pigment channels to native Godot resources.

func _initialize() -> void:
	var resources := {
		"humpback": read_mesh("humpback"),
		"minnow": read_mesh("minnow"),
		"grain": read_pigment(),
	}
	for key in resources:
		var dest := "res://cast/%s.res" % key
		var err := ResourceSaver.save(resources[key], dest, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error("Cannot save %s (%s)" % [dest, error_string(err)])
			quit(1)
			return
	quit()


func read_mesh(key: String) -> ArrayMesh:
	var input := FileAccess.open("res://%s.raw" % key, FileAccess.READ)
	var vertex_count := input.get_32()
	var index_count := input.get_32()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in vertex_count:
		vertices.append(Vector3(input.get_float(), input.get_float(), input.get_float()))
		normals.append(Vector3(input.get_float(), input.get_float(), input.get_float()))
		uv.append(Vector2(input.get_float(), input.get_float()))
		uv2.append(Vector2(input.get_float(), input.get_float()))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = input.get_buffer(index_count * 4).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func read_pigment() -> ImageTexture:
	var data := FileAccess.get_file_as_bytes("res://grain.raw")
	var size := int(sqrt(data.size() / 4.0))
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
