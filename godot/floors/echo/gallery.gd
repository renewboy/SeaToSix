extends Node3D

const Shell := preload("res://floors/echo/shell.gd")
const Landing := preload("res://floors/echo/landing.gd")
const Surface := preload("res://world/details/surface.gd")
const ETCH := preload("res://floors/echo/etch.gdshader")
const RINGS := preload("res://floors/echo/ring.gdshader")
const RAIL := preload("res://floors/echo/rail.gdshader")
const PLASTER := preload("res://materials/white_plaster_rough_01_diff_1k.jpg")
const STONE := preload("res://materials/rock_face_03_diff_1k.jpg")
const MINNOW := preload("res://cast/minnow.res")
const SILVER := preload("res://cast/minnow.gdshader")
const EYE := Shell.EYE
const TILT := Shell.TILT
const HUB := Vector3(-.354,1.643,-3.12)
const ROOT := Vector3(-.667,.868,-.739)
const ECHO_CENTER := Vector2(1031,205)

var _lines := ShaderMaterial.new()
var _tubes: Array[ShaderMaterial] = []
var _fish: Array[MeshInstance3D] = []
var _waves: Array[MeshInstance3D] = []
var _stars: MeshInstance3D
var _when: Array[float] = []
var _tag: Array[int] = []
var _gain: Array[float] = []
var _pulse := [-8.,-8.,-8.]
var _index := 0
var _lantern: MeshInstance3D
var _flood := OmniLight3D.new()
var _eye: Camera3D
var _hint_glow := OmniLight3D.new()


func path(which: int, u: float) -> Vector3:
	match which:
		0:
			return ROOT.lerp(HUB,u)
		1:
			return HUB.lerp(Vector3(-2.04,2.34,-3.77),u) + Vector3.UP*(.072*sin(PI*u))
		_:
			return HUB.lerp(Vector3(1.46,2.186,-4.25),u) + Vector3.UP*(.087*sin(PI*u))


func _mesh(geometry: Surface, mat: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = geometry.bake()
	model.material_override = mat
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	return model


func build(floor_node: Node) -> void:
	_eye = floor_node.lens
	var shell := Shell.new()
	shell.wind()
	_lines.shader = ETCH
	_lines.set_shader_parameter("plaster",PLASTER)
	_lines.set_shader_parameter("fleck",STONE)
	var rooms := _mesh(shell,_lines)
	rooms.extra_cull_margin = 3.
	rooms.name = "SpiralRooms"
	var landing := Landing.new()
	landing.build(self,floor_node)
	for branch in 3:
		_rail(branch)
	_make_fish()
	_lamp(floor_node)
	_stars = _quad(9.3)
	_stars.position = Shell.ray(Vector2(808,411),4.75)
	_stars.material_override.set_shader_parameter("plankton",true)
	_flood.light_color = Color("90c2ea")
	_flood.omni_range = 3.93
	_flood.light_energy = 1.0
	_flood.position = Vector3(-.81,2.26,-1.95)
	add_child(_flood)
	_hint_glow.light_color = Color("70cfff")
	_hint_glow.omni_range = 3.4
	_hint_glow.light_energy = .73
	_hint_glow.position = Vector3(.78,2.41,-1.83)
	add_child(_hint_glow)
	for i in 10:
		var glow := _quad(2.0)
		glow.visible = false
		_waves.append(glow)
		_when.append(-8.)
		_tag.append(0)
		_gain.append(0.)


func _quad(size: float) -> MeshInstance3D:
	var panel := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE*size
	panel.mesh = sheet
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = RINGS
	panel.material_override = paint
	panel.rotation.x = TILT
	add_child(panel)
	return panel


func _lamp(floor_node: Node) -> void:
	var house := Surface.new()
	var z := 27.1
	var p := Shell.ray(ECHO_CENTER,z) - Vector3.UP*.58
	var x := Vector3.RIGHT
	var y := Vector3.UP.rotated(Vector3.RIGHT,TILT)
	house.panel(p-x*.675-y*.96,p-x*.675+y*1.13,p+x*.675+y*1.13,p+x*.675-y*.96,Color("cc8750"))
	house.panel(p-x*.41-y*.69,p-x*.41+y*.58,p+x*.41+y*.58,p+x*.41-y*.69,Color("a77943"))
	house.rod(p+x*.4,p+x*.4+Vector3.BACK*.15,.062,Color("ffc881"),16)
	for h in [-.27,.40]:
		house.rod(p-x*.48+y*h,p+x*.48+y*h,.025,Color("ffd581"),8)
	for side in [-1.,1.]:
		house.rod(p+x*.661*side-y*.96,p+x*.661*side+y*1.25,.072,Color("f9c470"),12)
	for h in [-.96,.85,1.24]:
		house.rod(p-x*.693+y*h,p+x*.693+y*h,.072,Color("f9c470"),12)
	_mesh(house,floor_node.style("wood",Color("ffe1aa")))
	var light := OmniLight3D.new()
	light.light_color = Color("ffbb66")
	light.omni_range = 5.7
	light.light_energy = 1.21
	light.position = p + Vector3.UP*.61 + Vector3.BACK*1.18
	add_child(light)
	var balcony := Surface.new()
	for i in range(17):
		var a := -1.4+i*.164
		var b := a+.164
		var v0 := p + Vector3(a,-.98,.28)
		var v1 := p + Vector3(b,-.98,.28)
		balcony.rod(v0,v1,.061,Color("f2a758"),15)
		if i<4 or i>12:
			balcony.rod(v0,v0+Vector3.UP*.44,.018,Color("ffdd8b"),12)
			balcony.rod(v0+Vector3.UP*.44,v1+Vector3.UP*.44,.029,Color("e7b569"),12)
	balcony.box(p+Vector3(0,-1.06,0),Vector3(2.87,.196,.76),Color("c08e49"))
	_mesh(balcony,floor_node.style("stone",Color("ffcd8d")))
	_lantern = _quad(8.9)
	_lantern.position = p + y*1.04 + Vector3.BACK*.31
	_lantern.material_override.set_shader_parameter("lamp",true)


func _rail(branch: int) -> void:
	var g := Surface.new()
	var r := .047 if branch == 0 else .039
	for i in range(36):
		var a := path(branch,i/36.)
		var b := path(branch,(i+1)/36.)
		g.rod(a,b,r,Color.WHITE,28,-1.,i==0 or i==35,Vector2(i/36.,(i+1)/36.))
		if i%6==0:
			g.rod(a,a.lerp(b,.27),r*1.104,Color("b0c1c9"),28,-1.,true,Vector2(i/36.,i/36.))
	var surface := ShaderMaterial.new()
	surface.shader = RAIL
	surface.set_shader_parameter("kind",branch)
	surface.set_shader_parameter("grain",PLASTER)
	surface.set_shader_parameter("rust",STONE)
	_mesh(g,surface)
	_tubes.append(surface)


func ping(t: float, branch: int, u: float, returning: bool, gain: float) -> void:
	var ring := _waves[_index]
	_when[_index] = t
	_tag[_index] = branch
	_gain[_index] = gain
	_pulse[branch] = t
	ring.position = path(branch,u) + Vector3.BACK*.075
	ring.material_override.set_shader_parameter("inward",returning)
	ring.material_override.set_shader_parameter("seed_phase",float(_index))
	ring.visible = true
	_index = (_index + 1)%_waves.size()


func _make_fish() -> void:
	for i in 3:
		var fish := MeshInstance3D.new()
		fish.mesh = MINNOW
		var color := ShaderMaterial.new()
		color.shader = SILVER
		color.set_shader_parameter("ordinal",i)
		fish.material_override = color
		fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fish)
		_fish.append(fish)


func animate(t: float, _dt: float, focus: float, front: float, flight: float, forking: bool,
		held: int, amount: float, jump_age: float, answered: bool) -> void:
	var twinkle := exp(-maxf(0.,jump_age)*4.)
	_stars.material_override.set_shader_parameter("age",t)
	_stars.material_override.set_shader_parameter("gain",.41+focus*.78)

	_lines.set_shader_parameter("tide",focus)
	_lines.set_shader_parameter("front",front)
	_lines.set_shader_parameter("clock",t)
	_lines.set_shader_parameter("flash",twinkle)
	_lines.set_shader_parameter("arrival",flight)
	_eye.position = EYE + Vector3(.016*sin(t*.34),.012*cos(t*.475),-.093*flight)
	_eye.rotation.x = TILT + flight*.028
	_lantern.material_override.set_shader_parameter("age",t)
	_lantern.material_override.set_shader_parameter("gain",.43+.69*focus+.52*flight+twinkle)
	_flood.light_energy = .28+.38*focus+.97*exp(-6.*(t-_pulse[0]))
	_hint_glow.light_energy = .44+.33*focus+1.03*exp(-6.*(t-_pulse[2]))
	for i in 3:
		var mat := _tubes[i]
		mat.set_shader_parameter("age",t-_pulse[i])
		mat.set_shader_parameter("power",amount if i==held else 0.)
		mat.set_shader_parameter("glow",(.58 if i==0 else .0) if not forking else (.61 if i!=0 else .0))
		mat.set_shader_parameter("clock",t)
	for i in _waves.size():
		var delta := t-_when[i]
		var live := delta < 1.50
		_waves[i].visible = live
		if live:
			_waves[i].material_override.set_shader_parameter("age",delta)
			_waves[i].material_override.set_shader_parameter("gain",_gain[i])
	for i in 3:
		var fish := _fish[i]
		var red := i == 2
		var p := HUB+Vector3(.395*i-.46,.408+.092*sin(t*1.64+i*1.3),.039)
		var roll := .27+.15*sin(t*1.73+i)
		if red:
			p = HUB+Vector3(.03,.15+.039*sin(1.91*t),.047)
			if answered:
				p += Vector3(.71,.49,-.37)*smoothstep(.0,.69,jump_age)
				p.y += .295*sin(PI*clampf(jump_age/.71,0.,1.))
		else:
			p = p.lerp(path(2,.69+.21*i)+Vector3(0.,.21+.047*sin(2.2*t+i),.21),smoothstep(.03,.31,focus))
		if flight > 0.:
			var u := clampf((flight-.069*i)/.86,0.,1.)
			var s := Shell.END*u
			var destination := Shell.spiral(s,.787,-.72)
			p = p.lerp(destination,smoothstep(.0,.122,u))
			roll = atan2(.89*cos(2.24-s),1.48*sin(2.24-s))
			fish.visible = u<.99
		fish.material_override.set_shader_parameter("clock",t)
		fish.scale = Vector3.ONE * (.00268 if red else .00292)
		fish.rotation = Vector3(TILT,0.,roll)
		fish.position = p - fish.basis.x * 50.
