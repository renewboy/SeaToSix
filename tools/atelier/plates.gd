extends SceneTree
## Run using Godot's Compatibility renderer with --resolution 1920x1080
## --audio-driver Dummy --path godot --script "$PWD/tools/atelier/plates.gd"
## -- "$PWD/site/atelier/assets". Only the live instances receive overrides.
const Alley := preload("res://main.gd")
const Echo := preload("res://floors/echo/echo.gd")
const Home := preload("res://floors/home/home.gd")
const Needlework := preload("res://ui/stitch_art.gd")
var dest: String
var alley: Alley
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		quit(1)
		return
	dest = args[0]
	run.call_deferred()


func save(label: String, view: Viewport = root) -> void:
	await process_frame
	for i in 3:
		RenderingServer.force_draw(false)
	var image := view.get_texture().get_image()
	if image.save_webp(dest.path_join(label + ".webp"),true,.83) != OK:
		push_error("Could not save " + label)
		failed = true
	print(label, " ", image.get_size())


func tick(seconds: float) -> void:
	for i in ceili(seconds * 60):
		alley._frame(1. / 60.)


func pull(from: Vector2, to: Vector2) -> void:
	alley.press(from)
	for i in range(1,5):
		alley.drag(from.lerp(to,i*.25))
		tick(.14)
	alley.release(to)
	tick(.45)


func whale() -> void:
	alley.enter_room(false)
	tick(3.)
	pull(Vector2(190,748),Vector2(233,617))
	tick(1.3)
	pull(Vector2(320,511),Vector2(323,410))
	tick(3.)
	pull(Vector2(820,521),Vector2(640,525))
	tick(7.2)
	pull(Alley.HOME,Alley.CROSSING)
	for i in 240:
		tick(1./60.)
		if alley.travel >= Alley.EYE_AT:
			break
	assert(alley.travel >= Alley.EYE_AT)
	print("Whale travel ",alley.travel)
	alley.hud.hide()
	await save("whale")
	alley.penumbra.hide()
	for sheet in alley.sheets:
		sheet._dye.set_shader_parameter("presence",0.)
	await save("cotton")
	# Plot every fifth column and every fourth row on the live draped sheet.
	var grid := Shader.new()
	var shader: Shader = alley.sheets[0]._dye.shader
	grid.code = shader.code.get_slice("void fragment()",0) + """
	void fragment() {
		vec2 cells = UV * (kerchief ? vec2(30.,26.) : vec2(40.,45.));
		vec2 dist = abs(fract(cells + .5)-.5) / max(fwidth(cells),vec2(.0001));
		float ink = 1.-smoothstep(.18,1.05,min(dist.x,dist.y));
		float light = clamp(dot(normalize(surface_normal), vec3(.52,.48,.71)),0.,1.);
		vec3 field = mix(vec3(.032,.153,.219),vec3(.12,.42,.46),light);
		vec3 thread_color = kerchief ? vec3(1.,.77,.53) : vec3(.66,.9,.84);
		ALBEDO = mix(field,thread_color,ink*.87);
	}
	"""
	for sheet in alley.sheets:
		var mat: ShaderMaterial = sheet._dye.duplicate()
		mat.shader = grid
		sheet._cloth.material_override = mat
	await save("mesh")


func street() -> void:
	var place := alley.scenery
	alley.projection.hide()
	place.pose(8.,Vector2.ZERO,0.,.19)
	await save("lane")
	place.pose(15.,Vector2.ZERO,0.,.72)
	await save("quay")
	var cam := place.lens
	cam.position = Vector3(-3.85,11.1,-3.47)
	cam.look_at(Vector3(-5.045,11.08,-4.48))
	cam.angle = 31.
	await save("pipe")
	cam.position = Vector3(2.95,10.32,-47.42)
	cam.look_at(Vector3(4.065,10.09,-48.48))
	cam.angle = 38.
	await save("riser")
	cam.position = Vector3(-2.62,10.72,-.58)
	cam.look_at(Vector3(-4.33,9.94,-1.86))
	cam.angle = 41.
	await save("flowers")
	place.linen.hide()
	place.details.hide()
	await save("ledge")
	cam.angle = 52.
	place.pose(8.,Vector2.ZERO,0.,.19)
	place.coast.hide()
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color("fff6df")
	clay.roughness = .9
	clay.cull_mode = BaseMaterial3D.CULL_DISABLED
	place.drainage.material_override = clay
	for item in place.view.get_children():
		if item is GeometryInstance3D:
			item.material_override = clay
		elif item is Node3D and item not in [place.houses,place.drainage,place.lens,place.sun]:
			item.hide()
		elif item is WorldEnvironment:
			item.environment.background_color = Color("d8e2e2")
	for group in [place.houses,place.drainage]:
		for item in group.find_children("*","GeometryInstance3D",true,false):
			item.material_override = clay
	await save("clay")


func stairs() -> void:
	var floor_scene := Echo.new()
	root.add_child(floor_scene)
	floor_scene.set_process(false)
	floor_scene.enter_room({})
	floor_scene.advance(1.5)
	var point := floor_scene.point(Echo.NEAR)
	floor_scene.press(point)
	point.y -= 183
	floor_scene.drag(point)
	floor_scene.release(point)
	floor_scene.advance(2.1)
	for n in [Echo.PIPE,Echo.UPSTAIRS]:
		print("Contact ",n," ",floor_scene.point(n),", reply ",floor_scene.point(n,.83))
	await save("landing")
	floor_scene.queue_free()
	await process_frame


func character() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1024,1024)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	var light := DirectionalLight3D.new()
	var env := preload("res://shared/stage.gd").daylight(view,light)
	env.ambient_light_color = Color("e5edf8")
	env.ambient_light_energy = .75
	light.look_at(Vector3(.4,-.48,-.72))
	light.light_energy = .26
	var lens := Camera3D.new()
	view.add_child(lens)
	lens.set_orthogonal(1.065,.1,5.)
	lens.position = Vector3(0,.5,2.)
	var figure := preload("res://floors/home/models/Grandmother.scn").instantiate() as Node3D
	view.add_child(figure)
	figure.rotation.y = -.44
	await save("model",view)
	view.queue_free()
	await process_frame
	var home := Home.new()
	root.add_child(home)
	home.set_process(false)
	home.enter_room({"watermelon":true})
	home.invite()
	home.advance(8.99)
	var woman := home.grandma
	var hand := woman.to_global(woman.grips[0])
	var wrist := woman.figure.to_global(woman.rig.get_bone_global_pose(5).origin)
	print("Pieces ",woman.figure.find_children("*","MeshInstance3D",true,false).size())
	home.lens.look_at(hand.lerp(wrist,.245))
	home.lens.angle = 9.
	await save("grip")
	# Scrub a short pull in either direction. Keep the camera fixed above her hand.
	var focus := hand.lerp(wrist,.13) + Vector3(.023,.027,0)
	var held := home.hem_point(0)
	home.press(held)
	var size := Vector2i(1120,630)
	var sprite := Image.create_empty(size.x*4,size.y*3,false,Image.FORMAT_RGB8)
	for frame in 12:
		home.drag(held-Vector2(0,190.)*float(frame)/11.)
		home.advance(.09)
		home.lens.look_at_from_position(hand + Vector3(-.18,.29,.34),focus)
		home.lens.angle = 21.
		home.lens.force_update_transform()
		await process_frame
		RenderingServer.force_draw(false)
		var image := root.get_texture().get_image()
		image.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGB8)
		sprite.blit_rect(image,Rect2i(Vector2i.ZERO,size),size*Vector2i(frame%4,frame/4))
	if sprite.save_webp(dest.path_join("lift.webp"),true,.8) != OK:
		push_error("Could not save the hand movement")
		failed = true
	home.queue_free()
	await process_frame


func motifs() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(208,208)
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var embroidery := Needlework.new()
	view.add_child(embroidery)
	for id in [4,13,20,25,35]:
		embroidery.single(id,view.size)
		await save("sewn"+str(id),view)
	view.queue_free()


func run() -> void:
	DirAccess.make_dir_recursive_absolute(dest)
	root.msaa_3d = Viewport.MSAA_4X
	alley = load("res://main.tscn").instantiate()
	root.add_child(alley)
	alley.set_process(false)
	await whale()
	await street()
	alley.queue_free()
	await process_frame
	await stairs()
	await character()
	await motifs()
	await create_timer(.4).timeout
	quit(1 if failed else 0)
