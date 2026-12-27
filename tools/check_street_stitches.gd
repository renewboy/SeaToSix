extends SceneTree
## Direct chapter checks. Use an in-memory record so tests never touch a player's album.
const Street := preload("res://floors/tide/return_wave.gd")
const StreetTest := preload("res://floors/tide/playtest.gd")
const Alley := preload("res://main.gd")
var earned: Dictionary = {}
var notices: Array[int] = []
var errors := 0
var alley: Alley


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func collect(id: int) -> void:
	check(not earned.has(id),"Duplicate discovery %s"%id)
	earned[id] = true
	notices.append(id)


func check_street() -> void:
	var f := Street.new()
	root.add_child(f)
	f.set_process(false)
	f.unlocked = earned
	f.discovery.connect(collect)
	f.enter_room({})
	f.open_call()
	var player := StreetTest.new()
	player.run(f)
	check(notices==[0] and f.shop.tags[0].visible,"First tag was not pinned at the cane")
	f.revisit_fork()
	check(f.can_ascend() and f.fork_points().size()==4 and f.arrow==Vector2.ZERO,"Missing fork alternatives")
	check(f.fork_hints()==PackedInt32Array([2]) and f.instruction.contains("电线"),"Street guide should only suggest the wire")
	var spanner: Vector2 = f.at(f.shop.spanners[2].position-Vector3.UP*.22)
	f.observe(spanner,.1)
	f.advance(.15)
	check(f.shop.hover==2 and f.shop._swung[2]<f.clock-.1,"Hover played a note too soon")
	f.observe(spanner,.95)
	var hit: float = f.shop._swung[2]
	f.advance(.2)
	f.observe(spanner,1.27)
	check(f.shop._swung[2]==hit and absf(f.shop.spanners[2].rotation.z)>.02,"Spanner did not ring once")
	f.observe(Vector2.INF,0.)
	f.press(spanner)
	f.release(spanner)
	check(f.shop._swung[2]>hit and not f.holding,"Press did not replay the spanner")
	var fan: Vector2 = f.at(f.shop.fan.position)
	f.observe(fan,.92)
	check(f.shop._fan_at==f.clock,"Fan ignored a lingering finger")
	f.observe(Vector2.INF,0.)
	f.press(f.marker)
	f.drag(f.fork_points()[3])
	check(f.fork_hints()==PackedInt32Array([3]),"Feedback did not follow the chosen route")
	f.cancel()
	check(f.fork_hints()==PackedInt32Array([2]),"Cancelling a drag disclosed the other paths")
	f.prepare_ascent()
	check(f.completed and f.route=="wheels" and notices==[0],"A preview changed the departure")
	for key: String in ["wire","fruit","awning","wheels"]:
		player.revisit(f,key)
		check(f.route==key and f.can_ascend(),"Revisit failed on "+key)
	check(notices==[0,2,3,1] and f.routes.size()==4,"Missing or repeated street stitch")
	var order: Array = f.routes.duplicate(true)
	f.start_reward()
	check(f.fork_hints().size()==4,"Missing instruments in the unlocked concert")
	for p: Vector2 in f.fork_points():
		f.press(p)
		f.advance(.23)
		f.release(p)
		f.advance(.18)
	f.advance(.71)
	check(f.rewarding and f.concert.chorus_at>0. and f.shop.orchard.visible,"Four sounds did not meet")
	check(f.creatures.swimmers[0].visible and f.creatures.swimmers[5].visible,"Missing duet")
	check(f.routes==order and notices.size()==4,"Concert changed story history")
	f.returning = true
	f.enter_room(f.memory)
	for i in 4:
		check(f.route==order[3-i].path,"Wrong reverse crossing")
		f.advance(f.REJOIN)
	f.advance(3.1)
	check(f.completed and notices.size()==4,"Street reprise changed collection")
	f.queue_free()


func advance(seconds: float) -> void:
	for n in ceili(seconds*60.):
		alley._frame(1./60.)


func stroke(p: Vector2, change: Vector2) -> void:
	alley.press(p)
	for i in range(1,7):
		alley.drag(p+change*i/6.)
		advance(.096)
	alley.release(p+change)
	advance(.2)


func check_alley() -> void:
	alley = preload("res://main.tscn").instantiate()
	root.add_child(alley)
	alley.set_process(false)
	alley.unlocked = earned
	alley.discovery.connect(collect)
	alley.enter_room(false)
	advance(1.3)
	var chime := Vector2(174,81)
	check(alley.at_chime(chime),"Projected chime misses touch")
	alley.observe(chime,.09)
	check(alley._watched==alley.CHIME and alley._chime_at<0.,"Chime fired on hover")
	alley.observe(chime,1.)
	var struck := alley._chime_at
	advance(.31)
	alley.observe(chime,1.3)
	check(struck>0. and struck==alley._chime_at,"Chime should respond just once on dwell")
	alley.observe(Vector2.INF,.0)
	alley.press(chime)
	alley.release(chime)
	check(alley._chime_at>struck and not alley.vest_held,"Chime click stole a gesture")
	stroke(alley._shirt_point(),Vector2(13,-136))
	advance(1.2)
	stroke(Vector2(310,541),Vector2(6,-117))
	advance(1.8)
	var peg: Vector2 = alley.sheets[0].peg(true)
	alley.observe(peg,.91)
	check(not alley.clip_found and alley.clip_at==alley.clock,"Dwell changed pin collection")
	alley.observe(Vector2.INF,0.)
	alley.press(peg)
	alley.release(peg)
	check(alley.clip_found and alley.hold<0,"Pin was not clickable")
	stroke(Vector2(797,510),Vector2(-190,2))
	advance(5.4)
	stroke(alley.HOME,alley.CROSSING-alley.HOME)
	stroke(alley.CROSSING,Vector2(12,-137))
	check(notices.size()==4,"Pending direction gave a free stitch")
	advance(11.46)
	check(alley.phase==Alley.Phase.WAIT and notices.back()==4,"Missing leap")
	stroke(Vector2(1336,459),Vector2(0,-117))
	check(not alley.rescued_red and not earned.has(6),"Sending silver fish rescued the red fish")
	stroke(alley.late_fish,Vector2(433,6))
	advance(4.83)
	check(notices.back()==6,"Missing active rescue")
	stroke(Vector2(286,483),Vector2(0,-131))
	advance(.6)
	stroke(alley.sail.position,Vector2(780.,412.)-alley.sail.position)
	check(not earned.has(7),"A partial crossing earned a sailing stitch")
	stroke(alley.sail.position,Vector2(1322.,560.)-alley.sail.position)
	advance(4.84)
	check(notices.back()==7 and not earned.has(5),"A boat cast gave a free dive")
	stroke(Vector2(1266.,310.),Vector2(12.,155.))
	advance(4.91)
	check(notices==[0,2,3,1,4,6,7,5],"Unexpected embroidery order")
	alley.start_reward()
	stroke(Vector2(742.,481.),Vector2(-83.,-177.))
	check(alley.phase==Alley.Phase.POD and not alley.hud.done and alley.ocean.calves.size()==5,"Missing family of whales")
	alley.enter_room(true)
	check(not alley.rewarding and not alley.ocean.calves[0].visible,"Pod leaked to cover")
	alley._restart(false)
	alley.course = .93
	earned.clear()
	for i in 91:
		alley.reprise(i/90.)
	check(earned.is_empty(),"Reprise issued a manual discovery")
	alley.queue_free()


func run() -> void:
	check_street()
	await process_frame
	check_alley()
	await process_frame
	await create_timer(.59).timeout
	print("Street and alley stitches ",notices," | ",errors," failures")
	quit(int(errors>0))
