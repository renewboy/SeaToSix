extends Node
## One live scene. A new world is mounted at the peak of a short wash of light.
const Coda := preload("res://floors/tide/return_wave.gd")
const Street := preload("res://main.tscn")
const HUD := preload("res://ui/landing.gd")
const Stage := preload("res://shared/stage.gd")
const CHAPTERS := ["","tide","","supper","echo","summer","home"]
var margin := Vector2.ZERO
var border := ColorRect.new()
var screen := HUD.new()
var chapter
var number := 0
var memory := {}
var scene: Node
var viewport: SubViewport
var picture: Sprite2D
var contact_id := -1
var held := false
var idle := 0.
var changing := false
var epilogue := false


func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.material = ShaderMaterial.new()
	border.material.shader = preload("res://ui/tideline.gdshader")
	add_child(border)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	layer.add_child(screen)
	_mount(0)
	get_window().size_changed.connect(_fit)


func _fit() -> void:
	var frame := get_viewport().get_visible_rect().size
	margin = (frame-Vector2(1600,900))*.5
	screen.position = margin
	screen.edges = margin
	screen.shade.position = -margin
	screen.shade.size = frame
	screen.shade.material.set_shader_parameter("margin",margin/Vector2(1600,900))
	border.size = frame
	border.visible = not _street() and margin.length_squared()>1.
	if is_instance_valid(viewport):
		picture.position = margin
		Stage.fit(viewport,picture,Stage.resolution(get_window().size))


func _street() -> bool:
	return number in [0,2]


func _mount(index: int, ending := false) -> void:
	epilogue = ending
	var muted := false
	if is_instance_valid(scene):
		muted = chapter.sound.muted
		remove_child(scene)
		scene.queue_free()
		viewport = null
		picture = null
	if index == 0:
		memory.clear()
	number = index
	idle = 0
	if _street():
		chapter = Street.instantiate()
		scene = chapter
		add_child(chapter)
		chapter.set_process_input(false)
		chapter.hud.journey = true
		if index == 2:
			chapter._restart()
	else:
		var path: String = "res://floors/%s/%s.gd" % [CHAPTERS[index],CHAPTERS[index]]
		scene = Node.new()
		add_child(scene)
		viewport = SubViewport.new()
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		scene.add_child(viewport)
		picture = Sprite2D.new()
		picture.centered = false
		picture.texture = viewport.get_texture()
		var tone := ShaderMaterial.new()
		tone.shader = preload("res://world/evening.gdshader")
		picture.material = tone
		scene.add_child(picture)
		_fit()
		chapter = Coda.new() if ending else load(path).new()
		chapter.memory = memory
		viewport.add_child(chapter)
		chapter.sound.begin()
		if index in [3,5,6]:
			chapter.sound.music()
	chapter.sound.set_muted(muted)
	_fit()
	screen.epilogue = epilogue
	screen.current = index
	screen.menu = false
	screen.selected = maxi(1,index)
	screen.sync(chapter,idle,_street())


func _abort() -> void:
	if _street():
		chapter._cancel()
	else:
		chapter.cancel()
	held = false
	contact_id = -1


func next_floor() -> void:
	if number == 6 and not epilogue:
		go(6,true)
	else:
		go((number+1)%7)


func go(index: int, ending := false) -> void:
	if changing:
		return
	changing = true
	_abort()
	screen.menu = false
	screen.transition_to = 0 if ending else index
	var tween := create_tween()
	tween.tween_property(screen,"wash",1.,.34).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_mount.bind(index,ending))
	tween.tween_interval(.58 if index>0 else .1)
	tween.tween_property(screen,"wash",0.,.65).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func(): changing=false)


func _process(dt: float) -> void:
	if not held and not screen.menu:
		if not _street() and chapter.marker!=Vector2.ZERO and screen.guide==Vector2.ZERO:
			idle = .01
		else:
			idle += dt
	screen.clock += dt
	screen.sync(chapter,idle,_street())


func _menu() -> void:
	_abort()
	screen.menu = not screen.menu
	scene.process_mode = Node.PROCESS_MODE_DISABLED if screen.menu else Node.PROCESS_MODE_INHERIT
	screen.selected = maxi(number,1)


func _key(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return
	var key := event.keycode
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	if key>=KEY_1 and key<=KEY_6:
		go(key-KEY_0)
	elif key == KEY_L or (screen.menu and key == KEY_ESCAPE):
		_menu()
	elif screen.menu:
		if key in [KEY_UP,KEY_DOWN]:
			screen.selected = posmod(screen.selected+(1 if key==KEY_DOWN else -1),7)
		elif key in [KEY_ENTER, KEY_SPACE]:
			go(screen.selected)
	elif key == KEY_M:
		chapter.sound.set_muted(not chapter.sound.muted)
	elif key == KEY_R:
		go(maxi(number,1))
	elif key in [KEY_SPACE,KEY_ENTER] and screen.done and not screen.hide_controls:
		next_floor()
	elif number==0 and key in [KEY_SPACE,KEY_ENTER] and not screen.hide_controls:
		go(1)
	elif _street():
		chapter._input(event)
	elif key == KEY_ESCAPE:
		_abort()


func _down(p: Vector2) -> void:
	if screen.menu:
		var pick := screen.row_at(p)
		if pick >= 0:
			go(pick)
		else:
			_menu()
		return
	if not _street() or not (chapter.looking or chapter.lift>.01 or chapter.dolly>.01):
		if Rect2(12,10,174,105).has_point(p):
			_menu()
			return
		if p.distance_to(screen.MUTE)<44:
			chapter.sound.set_muted(not chapter.sound.muted)
			return
		if screen.done and p.distance_to(screen.REPLAY)<124:
			next_floor()
			return
		if number>0 and p.distance_to(screen.AGAIN)<42:
			go(number)
			return
		if number==0 and p.distance_to(screen.SHORE)>=95:
			go(1)
			return
	held = true
	idle = 0.
	chapter.press(p)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		event = event.duplicate()
		event.position -= margin
	if changing:
		return
	if event is InputEventKey:
		_key(event)
	elif event is InputEventMouseButton and contact_id == -1:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down(event.position)
			elif held:
				held = false
				chapter.release(event.position)
				idle = 0.
		elif _street() and not screen.menu:
			chapter._input(event)
	elif event is InputEventMouseMotion and contact_id == -1:
		screen.cursor = event.position
		if screen.menu:
			var row := screen.row_at(event.position)
			if row>=0:
				screen.selected = row
		elif held or _street():
			chapter.drag(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and contact_id == -1 and not held:
			contact_id = event.index
			_down(event.position)
		elif event.index==contact_id and not event.pressed:
			contact_id = -1
			if event.canceled:
				_abort()
			elif held:
				held = false
				chapter.release(event.position)
				idle = 0.
	elif event is InputEventScreenDrag and event.index == contact_id and held:
		chapter.drag(event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(chapter):
		_abort()
