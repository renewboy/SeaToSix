extends Node3D
## A school of paper goldfish on two reels tied to the clothesline.
## The bell pays out the line. The player can catch any bridle and fly it.
const Surface := preload("res://world/details/surface.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const REEL := Vector3(3.29,2.706,.952)
const BRIDLE := Vector3(0.,.076,.203)
const FLYERS := 9
const TINT := [Color("e84930"),Color("fbb82e"),Color("20b8af")]
const INK := [Color("902040"),Color("c94323"),Color("195680")]
const BOWS := [Vector3(0.,0.,0.),Vector3(-2.21,.81,-.24),Vector3(2.07,-.64,.11),
	Vector3(-3.67,-.86,-.37),Vector3(3.62,.74,-.51),Vector3(.96,1.36,-.5),
	Vector3(-1.35,-1.14,.3),Vector3(-4.27,1.28,-.46),Vector3(4.17,-1.03,-.52)]
const HIGH := 2.93
const LAND := 10.53
const END := 13.34
var _stage: Node
var flyers: Array[MeshInstance3D] = []
var _cords: Array[MeshInstance3D] = []
var _colours: Array[ShaderMaterial] = []
var _ties: Array[ShaderMaterial] = []
var _clock := 0.
var age := -1.
var flying := 0
var flavour := 0
var flight := 0
var selected := -1
var _near := -1
var _grab := Vector2.ZERO
var _pull := Vector2.ZERO
var _gust := 0.
var _base := 0.
var _direction := 1.
var _toss := -9.
var _heard := false
var _loop := 0.
var _lift := 0.
var _moving := -1
var _target := Vector3.ZERO
var _release := Vector3.ZERO
var _theme := 0


func _body(u: float, v: float) -> Vector3:
	var s := 2.*u-1.
	var width := .047+.31*pow(maxf(0.,sin(PI*v)),.63)*(1.11-.34*v)+.045*v
	return Vector3(s*width,.558-.916*v,.117*(1.-s*s)*sin(PI*v))


func _sail() -> ArrayMesh:
	var silk := Surface.new()
	# Laced paper over an arched spine. The wing roots and the upper
	# corners of the tail share the exact edge positions of the body.
	for j in 45:
		var v := j/44.
		for i in 31:
			var u := i/30.
			var p := _body(u,v)
			silk.vertex(p,Z,Color.WHITE,Vector2(u,v))
			if i*j>0:
				var k := silk.vertices.size()-1
				silk.quad(k-32,k-31,k,k-1)
	for s in [-1.,1.]:
		var side := float(s)
		for j in 17:
			var v := j/16.
			var root := _body(.5+.5*side,(15.+j)/44.)
			var edge := Vector3(side*(.36+.31*sqrt(v)),.248-.39*v-.085*sin(v*PI),-.128*v)
			for i in 10:
				var u := i/9.
				var p := root.lerp(edge,u)
				p.z += .057*sin(PI*u)+.013*cos(23.*v)*u
				silk.vertex(p,Z,Color.WHITE,Vector2(u,v),Vector2(1.,side))
				if i*j>0:
					var k := silk.vertices.size()-1
					silk.quad(k-11,k-10,k,k-1)
		for j in 15:
			var v := j/14.
			for i in 16:
				var u := i/15.
				var base := _body(.5+.5*side*u,1.)
				var end := Vector3(side*(.015+.485*u),-.53-.30*u-.04*sin(PI*u),-.12+.052*cos(PI*u))
				var p := base.lerp(end,v)
				p.z += .019*sin(23.*u)*v
				silk.vertex(p,Z,Color.WHITE,Vector2(u,v),Vector2(2.,side))
				if i*j>0:
					var k := silk.vertices.size()-1
					silk.quad(k-17,k-16,k,k-1)
		for j in 41:
			var v := j/40.
			var p := Vector3(side*(.50+.19*v),-.83-v*(.91+.131*side),-.172)
			for i in 2:
				silk.vertex(p+X*(i-.5)*.042,Z,Color.WHITE,Vector2(i,v),Vector2(3.,side))
			if j>0:
				var k := silk.vertices.size()-1
				silk.quad(k-3,k-2,k,k-1)
		silk.rod(_body(.5+.31*side,.34),BRIDLE,.0036,Color("ffe5a6"),7)
	silk.rod(_body(.5,.79),BRIDLE,.0036,Color("ffdd90"),7)
	for j in 32:
		silk.rod(_body(.5,j/32.)-Z*.008,_body(.5,(j+1)/32.)-Z*.008,.008,Color("c67f30"),8)
	return silk.bake()


func _line() -> ArrayMesh:
	var g := Surface.new()
	for j in 33:
		var v := j/32.
		for i in 6:
			var normal := X.rotated(Y,i*TAU/6.)
			g.vertex(normal*.0045+Y*v,normal,Color.WHITE,Vector2(i/6.,v))
			if j>0:
				var k := 6*j+i
				var other := 6*j+(i+1)%6
				g.quad(k-6,other-6,other,k)
	return g.bake()


func _pin(i: int) -> Vector3:
	return REEL+X*(.927 if i%2==0 else -.927)


func build(host: Node) -> void:
	_stage = host
	var spool := Craft.new()
	for i in 2:
		var pin := _pin(i)
		spool.disk(pin-Z*.036,Z,.086,.043,Color("ad5729"),32)
		spool.disk(pin,Z,.054,.088,Color("db4b32"),28)
		spool.disk(pin+Z*.082,Z,.082,.019,Color("e2ad58"),32)
		spool.ring(pin+Z*.102,Z,.063,.004,Color("9d502a"),TAU,0,28)
		spool.disk(pin+Z*.101,Z,.022,.023,Color("ac693c"),20)
	_stage.piece(self,spool.bake(),Vector3.ZERO,_stage.style("wood",Color.WHITE))
	var skin := _sail()
	var line := _line()
	for i in FLYERS:
		var paper := ShaderMaterial.new()
		paper.shader = preload("res://floors/summer/goldfish.gdshader")
		paper.set_shader_parameter("fibre",preload("res://materials/cotton_jersey_diff_1k.jpg"))
		paper.set_shader_parameter("phase",i*2.63)
		var fish: MeshInstance3D = _stage.piece(self,skin,REEL,paper)
		fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fish.extra_cull_margin = 1.3
		fish.hide()
		flyers.append(fish)
		_colours.append(paper)
		var thread := ShaderMaterial.new()
		thread.shader = preload("res://floors/summer/bridle.gdshader")
		thread.set_shader_parameter("phase",i*4.21)
		var string: MeshInstance3D = _stage.piece(self,line,_pin(i)+Z*.117,thread)
		string.extra_cull_margin = 16.
		string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		string.hide()
		_ties.append(thread)
		_cords.append(string)


func breeze() -> void:
	_direction *= -1.
	_gust = 1.


func launch(ice: int, full: bool, charge: float) -> void:
	if age>=0.:
		return
	age = .0
	flight += 1
	flavour = ice
	_theme = (flight-1)%3
	_direction = (1. if flight%2==1 else -1.)*signf(_direction)
	_gust = .0
	flying = FLYERS if full else 3
	_lift = clampf(charge,.0,1.)
	_toss = -9.
	_heard = false
	_moving = -1
	for i in FLYERS:
		var hue := (int([0,2,1,1,0,1,2,0,2][i])+ice)%3
		_colours[i].set_shader_parameter("paper",TINT[hue])
		_colours[i].set_shader_parameter("border",INK[hue])


func centre(i: int) -> Vector2:
	return _stage.at(flyers[i].global_position)


func _nearest(p: Vector2) -> int:
	if age<2.31 or age>LAND or not p.is_finite():
		return -1
	var best := INF
	var result := -1
	for i in flying:
		var fish := flyers[i]
		if not fish.visible:
			continue
		var size := centre(i).distance_to(_stage.at(fish.to_global(X*.58)))
		var d := p.distance_to(centre(i))/maxf(52.,size)
		if d<1. and d<best:
			best = d
			result = i
	return result


func survey(p: Vector2) -> void:
	_near = _nearest(p)


func press(p: Vector2) -> bool:
	var hit := _nearest(p)
	if hit<0:
		return false
	selected = hit
	_grab = p
	_pull = Vector2.ZERO
	_target = flyers[hit].position
	_stage.sound.point(p)
	_stage.sound.take()
	return true


func drag(p: Vector2) -> void:
	_pull = p-_grab
	_stage.wave_edge = p


func cancel() -> void:
	selected = -1
	_pull = Vector2.ZERO


func release(p: Vector2) -> void:
	drag(p)
	_toss = _clock
	_moving = selected
	_release = flyers[selected].position
	_loop = -1. if _pull.x<0. else 1.
	_lift = clampf(absf(_pull.y)/258.,.45,1.)
	if _pull.y>244.:
		age = LAND
	_stage.sound.point(p)
	_stage.sound.flap(.31+.44*_lift)
	_stage.wave_result = 1
	cancel()


func _float(i: int, u: float, gust: float) -> Vector3:
	var off: Vector3 = BOWS[i]
	var s := .77*u+i*.83
	var curve := sin(s)*.42
	var wave := .32*cos(.84*u+off.x*.73)
	var target := Vector3(2.71+.926*off.x,9.21+.83*off.y,off.z-.23)
	if _theme==1:
		target.y += .56-.15*absf(off.x)
	elif _theme==2:
		target.x += .37*off.y
		target.z += .22*sin(off.x*1.46-u)
	target.x += _base*(.84*sin(.72*u)+curve)+gust
	target.y += wave+.21*_lift+.19*curve
	target.z += .35*cos(.82*s)
	return target


func pose(dt: float, eye: Vector3, look: Vector3) -> void:
	if age<0.:
		return
	_clock += dt
	if selected<0:
		age += dt
	_base = lerpf(_base,_direction,1.-exp(-dt*1.99))
	_gust = move_toward(_gust,.0,.38*dt)
	var swell := smoothstep(.04,HIGH,age)*(1.-smoothstep(LAND,END,age))
	var gust := _base*_gust*.48
	var camera: Camera3D = _stage.lens
	var viewer := eye.lerp(Vector3(2.99,9.63+.19*_lift,6.68),swell)
	var aim := look.lerp(Vector3(2.82+.33*_base*sin(.72*age),9.06,-.32),swell)
	aim.y+=.73*sin(PI*swell)
	camera.look_at_from_position(to_global(viewer),to_global(aim))
	camera.angle = lerpf(46.,47.4,swell)+6.2*sin(PI*swell)
	camera.force_update_transform()
	for i in flying:
		var fish := flyers[i]
		var up := smoothstep(.077*i,HIGH+.028*i,age)
		var down := 1.-smoothstep(LAND+.036*i,END,age)
		var deployed := up*down
		var point := _pin(i)+Z*.25
		var sky := _float(i,age,gust)
		point = point.lerp(sky,deployed)
		point.y += .091*sin(PI*deployed)
		point.z += .143*sin(PI*deployed)
		var elapsed := _clock-_toss
		if i==_moving and elapsed<2.2:
			var loop := smoothstep(.0,2.2,elapsed)
			point = _release.lerp(point,loop)
			point.x += _loop*.98*sin(TAU*loop)
			point.y += .93*_lift*sin(PI*loop)
			point.z += sin(PI*loop)*.47
		if selected==i:
			var delta := _pull*Vector2(.0058,-.0058)
			var goal := _target+Vector3(delta.x,delta.y,.0)
			goal.x = clampf(goal.x,-1.12,6.71)
			goal.y = clampf(goal.y,6.23,10.33)
			point = goal
		fish.position = point
		var roll := -.34*_base*cos(.72*age+.63*i)+.23*sin(_clock*1.72+i)
		if _moving==i and elapsed<2.2:
			roll += TAU*_loop*smoothstep(.0,2.2,elapsed)
		if i==selected:
			roll = -.53*clampf(_pull.x/256.,-1.,1.)
		fish.rotation = Vector3(.13+.19*cos(.86*_clock+i),-.22+.34*sin(age+i),roll)
		var radius := 1.38 if i==0 else .69+.207*absf(sin(i*1.375))
		fish.scale = Vector3(.95+.154*sin(i*1.91),1.+.098*cos(i*1.13),1.)*radius*maxf(.001,smoothstep(.0,.34,deployed))
		fish.visible = deployed>.002
		_cords[i].visible = fish.visible
		_colours[i].set_shader_parameter("clock",_clock)
		_colours[i].set_shader_parameter("wind",.46+.36*_gust+.18*float(i==selected))
		_colours[i].set_shader_parameter("glint",float(i==_near or i==selected))
		_ties[i].set_shader_parameter("clock",_clock)
		_ties[i].set_shader_parameter("span",fish.transform*BRIDLE-_cords[i].position)
		_ties[i].set_shader_parameter("tight",float(i==selected))
	if age>1.88 and not _heard:
		_heard = true
		_stage.sound.point(centre(0))
		_stage.sound.flap(.46 if flying==FLYERS else .27)
	if age>=END:
		age = -1.
		flying = 0
		_near = -1


func guide() -> String:
	if selected>=0:
		return "左右牵线，松手翻个身。往下拉可以收线"
	if age>2.3 and age<LAND:
		return "抓住一条鱼风筝，带它飞一圈"
	if age>=LAND:
		return "再挑一根冰棍，换种颜色飞"
	return ""
