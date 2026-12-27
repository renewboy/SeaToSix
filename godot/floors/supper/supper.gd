extends "res://shared/floor.gd"

const Ware := preload("res://floors/supper/service.gd")
const Kitchen := preload("res://floors/supper/kitchen.gd")

const Coast := preload("res://world/horizon/coast.gd")
const Harbour := preload("res://world/horizon/harbour.gd")
const Forms := preload("res://world/horizon/forms.gd")

const Inlet := preload("res://floors/supper/inlet.gd")
enum { TURN, SAIL, LIFT, SUNSET, UNFURL, CHANNEL, OPEN, BRIDGE, PASS, RED, LID, ALIGN, DEPART, HORIZON }
const ORDER := [TURN,SAIL,LIFT,UNFURL,CHANNEL,OPEN,BRIDGE,PASS,RED,LID,ALIGN,DEPART,HORIZON,SUNSET]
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
	"勺柄动一动，光也跟着动", "轻抬碗碟，滑动玻璃杯，让三束光在盆里相逢", "把聚起的光送到窗上", "",
	"帆船能离开青花吗？", "葱花岛的两边，都有水路", "火山口好像被什么堵住了",
	"桅杆太高，桥下容不下它", "水路通了，让帆船过去吧", "船能走了。红尾巴呢？",
	"锅盖下，天还没有亮", "两把勺子，两段风吹断的金光", "顺着光，往海里去", "牵着船，去追最后一点夕阳"
]
const Sundown := preload("res://floors/supper/sundown.gd")
const VIEW := [Vector3(.0,.316,.818),Vector3(.038,.604,.81),Vector3(.125,.337,.733),Vector3(.174,.348,.637)]
const AIM := [Vector3(.0,.176,-.065),Vector3(.016,.094,-.006),Vector3(.084,.205,-.094),Vector3(.177,.083,.088)]
const FOCAL := [44.,44.,44.,43.]
var _optics := preload("res://floors/supper/optics.gd").new()
var _sunset := Sundown.new()
var _other: MeshInstance3D
var _touched_at := 0.
var _met_red := false
var _late := false
var _replay_time := -1.
var _coast := Coast.new()
var _strait: MeshInstance3D
var _kitchen := Kitchen.new()
var _bay := Inlet.new()
var _reflection := SubViewport.new()
var _mirror_lens := preload("res://shared/lens.gd").new()
var _painted := MeshInstance3D.new()
var _cast := Node3D.new()
const LOW := Vector2(-2.12,-1.16)
const HIGH := Vector2(.39,1.06)
const SEPARATE := Vector2(LOW.x,HIGH.y)
var _joins := SEPARATE
var _moving := 0
var _before := 0.
var _water_force := Vector2.ZERO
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
var _flight_at := 0.
var _crossed := false
var _landed := false
var _stayed := false
var _patient := false
var _object := &""
var _pointer := Vector2.ZERO
var _tapping := false
var _visited := 0
var _boats_before := 0
var _dwell := &""
var _greeted := false
var _linger_hit := &""
var _near_port := -1
const Table := preload("res://floors/supper/table.gd")
var _free: Table
var _breeze := -8.
var _shimmer := -8.
var _chirp := -8.
var _echo := -8.


## The seascape and the spoon reflection each have a separate shader set.
## Render these views before the kitchen is handed to the player.
func preview_count() -> int:
	return 7


func prepare_view(frame: int) -> void:
	match frame:
		0:
			_step = SAIL
			_age = 2.
		1:
			_step = UNFURL
			_age = 1.06
		2:
			_step = CHANNEL
			_age = 1.5
		3:
			_step = ALIGN
			_age = 2.
		4:
			_step = HORIZON
			_age = 3.
		5:
			_step = SUNSET
			_age = .55
		_:
			rewind()
	tick(0.)


func rewind() -> void:
	if _free: _free.restore(self)
	_free = null
	_breeze = -8.
	_shimmer = -8.
	_chirp = -8.
	_sunset.signal_at = -8.
	_sunset.banking = -8.
	_echo = -8.
	_crossed = false
	_landed = false
	_stayed = false
	_patient = false
	_object = &""
	_visited = 0
	_dwell = &""
	_greeted = false
	_near_port = -1
	_flight_at = 0.
	_optics.reset()
	_bay.pools.reset()
	contact.set_shader_parameter("influence",.93)
	_met_red = false
	_late = not memory.get("passages",{}).get(2,{}).get("rescued",true)
	_replay_time = -1.
	wave_result = 0
	wave_edge = Vector2.ZERO
	immediate_hint = false
	_joins = SEPARATE
	_moving = 0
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


func start_reward() -> void:
	rewind()
	completed = false
	_free = Table.new()
	_free.begin(self)
	_step = SAIL
	_age = 3.
	immediate_hint = true
	tick(0.)


func _detail_at(p: Vector2) -> StringName:
	var target := &""
	if p.is_finite() and _ready_for_touch() and not _replaying:
		if _step in [TURN,SAIL,LIFT]:
			if p.distance_to(optic_point(2))<71.: target = &"glass"
			elif p.distance_to(_grip())<82.: target = &"spoon"
			elif p.distance_to(at(HOME+Vector3(-.431,.151,-.191)))<74.: target = &"kettle"
		elif _step==HORIZON:
			if p.distance_to(at(_sunset.beacon()))<70.: target = &"pier"
			elif p.distance_to(at(_egg.global_position))<156.: target = &"wings"
		elif _bay.visible:
			if p.distance_to(at(_bay.beacon.global_position+U*1.07))<72.:
				target = &"beacon"
			elif p.distance_to(at(_bay.onion.global_position+U*.19))<84.:
				target = &"onion"
			elif _step in [CHANNEL,OPEN,BRIDGE,PASS,RED,LID,DEPART]:
				var port := _bay.pools.locate(self,p)
				if port>=0:
					target = &"port"
					if port!=_near_port: _greeted = false
					_near_port = port
	return target


func observe(p: Vector2, linger: float) -> void:
	var target := _detail_at(p)
	if target!=_dwell:
		_dwell = target
		_greeted = false
	if target==&"" or _greeted or linger<.57: return
	_greeted = true
	_linger_hit = target
	_answer_detail(target,p,true)


func _answer_detail(target: StringName, p: Vector2, lingered: bool) -> void:
	sound.point(p)
	match target:
		&"glass":
			_shimmer = clock
			sound.cue(&"cup")
		&"kettle":
			_breeze = clock
			sound.cue(&"steam")
		&"spoon":
			_shimmer = clock
			sound.ripple(1.09)
		&"port":
			var spot: Vector3 = _bay.pools.PORTS[_near_port]
			_bay.pools.ripples = Vector3(spot.x,spot.z,clock)
			sound.ripple(.69+.118*_near_port)
		&"pier":
			_sunset.signal_at = clock
			sound.cue(&"glint")
		&"wings":
			_sunset.banking = clock
			sound.ripple(1.28)
		&"beacon":
			_chirp = clock
			sound.cue(&"glint")
		&"onion":
			_echo = clock
			sound.ripple(.88)
	trinket.emit(target,lingered)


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
	await _kitchen.build(_table,self)
	await next_frame()
	await _prepare()
	await next_frame()
	add_child(_cast)
	_cast.position = HOME
	_egg.reparent(_cast,false)
	for stick in _sticks: stick.reparent(_cast,false)
	_company()
	await next_frame()
	add_child(_sunset)
	_sunset.position = HOME
	await _sunset.build(self)
	_sunset.hide()
	await next_frame()
	add_child(_bay)
	_bay.position = HOME
	await _bay.build(self)
	_bay.add_child(_painted)
	_painted.mesh = _boat.mesh
	_painted.material_override = _sail
	_painted.position = Inlet.PAPER
	_painted.scale = Vector3.ONE*.311
	_painted.rotation.y = .257
	for part: MeshInstance3D in _bay.find_children("*","MeshInstance3D",true,false):
		part.layers = 2
	_reflection.size = Vector2i(16,9)
	_reflection.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_reflection.gui_disable_input = true
	add_child(_reflection)
	_reflection.add_child(_mirror_lens)
	_mirror_lens.cull_mask = 2
	_mirror_lens.current = true
	_mirror_lens.angle = 43.
	_silver.set_shader_parameter("inlet_view",_reflection.get_texture())


func _portal(dive: float) -> void:
	var open := dive>.015
	if open!=_painted.visible:
		if not open: _reflection.size = Vector2i(16,9)
		_reflection.render_target_update_mode = SubViewport.UPDATE_ALWAYS if open else SubViewport.UPDATE_DISABLED
		_painted.visible = open
	_bay.visible = open or not _table.visible
	_silver.set_shader_parameter("through",smoothstep(.12,.85,dive))
	if open:
		if _mirror_lens.frame!=lens.frame or _reflection.size.x==16:
			_mirror_lens.fit(lens.frame)
			_reflection.size = Vector2i(lens.frame*(960./maxf(lens.frame.x,lens.frame.y)))
		_mirror_lens.look_at_from_position(HOME+Inlet.PAPER+Vector3(.05,.87,2.53),HOME+Inlet.PAPER+U*.67)
		_bay.pose(clock,Inlet.PAPER,Inlet.PAPER,.0,.0,.0,.0,SEPARATE,-1.49,0.)
		_sail.set_shader_parameter("raised",.69)
		_sail.set_shader_parameter("ink",1.)


func _prepare() -> void:
	_glaze.shader = preload("res://floors/supper/glaze.gdshader")
	_optics.china = Ware.part(_table,Ware.china(),_glaze,BOWL)
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://floors/supper/enamel.gdshader")
	await next_frame()
	Ware.part(_table,Ware.basin(),enamel,BASIN)
	_optics.saucer = Ware.part(_table,Ware.saucer(),style("ceramic",Color.WHITE,.28),PLATE)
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
		if i==0: _optics.water = water
		await next_frame()
	await _optics.build(_table,self)
	await next_frame()
	_herbs = Ware.part(_table,Ware.garnish(),style("ceramic",Color.WHITE,.57),BOWL+U*.121)
	_gold.shader = preload("res://floors/supper/yolk.gdshader")
	_gold.set_shader_parameter("texture_salt",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	_egg = Ware.part(_table,Ware.half_egg(),_gold)
	_other = Ware.part(_table,Ware.half_egg(),_gold.duplicate(),PLATE+Vector3(.038,.046,.006))
	_other.rotation.z = -.068
	_other.hide()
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


func _mirror_target(i: int) -> float:
	var other := _joins[1-i]
	return other if other>=LOW[i] and other<=HIGH[i] else -.47


func _mirror_point(i: int, z: float) -> Vector2:
	return at(HOME+Inlet.scoop(i,z))


func optic_point(i: int) -> Vector2:
	return _optics.grip(self,i)


func _goal() -> Vector2:
	if _step==HORIZON: return at(HOME+Sundown.SUN)
	if _step==ALIGN: return _mirror_point(_moving,_mirror_target(_moving))
	if _step>=UNFURL: return at(HOME+_target(_step,_route))
	match _step:
		TURN: return at(HOME+SPOON+Vector3(-.018,-.014,.241))
		SAIL: return at(HOME+HARBOUR)
		_: return at(HOME+PANE)


func _start() -> Vector2:
	if _step==HORIZON: return at(HOME+Sundown.BOAT+U*.009)
	if _step==SAIL:
		for i in 3:
			if not _optics.caught[i]: return optic_point(i)
		return at(HOME+HARBOUR)
	if _step==ALIGN: return _mirror_point(_moving,_joins[_moving])
	if _step>=UNFURL: return at(HOME+_source(_step))
	match _step:
		TURN: return _grip()
		_: return at(HOME+HARBOUR)


func _camera(step: int, dive: float) -> void:
	var k := maxi(0,step-1)
	var u := 1. if _step==UNFURL else smoothstep(.025,1.22,_age)
	if step==SUNSET:
		u = smoothstep(1.92,3.95,_age)
	var eye: Vector3 = VIEW[k].lerp(VIEW[step],u)
	var center: Vector3 = AIM[k].lerp(AIM[step],u)
	# A shallow push-in follows the hand. At the catch the curved mirror
	# fills the frame, then the mast and the receiving bowl come into view.
	var close := .369*smoothstep(.16,1.,_pull) if step==TURN else 0.
	if step==SAIL: close = .369*(1.-u)
	if _step==UNFURL: close = .369*dive
	eye = eye.lerp(Vector3(-.174,.375,.309),close)
	center = center.lerp(Vector3(-.187,.127,.071),close)
	if step==LIFT:
		var rise := _pull if _step==LIFT else 1.-dive
		eye += Vector3(.014,.0,-.041)*rise
		center += U*.018*rise
	var target := SPOON+Vector3(.004,-.021,-.012)
	eye = eye.lerp(target+Vector3(.001,.042,.021),dive)
	center = center.lerp(target,dive)
	if _free:
		var swell := _free.night.strength
		eye = Vector3(.032,.46,.874)+Vector3(-.023,-.052,.012)*swell
		center = Vector3(.018,.163,-.005)+U*.016*swell
	lens.near = lerpf(.035,.004,dive)
	lens.position = HOME + eye
	lens.angle = lerpf(lerpf(FOCAL[k],FOCAL[step],u),35.,close)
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
	if tide_state:
		_water_force = tide_state.direction*tide_state.energy
		_bay.water.set_shader_parameter("current",_water_force)
	_retry = maxf(0.,_retry-dt)
	if not _holding:
		_pull = move_toward(_pull,0.,dt*2.7)
	_spark = maxf(0.,_spark-dt)
	var diving := _step==UNFURL and _age<1.48
	var leaving := _step==HORIZON and _age<1.14
	var horizon := (_step==HORIZON and not leaving) or _step==SUNSET
	var inside := (_step>=UNFURL and not diving and not horizon)
	_set_world(inside)
	_sunset.visible = horizon
	_egg.visible = horizon
	_other.visible = _step==SUNSET and _age>=2.16
	for stick in _sticks: stick.visible = _step==SUNSET
	_coast.visible = true
	var coast := 0.
	if inside:
		coast = smoothstep(.0,1.11,_age) if _step==CHANNEL else float(_step>CHANNEL)
	_coast.position.y = 11.1*coast
	_bay.pools.position.y = -.99*(1.-coast)
	_bay.glaze.set_shader_parameter("coast",coast)
	_bay.water.set_shader_parameter("coast",coast)
	_coast.pose(clock,.36 if inside else .16)
	if inside:
		_crossing()
	elif _step!=HORIZON:
		_table_pose(LIFT if diving else _step,smoothstep(0.,1.48,_age) if diving else 0.)
	_portal(smoothstep(.04,1.47,_age) if diving else 0.)
	if horizon:
		_bay.hide()
		_ending()
	if _step==SUNSET: return
	if _free:
		_free.pose(self,dt)
		return
	if not _ready_for_touch():
		hint("")
		return
	var origin := _start()
	if _holding:
		origin = wave_edge
	if _step in [CHANNEL,ALIGN,SAIL,RED]:
		origin = Vector2.ZERO
	var prompt: String = PROMPTS[_step]
	if _step==CHANNEL:
		immediate_hint = true
	if _step==ALIGN and _joins!=SEPARATE:
		prompt = "让两边的光连成一条水路"
	if _step==OPEN and _route>0: prompt = "拨一拨水里的葱花"
	if _step==RED and _met_red: prompt = "小鱼认出你了，等等它"
	if _holding:
		if _caught():
			prompt = "光接上了，松手" if _step in [ALIGN,SAIL,LIFT,TURN] else "松手"
		elif _step==CHANNEL:
			prompt = "往汤火山那边" if _route<0 else "往葱花那边"
		elif _skip_red:
			prompt = "让它自己游过来"
		elif _step==SAIL:
			prompt = "三束光，在水面上相逢"
	elif _retry>.1:
		prompt = "浪又回来了"
	hint(prompt,origin)


func _set_world(inside: bool) -> void:
	lens.set_cull_mask_value(2,inside)
	if _table.visible!=inside: return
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
	if _step==HORIZON: return _age>=2.87
	return _age>=1.24


func _table_pose(step: int, dive: float) -> void:
	_camera(step,dive)
	var turn := _free.turn if _free else _amount(TURN)
	var sail := _amount(SAIL)
	var lift := _amount(LIFT)
	var dusk := smoothstep(1.30,2.98,_age) if _step==SUNSET else 0.0
	var unfold := float(_step==SUNSET)
	environment.ambient_light_energy = lerpf(.64,.27,dusk)
	sun.light_energy = lerpf(.89,.18,dusk)
	_sail.set_shader_parameter("ink",0.)
	_sail.set_shader_parameter("dusk",.0)
	var tide := (.21*turn+.79*maxf(unfold,sail))*(1.-dusk)
	var sigh := clock-_breeze
	_kitchen.pose(clock,.17+.39*tide+.56*sin(PI*clampf(sigh/1.47,.0,1.)),sail*(1.-dusk))
	_kitchen.whistle(sigh)
	var gleam := clock-_shimmer
	var glint := maxf(.0,sin(10.*gleam))*exp(-2.26*gleam)
	_optics.glass.set_shader_parameter("glint",glint+(.21 if _dwell==&"glass" else 0.))
	_silver.set_shader_parameter("glint",glint+(.17 if _dwell==&"spoon" else 0.))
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
	var active := smoothstep(.13,1.1,_age) if _step==SAIL else 1.-smoothstep(.0,.96,_age) if _step==LIFT else 0.
	_optics.pose(self,active,active)
	_spoon.transform = _optics.china.transform*Transform3D(_spoon.basis,_spoon.position-BOWL)
	var afloat := _arc(DRIFT,HARBOUR,sail,.073)
	_boat.visible = unfold>.001
	_boat.position = afloat + U*(.0015*sin(clock*2.8)) + Z*.002*cos(clock*1.1)
	_boat.rotation = Vector3(.076*sin(clock*1.9),.179+.12*sin(clock*.81),.039*cos(3.3*clock)+.337*sin(2.*PI*sail))
	_boat.scale = Vector3.ONE*.023*maxf(.002,unfold)*(1.-.74*dusk)
	_sail.set_shader_parameter("clock",clock)
	_sail.set_shader_parameter("raised",unfold)
	_herbs.rotation.y = .076*sin(.8*clock)
	_herbs.position = _optics.water.position+U*.0016*sin(clock*2.2)
	var source := _arc(HARBOUR,PANE,lift,.068)
	for i in 2:
		var water := _broth[i]
		var center := BASIN if i else BOWL
		var focus := Vector2(-.065,-.07) if i else Vector2(lerpf(-.47,.165,turn),-.28)
		var wake := (afloat - center)/(.149 if i else .174)
		var is_near := 1.-smoothstep(.014,.068,afloat.y-center.y-(.084 if i else .121))
		water.set_shader_parameter("clock",clock)
		water.set_shader_parameter("focus",focus+.041*_water_force)
		water.set_shader_parameter("bow",Vector2(wake.x,wake.z))
		water.set_shader_parameter("depth",tide*(sail if i else 1.))
		water.set_shader_parameter("tilt",(.38+.56*(sail if i else turn))*(1.-dusk))
		water.set_shader_parameter("launch",unfold*is_near*(1.-dusk))
	_flow(0,minf(1.,sail+.23*sin(PI*sail)),(1.-dusk)*(.97-.11*lift)*(1.-active))
	_flow(1,lift,(1.-dusk)*.84)
	for i in 3:
		var q := clampf(sail+(.042-.129*i)*sin(PI*sail),0.,1.)
		var p := _arc(DRIFT,HARBOUR,q,.073)
		var angle := clock*1.67+i*2.13
		p += Vector3(.084-.042*i+.011*cos(angle),.003+.023*maxf(0.,sin(3.26*clock+i)),
			.039+.012*sin(angle)) * (1.-.4*sin(PI*q))
		_fish[i].scale = Vector3.ONE*(.00046 if i==2 else .00054)
		_fish[i].material_override.set_shader_parameter("clock",clock)
		_fish[i].position = p+_swim(i,.00031)
		_fish[i].rotation = Vector3(.08*sin(angle),.22*sin(angle),.31*cos(3.26*clock+i))
		_fish[i].visible = unfold>.23 and dusk <.62
	if active<.002:
		_flare(0,_spoon.transform*Vector3(-.033,.002,-.037),.104,(.49+.13*sin(clock*3.))*(1.-unfold))
		_flare(1,afloat+Vector3(.01,.013,.028),.145,.73*(1.-lift)*(1.-dusk)*turn)
		_flare(2,source+U*.005,.148,.57*sail,.59*lift)
		_flare(3,PANE,.151,.47*sail,.08)
	if _step==UNFURL:
		var red := _fish[2]
		var swim := smoothstep(.49 if _late else .04,1.28,_age)
		red.visible = swim<1.
		red.scale = Vector3.ONE*.00031*(1.-.64*swim)
		red.position = _arc(BOWL+Vector3(-.112,.136,.025),SPOON+Vector3(.004,-.021,-.012),swim,.032)
		red.rotation = Vector3(0.,.31,.89*cos(swim*PI))


func _ending() -> void:
	# The same disk stays between the chopstick tips through the entire pullback.
	for ribbon in _ribbons: ribbon.visible = false
	var last := _step==SUNSET
	var age := _age if last else 0.
	var drift := 1. if last else _reach()
	var high := smoothstep(.58,1.26,age)
	var pullback := smoothstep(1.13,3.84,age)
	var reveal := smoothstep(1.27,2.26,age)
	var set_down := smoothstep(1.36,3.98,age)
	var grab := smoothstep(.37,.67,age)-smoothstep(3.95,4.15,age)
	var drop := smoothstep(0.,.48,age)-smoothstep(4.12,4.86,age)
	var sun_y := .031*(1.-drift)+.026*high
	var sun_at := Sundown.SUN+U*sun_y
	_egg.position = sun_at.lerp(BREAKFAST,set_down)+U*(.117*sin(set_down*PI))
	_egg.rotation = Vector3((1.-set_down)*PI*.5,.11*sin(set_down*PI),.07*set_down)
	_gold.set_shader_parameter("light",1.-smoothstep(1.62,2.7,age))
	_gold.set_shader_parameter("sun_shape",1.-smoothstep(1.48,2.41,age))
	for i in 2:
		var rod := _sticks[i]
		var side := 2.*i-1.
		var span := .068-.030*grab
		rod.position = _egg.transform*Vector3(side*span,-.009,.003)+U*(.59*(1.-drop)-.002)
		rod.scale = Vector3(1.13,2.4,1.13)
		rod.rotation = Vector3(.048-.035*set_down,.0,-.061+.051*side)
	var entrance := 1. if last else smoothstep(1.14,2.86,_age)
	var eye := Sundown.EYE+Vector3(-.034,.073,.031)*(1.-entrance)
	var focus := Sundown.AIM.lerp(Sundown.BOAT,1.-entrance)
	var withdraw := eye.lerp(VIEW[SUNSET],pullback)+U*(.094*sin(pullback*PI))
	lens.near = lerpf(.006,.035,pullback)
	lens.look_at_from_position(HOME+withdraw,HOME+focus.lerp(AIM[SUNSET],pullback))
	lens.angle = lerpf(lerpf(46.,33.,entrance),FOCAL[SUNSET],pullback)
	var ship := Sundown.BOAT.lerp(Sundown.ARRIVAL,drift)
	ship += U*(_sunset.swell(ship,clock)-.00049)
	_boat.position = ship.lerp(HARBOUR,reveal)
	_boat.rotation = Vector3(.041*sin(clock*1.9),.56-.42*reveal,.067*cos(2.75*clock))
	_boat.scale = Vector3.ONE*lerpf(.0057,.016,reveal)*(1.-.6*smoothstep(2.33,3.52,age))
	_boat.visible = true
	_sail.set_shader_parameter("clock",clock)
	_sail.set_shader_parameter("ink",0.)
	_sail.set_shader_parameter("raised",1.)
	_sail.set_shader_parameter("dusk",1.-reveal)
	for i in 3:
		var fish := _fish[i]
		var q := clampf(drift-.05*i*sin(PI*drift),0.,1.)
		var p := Sundown.BOAT.lerp(Sundown.ARRIVAL,q)
		p += Vector3(.057-.013*i,.0018+.0035*maxf(.0,sin(3.17*clock+i)),.014+.003*i)
		p.y += _sunset.swell(p,clock)
		_sunset.school[i] = Vector2(p.x,p.z)
		fish.position = p.lerp(HARBOUR+Vector3(.046-.038*i,.004,.033),reveal)
		fish.scale = Vector3.ONE*lerpf(.000084,.00034,reveal)*(.87 if i==2 else 1.)
		fish.rotation = Vector3(.0,.59,.33*cos(3.19*clock+i))
		fish.material_override.set_shader_parameter("clock",clock)
		fish.visible = age<2.53
	for light in _lights: light.visible = false
	if entrance<.21: _flare(3,ship+U*.006,.27,1.21*(1.-smoothstep(.0,.21,entrance)),1.)
	contact.set_shader_parameter("influence",.93*reveal)
	_gold.set_shader_parameter("clock",clock)
	_sunset.pose(clock,_egg.position,ship,reveal,_water_force.length(),clock-_flight_at)
	_table.visible = age>1.54
	_coast.visible = _table.visible
	if not last: return
	if age>.61 and not _sounded:
		sound.cue(&"sticks")
		_sounded = true
	if age>=3.98 and not _served:
		sound.cue(&"plate")
		sound.cue(&"egg_line")
		_served = true
	if age>3.9 and not completed:
		immediate_hint = true
		hint("“还有半个，给你留着。”")
		if age>6.68:
			memory["supper"] = {"path": "steam" if _route<0 else "onion", "red": _saved, "secret": _secret,
				"seam": (_joins.x+_joins.y)*.5,"tilt":_optics.tilt,"glass":_optics.slide,
				"waited":_stayed,"boats":_bay.pools.found}
			finish()
			if _crossed and _landed and not _replaying:
				var route_id := 8 if _route<0 else 9
				if not unlocked.has(route_id): discovery.emit(route_id)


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
		LID: return Inlet.LID+U*Inlet.KNOB
		ALIGN: return Inlet.scoop(_moving,_joins[_moving])
		_: return _far_bank()+U*.56


func _target(step: int, route: int) -> Vector3:
	match step:
		UNFURL: return Inlet.PAPER+Vector3(.47,1.61,.64)
		CHANNEL: return _fork(route)+U*.24
		OPEN: return Inlet.VOLCANO+Vector3(.46,2.77,.35) if route<0 else Inlet.RING+Vector3(1.73,.44,-.31)
		BRIDGE: return Vector3(0.,3.74,.55)
		PASS: return _far_bank()+U*.49
		RED: return _far_bank()+Vector3(1.64,.79,0.) if _skip_red else _far_bank()+Vector3(-.28,.21,.59)
		LID: return Inlet.LID+U*4.99+(U*Inlet.KNOB).rotated(X,-1.17)
		ALIGN: return Inlet.scoop(_moving,_mirror_target(_moving))
		_: return Inlet.END+U*.15


func _view(step: int) -> Array:
	match step:
		UNFURL: return [Vector3(-5.51,1.49,-2.28),Inlet.PAPER+U*.747,43.]
		CHANNEL: return [Vector3(-3.53,4.63,6.52),Vector3(-3.57,.51,-.42),46.]
		OPEN:
			if _route<0: return [Vector3(-3.63,2.88,2.25),Vector3(-2.19,1.07,-3.),46.]
			return [Vector3(-4.38,3.46,5.77),Vector3(-1.67,.52,.87),43.]
		BRIDGE: return [Vector3(-4.38,3.16,7.16),Vector3(-.64,1.55,.34),44.]
		PASS: return [Vector3(-3.48,1.78,5.77),Vector3(-.29,.75,_route*1.28),44.]
		RED: return [Vector3(-.49,3.29,5.33),Vector3(-.23,.46,_route*1.56),42.]
		LID: return [Vector3(2.39,3.38,10.23),Vector3(3.87,3.41,-1.71),49.]
		ALIGN: return [Vector3(3.41,6.38,5.28),Vector3(3.78,.25,-.39),46.]
		_: return [Vector3(3.,2.49,6.24),Vector3(3.84,.69,-.18),44.]


func _frame_bay(step: int, hull: Vector3) -> void:
	var pose := _view(step)
	var eye: Vector3 = pose[0]
	var focus: Vector3 = pose[1]
	lens.angle = pose[2]
	if step>UNFURL and not _replaying:
		var prior := _view(step-1)
		var u := smoothstep(0.,1.24,_age)
		eye = prior[0].lerp(eye,u)
		focus = prior[1].lerp(focus,u)
		lens.angle = lerpf(prior[2],lens.angle,u)
	if step==UNFURL:
		var emerge := 1.-smoothstep(1.48,3.21,_age)
		eye = eye.lerp(Inlet.PAPER+Vector3(.05,.87,2.53),emerge)
		focus = focus.lerp(Inlet.PAPER+U*.67,emerge)
	if step==PASS:
		var bow := _amount(PASS)*smoothstep(.0,1.24,_age)
		eye += Vector3(2.26,-.89,-1.18)*bow
		focus = focus.lerp(hull+U*.63,bow)
		lens.angle += 6.*bow
	if step==RED and _age<1.24:
		var retained := 1.-smoothstep(.0,1.24,_age)
		eye += Vector3(2.26,-.89,-1.18)*retained
		focus += (_far_bank()+U*.63-_view(PASS)[1])*retained
		lens.angle += 6.*retained
	if _step==HORIZON:
		var close := smoothstep(0.,1.14,_age)
		var crest := hull+Vector3(.49,.12,1.21)
		eye = eye.lerp(crest+Vector3(0.,.48,.39),close)
		focus = focus.lerp(crest,close)
		_flare(3,crest,4.2,1.21*smoothstep(.83,1.,close),1.)
	lens.look_at_from_position(HOME+eye,HOME+focus)


func _crossing() -> void:
	var step := DEPART if _step==HORIZON else _step
	var peel := _amount(UNFURL)
	var launching := smoothstep(0.,1.24,_age) if step==CHANNEL else float(step>CHANNEL)
	var pick := _amount(CHANNEL)
	var unlock := _amount(OPEN)
	var open := .081*unlock+.919*_amount(BRIDGE)
	var pass_u := _amount(PASS)
	var rescue := _amount(RED)
	if step==RED and _patient and _holding and not _met_red and clock-_touched_at>.55:
		_met_red = true
		sound.cue(&"summon")
	if step==RED and _met_red and _patient and _holding:
		rescue = maxf(rescue,smoothstep(.59,1.23,clock-_touched_at))
	var cover := _amount(LID)
	var seams := _joins
	if step>ALIGN:
		seams = seams.lerp(Vector2.ONE*(_joins.x+_joins.y)*.5,smoothstep(0.,.36,_age))
	var sail := _amount(DEPART)
	if _skip_red and step==RED: rescue = 0.
	if not _saved and step==LID:
		rescue = .53*smoothstep(.58,2.51,_age)
	if not _saved and step==ALIGN:
		rescue = .53+.47*smoothstep(.0,2.42,_age)
	var p := Inlet.PAPER+Vector3(.47,.0,.64)*peel
	p = p.lerp(Inlet.START,launching)-X*.74*sin(launching*PI)
	# A straight pull runs aground at the scallion. Sweeping the finger
	# across the fork backs the hull out before changing channels.
	var helm := _helm if step==CHANNEL else float(_route)
	var clearance := lerpf(.43,1.,smoothstep(.32,.94,absf(helm)))
	p.x = lerpf(p.x,_fork(_route).x,pick*clearance)
	p.z = lerpf(p.z,helm*1.91,pick)+helm*.51*sin(pick*PI)
	p = p.lerp(_far_bank(),pass_u)
	if step>=DEPART:
		p.x = lerpf(p.x,Inlet.END.x,sail)
		p.z = Inlet.track(p.x,_far_bank().z,seams)
	var ink := 1.-smoothstep(.02,.79,peel)
	var heading := lerpf(.257,.0,peel)-.74*sin(launching*PI)
	heading -= helm*.52*sin(PI*pick)
	if step>=DEPART:
		var fall := Inlet.track(p.x-.08,_far_bank().z,seams)-Inlet.track(p.x+.08,_far_bank().z,seams)
		heading = atan2(fall,.16)
	for i in 4: _lights[i].visible = false
	_frame_bay(step,p)
	_squad(p,heading,ink,pass_u,rescue)
	_bay.pose(clock,p,_fish[2].position,unlock if _route<0 else 0.,unlock if _route>0 else 0.,
		open,cover,seams,_far_bank().z,clampf(_spark,0.,1.))
	if step>=ALIGN:
		_bay.lid.position.y += 5.7*(smoothstep(0.,1.24,_age) if step==ALIGN else 1.)
	var spin := clock-_chirp
	var flash := exp(-2.1*spin)+(.28 if _dwell==&"beacon" else .0)
	_bay.beacon.rotation.z += .217*flash*sin(spin*11.)
	var tilt := clock-_echo
	_bay.onion.rotation.x += .21*exp(-tilt*2.12)*sin(tilt*9.)
	if _dwell==&"onion": _bay.onion.rotation.z += .044*sin(clock*5.3)
	var pulse := .61+.18*sin(clock*3.)
	_flare(2,_bay.beacon.position+U*1.07,1.37+.82*flash,.53+.22*sin(clock*4.)+_spark*.36+.58*flash,.54)
	if step==CHANNEL:
		for i in 2:
			var sign_id := i*2-1
			_flare(i,_fork(sign_id)+U*.139,1.65,pulse+(.32 if _holding and sign_id==_route else .0),.48)
	elif step==ALIGN:
		for i in 2:
			_flare(i,Vector3(3.96+.08*i,.083,seams[i]),1.72,pulse,.18)
		if _caught(): _flare(3,Vector3(4.,.13,(seams.x+seams.y)*.5),2.8,.84,.44)
	elif _step!=HORIZON:
		var point := _source(step).lerp(_target(step,_route),_reach())
		if step in [PASS,DEPART]: point = p+U*.56
		if step==LID: point = _bay.lid.transform*(U*Inlet.KNOB)
		if step==RED: point = _fish[2].position-X*.25
		_flare(0,point,1.04,.54*pulse,.13)
		if step==RED: _flare(1,p+U*.52,1.04,.54*pulse,.13)
		if step==DEPART: _flare(1,Inlet.END+U*.12,2.31,.95,.32)


func _swim(i: int, scale_per_pixel: float) -> Vector3:
	if not tide_state or _replaying: return Vector3.ZERO
	var offset: Vector2 = tide_state.swim(i)
	if i==2: offset *= .69+.37*tide_state.trust
	return lens.basis*Vector3(offset.x,-offset.y,0.)*scale_per_pixel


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
			if _step==RED and _met_red and not _skip_red:
				tip += Vector3(.33*cos(clock*4.6),.24*sin(clock*4.6),0.)*(1.-rescue)
			if _late and _step==UNFURL:
				tip -= X*.67*(1.-smoothstep(2.14,3.64,_age))
		if _replaying and (i!=2 or _saved):
			tip.x = 2.*p.x-tip.x
		var fish := _fish[i]
		fish.visible = true
		fish.material_override.set_shader_parameter("clock",clock)
		fish.position = tip+_swim(i,.0038)
		fish.scale = Vector3.ONE*(.0052 if i==2 else .0061)
		fish.rotation = Vector3(.08*sin(angle),.16*sin(angle)+(PI if _replaying else 0.),.33*cos(2.81*clock+i))


func _caught() -> bool:
	if _step==SAIL: return _optics.joined()
	if _step==ALIGN: return absf(_joins.x-_joins.y)<.26
	var force := .0
	var trust := .0
	if tide_state:
		trust = tide_state.trust
		if tide_state.mode==tide_state.HELD:
			force = (.59*tide_state.crest+.41*tide_state.energy)*maxf(.0,tide_state.direction.dot(_aim.normalized()))
	var reach := _pull+.074*force
	var margin := 91.+36.*force
	if _step==CHANNEL: return reach>=.83 and _off<margin and absf(_helm)>.72
	if _step==RED and not _skip_red:
		if _patient and _met_red and clock-_touched_at>1.23: return true
		return reach>=.86-.17*trust-(.07 if _met_red else 0.) and _off<margin+53.*trust
	if _step in [TURN,BRIDGE,LID,OPEN]:
		return reach>=.78 and _off<margin*1.48
	return reach>=.84 and _off<margin


func carrying_water() -> bool:
	return _free.grab>=0 if _free else _holding


func _pick_mirror(p: Vector2) -> int:
	var nearest := 101.
	var chosen := -1
	for i in 2:
		var center := _mirror_point(i,_joins[i])
		var handle := at(_bay.mirrors[i].to_global(Z*.268))
		var tip := at(HOME+Vector3(4.,.081,_joins[i]))
		for end: Vector2 in [handle,tip]:
			var distance := p.distance_to(Geometry2D.get_closest_point_to_segment(p,center,end))
			if distance<nearest:
				nearest = distance
				chosen = i
	return chosen


func press(p: Vector2) -> void:
	if _free:
		_free.press(self,p)
		return
	if _holding or not _ready_for_touch() or _replaying: return
	wave_result = 0
	_touched_at = clock
	_pointer = p
	_tapping = true
	_object = &""
	_linger_hit = &""
	var detail := _detail_at(p)
	if detail in [&"kettle",&"pier",&"wings"] or (detail==&"glass" and _step!=SAIL):
		_object = detail
		wave_kind = detail
		return
	if _step==SAIL:
		if not _optics.press(self,p): return
		_holding = true
		_pull = 0.
		return
	if _step in [CHANNEL,OPEN,BRIDGE,PASS,RED,LID] and p.distance_to(at(_bay.beacon.global_position+U*1.07))<71. and p.distance_to(_start())>81.:
		_object = &"beacon"
		wave_kind = &"beacon"
		_spark = 2.23
		sound.cue(&"horn")
		return
	if _step>=CHANNEL and _step<=DEPART and _step!=ALIGN and p.distance_to(_start())>106.:
		_boats_before = _bay.pools.found
		if _bay.pools.cast(self,p):
			_object = &"paper"
			return
	if _step==ALIGN:
		var mirror := _pick_mirror(p)
		if mirror<0: return
		_moving = mirror
		_before = _joins[mirror]
		_pull = 0.
	_skip_red = _step==RED and p.distance_to(at(_boat.global_position+U*.56))<118.
	var source := _start()
	var distance := p.distance_to(source)
	if _step in [TURN,UNFURL,CHANNEL,PASS,DEPART] or _skip_red:
		var top := at(_boat.global_position+U*1.49)
		var base := at(_boat.global_position)
		if _step==TURN:
			top = at(HOME+SPOON)
			base = source
		distance = minf(distance,p.distance_to(Geometry2D.get_closest_point_to_segment(p,base,top)))
	if _step==BRIDGE:
		distance = minf(distance,p.distance_to(Geometry2D.get_closest_point_to_segment(
			p,at(_bay.bridge.to_global(Z*1.1)),at(_bay.bridge.to_global(Z*8.53)))))
	if _step!=ALIGN and distance > (88. if _step==TURN else 129.): return
	if _step==RED:
		_met_red = false
		_patient = not _skip_red
	wave_edge = source
	wave_kind = [&"spoon",&"glass",&"glass",&"water",&"sail",&"water",&"steam" if _route<0 else &"leaf",
		&"wood",&"skiff",&"red",&"enamel",&"spoon",&"skiff",&"skiff"][_step]
	_aim = _goal()-source
	_from = p - _aim*_pull
	_holding = true
	_retry = 0.
	_off = 0.
	if _step==ALIGN:
		sound.world(&"soup",_bay.mirrors[_moving].global_position)
	elif _step==TURN:
		sound.cue(&"spoon")
	else:
		sound.take()


func drag(p: Vector2) -> void:
	if _free:
		_free.drag(self,p)
		return
	if _tapping and p.distance_to(_pointer)>34.: _tapping = false
	if not _holding: return
	if _step==RED and p.distance_to(_pointer)>42.:
		_patient = false
	var old := _caught()
	if _step==SAIL:
		var previous: bool = _optics.caught[_optics._finger]
		_optics.drag(self,p)
		tick(0.)
		if not previous and _optics.caught[_optics._finger]:
			sound.cue(&"glint")
		return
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
	if _step==ALIGN:
		# The spoon follows the finger in perspective, even at the near rim.
		var pixel := lens.pixel(_mirror_point(_moving,_before)+delta)
		var plane := Plane(U,HOME.y+Inlet.DRAFT)
		var hit: Variant = plane.intersects_ray(lens.project_ray_origin(pixel),lens.project_ray_normal(pixel))
		if hit!=null:
			var z: float = hit.z-HOME.z-Inlet.scoop(_moving,0.).z
			_joins[_moving] = clampf(z,LOW[_moving],HIGH[_moving])
		_pull = clampf(absf(_joins[_moving]-_before)/maxf(.26,absf(_mirror_target(_moving)-_before)),0.,1.)
	else:
		_pull = clampf(delta.dot(_aim)/maxf(1.,_aim.length_squared()),0.,1.)
		_off = absf(delta.cross(_aim.normalized()))
	if not old and _caught():
		sound.ripple(.95+.1*(_step%4))
	tick(0.)
	match _step:
		TURN: wave_edge = _grip()
		ALIGN: wave_edge = _start()
		LIFT: wave_edge = at(HOME+_arc(HARBOUR,PANE,_reach(),.068))
		HORIZON: wave_edge = at(_boat.global_position+U*.009)
		CHANNEL,PASS,DEPART,UNFURL: wave_edge = at(_boat.global_position+U*.56)
		RED: wave_edge = at(_fish[2].global_position-X*.25)
		LID: wave_edge = at(_bay.lid.to_global(U*Inlet.KNOB))
		BRIDGE: wave_edge = at(_bay.bridge.to_global(Z*5.94))
		OPEN: wave_edge = at(_bay.stopper.global_position if _route<0 else _bay.onion.global_position)


func release(p: Vector2) -> void:
	if _free:
		_free.release(self,p)
		return
	if _object!=&"":
		var item := _object
		_object = &""
		if not _tapping or p.distance_to(_pointer)>34.:
			if item==&"paper": _bay.pools.found = _boats_before
			return
		if item not in [&"beacon",&"paper"]:
			if _linger_hit!=item: _answer_detail(item,p,false)
			return
		var before := _visited
		if item==&"beacon":
			_visited |= 1
			_secret = true
		else:
			_visited |= 2
		var site := &"port" if item==&"paper" else &"beacon"
		if _linger_hit!=site: trinket.emit(site,false)
		if _visited==3 and before!=3 and not unlocked.has(10): discovery.emit(10)
		return
	if not _holding: return
	drag(p)
	_holding = false
	if _step==TURN and _tapping and p.distance_to(_pointer)<18. and _pull<.1:
		_pull = 0.
		_retry = .47
		if _linger_hit!=&"spoon": trinket.emit(&"spoon",false)
		return
	if _step==SAIL:
		if _tapping and _optics._finger==2 and not _optics.changed() and _linger_hit!=&"glass":
			trinket.emit(&"glass",false)
		wave_result = 1 if _optics.changed() else 0
		_optics.release()
		if not _caught(): return
	if _step==ALIGN and not _caught():
		wave_result = 1 if absf(_joins[_moving]-_before)>.001 else 0
		_pull = 0.
		var other := 1-_moving
		if _joins[_moving]>=LOW[other] and _joins[_moving]<=HIGH[other]:
			_moving = other
		tick(0.)
		return
	if not _caught():
		wave_result = -1
		_retry = .91
		_skip_red = false
		sound.flap(.26)
		return
	wave_result = 1
	immediate_hint = false
	match _step:
		UNFURL: sound.cue(&"horn")
		CHANNEL:
			_crossed = true
			sound.cue(&"skiff")
		OPEN: sound.cue(&"steam" if _route<0 else &"wake")
		BRIDGE: sound.cue(&"bridge")
		PASS: sound.cue(&"wake")
		RED:
			_saved = not _skip_red
			_stayed = _saved and _patient and _met_red and clock-_touched_at>1.23
			if _stayed and not unlocked.has(11): discovery.emit(11)
			if _saved: sound.cue(&"summon")
		LID: sound.cue(&"lid")
		HORIZON:
			_landed = true
			sound.ripple(1.05)
		DEPART:
			_flight_at = clock
			sound.cue(&"sunrise")
		_: sound.ripple(.83+.12*(_step%4))
	_step = ORDER[ORDER.find(_step)+1]
	_age = 0.
	_pull = 0.
	_off = 0.
	_skip_red = false
	hint("")
	tick(0.)


func cancel() -> void:
	if _free:
		_free.cancel(self)
		return
	wave_result = 0
	if _object==&"paper": _bay.pools.found = _boats_before
	_object = &""
	_patient = false
	if _step==RED: _met_red = false
	if _holding and _step==SAIL:
		_optics.release(true)
	if _holding and _step==ALIGN:
		_joins[_moving] = _before
	_holding = false
	_skip_red = false
	_pull = 0.
	_off = 0.
	_retry = 0.
	tick(0.)


func reprise(u: float) -> Vector2:
	_replaying = true
	_set_world(true)
	_portal(0.)
	hint("")
	var story: Dictionary = memory.get("supper",{})
	_route = 1 if story.get("path","steam")=="onion" else -1
	_saved = story.get("red",false)
	clock = 4.92*u
	_coast.position.y = 11.1
	_bay.pools.position.y = 0.
	_bay.glaze.set_shader_parameter("coast",1.)
	_bay.water.set_shader_parameter("coast",1.)
	_coast.pose(clock,.36)
	var far := _far_bank()
	var fork := _fork(_route)
	var seams: Vector2 = Vector2.ONE*story.get("seam",-.47)
	var p := Inlet.END.lerp(far,smoothstep(.04,.43,u))
	p.z = Inlet.track(p.x,far.z,seams)
	p = p.lerp(fork,smoothstep(.39,.71,u))
	var out := smoothstep(.62,1.,u)
	p = p.lerp(Inlet.START,out)+Z*(_route*.51*sin(PI*out))
	var eye := Vector3(p.x-.87,3.34,p.z*.46+5.46)
	lens.look_at_from_position(HOME+eye,HOME+p+U*.43)
	lens.angle = 45.
	_squad(p,PI,0.,1.,1. if _saved else smoothstep(.24,.68,u))
	var secret := .83*sin(PI*smoothstep(.62,1.,u)) if story.get("secret",false) else 0.
	for i in _bay.pools.flights.size():
		if int(story.get("boats",0)) & (1<<i):
			_bay.pools.flights[i] = -.59+1.23*(1.-i/4.)
	var crest: float = memory.get("passages",{}).get(3,{}).get("crest",.6)
	var power := .58+.42*crest
	var swell := power*sin(PI*smoothstep(.43,.99,u))
	var joined := smoothstep(.0,.16,u)*(1.-smoothstep(.36,.5,u))
	var wake := Vector2(-1.,-.36*_route).normalized()*power
	var split := seams.lerp(SEPARATE,(1.-joined)*.56)
	var height := .24+.76*sin(PI*smoothstep(.26,.86,u))
	_bay.water.set_shader_parameter("current",wake)
	_bay.pose(clock,p,_fish[2].position,swell if _route<0 else 0.,swell if _route>0 else 0.,
		height,1.,split,far.z,secret)
	_bay.lid.position.y += 4.1+.56*sin(u*PI)
	_bay.onion.rotation.z += .17*swell*sin(4.*PI*u)
	if _replay_time<.55 and u>=.55:
		sound.point(at(HOME+p))
		sound.cue(&"return_steam" if _route<0 else &"return_onion")
	_replay_time = u
	for i in 4: _lights[i].visible = false
	var wave := p+Vector3(-.77,.19,.08)
	_flare(0,wave,2.18,.81,.36)
	return at(HOME+wave)
