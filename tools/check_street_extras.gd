extends SceneTree
## Feed the production mouse and single-finger routes. Script runs use the
## memory-only album and step the actor, the pointer and the director together.
const Journey := preload("res://journey.gd")
const DT := .05
var book := Journey.new()
var actor
var events: Array[String] = []
var visits: Array[int] = []
var failures := 0
var taps := 0
var holds := 0
var hovers := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label+" items="+str(events)+" visits="+str(visits))


func notice(key: StringName, lingered: bool) -> void:
	events.append(String(key)+("+" if lingered else "-"))


func visit(milestone: int) -> void:
	visits.append(milestone)


func mount(index: int) -> void:
	book._mount(index)
	actor = book.chapter
	actor.set_process(false)
	if not actor.trinket.is_connected(notice):
		actor.trinket.connect(notice)
	if index in [0,2] and not actor.sea_visit.is_connected(visit):
		actor.sea_visit.connect(visit)


func tick(seconds: float) -> void:
	for i in roundi(seconds/DT):
		if actor.can_process():
			actor._process(DT)
		book.pointer._process(DT)
		book._process(DT)


func move(p: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = p+book.margin
	root.push_input(event,true)


func finger(p: Vector2, down: bool, abort := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = p+book.margin
	event.pressed = down
	event.canceled = abort
	root.push_input(event,true)


func tap(p: Vector2, name: String, dwell := false) -> void:
	events.clear()
	finger(p,true)
	tick(1.22 if dwell else .1)
	if dwell:
		check(events==[name+"+"],"Dwell did not sound before release: "+name)
		tick(1.)
	finger(p,false)
	tick(.18)
	check(events==[name+("+" if dwell else "-")],"Wrong touch or duplicate: "+name)
	check(not book.held and book.contact_id<0 and not book.screen.menu and not book.sampler.visible,"Lost touch: "+name)
	if dwell:
		holds += 1
	else:
		taps += 1


func hover(p: Vector2, name: String) -> void:
	events.clear()
	move(Vector2(794,856))
	tick(.1)
	move(p)
	tick(.35)
	check(events.is_empty(),"Hover fired before rest: "+name)
	tick(1.87)
	check(events==[name+"+"],"Hover repeat or missing: "+name)
	move(Vector2(794,856))
	tick(.1)
	hovers += 1


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)


func street() -> void:
	mount(1)
	actor.skip_call()
	tick(.62)
	var cat: Vector2 = actor.at(actor.creatures.kitten.head.global_position)
	hover(cat,"cat")
	check(book.collection.extras.amount(29)==0,"Dwell credited as stroking the cat")
	for i in 3:
		tap(cat,"cat")
		check(book.collection.extras.amount(29)==i+1,"Missing repeat pet")
	var orange: Vector2 = actor.at(actor.street.orange.position)
	tap(orange,"orange")
	tick(1.8)
	hover(actor.at(actor.street.orange.position),"orange")
	var crate: Vector2 = actor.at(actor.shop.citrus[3].global_position)
	tap(crate,"crate")
	hover(crate,"crate")
	var wire: Vector2 = actor.at(actor.WIRE)
	hover(wire,"sparrows")
	tick(2.55)
	tap(wire,"sparrows")
	events.clear()
	var lip: Vector2 = actor.marker
	actor.press(lip)
	actor.release(lip+actor.arrow)
	tick(4.14)
	check(events.is_empty() and actor.step==actor.Step.CHOOSE,"Automatic paw, fruit or birds counted")
	check(actor.fork_hints()==PackedInt32Array([2]),"Other paths disclosed")
	for i in 6:
		var p: Vector2 = actor.at(actor.shop.spanners[i].position-Vector3.UP*.21)
		var name := "spanner%d"%i
		tap(p,name)
		tap(p,name,true)
		hover(p,name)
		check(book.collection.extras.amount(30)==i+1,"Repeated spanner counted as new")
	var fan: Vector2 = actor.at(actor.shop.fan.position)
	var bell: Vector2 = actor.at(actor.shop.doorbell.position-Vector3.UP*.17)
	for p: Vector2 in [fan,bell]:
		var name := "fan" if p==fan else "bell"
		tap(p,name)
		tap(p,name,true)
		hover(p,name)
	events.clear()
	finger(fan,true)
	tick(.1)
	finger(fan,false,true)
	tick(.9)
	check(events.is_empty(),"Cancelled touch counted")
	actor.press(actor.marker)
	actor.drag(actor.at(actor.FRUIT))
	tick(.95)
	actor.cancel()
	check(events.is_empty() and actor.routes.is_empty(),"Route preview counted as discovery")
	actor.press(actor.marker)
	actor.release(actor.at(actor.WIRE))
	tick(1.25)
	var pane: Vector2 = actor.at(actor.shop.balcony.position+Vector3.UP*.41)
	tap(pane,"neighbour")
	hover(pane,"neighbour")
	check(actor.step==actor.Step.WIND and actor.routes.is_empty(),"A trinket advanced the street")
	events.clear()
	book.memory.route = "wire"
	book._mount(6,true)
	actor = book.chapter
	actor.set_process(false)
	tick(7.55)
	check(events.is_empty(),"Reprise counted as a touch")


func alley() -> void:
	mount(2)
	tick(.65)
	var chime := Vector2(174,83)
	var needle: Vector2 = actor.sheets[3].point(Vector2(.694,.682))
	for p: Vector2 in [chime,needle]:
		var name := "chime" if p==chime else "embroidery"
		tap(p,name)
		tap(p,name,true)
		hover(p,name)
	check(not actor.vest_sent,"Trinkets advanced the shirt")
	check(book.collection.extras.earned.has(32),"Missing chime and fish pair")
	actor._next(actor.Phase.PLAY)
	tick(1.8)
	for i in 6:
		var peg: Vector2 = actor.sheets[i/2].peg(i%2==1)
		var name := "peg%d"%i
		tap(peg,name)
		tap(peg,name,true)
		hover(peg,name)
		check(book.collection.extras.amount(31)==mini(3,i+1),"Wrong number of distinct pegs")
	events.clear()
	finger(chime,true)
	tick(.15)
	finger(chime,false,true)
	tick(1.)
	check(events.is_empty(),"Cancelled chime counted")
	actor._restart(false)
	actor.course = -1.
	for i in 120:
		actor.reprise(i/119.)
	check(events.is_empty(),"Automatic bamboo chime counted")


func sea() -> void:
	mount(0)
	visits.clear()
	finger(actor.Breeze.SHORE,true)
	finger(actor.Breeze.SHORE,false)
	tick(.66)
	check(visits.is_empty(),"Premature lift")
	tick(.4)
	check(visits==[0],"No full sail")
	key(KEY_SPACE)
	tick(22.)
	check(actor.paused_camera and visits==[0],"Paused camera counted")
	key(KEY_SPACE)
	tick(14.8)
	check(visits==[0,1],"No horizon or early time award")
	book._menu()
	tick(12.)
	check(visits==[0,1],"Menu time counted")
	book._menu()
	tick(3.9)
	check(visits==[0,1],"Frozen time counted")
	tick(1.)
	check(visits==[0,1,2],"Missing twenty seconds")
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.factor = 1.
	root.push_input(wheel,true)
	tick(.1)
	key(KEY_SPACE)
	tick(1.)
	check(visits==[0,1,2],"Same horizon counted twice")
	key(KEY_ESCAPE)
	tick(.08)
	key(KEY_V)
	tick(1.)
	check(visits==[0,1,2,0],"New visit lost the lift")
	key(KEY_ESCAPE)
	tick(1.6)
	mount(2)
	actor._next(actor.Phase.PLAY)
	tick(.3)
	visits.clear()
	finger(actor.Breeze.SHORE,true)
	finger(actor.Breeze.SHORE,false)
	tick(20.15)
	check(visits==[0,1,2],"Alley sea view lost a milestone")
	for id in [25,26,27,28,29,30,31,32,37,38,39]:
		check(book.collection.extras.earned.has(id),"Missing optional discovery "+str(id))


func run() -> void:
	root.add_child(book)
	book.set_process(false)
	book.pointer.set_process(false)
	book.chapter.set_process(false)
	await process_frame
	street()
	alley()
	sea()
	print("Trinkets | ",taps," taps | ",holds," holds | ",hovers," mouse rests | sea ",visits," | ",failures," failures")
	book.queue_free()
	await process_frame
	await create_timer(.55).timeout
	quit(int(failures>0))
