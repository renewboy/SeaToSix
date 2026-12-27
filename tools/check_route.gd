extends SceneTree
## Deterministic, no-hint run. Measures this input trace, not first-time play.
const Journey := preload("res://journey.gd")
const FRAME := 1./30.
var book: Journey
var actor
var gestures := 0
var seconds := 0.
var moves := 0.
var aborts := 0
var explore := "--explore" in OS.get_cmdline_user_args()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, problem: String) -> void:
	if not ok:
		push_error(problem)
		aborts+=1


func wait_for(duration: float) -> void:
	for n in ceili(duration/FRAME):
		actor._process(FRAME)
		book._process(FRAME)
		seconds += FRAME


func touch(p: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = p+book.margin
	event.pressed = down
	root.push_input(event,true)


func act(p: Vector2, delta := Vector2.ZERO) -> void:
	gestures += 1
	touch(p,true)
	if not delta.is_zero_approx():
		for n in range(1,13):
			var event := InputEventScreenDrag.new()
			event.index = 4
			event.position = p+book.margin+delta*smoothstep(0.,12.,n)
			root.push_input(event,true)
			wait_for(FRAME)
	else:
		wait_for(.1)
	touch(p+delta,false)
	wait_for(.12)


func landing(index: int) -> bool:
	if book.number>0 and not book.screen.done:
		push_error("Blocked on floor %d at gesture %d"%[book.number,gestures])
		aborts+=1
		return false
	var p: Vector2 = book.screen.REPLAY
	touch(p,true)
	touch(p,false)
	for i in 200:
		if book._shot:
			break
		book._process(FRAME)
		await process_frame
	if not book._shot or not book._story_move:
		push_error("Missing continuous camera to "+str(index))
		aborts+=1
		return false
	moves+=book._shot.seconds
	for n in ceili(book._shot.seconds/FRAME)+2:
		if not book.changing:
			break
		book._process(FRAME)
	actor = book.chapter
	actor.set_process(false)
	if book.changing or book.number!=mini(index,6):
		push_error("Camera stuck before "+str(index))
		aborts+=1
		return false
	await process_frame
	return true


func tide() -> void:
	wait_for(1.)
	act(actor.phone_call.ear())
	wait_for(12.57)
	act(actor.marker,actor.arrow)
	wait_for(3.84)
	if explore:
		for branch in ["wire","fruit","awning"]:
			act(actor.marker,actor.at(actor.LANDINGS[branch])-actor.marker)
			wait_for(1.19)
			act(actor.marker,actor.arrow)
			wait_for(.24)
			act(actor.marker,actor.arrow*.51)
			check(actor.midstream,"Stopped short of a street relay")
			act(actor.marker,actor.arrow)
			wait_for(2.3)
			act(actor.marker,actor.arrow)
			wait_for(2.)
			check(actor.completed and actor.route==branch,"Missing "+branch)
			act(actor.at(actor.crest),Vector2(-120.,329.))
			wait_for(.4)
	act(actor.marker,actor.at(actor.BELL)-actor.marker)
	wait_for(1.12)
	act(actor.marker,actor.arrow)
	wait_for(.31)
	act(actor.marker,actor.arrow)
	wait_for(2.32)
	act(actor.marker,actor.arrow)
	wait_for(1.73)


func alley() -> void:
	act(Vector2(190,748),Vector2(43,-131))
	wait_for(1.27)
	act(Vector2(320,511),Vector2(3,-101))
	wait_for(1.24)
	act(Vector2(820,521),Vector2(-180,4))
	wait_for(5.7)
	act(actor.HOME,actor.CROSSING-actor.HOME)
	wait_for(.42 if explore else 6.3)
	act(actor.CROSSING,Vector2(11,-103))
	wait_for(11.5 if explore else 5.3)
	if explore:
		act(Vector2(1310,461),Vector2(0,-100))
		check(actor.phase==actor.Phase.PLAY and not actor.rescued_red,"Silver fish could not go ahead")
		wait_for(.9)
	act(actor.late_fish,Vector2(416,11))
	wait_for(4.72)
	check(actor.rescued_red and actor.travel>=.99,"Unfinished whale or rescue")
	if explore:
		act(Vector2(341,480),Vector2(0,-127))
		wait_for(.63)
		act(actor.sail.position,Vector2(770,398)-actor.sail.position)
		wait_for(.81)
		act(actor.sail.position,Vector2(1308,402)-actor.sail.position)
		wait_for(5.)
		check(actor.sail.arrivals==1 and book.wave.tide.losses==0,"The cloth relay counted as a miss")


func supper() -> void:
	for stage in actor.ORDER:
		if stage==actor.SUNSET:
			break
		wait_for(3.34 if stage in [actor.UNFURL,actor.HORIZON] else 1.40)
		if actor._step!=stage:
			push_error("Wrong crossing stage "+str(stage))
			aborts+=1
			return
		if stage==actor.CHANNEL and explore:
			act(actor.at(actor.HOME+actor._bay.pools.PORTS[0]))
			act(actor.at(actor._bay.beacon.global_position+Vector3.UP*1.07))
			act(actor._start(),actor.at(actor.HOME+actor._target(stage,1))-actor._start())
			continue
		if stage==actor.SAIL:
			act(actor.optic_point(0),Vector2(0,-122))
			act(actor.optic_point(1),Vector2(0,-122))
			act(actor.optic_point(2),Vector2(206,0))
			continue
		if stage==actor.ALIGN:
			for side in 2:
				var p: Vector2 = actor._mirror_point(side,actor._joins[side])
				act(p,actor._mirror_point(side,-.79)-p)
			continue
		act(actor._start(),actor._goal()-actor._start())
	wait_for(6.9)


func echo() -> void:
	act(actor.point(actor.NEAR),Vector2(0,-189))
	wait_for(1.93)
	if explore:
		for letter in actor.gallery.landing.mail:
			act(actor.at(letter.position))
		act(actor.at(actor.gallery.trace_point(.35)),actor.at(actor.gallery.trace_point(1.))-actor.at(actor.gallery.trace_point(.35)))
		act(actor.point(actor.BELL))
		wait_for(.72)
	act(actor.point(actor.WINDOW))
	wait_for(.62)
	act(actor.point(actor.PIPE))
	wait_for(1.7)
	act(actor.point(actor.DOOR))
	wait_for(.66)
	if explore:
		act(actor.point(actor.UPSTAIRS))
		wait_for(.1)
		act(actor.point(actor.UPSTAIRS))
		wait_for(.36)
	act(actor.point(actor.UPSTAIRS))
	wait_for(2.1)
	act(actor.point(actor.UPSTAIRS),Vector2(0,-184))
	wait_for(4.51)


func summer() -> void:
	if explore:
		act(actor.tokens.centre(actor.tokens.BELOW))
		wait_for(2.53)
		act(Vector2(1290,426),Vector2(-682,0))
		for slot in 3:
			act(actor.tokens.below.point(slot))
		wait_for(1.41)
		check(actor.tokens.below.ice.visible,"Old shop missed the ice pop")
		act(Vector2(1290,426),Vector2(682,0))
		act(Vector2(120,775))
		wait_for(2.53)
	act(actor.paper_point(),Vector2(0,615))
	act(actor.at(actor.room.position+actor._board_point(Vector2(1042,401))))
	if explore:
		var cup: Vector2 = actor.at(actor.room.position+Vector3(-2.034,.707,.661))
		var line: Vector2 = actor.at(actor.room.position+actor._board_point(Vector2(201,867)))
		act(cup,line-cup+Vector2(90,18))
		act(actor.at(actor.blind.tip()),Vector2(0,302))
	act(actor.ink_point(2),actor.pole_point()-actor.ink_point(2))
	act(actor.at(actor.desk.date.global_position),Vector2(380,0))
	act(actor.pole_point(),actor.sill_point()-actor.pole_point())
	act(actor.school_point(),actor.orange_point()-actor.school_point())
	wait_for(4.)


func home() -> void:
	wait_for(8.94)
	act(actor.hem_point(0),Vector2(0,-137))
	wait_for(3.8)
	act(actor.hem_point(0),Vector2(0,-194))
	wait_for(3.4)
	check(book.screen.text_alpha>.99 and book.screen.message.contains("慢点儿"),"The memory line must be visible while muted")
	wait_for(2.3)
	check(book.screen.text_alpha>.99 and book.screen.message.contains("红线"),"No invitation to mend the tail")
	if explore:
		act(actor.ship_point(),Vector2(-206,0))
		wait_for(.73)
		act(actor.shell_point())
		wait_for(actor.beats[-1]+.5)
		check(not actor.joined,"Exploration completed the repair automatically")
	act(actor.stitch_mark,Vector2(259,-134))
	wait_for(6.8)
	if explore:
		act(actor.frame_point())
		wait_for(1.)
		check(actor.looking,"Memory frame did not open")
		act(Vector2(780,490))
		wait_for(1.)
		act(actor.hem_point(1),Vector2(0,-78))
		wait_for(3.)
		act(actor.hem_point(0),Vector2(0,-192))
		wait_for(4.1)
		check(actor.reprise==2,"Missed free exchange")
	act(actor.hem_point(0),Vector2(475,0))
	wait_for(.65)
	act(actor.hem_point(0),actor.receive_point(0)-actor.hem_point(0))
	wait_for(3.68)


func run() -> void:
	book = Journey.new()
	root.add_child(book)
	book.set_process(false)
	book.chapter.set_process(false)
	book.chapter.sound.set_muted(true)
	await process_frame
	var order := [tide,alley,supper,echo,summer,home]
	for i in 6:
		if not await landing(i+1):
			break
		var before := gestures
		var start := seconds
		order[i].call()
		print("Floor ",i+1," | ",gestures-before," actions | ",snappedf(seconds-start,.01)," s | ",book.wave.tide.route.size()," sends")
	if aborts==0 and await landing(7):
		for layer in range(1,7):
			var saved: Dictionary = book.memory.passages[layer]
			check(not saved.strokes.is_empty() and saved.strokes.size()==saved.path.size(),"Missing contacts "+str(layer))
		check(book.memory.summer.height==121 and book.memory.passages[2].rescued,"Missing hand-made memory")
		if explore:
			check(book.memory.supper.path=="onion" and book.memory.supper.secret and book.memory.supper.boats>0,"Lost port")
			check(book.memory.echo.mail==7 and book.memory.echo.traced and book.memory.rhythm.size()==2,"Lost echoes")
			check(book.memory.summer.drawings.size()==1 and book.memory.passages[2].sail==1,"Lost drawing or sewn boat")
			for branch in ["wheels","awning","fruit","wire"]:
				check(actor.route==branch,"Return order "+branch)
				wait_for(4.31)
			wait_for(4.)
		else:
			wait_for(7.55)
		if not book.epilogue or not actor.completed or book.memory.passages.size()!=6:
			push_error("Incomplete return")
			aborts+=1
		print(gestures," actions | ",snappedf(seconds,.01)," s in scene | ",snappedf(moves,.01)," s travelling | ",snappedf(moves+seconds,.01)," s total")
	book.queue_free()
	await process_frame
	await create_timer(.57).timeout
	quit(int(aborts>0))
