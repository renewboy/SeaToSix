extends SubViewport
## One physical tabletop in an orthographic, millimetre-scale workshop.
## The linen, hoop and window light stay live.
const Art := preload("res://ui/stitch_art.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const Kit := preload("res://shared/stage.gd")
const Notions := preload("res://ui/quilt/notions.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RECT := Rect2(76,137,982,609)
const HOOP := Vector2(1316,310)
const PLAIN := Color("f3dfb6")
const RED := Color("c24731")
const SEA := Color("316b6d")
const GOLD := Color("cd924d")
const OAK := Color("aa6432")
const DARK := Color("6d3f25")
const BRASS := Color("e1b057")
const SILVER := Color("b9cad3")
var board := ShaderMaterial.new()
var linen := ShaderMaterial.new()
var cotton := ShaderMaterial.new()
var main := SubViewport.new()
var detail := SubViewport.new()
var sampler := Art.new()
var medal := Art.new()
var lens := Camera3D.new()
var carrier := MeshInstance3D.new()
var hoop := Node3D.new()
var sewing := Node3D.new()
var branch := Node3D.new()
var foliage: ShaderMaterial
var trims: ShaderMaterial
var kit := Kit.new()
var frame := Vector2(1600,900)
var t := 0.
var _pulse := 40.
var _turn := 40.
var _pos := Vector2(-1,-1)
var _weight := 0.
var _still := 0.
var _lift := 0.
var _target := Vector2(-2,-2)
var _glance := Vector2.ZERO


func _at(point: Vector2, z := .0) -> Vector3:
	return Vector3(point.x-800.,450.-point.y,z)*.001


func _plate(view: SubViewport, art: Node2D, pixels: Vector2i) -> void:
	view.size = pixels
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = UPDATE_DISABLED
	add_child(view)
	view.add_child(art)


func _fabric(parent: Node3D, dye: ShaderMaterial, tex: SubViewport, extent: Vector2, round_frame: bool) -> void:
	var panel := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = extent*.001
	plane.subdivide_width = 43 if round_frame else 134
	plane.subdivide_depth = 43 if round_frame else 84
	panel.mesh = plane
	dye.shader = preload("res://ui/stitch_cotton.gdshader")
	dye.set_shader_parameter("extent",extent)
	dye.set_shader_parameter("linen",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	dye.set_shader_parameter("grain",preload("res://materials/cotton_jersey_nor_gl_1k.jpg"))
	dye.set_shader_parameter("framed",round_frame)
	dye.set_shader_parameter("stitches",tex.get_texture())
	panel.material_override = dye
	panel.extra_cull_margin = .14
	if not round_frame:
		panel.position = _at(RECT.get_center())
	parent.add_child(panel)


func _place(parent: Node3D, g: Craft, kind: String, p := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = g.bake()
	part.material_override = kit.style(kind,Color.WHITE)
	part.position = p
	part.scale = Vector3.ONE*.001
	parent.add_child(part)
	return part


func _mount_ring() -> void:
	# Nested bentwood bands, rolled inner lip, clamp tabs and a threaded screw.
	var wood := Craft.new()
	wood.turn(Vector3.ZERO,Z,PackedVector2Array([Vector2(137,2),Vector2(138,8),Vector2(139,11),
		Vector2(144,13),Vector2(145,11),Vector2(146,9),Vector2(146,2)]),Color("daa269"),132)
	wood.turn(Vector3.ZERO,Z,PackedVector2Array([Vector2(146,2),Vector2(147,12),Vector2(149,15),
		Vector2(155,15),Vector2(157,13),Vector2(157,2)]),OAK,160,TAU-.11,.055)
	wood.ring(Vector3(0,0,12),Z,141.,1.23,PLAIN,TAU,0,122)
	wood.ring(Vector3(0,0,15),Z,151.,1.34,GOLD,TAU-.12,.06,122)
	_place(hoop,wood,"wood")
	var fittings := Craft.new()
	for side: float in [-1.,1.]:
		var p := Vector3(side*12.,161.,10)
		fittings.box(p,Vector3(6,30,15),GOLD)
		fittings.box(p+X*side*9.-Y*9.,Vector3(17,9,14),BRASS)
		fittings.disk(p+X*side*9.-Y*9.+Z*7.,Z,2.75,2.2,DARK,24)
		fittings.disk(p+Y*8.-X*3.2,X,6.1,6.4,BRASS,30)
	fittings.rod(Vector3(-22,169,10),Vector3(28,169,10),2.8,SILVER,16,-1.,true)
	for k in 11:
		fittings.ring(Vector3(k*1.56-7.5,169,10),X,2.71,.61,GOLD,TAU,0,13)
	fittings.disk(Vector3(21,169,10),X,7.4,12.,GOLD,24)
	for k in 4:
		fittings.ring(Vector3(22+3*k,169,10),X,7.31,.81,BRASS,TAU,0,20)
	_place(hoop,fittings,"metal")


func _pins(table: Node3D) -> void:
	var metal := Craft.new()
	var pins := Craft.new()
	for side: float in [-1.,1.]:
		for corner: float in [-1.,1.]:
			var p := _at(RECT.get_center()+Vector2(459.*side,275.*corner),3.)*1000.
			var dir := Vector3(side*.12,corner*.11,1.).normalized()
			metal.disk(p+Z*14.4,Z,11.,2.,DARK,36)
			metal.rod(p,p+dir*29.,1.62,SILVER,12)
			metal.disk(p+dir*18.,dir,8.4,4.8,BRASS,24)
			pins.turn(p+dir*24.,dir,PackedVector2Array([Vector2(0,-7),Vector2(5,-6),
				Vector2(9,-1),Vector2(8,5),Vector2(4,8),Vector2(0,9)]),RED if side==corner else SEA,32)
	_place(table,pins,"ceramic")
	_place(table,metal,"metal")


func _needle(table: Node3D) -> void:
	# The far end passes twice through the eye of a curved steel needle.
	var steel := Craft.new()
	var thread := Craft.new()
	var base := _at(Vector2(1081,646),7.)*1000.
	var needle := Vector3(.161,.988,0.).normalized()
	var normal := needle.cross(Z)
	var eye := base+needle*131.
	steel.rod(base,eye-needle*8.,.08,SILVER,16,1.83,true)
	for side: float in [-1.,1.]:
		steel.rod(eye-needle*9.,eye+normal*3.*side,1.23,SILVER,12)
		steel.rod(eye+normal*3.*side,eye+needle*9.,1.23,SILVER,12)
	var start := eye+Y*4.
	for k in range(1,80):
		var u := k/79.
		var next := eye.bezier_interpolate(eye+Vector3(-46.,83.,-16.),
			eye+Vector3(-46.,-54.,23.),eye+Vector3(6.,-47.,-5.),u)
		thread.rod(start,next,1.57,RED,7)
		start = next
	_place(table,steel,"metal")
	_place(table,thread,"cloth")


func _dress_table(table: Node3D) -> void:
	table.add_child(sewing)
	table.add_child(branch)
	trims = Notions.mount(sewing,Notions.SPOOL,Notions.THREAD)
	foliage = Notions.mount(branch,Notions.SPRIG,Notions.BLOOMS)
	board.set_shader_parameter("spool",Notions.THREAD)
	board.set_shader_parameter("bloom",Notions.BLOOMS)


func build() -> void:
	own_world_3d = true
	render_target_update_mode = UPDATE_DISABLED
	var table := Node3D.new()
	add_child(table)
	var sun := DirectionalLight3D.new()
	var env := Kit.daylight(table,sun)
	env.ambient_light_energy = .84
	env.ambient_light_color = Color("efded1")
	sun.shadow_enabled = false
	sun.light_energy = 1.19
	sun.look_at(Vector3(.53,-.71,-.78))
	add_child(lens)
	lens.position = Vector3(0,0,3.)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.current = true
	lens.near = .03
	lens.far = 9.
	carrier.mesh = QuadMesh.new()
	board.shader = preload("res://ui/stitch_table.gdshader")
	board.set_shader_parameter("plank",preload("res://ui/quilt/table.webp"))
	board.set_shader_parameter("window_light",preload("res://ui/quilt/light.webp"))
	board.set_shader_parameter("grain",preload("res://materials/wood_table_001_nor_gl_1k.jpg"))
	board.set_shader_parameter("hoop",HOOP)
	board.set_shader_parameter("centre",RECT.get_center())
	board.set_shader_parameter("sheet",RECT.size)
	carrier.material_override = board
	carrier.position.z = -.047
	table.add_child(carrier)
	var density := 1.42 if Kit.portable() else 1.86
	_plate(main,sampler,Vector2i((RECT.size*density).round()))
	_plate(detail,medal,Vector2i(528,528))
	_fabric(table,linen,main,RECT.size,false)
	table.add_child(hoop)
	hoop.position = _at(HOOP)
	_fabric(hoop,cotton,detail,Vector2(278,278),true)
	_mount_ring()
	_pins(table)
	_needle(table)
	_dress_table(table)


func fit(logical: Vector2) -> void:
	frame = logical
	var scale_view := maxf(1.,get_window().size.y/logical.y)
	var density := minf(1.5,scale_view)
	var max_side := 1900. if Kit.portable() else 2730.
	density = minf(density,max_side/maxf(frame.x,frame.y))
	size = Vector2i((frame*density).round())
	# The needle, pins and wooden ring are geometry in this separate view.
	msaa_3d = MSAA_2X if Kit.portable() or size.x>2048 else MSAA_4X
	lens.size = frame.y*.001
	carrier.scale = Vector3(frame.x*.001,frame.y*.001,1.)
	board.set_shader_parameter("extent",frame)
	var extra := (frame-Vector2(1600,900))*.5
	var size_factor := lerpf(.82,1.,smoothstep(0.,116.,extra.x))
	var inset := 1.-smoothstep(0.,85.,extra.x)
	var spool := Vector2(1534.+extra.x*.74-12.*inset,790.+extra.y*.76+26.*inset)
	var bloom := Vector2(10.-maxf(extra.x*.27,extra.x-118.),327.-extra.y*.18)
	sewing.position = _at(spool,-47.)
	sewing.scale = Vector3.ONE*size_factor
	branch.position = _at(bloom,-47.)
	board.set_shader_parameter("workbox",Notions.bounds(spool,Notions.WORKBOX,size_factor))
	board.set_shader_parameter("sprig",Notions.bounds(bloom,Notions.FLORAL,1.))
	for paint in [foliage,trims]:
		paint.set_shader_parameter("extent",frame)


func stop() -> void:
	for v in [main,detail,self]:
		v.render_target_update_mode = UPDATE_DISABLED
	# Release the multisample buffers before a floor or transition loads.
	size = Vector2i(16,9)
	msaa_3d = MSAA_DISABLED


func display(earned: Dictionary, ids: Array, labels: Array, focus: int, sample_id: int, turn: bool) -> void:
	sampler.sampler(earned,main.size,ids,labels,focus,true)
	medal.single(sample_id,detail.size)
	detail.render_target_update_mode = UPDATE_ONCE
	main.render_target_update_mode = UPDATE_ONCE
	render_target_update_mode = UPDATE_ALWAYS
	if turn:
		_turn = .0
		_target = Vector2(-2,-2)
		_weight = 0.
	_lift = 1.


func tap(p: Vector2) -> void:
	_pos = (p-RECT.position)/RECT.size
	_pulse = 0.


func tick(dt: float, rest: Vector2) -> void:
	t += dt
	_pulse += dt
	_turn += dt
	_lift = move_toward(_lift,0.,dt*2.6)
	hoop.rotation.z = -.234+.015*sin(t*.68)+.097*_lift*sin(_lift*PI)
	var follow := (rest-HOOP).limit_length(151.)/151. if rest.distance_to(HOOP)<184. else Vector2.ZERO
	_glance = _glance.lerp(follow,1.-exp(-dt*7.7))
	hoop.rotation.x = -.042-.076*_lift-.109*_glance.y
	hoop.rotation.y = .056+.028*sin(t*.73)-.104*_glance.x
	for paint in [board,foliage,trims]:
		paint.set_shader_parameter("clock",t)
	if rest!=_target:
		_still = 0.
		_target = rest
	_still += dt
	_weight = lerpf(_weight,smoothstep(.02,.48,_still) if RECT.has_point(rest) else 0.,1.-exp(-dt*12.))
	for dye in [linen,cotton]:
		dye.set_shader_parameter("clock",t)
		dye.set_shader_parameter("elapsed",minf(2.,_pulse))
		dye.set_shader_parameter("tug",exp(-4.2*_pulse))
	linen.set_shader_parameter("turn",clampf(_turn/.53,.0,1.))
	linen.set_shader_parameter("touch",_pos)
	linen.set_shader_parameter("finger",(rest-RECT.position)/RECT.size)
	linen.set_shader_parameter("drift",_weight)
