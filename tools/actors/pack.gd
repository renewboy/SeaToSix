extends SceneTree
## Import each textured Tripo surface as its own mesh, preserving the native pivots.
const Rig := preload("res://floors/home/bones.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	var reader := GLTFDocument.new()
	if reader.append_from_file(args[0],state) != OK:
		quit(1)
		return
	var model := reader.generate_scene(state)
	var scene := PackedScene.new()
	var rig: Skeleton3D
	var skin: Skin
	if args[0].get_file()=="Grandmother.glb":
		rig = Rig.binding(model)
		skin = rig.create_skin_from_rest_transforms()
	var triangles := 0
	for child in model.find_children("*","MeshInstance3D",true,false):
		var instance := child as MeshInstance3D
		if rig:
			Rig.skin_part(instance,rig,skin)
		for i in instance.mesh.get_surface_count():
			var paint := instance.mesh.surface_get_material(i) as StandardMaterial3D
			if not paint or not paint.albedo_texture:
				push_error("No albedo on "+instance.name)
				quit(1)
				return
			var image := paint.albedo_texture.get_image()
			image.generate_mipmaps()
			var color := PortableCompressedTexture2D.new()
			color.keep_compressed_buffer = true
			color.create_from_image(image,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY,false,.94)
			paint.albedo_texture = color
			triangles += instance.mesh.surface_get_array_index_len(i)/3
	print("Game mesh | ",triangles," triangles")
	var status := scene.pack(model)
	if status==OK:
		status = ResourceSaver.save(scene,args[1],ResourceSaver.FLAG_COMPRESS)
	model.free()
	quit(status)
