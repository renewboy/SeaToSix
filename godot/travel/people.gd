extends SubViewport
## Exercise the character rigs and the three live portal materials while
## the web loader is still present. No rooms are required for these draws.
const Portrait := preload("res://floors/home/grandmother.gd")
const PORTALS := [preload("res://travel/window.gdshader"),
		preload("res://travel/shell_water.gdshader"),preload("res://travel/door_room.gdshader")]
const Hands := preload("res://floors/home/grip.gd")


func prime() -> void:
	own_world_3d = true
	size = Vector2i(384,216)
	render_target_update_mode = UPDATE_ALWAYS
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,1.2,2.35)
	camera.current = true
	var woman := Portrait.new()
	add_child(woman)
	woman.build()
	woman.pose(0.,.017,Vector3(-.46,1.1,.45),Vector3(.46,1.13,.49),0.,0.,0.,0.,0.)
	var hand := Hands.new()
	add_child(hand)
	hand.build(-1.)
	hand.place(Vector3(-.4,1.12,1.1),Vector3(-.74,.64,2.16),.017,.86,0.,.1)
	for i in PORTALS.size():
		var pane := MeshInstance3D.new()
		var shader := ShaderMaterial.new()
		shader.shader = PORTALS[i]
		pane.mesh = QuadMesh.new()
		pane.scale = Vector3.ONE*.18
		pane.position = Vector3(-.32+.32*i,.97,1.54)
		pane.material_override = shader
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pane)
