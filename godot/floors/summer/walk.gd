extends RefCounted
## A child's eye-line on the same pavement visible below the fifth floor.
const Surface := preload("res://world/details/surface.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CLOTH := Vector3(3.29,2.706,.933)
const SHOP := 0
const MAT := 1
const BIKE := 2
const SHEET := 3
const FREE := 4
const KITE := 5
const PaperSchool := preload("res://floors/summer/paper_school.gd")
var school: PaperSchool
const Flight := preload("res://floors/summer/flight.gd")
var child := false
var sold := false
var rang := false
var climbing := -1.
var picked := -1
var press_at := Vector2.ZERO
var pull := Vector2.ZERO
var gaze := Vector2.ZERO
var prior := Vector2.ZERO
var _lean := 0.
var _cloth_at := -10.
var _act := -10.
var _words := ""
var _flight: Flight
var _lift_gust := .0
var _host: Node
var _street: Node3D
var _cloth := Node3D.new()
var _dye := ShaderMaterial.new()
var _panel: MeshInstance3D
var _flavour := 1
var _coin: MeshInstance3D
var hover := -1
var _heard := false


func enter(stage: Node, story: bool) -> void:
	child = story
	_host = stage
	_street = stage.tokens.below
	_street.show()
	_street.add_child(_cloth)
	_clothesline()
	_price()
	if not child:
		school = PaperSchool.new()
		_cloth.add_child(school)
		school.build(stage)
	_host._pose()
	pose(0.)


func leave() -> void:
	if _flight:
		_flight.queue_free()
		_flight.hide()
	_cloth.queue_free()
	_cloth.hide()
	_street.hide()


func _clothesline() -> void:
	var metal := Craft.new()
	var fabric := Surface.new()
	var width := 1.53
	var cream := Color("fff6d7")
	for side: float in [-1.,1.]:
		var end := CLOTH+X*.928*side
		var nail := end-Z*.782
		metal.rod(nail,end+Z*.038,.02,Color("2c535a"),16,-1.,true)
		metal.rod(nail-Y*.319,end-Z*.107,.016,Color("2c535a"),14)
		metal.disk(nail-Z*.072,Z,.059,.131,Color("cb8b4c"),24)
		metal.disk(nail-Y*.319-Z*.072,Z,.059,.131,Color("cb8b4c"),24)
		for face: float in [-1.,1.]:
			metal.box(CLOTH+Vector3(.674*side,-.026,.018*face),Vector3(.045,.188,.023),Color("ac6530"))
		metal.rod(CLOTH+Vector3(.674*side,.014,-.043),CLOTH+Vector3(.674*side,.014,.043),.013,cream,10)
	metal.rod(CLOTH-X*.936,CLOTH+X*.936,.012,Color("ceb379"),12)
	_host.piece(_cloth,metal.bake(),Vector3.ZERO,_host.style("metal",Color.WHITE))
	for j in 47:
		var v := j/46.
		for i in 53:
			var u := i/52.
			var p := Vector3((u-.5)*width,-1.42*v-.052*maxf(0.,sin(PI*(u-.06)/.88)),.0)
			p.z += v*.021*sin(31.*u)
			fabric.vertex(p,Z,cream,Vector2(u,v),Vector2.ZERO)
			if i and j:
				var k := fabric.vertices.size()-1
				fabric.quad(k-54,k-1,k,k-53)
	_dye.shader = preload("res://floors/summer/washing.gdshader")
	_dye.set_shader_parameter("cotton",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	_dye.set_shader_parameter("fish",true)
	_panel = _host.piece(_cloth,fabric.bake(),CLOTH,_dye)
	_panel.extra_cull_margin = 1.2


func _price() -> void:
	var ticket := Vector3(-3.466,1.78,.334)
	var signboard := Craft.new()
	signboard.box(ticket,Vector3(.413,1.164,.044),Color("ffdfa0"))
	for side: float in [-1.,1.]:
		signboard.box(ticket+X*.183*side+Z*.024,Vector3(.014,1.132,.005),Color("c94435"))
		signboard.rod(ticket+X*.141*side+Y*.539,ticket+Y*.812-Z*.097,.008,Color("b28041"),9)
	signboard.disk(ticket+Y*.812-Z*.139,Z,.021,.079,Color("513429"),12)
	_host.piece(_cloth,signboard.bake(),Vector3.ZERO,_host.style("wood",Color.WHITE))
	for i in 4:
		var letter := Label3D.new()
		letter.font = preload("res://ui/display.ttf")
		letter.text = "五毛一根"[i]
		letter.font_size = 84
		letter.outline_size = 0
		letter.pixel_size = .003
		letter.modulate = Color("a53826")
		letter.position = ticket+Y*(.39-.257*i)+Z*.028
		_cloth.add_child(letter)
	var mint := Craft.new()
	var brass := Color("ecaf40")
	mint.disk(Vector3.ZERO,Z,.036,.006,brass,44)
	mint.ring(Z*.006,Z,.032,.002,Color("ffdf85"),TAU,.0,40)
	for i in 12:
		var axis := X.rotated(Z,TAU*i/12.)
		mint.rod(axis*.012+Z*.006,axis*.025+Z*.006,.0023,Color("ffde88"),8)
	_coin = _host.piece(_cloth,mint.bake(),Vector3.ZERO,_host.style("metal",Color.WHITE))
	_coin.hide()


func point(i: int) -> Vector2:
	match i:
		SHOP:
			return _host.at(_street.treats[1].to_global(Y*.208))
		BIKE:
			return _host.at(_street.hammer.global_position)
		SHEET:
			return _host.at(_street.to_global(CLOTH-Y*1.084+Z*.143))
	return _street.point(MAT)


func _object(p: Vector2) -> int:
	if not p.is_finite():
		return -1
	var best := 1.
	var which := -1
	for i in 4:
		if i==SHEET and child and _lean<.55:
			continue
		var radius: Vector2 = [Vector2(149,132),Vector2(118,142),Vector2(104,106),Vector2(155,181)][i]
		var d := ((p-point(i))/radius).length()
		if d<best:
			which = i
			best = d
	return which


func survey(p: Vector2, linger: float) -> void:
	if school:
		school.survey(p)
	var i := _object(p) if picked<0 and climbing<0. else -1
	if hover!=i:
		_heard = false
		hover = i
	if i<0 or _heard or linger<.82:
		return
	_heard = true
	_host.sound.point(p)
	match i:
		SHOP:
			_street.raised = _host.clock
			_host.sound.cue(&"little_bell")
		MAT:
			_street.rung = _host.clock
			_host.sound.world(&"bamboo",_street.plank.global_position)
		BIKE:
			_street.tapped = _host.clock
			_host.sound.world(&"pedal",_street.hammer.global_position)
		SHEET:
			_cloth_at = _host.clock
			_host.sound.flap(.32)


func press(p: Vector2) -> void:
	if climbing>=0. or _host.completed:
		return
	if school and school.press(p):
		picked = KITE
		_host.wave_kind = &"kite"
		_host.wave_edge = p
		return
	picked = _object(p)
	if picked<0:
		picked = FREE
	if picked==SHOP:
		var nearest := INF
		for i in 3:
			var d := p.distance_squared_to(_host.at(_street.treats[i].to_global(Y*.188)))
			if d<nearest:
				nearest = d
				_flavour = i
	press_at = p
	pull = Vector2.ZERO
	prior = gaze
	_host.wave_kind = &"walk"
	_host.wave_result = 0
	_host.wave_edge = p
	if picked!=FREE:
		_host.sound.point(p)
		_host.sound.take()


func drag(p: Vector2) -> void:
	if picked==KITE:
		school.drag(p)
		return
	if picked<0:
		return
	pull = p-press_at
	if picked==FREE and not child:
		gaze = (prior+Vector2(-pull.x/115.,pull.y/140.)).clamp(Vector2(-3.6,-.42),Vector2(8.51,4.9))
	_host.wave_edge = p


func cancel() -> void:
	if picked==KITE:
		school.cancel()
	elif picked>=0:
		gaze = prior
	picked = -1
	pull = Vector2.ZERO


func release(p: Vector2) -> void:
	if picked<0:
		return
	if picked==KITE:
		school.release(p)
		picked = -1
		return
	drag(p)
	var slot := picked
	picked = -1
	_host.wave_result = 0
	if slot==FREE:
		return
	var tap := pull.length()<28.
	_host.sound.point(p)
	_act = _host.clock
	match slot:
		SHOP:
			if not tap and pull.y> -51.:
				_words = "挑一根，往上提"
				return
			_street.flavour = _flavour
			_street.touch(SHOP,_act)
			sold = true
			_words = "冰棍儿，五毛一根"
		BIKE:
			if not tap and absf(pull.x)<41.:
				_words = "拨一下车铃"
				return
			_street.touch(BIKE,_act)
			_host.sound.world(&"pedal",_street.hammer.global_position)
			rang = true
			_words = "叮，楼上有人听见了"
		MAT:
			_street.touch(MAT,_act)
			_host.sound.world(&"bamboo",_street.plank.global_position)
			_words = "竹席里藏着风"
		SHEET:
			_cloth_at = _act
			_host.sound.flap(.91)
			_words = "风把床单吹起来了"
			if child and rang and sold and pull.y< -71.:
				climbing = _act
				_lift_gust = clampf(-pull.y/183.,.0,.85)
				_flight = Flight.new()
				_flight.begin(_host,_panel.to_global(Vector3(-.224,-.642+.16*_lift_gust,.063+.38*_lift_gust)))
				_host.sound.cue(&"fly_home")
				_host.sound.ripple(1.13)
	if school:
		match slot:
			SHOP: _words = "冰棍挑好了，再拨一下车铃"
			MAT:
				school.breeze()
				_words = "风转了，试试放风筝"
			BIKE, SHEET:
				school.launch(_flavour,sold or slot==SHEET,minf(1.,pull.length()/240.))
				_words = "看，鱼从晒衣绳上飞起来了"
	pull = Vector2.ZERO


func _climb(age: float) -> void:
	_flight.fly(age)
	_dye.set_shader_parameter("escape",smoothstep(.0,.28,age))
	if age>=Flight.DURATION:
		_street.hide()
		_host.finish()
	_host.hint("外婆，我回来了。" if age>3.72 else "")


func pose(dt: float) -> void:
	var t: float = _host.clock
	if _host.completed:
		return
	_dye.set_shader_parameter("clock",t)
	_panel.scale.y = lerpf(.026,1.,smoothstep(.12,.93,_lean)) if child else 1.
	_panel.visible = not child or _lean>.11
	var flutter := .36*sin(PI*clampf((t-_cloth_at)/1.68,0.,1.))
	if picked==SHEET:
		flutter += clampf(-pull.y/183.,-.32,.85)
	elif hover==SHEET:
		flutter += .11
	if climbing>=0.:
		flutter += _lift_gust*(1.-smoothstep(.0,.71,t-climbing))
		flutter += sin(PI*clampf((t-climbing)/1.42,0.,1.))*.51
	_dye.set_shader_parameter("gust",flutter)
	if climbing>=0.:
		_climb(t-climbing)
		return
	var tension := clampf(-pull.y/180.,-.11,.82)
	if picked==SHOP:
		_street.treats[_flavour].position += Vector3(.0,tension*.32,tension*.17)
	elif hover==SHOP:
		_street.treats[1].position.y += .046+.022*sin(t*7.)
	if picked==MAT:
		_street.plank.rotation.x -= clampf(pull.y/384.,-.07,.54)
	elif hover==MAT:
		_street.plank.rotation.x -= .065+.024*sin(t*5.)
	if picked==BIKE:
		_street.hammer.rotation.y += clampf(pull.x/95.,-.63,.63)
	elif hover==BIKE:
		_street.hammer.rotation.y += .19*sin(11.*t)
	if child:
		_lean = move_toward(_lean,float(sold and rang),dt*.79)
	var step := smoothstep(0.,1.,_lean)
	var drift := .018*sin(3.71*t)
	var eye := Vector3(-.43+gaze.x,1.284+drift+maxf(0.,gaze.y)*.83,6.68)
	var look := Vector3(-.013+gaze.x*1.094,1.421+gaze.y*1.19,.84)
	eye += Vector3(2.04,.14,-1.08)*step
	look += Vector3(2.73,.31,.0)*step
	_host.lens.look_at_from_position(_street.to_global(eye),_street.to_global(look))
	_host.lens.angle = 46.-4.*step
	_host.lens.force_update_transform()
	if school:
		school.pose(dt,eye,look)
	var paid: float = t-_street.bought
	_coin.visible = paid<.6
	if _coin.visible:
		var u := smoothstep(.0,.6,paid)
		var hand: Vector3 = _street.to_local(_host.lens.to_global(Vector3(-.15,-.207,-.61)))
		_coin.position = hand.lerp(Vector3(-1.674,1.076,.618),u)+Y*.291*sin(PI*u)
		_coin.rotation.y = u*TAU
	_host.immediate_hint = true
	if t-_act<1.23:
		_host.hint(_words)
	elif not child:
		var words := school.guide()
		if words.is_empty():
			words = "挑根冰棍，拨车铃放飞鱼风筝" if fposmod(t,12.)<6.2 else "摸竹席换风向，抖床单放飞一群鱼"
			if absf(gaze.x)>2.6 or gaze.y>1.8:
				words = "沿街看看，往回拖就到小店"
		_host.hint(words)
	elif not sold:
		_host.hint("想吃哪一根？",point(SHOP))
	elif not rang:
		_host.hint("让外婆听见你的车铃",point(BIKE))
	else:
		_host.hint("抖起那张晒暖的床单",point(SHEET))
