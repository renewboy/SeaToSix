extends SceneTree
## Exercise the shipped director, real touch/mouse coordinates and cross-floor memories.
const Planters := preload("./check_planters.gd")
const Story := preload("res://journey.gd")
var book: Story
var failures := 0
var folder := ""


func _initialize() -> void:
	for flag in OS.get_cmdline_user_args():
		if flag.begins_with("--frames="):
			folder = flag.trim_prefix("--frames=")
			DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1


func click(pos: Vector2, touch := false) -> void:
	for down in [true,false]:
		if touch:
			var finger := InputEventScreenTouch.new()
			finger.index = 0
			finger.position = pos
			finger.pressed = down
			root.push_input(finger,true)
		else:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.position = pos
			mouse.pressed = down
			root.push_input(mouse,true)


func snapshot(label: String) -> void:
	book._process(0.)
	if not folder.is_empty() and DisplayServer.get_name() != "headless":
		await process_frame
		for i in 3:
			RenderingServer.force_draw(false)
		var frame := root.get_texture().get_image()
		check(frame.save_png(folder.path_join(label+".png"))==OK,"Capture "+label)


func advance_street(sec: float) -> void:
	for i in ceili(sec*60.):
		book.chapter._frame(1./60.)
	book._process(sec)


func run() -> void:
	book = load("res://journey.tscn").instantiate()
	root.add_child(book)
	book.set_process(false)
	book.chapter.set_process(false)
	await process_frame
	var offset := book.margin
	advance_street(.4)
	var theme = book.chapter.sound.COVER
	check(book.chapter.sound.piano.stream==theme and book.chapter.sound.piano.playing,"Missing cover score")
	await snapshot("cover")
	click(offset+book.screen.SHORE)
	advance_street(17.)
	check(book.chapter.sound.piano.stream==theme and book.chapter.sound.piano.playing,"View cut the cover score")
	await snapshot("sea")
	check(book.chapter.looking and book.chapter.navigation.visible and book.chapter.navigation.modulate.a>.7,"Missing return prompt")
	click(Vector2(115,60),true)
	advance_street(1.5)
	check(not book.chapter.looking and is_zero_approx(book.chapter.lift),"Touch could not exit")
	click(offset+book.screen.SHORE,true)
	advance_street(3.)
	await snapshot("shore")
	click(offset+Vector2(803,509))
	advance_street(1.5)
	check(not book.chapter.looking and is_zero_approx(book.chapter.dolly),"Mouse could not exit")
	click(offset+Vector2(89,61))
	check(book.screen.menu,"Open directory")
	await snapshot("directory")
	click(offset+Vector2(83,61))
	check(not book.screen.menu,"Close directory")
	var routes := ["wheels","awning","wire","fruit"]
	var route_index := 0
	for index in [1,1,1,1,2,3,4,5,6]:
		book._mount(index)
		var level: Node = book.chapter
		level.set_process(false)
		await process_frame
		if index==2:
			advance_street(2.)
			check(level.hud.text_alpha==0. and level.hud.glow>.2, "Early hint must be gestural")
			await snapshot("hint")
			advance_street(3.)
			check(level.hud.text_alpha>.95,"Hint text timed out")
			await snapshot("text")
			var finger := InputEventScreenTouch.new()
			finger.pressed = true
			finger.position = offset+Vector2(179,735)
			finger.index = 8
			root.push_input(finger,true)
			check(book.held and book.wave._held and level.vest_held,"Vest never caught the wave")
			var escape := InputEventKey.new()
			escape.keycode = KEY_ESCAPE
			escape.pressed = true
			root.push_input(escape,true)
			check(not book.held and book.contact_id==-1 and not book.wave._held and not level.vest_held,"Cancel left water or a touch attached")
			finger.pressed = false
			root.push_input(finger,true)
			continue
		level.advance(1.62)
		var label: String = book.CHAPTERS[index]
		for issue in Planters.inspect(level,label):
			check(false,issue)
		var test = load("res://floors/%s/playtest.gd"%[label]).new()
		if index==1:
			test.route = routes[route_index]
			route_index+=1
		if index==6:
			check(level.beats.size()==4,"Echo intervals not received")
			if level.beats.size()==4:
				check(absf(level.beats[1]-level.beats[0]-.25)<.018 and absf(level.beats[2]-level.beats[1]-.55)<.018,"Echo timing changed")
		await snapshot(label)
		test.run(level)
		check(level.completed,label+" did not finish")
		if index==1:
			check(book.memory.route==test.route,"Missing return path")
		await snapshot(label+"_end")
		print(label," · ",level.completed)
	for branch in routes:
		book.memory.route = branch
		book._mount(6,true)
		book.chapter.set_process(false)
		book.chapter.advance(2.55)
		await snapshot(branch)
		book.chapter.advance(5.55)
		check(book.chapter.completed and book.chapter.route==branch,"Wrong way home")
		await snapshot("cat")
	# Simulated gestures run faster than the audio clock. Let the mixer consume
	# the last batch before releasing the scene, then wait for the deferred free.
	await process_frame
	await process_frame
	book.queue_free()
	await process_frame
	await create_timer(.55).timeout
	print("Journey | %d failures" % failures)
	quit(1 if failures else 0)
