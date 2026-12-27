extends SceneTree
## Render native cursor pixels from the same shader and nose as the game.
const Pointer := preload("res://ui/pointer.gd")


func _initialize() -> void:
	var view := SubViewport.new()
	view.disable_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var fish := Pointer.new()
	fish.process_mode = Node.PROCESS_MODE_DISABLED
	view.add_child(fish)
	fish.mouse = true
	fish.tip = Pointer.NOSE
	_export.call_deferred(view,fish)


func _export(view: SubViewport, fish: Pointer) -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://../site/pointer")
	DirAccess.make_dir_recursive_absolute(path)
	for dpi in [1,2]:
		view.size = Vector2i.ONE*Pointer.SIDE*dpi
		fish.scale = Vector2.ONE*dpi
		for state in ["swim","near","hold"]:
			fish.hot = state!="swim"
			fish.pressed = state=="hold"
			fish.pose(1.)
			await process_frame
			await RenderingServer.frame_post_draw
			var picture := view.get_texture().get_image()
			# GPU blending stores premultiplied colours. Native PNG cursors
			# need straight alpha, particularly around the light hit marker.
			for y in picture.get_height():
				for x in picture.get_width():
					var c := picture.get_pixel(x,y)
					if c.a>0. and c.a<1.:
						picture.set_pixel(x,y,Color(c/c.a,c.a))
			var name: String = path.path_join(state+("@2x" if dpi==2 else "")+".png")
			if picture.save_png(name)!=OK:
				push_error("Could not write "+name)
				quit(1)
				return
			print(name," ",picture.get_used_rect())
	quit()
