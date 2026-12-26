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
var welcome := -1.
var draped := Vector3.ZERO
var final_corner := Vector3.ZERO


const Provisions := preload("res://floors/home/provisions.gd")
const Harbour := preload("res://world/horizon/harbour.gd")
const Forms := preload("res://world/horizon/forms.gd")
const Speech := preload("res://floors/home/syllables.gd")
const Mending := preload("res://floors/home/mending.gd")
const THREAD := Vector2(.648,.659)
const LIFT_PERIOD := 3.36
const WHALE_THRESHOLD := .68

var carrier: Node3D
var flags: Node3D
var caustics := ShaderMaterial.new()
var reflections: MeshInstance3D
var skiff: MeshInstance3D
var sails := ShaderMaterial.new()
var red_at := Vector2.ZERO
var gift := -1.
var throwing := 0.
var cast_at := -10.
var force := 0.
var matched := false
var ripple_side := 0.
var tide := 0.
var waiting := false
var rested_since := 0.
var watch_lift := 0.
var sweep := Vector4.ZERO
var reprise := 0
var dive := 0.
var taut := 0.
var cabinet: Provisions
var mend := Mending.new()
var dream := 0.
var stitch := 0.
var escort := 0.
var guiding := false
var joined := false
var tug := 0.
var retry := 0.
var last_pull := 0.
var catch_time := -1.
var stitch_mark := Vector2.ZERO
var reach_fish := Vector2.ZERO


# Called as the camera hands control to the player. The clock for the room
# can already be running while the fifth-floor drawing is in the frame.
func invite() -> void:
	welcome = 0.
	gift = 0.
	tick(0.)


func _little_boat() -> void:
	var timber := Forms.new()
	var harbour := Harbour.new()
	harbour._craft(timber)
	harbour.free()
	sails.shader = preload("res://floors/supper/sail.gdshader")
	skiff = timber.body(sails)
	room.add_child(skiff)
	skiff.hide()


func _light() -> void:
	var plane := QuadMesh.new()
	plane.size = Vector2(2,2)
	caustics.shader = preload("res://floors/home/reflection.gdshader")
	caustics.render_priority = -116
	caustics.set_shader_parameter("floor_origin",room.position)
	reflections = piece(lens,plane,Vector3.ZERO,caustics)
	reflections.extra_cull_margin = 100.
	reflections.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflections.hide()


func build() -> void:
	interior(12.45,3.54)
	lens.angle = 38.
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
	chime.prepare(true)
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
	room.add_child(mend)
	mend.build()
	_rhythm()


func rewind() -> void:
	welcome = -1.
	gift = 0. if memory.has("watermelon") else -1.
	chime.silence()
	cast_at = -10.
	force = 0.
	throwing = 0.
	matched = false
	reprise = 0
	waiting = false
	rested_since = 0.
	watch_lift = 0.
	tide = 0.
	sweep = Vector4.ZERO
	grandma.cover = 0.
	_reset_dream()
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
	for i in 14:
		block(room,Vector3(0,-.031,.158+i*.314),Vector3(4.535,.062,.313),WALNUT.lerp(OAK,.26+.14*sin(i*4.317)))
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
	cabinet = Provisions.new(self)
	await cabinet.cabinet()
	plant(room,Vector3(1.24,2.058,.303),.13,Flora.Species.SPIDER,Flora.Form.JADE)
	var frame := Vector3(-.086,1.756,.034)
	block(room,frame,Vector3(.433,.326,.046),WALNUT)
	block(room,frame+Z*.029,Vector3(.374,.275,.018),ECRU)
	block(room,frame+Z*.041,Vector3(.33,.225,.009),Color("73a3ac"))
	for i in 3:
		var fish := swimmer(i,.116 if i<2 else .08)
		fish.position = frame+Vector3(.016+.074*sin(i*4.3),.066-i*.066,.06)


func _bedside() -> void:
	await cabinet.furniture()
	await next_frame()
	carrier = cabinet.bring_melon()
	flags = cabinet.summer_flags()
	await next_frame()
	_little_boat()
	_light()


# Both the keel of the little boat and the red repair follow the actual
# surface, including the gathered fabric and final turned edge.
func cloth_at(uv: Vector2) -> Vector3:
	var u := uv.x
	var t := uv.y
	var p := draped.lerp(final_corner,u).lerp(a.lerp(b,u),t)
	var span := sin(PI*u)
	var arch := sin(PI*t)
	var weight := 1.-crease
	var flat := grandma.sewing*(1.-smoothstep(.22,.54,t))
	p.x += dive*(u-.5)*.68*arch*(1.-flat)
	var corner := uv.min(Vector2.ONE-uv)
	var angle := atan2(corner.y+.0001,corner.x+.0001)
	var reach := corner.length()
	var bite := arch*.057+span*.059+.008*sin(12.*angle+reach*16.)*exp(-9.*reach)*smoothstep(0.,.038,reach)
	var soften := 1.-flat*.93
	var slack := .016*sin(27.*u+3.*t+1.8*clock)+.004*sin(64.*u-7.*t-clock)
	var ripple := .017*sin(21.*t-2.4*clock+4.*u)+.019*cos(10.*u-2.*t+clock)
	var gather := sin(36.*u+9.*t+2.*sin(t*5.+u*7.))*.018
	p.y += weight*(arch*(high*(.38+.053*cos(7.*u)*(1.-taut)*soften)+slack*soften*(1.-taut))-bite*(1.-taut)+span*(ripple+gather)*soften*(1.-taut))
	p.x += weight*arch*soften*(.035*sin(clock+5.*t)+.025*sin(t*7.))
	p.z += weight*span*soften*(.03*cos(clock*1.6+5.*u)+.019*sin(14.*u+3.*t))
	p.y += weight*arch*(1.-.88*taut)*(sweep.y*exp(-pow((t-sweep.x)*5.,2))+sweep.w*exp(-pow((t-sweep.z)*6.,2)))
	var roll := smoothstep(.32,1.,crease)
	p.x += crease*(.5-absf(u-.5))*.012+.003*roll*sin(4.*PI*u)
	p.z += .003*roll*sin(4.*PI*t)
	p.y += roll*(.003*(cos(6.*PI*u)+cos(4.*PI*t)-2.)+.027*arch)+.009*crease*span
	p.y += smoothstep(0.,.024,reach)*(1.-smoothstep(.024,.14,reach))*.007*sin(7.*angle)
	p.y = maxf(p.y,.8)
	return p


func thread_point() -> Vector2:
	return at(room.position+cloth_at(THREAD))


func _step(next: int) -> void:
	phase = next
	match next:
		LISTEN: sound.cue(&"listen")
		MEMORY:
			_reset_dream()
			sound.cue(&"memory")
		FOLD: rested_since = clock
		CLOSED:
			sound.cue(&"fold")
			cast_at = -10.
			force = 0.
			matched = false
	since = 0.
	held_corner = -1
	throwing = 0.
	distance = 0.


func water_step() -> int:
	return phase*100+reprise+int(joined)


func carrying_water() -> bool:
	return held_corner>=0 or guiding


func _reset_dream() -> void:
	dream = 0.
	joined = false
	guiding = false
	stitch = 0.
	escort = 0.
	tug = 0.
	retry = 0.
	last_pull = 0.
	catch_time = -1.
	grandma.sewing = 0.
	grandma.draw_thread = 0.


func _sew(dt: float) -> void:
	# The voice keeps its own clock. A finger can hold the memory still
	# without replaying syllables or stopping the room's breathing.
	retry = maxf(0.,retry-dt)
	if not guiding and retry<=0.:
		dream += dt*(1.83 if joined and dream<3.31 else 1.)
	var elapsed := maxf(dream,3.31) if joined else dream
	if guiding:
		elapsed = lerpf(dream,maxf(3.64,dream+.25),tug)
	var ease := 1.-exp(-dt*14.)
	var sewing_goal := smoothstep(1.67,3.24,elapsed)
	stitch = move_toward(stitch,sewing_goal,2.65*dt)
	escort = lerpf(escort,smoothstep(3.3,4.17,elapsed),ease)
	grandma.sewing = smoothstep(1.29,1.89,dream)*(1.-smoothstep(.01,.42,escort))
	grandma.draw_thread = .5-.5*cos(stitch*TAU*3.)
	if guiding and tug>.04 and stitch-last_pull>.28:
		last_pull = stitch
		sound.take()
	elif stitch<last_pull-.19:
		last_pull = stitch
	if not guiding and dream>=3.31 and catch_time<0.:
		catch_time = clock
		sound.point(stitch_mark)
		sound.flap(.23)
	if dream>6.7:
		_step(FOLD)
		grandma.sewing = 0.


func _start_guiding(p: Vector2) -> void:
	if guiding or joined or dream<1.45 or dream>4.24:
		return
	var hit := reach_fish.distance_to(p)<113.
	if mend.visible:
		var eye := at(room.position+mend.tip)
		var strand := Geometry2D.get_closest_point_to_segment(p,eye,stitch_mark)
		hit = hit or strand.distance_to(p)<101.
	if not hit:
		return
	guiding = true
	start = p
	tug = 0.
	retry = 0.
	last_pull = stitch
	sound.take()


func press(p: Vector2) -> void:
	if phase==MEMORY:
		_start_guiding(p)
		return
	if held_corner>=0 or phase not in [GIVE,CATCH,LIFT,FOLD]:
		return
	var left := at(room.position+a)
	var right := at(room.position+b)
	# Include the hem and the cloth below the fingers. Leave the window,
	# Grandma's face and the furniture free of accidental catches.
	var on_hem := Geometry2D.get_closest_point_to_segment(p,left,right)
	var on_sheet := Geometry2D.is_point_in_polygon(p,PackedVector2Array([left,
			at(room.position+draped),at(room.position+final_corner),right]))
	var beside_gift := gift>=0. and gift<6.43 and p.distance_to(at(room.position+Vector3(-.424,1.142,2.469)))<177.
	var on_knot := phase==FOLD and p.distance_to(thread_point())<83.
	if not on_sheet and not beside_gift and not on_knot and on_hem.distance_to(p)>169.:
		return
	held_corner = 0 if p.distance_to(left)<p.distance_to(right) else 1
	if phase==GIVE:
		if welcome>=0.:
			sound.hush()
		welcome = -1.
		gift = 8.6 if carrier.visible else -1.
	start = p
	sound.take()
	if phase==CATCH:
		flash = clock
		sound.ripple(1.19)
		phase = LIFT


func drag(p: Vector2) -> void:
	if guiding:
		var stretch := (p-start).dot(Vector2(.888,-.46))
		tug = clampf(stretch/292.,0.,1.)
		return
	if held_corner<0:
		return
	var dy := start.y-p.y
	var dx := (p.x-start.x)*(1. if held_corner==0 else -1.)
	if phase==FOLD:
		# Direction is re-evaluated every frame, so a turn or retreat is
		# always possible without committing the gesture.
		throwing = clampf((dy-.54*maxf(dx,0.))/186.,0.,1.)
		distance = clampf((dx-.65*maxf(dy,0.))/517.,0.,1.)
	else:
		distance = clampf(dy/177.,0.,1.)


func _offer() -> float:
	# A small inhale at the opposite corner. The crest is also the window
	# in which the two travelling waves meet in the middle of the room.
	var age := fposmod(since,LIFT_PERIOD)
	return smoothstep(.32,1.14,age)*(1.-smoothstep(1.48,2.13,age))


func release(p: Vector2) -> void:
	if guiding:
		drag(p)
		if tug>.73:
			guiding = false
			joined = true
			sound.ripple(1.18)
		else:
			cancel()
		return
	if held_corner<0:
		return
	drag(p)
	if phase==FOLD and start.distance_to(p)<17. and p.distance_to(thread_point())<83. and clock-cast_at>3.72:
		sound.flap(.66)
		sound.sing(.96)
		_step(MEMORY)
	elif phase==FOLD and distance>.71:
		sound.flap(.25)
		_step(CLOSED)
	elif phase==FOLD and throwing>.17 and throwing>distance:
		force = throwing
		ripple_side = float(held_corner)
		matched = _offer()>.69
		cast_at = clock
		reprise += 1
		sound.flap(.26+.74*force)
		if matched:
			sound.cue(&"home_tide")
		if force>=WHALE_THRESHOLD:
			sound.cue(&"home_swell")
		else:
			sound.cue(&"skiff")
		cancel()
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
	if guiding:
		guiding = false
		retry = 1.4
		tug = 0.
		return
	distance = 0.
	throwing = 0.
	held_corner = -1
	if phase==LIFT:
		phase = CATCH


func _speech(t: float, levels: Array) -> float:
	if t<0.:
		return 0.
	var frame := t*25.+1.5
	var i := floori(frame)
	if i>=levels.size()-1:
		return 0.
	return lerpf(levels[i],levels[i+1],frame-i)*.01


func _dialogue(dt: float) -> void:
	grandma.voice = 0.
	grandma.wave = 0.
	grandma.glance = 0.
	grandma.beckon = 0.
	if phase==GIVE and welcome>=0.:
		var prev := welcome
		welcome += dt
		gift = welcome
		if prev<.31 and welcome>=.31:
			sound.cue(&"two_melons")
		if prev<2.96 and welcome>=2.96:
			sound.cue(&"both")
		if prev<4.42 and welcome>=4.42:
			sound.point(Vector2(275,720))
			sound.cue(&"melon")
		if prev<6.08 and welcome>=6.08:
			sound.cue(&"welcome")
		grandma.glance = smoothstep(.4,1.97,welcome)*(1.-smoothstep(2.16,3.12,welcome))
		grandma.beckon = smoothstep(2.51,3.46,welcome)*(1.-smoothstep(7.1,8.31,welcome))
		grandma.voice = _speech(welcome-2.96,Speech.BOTH)+_speech(welcome-6.08,Speech.WELCOME)
	elif phase==MEMORY:
		if since-dt<2.75 and since>=2.75:
			sound.cue(&"wait_fish")
		grandma.voice = _speech(since-2.75,Speech.WAIT_FISH)
	elif phase==CLOSED:
		if since-dt<.62 and since>=.62:
			sound.cue(&"where")
		if since-dt<1.42 and since>=1.42:
			sound.cue(&"home_touch")
		if since-dt<2.12 and since>=2.12:
			sound.cue(&"arrived")
		grandma.voice = _speech(since-.62,Speech.WHERE)
		grandma.beckon = smoothstep(1.67,2.49,since)*(1.-smoothstep(5.,7.,since))


func _greeting() -> Vector3:
	# The bag is tied at the measured grip point. Carry it by its knot, set
	# it down on the left side of the bed, then reach for the hem.
	var put := smoothstep(3.05,4.42,gift)
	var show := smoothstep(.0,.81,gift)*(1.-put)
	var reach := smoothstep(4.52,5.66,gift)
	var accent := .024*sin(clock*3.01)*(1.-put)
	carrier.position = Vector3(-.164,1.397+.059*show+accent,2.686).lerp(Vector3(-.764,1.158,2.057),put)
	carrier.rotation = Vector3(.342+.12*show,.28+.19*sin(clock*1.49),-.068+.071*sin(clock*3.24))*(1.-put)
	carrier.visible = gift>=0.
	if gift<0. or reach>=1.:
		return a
	return carrier.position.lerp(a,reach)+Vector3(0,.14,.12)*sin(PI*reach)


func _skiff(age: float, opacity: float) -> void:
	skiff.visible = opacity>.001
	if not skiff.visible:
		return
	var u := smoothstep(.0,2.9,age)
	var along := lerpf(.17,.84,u)
	if ripple_side>.5:
		along = 1.-along
	var uv := Vector2(along,.69-.35*u+.025*sin(3.17*age))
	var slope := cloth_at(uv+Vector2(.022,0))-cloth_at(uv-Vector2(.022,0))
	skiff.position = cloth_at(uv)
	skiff.rotation = Vector3(.09*sin(3.7*clock),.14+PI*ripple_side,.43*clampf(atan2(slope.y,slope.x),-.58,.58))
	skiff.scale = Vector3.ONE*(.029+.02*force)*maxf(.001,opacity)
	sails.set_shader_parameter("clock",clock)
	sails.set_shader_parameter("raised",opacity)


func _water_light(youth: float) -> void:
	var shimmer := clampf(.43*youth+.61*tide,.0,1.)
	cabinet.childhood(youth)
	flags.visible = youth>.001
	flags.scale.y = maxf(.001,smoothstep(.07,.95,youth))
	for flag in flags.get_children():
		if flag.get_index()>0:
			flag.rotation.x = .26+.22*sin(2.3*clock+flag.get_index()*.5)
	reflections.visible = shimmer>.001
	caustics.set_shader_parameter("clock",clock)
	caustics.set_shader_parameter("swell",shimmer)
	sun.light_energy = 1.42-.91*shimmer
	sun.light_color = Color("ffddac").lerp(Color("afe1ff"),shimmer)
	environment.ambient_light_color = Color("efd8d6").lerp(Color("91cadd"),shimmer)


func _fish(youth: float, age: float, show: float) -> void:
	var drawn: Array = []
	var scale_fish := 1.37+.5*youth+.51*float(phase==LISTEN or phase==CATCH)
	swimmers.scale = Vector2.ONE*scale_fish
	var fold := smoothstep(.17,.79,crease)
	var early := phase==LISTEN
	var trust: float = tide_state.trust if tide_state else 0.
	for i in 3:
		var lag: float = [.0,.13,.52][i]
		var fish := Vector2(.107+.181*i+.38*(.5+.5*cos(clock*1.21-i*.35)),.47+.085*sin(clock*2.7-i*.76)-i*.068)
		if early:
			var arrive := smoothstep(.0,.86,since-lag)
			fish = Vector2(.58+.11*i,.83).lerp(Vector2(.23+.15*i,.145),arrive)
			if i==2:
				var caught := smoothstep(beats[-1],beats[-1]+.64,since)
				fish = Vector2(.168,.308-.094*sin(PI*caught)).lerp(Vector2(.517,.154),caught)
				if since<beats[-1]:
					continue
		elif phase in [CATCH,LIFT]:
			var arc := fposmod(since,3.04)
			var t := 1. if phase==LIFT else smoothstep(lag,1.52+lag,arc)*(1.-smoothstep(2.14,3.04,arc))
			fish = Vector2(.23+.15*i,.145).lerp(Vector2(.17+.167*i,.82),t)
			fish.x += .067*sin(4.*arc-lag)
		elif phase==MEMORY:
			var run := smoothstep(.15+lag,1.72+lag,dream)
			fish = Vector2(.29+.134*i,.76).lerp(Vector2(.45+.126*i,.136+.08*i),run)
			if i==2:
				var lagging := Mending.BODY.lerp(Vector2(.558+.042*trust,.452),escort)
				lagging.y += .051*sin(PI*escort)
				fish = fish.lerp(lagging,smoothstep(.77,1.81,dream))
			else:
				fish = fish.lerp(Vector2(.659+.116*i,.46),smoothstep(1.83+lag,3.06+lag,dream))
				fish.y += .031*sin(3.13*clock-i)
			fish.y -= .22*smoothstep(4.41,6.3,dream)
		elif phase==FOLD and show>0.:
			var roll := smoothstep(lag,2.53+lag,age)
			var u := lerpf(.15,.84,roll) if ripple_side<.5 else lerpf(.84,.15,roll)
			fish = fish.lerp(Vector2(u,.52+.18*sin(5.91*roll+i*.52)),show)
		if tide_state and phase!=LISTEN:
			var drift: Vector2 = tide_state.swim(i)
			var anchored := grandma.sewing if i==2 else 0.
			fish += drift/Vector2(1600,900)*(1.-anchored)
		if fold<.998:
			fish = fish.lerp(Vector2(.35+.122*i,.682),fold)
			drawn.append(fish*Vector2(1600,900)/scale_fish)
		if i==2:
			red_at = fish
	var whale := show if force>=WHALE_THRESHOLD else 0.
	var nose := Vector2(-150.+2340.*smoothstep(.42,5.3,dream),216.)
	if phase==FOLD:
		nose = Vector2(-52.+2710.*smoothstep(.06,3.72,age),648.+31.*sin(3.14*age))
	swimmers.pose(clock,nose/scale_fish,(892.+120.*whale)/scale_fish,-.33+.67*whale,maxf(youth,whale),drawn,.17)


func _hint() -> void:
	var mark := at(room.position+(b if held_corner==1 else a))+Vector2(-39. if held_corner==1 else 39.,-33.)
	match phase:
		GIVE:
			if welcome>=0. and welcome<2.87:
				hint("“外婆，我也买了半个！”")
			elif welcome>=2.87 and welcome<5.81:
				hint("“瞧，咱俩想到一块儿去了。”")
			elif welcome>=5.81 and welcome<8.87:
				hint("“正好，来帮外婆抻一下。”")
			else:
				hint("帮外婆抻一下，捏着床单往上抖",mark,Vector2(0,-167))
		LISTEN: hint("听，是你在楼梯间敲的那几下。" if memory.has("rhythm") else "听，外婆在床沿上敲了几下。")
		CATCH: hint("按住这头，接住外婆送来的浪",mark)
		LIFT: hint("一起，把海抖起来！",mark,Vector2(0,-194))
		MEMORY:
			var target := reach_fish if escort>.1 else stitch_mark
			var guide := Vector2(259,-134) if not joined and dream>=1.45 and dream<4.24 else Vector2.ZERO
			if since>2.64 and since<5.53:
				hint("“慢点儿，还有一条呢。”",target if guide!=Vector2.ZERO else Vector2.ZERO,guide)
			elif guide!=Vector2.ZERO:
				hint("牵住红线，帮外婆补好小鱼的尾巴" if stitch<.86 else "往这头拉，接小红鱼回来",target,guide)
			elif dream>4.24:
				hint("外婆多抖了一下，小红鱼追上来了。")
			else:
				hint("")
		FOLD:
			var again := fposmod(since,14.)
			if distance>.05 or (again>7.3 and throwing<.05):
				var side := -1. if held_corner==1 else 1.
				hint("横着收拢布角，和外婆一起叠好",mark,Vector2(452.*side,-19.))
			elif throwing>.0:
				hint("松手，和外婆一起抖！" if _offer()>.69 else "松手，把浪送过去")
			elif again>5.04 and clock-cast_at>3.72 and held_corner<0:
				hint("再碰一下红线，回到小时候",thread_point())
			elif again<3.65:
				hint("还想玩吗？轻轻抖，或是高高抖起来",Vector2.ZERO if reprise==0 else mark,Vector2(0,-128))
			else:
				hint("看外婆的手，和她一起抖",mark,Vector2(0,-187))
		CLOSED:
			if since<.51:
				hint("")
			elif since<2.12:
				hint("“到哪儿啦？”")
			else:
				hint("“到家啦。”")


func tick(dt: float) -> void:
	since += dt
	_dialogue(dt)
	bay.pose(clock,.21)
	foliage.set_shader_parameter("weather",Vector2(clock,.28))
	spin.rotation.z = clock*6.91
	if phase==LISTEN and beat_count<beats.size() and since>=beats[beat_count]:
		flash = clock
		chime.knuckle(beat_count==beats.size()-1)
		beat_count+=1
	if phase==LISTEN and since>beats[-1]+.94:
		_step(CATCH)
	if phase==MEMORY:
		_sew(dt)
	if phase==CLOSED and since>3.51 and not completed:
		finish()
	var pulse := exp(-maxf(clock-flash,0.)*6.)
	# A small anticipation, a downward beat, then a slower release. Each
	# answer on the far edge shares its time with the corresponding impact.
	var knuckle := 0.
	var impact := 0.
	if phase == LISTEN:
		for instant in beats:
			var time := since-instant
			knuckle += .024*exp(-pow((time+.084)/.061,2))+.013*exp(-pow((time-.133)/.094,2))
			impact = maxf(impact,smoothstep(-.083,.0,time)*(1.-smoothstep(.016,.118,time)))
		if flash==clock:
			impact = 1.
	var youth := smoothstep(1.,2.26,dream)*(1.-smoothstep(4.1,6.,dream)) if phase==MEMORY else 0.
	dive = youth
	var age := clock-cast_at
	var life := 3.72 if force>=WHALE_THRESHOLD else 2.94
	var show := smoothstep(.04,.34,age)*(1.-smoothstep(life-.59,life,age))*(1.-smoothstep(.0,.67,crease))
	taut = show*(.48+.49*force)
	var reply := _offer()*(1.-smoothstep(.0,.42,crease)) if phase==FOLD else 0.
	var catch_up := exp(-pow((clock-catch_time-.17)/.21,2)) if phase==MEMORY and catch_time>=0. else 0.
	var power: float = tide_state.energy if tide_state else .45
	var echo := exp(-pow((age-.89)/.31,2)) if phase==FOLD else 0.
	var shake := throwing if phase==FOLD else distance
	tide = lerpf(tide,show if matched else 0.,1.-exp(-dt*4.6))
	if phase==FOLD and held_corner>=0:
		rested_since = clock
	if phase==FOLD and clock-rested_since>5.8 and age>5.8 and held_corner<0:
		if not waiting:
			waiting = true
			sound.cue(&"home_shell")
	else:
		waiting = false
	sweep = Vector4(-2.,0.,-2.,0.)
	if phase==FOLD and age<2.36:
		sweep = Vector4(1.-age*1.18,force*.218,(age-.75)*.99,force*.165)
	elif phase==CATCH:
		sweep = Vector4((fposmod(since,3.04)-.12)*.71,.155,0.,0.)
	elif phase==MEMORY:
		sweep = Vector4(.09+.58*escort,(.139+.043*power)*sin(PI*escort),0.,0.)
	elif phase==LISTEN:
		sweep = Vector4(1.-since*1.55,.157,(since-beats[-1])*1.24,.12)
	var send := .46*exp(-pow((since-.59)/.5,2)) if phase==LISTEN else 0.
	if phase==CATCH:
		send = .31*exp(-pow((fposmod(since,3.04)-.39)/.39,2))
	send += reply*.141+echo*.33*force+catch_up*(.151+.061*power)
	var arch := .94*smoothstep(.04,1.37,dream)*(1.-smoothstep(4.6,6.57,dream)) if phase==MEMORY else 0.
	high = lerpf(high,send+arch+.064*pulse+.028*sin(clock*2.24)+.377*shake+show*force*.59,1.-exp(-dt*7.8))
	var target := 1. if phase==CLOSED else (.77*distance if phase==FOLD else 0.)
	crease = lerpf(crease,target,1.-exp(-dt*(2.55 if phase==CLOSED else 10.)))
	if phase==CLOSED:
		# A quick flick can release before any drag frame was painted. Let
		# the cloth settle before the palm arrives, even on that first frame.
		crease = maxf(crease,smoothstep(.15,1.17,since))
	var mid := Vector3(.192,1.137,1.409)
	var far_a := Vector3(-.212-.045*youth,1.102+high*.184+knuckle+.377*youth,1.248-.128*youth).lerp(mid-X*.126+Y*.035,crease)
	var far_b := Vector3(.707+.055*youth,1.134+high*.212+.379*youth-.023*grip_force,1.289-.169*youth).lerp(mid+X*.126+Y*.035,crease)
	var call := smoothstep(5.36,6.06,welcome)*(1.-smoothstep(7.56,8.16,welcome))
	var beckon := call*(.5+.5*sin((welcome-5.63)*6.23))
	grandma.wave = beckon
	far_a += Vector3(.059*beckon,.121*call+.079*beckon+.111*reply+.136*catch_up,.119*call-.086*beckon)
	far_b += Y*(.074*reply+.052*call)
	var draw := grandma.draw_thread
	far_a += Vector3(.053-.082*draw,.044+.057*draw,.086-.059*draw)*grandma.sewing
	far_b.y += .061*youth
	far_a.y = lerpf(far_a.y,1.0523,impact)
	a = Vector3(-.424,1.142+high*.218+.415*youth,2.469-.416*youth)
	b = Vector3(.432,1.15+high*.169+.425*youth,2.481-.394*youth)
	if gift>=0. and gift<6.43:
		a.y = lerpf(.866,a.y,smoothstep(5.61,6.43,gift))
		b.y = lerpf(1.055,b.y,smoothstep(4.93,6.32,gift))
	if held_corner>=0:
		if held_corner==0:
			a.y+=.225*shake
		elif held_corner==1:
			b.y+=.225*shake
	a=a.lerp(mid-X*.126+Z*.164,crease)
	b=b.lerp(mid+X*.126+Z*.164,crease)
	grandma.cover = smoothstep(.49,1.42,since) if phase==CLOSED else 0.
	var hold := grandma.cover
	# A shared settling motion keeps both wrists and the fabric in contact.
	var rest_delta := Vector3(.001*sin(clock*2.1),-.004+.0018*sin(clock*1.62),.001*cos(clock*1.62))*hold
	a+=rest_delta
	grandma.resting_wrist = a+Vector3(-.12707,.07728,-.07036)
	var below := smoothstep(.51,1.81,dream)*(1.-smoothstep(4.21,5.94,dream)) if phase==MEMORY else 0.
	# Follow the approaching hands rather than extending the forearm to the bed.
	var lean := smoothstep(.0,.992,crease)
	var viewer := Vector3(0,1.52-.495*below,3.54-.726*below)
	var focus_at := Vector3(0.,1.042+1.435*below,0.)
	var watch := smoothstep(.04,.82,age)*(1.-smoothstep(life-.82,life,age))*(1.-crease)
	watch_lift = lerpf(watch_lift,watch*(.083+.323*force) if phase==FOLD else 0.,1.-exp(-dt*8.))
	viewer.y += watch_lift
	focus_at.y -= .83*watch_lift
	var close := smoothstep(1.32,2.39,dream)*(1.-smoothstep(3.02,4.16,dream)) if phase==MEMORY else 0.
	viewer += Vector3(-.146,.184,-.328)*close
	focus_at += Vector3(.158,-.46,.173)*close
	lens.position = room.position+viewer.lerp(Vector3(.108,1.485,2.301),lean)
	lens.look_at(room.position+focus_at.lerp(Vector3(.162,1.302,1.399),lean))
	lamp.light_energy=.42+.294*pulse+.36*youth+.91*tide
	lamp.light_color = Color("ffd9ae").lerp(Color("6cf5ff"),tide)
	lens.angle = lerpf(38.+15.*below-7.*close,51.8,lean)
	grandma.position.y = -.030*below
	grandma.position.z = .794+.029*below+.165*crease
	grandma.resting_wrist -= grandma.position
	grip_force = lerpf(grip_force,maxf(distance,throwing),1.-exp(-dt*11.))
	var offer := smoothstep(.0,.37,send)+departure*.63
	cloth.set_shader_parameter("departure",departure)
	grandma.pose(clock,dt,far_a-grandma.position,far_b-grandma.position,pulse,youth,
		crease,grip_force,offer)
	var left_hand := _greeting()
	for i in 2:
		var s := i*2.-1.
		var hand_end := Vector3(s*.815,.62,3.73).lerp(Vector3(.12+s*.5,.78,2.361),lean)
		hand_end = hand_end.lerp(Vector3(s*.84,2.312,2.733),youth)
		var grasp := .81+(.155 if i==held_corner else 0.)+.026*sin(clock*2.1+i)*(1.-hold)
		if i==0:
			hand_end = hand_end.lerp(a+Vector3(-.446,-.357,.788),hold)
		hands[i].place(left_hand if i==0 else b,hand_end,dt,grasp,youth,.14+.072*high*(1.-hold))
	far_a = (grandma.position+grandma.grips[0]).lerp(far_a-Y*.019,smoothstep(.0,.125,hold))
	far_b = grandma.position+grandma.grips[1]
	draped = far_a
	final_corner = far_b
	cloth.set_shader_parameter("near_left",a)
	cloth.set_shader_parameter("near_right",b)
	cloth.set_shader_parameter("far_left",far_a)
	cloth.set_shader_parameter("far_right",far_b)
	cloth.set_shader_parameter("high",high)
	cloth.set_shader_parameter("train",sweep)
	cloth.set_shader_parameter("taut",taut)
	cloth.set_shader_parameter("repair",THREAD)
	cloth.set_shader_parameter("mending",Vector4(Mending.CORNER.x,Mending.CORNER.y,grandma.sewing,stitch))
	cloth.set_shader_parameter("tension",grandma.draw_thread)
	mend.pose(self,grandma.sewing,stitch,draw)
	cloth.set_shader_parameter("answer",reply)
	cloth.set_shader_parameter("tap",pulse if phase==LISTEN else 0.)
	cloth.set_shader_parameter("memory",youth)
	cloth.set_shader_parameter("clock",clock)
	cloth.set_shader_parameter("fold",crease)
	cloth.set_shader_parameter("glow",clampf(.093+high*.89+send*.46+pulse*.29+.21*tide,0.,1.))
	_fish(youth,age,show)
	stitch_mark = at(room.position+cloth_at(Mending.CORNER))
	reach_fish = at(room.position+cloth_at(red_at))
	_water_light(youth)
	_skiff(age,show if force<WHALE_THRESHOLD else 0.)
	_hint()
