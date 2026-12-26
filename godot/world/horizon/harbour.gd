extends Node3D

const Forms := preload("res://world/horizon/forms.gd")
const GOUACHE := preload("res://world/horizon/harbour.gdshader")
const CREAM := Color("fff1ca")
const OXIDE := Color("c0452e")
const NAVY := Color("193452")

# Horizontal wave vectors in rad/m, angular speed, displacement in metres.
const TRAINS := [
	Vector4(0.082, 0.286, 1.71, 0.175), Vector4(-0.226, 0.464, 2.249, 0.123),
	Vector4(0.341, 0.601, 2.603, 0.092), Vector4(-0.503, 0.799, 3.043, 0.045),
	Vector4(0.683, 0.754, 3.157, 0.037), Vector4(0.197, 1.252, 3.526, 0.029),
]
var _canvas := ShaderMaterial.new()
var _cutter: MeshInstance3D
var _waves: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func setup(waves: ShaderMaterial) -> void:
	_waves = waves
	_waves.set_shader_parameter("trains", PackedVector4Array(TRAINS))
	_rng.seed = 222
	var paint := ShaderMaterial.new()
	paint.shader = GOUACHE
	paint.set_shader_parameter("field", waves.get_shader_parameter("field"))
	_canvas = paint.duplicate()
	_canvas.set_shader_parameter("boat", true)
	var rocks := Forms.new()
	_land(rocks, Vector3(-55, -1, -515), Vector3(64.0, 11.4, 45.0), Color("62749b"))
	_land(rocks, Vector3(34, -1, -477), Vector3(26.0, 5.0, 33.0), Color("485f8c"))
	_land(rocks, Vector3(-35, -1, -367), Vector3(28.0, 5.7, 34.0), Color("4c6581"))
	_land(rocks, Vector3(32, -1, -303), Vector3(25.0, 6.6, 23.0), Color("44587d"))
	_land(rocks, Vector3(17, -1, -223), Vector3(11.0, 2.5, 19.0), Color("465e74"))
	_breakwater(rocks)
	var coast := rocks.body(paint)
	coast.name = "EastPier"
	add_child(coast)
	var boat := Forms.new()
	_craft(boat)
	_cutter = boat.body(_canvas)
	_cutter.name = "Cutter"
	add_child(_cutter)


func pose(t: float, wind: float) -> void:
	_canvas.set_shader_parameter("clock", t)
	_canvas.set_shader_parameter("wind", wind)
	var angle := t * 0.112 - 1.39
	var p := Vector2(-1.2 + sin(angle) * 8.2, -124.0 + 15.0 * cos(angle))
	var heading := Vector2(cos(angle) * 8.2, -sin(angle) * 15.0).normalized()
	var bow := _level(p + heading * 1.63, t, wind)
	var stern := _level(p - heading * 1.63, t, wind)
	var port := _level(p + heading.orthogonal() * 0.67, t, wind)
	var starboard := _level(p - heading.orthogonal() * 0.67, t, wind)
	_cutter.position = Vector3(p.x, 0.25 * (bow + stern + port + starboard), p.y)
	var list := 0.139 + 0.058 * sin(t * 1.1) - 0.75 * (starboard - port)
	_cutter.rotation = Vector3(list, -heading.angle(), atan2(bow - stern, 3.26))
	_waves.set_shader_parameter("keel", Vector4(p.x, p.y, heading.x, heading.y))


func _level(p: Vector2, t: float, wind: float) -> float:
	var y := -1.0
	for wave: Vector4 in TRAINS:
		var s := sin(wave.x * p.x + wave.y * p.y - t * wave.z)
		y += wave.w * (0.83 + 0.59 * wind) * (s + 0.106 * (2.0 * s * s - 1.0))
	return y


func _land(mesh: Forms, center: Vector3, extent: Vector3, paint: Color) -> void:
	var last: Array[Vector3]
	var phase := _rng.randf_range(0.0, TAU)
	for j in 13:
		var ring: Array[Vector3] = []
		var r := 1.0 - float(j) / 13.0
		for i in 72:
			var a := TAU * float(i) / 72.0
			var rad := r * (1.0 + 0.11 * sin(a * 5.0 + phase) + 0.051 * cos(a * 11.0) + 0.028 * sin(a * 23.0 + phase))
			var x := rad * cos(a) + 0.13 * (1.0 - r)
			var z := rad * sin(a)
			var y := 0.89 * pow(1.0 - r, 0.61)
			y *= 0.83 + 0.13 * sin(5.2 * x + phase) + 0.152 * cos(8.1 * x + 1.5 * z)
			y += 0.051 * sin(15.8 * x + phase) * sin(8.4 * z) + _rng.randf_range(-0.027, 0.027)
			if j == 0:
				y = -0.18
			ring.append(center + extent * Vector3(x, y, z))
		if j > 0:
			for i in 72:
				var tone := paint.lerp(Color("a99898"), 0.069 + 0.038 * sin(0.45 * i + 0.87 * j))
				mesh.quad(last[i - 1], last[i], ring[i], ring[i - 1], tone)
		last = ring
	var apex := Vector3.ZERO
	for p in last:
		apex += p / float(last.size())
	for i in 72:
		mesh.tri(last[i - 1], last[i], apex, paint)


func _breakwater(mesh: Forms) -> void:
	var foot := Vector3(-7.35, -0.14, -176.0)
	# A receding sea wall built of two courses of granite, with a pale coping line.
	mesh.block(foot + Vector3(-13.5, -0.51, 0), Vector3(30, 1.71, 2.66), Color("3c4d60"))
	for i in 28:
		var x := 1.04 - 1.09 * i
		for j in 2:
			var hue := Color("5c5360").lightened(_rng.randf_range(0.02, 0.18))
			mesh.block(foot + Vector3(x - 0.41 * j, -0.435 + 0.424 * j, 1.34), Vector3(1.056, 0.396, 0.184), hue)
		mesh.block(foot + Vector3(x, 0.316, 1.312), Vector3(1.07, 0.155, 0.38), Color("c89e78"))
		if i % 2 == 0:
			var stanchion := foot + Vector3(x, 0.33, 1.37)
			mesh.post(stanchion, stanchion + Vector3.UP * 0.62, 0.063, 0.05, NAVY, 6)
			mesh.post(stanchion + Vector3.UP * 0.58, stanchion + Vector3(-2.18, 0.58, 0), 0.033, 0.033, NAVY, 4)
	for i in 96:
		var radius := _rng.randf_range(0.19, 0.71)
		var rock := foot + Vector3(_rng.randf_range(-27.0, 1.6), -0.96, _rng.randf_range(1.4, 2.47))
		var slate := Color("374455").lightened(_rng.randf_range(0.0, 0.14))
		mesh.post(rock, rock + Vector3(0.25, radius, 0.2), radius * 1.83, radius * 0.59, slate, 5)
	for i in 3:
		var pole := foot + Vector3(-4.73 - 6.34 * i, 0.25, 0.05)
		mesh.post(pole, pole + Vector3.UP * 2.07, 0.05, 0.035, NAVY, 6)
		mesh.post(pole + Vector3.UP * 2.07, pole + Vector3(0.47, 2.38, 0), 0.044, 0.041, NAVY, 6)
		mesh.post(pole + Vector3(0.47, 2.38, 0), pole + Vector3(0.47, 2.21, 0), 0.106, 0.185, Color("f6c277"), 8)
	# The gallery, painted lantern and copper cap of a navigation beacon.
	var stripes := [
		[0.0, 0.42, 1.13, 1.01, NAVY], [0.36, 2.35, 0.97, 0.79, CREAM],
		[2.35, 3.48, 0.79, 0.67, OXIDE], [3.48, 4.71, 0.67, 0.53, CREAM],
		[4.71, 4.93, 0.73, 0.83, NAVY], [4.93, 5.69, 0.47, 0.47, Color("ffdc75")],
		[5.69, 6.17, 0.74, 0.08, OXIDE], [6.17, 6.63, 0.055, 0.04, NAVY],
	]
	for tier in stripes:
		mesh.post(foot + Vector3.UP * tier[0], foot + Vector3.UP * tier[1], tier[2], tier[3], tier[4], 14)
	mesh.block(foot + Vector3(0, 1.17, 0.9), Vector3(0.4, 1.27, 0.11), NAVY)
	mesh.block(foot + Vector3(0, 1.83, 0.961), Vector3(0.59, 0.12, 0.25), Color("bb5e36"))
	mesh.block(foot + Vector3(0, 4.11, 0.62), Vector3(0.21, 0.38, 0.067), NAVY)
	mesh.post(foot + Vector3.UP * 5.65, foot + Vector3.UP * 5.71, 0.751, 0.741, NAVY)
	mesh.post(foot + Vector3.UP * 6.16, foot + Vector3.UP * 6.28, 0.1, 0.08, Color("fac674"))
	for x in [-0.44, 0.0, 0.44]:
		mesh.block(foot + Vector3(x, 5.29, 0.36), Vector3(0.065, 0.77, 0.065), NAVY)
	for j in 12:
		var p := foot + 0.78 * Vector3(cos(j * TAU / 12.0), 0, sin(j * TAU / 12.0))
		var q := foot + 0.78 * Vector3(cos((j + 1) * TAU / 12.0), 0, sin((j + 1) * TAU / 12.0))
		mesh.post(p + Vector3.UP * 4.92, p + Vector3.UP * 5.32, 0.025, 0.025, NAVY, 4)
		mesh.post(p + Vector3.UP * 5.32, q + Vector3.UP * 5.32, 0.025, 0.025, NAVY, 4)
	# Mooring piles and a few sloped tile roofs across the inlet.
	mesh.block(Vector3(14.0, -0.74, -216.0), Vector3(13.8, 0.88, 4.1), Color("4a5774"))
	for i in 6:
		var block := Vector3(9.1 + 2.27 * i, 0.54, -218.0 + (i % 2) * 0.71)
		var roof := Color("ad5736").lightened(0.043 * i)
		var eave := _rng.randf_range(0.63, 1.74)
		mesh.block(block + Vector3(0, 0.5 * eave - 0.59, 0), Vector3(2.15, eave + 1.18, 2.74), CREAM)
		for side in [-1.0, 1.0]:
			var a := block + Vector3(-1.25, eave, 1.51 * side)
			var b := block + Vector3(1.25, eave, 1.51 * side)
			var c := block + Vector3(1.25, eave + 0.83, 0)
			var d := block + Vector3(-1.25, eave + 0.83, 0)
			mesh.quad(a, b, c, d, roof)
			mesh.tri(a, d, block + Vector3(-1.25, eave, 0), CREAM)
			mesh.tri(b, c, block + Vector3(1.25, eave, 0), CREAM)
		mesh.block(block + Vector3(0, eave + 0.837, 0), Vector3(2.63, 0.092, 0.171), roof.lightened(0.19))
		mesh.block(block + Vector3(0, eave, 1.51), Vector3(2.52, 0.139, 0.121), Color("614e51"))
		mesh.block(block + Vector3(0.51, eave + 0.66, 0.16), Vector3(0.25, 0.83, 0.3), Color("ae8377"))
		for j in [-0.46, 0.46]:
			mesh.block(block + Vector3(j, eave - 0.46, 1.39), Vector3(0.52, 0.61, 0.08), NAVY)
			mesh.block(block + Vector3(j, eave - 0.46, 1.45), Vector3(0.054, 0.62, 0.044), CREAM)
			mesh.block(block + Vector3(j, eave - 0.73, 1.452), Vector3(0.71, 0.096, 0.138), Color("a76948"))
		mesh.block(block + Vector3(0.46, -0.46, 1.39), Vector3(0.52, 1.04, 0.08), Color("874f3b"))
		var mooring := block + Vector3(-0.84, -1.32, 4.1)
		mesh.post(mooring, mooring + Vector3.UP * 1.51, 0.084, 0.084, NAVY, 6)


func _craft(mesh: Forms) -> void:
	# Four sheer strakes rise to the prow. The submerged keel cuts into the swells.
	var previous: Array[Vector3]
	for i in range(15):
		var u := i / 14.0
		var x := lerpf(-2.24, 2.36, u)
		var beam := 0.72 * pow(maxf(0.0, sin(PI * (0.144 + 0.856 * u))), 0.75)
		var sheer := 0.57 + 0.15 * pow(2.0 * u - 1.0, 2.0) + 0.12 * u * u
		var frame: Array[Vector3] = [
			Vector3(x - 0.28 * u, -0.42, 0), Vector3(x - 0.17 * u, 0.11, beam * 0.74),
			Vector3(x - 0.07 * u, 0.37, beam * 0.91), Vector3(x, sheer, beam),
			Vector3(x, sheer, -beam), Vector3(x - 0.07 * u, 0.37, -beam * 0.91),
			Vector3(x - 0.17 * u, 0.11, -beam * 0.74), Vector3(x - 0.28 * u, -0.42, 0)]
		if i > 0:
			var palette := [NAVY, OXIDE, CREAM, Color("df9a61"), CREAM, OXIDE, NAVY]
			for j in 7:
				mesh.quad(previous[j], previous[j + 1], frame[j + 1], frame[j], palette[j])
			for j in [3, 4]:
				mesh.post(previous[j], frame[j], 0.031, 0.031, Color("603c31"), 5)
				if i < 4 or i > 9:
					mesh.post(frame[j], frame[j] + Vector3.UP * 0.17, 0.011, 0.011, NAVY, 4)
					mesh.post(previous[j] + Vector3.UP * 0.17, frame[j] + Vector3.UP * 0.17, 0.012, 0.012, NAVY, 4)
		if i == 0:
			mesh.quad(frame[1], frame[6], frame[5], frame[2], OXIDE)
			mesh.quad(frame[2], frame[5], frame[4], frame[3], CREAM)
			mesh.tri(frame[0], frame[1], frame[6], NAVY)
		previous = frame
	mesh.post(Vector3(0, 0.51, 0), Vector3(0, 5.35, 0), 0.044, 0.031, NAVY)
	mesh.post(Vector3(0, 4.52, 0), Vector3(2.28, 0.77, 0), 0.013, 0.013, NAVY, 4)
	mesh.post(Vector3(0, 5.17, 0), Vector3(-2.06, 0.68, 0), 0.011, 0.011, NAVY, 4)
	mesh.post(Vector3(0, 1.18, 0), Vector3(-1.95, 1.18, 0), 0.033, 0.033, Color("97572f"), 5)
	mesh.block(Vector3(-0.79, 0.76, 0), Vector3(1.1, 0.35, 0.91), Color("8f5941"))
	mesh.block(Vector3(-0.79, 0.99, 0), Vector3(1.24, 0.09, 0.99), CREAM)
	for side in [-1.0, 1.0]:
		for x in [-1.11, -0.79, -0.47]:
			var eye := Vector3(x, 0.79, 0.47 * side)
			mesh.block(eye, Vector3(0.245, 0.16, 0.03), Color("ffe7a5"))
			mesh.block(eye + Vector3(0, 0, 0.021 * side), Vector3(0.203, 0.131, 0.016), NAVY)
		var c := Vector3(-1.74, 0.58, 0.525 * side)
		for i in 12:
			var a := float(i) * TAU / 12.0
			var b := float(i + 1) * TAU / 12.0
			var from := c + 0.131 * Vector3(cos(a), sin(a), 0)
			var to := c + 0.131 * Vector3(cos(b), sin(b), 0)
			mesh.post(from, to, 0.037, 0.037, OXIDE if i % 3 else CREAM, 6)
	mesh.zone = 2.0
	for i in 9:
		var u := float(i) / 9.0
		var a := Vector3(-0.82 * u, 5.27 - 0.142 * u, 0.04 * u)
		var b := Vector3(-0.82 * (u + 0.111), 5.27 - 0.142 * (u + 0.111), 0.04 * (u + 0.111))
		mesh.quad(a, b, b - Vector3.UP * 0.29 * (0.889 - u), a - Vector3.UP * 0.29 * (1.0 - u), OXIDE)
	mesh.zone = 1.0
	for side in [-1.0, 1.0]:
		for j in range(14):
			for i in range(8):
				var color := CREAM if j != 2 else (OXIDE if side < 0 else Color("eea452"))
				var s := float(i) / 8.0
				var v := float(j) / 14.0
				mesh.quad(_sail(side, s, v), _sail(side, s + 0.125, v),
					_sail(side, s + 0.125, v + 1.0 / 14.0), _sail(side, s, v + 1.0 / 14.0), color)


func _sail(side: float, u: float, v: float) -> Vector3:
	var width := (1.0 - v) * (2.21 if side>0 else 1.87)
	var bottom := (0.93 + 0.24 * u) if side > 0.0 else 1.18
	var z := 0.34 * sin(PI * u) * sin((0.31 + 0.69 * v) * PI)
	return Vector3(side * (0.073 + u * width), lerpf(bottom, 4.48 if side>0.0 else 4.98, v), z)
