extends "./check_rewards.gd"
## Exercise the unlocked performances from the album with single-finger input.
## The inherited journey uses an in-memory collection, with no save writes.


func _cancel_press(p: Vector2) -> void:
	touch(p,true)
	wait_for(.13)
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = p+book.margin
	event.pressed = false
	event.canceled = true
	root.push_input(event,true)
	wait_for(.17)


func _pause(show: Object, song: StringName) -> void:
	var before: float = show.elapsed
	_tap(Vector2(89,61))
	check(book.screen.menu and not actor.can_process(),"Menu left the stage running")
	check(not actor.sound.piano.can_process(),"Score ignored the paused room")
	for i in 30: book._process(FRAME)
	check(is_equal_approx(show.elapsed,before),"Performance advanced behind the menu")
	_tap(Vector2(89,61))
	check(not book.screen.menu and actor.can_process(),"Menu did not release the stage")
	wait_for(.22)
	check(show.elapsed>before and show.playing,"Performance did not resume")
	_track(song)


func _track(song: StringName) -> void:
	var shore = actor.sound
	check(shore._performing and shore.piano.stream==shore.PERFORMANCES[song][0],"Unexpected music over "+song)


func _harbour() -> void:
	var helm = actor._free
	var show = helm.night
	check(not show.playing and helm.reached==0,"Night passage started without a voyage")
	var lamp: Vector2 = show.point(actor,0)
	_cancel_press(lamp)
	check(not helm._sailed and not show.playing and helm.grab<0,"Cancelled lantern sent the boat")
	act(actor.optic_point(0),Vector2(14,86))
	check(not helm.connected[0],"The green beam did not break")
	act(show.point(actor,0))
	check(helm._express==0 and helm.reached&1==0,"Broken beam lit a lamp")
	act(actor.optic_point(0),Vector2(-14,-86))
	check(helm.connected[0],"The green beam did not reconnect")
	for i in [0,1,2,3]:
		var p: Vector2 = show.point(actor,i)
		check(not book.screen.BOOK.has_point(p),"Lantern behind album button "+str(i))
		act(p)
		check(helm.requested==i,"Lantern ignored "+str(i))
		for j in 50:
			if helm.reached&(1<<i): break
			wait_for(.1)
		check(helm.reached&(1<<i)!=0,"No landfall at lantern "+str(i))
	check(show.playing and helm.reached==15,"Four lit lamps did not start the glass song")
	_track(&"harbour_show")
	_pause(show,&"harbour_show")
	wait_for(1.4)
	check(show._hulls.visible_instance_count>=9 and show._red.visible_instance_count>=3,"No fleet or fish after the lamps")
	act(show.point(actor,4))
	check(not show.playing and not actor.sound._performing,"Could not stop the song at the moon")
	_cancel_press(show.point(actor,4))
	check(not show.playing,"A cancelled moon tap began the song")
	act(show.point(actor,4))
	check(show.playing and show.elapsed<.42,"Could not start again at the moon")
	wait_for(4.53)
	check(show._next==6 and show.strength>.92,"Water choreography drifted from the first phrase")
	check(show._leaders.visible_instance_count>0 and show._followers.visible_instance_count>0,"The glass notes did not carry the fish")
	_track(&"harbour_show")
	wait_for(3.05)
	check(show._next==10 and show.playing,"Missing second phrase")
	_track(&"harbour_show")
	wait_for(2.51)
	check(not show.playing and not actor.sound._performing,"Harbour did not settle")
	act(show.point(actor,4))
	_track(&"harbour_show")
	_preserved(3)
	print("Night crossing | 4 lamps | 10 accents | ",aborts," failures")


func _well() -> void:
	var concert = actor._concert
	var hall = actor.gallery
	var room = hall.landing.listening
	check(not concert.playing and not actor.sound._performing,"Arrival started the concert")
	_cancel_press(concert.lamp(actor))
	check(not concert.playing and actor.touched<0,"Cancelled lamp started the concert")
	act(concert.lamp(actor),Vector2(-146,87))
	check(not concert.playing,"Dragging away started the concert")
	for i in 3:
		act(actor.at(hall.landing.mail[i].position))
		act(actor.point(actor.WINDOW+i))
		check(concert.voices[i].size()==1,"Missing free-play layer "+str(i))
	check(hall.staff.multimesh.visible_instance_count==3,"Recorded knocks not visible")
	var due: float = concert.voices[0][0].next
	act(concert.lamp(actor))
	check(concert.playing and concert.stage.visible,"Lamp did not open the concert")
	check(actor._bells==0 and actor.chime._next==0,"Previous chime leaked into the song")
	check(hall.staff.multimesh.visible_instance_count==0 and concert.stage.couriers.visible_instance_count==0,"Recorded gestures overlapped the song")
	_track(&"hall_show")
	wait_for(1.34-concert.elapsed)
	check(room.parlour.visible and concert.stage.flock.visible_instance_count==3,"Opening phrase did not wake the window")
	_pause(concert,&"hall_show")
	act(concert.lamp(actor))
	check(not concert.playing and not actor.sound._performing and not concert.stage.visible,"Lamp did not interrupt")
	check(is_equal_approx(concert.voices[0][0].next-due,concert._stopped-concert._started),"Interruption changed the recorded rhythm")
	act(concert.lamp(actor))
	check(concert.playing and concert.elapsed<.42 and concert.bar==0,"The concert could not restart")
	actor.observe(actor.point(actor.BELL),1.)
	check(actor.chime._next==0,"Hover added a chime to the music")
	act(actor.point(actor.BELL))
	wait_for(.67)
	check(actor.chime._next==1 and actor._bells==0 and concert.pending.is_empty(),"Live chime repeated or was recorded")
	var slot: Vector2 = actor.at(hall.landing.mail[1].position)
	touch(slot,true)
	wait_for(.89)
	touch(slot,false)
	check(concert.voices[1].size()==1 and concert.selected==2,"Live gesture changed the paused recording")
	check(absf(actor.sound.piano.stream.get_length()-concert.DURATION)<.08,"Recording and stage differ in length")
	wait_for(3.63-concert.elapsed)
	check(absf(actor.clock-room.times[actor.BELL]-.03)<.04,"The first arranged bell missed its entrance")
	wait_for(5.43-concert.elapsed)
	check(absf(actor.clock-hall._pulse[actor.NEAR]-.03)<.04,"The first arranged knock missed its entrance")
	wait_for(7.36-concert.elapsed)
	check(concert._pulse>.37 and concert._pulse<=.54,"The fast run missed its second fold")
	wait_for(19.31-concert.elapsed)
	check(concert.bar==16 and concert.stage.visible and actor.clock-hall.secret<.16,"Missed the refrain")
	_track(&"hall_show")
	for rest in [34.41,35.61]:
		wait_for(rest-concert.elapsed)
		check(concert._pulse==0. and concert.stage.flock.visible_instance_count>=2,"The paper wings did not glide during the rests")
	wait_for(42.2-concert.elapsed)
	check(concert.bar==35 and hall._house._hinge.rotation.y>.51,"Last chord did not open the upstairs door")
	_track(&"hall_show")
	wait_for(43.24-concert.elapsed)
	check(concert._pulse>.9 and concert.playing,"Missing the last guitar chord")
	check(concert.returns==0 and actor.chime._next==2,"An automatic knock sounded over the score")
	wait_for(1.35)
	check(not concert.playing and not actor.sound._performing and not concert.stage.visible,"Concert did not end after the sustained chord")
	check(hall.staff.multimesh.visible_instance_count==3,"End of concert erased free play")
	wait_for(4.8)
	check(concert.returns==3,"Free play did not resume at its held phase")
	act(concert.lamp(actor))
	_track(&"hall_show")
	_preserved(4)
	print("Stairwell | ",concert.FOLDS.size()," visual cues | 3 paused layers | ",aborts," failures")


func run() -> void:
	var headless := DisplayServer.get_name()=="headless"
	if headless: root.size = Vector2i(1600,900)
	book = Journey.new()
	book.collection = SessionAlbum.new()
	book.collection.earned_now.connect(_record)
	root.add_child(book)
	book.set_process(false)
	book.chapter.set_process(false)
	book.chapter.sound.set_muted(true)
	await process_frame
	await _walk()
	progress = book.collection.packed()
	route = book.memory.duplicate(true)
	# A headless window starts at 64 by 64 regardless of --resolution.
	# Resize the active director so both the sampler and 3D picks must adapt.
	var sizes := [Vector2i(1600,900),Vector2i(1200,900),Vector2i(1920,720)] if headless else [root.size]
	for size: Vector2i in sizes:
		if aborts: break
		if headless: root.size = size
		await process_frame
		var frame := book.get_viewport().get_visible_rect().size
		print("Indoor frame ",size," logical ",frame)
		check(frame.is_equal_approx(Vector2(1600,900)+2.*book.margin),"Director missed the resized frame")
		if not _open_book(book.bonus) or not await _enter(3): break
		check(actor.lens.frame.is_equal_approx(frame),"Dining room kept the wrong aspect")
		_harbour()
		if not _open_book(3) or not await _enter(4): break
		check(actor.lens.frame.is_equal_approx(frame),"Stairwell kept the wrong aspect")
		_well()
		verified.append(4)
	if _open_book(4) and await _enter(3):
		check(not actor._free.night.playing and actor._free.reached==0,"Re-entry kept the previous voyage")
		_preserved(3)
	check(verified.size()==sizes.size(),"Both reward rooms must be revisited")
	book.queue_free()
	await process_frame
	await create_timer(.57).timeout
	print("Indoor performances | ",gestures," gestures | ",aborts," failures")
	quit(int(aborts>0))
