extends Node3D
## A stitch lifts off the bed. The jellyfish breathe in time with the cloth.
## The armature belongs to the room. This object owns only the floating school.
const Surface := preload("res://world/details/surface.gd")
const Art := preload("res://ui/stitch_art.gd")
const MINNOW := preload("res://cast/minnow.res")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const POSITIONS := [
	Vector3(-.622,1.507,1.675),Vector3(.866,1.434,1.46),Vector3(-.343,1.736,1.285),
	Vector3(1.159,1.803,.94),Vector3(-1.186,1.275,.938),Vector3(-.673,1.292,1.992),
	Vector3(.604,1.658,1.45),Vector3(-1.197,1.772,.674),Vector3(.693,1.228,2.058)]
const TONES := [Color("32c8db"),Color("ff9163"),Color("f8ca78"),Color("8a9ff1"),Color("48daca")]
const THREADS := [Vector2(.254,.656),Vector2(.421,.641)]
const PER_SCHOOL := 11
var lamps: Array[MeshInstance3D] = []
var _skins: Array[ShaderMaterial] = []
var _starts: Array[Vector3] = []
var _sizes: Array[float] = []
var _swarm: Array[MultiMeshInstance3D] = []
var _bubbles := MultiMeshInstance3D.new()
var _spray := ShaderMaterial.new()
var _stage: Node
var _wake: OmniLight3D
var _time := .0
var _duration := 0.
var _side := -1.
var _force := .0
var _point := Vector3.ZERO
var _origin := Vector2.ZERO
var _grasp := Vector3.ZERO
var _offset := Vector3.ZERO
var _flashed := -1
var _pulse_at := -10.
var _motifs: Array[int] = []
var _sequence := 0
var _turn := 0.
var _gust := .0
var _aim := .0
var _colour := 0
var _toward := Vector3.ZERO
var _water := ShaderMaterial.new()
var _last_force := .0
var _last_throw := -10.
var exchange := false
var _sounded := false
var _dusk := .0
var _passed := -10.
var returned := 0
var _receiving := 0
var _give_size := 1.
var _tip := Vector2.ZERO
var selected := -1
var count := 0
var matched := false
var swell := .0


func _jelly() -> ArrayMesh:
	var g := Surface.new()
	# A bell with a fluted lip and six folded oral arms inside it.
	for j in 23:
		var v := j/22.
		var cap := v*1.871
		for i in 85:
			var u := i/84.
			var a := TAU*u
			var dir := Vector3(cos(a),0,sin(a))
			var reach := .394+.023*cos(12.*a)*v
			var normal := Y*cos(cap)+dir*sin(cap)
			var p := dir*reach*sin(cap)+Y*(.361*cos(cap)+.015*sin(12.*a)*v*v)
			g.vertex(p,normal,Color.WHITE,Vector2(u,v))
			if i*j>0:
				var k := g.vertices.size()-1
				g.quad(k-86,k-85,k,k-1)
	for i in 6:
		var angle := TAU*i/6.
		var vec := Vector3(cos(angle),0,sin(angle))
		for j in 28:
			var v := j/27.
			var dir := vec.rotated(Y,v*3.64)
			var p := dir*(.12-.069*v)-Y*((.57+.13*cos(3.91*i))*v-.12)
			for k in 6:
				var u := k/5.-.5
				var length := (.108+.048*sin(v*19.+i))*(1.-v*.86)
				var w := p+dir.cross(Y)*length*u+dir*.033*sin(19.*v+3.*u+i)
				g.vertex(w,dir,Color.WHITE,Vector2(u+.5,v),Vector2(1.,i))
				if j*k>0:
					var idx := g.vertices.size()-1
					g.quad(idx-7,idx-6,idx,idx-1)
	for i in 11:
		var a := TAU*i/11.
		var dir := Vector3(cos(a),0,sin(a))
		var root := dir*.25
		var length := .79+.182*cos(i*3.13)
		for j in 23:
			var v := (j+1.)/23.
			var next := dir*(.25+.059*sin(9.*v+i))-Y*(v*length)
			var begin := g.vertices.size()
			g.rod(root,next,.0061*(1.14-v),Color.WHITE,5,.0057*(1.12-v))
			for k in range(begin,g.vertices.size()):
				g.response[k] = Vector2(2.,i)
			root = next
	return g.bake()


func _shoal() -> void:
	for bank in 2:
		var crew := MultiMeshInstance3D.new()
		var flock := MultiMesh.new()
		flock.transform_format = MultiMesh.TRANSFORM_3D
		flock.mesh = MINNOW
		flock.instance_count = PER_SCHOOL
		crew.multimesh = flock
		crew.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pigment := ShaderMaterial.new()
		pigment.shader = preload("res://cast/minnow.gdshader")
		pigment.set_shader_parameter("ordinal",2 if bank==0 else 1)
		crew.material_override = pigment
		crew.extra_cull_margin = .5
		_swarm.append(crew)
		add_child(crew)
	var air := MultiMesh.new()
	air.transform_format = MultiMesh.TRANSFORM_3D
	var plane := QuadMesh.new()
	plane.size = Vector2(2.,2.)
	air.mesh = plane
	air.instance_count = 148
	for i in air.instance_count:
		air.set_instance_transform(i,Transform3D.IDENTITY)
	_bubbles.multimesh = air
	_bubbles.extra_cull_margin = 5.
	_spray.shader = preload("res://floors/home/lamp_bubbles.gdshader")
	_bubbles.material_override = _spray
	_bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubbles)


func build(actor: Node) -> void:
	_stage = actor
	for i in range(22):
		if actor.unlocked.has(i):
			_motifs.append(i)
	if _motifs.is_empty():
		_motifs.assign([16,17])
	var shape := _jelly()
	for i in POSITIONS.size():
		var tint := ShaderMaterial.new()
		tint.shader = preload("res://floors/home/medusa.gdshader")
		tint.set_shader_parameter("phase",i*3.017)
		var sampler = actor.cloth.get_shader_parameter("sampler_art")
		if sampler:
			tint.set_shader_parameter("sampler_art",sampler)
		var jelly: MeshInstance3D = actor.piece(self,shape,Vector3.ZERO,tint)
		jelly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jelly.extra_cull_margin = .75
		jelly.hide()
		lamps.append(jelly)
		_skins.append(tint)
		_starts.append(Vector3.ZERO)
		_sizes.append(.0)
	_shoal()
	_wake = actor.fill_at(Vector3.ZERO,Color("ffc466"),.0,1.43)
	_wake.reparent(self,false)
	var panel := QuadMesh.new()
	panel.size = Vector2(2.,2.)
	_water.shader = preload("res://floors/home/sea_window.gdshader")
	_water.render_priority = -117
	_water.set_shader_parameter("centre",actor.room.global_position)
	var window: MeshInstance3D = actor.piece(self,panel,Vector3.ZERO,_water)
	window.extra_cull_margin = 9.
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func emit_swarm(side: int, strength: float, together: bool, source := -1) -> void:
	var current := count if visible else 0
	exchange = source<0 and _stage.clock-_last_throw<5.8 and (_last_force>=.68)!=(strength>=.68) and (side==0)!=(_side<0.)
	if source<0:
		_last_force = strength
		_last_throw = _stage.clock
	_sequence += 1
	_time = 0.
	_side = -1. if side==0 else 1.
	_force = strength
	matched = together
	count = POSITIONS.size() if together else (6 if exchange else (4 if strength>=.68 else 2))
	_duration = 9.2 if together else 5.3+strength
	_flashed = -1
	_pulse_at = -10.
	_passed = -10.
	_gust = 1.
	_aim = -.29*_side
	_sounded = false
	show()
	for i in lamps.size():
		var spot := 1 if _side>0. else 0
		var uv: Vector2 = _source_uv(source) if source>=0 else Vector2(.29+.37*spot,.61)
		if i>0:
			uv += Vector2(.065*cos(i*3.4),-.031*i)
		if i==0:
			_point = _stage.cloth_at(uv)
		if i<current and lamps[i].visible:
			_starts[i] = lamps[i].position
			_sizes[i] = lamps[i].scale.x
		else:
			_starts[i] = _stage.cloth_at(uv)
			_sizes[i] = 0.
		var pick := (_colour+_sequence+i+int(_side>0.))%TONES.size()
		_skins[i].set_shader_parameter("silk",TONES[pick])
		var id := _motifs[(source-2+i)%_motifs.size()] if source>=2 else _motifs[(_sequence+i-1)%_motifs.size()]
		_skins[i].set_shader_parameter("stitch",Art.slot(id))
	_wake.light_color = TONES[(_sequence+_colour)%TONES.size()]


func bead(i: int) -> Vector2:
	return _stage.at(lamps[i].to_global(Y*.115))


func _source_uv(i: int) -> Vector2:
	if i<2:
		return THREADS[i]
	return Vector2(.052,.058)+Art.slot(_motifs[i-2])*Vector2(.896,.5)


func stitch(i: int) -> Vector2:
	return _stage.at(_stage.room.position+_stage.cloth_at(_source_uv(i)))


func colour_from_shelf(which: int) -> void:
	if which==0:
		_aim = -_aim
		_gust = 1.
		return
	_colour = (1 if which==1 else (_colour+1)%TONES.size())
	for i in count:
		_skins[i].set_shader_parameter("silk",TONES[(_colour+i)%TONES.size()])
	_wake.light_color = TONES[_colour]


func pick(p: Vector2) -> bool:
	if _stage.peek>.02 or _stage.looking or p.distance_to(_stage.thread_point())<72.:
		return false
	for side in 2:
		if p.distance_to(_stage.hem_point(side))<_stage.GRASP_RADIUS:
			return false
	var closest := 1.
	selected = -1
	if visible:
		for i in count:
			if not lamps[i].visible:
				continue
			var width := bead(i).distance_to(_stage.at(lamps[i].to_global(X*.44)))
			var score := bead(i).distance_to(p)/maxf(49.,width)
			if score<closest:
				closest = score
				selected = i
	if selected<0:
		var choices := 2+_motifs.size() if _stage._sewn>0 else 2
		for i in choices:
			var score := p.distance_to(stitch(i))/(55. if i<2 else 34.)
			if score<closest:
				closest = score
				selected = lamps.size()+i
	if selected<0:
		return false
	_origin = p
	_tip = p
	_offset = Vector3.ZERO
	_grasp = lamps[selected].position if selected<lamps.size() else _stage.cloth_at(_source_uv(selected-lamps.size()))
	_stage.wave_edge = p
	_stage.sound.point(p)
	_stage.sound.take()
	return true


func drag(p: Vector2) -> void:
	var lens: Camera3D = _stage.lens
	_tip = p
	var depth := -lens.to_local(to_global(_grasp)).z
	_offset = (lens.project_position(lens.pixel(p),depth)-lens.project_position(lens.pixel(_origin),depth)).limit_length(.795)
	_stage.wave_edge = p


func cancel() -> void:
	selected = -1
	_offset = Vector3.ZERO


func release(p: Vector2) -> void:
	drag(p)
	if selected>=lamps.size():
		var source := selected-lamps.size()
		var side := int(_source_uv(source).x>.49)
		emit_swarm(side,.37+minf(.48,_offset.length()),false,source)
		_stage.sound.cue(&"thread")
	else:
		_flashed = selected
		_pulse_at = _stage.clock
		_toward = lamps[selected].position
		_aim = clampf(_offset.x*1.92,-1.,1.)
		_gust = 1.
		_stage.sound.point(p)
		_stage.sound.ripple(1.04+.061*selected)
		# Pass the lantern back to a particular hand. Her lift launches
		# the returning shoal from that corner of the real sheet.
		for hand in 2:
			if p.distance_to(_stage.receive_point(hand))<114. and p.distance_to(_origin)>30.:
				_give_size = _held_size()
				_passed = _stage.clock
				_receiving = hand
				returned += 1
				_duration = maxf(_duration,_time+3.19)
				_wake.light_color = Color("ffae5e")
				_stage.sound.flap(.41)
				break
	cancel()


func _held_size() -> float:
	var d := minf(_tip.distance_to(_stage.receive_point(0)),_tip.distance_to(_stage.receive_point(1)))
	return .51+.49*smoothstep(32.,212.,d)


func backwash() -> Vector2:
	var t: float = _stage.clock-_passed
	var u := smoothstep(.41,1.93,t)
	return Vector2(u,.165*sin(PI*u)) if visible and t<1.93 else Vector2.ZERO


func reply() -> float:
	if not visible:
		return 0.
	var t: float = _stage.clock-_passed
	return .368*exp(-pow((t-.53)/.26,2.))


func _beside_face(p: Vector3, radius: float) -> Vector3:
	var q: Vector2 = _stage.at(to_global(p))
	var face: Vector2 = _stage.at(_stage.grandma.face_center)
	var delta := q-face
	var r := 91.+radius
	if absf(delta.x)>=r or delta.y>=r*.81:
		return p
	var lens: Camera3D = _stage.lens
	var depth := -lens.to_local(to_global(p)).z
	var shift := 1.-smoothstep(r*.50,r,absf(delta.x))
	q.y = lerpf(q.y,maxf(q.y,face.y+r*.87),shift)
	return to_local(lens.project_position(lens.pixel(q),depth))


func _position(i: int, u: float) -> Vector3:
	var out: Vector3 = POSITIONS[i]
	if _side>0.:
		out.x = -out.x+.056
	var a := _turn+i*2.61
	out.y += .084*sin(2.14*a)+.026*sin(4.19*a)+_force*.036
	out.x += .088*sin(.92*a)+.092*_aim
	out.z += .107*cos(.49*a)
	# Leave the pair of hands and her smile visible, independently of
	# the throw camera's rise. The player may still bring a lamp closer.
	var lens: Camera3D = _stage.lens
	var logical: Vector2 = _stage.at(to_global(out))
	var face: Vector2 = _stage.at(_stage.grandma.face_center)
	var depth := -lens.to_local(to_global(out)).z
	var radius := 144. if i==0 else 89.
	if out.x<.0:
		logical.x = clampf(logical.x,radius,face.x-102.-radius)
	else:
		logical.x = clampf(logical.x,face.x+104.+radius,1600.-radius)
	logical.y = maxf(logical.y,52.+radius)
	out = to_local(lens.project_position(lens.pixel(logical),depth))
	var p := _starts[i].lerp(out,u)
	p.y += .112*sin(PI*u)
	if i==selected:
		p = _grasp+_offset
		p.y = clampf(p.y,1.066,2.08)
		p.x = clampf(p.x,-1.263,1.244)
	elif i==_flashed:
		p = _toward.lerp(p,smoothstep(.09,1.32,_stage.clock-_pulse_at))
		var carried: float = _stage.clock-_passed
		var v := backwash().x
		if carried>=1.93:
			v = 1.
		var edge := .043+.21*sin(PI*v)
		var uv := Vector2(edge if _receiving==0 else 1.-edge,v)
		var seam: Vector3 = _stage.cloth_at(uv)
		var meet := smoothstep(.0,.38,carried)*(1.-smoothstep(1.81,2.98,carried))
		p = p.lerp(seam+Vector3(.0,.065+.061*sin(PI*v),.012),meet)
	return _beside_face(p,radius)


func _swim() -> void:
	for j in _swarm.size():
		var school := _swarm[j]
		var flock := school.multimesh
		var total := PER_SCHOOL if matched else (7 if exchange else (4 if count==4 else 2))
		flock.visible_instance_count = total
		var ink: ShaderMaterial = school.material_override
		ink.set_shader_parameter("clock",_stage.clock+1.88*j)
		for i in total:
			var offset := _turn*1.72-i*.144+.37*sin(i*3.71)+PI*j
			var lane := 1.12+.103*sin(i*3.51)
			var x := _side*lane*cos(offset)
			var y := 1.356+.281*sin(2.*offset+i*.08)+.072*sin(5.3*i)
			var z := 1.57+.257*sin(offset)
			var p := Vector3(x,y,z)
			var u := smoothstep(.07*i,1.59+.072*i,_time)
			p = _point.lerp(p,u)
			var centre := selected if selected>=0 and selected<lamps.size() else _flashed
			if centre>=0:
				var target := lamps[centre].position
				var orbit := .26*Vector3(cos(offset),.61*sin(offset),.45*cos(offset))
				var approach := 1. if selected==centre else (1.-smoothstep(.43,1.99,_stage.clock-_pulse_at))
				p = p.lerp(target+orbit,approach*.87)
			p = _beside_face(p,24.)
			var forward := Vector3(-_side*lane*sin(offset),.52*cos(2.04*offset+i*.08),.32*cos(offset)).normalized()
			var right := forward.cross(Y).normalized()
			var size := (.00082+.00023*sin(i*1.6))*smoothstep(.04,.39,u)*swell
			var facing := Basis(forward,right.cross(forward),right).scaled(Vector3.ONE*maxf(.000001,size))
			flock.set_instance_transform(i,Transform3D(facing,p))


func _light() -> void:
	var dusk := maxf(.31*swell,_dusk)
	_water.set_shader_parameter("high",_dusk)
	_water.set_shader_parameter("clock",_stage.clock)
	_water.set_shader_parameter("portrait",_stage.grandma.face_center-global_position)
	_water.set_shader_parameter("far_left",_stage.draped)
	_water.set_shader_parameter("far_right",_stage.final_corner)
	_stage.sun.light_energy *= 1.-.69*dusk
	_stage.environment.ambient_light_color = _stage.environment.ambient_light_color.lerp(Color("396d88"),.73*dusk)
	_stage.warmth.light_energy += .46*dusk
	_stage.warmth.light_color = _stage.warmth.light_color.lerp(Color("ffab58"),dusk)
	_stage.lamp.light_color = _stage.lamp.light_color.lerp(Color("80ddec"),.82*dusk)
	_stage.reflections.visible = true
	_stage.caustics.set_shader_parameter("swell",maxf(_stage.caustics.get_shader_parameter("swell"),.81*dusk))
	_wake.position = lamps[maxi(0,_flashed)].position
	_wake.light_energy = .46*swell*(1.+_gust)+.79*backwash().y
	_spray.set_shader_parameter("clock",_stage.clock)
	_spray.set_shader_parameter("tide",dusk)
	_spray.set_shader_parameter("gust",_aim)
	_spray.set_shader_parameter("seed_point",_point)


func pose(dt: float) -> void:
	if not visible:
		return
	if _stage.phase!=_stage.FOLD or _stage.looking:
		count = 0
		_dusk = 0.
		hide()
		cancel()
		return
	if selected<0:
		_time += dt
	_turn += dt*(.593+.16*_stage._fan_speed)
	_gust = move_toward(_gust,.0,dt*.76)
	var fade := smoothstep(_duration-1.81,_duration,_time)
	swell = smoothstep(.0,.84,_time)*(1.-fade)
	var rise := 1. if matched else (.74 if exchange else .0)
	_dusk = lerpf(_dusk,rise*smoothstep(.0,2.34,_time)*(1.-fade),1.-exp(-dt*5.1))
	if _time>1.26 and not _sounded and (matched or exchange):
		_sounded = true
		_stage.sound.point(bead(0))
		_stage.sound.cue(&"home_shell")
	for i in lamps.size():
		var node := lamps[i]
		if i>=count:
			node.hide()
			continue
		var u := smoothstep(.0 if _sizes[i]>0. else .21*i,1.52+.218*i,_time)
		var size := .458 if i==0 else .176+.115*(.5+.5*cos(i*7.71))
		var scale_up := lerpf(_sizes[i],size,smoothstep(.0,.64,u))*(1.-fade)
		if i==selected:
			scale_up *= _held_size()
		elif i==_flashed:
			var age: float = _stage.clock-_passed
			var touch := lerpf(_give_size,.35,smoothstep(.0,.37,age))
			scale_up *= lerpf(touch,1.,smoothstep(1.82,2.94,age))
		node.visible = scale_up>.00035
		node.scale = Vector3.ONE*maxf(.0001,scale_up)
		node.position = _position(i,u)
		node.rotation = Vector3(.07*cos(_turn+i),-.118+.24*sin(_turn*1.4+i),-.2*sin(_turn*1.49+i))
		var pulse := exp(-3.*maxf(.0,_stage.clock-_pulse_at)) if i==_flashed else 0.
		_skins[i].set_shader_parameter("ping",maxf(pulse,float(i==selected)*.7))
		_skins[i].set_shader_parameter("glow",swell)
		_skins[i].set_shader_parameter("lean",Vector2(_aim*_gust,_offset.y))
		_skins[i].set_shader_parameter("clock",_turn)
	_swim()
	_light()
	if _time>=_duration:
		hide()
		count = 0


func guide() -> String:
	if selected>=0:
		return "牵着水母游一圈，送到外婆手边" if selected<lamps.size() else "拉一拉，让针脚游起来"
	if visible and _stage.clock-_passed<2.1:
		return "接住了，外婆也送来一朵浪"
	if visible and _time>1.59 and swell>.3:
		if matched or exchange:
			return "摸一下水母，看小鱼怎样跟过来"
		return "换只手，一轻一重接着抖" if _sequence%2 else "趁外婆抬手，和她一起抖"
	return ""
