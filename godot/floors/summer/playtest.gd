extends RefCounted
func run(f: Node) -> void:
	var initial: float = f.amount
	f.press(f.marker)
	f.drag(f.marker+f.arrow)
	assert(f.locked and is_equal_approx(f.amount,.55))
	f.cancel()
	assert(not f.locked and f.amount==initial)
	f.press(Vector2(431,190))
	f.drag(Vector2(431,821))
	f.release(Vector2(431,821))
	assert(not f.completed and f.phase==0)
	f.press(Vector2(431,722))
	f.release(Vector2(431,379))
	f.advance(.5)
	assert(f.phase==1)
	var p: Vector2 = f.marker
	f.press(p)
	f.release(p+f.arrow)
	f.advance(4.2)
	assert(f.completed)
