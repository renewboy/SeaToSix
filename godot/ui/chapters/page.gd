extends ColorRect
## A material close-up between floors. All motion samples one seekable clock.

const Cast := preload("res://ui/chapters/cast.gd")
const PLASTER := preload("res://materials/white_plaster_rough_01_diff_1k.jpg")
const COTTON := preload("res://materials/cotton_jersey_diff_1k.jpg")
const OAK := preload("res://materials/wood_table_001_diff_1k.jpg")
const STOCK := [null, PLASTER, COTTON, OAK, PLASTER, PLASTER, COTTON, OAK]
const PRINTS := [
	null,
	preload("res://ui/chapters/tide.gdshader"),
	preload("res://ui/chapters/alley.gdshader"),
	preload("res://ui/chapters/supper.gdshader"),
	preload("res://ui/chapters/echo.gdshader"),
	preload("res://ui/chapters/summer.gdshader"),
	preload("res://ui/chapters/home.gdshader"),
	preload("res://ui/chapters/return.gdshader"),
]

class TypeStrip extends Node2D:
	const FONT := preload("res://ui/display.ttf")
	var line: String

	func _draw() -> void:
		for i in line.length():
			draw_string(FONT, Vector2(i * 192 + 8, 162), line[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 176)


var _plate: ShaderMaterial
var _floor := 0
var _press := SubViewport.new()
var _strip := TypeStrip.new()
var _prop: SubViewport


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	_press.size = Vector2i(1920, 192)
	_press.transparent_bg = true
	_press.disable_3d = true
	_press.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_press)
	_press.add_child(_strip)


func close() -> void:
	if _floor == 0:
		return
	hide()
	if is_instance_valid(_prop):
		_prop.queue_free()
		_prop = null
	_floor = 0
	material = null
	_plate = null


func _open(index: int, caption: String) -> void:
	close()
	_floor = index
	_plate = ShaderMaterial.new()
	material = _plate
	_strip.line = caption
	_strip.queue_redraw()
	_press.render_target_update_mode = SubViewport.UPDATE_ONCE
	_plate.shader = PRINTS[index]
	_plate.set_shader_parameter("type_strip", _press.get_texture())
	_plate.set_shader_parameter("surface", STOCK[index])
	if index in [1, 2, 4, 7]:
		_prop = Cast.new()
		add_child(_prop)
		(_prop as Cast).prepare(index, _plate)
	elif index == 5:
		_prop = SubViewport.new()
		_prop.size = Vector2i(1200, 1200)
		_prop.disable_3d = true
		_prop.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(_prop)
		_prop.add_child(preload("res://floors/summer/crayon.gd").new())
		_plate.set_shader_parameter("mural", _prop.get_texture())
	show()


# The first gesture stays in sync with its sound. Over the following second,
# gently settle into a slower camera move, reaching the last key at the cut.
static func motion_time(elapsed: float, duration: float) -> float:
	const END := 2.45
	const BEAT := .55
	if elapsed<=BEAT:
		return elapsed
	var speed := (END-BEAT-.5)/(duration-BEAT-.5)
	var u := clampf(elapsed-BEAT,0.,1.)
	return BEAT+u-.5*(1.-speed)*u*u+speed*maxf(0.,elapsed-BEAT-1.)


func sample_at(index: int, caption: String, edges: Vector2, elapsed: float, opacity: float,
		duration := 2.45) -> void:
	var moment := motion_time(elapsed,duration)
	if index == 0 or opacity <= 0.0:
		close()
		return
	if index != _floor:
		_open(index, caption)
	if _prop is Cast:
		(_prop as Cast).pose(moment,elapsed)
	position = -edges
	size = Vector2(1600, 900) + 2.0 * edges
	_plate.set_shader_parameter("margin", edges)
	_plate.set_shader_parameter("coverage", opacity)
	_plate.set_shader_parameter("time_s", moment)
	_plate.set_shader_parameter("air_s", elapsed)
