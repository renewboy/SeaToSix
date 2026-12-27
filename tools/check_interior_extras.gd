extends "./check_stitches.gd"
## Check both the actual album and each contact reported by the active room.
## The single pointer and room clocks advance together, including on long holds.
var events: Array[StringName] = []
var holds: Array[bool] = []
var sample: RefCounted


func _heard(key: StringName, lingered: bool) -> void:
	events.append(key)
	holds.append(lingered)


func wait_for(duration: float) -> void:
	for n in ceili(duration/FRAME):
		book.pointer._process(FRAME)
		actor._process(FRAME)
		book._process(FRAME)
		seconds += FRAME


func _one(key: StringName, p: Vector2, delta := Vector2.ZERO) -> void:
	var before := events.size()
	check(Rect2(0,0,1600,900).has_point(p),"%s outside the screen at %s"%[key,p])
	act(p,delta)
	check(events.size()==before+1 and events.back()==key and not holds.back(),
		"Expected %s at %s, got %s"%[key,p,events.slice(before)])


func _hover(key: StringName, p: Vector2) -> void:
	var before := events.size()
	var move := InputEventMouseMotion.new()
	move.position = p+book.margin
	root.push_input(move,true)
	wait_for(.32)
	check(events.size()==before,"Early mouse response for "+key)
	wait_for(1.67)
	check(events.size()==before+1 and events.back()==key and holds.back(),"Missing or repeating hover for "+key)
	move.position = Vector2(807,846)+book.margin
	root.push_input(move,true)
	wait_for(.16)


func _linger(key: StringName, p: Vector2) -> void:
	var before := events.size()
	touch(p,true)
	wait_for(.32)
	check(events.size()==before,"Early feedback for "+key)
	wait_for(1.68)
	check(events.size()==before+1 and events.back()==key and holds.back(),"Missing or repeating response for "+key)
	touch(p,false)
	wait_for(.19)
	check(events.size()==before+1,"Release counted the same visit twice for "+key)


func _cancel_at(p: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = p+book.margin
	event.canceled = true
	event.pressed = false
	root.push_input(event,true)
	wait_for(.19)


func _kitchen() -> void:
	var kettle: Vector2 = actor.at(actor.HOME+Vector3(-.431,.151,-.191))
	var glass: Vector2 = actor.optic_point(2)
	var spoon: Vector2 = actor._grip()
	touch(kettle,true)
	_cancel_at(kettle)
	check(events.is_empty(),"Cancelled kettle")
	_one(&"kettle",kettle)
	_one(&"glass",glass)
	check(not sample.earned.has(33),"Two objects set the table")
	_one(&"spoon",spoon)
	check(actor._step==actor.TURN and sample.earned.has(33),"Table discoveries advanced the story")
	_linger(&"kettle",kettle)
	_linger(&"glass",glass)
	_linger(&"spoon",spoon)
	_hover(&"kettle",kettle)
	# Reach the bay and the sunset through the existing gestures. Let the
	# port and lighthouse respond while the boat is still choosing a route.
	for stage in actor.ORDER:
		if stage==actor.SUNSET: break
		wait_for(3.34 if stage in [actor.UNFURL,actor.HORIZON] else 1.4)
		if actor._step!=stage:
			check(false,"Lost interactive route at "+str(stage))
			return
		if stage==actor.SAIL:
			for i in 3:
				act(actor.optic_point(i),Vector2(0,-122) if i<2 else Vector2(206,0))
			continue
		if stage==actor.CHANNEL:
			_one(&"port",actor.at(actor.HOME+actor._bay.pools.PORTS[0]))
			_one(&"beacon",actor.at(actor._bay.beacon.global_position+Vector3.UP*1.07))
			_linger(&"onion",actor.at(actor._bay.onion.global_position+Vector3.UP*.19))
		if stage==actor.ALIGN:
			for i in 2:
				var a: Vector2 = actor._mirror_point(i,actor._joins[i])
				act(a,actor._mirror_point(i,-.79)-a)
			continue
		if stage==actor.HORIZON:
			_one(&"pier",actor.at(actor._sunset.beacon()))
			_one(&"wings",actor.at(actor._egg.global_position))
			break
		act(actor._start(),actor._goal()-actor._start())


func _stairs() -> void:
	_one(&"rail",actor.point(actor.NEAR),Vector2(0,-189))
	wait_for(1.93)
	var low: Vector2 = actor.at(actor.gallery.trace_point(.35))
	var high: Vector2 = actor.at(actor.gallery.trace_point(1.))
	act(low)
	touch(low,true)
	wait_for(.21)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = high+book.margin
	root.push_input(drag,true)
	_cancel_at(high)
	check(not events.has(&"spiral"),"An incomplete gesture traced the spiral")
	_one(&"spiral",low,high-low)
	_one(&"chime",actor.point(actor.BELL))
	wait_for(.68)
	check(not sample.earned.has(34),"No pipe yet")
	_one(&"pipe",actor.point(actor.PIPE))
	var total := events.size()
	wait_for(2.34)
	check(events.size()==total and sample.earned.has(34),"The echo counted as a strike")
	for i in 3:
		_one([&"maila",&"mailb",&"mailc"][i],actor.at(actor.gallery.landing.mail[i].position))
	_one(&"window",actor.point(actor.WINDOW))
	_one(&"door",actor.point(actor.DOOR))
	_one(&"upstairs",actor.point(actor.UPSTAIRS))
	total = events.size()
	wait_for(2.1)
	check(events.size()==total and actor.answered,"A returned beat counted as a touch")
	_hover(&"window",actor.point(actor.WINDOW))
	_hover(&"chime",actor.point(actor.BELL))


func _wall() -> void:
	act(actor.paper_point(),Vector2(0,615))
	var cup: Vector2 = actor.at(actor.room.position+Vector3(-2.034,.707,.661))
	var keys := [&"pencilgreen",&"pencilyellow",&"pencilblue",&"pencilred",&"pencilcyan"]
	var offsets := [-8.,11.,30.,48.,-49.]
	var start := cup+Vector2(offsets[0],0.)
	touch(start,true)
	_cancel_at(start)
	check(events.is_empty() and actor.marks.strokes.is_empty(),"No line was drawn")
	for i in keys.size():
		var tip: Vector2 = cup+Vector2(offsets[i],0.)
		var end: Vector2 = actor.at(actor.room.position+actor._board_point(Vector2(356,824-i*84)))
		_one(keys[i],tip,end-tip)
		check(actor.marks.strokes.size()==i+1,"No chalk line for "+keys[i])
		check(sample.earned.has(35)==(i>=2),"Wrong number of pencil colours")
	_one(&"measure",actor.at(actor.room.position+actor._board_point(Vector2(1042,401))))
	_one(&"shade",actor.at(actor.blind.tip()),Vector2(0,302))
	_one(&"fish",actor.ink_point(2))
	var tokens = actor.tokens
	_one(&"calendar",actor.at(actor.desk.date.global_position))
	wait_for(1.14)
	var tree: Vector2 = actor.at(actor.court.tree.to_global(Vector3(0,12.53,0)))
	_hover(&"tree",tree)
	_one(&"calendar",actor.at(actor.desk.date.global_position))
	wait_for(1.14)
	_one(&"model",tokens.centre(tokens.STREET))
	wait_for(.91)
	act(Vector2(1450,692))
	wait_for(.94)
	act(tokens.centre(tokens.PHONE))
	wait_for(.91)
	_one(&"phone",tokens.centre(tokens.PHONE))
	act(Vector2(1450,692))
	wait_for(.94)
	_one(&"lily",tokens.centre(tokens.BELOW))
	wait_for(2.5)
	for i in 3:
		_one([&"shop",&"mat",&"bike"][i],tokens.below.point(i))


func _bedroom() -> void:
	wait_for(8.96)
	var fan: Vector2 = actor.at(actor.spin.global_position)
	var melon: Vector2 = actor.at(actor.room.position+Vector3(-1.278,.83,.779))
	var bobbins: Vector2 = actor.at(actor.room.position+Vector3(1.792,1.267,.337))
	check(events.is_empty(),"The automatic welcome touched an object")
	_one(&"fan",fan)
	_one(&"melon",melon)
	touch(bobbins,true)
	_cancel_at(bobbins)
	check(not sample.earned.has(36),"Cancelled sewing-box tap")
	_one(&"bobbins",bobbins)
	_linger(&"fan",fan)
	_linger(&"melon",melon)
	_linger(&"bobbins",bobbins)
	_hover(&"bobbins",bobbins)
	check(actor.phase==actor.GIVE and sample.earned.has(36),"Bedroom details or stage changed")
	act(actor.hem_point(0),Vector2(0,-137))
	wait_for(3.8)
	act(actor.hem_point(0),Vector2(0,-194))
	wait_for(5.7)
	_one(&"boat",actor.ship_point(),Vector2(-206,0))
	wait_for(.73)
	_one(&"shell",actor.shell_point())
	wait_for(actor.beats[-1]+.5)
	act(actor.stitch_mark,Vector2(259,-134))
	wait_for(6.8)
	_one(&"frame",actor.frame_point())


func run() -> void:
	book = Journey.new()
	book.collection = SessionAlbum.new()
	book.collection.visit(6)
	sample = book.collection.extras
	root.add_child(book)
	book.set_process(false)
	book.chapter.set_process(false)
	book.pointer.set_process(false)
	book.chapter.sound.set_muted(true)
	await process_frame
	var tasks := [_kitchen,_stairs,_wall,_bedroom]
	for i in 4:
		if not await _select(3+i): break
		events.clear()
		holds.clear()
		actor.trinket.connect(_heard)
		wait_for(.45)
		tasks[i].call()
		actor.trinket.disconnect(_heard)
		check(sample.earned.has(33+i),"Incomplete floor "+str(3+i))
		print("Floor ",3+i," | ",events," | ",sample.amount(33+i),"/3")
	check(sample.total(2)==4,"Missing interior discoveries")
	for id in [37,38,39]:
		check(sample.earned.has(id),"Progress missing from the extras album: "+str(id))
	check(sample.amount(40)==4,"Interactions leaked across floors")
	book.queue_free()
	await process_frame
	await create_timer(.56).timeout
	print("Interior extras | ",sample.total(2),"/4 | ",aborts," failures")
	quit(int(aborts>0))
