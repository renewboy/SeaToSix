extends "./take.gd"

class StageDirector extends "res://journey.gd":
	func _abort() -> void:
		pass

func play(x: Vector2,v:=Vector2.ZERO,d:=4,h:=3) -> void:
	a.press(x)
	for k in d:
		if v!=Vector2.ZERO: a.drag(x+v*smoothstep(0.,d,k+1))
		await go_frames(1)
	a.release(x+v)
	await go_frames(h)

func go_frames(n: int) -> void:
	for j in n:
		f+=1
		a._process(DT)
		await capture()

func relay() -> void:
	for i in [1,2,3,0]:
		await play(a.fork_points()[i])
	assert(a.concert.live)
	reel("parade",[[77,241],[267,323]])
	await go_frames(220)
	note("parade %f" % a.concert.age)
	assert(a.concert.live)
	await go_frames(110)

func whales() -> void:
	for p in [Vector2(324,464),Vector2(1296,452),Vector2(785,490)]:
		await play(p,Vector2(-10,-144),8,9 if p.x!=785 else 0)
	assert(a.fountain.showing)
	reel("spout")
	await go_frames(146)

func harbour() -> void:
	var helm = a._free
	for i in [0,1,2,3]:
		await play(helm.night.point(a,i))
		for j in 130:
			if helm.reached & (1<<i): break
			await go_frames(1)
		note("lantern "+str(helm.reached))
	if not helm.night.playing: await play(helm.night.point(a,4))
	assert(helm.night.playing)
	reel("night",[[82,249]])
	await go_frames(253)

func gallery() -> void:
	a.sound._leaving = true
	var k = a._concert
	await play(k.lamp(a),Vector2.ZERO,4,0)
	assert(k.playing and not a.sound.piano.playing)
	for i in 3:
		await play(a.at(a.gallery.landing.mail[i].position))
		await play(a.point(a.WINDOW+i))
	reel("swifts",[[101,203],[492,666],[949,1047]])
	await go_frames(1053)

func kites() -> void:
	var walk = a.walk
	await play(walk.point(0),Vector2(0,-136),10)
	await go_frames(31)
	reel("kites",[[12,196]])
	await play(walk.point(2),Vector2(115,0),9)
	await go_frames(111)
	note("in flight %d" %walk.school.flying)
	await play(walk.school.centre(0),Vector2(-241,-75),15)
	await go_frames(65)

func lamps() -> void:
	await play(a.hem_point(0),Vector2.UP*77.,6)
	await go_frames(56)
	await play(a.hem_point(1),Vector2.UP*194.,6)
	await go_frames(246)
	await go_frames(roundi(fposmod(1.03-a.since,a.LIFT_PERIOD)*30.))
	reel("lamps")
	await play(a.hem_point(0),Vector2.UP*195.,6)
	await go_frames(103)
	note("lamps %d matched %s" % [a.lanterns.count,a.lanterns.matched])
	var p: Vector2 = a.lanterns.bead(0)
	var delta: Vector2 = a.receive_point(0)-p
	note("send %s %s"%[p,delta])
	a.press(p)
	note("held "+str(a.lanterns.selected))
	for k in 21:
		var to: Vector2 = a.receive_point(0)
		a.drag(p.lerp(to,smoothstep(0.,21.,k+1)))
		await go_frames(1)
	a.release(a.receive_point(0))
	assert(a.lanterns.returned==1)
	note("passed to "+str(a.receive_point(0)))
	await go_frames(72)
	note("reply %d" %a.lanterns.returned)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	book = StageDirector.new()
	root.add_child(book)
	book.set_process(false)
	book.set_process_input(false)
	book.chapter.set_process(false)
	book.chapter.sound.set_muted(true)
	for i in 22: book.collection.earned[i] = true
	book._redraw_stitches()
	await process_frame
	var stages := [relay,whales,harbour,gallery,kites,lamps]
	for i in 6:
		book._next_bonus = i+1
		book._mount(i+1)
		a = book.chapter
		a.set_process(false)
		clean()
		reel("prep",[[0,0]])
		await process_frame
		await go_frames(20)
		await stages[i].call()
		note("FINAL")
	while not tasks.is_empty():
		WorkerThreadPool.wait_for_task_completion(tasks.pop_front())
	book.queue_free()
	await process_frame
	OS.delay_msec(560)
	await process_frame
	print("DONE ",total)
	quit()
