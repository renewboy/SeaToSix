extends RefCounted
## One complete set of actors and the render targets they own.
const Sound := preload("res://sound/shore.gd")
const Grade := preload("res://world/evening.gdshader")
const Stage := preload("res://shared/stage.gd")
var scene: Node
var actor
var view: SubViewport
var picture: Sprite2D
var layers: Array[CanvasLayer] = []
var paused: Dictionary[SubViewport,int] = {}
var street := false
var warm := false
var stored := false
var flush := 0
var _entry: Transform3D
var _entry_fov := 0.
var _batches: Array = []
var _previous: Array = []
var _remaining := 0
var _ready_to_draw := false


func build(parent: Node, source: Resource, alley: bool, paced: bool, budget := Callable()) -> void:
	street = alley
	if street:
		actor = source.instantiate()
		scene = actor
		parent.add_child(scene)
		actor.set_process_input(false)
		actor.hud.journey = true
		for child in scene.get_children():
			if child is CanvasLayer:
				layers.append(child)
	else:
		scene = Node.new()
		parent.add_child(scene)
		view = SubViewport.new()
		view.own_world_3d = true
		view.audio_listener_enable_2d = true
		view.audio_listener_enable_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		scene.add_child(view)
		picture = Sprite2D.new()
		picture.centered = false
		picture.texture = view.get_texture()
		picture.hide()
		var tone := ShaderMaterial.new()
		tone.shader = Grade
		picture.material = tone
		scene.add_child(picture)
		actor = source.new()
		actor.gradual = paced
		actor.can_prepare = budget
		fit(parent.get_window().size,parent.margin)
		view.add_child(actor)
	actor.set_process(false)


func fit(px: Vector2i, margin: Vector2, reflection := false) -> void:
	if not view or stored:
		return
	var frame := Vector2(1600,900)+2.*margin
	actor.lens.fit(frame)
	var extent := Stage.resolution(px)
	var limit := 1920. if reflection else (3264. if OS.has_feature("web") else 4096.)
	var density := extent.y/900.
	if not reflection and not Stage.portable() and extent.x<2560:
		density = minf(1.6,density+(.16 if OS.has_feature("web") else .30))
	density = minf(density,limit/maxf(frame.x,frame.y))
	view.size = Vector2i((frame*density).round())
	view.msaa_3d = Viewport.MSAA_2X if reflection or Stage.portable() or view.size.x>2880 else Viewport.MSAA_4X
	picture.position = Vector2.ZERO
	picture.scale = frame/Vector2(view.size)


# In WebGL the first use of a material can synchronously compile its
# programs. Render one family of surfaces per preparation frame, in
# the incoming world's own light and shadow configuration.
func warm_materials() -> bool:
	if not OS.has_feature("web") or _ready_to_draw:
		return true
	if _batches.is_empty():
		var groups := {}
		for part: GeometryInstance3D in actor.find_children("*","GeometryInstance3D",true,false):
			if part.get_viewport()!=view or not part.visible:
				continue
			var material := part.material_override
			var group: Resource = material.shader if material is ShaderMaterial else null
			if not groups.has(group):
				groups[group] = []
			groups[group].append(part)
			part.hide()
		_batches = groups.values()
		_remaining = _batches.size()
	for part: GeometryInstance3D in _previous:
		part.hide()
	if _remaining>0:
		_remaining-=1
		_previous = _batches[_remaining]
		for part: GeometryInstance3D in _previous:
			part.show()
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		return false
	for batch: Array in _batches:
		for part: GeometryInstance3D in batch:
			part.show()
	_batches.clear()
	_previous = []
	_ready_to_draw = true
	return true


func warm_fraction() -> float:
	if _ready_to_draw:
		return 1.
	return 1.-float(_remaining)/_batches.size() if not _batches.is_empty() else 0.


# The incoming room is seen through a window or doorway before the camera
# reaches the gameplay angle. Render both fields of view while still hidden.
func warm_view(index: int) -> void:
	var camera: Camera3D = actor.lens
	var staged: int = actor.preview_count() if OS.has_feature("web") else 0
	if flush<staged:
		actor.prepare_view(flush)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif flush==staged:
		_entry = camera.transform
		_entry_fov = camera.angle
		if index==3:
			camera.look_at_from_position(actor.HOME+Vector3(.06,.76,2.1),
					actor.HOME+Vector3(.025,.255,-.115))
			camera.angle = 59.
		elif index==5:
			camera.position = actor.room.position+Vector3(-.63,1.49,6.3)
			camera.angle = 44.
		camera.force_update_transform()
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif flush==staged+3:
		camera.transform = _entry
		camera.angle = _entry_fov
		camera.force_update_transform()
	flush+=1
	if flush>=staged+6:
		warm = true
		sleep_room()


func present(on: bool) -> void:
	if street:
		for layer in layers:
			layer.visible = on
		actor.projection.visible = on
		if not on:
			actor.penumbra.hide()
	else:
		picture.visible = on


func sleep_room() -> void:
	actor.tide_state = null
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	actor.set_process(false)
	present(false)
	for child: SubViewport in scene.find_children("*","SubViewport",true,false):
		if child.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
			paused[child] = child.render_target_update_mode
			child.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for voice: AudioStreamPlayer in scene.find_children("*","AudioStreamPlayer",true,false):
		voice.stop()
	for effect: AudioStreamPlayer2D in scene.find_children("*","AudioStreamPlayer2D",true,false):
		effect.stop()
	for source: AudioStreamPlayer3D in scene.find_children("*","AudioStreamPlayer3D",true,false):
		source.stop()
	# A replay starts with fresh cooldowns and no pending music envelopes.
	actor.remove_child(actor.sound)
	actor.sound.queue_free()
	actor.sound = Sound.new()
	actor.add_child(actor.sound)


# An inactive set keeps the props but releases the multisample colour,
# depth and resolve targets. The reflection prepares before its waterline.
func store_set() -> void:
	if not stored and view:
		view.size = Vector2i(16,9)
		view.msaa_3d = Viewport.MSAA_DISABLED
		stored = true


func wake_room(on := true, reflection := false) -> void:
	if stored:
		stored = false
		var size: Vector2i = actor.get_window().size
		var edges := (scene.get_viewport().get_visible_rect().size-Vector2(1600.,900.))*.5
		fit(size,edges,reflection)
	scene.process_mode = Node.PROCESS_MODE_INHERIT
	for child in paused.keys():
		if is_instance_valid(child):
			child.render_target_update_mode = paused[child]
	paused.clear()
	if view:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	present(on)
