extends SceneTree

var shaders := 0
var errors := 0


func _initialize() -> void:
	_check("res://")
	print("Compiled %d shaders with %d load failures" % [shaders,errors])
	quit(0 if errors == 0 and shaders > 0 else 1)


func _check(folder: String) -> void:
	for name in DirAccess.get_files_at(folder):
		if name.get_extension() != "gdshader":
			continue
		var file := folder.path_join(name)
		var shader := load(file) as Shader
		if shader == null:
			push_error("Could not load " + file)
			errors += 1
			continue
		shader.get_shader_uniform_list()
		shaders += 1
	for name in DirAccess.get_directories_at(folder):
		if not name.begins_with("."):
			_check(folder.path_join(name))
