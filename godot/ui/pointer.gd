extends Node2D
## The nose touches the pixel under the system pointer. Touch only leaves rings.
const INK := Color("104651")
const SEA := Color("64d7d0")
const PEARL := Color("fff9e7")
const SIDE := 48
const NOSE := Vector2(10,10)
var tip := Vector2.INF
var anchor := Vector2.INF
var mouse := false
var pressed := false
var linger := .0
var clock := .0
var hot := false
var drops: Array[Dictionary] = []
var _hidden := false
var _fish := ColorRect.new()
var _density := 1.


func _ready() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://ui/minnow.gdshader")
	paint.set_shader_parameter("icon",Vector3(NOSE.x,NOSE.y,SIDE))
	_fish.material = paint
	_fish.size = Vector2.ONE*SIDE
	_fish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fish.hide()
	add_child(_fish)
	if OS.has_feature("web"):
		get_viewport().size_changed.connect(_pixel_ratio)
		_pixel_ratio()


func _pixel_ratio() -> void:
	_density = JavaScriptBridge.get_interface("window").devicePixelRatio


func move(p: Vector2, pen: bool) -> void:
	if not anchor.is_finite() or anchor.distance_squared_to(p)>16.*16. or mouse!=pen:
		anchor = p
		linger = 0.
	mouse = pen
	tip = p
	if mouse and not _hidden and DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_hidden = true


func down(p: Vector2, pen: bool) -> void:
	move(p,pen)
	pressed = true
	linger = 0.
	anchor = p
	if drops.size()>=4:
		drops.pop_front()
	drops.append({"p":p,"start":clock})
	queue_redraw()


func up() -> void:
	pressed = false
	linger = 0.
	if not mouse:
		tip = Vector2.INF
		anchor = tip


func leave() -> void:
	tip = Vector2.INF
	anchor = tip
	mouse = false
	pressed = false
	_fish.hide()
	linger = 0.
	if _hidden:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_hidden = false
	queue_redraw()


func _exit_tree() -> void:
	leave()


func _process(dt: float) -> void:
	clock += dt
	if mouse or _fish.visible:
		var px := get_viewport().get_screen_transform().get_scale().x
		pose(clampf(_density/maxf(px,.15),.75,2.))
	if tip.is_finite():
		linger += minf(dt,.08)
	if not drops.is_empty():
		while not drops.is_empty() and clock-drops[0].start>.52:
			drops.pop_front()
		queue_redraw()


func _draw() -> void:
	for drop in drops:
		var u: float = clampf((clock-drop.start)/.52,0.,1.)
		var centre: Vector2 = drop.p
		var fade := (1.-u)*(1.-u)
		var r := 5.+54.*(1.-pow(1.-u,1.7))
		draw_circle(centre,r,Color(INK,.44*fade),false,4.,true)
		draw_arc(centre,r,-.4,.4+TAU*.77,41,Color(PEARL,.93*fade),2.3,true)
		draw_circle(centre,r*.66,Color(SEA,.82*fade),false,1.8,true)
		for i in 7:
			var a := float(i)*TAU/7.+.7
			var p := centre+Vector2.from_angle(a)*(r+sin(PI*u)*(10.+i*1.4))
			p.y += 11.*u*u
			draw_circle(p,1.6+1.3*sin(PI*u),Color(PEARL,.84*fade),true,-1.,true)


func pose(scale_factor: float) -> void:
	_fish.visible = mouse and tip.is_finite()
	if not _fish.visible:
		return
	_fish.scale = Vector2.ONE*scale_factor
	_fish.position = tip-NOSE*scale_factor
	_fish.material.set_shader_parameter("clock",clock)
	_fish.material.set_shader_parameter("hot",hot)
	_fish.material.set_shader_parameter("pressed",pressed)
