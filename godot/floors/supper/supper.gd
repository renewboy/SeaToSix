extends "res://shared/floor.gd"

const Ware := preload("res://floors/supper/service.gd")
const Kitchen := preload("res://floors/supper/kitchen.gd")

const Coast := preload("res://world/horizon/coast.gd")
const Harbour := preload("res://world/horizon/harbour.gd")
const Forms := preload("res://world/horizon/forms.gd")

const Inlet := preload("res://floors/supper/inlet.gd")
enum { TURN, SAIL, LIFT, SUNSET, UNFURL, CHANNEL, OPEN, BRIDGE, PASS, RED, LID, ALIGN, DEPART }
const ORDER := [TURN,UNFURL,CHANNEL,OPEN,BRIDGE,PASS,RED,LID,ALIGN,DEPART,SAIL,LIFT,SUNSET]
const SPECTRUM := preload("res://world/horizon/ripples.res")
const HOME := Vector3(-.18,10.1,-58.0)
const BOWL := Vector3(-.158,0.,.042)
const BASIN := Vector3(.211,0.,-.089)
const SPOON := BOWL + Vector3(-.027,.151,.046)
const DRIFT := Vector3(-.129,.121,-.008)
const HARBOUR := Vector3(.196,.084,-.083)
const PANE := Vector3(.178,.468,-.323)
const PLATE := Vector3(.313,0,.153)
const BREAKFAST := PLATE + Vector3(-.039,.046,-.002)
const U := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT
const PROMPTS := [
	"捏住勺柄，向右转出一片海", "牵住小船，把金光接到搪瓷盆", "把盆里的落日抬到窗玻璃上", "",
	"把船帆从青花里轻轻揭下来", "绕过葱花岛，往上或往下都能走", "拔开火山口的塞子，让汤冒个泡",
	"抬起筷子，给船帆留点空", "牵着帆船，从桥下穿过去", "慢点儿，牵红尾巴上船",
	"提起锅盖，让落日照进来", "拖动左边的金光，把两段倒影接起来", "顺着这条金光，驶出汤碗"
]
const VIEW := [Vector3(.0,.316,.818),Vector3(-.021,.445,.662),Vector3(.125,.337,.733),Vector3(.174,.348,.637)]
const AIM := [Vector3(.0,.176,-.065),Vector3(.005,.115,.018),Vector3(.084,.205,-.094),Vector3(.177,.083,.088)]
const FOCAL := [44.,47.,44.,43.]
var _coast := Coast.new()
var _strait: MeshInstance3D
var _kitchen := Kitchen.new()
var _bay := Inlet.new()
var _cast := Node3D.new()
var _route := -1
var _helm := -1.
var _saved := false
var _skip_red := false
var _secret := false
var _spark := 0.
var _off := 0.
var _replaying := false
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
var _served := false


func rewind() -> void:
	_route = -1
	_helm = -1.
	_saved = false
	_skip_red = false
	_secret = false
	_spark = 0.
	_off = 0.
	_replaying = false
	_step = TURN
	_age = 5.
	_holding = false
	_pull = 0.
	_retry = 0.
	_sounded = false
	_served = false
	_from = Vector2.ZERO
	_aim = Vector2.ZERO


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
	_strait = _coast.get_node("Strait")
	add_child(_table)
	_table.position = HOME
	await next_frame()
	_kitchen.build(_table,self)
	await next_frame()
	await _prepare()
	await next_frame()
	add_child(_cast)
	_cast.position = HOME
	_company()
	await next_frame()
	add_child(_bay)
	_bay.position = HOME
	_bay.build(self)


func _prepare() -> void:
	_glaze.shader = preload("res://floors/supper/glaze.gdshader")
	Ware.part(_table,Ware.china(),_glaze,BOWL)
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://floors/supper/enamel.gdshader")
	await next_frame()
	Ware.part(_table,Ware.basin(),enamel,BASIN)
	Ware.part(_table,Ware.saucer(),style("ceramic",Color.WHITE,.28),PLATE)
	_silver.shader = preload("res://floors/supper/silver.gdshader")
	_silver.set_shader_parameter("waves",SPECTRUM)
	await next_frame()
	_spoon = Ware.part(_table,Ware.ladle(),_silver,SPOON)
	for i in 2:
		var broth := ShaderMaterial.new()
		broth.shader = preload("res://floors/supper/broth.gdshader")
		broth.set_shader_parameter("basin",float(i))
		broth.set_shader_parameter("waves",SPECTRUM)
		_broth.append(broth)
		var level := BASIN+U*.084 if i else BOWL+U*.121
		var water := Ware.part(_table,Ware.soup(.149 if i else .174),broth,level)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await next_frame()
	_herbs = Ware.part(_table,Ware.garnish(),style("ceramic",Color.WHITE,.57),BOWL+U*.121)
	_gold.shader = preload("res://floors/supper/yolk.gdshader")
	_gold.set_shader_parameter("texture_salt",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	_egg = Ware.part(_table,Ware.half_egg(),_gold)
	var other := Ware.part(_table,Ware.half_egg(),_gold.duplicate(),PLATE+Vector3(.038,.046,.006))
	other.rotation.z = -.068
	for i in 2:
		_sticks.append(Ware.part(_table,Ware.chopstick(),style("wood",Color.WHITE,1.9+i)))


func _company() -> void:
	var ship := Forms.new()
	var yard := Harbour.new()
	yard._craft(ship)
	yard.free()
	_sail.shader = preload("res://floors/supper/sail.gdshader")
	_boat = ship.body(_sail)
	_cast.add_child(_boat)
	_boat.scale = Vector3.ONE*.023
	_boat.rotation.y = -.29
	for i in 3:
		var fish := MeshInstance3D.new()
		fish.mesh = preload("res://cast/minnow.res")
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://cast/minnow.gdshader")
		skin.set_shader_parameter("ordinal",i)
		fish.material_override = skin
		fish.scale = Vector3.ONE*(.00046 if i==2 else .00054)
		_cast.add_child(fish)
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
		_cast.add_child(light)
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
		mat.set_shader_parameter("rise",.068 if i else .073)
		crossing.material_override = mat
		_table.add_child(crossing)
		_ribbons.append(crossing)


func _arc(a: Vector3, b: Vector3, reach: float, height: float) -> Vector3:
	return a.lerp(b,reach)+U*height*sin(PI*reach)


func _reach() -> float:
	return clampf(_pull,0.,1.)


func _amount(step: int) -> float:
	if step==_step: return _reach()
	return float(ORDER.find(_step)>ORDER.find(step))


func _grip() -> Vector2:
	return at(_spoon.to_global(Vector3(0,.027,.244)))


func _goal() -> Vector2:
	if _step>=UNFURL: return at(HOME+_target(_step,_route))
	match _step:
		TURN: return at(HOME+SPOON+Vector3(-.018,-.014,.241))
		SAIL: return at(HOME+HARBOUR)
		_: return at(HOME+PANE)


func _start() -> Vector2:
	if _step>=UNFURL: return at(HOME+_source(_step))
	match _step:
		TURN: return _grip()
		SAIL: return at(HOME+DRIFT+U*.026)
		_: return at(HOME+HARBOUR)


func _camera(step: int, dive: float) -> void:
	var k := maxi(0,step-1)
	var u := smoothstep(.025,1.22,_age)
	if step==SUNSET:
		u = smoothstep(1.92,3.95,_age)
	var eye: Vector3 = VIEW[k].lerp(VIEW[step],u)
	var center: Vector3 = AIM[k].lerp(AIM[step],u)
	# A shallow push-in follows the hand. At the catch the curved mirror
	# fills the frame, then the mast and the receiving bowl come into view.
	var close := .369*smoothstep(.16,1.,_pull) if step==TURN else 0.
	if _step==UNFURL: close = .369
	if step==SAIL: close = dive
	eye = eye.lerp(Vector3(-.174,.375,.309),close)
	center = center.lerp(Vector3(-.187,.127,.071),close)
	if step in [LIFT,SUNSET]:
		var rise := _pull if step==LIFT else 1.-smoothstep(.0,.93,_age)
		eye += Vector3(.014,.0,-.041)*rise
		center += U*.018*rise
	var target := SPOON+Vector3(.004,-.021,-.012) if step==TURN else DRIFT+Vector3(.032,.017,.081)
	eye = eye.lerp(target+Vector3(.001,.042,.021),dive)
	center = center.lerp(target,dive)
	lens.near = lerpf(.035,.004,dive)
	lens.position = HOME + eye
	lens.fov = lerpf(lerpf(FOCAL[k],FOCAL[step],u),35.,close)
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
	_spark = maxf(0.,_spark-dt)
	var diving := _step==UNFURL and _age<1.48
	var leaving := _step==SAIL and _age<1.14
	var inside := (_step>=UNFURL and not diving) or leaving
	_set_world(inside)
	_coast.pose(clock,.36 if inside else .16)
	if inside:
		_crossing()
	else:
		var dive := smoothstep(0.,1.48,_age) if diving else 0.
		if _step==SAIL: dive = 1.-smoothstep(1.14,2.86,_age)
		_table_pose(TURN if diving else _step,dive)
	if _step==SUNSET: return
	if not _ready_for_touch():
		hint("")
		return
	var origin := _from+_aim*_pull if _holding else _start()
	var prompt: String = PROMPTS[_step]
	if _step==OPEN and _route>0: prompt = "拨动葱花，让它托起桥头"
	if _holding:
		if _caught():
			prompt = "光接上了，松手" if _step in [ALIGN,SAIL,LIFT,TURN] else "松手"
		elif _pull>1.16:
			prompt = "过了点，往回收一收"
		elif _step==CHANNEL:
			prompt = "往汤火山那边" if _route<0 else "往葱花那边"
		elif _skip_red:
			prompt = "让它自己游过来"
	elif _retry>.1:
		prompt = "还差一点，再来一次"
	hint(prompt,origin,_aim*(1.-_pull) if _holding else _goal()-origin)


func _set_world(inside: bool) -> void:
	if _bay.visible==inside: return
	_strait.scale.x = 3.25 if inside else 1.
	_bay.visible = inside
	_table.visible = not inside
	sun.directional_shadow_max_distance = 23. if inside else 4.8
	if inside:
		lens.near = .049
		environment.ambient_light_energy = .74
		sun.light_energy = 1.07


func _ready_for_touch() -> bool:
	if _step==TURN: return true
	if _step==SUNSET: return false
	if _step==UNFURL: return _age>=3.23
	if _step==SAIL: return _age>=2.87
	return _age>=1.24


func _table_pose(step: int, dive: float) -> void:
	_camera(step,dive)
	var turn := _amount(TURN)
	var sail := _amount(SAIL)
	var lift := _amount(LIFT)
	var dusk := smoothstep(1.30,2.98,_age) if _step==SUNSET else 0.0
	var unfold := float(step>=SAIL)
	environment.ambient_light_energy = lerpf(.64,.27,dusk)
	sun.light_energy = lerpf(.89,.18,dusk)
	_sail.set_shader_parameter("ink",0.)
	var tide := (.21*turn+.79*unfold)*(1.-dusk)
	_kitchen.pose(clock,.17+.39*tide,sail*(1.-dusk))
	_kitchen.glass.set_shader_parameter("dusk",dusk)
	_silver.set_shader_parameter("turn",turn)
	_silver.set_shader_parameter("clock",clock)
	_glaze.set_shader_parameter("tide",tide)
	# At rest the underside of the handle touches the bowl lip. The grip
	# pivots along this rim while the far end remains in the broth.
	var yaw := lerpf(-.69,-.085,turn)
	var offset := SPOON-BOWL
	offset.y = 0.
	var along := offset.dot(Z.rotated(U,yaw))
	var span := sqrt(.183*.183 - offset.length_squared() + along*along)-along
	var t := (span-.059)/.222
	var rise := .033*t + .0036*sin(4.1*t)
	var pitch := asin((SPOON.y+rise-.138-.003)/span)
	var pressure := sin(PI*turn)
	_spoon.rotation = Vector3(pitch-.042*pressure-.021*sin(clock*6.)*_retry,yaw,.197*pressure)
	_spoon.position = SPOON+U*(.004*pressure)
	var afloat := _arc(DRIFT,HARBOUR,sail,.073)
	_boat.visible = unfold>.001
	_boat.position = afloat + U*(.0015*sin(clock*2.8)) + Z*.002*cos(clock*1.1)
	_boat.rotation = Vector3(.076*sin(clock*1.9),.179+.12*sin(clock*.81),.039*cos(3.3*clock)+.337*sin(2.*PI*sail))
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
		var is_near := 1.-smoothstep(.014,.068,afloat.y-center.y-(.084 if i else .121))
		water.set_shader_parameter("clock",clock)
		water.set_shader_parameter("focus",focus)
		water.set_shader_parameter("bow",Vector2(wake.x,wake.z))
		water.set_shader_parameter("depth",tide*(sail if i else 1.))
		water.set_shader_parameter("tilt",(.38+.56*(sail if i else turn))*(1.-dusk))
		water.set_shader_parameter("launch",unfold*is_near*(1.-dusk))
	_flow(0,minf(1.,sail+.23*sin(PI*sail)),(1.-dusk)*(.97-.11*lift))
	_flow(1,lift,(1.-dusk)*.84)
	for i in 3:
		var q := clampf(sail+(.042-.129*i)*sin(PI*sail),0.,1.)
		var p := _arc(DRIFT,HARBOUR,q,.073)
		var angle := clock*1.67+i*2.13
		p += Vector3(.084-.042*i+.011*cos(angle),.003+.023*maxf(0.,sin(3.26*clock+i)),
			.039+.012*sin(angle)) * (1.-.4*sin(PI*q))
		_fish[i].scale = Vector3.ONE*(.00046 if i==2 else .00054)
		_fish[i].material_override.set_shader_parameter("clock",clock)
		_fish[i].position = p
		_fish[i].rotation = Vector3(.08*sin(angle),.22*sin(angle),.31*cos(3.26*clock+i))
		_fish[i].visible = unfold>.23 and dusk <.62
	_flare(0,_spoon.transform*Vector3(-.033,.002,-.037),.104,(.49+.13*sin(clock*3.))*(1.-unfold))
	_flare(1,afloat+Vector3(.01,.013,.028),.145,.73*(1.-lift)*(1.-dusk)*turn)
	var caught := 1.-smoothstep(.04,.62,_age) if _step==SUNSET else 1.
	_flare(2,source+U*.005,.148,.57*sail*caught,.59*lift)
	_flare(3,PANE,.151,.47*sail*caught,.08)
	if _step==UNFURL:
		var red := _fish[2]
		var swim := smoothstep(.04,1.28,_age)
		red.visible = swim<1.
		red.scale = Vector3.ONE*.00031*(1.-.64*swim)
		red.position = _arc(BOWL+Vector3(-.112,.136,.025),SPOON+Vector3(.004,-.021,-.012),swim,.032)
		red.rotation = Vector3(0.,.31,.89*cos(swim*PI))
	if dive>.64:
		var focus := SPOON+Vector3(.004,-.016,-.012) if _step==UNFURL else DRIFT+Vector3(.032,.019,.081)
		_flare(0,focus,.122,1.17*smoothstep(.83,1.,dive),.94)
	_ending()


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
	_egg.rotation = Vector3((1.-set_down)*1.29,.11*sin(set_down*PI),.07*set_down)
	_gold.set_shader_parameter("light",flash)
	for i in 2:
		var rod := _sticks[i]
		var side := 2.*i-1.
		rod.position = _egg.transform*Vector3(side*(.066-.028*grab),-.009,0)+U*(.59*(1.-drop)-.002)
		rod.scale = Vector3(1.17,2.4,1.17)
		rod.rotation = Vector3(.048-.035*set_down,0.,-.108+.051*side)
	if _age>.61 and not _sounded:
		sound.cue(&"sticks")
		_sounded = true
	if _age>=3.98 and not _served:
		sound.cue(&"plate")
		sound.cue(&"egg_line")
		_served = true
	if _age>3.9 and not completed:
		hint("“还有半个，给你留着。”")
		if _age>6.68:
			memory["supper"] = {"path": "steam" if _route<0 else "onion", "red": _saved, "secret": _secret}
			finish()


func _fork(route: int) -> Vector3:
	return Vector3(-1.96,0.,route*1.91)


func _far_bank() -> Vector3:
	return Vector3(1.24,0.,_route*1.49)


func _source(step: int) -> Vector3:
	match step:
		UNFURL: return Inlet.PAPER+U*.74
		CHANNEL: return Inlet.START+U*.55
		OPEN: return Inlet.VOLCANO+U*1.16 if _route<0 else Inlet.RING+U*.22
		BRIDGE: return Vector3(0.,1.03,1.41)
		PASS: return _fork(_route)+U*.56
		RED: return _far_bank()+U*.56 if _skip_red else _fish[2].position-X*.27
		LID: return Inlet.LID+U*1.85
		ALIGN: return Vector3(3.12,.07,-2.35)
		_: return _far_bank()+U*.56


func _target(step: int, route: int) -> Vector3:
	match step:
		UNFURL: return Inlet.PAPER+Vector3(.47,1.61,.64)
		CHANNEL: return _fork(route)+U*.24
		OPEN: return Inlet.VOLCANO+Vector3(.46,2.77,.35) if route<0 else Inlet.RING+Vector3(1.73,.44,-.31)
		BRIDGE: return Vector3(0.,3.74,.55)
		PASS: return _far_bank()+U*.49
		RED: return _far_bank()+Vector3(1.64,.79,0.) if _skip_red else _far_bank()+Vector3(-.28,.21,.59)
		LID: return Inlet.LID+U*5.89
		ALIGN: return Vector3(3.12,.07,-.15)
		_: return Inlet.END+U*.15


func _view(step: int) -> Array:
	match step:
		UNFURL: return [Vector3(-5.51,1.49,-2.28),Inlet.PAPER+U*.747,43.]
		CHANNEL: return [Vector3(-3.53,4.89,6.64),Vector3(-3.57,.51,-.42),46.]
		OPEN:
			if _route<0: return [Vector3(-3.63,2.88,2.25),Vector3(-2.19,1.07,-3.),46.]
			return [Vector3(-4.38,3.46,5.77),Vector3(-1.67,.52,.87),43.]
		BRIDGE: return [Vector3(-4.38,3.16,7.16),Vector3(-.64,1.55,.34),44.]
		PASS: return [Vector3(-3.48,2.17,5.77),Vector3(-.29,.75,_route*1.28),44.]
		RED: return [Vector3(-.49,3.29,5.33),Vector3(-.23,.46,_route*1.56),42.]
		LID: return [Vector3(2.39,3.67,9.28),Vector3(3.87,2.39,-1.71),47.]
		ALIGN: return [Vector3(3.41,5.42,4.56),Vector3(3.78,.25,-.46),46.]
		_: return [Vector3(3.,2.49,6.24),Vector3(3.84,.69,-.18),44.]


func _frame_bay(step: int, hull: Vector3) -> void:
	var pose := _view(step)
	var eye: Vector3 = pose[0]
	var focus: Vector3 = pose[1]
	lens.fov = pose[2]
	if step>UNFURL and not _replaying:
		var prior := _view(step-1)
		var u := smoothstep(0.,1.24,_age)
		eye = prior[0].lerp(eye,u)
		focus = prior[1].lerp(focus,u)
		lens.fov = lerpf(prior[2],lens.fov,u)
	if step==UNFURL:
		var emerge := 1.-smoothstep(1.48,3.21,_age)
		var crest := Inlet.PAPER+Vector3(-.12,.26,.94)
		eye = eye.lerp(crest+Vector3(.0,.38,.43),emerge)
		focus = focus.lerp(crest,emerge)
		_flare(3,crest,3.7,1.13*smoothstep(.82,1.,emerge),1.12)
	if _step==SAIL:
		var close := smoothstep(0.,1.14,_age)
		var crest := hull+Vector3(.49,.12,1.21)
		eye = eye.lerp(crest+Vector3(0.,.48,.39),close)
		focus = focus.lerp(crest,close)
		_flare(3,crest,4.2,1.21*smoothstep(.83,1.,close),1.)
	lens.look_at_from_position(HOME+eye,HOME+focus)


func _crossing() -> void:
	var step := DEPART if _step==SAIL else _step
	var peel := _amount(UNFURL)
	var launching := smoothstep(0.,1.24,_age) if step==CHANNEL else float(step>CHANNEL)
	var pick := _amount(CHANNEL)
	var unlock := _amount(OPEN)
	var open := .081*unlock+.919*_amount(BRIDGE)
	var pass_u := _amount(PASS)
	var rescue := _amount(RED)
	var cover := _amount(LID)
	var bearing := _pull if step==ALIGN else float(step>ALIGN)
	var sail := _amount(DEPART)
	if _skip_red and step==RED: rescue = 0.
	if step==LID and not _saved: rescue = smoothstep(.14,1.64,_age)
	var p := Inlet.PAPER+Vector3(.47,.0,.64)*peel
	p = p.lerp(Inlet.START,launching)-X*.74*sin(launching*PI)
	# A straight pull runs aground at the scallion. Sweeping the finger
	# across the fork backs the hull out before changing channels.
	var helm := _helm if step==CHANNEL else float(_route)
	var clearance := lerpf(.43,1.,smoothstep(.32,.94,absf(helm)))
	p.x = lerpf(p.x,_fork(_route).x,pick*clearance)
	p.z = lerpf(p.z,helm*1.91,pick)+helm*.51*sin(pick*PI)
	p = p.lerp(_far_bank(),pass_u)
	p = p.lerp(Inlet.END,sail)
	var ink := 1.-smoothstep(.02,.79,peel)
	var heading := lerpf(.257,.0,peel)-.74*sin(launching*PI)
	heading -= helm*.52*sin(PI*pick)
	heading += .49*sin(PI*sail)
	for i in 4: _lights[i].visible = false
	_frame_bay(step,p)
	_squad(p,heading,ink,pass_u,rescue)
	_bay.pose(clock,p,_fish[2].position,unlock if _route<0 else 0.,unlock if _route>0 else 0.,
		open,cover,bearing,clampf(_spark,0.,1.))
	var pulse := .61+.18*sin(clock*3.)
	_flare(2,_bay.beacon.position+U*1.07,1.37,.53+.22*sin(clock*4.)+_spark*.36,.54)
	if step==CHANNEL:
		for i in 2:
			var sign_id := i*2-1
			_flare(i,_fork(sign_id)+U*.139,1.65,pulse+(.32 if sign_id==_route else .0),.48)
	elif step==ALIGN:
		_flare(0,_source(step).lerp(_target(step,_route),bearing),2.11,pulse,.28)
		_flare(1,Vector3(4.13,.083,-.53),2.17,pulse,.23)
	elif _step!=SAIL:
		var point := _source(step).lerp(_target(step,_route),_reach())
		if step in [PASS,DEPART]: point = p+U*.56
		if step==RED: point = _fish[2].position-X*.25
		_flare(0,point,1.04,.54*pulse,.13)
		if step==DEPART: _flare(1,Inlet.END+U*.12,2.31,.95,.32)


func _squad(p: Vector3, heading: float, ink: float, pass_u: float, rescue: float) -> void:
	var roll := 1.-ink
	_boat.visible = true
	_boat.position = p+U*(.026*sin(clock*2.8))*roll
	_boat.rotation = Vector3(.055*roll*sin(clock*1.9),heading,.044*roll*cos(clock*3.3))
	_boat.scale = Vector3.ONE*.311
	_sail.set_shader_parameter("clock",clock)
	_sail.set_shader_parameter("raised",1.-.31*ink)
	_sail.set_shader_parameter("ink",ink)
	for i in 3:
		var angle := clock*1.67+i*2.13
		var tip := p+Vector3(1.08-.674*i+.14*cos(angle),.093+.213*maxf(0.,sin(2.81*clock+i)),.534+.161*sin(angle))
		if i==2:
			var wait := _fork(_route)+Vector3(.46+.11*cos(angle),.153+.16*absf(sin(clock*3.)),.52+.09*sin(angle))
			tip = tip.lerp(wait,pass_u*(1.-rescue))+U*(.68*sin(rescue*PI))
		if _replaying and (i!=2 or _saved):
			tip.x = 2.*p.x-tip.x
		var fish := _fish[i]
		fish.visible = true
		fish.material_override.set_shader_parameter("clock",clock)
		fish.position = tip
		fish.scale = Vector3.ONE*(.0052 if i==2 else .0061)
		fish.rotation = Vector3(.08*sin(angle),.16*sin(angle)+(PI if _replaying else 0.),.33*cos(2.81*clock+i))


func _caught() -> bool:
	if _step==ALIGN: return absf(_pull-1.)<.143 and _off<135.
	if _step==CHANNEL: return _pull>=.78 and _off<132. and absf(_helm)>.72
	if _step in [SAIL,LIFT]: return _pull>=.78 and _off<156.
	return _pull>=.78


func carrying_water() -> bool:
	return _holding


func press(p: Vector2) -> void:
	if _holding or not _ready_for_touch() or _replaying: return
	if _step==CHANNEL and p.distance_to(at(_bay.beacon.global_position+U*1.07))<81.:
		_secret = true
		_spark = 2.23
		sound.cue(&"horn")
		return
	_skip_red = _step==RED and p.distance_to(at(_boat.global_position+U*.56))<118.
	var source := _start()
	var distance := p.distance_to(source)
	if _step in [TURN,SAIL,UNFURL,CHANNEL,PASS,DEPART] or _skip_red:
		var top := at(_boat.global_position+U*(.109 if _step==SAIL else 1.49))
		var base := at(_boat.global_position)
		if _step==TURN:
			top = at(HOME+SPOON)
			base = source
		distance = minf(distance,p.distance_to(Geometry2D.get_closest_point_to_segment(p,base,top)))
	if _step==BRIDGE:
		distance = minf(distance,p.distance_to(Geometry2D.get_closest_point_to_segment(
			p,at(_bay.bridge.to_global(Z*1.1)),at(_bay.bridge.to_global(Z*8.53)))))
	if distance > (88. if _step==TURN else 129.): return
	_aim = _goal()-source
	_from = p - _aim*_pull
	_holding = true
	_retry = 0.
	_off = 0.
	if _step==TURN:
		sound.cue(&"spoon")
	else:
		sound.take()


func drag(p: Vector2) -> void:
	if not _holding: return
	var old := _caught()
	var delta := p-_from
	if _step==CHANNEL and delta.length()>8.:
		var upper := at(HOME+_target(CHANNEL,-1))-_start()
		var lower := at(HOME+_target(CHANNEL,1))-_start()
		var upper_slope := upper.y/upper.x
		var lower_slope := lower.y/lower.x
		var slope := delta.y/maxf(28.,delta.x)
		_helm = clampf(2.*inverse_lerp(upper_slope,lower_slope,slope)-1.,-1.,1.)
		_route = -1 if _helm<0. else 1
		_aim = upper if _route<0 else lower
	_pull = clampf(delta.dot(_aim)/maxf(1.,_aim.length_squared()),0.,1.95 if _step==ALIGN else 1.)
	_off = absf(delta.cross(_aim.normalized()))
	if not old and _caught():
		sound.ripple(.95+.1*(_step%4))
	tick(0.)


func release(p: Vector2) -> void:
	if not _holding: return
	drag(p)
	_holding = false
	if not _caught():
		_retry = .91
		_skip_red = false
		sound.flap(.26)
		return
	match _step:
		UNFURL: sound.cue(&"horn")
		CHANNEL: sound.cue(&"skiff")
		OPEN: sound.cue(&"steam" if _route<0 else &"wake")
		BRIDGE: sound.cue(&"bridge")
		PASS: sound.cue(&"wake")
		RED:
			_saved = not _skip_red
			if _saved: sound.cue(&"summon")
		LID: sound.cue(&"lid")
		DEPART: sound.cue(&"wake")
		_: sound.ripple(.83+.12*(_step%4))
	_step = ORDER[ORDER.find(_step)+1]
	_age = 0.
	_pull = 0.
	_off = 0.
	_skip_red = false
	hint("")
	tick(0.)


func cancel() -> void:
	_holding = false
	_skip_red = false
	_pull = 0.
	_off = 0.
	_retry = 0.
	tick(0.)


func reprise(u: float) -> Vector2:
	_replaying = true
	_set_world(true)
	hint("")
	var story: Dictionary = memory.get("supper",{})
	_route = 1 if story.get("path","steam")=="onion" else -1
	_saved = story.get("red",false)
	clock = 2.6*u
	_coast.pose(clock,.36)
	var far := _far_bank()
	var fork := _fork(_route)
	var p := Inlet.END.lerp(far,smoothstep(0.,.38,u))
	p = p.lerp(fork,smoothstep(.32,.69,u))
	var out := smoothstep(.62,1.,u)
	p = p.lerp(Inlet.START,out)+Z*(_route*.51*sin(PI*out))
	var eye := Vector3(p.x-.87,3.34,p.z*.46+5.46)
	lens.look_at_from_position(HOME+eye,HOME+p+U*.43)
	lens.fov = 45.
	_squad(p,PI,0.,1.,1. if _saved else smoothstep(.24,.68,u))
	var secret := .83*smoothstep(.61,.91,u) if story.get("secret",false) else 0.
	_bay.pose(clock,p,_fish[2].position,float(_route<0),float(_route>0),1.,1.,1.,secret)
	for i in 4: _lights[i].visible = false
	var wave := p+Vector3(-.77,.19,.08)
	_flare(0,wave,2.18,.81,.36)
	return at(HOME+wave)
