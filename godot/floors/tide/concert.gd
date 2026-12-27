extends RefCounted
## Four parts played with one finger. A note sustains until the other voices
## answer. An unhurried player can build the same chord one tap at a time.
const NAMES := ["车铃","雨棚","电线","果箱"]
const CUES := [&"bell",&"awning",&"wire",&"buoys"]
const PITCH := [.92,1.22,1.43,.77]
const BEAT := .75
const LENGTH := 16.*BEAT
const ANSWERS := [6.75,7.125,7.875,8.25,8.625]
const HOME := Vector3(.0,1.64,1.31)
var order: Array[int] = []
var performance: Array[int] = []
var live := false
var age := 0.
var passes := 0
var featured := -1
var _opening := Vector3.ZERO
var _hand := Vector3.ZERO
var _steer := Vector3.ZERO
var _spark := -12.
var _rumble := .0
var _rotation := .0
var voices := Vector4.ZERO
var struck := Vector4(-12.,-12.,-12.,-12.)
var playing := 0
var chorus_at := -12.
var selected := -1
var _last := -1
var _time := 0.
var _rest := Vector3.ZERO
var _pressure := .0
var _wind := Vector2.ZERO
var _in_hand := false


func trail(stage: Node, point: Vector2, start: bool) -> void:
	if start:
		_in_hand = true
		_last = -1
		_rest = stage.crest
	_pressure = clampf(point.distance_to(stage.origin)/284.,0.,1.)
	_wind = (point-stage.origin).limit_length(292.)/292.
	var sites: PackedVector2Array = stage.fork_points()
	var i := -1
	var nearest := 1.
	for k in sites.size():
		var radius := Vector2(119.,81.) if k!=2 else Vector2(83.,70.)
		var d := ((point-sites[k])/radius).length()
		if d<nearest:
			i = k
			nearest = d
	var u: float = stage.street.sparrows.along_wire(stage,point)
	var pluck: Vector3 = stage.street.sparrows.line_at(u)
	if point.distance_to(stage.at(pluck))<64.:
		i = 2
	var where: Vector2 = stage.lens.pixel(point)
	var ray: Vector3 = stage.lens.project_ray_normal(where)
	var aim: Vector3 = stage.lens.global_position+ray*((1.23-stage.lens.global_position.z)/ray.z)
	_hand = aim.clamp(Vector3(-3.88,.17,.75),Vector3(4.85,3.51,1.48))
	if not live:
		stage.crest = _hand
	stage.wave_edge = stage.at(stage.crest)
	selected = i
	if live:
		if start:
			_spark = age
			stage.sound.point(point)
			stage.sound.ripple(1.08)
		return
	if i<0:
		_last = -1
		return
	if i==_last or _time-struck[i]<.19:
		return
	_last = i
	struck[i] = _time
	if not order.has(i):
		order.append(i)
	playing |= 1<<i
	stage.sound.point(point)
	stage.sound.cue(CUES[i])
	stage.sound.ripple(PITCH[i])
	if i==2:
		stage._wire_u = u
	if i==3:
		stage.shop.splash(stage.clock)
	if playing==15:
		chorus_at = _time
		playing = 0
		age = .0
		live = true
		passes += 1
		_opening = stage.crest
		_steer = Vector3.ZERO
		_spark = -12.
		performance.assign(order)
		order.clear()
		stage.parade.begin(_opening)
		stage.sound.cue(&"street_show")


func let_go(stage: Node) -> void:
	_in_hand = false
	_last = -1
	selected = -1
	_rest = stage.crest


func perform(stage: Node, dt: float) -> void:
	_time += dt
	_rotation += dt*(-1. if live and performance[0]>=2 else 1.)
	if live:
		var fallback := _time-chorus_at
		age = stage.sound.show_time(fallback)
		if age>=LENGTH:
			_end(stage)
		else:
			_play(stage,dt)
			return
	for i in 4:
		var since := _time-struck[i]
		var lit := (playing&(1<<i))!=0
		var sustain := .43+.103*cos(i*1.79+_time*2.71) if lit else .0
		var roll := smoothstep(.0,.42,since)*(1.-smoothstep(.61,2.95,since))
		var accent := .12*_pressure if selected==i else .0
		var target := maxf(sustain,roll)
		voices[i] = lerpf(voices[i],clampf(target+accent,0.,1.),1.-exp(-13.*dt))
	if not _in_hand:
		_pressure = move_toward(_pressure,0.,3.*dt)
		_wind = _wind.lerp(Vector2.ZERO,1.-exp(-dt*4.))
		var home: Vector3 = stage.SOURCE+Vector3(-1.06+.54*sin(_time*1.23),.31*cos(_time*1.89),.75)
		_rest = _rest.lerp(home,1.-exp(-dt*2.31))
		stage.crest = _rest
	_arrange(stage,.0,.0)
	var words := "拨动车铃、雨棚、电线和果箱，让整条街合奏"
	if selected>=0:
		words = NAMES[selected]+"接住了风"
	elif playing>0:
		words = "还有谁也想加入？"
	elif passes>0:
		words = "换个顺序，再奏一遍"
	stage.hint(words)


func _arrange(stage: Node, chorus: float, paw: float) -> void:
	var air := voices.y
	var spin := voices.x
	var wire := voices.z
	var pan := clampf(.5+.431*sin(_time*2.49)+_wind.x*.17,.04,.96)
	for i in 4:
		var pennant: MeshInstance3D = stage.shop.tags[i]
		var hang := .34+.66*minf(1.,voices[i]*1.93)
		var pulse := _accent(age,performance.find(i)*BEAT+.4,.35) if featured==i else .0
		pennant.material_override.set_shader_parameter("air",Vector2(stage.clock+.2*voices[i],hang+.18*pulse))
	stage.shop.pose(stage.clock,stage.crest,1.,"wheels",spin,chorus*.31,0.)
	for i in 3:
		var amount := smoothstep(i*.24,i*.24+.45,air)
		stage.shop.awnings[i].pose(stage.clock,0.,amount*(.78+.22*sin(_time*4.-i-_wind.y)))
	var drift := Vector3(1.,stage.crest.x,_rotation)
	stage.shop.flotilla(stage.clock,true,voices.w,0.,0.,maxf(_pressure,chorus),INF,drift)
	stage.creatures.pose(stage.clock,paw,"wheels",spin,.32*chorus,.0,-1.,air)
	if wire>.003:
		var front: float = stage._wire_u if selected==2 else pan
		stage.street.sparrows.conduct(stage.clock,.04,front,wire*.32,wire,.0,_pressure)
	else:
		stage.street.sparrows.rest_line()
	stage.current.pose(stage.clock,stage.crest,1.,false,false,_in_hand)
	stage.current.wave.scale *= .63+.25*_pressure
	stage.coast.pose(stage.clock,.31+chorus*.65)
	stage._guide_light.position = stage.crest
	stage._guide_light.light_energy = .39+.28*chorus


func stop(stage: Node) -> void:
	if live:
		stage.sound.cue(&"show_stop")
		_end(stage)


func _end(stage: Node) -> void:
	live = false
	featured = -1
	voices = Vector4.ZERO
	age = .0
	_rest = HOME
	stage.crest = HOME
	stage.current.wave.rotation.y = .0
	stage.creatures.kitten.interest = .0
	stage.creatures.kitten.petted = .0
	stage._guide_light.light_color = Color("67dfff")
	stage.parade.hide()


func _accent(t: float, centre: float, half_width: float) -> float:
	return 1.-smoothstep(.0,half_width,absf(t-centre))


func _note(stage: Node, i: int) -> Vector3:
	match i:
		0: return stage.BELL+Vector3.BACK*.35
		1: return stage.EAVE+Vector3(.154,.27,.4)
		2: return stage.street.sparrows.line_at(stage._wire_u)+Vector3.BACK*.21
	return stage.FRUIT+Vector3(.0,.131,.32)


func _path(stage: Node, t: float) -> Vector3:
	if t<3.:
		var beat := mini(3,floori(t/BEAT))
		var start := _opening if beat==0 else _note(stage,performance[beat-1])
		var end := _note(stage,performance[beat])
		var f := smoothstep(.0,.596,t-beat*BEAT)
		return start.lerp(end,f)+Vector3(.0,.45,.56)*sin(PI*f)
	if t<6.:
		var points := [_note(stage,performance[3]),Vector3(-2.43,.56,2.34),Vector3(.61,.39,2.72),
				Vector3(3.51,1.3,1.83),Vector3(.37,2.07,1.72)]
		var i := mini(3,int((t-3.)/BEAT))
		var f := smoothstep(3.+BEAT*i,3.+BEAT*(i+1),t)
		return Vector3(points[i]).lerp(points[i+1],f)+Vector3.UP*(.49+.235*i)*sin(PI*f)
	var left := 1. if performance[0]<2 else -1.
	if t<8.25:
		var f := (t-6.)/2.25
		return Vector3(.37+3.09*left*sin(TAU*f),2.07+1.12*sin(2.*TAU*f)+.23*sin(PI*f),1.72+.77*sin(PI*f))
	var landing: Vector3 = stage.creatures.kitten.palm_point()
	var last := smoothstep(8.25,9.,t)
	var start := Vector3(.37,2.07,1.72)
	return start.lerp(landing,last)+Vector3(.0,.376,.221)*sin(PI*last)


func _play(stage: Node, dt: float) -> void:
	var t := age
	var rise := smoothstep(2.48,6.0,t)*(1.-smoothstep(8.22,9.0,t))
	var paw := smoothstep(8.48,8.98,t)*(1.-smoothstep(9.46,10.29,t))
	var close := smoothstep(7.96,9.56,t)*(1.-smoothstep(10.72,LENGTH,t))
	featured = performance[mini(3,int(t/BEAT))] if t<3. else -1
	var hit := _accent(t,_spark,.39)
	for onset: float in ANSWERS:
		hit = maxf(hit,_accent(t,onset,.23))
	var finish := smoothstep(8.26,9.14,t)
	for i in 4:
		var answer := _accent(t,performance.find(i)*BEAT+.37,.43)
		var aim := .46+.54*answer+.425*rise+.075*sin(TAU*t/BEAT+i)+.095*hit
		voices[i] = lerpf(voices[i],minf(aim,1.)*(1.-finish),1.-exp(-dt*15.))
	var head := _path(stage,t)
	var nudge := (_hand-head).limit_length(1.22) if _in_hand else Vector3.ZERO
	_steer = _steer.lerp(nudge,1.-exp(-dt*7.8))
	head+=_steer*(1.-finish)*.69
	head.y+=.146*hit*rise
	var travel: Vector3 = head-stage.crest
	stage.crest = head
	stage.creatures.kitten.interest = close
	stage.creatures.kitten.petted = smoothstep(9.,9.31,t)*(1.-smoothstep(9.75,10.59,t))
	_arrange(stage,rise,paw)
	_flight(stage,rise,hit)
	var light := smoothstep(8.91,9.19,t)*(1.-smoothstep(10.73,11.16,t))
	var palm: Vector3 = stage.creatures.kitten.palm_point()
	var pearl: Vector3 = stage.creatures.kitten.wrist.global_transform*Vector3(.139,-.081,.0)
	var rise_again := smoothstep(10.43,LENGTH,t)
	var release := palm.lerp(HOME,rise_again)+Vector3.UP*.409*sin(PI*rise_again)
	if t>8.91:
		stage.crest = release
		stage.current.pose(stage.clock,release,1.,false,false,false)
		stage._guide_light.position = (pearl+Vector3(.036,.042,.093)).lerp(release,rise_again)
	var little := 1.-smoothstep(8.37,9.22,t)+smoothstep(10.74,LENGTH,t)
	stage.current.wave.scale*=.001+little*(1.+.26*hit-.31*rise_again)
	for i in 3:
		var tail := 1.-smoothstep(8.45+.12*i,9.07+.12*i,t)+smoothstep(10.65+.15*i,11.37+.15*i,t)
		stage.current.fish[i].scale *= maxf(.001,tail)
	var turn := PI if travel.x<-.004 and t<8.83 else 0.
	_rumble = lerpf(_rumble,turn,1.-exp(-dt*9.))
	stage.current.wave.rotation.y = _rumble
	stage.parade.stream(head,t,dt,smoothstep(.0,.33,t)*(1.-smoothstep(8.46,9.2,t)),rise,pearl.lerp(release,rise_again),light)
	stage._guide_light.light_energy = .38+.56*rise-.14*light
	stage._guide_light.light_color = Color("67dfff").lerp(Color("ffce68"),light)
	var eye := Vector3(.22,2.62,8.34)+Vector3(.63*sin(t*1.19),-.34*rise,-.46*rise)*smoothstep(.0,1.,t)
	var aim := Vector3(.63,1.53,.91).lerp(head,.16*rise)
	eye.x = lerpf(eye.x,.22,smoothstep(9.,12.,t))
	stage.lens.look_at_from_position(eye.lerp(Vector3(-.57,1.19,3.41),close),
			aim.lerp(Vector3(-1.72,.768,.93),close))
	stage.lens.angle = 45.6-11.3*close
	stage.lens.force_update_transform()
	stage.hint("跟着浪，拨一拨风" if t>3. and t<5.8 else "")


func _flight(stage: Node, rise: float, kick: float) -> void:
	if rise<.001:
		return
	for i in stage.creatures.swimmers.size():
		var animal: MeshInstance3D = stage.creatures.swimmers[i]
		if not animal.visible:
			continue
		var phase: float = age*2.02+i*1.83
		var leftward := smoothstep(3.,6.6,age)
		var head: Vector3 = animal.position
		head.x += rise*(.62*cos(phase)-leftward*(2.23+.73*(i%4)))
		head.y += rise*((.62 if i<5 else -.18)+.28*sin(phase)+kick*.13)
		head.z += rise*(.71+.38*sin(phase*1.28))
		animal.position = head
		animal.rotation.z += rise*.29*cos(phase)
		if i<3:
			var material: ShaderMaterial = stage.shop.spokes[i]
			material.set_shader_parameter("crown",head-stage.WHEELS[i])
			material.set_shader_parameter("hull",animal.basis)
