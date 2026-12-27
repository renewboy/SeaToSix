extends RefCounted
## A letterbox remembers one layer of the player's performance.
## Attacks sound immediately. Only released gestures enter a repeating voice.
const Shell := preload("res://floors/echo/shell.gd")
# G major, 2/4. Four measures per recorded gesture loop.
const BEAT := 60./100.
const BAR := 2.*BEAT
const CYCLE := 4.*BAR
const DURATION := 37.*BAR
const LIMIT := 16
const COLOURS := [Vector3(.44,.95,1.),Vector3(1.,.68,.22),Vector3(.99,.42,.63)]
const LABELS := ["第一只信箱","第二只信箱","第三只信箱"]
class Knock:
	var next := 0.
	var site := Vector3.ZERO
	var kind := 0
	var position := 0.
	var rung := -1.

var selected := 0
var voices := [[],[],[]]
var pending: Array[Knock] = []
var returns := 0
var _beat := Vector3(-8.,-8.,-8.)
var _changed := -10.
var _cleared := false
var _next_chorus := 0.
var _swell := -8.


const Letters := preload("res://floors/echo/letters.gd")
const HUES := [Vector3(.35,.79,1.),Vector3(.37,.83,.86),Vector3(.97,.60,.34),Vector3(.54,.78,.98),
	Vector3(1.,.69,.28),Vector3(.99,.48,.34),Vector3(1.,.77,.41),Vector3(.42,.84,.98),Vector3(1.,.66,.32)]
# Visual keyframes in quarter beats. The paper folds with the lead, including
# the short runs, the two silences and the guitar's closing gesture.
const FOLDS := [
	0.,.5,1.,1.5,2.,2.5,3.,3.5,4.,4.5,5.,5.5,6.,
	8.,8.5,9.,9.5,10.,10.5,11.,11.5,12.,12.25,12.5,12.75,13.,13.5,14.,
	16.,16.5,17.,17.25,17.75,18.,18.5,19.,19.5,20.,20.5,21.,21.75,22.,
	24.,24.5,25.,25.25,25.75,26.,26.5,27.,27.5,27.75,28.,28.25,28.5,28.75,29.,29.5,30.,
	32.,33.,33.5,34.,35.,36.,36.5,37.,37.5,38.,39.,
	40.,40.5,41.5,42.,42.5,43.,43.5,44.,45.5,46.,
	48.,49.5,50.,51.,51.5,52.,52.5,53.,53.5,54.,
	56.,56.5,58.,58.5,60.,61.,62.,63.,63.5,
	64.,65.,65.5,66.,67.5,68.,69.,69.5,70.,72.,
]
# These two parts are printed into the mix. They animate the actual objects
# without triggering another sound on the game bus.
const RAIL := [9.,13.,13.5,17.,21.,25.,28.,29.,33.,35.,37.,40.,41.5,43.,47.,49.5,52.,53.,56.,56.5,58.,58.5,61.,63.,65.,67.,69.5]
const BELLS := [6.,14.,30.,38.,46.,50.,54.,64.,70.]
const WINDOW := [0.,8.,16.,24.,32.,40.,48.,60.,64.]
const DOOR := [6.,14.,22.,30.,36.,44.,52.,62.,68.]
const SCHOOL := [8.,32.,48.,64.]
var stage := Letters.new()
var playing := false
var elapsed := .0
var bar := -1
var _started := -1.
var _stopped := -1.
var _front := .0
var _pulse := .0
var _strength := .0
var _tone := HUES[0] as Vector3
var _last_sound := 0


func begin(f: Node) -> void:
	f.gallery.add_child(stage)
	stage.build(f.gallery.landing)


func restore(f: Node) -> void:
	_stop(f)
	stage.restore()


func lamp(f: Node) -> Vector2:
	return f.at(f.gallery._lantern.global_position)


func near_lamp(f: Node, p: Vector2) -> bool:
	return p.distance_to(lamp(f))<71. or p.distance_to(f.at(f.gallery._house.global_position))<52.


func toggle(f: Node) -> void:
	if playing:
		_stop(f)
	else:
		playing = true
		elapsed = 0.
		bar = -1
		_started = f.clock
		f._bells = 0
		f.chime.silence()
		f.gallery.quiet()
		stage.couriers.visible_instance_count = 0
		f.gallery.unlocked = [true,true,true]
		f.gallery.landing.pointed = -1
		_beat = Vector3(-8.,-8.,-8.)
		_swell = -8.
		_changed = -10.
		_last_sound = f.sound.get_instance_id()
		f.sound.cue(&"hall_show")
	f.tick(0.)


func _stop(f: Node) -> void:
	if playing and _last_sound==f.sound.get_instance_id():
		f.sound.cue(&"show_stop")
	if playing:
		_stopped = f.clock
		# Return each box to exactly the point in its cycle where it paused.
		for track: Array in voices:
			for note: Knock in track: note.next += _stopped-_started
	playing = false
	stage.hide()
	f.gallery._lines.set_shader_parameter("music",Vector4.ZERO)


func _cue_time(cues: Array, beat: float, previous: float, clock: float) -> float:
	# Backdate the pose to the audible attack, even after a skipped frame.
	var index := cues.bsearch(beat,false)-1
	if index<0 or cues[index]<=previous or cues[index]*BEAT<elapsed-.32: return -INF
	return clock-(elapsed-cues[index]*BEAT)


func _accents(f: Node, b: float, previous: float) -> void:
	var hall = f.gallery
	var room = hall.landing.listening
	var t := _cue_time(RAIL,b,previous,f.clock)
	if t!=-INF:
		hall.ping(t,f.NEAR,.65,false,.81)
	t = _cue_time(BELLS,b,previous,f.clock)
	if t!=-INF and f.touched!=f.BELL:
		room.times[f.BELL] = t
		room.sway = .81 if bar%2 else -.73
		room.release_bell(t)
		hall.sound_wave(t,room.contact(f.BELL),false,.93,f.BELL)
	t = _cue_time(WINDOW,b,previous,f.clock)
	if t!=-INF and f.touched!=f.WINDOW:
		room.through = t
		room.times[f.WINDOW] = t
		room.glass.set_shader_parameter("contact",room.contact(f.WINDOW))
	t = _cue_time(DOOR,b,previous,f.clock)
	if t!=-INF and f.touched!=f.DOOR:
		room.times[f.DOOR] = t
	t = _cue_time(SCHOOL,b,previous,f.clock)
	if t!=-INF: hall.secret = t


func _score(f: Node) -> void:
	var previous := -1. if bar<0 else elapsed/BEAT
	elapsed = maxf(elapsed,f.sound.show_time(f.clock-_started))
	if elapsed>=DURATION:
		_stop(f)
		return
	var b := elapsed/BEAT
	bar = floori(b*.5)
	_accents(f,b,previous)
	var phrase := mini(8,floori(b/8.))
	_tone = HUES[phrase].lerp(HUES[mini(8,phrase+1)],smoothstep(6.,8.,b-phrase*8.))
	var next := FOLDS.bsearch(b,false)
	var begin: float = FOLDS[next-1]
	var end: float = FOLDS[next] if next<FOLDS.size() else 74.
	var rest := begin==56.5 or begin==58.5
	var travel := clampf((b-begin)/(.5 if rest else end-begin),0.,1.)
	var lift := 1.-pow(1.-travel,2.)
	_pulse = (1.-smoothstep(.0,.86,travel))*(.54 if end-begin<.5 else 1.)
	# The front advances in a travelling brushstroke, then rests on the two
	# short calls. Long notes carry the line all the way to the door.
	var position := lerpf(begin,end,lift)
	_front = clampf((position-8.*phrase)/(10. if phrase==8 else 8.),0.,1.)
	_strength = smoothstep(.0,.65,b)*(1.-smoothstep(72.,74.,b))
	var lines = f.gallery._lines
	lines.set_shader_parameter("measure",position*.25)
	lines.set_shader_parameter("music",Vector4(_tone.x,_tone.y,_tone.z,_strength))
	var wing := smoothstep(.0,.21,travel)*_pulse
	stage.fly(b,_strength,_tone,wing,_front)


func _lighting(f: Node) -> void:
	var hall = f.gallery
	if not playing:
		var glint := .5+.5*cos(f.clock*3.)
		hall._lantern.material_override.set_shader_parameter("gain",1.19+.78*glint)
		return
	var b := elapsed/BEAT
	var finale := smoothstep(67.5,70.,b)*(1.-smoothstep(72.,74.,b))
	var refrain := smoothstep(30.,32.,b)*(1.-smoothstep(54.,56.,b))
	hall._house.animate(f.clock,.84,.36+.43*_pulse,.98*finale)
	hall._lantern.material_override.set_shader_parameter("gain",1.32+.94*_pulse+.88*finale)
	# Keep the interactive rail highlights still between the arranged hits.
	for tube in hall._tubes: tube.set_shader_parameter("glow",0.)
	hall._flood.light_energy = .59+.18*refrain
	hall._hint_glow.light_energy += .19+.32*refrain
	hall._stars.material_override.set_shader_parameter("gain",.58+.25*refrain+.94*finale)
	f.lens.angle -= _strength*(.87*refrain+1.6*finale)
	f.lens.force_update_transform()


static func build(gallery: Node3D) -> void:
	# Each recorded touch travels to the landing light in exactly one turn.
	var bead := SphereMesh.new()
	bead.radial_segments = 12
	bead.rings = 6
	bead.radius = .5
	bead.height = 1.
	var pigment := StandardMaterial3D.new()
	pigment.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pigment.vertex_color_use_as_albedo = true
	bead.material = pigment
	var score := MultiMesh.new()
	score.transform_format = MultiMesh.TRANSFORM_3D
	score.use_colors = true
	score.mesh = bead
	score.instance_count = LIMIT*3
	score.visible_instance_count = 0
	gallery.staff.multimesh = score
	gallery.staff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gallery.staff.custom_aabb = AABB(Vector3(-25,-14,-48),Vector3(54,42,49))
	gallery.add_child(gallery.staff)


func strike(t: float, site: Vector3, kind: int, u := .5, rung := -1.) -> void:
	if playing or pending.size()>=LIMIT: return
	var note := Knock.new()
	note.next = t+CYCLE
	note.site = site
	note.kind = kind
	note.position = u
	note.rung = rung
	pending.append(note)
	_beat[selected] = t
	_swell = t


func commit(f: Node, branch: int) -> void:
	if branch==f.BELL:
		f.gallery.landing.listening.release_bell(f.clock)
	if playing or f._struck_at<_stopped:
		pending.clear()
		return
	if branch==f.MAIL:
		selected = f._box
		_cleared = f.clock-f._struck_at>=.76
		_changed = f.clock
		if _cleared:
			voices[selected].clear()
			f.gallery.landing.notes[selected] = -8.
		_beat[selected] = f.clock
	elif branch==f.PIPE:
		f.gallery.landing.listening.through = f.clock
	var layer: Array = voices[selected]
	for note in pending:
		if layer.size()==LIMIT: layer.pop_front()
		# Holding through an entire cycle must not produce a burst on release.
		if note.next<=f.clock: note.next += (1.+floor((f.clock-note.next)/CYCLE))*CYCLE
		layer.append(note)
	pending.clear()
	if not voices[0].is_empty() and not voices[1].is_empty() and not voices[2].is_empty() and f.clock>_next_chorus:
		f.gallery.secret = f.clock
		_next_chorus = f.clock+6.1


func _respond(f: Node, note: Knock, index: int) -> void:
	var hall = f.gallery
	_beat[index] = f.clock
	_swell = f.clock
	returns += 1
	f.chime.locate(note.site)
	f.chime.hit(note.kind,false,.49,note.position)
	if note.rung>=0.:
		hall.tracer = note.rung
		hall.ring_at = f.clock
	if note.kind<f.WINDOW and note.rung<0.:
		hall.ping(f.clock,note.kind,note.position,true,.72)
	else:
		hall.sound_wave(f.clock,note.site,true,.84,note.kind)
		if note.rung<0.:
			var room = hall.landing.listening
			room.times[note.kind] = f.clock
			if note.kind==f.WINDOW: room.glass.set_shader_parameter("contact",note.site)
	var last: int = posmod(hall._index-1,hall._waves.size())
	hall._waves[last].material_override.set_shader_parameter("hue",COLOURS[index])


func _loops(f: Node) -> void:
	stage.listen(f.clock)
	var light_count := 0
	var score: MultiMesh = f.gallery.staff.multimesh
	for i in 3:
		for note: Knock in voices[i]:
			if f.clock>=note.next:
				_respond(f,note,i)
				note.next += (1.+floorf((f.clock-note.next)/CYCLE))*CYCLE
			var phase := 1.-clampf((note.next-f.clock)/CYCLE,0.,1.)
			stage.deliver(i,note.site,phase)
			var p := Shell.spiral(7.2+phase*8.62,.662+.112*i,-1.14)
			var radius := p.distance_to(Shell.EYE)*(.0063+.01*exp(-12.*phase))
			var paint: Vector3 = COLOURS[i]
			score.set_instance_transform(light_count,Transform3D(Basis.from_scale(Vector3.ONE*radius),p))
			score.set_instance_color(light_count,Color(paint.x,paint.y,paint.z))
			light_count+=1
	score.visible_instance_count = light_count
	stage.settle()


func pose(f: Node, dt: float) -> void:
	if playing: _score(f)
	var hall = f.gallery
	hall.winding = 1.
	hall.current = f.tide_state
	if playing:
		var ambient := .58+.13*_strength
		hall.animate(f.clock,dt,ambient,_front,.0,true,f.touched,f.amount,10.,false)
		_lighting(f)
		f.hint("再点灯停下" if bar<3 else "")
		return
	_loops(f)
	var u := fposmod(f.clock/CYCLE,1.)
	var energy := exp(-3.48*(f.clock-_swell))
	var focus := .54+.119*cos(TAU*u)+.32*energy
	hall.animate(f.clock,dt,focus,u,.0,true,f.touched,f.amount,10.,false)
	_lighting(f)
	for i in 3:
		var light: MeshInstance3D = hall.lamps[i]
		var tail := exp(-4.4*(f.clock-_beat[i]))
		var size := (.32 if i==selected else .17)+.39*tail
		light.visible = true
		light.scale = Vector3.ONE*size
		light.position = hall.landing.mail[i].position+Vector3(.132,.184,.051)
		light.material_override.set_shader_parameter("gain",.18+.47*float(i==selected)+.38*float(not voices[i].is_empty())+.78*tail)
		light.material_override.set_shader_parameter("hue",COLOURS[i])
	if f.touched==f.MAIL:
		f.hint("松手清空这封信" if f.clock-f._struck_at>=.76 else "松手选中，按久一点清空")
	elif f.clock-_changed<2.13:
		f.hint(LABELS[selected]+("空了" if _cleared else "收下你的节奏"))
	elif _stopped>=0. and f.clock-_stopped<4.:
		f.hint("再点一次灯，信里的鸟儿还会来",lamp(f))
	elif fposmod(f.clock,12.)<6.7:
		f.hint("点亮楼梯尽头的灯，听一场楼道音乐会",lamp(f))
	elif voices[0].is_empty() and voices[1].is_empty() and voices[2].is_empty():
		f.hint("敲敲门窗，拨动风铃，沿银线划出一段回声")
	else:
		f.hint("点信箱叠加一层声音，长按清空这一层")
