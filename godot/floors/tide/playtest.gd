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
	floor_node.advance(1.43)
	assert(floor_node.shop._pool.visible and floor_node.street.sparrows.elapsed<1.6)
	assert(floor_node.shop.citrus[1].position.y>.506)
	floor_node.advance(2.50)
	assert(floor_node.step == floor_node.Step.CHOOSE)
	_pull(floor_node,Vector2(-151,126))
	floor_node.advance(.84)
	assert(floor_node.step == floor_node.Step.CHOOSE)
	var goal: Vector2 = floor_node.at(floor_node.BELL if route=="wheels" else floor_node.EAVE)
	_pull(floor_node,goal-floor_node.marker)
	floor_node.advance(1.16)
	assert(floor_node.route==route and floor_node.step==floor_node.Step.WIND)
	_pull(floor_node,-floor_node.arrow)
	floor_node.advance(.54)
	assert(floor_node.step==floor_node.Step.WIND and floor_node.missed)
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
	floor_node.advance(2.44)
	assert(floor_node.step==floor_node.Step.HOIST)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(2.0)
	assert(floor_node.completed and floor_node.memory.get("route")==route)
