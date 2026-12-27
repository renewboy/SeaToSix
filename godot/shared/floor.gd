extends Node3D
signal discovery(id: int)
signal trinket(key: StringName, lingered: bool)
var unlocked: Dictionary = {}
## The journey owns the presentation layer. Chapters only work in logical pixels.
const StageKit := preload("res://shared/stage.gd")
var lens := preload("res://shared/lens.gd").new()
var sun := DirectionalLight3D.new()
var environment: Environment
var contact: ShaderMaterial
var materials := StageKit.new()
var sound := preload("res://sound/shore.gd").new()
var built := false
var gradual := false
var batches := 0
var can_prepare: Callable
var clock := 0.
var memory: Dictionary = {}
var tide_state: RefCounted
## Gesture outcome and the projected point where the material takes the wave.
## The director resets these on press. An exploratory gesture can be neutral.
var wave_result := 0
var wave_edge := Vector2.ZERO
var wave_kind := &""
var immediate_hint := false
var completed := false
var instruction := ""
var marker := Vector2.ZERO
var arrow := Vector2.ZERO


func _ready() -> void:
	environment = StageKit.daylight(self,sun)
	sun.directional_shadow_max_distance = 22.
	add_child(lens)
	lens.near = .035
	lens.far = 1200.
	lens.angle = 48.
	lens.current = true
	contact = StageKit.occlusion(lens,.45)
	add_child(sound)
	await next_frame()
	await build()
	tick(0.)
	built = true


func next_frame() -> void:
	if gradual:
		batches += 1
		await get_tree().process_frame
		while can_prepare.is_valid() and not can_prepare.call():
			await get_tree().process_frame


func enter_room(story: Dictionary) -> void:
	memory = story
	clock = 0.
	completed = false
	hint("")
	rewind()
	tick(0.)


func rewind() -> void:
	pass


func _process(dt: float) -> void:
	clock += minf(dt,.08)
	tick(minf(dt,.08))


func advance(seconds: float) -> void:
	for i in ceili(seconds*60.):
		_process(1./60.)


func style(kind: String, dye: Color, seed_value := 0.) -> ShaderMaterial:
	return materials.style(kind,dye,seed_value)


func at(world: Vector3) -> Vector2:
	return lens.logical(world)


func hint(text: String, point := Vector2.ZERO, delta := Vector2.ZERO) -> void:
	instruction = text
	marker = point
	arrow = delta


func finish() -> void:
	completed = true
	marker = Vector2.ZERO


func build() -> void:
	pass


func preview_count() -> int:
	return 0


func prepare_view(_frame: int) -> void:
	pass


func tick(_dt: float) -> void:
	pass


func observe(_p: Vector2, _linger: float) -> void:
	pass


func press(_p: Vector2) -> void:
	pass


func drag(_p: Vector2) -> void:
	pass


func release(_p: Vector2) -> void:
	pass


func cancel() -> void:
	pass
