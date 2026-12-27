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
const Lens := preload("res://shared/lens.gd")
var _eye: Lens
var _hint_glow := OmniLight3D.new()
var _trailing: Array[MeshInstance3D] = []
var _school: Array[MeshInstance3D] = []
var _source := Vector4(0,0,0,-12)
var _prior := Vector4(0,0,0,-12)
var _colour := Vector3.ONE
var _response := -10.
var _power := 0.
var unlocked := [true,false,false]
var discovered := -12.
var winding := 0.
var current: RefCounted
var following := HUB
var secret := -12.
var grip := 0.
var bend := Vector3.ZERO
var _letters: Array[Label3D] = []
var _ticks: Array[MeshInstance3D] = []
var lamps: Array[MeshInstance3D] = []
var staff := MultiMeshInstance3D.new()
var returning := -1.
var tracer := -1.
var ring_at := -10.
var _runs := PackedVector3Array()
var _count := [0,0,0]
var _replying := [false,false,false]
var _last := [-9.,-9.,-9.]
var _sun: DirectionalLight3D
var _room: Environment
var _shine := OmniLight3D.new()


func path(which: int, u: float) -> Vector3:
	match which:
		0:
			return ROOT.lerp(HUB,u)
		1:
			return HUB.lerp(Vector3(-2.04,2.34,-3.77),u) + Vector3.UP*(.072*sin(PI*u))
		_:
			return HUB.lerp(Vector3(1.46,2.186,-4.25),u) + Vector3.UP*(.087*sin(PI*u))


func locate(stage: Node, p: Vector2, radius: float) -> float:
	var best := radius
	var u := -1.
	for i in _runs.size():
		var q: Vector2 = stage.at(_runs[i])
		var d := p.distance_to(q)
		if d<best:
			u = float(i)/144.
			best = d
	return u


func trace_point(u: float) -> Vector3:
	return _runs[roundi(144.*u)]


func _mesh(geometry: Surface, mat: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = geometry.bake()
	model.material_override = mat
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	return model


func build(floor_node: Node) -> void:
	_eye = floor_node.lens
	_sun = floor_node.sun
	_room = floor_node.environment
	var shell := Shell.new()
	await shell.wind(floor_node)
	for i in 145:
		_runs.append(Shell.spiral(i*Shell.END/144.,.913,-.35))
	_lines.shader = ETCH
	_lines.set_shader_parameter("plaster",PLASTER)
	_lines.set_shader_parameter("fleck",STONE)
	var rooms := _mesh(shell,_lines)
	rooms.extra_cull_margin = 3.
	rooms.name = "SpiralRooms"
	await floor_node.next_frame()
	await landing.build(self,floor_node)
	for branch in 3:
		await floor_node.next_frame()
		_rail(branch)
	_make_fish()
	_inscription()
	preload("res://floors/echo/concert.gd").build(self)
	await floor_node.next_frame()
	_lamp(floor_node)
	_shine.light_color = Color("ffa748")
	_shine.omni_range = 1.15
	add_child(_shine)
	for i in 7:
		var tail := _quad(.458 if i==0 else .227-.022*i)
		tail.material_override.set_shader_parameter("ember",true)
		_trailing.append(tail)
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


func _inscription() -> void:
	# Consecutive letters catch the same silver pulse across the well.
	var words := "整栋楼是一枚海螺"
	for i in words.length():
		var glyph := Label3D.new()
		glyph.font = preload("res://ui/display.ttf")
		glyph.text = words[i]
		glyph.font_size = 96
		glyph.pixel_size = .00181
		glyph.outline_size = 6
		glyph.outline_modulate = Color("0a2944")
		glyph.visible = false
		var u := (i-3.5)/3.5
		glyph.position = Shell.ray(Vector2(945.+u*183.,383.-48.*u*u),3.41)
		glyph.rotation = Vector3(TILT,0.,.47*u)
		add_child(glyph)
		_letters.append(glyph)
	# Short-lived beads count each burst, including a possible fourth response.
	for i in 8:
		var mark := _quad(.249)
		mark.material_override.set_shader_parameter("glint",true)
		mark.visible = false
		_ticks.append(mark)
	for i in 3:
		var lamp := _quad(1.)
		lamp.material_override.set_shader_parameter("glint",true)
		lamp.hide()
		lamps.append(lamp)


func _inscribe(t: float, flight: float) -> void:
	for i in _letters.size():
		var age := t-discovered-.83-.081*i
		var a := smoothstep(.0,.47,age)*(1.-smoothstep(2.21,3.4,age))*(1.-flight)
		var letter := _letters[i]
		letter.visible = a>.01
		if letter.visible:
			letter.modulate = Color(.87,.969,1.,a)
			letter.outline_modulate = Color(.01,.038,.097,a*.77)
	for side in [1,2]:
		var age: float = t-_last[side]
		for j in 4:
			var bead := _ticks[(side-1)*4+j]
			bead.visible = j<_count[side] and age<1.28 and flight<.1
			if bead.visible:
				var u := .34+.133*j
				bead.position = path(side,1.14-u if _replying[side] else u)+Vector3(0,.128,.037)
				bead.material_override.set_shader_parameter("gain",(1.-smoothstep(.74,1.28,age))*(.73+.27*exp(-age*5.)))
				bead.material_override.set_shader_parameter("hue",Vector3(1.,.83,.43) if _replying[side] else Vector3(.6,.94,1.))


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
	_source = Vector4(0,0,0,-12)
	_prior = _source
	_response = -10.
	_power = 0.
	unlocked = [true,false,false]
	discovered = -12.
	winding = 0.
	returning = -1.
	tracer = -1.
	ring_at = -10.
	landing.notes = Vector3(-8.,-8.,-8.)
	landing.peek = Vector3(-8.,-8.,-8.)
	for lamp in lamps: lamp.hide()
	if staff.multimesh: staff.multimesh.visible_instance_count = 0
	bend = Vector3.ZERO
	_count.fill(0)
	_last.fill(-9.)
	_replying.fill(false)
	landing.listening.rewind()
	secret = -12.
	landing.listening.times.fill(-10.)
	landing.listening.where = -1
	landing.listening.through = -20.
	for tube in _tubes:
		tube.set_shader_parameter("reply",0.)


func ping(t: float, branch: int, u: float, returning: bool, gain: float) -> void:
	if branch>0:
		if _replying[branch]!=returning or t-_last[branch]>.93 or _count[branch]>=4:
			_count[branch] = 0
		_count[branch] += 1
		_replying[branch] = returning
		_last[branch] = t
	_pulse[branch] = t
	_tubes[branch].set_shader_parameter("origin",u)
	_tubes[branch].set_shader_parameter("reply",1.0 if returning else 0.0)
	_tubes[branch].set_shader_parameter("gain",gain)
	if returning and branch>0:
		_response = t
		_power = gain
	sound_wave(t,path(branch,u),returning,gain,branch)


func sound_wave(t: float, at: Vector3, returning: bool, gain: float, kind: int) -> void:
	var ring := _waves[_index]
	_when[_index] = t
	_gain[_index] = gain
	var warmth := kind==5 or kind==6 or returning
	_colour = Vector3(1.,.627,.239) if warmth else Vector3(.509,.884,1.)
	_prior = _source
	_source = Vector4(at.x,at.y,at.z,t)
	ring.position = at + (Vector3.LEFT*.125 if kind==5 else Vector3.BACK*.102)
	ring.material_override.set_shader_parameter("inward",returning)
	ring.material_override.set_shader_parameter("seed_phase",float(_index))
	ring.material_override.set_shader_parameter("hue",_colour)
	ring.material_override.set_shader_parameter("age",0.)
	ring.material_override.set_shader_parameter("gain",gain)
	ring.scale = Vector3.ONE*(.57 if kind in [4,5,6] else 1.)
	ring.visible = true
	_index = (_index + 1)%_waves.size()


func _make_fish() -> void:
	for i in 12:
		var fish := MeshInstance3D.new()
		fish.mesh = MINNOW
		var color := ShaderMaterial.new()
		color.shader = SILVER
		color.set_shader_parameter("ordinal",i%3 if i<3 else i%2)
		fish.material_override = color
		fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fish)
		if i<3:
			_fish.append(fish)
		else:
			fish.visible = false
			_school.append(fish)


func _visit(t: float) -> void:
	var age := t-secret
	var active := age>=0. and age<5.7
	_lines.set_shader_parameter("school",sin(PI*age/5.7)*.83 if active else 0.)
	for i in _school.size():
		var fish := _school[i]
		var u := clampf((age-.15*i)/4.37,0.,1.)
		fish.visible = active and u>0. and u<1.
		if fish.visible:
			var s := .16+u*11.22
			var p := Shell.spiral(s,.658+.091*sin(t*2.1+i*4.2),-1.39)
			var heading := atan2(-.899*cos(2.24-s),1.31*sin(2.24-s))
			fish.rotation = Vector3(TILT,0.,heading)
			fish.scale = Vector3.ONE*(.0029+.00031*(i%3))*sin(PI*u)
			fish.position = p+fish.basis.x*46.
			fish.material_override.set_shader_parameter("clock",t)


func animate(t: float, _dt: float, focus: float, front: float, flight: float, forking: bool,
		held: int, amount: float, jump_age: float, answered: bool) -> void:
	_visit(t)
	_inscribe(t,flight)
	var age := t-_source.w
	var after := exp(-2.65*age)
	var previous := t-_prior.w
	var listening := landing.listening
	listening.animate(t,focus,forking and not unlocked[1],forking and not unlocked[2])
	patina.reveal(Vector4(_source.x,_source.y,_source.z,age),
		Vector4(_prior.x,_prior.y,_prior.z,previous),_colour,
		exp(-3.*maxf(.0,t-listening.times[5]))*float(t>=listening.times[5])+.43*float(forking and not unlocked[2]))
	landing.sway(t,focus)
	patina.light(focus)
	var twinkle := exp(-maxf(0.,jump_age)*4.) if answered else 0.
	_stars.material_override.set_shader_parameter("age",t)
	_stars.material_override.set_shader_parameter("gain",.012+focus*.97+after*.4)
	_lines.set_shader_parameter("shell",winding)
	_lines.set_shader_parameter("reply",Vector2(t-_response,_power))

	_lines.set_shader_parameter("tide",focus)
	var traced := tracer if returning<0. else 1.-returning
	var bright := exp(-1.82*(t-ring_at)) if returning<0. else .93
	_lines.set_shader_parameter("trace",Vector2(.081+.919*traced,bright))
	_lines.set_shader_parameter("front",front)
	_lines.set_shader_parameter("clock",t)
	_lines.set_shader_parameter("flash",twinkle)
	_lines.set_shader_parameter("arrival",flight)
	_house.animate(t,focus,twinkle,flight)
	# Follow the last silver wave, first up the shaft, then toward the light.
	var opening := smoothstep(.03,.88,winding)*(1.-smoothstep(.88,1.,winding))
	var dolly := smoothstep(.05,.993,flight)
	_eye.position = EYE + Vector3(.381,.811,-1.284)*dolly
	_eye.position += Vector3(.014*sin(t*.34),.009*cos(t*.475),0.)
	var bearing := _eye.position.direction_to(_house.position)
	var aim := Basis.looking_at(bearing,Vector3.UP)
	_eye.basis = Basis(Vector3.RIGHT,TILT).slerp(aim,dolly*.91)
	_eye.basis *= Basis(Vector3.BACK,-.128*opening)*Basis(Vector3.RIGHT,.067*opening)
	_eye.angle = lerpf(54.-4.7*opening,30.2,dolly)
	_eye.force_update_transform()
	_lantern.material_override.set_shader_parameter("age",t)
	_lantern.material_override.set_shader_parameter("gain",.036+.83*focus+.32*flight+twinkle*.94)
	_sun.light_energy = .002+.351*focus+.019*after
	_room.ambient_light_energy = .0015+.236*focus
	_flood.light_energy = .004+.76*focus+1.43*exp(-3.3*(t-_pulse[0]))+.64*exp(-3.1*(t-_pulse[1]))
	_hint_glow.light_energy = .004+.87*focus+1.71*exp(-3.7*(t-_pulse[2]))
	for i in 3:
		var mat := _tubes[i]
		mat.set_shader_parameter("age",t-_pulse[i])
		mat.set_shader_parameter("power",amount if i==held else 0.)
		var ready: bool = unlocked[i] and (forking == (i>0))
		var highlight := .79 if ready else 0.
		mat.set_shader_parameter("ambient",focus)
		mat.set_shader_parameter("ready",float(ready))
		mat.set_shader_parameter("grip",grip)
		mat.set_shader_parameter("bend",bend if held==i else Vector3.ZERO)
		mat.set_shader_parameter("glow",highlight)
		mat.set_shader_parameter("clock",t)
	for i in _waves.size():
		var delta := t-_when[i]
		var live := delta >= 0. and delta < 1.50
		_waves[i].visible = live
		if live:
			_waves[i].material_override.set_shader_parameter("age",delta)
			_waves[i].material_override.set_shader_parameter("gain",_gain[i])
	var lift := smoothstep(.01,.62,jump_age) if answered else 0.
	for i in 3:
		var fish := _fish[i]
		var red := i == 2
		var p := HUB+Vector3(.394*i-.472,.531+.078*sin(t*1.64+i*1.3),.051)
		var roll := .21+.139*sin(t*1.73+i)
		var size := smoothstep(.0,.37,jump_age-.24-.09*i) if answered else 0.
		var away := false
		if red:
			p = HUB+Vector3(.029+.122*sin(t*1.33),.163+.063*sin(1.91*t),.123)
			p += Vector3(.0,.42,-.21)*lift
			if answered:
				p.y += .297*sin(PI*clampf(jump_age/.71,0.,1.))
			roll += .55*twinkle
			size = smoothstep(.0,.18,jump_age) if answered else 0.
		else:
			var delta := Vector3(.098*cos(1.75*t+i*PI),.069*sin(2.2*t+i),-.16*lift)
			p += delta*lift
		if returning>=0.:
			var u := smoothstep(.04,.84,returning-.056*i)
			var spiral := Shell.spiral((1.-u)*Shell.END,.784,-.67)
			p = spiral.lerp(path(2,1.-smoothstep(.79,1.,returning)),smoothstep(.86,1.,u))
			roll = PI+.74*sin(u*Shell.END)
			size = maxf(size,smoothstep(.02,.24,returning-.09*i))
		elif flight > 0.:
			var u := clampf((flight-.069*i)/.86,0.,1.)
			var s := Shell.END*u
			var destination := Shell.spiral(s,.787,-.72)
			var progress := smoothstep(.025,.144,u)
			var mooring := _house.to_global(Vector3(.44,-.44,.54))
			destination = destination.lerp(mooring,smoothstep(.85,.996,u))
			p = p.lerp(destination,progress)
			roll = lerp_angle(roll,atan2(-.899*cos(2.24-s),1.31*sin(2.24-s)),progress)
			away = u>=.99
		fish.visible = not away and size > .14
		fish.material_override.set_shader_parameter("clock",t)
		fish.scale = Vector3.ONE * (.00281 if red else .00292) * (1.0+1.8*flight)*maxf(.04,size)
		fish.rotation = Vector3(TILT,0.,roll)
		if current and flight<.5:
			var drift: Vector2 = current.swim(i)
			if red: drift *= .72+.28*current.trust
			if held>=0: drift += current.direction*current.energy*8.
			p += _eye.basis*Vector3(drift.x,-drift.y,0.)*.0027*(1.-2.*flight)
		fish.position = p + fish.basis.x * 46.
		if red:
			following = p
			_shine.position = p + Vector3.BACK*.122
			_shine.light_energy = (.34+1.27*twinkle+.21*after)*(1.-flight)*size
			for j in _trailing.size():
				var mote := _trailing[j]
				var delay := j*.035
				var offset := Vector3(-delay,.023*sin(t*6.1-j*.73)-delay*.22,0.)
				mote.position = p+offset.rotated(Vector3.BACK,roll)
				mote.visible = fish.visible
				var alpha := 1.-.88*size+.19*sin(t*4.15-j*.6)+twinkle*.36
				if j>0:
					alpha *= (1.-j*.116)*(.71+.36*twinkle)
				mote.material_override.set_shader_parameter("gain",maxf(.0,alpha))
