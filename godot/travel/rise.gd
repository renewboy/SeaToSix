extends RefCounted
## Rise past the bamboo and brush the hem of the first sheet. The foreground
## camera sees the same animated mesh and cloth fibres throughout the move.
const SHADER := preload("res://travel/rise.gdshader")
const SECONDS := 3.85
const DETAIL := Vector2i(2560,1440)
const Stage := preload("res://shared/stage.gd")
var _origin: Transform3D
var _fov: float
var _cloth: Camera3D
var _rest: Vector3
var _ink_extent: Vector2i
var _ink_canvas: Transform2D
var _window: Vector2i


func begin(a: Node, b: Node, _mat: ShaderMaterial) -> void:
	_origin = a.lens.transform
	_fov = a.lens.angle
	_cloth = b.laundry.get_camera_3d()
	_rest = _cloth.position
	# Keep the scales legible when the fish fill the fabric close-up.
	_window = b.get_window().size
	_ink_extent = b.ink.size
	_ink_canvas = b.ink.canvas_transform
	if _ink_extent.x < DETAIL.x and not Stage.portable():
		b.ink.size = DETAIL
		b.ink.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE*(DETAIL.x/1600.))


func sample(a: Node, b: Node, _mat: ShaderMaterial, u: float) -> void:
	var lift := smoothstep(0.,.65,u)
	var eye := _origin.origin.bezier_interpolate(Vector3(3.85,3.30,4.59),
			Vector3(4.9,4.1,2.4),Vector3(5.6,5.5,1.71),lift)
	var aim := Vector3(4.57,3.09,.53).bezier_interpolate(Vector3(5.31,3.81,1.29),
			Vector3(5.67,4.13,.94),Vector3(5.86,6.48,.13),lift)
	a.lens.look_at_from_position(eye,aim)
	a.lens.angle = _fov+5.4*lift
	var street: Camera3D = b.scenery.lens
	var settle := smoothstep(.32,1.,u)
	street.position += Vector3(-1.68,-2.86,-.78)*(1.-settle)
	street.rotation_degrees += Vector3(12.,21.,-2.6)*(1.-settle)
	var frame := Vector2(1600.,900.)+2.*Vector2(b.margin)
	var approach := smoothstep(.055,.49,u)
	var reveal := smoothstep(.45,1.,u)
	var peak := 5.05*maxf(frame.x/1600.,frame.y/900.)
	var zoom := lerpf(1.81,peak,approach)
	zoom = 1./lerpf(1./zoom,1.,reveal)
	var center: Vector2 = b.sheets[0].point(Vector2(.5,.51))
	var track := Vector2(center.x+23.,800.+frame.y*.31).lerp(center,smoothstep(.045,.5,u))
	track = track.lerp(Vector2(800.,450.),reveal)
	_cloth.position = Vector3(.01*track.x,-.01*track.y,_rest.z)
	_cloth.size = .01*frame.y/zoom
	if u >= 1.:
		_restore_linen(b)


func _restore_linen(b: Node) -> void:
	_cloth.position = _rest
	_cloth.size = (900.+b.margin.y*2.)*.01
	if b.get_window().size == _window and b.ink.size != _ink_extent:
		b.ink.size = _ink_extent
		b.ink.canvas_transform = _ink_canvas


func finish(a: Node, b: Node) -> void:
	a.lens.transform = _origin
	a.lens.angle = _fov
	_restore_linen(b)
	b.scenery.pose(b.clock,b.drift,b.splash)
