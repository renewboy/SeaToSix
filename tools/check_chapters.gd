extends SceneTree
## Exercise the actual chapter director, including the title clock and fast reveal.
const Journey := preload("res://journey.gd")
const Shore := preload("res://sound/shore.gd")
const TITLE_SOUND := [null,Shore.GATE,Shore.CLOTH,Shore.DROP,Shore.SHELL,Shore.EDGE,Shore.GRIP,Shore.DROP]
var book: Journey
var failures := 0
var frames := ""


func _initialize() -> void:
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--frames="):
			frames = option.trim_prefix("--frames=")
			DirAccess.make_dir_recursive_absolute(frames)
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func frame_at(index: int, t: float) -> void:
	if frames.is_empty() or DisplayServer.get_name()=="headless":
		return
	await process_frame
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var file := "%d_%03d.jpg" % [index,roundi(t*100)]
	check(image.save_jpg(frames.path_join(file),.95)==OK,"Capture "+file)


func skip(touch: bool) -> void:
	for down in [true,false]:
		if touch:
			var tap := InputEventScreenTouch.new()
			tap.position = book.margin+Vector2(800,480)
			tap.pressed = down
			root.push_input(tap,true)
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_SPACE
			key.pressed = down
			root.push_input(key,true)


func run() -> void:
	book = load("res://journey.tscn").instantiate()
	root.add_child(book)
	book.set_process(false)
	book.chapter.sound.set_muted(true)
	for i in range(1,8):
		if i==7:
			book.next_floor()
		else:
			book.go(i)
		for k in 5:
			book._process(.06)
		check(book.changing and book.screen.transition_to==i,"Wrong title %d" % i)
		check(book.screen.wash>.8 and book.screen.entrance==0.,"Early reveal")
		book._process(.06)
		var level: Node = book.chapter
		check(book.number==mini(i,6) and book.epilogue==(i==7),"Wrong room")
		check(level.sound.muted and not level.sound.piano.playing,"Score started under the title")
		check(not level.is_processing(),"Play started during loading")
		check(is_equal_approx(book.screen.wash,1.),"The room was mounted in view")
		var start: float = level.clock
		check(level.sound._cooldown.is_empty(),"Sound preceded the first gesture")
		var duration: float = Journey.TITLE_TIME[i]
		var last_read := duration-Journey.REVEAL_TIME
		check(last_read-1.95>=2.7,"No time to read the title")
		var stamps := [.08,.48,1.95,last_read-.05,duration-.4]
		for t: float in stamps:
			while book.screen.entrance<t-.00001:
				book._process(minf(.05,t-book.screen.entrance))
			await frame_at(i,t)
			if t<=last_read:
				check(is_equal_approx(book.screen.wash,1.),"Title dimmed during reading")
			var time: float = book.screen.page._plate.get_shader_parameter("time_s")
			if t>=1.95 and t<last_read:
				check(time>1.19 and time<2.45,"Title not settled, or animation already finished")
			check(is_equal_approx(level.clock,start) and is_zero_approx(book.idle),"Opening action lost under title")
			check(level.sound._cooldown.has(TITLE_SOUND[i])==(t>=Shore.TITLE_START[i]),"Material sound out of sync")
		check(book.screen.wash>0. and book.screen.wash<1.,"Title did not recede")
		for tick in 11:
			book._process(.04)
		check(not book.changing and book.screen.wash==0. and level.is_processing(),"Reveal blocked play")
		check(level.sound.piano.playing==(i in [3,7]),"Music timing at entry")
		if i==2:
			check(level.hud.curtain==0.,"White wash remained over the alley")
		await process_frame
		print("Chapter ",i," · ",book.number," · ending ",book.epilogue)
	book.next_floor()
	for i in 24:
		book._process(.05)
	check(book.number==0 and not book.changing and not book.epilogue,"Cover did not return")
	for touch in [false,true]:
		book.go(1)
		for j in 11:
			book._process(.05)
		skip(touch)
		for j in 11:
			book._process(.05)
		check(not book.changing and not book.held and book.contact_id==-1,"Skip became a drag")
		check(book.chapter.step==0,"Skip changed the first action")
		await process_frame
		await process_frame
	book.chapter.sound.set_muted(false)
	book.queue_free()
	await process_frame
	await create_timer(.45).timeout
	print("Entrances | %d failures" % failures)
	quit(int(failures>0))
