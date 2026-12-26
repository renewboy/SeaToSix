extends MeshInstance3D

# Recessed room fittings and open-weave curtains are separate surfaces so
# opaque objects occlude one another and the glass renders over the lace.
const Geometry := preload("res://world/details/surface.gd")
const U := Vector3.UP
const Z := Vector3.BACK
const PAPER := Color("f6b868")
const OAK := Color("71442e")
const BINDINGS := [Color("a5472b"),Color("356262"),Color("b37c48"),Color("cdc4a4"),Color("3d485e")]

var solid := Geometry.new()
var linen := Geometry.new()
var shade := ShaderMaterial.new()
var _anchor := Vector3.ZERO
var _front := Vector3.RIGHT


func build(sites: Array[Dictionary]) -> void:
	for site in sites:
		if not furnished(site.bay,site.floor):
			continue
		_anchor = site.wall
		_front = Vector3.LEFT * site.side
		var recipe: int = (site.floor + 3*site.bay + site.side) % 5
		var seaside: bool = site.bay == 14
		var wide: bool = site.bay % 3 == 2
		var half := 0.91 if wide else 0.83
		var right := 1.0 if recipe % 2 else -1.0
		var lamp: bool = (seaside and site.floor == (3 if site.side == -1 else 2)) or (
				site.bay == 9 and site.floor == 3 and site.side < 0)
		var bookcase: bool = site.bay in [9,13,14] and site.floor in [2,3]
		solid.rod(_point(0.195,2.225,-half),_point(0.195,2.225,half),0.014,OAK,8)
		_panel(half,right,0.52 + 0.056*recipe,recipe)
		if recipe < 3 or lamp:
			_panel(half,-right,0.33 + 0.06*recipe,recipe)
		if bookcase:
			_case(half,recipe,site.side,site.floor,site.bay)
		if lamp:
			_pendant(-0.27 if site.side < 0 else -0.35,site.side > 0)
	mesh = solid.bake()
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://world/architecture/room.gdshader")
	material_override = wood
	var voile := MeshInstance3D.new()
	voile.mesh = linen.bake()
	shade.shader = preload("res://world/architecture/net.gdshader")
	voile.material_override = shade
	voile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(voile)
	solid = null
	linen = null


static func furnished(bay: int, storey: int) -> bool:
	return (bay in [0, 1, 3, 5, 8, 9, 10, 12] and storey in [2,3,4]) or (bay >= 13 and storey in [1,2,3])


func _point(depth: float, height: float, along: float) -> Vector3:
	return _anchor - _front * depth + U * height + Z * along


func _panel(half: float, hand: float, width: float, recipe: int) -> void:
	var first := linen.vertices.size()
	var rows := 18
	var cols := 32
	var drop := 1.29 if recipe % 2 == 1 else 1.394
	for j in rows+1:
		var v := float(j)/rows
		var sweep := sin(PI * v * 0.87)
		for i in cols+1:
			var u := float(i)/cols
			var phase := TAU * (3.7*u + 0.043*v + 0.1 * recipe) + sweep * 0.45
			var depth := 0.192 + 0.031 * sin(phase) - 0.027 * v
			var puff := width * (0.82 + 0.23*v) * (1.0 - 0.21 * sweep)
			var z := hand * (half - 0.021 - u * puff)
			var y := 2.231 - drop*v + 0.011 * cos(phase)*v
			var normal := (_front - Z * hand * cos(phase) * 1.38).normalized()
			var tint := Color("f4deb9") if recipe < 3 else Color("ccdcd9")
			linen.vertex(_point(depth,y,z),normal,tint,Vector2(u,v),Vector2(sin(phase),recipe))
			if j>0 and i>0:
				var k := first+j*(cols+1)+i
				linen.quad(k-cols-2,k-1,k,k-cols-1)


func _case(half: float, recipe: int, side: int, level: int, bay: int) -> void:
	var top := 1.05 + 0.033 * recipe
	var width := 2.0*half - 0.10
	var z0 := -width * 0.5 + 0.18
	solid.box(_point(0.561,(top+0.71)*0.5,0),Vector3(0.41,top-0.71,width),OAK.darkened(0.28))
	solid.box(_point(0.537,top,0),Vector3(0.486,0.045,width+0.076),OAK)
	for s in [-1.0,1.0]:
		var shift: float = width*0.245*s
		solid.box(_point(0.344,top-0.14,shift),Vector3(0.042,0.17,width*0.46),OAK)
		solid.rod(_point(0.329,top-0.14,shift),_point(0.292,top-0.14,shift),0.023,Color("bd8d4e"),8,0.026,true)
	if side > 0:
		var p := _point(0.51,top+0.023,-0.39)
		if level == 2:
			_pitcher(p,Color("55877e") if bay == 14 else Color("eddbaf"))
			_bowl(p+Z*0.37,Color("d6c5a5"))
		else:
			_bowl(p,Color("d7995b"))
		return
	if level == 2 or bay == 9:
		for i in range(5+recipe):
			var thickness := 0.048 + 0.009*sin(i*5.03)
			var height := 0.252 + 0.061*cos(i*1.97+recipe)
			var cover: Color = BINDINGS[(i+recipe)%5]
			var y := top + 0.022
			var depth := 0.439 + 0.018*sin(3.9*i)
			var p := _point(depth,y+height*0.5,z0+0.5*thickness)
			solid.box(p,Vector3(0.17,height,thickness),cover)
			solid.box(p+U*height*0.5,Vector3(0.148,0.001,thickness-0.01),Color("efd5ab"))
			solid.box(p+_front*0.086 + U*(height*0.25),Vector3(0.004,0.011,thickness*0.85),PAPER)
			z0 += thickness + 0.005
	else:
		for i in 3:
			var p := _point(0.45,top+0.047+i*0.049,-0.38+sin(i)*0.047)
			solid.box(p,Vector3(0.202,0.048,0.275),BINDINGS[(i+recipe)%5])
			solid.box(p+_front*0.014,Vector3(0.178,0.034,0.26),Color("e5d7b4"))


func _pitcher(p: Vector3, tint: Color) -> void:
	solid.rod(p,p+U*0.071,0.062,tint,24,0.086,true)
	solid.rod(p+U*0.071,p+U*0.137,0.086,tint,24,0.080)
	solid.rod(p+U*0.137,p+U*0.202,0.080,tint,24,0.048)
	solid.rod(p+U*0.202,p+U*0.236,0.048,tint,24,0.053)
	solid.rod(p+U*0.234,p+U*0.249,0.059,Color("f1c976"),24,0.061)
	solid.rod(p+U*0.101,p+U*0.113,0.085,Color("91bbab"),24)


func _bowl(p: Vector3, tint: Color) -> void:
	solid.rod(p,p+U*0.029,0.06,tint.darkened(0.17),20,0.068,true)
	solid.rod(p+U*0.029,p+U*0.126,0.068,tint,24,0.133,true)
	solid.rod(p+U*0.122,p+U*0.135,0.138,tint.darkened(0.58),24,0.14)


func _pendant(z: float, conical: bool) -> void:
	var center := _point(0.478,1.844,z)
	solid.rod(center+U*0.116,center+U*0.841,0.008,Color("29222a"),7)
	solid.rod(center+U*0.114,center+U*0.164,0.048,OAK,18,-1.0,true)
	if conical:
		solid.rod(center-U*0.025,center+U*0.036,0.062,PAPER,20,0.079,true)
		solid.rod(center-U*0.007,center+U*0.009,0.213,OAK,36)
	var start := solid.vertices.size()
	var sides := 36
	var rings := 6 if conical else 22
	for i in rings+1:
		var t := float(i)/rings
		var a := PI*(t-0.5)*0.8
		var radius := lerpf(0.211,0.042,t) if conical else 0.166*cos(a)
		var y := 0.124*t if conical else 0.14*sin(a)
		for j in sides+1:
			var u := float(j)/sides
			var outward := Vector3.RIGHT.rotated(U,u*TAU)
			var n := (outward + U*1.35).normalized() if conical else outward*cos(a) + U*sin(a)
			var tint := Color("ffd7a7") if conical else Color("ffbf61")
			solid.vertex(center+radius*outward+U*y,n,tint,Vector2(u,t),Vector2(float(conical),1))
			if i>0 and j>0:
				var k := start+i*(sides+1)+j
				solid.quad(k-sides-2,k-sides-1,k,k-1)
