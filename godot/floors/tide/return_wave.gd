extends "res://floors/tide/tide.gd"
## Epilogue uses the player's route, the same shop and the kitten's actual paw.
var sparkle := OmniLight3D.new()
var pearl := MeshInstance3D.new()
var returning := false
var coast_offset := 0.
var played := false
var signalled := false
var gleam := MeshInstance3D.new()
var glow := ShaderMaterial.new()


func build() -> void:
	await super.build()
	add_child(sparkle)
	sparkle.light_color = Color("ffdf86")
	sparkle.omni_range = .82
	var point := SphereMesh.new()
	point.radius = .024
	point.height = .048
	pearl.mesh = point
	var pin := StandardMaterial3D.new()
	pin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pin.albedo_color = Color("fffbb2")
	pearl.material_override = pin
	add_child(pearl)
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE*.417
	glow.shader = preload("res://floors/tide/lantern.gdshader")
	gleam.mesh = halo
	gleam.material_override = glow
	gleam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gleam)


func rewind() -> void:
	var path: String = memory.get("route","wheels")
	super.rewind()
	current.school = null
	coast_offset = 0.
	signalled = false
	played = false
	if returning:
		route = path
		memory["route"] = route
		step = Step.PAW


func tick(_dt: float) -> void:
	if not returning:
		pearl.hide()
		gleam.hide()
		sparkle.light_energy = 0.
		super.tick(_dt)
		return
	street.pose(clock,_dt)
	var descent := smoothstep(.4,2.01,clock)
	var relay := smoothstep(2.02,4.13,clock)
	var reach := smoothstep(4.07,5.93,clock)
	var hold := smoothstep(5.22,5.67,clock)*(1.-smoothstep(5.68,6.04,clock))
	var press_at := Vector3(-1.421,.568,1.076)
	var high := route=="awning"
	if not signalled and clock>=(2.15 if high else 4.09):
		signalled = true
		sound.cue(&"return_awning" if high else &"return_bell")
	var destination := EAVE if high else BELL
	var landing: Vector3 = SHADE[2] if high else WHEELS[2]
	crest = BINDING.lerp(landing,descent)
	crest = crest.lerp(destination,relay)
	crest = crest.lerp(press_at,reach)
	crest.y += .31*absf(sin(relay*PI*3.))+.75*sin(PI*reach)
	crest.z += .29*(1.-reach)
	var charge := 1.-relay
	shop.pose(clock,crest,1.-reach,route,charge,1.-descent,0.)
	creatures.kitten.interest = smoothstep(5.69,6.54,clock)
	creatures.pose(clock,hold,route,charge,1.-descent,0.)
	current.pose(clock,crest,1.-reach,false,false,false)
	# The glint that left the fold gathers on the lashing, then swells
	# back into water. The two silver fish leave first and the red one follows.
	current.wave.scale *= (.09+.91*smoothstep(0.,.52,clock))*(1.-smoothstep(5.41,5.96,clock))
	for i in current.fish.size():
		current.fish[i].scale *= smoothstep(.1+.08*i,.54+.09*i,clock)
	current.visible = clock<5.92
	coast.pose(clock+coast_offset,.19)
	var glint := 1.-smoothstep(.0,.5,clock)
	var reveal := maxf(glint,smoothstep(5.77,6.48,clock))
	pearl.visible = reveal>.01
	pearl.position = current.wave.position+Vector3.BACK*.09 if glint>0. else creatures.kitten.palm_point()
	pearl.scale = Vector3.ONE*maxf(.001,reveal*(1.+.057*sin(clock*4.9)))
	gleam.visible = pearl.visible
	gleam.position = pearl.position+Vector3(.012,.006,.024)
	glow.set_shader_parameter("moment",clock)
	glow.set_shader_parameter("reveal",reveal)
	sparkle.position = pearl.position+Vector3(0,.022,.04)
	sparkle.light_energy = reveal*(.324+.06*sin(clock*3.3))
	var glide := smoothstep(3.55,6.54,clock)
	var eye := Vector3(2.28,2.34,6.05).lerp(Vector3(-.51,1.223,3.04),glide)
	var look := Vector3(3.531,2.431,.21).lerp(Vector3(2.34,1.66,.45),descent)
	look = look.lerp(Vector3(-1.689,.786,.925),glide)
	lens.look_at_from_position(eye,look)
	lens.angle = 43.-11.*glide
	if clock>5.87 and not played:
		played = true
		sound.ripple(1.36)
	if clock>7.17 and not completed:
		hint("还有一点光，留给你。")
		finish()


func press(p: Vector2) -> void:
	if not returning:
		super.press(p)
	elif completed:
		street.pet(p)
