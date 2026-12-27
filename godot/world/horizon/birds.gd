extends MultiMeshInstance3D

const Forms := preload("res://world/horizon/forms.gd")
const FEATHERS := preload("res://world/horizon/wings.gdshader")
const WHITE := Color("fffdf1")
# Orbit centre, radii, phase, angular velocity, scale.
const ROUTES := [
	[Vector3(6.6, 26.4, -23.0), Vector2(10.0, 9.0), 4.2, 0.219, 1.05],
	[Vector3(-9.75, 28.24, -23.0), Vector2(10.9, 8.7), 2.08, 0.241, 0.91],
	[Vector3(-1.0, 40.0, -47.0), Vector2(14.0, 12.0), 0.29, -0.169, 1.1],
	[Vector3(-0.6, 39.0, -47.0), Vector2(14.0, 12.0), 0.58, -0.174, 0.97],
	[Vector3(-0.6, 38.0, -49.0), Vector2(14.0, 12.0), 1.2, -0.178, 1.04],
	[Vector3(-0.5, 13.8, -94.0), Vector2(9.5, 7.0), 3.28, 0.37, 1.0],
	[Vector3(1.0, 12.7, -88.0), Vector2(11.0, 9.0), 5.33, 0.32, 1.0],
	[Vector3(6.9, 22.8, -78.0), Vector2(8.9, 11.0), 0.93, 0.219, 1.14],
	[Vector3(8.9, 20.7, -81.0), Vector2(9.0, 10.6), 0.74, 0.219, 1.09],
]

var _paint := ShaderMaterial.new()
static var _feathers: ImageTexture
static var _shape: ArrayMesh


func setup() -> void:
	_paint.shader = FEATHERS
	if not _feathers:
		_feathers = _flight_feathers()
		_shape = _gull()
	_paint.set_shader_parameter("plumage",_feathers)
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.use_colors = true
	flock.mesh = _shape
	flock.instance_count = ROUTES.size()
	multimesh = flock
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-25, 5, -108), Vector3(50, 48, 106))
	for i in ROUTES.size():
		flock.set_instance_color(i, Color.WHITE)
		flock.set_instance_custom_data(i, Color(i * 1.73, 14.1 + 1.4 * sin(3.2 * i + 0.9), 0.0, 1.0))


func pose(t: float, wind: float) -> void:
	_paint.set_shader_parameter("clock", t)
	_paint.set_shader_parameter("wind", wind)
	for i in ROUTES.size():
		var flight: Array = ROUTES[i]
		var radius: Vector2 = flight[1]
		var phase: float = flight[2] + flight[3] * t
		var climb := 0.92 * sin(phase * 2.1) + 0.33 * sin(i + 0.97 * t) + wind * 0.3
		var pos: Vector3 = flight[0] + Vector3(radius.x * sin(phase), climb, radius.y * cos(phase))
		var course := Vector2(radius.x * cos(phase), -radius.y * sin(phase)) * float(flight[3])
		var bank := signf(flight[3]) * (0.169 + 0.129 * cos(1.7 * phase)) + 0.098 * sin(t * 1.17 + i)
		var yaw := Basis.from_euler(Vector3(bank, -course.angle(), 0.07 * sin(2.1 * phase)))
		multimesh.set_instance_transform(i, Transform3D(yaw.scaled(Vector3.ONE * float(flight[4])), pos))


# A single pair of wings fills a few dozen pixels at the mouth of the lane.
# Bake overlapping primaries and the pale trailing tips once, filter in flight.
func _flight_feathers() -> ImageTexture:
	var image := Image.create(256,64,false,Image.FORMAT_RGB8)
	for y in image.get_height():
		var v := y/63.
		for x in image.get_width():
			var u := x/255.
			var rib := absf(fposmod(u*17.0-1.54*v*u*u,1.)-.5)*2.
			var row := smoothstep(.41,.47,v-.087*(1.-rib*rib))
			var edge := smoothstep(.83,.90,v+.083*rib*rib)
			var mantle := WHITE.lerp(Color("b1c3d5"),.22+.63*row)
			var charcoal := smoothstep(.845,.87,u+.123*(v-.35))
			var feather := mantle.lerp(Color("394969"),charcoal)
			feather = feather.lerp(WHITE,edge*(.91-.48*charcoal))
			image.set_pixel(x,y,feather.darkened(row*pow(rib,6.)*.17))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _gull() -> ArrayMesh:
	var bird := Forms.new()
	# Sections run from the tail through the breast and neck to the bill.
	var last: Array[Vector3]
	for step in [
			[-0.253, 0.012, 0.017, 0.022], [-0.132, 0.026, 0.061, 0.059], [-0.038, 0.018, 0.071, 0.076],
			[0.069, 0.012, 0.078, 0.076], [0.142, 0.019, 0.061, 0.064], [0.195, 0.056, 0.049, 0.049],
			[0.227, 0.068, 0.054, 0.051], [0.263, 0.065, 0.041, 0.043], [0.276, 0.061, 0.023, 0.024]]:
		var section: Array[Vector3] = []
		for i in 12:
			var a := TAU * float(i) / 12.0
			section.append(Vector3(step[0], step[1] + step[2] * cos(a), step[3] * sin(a)))
		if not last.is_empty():
			for i in 12:
				bird.quad(last[i - 1], last[i], section[i], section[i - 1], WHITE)
		last = section
	bird.post(Vector3(0.271, 0.063, 0.0), Vector3(0.362, 0.047, 0.0), 0.021, 0.006, Color("f2ab4b"), 7)
	for sign_value in [-1.0, 1.0]:
		var side: float = sign_value
		var eye := Vector3(0.238, 0.075, 0.046 * side)
		bird.post(eye, eye + Vector3(0, 0, 0.006 * side), 0.009, 0.007, Color("384859"), 7)
		bird.quad(Vector3(-0.147, 0.015, 0), Vector3(-0.164, 0.016, 0.039 * side),
			Vector3(-0.367, 0.036, 0.099 * side), Vector3(-0.353, 0.035, 0.0), WHITE)
		bird.zone = 1.0
		_wing(bird, side)
		bird.zone = 0.0
	return bird.mesh()


func _wing(bird: RefCounted, side: float) -> void:
	# The forearm sweeps forward at the wrist, then the primaries sweep back.
	var last: Array[Vector3]
	for i in range(39):
		var u := float(i) / 38.0
		var wrist := smoothstep(0.44, 0.72, u)
		var tip := smoothstep(0.68, 1.0, u)
		var span := 0.034 + 0.731 * u
		var lead := 0.093 + 0.094 * sin(PI * u) - 0.283 * pow(u, 3.34)
		var width := (0.216 - 0.071 * wrist) * (1.0 - pow(u, 3.7)) + 0.006
		var section: Array[Vector3] = []
		for j in range(7):
			var chord := float(j) / 6.0
			var feather := 0.024 * sin(PI * 13.0 * u) * tip * chord * chord
			var y := 0.039 + 0.112 * sin(PI * u) - 0.052 * tip + 0.025 * sin(PI * chord)
			section.append(Vector3(lead - width * chord + feather, y, span * side))
		if not last.is_empty():
			for j in 6:
				bird.quad(last[j], last[j + 1], section[j + 1], section[j], WHITE)
		last = section
