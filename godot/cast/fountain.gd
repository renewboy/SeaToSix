extends Node3D
## Each cast belongs to one sheet. A pair of calves answers the outer
## sheets; the youngest follows the middle one and calls the mother.
const Batch := preload("res://world/details/surface.gd")
const CLOUD := preload("res://cast/blow.gdshader")
const LIGHT := preload("res://cast/sundog.gdshader")
const WATER := preload("res://world/horizon/ripples.res")
const GROUPS := [[0,3],[1],[2,4]]
const SHOW := 5.
const MOTHER := 5
const G := 9.81
const ANSWERS := [.39,.86,1.32,1.84,2.72,3.19]
var jets: Array[MeshInstance3D] = []
var beads: Array[MeshInstance3D] = []
var centres := PackedVector2Array()
var bow := MeshInstance3D.new()
var order: Array[int] = []
var answered: Array[int] = []
var showing := false
var age := 0.
var turns := 0
var level := .0
var gust := .0
var _clock := 0.
var _at := PackedFloat32Array()
var _wind := PackedFloat32Array()
var _power := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _sources := PackedVector3Array()
var _heard := 0
var _start := 0.
var _accents := Vector3.ZERO
var _blown := Vector3.ZERO
var _last_sound := -12.
var _filled := Vector3.ZERO


func build() -> void:
	var cloud := _spray()
	var droplet := SphereMesh.new()
	droplet.height = 2.
	droplet.radius = 1.
	droplet.radial_segments = 24
	droplet.rings = 14
	for i in 3:
		var bead := MeshInstance3D.new()
		bead.mesh = droplet
		var dye := ShaderMaterial.new()
		dye.shader = preload("res://cast/dewdrop.gdshader")
		bead.material_override = dye
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beads.append(bead)
		centres.append(Vector2.ZERO)
		add_child(bead)
	for i in 6:
		var jet := MeshInstance3D.new()
		jet.mesh = cloud
		var shade := ShaderMaterial.new()
		shade.shader = CLOUD
		shade.set_shader_parameter("extra",.438 if i==MOTHER else .0)
		shade.set_shader_parameter("ripples",WATER)
		jet.material_override = shade
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jet.custom_aabb = AABB(Vector3(-6,-1,-3),Vector3(12,6,6))
		add_child(jet)
		jets.append(jet)
		_sources.append(Vector3.ZERO)
		_at.append(-10.)
		_power.append(0.)
		_speed.append(0.)
		_wind.append(0.)
	var arch := PlaneMesh.new()
	arch.size = Vector2(12.,4.)
	arch.orientation = PlaneMesh.FACE_Z
	arch.subdivide_width = 96
	arch.subdivide_depth = 4
	bow.mesh = arch
	bow.position = Vector3(8.17,-4.12,2.97)
	bow.extra_cull_margin = 5.
	bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky := ShaderMaterial.new()
	sky.shader = LIGHT
	sky.set_shader_parameter("ripples",WATER)
	bow.material_override = sky
	add_child(bow)
	reset()


func _spray() -> ArrayMesh:
	var g := Batch.new()
	for seed_no in 13:
		for j in 37:
			for side in 6:
				var a := TAU*side/6.
				var radial := Vector3(cos(a),0.,sin(a))
				g.vertex(radial,radial,Color.WHITE,Vector2(j/36.,side/6.),Vector2(0.,seed_no+.03))
				if j:
					var k := g.vertices.size()-1
					var end := k-side+(side+1)%6
					g.quad(k-6,k,end,end-6)
	for i in 216:
		var top := g.vertices.size()
		var spec := Vector2(1.,i+.7)
		g.vertex(Vector3.UP,Vector3.UP,Color.WHITE,Vector2.ZERO,spec)
		g.vertex(Vector3.DOWN,Vector3.DOWN,Color.WHITE,Vector2.ZERO,spec)
		for band in 3:
			var angle := (band+1)*PI/4.
			for j in 7:
				var p := Vector3(sin(angle),cos(angle),0.).rotated(Vector3.UP,TAU*j/7.)
				g.vertex(p,p,Color.WHITE,Vector2.ZERO,spec)
				var first := top+2+band*7
				var next := first+(j+1)%7
				if band==0:
					g.triangle(top,first+j,next)
				else:
					g.quad(first+j-7,next-7,next,first+j)
				if band==2:
					g.triangle(top+1,next,first+j)
	for i in 42:
		var first := g.vertices.size()
		for q: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			g.vertex(Vector3(q.x*2.-1.,q.y*2.-1.,0.),Vector3.BACK,Color.WHITE,q,Vector2(2.,i+.317))
		g.quad(first,first+1,first+2,first+3)
	# Two pulses of foam catch the sun at the blowhole.
	for i in 2:
		for j in 49:
			for k in 2:
				var r := Vector3(cos(TAU*j/48.),sin(TAU*j/48.),.0)
				g.vertex(r,r,Color.WHITE,Vector2(j/48.,k),Vector2(3.,i+.17))
			if j:
				var end := g.vertices.size()-1
				g.quad(end-3,end-2,end,end-1)
	return g.bake()


func reset() -> void:
	order.clear()
	answered.clear()
	showing = false
	age = 0.
	level = 0.
	gust = 0.
	_clock = 0.
	_accents = Vector3.ZERO
	_blown = Vector3.ZERO
	_filled = Vector3.ZERO
	_heard = 0
	_last_sound = -12.
	_at.fill(-10.)
	for jet in jets:
		jet.hide()
	bow.hide()


func _launch(index: int, force: float, wind: float, delay := .0) -> void:
	_at[index] = _clock+delay
	_power[index] = force
	_wind[index] = wind
	_speed[index] = .0


func _answer(panel: int, power: float, wind: float) -> void:
	var delay := 0.
	for i: int in GROUPS[panel]:
		_launch(i,power,wind,delay)
		delay+=.229


func cast(stage: Node, panel: int, stroke: Vector2) -> void:
	var force := clampf(.32+maxf(.0,-stroke.y)/214.+stroke.length()/848.,.32,1.)
	var wind := clampf(stroke.x/127.,-1.34,1.34)
	_accents[panel] = force
	_blown[panel] = wind
	_answer(panel,force,wind)
	if _clock-_last_sound>.34:
		stage.sound.point(stage.start)
		stage.sound.cue(&"spout",1.13-.24*force)
		_last_sound = _clock
	if showing:
		return
	if not order.has(panel):
		order.append(panel)
	if order.size()==3:
		answered.assign(order)
		order.clear()
		age = .0
		_start = _clock
		showing = true
		turns+=1
		_heard = 0
		stage.sound.cue(&"pod_show")


func advance(stage: Node, dt: float) -> void:
	_clock += dt
	var aim: float = stage.pull.x/174. if stage.hold>=0 else .0
	gust = lerpf(gust,clampf(aim,-1.,1.),1.-exp(-dt*8.))
	for i in 3:
		var caught := order.has(i)
		if showing:
			caught = age<ANSWERS[answered.find(i)+1]
		_filled[i] = move_toward(_filled[i],float(caught),dt*4.3)
	if not showing:
		return
	age = stage.sound.show_time(_clock-_start)
	while _heard<ANSWERS.size() and age>=ANSWERS[_heard]:
		if _heard==0 or _heard==4:
			_launch(MOTHER,1.,.42*gust-.46)
		elif _heard<4:
			var panel := answered[_heard-1]
			_answer(panel,.62+.38*_accents[panel],_blown[panel]*.41+(1.-panel)*.87)
		else:
			for i in 3:
				_answer(i,.9,(1.-i)*.95)
		_heard+=1
	level = smoothstep(.67,1.78,age)*(1.-smoothstep(3.83,4.95,age))
	if age>=SHOW:
		showing = false
		level = 0.


func pick(p: Vector2) -> int:
	for i in centres.size():
		if p.distance_squared_to(centres[i])<38.*38.:
			return i
	return -1


func paint(ocean: Node2D, sheets: Array) -> void:
	# A cool dew bead becomes amber when the sheet takes its turn. It
	# hangs from the same cloth coordinate used for a fingertip grab.
	for i in 3:
		var bead := beads[i]
		var hem: Vector2 = sheets[i].hem()
		var glint := _clock*3.72+i*2.41
		var size := .095+.048*_filled[i]+.008*sin(glint)
		var swing := .135*sin(glint)+.24*gust
		centres[i] = hem+Vector2(sin(swing),cos(swing))*size*131.
		bead.position = Vector3(centres[i].x*.01,-centres[i].y*.01,3.56)
		bead.rotation.z = swing
		bead.scale = Vector3.ONE*size
		bead.material_override.set_shader_parameter("drop",Vector2(_filled[i],glint))
	bow.visible = level>.002
	if bow.visible:
		bow.material_override.set_shader_parameter("sky",Vector3(level,_clock,gust))
	for i in 6:
		var t := _clock-_at[i]
		var jet := jets[i]
		jet.visible = t>=0. and t<2.72
		if not jet.visible:
			continue
		var origin: Vector2 = ocean.spout(i)
		jet.position = Vector3(origin.x*.01,-origin.y*.01,3.42+.071*i)
		if _speed[i]==.0:
			_sources[i] = jet.position
			var ceiling := maxf(.59,origin.y*.01-.42)
			var height := (.29+.71*_power[i])*(2.86 if i==MOTHER else 1.86)
			_speed[i] = sqrt(2.*G*minf(height,ceiling))
		var shader: ShaderMaterial = jet.material_override
		shader.set_shader_parameter("breath",Vector4(t,_speed[i],_wind[i]+.62*gust,_power[i]))
		shader.set_shader_parameter("drift",jet.position-_sources[i])
		shader.set_shader_parameter("dusk",level)
		if t>(1.21 if i==MOTHER else .77)+2.*_speed[i]/G:
			jet.hide()


func prompt(held: bool) -> String:
	if showing:
		return "左右牵动布边，让水雾追着风走"
	if held:
		return "抬得越高，水花越高"
	if order.size()==2:
		return "还有一块布在等风"
	if order.size()==1:
		return "再抖抖别处，听小鲸接着回答"
	if turns>0:
		return "再换个顺序，给鲸群送一阵风"
	return "鲸落满巷　抖起三块布，唤醒鲸群"
