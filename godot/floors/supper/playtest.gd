extends RefCounted

var path := "steam"
var rescue := true
var secret := true


func run(floor_node: Node) -> void:
	var f = floor_node
	for stage in f.ORDER:
		if stage==f.SUNSET: break
		f.advance(3.34 if stage in [f.UNFURL,f.SAIL] else 1.36)
		assert(f._step==stage and f.marker!=Vector2.ZERO)
		var p: Vector2 = f.marker
		var end: Vector2 = p+f.arrow
		assert(f.arrow.length()>80.)
		assert(Rect2(0,0,1600,900).has_point(p) and Rect2(0,0,1600,900).has_point(end))
		f.press(Vector2(1520,771))
		assert(not f._holding)
		f.press(p)
		f.drag(p.lerp(end,.61))
		var half: float = f._pull
		assert(absf(half-.61)<.04)
		f.advance(.18)
		assert(is_equal_approx(f._pull,half))
		f.drag(p.lerp(end,.27))
		assert(absf(f._pull-.27)<.04)
		f.release(p.lerp(end,.27))
		f.advance(.97)
		assert(f._step==stage and f._pull==0.)
		f.press(f.marker)
		f.drag(f.marker+f.arrow)
		f.cancel()
		assert(f._step==stage and not f._holding and f._pull==0.)
		if stage==f.CHANNEL:
			var upper: Vector2 = f.at(f.HOME+f._target(stage,-1))
			var lower: Vector2 = f.at(f.HOME+f._target(stage,1))
			f.press(p)
			f.drag(upper)
			assert(f._route==-1 and f._caught())
			f.drag(upper.lerp(lower,.5))
			assert(not f._caught() and f._boat.position.x< -3.5)
			f.drag(lower)
			assert(f._route==1 and f._caught())
			f.cancel()
		if stage==f.CHANNEL and secret:
			var beacon: Vector2 = f.at(f._bay.beacon.global_position+Vector3.UP*1.07)
			f.press(beacon)
			f.release(beacon)
			assert(f._secret and not f._holding and f._step==stage)
		if stage==f.ALIGN:
			f.press(p)
			f.release(p.lerp(end,1.57))
			assert(f._step==stage and f._pull>1.)
			f.advance(1.)
		p = f.marker
		end = p+f.arrow
		if stage==f.CHANNEL:
			end = f.at(f.HOME+f._target(stage,1 if path=="onion" else -1))
		if stage==f.RED and not rescue:
			p = f.at(f._boat.global_position+Vector3.UP*.56)
			end = p+Vector2(361.,-69.)
		f.press(p)
		f.drag(end)
		f.release(end)
		assert(f._step!=stage)
	f.advance(6.84)
	assert(f.completed)
	assert(f.memory.supper.path==path and f.memory.supper.red==rescue)
	assert(f.memory.supper.secret==secret)
	assert(f._table.visible and not f._bay.visible)
	assert(f.lens.position.is_equal_approx(f.HOME+f.VIEW[f.SUNSET]))
