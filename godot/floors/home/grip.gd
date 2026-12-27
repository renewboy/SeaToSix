extends Node3D
## Origin lies between the opposing thumb and index pads.
const HAND := preload("res://floors/home/models/Pinch.scn")
const SKIN := preload("res://floors/home/grip.gdshader")
const GRAIN := preload("res://materials/white_plaster_rough_01_diff_1k.jpg")
const COTTON := preload("res://materials/cotton_jersey_diff_1k.jpg")
# Tripo surface IDs. The nail and all skin patches on a digit share the
# same hinges. At the webs the weights depend only on the rest position.
const DIGITS := [
	[5,6,17,45,57,58,60], # Index
	[4,13,15,41,49,64], # Middle
	[11,19,36,38,54], # Ring
	[0,34,62,70], # Little
	[12,14,26,66,67], # Thumb
	[2,7,35,52] # Web
]
var layers: Array[ShaderMaterial] = []
var _pads: Array[ShaderMaterial] = []
var _forearms: Array[ShaderMaterial] = []
var _sleeves: Array[ShaderMaterial] = []
var sign_x := 1.
var pressure := .78
const CONTACT_AXIS := Vector3(-.665,.67,-.331)
var surface_normal := CONTACT_AXIS.normalized()
var _response := 1.
var _touching := false
var _was_on_cloth := false


func contact(across: Vector3, along: Vector3) -> void:
	var n := across.cross(along)
	if n.length_squared()<1.e-14:
		return
	n = basis.transposed()*n.normalized()
	var axis := CONTACT_AXIS.normalized()
	if n.dot(axis)<0.:
		n = -n
	# Only the soft pads follow the sheet normal. The metacarpals and
	# the wrist remain stable while folds travel underneath the fingers.
	n = axis.slerp(n,minf(1.,.80/maxf(.001,axis.angle_to(n))))
	surface_normal = surface_normal.slerp(n,_response) if _was_on_cloth else n
	_touching = true
	for mat in _pads:
		mat.set_shader_parameter("pad_axis",surface_normal)


func build(side: float) -> void:
	sign_x = side
	var form := HAND.instantiate() as Node3D
	add_child(form)
	for part: MeshInstance3D in form.find_children("*","MeshInstance3D",true,false):
		var id := String(part.name).get_slice("_",2).to_int()
		var shade := ShaderMaterial.new()
		shade.shader = SKIN
		shade.set_shader_parameter("pigment",part.mesh.surface_get_material(0).albedo_texture)
		shade.set_shader_parameter("pores",GRAIN)
		shade.set_shader_parameter("jersey",COTTON)
		if part.get_aabb().end.x>.012:
			_forearms.append(shade)
		if part.get_aabb().end.x>.304:
			_sleeves.append(shade)
		for i in DIGITS.size():
			if id in DIGITS[i]:
				shade.set_shader_parameter("digit",i+1)
				if i==0 or i==4:
					_pads.append(shade)
				break
		shade.set_shader_parameter("nail",id in [26,45,49,54])
		layers.append(shade)
		part.material_override = shade
		part.extra_cull_margin = 1.0


func place(p: Vector3, elbow: Vector3, dt: float, squeeze: float, youth: float, roll: float) -> void:
	position = p
	pressure = lerpf(pressure,squeeze,1.-exp(-dt*13.))
	_was_on_cloth = _touching and dt>0.
	_touching = false
	_response = 1.-exp(-dt*17.)
	# This pole is a direction, never a scale. A pinched hand extends a
	# little above the forearm, except where the other palm comes to rest.
	var pole := (elbow-p).normalized()
	var lift := smoothstep(1.154,1.298,p.y)*(1.-smoothstep(2.175,2.47,p.z))*(1.-youth)
	pole.x += sign_x*(.128+.705*lift)*(1.-youth)
	pole.y -= .11*(1.-youth)
	var x := pole.normalized()
	var up := Vector3.UP.slide(x).normalized()
	var z := x.cross(up)
	var twist := (roll-.35+.22*(pressure-.81))*sign_x
	var palm := Basis(x,up,z).rotated(x,twist)
	basis = Basis(palm.x,palm.y,palm.z*sign_x)
	# The forearm follows the palm at rest and flexes as the hem rises.
	# The mesh and the cuff projection use one wrist-to-elbow vector.
	var lower := Vector3(1.,-.095,.035).lerp(Vector3(1.,-.287,.095),youth).normalized()
	var length_m := lerpf(.248,.187,youth)
	var segment := Vector4(lower.x,lower.y,lower.z,length_m)
	for mat in _forearms:
		mat.set_shader_parameter("lower_arm",segment)
	var size := .332*(1.-.197*youth)
	var motion := Vector3(size,pressure,youth)
	for mat in layers:
		mat.set_shader_parameter("pose",motion)
	# The shoulder of the shirt returns towards the near plane after the
	# upper arm. Only the loose fabric beyond its hem meets the side plane.
	var camera := get_viewport().get_camera_3d()
	if not camera or _sleeves.is_empty() or p.z<0.:
		return
	var frame := camera.global_transform
	var extent := get_viewport().get_visible_rect().size
	var half_width := tan(deg_to_rad(camera.fov*.5))*extent.aspect()
	var outside := (frame.basis.x*sign_x+frame.basis.z*half_width).normalized()
	var tangent := global_basis.transposed()*outside
	var wrist := Vector3(.4861*(1.-.096*youth),.0815*(1.+.021*youth),-.1005*(1.+.059*youth))*size
	var upper := Vector3(.77,-.58,.29).normalized()
	var shoulder := wrist+length_m*(.11*Vector3.RIGHT+.89*lower+.98*upper)
	var allowance := .086-outside.dot(to_global(shoulder)-frame.origin)
	var spread := tangent*maxf(0.,allowance)
	for mat in _sleeves:
		mat.set_shader_parameter("yoke",spread)
