extends Node
## Only one floor accepts input. A travelling camera can see two live views.
const Coda := preload("res://floors/tide/return_wave.gd")
const Street := preload("res://main.tscn")
const HUD := preload("res://ui/landing.gd")
const Room := preload("res://shared/room.gd")
const Shot := preload("res://travel/shot.gd")
const Door := preload("res://travel/door.gd")
const People := preload("res://travel/people.gd")
const CHAPTERS := ["","tide","","supper","echo","summer","home"]
const CAMERAS := ["shore","rise","enter","shell","door","years","return"]
const RETURN := 7
const PASS_AT := [.0,.08,.31,.33,.38,.45,.41,.03]
var margin := Vector2.ZERO
var border := ColorRect.new()
var screen := HUD.new()
var chapter
var number := 0
var memory := {}
var scene: Node
var contact_id := -1
var held := false
var idle := 0.
var changing := false
var epilogue := false
var rooms: Dictionary[int,Room] = {}
var _active: Room
var _curtain: JavaScriptObject
var _boot := 0
var _people: SubViewport
var _transit := CanvasLayer.new()
var _preview := SubViewport.new()
var _swatch := ColorRect.new()
var _primed := ""
var _shot: Shot
var _next: Room
var _building: Room
var _requested := 0
var _age := 0.
var _wait := 0.
var _loading := false
var _reveal := 0.
var _skip := false
var _settling := 0.
var _handoff := false
var _sounded := false
var _story_move := false
var wave := preload("res://shared/wave.gd").new()


func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.material = ShaderMaterial.new()
	border.material.shader = preload("res://ui/tideline.gdshader")
	add_child(border)
	_transit.layer = 16
	add_child(_transit)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	layer.add_child(wave)
	layer.add_child(screen)
	_preview.size = Vector2i(8,8)
	_preview.disable_3d = true
	_preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_swatch.size = Vector2(8,8)
	_preview.add_child(_swatch)
	add_child(_preview)
	if OS.has_feature("web"):
		_curtain = JavaScriptBridge.get_interface("SeaCurtain")
		if _curtain:
			_curtain.progress(.62)
	_reserve(2)
	_mount(0)
	if _curtain:
		_curtain.progress(.72)
	_reserve(1)
	rooms[1].view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_prime("shore")
	if _curtain:
		_curtain.progress(.86)
		preload("res://sound/shore.gd").warm_bay()
		_people = People.new()
		add_child(_people)
		_people.prime()
		_boot = 5
		chapter.set_process(false)
	else:
		rooms[1].warm = true
	get_window().size_changed.connect(_fit)


func _fit() -> void:
	var frame := get_viewport().get_visible_rect().size
	margin = (frame-Vector2(1600,900))*.5
	wave.offset_frame = margin
	screen.position = margin
	screen.edges = margin
	screen.shade.position = -margin
	screen.shade.size = frame
	screen.shade.material.set_shader_parameter("margin",margin/Vector2(1600,900))
	border.size = frame
	border.visible = not _street() and margin.length_squared()>1.
	for room in rooms.values():
		room.fit(get_window().size,margin)
	if is_instance_valid(_shot):
		_shot.fit_frame(frame)


func _street() -> bool:
	return number in [0,2]


func _key_for(index: int) -> int:
	return 2 if index==0 else (1 if index==RETURN else index)


func _reserve(key: int, paced := false) -> void:
	var room := Room.new()
	var source: Resource
	match key:
		1: source = Coda
		2: source = Street
		_:
			var name: String = CHAPTERS[key]
			source = load("res://floors/%s/%s.gd" % [name,name])
	room.build(self,source,key==2,paced,_budget)
	rooms[key] = room
	if paced:
		_building = room
	else:
		room.warm = true


func _budget() -> bool:
	if changing:
		return _shot==null and (not _loading or _wait>.28)
	if held or screen.menu or idle<.45:
		return false
	if number==2:
		return chapter.phase in [chapter.Phase.BREEZE,chapter.Phase.SEAM,chapter.Phase.BRIDGE,chapter.Phase.WAIT,chapter.Phase.PLAY]
	return true


func _prime(label: String) -> void:
	if _primed==label:
		return
	_primed = label
	var shader := load("res://travel/%s.gdshader"%label) as Shader
	var probe := ShaderMaterial.new()
	probe.shader = shader
	_swatch.material = probe
	_preview.render_target_update_mode = SubViewport.UPDATE_ONCE


func _release_except(key: int) -> void:
	# The harbour and alley are also the ending and the cover.
	for slot in rooms.keys():
		# Dormant visited sets retain their mesh resources for the return trip.
		if slot in [3,4,5] and memory.get("passages",{}).has(slot):
			if rooms[slot]!=_active and slot!=key:
				rooms[slot].store_set()
			continue
		if slot in [1,2,key] or rooms[slot]==_active or rooms[slot]==_building:
			continue
		rooms[slot].scene.queue_free()
		rooms.erase(slot)


func _service_preparation() -> void:
	if _building:
		if not _building.actor.built:
			return
		var index: int = rooms.find_key(_building)
		if _building.flush==0 and index==4:
			Door.prepare_vault(_building.actor.gallery)
		_building.warm_view(index)
		if _building.warm:
			_building = null
		return
	if changing or epilogue or not _budget():
		return
	_prime(CAMERAS[number])
	# Spend idle frames on one adjacent room only. The gesture always wins.
	if is_processing() and number in [2,3,4,5] and not rooms.has(number+1) and idle>1.35:
		_reserve(number+1,true)


func _activate(room: Room, index: int, visible: bool) -> void:
	room.fit(get_window().size,margin)
	room.wake_room(visible)
	var actor = room.actor
	if room.street:
		actor.enter_room(index==0)
		if index==2:
			# Let just the initial lateral displacement settle before the dive.
			actor.offsets[1] = Vector2(105.,5.25)
			actor.offsets[2] = Vector2(113.,-10.17)
			actor.elapsed = 1.
			actor._frame(0.)
	else:
		if index in [1,RETURN]:
			actor.returning = index==RETURN
		actor.enter_room(memory)
	actor.set_process(false)


func _arrive(room: Room, index: int) -> void:
	_active = room
	chapter = room.actor
	scene = room.scene
	epilogue = index==RETURN
	number = mini(6,index)
	if index==0:
		memory.clear()
	idle = 0.
	screen.epilogue = epilogue
	screen.current = number
	screen.menu = false
	screen.selected = maxi(1,number)
	if room.street:
		chapter.idle = 0.
		chapter.hud.show()
		chapter._frame(0.)
	room.present(true)
	wave.land(index,chapter,memory)
	if index==6:
		chapter.invite()
	if index==1:
		chapter.open_call()
	chapter.set_process(true)
	_fit()
	_release_except(_key_for(index))
	screen.sync(chapter,idle,_street())


# Direct mounts are used for launch, in-place replay and deterministic tests.
func _mount(index: int, ending := false) -> void:
	var id := RETURN if ending else index
	var key := _key_for(id)
	var muted := false
	if _active:
		muted = chapter.sound.muted
		_active.sleep_room()
	if not rooms.has(key):
		_reserve(key)
	var room := rooms[key]
	_activate(room,id,true)
	room.actor.sound.set_muted(muted)
	if not room.street:
		room.actor.sound.enter(index,ending)
	_arrive(room,id)
	screen.modulate = Color.WHITE


func _abort() -> void:
	if _street():
		chapter._cancel()
	else:
		chapter.cancel()
	wave.cancel()
	if number in [1,3,4,5]:
		chapter.lens.h_offset = 0.
		chapter.lens.v_offset = 0.
	held = false
	contact_id = -1


func next_floor() -> void:
	if epilogue:
		go(0)
	elif number==6:
		if chapter.completed:
			go(RETURN)
	else:
		go(number+1)


func go(index: int) -> void:
	if changing or _boot>0:
		return
	_abort()
	screen.menu = false
	scene.process_mode = Node.PROCESS_MODE_INHERIT
	var key := _key_for(index)
	if rooms.get(key)==_active:
		_mount(mini(index,6),index==RETURN)
		return
	_requested = index
	_age = 0.
	changing = true
	_skip = false
	_wait = 0.
	_reveal = 0.
	_sounded = false
	_handoff = false
	var complete: bool = chapter.phase==chapter.Phase.PLAY if _street() else chapter.completed
	if complete and number in range(1,7) and not epilogue:
		wave.remember(chapter,memory)
	_story_move = index==number+1 and not epilogue and (number==0 or complete)
	if epilogue and index==0:
		_story_move = true
	_loading = not rooms.has(key) or not rooms[key].warm
	if _loading and _curtain:
		_curtain.prepare()
	if not _loading:
		_start_move()


func _load_target(dt: float) -> void:
	_wait+=dt
	if _wait<.30:
		return
	var key := _key_for(_requested)
	if not _building and not rooms.has(key):
		_release_except(key)
		_reserve(key,true)
	if not rooms.has(key):
		return
	var room := rooms[key]
	if _curtain:
		var n: int = room.actor.batches
		_curtain.progress(.13+.72*float(n)/(float(n)+7.)+.02*room.flush)
	if not room.warm:
		return
	if _curtain:
		_curtain.reveal()
		_reveal = .43
	_loading = false


func _start_move() -> void:
	var key := _key_for(_requested)
	_next = rooms[key]
	_activate(_next,_requested,false)
	_next.actor.sound.set_muted(chapter.sound.muted)
	chapter.set_process(false)
	var label: String = "skip"
	if _story_move:
		label = "shore" if epilogue else CAMERAS[number]
	_shot = Shot.new()
	_transit.add_child(_shot)
	var path = load("res://travel/%s.gd"%label).new()
	if label=="return":
		path.tide.gather(rooms,memory)
	_shot.prepare(path,chapter,_next.actor,get_viewport().get_visible_rect().size)
	if label=="return":
		_shot.seconds = path.tide.duration
	_age = 0.
	_shot.paint.set_shader_parameter("dissolve_in",0.)


func _travel(dt: float) -> void:
	if _loading:
		_load_target(dt)
		return
	if not _shot:
		_reveal = maxf(0.,_reveal-dt)
		if _reveal<=0.:
			_start_move()
		return
	var seconds := _shot.seconds
	_age = minf(seconds,_age+dt*(4.5 if _skip else 1.))
	var u := _age/seconds
	var fade := smoothstep(0.,minf(.19,seconds*.19),_age)
	_shot.paint.set_shader_parameter("dissolve_in",fade)
	screen.modulate.a = 1.-fade
	_shot.sample(u,dt)
	if _requested==RETURN and _story_move:
		u = _shot.lens.progress
	if not _sounded and _story_move and u>=PASS_AT[_requested]:
		chapter.sound.passing(_requested)
		_sounded = true
	if not _handoff and u>=.52:
		chapter.sound.leave(minf(.68,(seconds-_age)*.8))
		if not _next.street:
			_next.actor.sound.enter(mini(_requested,6),_requested==RETURN,true)
		_handoff = true
	if _age<seconds:
		return
	_shot.finish()
	_shot.queue_free()
	_shot = null
	var muted: bool = chapter.sound.muted
	_active.sleep_room()
	_next.actor.sound.set_muted(muted)
	if not _next.street:
		_next.actor.sound.start_scene_music()
	_arrive(_next,_requested)
	_next = null
	changing = false
	_settling = .36


func _process(dt: float) -> void:
	if _boot>0:
		_boot-=1
		_curtain.progress(.88+(5-_boot)*.02)
		if _boot==0:
			_people.queue_free()
			_people = null
			_curtain.reveal()
			chapter.set_process(true)
		return
	_service_preparation()
	if changing:
		_travel(minf(dt,.08))
		return
	if not held and not screen.menu:
		if not _street() and chapter.marker!=Vector2.ZERO and screen.guide==Vector2.ZERO:
			idle = .01
		else:
			idle += dt
	if not screen.menu:
		wave.flow(chapter,idle,dt)
	_settling = maxf(0.,_settling-dt)
	var ink := smoothstep(0.,.36,.36-_settling)
	screen.modulate.a = smoothstep(6.46,7.24,chapter.clock) if epilogue and not screen.menu else ink
	if _street():
		chapter.hud.self_modulate.a = ink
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
	elif screen.on_call and key in [KEY_SPACE,KEY_ENTER]:
		chapter.skip_call()
	elif key in [KEY_SPACE,KEY_ENTER] and screen.done and not screen.hide_controls:
		next_floor()
	elif number==0 and key in [KEY_SPACE,KEY_ENTER] and not screen.hide_controls:
		go(1)
	elif _street():
		if key in [KEY_ESCAPE,KEY_V]:
			_abort()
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
	chapter.sound.point(p)
	chapter.press(p)
	wave.catch_at(chapter,p)


func _input(event: InputEvent) -> void:
	if _boot>0:
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		event = event.duplicate()
		event.position -= margin
	if changing:
		# Consume the press here. A quick reveal never drags a chapter object.
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_M:
				chapter.sound.set_muted(not chapter.sound.muted)
			elif event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
				_skip = true
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			_skip = true
		elif event is InputEventScreenTouch and event.pressed:
			_skip = true
		return
	if event is InputEventKey:
		_key(event)
	elif event is InputEventMouseButton and contact_id == -1:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down(event.position)
			elif held:
				held = false
				chapter.sound.point(event.position)
				chapter.release(event.position)
				wave.send(event.position)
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
			chapter.sound.point(event.position)
			chapter.drag(event.position)
			wave.follow(event.position)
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
				chapter.sound.point(event.position)
				chapter.release(event.position)
				wave.send(event.position)
				idle = 0.
	elif event is InputEventScreenDrag and event.index == contact_id and held:
		chapter.sound.point(event.position)
		chapter.drag(event.position)
		wave.follow(event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(chapter):
		_abort()
