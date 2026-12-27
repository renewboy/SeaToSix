extends SceneTree
## Inspect the cover in the Godot renderer. The optional animation samples
## the title entrance at 30 frames per second.
const Sign := preload("res://ui/title/sign.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var dest := args[0]
	DirAccess.make_dir_recursive_absolute(dest)
	var view := Sign.new()
	view.size = Vector2i(2500,660)
	root.add_child(view)
	await process_frame
	var frames := 193 if "--film" in args else 1
	for tick in frames:
		var n := 105 if frames==1 else tick
		var t := n/30.
		view.sample(t,t-.64)
		RenderingServer.force_draw(false)
		var image := view.get_texture().get_image()
		var path := dest.path_join("title.png" if frames==1 else "%04d.png"%tick)
		if image.save_png(path)!=OK:
			push_error("Could not export "+path)
			quit(1)
			return
		if n%30==0 or frames==1:
			print(n," ",image.get_used_rect())
	view.queue_free()
	await process_frame
	quit()
