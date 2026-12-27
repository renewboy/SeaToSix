extends Node3D
## The rings are little sheltered harbours. Each one can launch a paper boat.
const Clay := preload("res://world/details/quay_mesh.gd")
const Ware := preload("res://floors/supper/service.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const PORTS := [Vector3(-7.24,0.,-2.7),Vector3(-4.23,0.,3.64),
	Vector3(-.88,0.,-4.85),Vector3(3.02,0.,3.14),Vector3(6.65,0.,4.62)]
const PAINTS := [Color("ed4f28"),Color("186879"),Color("fab741"),Color("4462a4"),Color("e97c39")]
var boats: Array[MeshInstance3D] = []
var flights := PackedFloat32Array()
var found := 0
var ripples := Vector3(-8.,-8.,-8.)


func reset() -> void:
	found = 0
	flights.resize(PORTS.size())
	flights.fill(-8.)
	ripples = Vector3(-8.,-8.,-8.)
	for boat in boats: boat.hide()


func build(f: Node) -> void:
	reset()
	var shore := Clay.new()
	for i in PORTS.size():
		var p: Vector3 = PORTS[i]
		var tree := p+X*.411-Z*.29
		var shape := Clay.new()
		# The knotted ends fold inward, leaving a white paper cap above the gunwale.
		var paint: Color = PAINTS[i]
		var left := X*(-.18)+U*.104
		var right := X*.18+U*.104
		var peak := U*.207
		for side in [-1.,1.]:
			var foot: Vector3 = Z*(side*.029)-U*.032
			var rim: Vector3 = Z*(side*.061)+U*.019
			shape.panel(left,right,foot+X*.072,foot-X*.072,paint.darkened(.15))
			shape.panel(left,foot-X*.072,rim,right,paint)
			shape.panel(right,rim,foot+X*.072,right-U*.01,paint)
			shape.panel(left,rim,peak,peak-X*.004,Color("fff2cf"))
			shape.panel(right,peak,peak+X*.003,rim,Color("ffe8c3"))
			shape.rod(left,rim,.0046,Color.WHITE,6)
			shape.rod(right,rim,.0046,Color.WHITE,6)
		var boat := Ware.part(self,shape,f.style("cloth",Color.WHITE,.63*i))
		boats.append(boat)
		boat.hide()
		# A rocky foothold and a fan of leaves grow through the cut stem.
		var rock := Vector3(.234,.225,.187)
		for j in 4:
			var angle := 1.45*j+i*.45
			var root := tree+X.rotated(U,angle)*(.094*j)
			var height := .28+.062*sin(angle*3.)+.13*(1. if j==0 else .0)
			shore.rod(root-U*.13,root+U*height,rock[j%3],Color("70954d"),11,.122,true)
			shore.rod(root+U*(height-.02),root+U*(height+.048),.126,Color("ada444"),13,.079,true)
			for k in 5:
				var leaf := X.rotated(U,angle+1.29*k)
				var color := Color("438151").lerp(Color("dece58"),.47+.28*cos(angle+k))
				shore.leaf(root+U*height,leaf*.187+U*(.116+.031*k),.052,color)
		var mast := tree+U*.412
		shore.rod(mast,mast+U*.339,.011,Color("754e38"),10,.008)
		shore.panel(mast+U*.328,mast+U*.231,mast+U*.256+X*.164,mast+U*.298+X*.164,paint)
	# Staggered rails and tiny lit boathouses emerge from hollows in the far shore.
	for side in [-1.,1.]:
		for j in range(16):
			if sin(j*4.47+side*.69)>.91: continue
			var x: float = (j*.365+.57+.053*sin(j*.7+side))*side
			var z := -6.16+.143*absf(x)+.112*sin(j*.97+side)
			var base := Vector3(x,0.,z)
			var height := .15+.139*(1.+sin(3.9*x+.54*j))
			var bank := Color("4f7280").lerp(Color("9a784e"),.39+.29*sin(j*4.62))
			shore.rod(base-U*.23,base+U*height,.383,bank,11,.233,true)
			if j%3==2:
				for k in 7:
					var leaf := X.rotated(U,k*.938)
					shore.leaf(base+U*height,leaf*.234+U*(.44+.15*sin(k)),.082,Color("73a26e"))
				continue
			var wall := Color("fbdfb2").lerp(Color("a4e4df"),.46+.43*cos(j))
			var hut := base+U*height
			var span := .186+.079*sin(j*2.04+side)
			shore.box(hut+U*(span*.5),Vector3(.244,span,.195),wall)
			var ridge := hut+U*(span+.082)
			for pitch in [-1.,1.]:
				var foot: Vector3 = ridge-U*.084+X*(.152*pitch)
				shore.panel(ridge-Z*.117,ridge+Z*.117,foot+Z*.117,foot-Z*.117,Color("ac4d34"))
				shore.rod(foot-Z*.117,foot+Z*.117,.013,Color("71372a"),8)
				shore.box(hut+Vector3(.064*pitch,span*.63,.098),Vector3(.043,.049,.004),Color("25475e"))
			shore.panel(ridge+Z*.098,hut+Vector3(.12,span,.098),hut+Vector3(-.12,span,.098),ridge+Z*.098,wall)
	Ware.part(self,shore,f.style("stone",Color.WHITE,.42))


func locate(f: Node, p: Vector2) -> int:
	var best := 91.
	var choice := -1
	for i in PORTS.size():
		var point: Vector3 = f.HOME+PORTS[i]
		if f.lens.is_position_behind(point): continue
		var d := p.distance_to(f.at(point))
		if d<best:
			best = d
			choice = i
	return choice


func cast(f: Node, p: Vector2) -> bool:
	var choice := locate(f,p)
	if choice<0: return false
	found |= 1<<choice
	flights[choice] = f.clock
	var c: Vector3 = PORTS[choice]
	ripples = Vector3(c.x,c.z,f.clock)
	f.wave_edge = f.at(f.HOME+c)
	f.wave_kind = &"paper"
	f.sound.ripple(.87+.11*choice)
	return true


func animate(t: float) -> void:
	for i in boats.size():
		var age := t-flights[i]
		var boat := boats[i]
		boat.visible = age>=0. and age<6.37
		if not boat.visible: continue
		var launch := smoothstep(.0,1.57,age)
		var land: Vector3 = PORTS[i]
		var course := Vector3(-signf(land.x)*.91,.0,-signf(land.z)*1.27)*launch
		var sail := course+X*(.53*sin(1.23*age))*launch
		var swell := .022*sin(t*5.63+i)
		boat.position = land+sail+U*(.018+swell+1.051*sin(PI*launch))
		boat.rotation = Vector3(.19*sin(3.*age),-.74*sin(2.13*age),.46*sin(2.*PI*launch))
		boat.scale = Vector3.ONE*(.01+1.47*smoothstep(.0,.31,age)*(1.-smoothstep(4.76,6.37,age)))
