extends Node3D
## A single warm landing inside the blue well. Local +Z points to the viewer.
const Craft := preload("res://floors/echo/fittings.gd")
const PEARL := Color("f5dbac")
const BRASS := Color("c88b4c")
const COPPER := Color("975023")
const DARK := Color("544235")
const DOOR := Color("854631")
const WAINSCOT := Color("58665e")
const CENTER := Vector3(0, -1.38, 0)
const AXLE := CENTER + Vector3(-.573,0.,.049)

var _hinge := Node3D.new()
var _bulb := OmniLight3D.new()
var _spill := OmniLight3D.new()
var _cream := StandardMaterial3D.new()
var _dye := StandardMaterial3D.new()
var _aureole := ShaderMaterial.new()
var _metal := Craft.new()
var _wall := Craft.new()
var _wood := Craft.new()


func _hang(parent: Node3D, batch: Craft, finish: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = batch.bake()
	part.material_override = finish
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)


func build(f: Node) -> void:
	# A shallow barrel vault behind the lintel.
	var face := Craft.new()
	var trim := Craft.new()
	var flame := Craft.new()
	var backlit := Craft.new()
	var tile := Craft.new()
	_hinge.position = AXLE
	add_child(_hinge)
	_cream.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cream.albedo_color = Color("fff8ce")
	_dye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dye.albedo_color = Color("ffe59d")
	backlit.box(CENTER + Vector3(0,1.019,-1.31),Vector3(1.58,2.44,.036),PEARL)
	for side in [-1.,1.]:
		backlit.box(CENTER+Vector3(.637*side,1.013,-.72),Vector3(.08,2.38,1.214),PEARL)
	backlit.box(CENTER+Vector3(0,.015,-.728),Vector3(1.26,.039,1.337),PEARL)
	backlit.box(CENTER+Vector3(0,2.072,-.728),Vector3(1.26,.039,1.337),PEARL)
	_arch()
	backlit.box(CENTER + Vector3(0,2.215,-.135),Vector3(1.18,.334,.03),PEARL)
	face.box(Vector3(.572,1.028,0),Vector3(1.144,2.047,.064),DOOR,.012)
	for x in [.064,1.08]:
		face.box(Vector3(x,1.03,.039),Vector3(.119,2.031,.032),COPPER,.009)
	for h in [.104,.76,1.906]:
		face.box(Vector3(.57,h,.043),Vector3(.961,.107,.035),COPPER,.008)
	for section in [Vector2(.425,.48),Vector2(1.339,.948)]:
		face.box(Vector3(.572,section.x,.036),Vector3(.828,section.y,.013),DOOR.lightened(.045))
		for sign_value in [-1.,1.]:
			face.box(Vector3(.572+sign_value*.417,section.x,.048),Vector3(.034,section.y,.026),BRASS)
			face.box(Vector3(.572,section.x+sign_value*section.y*.5,.048),Vector3(.837,.033,.026),BRASS)
	trim.disk(Vector3(.98,.981,.056),Vector3.BACK,.076,.063,BRASS)
	trim.ring(Vector3(.982,.981,.111),Vector3.BACK,.066,.013,PEARL)
	for h in [.21,.92,1.88]:
		_metal.disk(AXLE + Vector3(0,h,0),Vector3.UP,.039,.117,BRASS)
	for side in [-1.,1.]:
		_wood.box(CENTER+Vector3(.635*side,1.17,-.028),Vector3(.132,2.413,.215),DARK)
		_wood.box(CENTER+Vector3(.697*side,1.17,.069),Vector3(.042,2.413,.049),BRASS)
	# Lattice above the door and the lit bell shade.
	for h in [2.076,2.443]:
		_wood.box(CENTER+Vector3(0,h,-.048),Vector3(1.523,.107,.222),DARK)
	for i in 7:
		var x := -.542 + .18*i
		_wood.rod(CENTER+Vector3(x,2.08,.03),CENTER+Vector3(x,2.443,.03),.018,BRASS,10)
		if i<6:
			_wood.rod(CENTER+Vector3(x,2.16,.025),CENTER+Vector3(x+.18,2.36,.025),.009,COPPER,8)
	var lintel := CENTER+Vector3(0,2.634,-.198)
	_wall.box(lintel,Vector3(.43,.293,.234),Color("ac8657"))
	_metal.disk(lintel,Vector3.BACK,.145,.223,BRASS)
	_metal.rod(lintel+Vector3.BACK*.2,lintel+Vector3(0,.045,.54),.043,COPPER,24)
	_metal.turn(lintel+Vector3.BACK*.525,Vector3.UP,PackedVector2Array([
		Vector2(0,.09),Vector2(.054,.09),Vector2(.125,.02),
		Vector2(.236,-.044),Vector2(.238,-.07),Vector2(.204,-.067)]),DARK,44)
	flame.turn(lintel+Vector3.BACK*.525,Vector3.UP,PackedVector2Array([
		Vector2(0,-.247),Vector2(.083,-.222),Vector2(.127,-.149),Vector2(.122,-.062),Vector2(0,-.062)]),PEARL,36)
	# The curved terrazzo lip supports two guardrails and a pair of corbels.
	var last := Vector3.ZERO
	for i in range(41):
		var x := lerpf(-1.82,1.82,i/40.)
		var toe := CENTER+Vector3(x,0.,.672 - .177*x*x)
		if i>0:
			tile.panel(toe,last,last-Vector3.UP*.204,toe-Vector3.UP*.204,Color("775f4a"))
			tile.panel(last,toe,CENTER+Vector3(toe.x,0,-.542),CENTER+Vector3(last.x,0,-.542),PEARL)
			_metal.rod(last,toe,.043,BRASS,12)
			if absf(x-.045)>.62:
				_metal.rod(last+Vector3.UP*.68,toe+Vector3.UP*.68,.034,BRASS,14)
		if absf(x)>.58 and (i%2==0 or i==13 or i==27):
			_metal.rod(toe,toe+Vector3.UP*.69,.019,DARK,10)
		last = toe
	for x in [-1.03,1.03]:
		_metal.rod(CENTER+Vector3(x,-.17,.312),CENTER+Vector3(x,-.61,-.47),.123,DARK,16)
	_wall.box(CENTER+Vector3(0,-.482,-.57),Vector3(2.64,.37,.34),WAINSCOT)
	_hang(_hinge,face,f.style("wood",Color("f2c198"),.15))
	_hang(_hinge,trim,f.style("metal",PEARL))
	_hang(self,_wall,f.style("plaster",Color("eee2d6"),.67))
	_hang(self,_wood,f.style("wood",PEARL,.48))
	_hang(self,_metal,f.style("metal",PEARL,.9))
	_hang(self,tile,f.style("stone",PEARL,.18))
	_hang(self,backlit,_dye)
	_hang(self,flame,_cream)
	_bulb.position = lintel + Vector3(0,-.298,1.18)
	_bulb.light_color = Color("ffd991")
	_bulb.omni_range = 5.6
	add_child(_bulb)
	_spill.position = Vector3(.397,-.29,.489)
	_spill.light_color = Color("ffda8c")
	_spill.omni_range = 2.33
	add_child(_spill)


func _arch() -> void:
	var vault := Craft.new()
	const SEGMENTS := 126
	# A rectangular reveal opens into a curved shell. The outer lip recedes
	# along the optical axis toward the final turn of the staircase.
	for j in range(11):
		var u := float(j) / 10.0
		var first := vault.vertices.size()
		for i in range(SEGMENTS + 1):
			var a := TAU * float(i)/SEGMENTS
			var x := cos(a)
			var y := sin(a)
			var inner := 1.0 / maxf(absf(x)/.634,absf(y)/1.204)
			var r := Vector3(x*inner,y*inner-.177,-.083)
			var outer := Vector3(3.12*x,2.64*y-.06,-1.25)
			var p := r.lerp(outer,u)
			p.z += .87*sin(PI*u) - .282*sin(TAU*u)
			p.x -= p.z*.26
			p.y -= p.z*.28
			var normal := Vector3(-x*u,-y*u,1.).normalized()
			vault.vertex(p,normal,PEARL,Vector2(float(i)/SEGMENTS,u))
			if i > 0 and j > 0:
				var k := first+i
				vault.quad(k-SEGMENTS-2,k-SEGMENTS-1,k,k-1)
	_aureole.shader = preload("res://floors/echo/vault.gdshader")
	_aureole.set_shader_parameter("lime",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	_aureole.set_shader_parameter("granite",preload("res://materials/rock_face_03_diff_1k.jpg"))
	_hang(self,vault,_aureole)


func animate(t: float, focus: float, flash: float, flight: float) -> void:
	var open := smoothstep(.73,.98,flight)
	_aureole.set_shader_parameter("shine",.013+.61*focus+.61*open+.53*flash)
	_hinge.rotation.y = open*.69 + flash*.048
	_bulb.light_energy = .016 + 1.56*focus + 2.4*flash + .05*sin(t*3.21)
	_spill.light_energy = .005 + .136*focus + .45*open + .56*flash
	_dye.albedo_color = Color("ffb94c").lerp(Color("ffe5ab"),minf(1.,open+flash))*(.044+.956*maxf(open,focus))
	_cream.albedo_color = Color("fff8ce")*(.049+.951*maxf(open,focus))
