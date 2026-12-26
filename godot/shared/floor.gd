extends Node3D
## The journey owns the presentation layer. Chapters only work in logical pixels.
const StageKit := preload("res://shared/stage.gd")
var lens := Camera3D.new()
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
	lens.fov = 48.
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
	return lens.unproject_position(world)*Vector2(1600,900)/get_viewport().get_visible_rect().size


func hint(text: String, point := Vector2.ZERO, delta := Vector2.ZERO) -> void:
	instruction = text
	marker = point
	arrow = delta


func finish() -> void:
	completed = true
	marker = Vector2.ZERO


func build() -> void:
	pass


func tick(_dt: float) -> void:
	pass


func press(_p: Vector2) -> void:
	pass


func drag(_p: Vector2) -> void:
	pass


func release(_p: Vector2) -> void:
	pass


func cancel() -> void:
	pass
