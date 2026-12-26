extends SceneTree

func _initialize() -> void:
	var shaders := 0
	var errors := 0
	for folder in ["res://cloth","res://world","res://cast","res://ui","res://world/architecture","res://world/details","res://world/horizon"]:
		for name in DirAccess.get_files_at(folder):
			if name.get_extension() != "gdshader":
				continue
			var file: String = folder.path_join(name)
			var shader := load(file) as Shader
			if shader == null:
				push_error("Could not load " + file)
				errors += 1
				continue
			# Forces the compiler to run even for a shader with no uniforms.
			shader.get_shader_uniform_list()
			shaders += 1
	print("Compiled %d shaders with %d load failures" % [shaders,errors])
	quit(0 if errors == 0 and shaders > 0 else 1)
