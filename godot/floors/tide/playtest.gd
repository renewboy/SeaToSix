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


func run(floor_node: Node) -> void:
	floor_node.advance(.35)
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
	floor_node.advance(3.93)
	assert(floor_node.step == floor_node.Step.CHOOSE)
	_pull(floor_node,Vector2(-151,126))
	floor_node.advance(.84)
	assert(floor_node.step == floor_node.Step.CHOOSE)
	var goal: Vector2 = floor_node.at(floor_node.BELL if route=="wheels" else floor_node.EAVE)
	_pull(floor_node,goal-floor_node.marker)
	floor_node.advance(1.16)
	assert(floor_node.route==route and floor_node.step==floor_node.Step.RELAY)
	start=floor_node.marker
	floor_node.press(start)
	floor_node.drag(start+floor_node.arrow*.73)
	floor_node.advance(.35)
	var mid: float = floor_node.progress
	floor_node.drag(start+floor_node.arrow*.11)
	assert(floor_node.progress<mid)
	floor_node.cancel()
	floor_node.advance(.57)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(2.44)
	assert(floor_node.step==floor_node.Step.HOIST)
	_pull(floor_node,floor_node.arrow)
	floor_node.advance(2.0)
	assert(floor_node.completed and floor_node.memory.get("route")==route)
