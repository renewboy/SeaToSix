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


func press_action() -> void:
	var click := InputEventScreenTouch.new()
	click.position = book.margin+book.screen.REPLAY
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)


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
	press_action()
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
	var record: Dictionary = book.memory.duplicate(true)
	book.go(6)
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
	for index in [1,2,3,4,5,6,7,0]:
		if book.number>0:
			if book.epilogue:
				book.chapter.advance(7.6)
				book._process(.1)
				check(book.chapter.completed and book.chapter.pearl.visible,"Light did not reach the paw")
			else:
				complete_room()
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
	book.go(5)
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
	book.chapter.sound.set_muted(false)
	book.queue_free()
	await process_frame
	await process_frame
	await create_timer(.6).timeout
	print("Camera route | ",count," samples | ",failures," failures")
	quit(1 if failures else 0)
