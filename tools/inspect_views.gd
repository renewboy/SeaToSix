extends SceneTree
## Capture the live Godot scene with repeatable camera transforms and weather.
## Examples and output path are in README.md. These are also useful for inspecting
## surface alignment from angles that are not part of the player's camera move.

const Game = preload("res://main.gd")
var game: Game
var path := ""
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("A rendering window and a destination directory are required.")
		quit(1)
		return
	path = args[0]
	if DirAccess.make_dir_recursive_absolute(path) != OK:
		push_error("Cannot create the requested image directory.")
		quit(1)
		return
	run.call_deferred()


func capture(label: String, nframes := 3) -> void:
	game.scenery.lens.force_update_transform()
	await process_frame
	for step in nframes:
		RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	var saved := frame.save_png(path.path_join(label + ".png"))
	if saved != OK:
		push_error("Could not save frame " + label)
		failed = true


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var stage := game.scenery
	game._frame(3.75)
	await process_frame
	print("Drawable ",root.size,", street ",stage.view.size,", cloth ",game.laundry.size)
	await capture("title",6)
	game.hud.hide()
	game.projection.hide()
	game.navigation.hide()

	for i in 3:
		var offset: Vector2 = [Vector2.ZERO,Vector2(-14,6),Vector2(14,-7)][i]
		stage.pose(1.1+i*2.13,offset,1.0 if i else 0.0,0.0)
		await capture("alley"+str(i))
	for step in [19,37,50,62,75,77,82,90,100]:
		var advance: float = step*0.01
		stage.pose(8+advance*11,Vector2.ZERO,0,advance)
		await capture("sea"+str(step))

	# The same world, materials and lights as gameplay. Only the lens position,
	# view direction and field of view change for these detail photographs.
	var cam: Camera3D = stage.lens
	var shots := {
		"anchor_w":[Vector3(-3.91,12.51,-51.22),Vector3(-5.30,11.92,-52.31),39],
		"anchor_e":[Vector3(2.37,12.51,-47.64),Vector3(3.89,11.94,-49.02),38],
		"west":[Vector3(-.6,10.8,-.65),Vector3(-4.4,10.76,-5.27),51],
		"pipe":[Vector3(-3.85,11.1,-3.47),Vector3(-5.045,11.08,-4.48),31],
		"socket":[Vector3(-3.82,10.30,-38.78),Vector3(-4.925,10.06,-39.679),36],
		"riser":[Vector3(2.95,10.32,-47.42),Vector3(4.065,10.09,-48.48),38],
		"louvres":[Vector3(-3.73,11.7,-43.88),Vector3(-4.78,11.22,-44.66),40],
		"swept":[Vector3(2.89,11.59,-12.99),Vector3(3.91,11.23,-13.88),43],
		"porch":[Vector3(-2.51,11.54,-40.85),Vector3(-3.96,10.934,-41.89),40],
		"lily":[Vector3(.87,14.38,-41.22),Vector3(2.605,14.15,-42.22),34],
		"citrus":[Vector3(2.06,11.50,-62.42),Vector3(3.46,11.02,-63.47),43],
		"islands":[Vector3(-.48,9.8,-55),Vector3(-.48,8.89,-155),19.1],
		"village":[Vector3(-.48,9.8,-55),Vector3(16.6,3.,-215),6.7],
		"beacon":[Vector3(-.48,9.8,-55),Vector3(-11.,2.36,-176),7.6],
		"kettle":[Vector3(-3.73,11.08,-39.53),Vector3(-4.35,10.89,-40.45),42],
		"air":[Vector3(-4.23,11.404,-8.96),Vector3(-5.47,11.214,-9.474),44],
		"flowers":[Vector3(-2.62,10.72,-0.58),Vector3(-4.33,9.94,-1.86),41],
		"balcony":[Vector3(-0.4,11.12,-36.01),Vector3(3.1,12.72,-42.67),27],
		"planter":[Vector3(0.68,14.31,-39.82),Vector3(2.605,13.87,-42.46),34],
		"grille":[Vector3(0.96,10.68,-43.33),Vector3(3.56,10.61,-46.29),32],
		"trap":[Vector3(-4.09,0.95,-3.88),Vector3(-4.953,0.4,-4.48),46],
		"right":[Vector3(-0.65,11.1,-35.3),Vector3(3.36,11.54,-43.44),51],
		"laundry":[Vector3(-1.28,8.82,-0.33),Vector3(-2.21,8.21,-1.91),39],
		"far_laundry":[Vector3(-2.23,10.19,-24.69),Vector3(-2.46,9.71,-27.35),43],
		"wharf":[Vector3(-1,4.9,-54.1),Vector3(-1.06,0.5,-62.1),42],
		"reef":[Vector3(-1,6.5,-69.3),Vector3(5.34,-0.20,-77.71),53],
	}
	for key in shots:
		cam.position = shots[key][0]
		cam.look_at(shots[key][1])
		cam.fov = shots[key][2]
		await capture(key)
		if key == "laundry":
			for j in 5:
				stage.linen.pose(j * 0.85, 1.0)
				await capture("gust"+str(j))
			stage.linen.pose(19.0, 0.0)
	game.queue_free()
	await create_timer(.35).timeout
	quit(1 if failed else 0)
