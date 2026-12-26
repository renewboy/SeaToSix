extends RefCounted
## The alley and the shop stand at different origins on the same bay. Move
## through an identical view of the lighthouse in both coordinate systems.
const SHADER := preload("res://travel/shore.gdshader")
const SECONDS := 5.45
const JOIN := .56
const PIER := Vector3(2.3,4.8,-70.3)
var shop: Transform3D
var shop_fov: float
var street_fov: float
var homeward := false


func begin(a: Node,b: Node,mat: ShaderMaterial) -> void:
	homeward = b.has_method("_frame")
	var landing: Node = a if homeward else b
	var breeze: Node = b if homeward else a
	street_fov = breeze.scenery.lens.angle
	if homeward:
		breeze.clock = landing.clock+landing.coast_offset
		breeze._frame(0.)
	shop = landing.lens.transform
	shop_fov = landing.lens.angle
	mat.set_shader_parameter("outbound",not homeward)


func sample(a: Node,b: Node,mat: ShaderMaterial,u: float) -> void:
	var v := 1.-u if homeward else u
	var landing: Node = a if homeward else b
	var breeze: Node = b if homeward else a
	var alley: Camera3D = breeze.scenery.lens
	var street: Camera3D = landing.lens
	var half := clampf(v/JOIN,0.,1.)
	var fall := smoothstep(0.,1.,half)
	var release := smoothstep(0.,.58,half)
	var frame := Vector2(1600,900)+2.*Vector2(breeze.margin)
	mat.set_shader_parameter("linen_motion",Vector4(70.*release,-frame.y*1.43*release,1.+1.08*release,1.))
	var aim := Basis.from_euler(Vector3(deg_to_rad(-5.4),0,0))
	alley.position = alley.position.bezier_interpolate(Vector3(-.2,12.6,-4.),Vector3(.22,10.,-43.),PIER,fall)
	alley.basis = alley.basis.slerp(aim,smoothstep(.015,.83,half))
	alley.angle=street_fov+9.*sin(fall*PI)
	alley.force_update_transform()
	var seam: Transform3D = landing.coast.transform*Transform3D(aim,PIER)
	var q := smoothstep(JOIN,1.,v)
	var eye := seam.origin.bezier_interpolate(Vector3(9.3,4.08,4.56),Vector3(3.51,1.82,6.93),shop.origin,q)
	var target := (seam.origin-seam.basis.z*9.).bezier_interpolate(Vector3(7.,3.22,-.33),Vector3(2.2,1.45,.3),shop.origin-shop.basis.z*5.8,q)
	street.look_at_from_position(eye,target)
	street.angle=lerpf(52.,shop_fov,q)
	street.force_update_transform()
	if not homeward:
		landing.coast.pose(breeze.clock,.0)
		landing.harbour_clock=breeze.clock
	if v>.999:
		street.transform=shop
		street.angle=shop_fov


func finish(a: Node,b: Node) -> void:
	var landing: Node = a if homeward else b
	var breeze: Node = b if homeward else a
	landing.lens.transform=shop
	landing.lens.angle=shop_fov
	breeze.scenery.lens.angle=street_fov
	breeze.scenery.pose(breeze.clock,breeze.drift,breeze.splash)
