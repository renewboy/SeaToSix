extends SceneTree

const Journey := preload("res://journey.gd")
const FPS := 30
const DT := 1./FPS
var book: Journey
var a
var folder := OS.get_cmdline_user_args()[0]
var take := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size()>1 else "all"
var stage := ""
var f := 0
var windows: Array = []
var tasks: Array[int] = []
var skip := false
var first := false
var start: int
var total := 0
var probe := take=="probe"

func _initialize() -> void:
	start = Time.get_ticks_msec()
	run.call_deferred()

func reel(name: String, intervals: Array = []) -> void:
	stage = name
	f = 0
	windows = intervals
	first = true
	print("ROLL ",name," ",snappedf((Time.get_ticks_msec()-start)*.001,.1)," seconds. ",total," frames")

func note(tag: String) -> void:
	print(stage," ",f," ",tag)

func save_pic(frame: Image, path: String) -> void:
	if frame.save_jpg(path,.988)!=OK:
		push_error(path)

func clean() -> void:
	book.screen.hide()
	book.pointer.hide()
	book.rooms[2].actor.hud.hide()
	book.rooms[2].actor.navigation.hide()

func capture() -> void:
	if skip:
		return
	if take!="all" and not probe and not stage in take.split(","):
		return
	var selected := windows.is_empty()
	for w in windows:
		if f>=w[0] and f<=w[1]:
			selected = true
	if not selected or (probe and f%10!=1):
		return
	clean()
	if first:
		for j in 2:
			await process_frame
			clean()
		first = false
	await process_frame
	clean()
	RenderingServer.force_draw(false)
	var pic := root.get_texture().get_image()
	if total == 0:
		print("OUTPUT ",pic.get_size()," game ",root.get_visible_rect()," margin ",book.margin)
	while tasks.size() >= 5 or (tasks.size()>0 and WorkerThreadPool.is_task_completed(tasks.front())):
		WorkerThreadPool.wait_for_task_completion(tasks.pop_front())
	tasks.append(WorkerThreadPool.add_task(save_pic.bind(pic,folder.path_join("%s_%04d.jpg"%[stage,f]))))
	total+=1
	if total%90==0:
		note("written %d in %.1f s" % [total,(Time.get_ticks_msec()-start)*.001])

func frames(n: int) -> void:
	for j in n:
		f+=1
		a._process(DT)
		book._process(DT)
		await capture()

func gesture(p: Vector2, delta := Vector2.ZERO, duration := 12, settle := 4) -> void:
	note("touch %s %s %s" % [p,delta,duration])
	book._down(p)
	if not delta.is_zero_approx():
		for j in range(1,duration+1):
			book._drag(p+delta*smoothstep(0.,duration,j))
			await frames(1)
	else:
		await frames(duration)
	book._release(p+delta)
	await frames(settle)

func land(index: int, ranges: Array = []) -> bool:
	if book.number>0 and not book.screen.done:
		push_error("Incomplete at %s %d"%[stage,f])
		return false
	reel("t"+str(index),ranges)
	book.go(index)
	for j in 360:
		if book._shot: break
		book._process(DT)
		clean()
		await process_frame
	if not book._shot or not book._story_move:
		push_error("Missing shot "+str(index))
		return false
	var n := ceili(book._shot.seconds*FPS)+2
	for j in n:
		if not book.changing: break
		f+=1
		book._process(DT)
		if not book.changing:
			book.chapter.set_process(false)
		await capture()
	a = book.chapter
	a.set_process(false)
	if book.changing or book.number!=index:
		push_error("Unfinished move "+str(index))
		return false
	await process_frame
	return true

func tide() -> void:
	reel("shop",[[1,196],[283,499],[535,770]])
	await frames(44)
	await gesture(a.phone_call.ear(),Vector2.ZERO,4)
	await frames(377)
	await gesture(a.marker,a.arrow,19)
	await frames(116)
	await gesture(a.marker,a.at(a.BELL)-a.marker,15)
	await frames(34)
	await gesture(a.marker,a.arrow)
	await frames(10)
	await gesture(a.marker,a.arrow,22)
	await frames(70)
	await gesture(a.marker,a.arrow,16)
	await frames(53)

func alley() -> void:
	reel("cloth",[[1,390],[500,725],[741,858]])
	await gesture(Vector2(190,748),Vector2(43,-131))
	await frames(39)
	await gesture(Vector2(320,511),Vector2(3,-101))
	await frames(38)
	await gesture(Vector2(820,521),Vector2(-180,4),18)
	await frames(171)
	await gesture(a.HOME,a.CROSSING-a.HOME,27)
	await frames(189)
	await gesture(a.CROSSING,Vector2(11,-103))
	await frames(159)
	await gesture(a.late_fish,Vector2(416,11),24)
	await frames(142)

func supper() -> void:
	reel("table",[[38,172],[185,370],[811,1003]])
	for part in a.ORDER:
		if part==a.SUNSET: break
		await frames(101 if part in [a.UNFURL,a.HORIZON] else 42)
		if a._step!=part:
			push_error("Stage "+str(part))
			return
		if part==a.SAIL:
			await gesture(a.optic_point(0),Vector2(0,-122))
			await gesture(a.optic_point(1),Vector2(0,-122))
			await gesture(a.optic_point(2),Vector2(206,0))
			continue
		if part==a.ALIGN:
			for side in 2:
				var p: Vector2 = a._mirror_point(side,a._joins[side])
				await gesture(p,a._mirror_point(side,-.79)-p)
			continue
		await gesture(a._start(),a._goal()-a._start())
	await frames(207)

func echo() -> void:
	reel("spiral",[[1,81],[177,443]])
	await gesture(a.point(a.NEAR),Vector2(0,-189))
	await frames(58)
	await gesture(a.point(a.WINDOW),Vector2.ZERO,3)
	await frames(19)
	await gesture(a.point(a.PIPE),Vector2.ZERO,3)
	await frames(51)
	await gesture(a.point(a.DOOR),Vector2.ZERO,3)
	await frames(26)
	await gesture(a.point(a.UPSTAIRS),Vector2.ZERO,3,5)
	await gesture(a.point(a.UPSTAIRS),Vector2.ZERO,3,14)
	await gesture(a.point(a.UPSTAIRS),Vector2.ZERO,3,4)
	await frames(76)
	note("CALL "+str(book.memory.get("rhythm")))
	await gesture(a.point(a.UPSTAIRS),Vector2(0,-184))
	await frames(136)

func summer() -> void:
	reel("paper",[[1,112],[192,288]])
	await frames(16)
	await gesture(a.paper_point(),Vector2(0,615),52,22)
	await gesture(a.at(a.room.position+a._board_point(Vector2(1042,401))),Vector2.ZERO,4)
	await gesture(a.ink_point(2),a.pole_point()-a.ink_point(2),19)
	await gesture(a.at(a.desk.date.global_position),Vector2(380,0))
	await gesture(a.pole_point(),a.sill_point()-a.pole_point())
	await gesture(a.school_point(),a.orange_point()-a.school_point())
	await frames(120)

func bedroom() -> void:
	reel("room",[[139,627],[685,769]])
	note("KNOCK "+str(a.beats))
	await frames(269)
	await gesture(a.hem_point(0),Vector2(0,-137))
	await frames(114)
	await gesture(a.hem_point(0),Vector2(0,-194))
	await frames(171)
	await gesture(a.stitch_mark,Vector2(259,-134))
	await frames(204)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	book = Journey.new()
	root.add_child(book)
	book.set_process(false)
	book.set_process_input(false)
	a = book.chapter
	a.set_process(false)
	a.sound.set_muted(true)
	clean()
	await process_frame
	reel("cover",[[1,17]])
	await frames(17)
	var sets := [tide,alley,supper,echo,summer,bedroom]
	var ranges := [[[43,130]],[[1,113]],[[3,134]],[[44,75]],[[1,98]],[[1,126]]]
	var failed := false
	for i in 6:
		if not await land(i+1,ranges[i]):
			failed = true
			break
		await sets[i].call()
		note("END")
	while not tasks.is_empty():
		WorkerThreadPool.wait_for_task_completion(tasks.pop_front())
	book.queue_free()
	await process_frame
	OS.delay_msec(560)
	await process_frame
	print("END ROLL ",total)
	quit(int(failed))
