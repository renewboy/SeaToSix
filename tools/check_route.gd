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


func _initialize() -> void:
	run.call_deferred()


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
	for n in 490:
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
	act(Vector2(820,521),Vector2(-143,4))
	wait_for(5.7)
	act(actor.HOME,actor.CROSSING-actor.HOME)
	wait_for(4.63)
	act(actor.CROSSING,Vector2(11,-103))
	wait_for(5.3)
	act(actor.late_fish,Vector2(416,11))
	wait_for(4.72)


func supper() -> void:
	for stage in actor.ORDER:
		if stage==actor.SUNSET:
			break
		wait_for(3.34 if stage in [actor.SAIL,actor.UNFURL] else 1.36)
		if actor._step!=stage:
			push_error("Wrong crossing stage "+str(stage))
			aborts+=1
			return
		if stage==actor.ALIGN:
			var p: Vector2 = actor._mirror_point(0,actor._joins[0])
			act(p,actor._mirror_point(0,-.79)-p)
			wait_for(.62)
		if stage==actor.CHANNEL:
			act(actor.marker,actor.at(actor.HOME+actor._target(stage,-1))-actor.marker)
		else:
			act(actor.marker,actor.arrow)
	wait_for(6.81)


func echo() -> void:
	act(actor.point(actor.NEAR),Vector2(0,-189))
	wait_for(1.93)
	act(actor.point(actor.WINDOW))
	wait_for(.62)
	act(actor.point(actor.PIPE))
	wait_for(1.7)
	act(actor.point(actor.DOOR))
	wait_for(.66)
	act(actor.point(actor.UPSTAIRS))
	wait_for(2.1)
	act(actor.point(actor.UPSTAIRS),Vector2(0,-184))
	wait_for(4.51)


func summer() -> void:
	act(actor.marker,actor.arrow)
	wait_for(.46)
	act(actor.marker,actor.arrow)
	wait_for(4.)


func home() -> void:
	wait_for(8.94)
	var p := Vector2(226,642)
	act(p,Vector2(0,-137))
	wait_for(3.8)
	act(p,Vector2(0,-194))
	wait_for(6.95)
	act(p,Vector2(475,0))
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
		wait_for(7.55)
		if not book.epilogue or not actor.completed or book.memory.passages.size()!=6:
			push_error("Incomplete return")
			aborts+=1
		print(gestures," actions | ",snappedf(seconds,.01)," s in scene | ",snappedf(moves,.01)," s travelling | ",snappedf(moves+seconds,.01)," s total")
	book.queue_free()
	await process_frame
	await create_timer(.57).timeout
	quit(int(aborts>0))
