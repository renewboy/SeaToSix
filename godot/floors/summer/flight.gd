extends Node3D
## A lifted cotton fish leaves the hem and follows the camera into the wall drawing.
const DURATION := 5.14
const X := Vector3.RIGHT
const Y := Vector3.UP
var _stage: Node
var _red: MeshInstance3D
var _drops: Array[MeshInstance3D] = []
var _start: Transform3D
var _angle := 0.
var _launch: Vector3
var _landing: Vector3
var _chimed := false


func begin(stage: Node, print_pos: Vector3) -> void:
	_stage = stage
	stage.room.add_child(self)
	_start = stage.lens.transform
	_angle = stage.lens.angle
	_launch = print_pos
	_landing = stage.room.global_position+stage._board_point(stage.SCHOOL[2])+Vector3(.102,0.,.024)
	_red = stage.swimmer(2,.19)
	_red.reparent(self)
	_red.hide()
	var bead := SphereMesh.new()
	bead.radius = 1.
	bead.height = 2.
	bead.radial_segments = 9
	bead.rings = 5
	var sheen := StandardMaterial3D.new()
	sheen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheen.albedo_color = Color("fff4bc")
	for i in 17:
		var dot := MeshInstance3D.new()
		dot.mesh = bead
		dot.material_override = sheen
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		dot.hide()
		_drops.append(dot)


func _lens(t: float) -> void:
	# Start parallel to the bicycle, climb past the eaves, then enter between
	# the two open shutters along the same axis as the view from upstairs.
	var origin: Vector3 = _stage.room.global_position
	var camera: Camera3D = _stage.lens
	var window: Transform3D = _stage.tokens.frame
	var lift := smoothstep(.17,3.49,t)
	var back := smoothstep(2.74,DURATION,t)
	var start := _start.origin-origin
	var eye := start.bezier_interpolate(start+Vector3(.03,2.56,.48),
		Vector3(1.78,1.94,-1.39),Vector3(1.351,1.99,-1.63),lift)
	eye.z = lerpf(eye.z,window.origin.z-origin.z,back)
	# Retain clearance from the bamboo rail until the lens is inside.
	var turn := smoothstep(3.70,DURATION,t)
	eye.x = lerpf(eye.x,window.origin.x-origin.x,turn)
	eye.y = lerpf(eye.y,window.origin.y-origin.y,turn)
	var first := start-_start.basis.z*5.
	var look := first.lerp(Vector3(1.49,1.48,-7.25),lift)
	look.y -= 3.05*sin(lift*PI)
	look = look.lerp(window.origin-origin-window.basis.z*4.32,turn)
	camera.look_at_from_position(origin+eye,origin+look)
	camera.angle = lerpf(_angle,39.,back)+6.*sin(PI*lift)
	camera.force_update_transform()


func _lead(t: float) -> Vector3:
	# Keep the travelling red fish in front of the lintel as it crosses.
	var cam: Camera3D = _stage.lens
	var across := smoothstep(.15,4.46,t)
	var u := .235*sin(TAU*across)+.685-.15*across
	var v := .41-.189*sin(PI*across*3.)+.032*sin(8.6*t)
	var point := Vector2(1600.*u,900.*v)
	var depth := 1.19-.74*smoothstep(1.56,3.10,t)*(1.-smoothstep(3.66,4.5,t))
	if t>3.67:
		# Round the window jamb before aiming at the paper. The destination
		# is initially far outside the lens and behind the window frame.
		var arc := smoothstep(3.67,5.04,t)
		var finish: Vector2 = _stage.at(_landing)
		finish = finish.clamp(Vector2(179,254),Vector2(610,618))
		point = point.lerp(finish,arc)
		point.y -= 68.*sin(PI*arc)
		depth = lerpf(depth,maxf(.26,-cam.to_local(_landing).z),smoothstep(4.29,5.08,t))
	var middle: Vector3 = cam.project_position(_stage.lens.pixel(point),depth)
	var depart := smoothstep(.0,.97,t)
	return (_launch+Y*.38*depart).lerp(middle,depart)


func fly(t: float) -> void:
	_lens(t)
	var lens: Camera3D = _stage.lens
	var turn := smoothstep(.35,.97,t)
	var land := smoothstep(3.74,5.07,t)
	var size := smoothstep(.0,.27,t)*(1.-smoothstep(4.86,5.13,t))
	var nose := _lead(t)
	var distance := maxf(.1,-lens.to_local(nose).z)
	_red.visible = size>.001
	if _red.visible:
		var angle := -.17+.37*sin(t*3.1)
		var bank := smoothstep(1.28,1.99,t)*(1.-smoothstep(4.23,4.89,t))
		var orientation := lens.global_basis*Basis(Vector3.BACK,angle)*Basis(Y,PI*bank)
		var span := lerpf(lerpf(.183,.103*distance,turn),.227,land)
		var pose := orientation.slerp(Basis.IDENTITY,smoothstep(4.6,5.05,t))
		_red.global_transform = Transform3D(pose.scaled(Vector3.ONE*maxf(.000001,size*span*.01)),nose)
		_red.material_override.set_shader_parameter("clock",t)
	for i in _drops.size():
		var delay := .049+.027*i
		var k := clampf(delay/.55,0.,1.)
		var r := size*smoothstep(delay,.65+delay,t)*(1.-k)*(.0028+.00191*sin(4.1*i+t))*distance
		var bead := _drops[i]
		bead.visible = r>.00018 and t<4.98
		if bead.visible:
			var ahead := _lead(t-delay)
			var spread := Vector2(.027*cos(11.*i+2.*t),.023*sin(3.4*i-t)-.031*k)
			bead.global_position = ahead+lens.global_basis*Vector3(spread.x,spread.y,0.)*k*distance
			bead.scale = Vector3.ONE*r
	if t>=3.43 and not _chimed:
		_chimed = true
		_stage.sound.point(Vector2(653,289))
		_stage.sound.cue(&"glint")
	if t>=DURATION:
		_stage.lens.transform = _stage.tokens.frame
		_stage.lens.angle = 39.
		_stage.lens.force_update_transform()
		hide()
