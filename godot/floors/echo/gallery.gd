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
const ECHO_CENTER := Shell.CENTER

var patina := preload("res://floors/echo/patina.gd").new()
var landing := Landing.new()
var _house := preload("res://floors/echo/lantern.gd").new()
var _lines := ShaderMaterial.new()
var _tubes: Array[ShaderMaterial] = []
var _fish: Array[MeshInstance3D] = []
var _waves: Array[MeshInstance3D] = []
var _stars: MeshInstance3D
var _when: Array[float] = []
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
	await shell.wind(floor_node)
	_lines.shader = ETCH
	_lines.set_shader_parameter("plaster",PLASTER)
	_lines.set_shader_parameter("fleck",STONE)
	var rooms := _mesh(shell,_lines)
	rooms.extra_cull_margin = 3.
	rooms.name = "SpiralRooms"
	await floor_node.next_frame()
	landing.build(self,floor_node)
	for branch in 3:
		await floor_node.next_frame()
		_rail(branch)
	_make_fish()
	_lamp(floor_node)
	_stars = _quad(9.3)
	_stars.position = Shell.ray(Vector2(808,411),4.75)
	_stars.material_override.set_shader_parameter("plankton",true)
	_flood.light_color = Color("afd8ff")
	_flood.omni_range = 3.93
	_flood.light_energy = 1.0
	_flood.position = Vector3(-.91,2.14,-2.02)
	add_child(_flood)
	_hint_glow.light_color = Color("96cfff")
	_hint_glow.omni_range = 3.4
	_hint_glow.light_energy = .73
	_hint_glow.position = Vector3(.86,2.15,-2.79)
	add_child(_hint_glow)
	for i in 10:
		var glow := _quad(2.0)
		glow.visible = false
		_waves.append(glow)
		_when.append(-8.)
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
	_house.position = Shell.ray(ECHO_CENTER,29.6)
	_house.rotation.x = TILT
	add_child(_house)
	_house.build(floor_node)
	_lantern = _quad(8.64)
	_lantern.position = _house.to_global(Vector3(0,1.073,.427))
	_lantern.material_override.set_shader_parameter("lamp",true)


func _rail(branch: int) -> void:
	var g := Surface.new()
	var r := .046 if branch == 0 else .037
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
	surface.set_shader_parameter("scale",patina.salt)
	surface.set_shader_parameter("gain",1.)
	_mesh(g,surface)
	_tubes.append(surface)


func quiet() -> void:
	_when.fill(-8.)
	_gain.fill(0.)
	_pulse.fill(-8.)
	_index = 0


func ping(t: float, branch: int, u: float, returning: bool, gain: float) -> void:
	var ring := _waves[_index]
	_when[_index] = t
	_gain[_index] = gain
	_pulse[branch] = t
	_tubes[branch].set_shader_parameter("origin",u)
	_tubes[branch].set_shader_parameter("reply",1.0 if returning else 0.0)
	_tubes[branch].set_shader_parameter("gain",gain)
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
	landing.sway(t,focus)
	patina.light(focus)
	var twinkle := exp(-maxf(0.,jump_age)*4.)
	_stars.material_override.set_shader_parameter("age",t)
	_stars.material_override.set_shader_parameter("gain",.41+focus*.78)

	_lines.set_shader_parameter("tide",focus)
	_lines.set_shader_parameter("front",front)
	_lines.set_shader_parameter("clock",t)
	_lines.set_shader_parameter("flash",twinkle)
	_lines.set_shader_parameter("arrival",flight)
	_house.animate(t,focus,twinkle,flight)
	# Follow the last silver wave, first up the shaft, then toward the light.
	var dolly := smoothstep(.05,.993,flight)
	_eye.position = EYE + Vector3(.381,.811,-1.284)*dolly
	_eye.position += Vector3(.014*sin(t*.34),.009*cos(t*.475),0.)
	var bearing := _eye.position.direction_to(_house.position)
	var aim := Basis.looking_at(bearing,Vector3.UP)
	_eye.basis = Basis(Vector3.RIGHT,TILT).slerp(aim,dolly*.91)
	_eye.fov = lerpf(54.,30.2,dolly)
	_eye.force_update_transform()
	_lantern.material_override.set_shader_parameter("age",t)
	_lantern.material_override.set_shader_parameter("gain",.38+.49*focus+.32*flight+twinkle*.94)
	_flood.light_energy = .41+.37*focus+.79*exp(-6.*(t-_pulse[0]))
	_hint_glow.light_energy = .79+.34*focus+1.04*exp(-6.*(t-_pulse[2]))
	for i in 3:
		var mat := _tubes[i]
		mat.set_shader_parameter("age",t-_pulse[i])
		mat.set_shader_parameter("power",amount if i==held else 0.)
		var highlight := (.68 if i==0 else .0) if not forking else (.31 if i>0 else .0)
		if answered:
			highlight = .88 if i==2 else .0
		mat.set_shader_parameter("glow",highlight)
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
		var p := HUB+Vector3(.394*i-.472,.531+.078*sin(t*1.64+i*1.3),.051)
		var roll := .21+.139*sin(t*1.73+i)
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
			var progress := smoothstep(.025,.144,u)
			var mooring := _house.to_global(Vector3(.44,-.44,.54))
			destination = destination.lerp(mooring,smoothstep(.85,.996,u))
			p = p.lerp(destination,progress)
			roll = lerp_angle(roll,atan2(-.899*cos(2.24-s),1.31*sin(2.24-s)),progress)
			fish.visible = u<.99
		fish.material_override.set_shader_parameter("clock",t)
		fish.scale = Vector3.ONE * (.00268 if red else .00292) * (1.0+1.8*flight)
		fish.rotation = Vector3(TILT,0.,roll)
		fish.position = p - fish.basis.x * 50.
