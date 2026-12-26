extends Node3D

const Geometry = preload("res://world/details/surface.gd")
const Garden = preload("res://world/details/bougainvillea.gd")
const FINISH := preload("res://world/details/balcony.gdshader")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const BRASS := Color("9d7659")
const IRON := Color("565454")
enum { TOWEL, TEE, JEANS }
enum { PLAIN = 3, BLUE = 5, BAND, CHECK }

var _surface := ShaderMaterial.new()
var _geo: Geometry
var _rng := RandomNumberGenerator.new()


func setup(houses: Node3D) -> void:
	_geo = Geometry.new()
	_rng.seed = 84021
	var plants := Garden.new(_geo)
	var plumbing := {}
	var flowering_rails := {}
	for site in houses.sites:
		var bay: int = site.bay
		var floor_id: int = site.floor
		var side: int = site.side
		if side > 0 and bay < 2:
			continue
		var west := side < 0
		var outward := -side * X
		var feature := west and bay == 0 and floor_id == 3
		var hanging: bool = site.kind in ["balcony","cage"]
		var lush := (west and bay == 1 and floor_id in [3,4]) or (not west and bay in [2,3,4] and floor_id == 3)
		if feature:
			plants.terrace(site.rail)
			flowering_rails[side] = site.rail
		elif lush or (bay < 8 and floor_id > 1 and _rng.randf() < 0.42):
			var offset: float = _rng.randf_range(-0.36,0.36) * site.width
			if side == 1 and bay == 2 and floor_id == 3:
				offset = 0.45
				flowering_rails[side] = site.rail+Z*offset
			plants.pot(site.rail+Z*offset,outward,lush or _rng.randf() < 0.57,hanging,lush)
			if lush:
				plants.pot(site.rail-Z*offset*0.91,outward,false,hanging,false)
		if bay != 0 and bay < 13 and floor_id > 0 and not hanging and (_rng.randf() < 0.46 or bay == 2):
			_unit(site.ac,outward,bay < 5)
		if west and bay == 1 and floor_id == 2:
			_unit(site.ac-Z*3.25+U*0.69,outward,true)
		if bay > 0 and bay < 12:
			var key := side*(bay+1)
			if not plumbing.has(key):
				plumbing[key] = [site.pipe,site.pipe]
			plumbing[key][1] = site.pipe + U*3.12
	for side in flowering_rails:
		plants.trailing_vines(flowering_rails[side],side < 0)
	for key in plumbing:
		var ends: Array = plumbing[key]
		_drain(ends[0],ends[1],-signi(key)*X)
	_lines()
	var group := MeshInstance3D.new()
	_surface.shader = FINISH
	group.mesh = _geo.bake()
	group.material_override = _surface
	add_child(group)
	_geo = null


func pose(t: float, wind: float) -> void:
	_surface.set_shader_parameter("weather",Vector2(t, wind))


func _drain(foot: Vector3, roof: Vector3, outward: Vector3) -> void:
	var zinc := Color("ac977c").lerp(Color("637573"),_rng.randf()*0.73)
	var start := foot + U*2.6
	_geo.rod(start,roof,0.066,zinc,9,-1.0,true)
	while start.y < roof.y-0.6:
		var joint := start + U*0.38
		_geo.rod(joint,joint+U*0.097,0.082,zinc.lightened(0.13),9)
		_geo.rod(joint-U*0.036,joint,0.084,IRON,9)
		_geo.box(joint-outward*0.079,Vector3(0.062,0.09,0.25),BRASS)
		start.y += 3.2


func _unit(top: Vector3, outward: Vector3, near: bool) -> void:
	var shell := Color("dbd1be").lerp(Color("a5afa9"),_rng.randf())
	var pos := top-U*0.296
	_geo.box(pos,Vector3(0.35,0.56,0.864),shell)
	_geo.box(top,Vector3(0.376,0.034,0.88),shell.lightened(0.17))
	var face := pos+outward*0.181+Z*0.121
	var a := Z*0.27
	var b := U*0.27
	_geo.panel(face-a-b,face-a+b,face+a+b,face+a-b,shell,4)
	_geo.box(face-Z*0.39+U*0.14, Vector3(0.014,0.056,0.158),Color("4d797e"))
	_geo.box(face-Z*0.35+U*0.14, Vector3(0.017,0.037,0.035),Color("e68b56"))
	for sign_id in [-1,1]:
		var bracket: Vector3 = pos+Z*0.321*sign_id-U*0.318
		_geo.box(bracket,Vector3(0.493,0.05,0.053),IRON)
		_geo.rod(bracket+outward*0.14,bracket-outward*0.25-U*0.31,0.024,BRASS,4)
	if not near:
		return
	for i in 9:
		_geo.box(top + Z*0.433 - U*(0.084+0.051*i),Vector3(0.235,0.029,0.007),Color("48545a"))
	var origin := pos+Z*0.40-U*0.13
	_cable(origin,origin-outward*0.275+Z*0.090,0.31,0.017,Color("c0b7a0"),8)


func _along(a: Vector3, b: Vector3, sag: float, v: float) -> Vector3:
	return a.lerp(b,v)-U*(4.0*sag*v*(1.0-v))


func _cable(a: Vector3, b: Vector3, sag: float, radius: float, tint: Color, pieces: int) -> void:
	var prev := a
	for i in pieces:
		var at := _along(a,b,sag,float(i+1)/pieces)
		_geo.rod(prev,at,radius,tint,5)
		prev = at


func _lines() -> void:
	for i in 2:
		_cable(Vector3(-5.17,9.02,-4.4),Vector3(-5.69,8.2,-13.18),0.43+i*0.18,0.012,IRON,16)
		_cable(Vector3(4.11,11.63,-13.3),Vector3(3.31,10.82,-23.1),0.75+i*0.11,0.017,IRON,16)
	_cable(Vector3(-5.43,13.62,-55.31),Vector3(3.87,12.26,-51.87),1.4,0.021,IRON,19)
	_drying_line(Vector3(-5.86,10.94,-28.91),Vector3(3.65,9.57,-25.4),0.61,[
		[0.10,0.54,0.54,"cb965a",TEE,PLAIN],
		[0.17,0.62,0.99,"d3e4e0",TOWEL,BAND],
		[0.26,0.83,0.62,"f2e6cf",TEE,BLUE],
		[0.38,0.75,0.91,"e7e9e2",TOWEL,PLAIN],
		[0.48,0.61,0.42,"d97655",TEE,PLAIN],
		[0.57,0.90,0.70,"f5efdd",TEE,BAND],
		[0.71,0.49,0.82,"8196a9",JEANS,PLAIN],
		[0.79,0.63,0.57,"e2cbc3",TOWEL,CHECK],
		[0.87,0.74,0.72,"c3dce3",TEE,PLAIN]])
	_drying_line(Vector3(-5.33,8.18,-44.3),Vector3(4.23,7.83,-41.04),0.74,[
		[0.12,0.97,0.65,"eeded5",TOWEL,BAND],
		[0.25,0.58,0.44,"dfae70",TEE,PLAIN],
		[0.32,0.95,0.98,"ded8cc",TOWEL,PLAIN],
		[0.46,0.54,0.64,"b2c6df",JEANS,PLAIN],
		[0.78,0.94,0.62,"dee2df",TEE,BLUE]])
	# A bamboo outrigger carries the closer line down the left wall, leaving the water open.
	var spar := Vector3(-2.56,7.91,-20.18)
	_geo.rod(Vector3(-5.04,7.86,-20.18),spar+0.22*X,0.046,Color("bc8d5c"),8,-1.0,true)
	_geo.rod(Vector3(-5.04,7.10,-20.18),spar-X*0.42,0.026,IRON,6)
	_drying_line(Vector3(-5.84,7.43,-13.19),spar,0.43,[
		[0.14,0.64,0.94,"c5d7de",TOWEL,BAND],
		[0.25,1.16,0.84,"f7efdd",TEE,BLUE],
		[0.43,0.86,1.13,"e9dfcf",TOWEL,BAND],
		[0.58,0.64,0.42,"ba6656",TEE,PLAIN],
		[0.71,0.63,0.91,"90a1a4",JEANS,PLAIN],
		[0.82,0.87,0.78,"dcccb9",TEE,PLAIN]])


# Each item gives the along-line fraction, width and length in metres, dye, cut and weave.
func _drying_line(a: Vector3, b: Vector3, sag: float, wardrobe: Array) -> void:
	_cable(a,b,sag,0.016,BRASS,18)
	for item in wardrobe:
		var start := _along(a,b,sag,item[0])
		var end := _along(a,b,sag,item[0] + item[1]/a.distance_to(b))
		_clothing(start,end,item[2],Color(item[3]),item[4],item[5])
		var hook := 0.225 if item[4] == TEE else 0.0
		for peg in [start.lerp(end,hook),end.lerp(start,hook)]:
			_geo.box(peg,Vector3(0.037,0.11,0.042),BRASS)


func _clothing(a: Vector3, b: Vector3, drop: float, tint: Color, cut: int, pattern: int) -> void:
	var first := _geo.vertices.size()
	var span := b-a
	var side := span.normalized().cross(U)
	var phase := _rng.randf_range(0,TAU)
	var bias := _rng.randf_range(-0.28,0.18)
	var width := [0.45,0.09,0.0,0.38,0.38,0.36,0.32,0.28]
	var lengths := [0.0,0.096,0.26,0.31,0.47,0.66,0.87,1.0]
	for j in lengths.size():
		var v: float = lengths[j]
		for i in 13:
			var u := float(i)/12.0
			var wave := 14.8*u+v*1.9+phase
			var point := a + span*u-U*(drop*v + 0.056*sin(PI*u))
			if cut == TEE:
				point += span*(0.5-u)*width[j]
				point.y -= 0.082*exp(-pow(5.3*(u-0.5),2.0))*(1-v)
				point.y += 0.123*absf(u-0.5) if j == 2 else 0.0
			elif cut == JEANS:
				point += span*signf(u-0.5)*v*0.086
				point.y -= 0.065*v*(u-0.5)
			point += span*(bias*v*v+0.047*sin(4.1*v+phase)*v)
			point += side*(sin(wave)*0.046*v + 0.14*sin(v*2.7))
			point.y -= 0.053*cos(wave)*v + 0.075*(u-0.5)*v*sin(phase)
			var normal := (span.normalized()*(0.78*cos(wave)) - side).normalized()
			_geo.vertex(point,normal,tint,Vector2(u,v),Vector2((0.14+0.095*sin(phase))*v,pattern))
			if i > 0 and j > 0 and not (cut == JEANS and j >= 4 and i in [6,7]):
				var k := first + j*13 + i
				_geo.quad(k-14,k-1,k,k-13)
