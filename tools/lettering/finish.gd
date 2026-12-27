extends SceneTree
## Grade the Cycles plates in display space with the cover's apricot glaze.
## Render the material ID and bind-pose coordinates through the film camera.
## Opaque black surfaces occlude the glaze, including the moving sun and hull.

const INDEX := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform mat4 rest;
uniform float unit;
uniform bool enamel_face;
varying vec2 local_p;
void vertex() {
	local_p = (rest * vec4(VERTEX,1.)).xy / unit;
}
void fragment() {
	ALBEDO = enamel_face ? vec3(.5+local_p/512.,1.) : vec3(0.);
}
"""
const FINISH := """
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://ui/title/motion.gdshaderinc"
uniform sampler2D plate : filter_nearest, repeat_disable;
uniform sampler2D mask : filter_nearest, repeat_disable;
void fragment() {
	vec4 color = texture(plate,UV);
	vec3 data = texture(mask,UV).rgb;
	vec2 p = (data.rg/max(data.b,.001)-.5)*512.;
	COLOR = vec4(mix(color.rgb,apricot(color.rgb,p,2.),data.b),color.a);
}
"""

func _initialize() -> void:
	run.call_deferred()


func stage(extent: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = extent
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	return view


func prepare(view: SubViewport, width: float, unit: float) -> Dictionary:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = width
	camera.position.z = 1.9
	view.add_child(camera)
	camera.current = true
	view.msaa_3d = SubViewport.MSAA_4X
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var src := ProjectSettings.globalize_path("res://../site/hai/song.glb")
	if doc.append_from_file(src,state)!=OK:
		return {}
	var song := doc.generate_scene(state)
	view.add_child(song)
	var shader := Shader.new()
	shader.code = INDEX
	var joints := {}
	var faces := 0
	for node: Node3D in song.find_children("*","Node3D",true,false):
		if not node is MeshInstance3D:
			joints[node.name] = node
			continue
		var part := node as MeshInstance3D
		for k in part.mesh.get_surface_count():
			var amber := part.mesh.surface_get_material(k).resource_name=="Apricot · stippled glaze"
			var mat := ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter("enamel_face",amber)
			mat.set_shader_parameter("rest",part.global_transform)
			mat.set_shader_parameter("unit",unit)
			part.set_surface_override_material(k,mat)
			if amber:
				faces += 1
	print("Song | ",joints.keys()," | glazed surfaces ",faces)
	if faces!=3:
		return {}
	return joints


func vec(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2])


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var source := args[0]
	var dest := args[1]
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source.path_join("song.json")))
	var frames: Dictionary = info.frames
	var names := args.slice(2) if args.size()>2 else PackedStringArray(frames.keys())
	var image := Image.load_from_file(source.path_join(names[0]))
	var mask := stage(image.get_size())
	var joints := prepare(mask,info.width,info.unit)
	if joints.is_empty() or not joints.has("Song"):
		push_error("Cannot identify the Song model and glaze")
		quit(1)
		return
	var plate := ImageTexture.create_from_image(image)
	var output := stage(image.get_size())
	output.disable_3d = true
	var rect := ColorRect.new()
	rect.size = output.size
	var finish := ShaderMaterial.new()
	finish.shader = Shader.new()
	finish.shader.code = FINISH
	finish.set_shader_parameter("plate",plate)
	finish.set_shader_parameter("mask",mask.get_texture())
	rect.material = finish
	output.add_child(rect)
	await process_frame
	DirAccess.make_dir_recursive_absolute(dest)
	for filename in names:
		var pose: Dictionary = frames[filename]
		for key: String in pose:
			var m: Array = pose[key]
			var joint: Node3D = joints[key]
			joint.transform = Transform3D(vec(m[0]),vec(m[1]),vec(m[2]),vec(m[3]))
		var scene_file := source.path_join(filename)
		var path := dest.path_join(filename)
		var glyph: Node3D = joints["Song"]
		if glyph.transform.basis.x.length()<.001:
			if DirAccess.copy_absolute(scene_file,path)!=OK:
				quit(1)
				return
			continue
		if image.load(scene_file)!=OK:
			quit(1)
			return
		plate.update(image)
		# Flush the hierarchy before rendering the matte. Its depth must
		# correspond to this frame, including on the first visible stroke.
		await process_frame
		RenderingServer.force_draw(false)
		var result := output.get_texture().get_image()
		if result.save_png(path)!=OK:
			push_error("Could not write "+path)
			quit(1)
			return
		if filename.to_int()%30==0 or names.size()<10:
			print(filename," ",result.get_used_rect())
	mask.queue_free()
	output.queue_free()
	await process_frame
	quit()
