extends "res://shared/interior.gd"
const Portrait := preload("res://floors/home/grandmother.gd")
const Grip := preload("res://floors/home/grip.gd")
const Ocean := preload("res://cast/ocean.gd")
const Chime := preload("res://shared/knock.gd")
enum { GIVE, LISTEN, CATCH, LIFT, MEMORY, FOLD, CLOSED }
var phase := GIVE
var grandma := Portrait.new()
var hands: Array[Grip] = []
var cloth := ShaderMaterial.new()
var swimmers := Ocean.new()
var chime := Chime.new()
var beats: Array[float] = []
var since := 0.
var beat_count := 0
var flash := -10.
var held_corner := -1
var start := Vector2.ZERO
var distance := 0.
var departure := 0.
var crease := 0.
var high := 0.
var grip_force := 0.0
var a := Vector3.ZERO
var b := Vector3.ZERO
var lamp: OmniLight3D
var spin := Node3D.new()


func build() -> void:
	interior(12.45,3.54)
	lens.fov = 38.
	lens.position.y += .15
	lens.look_at(room.position+Vector3(0,1.042,0))
	sun.look_at(Vector3(.8,-.41,.48))
	environment.ambient_light_color = Color("efd8d6")
	environment.ambient_light_energy = .65
	contact.set_shader_parameter("influence",.55)
	await next_frame()
	await _cabinet()
	await next_frame()
	await _bedside()
	await next_frame()
	room.add_child(grandma)
	grandma.position = Vector3(.247,0,.79)
	grandma.build()
	for side in [-1.,1.]:
		await next_frame()
		var hand := Grip.new()
		room.add_child(hand)
		hand.build(side)
		hands.append(hand)
	lamp = fill_at(Vector3(-.4,1.75,1.72),Color("ffd9ae"),.71,2.5)
	await next_frame()
	add_child(chime)
	chime.prepare()
	await next_frame()
	var delivery := SubViewport.new()
	delivery.size = Vector2i(1600,900)
	delivery.transparent_bg = true
	delivery.disable_3d = true
	delivery.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(delivery)
	delivery.add_child(swimmers)
	swimmers.setup()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2.1,2.4)
	sheet.subdivide_depth=124
	sheet.subdivide_width=160
	cloth.shader = preload("res://floors/home/sheet.gdshader")
	cloth.set_shader_parameter("cotton",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	cloth.set_shader_parameter("fish",delivery.get_texture())
	var fabric := piece(room,sheet,Vector3.ZERO,cloth)
	fabric.extra_cull_margin = 4.
	_rhythm()


func rewind() -> void:
	phase = GIVE
	since = 0.
	beat_count = 0
	flash = -10.
	held_corner = -1
	distance = 0.
	departure = 0.
	crease = 0.
	high = 0.
	grip_force = 0.
	grandma.focus = Vector2.ZERO
	grandma.smile = .49
	grandma.inclination = Vector3.ZERO
	for hand in hands:
		hand.pressure = .78
	_rhythm()


func _rhythm() -> void:
	beats.clear()
	beats.append(.43)
	for interval in memory.get("rhythm",[.36,.42]):
		beats.append(beats[-1]+float(interval))
	beats.append(beats[-1]+.56)


func _cabinet() -> void:
	block(room,Vector3(.91,1.59,-.13),Vector3(2.67,3.33,.26),ECRU,"plaster")
	block(room,Vector3(-1.29,.32,-.126),Vector3(1.74,.64,.25),ECRU,"plaster")
	block(room,Vector3(-1.29,2.81,-.126),Vector3(1.74,.87,.25),ECRU,"plaster")
	block(room,Vector3(-2.41,1.55,-.126),Vector3(.52,3.31,.25),ECRU,"plaster")
	# Enclose the upper view when the sheet lifts over the camera.
	block(room,Vector3(0,2.902,2.2),Vector3(5.62,.143,4.68),Color("d1b693"),"plaster")
	for side in [-1.,1.]:
		block(room,Vector3(2.291*side,1.5,2.25),Vector3(.124,3.3,4.7),ECRU,"plaster")
	for line in 10:
		block(room,Vector3(0,2.821,.067+line*.446),Vector3(4.55,.028,.043),Color("c39e73"))
	block(room,Vector3(0,2.791,.041),Vector3(4.55,.083,.124),OAK)
	block(room,Vector3(0,2.734,.04),Vector3(4.55,.045,.071),ECRU)
	window(-1.29,1.74,.64,1.741,-1.)
	for i in 18:
		block(room,Vector3(-.338+.145*i,.409,.021),Vector3(.142,.85,.034),TEAL.lerp(WALNUT,.18+.096*sin(i*9.)))
	block(room,Vector3(.94,.875,.05),Vector3(2.74,.088,.1),WALNUT)
	await next_frame()
	plant(room,Vector3(-.850,.641,.199),.129,Flora.Species.ROSETTE,Flora.Form.INDIGO)
	await next_frame()
	plant(room,Vector3(-1.317,.641,.189),.107,Flora.Species.DAISY,Flora.Form.CLAY)
	await next_frame()
	await preload("res://floors/home/provisions.gd").new(self).cabinet()
	plant(room,Vector3(1.24,2.058,.303),.13,Flora.Species.SPIDER,Flora.Form.JADE)
	var frame := Vector3(-.086,1.756,.034)
	block(room,frame,Vector3(.433,.326,.046),WALNUT)
	block(room,frame+Z*.029,Vector3(.374,.275,.018),ECRU)
	block(room,frame+Z*.041,Vector3(.33,.225,.009),Color("73a3ac"))
	for i in 3:
		var fish := swimmer(i,.116 if i<2 else .08)
		fish.position = frame+Vector3(.016+.074*sin(i*4.3),.066-i*.066,.06)


func _bedside() -> void:
	await preload("res://floors/home/provisions.gd").new(self).furniture()


# Same position as the last of the three stitches on the folded hem.
func thread_point() -> Vector2:
	var near := a.lerp(b,.454)
	var far := grandma.position+grandma.grips[0].lerp(grandma.grips[1],.454)
	return at(room.position+far.lerp(near,.83)+Y*.008)


func _step(next: int) -> void:
	phase = next
	match next:
		LISTEN: sound.cue(&"listen")
		MEMORY: sound.cue(&"memory")
		CLOSED: sound.cue(&"fold")
	since = 0.
	held_corner = -1
	distance = 0.


func press(p: Vector2) -> void:
	if phase not in [GIVE,CATCH,LIFT,FOLD]:
		return
	var left := at(room.position+a)
	var right := at(room.position+b)
	if p.y < 338. and p.distance_to(left)>157. and p.distance_to(right)>157.:
		return
	held_corner = 0 if p.distance_to(left) < p.distance_to(right) else 1
	start = p
	sound.take()
	if phase==CATCH:
		flash = clock
		sound.ripple(1.19)
		phase = LIFT


func drag(p: Vector2) -> void:
	if held_corner<0:
		return
	if phase==FOLD and start.y-p.y>82. and absf(p.x-start.x)<162.:
		phase = LIFT
	if phase==FOLD:
		distance = clampf((p.x-start.x)*(1 if held_corner==0 else -1)/517.,0.,1.)
	else:
		distance = clampf((start.y-p.y)/177.,0.,1.)


func release(p: Vector2) -> void:
	if held_corner<0:
		return
	drag(p)
	if phase==FOLD and distance>.71:
		sound.flap(.25)
		_step(CLOSED)
	elif phase==GIVE and distance>.44:
		sound.flap(.82)
		_step(LISTEN)
	elif phase==LIFT and distance>.49:
		sound.flap(1.)
		sound.sing(.96)
		_step(MEMORY)
	else:
		cancel()


func cancel() -> void:
	distance = 0.
	held_corner = -1


func tick(dt: float) -> void:
	since += dt
	bay.pose(clock,.21)
	foliage.set_shader_parameter("weather",Vector2(clock,.28))
	spin.rotation.z = clock*6.91
	if phase==LISTEN and beat_count<beats.size() and since>=beats[beat_count]:
		flash = clock
		chime.hit(2,beat_count==beats.size()-1,.61 if beat_count==beats.size()-1 else 1.)
		beat_count+=1
	if phase==LISTEN and since>beats[-1]+.94:
		_step(CATCH)
	if phase==MEMORY and since>6.7:
		_step(FOLD)
	if phase==CLOSED and since>2.34 and not completed:
		finish()
	var pulse := exp(-maxf(clock-flash,0.)*6.)
	# A small anticipation, a downward beat, then a slower release. Each
	# answer on the far edge shares its time with the corresponding impact.
	var knuckle := 0.
	if phase == LISTEN:
		for instant in beats:
			var time := since-instant
			knuckle += .024*exp(-pow((time+.084)/.061,2))-.056*exp(-pow(time/.057,2))+.013*exp(-pow((time-.133)/.094,2))
	var youth := smoothstep(1.,2.26,since)*(1.-smoothstep(4.1,6.,since)) if phase==MEMORY else 0.
	var send := .46*exp(-pow((since-.59)/.5,2)) if phase==LISTEN else 0.
	if phase==CATCH:
		send = .25*pow(.5+.5*cos(since*3.65),2)
	var arch := .94*smoothstep(.04,1.37,since)*(1.-smoothstep(4.6,6.57,since)) if phase==MEMORY else 0.
	high = lerpf(high,send+arch+.064*pulse+.028*sin(clock*2.24)+.377*distance*(0. if phase==FOLD else 1.),1.-exp(-dt*7.8))
	var target := 1. if phase==CLOSED else (.77*distance if phase==FOLD else 0.)
	crease = lerpf(crease,target,1.-exp(-dt*(2.55 if phase==CLOSED else 10.)))
	var mid := Vector3(.192,1.137,1.449)
	var far_a := Vector3(-.212-.045*youth,1.102+high*.184+knuckle+.377*youth,1.248-.128*youth).lerp(mid-X*.126+Y*.035,crease)
	var far_b := Vector3(.707+.055*youth,1.134+high*.212+.379*youth-.023*grip_force,1.289-.169*youth).lerp(mid+X*.126+Y*.035,crease)
	a = Vector3(-.424,1.142+high*.218+.69*youth,2.469)
	b = Vector3(.432,1.15+high*.169+.65*youth,2.481)
	if phase!=FOLD:
		if held_corner==0:
			a.y+=.225*distance
		elif held_corner==1:
			b.y+=.225*distance
	a=a.lerp(mid-X*.126+Z*.164,crease)
	b=b.lerp(mid+X*.126+Z*.164,crease)
	var below := smoothstep(.51,1.81,since)*(1.-smoothstep(4.21,5.94,since)) if phase==MEMORY else 0.
	# Follow the approaching hands rather than extending the forearm to the bed.
	var lean := smoothstep(.0,.992,crease)
	var viewer := Vector3(0,1.52-.495*below,3.54-.726*below)
	var focus_at := Vector3(0.,1.042+1.435*below,0.)
	lens.position = room.position+viewer.lerp(Vector3(.122,1.461,2.356),lean)
	lens.look_at(room.position+focus_at.lerp(Vector3(.17,1.305,1.399),lean))
	lamp.light_energy=.42+.294*pulse+.36*youth
	lens.fov = lerpf(38.+15.*below,51.,lean)
	grandma.position.y = -.030*below
	grandma.position.z = .794+.029*below+.098*crease
	grip_force = lerpf(grip_force,distance,1.-exp(-dt*11.))
	var offer := smoothstep(.0,.37,send)+departure*.63
	cloth.set_shader_parameter("departure",departure)
	grandma.pose(clock,dt,far_a-grandma.position,far_b-grandma.position,pulse,youth,
		crease,grip_force,offer)
	for i in 2:
		var s := i*2.-1.
		var hand_end := Vector3(s*.815,.62,3.73).lerp(Vector3(.12+s*.5,.78,2.401),lean)
		var grasp := .81+(.155 if i==held_corner else 0.)+.026*sin(clock*2.1+i)
		hands[i].place(a if i==0 else b,hand_end,dt,grasp,youth,.14+.072*high)
	far_a = grandma.position+grandma.grips[0]
	far_b = grandma.position+grandma.grips[1]
	cloth.set_shader_parameter("near_left",a)
	cloth.set_shader_parameter("near_right",b)
	cloth.set_shader_parameter("far_left",far_a)
	cloth.set_shader_parameter("far_right",far_b)
	cloth.set_shader_parameter("high",high)
	cloth.set_shader_parameter("memory",youth)
	cloth.set_shader_parameter("clock",clock)
	cloth.set_shader_parameter("fold",crease)
	cloth.set_shader_parameter("glow",clampf(.093+high*.89+send*.46+pulse*.29,0.,1.))
	var drawn: Array = []
	for i in 3:
		var u := .107+.181*i+.38*(.5+.5*cos(clock*1.21-i*.35))
		drawn.append(Vector2(u*1600,418+85*sin(clock*2.7-i*.76)-i*63))
	swimmers.pose(clock,Vector2(-150+2340*smoothstep(.42,5.3,since),216),892.,-.33,youth,drawn,.17)
	var mark := at(room.position+a)+Vector2(39,-33)
	match phase:
		GIVE: hint("帮外婆抻一下，捏着床单往上抖",mark,Vector2(0,-167))
		LISTEN: hint("听，是你在楼梯间敲的那几下。" if memory.has("rhythm") else "听，外婆在床沿上敲了几下。")
		CATCH: hint("按住这头，接住外婆送来的浪",mark)
		LIFT: hint("一起，把海抖起来！",mark,Vector2(0,-194))
		MEMORY: hint("慢点儿，还有一条呢。")
		FOLD: hint("把左边的布角往右叠，叠到外婆手里",mark,Vector2(482,-27))
		CLOSED: hint("“到哪儿啦？”    “到家啦。”")
