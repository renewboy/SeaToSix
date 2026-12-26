extends RefCounted


func _tap(f: Node, branch: int, interval: float) -> void:
	var p: Vector2 = f.point(branch)
	f.press(p)
	f.release(p)
	f.advance(interval)


func _pull(f: Node, branch: int, length_px: float) -> void:
	var p: Vector2 = f.point(branch)
	var q := p - Vector2(0,length_px)
	f.press(p)
	f.drag(q)
	f.release(q)


func run(floor_node: Node) -> void:
	var f := floor_node
	var p: Vector2 = f.point(0)
	f.press(p)
	f.drag(p-Vector2(0,182))
	f.cancel()
	f.release(p)
	assert(f.phase == f.WAKE)
	f.press(p)
	f.drag(p-Vector2(0,183))
	f.drag(p)
	f.release(p)
	assert(f.phase == f.WAKE and f.touched < 0)
	_tap(f,0,.25)
	_pull(f,0,69.)
	assert(f.phase == f.WAKE)
	_pull(f,0,177.)
	f.advance(2.1)
	assert(f.phase == f.COMPARE)
	_tap(f,1,1.7)
	assert(not f.answered and not f.completed)
	_tap(f,2,2.05)
	assert(f.answered and f.memory["rhythm"].is_empty())
	var upper: Vector2 = f.point(2)
	f.press(upper)
	f.drag(upper-Vector2(0,172))
	f.cancel()
	assert(f.phase == f.SEND and not f.completed)
	_tap(f,2,.25)
	_tap(f,2,.55)
	_tap(f,2,2.1)
	assert(f.answered and f.phase == f.SEND)
	assert(f.memory["rhythm"].size() == 2)
	assert(absf(f.memory["rhythm"][0]-.25)<.018 and absf(f.memory["rhythm"][1]-.55)<.018)
	_pull(f,2,180.)
	f.advance(4.6)
	assert(f.completed)
