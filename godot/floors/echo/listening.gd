extends RefCounted
## The glazed return, chime and door all sit on the two side walls of the landing.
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

var bell := Chime.new()
var glass := ShaderMaterial.new()
var times := [-10.,-10.,-10.,-10.,-10.,-10.,-10.]
var source := Vector3.ZERO
var where := -1
var _light := OmniLight3D.new()
var _tracers: Array[MeshInstance3D] = []
var _door_glints: Array[MeshInstance3D] = []


func build(host: Node3D, wood: Batch, metal: Batch, brass: Batch, stone: Batch) -> void:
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


func contact(kind: int) -> Vector3:
	match kind:
		4: return WINDOW+Vector3(-.226,-.121,.105)
		5: return BOARD
		6: return bell.transform*Vector3(0,-.27,0)
	return PIPE


func _plane_hit(lens: Camera3D, p: Vector2, plane: Plane) -> Variant:
	var pixels := p*lens.get_viewport().get_visible_rect().size/Vector2(1600,900)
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


func animate(t: float, focus: float, left: bool, right: bool) -> void:
	var bell_age: float = t-times[6]
	var door_age: float = t-times[5]
	var age: float = t-times[where]
	glass.set_shader_parameter("age",t-times[4])
	glass.set_shader_parameter("light",focus)
	glass.set_shader_parameter("invitation",.54+.46*sin(t*3.) if left else 0.)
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
