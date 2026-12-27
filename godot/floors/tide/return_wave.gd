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
var _return_note := 0
var _stop := 0
var _last_contact := Vector3.ZERO
var _last_lens := Transform3D.IDENTITY
const REJOIN := 4.28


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
	var travelled: Array = memory.get("street_routes",[])
	super.rewind()
	current.school = null
	coast_offset = 0.
	signalled = false
	played = false
	_return_note = 0
	if returning:
		_stop = 0
		if not travelled.is_empty() and travelled.back().path==path:
			routes.assign(travelled)
			memory["street_routes"] = travelled
			routes.reverse()
		route = path
		_wire_u = memory.get("wire_from",.08)
		_wire_left = _wire_u>.56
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
	var t := clock-REJOIN*_stop
	if t>=REJOIN and _stop+1<routes.size():
		_stop+=1
		t-=REJOIN
		_last_contact = crest
		_last_lens = lens.transform
		route = routes[_stop].path
		_wire_u = routes[_stop].wire
		_wire_left = _wire_u>.56
		_return_note = 0
		signalled = false
		street.sparrows.rest_line()
	var descent := smoothstep(.27,1.94,t)
	var relay := smoothstep(1.89,3.82,t)
	var pluck := smoothstep(3.8,4.29,t)
	var reach := smoothstep(4.27,5.71,t)
	var hold := smoothstep(5.22,5.67,t)*(1.-smoothstep(5.68,6.04,t))
	var press_at := Vector3(-1.421,.568,1.076)
	var power: float = memory.get("passages",{}).get(1,{}).get("crest",.6)
	if not routes.is_empty():
		power = routes[_stop].power
	var destination := _target_at_shop()
	var landing := _relay_point(2)
	var bend := _ready_point()
	if _stop==0:
		crest = BINDING.bezier_interpolate(bend,bend,landing,descent)
	else:
		crest = _last_contact.lerp(landing,descent)
		crest.y += 1.1*sin(PI*descent)
	if relay>0.:
		var q := (1.-relay)*2.
		var segment := mini(1,int(q))
		crest = _relay_point(segment).lerp(_relay_point(segment+1),q-segment)
		crest.y += (.08+.09*power)*sin(PI*(q-segment))
		if route=="wire":
			crest = _wire_position(q*.5)
	crest = crest.lerp(destination,pluck)
	if not signalled and t>=(4.11 if route=="wheels" else 1.94):
		signalled = true
		sound.point(at(crest))
		sound.cue({"wheels":&"return_bell","awning":&"return_awning","wire":&"return_wire","fruit":&"return_buoys"}[route])
	if _return_note<3 and t>=1.94 and relay>=_return_note*.49:
		sound.point(at(crest))
		if route in ["wire","fruit"]:
			_chime(3-_return_note)
		else:
			sound.ripple(1.33-.13*_return_note)
		_return_note+=1
	crest = crest.lerp(press_at,reach)
	crest.y += (.31+.44*power)*sin(PI*reach)
	crest.z += .19*(1.-reach)
	var front := maxf(0.,(t-1.5)*1.474)
	var charge := smoothstep(.72,1.,descent)*(1.-relay)
	if route=="wire":
		street.sparrows.conduct(clock,.026 if _wire_left else .974,lerpf(.026 if _wire_left else .974,_wire_u,relay),
				smoothstep(.38,1.,relay)*(1.-pluck),smoothstep(.8,1.,descent),pluck,power)
	var wake := smoothstep(.73,1.,descent)*(1.-pluck)
	shop.flotilla(clock,route=="fruit",wake,0.,reach,power,lerpf(1.77,-3.57,relay))
	if route=="fruit" and pluck>.5 and shop.bobbing<0.:
		shop.splash(clock)
	shop.pose(clock,crest,1.-reach,route,charge,1.-descent,0.,front)
	creatures.kitten.interest = smoothstep(5.69,6.54,t)
	creatures.pose(clock,hold,route,charge,1.-descent,0.,front)
	current.pose(clock,crest,1.-reach,false,false,false)
	# The glint that left the fold gathers on the lashing, then swells
	# back into water. The two silver fish leave first and the red one follows.
	current.wave.scale *= (.09+.91*smoothstep(0.,.52,clock))*(1.-smoothstep(5.41,5.96,t))
	for i in current.fish.size():
		current.fish[i].scale *= smoothstep(.1+.08*i,.54+.09*i,clock)
	current.visible = t<5.92
	coast.pose(clock+coast_offset,.19)
	var glint := 1.-smoothstep(.0,.5,t) if _stop==0 else 0.
	var reveal := maxf(glint,smoothstep(5.77,6.48,t))
	pearl.visible = reveal>.01
	pearl.position = current.wave.position+Vector3.BACK*.09 if glint>0. else creatures.kitten.palm_point()
	pearl.scale = Vector3.ONE*maxf(.001,reveal*(1.+.057*sin(t*4.9)))
	gleam.visible = pearl.visible
	gleam.position = pearl.position+Vector3(.012,.006,.024)
	glow.set_shader_parameter("moment",t)
	glow.set_shader_parameter("reveal",reveal)
	sparkle.position = pearl.position+Vector3(0,.022,.04)
	sparkle.light_energy = reveal*(.324+.06*sin(t*3.3))
	var glide := smoothstep(3.55,6.54,t)
	var eye := Vector3(2.28,2.34,6.05).lerp(Vector3(-.51,1.223,3.04),glide)
	var look := Vector3(3.531,2.431,.21).lerp(Vector3(2.34,1.66,.45),descent)
	if route in ["fruit","wire"]:
		var corner := Vector3(-1.46,3.84,6.21) if route=="fruit" else Vector3(-.62,1.89,5.13)
		var center := Vector3(-.66,.68,1.45) if route=="fruit" else Vector3(0.,2.95,.61)
		eye = Vector3(2.28,2.34,6.05).lerp(corner,descent).lerp(Vector3(-.51,1.223,3.04),glide)
		look = Vector3(3.531,2.431,.21).lerp(center,descent)
	look = look.lerp(Vector3(-1.689,.786,.925),glide)
	lens.look_at_from_position(eye,look)
	lens.angle = 43.-11.*glide
	if _stop>0 and descent<1.:
		lens.transform = _last_lens.interpolate_with(lens.transform,descent)
	if t>5.87 and not played:
		played = true
		sound.ripple(1.36)
	if t>7.17 and not completed:
		hint("还有一点光，留给你。")
		finish()


func press(p: Vector2) -> void:
	if not returning:
		super.press(p)
	elif completed:
		street.pet(p)
