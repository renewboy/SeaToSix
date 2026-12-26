extends ColorRect
## Composes the two live stage cameras during a move between rooms.
var lens
var paint := ShaderMaterial.new()
var first
var last
var from_alley := false
var to_alley := false
var seconds := 0.
var destination: Transform3D
var focal: float


func prepare(path, a: Node, b: Node, frame: Vector2) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens = path
	first = a
	last = b
	from_alley = a.has_method("_frame")
	to_alley = b.has_method("_frame")
	seconds = path.SECONDS
	paint.shader = path.SHADER
	material = paint
	paint.set_shader_parameter("from_alley",from_alley)
	paint.set_shader_parameter("to_alley",to_alley)
	paint.set_shader_parameter("outgoing",first.scenery.view.get_texture() if from_alley else first.get_viewport().get_texture())
	paint.set_shader_parameter("incoming",last.scenery.view.get_texture() if to_alley else last.get_viewport().get_texture())
	if from_alley or to_alley:
		paint.set_shader_parameter("linen",(first if from_alley else last).laundry.get_texture())
	fit_frame(frame)
	var target: Camera3D = last.scenery.lens if to_alley else last.lens
	destination = target.transform
	focal = target.fov
	lens.begin(first,last,paint)
	sample(0.,0.)


func fit_frame(frame: Vector2) -> void:
	size = frame
	paint.set_shader_parameter("frame_size",frame)


func sample(u: float, dt: float) -> void:
	if from_alley:
		first._frame(dt)
	elif first.get_viewport().render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		first._process(dt)
	if to_alley:
		last._frame(dt)
	paint.set_shader_parameter("progress",u)
	lens.sample(first,last,paint,u)


func finish() -> void:
	lens.finish(first,last)
