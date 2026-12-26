extends RefCounted

var path := "steam"
var rescue := true
var secret := true


func _mirrors(f: Node) -> void:
	var first := 0 if path=="steam" else 1
	var next := 1-first
	var z := -.79 if first==0 else .14
	var p: Vector2 = f._mirror_point(first,f._joins[first])
	var end: Vector2 = f._mirror_point(first,z)
	f.press(p)
	assert(f._holding and f._moving==first)
	f.drag(end)
	f.advance(.23)
	assert(absf(f._joins[first]-z)<.015 and not f._caught())
	f.drag(p)
	assert(f._joins.is_equal_approx(f.SEPARATE))
	f.release(end)
	f.advance(.7)
	assert(f._step==f.ALIGN and f._moving==next and absf(f._joins[first]-z)<.015)
	var saved: Vector2 = f._joins
	p = f.marker
	end = f.marker+f.arrow
	assert(Rect2(0,0,1600,900).has_point(p) and Rect2(0,0,1600,900).has_point(end))
	f.press(p)
	f.drag(end)
	assert(f._caught())
	f.drag(p)
	assert(not f._caught())
	f.drag(end)
	f.cancel()
	assert(f._joins.is_equal_approx(saved) and not f._holding)
	f.press(p)
	f.release(end)
	assert(f._step==f.DEPART and absf(f._joins[next]-z)<.015)


func run(floor_node: Node) -> void:
	var f = floor_node
	for stage in f.ORDER:
		if stage==f.SUNSET: break
		if stage==f.UNFURL:
			f.advance(1.19)
			assert(f._painted.visible and f._table.visible and f._bay.visible)
			assert(f._reflection.render_target_update_mode==SubViewport.UPDATE_ALWAYS)
			assert(not f.lens.get_cull_mask_value(2))
			f.advance(2.15)
			assert(f._bay.visible and not f._table.visible and not f._painted.visible)
			assert(f._reflection.render_target_update_mode==SubViewport.UPDATE_DISABLED)
		else:
			f.advance(3.34 if stage==f.SAIL else 1.36)
		assert(f._step==stage and f.marker!=Vector2.ZERO)
		var p: Vector2 = f.marker
		var end: Vector2 = p+f.arrow
		assert(f.arrow.length()>80.)
		assert(Rect2(0,0,1600,900).has_point(p) and Rect2(0,0,1600,900).has_point(end))
		f.press(Vector2(1520,771))
		assert(not f._holding)
		if stage==f.ALIGN:
			_mirrors(f)
			continue
		f.press(p)
		f.drag(p.lerp(end,.61))
		var half: float = f._pull
		assert(absf(half-.61)<.04)
		f.advance(.18)
		assert(is_equal_approx(f._pull,half))
		if stage==f.LID:
			assert(f._bay.lid.rotation.x<-.38 and f._bay.lid.position.y>3.5)
		if stage==f.DEPART:
			var x: float = f._boat.position.x
			var seam: float = (f._joins.x+f._joins.y)*.5
			assert(absf(f._boat.position.z-f.Inlet.track(x,f._far_bank().z,Vector2.ONE*seam))<.002)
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
	assert(absf(f.memory.supper.seam-(-.79 if path=="steam" else .14))<.015)
	assert(f._table.visible and not f._bay.visible)
	assert(f.lens.position.is_equal_approx(f.HOME+f.VIEW[f.SUNSET]))
