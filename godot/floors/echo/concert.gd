extends RefCounted
## A letterbox remembers one layer of the player's performance.
## Attacks sound immediately. Only released gestures enter a repeating voice.
const Shell := preload("res://floors/echo/shell.gd")
const CYCLE := 4.8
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
const BAR := 3.
const DURATION := BAR*8.
const HUES := [Vector3(.41,.83,1.),Vector3(1.,.44,.21),Vector3(.09,.88,.78),Vector3(1.,.57,.19),
	Vector3(.83,.31,.95),Vector3(.29,.71,1.),Vector3(1.,.34,.36),Vector3(1.,.78,.36)]
# Cue times follow the attacks of the hall recording, including the first
# six mallet strikes, sustained flute, and the space after the last chord.
# 0..2 are rails, 4..6 the landing instruments, 7..9 the letterboxes.
const CUES := [
	Vector2(.0,0),Vector2(.375,6),Vector2(.75,2),Vector2(1.125,1),Vector2(1.50,5),Vector2(2.25,4),
	Vector2(3.,7),Vector2(3.75,8),Vector2(4.5,9),Vector2(5.25,6),Vector2(6.,4),
	Vector2(11.32,5),Vector2(12.,1),Vector2(12.75,2),Vector2(15.,4),Vector2(16.09,8),
	Vector2(16.46,6),Vector2(17.2,5),Vector2(18.,7),Vector2(18.74,9),Vector2(19.51,6),
	Vector2(19.89,1),Vector2(20.28,2),Vector2(21.,5),
]
var stage := Letters.new()
var playing := false
var elapsed := .0
var bar := -1
var _started := -1.
var _stopped := -1.
var _last := -1
var _next := 0
var _pulse := .0
var _cycle := CYCLE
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


func _tempo(f: Node, seconds: float) -> void:
	# Keep each voice's current phrase position across the tempo change.
	for track: Array in voices:
		for note: Knock in track:
			note.next = f.clock+(note.next-f.clock)*seconds/_cycle
	for note in pending:
		note.next = f.clock+(note.next-f.clock)*seconds/_cycle
	_cycle = seconds


func toggle(f: Node) -> void:
	if playing:
		_stop(f)
	else:
		playing = true
		elapsed = 0.
		_started = f.clock
		_last = -1
		_next = 0
		_tempo(f,2.*BAR)
		_last_sound = f.sound.get_instance_id()
		f.sound.cue(&"hall_show")
	f.tick(0.)


func _stop(f: Node) -> void:
	if playing and _last_sound==f.sound.get_instance_id():
		f.sound.cue(&"show_stop")
	if playing:
		_stopped = f.clock
		_tempo(f,CYCLE)
	playing = false
	stage.hide()
	f.gallery._lines.set_shader_parameter("music",Vector4.ZERO)


func _accent(f: Node, part: int, now: float) -> void:
	var hall = f.gallery
	var landing = hall.landing
	var room = landing.listening
	if part<3:
		hall.ping(now,part,.71,true,.95)
	elif part<7:
		var p: Vector3 = room.contact(part)
		if f.touched<0: p = room.strike(f,f.at(p),part,now)
		room.times[part] = now
		hall.sound_wave(now,p,false,1.3,part)
		if part==f.WINDOW:
			room.glass.set_shader_parameter("contact",p)
			room.through = now
		elif part==f.BELL and f.touched!=f.BELL:
			room.sway = .83 if bar%2 else -.78
			room.release_bell(now)
	else:
		var slot := part-7
		_beat[slot] = now
		landing.notes[slot] = now
		hall.sound_wave(now,landing.mail[slot].position,false,.74,4)


func _score(f: Node, dt: float) -> void:
	var progress: float = f.clock-_started
	var next_time := maxf(elapsed,f.sound.show_time(progress))
	# When a slow Web frame advances the song farther than scene physics,
	# shift the recorded return times onto the same musical clock.
	var correction := dt-(next_time-elapsed)
	if absf(correction)>.00001:
		for track: Array in voices:
			for note: Knock in track: note.next+=correction
		for note in pending: note.next+=correction
	elapsed = next_time
	if elapsed>=DURATION:
		_stop(f)
		return
	var b := 4.*elapsed/BAR
	var beat := floori(b)
	bar = mini(7,beat/4)
	var in_bar := beat%4
	_tone = HUES[bar].lerp(HUES[(bar+1)%8],smoothstep(3.,4.,b-bar*4.))
	_strength = smoothstep(.0,.8,b)*(1.-smoothstep(29.3,32.,b))
	var hall = f.gallery
	# Jump to the currently audible accent after a dropped frame.
	var previous := _next
	while _next<CUES.size() and elapsed>=CUES[_next].x: _next+=1
	if _next>previous:
		_accent(f,int(CUES[_next-1].y),f.clock)
	if beat!=_last:
		_last = beat
		if in_bar==0:
			if bar in [2,4,6]: hall.secret = f.clock
			for i in 3: hall.landing.notes[i] = f.clock+.36*i
	if bar in [2,3]:
		hall.tracer = smoothstep(6.,11.32,elapsed)
		hall.ring_at = f.clock
	_pulse = exp(-4.3*(elapsed-CUES[maxi(0,_next-1)].x))
	hall._lines.set_shader_parameter("measure",b*.25)
	hall._lines.set_shader_parameter("music",Vector4(_tone.x,_tone.y,_tone.z,_strength*(.69+.25*_pulse)))
	stage.fly(b,_strength,_tone)


func _lighting(f: Node) -> void:
	var hall = f.gallery
	if not playing:
		var glint := .5+.5*cos(f.clock*3.)
		hall._lantern.material_override.set_shader_parameter("gain",1.19+.78*glint)
		return
	var b := 4.*elapsed/BAR
	var pulse := _pulse
	var shine := .49+.39*pulse
	var finale := smoothstep(23.6,28.,b)*(1.-smoothstep(30.,32.,b))
	hall._house.animate(f.clock,.84,shine,.98*finale)
	hall._lantern.material_override.set_shader_parameter("gain",1.33+.76*pulse+.88*finale)
	hall._flood.light_energy += .39*shine
	hall._hint_glow.light_energy += .73*shine
	hall._stars.material_override.set_shader_parameter("gain",.62+.42*pulse+1.21*finale)
	hall._lines.set_shader_parameter("flash",pulse*.4+finale*.41)
	# Keep the playing instruments under the hand throughout the performance.
	f.lens.angle -= .74*_strength*(1.-cos(TAU*b/16.))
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
	if pending.size()>=LIMIT: return
	var note := Knock.new()
	note.next = t+_cycle
	note.site = site
	note.kind = kind
	note.position = u
	note.rung = rung
	pending.append(note)
	_beat[selected] = t
	_swell = t


func commit(f: Node, branch: int) -> void:
	if branch==f.MAIL:
		selected = f._box
		_cleared = f.clock-f._struck_at>=.76
		_changed = f.clock
		if _cleared:
			voices[selected].clear()
			f.gallery.landing.notes[selected] = -8.
		_beat[selected] = f.clock
	elif branch==f.BELL:
		f.gallery.landing.listening.release_bell(f.clock)
	elif branch==f.PIPE:
		f.gallery.landing.listening.through = f.clock
	var layer: Array = voices[selected]
	for note in pending:
		if layer.size()==LIMIT: layer.pop_front()
		# Holding through an entire cycle must not produce a burst on release.
		if note.next<=f.clock: note.next += (1.+floor((f.clock-note.next)/_cycle))*_cycle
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


func pose(f: Node, dt: float) -> void:
	if playing: _score(f,dt)
	stage.listen(f.clock)
	var light_count := 0
	var score: MultiMesh = f.gallery.staff.multimesh
	for i in 3:
		for note: Knock in voices[i]:
			if f.clock>=note.next:
				_respond(f,note,i)
				note.next += (1.+floorf((f.clock-note.next)/_cycle))*_cycle
			var phase := 1.-clampf((note.next-f.clock)/_cycle,0.,1.)
			stage.deliver(i,note.site,phase)
			var p := Shell.spiral(7.2+phase*8.62,.662+.112*i,-1.14)
			var radius := p.distance_to(Shell.EYE)*(.0063+.01*exp(-12.*phase))
			var paint: Vector3 = COLOURS[i]
			score.set_instance_transform(light_count,Transform3D(Basis.from_scale(Vector3.ONE*radius),p))
			score.set_instance_color(light_count,Color(paint.x,paint.y,paint.z))
			light_count+=1
	score.visible_instance_count = light_count
	stage.settle()
	var u := fposmod(f.clock/_cycle,1.)
	var energy := exp(-3.48*(f.clock-_swell))
	var hall = f.gallery
	var focus := .54+.119*cos(TAU*u)+.32*energy
	hall.winding = 1.
	hall.current = f.tide_state
	if playing:
		u = fposmod(elapsed/BAR,1.)
		focus = .64+.13*cos(TAU*u)+.19*_pulse+.18*energy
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
	elif playing:
		if bar in [0,7]:
			f.hint("敲敲门窗，和它们合奏。再点灯停下")
		elif bar in [2,5]:
			f.hint("点信箱叠加一层声音，长按清空这一层")
		else:
			f.hint("")
	elif _stopped>=0. and f.clock-_stopped<4.:
		f.hint("再点一次灯，信里的鸟儿还会来",lamp(f))
	elif fposmod(f.clock,12.)<6.7:
		f.hint("点亮楼梯尽头的灯，听一场楼道音乐会",lamp(f))
	elif voices[0].is_empty() and voices[1].is_empty() and voices[2].is_empty():
		f.hint("敲敲门窗，拨动风铃，沿银线划出一段回声")
	else:
		f.hint("点信箱叠加一层声音，长按清空这一层")
