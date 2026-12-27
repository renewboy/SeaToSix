extends RefCounted
## The glazed return, chime and door all sit on the two side walls of the landing.
const Lens := preload("res://shared/lens.gd")
const Batch := preload("res://floors/echo/fittings.gd")
const Chime := preload("res://world/architecture/chime.gd")
const GLASS := preload("res://floors/echo/pane.gdshader")
const WINDOW := Vector3(-1.62,3.31,-3.906)
const HOOK := Vector3(-.736,3.869,-3.59)
const BOARD := Vector3(1.776,2.123,-2.57)
const SOCKET := Vector3(1.876,2.186,-4.25)
const PIPE := Vector3(-2.168,2.34,-3.769)
const TEAL := Color("386d70")
const LIGHT := Color("87b8b3")
const DARK := Color("17323e")
const COPPER := Color("c8a168")

const LAMP := Vector3(-1.49,3.58,-4.34)
var bell := Chime.new()
var sway := 0.
var _let_go := -10.
var _throw := 0.
var parlour := Node3D.new()
var lamp := Node3D.new()
var through := -20.
var glow := 0.
var _inside := OmniLight3D.new()
var _pipe_light := OmniLight3D.new()
var glass := ShaderMaterial.new()
var times := [-10.,-10.,-10.,-10.,-10.,-10.,-10.]
var source := Vector3.ZERO
var where := -1
var _light := OmniLight3D.new()
var _tracers: Array[MeshInstance3D] = []
var _door_glints: Array[MeshInstance3D] = []


func build(host: Node3D, wood: Batch, metal: Batch, brass: Batch, stone: Batch) -> void:
	_room(host)
	var pane := Batch.new()
	var x := Vector3.RIGHT
	var y := Vector3.UP
	var z := Vector3.BACK
	# Deep sill, drip rail, iron brackets and a short glazed return on the pipe wall.
	stone.box(WINDOW+Vector3(.034,-.702,.015),Vector3(1.515,.117,.403),Color("85959a"),.014)
	wood.box(WINDOW+Vector3(.13,.731,.051),Vector3(1.783,.124,.301),TEAL,.013)
	wood.box(WINDOW+Vector3(.13,.787,.073),Vector3(1.786,.03,.328),LIGHT)
	for i in [-1.,1.]:
		var jamb: Vector3 = WINDOW+x*.608*i
		wood.box(jamb,Vector3(.09,1.43,.183),TEAL,.008)
		wood.box(jamb+z*.099,Vector3(.066,1.419,.024),LIGHT,.006)
		wood.box(WINDOW+y*.614*i,Vector3(1.19,.086,.158),TEAL,.008)
		wood.box(WINDOW+y*.614*i+z*.082,Vector3(1.17,.055,.024),LIGHT)
		metal.box(jamb+Vector3(0,-.654,.067),Vector3(.109,.035,.223),DARK)
		for h in [-.486,.431]:
			var base: Vector3 = jamb+y*h+z*.105
			brass.disk(base-y*.053,y,.015,.106,COPPER,20)
			brass.screw(base+z*.011,z,.007,TEAL,.78+i)
		var face: Vector3 = WINDOW + x*(.281*i)
		pane.panel(face-x*.28-y*.574,face-x*.28+y*.574,face+x*.28+y*.574,face+x*.28-y*.574,Color.WHITE)
		wood.box(face+Vector3(0,.211,.052),Vector3(.558,.037,.073),TEAL)
		wood.box(face+Vector3(0,.211,.091),Vector3(.548,.016,.014),LIGHT)
	wood.box(WINDOW+z*.054,Vector3(.064,1.16,.092),TEAL)
	wood.box(WINDOW+z*.1,Vector3(.031,1.16,.017),LIGHT)
	var lock := WINDOW+Vector3(-.01,-.16,.111)
	brass.disk(lock,z,.044,.019,COPPER)
	brass.rod(lock+z*.022,lock+Vector3(.088,.021,.031),.011,COPPER,24,.017,true)
	for k in 3:
		var peg := WINDOW+Vector3(-.667,-.54+.57*k,.004)
		metal.box(peg,Vector3(.087,.103,.181),DARK)
		brass.screw(peg+z*.091,z,.012,COPPER,.43*k)
	var mounting := HOOK+Vector3(0,.058,-.243)
	metal.box(mounting,Vector3(.084,.184,.041),DARK)
	brass.rod(mounting,HOOK+Vector3.UP*.058,.016,COPPER,24)
	brass.rod(HOOK+Vector3.UP*.058,HOOK,.014,COPPER,22)
	brass.ring(HOOK,Vector3.BACK,.022,.005,COPPER)
	host.add_child(bell)
	bell.position = HOOK
	bell.scale = Vector3.ONE*1.57
	bell.build()
	glass.shader = GLASS
	glass.set_shader_parameter("haze",host.PLASTER)
	glass.set_shader_parameter("speck",host.patina.salt)
	host._mesh(pane,glass).name = "Windowglass"
	_light.omni_range = 1.64
	_light.light_energy = 0.
	host.add_child(_light)
	for i in 5:
		var tracer: MeshInstance3D = host._quad(.146-.014*i)
		tracer.material_override.set_shader_parameter("ember",true)
		tracer.visible = false
		_tracers.append(tracer)
	for i in 2:
		var gap: MeshInstance3D = host._quad(.24)
		gap.material_override.set_shader_parameter("ember",true)
		gap.position = Vector3(1.737,2.309,-2.56)+Vector3(0,.12,-.046)*(1. if i==0 else -1.)
		gap.visible = false
		_door_glints.append(gap)


func _mount(parent: Node3D, shape: Batch, finish: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = shape.bake()
	part.material_override = finish
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)


func _room(host: Node3D) -> void:
	# The little kitchen is behind both glass leaves. Its worktop meets the sill.
	var wall := Batch.new()
	var cupboard := Batch.new()
	var kettle := Batch.new()
	var shade := Batch.new()
	var bulb := Batch.new()
	var up := Vector3.UP
	var front := Vector3.BACK
	var milk := Color("ffe2a9")
	var maple := Color("b46032")
	var dark := Color("4e3932")
	parlour.name = "Neighbour"
	host.add_child(parlour)
	wall.box(Vector3(-1.86,4.214,-3.982),Vector3(1.72,.411,.103),TEAL)
	wall.box(Vector3(-1.86,3.57,-4.79),Vector3(1.72,1.74,.067),milk)
	for side in [-1.,1.]:
		wall.box(Vector3(-1.86+.841*side,3.57,-4.36),Vector3(.049,1.74,.87),TEAL)
		wall.box(Vector3(-1.86,3.57+.84*side,-4.36),Vector3(1.72,.048,.87),dark)
	for i in 9:
		cupboard.box(Vector3(-2.604+.182*i,3.19,-4.744),Vector3(.177,.93,.04),TEAL)
	for y in [3.64,3.95]:
		cupboard.box(Vector3(-1.86,y,-4.679),Vector3(1.67,.041,.165),maple)
	for i in 6:
		var p := Vector3(-2.526+i*.213,3.662,-4.65)
		var h := .127+.063*sin(i*2.7)
		kettle.disk(p,up,.064,h,milk if i%2 else LIGHT)
		kettle.ring(p+up*(h-.024),up,.065,.007,TEAL)
		kettle.disk(p+up*h,up,.066,.022,dark)
	cupboard.box(Vector3(-1.86,2.998,-4.387),Vector3(1.67,.072,.694),maple,.011)
	cupboard.box(Vector3(-1.86,2.84,-4.39),Vector3(1.54,.287,.54),dark)
	var pot := Vector3(-2.068,3.034,-4.226)
	kettle.turn(pot,up,PackedVector2Array([Vector2(0,0),Vector2(.14,0),Vector2(.182,.057),
		Vector2(.174,.148),Vector2(.132,.226),Vector2(.096,.237),Vector2(0,.238)]),Color("df6338"),40)
	kettle.ring(pot+up*.054,up,.18,.009,milk)
	kettle.disk(pot+up*.235,up,.111,.015,milk)
	kettle.disk(pot+up*.242,up,.033,.048,dark)
	kettle.rod(pot+Vector3(.142,.082,0),pot+Vector3(.267,.213,0),.056,milk,24,.026,true)
	kettle.ring(pot+up*.184,front,.155,.019,dark,PI,-PI*.5,32)
	for i in 2:
		var cup := Vector3(-1.61+.196*i,3.034,-4.245)
		kettle.disk(cup,up,.067,.126,milk)
		kettle.ring(cup+up*.102,up,.067,.008,TEAL)
		kettle.ring(cup+Vector3(.062,.062,0),front,.04,.012,milk)
	_mount(parlour,wall,host.patina.material(0))
	_mount(parlour,cupboard,host.patina.material(1))
	_mount(parlour,kettle,host.get_parent().style("ceramic",Color.WHITE,.37))
	parlour.add_child(lamp)
	lamp.position = LAMP+up*.806
	shade.rod(Vector3.ZERO,-up*.714,.009,dark,12)
	shade.disk(-up*.735,up,.054,.08,COPPER)
	shade.turn(-up*.789,up,PackedVector2Array([Vector2(.174,.0),Vector2(.169,.02),
		Vector2(.076,.09),Vector2(.045,.094),Vector2(0,.094)]),TEAL,44)
	shade.ring(-up*.789,up,.173,.009,COPPER)
	bulb.turn(-up*.811,up,PackedVector2Array([Vector2(0,-.067),Vector2(.056,-.045),
		Vector2(.07,.018),Vector2(.04,.064),Vector2(0,.067)]),milk,28)
	var pearl := StandardMaterial3D.new()
	pearl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pearl.albedo_color = Color("fff2ba")
	_mount(lamp,shade,host.get_parent().style("metal",Color.WHITE,.69))
	_mount(lamp,bulb,pearl)
	lamp.add_child(_inside)
	_inside.position = -up*.868
	_inside.light_color = Color("ffb450")
	_inside.omni_range = 1.47
	host.add_child(_pipe_light)
	_pipe_light.light_color = Color("8deafd")
	_pipe_light.omni_range = .78
	parlour.visible = false


func _through(t: float) -> void:
	var age := t-through
	var swing := maxf(0.,age-.39)
	glow = smoothstep(.36,.78,age)*(1.-smoothstep(2.63,3.81,age))
	var u := clampf(age/.48,0.,1.)
	_pipe_light.position = PIPE.lerp(Vector3(-2.168,3.129,-3.769),smoothstep(0.,.63,u))
	_pipe_light.position = _pipe_light.position.lerp(LAMP,smoothstep(.63,1.,u))
	_pipe_light.light_energy = maxf(0.,2.71*sin(PI*u))
	parlour.visible = glow>.001
	glass.set_shader_parameter("inside",glow)
	lamp.rotation.z = .156*sin(7.9*swing)*exp(-1.52*swing)
	_inside.light_energy = glow*(2.38+.51*exp(-1.87*swing)*sin(7.9*swing))


func contact(kind: int) -> Vector3:
	match kind:
		4: return WINDOW+Vector3(-.226,-.121,.105)
		5: return BOARD
		6: return bell.transform*Vector3(0,-.27,0)
	return PIPE


func _plane_hit(lens: Lens, p: Vector2, plane: Plane) -> Variant:
	var pixels := lens.pixel(p)
	return plane.intersects_ray(lens.project_ray_origin(pixels),lens.project_ray_normal(pixels))


func pick(stage: Node, p: Vector2) -> int:
	var hit: Variant = _plane_hit(stage.lens,p,Plane(Vector3.RIGHT,BOARD.x))
	if hit != null and absf(hit.z+2.56)<.72 and absf(hit.y-1.813)<1.24:
		return 5
	var tip: Vector2 = stage.at(bell.transform*Vector3(0,-.495,0))
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p,stage.at(HOOK),tip)) <= 48.:
		return 6
	hit = _plane_hit(stage.lens,p,Plane(Vector3.BACK,WINDOW.z))
	if hit != null and absf(hit.x-WINDOW.x)<.665 and absf(hit.y-WINDOW.y)<.718:
		return 4
	var run := [Vector3(-2.168,5.7,-2.853),Vector3(-2.168,3.25,-2.88),
		Vector3(-2.168,3.199,-3.67),Vector3(-2.168,3.07,-3.769),Vector3(-2.168,.81,-3.769)]
	for i in range(1,run.size()):
		var a: Vector2 = stage.at(run[i-1])
		var b: Vector2 = stage.at(run[i])
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)) < 34.:
			return 1
	return -1


func strike(stage: Node, p: Vector2, kind: int, t: float) -> Vector3:
	times[kind] = t
	where = kind
	source = contact(kind)
	if kind in [4,5]:
		var plane := Plane(Vector3.RIGHT,BOARD.x) if kind==5 else Plane(Vector3.BACK,WINDOW.z+.035)
		var hit: Variant = _plane_hit(stage.lens,p,plane)
		if hit != null:
			source = hit
	if kind == 4:
		glass.set_shader_parameter("contact",source)
	_light.position = source + (Vector3.LEFT*.34 if kind==5 else Vector3.BACK*.24)
	_light.light_color = Color("ffb762") if kind==5 else Color("95eaff")
	return source


func release_bell(t: float) -> void:
	_let_go = t
	_throw = sway
	sway = 0.


func rewind() -> void:
	_let_go = -10.
	_throw = 0.
	sway = 0.


func animate(t: float, focus: float, left: bool, right: bool) -> void:
	var spring := maxf(.0,t-_let_go)
	bell.rotation.z = .41*(sway+_throw*cos(spring*9.2)*exp(-1.77*spring)*float(t>=_let_go))
	_through(t)
	var bell_age: float = t-times[6] if t>=times[6] else 9.
	var door_age: float = t-times[5] if t>=times[5] else 9.
	var age: float = t-times[where] if where>=0 else 9.
	glass.set_shader_parameter("age",t-times[4] if t>=times[4] else 9.)
	glass.set_shader_parameter("light",focus)
	glass.set_shader_parameter("invitation",.54+.46*sin(t*3.) if left else 0.)
	bell.visible = focus>.02 or left or right or bell_age<2.4 or age<1.43
	bell.ring(bell_age,.69*exp(-1.14*bell_age))
	_light.light_energy = 2.29*exp(-age*4.)
	for i in _door_glints.size():
		var glint := _door_glints[i]
		var sheen := .31+.28*sin(3.14*t+i*.8) if right else 0.
		glint.visible = right or door_age<1.2
		glint.material_override.set_shader_parameter("gain",sheen+1.28*exp(-3.1*door_age))
	for i in _tracers.size():
		var mote := _tracers[i]
		var u := (age-.033*i)/.615
		mote.visible = u>=0. and u<=1. and where>=4
		if mote.visible:
			var end := SOCKET if where==5 else PIPE
			var delta := Vector3(-.231,.289,.227) if where==5 else Vector3(0,.231,.178)
			mote.position = source.bezier_interpolate(source+delta,end+delta*.57,end,u)
			mote.material_override.set_shader_parameter("gain",(1.31-.14*i)*sin(PI*u))
