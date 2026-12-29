extends Node
## Only one floor accepts input. A travelling camera can see two live views.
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
var _site: JavaScriptObject
var _site_listener: JavaScriptObject
var _site_play := -1
var _posted := false
var _boot := 0
var _audio_index := 0
var _people: SubViewport
var _transit := CanvasLayer.new()
var _preview := SubViewport.new()
var _swatch := ColorRect.new()
var _primed := ""
var _shot: Shot
var _next: Room
var _building: Room
var _paper_room: Script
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
var collection := preload("res://shared/achievements.gd").new()
var sampler := preload("res://ui/embroidery.gd").new()
var pointer := preload("res://ui/pointer.gd").new()
var bonus := 0
var _next_bonus := 0
var _summer_pass := false
var _album_warm := false
var _fork := false
var _book_menu := false
var _keepsake_memory := {}
var _stitch_view := SubViewport.new()
var _pattern := preload("res://ui/stitch_art.gd").new()
var _inside := true
var wave := preload("res://shared/wave.gd").new()
var _street_scene: PackedScene
var _tide_script: Script


func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_transit.layer = 16
	add_child(_transit)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	layer.add_child(wave)
	layer.add_child(screen)
	layer.add_child(sampler)
	layer.add_child(pointer)
	_stitch_view.size = Vector2i(1536,768)
	_stitch_view.disable_3d = true
	_stitch_view.transparent_bg = true
	_stitch_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stitch_view)
	_stitch_view.add_child(_pattern)
	screen.collection = collection
	sampler.collection = collection
	collection.restore()
	collection.changed.connect(_redraw_stitches)
	collection.extras_changed.connect(_refresh_extras)
	collection.extras.earned_now.connect(screen.new_extra)
	collection.earned_now.connect(screen.newly_sewn)
	sampler.close_requested.connect(_dismiss)
	sampler.page_changed.connect(collection.opened)
	sampler.revisit.connect(_revisit)
	sampler.reward.connect(_reward)
	_redraw_stitches()
	_preview.size = Vector2i(8,8)
	_preview.disable_3d = true
	_preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_swatch.size = Vector2(8,8)
	_preview.add_child(_swatch)
	add_child(_preview)
	if OS.has_feature("web"):
		_curtain = JavaScriptBridge.get_interface("SeaCurtain")
		if _curtain:
			_boot = 4
			_curtain.progress(.62)
	var paced_boot := _curtain != null and OS.has_feature("web_ios")
	if paced_boot:
		_site = JavaScriptBridge.get_interface("SeaSite")
		if _site and _site.embedded():
			var entry := int(_site.start())
			if entry in range(1,7) and collection.can_enter(entry):
				await _open_embedded(entry)
				return
	if paced_boot:
		# Separate engine startup, asset loading and scene construction on iOS.
		set_process(false)
		set_process_input(false)
		await get_tree().process_frame
		await get_tree().process_frame
		_street_scene = load("res://main.tscn")
		_curtain.progress(.66)
		await get_tree().process_frame
		await get_tree().process_frame
		_boot = 5
	_reserve(2)
	_mount(0)
	get_window().size_changed.connect(_fit)
	if _curtain:
		_curtain.progress(.72)
		chapter.set_process(false)
	else:
		_reserve(1)
		_prime("shore")
	if paced_boot:
		set_process(true)
		set_process_input(true)


func _open_embedded(index: int) -> void:
	# The host already opens on a floor. Prepare that room under the loading
	# curtain and build the cover when the player returns to it.
	set_process(false)
	set_process_input(false)
	await get_tree().process_frame
	var key := _key_for(index)
	_reserve(key,key!=2)
	var room := rooms[key]
	if not room.street:
		while not room.actor.built:
			_curtain.progress(.65+.24*float(room.actor.batches)/(float(room.actor.batches)+7.))
			await get_tree().process_frame
		room.warm = true
		_building = null
	_mount(index)
	get_window().size_changed.connect(_fit)
	_curtain.progress(.92)
	await get_tree().process_frame
	await get_tree().process_frame
	_boot = 0
	_bind_site()
	_curtain.reveal()
	set_process(true)
	set_process_input(true)


func _launch() -> void:
	match _boot:
		5:
			_tide_script = load("res://floors/tide/return_wave.gd")
			_curtain.progress(.75)
		4:
			_reserve(1)
			rooms[1].view.render_target_update_mode = SubViewport.UPDATE_ONCE
			_curtain.progress(.78)
		3:
			_prime("shore")
			rooms[1].actor.phone_call.warm_view()
			rooms[1].view.render_target_update_mode = SubViewport.UPDATE_ONCE
			_people = People.new()
			add_child(_people)
			_people.prime()
			_curtain.progress(.83)
		2:
			var clips := preload("res://sound/shore.gd").STARTUP
			var sound: AudioStream = clips[_audio_index]
			if not AudioServer.is_stream_registered_as_sample(sound):
				AudioServer.register_stream_as_sample(sound)
			_audio_index+=1
			_curtain.progress(.83+.16*_audio_index/clips.size())
			if _audio_index<clips.size():
				return
		1:
			rooms[1].actor.phone_call.reset()
			_people.queue_free()
			_people = null
			if number==0:
				chapter.sound.enter(0)
			chapter.set_process(true)
	_boot-=1
	if _boot==0:
		_site = JavaScriptBridge.get_interface("SeaSite")
		if _site:
			var start := int(_site.start())
			if start>0:
				_site_request(start)
			_bind_site()
		if not _loading:
			_curtain.reveal()


func _bind_site() -> void:
	screen.embedded = _site.embedded()
	_site_listener = JavaScriptBridge.create_callback(_site_command)
	_site.listen(_site_listener)


func _site_command(args: Array) -> void:
	if args.size()!=1 or not args[0] is String:
		return
	var command: String = args[0]
	match command:
		"pause":
			if held or contact_id>=0:
				_abort()
			get_tree().paused = true
		"resume":
			get_tree().paused = false
		"muted","audible":
			chapter.sound.set_muted(command=="muted")
		_:
			if command.length()==6 and command.begins_with("play:") and command[5].is_valid_int():
				_site_request(int(command[5]))


func _site_request(index: int) -> void:
	# A second tab or a cloud save may have opened a floor while paused.
	collection.poll(2.)
	if index!=0 and not collection.can_enter(index):
		return
	get_tree().paused = false
	_site_play = index
	if changing:
		_skip = true
	else:
		_site_start()


func _site_start() -> void:
	# A new trip starts at the cover. Resume leaves the current room intact.
	if number!=0 or screen.menu or chapter.looking or chapter.dolly>.0 or chapter.lift>.0:
		_abort()
		if sampler.visible:
			sampler.dismiss()
		screen.quiet = false
		_mount(0)
	if _site_play>0:
		go(_site_play)
	_site_play = -1


func _postcard() -> Dictionary:
	var passages: Dictionary = memory.get("passages",{})
	var floors := passages.keys()
	floors.sort()
	var routes: Array[String] = []
	if passages.has(1):
		for route: Dictionary in memory.get("street_routes",[]):
			routes.append(route.path)
	var alley: Dictionary = passages.get(2,{})
	var wall: Dictionary = memory.get("summer",{}) if passages.has(5) else {}
	# Keep the crayon marks on this page only, outside the saved collection.
	var sketch: Array[Dictionary] = []
	for stroke: Dictionary in wall.get("drawings",[]):
		var dots: Array[int] = []
		for point: Vector2 in stroke.points:
			dots.append(roundi(point.x))
			dots.append(roundi(point.y))
		sketch.append({"color":stroke.color.to_html(false),"dots":dots})
	return {
		"floors":floors,"routes":routes,"sketch":sketch,
		"whale":("up" if alley.course<0. else "down") if alley.has("course") else "",
		"rescued":alley.get("rescued",false),
		"supper":memory.get("supper",{}).get("path","") if passages.has(3) else "",
		"taps":memory.rhythm.size()+1 if passages.has(4) and memory.has("rhythm") else 0,
		"drawing":not wall.get("drawings",[]).is_empty(),"measured":wall.get("height",-1)>=0
	}


func _fit() -> void:
	var frame := get_viewport().get_visible_rect().size
	margin = (frame-Vector2(1600,900))*.5
	wave.offset_frame = margin
	pointer.position = margin
	sampler.fit(margin)
	screen.position = margin
	screen.fit_frame(margin)
	screen.edges = margin
	screen.shade.position = -margin
	screen.shade.size = frame
	screen.shade.material.set_shader_parameter("margin",margin/Vector2(1600,900))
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
		1:
			if not _tide_script:
				_tide_script = load("res://floors/tide/return_wave.gd")
			source = _tide_script
		2:
			if not _street_scene:
				_street_scene = load("res://main.tscn")
			source = _street_scene
		5:
			if not _paper_room:
				_paper_room = load("res://floors/summer/summer.gd")
			source = _paper_room
		_:
			var name: String = CHAPTERS[key]
			source = load("res://floors/%s/%s.gd" % [name,name])
	room.build(self,source,key==2,paced,_budget)
	room.actor.unlocked = collection.earned
	room.actor.discovery.connect(_grant.bind(room.actor))
	room.actor.trinket.connect(_trinket.bind(room.actor))
	if room.street:
		room.actor.sea_visit.connect(_seaside.bind(room.actor))
	rooms[key] = room
	if paced:
		_building = room
	else:
		room.warm = true


func _budget() -> bool:
	if _boot>0 or _album_warm:
		return true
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
		if slot==6 and key==5 and bonus==7:
			continue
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
		if not _building.actor.built or not _budget():
			return
		# A first WebGL draw can wait synchronously on the GPU compiler.
		# Assemble meshes during play, reserve first draws for the animated
		# loading curtain. Revisited rooms have already paid this cost.
		if _curtain and not changing and not _album_warm:
			return
		if not _building.warm_materials():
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
	_prime("summerwind" if bonus==7 and number==6 else CAMERAS[number])
	# Spend idle frames on one adjacent room only. The gesture always wins.
	if is_processing() and number in [2,3,4,5] and not rooms.has(number+1) and idle>1.35:
		# The mural draws a separate 2D viewport as soon as it enters the
		# tree. Load its resources now and attach it under the curtain.
		if _curtain and number==4:
			if not _paper_room:
				_paper_room = load("res://floors/summer/summer.gd")
			return
		_reserve(number+1,true)


func _warm_summer() -> bool:
	# The climb never stops for another loading curtain. Prepare both
	# sets under the same fish while the first view is still hidden.
	_album_warm = true
	for n in [5,6]:
		if not rooms.has(n):
			if not _building:
				_reserve(n,true)
			return false
		var room := rooms[n]
		if not room.warm:
			var fraction: float = room.actor.batches/(room.actor.batches+8.)
			if room.actor.built:
				fraction = .73+.17*room.warm_fraction()+.1*room.flush/(6.+room.actor.preview_count())
			else:
				fraction *= .73
			_curtain.progress(lerpf(.04,.997,(n-5+fraction)*.5))
			return false
	_album_warm = false
	return true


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
		actor.enter_room(_keepsake_memory if _next_bonus>0 else memory)
	if _next_bonus==7:
		if index==6:
			actor.prepare_childhood()
		else:
			actor.start_childhood()
	elif _next_bonus>0:
		actor.start_reward()
	actor.set_process(false)


func _arrive(room: Room, index: int) -> void:
	_active = room
	chapter = room.actor
	scene = room.scene
	bonus = _next_bonus
	_next_bonus = 0
	screen.bonus = bonus
	epilogue = index==RETURN
	_posted = false
	number = mini(6,index)
	if index==0:
		memory.clear()
		_keepsake_memory.clear()
		if _boot==0:
			chapter.sound.enter(0)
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
	wave.land(index,chapter,_keepsake_memory if bonus>0 else memory)
	if index==6:
		_redraw_stitches()
	if bonus==7 and index==6:
		chapter.start_childhood()
	elif not bonus:
		collection.visit(index)
		if index==6:
			chapter.invite()
		if index==1:
			if _fork:
				chapter.revisit_fork()
			else:
				chapter.open_call()
	_fork = false
	chapter.set_process(true)
	_fit()
	_release_except(_key_for(index))
	screen.sync(chapter,idle,_street())
	if index==0 and screen.embedded and _site_play<0:
		_site.home()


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
	pointer.up()
	if _street():
		chapter._cancel()
	else:
		chapter.cancel()
	wave.cancel()
	if number in [1,3,4,5,6] and not epilogue:
		chapter.lens.h_offset = 0.
		chapter.lens.v_offset = 0.
		chapter.lens.inspection = 0.
	held = false
	contact_id = -1


func _checkpoint() -> bool:
	if epilogue:
		if chapter.completed and not _posted:
			_posted = true
			collection.unlock(21)
			if _site:
				_site.postcard(JSON.stringify(_postcard()))
		return false
	if number==0 or bonus:
		return false
	var complete: bool
	match number:
		1: complete = chapter.can_ascend()
		2: complete = chapter.phase==chapter.Phase.PLAY
		_: complete = chapter.completed
	if complete and number<6:
		collection.visit(number+1)
	return complete


func next_floor() -> void:
	if bonus>0:
		if bonus==7 and chapter.completed:
			go(6,7) if number==5 else go(0)
		return
	if epilogue:
		go(0)
	elif number==6:
		if chapter.completed:
			go(RETURN)
	else:
		go(number+1)


func go(index: int, special := 0, fork := false) -> void:
	if changing or _boot>0:
		return
	var complete := _checkpoint()
	if index==RETURN:
		if number!=6 or not complete:
			return
	elif index!=0 and not collection.can_enter(index):
		if screen.menu and not sampler.visible and index in range(1,7):
			screen.locked(index)
		return
	if special and not collection.available(special):
		return
	_abort()
	if sampler.visible:
		sampler.dismiss()
	screen.quiet = false
	_next_bonus = special
	_fork = fork
	_summer_pass = (special==7 and index==5) or (bonus==7 and index==0)
	if special>0 and not (special==7 and bonus==7 and number==5 and index==6):
		_keepsake_memory = {}
	if number==1 and index==2 and bonus==0 and special==0:
		chapter.prepare_ascent()
	screen.menu = false
	scene.process_mode = Node.PROCESS_MODE_INHERIT
	var key := _key_for(index)
	if _summer_pass and index==5 and rooms.get(key)==_active:
		# Keep the old street alive until the hem has covered the lens.
		rooms.erase(key)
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
	if complete:
		wave.remember(chapter,memory)
	_story_move = index==number+1 and not epilogue and (number==0 or complete)
	if bonus or special:
		_story_move = bonus==7 and special==7 and number==5 and index==6
	if epilogue and index==0:
		_story_move = true
	_loading = not rooms.has(key) or not rooms[key].warm
	if _curtain and special==7 and index==5:
		_loading = _loading or not rooms.has(6) or not rooms[6].warm
	if _loading and _curtain:
		_curtain.prepare()
	if not _loading:
		_start_move()


func _load_target(dt: float) -> void:
	_wait+=dt
	if _wait<.30:
		return
	var key := _key_for(_requested)
	if _curtain and _next_bonus==7 and key==5:
		if not _warm_summer():
			return
		_curtain.reveal()
		_reveal = .43
		_loading = false
		return
	if not _building and not rooms.has(key):
		_release_except(key)
		_reserve(key,key!=2)
	if not rooms.has(key):
		return
	var room := rooms[key]
	if _curtain and not room.street:
		var n: int = room.actor.batches
		var built := .13+.49*float(n)/(float(n)+7.)
		var total: float = 6.+room.actor.preview_count()
		_curtain.progress(.62+.23*room.warm_fraction()+.14*room.flush/total if room.actor.built else built)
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
	var label: String = "summerwind" if _summer_pass else "skip"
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
	if not _handoff and u>=(.69 if _summer_pass else .52):
		chapter.sound.leave(minf(.68,(seconds-_age)*.8))
		if not _next.street:
			_next.actor.sound.enter(mini(_requested,6),_requested==RETURN,true)
			if _requested==RETURN and seconds>10.:
				_next.actor.sound.cue(&"ebb")
		_handoff = true
	if _age<seconds:
		return
	_shot.finish()
	_shot.queue_free()
	_shot = null
	var muted: bool = chapter.sound.muted
	_active.sleep_room()
	if not rooms.values().has(_active):
		_active.scene.queue_free()
	_next.actor.sound.set_muted(muted)
	if not _next.street:
		_next.actor.sound.start_scene_music()
	_arrive(_next,_requested)
	_next = null
	changing = false
	_settling = .36


func _process(dt: float) -> void:
	if _boot>0:
		_launch()
		return
	collection.poll(dt)
	if _site_play>=0 and not changing:
		_site_start()
		return
	if sampler.visible:
		return
	_service_preparation()
	if changing:
		_travel(minf(dt,.08))
		return
	_checkpoint()
	if bonus==7 and number==5 and chapter.completed and not screen.menu:
		next_floor()
		return
	if not held and not screen.menu:
		if not _street() and chapter.marker!=Vector2.ZERO and screen.guide==Vector2.ZERO:
			idle = .01
		else:
			idle += dt
	if screen.menu:
		pointer.hot = screen.site_at(pointer.tip) or screen.BOOK.has_point(pointer.tip) or pointer.tip.distance_to(screen.MUTE)<44.
	else:
		wave.flow(chapter,idle,dt)
		var pos: Vector2 = pointer.tip
		var over_ui := pos.is_finite() and (screen.BOOK.has_point(pos) or pos.y<110. and (pos.x<152. or pos.x>1404.) or (screen.done and pos.distance_to(screen.REPLAY)<125.))
		pointer.hot = over_ui or (pos.is_finite() and screen.guide!=Vector2.ZERO and pos.distance_to(screen.guide)<74.)
		if not epilogue:
			chapter.observe(pos if _inside and not over_ui else Vector2.INF,pointer.linger if not over_ui else .0)
	_settling = maxf(0.,_settling-dt)
	var ink := smoothstep(0.,.36,.36-_settling)
	screen.modulate.a = smoothstep(6.46,7.24,chapter.clock) if epilogue and not screen.menu else ink
	if _street():
		chapter.hud.self_modulate.a = 0. if screen.menu else ink
	screen.clock += dt
	screen.sync(chapter,idle,_street())


func _menu() -> void:
	_checkpoint()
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
	if sampler.visible:
		if key in [KEY_ESCAPE,KEY_B,KEY_L]:
			_dismiss()
		elif key in [KEY_LEFT,KEY_RIGHT]:
			sampler.flip(1 if key==KEY_RIGHT else -1)
		return
	if key==KEY_B:
		_open_book(bonus if bonus else 0)
	elif key>=KEY_1 and key<=KEY_6:
		go(key-KEY_0)
	elif key == KEY_L or (screen.menu and key == KEY_ESCAPE):
		_menu()
	elif screen.menu:
		if key in [KEY_LEFT,KEY_RIGHT]:
			screen.selected = posmod(screen.selected+(1 if key==KEY_RIGHT else -1),collection.highest_floor()+1)
		elif key in [KEY_UP,KEY_DOWN]:
			if screen.selected==0:
				screen.selected = collection.highest_floor() if key==KEY_UP else 1
			else:
				var target := screen.selected+(3 if key==KEY_DOWN else -3)
				screen.selected = target if collection.can_enter(target) else 0
		elif key in [KEY_ENTER, KEY_SPACE]:
			go(screen.selected)
	elif key == KEY_M:
		chapter.sound.set_muted(not chapter.sound.muted)
	elif key == KEY_R:
		go(5 if bonus==7 else maxi(number,1),bonus)
	elif screen.on_call and key in [KEY_SPACE,KEY_ENTER]:
		chapter.skip_call()
	elif bonus and key==KEY_ESCAPE:
		_open_book(bonus)
	elif key in [KEY_SPACE,KEY_ENTER] and screen.done and not screen.hide_controls:
		next_floor()
	elif number==0 and key in [KEY_SPACE,KEY_ENTER] and not screen.hide_controls:
		go(1)
	elif _street():
		if key in [KEY_ESCAPE,KEY_V]:
			_abort()
		if key!=KEY_SPACE or chapter.looking:
			chapter._input(event)
	elif key == KEY_ESCAPE:
		_abort()


func _down(p: Vector2) -> void:
	if sampler.visible:
		sampler.press(p)
		return
	if screen.BOOK.has_point(p) and (screen.menu or not screen.hide_controls):
		_open_book(bonus if bonus else 0)
		return
	if screen.menu:
		if screen.site_at(p):
			_menu()
			_site.leave()
			return
		var pick := screen.row_at(p)
		if pick >= 0:
			go(pick)
		else:
			_menu()
		return
	if not _street() or not (chapter.looking or chapter.lift>.01 or chapter.dolly>.01):
		if Rect2(12,10,140 if number==2 else 174,105).has_point(p):
			_menu()
			return
		if p.distance_to(screen.MUTE)<44:
			chapter.sound.set_muted(not chapter.sound.muted)
			return
		if screen.done and p.distance_to(screen.REPLAY)<124:
			next_floor()
			return
		if number>0 and p.distance_to(screen.AGAIN)<42:
			go(5 if bonus==7 else number,bonus)
			return
		if number==0 and collection.available(7) and (Rect2(140,200,1300,353).has_point(p) or screen.SUMMER.has_point(p)):
			_reward(7)
			return
		if number==0 and p.distance_to(screen.SHORE)>=95:
			go(1)
			return
	elif not chapter.looking:
		# The alley also owns the cover. Let the sea camera settle before
		# it can receive a press intended for the cover.
		return
	held = true
	idle = 0.
	chapter.sound.point(p)
	wave.begin(chapter)
	chapter.press(p)
	wave.catch_at(chapter,p)


func _release(p: Vector2) -> void:
	held = false
	chapter.sound.point(p)
	wave.follow(chapter,p)
	chapter.release(p)
	wave.send(chapter,p)
	idle = 0.


func _drag(p: Vector2) -> void:
	chapter.sound.point(p)
	chapter.drag(p)
	wave.follow(chapter,p)


func _input(event: InputEvent) -> void:
	if _boot>0:
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		event = event.duplicate()
		event.position -= margin
	if event is InputEventMouse and contact_id<0:
		_inside = true
		if event is InputEventMouseMotion:
			pointer.move(event.position,true)
			if sampler.visible:
				sampler.hover(event.position)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				pointer.down(event.position,true)
			else:
				pointer.up()
	elif event is InputEventScreenTouch:
		if event.pressed and contact_id<0 and not held:
			_inside = true
			pointer.down(event.position,false)
		elif not event.pressed and (event.index==contact_id or contact_id<0):
			pointer.up()
	elif event is InputEventScreenDrag and event.index==contact_id:
		pointer.move(event.position,false)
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
				_release(event.position)
		elif _street() and not screen.menu:
			chapter._input(event)
	elif event is InputEventMouseMotion and contact_id == -1:
		if sampler.visible:
			return
		screen.cursor = event.position
		if screen.menu:
			var row := screen.row_at(event.position)
			if row==0 or collection.can_enter(row):
				screen.selected = row
		elif held or _street():
			_drag(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and contact_id == -1 and not held:
			contact_id = event.index
			_down(event.position)
		elif event.index==contact_id and not event.pressed:
			contact_id = -1
			if event.canceled:
				_abort()
			elif held:
				_release(event.position)
	elif event is InputEventScreenDrag and event.index == contact_id and held:
		_drag(event.position)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_MOUSE_EXIT,NOTIFICATION_APPLICATION_FOCUS_OUT] and is_instance_valid(pointer):
		_inside = false
		pointer.leave()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(chapter):
		_abort()

func _exploring(actor: Node) -> bool:
	return actor==chapter and not changing and not epilogue and not screen.menu and not bonus and _boot==0


func _trinket(key: StringName, lingered: bool, actor: Node) -> void:
	if _exploring(actor):
		collection.extras.touch(number,key,lingered)


func _seaside(milestone: int, actor: Node) -> void:
	if _exploring(actor):
		collection.extras.sea(number,milestone)


func _refresh_extras() -> void:
	if sampler.visible and sampler.page>=sampler.FIRST_PAGE:
		sampler.update_book()


func _grant(id: int, owner_actor: Node) -> void:
	if chapter!=owner_actor or bonus or changing or screen.menu or epilogue or number==0:
		return
	if id==16 and number==6:
		collection.touch_keepsake(1)
	elif id in collection.GROUPS[number]:
		collection.unlock(id)
	elif number==6:
		var sources: Dictionary = memory.get("passages",{})
		match id:
			22: collection.touch_keepsake(2)
			18:
				if sources.has(4) and memory.has("rhythm") and memory.has("echo"):
					collection.unlock(18)
			19:
				var wall: Dictionary = memory.get("summer",{})
				if sources.has(5) and (wall.get("height",-1)>=0 or not wall.get("drawings",[]).is_empty() or wall.get("visits",0)>0):
					collection.unlock(19)
			20:
				if sources.get(2,{}).get("rescued",false) and sources.has(3) and memory.get("supper",{}).get("red",false):
					collection.unlock(20)


func _redraw_stitches() -> void:
	var motifs := collection.earned
	_pattern.compose(motifs,Vector2(_stitch_view.size))
	_stitch_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if number==6 and not epilogue:
		chapter.set_pattern(_stitch_view.get_texture(),motifs.size())
	sampler.update_book()


func _open_book(page: int) -> void:
	_book_menu = screen.menu
	_abort()
	if not screen.menu:
		_menu()
	screen.quiet = true
	pointer.hot = false
	sampler.present(page,margin)


func _dismiss() -> void:
	sampler.dismiss()
	screen.quiet = false
	if screen.menu and not _book_menu:
		_menu()


func _revisit(which: int) -> void:
	if which in range(1,7):
		go(which,0,which==1 and collection.total(1)>0)


func _reward(which: int) -> void:
	if collection.available(which):
		go(5 if which==7 else which,which)
