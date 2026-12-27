extends Node3D

## Screen-space controls, in pixels on the 1600 by 900 stage.
const COTTON := preload("res://cloth/cotton.gdshader")
const PINS := [Vector2(0.0, 0.069), Vector2(0.082, 0.0),
		Vector2(0.0, 0.037), Vector2(0.145, 0.0)]
const SAG := [0.113, 0.030, 0.087, 0.098]
# Center, reach and wrapped length of the main upturned corner.
const CURL := [Vector3(0.22, 0.28, 0.16), Vector3(0.57, 0.32, 0.135),
		Vector3(0.81, 0.23, 0.247), Vector3(0.17, 0.21, 0.097)]
const SEEDS := [0.6, 3.1, 5.35, 2.4]

var _cloth := MeshInstance3D.new()
var _dye := ShaderMaterial.new()
var _area: Rect2
var _kind: int
var _origin: Vector2
var _pull: Vector2
var _wave: Vector3
var _time: float
var _gust: float
var _slack: float
var _gather := 0.


func setup(area: Rect2, variant_id: int, shoal: Texture2D, whale: Texture2D) -> void:
	_area = area
	_kind = variant_id
	var kerchief := _kind == 3
	var grid := PlaneMesh.new()
	grid.size = area.size / 100.0
	grid.orientation = PlaneMesh.FACE_Z
	# Pins land on vertices. The bottom grip has an exact sample too.
	grid.subdivide_width = 149 if kerchief else 199
	grid.subdivide_depth = 103 if kerchief else 179
	_cloth.mesh = grid
	_cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloth.custom_aabb = AABB(Vector3(-4.0, -area.size.y / 100.0 - 4.0, -1.5),
			Vector3(area.size.x / 100.0 + 8.0, area.size.y / 100.0 + 8.0, 3.5))
	_dye.shader = COTTON
	_dye.set_shader_parameter("curl", CURL[_kind])
	_dye.set_shader_parameter("span", area.size)
	_dye.set_shader_parameter("pins", PINS[_kind])
	_dye.set_shader_parameter("seed_phase", SEEDS[_kind])
	_dye.set_shader_parameter("kerchief", kerchief)
	_dye.set_shader_parameter("shoal", shoal)
	_dye.set_shader_parameter("whale", whale)
	_dye.set_shader_parameter("inside_edges", Vector2(float(_kind!=0),float(_kind!=2)))
	_dye.set_shader_parameter("fabric", preload("res://materials/cotton_jersey_diff_1k.jpg"))
	_dye.set_shader_parameter("fabric_bump", preload("res://materials/cotton_jersey_nor_gl_1k.jpg"))
	_cloth.material_override = _dye
	add_child(_cloth)
	pose(0.0, Vector2.ZERO, Vector2.ZERO, Vector3.ZERO, 0.0)


func set_backdrop(texture: Texture2D) -> void:
	_dye.set_shader_parameter("courtyard", texture)


func set_lettering(strength: float) -> void:
	_dye.set_shader_parameter("title_ink",strength)


func project_whale(bounds: Vector4, opacity: float, opening: float) -> void:
	if _kind in [1,2]:
		_dye.set_shader_parameter("opening",Vector2(0.,opening) if _kind==1 else Vector2(opening,0.))
	_dye.set_shader_parameter("whale_bounds",bounds)
	_dye.set_shader_parameter("presence",opacity)


func pose(t: float, offset: Vector2, pull: Vector2, wave: Vector3, energy: float) -> void:
	_time = t
	_pull = pull
	_wave = wave
	_origin = _area.position + offset
	var seed_phase: float = SEEDS[_kind]
	var breeze := t * 1.13 + _area.position.x * 0.0021
	_gust = 0.51 + 0.32 * sin(breeze) + 0.17 * sin(1.69 * breeze + seed_phase)
	# The long middle sheet catches a gust above the line between its two pegs.
	var catch := 0.096 if _kind == 1 else 0.026
	_slack = SAG[_kind] - catch * _gust + 0.006 * sin(2.2 * breeze + seed_phase)
	_cloth.position = Vector3(_origin.x * 0.01, -_origin.y * 0.01, 1.98 if _kind == 3 else 0.0)
	_dye.set_shader_parameter("air", Vector3(t, _gust, _slack))
	_dye.set_shader_parameter("tug", pull)
	_dye.set_shader_parameter("wave", Vector3(wave.x - _origin.x, wave.y, wave.z))
	_dye.set_shader_parameter("tide", energy)


func take_in(rate: float) -> void:
	_gather = rate
	_cloth.position.z = 1.24
	_dye.set_shader_parameter("pulled_in",true)
	_dye.set_shader_parameter("gather_amount",rate)


func peg(right: bool) -> Vector2:
	var pins: Vector2 = PINS[_kind]
	var uv := Vector2(0.96, pins.y) if right else Vector2(0.04, pins.x)
	return _origin + _area.size * uv * Vector2(1.-.79*_gather,1.)


func hem() -> Vector2:
	return point(Vector2(0.5, 1.0))


# The neighbouring pieces have different heights, pegs and hemlines. Solve
# for a shared screen-space ordinate on each draped edge, above the rolled hem.
func edge_at_y(edge: float, y: float) -> float:
	var lo := 0.
	var hi := 1.
	for i in 8:
		var mid := (lo+hi)*.5
		if point(Vector2(edge,mid)).y<y:
			lo = mid
		else:
			hi = mid
	return point(Vector2(edge,(lo+hi)*.5)).x


## Evaluates the same projected surface as drape() in cotton.gdshader.
func point(uv: Vector2) -> Vector2:
	var pins: Vector2 = PINS[_kind]
	var seed_phase: float = SEEDS[_kind]
	var curl: Vector3 = CURL[_kind]
	var u := uv.x
	var v := uv.y
	var q := (u - 0.04) / 0.92
	var sag := 4.0 * q * (1.0 - q)
	var slope := lerpf(pins.x, pins.y, q)
	var phase := seed_phase + _time * 1.66
	var twist := 5.7 * v - 2.25 * u - phase + 0.54 * sin(phase * 0.71 + u * 4.2)
	var flap := 12.3 * u + 2.3 * sin(u * 4.3 + seed_phase + v) + phase - 3.9 * v
	var tip := 24.2 * u + seed_phase - v * 3.0 + _time * 2.72
	var v2 := v * v
	var lift := _gust * (0.62 + 0.38 * sin(flap * 0.51))
	var x := u + v * (-0.028 - 0.085 * _gust + 0.025 * sin(twist) + 0.012 * sin(2.24 * twist + u))
	x += v2 * (0.012 * sin(flap) + 0.015 * (u - 0.5))
	var y := slope * (1.0 - 0.53 * v) + 0.994 * v
	var arc_slack := _slack - 0.023 * sin(4.2 * u - phase * 0.39) + 0.006 * sin(tip)
	y += (maxf(0.0, sag) * arc_slack + abs(minf(0.0, sag)) * 0.11) * (1.0 - v) * (1.0 - v)
	y += v2 * (-0.063 * lift + 0.024 * sin(flap) + 0.008 * sin(tip) + 0.013 * sin(twist))

	# The hem winds around a moving axis. Once it passes 90 degrees, the reverse is visible.
	var grip := v2 * exp(-pow((u - 0.5) * (1.6 + 2.7 * v2), 2.0))
	var bend := (u - curl.x - 0.087 * sin(phase * 0.61)) / curl.y
	var roll := exp(-bend * bend) * (0.65 + 0.39 * _gust)
	var hem_wave := 0.5 + 0.5 * sin(17.5 * u + 1.5 * sin(5.42 * u + seed_phase) + phase * 0.76)
	var width := (0.028 + roll * curl.z + 0.049 * hem_wave)
	width *= 1.0 - minf(0.77, _pull.length() * 0.018) * grip
	var radius := width / (1.07 + 1.77 * roll + 0.68 * hem_wave)
	var free_end := maxf(0.0, v - 1.0 + width)
	var arc := free_end / radius
	y += sin(arc) * radius - free_end
	if _kind == 3:
		y += v2 * v2 * (0.008 - 0.008 * cos(u * TAU * 16.0))
	var xy := _area.size * Vector2(x, y)
	xy += _pull * grip
	var distance := (_origin.x + xy.x - _wave.x) / maxf(1.0, _wave.y)
	xy.y -= _wave.z * v * (0.36 + 0.64 * v) * exp(-1.65 * distance * distance)
	var hoist := minf(0.36*_area.size.y,maxf(0.0,-_pull.y))*grip
	xy.y += 8.4*(1.0-v)*v2*v2*hoist
	xy.x -= _gather*(.79*_area.size.x*u+103.*sin(PI*_gather)*v)
	xy.y += _gather*v*(12.*cos(TAU*7.*u)-58.)
	return _origin + xy


func tint(shoreline: float) -> void:
	_dye.set_shader_parameter("shoreline", shoreline)


func set_sewing(ink: Texture2D) -> void:
	_dye.set_shader_parameter("sewing", ink)
