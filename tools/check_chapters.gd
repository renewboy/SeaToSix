extends SceneTree
## Check the actual moves between completed rooms, including the two returns.
const Journey := preload("res://journey.gd")
var book: Journey
var failures := 0
var frames := ""
var count := 0


func _initialize() -> void:
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--frames="):
			frames = option.trim_prefix("--frames=")
			DirAccess.make_dir_recursive_absolute(frames)
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures+=1


func capture(label: String) -> void:
	if frames.is_empty() or DisplayServer.get_name()=="headless":
		return
	await process_frame
	for i in 2:
		RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	check(image.save_jpg(frames.path_join(label+".jpg"),.95)==OK,label)


func advance(seconds: float) -> void:
	for i in ceili(seconds*30):
		book._process(1./30.)


func await_camera() -> void:
	for i in 120:
		if book._shot or not book.changing:
			break
		check(book._age==0. or book._loading,"Travel began without the second view")
		book._process(1./30.)
		await process_frame
	check(book._shot!=null and not book._loading,"Target did not become ready")


func press(at: Vector2) -> void:
	var click := InputEventScreenTouch.new()
	click.position = book.margin+at
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)


func check_access(top: int) -> void:
	var restored := preload("res://shared/achievements.gd").new()
	restored.merge(book.collection.packed())
	check(restored.highest_floor()==top,"Saved floor does not match "+str(top))
	for i in 8:
		var allowed := i>=1 and i<=top
		check(book.collection.can_enter(i)==allowed and restored.can_enter(i)==allowed,"Incorrect floor access "+str(i))


func check_first_visit() -> void:
	check_access(1)
	for i in range(2,7):
		key(KEY_0+i)
		book._site_command(["play:"+str(i)])
	book.go(7)
	book.go(1,1)
	check(book.number==0 and not book.changing,"Locked floor, reward or epilogue admitted on launch")
	key(KEY_L)
	var link := book.screen.SITE.get_center()
	check(not book.screen.site_at(link),"Standalone menu exposed a website exit")
	book.screen.embedded = true
	var hover := InputEventMouseMotion.new()
	hover.position = book.margin+link
	root.push_input(hover,true)
	book._process(.05)
	check(book.screen.site_at(link) and book.pointer.mouse and book.pointer.hot,"Website exit did not light the fish cursor")
	check(not book.screen.site_at(book.screen.MUTE) and book.screen.row_at(link)==-1,"Exit overlaps close or a floor")
	var mouse := InputEventMouseButton.new()
	mouse.position = book.margin+book.screen.floor_center(4)
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	root.push_input(mouse,true)
	mouse.pressed = false
	root.push_input(mouse,true)
	check(book.screen.menu and not book.changing,"Mouse entered a locked floor")
	press(book.screen.floor_center(6))
	check(book.screen.menu and book.screen.selected==1 and not book.changing,"Locked tile accepted input")
	key(KEY_DOWN)
	check(book.screen.selected==0,"Selected a locked row")
	key(KEY_RIGHT)
	check(book.screen.selected==1,"Could not focus the first open floor")
	key(KEY_B)
	check(not book.screen.site_at(link) and not book.pointer.hot,"Sampler left the website exit active")
	press(link)
	press(book.sampler.tab_point(2))
	press(book.sampler.OPEN)
	check(book.sampler.visible and book.sampler.page==2 and not book.changing,"Locked chapter accessed through sampler")
	key(KEY_ESCAPE)
	check(book.screen.site_at(link),"Returning from the sampler lost the website exit")
	key(KEY_ESCAPE)
	check(not book.screen.site_at(link),"Website exit remained over the cover")
	book.screen.embedded = false
	press(book.screen.SHORE)
	for i in 5:
		book.chapter._process(.05)
	press(Vector2(700,440))
	book.chapter._process(.05)
	book._process(.05)
	check(book.chapter.dolly==0. and book.chapter.lift>0.,"Expected a settling sea view")
	key(KEY_SPACE)
	press(Vector2(700,440))
	check(book.chapter.phase==book.chapter.Phase.COVER and not book.changing,"Sea view entered the alley from the cover")
	for i in 5:
		book.chapter._process(.05)
	book._process(.05)
	book._site_command(["pause"])
	check(paused and not book.chapter.can_process() and book.chapter.sound.piano.stream_paused,"Web pause left gameplay or music active")
	book._site_command(["audible"])
	check(not book.chapter.sound.muted,"Web sound could not be enabled")
	book._site_command(["muted"])
	book._site_command(["resume"])
	check(not paused and book.chapter.sound.muted and not book.chapter.sound.piano.stream_paused,"Resume lost music or the web mute setting")
	check(book.collection.packed()==0,"Previewing a floor changed the save")
	var other := preload("res://shared/achievements.gd").new()
	other.merge(1<<25)
	other.merge(1<<22)
	check(other.highest_floor()==4 and other.can_enter(2),"A sparse save lost its highest entrance")
	other.merge((1<<22)-1)
	check(other.can_enter(6) and other.available(7),"A full sampler lost its rewards")


func complete_room() -> void:
	var f: Node = book.chapter
	if book.number==2:
		# Full two-branch cloth inputs are covered by playtest.gd.
		f.course = -1.
		f._next(f.Phase.PLAY)
		for i in 120:
			f._frame(1./60.)
	else:
		var name: String = book.CHAPTERS[book.number]
		var test=load("res://floors/%s/playtest.gd"%[name]).new()
		test.run(f)
	book._process(.2)
	check(book.screen.done,"No next action on %d"%book.number)


func travel(index: int) -> void:
	var start := book.number
	var from: Node = book.chapter
	var label := str(index)
	var tick := Time.get_ticks_usec()
	press(book.screen.REPLAY)
	var response := Time.get_ticks_usec()-tick
	await await_camera()
	var shot := book._shot
	check(book.changing and shot!=null,"Missing camera from "+str(start))
	if not shot:
		return
	check(book._story_move,"Used a shortcut for "+label)
	check(shot.first==from and shot.last!=from,"Camera does not own both views")
	var dest: Node = shot.last
	var lens: Camera3D = dest.scenery.lens if shot.to_alley else dest.lens
	var stop := shot.destination
	var fov := shot.focal
	check(not dest.is_processing(),"Destination advanced before handoff")
	check(not dest.sound.piano.playing,"Music started early")
	if index==7:
		check(shot.lens.tide.sequence==[5,4,3,2],"Missing visited stop in return")
	var time := 0.
	var seconds := shot.seconds
	for u: float in [0.,.1,.25,.375,.48,.55,.66,.78,.9,.985]:
		while time<u*seconds-.00001:
			var dt := minf(1./30.,u*seconds-time)
			time+=dt
			book._process(dt)
			count+=1
			check(book.changing,"Camera ended early")
			check(lens.transform.is_finite(),"Invalid camera transform")
		await capture(label+"_%03d"%roundi(u*100))
	advance(maxf(0.,seconds-time)+1./30.)
	check(not book.changing and book._shot==null,"Travel stuck")
	check(book.number==mini(index,6) and book.epilogue==(index==7),"Wrong destination")
	check(book.chapter==dest and book.chapter.is_processing(),"Destination not active")
	check(book.chapter.sound.muted,"Lost mute setting")
	check(book.held==false and book.contact_id==-1,"Carried touch into new room")
	if not shot.to_alley:
		check(lens.position.distance_to(stop.origin)<.005,"Camera not restored "+label)
		check(absf(lens.fov-fov)<.05,"Focal length not restored "+label)
	else:
		check(is_equal_approx(dest.laundry.get_camera_3d().size,.01*(900.+2.*book.margin.y)),"Cloth camera not restored")
	if index==0:
		check(book.rooms.size()==2,"Replay sets still resident after the descent")
	for room in book.rooms.values():
		if room!=book._active and room.view:
			check(room.view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Inactive view is drawing")
			if room.stored:
				check(room.view.size==Vector2i(16,9),"Inactive multisample target was retained")
	book.chapter.set_process(false)
	await capture(label+"_100")
	print("Travel ",start," -> ",index," | ",seconds," s | input handler ",response," us")


func replay_ending() -> void:
	# R on the street returns to the bedroom. A quick second descent must
	# preserve the real port, the player drawing and every visited set.
	book.chapter.advance(7.6)
	book._process(.1)
	check(book._posted and book.collection.earned.has(21),"First descent did not deliver a postcard")
	var record: Dictionary = book.memory.duplicate(true)
	key(KEY_R)
	await await_camera()
	advance(1.)
	check(book.number==6 and not book.epilogue,"R did not return to bedroom")
	book.chapter.set_process(false)
	complete_room()
	book.next_floor()
	await await_camera()
	check(book._shot.lens.tide.sequence==[5,4,3,2],"Replay lost a visited floor")
	book._skip = true
	advance(book._shot.seconds/4.5+.17)
	check(book.epilogue and not book.changing,"Accelerated descent stuck")
	check(not book._posted,"Second postcard appeared before the cat")
	check(book.memory.summer==record.summer and book.memory.supper==record.supper,"Reprise changed a memory")
	check(book.memory.rhythm==record.rhythm and book.chapter.route==record.route,"Replay changed the beat or the shop")
	book.chapter.set_process(false)


func run() -> void:
	book = load("res://journey.tscn").instantiate()
	root.add_child(book)
	book.set_process(false)
	book.chapter.set_process(false)
	book.chapter.sound.set_muted(true)
	var street: int = book.chapter.get_instance_id()
	var shop: int = book.rooms[1].actor.get_instance_id()
	check(book.rooms.size()==2 and book.rooms.has(1) and book.rooms.has(2),"Unexpected boot rooms")
	check_first_visit()
	for index in [1,2,3,4,5,6,7,0]:
		if book.number>0:
			if book.epilogue:
				book.chapter.advance(7.6)
				book._process(.1)
				check(book.chapter.completed and book.chapter.pearl.visible,"Light did not reach the paw")
				check(book._posted,"Replaying the ending did not produce a postcard")
			else:
				complete_room()
			check_access(mini(6,book.number+1))
		await travel(index)
		if index==2:
			check(book.chapter.get_instance_id()==street,"Alley rebuilt after cover")
		if index==6:
			check(book.chapter.beats.size()==4,"Lost fourth-floor rhythm")
		if index==7:
			for i in [3,4,5]:
				check(book.rooms.has(i) and book.rooms[i].stored,"Replaying the ending would lose floor "+str(i))
			check(book.chapter.get_instance_id()==shop and book.chapter.route=="wheels","Return lost original route")
			await replay_ending()
		await process_frame
	check(book.memory.is_empty(),"Memory survived a return to the cover")
	book._site_command(["play:5"])
	check(book._loading and book._shot==null,"A cold room cut into the scene")
	await await_camera()
	advance(1.)
	check(book.number==5,"Direct selection")
	book.go(3)
	await await_camera()
	advance(1.)
	check(book.number==3,"Directory jump")
	book.go(3)
	check(not book.changing and not book.chapter.completed,"In-place retry")
	book._site_command(["play:0"])
	check(book.number==0 and book.memory.is_empty(),"Starting at the cover kept a previous journey")
	check_access(6)
	book._site_command(["play:1"])
	check(book.changing and book._story_move,"Web launch skipped the opening shot")
	advance(.47)
	book._site_command(["pause"])
	var moment := book._age
	await process_frame
	book._site_command(["resume"])
	check(is_equal_approx(moment,book._age) and book.changing,"Web pause lost a camera move")
	book._site_command(["play:2"])
	advance(2.)
	check(not book.changing and book.number==2,"Web selection was lost during a camera move")
	book.chapter.sound.set_muted(false)
	book.queue_free()
	await process_frame
	await process_frame
	await create_timer(.6).timeout
	print("Camera route | ",count," samples | ",failures," failures")
	quit(1 if failures else 0)
