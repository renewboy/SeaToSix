extends "./check_stitches.gd"
## Earn the album using check_stitches, then use only the on-screen controls.
## Read flags may change when the sampler opens. The packed collection may not.
var progress := 0
var route: Dictionary = {}
var verified: Array[int] = []


func _tap(p: Vector2) -> void:
	touch(p,true)
	touch(p,false)


func _settle(level: int, mode: int) -> bool:
	for frame in 540:
		if not book.changing: break
		book._process(FRAME)
		if not book._shot: await process_frame
	actor = book.chapter
	actor.set_process(false)
	var ready := not book.changing and book.number==level and book.bonus==mode and not book.epilogue
	check(ready,"Unexpected landing on %d with bonus %d (wanted %d/%d)"%[book.number,book.bonus,level,mode])
	if not ready: return false
	check(not book.sampler.visible and not book.screen.menu,"Sampler stayed over the reward")
	await process_frame
	wait_for(.54)
	return true


func _open_book(page: int) -> bool:
	_tap(book.screen.BOOK.get_center())
	var ok := book.sampler.visible and book.screen.menu and book.sampler.page==page
	check(ok,"Expected the album to open at page "+str(page))
	return ok


func _enter(page: int) -> bool:
	_tap(book.sampler.tab_point(page))
	check(book.sampler.page==page,"Could not select page "+str(page))
	_tap(book.sampler.OPEN)
	return await _settle(5 if page==7 else page,page)


func _preserved(page: int) -> void:
	check(book.collection.packed()==progress and received.size()==22,"Reward changed the album on page "+str(page))
	check(book.memory==route,"Reward changed journey memory on page "+str(page))


func _street_band() -> void:
	check(actor.rewarding and actor.fork_points().size()==4,"Missing street instruments")
	for i in 4:
		act(actor.fork_points()[i])
		wait_for(.17)
	wait_for(.51)
	check(actor.concert.chorus_at>=0. and actor.shop.orchard.visible,"No street chorus")
	check(actor.creatures.swimmers[0].visible and actor.creatures.swimmers[5].visible,"The street routes did not meet")


func _pod() -> void:
	check(actor.rewarding and actor.phase==actor.Phase.POD,"No family of whales")
	act(Vector2(742,481),Vector2(-83,-177))
	wait_for(.4)
	check(actor._pod_cast.y<-.7 and actor.ocean.calves.size()==5,"The cloth did not lift the pod")
	check(actor.ocean.calves[0].visible and not actor.hud.done,"The pod was hidden or sent the player upstairs")


func _table() -> void:
	check(actor._free!=null and actor._boat.visible,"No free sailing")
	var mast: Vector2 = actor.at(actor._boat.global_position+Vector3.UP*.029)
	act(mast)
	check(actor._free._stride<0.,"Tapping the sail did not reverse the boat")
	wait_for(.63)
	act(actor.optic_point(0),Vector2(14,86))
	check(not actor._free.connected[0],"Tilting the bowl did not separate the beam")
	act(actor.optic_point(0),Vector2(-14,-86))
	check(actor._free.connected[0],"The light route did not reconnect")


func _concert() -> void:
	check(actor._concert!=null,"Missing echo recorder")
	for i in 3:
		act(actor.at(actor.gallery.landing.mail[i].position))
		act(actor.point(actor.WINDOW+i))
		check(actor._concert.voices[i].size()==1,"Could not overdub layer "+str(i+1))
	wait_for(5.1)
	check(actor._concert.returns==3 and actor.gallery.staff.multimesh.visible_instance_count==3,"Lost recorded echoes")
	var middle: Vector2 = actor.at(actor.gallery.landing.mail[1].position)
	touch(middle,true)
	wait_for(.91)
	touch(middle,false)
	wait_for(.21)
	check(actor._concert.voices[1].is_empty() and actor.gallery.staff.multimesh.visible_instance_count==2,"Long press cleared the wrong layer")


func _walk_back() -> void:
	check(actor.rewarding and not actor.walk.child,"Street visit became childhood")
	act(actor.walk.point(actor.walk.SHOP),Vector2(0,-125))
	wait_for(.92)
	check(actor.walk.sold and actor.tokens.below.ice.visible,"Missing ice pop")
	act(actor.walk.point(actor.walk.BIKE),Vector2(112,0))
	check(actor.walk.rang,"Missing bicycle bell")
	act(Vector2(965,765),Vector2(-179,0))
	check(actor.walk.gaze.x>1. and actor.walk.climbing<0.,"Street could not be explored freely")


func _play_again() -> void:
	check(actor.free_play and actor.phase==actor.FOLD and not actor.childhood,"No free exchange")
	act(actor.hem_point(0),Vector2(0,-192))
	wait_for(.78)
	check(actor.reprise==1 and actor.swimmers._whale.visible,"Free toss did not bring the whale")
	wait_for(3.45)
	act(actor.hem_point(0),Vector2(475,0))
	check(not actor.gathered and actor.phase==actor.FOLD,"A free toss ended the story")


func _childhood() -> void:
	check(actor.rewarding and actor.walk.child and not actor.walk.sold,"Missing childhood street")
	act(actor.walk.point(actor.walk.SHOP),Vector2(0,-125))
	wait_for(1.04)
	check(actor.walk.sold and actor.tokens.below.ice.visible and not actor.walk.rang,"Ice pop did not precede the bell")
	act(actor.walk.point(actor.walk.BIKE),Vector2(112,0))
	wait_for(1.6)
	check(actor.walk.rang and not actor.completed,"Bell skipped the clothesline")
	act(actor.walk.point(actor.walk.SHEET),Vector2(0,-181))
	for frame in 210:
		if book.changing: break
		wait_for(FRAME)
	check(actor.completed and book.changing and book._story_move,"No continuous climb to the bedroom")
	_preserved(7)
	if not await _settle(6,7): return
	check(book.bonus==7 and actor.childhood and not actor.free_play,"Missing grandmother in the childhood room")
	wait_for(3.7)
	act(actor.hem_point(0),Vector2(0,-156))
	wait_for(3.91)
	# The spoken line has priority over the first touch cue.
	for frame in 90:
		if actor.marker!=Vector2.ZERO: break
		wait_for(FRAME)
	check(actor.phase==actor.MEMORY and actor._found==0,"Wrong initial childhood fish")
	for i in 3:
		var target: Vector2 = actor.marker
		var on_screen := Rect2(0,0,1600,900).has_point(target) and not target.is_zero_approx()
		check(on_screen,"Childhood fish %d outside the screen at %s"%[i+1,target])
		if not on_screen: return
		act(target)
		check(actor._found==(1<<(i+1))-1,"Missed childhood fish "+str(i+1))
		check(not book.screen.done,"Childhood ended before the last wave")
	wait_for(5.)
	check(actor.completed and book.screen.done,"No exit after the reunion")
	_preserved(7)
	_tap(book.screen.REPLAY)
	if not await _settle(0,0): return
	check(actor.phase==actor.Phase.COVER,"The last chapter did not return to the cover")
	_preserved(7)
	verified.append(7)
	print("Reward 7 | ice pop, bell, sheet, grandmother, three fish and cover")


func _rewards() -> void:
	if not _open_book(0): return
	var scenes := [_street_band,_pod,_table,_concert,_walk_back,_play_again]
	for page in range(1,7):
		if not await _enter(page): return
		var before := aborts
		scenes[page-1].call()
		check(not book.screen.done,"Ordinary progression appeared in a reward")
		_preserved(page)
		if not _open_book(page): return
		verified.append(page)
		print("Reward ",page," | ",book.collection.REWARDS[page]," | ",aborts-before," failures")
	if await _enter(7):
		await _childhood()


func run() -> void:
	book = Journey.new()
	book.collection = SessionAlbum.new()
	book.collection.earned_now.connect(_record)
	root.add_child(book)
	book.set_process(false)
	book.chapter.set_process(false)
	book.chapter.sound.set_muted(true)
	await process_frame
	check(book.collection.packed()==0,"Expected a fresh album")
	await _walk()
	check(book.collection.available(7),"Could not earn all rewards")
	if aborts==0:
		progress = book.collection.packed()
		route = book.memory.duplicate(true)
		await _rewards()
		check(verified==[1,2,3,4,5,6,7],"Incomplete reward visits "+str(verified))
	book.queue_free()
	await process_frame
	await create_timer(.57).timeout
	print("Reward checks | ",verified.size(),"/7 | ",aborts," failures")
	quit(int(aborts>0))
