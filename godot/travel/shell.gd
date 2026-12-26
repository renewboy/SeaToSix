extends RefCounted

const SHADER := preload("res://travel/shell.gdshader")
const SECONDS := 3.84
const SURFACE := Vector3(0.,.084,0.)
const FOCUS := Vector3(.060,0.,.016)

var _start: Transform3D
var _end: Transform3D
var _focal: float
var _wide: float
var _flash: float
var _tide: float
var _surface: MeshInstance3D
var _water := ShaderMaterial.new()


func begin(a: Node, b: Node, _mat: ShaderMaterial) -> void:
	_start = a.lens.global_transform
	_end = b.lens.global_transform
	_focal = a.lens.angle
	_wide = b.lens.angle
	_flash = b.gallery._lines.get_shader_parameter("flash")
	_tide = b.gallery._lines.get_shader_parameter("tide")
	_water.shader = preload("res://travel/shell_water.gdshader")
	_water.set_shader_parameter("ripples",a.SPECTRUM)
	_water.set_shader_parameter("stair",b.get_viewport().get_texture())
	for item in a._table.get_children():
		if item is MeshInstance3D and item.material_override == a._broth[1]:
			_surface = item
			_surface.material_overlay = _water


func sample(a: Node, b: Node, _mat: ShaderMaterial, u: float) -> void:
	var water: Vector3 = a.HOME + a.BASIN + SURFACE
	var push := smoothstep(0.,.688,u)
	var eye := (_start.origin-water).bezier_interpolate(
		Vector3(.001,.47,.43),Vector3(.093,.257,.064),FOCUS+Vector3(0,.044,.013),push)
	var target: Vector3 = (a.HOME+a.AIM[a.SUNSET]-water).lerp(FOCUS,smoothstep(0.,.482,u))
	a.lens.global_position = water+eye
	a.lens.look_at(water+target)
	a.lens.angle = lerpf(_focal,49.,push)
	if u == 0.:
		a.lens.global_transform = _start
	_water.set_shader_parameter("progress",u)
	_water.set_shader_parameter("clock",a.clock)

	# The lamp appears in the ripples before the nearer balustrade enters the frame.
	var settle := smoothstep(.399,.956,u)
	var gleam := 1.-smoothstep(.45,.89,u)
	b.gallery._lines.set_shader_parameter("flash",_flash+1.08*gleam)
	b.gallery._lines.set_shader_parameter("tide",_tide+.246*gleam)
	var foot := _end.origin+Vector3(-.184,-.431,.777)
	var lamp: Vector3 = b.gallery._house.global_position
	var up := Basis.looking_at(foot.direction_to(lamp)).rotated(foot.direction_to(lamp),-.198)
	b.lens.global_transform = Transform3D(up.slerp(_end.basis,settle),foot.lerp(_end.origin,settle))
	b.lens.angle = lerpf(65.,_wide,settle)
	if u >= .956:
		b.lens.global_transform = _end
		b.lens.angle = _wide


func finish(a: Node, b: Node) -> void:
	_surface.material_overlay = null
	b.gallery._lines.set_shader_parameter("flash",_flash)
	b.gallery._lines.set_shader_parameter("tide",_tide)
	b.lens.global_transform = _end
	b.lens.angle = _wide
	a.lens.global_transform = _start
	a.lens.angle = _focal
