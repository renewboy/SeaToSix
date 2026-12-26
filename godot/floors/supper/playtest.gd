extends RefCounted

func run(floor_node: Node) -> void:
	var scene = floor_node
	scene.advance(1.3)
	for stage in 3:
		var p: Vector2 = scene.marker
		var end: Vector2 = p+scene.arrow
		assert(scene.arrow.length()>80.)
		scene.press(p)
		scene.drag(p.lerp(end,.5))
		assert(scene._pull>.43)
		scene.drag(p.lerp(end,.27))
		scene.release(p.lerp(end,.27))
		scene.advance(.91)
		assert(scene._step==stage and scene._pull==0.)
		scene.press(scene.marker)
		scene.drag(scene.marker+scene.arrow)
		scene.cancel()
		assert(scene._step==stage and not scene._holding)
		p = scene.marker
		end = p+scene.arrow
		scene.press(p)
		scene.drag(end)
		scene.release(end)
		scene.advance(1.49)
	scene.advance(4.8)
	assert(scene.completed)
