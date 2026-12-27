extends RefCounted
## A passing hem connects the cover and the child's street. Both live sets
## continue moving on their own clocks while the cotton fills the lens.
const SHADER := preload("res://travel/summerwind.gdshader")
const SECONDS := 2.94
var _sheet: SubViewport
var _fabric := ShaderMaterial.new()
var _outgoing: Camera3D
var _opening := .0
var _last := .0
var _homeward := false
var _frame := Vector2.ZERO


func begin(a: Node, b: Node, paint: ShaderMaterial) -> void:
	_homeward = b.has_method("_frame")
	_outgoing = a.scenery.lens if a.has_method("_frame") else a.lens
	_opening = _outgoing.angle
	_sheet = SubViewport.new()
	_sheet.transparent_bg = true
	_sheet.own_world_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sheet.msaa_3d = Viewport.MSAA_2X
	a.add_child(_sheet)
	var eye := Camera3D.new()
	_sheet.add_child(eye)
	eye.fov = 53.13
	eye.current = true
	var cloth := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.subdivide_width = 116
	plane.subdivide_depth = 80
	cloth.mesh = plane
	_fabric.shader = preload("res://travel/flying_hem.gdshader")
	_fabric.set_shader_parameter("weave",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	cloth.material_override = _fabric
	cloth.extra_cull_margin = 6.
	_sheet.add_child(cloth)
	paint.set_shader_parameter("veil",_sheet.get_texture())
	a.sound.cue(&"sheet_pass")


func sample(_a: Node,b: Node,mat: ShaderMaterial,u: float) -> void:
	var frame: Vector2 = mat.get_shader_parameter("frame_size")
	if _frame!=frame:
		_frame = frame
		_sheet.size = Vector2i((frame*minf(1.,1440./frame.x)).round())
		_fabric.set_shader_parameter("aspect",frame.aspect())
	_fabric.set_shader_parameter("phase",u)
	var leave := smoothstep(.0,.58,u)
	var reveal := 1.-smoothstep(.44,1.,u)
	_outgoing.angle = _opening-4.6*leave
	if _homeward:
		# The bedroom goes under the cloth. The alley's hanging sheets
		# settle towards their real peg positions on the other side.
		mat.set_shader_parameter("linen_motion",Vector4(17.*reveal,-117.*reveal,1.+.14*reveal,1.))
	else:
		b._process(maxf(0.,u-_last)*SECONDS)
		b.lens.position += Vector3(-.34,.61,.26)*reveal
		b.lens.rotate_object_local(Vector3.RIGHT,-.047*reveal)
		b.lens.angle += 2.6*reveal
		b.lens.force_update_transform()
		if mat.get_shader_parameter("from_alley"):
			mat.set_shader_parameter("linen_motion",Vector4(-29.*leave,-127.*leave,1.+.34*leave,1.))
	_last = u


func finish(_a: Node,_b: Node) -> void:
	_outgoing.angle = _opening
	_sheet.get_parent().remove_child(_sheet)
	_sheet.queue_free()
