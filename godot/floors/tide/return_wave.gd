extends "res://floors/tide/tide.gd"
## Epilogue uses the player's route, the same shop and the kitten's actual paw.
var sparkle := OmniLight3D.new()
var pearl := MeshInstance3D.new()
var played := false


func build() -> void:
	route = memory.get("route","wheels")
	super.build()
	memory["route"] = route
	step = Step.PAW
	add_child(sparkle)
	sparkle.light_color = Color("ffdf86")
	sparkle.omni_range = .82
	var point := SphereMesh.new()
	point.radius = .031
	point.height = .062
	pearl.mesh = point
	var pin := StandardMaterial3D.new()
	pin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pin.albedo_color = Color("fffbb2")
	pearl.material_override = pin
	add_child(pearl)


func tick(_dt: float) -> void:
	var descent := smoothstep(.4,2.01,clock)
	var relay := smoothstep(2.02,4.13,clock)
	var reach := smoothstep(4.07,5.93,clock)
	var hold := smoothstep(5.26,5.84,clock)*(1.-smoothstep(6.03,6.51,clock))
	var press_at := Vector3(-1.425,.619,1.04)
	var high := route=="awning"
	var destination := EAVE if high else BELL
	var landing: Vector3 = SHADE[2] if high else WHEELS[2]
	crest = BINDING.lerp(landing,descent)
	crest = crest.lerp(destination,relay)
	crest = crest.lerp(press_at,reach)
	crest.y += .31*absf(sin(relay*PI*3.))+.75*sin(PI*reach)
	crest.z += .29*(1.-reach)
	var charge := 1.-relay
	shop.pose(clock,crest,1.-reach,route,charge,1.-descent,0.)
	creatures.pose(clock,hold,route,charge,1.-descent,0.)
	current.pose(clock,crest,1.-reach,false,false,false)
	current.wave.scale *= 1.-smoothstep(5.21,5.92,clock)
	current.visible = clock<5.92
	coast.pose(clock,.19)
	var reveal := smoothstep(5.77,6.48,clock)
	pearl.visible = reveal>.01
	pearl.position = creatures.arm.global_transform*Vector3(.382,.053,.119)
	sparkle.position = pearl.position+Vector3(0,.022,.04)
	sparkle.light_energy = reveal*(.121+.046*sin(clock*3.3))
	var glide := smoothstep(3.55,6.54,clock)
	var eye := Vector3(2.28,2.34,6.05).lerp(Vector3(-.43,1.38,3.37),glide)
	var look := Vector3(3.531,2.431,.21).lerp(Vector3(2.34,1.66,.45),descent)
	look = look.lerp(Vector3(-1.488,.81,.89),glide)
	lens.look_at_from_position(eye,look)
	lens.fov = 43.-10.*glide
	if clock>5.87 and not played:
		played = true
		sound.ripple(1.36)
	if clock>7.17 and not completed:
		hint("还有一点光，留给你。")
		finish()


func press(_p: Vector2) -> void:
	pass
