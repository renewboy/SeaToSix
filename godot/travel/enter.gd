extends RefCounted
## Fly through the open casements of the west balcony. The kitchen is drawn
## behind the real rails, flowers, glass and voile in the alley depth buffer.
const SHADER := preload("res://travel/enter.gdshader")
const WINDOW := preload("res://travel/window.gdshader")
const Surface := preload("res://world/details/quay_mesh.gd")
const VOILE := preload("res://world/architecture/voile.gdshader")
const SECONDS := 4.5
const OPENING := Vector3(-5.2,10.26,-2.575)
var _cupboard: MeshInstance3D
var _portal: MeshInstance3D
var _scene := ShaderMaterial.new()
var _curtain: MeshInstance3D
var _rest: Basis
var _clock: float
var _near: float
var _arrival: Transform3D
var _fov: float
var _struck := false
var _whale := MeshInstance3D.new()
var _hide := ShaderMaterial.new()
const STRIKE := .71
# Tip of the far fluke at the zero of the tail beat, in mesh units.
const TIP := Vector3(-988.1,94.91,127.77)


func begin(a: Node, b: Node, _mat: ShaderMaterial) -> void:
	var lens: Camera3D = a.scenery.lens
	_clock = b.clock
	_near = lens.near
	_arrival = b.lens.transform
	_fov = b.lens.angle
	for child in a.scenery.houses.get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and child.material_override.shader == VOILE:
			_curtain = child
			_rest = _curtain.basis
			break
	_portal = MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.85,1.92)
	_portal.mesh = mesh
	_portal.position = Vector3(-5.85,10.32,-2.5)
	_portal.rotation.y = PI*.5
	_portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.shader = WINDOW
	_scene.set_shader_parameter("room",b.get_viewport().get_texture())
	_portal.material_override = _scene
	a.scenery.view.add_child(_portal)
	# A low sideboard supports the counter beyond the normal close-up.
	_cupboard = MeshInstance3D.new()
	var wood := Surface.new()
	wood.box(Vector3(0,-.465,.03),Vector3(2.41,.83,.99),Color("71442d"))
	for i in range(-2,3):
		var p := Vector3(i*.471,-.166,.538)
		wood.box(p,Vector3(.461,.205,.026),Color("bc8758"))
		wood.box(p+Vector3.BACK*.014,Vector3(.433,.173,.007),Color("9e6534"))
		wood.disk(p+Vector3.BACK*.018,Vector3.BACK,.009,.023,Color("733520"))
		wood.disk(p+Vector3.BACK*.041,Vector3.BACK,.017,.018,Color("d89350"))
	_cupboard.mesh = wood.bake()
	_cupboard.position = b.HOME
	_cupboard.material_override = b.style("wood",Color.WHITE,.521)
	b.add_child(_cupboard)
	_whale.mesh = preload("res://cast/humpback.res")
	_hide.shader = preload("res://cast/skin.gdshader")
	_hide.set_shader_parameter("pigment",preload("res://cast/grain.res"))
	_whale.material_override = _hide
	_whale.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(_whale)


func sample(a: Node, b: Node, mat: ShaderMaterial, u: float) -> void:
	var lens: Camera3D = a.scenery.lens
	b.clock = _clock+SECONDS*u
	b.tick(0.)
	_strike_handle(b,u,absf(a.course))
	var slide := smoothstep(0.,.36,u)
	var scale := 1.+.64*slide
	mat.set_shader_parameter("linen_motion",Vector4(893.*slide,(1240.+a.margin.y*2.71)*slide,scale,1.))
	if _curtain:
		var gust := smoothstep(.11,.58,u)
		# The curtain rod stays level while the loose lower edge blows in.
		var drape := _rest
		drape.y = _rest.y.lerp(Vector3(.5,.64,-.58),gust).normalized()
		_curtain.basis = drape
	var flight := smoothstep(.04,.84,u)
	var eye := lens.position.bezier_interpolate(Vector3(-.64,9.43,-1.92),
			OPENING+Vector3(2.97,.085,0.),OPENING+Vector3.LEFT*.5,flight)
	var aim := (OPENING+Vector3.LEFT*1.3).lerp(Vector3(-2.,10.24,-5.),1.-smoothstep(.0,.75,flight))
	var heading := Basis.looking_at(aim-eye)
	lens.basis = lens.basis.slerp(heading,smoothstep(.025,.41,u))
	lens.position = eye
	lens.near = lerpf(_near,.025,smoothstep(.45,.68,u))
	lens.force_update_transform()
	var inside := smoothstep(.53,1.,u)
	var offset := eye-OPENING
	var start := Vector3(-.24*offset.z,.55+.14*offset.y,1.21+.47*offset.x)
	var stop: Vector3 = _arrival.origin-b.HOME
	var location := start.bezier_interpolate(Vector3(.084,.534,1.105),
			Vector3(.017,.316,.958),stop,inside)
	var focus := Vector3(.025,.255,-.115).lerp(b.AIM[0],inside)
	var kitchen: Camera3D = b.lens
	kitchen.look_at_from_position(b.HOME+location,b.HOME+focus)
	kitchen.angle = lerpf(52.,_fov,smoothstep(.49,.94,u))
	var dims := Vector2(a.scenery.view.size)
	var center := Vector2(.5,.5)
	if u < .56:
		center = (lens.unproject_position(OPENING)/dims).lerp(center,smoothstep(.33,.56,u))
	_scene.set_shader_parameter("center",center)
	_scene.set_shader_parameter("daylight",smoothstep(.3,.69,u))
	_portal.visible = u < .82
	if u >= 1.:
		kitchen.transform = _arrival
		kitchen.angle = _fov


func _strike_handle(b: Node, u: float, force: float) -> void:
	# Aim at the underside of the handle, in the table camera's own world.
	# The pivot remains in the soup. The handle can only bounce above the rim.
	var time := (u-STRIKE)*SECONDS
	_whale.visible = u>.41 and u<.92
	if _whale.visible:
		var tip: Vector3 = b._spoon.to_global(Vector3(0,.025,.244))
		var approach := smoothstep(-.97,.0,time)
		var retreat := smoothstep(.0,.76,time)
		var offset := Vector3(-.67,-.051,.16)*(1.-approach)
		offset += Vector3(-.75,.14,.33)*retreat
		offset.y += .075*sin(PI*clampf(time/.65,0.,1.))
		var facing := Basis(Vector3.UP,PI-.23)*Basis(Vector3.RIGHT,.23)
		facing = Basis(Vector3.BACK,.21*sin(time*5.))*facing
		_whale.basis = facing.scaled(Vector3.ONE*.00065)
		_whale.position = tip+offset-_whale.basis*TIP
		_hide.set_shader_parameter("clock",time)
	if time<0.:
		return
	if not _struck:
		b.sound.point(b._grip())
		b.sound.cue(&"spoon")
		_struck = true
	var spring := absf(sin(time*7.8))*exp(-3.75*time)*(1.-smoothstep(.66,1.23,time))
	b._spoon.rotation.x -= (1.02+.52*force)*spring
	b._spoon.position.y += .026*spring


func finish(a: Node, b: Node) -> void:
	_whale.free()
	if _curtain:
		_curtain.basis = _rest
	_portal.free()
	_cupboard.free()
	a.scenery.lens.near = _near
	a.scenery.pose(a.clock,a.drift,a.splash)
	b.lens.transform = _arrival
	b.lens.angle = _fov
