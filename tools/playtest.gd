extends SceneTree
## Run from godot/ with godot --script ../tools/playtest.gd.
## With a GPU, append -- --frames=/absolute/path for art review captures.

const Game = preload("res://main.gd")
var game: Game
var frames := ""
var failures := 0

func _initialize() -> void:
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--frames="):
			frames = option.trim_prefix("--frames=")
			DirAccess.make_dir_recursive_absolute(frames)
	run.call_deferred()


func verify(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		push_error(context)


func advance(seconds: float) -> void:
	for i in ceili(seconds*60):
		game._frame(1.0/60.0)


func capture(label: String) -> void:
	if frames.is_empty() or DisplayServer.get_name() == "headless":
		return
	# Keep the injected drag in one event cycle. A focus change while
	# waiting for the renderer would correctly cancel the active pointer.
	if game.hold<0:
		await process_frame
	for i in 3:
		RenderingServer.force_draw(false)
	var im := root.get_texture().get_image()
	print("frame ", label, " ", im.get_size(), " ", game.phase)
	verify(im.save_png(frames.path_join(label+".png"))==OK,"Could not save " + label)


func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	root.push_input(e,true)


func move(p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = p
	root.push_input(e,true)
	advance(0.14)


func pull(p: Vector2, to: Vector2) -> void:
	touch(p,true)
	for i in range(1,5):
		move(p.lerp(to,i/4.0))
	touch(to,false)
	advance(0.45)


func seam_x(panel: int, edge: float, y: float) -> float:
	var low := 0.0
	var high := 1.0
	var point := Vector2.ZERO
	for i in 12:
		var v := (low+high)*0.5
		point = game.sheets[panel].point(Vector2(edge,v))
		if point.y < y:
			low = v
		else:
			high = v
	return point.x


func title_ink() -> float:
	return game.sheets[3]._dye.get_shader_parameter("title_ink")


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	advance(3.75)
	await capture("01_cover")
	verify(not game.shirt.blouse.visible and not game.neighbours.visible,"Stage props leaked onto cover")
	verify(game.scenery.linen.garments>=20 and game.scenery.linen.clearance>.0,"Clothesline separation")
	if not frames.is_empty():
		touch(game.Breeze.SHORE,true)
		touch(game.Breeze.SHORE,false)
		verify(game.looking, "shore camera")
		advance(1.15)
		await capture("11_alley")
		advance(4.15)
		await capture("12_glide")
		advance(4.0)
		await capture("13_harbour")
		advance(7.0)
		await capture("14_sea")
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.factor = 1.0
		wheel.pressed = true
		root.push_input(wheel,true)
		var at := game.dolly
		advance(0.5)
		verify(game.paused_camera and at < 1 and is_equal_approx(at,game.dolly),"camera scrub and hold")
		var toggle := InputEventKey.new()
		toggle.keycode = KEY_SPACE
		toggle.pressed = true
		root.push_input(toggle,true)
		advance(0.35)
		verify(not game.paused_camera and game.dolly > at and game.looking,"resume drift")
		touch(Vector2(800,450),true)
		touch(Vector2(800,450),false)
		advance(4.2)
		verify(is_zero_approx(game.dolly) and is_zero_approx(game.lift),"return from sea")
	touch(game.Breeze.MUTE,true)
	touch(game.Breeze.MUTE,false)
	verify(game.sound.muted and game.phase == Game.Phase.COVER, "Mute also triggered start")
	for dive in [false,true]:
		touch(Vector2(1410,786),true)
		touch(Vector2(1410,786),false)
		advance(3)
		verify(game.phase==Game.Phase.BREEZE,"start/replay")
		await capture("02_shirt")
		verify(game._shirt_point().distance_to(Vector2(179,735))<152.,"Shirt outside touch area")
		touch(Vector2(185,764),true)
		move(Vector2(190,654))
		game._cancel()
		verify(not game.vest_sent and not game.vest_held,"Vest cancellation")
		pull(Vector2(190,748),Vector2(233,617))
		verify(game.vest_sent and game.phase==Game.Phase.BREEZE,"Vest did not carry fish")
		advance(1.3)
		await capture("02_fish")
		pull(Vector2(286,507),Vector2(285,521))
		verify(game.phase==Game.Phase.BREEZE,"too little pull")
		pull(Vector2(320,511),Vector2(323,410))
		verify(game.phase==Game.Phase.SEAM,"first wave")
		advance(3)
		await capture("03_seam")
		touch(game.sheets[0].peg(true),true)
		touch(game.sheets[0].peg(true),false)
		verify(game.clip_found and game.phase==Game.Phase.SEAM,"Peg discovery")
		pull(Vector2(820,521),Vector2(677,525))
		verify(game.phase==Game.Phase.ARRIVAL,"seam")
		advance(2.2)
		await capture("04_nose")
		verify(game.neighbours.visible and game.rig.clips[10].visible,"Missing central sheet")
		var spread := game.neighbours.peg(true).x-game.neighbours.peg(false).x
		advance(1.53)
		verify(game.neighbours.peg(true).x-game.neighbours.peg(false).x<.55*spread,"Clips did not gather")
		await capture("04a_gather")
		advance(3.46)
		verify(not game.neighbours.visible and not game.rig.clips[10].visible,"Sheet still hanging at the gap")
		verify(game.phase==Game.Phase.BRIDGE,"arriving at gap")
		verify(is_zero_approx(game.scattering.get_shader_parameter("overlap")),"Light crossed the unbridged gap")
		verify(is_equal_approx(title_ink(),1.),"Hanging kerchief needs its title")
		await capture("05_broken")
		pull(game.HOME,Vector2(700,430))
		advance(1.4)
		verify(game.phase==Game.Phase.BRIDGE and game.kerchief.distance_to(game.HOME)<2, "missed bridge must rebound")
		verify(is_equal_approx(title_ink(),1.),"Title did not return on rebound")
		touch(game.HOME,true)
		move(game.HOME+Vector2(0,7))
		verify(is_zero_approx(title_ink()),"Title still visible after pulling the kerchief down")
		move(game.HOME.lerp(game.CROSSING,.54))
		verify(is_zero_approx(title_ink()),"Title travelled with the fish")
		await capture("05a_needlework")
		move(game.CROSSING)
		touch(game.CROSSING,false)
		advance(.45)
		verify(game.phase==Game.Phase.CARRY,"handkerchief needs to connect")
		touch(game.CROSSING,true)
		var progress := game.travel
		advance(.51)
		verify(is_equal_approx(progress,game.travel),"A held scarf should stop the whale")
		move(game.CROSSING+Vector2(-143,0))
		advance(.24)
		verify(is_equal_approx(progress,game.travel),"Whale escaped across open air")
		move(game.CROSSING+Vector2(-22,0))
		verify(game.travel<progress,"Pulling back should reverse the whale")
		move(game.CROSSING)
		touch(game.CROSSING,false)
		advance(4.2)
		verify(is_zero_approx(title_ink()),"Title covered the whale")
		verify(game.penumbra.visible and game.scattering.get_shader_parameter("overlap")>.95,"Missing light through the joined cloth")
		verify(game.penumbra.texture==game.sheets[1]._dye.get_shader_parameter("whale"),"Seam projection lost the live whale")
		await capture("06_eye")
		touch(game.CROSSING,true)
		move(game.CROSSING+Vector2(-150,0))
		verify(is_zero_approx(game.scattering.get_shader_parameter("overlap")),"Detached corner still transmitting light")
		move(game.CROSSING)
		touch(game.CROSSING,false)
		advance(.2)
		touch(game.CROSSING,true)
		move(game.CROSSING+Vector2(16,178))
		verify(game.shirt.blouse.visible,"The cuff should open while aiming down")
		game._cancel()
		advance(.48)
		verify(game.phase==Game.Phase.CARRY and game.shirt.lift<.01,"Cancelled dive still armed")
		var to := game.CROSSING + Vector2(22 if dive else -22,174 if dive else -97)
		touch(game.CROSSING,true)
		move(to)
		var suffix := "down" if dive else "up"
		await capture("07_hold_"+suffix)
		touch(to,false)
		await capture("07_direction_"+suffix)
		verify(game.phase==Game.Phase.SURF and (game.course>0)==dive,"dive/leap")
		verify(absf(game.reach)>.2 and absf(game.course)>(.9 if dive else .42),"Gesture magnitude lost")
		var gaps := [Vector2(INF,-INF),Vector2(INF,-INF)]
		var prior := 0.0
		for t: float in [.41,1.12,1.92,2.16,2.72,3.26,4.05]:
			advance(t-prior)
			prior = t
			verify(game.phase == Game.Phase.SURF,"Branch reward cut short")
			verify(game._wake.leap != dive and game._wake.visible,"Wrong whale direction")
			if dive:
				verify(game.shirt.animal.visible,"Lost 3D whale")
				if t==1.12:
					verify(game.shirt.snout.distance_to(game.shirt.CUFF)<20.,"Missed the physical sleeve")
				elif t==2.16:
					verify(game.shirt.snout.distance_to(game.shirt.COLLAR)<26.,"Missed the collar")
				elif t==3.26:
					verify(game.shirt.snout.y<121. and game.shirt.snout.x>1450.,"Lost jump height or direction")
			else:
				verify(not game.shirt.blouse.visible and not game.shirt.animal.visible,"Dive leaked into high route")
			for y: float in [276,364,438,503]:
				for i in 2:
					if i==1 and t<1.12:
						continue
					var width := seam_x(i+1,0.,y)-seam_x(i,1.,y)
					gaps[i].x = minf(gaps[i].x,width)
					gaps[i].y = maxf(gaps[i].y,width)
			await capture("08_"+suffix+"_"+str(roundi(t*100)))
		# Even when wind keeps two hems touching throughout these samples,
		# the overlap should vary and stay close to the natural panel spacing.
		for gap: Vector2 in gaps:
			verify(gap.y-gap.x>4. and gap.y>-24.,"Forced cloth overlap in "+suffix)
			verify(gap.y<48.,"Wind carried the cloth beyond the falloff in "+suffix)
		print("Free seams ",suffix," ",gaps)
		advance(2.5)
		verify(is_equal_approx(title_ink(),1.),"Hanging title missing after "+suffix)
		verify(game.phase==Game.Phase.WAIT,"little fish")
		await capture("09_wait")
		var red := game.late_fish
		pull(red,red+Vector2(416,11))
		verify(game.phase==Game.Phase.RETURN,"rescue")
		advance(5.4)
		verify(game.phase==Game.Phase.PLAY,"ending")
		await capture("10_home")
	print("Laundry Alley paths complete. Failures: ",failures)
	# Simulated gestures run faster than the audio clock. Let the mixer consume
	# the last batch before releasing the scene, then wait for the deferred free.
	await process_frame
	await process_frame
	game.queue_free()
	await process_frame
	await create_timer(.55).timeout
	quit(1 if failures else 0)
