extends RefCounted
## Three adjustable caustics cross on the enamel basin. The foot of each
## dish stays on the table as the player lifts its rim.
const Ware := preload("res://floors/supper/service.gd")
const TUMBLER := preload("res://floors/supper/tumbler.gdshader")
const STREAM := preload("res://floors/supper/crossing.gdshader")
const START := Vector3(-.19,0.,-.248)
const FOOT := Vector2(.064,.057)
const RISE := Vector2(.054,.192)
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
var china: MeshInstance3D
var saucer: MeshInstance3D
var cup: MeshInstance3D
var water: MeshInstance3D
var glass := ShaderMaterial.new()
var tilt := Vector2.ZERO
var spin := Vector3.ZERO
var origins: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var slide := START.x
var caught := [false,false,false]
var spots: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var beams: Array[MeshInstance3D] = []
var inscription := Node3D.new()
var _finger := -1
var _press := Vector2.ZERO
var _saved := Vector3.ZERO


func reset() -> void:
	_finger = -1
	slide = START.x
	tilt = Vector2.ZERO
	spin = Vector3.ZERO
	caught.fill(false)


func build(table: Node3D, f: Node) -> void:
	var tumbler := Ware.Clay.new()
	Ware.turn(tumbler,[0.,.003,.026,.003,.028,.0,.033,.0,.035,.002,.035,.009,
		.041,.138,.041,.143,.04,.144,.038,.144,.0375,.142,.032,.016,.031,.01,0.,.01],Color.WHITE,Vector3.ZERO,80)
	for i in 3:
		tumbler.ring(U*(.01+.003*i),U,.035,.00084,Color.WHITE,TAU,.0,72)
	Ware.turn(tumbler,[.035,.084,.033,.085,.0,.085],Color.WHITE,Vector3.ZERO,80)
	glass.shader = TUMBLER
	glass.set_shader_parameter("salt",f.SPECTRUM)
	cup = Ware.part(table,tumbler,glass,START)
	cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inscription.name = "BlueAndWhite"
	china.add_child(inscription)
	var title := "有人把落日夹走了"
	for i in title.length():
		var letter := Label3D.new()
		letter.text = title[i]
		letter.font = preload("res://ui/display.ttf")
		letter.pixel_size = .000254
		letter.font_size = 96
		letter.outline_size = 6
		letter.outline_modulate = Color("ffefd3")
		letter.modulate = Color("0d4483")
		letter.double_sided = false
		var a := .173*(i-3.5)+.23
		letter.position = U*.083+Z.rotated(U,a)*.1634
		letter.basis = Basis(U,a)*Basis(X,.635)
		inscription.add_child(letter)
	await f.next_frame()
	for i in 3:
		var band := MeshInstance3D.new()
		var ribbon := PlaneMesh.new()
		ribbon.subdivide_depth = 56
		ribbon.subdivide_width = 8
		band.mesh = ribbon
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dye := ShaderMaterial.new()
		dye.shader = STREAM
		dye.set_shader_parameter("rise",[.057,.091,.039][i])
		dye.set_shader_parameter("width",.021)
		dye.set_shader_parameter("filament",true)
		dye.set_shader_parameter("reach",1.)
		band.material_override = dye
		band.visible = false
		beams.append(band)
		table.add_child(band)


func _rim(i: int) -> Vector3:
	if i==0:
		return china.transform*Vector3(.094,.136,.153)
	if i==1:
		return saucer.transform*Vector3(.08,.03,.026)
	return cup.position+U*.104


func grip(f: Node, i: int) -> Vector2:
	return f.at(f.HOME+_rim(i))


func press(f: Node, p: Vector2) -> bool:
	_finger = -1
	var best := INF
	for i in 3:
		var place: Vector3 = [china.position+U*.105,saucer.position+U*.018,cup.position+U*.062][i]
		var center: Vector2 = f.at(f.HOME+place)
		var shift: Vector2 = p-center
		var radius: Vector2 = [Vector2(251,159),Vector2(149,107),Vector2(76,113)][i]
		var d := minf((shift/radius).length(),p.distance_to(grip(f,i))/84.)
		if d<1. and d<best:
			_finger = i
			best = d
	if _finger<0: return false
	_saved = Vector3(tilt.x,tilt.y,slide)
	_press = p
	f.wave_kind = &"glass" if _finger==2 else &"ceramic"
	f.wave_edge = grip(f,_finger)
	f.sound.cue(&"cup" if _finger==2 else &"spoon")
	return true


func drag(f: Node, p: Vector2) -> void:
	var delta := p-_press
	if _finger==2:
		var a: Vector2 = f.at(f.HOME+START+U*.104)
		var b: Vector2 = f.at(f.HOME+START+X*.2+U*.104)
		slide = clampf(_saved.z+.2*delta.dot(b-a)/(b-a).length_squared(),-.231,.055)
	else:
		tilt[_finger] = clampf(_saved[_finger]-delta.y/122.,-.39,1.48)


func changed() -> bool:
	return not _saved.is_equal_approx(Vector3(tilt.x,tilt.y,slide))


func release(abort := false) -> void:
	if abort:
		tilt = Vector2(_saved.x,_saved.y)
		slide = _saved.z
	_finger = -1


func joined() -> bool:
	return not caught.has(false)


func pose(f: Node, spread: float, fade: float) -> void:
	var angles := RISE*tilt*spread
	china.basis = Basis(U,spin.x)*Basis(X,-angles.x)
	china.position = f.BOWL+U*FOOT.x*absf(sin(angles.x))
	saucer.basis = Basis(U,spin.y)*Basis(Z,angles.y)
	saucer.position = f.PLATE+U*FOOT.y*absf(sin(angles.y))
	water.position = china.position+U*.121-Z*.039*sin(angles.x)
	cup.position.x = slide
	cup.rotation.y = spin.z
	inscription.visible = true
	glass.set_shader_parameter("clock",f.clock)
	# Rolling each rim changes the angle of its reflected ray by twice
	# the tilt. Both land on the same water plane as the shifted glass.
	var target: Vector3 = f.HARBOUR+U*.002
	spots[0] = target+Z*1.06*tan(2.*(RISE.x-angles.x))
	spots[1] = target+X*.282*tan(2.*(angles.y-RISE.y))
	spots[2] = target+X*(cup.position.x-.020)*.63
	spots[0] += X*.032*sin(spin.x)
	spots[1] -= Z*.024*sin(spin.y)
	spots[2] += Z*.026*sin(spin.z)
	origins[0] = china.transform*Vector3(.10,.135,-.029)
	origins[1] = saucer.transform*Vector3(.021,.028,-.064)
	origins[2] = cup.position+U*.085
	for i in 3:
		var near := spots[i].distance_to(target)
		caught[i] = near<(.021 if i==2 else .024)
		var band := beams[i]
		band.visible = fade>.001
		if not band.visible: continue
		var paint := band.material_override as ShaderMaterial
		paint.set_shader_parameter("clock",f.clock)
		paint.set_shader_parameter("start",origins[i])
		paint.set_shader_parameter("end",spots[i])
		paint.set_shader_parameter("strength",fade*(.52+.45*exp(-near*36.)))
		f._flare(i,spots[i]+U*.008,.116 if caught[i] else .081,fade*(.91 if caught[i] else .59),.41)
	var converged := Vector3(float(caught[0]),float(caught[1]),float(caught[2]))
	f._broth[1].set_shader_parameter("caustics",Vector4(converged.x,converged.y,converged.z,fade))
	glass.set_shader_parameter("power",fade*(.97 if caught[2] else .12))
	if fade>.001:
		f._flare(3,target,.228 if joined() else .135,fade*(1. if joined() else .41),.51)
	if _finger>=0:
		f.wave_edge = f.at(f.HOME+spots[_finger])
