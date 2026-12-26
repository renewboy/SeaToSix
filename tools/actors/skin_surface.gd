extends SceneTree
## Read the final, skinned model for bake_skin.py. Positions and normals are in bind pose.
const MODEL := preload("res://floors/home/models/Grandmother.scn")


func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var actor := MODEL.instantiate()
	var count := 0
	for part in actor.find_children("*","MeshInstance3D",true,false):
		var id := int(part.name.get_slice("part_",1))
		if id not in [4,5]:
			continue
		var arrays: Array = part.mesh.surface_get_arrays(0)
		var file := FileAccess.open(folder.path_join("arm_%d.bin" % id),FileAccess.WRITE)
		if not file:
			push_error("Cannot write arm mesh in " + folder)
			break
		file.store_32(arrays[Mesh.ARRAY_VERTEX].size())
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]:
			file.store_buffer(arrays[channel].to_byte_array())
		file.close()
		count += 1
	actor.free()
	quit(0 if count == 2 else 1)
