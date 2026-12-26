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

enum { TILE, RENDER, COOL, STONE, IVORY, GREEN, IRON, GLASS, INTERIOR, WOOD, FABRIC, ZINC, TARNISH, PLASTER, COPPER }
const Terrace := preload("res://world/architecture/terrace.gd")
const FINISH := preload("res://world/architecture/weather.gdshader")

var sites: Array[Dictionary] = []
var _frame := Vector3.ZERO
var _normal := 1.0
var _seed := 0.0
var _boxes: Array[Transform3D] = []
var _paint: PackedColorArray = []
var _terraces: Array[Transform3D] = []
var _cement: PackedColorArray = []
var _weathered := ShaderMaterial.new()
var _flower_shader := ShaderMaterial.new()
var _glazing: Array[Transform3D] = []
var _glass_color: PackedColorArray = []


func setup() -> void:
	for side in [-1, 1]:
		for bay in WEST.size():
			var rise := HEIGHTS[0 if side < 0 else 1][bay] as int
			for floor_id in rise:
				var site := _site(side, bay, floor_id)
				sites.append(site)
				_frame = site.wall
				_normal = -side
				_seed = fposmod(0.727 * bay + floor_id * 0.372 + 0.112 * side, 1.0)
				_build(site, floor_id == rise - 1)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 5
	var marks := noise.get_seamless_image(384, 384)
	marks.generate_mipmaps()
	_weathered.shader = FINISH
	_weathered.set_shader_parameter("weather", ImageTexture.create_from_image(marks))
	_batch(_boxes, _paint, BoxMesh.new(), _weathered)
	_batch(_terraces, _cement, Terrace.new().bake(), _weathered)
	var windows := ShaderMaterial.new()
	windows.shader = preload("res://world/architecture/glass.gdshader")
	_batch(_glazing, _glass_color, BoxMesh.new(), windows, true)
	_terraces.clear()
	_cement.clear()
	_boxes.clear()
	_paint.clear()
	_glazing.clear()
	_glass_color.clear()
	_curtain()
	var chime := preload("res://world/architecture/chime.gd").new()
	chime.position = Vector3(-4.48, 11.69, -2.31)
	chime.build()
	add_child(chime)
	_planters()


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
		rail_height = 0.72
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
	var pigment := Color(float(finish) / 255.0, tone, _seed, 1.0)
	if finish == GLASS and yaw != 0.0:
		_glazing.append(Transform3D(basis, origin))
		_glass_color.append(pigment)
	else:
		_boxes.append(Transform3D(basis, origin))
		_paint.append(pigment)


func _build(site: Dictionary, roof: bool) -> void:
	var bay: int = site.bay
	var level: int = site.floor
	var kind: String = site.kind
	var close := bay <= 5 or (bay <= 12 and level in [2, 3, 4])
	var w := 1.84 + (0.16 if bay % 3 == 2 else 0.0)
	var offset := 0.30 if site.side == -1 and bay == 0 else 0.0
	var wall_style: int = [TILE, RENDER, COOL, TILE, RENDER, PLASTER][(bay / 2 + int(site.side > 0)) % 6]
	var tone := 0.91 + 0.082 * fposmod(0.936 * floorf(bay * 0.5), 1.0)
	if bay < 2:
		tone = 0.99

	# Full-depth piers, lintel and apron leave a genuine recess for the room.
	for s in [-1.0, 1.0]:
		var span: float = PITCH * 0.5 + s * offset - w * 0.5
		_part(-2.5, 1.6, s * (w + span) * 0.5, 5.0, STOREY, span, wall_style, tone)
	_part(-2.5, 0.35, 0, 5.0, 0.7, w, wall_style, tone)
	_part(-2.5, 2.94, 0, 5.0, 0.52, w, wall_style, tone)
	_part(-2.91, 1.69, 0, 4.18, 1.98, w, INTERIOR, 0.76 + 0.22 * _seed)
	_part(0.024, 3.09, offset, 0.091, 0.12, PITCH, IVORY, 0.93)
	if bay % 2 == 0:
		_part(0.024, 1.6, PITCH * 0.5 + offset - 0.15, 0.063, 3.2, 0.11, STONE)
	_window(site, w, close)
	if kind == "balcony":
		_balcony(site.width, absf(site.rail.x - site.wall.x), close)
	elif kind == "cage":
		_cage(site.width, close)

	if (kind == "cage" or (kind != "balcony" and _seed > 0.52)) and bay > 0:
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
	_part(0.079, 0.716, 0, 0.41, 0.128, width + 0.27, STONE)
	_part(0.072, 2.712, 0, 0.24, 0.084, width + 0.26, IVORY)
	for s in [-1.0, 1.0]:
		_part(0, 1.729, s * (h - 0.039), 0.15, 1.92, 0.094, paint)
		if close:
			_part(0.032, 1.745, s * (h + 0.048), 0.114, 1.915, 0.084, IVORY)
	_part(0, 0.831, 0, 0.152, 0.092, width, paint)
	_part(0, 2.639, 0, 0.152, 0.089, width, paint)
	_part(0, 2.246, 0, 0.156, 0.096, width, paint)
	_part(-0.024, 2.45, 0, 0.032, 0.32, width - 0.084, GLASS, 0.80)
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
				angle = 1.03 if s > 0.0 else 1.29
			if louvers:
				angle = (0.82 if site.bay == 9 else 1.25) if s > 0.0 else 0.67
		var leaf := h - 0.093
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
		if close:
			_part(x, 1.76, z, 0.081, 0.043, leaf, paint, 0.98, yaw)
			if opening:
				_part(x - s * sin(yaw) * leaf * 0.45 + 0.036, 1.51,
					z - s * cos(yaw) * leaf * 0.45, 0.055, 0.134, 0.034, COPPER, 1.0, yaw)
	if opening and close:
		if site.side == 1 and site.bay == 8 and site.floor == 3:
			_part(-0.38, 2.03, 0.04, 0.24, 0.043, 0.31, WOOD)
			_part(-0.36, 2.07, 0.04, 0.22, 0.038, 0.27, IVORY)
			_part(-0.40, 2.11, 0.04, 0.22, 0.042, 0.29, GREEN)
		for j in range(10 if hero else 5):
			var gather := 0.064 * j
			_part(-0.22 + 0.037 * sin(j * 2.4), 1.55, -h + gather + 0.071, 0.086,
				1.38 + 0.071 * sin(j), 0.095, FABRIC, 0.76 + 0.24 * sin(j * 1.61))
		_part(-0.39, 1.98, 0, 0.61, 0.048, width - 0.15, WOOD, 0.68)
		_part(-0.405, 2.07, h * 0.54, 0.16, 0.18, 0.16, IVORY, 0.72)


func _balcony(width: float, depth: float, close: bool) -> void:
	var h := width * 0.5
	var stone := STONE if _seed > 0.17 else IVORY
	var stretch := Vector3(depth / Terrace.DEPTH, 1, h / Terrace.HALF)
	var turn := Basis(Vector3.UP, PI) if _normal < 0 else Basis.IDENTITY
	_terraces.append(Transform3D(turn * Basis.from_scale(stretch), _frame))
	_cement.append(Color(float(stone) / 255.0, 1.0, _seed, 0.0))

	var count := 10 if close else 6
	var straight := (Terrace.HALF - Terrace.TURN) * stretch.z
	for j in count + 1:
		var z := lerpf(-straight, straight, float(j) / count)
		_part(depth - 0.084, 0.50, z, 0.113, 0.72, 0.122, stone)
	for s in [-1.0, 1.0]:
		_part(depth - 0.15 * stretch.x, 0.50, s * (h - 0.15 * stretch.z),
				0.112, 0.72, 0.119, stone, 1.0, -s * PI * 0.25)
		var n := 4 if close else 2
		for j in n:
			var x := lerpf(0.096, depth - Terrace.TURN * stretch.x, float(j) / (n - 1))
			_part(x, 0.50, s * (h - 0.081), 0.108, 0.72, 0.099, stone)
		if close:
			_part(0.14, -0.29, s * (h - 0.32), 0.31, 0.282, 0.134, PLASTER)
			_part(depth * 0.32, -0.29, s * (h - 0.32), depth * 0.58, 0.084, 0.11, STONE, 0.93, 0, 0.48)

func _cage(width: float, close: bool) -> void:
	_part(0.315, 0.674, 0, 0.658, 0.092, width + 0.071, TARNISH)
	_part(0.317, 2.57, 0, 0.654, 0.072, width + 0.071, TARNISH)
	for y in [0.84, 1.91, 2.26]:
		_part(0.583, y, 0, 0.032, 0.034, width, IRON)
	var n := 16 if close else 8
	for j in n + 1:
		var z := width * (float(j) / n - 0.5)
		_part(0.602, 1.65, z, 0.029, 1.96, 0.024, IRON)
	for s in [-1.0, 1.0]:
		for j in (4 if close else 2):
			_part(0.075 + j * 0.141, 1.65, s * width * 0.5, 0.027, 1.96, 0.026, IRON)
		_part(0.25, 0.49, s * width * 0.38, 0.59, 0.052, 0.046, TARNISH, 0.93, 0, 0.55)


func _canopy(width: float, close: bool) -> void:
	var green := ZINC if _seed < 0.85 else TARNISH
	_part(0.493, 2.766, 0, 1.052, 0.058, width, green, 1.0, 0, -0.29)
	_part(0.991, 2.574, 0, 0.043, 0.104, width + 0.041, green)
	for s in [-1.0, 1.0]:
		_part(0.372, 2.426, s * (width * 0.5 - 0.089), 0.806, 0.044, 0.046, IRON, 0.62, 0, 0.493)
	if close:
		for j in 10:
			_part(0.51, 2.795, width * (float(j) / 9.0 - 0.5), 1.06, 0.038, 0.032, ZINC, 1.0, 0, -0.29)


func _roof(bay: int, offset: float) -> void:
	_part(-2.33, 3.204, offset, 5.23, 0.149, PITCH, STONE)
	_part(-0.092, 3.42, offset, 0.24, 0.40, PITCH, PLASTER)
	_part(-0.096, 3.618, offset, 0.31, 0.079, PITCH, IVORY)
	if bay % 3 == 0:
		_part(-1.71, 3.93, offset, 2.15, 1.45, 1.89, PLASTER)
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
	sheer.position = Vector3(-5.31, 10.85, -2.04)
	sheer.extra_cull_margin = 1.5
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/architecture/voile.gdshader")
	sheer.material_override = material
	add_child(sheer)


func pose(t: float, swell: float) -> void:
	_flower_shader.set_shader_parameter("weather", Vector2(t, swell))


func _planters() -> void:
	# Window boxes on the walk to the harbour, indexed by side, bay and floor.
	var boxes := {
		Vector3i(-1, 5, 3): [-0.45, 0.03],
		Vector3i(1, 6, 3): [0.54],
		Vector3i(-1, 8, 4): [-0.18, 0.28],
		Vector3i(-1, 9, 3): [0.32, -0.12, -0.80],
		Vector3i(-1, 10, 4): [-0.42],
		Vector3i(1, 8, 3): [-0.41],
		Vector3i(1, 9, 4): [-0.7, -0.23],
		Vector3i(1, 10, 3): [-0.54, 0.32],
		Vector3i(1, 12, 2): [-0.23],
		Vector3i(-1, 13, 3): [0.0],
	}
	var stems := preload("res://world/details/surface.gd").new()
	var plant := preload("res://world/details/bougainvillea.gd").new(stems)
	plant.rng.seed = 52605
	for site in sites:
		var key := Vector3i(site.side, site.bay, site.floor)
		if key == Vector3i(1, 3, 2):
			_thermos(stems, site.wall + Vector3(-0.38, 0.72, -0.68))
		elif key == Vector3i(1, 8, 3):
			_thermos(stems, site.wall + Vector3(0.34, 0.703, 0.01))
		if not boxes.has(key):
			continue
		var hanging: bool = site.kind in ["cage", "balcony"]
		var offsets: Array = boxes[key]
		for j in offsets.size():
			var anchor: Vector3 = site.rail + Vector3.BACK * offsets[j]
			var vigorous: bool = j == 0 and site.bay < 12
			plant.pot(anchor, Vector3.LEFT * site.side, j != 1, hanging, vigorous)
			if site.bay == 9 and j == 0:
				var pivot := anchor - Vector3.BACK * (0.78 if site.side < 0 else 0.0)
				plant.trailing_vines(pivot, site.side < 0)
	var group := MeshInstance3D.new()
	group.mesh = stems.bake()
	_flower_shader.shader = preload("res://world/details/balcony.gdshader")
	group.material_override = _flower_shader
	add_child(group)


func _thermos(mesh: RefCounted, p: Vector3) -> void:
	# A five-petal enamel stamp faces the alley.
	var steel := Color("ceae84")
	var red := Color("dc3520")
	var cream := Color("ffefc3")
	var up := Vector3.UP
	var front := Vector3(-0.71, 0, 0.704)
	var side := front.cross(up)
	mesh.rod(p,p + 0.04 * up,0.105,steel,16,0.11,true)
	mesh.rod(p + 0.04 * up,p + 0.451 * up,0.105,red,16,0.101,true)
	mesh.rod(p + 0.451 * up,p + 0.482 * up,0.102,cream,16,0.079,true)
	mesh.rod(p + 0.482 * up,p + 0.52 * up,0.08,steel,16,0.062,true)
	mesh.rod(p + 0.52 * up,p + 0.55 * up,0.063,red,16,0.056,true)
	var last := p + 0.403 * up + 0.09 * side
	for i in 8:
		var a := PI * i / 7.0
		var elbow := p + up * (0.28 + 0.129 * cos(a)) + side * (0.096 + 0.085 * sin(a))
		mesh.rod(last,elbow,0.016,Color("873b22"),7)
		last = elbow
	var heart := p + up * 0.27 + front * 0.102
	for i in 5:
		var angle := TAU * i / 5.0
		var center := heart + (side * sin(angle) + up * cos(angle)) * 0.022
		mesh.rod(center,center + front * 0.003,0.014,cream,7,-1.0,true)
	mesh.rod(heart,heart + front * 0.005,0.009,steel,8,-1.0,true)
