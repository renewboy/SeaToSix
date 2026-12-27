extends MeshInstance3D
## Turned wood, four open bamboo pipes and a silk wind catcher. UV2 holds
## the suspension angle (or centre assembly) and the surface finish.
const Lathe := preload("res://world/details/quay_mesh.gd")
const BRASS := Color("f0b75d")
const TEAK := Color("a74e24")
const JADE := Color("17736d")
const VERMILION := Color("d93521")
const CORD := Color("8d3020")
const Y := Vector3.UP
const RADIUS := .059
const SHOULDER := .156
var _parts := Lathe.new()


func build(ceiling := false) -> void:
	_parts.finish = Lathe.STEEL
	if ceiling:
		_parts.disk(.019*Y,Y,.024,.01,BRASS,32)
		_parts.ring(.009*Y,Vector3.BACK,.012,.003,BRASS,TAU,0.,24)
		_suspend(0,-1.)
	_parts.ring(-.013*Y,Vector3.RIGHT,.011,.0026,BRASS,TAU,0.,24)
	_parts.finish = Lathe.STRAW
	_parts.rod(-.023*Y,-.107*Y,.0036,CORD,12)
	_bead(-.043*Y,.011,JADE)
	_canopy()
	for i in 4:
		var angle := .18+PI*.5*i
		var first := _parts.vertices.size()
		var pivot := Vector3(cos(angle),0,sin(angle))*RADIUS-Y*SHOULDER
		_pipe(pivot,[.170,.132,.153,.119][i],i)
		_suspend(first,angle)
	var start := _parts.vertices.size()
	_parts.finish = Lathe.STRAW
	_parts.rod(-.151*Y,-.401*Y,.0028,VERMILION,12)
	_bead(-.221*Y,.008,BRASS)
	_parts.finish = Lathe.WOOD
	_parts.turn(-.296*Y,Y,PackedVector2Array([
		Vector2(0,-.013),Vector2(.013,-.012),Vector2(.031,-.007),Vector2(.035,-.004),
		Vector2(.035,.004),Vector2(.031,.007),Vector2(.013,.012),Vector2(0,.013)]),TEAK)
	_bead(-.380*Y,.017,VERMILION)
	_tassel()
	_suspend(start,TAU)
	mesh = _parts.bake()
	_parts = null
	var lacquer := ShaderMaterial.new()
	lacquer.shader = preload("res://world/architecture/chime.gdshader")
	lacquer.set_shader_parameter("timber",preload("res://materials/wood_table_001_diff_1k.jpg"))
	lacquer.set_shader_parameter("shoulder",Vector2(RADIUS,SHOULDER))
	material_override = lacquer
	extra_cull_margin = .26


func _suspend(first: int, angle: float) -> void:
	for i in range(first,_parts.response.size()):
		_parts.response[i].x = angle


func _bead(p: Vector3, radius: float, tint: Color) -> void:
	_parts.finish = Lathe.STEEL if tint == BRASS else Lathe.ENAMEL
	var profile := PackedVector2Array()
	for j in 13:
		profile.append(Vector2.from_angle(PI*(j/12.-.5))*radius)
	_parts.turn(p,Y,profile,tint,24)


func _canopy() -> void:
	_parts.finish = Lathe.WOOD
	_parts.turn(Vector3.ZERO,Y,PackedVector2Array([
		Vector2(0,-.163),Vector2(.014,-.163),Vector2(.021,-.157),Vector2(.046,-.153),
		Vector2(.067,-.154),Vector2(.075,-.158),Vector2(.083,-.157),Vector2(.087,-.153),
		Vector2(.088,-.148),Vector2(.087,-.142),Vector2(.081,-.137),Vector2(.068,-.133),
		Vector2(.047,-.124),Vector2(.026,-.111),Vector2(.018,-.101),Vector2(.016,-.094),
		Vector2(.012,-.091),Vector2(0,-.091)]),TEAK,64)
	_parts.finish = Lathe.ENAMEL
	_parts.disk(-.152*Y,Y,.089,.010,JADE,64)
	_parts.finish = Lathe.STEEL
	for h: float in [.142,.152]:
		_parts.ring(-h*Y,Y,.088,.002,BRASS)
	_parts.ring(-.155*Y,Y,.070,.002,BRASS)
	_parts.ring(-.101*Y,Y,.018,.0025,BRASS)
	_parts.disk(-.094*Y,Y,.011,.005,BRASS,24)


func _pipe(p: Vector3, length_m: float, i: int) -> void:
	_parts.finish = Lathe.STEEL
	_parts.disk(p-.004*Y,Y,.007,.008,BRASS,16)
	_parts.finish = Lathe.STRAW
	_parts.rod(p,p-.049*Y,.0023,CORD,10)
	var top := p-.041*Y
	_parts.finish = Lathe.WOOD
	# Return up the bore so that the end grain stays visible at grazing angles.
	_parts.turn(top,-Y,PackedVector2Array([
		Vector2(0,0),Vector2(.010,0),Vector2(.012,.002),Vector2(.012,.019),
		Vector2(.0118,.026),Vector2(.0127,length_m-.009),Vector2(.013,length_m-.002),
		Vector2(.0125,length_m),Vector2(.010,length_m),Vector2(.0092,length_m-.001),
		Vector2(.009,length_m-.005),Vector2(.008,.012),Vector2(0,.012)]),
		[Color("e8a84e"),Color("f2c478"),Color("db9541"),Color("f4b95d")][i],28)
	_parts.finish = Lathe.ENAMEL
	_parts.disk(top-.022*Y,Y,.0129,.012,JADE,28)
	_parts.finish = Lathe.STEEL
	for h: float in [.009,.023,length_m-.007]:
		_parts.ring(top-h*Y,Y,.0125,.0014,BRASS,TAU,0.,28)


func _tassel() -> void:
	_parts.finish = Lathe.STEEL
	_parts.disk(-.408*Y,Y,.011,.013,BRASS,28)
	_parts.ring(-.406*Y,Y,.011,.002,BRASS,TAU,0.,28)
	_parts.finish = Lathe.STRAW
	var first := _parts.vertices.size()
	_parts.turn(-.405*Y,-Y,PackedVector2Array([
		Vector2(0,0),Vector2(.009,0),Vector2(.012,.008),Vector2(.014,.023),
		Vector2(.017,.042),Vector2(.023,.066),Vector2(.022,.069),Vector2(0,.066)]),VERMILION,96)
	for i in range(first,_parts.vertices.size()):
		var u := _parts.uvs[i].x*TAU
		var loose := smoothstep(.0,.062,-_parts.vertices[i].y-.405)
		loose *= smoothstep(.0,.01,Vector2(_parts.vertices[i].x,_parts.vertices[i].z).length())
		var ridge := cos(24.*u)+.42*cos(11.*u)
		var radial := Vector3(cos(u),0,sin(u))
		_parts.vertices[i] += loose*(radial*ridge*.0014-Y*(.002*ridge+.003*sin(5.*u)))
		_parts.normals[i] = (_parts.normals[i]-loose*.45*sin(24.*u)*Y.cross(radial)).normalized()
	# Loose bundles carry the silhouette beyond the dense core of the fringe.
	for i in 32:
		var u := TAU*i/32.
		var radial := Vector3(cos(u),0,sin(u))
		var root := radial*.012-Y*.434
		var end := radial*(.024+.002*cos(13.*u))-Y*(.478+.005*sin(7.*u))
		_parts.rod(root,end,.0016,VERMILION.lightened(.065*(1.+sin(9.*u))),6,.0008,true)


func ring(phase: float, force: float) -> void:
	material_override.set_shader_parameter("toss",Vector2(phase,force))
