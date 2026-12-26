extends RefCounted

const SHADER := preload("res://travel/door.gdshader")
const SECONDS := 4.12
const Shell := preload("res://floors/echo/shell.gd")

var _start: Transform3D
var _end: Transform3D
var _wide: float
var _normal: float
var _opening: float
var _glow: float
var _doorway: MeshInstance3D
var _room := ShaderMaterial.new()
var _lining: MeshInstance3D
static var _lining_mesh: ArrayMesh


func begin(a: Node, b: Node, _mat: ShaderMaterial) -> void:
	_start = a.gallery._house.global_transform.affine_inverse() * a.lens.global_transform
	_end = b.lens.global_transform
	_wide = a.lens.angle
	_normal = b.lens.angle
	_opening = a.gallery._house._hinge.rotation.y
	_glow = a.gallery._lantern.material_override.get_shader_parameter("gain")
	prepare_vault(a.gallery)
	_lining = MeshInstance3D.new()
	_lining.mesh = _lining_mesh
	_lining.material_override = a.gallery._lines
	_lining.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.gallery.add_child(_lining)
	_room.shader = preload("res://travel/door_room.gdshader")
	_room.set_shader_parameter("room",b.get_viewport().get_texture())
	for mesh in a.gallery._house.get_children():
		if mesh is MeshInstance3D and mesh.material_override == a.gallery._house._dye:
			_doorway = mesh
			_doorway.material_overlay = _room


func sample(a: Node, b: Node, _mat: ShaderMaterial, u: float) -> void:
	var home: Node3D = a.gallery._house
	var turn := smoothstep(.19,.54,u)
	var align := smoothstep(.385,.605,u)
	var depth := _start.origin.z*exp(-8.0*u*u)-1.42*smoothstep(.36,.926,u)
	var center := Vector3(.036,.016,0.)
	var eye := center + (_start.origin-center)*(depth/_start.origin.z)
	eye.z = maxf(-.78,eye.z)
	eye.x = lerpf(eye.x,center.x,align)
	eye.y = lerpf(eye.y,center.y,align)
	var bank := -.126*sin(PI*smoothstep(.051,.502,u))
	var axis := _start.basis.slerp(Basis.IDENTITY,align)*Basis(Vector3.BACK,bank)
	var camera := Transform3D(axis,eye)
	home._hinge.rotation.y = lerpf(_opening,1.533,turn)
	a.gallery._lantern.material_override.set_shader_parameter("gain",_glow*(1.-smoothstep(.18,.61,u)))
	a.lens.global_transform = home.global_transform * camera
	a.lens.angle = lerpf(_wide,32.,align)
	# The end of the stair and the writing room use a common door plane.
	# The same focal length and eye distance carry the view through the opening.
	var enter := smoothstep(.59,.956,u)
	var room_eye: Vector3 = b.room.global_position + Vector3(-.63,1.49,4.45+.55*depth)
	b.lens.global_transform = Transform3D(Basis(Vector3.BACK,axis.get_euler().z).slerp(_end.basis,enter),
		room_eye.lerp(_end.origin,enter))
	b.lens.angle = lerpf(a.lens.angle,_normal,enter)
	_room.set_shader_parameter("progress",u)
	if u >= .956:
		b.lens.global_transform = _end
		b.lens.angle = _normal


func finish(a: Node, b: Node) -> void:
	if is_instance_valid(_lining):
		_lining.free()
	_doorway.material_overlay = null
	b.lens.global_transform = _end
	b.lens.angle = _normal
	a.gallery._house._hinge.rotation.y = _opening
	a.gallery._lantern.material_override.set_shader_parameter("gain",_glow)
	a.lens.global_transform = a.gallery._house.global_transform * _start
	a.lens.angle = _wide


# Bridge the well between consecutive turns, behind the exposed edges of the steps.
static func prepare_vault(gallery: Node3D) -> void:
	if _lining_mesh:
		return
	var shell := Shell.new()
	const COUNT := 378
	const BANDS := 8
	var stride := (Shell.END+1.52)/COUNT
	var outer := exp(TAU*Shell.SPREAD)*1.035
	for i in COUNT:
		var s := -1.52 + i*stride
		shell.station = float(i)/COUNT
		var a := Shell.spiral(s,1.018,1.33)
		var b := Shell.spiral(s+TAU,outer-.022,2.19)
		var side := (a-Shell.ray(Shell.CENTER,5.3*exp(.128*s)+1.33)).normalized()
		var c := Shell.spiral(s+stride,1.018,1.33)
		var d := Shell.spiral(s+stride+TAU,outer-.022,2.19)
		var axis := (c-Shell.ray(Shell.CENTER,5.3*exp(.128*(s+stride))+1.33)).normalized()
		var prev := a
		var next := c
		for j in range(1,BANDS+1):
			var w := float(j)/BANDS
			var p := a.lerp(b,w) + side*(.62*sin(w*PI))
			var q := c.lerp(d,w) + axis*(.62*sin(w*PI))
			shell.panel(prev,p,q,next,Shell.BASE.lerp(Shell.WALL,w))
			if j in [1,3,7]:
				shell.line(p,q,.009,Shell.CHALK)
			if i%12==0:
				shell.line(prev,p,.007,Shell.CHALK)
			prev = p
			next = q
	# A fluted half-vault ties the last riser to the underside of the landing.
	var house: Transform3D = gallery._house.transform
	var center := house*Vector3(0,-1.53,.543)
	var last := house*Vector3(1.54,-1.53,.20)
	for i in range(1,85):
		var t := PI*float(i)/84.
		var edge := house*Vector3(1.54*cos(t),-1.53-.8*sin(t),.20+.395*sin(t))
		shell.panel(center,last,edge,center+Vector3.UP*.002,Shell.BASE)
		for r in [.91,1.]:
			shell.line(center.lerp(last,r),center.lerp(edge,r),.012,Shell.CHALK)
		if i%6==0:
			shell.line(center,edge,.01,Shell.CHALK)
		last = edge
	_lining_mesh = shell.bake()
