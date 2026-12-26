extends "res://shared/floor.gd"

const Ware := preload("res://floors/supper/service.gd")
const Kitchen := preload("res://floors/supper/kitchen.gd")

const Coast := preload("res://world/horizon/coast.gd")
const Harbour := preload("res://world/horizon/harbour.gd")
const Forms := preload("res://world/horizon/forms.gd")

enum { TURN, SAIL, LIFT, SUNSET }
const HOME := Vector3(-.18,10.1,-58.0)
const BOWL := Vector3(-.158,0.,.042)
const BASIN := Vector3(.211,0.,-.089)
const SPOON := BOWL + Vector3(-.027,.147,.046)
const DRIFT := Vector3(-.129,.121,-.008)
const HARBOUR := Vector3(.196,.084,-.083)
const PANE := Vector3(.178,.468,-.323)
const PLATE := Vector3(.313,0,.153)
const BREAKFAST := PLATE + Vector3(-.038,.046,-.002)
const U := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT
const PROMPTS := ["捏住勺柄，向右转出一片海", "牵住小船，把金光接到搪瓷盆", "把盆里的落日抬到窗玻璃上"]
const VIEW := [Vector3(.0,.316,.818),Vector3(-.021,.445,.662),Vector3(.125,.337,.733),Vector3(.153,.396,.665)]
const AIM := [Vector3(.0,.176,-.065),Vector3(.005,.115,.018),Vector3(.084,.205,-.094),Vector3(.177,.083,.088)]
const FOCAL := [44.,47.,44.,43.]
var _coast := Coast.new()
var _kitchen := Kitchen.new()
var _table := Node3D.new()
var _silver := ShaderMaterial.new()
var _glaze := ShaderMaterial.new()
var _broth: Array[ShaderMaterial] = []
var _spoon: MeshInstance3D
var _herbs: MeshInstance3D
var _boat: MeshInstance3D
var _sail := ShaderMaterial.new()
var _fish: Array[MeshInstance3D] = []
var _lights: Array[MeshInstance3D] = []
var _ribbons: Array[MeshInstance3D] = []
var _egg: MeshInstance3D
var _gold := ShaderMaterial.new()
var _sticks: Array[MeshInstance3D] = []
var _step := TURN
var _age := 5.0
var _holding := false
var _pull := 0.0
var _from := Vector2.ZERO
var _aim := Vector2.ZERO
var _retry := 0.0
var _sounded := false


func build() -> void:
	environment.ambient_light_color = Color("e2d9fd")
	environment.ambient_light_energy = .64
	contact.set_shader_parameter("mist",.18)
	contact.set_shader_parameter("influence",.93)
	sun.directional_shadow_max_distance = 4.8
	sun.shadow_bias = .009
	sun.shadow_normal_bias = .34
	sun.light_color = Color("ffdc9b")
	sun.light_energy = .89
	sun.look_at(Vector3(-.58,-.78,.68))
	add_child(_coast)
	_coast.setup()
	add_child(_table)
	_table.position = HOME
	_kitchen.build(_table,self)
	_prepare()
	_company()


func _prepare() -> void:
	_glaze.shader = preload("res://floors/supper/glaze.gdshader")
	Ware.part(_table,Ware.china(),_glaze,BOWL)
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://floors/supper/enamel.gdshader")
	Ware.part(_table,Ware.basin(),enamel,BASIN)
	Ware.part(_table,Ware.saucer(),style("ceramic",Color.WHITE,.28),PLATE)
	_silver.shader = preload("res://floors/supper/silver.gdshader")
	_spoon = Ware.part(_table,Ware.ladle(),_silver,SPOON)
	for i in 2:
		var broth := ShaderMaterial.new()
		broth.shader = preload("res://floors/supper/broth.gdshader")
		broth.set_shader_parameter("basin",float(i))
		_broth.append(broth)
		var level := BASIN+U*.084 if i else BOWL+U*.121
		var water := Ware.part(_table,Ware.soup(.149 if i else .174),broth,level)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_herbs = Ware.part(_table,Ware.garnish(),style("ceramic",Color.WHITE,.57),BOWL+U*.121)
	_gold.shader = preload("res://floors/supper/yolk.gdshader")
	_egg = Ware.part(_table,Ware.half_egg(),_gold)
	var other := Ware.part(_table,Ware.half_egg(),_gold.duplicate(),PLATE+Vector3(.038,.046,.006))
	other.rotation.z = -.16
	for i in 2:
		_sticks.append(Ware.part(_table,Ware.chopstick(),style("wood",Color.WHITE,1.9+i)))


func _company() -> void:
	var ship := Forms.new()
	var yard := Harbour.new()
	yard._craft(ship)
	yard.free()
	_sail.shader = preload("res://floors/supper/sail.gdshader")
	_boat = ship.body(_sail)
	_table.add_child(_boat)
	_boat.scale = Vector3.ONE*.023
	_boat.rotation.y = -.29
	for i in 3:
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var fish := Ware.part(_table,Ware.minnow(i==2),material)
		if i==2:
			fish.scale = Vector3.ONE*.8
		_fish.append(fish)
	for i in 4:
		var light := MeshInstance3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2.ONE
		light.mesh = sheet
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://floors/supper/flare.gdshader")
		mat.render_priority = 3
		light.material_override = mat
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_table.add_child(light)
		_lights.append(light)
	for i in 2:
		var crossing := MeshInstance3D.new()
		var ribbon := PlaneMesh.new()
		ribbon.subdivide_depth = 76
		ribbon.subdivide_width = 12
		crossing.mesh = ribbon
		crossing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://floors/supper/crossing.gdshader")
		mat.set_shader_parameter("start",HARBOUR if i else DRIFT)
		mat.set_shader_parameter("end",PANE if i else HARBOUR)
		mat.set_shader_parameter("rise",.068 if i else .09)
		crossing.material_override = mat
		_table.add_child(crossing)
		_ribbons.append(crossing)


func _arc(a: Vector3, b: Vector3, reach: float, height: float) -> Vector3:
	return a.lerp(b,reach)+U*height*sin(PI*reach)


func _reach() -> float:
	return clampf(_pull,0.,1.)


func _amount(step: int) -> float:
	if _step < step: return 0.
	if _step > step: return 1.
	return _reach()


func _grip() -> Vector2:
	return at(_spoon.to_global(Vector3(0,.027,.244)))


func _goal() -> Vector2:
	match _step:
		TURN: return at(HOME+SPOON+Vector3(-.018,.028,.244))
		SAIL: return at(HOME+HARBOUR)
		_: return at(HOME+PANE)


func _start() -> Vector2:
	match _step:
		TURN: return _grip()
		SAIL: return at(HOME+DRIFT+U*.026)
		_: return at(HOME+HARBOUR)


func _camera() -> void:
	var k := maxi(0,_step-1)
	var u := smoothstep(.025,1.22,_age)
	if _step==SUNSET:
		u = smoothstep(1.92,3.95,_age)
	var eye: Vector3 = VIEW[k].lerp(VIEW[_step],u)
	var center: Vector3 = AIM[k].lerp(AIM[_step],u)
	if _step==LIFT:
		eye += Vector3(.014,.0,-.041)*_pull
		center += U*.018*_pull
	lens.position = HOME + eye
	lens.fov = lerpf(FOCAL[k],FOCAL[_step],u)
	lens.look_at(HOME+center)


func _flare(i: int, point: Vector3, radius: float, strength: float, disk := 0.0) -> void:
	var spot := _lights[i]
	spot.visible = strength > .002
	if spot.visible:
		spot.position = point
		var material := spot.material_override as ShaderMaterial
		material.set_shader_parameter("clock",clock)
		material.set_shader_parameter("size",radius)
		material.set_shader_parameter("opacity",strength)
		material.set_shader_parameter("core",disk)


func _flow(i: int, amount: float, light: float) -> void:
	var flow := _ribbons[i]
	flow.visible = light*amount > .002
	if flow.visible:
		var mat := flow.material_override as ShaderMaterial
		mat.set_shader_parameter("clock",clock)
		mat.set_shader_parameter("reach",amount)
		mat.set_shader_parameter("strength",light)


func tick(dt: float) -> void:
	_age += dt
	_retry = maxf(0.,_retry-dt)
	if not _holding:
		_pull = move_toward(_pull,0.,dt*2.7)
	_camera()
	var turn := _amount(TURN)
	var sail := _amount(SAIL)
	var lift := _amount(LIFT)
	var dusk := smoothstep(1.30,2.98,_age) if _step==SUNSET else 0.0
	var unfold := smoothstep(.0,1.06,_age) if _step==SAIL else float(_step > SAIL)
	var tide := (.21*turn+.79*unfold)*(1.-dusk)
	_kitchen.pose(clock,.17+.39*tide)
	_coast.pose(clock,.16+.2*tide)
	_silver.set_shader_parameter("turn",turn)
	_silver.set_shader_parameter("clock",clock)
	_glaze.set_shader_parameter("tide",tide)
	_spoon.rotation = Vector3(-.047-.035*sin(clock*4.)*_retry,lerpf(-.625,-.085,turn),.087*sin(turn*PI))
	_spoon.position = SPOON+U*.008*sin(PI*turn)
	var afloat := _arc(DRIFT,HARBOUR,sail,.09)
	_boat.visible = unfold>.001
	_boat.position = afloat + U*(.0015*sin(clock*2.8)) + Z*.002*cos(clock*1.1)
	_boat.rotation = Vector3(.066*sin(clock*1.9),-.17+.21*sin(clock*.8),.042*cos(3.3*clock)+.17*sin(2.*PI*sail))
	_boat.scale = Vector3.ONE*.023*maxf(.002,unfold)*(1.-.74*dusk)
	_sail.set_shader_parameter("clock",clock)
	_sail.set_shader_parameter("raised",unfold)
	_herbs.rotation.y = .076*sin(.8*clock)
	_herbs.position.y = .121+.0016*sin(clock*2.2)
	var source := _arc(HARBOUR,PANE,lift,.068)
	for i in 2:
		var water := _broth[i]
		var center := BASIN if i else BOWL
		var focus := Vector2(-.065,-.07) if i else Vector2(lerpf(-.47,.165,turn),-.28)
		var wake := (afloat - center)/(.149 if i else .174)
		water.set_shader_parameter("clock",clock)
		water.set_shader_parameter("focus",focus)
		water.set_shader_parameter("bow",Vector2(wake.x,wake.z))
		water.set_shader_parameter("depth",tide*(sail if i else 1.))
		water.set_shader_parameter("tilt",(.38+.56*(sail if i else turn))*(1.-dusk))
		water.set_shader_parameter("launch",unfold)
	_flow(0,sail,(1.-dusk)*(.86-.33*lift))
	_flow(1,lift,1.-dusk)
	for i in 3:
		var q := clampf(sail+(1.-i)*.097*sin(PI*sail),0.,1.)
		var p := _arc(DRIFT,HARBOUR,q,.09)
		var angle := clock*1.51+i*2.13
		p += Vector3(.061*cos(angle),.007+.019*maxf(0.,sin(3.9*clock+i)),.047+.014*sin(angle)) * (1.-.55*sin(PI*q))
		_fish[i].position = p
		_fish[i].rotation = Vector3(.08*sin(angle),.22*sin(angle),.32*cos(3.9*clock+i))
		_fish[i].visible = unfold>.1 and dusk <.66
	_flare(0,SPOON+U*.008,.177,(.46+.15*sin(clock*3.))*(1.-unfold))
	_flare(1,afloat+Vector3(.01,.013,.028),.145,.73*(1.-lift)*(1.-dusk)*turn)
	var caught := 1.-smoothstep(.04,.62,_age) if _step==SUNSET else 1.
	_flare(2,source+U*.005,.148,.57*sail*caught,.59*lift)
	_flare(3,PANE,.151,.47*sail*caught,.08)
	_ending()
	if _step < SUNSET:
		var origin := _start()
		var prompt: String = PROMPTS[_step]
		if _holding and _pull>.78:
			prompt="光接上了，松手"
		elif _retry>.1:
			prompt="别急，再把两片光连起来"
		hint(prompt,origin,_goal()-origin)


func _ending() -> void:
	_egg.visible = _step == SUNSET
	for rod in _sticks: rod.visible = _step == SUNSET
	if _step != SUNSET: return
	var lift := smoothstep(.58,1.22,_age)
	var set_down := smoothstep(1.25,3.98,_age)
	var grab := smoothstep(.37,.67,_age)-smoothstep(3.95,4.15,_age)
	var drop := smoothstep(0.,.48,_age)-smoothstep(4.12,4.86,_age)
	var flash := 1.-smoothstep(1.33,2.46,_age)
	_egg.position = PANE.lerp(BREAKFAST,set_down)+U*(.031*lift*(1.-set_down)+.043*sin(set_down*PI))
	_egg.rotation = Vector3((1.-set_down)*1.29,.11*sin(set_down*PI),.13*set_down)
	_gold.set_shader_parameter("light",flash)
	for i in 2:
		var rod := _sticks[i]
		var side := 2.*i-1.
		rod.position = _egg.position + X*side*(.061-.022*grab)+U*(.57*(1.-drop)-.012)
		rod.scale = Vector3(1.17,2.4,1.17)
		rod.rotation = Vector3(.047-.035*set_down,0.,-.12-.026*side)
	if _age>.61 and not _sounded:
		sound.sing(1.18)
		_sounded = true
	if _age>3.9 and not completed:
		hint("“还有半个给你留着。”")
		if _age>4.84:
			sound.ripple(1.37)
			finish()


func press(p: Vector2) -> void:
	if _holding or _step==SUNSET or (_age<.84 and _step!=TURN): return
	var source := _start()
	var distance := p.distance_to(source)
	if _step==TURN:
		distance = minf(distance, p.distance_to(Geometry2D.get_closest_point_to_segment(p,source,at(HOME+SPOON))))
	if distance > [88.,128.,142.][_step]: return
	_aim = _goal()-source
	_from = p - _aim*_pull
	_holding = true
	_retry = 0.
	sound.take()


func drag(p: Vector2) -> void:
	if not _holding: return
	var old := _pull
	_pull = clampf((p-_from).dot(_aim)/maxf(1.,_aim.length_squared()),0.,1.)
	if old<.78 and _pull>=.78:
		sound.ripple(.95+.1*_step)
	tick(0.0)


func release(p: Vector2) -> void:
	if not _holding: return
	drag(p)
	_holding = false
	if _pull<.78:
		_retry = .91
		sound.flap(.26)
		return
	_step += 1
	_age = 0.
	_pull = 0.
	sound.ripple(.83+.12*_step)
	if _step==SUNSET: hint("")
	tick(0.)


func cancel() -> void:
	_holding = false
	_pull = 0.
	_retry = 0.
	tick(0.)
