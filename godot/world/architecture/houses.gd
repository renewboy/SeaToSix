extends Node3D

# The local X axis points from the facade into the alley. Z runs along the street.
const PITCH := 4.4
const STOREY := 3.2
const WEST := [0.0, 0.0, -0.55, -0.55, 0.24, 0.24, -0.63, -0.63, -0.63, 0.12, 0.12, -0.41, -0.41, 0.18, 0.18, -0.72]
const EAST := [-0.5, -0.5, -0.4, -0.4, 0.24, 0.24, -0.53, -0.53, 0.08, 0.08, -0.42, -0.42, 0.13, 0.13, -0.8, -0.8]
const HEIGHTS := [
	[6,6,5,5,6,6,5,5,5,6,6,4,4,5,5,4],
	[4,4,5,5,5,5,5,5,6,6,5,5,4,4,5,5],
]

enum Rail { SQUARE, PAIRED, COLLARED, CROSSBAR }
enum { TILE, STONE = 3, IVORY, GREEN, IRON, GLASS, INTERIOR, WOOD, FABRIC, ZINC, TARNISH, PLASTER, COPPER }
const Terrace := preload("res://world/architecture/terrace.gd")
const Rooms := preload("res://world/architecture/rooms.gd")
const FINISH := preload("res://world/architecture/weather.gdshader")
static var _weather_map: ImageTexture

var sites: Array[Dictionary] = []
var _rooms := Rooms.new()
var _frame := Vector3.ZERO
var _normal := 1.0
var _seed := 0.0
var _profile := 1
var _rail := Rail.SQUARE
var _awning := 0
var _boxes: Array[Transform3D] = []
var _paint: PackedColorArray = []
var _terraces: Array[Transform3D] = []
var _cement: PackedColorArray = []
var _weathered := ShaderMaterial.new()
var _windows := ShaderMaterial.new()
var _trim: Array[Transform3D] = []
var _varnish: PackedColorArray = []
var _fittings: Array[Transform3D] = []
var _brass: PackedColorArray = []
var _glazing: Array[Transform3D] = []
var _glass_color: PackedColorArray = []


func setup(side_filter := 0, first_bay := 0, last_bay := WEST.size()) -> void:
	for side in [-1,1]:
		if side_filter != 0 and side_filter != side:
			continue
		for bay in range(first_bay,last_bay):
			var rise := HEIGHTS[0 if side < 0 else 1][bay] as int
			for floor_id in rise:
				var site := _site(side, bay, floor_id)
				sites.append(site)
				_frame = site.wall
				_normal = -side
				_seed = fposmod(0.727 * bay + floor_id * 0.372 + 0.112 * side, 1.0)
				_build(site, floor_id == rise - 1)
	if not _weather_map:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.045
		noise.fractal_octaves = 5
		var marks := noise.get_seamless_image(384,384)
		marks.generate_mipmaps()
		_weather_map = ImageTexture.create_from_image(marks)
	_weathered.shader = FINISH
	_weathered.set_shader_parameter("weather", _weather_map)
	_weathered.set_shader_parameter("plaster_color", preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	_weathered.set_shader_parameter("plaster_bump", preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"))
	_weathered.set_shader_parameter("plaster_rough", preload("res://materials/white_plaster_rough_01_rough_1k.jpg"))
	_batch(_boxes, _paint, BoxMesh.new(), _weathered)
	_batch(_terraces, _cement, Terrace.new().bake(), _weathered)
	_batch(_trim, _varnish, Terrace.new().joinery(), _weathered)
	_trim.clear()
	_varnish.clear()
	var lathe := CylinderMesh.new()
	lathe.radial_segments = 10
	lathe.rings = 0
	lathe.height = 1.0
	lathe.top_radius = 0.5
	lathe.bottom_radius = 0.5
	_batch(_fittings, _brass, lathe, _weathered)
	_fittings.clear()
	_brass.clear()

	_windows.shader = preload("res://world/architecture/glass.gdshader")
	_windows.set_shader_parameter("weather", _weather_map)
	_windows.render_priority = 4
	_batch(_glazing, _glass_color, BoxMesh.new(), _windows, true)
	_terraces.clear()
	_cement.clear()
	_boxes.clear()
	_paint.clear()
	_glazing.clear()
	_glass_color.clear()
	_rooms.build(sites)
	add_child(_rooms)
	if side_filter != 0:
		return
	_curtain()
	var chime := preload("res://world/architecture/chime.gd").new()
	chime.position = Vector3(-4.48, 11.646, -2.31)
	chime.build(true)
	add_child(chime)
	var kettle := preload("res://world/architecture/kettle.gd").new()
	kettle.build()
	add_child(kettle)


func _site(side: int, bay: int, level: int) -> Dictionary:
	var x: float = -5.2 + WEST[bay] if side < 0 else 3.8 - EAST[bay]
	var z := -PITCH * (bay + 0.5)
	var y := STOREY * level
	if side == -1 and bay < 2:
		y -= 0.97
		if bay == 0:
			z -= 0.30
	var kind: String = ["window", "open", "cage", "balcony", "window", "open", "balcony"][
			(bay * 3 + level * 5 + side + int(bay * 1.29)) % 7]
	if side == -1 and bay == 0:
		kind = ["window", "cage", "window", "balcony", "balcony", "open"][level]
	if side == -1 and bay == 1:
		kind = ["window", "cage", "cage", "balcony", "balcony", "balcony"][level]
	var wall := Vector3(x, y, z)
	var width := 1.94 if bay == 0 else 2.04 + 0.12 * (bay % 3)
	var rail_height := 1.03
	var extension := 0.28
	if kind == "balcony":
		width = 2.94 if bay == 0 else 3.18
		extension = 0.93 if bay == 0 else 1.19
	elif kind == "cage":
		rail_height = 0.78
		width = 2.55
		extension = 0.61
	var sill := wall + Vector3(-side * 0.28, 0.78, 0)
	var rail := wall + Vector3(-side * extension, rail_height, 0)
	if kind != "balcony" and kind != "cage":
		rail = sill
	return {
		"side": side, "bay": bay, "floor": level, "kind": kind, "wall": wall,
		"sill": sill, "rail": rail, "width": width,
		"pipe": Vector3(x - side * 0.095, y, -bay * PITCH - 0.07),
		"ac": wall + Vector3(-side * 0.25, 2.03, 1.63)
	}


func _batch(parts: Array[Transform3D], pigments: PackedColorArray, shape: Mesh, surface: Material, glass := false) -> void:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = shape
	mesh.instance_count = parts.size()
	for i in parts.size():
		mesh.set_instance_transform(i, parts[i])
		mesh.set_instance_custom_data(i, pigments[i])
	var building := MultiMeshInstance3D.new()
	if glass:
		building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.material_override = surface
	building.multimesh = mesh
	add_child(building)


func _part(x: float, y: float, z: float, dx: float, dy: float, dz: float,
		finish: int, tone := 1.0, yaw := 0.0, slope := 0.0) -> void:
	var origin := _frame + Vector3(_normal * x, y, z)
	var basis := Basis.from_euler(Vector3(0.0, yaw * _normal, slope * _normal))
	basis = basis * Basis.from_scale(Vector3(dx, dy, dz))
	var pigment := Color(float(finish) / 255.0, tone, absf(_frame.x) * 0.125, float(_profile) / 255.0)
	if finish == GLASS:
		_glazing.append(Transform3D(basis, origin))
		_glass_color.append(pigment)
	elif finish in [STONE,IVORY,GREEN,ZINC,TARNISH] and minf(dx,minf(dy,dz)) >= 0.032:
		pigment.a = 1.0
		_trim.append(Transform3D(basis, origin))
		_varnish.append(pigment)
	else:
		_boxes.append(Transform3D(basis, origin))
		_paint.append(pigment)


func _build(site: Dictionary, roof: bool) -> void:
	var bay: int = site.bay
	var level: int = site.floor
	var kind: String = site.kind
	var close := bay <= 5 or level in [2, 3, 4]
	var w := 1.84 + (0.16 if bay % 3 == 2 else 0.0)
	var offset := 0.30 if site.side == -1 and bay == 0 else 0.0
	# Cast stonework follows the building. Awnings and frames belong to each flat.
	_rail = posmod(bay + floori(bay * 0.31) + int(site.side > 0) * 2 + int(level == 4 and site.side < 0), 4) as Rail
	_awning = posmod(bay + level * 3 + int(site.side < 0) * 2 + floori(bay * 0.63), 4)
	var canopy := (kind == "cage" or (kind != "balcony" and _seed > 0.52)) and bay > 0
	_profile = 2 if kind == "balcony" else (3 if kind == "cage" else (4 if canopy else 1))
	if not roof and _site(site.side, bay, level + 1).kind == "balcony":
		_profile += 4
	var tone := 0.91 + 0.082 * fposmod(0.936 * floorf(bay * 0.5), 1.0)
	if bay < 2:
		tone = 0.99

	# Full-depth piers, lintel and apron leave a genuine recess for the room.
	for s in [-1.0, 1.0]:
		var span: float = PITCH * 0.5 + s * offset - w * 0.5
		_part(-2.5, 1.6, s * (w + span) * 0.5, 5.0, STOREY, span, TILE, tone)
	_part(-2.5, 0.35, 0, 5.0, 0.7, w, TILE, tone)
	_part(-2.5, 2.94, 0, 5.0, 0.52, w, TILE, tone)
	_part(-2.91, 1.69, 0, 4.18, 1.98, w, INTERIOR, 0.76 + 0.22 * _seed)
	# Interior linings stop short of the glazed exterior reveals.
	for end in [-1.0,1.0]:
		_part(-0.464,1.69,end*(w*0.5-0.006),0.716,1.98,0.015,INTERIOR)
	_part(-0.464,2.676,0.0,0.716,0.014,w-0.011,INTERIOR)
	_part(-0.464,0.703,0.0,0.716,0.013,w-0.011,WOOD,0.72)
	_part(0.024, 3.09, offset, 0.091, 0.12, PITCH, IVORY, 0.93)
	if bay % 2 == 0:
		_part(0.024, 1.6, PITCH * 0.5 + offset - 0.15, 0.063, 3.2, 0.11, STONE)
	_window(site, w, close)
	if kind == "balcony":
		_balcony(site.width, absf(site.rail.x - site.wall.x), close)
	elif kind == "cage":
		_cage(site.width, close)

	if canopy:
		_canopy(2.80 if kind == "cage" else w + 0.46, close)
	if roof:
		_roof(bay, offset)


func _window(site: Dictionary, width: float, close: bool) -> void:
	var opening: bool = site.kind == "open" or (site.kind == "balcony" and _seed > 0.37)
	var hero: bool = site.side == -1 and site.bay == 0 and site.floor == 3
	var louvers: bool = site.side > 0 and (
			(site.bay == 2 and site.floor == 4) or (site.bay == 3 and site.floor == 3)
			or (site.bay == 4 and site.floor == 2) or (site.bay == 9 and site.floor == 3)
			or (site.bay == 10 and site.floor == 4))
	opening = opening or hero or louvers
	var paint := GREEN if _seed > 0.14 or hero or louvers else IVORY
	var h := width * 0.5
	var sill_length: float = site.width if site.kind in ["window","open"] else width + 0.18
	var fitted: bool = site.floor >= 2 and (site.bay < 3 or site.bay in [5, 8, 9, 10] or site.bay >= 13)
	var nosing: bool = close and site.kind != "cage"
	_part(0.063 if nosing else 0.078, 0.719, 0, 0.374 if nosing else 0.404, 0.122, sill_length, STONE)
	if nosing:
		_part(0.144, 0.650, 0, 0.214, 0.021, sill_length - 0.079, PLASTER, 0.76)
		_part(0.265, 0.754, 0, 0.03, 0.052, sill_length, IVORY, 0.94)
		_part(0.258, 0.705, 0, 0.016, 0.046, sill_length, STONE, 0.85)
	_part(0.072, 2.712, 0, 0.24, 0.084, width + 0.26, IVORY)
	for s in [-1.0, 1.0]:
		_part(0, 1.729, s * (h - 0.039), 0.15, 1.92, 0.094, paint)
		if close:
			_part(0.032, 1.745, s * (h + 0.048), 0.114, 1.915, 0.084, IVORY)
	_part(0, 0.831, 0, 0.152, 0.092, width, paint)
	_part(0, 2.639, 0, 0.152, 0.089, width, paint)
	_part(0, 2.246, 0, 0.156, 0.096, width, paint)
	_part(-0.024, 2.45, 0, 0.032, 0.32, width - 0.084, GLASS, 0.80)
	if not hero and _awning == 1:
		for end in [-1.0, 1.0]:
			_part(0.021, 2.45, end*width*0.154, 0.092, 0.316, 0.045, paint)
	else:
		_part(0.021, 2.45, 0, 0.097, 0.316, 0.064, paint)
	if hero:
		for s in [-1.0, 1.0]:
			_part(0.034, 2.45, s * h * 0.5, 0.042, 0.34, 0.024, paint)
			_part(0.008, 2.45 + s * 0.123, 0, 0.041, 0.02, width - 0.11, paint)
		_part(0.088, 2.274, 0, 0.036, 0.023, width, paint)
		_part(0.105, 2.304, 0, 0.067, 0.014, width, COPPER)
	if not opening and not close:
		_part(0.0, 1.54, 0, 0.03, 1.34, width - 0.062, GLASS)
		_part(0.0, 1.54, 0, 0.1, 1.4, 0.079, paint)
		return
	for s in [-1.0, 1.0]:
		var angle := 0.0
		if opening:
			angle = (0.73 + 0.61 * _seed) if s > 0.0 else (0.27 + 0.92 * _seed)
			if hero:
				angle = 0.61 if s > 0.0 else 0.80
			if louvers:
				angle = (0.82 if site.bay == 9 else 1.25) if s > 0.0 else 0.67
		var leaf := h - 0.093
		if site.kind == "balcony":
			var reach := 0.60 if site.bay == 0 else 0.78
			angle = minf(angle, asin(minf(1.0, reach / leaf)))
		var x := 0.058 + sin(angle) * leaf * 0.5
		var z: float = s * leaf * (1.0 - 0.5 * cos(angle))
		var yaw: float = -s * angle
		if louvers and (s > 0.0 or site.bay == 2):
			for slat in 14:
				_part(x, 0.932 + slat * 0.094, z, 0.109, 0.033, leaf - 0.071,
					GREEN, 0.91 + 0.08 * sin(slat), yaw, -0.72)
		else:
			_part(x - 0.006, 1.535, z, 0.018, 1.29, leaf - 0.084, GLASS, 0.94, yaw)
		for edge in [-1.0, 1.0]:
			var dz: float = edge * (leaf - 0.067) * 0.5
			_part(x + sin(yaw)*dz, 1.537, z + cos(yaw)*dz, 0.083, 1.318, 0.065, paint, 1.0, yaw)
			_part(x, 1.537 + edge * 0.629, z, 0.082, 0.064, leaf, paint, 1.0, yaw)
			if fitted:
				var dz_stop: float = edge * (leaf * 0.5 - 0.073)
				var stop_x := x + sin(yaw) * dz_stop + cos(yaw) * 0.017
				var stop_z: float = z + cos(yaw) * dz_stop - sin(yaw) * 0.017
				_part(stop_x, 1.537, stop_z, 0.028, 1.198, 0.019, paint, 0.70, yaw)
				_part(x + cos(yaw) * 0.017, 1.537 + edge * 0.588, z - sin(yaw) * 0.017,
					0.027, 0.018, leaf - 0.13, paint, 0.77, yaw)
		if close:
			var transom := 1.83 if _awning == 1 else 1.76
			if not louvers and _awning == 3:
				_part(x, 1.309, z, 0.078, 0.038, leaf, paint, 0.98, yaw)
			_part(x, transom, z, 0.081, 0.043, leaf, paint, 0.98, yaw)
			if opening:
				_hardware(x, z, yaw, leaf, s, fitted)
	if opening and close and not Rooms.furnished(site.bay,site.floor):
		for j in range(10 if hero else 5):
			var gather := 0.064 * j
			_part(-0.22 + 0.037 * sin(j * 2.4), 1.55, -h + gather + 0.071, 0.086,
				1.38 + 0.071 * sin(j), 0.095, FABRIC, 0.76 + 0.24 * sin(j * 1.61))
		_part(-0.39, 1.98, 0, 0.61, 0.048, width - 0.15, WOOD, 0.68)
		_part(-0.405, 2.07, h * 0.54, 0.16, 0.18, 0.16, IVORY, 0.72)


func _hardware(x: float, z: float, yaw: float, leaf: float, hand: float, fitted: bool) -> void:
	var cs := cos(yaw)
	var sn := sin(yaw)
	var grip := -hand * (leaf * 0.5 - 0.031)
	var latch := Vector2(x, z) + Vector2(sn, cs) * grip
	_part(latch.x + cs * 0.047, 1.51, latch.y - sn * 0.047, 0.024, 0.137, 0.045, COPPER, 0.96, yaw)
	if not fitted:
		_part(latch.x + cs * 0.077, 1.558, latch.y - sn * 0.077, 0.053, 0.027, 0.027, TARNISH, 0.99, yaw)
		_part(latch.x + cs * 0.106, 1.509, latch.y - sn * 0.106, 0.021, 0.115, 0.024, COPPER, 1.0, yaw)
		return

	var axis := Vector3(cs, 0.0, -sn)
	var mount := Vector3(latch.x, 1.51, latch.y) + axis * 0.059
	var stem := mount + Vector3.UP * 0.027
	var bend := stem + axis * 0.059
	_pin(stem, stem + axis * 0.009, 0.019, COPPER)
	_pin(stem + axis * 0.007, bend, 0.009, TARNISH)
	_pin(bend - Vector3.UP * 0.096, bend + Vector3.UP * 0.01, 0.011, COPPER)
	for y in [-0.052, 0.052]:
		var screw: Vector3 = mount + Vector3.UP * y
		_pin(screw, screw + axis * 0.005, 0.0056, TARNISH)
	for y in [1.054, 2.013]:
		var hinge := Vector3(0.078, y, hand * leaf)
		_pin(hinge - Vector3.UP * 0.081, hinge + Vector3.UP * 0.081, 0.018, COPPER)
		_pin(hinge - Vector3.UP * 0.029, hinge + Vector3.UP * 0.029, 0.020, TARNISH)


func _pin(a: Vector3, b: Vector3, radius: float, finish: int) -> void:
	var flip := Vector3(_normal, 1.0, 1.0)
	var delta := (b - a) * flip
	var rotation := Basis(Quaternion(Vector3.UP, delta.normalized()))
	var scale3d := Basis.from_scale(Vector3(radius*2.0, delta.length(), radius*2.0))
	_fittings.append(Transform3D(rotation * scale3d, _frame + (a+b)*flip*0.5))
	_brass.append(Color(float(finish) / 255.0, 1.0, absf(_frame.x)*0.125, 0.0))


func _balcony(width: float, depth: float, close: bool) -> void:
	var h := width * 0.5
	var stone := STONE if _seed > 0.17 else IVORY
	var stretch := Vector3(depth / Terrace.DEPTH, 1, h / Terrace.HALF)
	var turn := Basis(Vector3.UP, PI) if _normal < 0 else Basis.IDENTITY
	_terraces.append(Transform3D(turn * Basis.from_scale(stretch), _frame))
	_cement.append(Color(float(stone) / 255.0, 1.0, absf(_frame.x) * 0.125, 0.0))

	var straight := (Terrace.HALF - Terrace.TURN) * stretch.z
	var spacing := _balusters(straight, close)
	for z in spacing:
		var post := 0.083 if _rail == Rail.PAIRED else (0.101 if _rail == Rail.CROSSBAR else 0.122)
		_part(depth - 0.084, 0.50, z, 0.113, 0.72, post, stone)
		if _rail == Rail.COLLARED and close:
			_part(depth - 0.085, 0.184, z, 0.143, 0.069, 0.161, stone, 0.92)
			_part(depth - 0.085, 0.828, z, 0.143, 0.045, 0.157, stone, 0.96)
	if _rail == Rail.CROSSBAR:
		_part(depth - 0.083, 0.681, 0, 0.091, 0.056, 2.0 * straight, stone, 0.94)
	for s in [-1.0, 1.0]:
		_part(depth - 0.15 * stretch.x, 0.50, s * (h - 0.15 * stretch.z),
				0.112, 0.72, 0.119, stone, 1.0, -s * PI * 0.25)
		var n := 4 if close else 2
		if _rail == Rail.CROSSBAR:
			var start := 0.096
			var finish := depth - Terrace.TURN * stretch.x
			_part((start+finish)*0.5, 0.681, s*(h-0.081), finish-start, 0.056, 0.083, stone, 0.94)
		for j in n:
			var x := lerpf(0.096, depth - Terrace.TURN * stretch.x, float(j) / (n - 1))
			_part(x, 0.50, s * (h - 0.081), 0.108, 0.72, 0.099, stone)
		if close:
			_part(0.14, -0.29, s * (h - 0.32), 0.31, 0.282, 0.134, PLASTER)
			_part(depth * 0.32, -0.29, s * (h - 0.32), depth * 0.58, 0.084, 0.11, STONE, 0.93, 0, 0.48)


func _balusters(half: float, close: bool) -> PackedFloat32Array:
	var positions := PackedFloat32Array()
	if _rail == Rail.PAIRED:
		var pairs := 7 if close else 6
		for i in pairs:
			var z := lerpf(-half,half-0.146,float(i) / (pairs-1))
			positions.append(z)
			positions.append(z+0.146)
	else:
		var count := 10 if close else 7
		if _rail == Rail.COLLARED:
			count = 9
		elif _rail == Rail.CROSSBAR:
			count = 11
		for i in count+1:
			positions.append(lerpf(-half,half,float(i) / count))
	return positions


func _cage(width: float, close: bool) -> void:
	# The sill is the inner part of the shelf. The steel angles meet its front edge.
	_part(0.458, 0.722, 0, 0.356, 0.116, width + 0.071, TARNISH)
	_part(0.624, 0.747, 0, 0.041, 0.067, width + 0.084, IRON)
	_part(0.313, 2.713, 0, 0.649, 0.067, width + 0.071, TARNISH)
	var guides := [0.857, 1.838, 2.25] if _awning < 2 else [0.857, 1.175, 1.866, 2.36]
	for y in guides:
		_part(0.582, y, 0, 0.034, 0.04, width, IRON)
	var n := (14 if _awning == 1 else 16) if close else 10
	for j in n + 1:
		var z := width * (float(j) / n - 0.5)
		_part(0.602, 1.73, z, 0.029, 1.915, 0.024, IRON)
	for s in [-1.0, 1.0]:
		var end: float = s * width * 0.5
		_part(0.14, 0.719, end, 0.28, 0.122, 0.084, IRON)
		_part(0.022, 1.723, end, 0.052, 2.04, 0.047, TARNISH)
		for j in (4 if close else 2):
			_part(0.124 + j * 0.122, 1.73, end, 0.027, 1.915, 0.027, IRON)
		for y in guides:
			_part(0.302, y, end, 0.60, 0.038, 0.032, IRON)
		_strut(Vector2(0.01, 0.332), Vector2(0.561, 0.661), s * width * 0.38)
		if close:
			_part(0.023, 0.487, s * width * 0.38, 0.047, 0.407, 0.074, TARNISH)


func _strut(a: Vector2, b: Vector2, z: float) -> void:
	var midpoint := (a + b) * 0.5
	_part(midpoint.x, midpoint.y, z, a.distance_to(b) + 0.024, 0.043, 0.043,
			TARNISH, 0.94, 0, (b - a).angle())


func _canopy(width: float, close: bool) -> void:
	var metal := ZINC if _awning != 2 else TARNISH
	_part(0.493, 2.766, 0, 1.052, 0.058, width, metal, 1.0, 0, -0.29)
	_part(0.991, 2.574, 0, 0.043, 0.104, width + 0.041, metal)
	for s in [-1.0, 1.0]:
		var rail_z: float = s * (width * 0.5 - 0.081)
		_strut(Vector2(0.018, 2.27), Vector2(0.786, 2.648), rail_z)
		_part(0.028, 2.56, rail_z, 0.065, 0.68, 0.072, TARNISH, 0.90)
		_part(0.438, 2.729, rail_z, 0.90, 0.056, 0.064, TARNISH, 0.84, 0, -0.29)
	if close:
		# Standing seams on folded panels, or narrow raised ribs on pressed zinc.
		var count: int = [9, 6, 12, 7][_awning]
		for j in count+1:
			var z := (width - 0.032)*(float(j) / count - 0.5)
			_part(0.503, 2.795, z, 1.053, 0.038, 0.032, metal, 1.0, 0, -0.29)
			if _awning == 1 and j < count:
				_part(0.503, 2.793, z + 0.064, 1.052, 0.036, 0.032, metal, 0.91, 0, -0.29)
		if _awning in [1,3]:
			_part(1.005, 2.551, 0, 0.027, 0.024, width + 0.036, IVORY if _awning == 1 else IRON, 0.97)
			if _awning == 3:
				for j in count:
					var z := width * ((j+0.5) / count - 0.5)
					_pin(Vector3(1.011,2.589,z),Vector3(1.021,2.589,z),0.011,IRON)


func _roof(bay: int, offset: float) -> void:
	_part(-2.33, 3.204, offset, 5.23, 0.149, PITCH, STONE)
	_part(-0.092, 3.42, offset, 0.24, 0.40, PITCH, TILE)
	_part(-0.096, 3.618, offset, 0.31, 0.079, PITCH, IVORY)
	if bay % 3 == 0:
		_part(-1.71, 3.93, offset, 2.15, 1.45, 1.89, TILE)
		_part(-1.71, 4.706, offset, 2.27, 0.113, 2.02, STONE)
	if bay % 4 == 1:
		_part(-0.72, 4.36, 0.75, 0.046, 2.47, 0.042, TARNISH)
		_part(-0.72, 5.42, 0.75, 0.039, 0.044, 1.28, TARNISH)
		for j in 6:
			_part(-0.72, 5.42, 0.22 + 0.214 * j, 0.69 - 0.067 * j, 0.027, 0.027, TARNISH)


func _curtain() -> void:
	var sheer := MeshInstance3D.new()
	var cloth := PlaneMesh.new()
	cloth.subdivide_width = 36
	cloth.subdivide_depth = 24
	sheer.mesh = cloth
	sheer.position = Vector3(-5.31, 10.85, -2.185)
	sheer.extra_cull_margin = 1.5
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/architecture/voile.gdshader")
	sheer.material_override = material
	add_child(sheer)


func pose(t: float, swell: float) -> void:
	_windows.set_shader_parameter("breeze", Vector2(t, swell))
	_rooms.shade.set_shader_parameter("breeze", Vector2(t,swell))
