extends Node3D

const Forms := preload("res://world/horizon/forms.gd")
const GOUACHE := preload("res://world/horizon/harbour.gdshader")
const ROCK := preload("res://materials/rock_face_03_diff_1k.jpg")
const NORMALS := preload("res://materials/rock_face_03_nor_gl_1k.jpg")
const ROUGHNESS := preload("res://materials/rock_face_03_rough_1k.jpg")
const CREAM := Color("fff1ca")
const OXIDE := Color("c0452e")
const NAVY := Color("193452")

# Horizontal wave vectors in rad/m, angular speed, displacement in metres.
const TRAINS := [
	Vector4(0.082, 0.286, 1.71, 0.175), Vector4(-0.226, 0.464, 2.249, 0.123),
	Vector4(0.341, 0.601, 2.603, 0.092), Vector4(-0.503, 0.799, 3.043, 0.045),
	Vector4(0.683, 0.754, 3.157, 0.037), Vector4(0.197, 1.252, 3.526, 0.029),
	Vector4(-0.758, 1.604, 4.171, 0.026), Vector4(1.014, 2.487, 5.133, 0.016),
]
# Wet ledges continuous with the quay. The same footings shape the swash.
const LEDGES := [
	Vector4(-6.35, -70.3, 2.8, 3.1), Vector4(-6.65, -73.3, 1.95, 2.65),
	Vector4(-6.37, -75.7, 1.13, 1.47), Vector4(5.81, -70.7, 2.31, 3.8),
	Vector4(5.98, -74.4, 1.56, 1.86), Vector4(6.32, -76.2, 0.95, 1.32),
]
var _trail := PackedVector3Array()
var _canvas: ShaderMaterial
var _coast := ShaderMaterial.new()
var _cutter: MeshInstance3D
var _waves: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func setup(waves: ShaderMaterial) -> void:
	_waves = waves
	_waves.set_shader_parameter("trains", PackedVector4Array(TRAINS))
	_waves.set_shader_parameter("ledges", PackedVector4Array(LEDGES))
	_trail.resize(5)
	_rng.seed = 222
	var paint := _coast
	paint.shader = GOUACHE
	paint.set_shader_parameter("rock", ROCK)
	paint.set_shader_parameter("normals", NORMALS)
	paint.set_shader_parameter("roughness", ROUGHNESS)
	paint.set_shader_parameter("trains", PackedVector4Array(TRAINS))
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
	_foreshore(rocks)
	var coast := rocks.body(paint)
	coast.name = "EastPier"
	add_child(coast)
	var boat := Forms.new()
	_craft(boat)
	_cutter = boat.body(_canvas)
	_cutter.name = "Cutter"
	add_child(_cutter)


func _track(angle: float) -> Vector2:
	return Vector2(-1.2 + sin(angle) * 8.2, -124.0 + 15.0 * cos(angle))


func pose(t: float, wind: float) -> void:
	_coast.set_shader_parameter("clock", t)
	_coast.set_shader_parameter("wind", wind)
	_canvas.set_shader_parameter("clock", t)
	_canvas.set_shader_parameter("wind", wind)
	var angle := t * 0.112 - 1.39
	var p := _track(angle)
	var heading := Vector2(cos(angle) * 8.2, -sin(angle) * 15.0).normalized()
	var bow := _level(p + heading * 1.63, t, wind)
	var stern := _level(p - heading * 1.63, t, wind)
	var port := _level(p + heading.orthogonal() * 0.67, t, wind)
	var starboard := _level(p - heading.orthogonal() * 0.67, t, wind)
	_cutter.position = Vector3(p.x, 0.25 * (bow + stern + port + starboard), p.y)
	var list := 0.139 + 0.058 * sin(t * 1.1) - 0.75 * (starboard - port)
	_cutter.rotation = Vector3(list, -heading.angle(), atan2(bow - stern, 3.26))
	_waves.set_shader_parameter("keel", Vector4(p.x, p.y, heading.x, heading.y))
	_waves.set_shader_parameter("waterline", _cutter.position.y)
	var length_m := 0.0
	var last := p
	for i in _trail.size():
		var point := _track(angle - i * 0.262)
		length_m += last.distance_to(point)
		_trail[i] = Vector3(point.x, point.y, length_m)
		last = point
	_waves.set_shader_parameter("trail", _trail)


func _level(p: Vector2, t: float, wind: float) -> float:
	# Invert the horizontal orbital motion to sample at the hull's world position.
	var drift := Vector2.ZERO
	for wave: Vector4 in TRAINS:
		var k := Vector2(wave.x, wave.y)
		drift += k.normalized() * (0.47 * wave.w * cos(k.dot(p) - t * wave.z))
	p -= drift * (0.83 + 0.59 * wind)
	var y := -1.0
	for wave: Vector4 in TRAINS:
		var s := sin(wave.x * p.x + wave.y * p.y - t * wave.z)
		y += wave.w * (0.83 + 0.59 * wind) * (s + 0.106 * (2.0 * s * s - 1.0))
	return y


func _land(mesh: Forms, center: Vector3, extent: Vector3, paint: Color) -> void:
	var last: Array[Vector3]
	mesh.zone = 4.0
	var phase := _rng.randf_range(0.0, TAU)
	var vegetation := RandomNumberGenerator.new()
	vegetation.seed = int(-center.z*1321.)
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
			var p := center + extent * Vector3(x, y, z)
			ring.append(p)
			if z > 0.08 and p.y > 0.51 and center.z > -395.0 and j % 2 == 0:
				var line := 0.5 + 0.5 * sin(14.0 * x + z * 6.0 + phase)
				if vegetation.randf() < 0.39 + line * 0.48:
					_scrub(mesh, p, vegetation.randf_range(0.79, 2.24) * (0.61 + line * 0.54), vegetation)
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
	mesh.zone = 0.0


func _scrub(mesh: Forms, point: Vector3, height: float, rng: RandomNumberGenerator) -> void:
	mesh.zone = 0.0
	var leaves := Color("223e42").lerp(Color("73804f"), rng.randf_range(0.06, 0.55))
	var top := point + Vector3(-height * 0.13, height, 0.06)
	var radius := height * rng.randf_range(0.23, 0.39)
	mesh.post(point - Vector3.UP * 0.36, top, radius * 0.38, 0.038, leaves, 6)
	for j in 3:
		var offset := Vector3(radius * 0.28 * sin(2.8 * j), height * (0.22 + 0.206 * j), 0)
		var edge := radius * (1.08 - 0.24 * j)
		var root := point + offset
		mesh.post(root - Vector3.UP * height * 0.13, root, edge * 0.47, edge, leaves, 7)
		mesh.post(root, top + offset * 0.083, edge, 0.027, leaves.lightened(0.034 * j), 7)
	mesh.zone = 4.0


func _breakwater(mesh: Forms) -> void:
	var foot := Vector3(-7.35, -0.14, -176.0)
	# A receding sea wall built of two courses of granite, with a pale coping line.
	mesh.block(foot + Vector3(-14.6, -0.78, 0), Vector3(32.2, 2.25, 2.66), Color("3c4d60"))
	for i in 29:
		var x := 1.04 - 1.09 * i
		for j in 2:
			var hue := Color("5c5360").lightened(_rng.randf_range(0.02, 0.18))
			mesh.block(foot + Vector3(x - 0.41 * j, -0.435 + 0.424 * j, 1.34), Vector3(1.056, 0.396, 0.184), hue)
		mesh.block(foot + Vector3(x, 0.316, 1.312), Vector3(1.07, 0.155, 0.38), Color("c89e78"))
		if i % 2 == 0:
			var stanchion := foot + Vector3(x, 0.33, 1.37)
			mesh.post(stanchion, stanchion + Vector3.UP * 0.62, 0.063, 0.05, NAVY, 6)
			if i < 28:
				mesh.post(stanchion + Vector3.UP * 0.58, stanchion + Vector3(-2.18, 0.58, 0), 0.033, 0.033, NAVY, 4)
	for i in 96:
		var radius := _rng.randf_range(0.19, 0.71)
		var rock := foot + Vector3(_rng.randf_range(-27.0, 1.6), -0.96, _rng.randf_range(1.4, 2.47))
		var slate := Color("374455").lightened(_rng.randf_range(0.0, 0.14))
		mesh.post(rock - Vector3.UP, rock + Vector3(0.25, radius, 0.2), radius * 1.83, radius * 0.59, slate, 5)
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
	mesh.block(foot + Vector3(0, 1.17, 0.87), Vector3(0.4, 1.27, 0.2), NAVY)
	mesh.block(foot + Vector3(0, 1.83, 0.93), Vector3(0.59, 0.12, 0.33), Color("bb5e36"))
	mesh.block(foot + Vector3(0, 4.11, 0.62), Vector3(0.21, 0.38, 0.141), NAVY)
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
	mesh.block(Vector3(14.45, -1.17, -216.0), Vector3(14.95, 1.74, 5.5), Color("4a5774"))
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
		var mooring := block + Vector3(-0.84, -2.58, 4.1)
		mesh.post(mooring, mooring + Vector3.UP * 2.77, 0.084, 0.084, NAVY, 6)


func _foreshore(mesh: Forms) -> void:
	# The lighthouse stands at the end of a rocky headland.
	_land(mesh, Vector3(-47.0, -1.0, -187.0), Vector3(19.8, 3.9, 18.0), Color("476877"))
	_land(mesh, Vector3(32.0, -1.0, -231.0), Vector3(15.0, 4.9, 24.0), Color("465e70"))
	mesh.zone = 3.0
	for slab: Vector4 in LEDGES:
		var center := Vector3(slab.x, -1, slab.y)
		var radii := Vector3(slab.z, _rng.randf_range(0.46, 0.84), slab.w)
		_boulder(mesh, center, radii)
		for i in 20:
			var a := TAU * float(i) / 20.0
			var r := _rng.randf_range(0.109, 0.61)
			var point := center + Vector3(slab.z * cos(a), -0.13, slab.w * sin(a)) * 0.81
			_boulder(mesh, point, Vector3(r * 1.27, r, r * 1.15))
	mesh.zone = 0.0


func _boulder(mesh: Forms, center: Vector3, radii: Vector3) -> void:
	var seed_phase := _rng.randf_range(0.0, TAU)
	var slate := Color("434852").lightened(_rng.randf_range(0.0, 0.21))
	var large := radii.x > 0.93
	var ring := 32 if large else 13
	var levels := 13 if large else 7
	var points := PackedVector3Array()
	for j in levels:
		var t := float(j) / float(levels - 1)
		var latitude := lerpf(-0.93, 1.556, t)
		var y := sin(latitude)
		var radius := pow(cos(latitude), 0.68)
		for i in ring:
			var a := seed_phase + TAU * i / ring
			var v := Vector3(cos(a), 0., sin(a))
			# Vertical fissures and slightly tilted shelves on weathered blocks.
			var fluting := 0.076 * sin(a * 4.0 + 0.68 * y) + 0.047 * cos(7.0 * a - y)
			var split := 0.146 * pow(maxf(0., sin(4.0 * a + seed_phase + y)), 22.)
			var r := radius * (1.0 + fluting - split + 0.043 * sin(15.0 * y + a * 2.0))
			var p := v * r
			p.x -= y * 0.15
			p.y = y - 0.27 * p.x - 0.25 * p.z + r * _rng.randf_range(-0.081, 0.081)
			var vertex := center + radii * p
			if j == 0:
				vertex.y = -2.73
			points.append(vertex)
	mesh.stone(points, ring, levels, slate)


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
					if i == 1 or i == 10:
						mesh.post(previous[j], previous[j] + Vector3.UP * 0.17, 0.011, 0.011, NAVY, 4)
					mesh.post(frame[j], frame[j] + Vector3.UP * 0.17, 0.011, 0.011, NAVY, 4)
					mesh.post(previous[j] + Vector3.UP * 0.17, frame[j] + Vector3.UP * 0.17, 0.012, 0.012, NAVY, 4)
		if i == 0:
			mesh.quad(frame[1], frame[6], frame[5], frame[2], OXIDE)
			mesh.quad(frame[2], frame[5], frame[4], frame[3], CREAM)
			mesh.tri(frame[0], frame[1], frame[6], NAVY)
		previous = frame
	mesh.post(Vector3(0, 0.51, 0), Vector3(0, 5.35, 0), 0.044, 0.031, NAVY)
	mesh.post(Vector3(0, 4.58, 0), Vector3(2.29, 1.16, 0), 0.013, 0.013, NAVY, 4)
	mesh.post(Vector3(2.29, 1.16, 0), Vector3(2.24, 0.75, 0), 0.016, 0.016, NAVY, 4)
	mesh.post(Vector3(0.073, 0.93, 0), Vector3(0.023, 0.77, 0), 0.012, 0.012, NAVY, 4)
	for k in 7:
		var eye := Vector3(0, 1.18 + k * (3.8 / 6.0), 0)
		mesh.post(eye, eye - Vector3.RIGHT * 0.083, 0.012, 0.012, CREAM, 5)
	mesh.post(Vector3(0, 5.17, 0), Vector3(-2.06, 0.68, 0), 0.011, 0.011, NAVY, 4)
	mesh.post(Vector3(0, 1.18, 0), Vector3(-1.95, 1.18, 0), 0.033, 0.033, Color("97572f"), 5)
	mesh.block(Vector3(-0.79, 0.76, 0), Vector3(1.1, 0.35, 0.91), Color("8f5941"))
	mesh.block(Vector3(-0.79, 0.98, 0), Vector3(1.24, 0.12, 0.99), CREAM)
	for side in [-1.0, 1.0]:
		for x in [-1.11, -0.79, -0.47]:
			var eye := Vector3(x, 0.79, 0.47 * side)
			mesh.block(eye, Vector3(0.245, 0.16, 0.03), Color("ffe7a5"))
			mesh.block(eye + Vector3(0, 0, 0.021 * side), Vector3(0.203, 0.131, 0.016), NAVY)
		var c := Vector3(-1.74, 0.58, 0.533 * side)
		mesh.post(c + Vector3.UP * 0.12, c + Vector3(0, 0.056, -0.115 * side), 0.018, 0.018, NAVY, 5)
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
	var z := 0.34 * sin(PI * u) * sin(((0.31 + 0.69 * v) if side > 0.0 else v) * PI)
	return Vector3(side * (0.073 + u * width), lerpf(bottom, 4.48 if side>0.0 else 4.98, v), z)
