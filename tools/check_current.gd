extends SceneTree
## Gesture physics, voluntary waiting and the actual projection used by the book.
const Current := preload("res://shared/current.gd")
const Journey := preload("res://journey.gd")
var faults := 0

func _initialize() -> void:
	check_school()
	run.call_deferred()


func require(ok: bool, description: String) -> void:
	if not ok:
		faults += 1
		push_error(description)


func check_school() -> void:
	var q := Current.new()
	var red := Vector2(210,520)
	var next := Vector2(670,260)
	var before := q.energy
	q.catch_edge(red)
	q.pull(next)
	q.cancel()
	require(q.energy==before and q.route.is_empty(),"Cancelled lift changed the tide")
	q.catch_edge(red)
	q.pull(next)
	q.release(false)
	for frame in 24:
		q.advance(.025,.6,Vector2.ZERO,red,next)
	require(q.position==red and q.route.is_empty() and q.losses==1,"Rejected crest did not turn back")
	for frame in 70:
		q.advance(.02,1.6,Vector2.ZERO,red,next)
	require(q.behaviour==q.GUIDE and q.swim(2).dot(next-red)>0.,"The late fish did not show the way")
	var interest := q.trust
	var contacts := 0
	for frame in 55:
		contacts+=int(q.advance(.02,2.,red,red,next))
	require(contacts==1 and q.trust>interest and q.behaviour==q.CIRCLE,"Waiting beside the red fish had no effect")
	q.catch_edge(red)
	var separation := .0
	var first := q.swim(0)
	var late := q.swim(2)
	for frame in range(1,11):
		q.pull(red.lerp(next,frame/10.))
		q.advance(.025,.0,red,red,next)
		separation = maxf(separation,(q.swim(0)-first).distance_to(q.swim(2)-late))
	require(separation>14.,"Leaders and the patched tail travelled in lockstep")
	q.release(true,&"cotton")
	var power := q.energy
	var bond := q.trust
	require(q.route.size()==1 and power>.68 and q.direction.y<0.,"Cast lost strength or direction")
	require(q.strokes.size()==1 and q.strokes[0].kind==&"cotton","Missing contact material")
	var points: PackedVector2Array = q.strokes[0].points
	require(points.size()>4 and points[0]==red and points[-1]==next,"Incomplete contact curve")
	q.moor()
	require(q.trust==bond and q.energy==power and q.strokes.is_empty(),"The next room lost the current")
	print("Shoal | one greeting | affinity ",bond," | crest ",power)


func run() -> void:
	var book := Journey.new()
	root.add_child(book)
	book.set_process(false)
	book.chapter.set_process(false)
	await process_frame
	book._mount(2)
	book.chapter.set_process(false)
	for tick in 90:
		book.chapter._frame(1./60.)
		book._process(1./60.)
	var initial := book.wave.tide.trust
	var pos: Vector2 = book.chapter.late_fish
	for down in [true,false]:
		var tap := InputEventScreenTouch.new()
		tap.position = pos+book.margin
		tap.index = 1
		tap.pressed = down
		root.push_input(tap,true)
		for frame in (3 if down else 96):
			book.chapter._frame(1./60.)
			book._process(1./60.)
	require(book.contact_id==-1 and not book.held and book.wave.tide.trust==initial,"Lifted finger greeted the red fish")
	for i in [1,3,4,5,6]:
		book._mount(i)
		var actor: Node = book.chapter
		actor.set_process(false)
		require(actor.tide_state==book.wave.tide,"Independent school in "+str(i))
		for frame in [Vector2(1600,900),Vector2(1754,900),Vector2(2120,900),Vector2(1600,1371)]:
			var room := book.rooms[i]
			room.fit(Vector2i(frame),(frame-Vector2(1600,900))*.5)
			var coverage := Vector2(room.view.size)*room.picture.scale
			require(coverage.distance_to(frame)<.01 and room.picture.position==Vector2.ZERO,"Unpainted border")
			require(absf(Vector2(room.view.size).aspect()-frame.aspect())<.003,"Stretched viewport")
			for p in [Vector2(8,44),Vector2(1334,541),Vector2(801,417)]:
				var pixel: Vector2 = actor.lens.pixel(p)
				var point: Vector3 = actor.lens.project_position(pixel,1.34)
				require(actor.at(point).distance_to(p)<.05,"Projection missed "+str(p))
		book._fit()
		actor.advance(1.28)
		book._process(.05)
		if i==3:
			var start: float = actor.lens.fov
			book._down(Vector2(320,140))
			book._drag(Vector2(192,239))
			for frame in 100:
				book._process(1./60.)
			require(actor.lens.fov<start-5. and absf(actor.lens.h_offset)>.001,"Holding blank space did not look closer")
			book._abort()
			require(is_equal_approx(actor.lens.fov,start) and actor.lens.h_offset==0.,"Cancel did not restore framing")
		await process_frame
	book._mount(0)
	require(book.wave.tide.trust==.16 and book.memory.is_empty(),"New game did not start fresh")
	book.queue_free()
	await process_frame
	await create_timer(.45).timeout
	print("Projected input | 5 sets × 4 sizes | ",faults," failures")
	quit(int(faults>0))
