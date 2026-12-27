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
	check(not concert.playing and not actor.sound._performing,"Arrival started the concert")
	_cancel_press(concert.lamp(actor))
	check(not concert.playing and actor.touched<0,"Cancelled lamp started the concert")
	act(concert.lamp(actor),Vector2(-146,87))
	check(not concert.playing,"Dragging away started the concert")
	act(concert.lamp(actor))
	check(concert.playing and concert.stage.visible,"Lamp did not open the concert")
	_track(&"hall_show")
	wait_for(1.34-concert.elapsed)
	check(concert._next==4 and actor.gallery.landing.listening.bell.visible,"Opening guitar and piano accents missing")
	_pause(concert,&"hall_show")
	act(concert.lamp(actor))
	check(not concert.playing and not actor.sound._performing and not concert.stage.visible,"Lamp did not interrupt")
	act(concert.lamp(actor))
	check(concert.playing and concert.elapsed<.42 and concert._next==1,"The concert could not restart")
	for i in 3:
		act(actor.at(actor.gallery.landing.mail[i].position))
		act(actor.point(actor.WINDOW+i))
		check(concert.voices[i].size()==1,"Missing concert overdub "+str(i))
	check(concert.stage.couriers.visible_instance_count==3,"Hand-played parts did not return to the three mailboxes")
	wait_for(6.05-concert.elapsed)
	check(concert.bar==5 and concert.stage.flock.visible_instance_count>=3,"The verse did not bring the paper birds")
	check(actor.gallery.landing.listening.parlour.visible,"The next room did not light up")
	wait_for(6.85-concert.elapsed)
	check(concert.returns==3,"Recorded parts did not answer after four measures")
	var slot: Vector2 = actor.at(actor.gallery.landing.mail[1].position)
	touch(slot,true)
	wait_for(.89)
	touch(slot,false)
	check(concert.voices[1].is_empty() and concert.voices[0].size()==1 and concert.voices[2].size()==1,"Overdub clear changed a neighbouring voice")
	check(absf(actor.sound.piano.stream.get_length()-concert.DURATION)<.08,"Recording and stage differ in length")
	wait_for(19.31-concert.elapsed)
	check(concert.bar==16 and concert.stage.visible and concert.CUES[concert._next-1]==Vector2(32,6),"Missed the refrain")
	_track(&"hall_show")
	wait_for(34.41-concert.elapsed)
	check(concert.stage.flock.visible_instance_count>=3 and concert.CUES[concert._next-1].x==56.5,"Paper birds or rest missing")
	wait_for(42.2-concert.elapsed)
	check(concert.bar==35 and actor.gallery._house._hinge.rotation.y>.51,"Last chord did not open the upstairs door")
	_track(&"hall_show")
	wait_for(43.45-concert.elapsed)
	check(concert._next==concert.CUES.size() and concert.playing,"Missing the last guitar chord")
	wait_for(1.2)
	check(not concert.playing and not actor.sound._performing and not concert.stage.visible,"Concert did not end after the sustained chord")
	check(actor.gallery.staff.multimesh.visible_instance_count==2,"End of concert erased free play")
	act(concert.lamp(actor))
	_track(&"hall_show")
	_preserved(4)
	print("Stairwell | ",concert.CUES.size()," accents | 3 overdubs | ",aborts," failures")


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
