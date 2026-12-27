extends "res://shared/interior.gd"
const Portrait := preload("res://floors/home/grandmother.gd")
const Grip := preload("res://floors/home/grip.gd")
const Ocean := preload("res://cast/ocean.gd")
const Chime := preload("res://shared/knock.gd")
enum { GIVE, LISTEN, CATCH, LIFT, MEMORY, FOLD, CLOSED }
var phase := GIVE
var childhood := false
var free_play := false
const LanternTide := preload("res://floors/home/lantern_tide.gd")
var lanterns: LanternTide
var _sewn := 0
var _touched_back := false
var _shown := false
var _fan_speed := 1.
var _fan_age := 0.
var _fan_push := -20.
var _fruit_at := -20.
const SHELF_ITEMS := [&"fan",&"melon",&"frame",&"bobbins"]
var _shelf_linger := false
var _familiar := -1
var _visited_shelf := false
var _pointed := -1
var _soft := .0
var _first_lift := false
var _found := 0
var _caught_at := [-1.,-1.,-1.]
var _placed := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _child_end := -1.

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
var _corner_lift := Vector2.ZERO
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
var last_pull := 0.
var catch_time := -1.
var stitch_mark := Vector2.ZERO
var reach_fish := Vector2.ZERO
var gathered := false
var target_hand := Vector2.ZERO
var meet := .0
var extend := .0
var unfold := .0
var held_start := Vector2.ZERO
var needle_origin := Vector2.ZERO
var title_weight := 0.
var remembered := .0
var warmth: OmniLight3D
var street := preload("res://world/architecture/houses.gd").new()
var gardens := preload("res://world/details/balconies.gd").new()
var story := preload("res://floors/home/sea_stitches.gd").new()
var chapter_ink := SubViewport.new()
var album := SubViewport.new()
var card := preload("res://floors/home/framed.gd").new()
var looking := false
var peek := 0.
var watching := &""
var steer := .0
var rudder := .0
var wind := .0
var signal_time := -10.
var signal_index := -1
var wake := .0
var turn := .0
var memento := false
const PRINT := Vector3(-.086,1.756,.081)
const SHELL := Vector2(1263./1600.,552./900.)
const WAIT_AT := 2.43
const GATHER := .53
const GRASP_RADIUS := 122.
const MEET_RADIUS := 78.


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


func _neighbours() -> void:
	room.add_child(street)
	street.setup(-1,7,10)
	street.rotation.y = -PI*.5
	street.position = Vector3(-43.17,-12.45,-3.42)
	await next_frame()
	street.add_child(gardens)
	gardens.setup(street)
	await next_frame()
	var plumbing := preload("res://world/plumbing.gd").new()
	street.add_child(plumbing)
	plumbing.setup(street)


func _title() -> void:
	chapter_ink.size = Vector2i(768,160)
	chapter_ink.transparent_bg = true
	chapter_ink.disable_3d = true
	chapter_ink.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(chapter_ink)
	var text := Label.new()
	text.size = chapter_ink.size
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_override("font",preload("res://ui/display.ttf"))
	text.add_theme_font_size_override("font_size",110)
	text.text = "你拉好那头"
	chapter_ink.add_child(text)
	cloth.set_shader_parameter("lettering",chapter_ink.get_texture())


func build() -> void:
	interior(12.45,3.54)
	lens.angle = 38.
	lens.position.y += .15
	lens.look_at(room.position+Vector3(0,1.042,0))
	sun.look_at(Vector3(.8,-.41,.48))
	environment.ambient_light_color = Color("efd8d6")
	environment.ambient_light_energy = .58
	contact.set_shader_parameter("influence",.55)
	await next_frame()
	await _neighbours()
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
	warmth = fill_at(Vector3(-.96,1.81,.274),Color("ffb263"),1.12,3.96)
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
	delivery.add_child(story)
	delivery.add_child(swimmers)
	swimmers.setup()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2.1,2.4)
	sheet.subdivide_depth=124
	sheet.subdivide_width=160
	cloth.shader = preload("res://floors/home/sheet.gdshader")
	cloth.set_shader_parameter("cotton",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	cloth.set_shader_parameter("fish",delivery.get_texture())
	_title()
	var fabric := piece(room,sheet,Vector3.ZERO,cloth)
	fabric.extra_cull_margin = 4.
	room.add_child(mend)
	mend.build()
	_rhythm()


func rewind() -> void:
	if lanterns:
		lanterns.hide()
		lanterns.queue_free()
		lanterns = null
	_corner_lift = Vector2.ZERO
	childhood = false
	free_play = false
	_shown = false
	_touched_back = false
	_first_lift = false
	_found = 0
	_caught_at.fill(-1.)
	_child_end = -1.
	_fan_speed = 1.
	_fan_age = .0
	_fan_push = -20.
	_fruit_at = -20.
	_familiar = -1
	_pointed = -1
	_soft = 0.
	_visited_shelf = false
	immediate_hint = false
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
	gathered = false
	meet = 0.
	extend = 0.
	unfold = 0.
	remembered = 0.
	immediate_hint = false
	story.prepare(memory)
	card.set_picture(memory)
	album.render_target_update_mode = SubViewport.UPDATE_ONCE
	looking = false
	peek = 0.
	watching = &""
	memento = false
	title_weight = 0.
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


func set_pattern(image: Texture2D, tally: int) -> void:
	_sewn = tally
	cloth.set_shader_parameter("sampler_art",image)


func start_reward() -> void:
	free_play = true
	lanterns = LanternTide.new()
	room.add_child(lanterns)
	lanterns.build(self)
	gift = -1.
	welcome = -1.
	_step(FOLD)
	sound.cue(&"home_swell")
	tick(0.)


func prepare_childhood() -> void:
	childhood = true
	gift = -1.
	welcome = -1.
	_step(GIVE)
	tick(0.)


func start_childhood() -> void:
	if not childhood:
		prepare_childhood()
	since = 0.
	_hint()
	sound.cue(&"familiar")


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
	album.size_2d_override = Vector2i(768,512)
	album.size_2d_override_stretch = true
	album.size = album.size_2d_override*2
	album.disable_3d = true
	album.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(album)
	album.add_child(card)
	var watercolor := StandardMaterial3D.new()
	watercolor.albedo_texture = album.get_texture()
	watercolor.albedo_color = Color("dbebef")
	watercolor.roughness = .88
	var plate := QuadMesh.new()
	plate.size = Vector2(.329,.223)
	piece(room,plate,PRINT,watercolor)
	# In a macro shot the room's screen-space occlusion samples are
	# individually visible. Keep the penumbra attached to each relief.
	contact.set_shader_parameter("relief_center",room.global_position+PRINT)
	contact.set_shader_parameter("relief_extent",Vector3(plate.size.x*.5,plate.size.y*.5,.036))
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://floors/home/relief.gdshader")
	shade.set_shader_parameter("paper_z",room.global_position.z+PRINT.z)
	var footprint := QuadMesh.new()
	footprint.size = Vector2(126.,57.)
	for i in 3:
		var fish := swimmer(i,.116 if i<2 else .08)
		fish.position = frame+Vector3(.048+.074*sin(i*4.3),.066-i*.066,.06)
		var shadow := piece(fish,footprint,Vector3(-47.,-2.4,0.),shade)
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	var panel := title_weight*smoothstep(.42,.67,t)
	var soften := (1.-flat*.93)*(1.-panel*.96)
	var slack := .016*sin(27.*u+3.*t+1.8*clock)+.004*sin(64.*u-7.*t-clock)
	var ripple := .017*sin(21.*t-2.4*clock+4.*u)+.019*cos(10.*u-2.*t+clock)
	var gather := sin(36.*u+9.*t+2.*sin(t*5.+u*7.))*.018
	p.y += weight*(arch*(high*(.38+.053*cos(7.*u)*(1.-taut)*soften)+slack*soften*(1.-taut))-bite*(1.-taut)+span*(ripple+gather)*soften*(1.-taut))
	p.x += weight*arch*soften*(.035*sin(clock+5.*t)+.025*sin(t*7.))
	p.z += weight*span*soften*(.03*cos(clock*1.6+5.*u)+.019*sin(14.*u+3.*t))
	p.y += panel*(.061-.101*smoothstep(.665,.984,t))*smoothstep(.06,.25,span)
	p.y += weight*arch*(1.-.88*taut)*(sweep.y*exp(-pow((t-sweep.x)*5.,2))+sweep.w*exp(-pow((t-sweep.z)*6.,2)))
	var roll := smoothstep(.32,1.,crease)
	p.x += crease*(.5-absf(u-.5))*.012+.003*roll*sin(4.*PI*u)
	p.z += .003*roll*sin(4.*PI*t)
	p.y += roll*(.003*(cos(6.*PI*u)+cos(4.*PI*t)-2.)+.027*arch)+.009*crease*span
	p.y += smoothstep(0.,.024,reach)*(1.-smoothstep(.024,.14,reach))*.007*sin(7.*angle)
	p.y = maxf(p.y,.8)
	return p


func hem_point(side: int) -> Vector2:
	return at(room.position+(a if side==0 else b))


func receive_point(side: int) -> Vector2:
	return at(room.position+(draped if side==0 else final_corner))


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


func carrying_water() -> bool:
	return held_corner>=0 or guiding or watching!=&""


func _reset_dream() -> void:
	dream = 0.
	joined = false
	guiding = false
	stitch = 0.
	escort = 0.
	tug = 0.
	last_pull = 0.
	catch_time = -1.
	steer = 0.
	rudder = 0.
	wind = .0
	signal_index = -1
	signal_time = -10.
	turn = 0.
	wake = .0
	grandma.sewing = 0.
	grandma.hem_reach = 0.
	grandma.draw_thread = 0.


func _hem_reach() -> float:
	# The same high grip holds the cloth for mending and for the child's fish.
	var drop := smoothstep(3.3,4.17,dream)
	return smoothstep(1.29,1.89,dream)*(1.-smoothstep(.01,.42,drop))


func _sew(dt: float) -> void:
	# The first wave lifts the four hands. Her open needle waits for the
	# player's pull while speech, eyes, breathing and light keep their clocks.
	if joined:
		dream += dt*(.86 if dream<4.17 else .92)
	elif not guiding:
		dream = minf(WAIT_AT,dream+dt*.61)
	var needle := 1. if joined else tug
	stitch = move_toward(stitch,needle,dt*(3.4 if guiding else 2.26))
	escort = smoothstep(3.3,4.17,dream) if joined else 0.
	grandma.sewing = _hem_reach()
	grandma.draw_thread = .5-.5*cos(stitch*TAU*3.)
	if guiding and tug>.04 and stitch-last_pull>.28:
		last_pull = stitch
		sound.take()
	elif stitch<last_pull-.19:
		last_pull = stitch
	if joined and dream>=3.31 and catch_time<0.:
		catch_time = clock
		sound.point(stitch_mark)
		sound.flap(.23)
	if dream>6.7:
		_step(FOLD)
		grandma.sewing = 0.


func _start_guiding(p: Vector2) -> void:
	if guiding or joined or dream<2.25:
		return
	var hit := reach_fish.distance_to(p)<113.
	if mend.visible:
		var eye := at(room.position+mend.tip)
		var strand := Geometry2D.get_closest_point_to_segment(p,eye,stitch_mark)
		hit = hit or strand.distance_to(p)<101.
	if not hit:
		return
	guiding = true
	needle_origin = stitch_mark
	wave_kind = &"thread"
	wave_edge = needle_origin
	start = p
	tug = 0.
	last_pull = stitch
	sound.cue(&"thread")


func ship_point() -> Vector2:
	return at(skiff.to_global(Y*1.95))


func shell_point() -> Vector2:
	return at(room.position+cloth_at(SHELL))


func frame_point() -> Vector2:
	return at(room.position+PRINT)


func _keepsake(p: Vector2) -> int:
	if not p.is_finite() or looking or peek>.02 or phase not in [GIVE,FOLD] or gathered:
		return -1
	if minf(p.distance_to(hem_point(0)),p.distance_to(hem_point(1)))<GRASP_RADIUS:
		return -1
	if p.distance_to(at(spin.global_position))<76.:
		return 0
	if p.distance_to(at(room.position+Vector3(-1.278,.83,.779)))<104.:
		return 1
	if p.distance_to(frame_point())<82.:
		return 2
	if p.distance_to(at(room.position+Vector3(1.792,1.267,.337)))<84.:
		return 3
	return -1


func observe(p: Vector2, linger: float) -> void:
	var next := _keepsake(p)
	if next!=_pointed:
		_visited_shelf = false
		_pointed = next
	if next>=0 and linger>.71 and not _visited_shelf:
		_visited_shelf = true
		if next==0:
			_fan_push = clock
		elif next==1:
			_fruit_at = clock
		elif next==3:
			sound.cue(&"thread")
		if next==_familiar and watching==&"shelf": _shelf_linger = true
		trinket.emit(SHELF_ITEMS[next],true)


func _souvenir(p: Vector2) -> bool:
	if free_play and phase==FOLD and lanterns.pick(p):
		watching = &"lantern"
		wave_kind = &"lantern"
		return true
	_familiar = _keepsake(p)
	if _familiar in [0,1,3]:
		_shelf_linger = false
		watching = &"shelf"
		start = p
		wave_kind = watching
		wave_edge = p
		return true
	if looking or peek>.02:
		watching = &"picture"
	elif phase==FOLD and not gathered and p.distance_to(frame_point())<82.:
		watching = &"picture"
	elif phase==MEMORY and dream>=2.25 and not joined and p.distance_to(stitch_mark)>101.:
		if p.distance_to(ship_point())<66.:
			watching = &"boat"
			rudder = steer
		elif p.distance_to(shell_point())<81.:
			watching = &"shell"
			turn = .0
		else:
			return false
	else:
		return false
	start = p
	wave_kind = watching
	wave_edge = p
	sound.take()
	return true


func _visit(p: Vector2) -> void:
	match watching:
		&"lantern":
			lanterns.release(p)
		&"shelf":
			if _keepsake(p)!=_familiar:
				watching = &""
				wave_result = 0
				return
			if free_play:
				lanterns.colour_from_shelf(_familiar)
			sound.point(p)
			match _familiar:
				0:
					_fan_speed = .36 if _fan_speed>.6 else 1.47
					_fan_push = clock
					sound.cue(&"pin")
				1:
					_fruit_at = clock
					sound.cue(&"melon")
				3:
					flash = clock
					sound.cue(&"thread")
			if not _shelf_linger: trinket.emit(SHELF_ITEMS[_familiar],false)
		&"picture":
			looking = not looking
			if looking:
				trinket.emit(&"frame",false)
				memento = true
				sound.cue(&"return_draw")
		&"boat":
			trinket.emit(&"boat",false)
			discovery.emit(16)
			steer = rudder
			if p.distance_to(start)<22.:
				steer = -.31 if steer>=0. else .31
			wind = 1.
			sound.cue(&"skiff")
		&"shell":
			trinket.emit(&"shell",false)
			discovery.emit(22)
			signal_time = clock
			signal_index = 0
			sound.cue(&"home_shell")
			story.summon(clock)
	wave_result = 1
	watching = &""
	rested_since = clock


func press(p: Vector2) -> void:
	if childhood and _first_lift:
		if dream<1.98 or _found==7:
			return
		for i in 3:
			if not (_found & (1<<i)) and p.distance_to(_placed[i])<97.:
				watching = StringName("minnow"+str(i))
				wave_kind = &"red"
				wave_edge = _placed[i]
				start = p
				return
		return
	if watching!=&"" or _souvenir(p):
		return
	if phase==MEMORY:
		_start_guiding(p)
		return
	if held_corner>=0 or phase not in [GIVE,CATCH,LIFT,FOLD]:
		return
	var left := hem_point(0)
	var right := hem_point(1)
	var on_knot := phase==FOLD and not gathered and p.distance_to(thread_point())<72.
	if not on_knot and minf(left.distance_to(p),right.distance_to(p))>GRASP_RADIUS:
		return
	held_corner = 0 if p.distance_to(left)<p.distance_to(right) else 1
	held_start = hem_point(held_corner)
	target_hand = receive_point(held_corner)
	wave_kind = &"knot" if on_knot else (&"fold" if gathered else &"linen")
	wave_edge = thread_point() if on_knot else held_start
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
	if watching==&"lantern":
		lanterns.drag(p)
		return
	if String(watching).begins_with("minnow"):
		wave_edge = p
		return
	if watching!=&"":
		if watching==&"boat":
			rudder = clampf(steer+(p.x-start.x)/613.,-.43,.44)
			wave_edge = ship_point()
		elif watching==&"shell":
			turn = minf(1.,p.distance_to(start)/164.)
			wave_edge = shell_point()
		return
	if guiding:
		var pull := p-start
		var tangent := Vector2(.888,-.46)
		var stretch := pull.dot(tangent)
		var slack := maxf(.0,absf(pull.cross(tangent))-91.)
		tug = clampf((stretch-.64*slack)/292.,0.,1.)
		wave_edge = needle_origin+Vector2(259,-134)*tug
		return
	if held_corner<0:
		return
	if wave_kind==&"knot":
		return
	var dy := start.y-p.y
	var dx := (p.x-start.x)*(1. if held_corner==0 else -1.)
	if phase==FOLD and gathered:
		var reach := held_start+p-start
		meet = clampf(1.-reach.distance_to(target_hand)/maxf(1.,held_start.distance_to(target_hand)),0.,1.)
		unfold = clampf(-dx/317.,0.,1.)
		wave_edge = hem_point(held_corner)
		return
	if phase==FOLD:
		# Direction is re-evaluated every frame, so a turn or retreat is
		# always possible without committing the gesture.
		throwing = clampf((dy-.54*maxf(dx,0.))/186.,0.,1.)
		distance = clampf((dx-.65*maxf(dy,0.))/517.,0.,1.)
	else:
		distance = clampf(dy/177.,0.,1.)
	wave_edge = hem_point(held_corner)


func _offer() -> float:
	# A small inhale at the opposite corner. The crest is also the window
	# in which the two travelling waves meet in the middle of the room.
	var age := fposmod(since,LIFT_PERIOD)
	return smoothstep(.32,1.14,age)*(1.-smoothstep(1.48,2.13,age))


func release(p: Vector2) -> void:
	if String(watching).begins_with("minnow"):
		var i := int(String(watching).right(1))
		watching = &""
		if start.distance_to(p)<105. or p.y>start.y+42.:
			_found |= 1<<i
			_caught_at[i] = clock
			flash = clock
			sound.ripple(.89+i*.13)
			wave_result = 1
			if _found==7:
				_child_end = clock
				sound.cue(&"ebb")
		return
	if watching!=&"":
		drag(p)
		_visit(p)
		return
	if guiding:
		drag(p)
		if tug>.73:
			guiding = false
			joined = true
			wave_result = 1
			sound.ripple(1.18)
		else:
			wave_result = -1
			cancel()
		return
	if held_corner<0:
		return
	drag(p)
	wave_result = 1
	if phase==FOLD and gathered:
		if unfold>.71:
			gathered = false
			cancel()
			sound.flap(.46)
		elif meet>.47 and (held_start+p-start).distance_to(target_hand)<MEET_RADIUS:
			wave_edge = receive_point(held_corner)
			sound.flap(.25)
			_step(CLOSED)
		else:
			wave_result = -1
			cancel()
	elif phase==FOLD and wave_kind==&"knot":
		if start.distance_to(p)<25. and clock-cast_at>3.72:
			sound.flap(.66)
			sound.sing(.96)
			_step(MEMORY)
		else:
			wave_result = 0
			cancel()
	elif phase==FOLD and distance>.71 and not (free_play or childhood):
		wave_kind = &"gather"
		gathered = true
		sound.flap(.42)
		cancel()
	elif phase==FOLD and throwing>.17 and throwing>distance:
		var strength: float = tide_state.energy if tide_state else throwing
		force = clampf(.84*throwing+.16*strength,0.,1.)
		ripple_side = float(held_corner)
		matched = _offer()>.69
		cast_at = clock
		reprise += 1
		if free_play:
			lanterns.emit_swarm(held_corner,force,matched)
		sound.flap(.26+.74*force)
		if matched:
			discovery.emit(17)
			sound.cue(&"home_tide")
		if force>=WHALE_THRESHOLD:
			sound.cue(&"home_swell")
		else:
			sound.cue(&"skiff")
		cancel()
	elif phase==GIVE and distance>.44:
		sound.flap(.82)
		if childhood:
			_first_lift = true
			sound.sing(.99)
			_step(MEMORY)
		else:
			_step(LISTEN)
	elif phase==LIFT and distance>.49:
		sound.flap(1.)
		sound.sing(.96)
		_step(MEMORY)
	else:
		wave_result = -1
		cancel()


func cancel() -> void:
	if free_play:
		lanterns.cancel()
	watching = &""
	turn = 0.
	if guiding:
		guiding = false
		tug = 0.
		return
	distance = 0.
	meet = 0.
	unfold = 0.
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


func _memory_ship(youth: float) -> void:
	# The miniature sails on the inner face of the cotton, below the lifted arch.
	var path: String = memory.get("supper",{}).get("path","onion")
	var u := smoothstep(.93,4.98,dream)
	var breeze := sin(.71*clock)*.038
	var across := .199+.32*u+breeze
	if path=="onion":
		across = 1.-across
	across = clampf(across+wake,.22,.823)
	var uv := Vector2(across,.749-.027*u+.021*sin(2.13*clock))
	var size := .028*smoothstep(.14,.69,youth)
	skiff.visible = size>.0001
	skiff.position = cloth_at(uv)-Y*(.026+5.9*size)
	skiff.rotation = Vector3(-.034,.18 if path=="steam" else PI-.18,.139*sin(2.1*clock)+wind*.27*sin(clock*8.))
	skiff.scale = Vector3.ONE*maxf(.0001,size)
	sails.set_shader_parameter("clock",clock)
	sails.set_shader_parameter("raised",youth)
	sails.set_shader_parameter("ink",.32)


func _water_light(youth: float) -> void:
	var shimmer := clampf(.58*dive+.76*tide+.17*wind+.11*turn,.0,1.)
	var past := maxf(smoothstep(.06,.98,youth),smoothstep(.0,.99,departure))
	street.position.y = -12.45-16.2*past
	street.visible = past<.98
	if street.visible:
		street.pose(clock,.16)
		gardens.pose(clock,.16)
	warmth.light_energy = .64+.104*sin(clock*.58)+.31*past
	warmth.light_color = Color("ffc47f").lerp(Color("ffc271"),youth)
	cabinet.childhood(youth)
	flags.visible = youth>.001
	flags.scale.y = maxf(.001,smoothstep(.07,.95,youth))
	for flag in flags.get_children():
		if flag.get_index()>0:
			flag.rotation.x = .26+.22*sin(2.3*clock+flag.get_index()*.5)
	reflections.visible = shimmer>.001
	caustics.set_shader_parameter("clock",clock)
	caustics.set_shader_parameter("swell",shimmer)
	sun.light_energy = 1.36-.69*shimmer
	sun.light_color = Color("ffcd90").lerp(Color("c2efff"),shimmer)
	environment.ambient_light_color = Color("e7c8b6").lerp(Color("90bcd7"),shimmer)


func _fish(youth: float, age: float, show: float) -> void:
	var drawn: Array = []
	var scale_fish := 1.37+.5*youth+.51*float(phase==LISTEN or phase==CATCH)
	swimmers.scale = Vector2.ONE*scale_fish
	var fold := smoothstep(.17,.79,crease)
	var early := phase==LISTEN
	var trust: float = tide_state.trust if tide_state else 0.
	var reunion := smoothstep(.33,.66,trust)
	if phase==MEMORY and joined:
		remembered = maxf(remembered,reunion)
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
				# A fish that knows this hand comes back to brush the child's fingertips.
				var visit := smoothstep(4.13,4.79,dream)*(1.-smoothstep(5.04,5.84,dream))
				fish = fish.lerp(Vector2(.924,.881),visit*remembered)
			else:
				fish = fish.lerp(Vector2(.659+.116*i,.46),smoothstep(1.83+lag,3.06+lag,dream))
				fish.y += .031*sin(3.13*clock-i)
			fish.y -= .22*smoothstep(4.41,6.3,dream)*(1.-remembered if i==2 else 1.)
		elif phase==FOLD and show>0.:
			var roll := smoothstep(lag,2.53+lag,age)
			var u := lerpf(.15,.84,roll) if ripple_side<.5 else lerpf(.84,.15,roll)
			fish = fish.lerp(Vector2(u,.52+.18*sin(5.91*roll+i*.52)),show)
		if childhood and phase==MEMORY:
			var offset := .056*sin(clock*1.84+2.4*i)
			var target := Vector2(.225+.265*i,.36+.079*i+offset)
			var caught := (_found & (1<<i))!=0
			var place := Vector2(.735-.197*i,.857+.032*sin(clock*1.66+float(i)))
			fish = Vector2(.48,.11).lerp(target,smoothstep(.4+lag,1.85+lag,dream))
			if caught:
				var arc := smoothstep(.0,.68,clock-_caught_at[i])
				fish = fish.lerp(place,arc)
				fish.y -= sin(PI*arc)*.095
				fish = fish.lerp(Vector2(.27+.24*i,.62),smoothstep(3.31,5.7,dream))
			if dream<.48+lag:
				continue
		if tide_state and phase!=LISTEN:
			var drift: Vector2 = tide_state.swim(i)
			var anchored := grandma.sewing if i==2 else 0.
			fish += drift/Vector2(1600,900)*(1.-anchored)
		if fold<.998 and phase!=GIVE:
			fish = fish.lerp(Vector2(.35+.122*i,.682),fold)
			if childhood:
				_placed[i] = at(room.position+cloth_at(fish))
			drawn.append(fish*Vector2(1600,900)/scale_fish)
		if i==2:
			red_at = fish
	var whale := show if force>=WHALE_THRESHOLD else 0.
	var nose := Vector2(-150.+2340.*smoothstep(.42,5.3,dream),216.+.052*900.*sin(clock*.77))
	var course: float = memory.get("passages",{}).get(2,{}).get("course",-1.)
	if phase==FOLD:
		nose = Vector2(-52.+2710.*smoothstep(.06,3.72,age),648.+31.*sin(3.14*age))
	var presence := maxf(youth,whale)
	if childhood:
		# The three fish must be visible while the child is looking for them.
		presence = smoothstep(WAIT_AT,3.16,dream)*(1.-smoothstep(4.1,5.32,dream))
		nose.x = -110.+2290.*smoothstep(WAIT_AT,5.36,dream)
	swimmers.pose(clock,nose/scale_fish,(892.+120.*whale)/scale_fish,.33*course+.47*whale,presence,drawn,.17)


func _hint() -> void:
	if childhood:
		immediate_hint = true
		if not _first_lift:
			if since<3.55:
				hint("“来，外婆给你变个海。”")
			else:
				hint("拉起布角，钻进外婆的海",hem_point(0),Vector2(0,-144))
		elif since>=2.68 and since<4.58:
			hint("“慢点儿，还有一条呢。”")
		elif _found==7:
			hint("小时候，我的海就在这里。")
		elif dream<1.98:
			hint("")
		else:
			for i in 3:
				if not (_found & (1<<i)):
					hint("接住那条慢半拍的小鱼" if _found==3 else "伸出小手，接住三条鱼",_placed[i])
					break
		return
	if looking or peek>.02:
		immediate_hint = true
		if card.height>0:
			hint("那年夏天，我有 "+str(card.height)+" 厘米高。轻点回到床边")
		elif not card.strokes.is_empty():
			hint("外婆把我的画也收好了。轻点回到床边")
		else:
			hint("都是那年夏天的事。轻点回到床边")
		return
	immediate_hint = phase==MEMORY or (phase==FOLD and gathered)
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
			var available := not joined and dream>=2.25
			var target := stitch_mark if available else Vector2.ZERO
			if since>2.64 and since<5.53:
				hint("“慢点儿，还有一条呢。”",target)
			elif available and watching==&"boat":
				hint("你瞧，小船也回来了")
			elif available and watching==&"shell":
				hint("听听海螺里的回声")
			elif available and not guiding and fposmod(since,19.)>13.:
				var boat := fposmod(since,19.)<16.
				hint("小船往哪儿开？" if boat else "海螺还记得那几下吗？",ship_point() if boat else shell_point())
			elif available:
				hint("往这头拉，接小红鱼回来" if stitch>.48 else "牵住红线，帮外婆补好小鱼的尾巴",target,Vector2(259,-134))
			elif joined and dream>4.21:
				hint("它还记得你的手" if remembered>.45 else "外婆多抖了一下，小红鱼追上来了。")
			else:
				hint("")
		FOLD:
			if gathered:
				var side := maxi(0,held_corner)
				if held_corner<0:
					hint("牵着手里的布角，交到外婆手里",hem_point(side))
				elif unfold>.27:
					hint("向外拉开，还能一起玩")
				else:
					hint("轻轻松手" if meet>.77 else "外婆的手就在那头",receive_point(side))
				return
			var again := fposmod(since,14.)
			if free_play:
				immediate_hint = true
				var words := lanterns.guide()
				if held_corner>=0:
					hint("现在松手，和外婆一起抖" if _offer()>.69 else "等外婆抬手，再一起抖",mark)
				elif not words.is_empty():
					hint(words)
				elif again>9.6:
					hint("绣在床单上的小蓝鱼也会发光",lanterns.stitch(0))
				else:
					hint("趁外婆抬手，和她一起抖" if again>4.74 else "轻轻抖起小船，高高抖起鲸",mark)
			elif not memento and again>3.44 and again<5.14 and held_corner<0:
				immediate_hint = true
				hint("看一眼外婆珍藏的画",frame_point())
			elif distance>.05 or (again>7.3 and throwing<.05):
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
	var gust := clampf(exp(-2.1*(clock-_fan_push)),0.,1.)
	_soft = lerpf(_soft,float(_pointed>=0),1.-exp(-9.*dt))
	_fan_age += dt*6.91*(_fan_speed+.76*gust+(.23*_soft if _pointed==0 else 0.))
	spin.rotation.z = _fan_age
	var flare := maxf(_soft*.52 if _pointed==1 else 0.,exp(-2.7*(clock-_fruit_at)))
	cabinet.fruit.set_shader_parameter("gleam",Vector2(flare,clock))
	if sound._fan:
		sound._fan.pitch_scale = .83+.17*_fan_speed+.12*gust
	if _pointed==2:
		grandma.glance = .31*_soft
	if _pointed==3:
		grandma.beckon = .6*_soft
	if childhood and not _first_lift:
		grandma.beckon = .8*smoothstep(.0,.71,since)

	if phase==LISTEN and beat_count<beats.size() and since>=beats[beat_count]:
		flash = clock
		chime.knuckle(beat_count==beats.size()-1)
		beat_count+=1
		if beat_count==beats.size() and memory.has("rhythm"):
			discovery.emit(18)
	if phase==LISTEN and since>beats[-1]+.94:
		_step(CATCH)
	if phase==MEMORY:
		if childhood:
			dream = minf(WAIT_AT,dream+dt*.68)
			if _child_end>=0.:
				dream = WAIT_AT+minf(4.2,(clock-_child_end)*.84)
				if clock-_child_end>4.84 and not completed:
					finish()
		else:
			_sew(dt)
			if not _touched_back and joined and remembered>.45 and dream>=4.79:
				_touched_back = true
				discovery.emit(20)
		wake = lerpf(wake,rudder if watching==&"boat" else steer,1.-exp(-dt*8.))
		wind = move_toward(wind,0.,dt*.49)
		if watching!=&"shell":
			turn = move_toward(turn,0.,dt*.61)
		if signal_index>=0 and clock-signal_time>=beats[signal_index]:
			flash = clock
			chime.knuckle(signal_index==beats.size()-1,.66+.27*turn)
			signal_index += 1
			if signal_index==beats.size():
				signal_index = -1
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
	var youth := smoothstep(.83,1.98,dream)*(1.-smoothstep(4.1,6.,dream)) if phase==MEMORY else 0.
	if childhood:
		youth = 1.
	# In the childhood chapter the people stay the same age while the
	# four corners, the billow and the reflected light rise and settle.
	dive = smoothstep(.08,1.67,dream)*(1.-smoothstep(4.1,5.88,dream)) if childhood else youth
	var age := clock-cast_at
	var life := 3.72 if force>=WHALE_THRESHOLD else 2.94
	var show := smoothstep(.04,.34,age)*(1.-smoothstep(life-.59,life,age))*(1.-smoothstep(.0,.67,crease))
	taut = show*(.48+.49*force)
	var reply := _offer()*(1.-smoothstep(.0,.42,crease)) if phase==FOLD and not gathered else 0.
	var catch_up := exp(-pow((clock-catch_time-.17)/.21,2)) if phase==MEMORY and catch_time>=0. else 0.
	var power: float = tide_state.energy if tide_state else .45
	var echo := exp(-pow((age-.89)/.31,2)) if phase==FOLD else 0.
	var shake := throwing if phase==FOLD else distance
	tide = lerpf(tide,show if matched else 0.,1.-exp(-dt*4.6))
	if phase==FOLD and (held_corner>=0 or looking):
		rested_since = clock
	if phase==FOLD and not gathered and not looking and clock-rested_since>5.8 and age>5.8 and held_corner<0:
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
	if free_play and phase==FOLD:
		send += lanterns.reply()
		var roll_back: Vector2 = lanterns.backwash()
		if roll_back.y>0.:
			sweep.z = roll_back.x
			sweep.w = roll_back.y
	if phase==CATCH:
		send = .31*exp(-pow((fposmod(since,3.04)-.39)/.39,2))
	send += reply*.141+echo*.33*force+catch_up*(.151+.061*power)
	var arch := .94*smoothstep(.04,1.37,dream)*(1.-smoothstep(4.6,6.57,dream)) if phase==MEMORY else 0.
	high = lerpf(high,send+arch+.064*pulse+.028*sin(clock*2.24)+.377*shake+show*force*.59,1.-exp(-dt*7.8))
	var target := 1. if phase==CLOSED else (GATHER*distance if phase==FOLD else 0.)
	if gathered and phase==FOLD:
		target = (GATHER+.412*meet)*(1.-unfold)
	crease = lerpf(crease,target,1.-exp(-dt*(2.55 if phase==CLOSED else 10.)))
	if phase==CLOSED:
		# A quick flick can release before any drag frame was painted. Let
		# the cloth settle before the palm arrives, even on that first frame.
		crease = maxf(crease,smoothstep(.15,1.17,since))
	var mid := Vector3(.192,1.137,1.409)
	var at_bed := youth-dive
	var far_a := Vector3(-.212-.045*dive,1.102+high*.184+knuckle+.377*dive,1.248-.128*dive).lerp(mid-X*.126+Y*.035,crease)
	var far_b := Vector3(.707+.055*dive,1.134+high*.212+.379*dive-.023*grip_force,1.289-.169*dive).lerp(mid+X*.126+Y*.035,crease)
	far_a += Vector3(.019,.0,-.033)*at_bed
	far_b += Vector3(-.020,.0,-.049)*at_bed
	var call := smoothstep(5.36,6.06,welcome)*(1.-smoothstep(7.56,8.16,welcome))
	var beckon := call*(.5+.5*sin((welcome-5.63)*6.23))
	grandma.wave = beckon
	grandma.welcome_fish = remembered*smoothstep(4.,4.51,dream)*(1.-smoothstep(5.,5.79,dream)) if phase==MEMORY else 0.
	far_a += Vector3(.059*beckon,.121*call+.079*beckon+.111*reply+.136*catch_up,.119*call-.086*beckon)
	far_b += Y*(.074*reply+.052*call)
	var draw := grandma.draw_thread
	grandma.hem_reach = _hem_reach() if phase==MEMORY else 0.
	far_a += Vector3(.053,.044,.086)*grandma.hem_reach
	far_a += Vector3(-.082,.057,-.059)*draw*grandma.sewing
	far_b.y += .061*dive
	far_a.y = lerpf(far_a.y,1.0523,impact)
	a = Vector3(-.424,1.142+high*.218+.415*dive,2.469-.416*dive)
	b = Vector3(.432,1.15+high*.169+.425*dive,2.481-.394*dive)
	# The child holds the hem lower and closer to the body.
	a += Vector3(-.009,-.066,.093)*at_bed
	b += Vector3(.009,-.066,.093)*at_bed
	if gift>=0. and gift<6.43:
		a.y = lerpf(.866,a.y,smoothstep(5.61,6.43,gift))
		b.y = lerpf(1.055,b.y,smoothstep(4.93,6.32,gift))
	# Let go into the wave without snapping either wrist to its rest pose.
	# At the child's lower camera, a shorter lift covers the same pixel travel.
	var raised := Vector2.ZERO
	if held_corner>=0:
		raised[held_corner] = (.146 if childhood else .167)*shake
	var follow := 1.-exp(-dt*(20. if held_corner>=0 else 8.))
	_corner_lift = _corner_lift.lerp(raised,follow)
	a.y += _corner_lift.x
	b.y += _corner_lift.y
	a=a.lerp(mid-X*.126+Z*.164,crease)
	b=b.lerp(mid+X*.126+Z*.164,crease)
	grandma.cover = smoothstep(.49,1.42,since) if phase==CLOSED else 0.
	var hold := grandma.cover
	# Present the two pinched corners to the same side as her hand. Keep
	# enough depth for two fingertip pads while the player can still retreat.
	var handoff := smoothstep(.04,.95,meet) if phase==FOLD and gathered else 0.
	extend = lerpf(extend,handoff,1.-exp(-dt*13.))
	if phase==CLOSED:
		extend *= 1.-smoothstep(.06,.38,since)
	if extend>.001:
		a = a.lerp(far_a+Vector3(0.,-.009,.058),extend)
		b = b.lerp(far_b+Vector3(0.,-.009,.058),extend)
	# A shared settling motion keeps both wrists and the fabric in contact.
	var rest_delta := Vector3(.001*sin(clock*2.1),-.004+.0018*sin(clock*1.62),.001*cos(clock*1.62))*hold
	a+=rest_delta
	grandma.resting_wrist = a+Vector3(-.12707,.07728,-.07036)
	var below := smoothstep(.51,1.81,dream)*(1.-smoothstep(4.21,5.94,dream)) if phase==MEMORY else 0.
	# Follow the approaching hands rather than extending the forearm to the bed.
	var lean := smoothstep(.0,.992,crease)
	var viewer := Vector3(0,1.52-.495*below,3.54-.726*below)
	if childhood:
		viewer.y -= .132*(1.-below)
		viewer.z += .084*(1.-below)
	var focus_at := Vector3(0.,1.042+1.435*below,0.)
	var watch := smoothstep(.04,.82,age)*(1.-smoothstep(life-.82,life,age))*(1.-crease)
	watch_lift = lerpf(watch_lift,watch*(.083+.323*force) if phase==FOLD else 0.,1.-exp(-dt*8.))
	viewer.y += watch_lift
	focus_at.y -= .83*watch_lift
	var close := smoothstep(1.32,2.39,dream)*(1.-smoothstep(3.02,4.16,dream)) if phase==MEMORY else 0.
	viewer += Vector3(-.037,.047,-.065)*close
	focus_at += Vector3(.015,-.029,.014)*close
	lens.position = room.position+viewer.lerp(Vector3(.108,1.485,2.301),lean)
	lens.look_at(room.position+focus_at.lerp(Vector3(.162,1.302,1.399),lean))
	lamp.light_energy=.42+.294*pulse+.36*dive+.91*tide
	lamp.light_color = Color("ffd9ae").lerp(Color("6cf5ff"),tide)
	lens.angle = lerpf(38.+16.*below+1.*close,51.8,lean)
	peek = move_toward(peek,1. if looking else 0.,dt*1.19)
	if looking and peek>=1. and not _shown:
		_shown = true
		discovery.emit(19)
	if peek>0.:
		var ease := smoothstep(.0,1.,peek)
		var eye := lens.position.lerp(room.position+PRINT+Vector3(-.03,.025,.531),ease)
		eye += Vector3(-.14,.12,0.)*sin(PI*ease)
		var aim := (room.position+focus_at).lerp(room.position+PRINT,ease)
		lens.look_at_from_position(eye,aim)
		lens.angle = lerpf(lens.angle,31.,ease)
	grandma.position.y = -.030*below
	grandma.position.z = .794+.029*below+.165*crease
	grandma.resting_wrist -= grandma.position
	grip_force = lerpf(grip_force,maxf(distance,throwing),1.-exp(-dt*11.))
	var offer := smoothstep(.0,.37,send)+departure*.63
	cloth.set_shader_parameter("departure",departure)
	cloth.set_shader_parameter("sewn_in",0. if _sewn==0 else (smoothstep(3.8,6.1,dream) if childhood else 1.))
	cloth.set_shader_parameter("first_wave",smoothstep(.42,1.96,dream) if childhood else 1.)
	var introduced := smoothstep(5.76,6.49,gift) if gift>=0. else 1.
	var present := 0. if childhood else introduced*(1.-smoothstep(.0,.39,grip_force)) if phase==GIVE else 0.
	title_weight = lerpf(title_weight,present,1.-exp(-dt*12.))
	cloth.set_shader_parameter("title_strength",title_weight)
	cloth.set_shader_parameter("gathered",float(gathered and phase==FOLD))
	cloth.set_shader_parameter("contact",meet)
	story.pose(youth,dream,clock,beats,remembered)
	grandma.arm_lift = dive
	grandma.at_rail = phase==LISTEN
	grandma.pose(clock,dt,far_a-grandma.position,far_b-grandma.position,pulse,youth,
		crease,grip_force,offer)
	var head := grandma.face_center
	contact.set_shader_parameter("skin_scatter",Vector4(head.x,head.y,head.z,.87*youth))
	var left_hand := _greeting()
	for i in 2:
		var s := i*2.-1.
		var hand_end := Vector3(s*.815,.62,3.73).lerp(Vector3(.12+s*.5,.78,2.361),lean)
		var forearm := Vector3(.53*s,-.58,.62).lerp(Vector3(.66*s,-.535,.535),dive)
		var elbow := (a if i==0 else b)+forearm.normalized()*.34
		hand_end = hand_end.lerp(elbow,dive)
		var grasp := .81+(.155 if i==held_corner else 0.)+.026*sin(clock*2.1+i)*(1.-hold)
		if i==0:
			hand_end = hand_end.lerp(a+Vector3(-.446,-.357,.788),hold)
		hands[i].place(left_hand if i==0 else b,hand_end,dt,grasp,dive,.14+.072*high*(1.-hold))
	far_a = (grandma.position+grandma.grips[0]).lerp(far_a-Y*.019,smoothstep(.0,.125,hold))
	far_b = grandma.position+grandma.grips[1]
	draped = far_a
	final_corner = far_b
	# Orient the pads against the two hems meeting at each corner.
	for i in 2:
		if i==0 and gift>=0. and gift<5.66:
			continue
		var uv := Vector2(float(i),1.)
		var corner := cloth_at(uv)
		var across := cloth_at(uv+Vector2(.018 if i==0 else -.018,0.))-corner
		hands[i].contact(across,cloth_at(uv-Vector2(0.,.018))-corner)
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
	cloth.set_shader_parameter("memory",dive)
	cloth.set_shader_parameter("clock",clock)
	cloth.set_shader_parameter("fold",crease)
	cloth.set_shader_parameter("glow",clampf(.093+high*.89+send*.46+pulse*.29+.21*tide,0.,1.))
	_fish(youth,age,show)
	stitch_mark = at(room.position+cloth_at(Mending.CORNER))
	reach_fish = at(room.position+cloth_at(red_at))
	_water_light(youth)
	if free_play:
		lanterns.pose(dt)
	if phase==MEMORY and not childhood:
		_memory_ship(youth)
	else:
		sails.set_shader_parameter("ink",0.)
		_skiff(age,show if force<WHALE_THRESHOLD else 0.)
	_hint()
