extends MeshInstance3D
## One riser per pair of bays. The centre-line lies on a pier, not in a window.
## Each swept bend has the same diameter as the mating straight socket.
const Geometry := preload("res://world/details/surface.gd")
const RAD := 0.059
const GAP := 0.155
const U := Vector3.UP
const Z := Vector3.BACK
# One specification per building front, from the clothesline towards the quay.
# Enamel, degree of weathering, roll profile. Newer replacements are scattered.
const WEST := [
	["c2b9a3", .77, 0], ["86a6a1", .47, 2], ["b1b7b3", .66, 1], ["d3c6ac", .41, 0],
	["96aba9", .72, 1], ["b4afa0", .58, 0], ["d2c8ae", .81, 2], ["9fa8ac", .44, 1]]
const EAST := [
	["b4b7ac", .48, 1], ["cbb698", .70, 0], ["829f9e", .62, 2], ["bac1bc", .33, 0],
	["a2a79a", .79, 2], ["8da9ac", .54, 1], ["c9bfab", .69, 2]]
const BAND := Color("586667")
const BOLT := Color("bf9d70")
const SEAL := Color("303e41")
const EDGE := Color("869595")
const SHOE := Color("525e5e")
const DRAIN := Color("1a2c32")
var body := Geometry.new()
var bracket := Geometry.new()
var _roll := 0
var runs := 0
var clips := 0


func setup(houses: Node3D) -> void:
	var caps := {}
	for site in houses.sites:
		if int(site.bay) % 2 == 1 and (site.side < 0 or site.bay >= 3):
			caps[site.side * (site.bay+1)] = site
	var hardware: Array[Transform3D] = []
	var finishes := PackedColorArray()
	_mount()
	for site in caps.values():
		var out: Vector3 = Vector3.RIGHT * (-site.side)
		var foot: Vector3 = site.wall + Z*2.121
		foot.y = 0.055
		var frame := Basis(out, U, out.cross(U))
		var top: float = site.wall.y + houses.STOREY - foot.y
		var spec: Array = WEST[int(site.bay)/2] if site.side < 0 else EAST[(int(site.bay)-3)/2]
		var tint := Color(spec[0])
		var age: float = spec[1]
		_roll = spec[2]
		var first := body.vertices.size()
		_riser(top,tint)
		for i in range(first,body.vertices.size()):
			# The noise follows the pipe, including the offset floors on the west.
			var p := body.vertices[i]
			body.uvs[i] = Vector2(p.y-top,age)
			body.response[i] = Vector2(p.x-GAP,p.z)
			body.vertices[i] = frame*p+foot
			body.normals[i] = frame*body.normals[i]
		for j in range(int(site.floor)+1):
			var level: float = top-(j+1)*houses.STOREY
			for dy in [0.55,2.38]:
				if level+dy>0.33:
					finishes.append(Color(1.,1.,1.,age))
					hardware.append(Transform3D(frame,foot+U*(level+dy)))
		runs += 1
	mesh = body.bake()
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://world/zinc.gdshader")
	enamel.set_shader_parameter("patina",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	material_override = enamel
	var fasteners := MultiMesh.new()
	fasteners.transform_format = MultiMesh.TRANSFORM_3D
	fasteners.use_colors = true
	for i in bracket.vertices.size():
		bracket.uvs[i] = Vector2.ZERO
		bracket.response[i] = Vector2(bracket.vertices[i].x-GAP,bracket.vertices[i].z)
	fasteners.mesh = bracket.bake()
	fasteners.instance_count = hardware.size()
	for i in hardware.size():
		fasteners.set_instance_transform(i,hardware[i])
		fasteners.set_instance_color(i,finishes[i])
	var straps := MultiMeshInstance3D.new()
	straps.name = "WallClamps"
	straps.multimesh = fasteners
	straps.material_override = enamel
	add_child(straps)
	clips = hardware.size()
	body = null
	bracket = null


func _mount() -> void:
	# Steel saddle behind the pipe, wall plate, two anchors with washers,
	# moulded rubber insert and split clamping band.
	var p := Vector3(GAP,0,0)
	bracket.box(Vector3(0.012,0,0),Vector3(0.030,0.207,0.083),BAND)
	bracket.box(Vector3(0.065,0,0),Vector3(0.080,0.042,0.046),EDGE)
	for section: float in [-1.0,1.0]:
		var base := Vector3(0.023,section*0.071,0)
		bracket.rod(base,base+Vector3.RIGHT*0.011,0.021,SEAL,18)
		bracket.rod(base+Vector3.RIGHT*0.010,base+Vector3.RIGHT*0.025,0.013,BOLT,6,-1,true)
		var lug := p + section*Z*0.075
		var wing := lug-Vector3.RIGHT*0.019
		bracket.box(lug,Vector3(0.022,0.032,0.023),EDGE)
		bracket.rod(wing,wing+Vector3.RIGHT*0.042,0.0065,SEAL,12,-1,true)
		bracket.rod(wing+Vector3.RIGHT*0.032,wing+Vector3.RIGHT*0.042,0.010,BOLT,6,-1,true)
	_profile(bracket,0.0,[-.029,.058,-.026,.064,.026,.064,.029,.058],SEAL)
	_profile(bracket,0.0,[-.021,.063,-.019,.068,-.015,.072,.014,.072,.019,.069,.021,.063],BAND)
	_profile(bracket,0.0,[.012,.071,.014,.073,.016,.072],EDGE)


func _riser(top: float, color: Color) -> void:
	var bottom := 0.318
	var lip := top-0.31
	_profile(body,0,[bottom+.034,RAD,lip,RAD],color)
	for i in range(1,ceili(top/3.2)):
		var y := top-3.2*i+0.23
		if y<0.69:
			continue
		_socket(y,color)
	# A rain head spans the fascia, with a folded return into the roof edge.
	_profile(body,lip,[0.,RAD,.062,.067,.117,.107,.16,.12,.28,.122,.30,.113],color)
	_profile(body,lip,[.246,.120,.253,.129,.266,.129,.276,.120],EDGE)
	body.box(Vector3(.044,lip+.227,0),Vector3(.144,.147,.17),BAND)
	body.box(Vector3(.133,lip+.292,0),Vector3(.257,.052,.218),EDGE)
	_socket(lip-.027,color)
	# A dark enamel shoe turns into the street trap. Both quarter turns
	# share a vertical tangent at the joint and stop short of the grille.
	_socket(bottom+.053,SHOE)
	_profile(body,0,[bottom-.003,RAD,bottom+.031,RAD],SHOE)
	var end := Vector3(GAP,bottom,0)
	var radius := 0.114
	for k in range(25):
		var a := 0.5*PI*k/24.0
		var path := end+Vector3(radius*(1.0-cos(a)),-radius*sin(a),0)
		_ring(body,path,Vector3(sin(a),-cos(a),0),RAD,SHOE,k>0)
	var elbow := end+Vector3(radius,-radius,0)
	for k in range(25):
		var a := 0.5*PI*k/24.0
		var path := elbow+Vector3(radius*sin(a),radius*(cos(a)-1.0),0)
		if k>0:
			_ring(body,path,Vector3(cos(a),-sin(a),0),RAD,SHOE,true)
	var drain_x := GAP + 2.0*radius
	var insertion := Vector3(drain_x,0.09,0)
	_ring(body,Vector3(drain_x,0.006,0),-U,RAD,SHOE,true)
	body.rod(insertion-U*.056,insertion-U*.039,.066,EDGE,32,-1,true)
	body.box(Vector3(drain_x,.001,0),Vector3(.277,.01,.375),BAND)
	body.box(Vector3(drain_x,.007,0),Vector3(.24,.006,.344),DRAIN)
	for i in range(-6,7):
		if abs(i) > 2:
			body.box(Vector3(drain_x,.011,i*.026),Vector3(.25,.009,.009),EDGE)
		else:
			for s: float in [-1, 1]:
				body.box(Vector3(drain_x+s*.092,.011,i*.026),Vector3(.066,.009,.009),EDGE)
	for i: float in [-1,1]:
		for j: float in [-1,1]:
			var bolt := Vector3(drain_x+.128*i,.005,.178*j)
			body.rod(bolt,bolt+U*.004,.0065,BOLT,8,-1.0,true)


func _socket(y: float, color: Color) -> void:
	_profile(body,y,[-.065,RAD,-.04,.068,.032,.068,.037,.073,.048,.073,.052,.06],color)
	_profile(body,y,[.049,.063,.051,.065,.056,.063,.058,.058],SEAL)
	if _roll == 0:
		_profile(body,y,[-.032,.067,-.03,.070,-.025,.070,-.023,.067],color.lightened(.095))
	elif _roll == 1:
		_profile(body,y,[-.036,.067,-.03,.072,-.022,.072,-.016,.067],color)
		_profile(body,y,[-.008,.067,-.002,.072,.006,.072,.012,.067],color)
	else:
		_profile(body,y,[-.028,.067,-.025,.07,-.021,.071,.006,.071,.01,.07,.013,.067],BAND)
		_profile(body,y,[.004,.07,.006,.072,.008,.072,.01,.07],EDGE)


func _profile(g: Geometry, y: float, section: Array, color: Color) -> void:
	for j in range(0,section.size(),2):
		var delta := Vector3(float(section[mini(j+3,section.size()-1)])-float(section[maxi(j-1,1)]),
				float(section[mini(j+2,section.size()-2)])-float(section[maxi(j-2,0)]),0)
		_ring(g,Vector3(GAP,y+section[j],0),delta.normalized(),section[j+1],color,j>0,true)


func _ring(g: Geometry, p: Vector3, tangent: Vector3, radius: float, col: Color,
		connect_previous: bool, upright := false) -> void:
	const SIDES := 48
	var first := g.vertices.size()
	var normal := Vector3(tangent.y,-tangent.x,0)
	var across := Vector3.RIGHT if upright else normal
	for i in SIDES:
		var a := TAU*i/SIDES
		var radial := across*cos(a)+Z*sin(a)
		var n := (radial*tangent.y - U*tangent.x).normalized() if upright else radial
		g.vertex(p+radius*radial,n,col)
		if connect_previous:
			var j := first+i
			var k := first+(i+1)%SIDES
			g.quad(j-SIDES,k-SIDES,k,j)
