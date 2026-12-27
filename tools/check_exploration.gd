extends "./check_interior_extras.gd"
## An isolated player earns the second sampler without opening chapter seven.
var collected: Array[int] = []


func _seen(id: int) -> void:
	check(id not in collected,"Duplicate leisure badge")
	collected.append(id)


func _tap(p: Vector2) -> void:
	touch(p,true)
	touch(p,false)


func _capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		return
	for i in 2:
		await process_frame
		RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg(args[0].path_join(name+".jpg"),.94)


func _inspect(full: bool) -> void:
	var album := book.sampler
	_tap(book.screen.BOOK.get_center())
	check(album.visible,"Book hidden")
	var stage := album._stage
	check(stage.size.x>16 and stage.msaa_3d!=Viewport.MSAA_DISABLED,"Missing antialiased workshop on open")
	_tap(album.tab_point(7))
	await _capture("memories")
	_tap(album.EXTRA_TAB.get_center())
	for group in 4:
		_tap(album.extra_point(group))
		check(album.page==8+group,"Extra page unreachable")
		for n in 4:
			var id := 25+4*group+n
			_tap(album.motif_point(id))
			check(album.selected==id,"Wrong leisure motif")
		await _capture(("filled" if full else "early")+str(group))
		_tap(album.OPEN)
		check(album.visible and not book.changing,"A badge triggered a reward")
	album.flip(1)
	check(album.page==8,"Leisure pages escaped their section")
	_tap(album.RETURN)
	check(album.page==0,"No return from exploration")
	await _capture("stitches")
	_tap(album.EXIT)
	check(not album.visible and not book.screen.menu,"Leisure page did not close")
	check(stage.size==Vector2i(16,9) and stage.msaa_3d==Viewport.MSAA_DISABLED,"Closed album kept its multisample buffers")


func _outdoors() -> void:
	actor.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	act(book.screen.SHORE)
	wait_for(20.1)
	check(sample.total(0)==3,"No horizon or time badge")
	act(Vector2(771,489))
	wait_for(1.64)
	await _inspect(false)
	if not await _select(1): return
	act(actor.phone_call.SKIP)
	wait_for(.64)
	var cat: Vector2 = actor.at(actor.creatures.kitten.head.global_position)
	for n in 3:
		act(cat)
	act(actor.marker,actor.arrow)
	wait_for(4.32)
	for i in 6:
		act(actor.at(actor.shop.spanners[i].position-Vector3.UP*.21))
	check(sample.earned.has(29) and sample.earned.has(30),"Missing street or cat")
	if not await _select(2): return
	wait_for(.62)
	act(Vector2(174,83))
	act(actor.sheets[3].point(Vector2(.694,.682)))
	alley()
	for i in 3:
		act(actor.sheets[i/2].peg(i%2==1))
	act(book.screen.SHORE)
	# The renderer may be running behind another desktop window. Exercise
	# both focus events alongside synthetic input, as a returning player would.
	actor.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	wait_for(1.82)
	check(not sample.earned.has(28),"An unfocused camera earned a second visit")
	actor.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	wait_for(.25)
	act(Vector2(761,412))
	wait_for(1.63)
	check(sample.total(0)==4 and sample.total(1)==4,"Missing alley or sea discoveries")


func _storage() -> void:
	var state: Dictionary = JSON.parse_string(JSON.stringify(sample.stats))
	var other := preload("res://shared/exploration.gd").new()
	other.merge(state)
	check(not other.merge(state),"Duplicate sync increased counts")
	check(other.earned.size()==16,"Missing badge after reload")
	var a := preload("res://shared/exploration.gd").new()
	var b := preload("res://shared/exploration.gd").new()
	a.touch(1,&"cat",false)
	b.merge(a.stats)
	b.touch(1,&"cat",false)
	a.touch(1,&"cat",false)
	a.merge(b.stats)
	b.merge(a.stats)
	check(a.amount(29)==3 and b.amount(29)==3 and a.amount(39)==1,"Cross-device repetitions were lost or doubled")


func run() -> void:
	book = Journey.new()
	book.collection = SessionAlbum.new()
	book.collection.visit(6)
	sample = book.collection.extras
	sample.earned_now.connect(_seen)
	root.add_child(book)
	actor = book.chapter
	book.set_process(false)
	book.pointer.set_process(false)
	actor.set_process(false)
	actor.sound.set_muted(true)
	await process_frame
	await _outdoors()
	var tasks := [_kitchen,_stairs,_wall,_bedroom]
	for i in 4:
		if not await _select(3+i): break
		events.clear()
		holds.clear()
		actor.trinket.connect(_heard)
		wait_for(.45)
		tasks[i].call()
		actor.trinket.disconnect(_heard)
	check(sample.earned.size()==16 and collected.size()==16,"Incomplete leisure sampler "+str(collected))
	check(not book.collection.available(7),"Leisure badges opened the seventh chapter")
	var tally := book.collection.packed()
	await _inspect(true)
	check(book.collection.packed()==tally,"Looking at extras modified story progress")
	_storage()
	print("Exploration | ",sample.earned.size(),"/16 | story ",book.collection.earned.size(),"/22 | ",aborts," failures")
	book.queue_free()
	await process_frame
	await create_timer(.56).timeout
	quit(int(aborts>0))
