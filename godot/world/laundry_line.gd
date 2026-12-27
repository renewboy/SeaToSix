extends Node3D
## Pin models and sagging ropes share the cloth camera. Short runs are stretched
## between the actual pin positions, even when a sheet slides along the line.
const Geometry := preload("res://world/details/surface.gd")
const WOOD := Color("d7934b")
const IRON := Color("4e4641")
var sheets := []
var margin := Vector2.ZERO
var skitter := 1.
var skitter_from := 1
var watched := -1
var tick := 0.
var kerchief_loose := 0.0
var top_left := Vector2.ZERO
var top_right := Vector2.ZERO
var clips: Array[MeshInstance3D] = []
var cords: Array[MeshInstance3D] = []


func setup(panels: Array) -> void:
	sheets = panels
	top_left = panels[3].peg(false)
	top_right = panels[3].peg(true)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/reed.gdshader")
	material.set_shader_parameter("oak",preload("res://materials/wood_table_001_diff_1k.jpg"))
	var pin := _make_pin()
	for i in 14:
		clips.append(_piece(pin,material))
	var rope := _make_rope()
	for i in 13:
		cords.append(_piece(rope,material))
	for i in range(10,14):
		clips[i].hide()
	for i in range(7,13):
		cords[i].hide()
	refresh()


func _piece(shape: Mesh, finish: Material) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	prop.mesh = shape
	prop.material_override = finish
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(prop)
	return prop


func _make_pin() -> ArrayMesh:
	var geo := Geometry.new()
	# Two bevelled beech jaws narrow around the line and open beyond the spring.
	for side: int in [-1, 1]:
		var first := geo.vertices.size()
		var ring := 12
		for cross: Vector4 in [
			Vector4(-13.4,3.9,3.6,1.5), Vector4(-12.6,4.7,3.4,2.0),
			Vector4(-5.7,4.7,3.0,2.3), Vector4(-2.7,4.7,3.4,2.6),
			Vector4(-1.2,4.7,4.5,2.2), Vector4(1.4,4.7,4.5,2.2),
			Vector4(3.5,4.7,3.4,2.7), Vector4(7.3,4.7,3.9,2.0),
			Vector4(18.3,4.7,5.1,1.9), Vector4(19.0,4.1,5.1,1.6)]:
			for k in ring:
				var angle := TAU*(k+0.5)/ring
				var unit := Vector2(cos(angle),sin(angle))
				var edge := Vector2(signf(unit.x)*pow(absf(unit.x),0.33),signf(unit.y)*pow(absf(unit.y),0.33))
				var n := Vector3(pow(absf(unit.x),1.6)*signf(unit.x),0.0,pow(absf(unit.y),1.6)*signf(unit.y)).normalized()
				var p := Vector3(edge.x*cross.y,cross.x,side*cross.z+cross.w*edge.y)
				geo.vertex(p,n,WOOD,Vector2(p.x/14.,p.y/41.)+Vector2(0.65,0.18))
			var base := geo.vertices.size()-ring
			if base > first:
				for j in ring:
					var i := base+j
					var k := base+(j+1)%ring
					geo.quad(i-ring,i,k,k-ring)
		for cap in [first,geo.vertices.size()-ring]:
			for j in range(1,ring-1):
				geo.triangle(cap,cap+j,cap+j+1)
	# Torsion spring, with its projecting loops on both halves.
	var last := Vector3(-5.2,5.85,2.5)
	for i in range(1,73):
		var phi := i*PI/9
		var point := Vector3(-5.2+i*(10.4/72.0),5.85+2.5*sin(phi),2.5*cos(phi))
		geo.rod(last,point,.57,IRON,7)
		last = point
	for side: int in [-1,1]:
		var front := Vector3(4.9*side,4.1,6.0*side)
		geo.rod(Vector3(5.1*side,4.5,1.75*side),front,.54,IRON,8)
		geo.rod(front,Vector3(-2.8*side,4.1,6.0*side),.61,IRON,8)
	return geo.bake()


func _make_rope() -> ArrayMesh:
	var geo := Geometry.new()
	const SIDES := 12
	for i in 33:
		var f := i/32.0
		for j in SIDES:
			var theta := j * TAU/SIDES
			var n := Vector3(0,sin(theta),cos(theta))
			geo.vertex(Vector3(f,-5.5*f*(1.-f),0)+1.93*n,n,Color("bd8b53"),
				Vector2(f,sin(theta)),Vector2(1,0))
			if i>0:
				var a := i*SIDES+j
				var b := i*SIDES+(j+1)%SIDES
				geo.quad(a-SIDES,b-SIDES,b,a)
	return geo.bake()


func refresh() -> void:
	var first: Vector2 = sheets[0].peg(false)
	var last: Vector2 = sheets[2].peg(true)
	_rope(0,Vector2(-10-margin.x,first.y-72-margin.x*.225),first)
	for i in 2:
		_rope(i+1,sheets[i].peg(true),sheets[i+1].peg(false))
	_rope(3,last,Vector2(maxf(last.x+8,1620+margin.x),last.y-31))
	var shift := Vector2(0,-8.0*kerchief_loose)
	_rope(4,Vector2(790-margin.y*.64,-9-margin.y),top_left+shift)
	_rope(5,top_right+shift,Vector2(1608+margin.x,-14-margin.y))
	cords[6].visible = kerchief_loose > 0.01
	if cords[6].visible:
		_rope(6,top_left+shift,top_right+shift)
	for i in 3:
		for end in 2:
			var peg: Vector2 = sheets[i].peg(end==1)
			var index := 2*i+end
			var twitch := .165*sin(tick*8.8) if watched==index else 0.
			_pin(index,peg,-0.21*sin(i*2.4+end*1.9+1.)+twitch,1.09)
	# A spare pair of little pegs scuttles along the top hem. The
	# weight-bearing clamp stays exactly on its original attachment.
	for i in 2:
		clips[8+i].visible = skitter>0. and skitter<1.
		if clips[8+i].visible:
			var paw := sin(PI*skitter)
			var beat := sin(41.*skitter+PI*i)
			var u := .96-.49*paw-(.017+.007*beat)*i
			var side := skitter_from%2
			var walk: Vector2 = sheets[skitter_from/2].point(Vector2(u if side else 1.-u,.004))
			_pin(8+i,walk,(.45 if i==1 else -.45)+.29*beat,.93*smoothstep(0.,.31,paw))
	_pin(6,top_left+shift,0.14,0.83)
	_pin(7,top_right+shift,-0.17,0.83)


func moving_line(index: int, hanging: bool, a: Vector2, b: Vector2, depth: float) -> void:
	var pin := 10+index*2
	var rope := 7+index*3
	for i in 2:
		clips[pin+i].visible = hanging
	for i in 3:
		cords[rope+i].visible = hanging
	if not hanging:
		return
	var left := Vector2(-16.-margin.x,a.y-89.)
	if index==0:
		left = sheets[1].peg(true)
	var right := Vector2(maxf(1620.+margin.x,b.x+10.),b.y-76.)
	_rope(rope,left,a)
	_rope(rope+1,a,b)
	_rope(rope+2,b,right)
	for i in 3:
		cords[rope+i].position.z = depth-.014
	_pin(pin,a,.12,.98)
	_pin(pin+1,b,-.16,.98)
	for i in 2:
		clips[pin+i].position.z = depth+.018


func _pin(index: int, position_px: Vector2, turn: float, zoom: float) -> void:
	var r := Basis(Vector3.BACK,turn) * Basis(Vector3.UP,-.28)
	var z := 1.99 if index in [6,7] else (.22 if index>=8 else .016)
	clips[index].transform = Transform3D(r.scaled(Vector3.ONE*(zoom*.01)),Vector3(position_px.x*.01,-position_px.y*.01,z))


func _rope(index: int, a: Vector2, b: Vector2) -> void:
	var span := b-a
	var r := Basis(Vector3.BACK,-span.angle())*Basis.from_scale(Vector3(maxf(0.1,span.length()),1.,1.)*.01)
	cords[index].transform = Transform3D(r,Vector3(a.x*.01,-a.y*.01,1.98 if index>3 else -0.005))
