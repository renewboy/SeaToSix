extends "./take.gd"
var sea
var cam: Camera3D
var school
var drape
var windbell
var chamber

func furnish() -> void:
	var anchor := Vector3(-5.2,15.03,-2.5)
	var wall := MeshInstance3D.new()
	wall.mesh = BoxMesh.new()
	wall.mesh.size = Vector3(.01,1.981,1.84)
	wall.position = anchor+Vector3(-.796,1.69,0.)
	var wallpaint := StandardMaterial3D.new()
	wallpaint.albedo_color = Color("87544d")
	wallpaint.emission_enabled = true
	wallpaint.emission = Color("6a382a")
	wall.material_override = wallpaint
	sea.view.add_child(wall)
	chamber = preload("res://world/architecture/rooms.gd").new()
	sea.view.add_child(chamber)
	var fittings: Array[Dictionary] = [{"wall":anchor,"bay":14,"floor":3,"side":-1}]
	chamber.build(fittings)
	windbell = preload("res://world/architecture/chime.gd").new()
	sea.view.add_child(windbell)
	windbell.position = anchor+Vector3(.047,2.213,.078)
	windbell.build(true)
	windbell.scale = Vector3.ONE*1.12
	drape = MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.subdivide_width = 64
	mesh.subdivide_depth = 48
	drape.mesh = mesh
	drape.position = anchor+Vector3(-.178,2.21,-.005)
	drape.scale = Vector3(.813,1.10,.93)
	drape.extra_cull_margin = 1.5
	var dye := ShaderMaterial.new()
	dye.shader = preload("res://world/architecture/voile.gdshader")
	drape.material_override = dye
	sea.view.add_child(drape)
	var geo := preload("res://world/details/surface.gd").new()
	var plant := preload("res://world/details/bougainvillea.gd").new(geo)
	plant.pot(anchor+Vector3(.146,.78,.125),Vector3.RIGHT,.098,plant.Species.DAISY,plant.Form.JADE,true)
	plant.pot(anchor+Vector3(.154,.78,-.189),Vector3.RIGHT,.086,plant.Species.ROSETTE,plant.Form.BASIN,true)
	var flower := MeshInstance3D.new()
	flower.mesh = geo.bake()
	flower.material_override = sea.details._surface
	sea.view.add_child(flower)


func insert(tag: String,n: int) -> void:
	reel(tag)
	for j in n:
		f = j+1
		var u := float(j)/(n-1)
		var t := j/30.
		match tag:
			"eye":
				a._frame(DT)
				var u1 := smoothstep(.115,1.052,u)
				var tracking := Vector2(304.+4.*sin(2.*u),421.+21.*sin(a.clock))
				var look := tracking.lerp(Vector2(640,437),u1*u1)
				var focal := 8.9*pow(1.12/8.9,u1)
				var lens: Camera3D = a.laundry.get_camera_3d()
				lens.position = Vector3(look.x/100.,-look.y/100.,20.)
				lens.size = 9./focal
				sea.stage.scale = Vector2(1600,900)/Vector2(sea.view.size)*focal
				sea.stage.position = Vector2(800,450)-look*focal
			"sail":
				sea.pose(11.12+t,Vector2.ZERO,.11)
				var vessel: Vector3 = sea.coast._harbour._cutter.position
				var eye := Vector3(-5.+u*5.,1.17+1.83*u,-86.2-6.5*u)
				var target := Vector3(vessel.x+3.4-4.3*u,.62+sin(t*1.85)*.17,vessel.z)
				cam.look_at_from_position(eye,target)
				cam.fov = 29.-2.*u
			"window":
				sea.pose(6.8+t,Vector2.ZERO,.3)
				chamber.shade.set_shader_parameter("breeze",Vector2(6.8+t,.3))
				windbell.ring(t-.51,.34)
				drape.rotation.y = -.13+.133*sin(2.71*t)
				var eye := Vector3(.41,7.55,1.42).bezier_interpolate(Vector3(.29,12.81,1.21),Vector3(-.52,16.11,-.06),Vector3(-1.93,16.499,-.76),u)
				var aim := Vector3(-5.17,14.18+2.26*smoothstep(0.,1.,u),-3.4+.99*u)
				cam.look_at_from_position(eye,aim)
				cam.fov = 46.-12.*u
			"sky":
				sea.pose(11.+t*.84,Vector2.ZERO,.4)
				var eye := Vector3(-.18,9.45,1.47).lerp(Vector3(.15,13.52,-1.61),u)
				var aim := Vector3(-4.88,15.48+u*1.44,-5.31+1.41*u)
				cam.look_at_from_position(eye,aim)
				cam.fov = 66.-11.*u
			"title":
				var swing := 1.-pow(1.-u,5.)
				var tide := 1.-pow(1.-u,3.)
				sea.pose(13.39+t*.73,Vector2.ZERO,.03)
				cam.position = Vector3(1.63-1.1*tide+u,4.66+.79*tide,-73.61-2.97*tide-2.54*u)
				cam.rotation_degrees = Vector3(-44.+30.8*swing+.39*u,-3.+2.22*tide,0)
				cam.fov = 43.-3.7*tide-.82*u
			"fish":
				school.pose(t,[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
				await process_frame
				RenderingServer.force_draw(false)
				school._pool.get_texture().get_image().save_png(folder.path_join("fish_%04d.png"%f))
				continue
		await capture()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	preload("res://ui/wordmark.svg").get_image().save_png(folder.path_join("logo.png"))
	book = Journey.new()
	root.add_child(book)
	book.set_process(false)
	book.set_process_input(false)
	a = book.chapter
	a.set_process(false)
	a.sound.set_muted(true)
	clean()
	await process_frame
	book._mount(2)
	a.set_process(false)
	sea = a.scenery
	cam = sea.lens
	clean()
	a.vest_sent = true
	a._next(a.Phase.SEAM)
	a.elapsed = 1.9
	a.clock = 4.71
	a.blink_time = 5.62
	a.ocean._density = 3.0
	a.ocean._stage.size = a.ocean.STAGE*3
	a.ocean._whale.offset = Vector2(-1050, -350)*a.ocean.SCALE*3.
	a.laundry.msaa_3d = Viewport.MSAA_4X
	await insert("eye",113)
	a.projection.hide()
	a.penumbra.hide()
	a.laundry.render_target_update_mode = SubViewport.UPDATE_DISABLED
	a.ink.render_target_update_mode = SubViewport.UPDATE_DISABLED
	a.ocean._stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sea.stage.position = Vector2.ZERO
	sea.stage.scale = Vector2(1600,900)/Vector2(sea.view.size)
	await insert("sail",112)
	furnish()
	await insert("window",119)
	await insert("sky",112)
	await insert("title",228)
	while not tasks.is_empty():
		WorkerThreadPool.wait_for_task_completion(tasks.pop_front())
	if take in ["fish","all"]:
		sea.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		school = preload("res://cast/shoal.gd").new()
		root.add_child(school)
		school.hide()
		school._pool.size = Vector2i(464,720)
		school._pool.msaa_3d = Viewport.MSAA_4X
		await insert("fish",245)
		school.queue_free()
	book.queue_free()
	await process_frame
	OS.delay_msec(440)
	await process_frame
	print("DONE")
	quit()
