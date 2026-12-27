extends Node3D
## Three tree sparrows share a service wire above the shutter.
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("294849")
const CERAMIC := Color("b7c8aa")
const BLACK := Color("2d2530")
const CREAM := Color("f5e2b8")
const POSITIONS := [.145,.411,.787]
var flock: Array[Node3D] = []
var heads: Array[Node3D] = []
var wings: Array[Node3D] = []
var plume: Material
var cable := ShaderMaterial.new()
var elapsed := 10.
var strike := .5


func _line(u: float) -> Vector3:
	return Vector3(4.08*(u-.5),2.934-1.053*u*(1.-u),.747+.035*sin(PI*u))


func _part(parent: Node3D, body: Craft, mat: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = body.bake()
	model.material_override = mat
	parent.add_child(model)
	return model


func _support(host: Node3D) -> void:
	var stay := Craft.new()
	for end: float in [.0,1.]:
		var tip := _line(end)
		var pin := tip-Y*.08
		var bracket := pin-Z*.623
		stay.box(bracket,Vector3(.127,.383,.061),IRON)
		stay.rod(bracket,pin,.021,IRON,14,-1.,true)
		stay.rod(bracket-Y*.163,pin-Z*.14,.014,IRON,10)
		for s: float in [-1.,1.]:
			stay.disk(bracket+Z*.027+Y*.146*s,Z,.015,.021,Color("a77742"),8)
		stay.disk(pin-Y*.031,Y,.014,.157,IRON,12)
		for i in 3:
			stay.disk(pin+Y*(.026+.028*i),Y,.035,.023,CERAMIC,22)
			stay.disk(pin+Y*(.031+.028*i),Y,.048,.011,CERAMIC,22)
		stay.ring(tip,Z,.04,.006,IRON,TAU,0.,26)
	_part(self,stay,host.style("metal",Color.WHITE))
	var tube := Craft.new()
	for i in 88:
		tube.rod(_line(i/88.),_line((i+1)/88.),.0086,BLACK,9)
	cable.shader = preload("res://floors/tide/wire.gdshader")
	_part(self,tube,cable).extra_cull_margin = .14


func _oval(batch: Craft, p: Vector3, axis: Vector3, length_m: float, radius: float, hue: Color) -> void:
	var outline := PackedVector2Array()
	for j in 13:
		var a := PI*j/12.
		outline.append(Vector2(radius*sin(a),-length_m*cos(a)))
	batch.turn(p,axis,outline,hue,18)


func _bird(i: int) -> void:
	var bird := Node3D.new()
	add_child(bird)
	flock.append(bird)
	var breast := Craft.new()
	var rufous: Color = [Color("924729"),Color("874432"),Color("ab6139")][i]
	var plumage := Color("6b4430")
	var perch := Color("955532")
	_oval(breast,Vector3(.0,.075,.0),X+.28*Y,.084,.051,Color("dcc299"))
	_oval(breast,Vector3(-.018,.091,.0),X+.24*Y,.074,.047,plumage)
	for s: float in [-1.,1.]:
		var hip := Vector3(.0,.048,.016*s)
		var foot := Vector3(.004,.013,.017*s)
		breast.rod(hip,foot,.004,perch,7,.003)
		breast.rod(foot-X*.014,foot+X*.017,.003,perch,6,.002)
		breast.rod(foot+X*.012,foot+X*.019-Y*.012,.0027,perch,6,.001)
		var tail := Vector3(-.054,.074,s*.012)
		for k in 3:
			var tip := tail+Vector3(-.096+k*.006,.009,s*(.018-.008*k))
			breast.rod(tail,tip,.004,plumage if k else BLACK,7,.006,true)
		var shoulder := Node3D.new()
		bird.add_child(shoulder)
		shoulder.position = Vector3(.029,.095,.036*s)
		wings.append(shoulder)
		var feathers := Craft.new()
		for j in 8:
			var a := Vector3(.0,.005-.003*j,.0)
			var reach := Vector3(-.127+.0041*j,.017-.008*j,.022*s)
			var tint := rufous if j>4 else plumage.darkened(j*.037)
			feathers.rod(a,reach,.0055,tint,8,.0051,true)
			feathers.rod(reach,reach*1.083,.0051,CREAM if j in [0,4] else BLACK,8,.001,true)
		_oval(feathers,Vector3(-.043,-.011,.014*s),X+.19*Y,.056,.025,plumage)
		for j in 2:
			feathers.rod(Vector3(-.048-.021*j,.013,.029*s),Vector3(-.042-.021*j,-.027,.034*s),
				.0032,CREAM,8,.0014)
		_part(shoulder,feathers,plume)
	_part(bird,breast,plume)
	var skull := Node3D.new()
	bird.add_child(skull)
	heads.append(skull)
	skull.position = Vector3(.055,.118,0.)
	var face := Craft.new()
	_oval(face,Vector3.ZERO,X,.047,.043,CREAM)
	_oval(face,Y*.018-X*.003,Y,.029,.044,rufous)
	_oval(face,X*.028-Y*.021,Y,.03,.021,BLACK)
	face.rod(Vector3(.034,.002,0),Vector3(.075,-.007,0),.014,BLACK,12,.0018)
	for s: float in [-1.,1.]:
		var eye := Vector3(.023,.006,s*.035)
		_oval(face,eye,Z,.006,.009,BLACK)
		_oval(face,eye+Vector3(.003,.003,s*.005),Z,.002,.0025,Color.WHITE)
		_oval(face,Vector3(-.009,-.013,s*.039),X,.013,.009,BLACK)
	_part(skull,face,plume)


func build(host: Node3D) -> void:
	_support(host)
	plume = host.style("cloth",Color.WHITE)
	for i in 3:
		_bird(i)
	reset()


func reset() -> void:
	elapsed = 10.
	rest_line()
	pose(.0,.0)


func rise(host: Node3D, u: float) -> void:
	elapsed = 0.
	strike = u
	host.sound.world(&"wings",_line(u))


func touch(host: Node3D, p: Vector2) -> bool:
	if elapsed<2.27:
		return false
	var u := along_wire(host,p)
	if p.distance_to(host.at(_line(u)+Y*.055))>57.:
		return false
	rise(host,u)
	return true


func along_wire(host: Node3D, p: Vector2) -> float:
	var a: Vector2 = host.at(_line(.0))
	var b: Vector2 = host.at(_line(1.))
	var value := clampf((p-a).dot(b-a)/maxf(1.,(b-a).length_squared()),.04,.96)
	var x: float = host.at(_line(value)).x
	return clampf(value+(p.x-x)/(b.x-a.x),.04,.96)


func line_at(u: float) -> Vector3:
	return _line(u)


func rest_line() -> void:
	cable.set_shader_parameter("load",Vector3.ZERO)


func conduct(t: float, start: float, front: float, bow: float, power: float, up: float, energy: float) -> void:
	# The weight and the three pairs of feet sample the same bowed line.
	var depth := -.65*bow
	cable.set_shader_parameter("load",Vector3(front,depth,(.34+.66*power)*(1.-up)))
	var towards := 1. if start<=.56 else -1.
	var run := clampf((power*3.-1.)*.5,0.,1.)
	for i in flock.size():
		var u: float = POSITIONS[i]
		var x := (u-start)*towards
		var wake := smoothstep(x-.12,x+.105,(front-start)*towards)*smoothstep(.28,.45,power)
		var jump := wake*(1.-smoothstep(.15+.17*i,.64+.17*i,up))
		var pull := minf(u/front,(1.-u)/(1.-front))*depth
		var stride := sin(19.*t+float(i)*1.8)
		var height := (.41+.21*i+.31*energy+.08*stride)*jump
		var reach := towards*(.16+.27*run)*jump
		flock[i].position = _line(u)+Vector3(reach,pull+height,.29*jump)
		flock[i].rotation.y = lerpf(flock[i].rotation.y,.0 if towards>0. else PI,jump)
		heads[i].rotation.z = -.3*bow+.18*stride*jump
		for j in 2:
			var side := float(2*j-1)
			wings[2*i+j].rotation = Vector3(-side*stride*1.11*jump,side*1.39*jump,.15)


func pose(t: float, dt: float) -> void:
	elapsed += dt
	cable.set_shader_parameter("pulse",Vector2(strike,minf(elapsed,3.)))
	for i in flock.size():
		var bird := flock[i]
		var u: float = POSITIONS[i]
		var age := maxf(0.,elapsed-absf(u-strike)*.91)
		var jump := sin(PI*clampf(age/(1.71+.12*i),0.,1.))
		var stride := sin(6.8*t+2.17*i)
		var land := smoothstep(.0,.163,jump)
		var sign_x := -1. if i==1 or i==2 else 1.
		var shake := .052*sin(19.*age)*exp(-age*3.7)*sin(PI*u)
		bird.position = _line(u)+Vector3(sign_x*(1.68+.29*i)*jump,shake+(.924+.36*i)*jump+.045*stride*land,.91*jump)
		bird.scale = Vector3.ONE*(1.03-.069*i)
		bird.rotation = Vector3(.08*stride*land,PI*float(sign_x<0.)-.28*sign_x+3.14*smoothstep(.72,1.03,age)*land,.13*jump)
		var peck := exp(-pow((fposmod(.34*t+i*.7,1.)-.24)*18.,2.))
		heads[i].rotation = Vector3(0.,.36*sin(t*2.78+i*1.841),-.032+.17*stride-.81*peck)
		for j in 2:
			var s := float(2*j-1)
			var flap := sin(41.*age+i)
			wings[2*i+j].rotation = Vector3(-s*flap*1.07*land,s*1.43*land,.21-.11*peck)
