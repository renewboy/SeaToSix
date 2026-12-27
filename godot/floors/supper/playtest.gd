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
	assert(f.wave_result==1 and f.arrow==Vector2.ZERO)
	p = f._mirror_point(next,f._joins[next])
	end = f._mirror_point(next,z)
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


func _reflections(f: Node) -> void:
	assert(f._step==f.SAIL and f.arrow.is_zero_approx())
	var optics = f._optics
	assert(not optics.joined() and not f._other.visible)
	var order := [0,1,2] if path=="steam" else [2,1,0]
	for i in order:
		var p: Vector2 = f.optic_point(i)
		var delta := Vector2(206,0) if i==2 else Vector2(0,-122)
		f.press(p)
		assert(f._holding and optics._finger==i)
		f.drag(p+delta)
		f.advance(.2)
		assert(optics.caught[i] and f.wave_edge.distance_to(f.at(f.HOME+f.HARBOUR))<13.)
		if i<2:
			f.drag(p+delta*1.47)
			assert(not optics.caught[i])
		f.cancel()
		assert(not optics.caught[i] and f.wave_result==0)
		f.press(p)
		f.drag(p+delta*.35)
		f.advance(.25)
		assert(not optics.joined())
		f.release(p+delta)
		assert(f.wave_result==1)
		if i!=order.back(): assert(f._step==f.SAIL)
	assert(f._step==f.LIFT and optics.joined())
	assert(absf(optics.china.rotation.x)>.045 and absf(optics.saucer.rotation.z)>.18)
	assert(absf(optics.cup.position.x-.02)<.025)


func run(floor_node: Node) -> void:
	var f = floor_node
	var earned: Array[int] = []
	var record := func(id: int): earned.append(id)
	f.discovery.connect(record)
	var expected := []
	if secret and not f.unlocked.has(10): expected.append(10)
	if rescue and not f.unlocked.has(11): expected.append(11)
	var route_id := 8 if path=="steam" else 9
	if not f.unlocked.has(route_id): expected.append(route_id)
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
			f.advance(3.34 if stage==f.HORIZON else 1.36)
		assert(f._step==stage and f.arrow==Vector2.ZERO and not f._other.visible)
		if stage==f.SAIL:
			_reflections(f)
			continue
		if stage==f.HORIZON:
			assert(f._sunset.visible and not f._table.visible and f._egg.visible)
			assert(f._gold.get_shader_parameter("sun_shape")==1. and not f._sticks[0].visible)
		var p: Vector2 = f._start()
		var end: Vector2 = f._goal()
		assert((end-p).length()>80.)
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
			assert(f._bay.lid.rotation.x<-.38 and absf(f._bay.lid.position.y-f.Inlet.LID.y-4.99*half)<.024)
		if stage==f.DEPART:
			var x: float = f._boat.position.x
			var seam: float = (f._joins.x+f._joins.y)*.5
			assert(absf(f._boat.position.z-f.Inlet.track(x,f._far_bank().z,Vector2.ONE*seam))<.002)
		f.drag(p.lerp(end,.27))
		assert(absf(f._pull-.27)<.04)
		f.release(p.lerp(end,.27))
		f.advance(.97)
		assert(f._step==stage and f._pull==0.)
		assert(f.wave_result==-1)
		f.press(f._start())
		f.drag(f._goal())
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
			var port: Vector2 = f.at(f.HOME+f._bay.pools.PORTS[0])
			assert(Rect2(0,0,1600,900).has_point(port))
			var light: Vector2 = f.at(f._bay.beacon.global_position+Vector3.UP*1.07)
			f.observe(light,1.2)
			f.observe(Vector2.INF,0.)
			assert(earned.is_empty() and not f._secret)
			f.press(light)
			f.cancel()
			f.release(light)
			f.press(port)
			f.cancel()
			f.release(port)
			assert(earned.is_empty() and not f._secret and f._bay.pools.found==0)
			f.press(port)
			f.release(port)
			f.advance(.35)
			assert(f._bay.pools.found==1 and f._bay.pools.boats[0].visible)
			assert(f.wave_result==0 and not f._holding and earned.is_empty())
			var beacon: Vector2 = f.at(f._bay.beacon.global_position+Vector3.UP*1.07)
			f.press(beacon)
			f.release(beacon)
			assert(f._secret and not f._holding and f._step==stage)
			f.press(beacon)
			f.release(beacon)
			assert(earned==([10] if expected.has(10) else []))
		p = f._start()
		end = f._goal()
		if stage==f.CHANNEL:
			end = f.at(f.HOME+f._target(stage,1 if path=="onion" else -1))
		if stage==f.RED and not rescue:
			p = f.at(f._boat.global_position+Vector3.UP*.56)
			end = p+Vector2(361.,-69.)
		if stage==f.RED:
			var red: Vector2 = f._start()
			f.press(red)
			f.advance(1.34)
			f.cancel()
			f.release(red)
			assert(not earned.has(11) and not f._met_red)
			if rescue:
				p = f._start()
				end = p
		f.press(p)
		if stage==f.RED and rescue:
			f.advance(1.31)
			assert(f._met_red and f._caught() and not earned.has(11))
		f.drag(end)
		assert(f.wave_edge!=Vector2.ZERO)
		f.release(end)
		assert(f._step!=stage and f.wave_result==1)
	f.advance(.68)
	assert(f._sounded and not f._other.visible and not f._table.visible)
	assert(f._gold.get_shader_parameter("sun_shape")==1. and f._sticks[0].visible)
	f.advance(.63)
	assert(f._gold.get_shader_parameter("sun_shape")==1.)
	f.advance(1.43)
	assert(f._table.visible and f._other.visible and not f._sunset.visible)
	assert(f._gold.get_shader_parameter("sun_shape")==0.)
	f.advance(4.10)
	assert(f.completed)
	assert(earned==expected)
	f.discovery.disconnect(record)
	assert(f.memory.supper.path==path and f.memory.supper.red==rescue)
	assert(f.memory.supper.secret==secret and f.memory.supper.waited==rescue)
	assert(f.memory.supper.boats==(1 if secret else 0))
	assert(absf(f.memory.supper.seam-(-.79 if path=="steam" else .14))<.015)
	assert(f._table.visible and not f._bay.visible)
	assert(f.lens.position.is_equal_approx(f.HOME+f.VIEW[f.SUNSET]))


func check_reward(f: Node) -> void:
	var initial: Dictionary = f.memory.duplicate(true)
	var earned: Array[int] = []
	var record := func(id: int): earned.append(id)
	f.discovery.connect(record)
	for frame in f.preview_count():
		f.prepare_view(frame)
	assert(earned.is_empty())
	f.start_reward()
	f.advance(.82)
	var helm = f._free
	var mast: Vector2 = f.at(f._boat.global_position+Vector3.UP*.029)
	var saved: float = helm.voyage
	f.press(mast)
	assert(helm.grab==helm.SKIFF)
	var ahead: Vector2 = f.at(f.HOME+helm._path(f,.79)+Vector3.UP*.029)
	f.drag(ahead)
	var held: float = helm.voyage
	assert(held>.72)
	f.advance(.51)
	assert(is_equal_approx(held,helm.voyage))
	f.drag(mast)
	assert(helm.voyage<held)
	f.cancel()
	assert(is_equal_approx(saved,helm.voyage))
	f.press(mast)
	f.release(mast)
	assert(helm._stride<0.)
	f.advance(23.)
	assert(helm.reached==15)
	for i in 4:
		var p: Vector2 = f._grip() if i==3 else f.optic_point(i)
		var end := p+(Vector2(-120,0) if i>1 else Vector2(17,93))
		f.press(p)
		assert(helm.grab==i)
		f.drag(end)
		assert(not helm.connected[i])
		f.cancel()
		assert(helm.connected[i])
		f.press(p)
		f.release(end)
		f.advance(.15)
	assert(not helm.connected.has(true))
	assert(not f.completed and f.memory==initial and earned.is_empty())
	f.enter_room(f.memory)
	assert(not f._free and f._step==f.TURN and f._optics.spin==Vector3.ZERO)
	f.discovery.disconnect(record)
