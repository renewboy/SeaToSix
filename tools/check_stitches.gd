extends "./check_route.gd"
## Follow a single player's touches through the shipped director. The album
## uses the normal rules and signals but has no browser or disk connection.
class SessionAlbum extends "res://shared/achievements.gd":
	func restore() -> void:
		pass


var received: Array[int] = []
var previous := 0
var hold_red_fish := false


func _record(id: int) -> void:
	check(id>=0 and id<22 and id not in received,"Invalid or repeated stitch %d"%id)
	received.append(id)


func _expect(label: String, expected: Array) -> void:
	var added := received.slice(previous)
	previous = received.size()
	added.sort()
	check(added==expected,"%s earned %s, expected %s"%[label,added,expected])
	check(book.collection.earned.size()==received.size(),"Missing notification after "+label)
	print(label," | ",added," | ",received.size(),"/22")


func _select(index: int) -> bool:
	var menu := Vector2(89,61)
	touch(menu,true)
	touch(menu,false)
	check(book.screen.menu,"Directory did not open")
	var row := book.screen.floor_center(index)
	touch(row,true)
	touch(row,false)
	for n in 480:
		if not book.changing: break
		book._process(FRAME)
		if not book._shot: await process_frame
	actor = book.chapter
	actor.set_process(false)
	var ok := not book.changing and book.number==index and not book.epilogue and not book.screen.menu
	check(ok,"Directory selection failed for floor %d"%index)
	return ok


func _first_wave(with_history: bool) -> void:
	wait_for(8.94)
	act(actor.hem_point(0),Vector2(0,-137))
	var last: float = actor.beats[-1]
	wait_for(last-actor.since-.08)
	check(actor.beat_count==actor.beats.size()-1 and not book.collection.earned.has(18),"The echo unlocked before the extra tap")
	wait_for(.17)
	check(book.collection.earned.has(18)==with_history,"A real and a default rhythm gave the same result")
	wait_for(1.04)
	check(actor.phase==actor.CATCH,"The bed did not answer")
	act(actor.hem_point(0),Vector2(0,-194))
	wait_for(5.7)
	check(actor.phase==actor.MEMORY and not actor.joined,"The childhood scene did not wait")


func _stitch_and_look(with_history: bool) -> void:
	act(actor.stitch_mark,Vector2(259,-134))
	wait_for(6.8)
	check(actor.phase==actor.FOLD,"The red tail was not repaired")
	check(book.collection.earned.has(20)==with_history,"The reunion did not reflect this journey")
	act(actor.frame_point())
	check(not book.collection.earned.has(19),"The frame unlocked before it was visible")
	wait_for(1.)
	check(actor.looking and actor.peek>.99,"The player did not inspect the frame")
	check(book.collection.earned.has(19)==with_history,"The frame ignored the player's previous visit")
	act(Vector2(780,490))
	wait_for(1.)


func _direct_entry() -> bool:
	# A returning player has the sixth entrance but no route this session.
	book.collection.visit(6)
	if not await _select(6): return false
	check(not book.memory.has("rhythm") and actor.beats.size()==4,"Direct entry did not start with the house rhythm")
	_first_wave(false)
	_stitch_and_look(false)
	var postcard := book._postcard()
	check(postcard.floors.is_empty() and postcard.routes.is_empty() and postcard.taps==0,"A direct visit invented a route")
	_expect("Direct bedroom, no previous journey",[])
	if not await _select(0): return false
	check(book.memory.is_empty(),"Cover retained previous journey")
	return aborts==0


func alley() -> void:
	super.alley()
	check(not book.collection.earned.has(5),"A cloth relay unlocked the dive")
	act(Vector2(1266,310),Vector2(12,155))
	wait_for(4.91)
	check(actor.phase==actor.Phase.PLAY and actor.rescued_red,"The second path lost the red fish")


func act(p: Vector2, delta := Vector2.ZERO) -> void:
	if hold_red_fish and actor._step==actor.RED:
		gestures+=1
		touch(p,true)
		wait_for(1.35)
		check(not book.collection.earned.has(11),"A held gesture unlocked the fish before release")
		touch(p,false)
		wait_for(.12)
		check(book.collection.earned.has(11),"The red fish did not join after the wait")
		return
	super.act(p,delta)


func supper() -> void:
	explore = false
	super.supper()
	check(actor.completed and book.memory.supper.path=="steam","Steam channel did not finish")
	_expect("Floor 3, steam and active rescue",[8])
	var again: Vector2 = book.screen.AGAIN
	touch(again,true)
	touch(again,false)
	actor = book.chapter
	actor.set_process(false)
	check(not book.changing and actor._step==actor.TURN and not actor.completed,"Replay did not reset the table")
	explore = true
	hold_red_fish = true
	super.supper()
	hold_red_fish = false
	check(actor.completed and book.memory.supper.path=="onion" and book.memory.supper.waited,"Scallion channel missed the wait")
	check(book.memory.supper.secret and book.memory.supper.boats>0,"No lighthouse and paper boat pair")


func summer() -> void:
	var keeps: RefCounted = actor.tokens
	act(keeps.centre(keeps.PHONE))
	wait_for(.93)
	check(keeps.close==keeps.PHONE,"The telephone did not open")
	act(keeps.centre(keeps.PHONE))
	check(not book.collection.earned.has(15),"A present-day phone call counted as the old number")
	act(Vector2(1143,446),Vector2(-718,0))
	wait_for(.17)
	check(actor.desk.date.text=="2006" and not book.collection.earned.has(15),"Year change counted as dialling")
	act(keeps.centre(keeps.PHONE))
	wait_for(.72)
	check(book.collection.earned.has(15),"No answer from the old telephone")
	act(Vector2(383,512),Vector2(736,0))
	act(Vector2(1450,692))
	wait_for(.92)
	check(keeps.close<0,"Telephone close-up stayed open")
	super.summer()
	check(book.collection.earned.has(14),"The purchase at the old shop was not recorded")
	check(book.memory.summer.height==121 and book.memory.summer.drawings.size()==1,"No hand-made memory for the frame")


func home() -> void:
	check(book.memory.passages.size()==5 and book.memory.passages[2].rescued and book.memory.supper.red,"Missing red-fish journey")
	check(book.memory.rhythm.size()==2 and not book.collection.earned.has(18),"The bedroom already answered on arrival")
	for i in 2:
		check(is_equal_approx(actor.beats[i+1]-actor.beats[i],book.memory.rhythm[i]),"Clock mismatch at beat "+str(i+1))
	_first_wave(true)
	check(book.collection.earned.has(18),"No fourth-floor echo on the bed")
	act(actor.ship_point(),Vector2(-206,0))
	wait_for(.73)
	check(book.collection.keeps==1 and not book.collection.earned.has(16),"One souvenir counted as two")
	act(actor.shell_point())
	wait_for(actor.beats[-1]+.5)
	check(book.collection.keeps==3 and book.collection.earned.has(16) and not actor.joined,"Missing boat and shell discoveries")
	_stitch_and_look(true)
	check(book.collection.earned.has(19) and book.collection.earned.has(20),"Frame or red-fish reunion missing")
	act(actor.hem_point(1),Vector2(0,-78))
	wait_for(3.)
	# The drag lasts twelve frames. Release near the crest of her next lift.
	wait_for(fposmod(1.26-12.*FRAME-actor.since,actor.LIFT_PERIOD))
	act(actor.hem_point(0),Vector2(0,-192))
	check(actor.matched and actor.reprise==2,"No shared lift at the crest")
	wait_for(4.1)
	act(actor.hem_point(0),Vector2(475,0))
	wait_for(.65)
	act(actor.hem_point(0),actor.receive_point(0)-actor.hem_point(0))
	wait_for(3.68)


func _walk() -> void:
	if not await _direct_entry(): return
	explore = true
	var expected := [[0,1,2,3],[4,5,6,7],[9,10,11],[12,13],[14,15],[16,17,18,19,20]]
	var order := [tide,alley,supper,echo,summer,home]
	for i in 6:
		if not await landing(i+1): return
		check(received.size()==previous,"A camera move granted a stitch")
		order[i].call()
		_expect("Floor "+str(i+1),expected[i])
		check(book.collection.available(i+1),"Reward missing on floor "+str(i+1))
		check(book.screen.done,"No exit after floor "+str(i+1))
		if not book.screen.done: return
	check(not book.collection.available(7),"The last page opened before the cat")
	if not await landing(7): return
	_expect("Reverse journey",[])
	for branch in ["wheels","awning","fruit","wire"]:
		check(actor.route==branch,"Unexpected return branch "+branch)
		wait_for(4.31)
		check(not book.collection.earned.has(21),"Early final stitch")
	wait_for(4.)
	check(actor.completed and book.epilogue,"The wave never reached the cat")
	var card := book._postcard()
	print("Postcard | ",JSON.stringify(card))
	check(card.floors==[1,2,3,4,5,6],"The postcard lost a floor")
	check(card.routes==["wire","fruit","awning","wheels"],"The postcard lost the street route")
	check(card.whale=="down" and card.rescued and card.supper=="onion","Missing cloth and table choices")
	check(card.taps==3 and card.drawing and card.measured,"Missing rhythm or childhood memories")
	var stroke: Dictionary = book.memory.summer.drawings[0]
	check(card.sketch.size()==1 and card.sketch[0].color==stroke.color.to_html(false) and card.sketch[0].dots.size()==2*stroke.points.size(),"The postcard lost the crayon drawing")
	_expect("Paw",[21])
	check(book.collection.available(7),"All 22 stitches did not open the last page")
	if not await landing(0): return
	check(book.memory.is_empty() and book.collection.earned.size()==22,"Returning to the cover erased the album")
	_expect("Back to cover",[])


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
	check(received.size()==22,"Missing stitches after all visits")
	for id in 22:
		check(id in received and book.collection.earned.has(id),"Never earned %d (%s)"%[id,book.collection.NAMES[id]])
	book.queue_free()
	await process_frame
	await create_timer(.57).timeout
	print("Stitches | ",received.size(),"/22 | ",gestures," gestures | ",aborts," failures")
	quit(int(aborts>0))
