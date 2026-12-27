extends RefCounted

var route := "wheels"


func _pull(floor_node: Node, displacement: Vector2) -> void:
	var start: Vector2 = floor_node.marker
	floor_node.press(start)
	floor_node.drag(start+displacement*.58)
	floor_node.advance(.13)
	floor_node.drag(start+displacement)
	floor_node.advance(.2)
	floor_node.release(start+displacement)


func _answer(floor_node: Node) -> void:
	var phone: Node = floor_node.phone_call
	if not phone.active:
		return
	floor_node.advance(.98)
	assert(not floor_node.current.visible and not floor_node.holding and phone.phone.visible)
	var ear: Vector2 = phone.ear()
	floor_node.press(ear)
	floor_node.drag(ear-Vector2(0,92))
	floor_node.cancel()
	floor_node.advance(.43)
	assert(phone.active and not phone.answered and not phone.picking_up)
	ear = phone.ear()
	floor_node.press(ear)
	floor_node.release(ear)
	assert(phone.answered and not floor_node.holding)
	floor_node.advance(.83)
	assert(floor_node.instruction==phone.LINES[0])
	if route=="awning":
		floor_node.press(phone.SKIP)
		floor_node.release(phone.SKIP)
	else:
		for i in range(1,phone.START.size()):
			floor_node.advance(phone.START[i]+.13-phone.time)
			assert(floor_node.instruction==phone.LINES[i])
		assert(floor_node.flood.visible and floor_node.current.visible)
		floor_node.advance(phone.END-phone.time+.24)
	assert(not phone.active and not phone.visible and not floor_node.flood.visible)
	assert(floor_node.memory.get("watermelon",false) and floor_node.current.visible)


func run(floor_node: Node) -> void:
	var claims: Array[int] = []
	var expect: int = floor_node.STITCH[route]
	var known: bool = floor_node.unlocked.has(expect)
	var note := func(id: int) -> void: claims.append(id)
	floor_node.discovery.connect(note)
	_answer(floor_node)
	floor_node.advance(.35)
	var street: Node = floor_node.street
	for point: Vector3 in [street.sparrows.flock[0].position,floor_node.creatures.kitten.head.global_position,street.orange.position]:
		var p: Vector2 = floor_node.at(point)
		floor_node.press(p)
		floor_node.advance(.14)
		assert(not floor_node.holding)
		floor_node.release(p)
		floor_node.advance(.22)
	assert(street.sparrows.elapsed<1.5 and street.nuzzle>.1 and street.progress>.1)
	floor_node.advance(.39)
	var start: Vector2 = floor_node.marker
	floor_node.press(start)
	floor_node.drag(start+Vector2(0,-220))
	floor_node.cancel()
	floor_node.advance(.8)
	assert(not floor_node.completed and floor_node.step == floor_node.Step.LIFT)
	_pull(floor_node,Vector2(36,-23))
	floor_node.advance(.8)
	assert(floor_node.step == floor_node.Step.LIFT)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(1.17)
	assert(floor_node.instruction.is_empty())
	floor_node.advance(.26)
	assert(floor_node.shop._pool.visible and floor_node.street.sparrows.elapsed<1.6)
	assert(floor_node.shop.citrus[1].position.y>.506)
	floor_node.advance(2.50)
	assert(floor_node.arrow==Vector2.ZERO and floor_node.fork_points().size()==4)
	var spanner: Vector2 = floor_node.at(floor_node.shop.spanners[2].position-Vector3.UP*.23)
	floor_node.observe(spanner,.87)
	assert(floor_node.shop.hover==2)
	floor_node.observe(Vector2.INF,0.)
	assert(floor_node.shop.hover==-1)
	var from: Vector2 = floor_node.marker
	floor_node.press(from)
	for i in 4:
		floor_node.drag(floor_node.fork_points()[i])
		assert(floor_node.fork_selected()==i)
	floor_node.cancel()
	floor_node.advance(.75)
	assert(claims.is_empty() and not floor_node.can_ascend())
	assert(floor_node.step == floor_node.Step.CHOOSE)
	_pull(floor_node,Vector2(-151,126))
	floor_node.advance(.84)
	assert(floor_node.step == floor_node.Step.CHOOSE)
	var goal: Vector2 = floor_node.at(floor_node.LANDINGS[route])
	assert(Rect2(0,0,1600,900).has_point(goal))
	_pull(floor_node,goal-floor_node.marker)
	floor_node.advance(1.16)
	assert(floor_node.route==route and floor_node.step==floor_node.Step.WIND)
	assert(floor_node.wave_result==1)
	_pull(floor_node,-floor_node.arrow)
	floor_node.advance(.54)
	assert(floor_node.step==floor_node.Step.WIND and floor_node.missed)
	assert(floor_node.wave_result==-1)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(.22)
	assert(floor_node.step==floor_node.Step.RELAY)
	start=floor_node.marker
	floor_node.press(start)
	floor_node.drag(start+floor_node.arrow*.73)
	floor_node.advance(.35)
	var mid: float = floor_node.progress
	floor_node.drag(start+floor_node.arrow*.11)
	assert(floor_node.progress<mid)
	floor_node.cancel()
	assert(floor_node.wave_result==0)
	floor_node.advance(.57)
	_pull(floor_node,floor_node.arrow+Vector2(0.,225.))
	floor_node.advance(.67)
	assert(floor_node.step==floor_node.Step.RELAY and floor_node.missed)
	if route=="wheels":
		_pull(floor_node,floor_node.arrow*.46)
		floor_node.advance(.62)
		assert(floor_node.midstream and floor_node.step==floor_node.Step.RELAY)
		_pull(floor_node,floor_node.arrow*.11)
		floor_node.advance(.53)
		assert(floor_node.midstream and floor_node.missed)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(.031)
	if route=="fruit":
		assert(floor_node.shop.orchard.visible and floor_node.shop.orchard.multimesh.instance_count>=200)
	elif route=="wire":
		assert(floor_node.street.sparrows.flock[1].position.y>2.94)
	elif route=="wheels":
		for spokes: ShaderMaterial in floor_node.shop.spokes:
			assert(spokes.get_shader_parameter("uncurl")>.99)
	floor_node.advance(2.44)
	assert(floor_node.step==floor_node.Step.HOIST)
	_pull(floor_node,floor_node.arrow)
	assert(claims.is_empty(),"Route awarded before landing on the bamboo")
	floor_node.advance(2.0)
	assert(floor_node.completed and floor_node.memory.get("route")==route)
	assert(claims.is_empty() if known else claims==[expect])
	floor_node.discovery.disconnect(note)
	var tip: Vector2 = floor_node.at(floor_node.crest)
	floor_node.press(tip)
	floor_node.drag(tip+Vector2(-178,154))
	floor_node.advance(.2)
	floor_node.cancel()
	floor_node.advance(.2)
	assert(floor_node.completed and floor_node.routes.size()==1)
	floor_node.press(tip)
	floor_node.drag(tip+Vector2(-90.,333.))
	floor_node.release(tip+Vector2(-90.,333.))
	assert(floor_node.can_ascend() and floor_node.step==floor_node.Step.CHOOSE)
	floor_node.prepare_ascent()
	assert(floor_node.completed and floor_node.routes.size()==1 and floor_node.route==route)


func revisit(floor_node: Node, next: String) -> void:
	var tip: Vector2 = floor_node.at(floor_node.crest)
	floor_node.press(tip)
	floor_node.drag(tip+Vector2(-128,330))
	floor_node.advance(.19)
	floor_node.release(tip+Vector2(-128,330))
	assert(floor_node.step==floor_node.Step.CHOOSE and not floor_node.completed and floor_node.can_ascend())
	_pull(floor_node,floor_node.at(floor_node.LANDINGS[next])-floor_node.marker)
	floor_node.advance(1.17)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(.22)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(2.4)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(1.98)
	assert(floor_node.completed and floor_node.route==next and floor_node._answer_sent)
