extends RefCounted
## Follow the light caught on the hem through the open window and down to the shop.
const SHADER := preload("res://travel/return.gdshader")
const SECONDS := 4.08
const EXIT := .536
const WINDOW := Vector3(-1.223,1.471,-.304)
var progress := 0.
var tide := preload("res://travel/undertow.gd").new()
var _source: Transform3D
var _street: Transform3D
var _from_angle: float
var _to_angle: float
var _light: float
var _ember: OmniLight3D


func begin(a: Node, b: Node, mat: ShaderMaterial) -> void:
	_source = a.lens.transform
	_street = b.lens.transform
	_from_angle = a.lens.angle
	_to_angle = b.lens.angle
	mat.set_shader_parameter("stitch",a.thread_point())
	mat.set_shader_parameter("handover",EXIT)
	_light = b.sparkle.light_energy
	_ember = a.fill_at(a.cloth_at(a.THREAD)+Vector3.UP*.035,Color("ffcc72"),0.,.4)


func sample(a: Node, b: Node, mat: ShaderMaterial, u: float) -> void:
	u = tide.sample(mat,u,a.get_viewport())
	progress = u
	mat.set_shader_parameter("progress",u)
	a.departure = smoothstep(0.,.144,u)
	var flicker := smoothstep(0.,.05,u)*(1.-smoothstep(.1,.18,u))
	var lift := smoothstep(.062,.178,u)
	_ember.position = (a.cloth_at(a.THREAD)+Vector3.UP*.035).lerp(Vector3(-.39,1.486,1.37),lift)
	_ember.light_energy = .47*flicker
	var lean := smoothstep(.06,.441,u)
	var reach := smoothstep(.114,.615,u)
	var origin: Vector3 = a.room.position
	var eye := _source.origin+(origin+WINDOW-_source.origin)*Vector3(lean,lean,reach*1.178)
	eye.y += .143*sin(PI*lean)
	var start := _source.origin-_source.basis.z
	var look := start.lerp(origin+WINDOW+Vector3(0.,-.06,-.358),smoothstep(.061,.353,u))
	look += Vector3(.032,-.088,-1.2)*smoothstep(.30,.523,u)
	a.lens.look_at_from_position(eye,look)
	a.lens.angle = lerpf(_from_angle,_to_angle,smoothstep(.18,.487,u))
	a.lens.force_update_transform()
	# The harbour is in local coordinates in both worlds. Use exactly the same
	# viewing rays on the two sides of the open sash.
	var over_bay: Transform3D = b.coast.transform*a.bay.transform.affine_inverse()*a.lens.transform
	var down := smoothstep(EXIT,.963,u)
	var swing := smoothstep(EXIT,.696,u)
	var settle := smoothstep(.721,.988,u)
	var position := over_bay.origin.lerp(_street.origin,down)
	position.x = lerpf(lerpf(over_bay.origin.x,5.22,swing),_street.origin.x,settle)
	position.z -= .68*sin(down*PI)
	var gaze := over_bay.basis.slerp(_street.basis,settle)
	var crane := smoothstep(.588,.853,u)*(1.-smoothstep(.853,.988,u))
	gaze = gaze*Basis(Vector3.RIGHT,-.027*sin(PI*down)+.095*crane)
	b.lens.transform = Transform3D(gaze,position)
	b.lens.angle = _to_angle-7.8*crane
	b.lens.force_update_transform()
	b.coast_offset = a.clock
	b.coast.pose(b.coast_offset,lerpf(.21,.19,down))
	var meet := smoothstep(.937,.994,u)
	b.current.visible = meet>0.
	b.pearl.visible = meet>0.
	b.gleam.visible = meet>0.
	b.glow.set_shader_parameter("reveal",meet)
	b.sparkle.light_energy = _light*meet
	# First touch the exposed bamboo tip, then run along the pole to the pearl.
	if u>=.79:
		mat.set_shader_parameter("tip",b.at(Vector3(6.41,3.683,1.085)))
		mat.set_shader_parameter("knot",b.at(b.pearl.position))
	if u>=1.:
		b.lens.transform = _street


func finish(a: Node, b: Node) -> void:
	tide.finish()
	a.lens.transform = _source
	a.lens.angle = _from_angle
	a.departure = 0.
	_ember.queue_free()
	b.lens.transform = _street
	b.lens.angle = _to_angle
	b.tick(0.)
