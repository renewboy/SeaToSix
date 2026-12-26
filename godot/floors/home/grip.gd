extends Node3D
## Origin lies between the opposing thumb and index pads.
const HAND := preload("res://floors/home/models/Pinch.scn")
const SKIN := preload("res://floors/home/grip.gdshader")
const GRAIN := preload("res://materials/white_plaster_rough_01_diff_1k.jpg")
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
var sign_x := 1.
var pressure := .78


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
		for i in DIGITS.size():
			if id in DIGITS[i]:
				shade.set_shader_parameter("digit",i+1)
				break
		shade.set_shader_parameter("nail",id in [26,45,49,54])
		layers.append(shade)
		part.material_override = shade
		part.extra_cull_margin = 1.0


func place(p: Vector3, elbow: Vector3, dt: float, squeeze: float, youth: float, roll: float) -> void:
	position = p
	pressure = lerpf(pressure,squeeze,1.-exp(-dt*13.))
	# The elbow sets the direction only. The forearm keeps its length as
	# the cloth moves past the mattress and the camera leans forward.
	var pole := (elbow-p).normalized()
	# An upward throw from a partly folded sheet opens the elbows until
	# both wrists are back over the near edge.
	var lift := smoothstep(1.154,1.298,p.y)*(1.-smoothstep(2.175,2.47,p.z))
	pole.x += sign_x*(.128+.705*lift)
	pole.y -= .11
	var x := pole.normalized()
	var up := Vector3.UP.slide(x).normalized()
	var z := x.cross(up)
	var twist := (roll-.35+.22*(pressure-.81))*sign_x
	var palm := Basis(x,up,z).rotated(x,twist)
	basis = Basis(palm.x,palm.y,palm.z*sign_x)
	var size := .332*(1.-.21*youth)
	var motion := Vector3(size,pressure,youth)
	for mat in layers:
		mat.set_shader_parameter("pose",motion)
