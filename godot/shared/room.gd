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
		fit(parent.get_window().size,Vector2.ZERO)
		view.add_child(actor)
	actor.set_process(false)


func fit(px: Vector2i, margin: Vector2) -> void:
	if view and not stored:
		picture.position = margin
		Stage.fit(view,picture,Stage.resolution(px))


# The incoming room is seen through a window or doorway before the camera
# reaches the gameplay angle. Render both fields of view while still hidden.
func warm_view(index: int) -> void:
	var camera: Camera3D = actor.lens
	if flush==0:
		_entry = camera.transform
		_entry_fov = camera.fov
		if index==3:
			camera.look_at_from_position(actor.HOME+Vector3(.06,.76,2.1),
					actor.HOME+Vector3(.025,.255,-.115))
			camera.fov = 59.
		elif index==5:
			camera.position = actor.room.position+Vector3(-.63,1.49,6.3)
			camera.fov = 44.
		camera.force_update_transform()
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif flush==3:
		camera.transform = _entry
		camera.fov = _entry_fov
		camera.force_update_transform()
	flush+=1
	if flush>=6:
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
		if reflection:
			var extent := Stage.resolution(size)
			view.size = extent if extent.x<=1920 else Vector2i(1920,1080)
			view.msaa_3d = Viewport.MSAA_2X
		else:
			fit(size,edges)
	scene.process_mode = Node.PROCESS_MODE_INHERIT
	for child in paused:
		child.render_target_update_mode = paused[child]
	paused.clear()
	if view:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	present(on)
