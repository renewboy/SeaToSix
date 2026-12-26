extends MeshInstance3D

# A wooden cap, four different lengths of bamboo and a lacquered clapper.
const WOOD := Color("8d4222")
const EDGE := Color("df9948")
const STRING := Color("74462b")
const THREAD := Color("d73923")
const HOLLOW := Color("412823")
const Y := Vector3.UP

var _tool := SurfaceTool.new()


func build() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(Vector3.ZERO, 0.0041, 0.0041, 0.133, STRING)
	_tube(Vector3.ZERO, 0.021, 0.016, 0.023, WOOD)
	_tube(-Y * 0.105, 0.01, 0.025, 0.026, EDGE)
	_tube(-Y * 0.13, 0.028, 0.081, 0.023, WOOD)
	_tube(-Y * 0.153, 0.081, 0.081, 0.009, EDGE)
	_tube(-Y * 0.162, 0.081, 0.06, 0.01, WOOD)
	for i in 4:
		var theta := i * PI * 0.5 + 0.54
		var pivot := Vector3(cos(theta), 0, sin(theta)) * 0.052 - Y * 0.169
		var length := [0.157, 0.125, 0.146, 0.106][i] as float
		_tube(pivot, 0.0023, 0.0023, 0.046, STRING)
		pivot -= Y * 0.044
		_tube(pivot, 0.0102, 0.0117, length, Color("d79146").lightened(0.08 * i))
		_tube(pivot - Y * 0.022, 0.0112, 0.0112, 0.007, WOOD)
	_tube(-Y * 0.169, 0.0021, 0.0021, 0.258, THREAD)
	_tube(-Y * 0.352, 0.008, 0.028, 0.018, THREAD)
	_tube(-Y * 0.37, 0.028, 0.012, 0.021, THREAD)
	_tube(-Y * 0.401, 0.009, 0.022, 0.081, THREAD)
	_tube(-Y * 0.411, 0.014, 0.014, 0.012, EDGE)
	_tool.index()
	mesh = _tool.commit()
	var lacquer := ShaderMaterial.new()
	lacquer.shader = preload("res://world/architecture/chime.gdshader")
	lacquer.set_shader_parameter("timber",preload("res://materials/wood_table_001_diff_1k.jpg"))
	material_override = lacquer
	extra_cull_margin = 0.16
	_tool = null


func _tube(p: Vector3, top: float, bottom: float, length: float, tint: Color) -> void:
	var q := p - Y * length
	var sides := 36 if maxf(top,bottom) > 0.017 else 20
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var u := Vector3(cos(a), 0.0, sin(a))
		var v := Vector3(cos(b), 0.0, sin(b))
		var slope := Y * (bottom - top) / length
		var first := (u + slope).normalized()
		var second := (v + slope).normalized()
		_tool.set_normal(first)
		_tool.set_color(tint)
		_tool.add_vertex(p + u * top)
		_tool.add_vertex(q + u * bottom)
		_tool.set_normal(second)
		_tool.add_vertex(q + v * bottom)
		_tool.set_normal(first)
		_tool.add_vertex(p + u * top)
		_tool.set_normal(second)
		_tool.add_vertex(q + v * bottom)
		_tool.add_vertex(p + v * top)
		_tool.set_color(HOLLOW)
		_tool.set_normal(-Y)
		_tool.add_vertex(q)
		_tool.add_vertex(q + v * bottom)
		_tool.add_vertex(q + u * bottom)



func ring(phase: float, force: float) -> void:
	material_override.set_shader_parameter("toss",Vector2(phase,force))
