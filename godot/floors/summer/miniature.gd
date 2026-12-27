extends Node3D
## Three reversible leaves of a tabletop seaside theatre.
const Craft := preload("res://world/details/quay_mesh.gd")
const Condenser := preload("res://world/details/condenser.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color("172f39")
const GREEN := Color("146363")
const MINT := Color("67b6ab")
const MILK := Color("ffefd1")
const RED := Color("cb4027")
const BRASS := Color("e1a04d")
const WOOD := Color("914727")
const BLUE := Color("206490")
const TYRE := Color("17212c")
const STEEL := Color("b0bfbd")
const CENTERS := [Vector3(-1.985,1.359,.012),Vector3(1.985,1.623,-.17),Vector3(0,1.002,.39)]
var _stage: Node
var _leaves: Array[Node3D] = []
var _sticks: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _impeller: Node3D
var _mat: Node3D
var _clock := 0.
var parts: Array[Node3D] = []
var _hits := PackedFloat32Array([-8.,-8.,-8.])


func _node(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = at
	return joint


func _finish(parent: Node3D, batch: Craft, kind := "wood", at := Vector3.ZERO) -> MeshInstance3D:
	return _stage.piece(parent,batch.bake(),at,_stage.style(kind,Color.WHITE))


func build(stage: Node) -> void:
	_stage = stage
	_frame()
	for i in 3:
		var leaf := _node(self,CENTERS[i])
		_leaves.append(leaf)
		var back := _node(leaf,Vector3.ZERO)
		back.rotation.x = PI
		var today := _node(leaf,Vector3.ZERO)
		var summer := _node(back,Vector3.ZERO)
		parts.append(today)
		parts.append(summer)
		match i:
			0:
				_stage.block(leaf,Vector3.ZERO,Vector3(1.793,1.986,.12),WOOD,"wood",.025)
				_shop(today,false)
				_shop(summer,true)
			1:
				_stage.block(leaf,Vector3.ZERO,Vector3(1.79,1.68,.104),Color("d8b989"),"plaster",.028)
				_air(today)
				_weave(summer)
			2:
				_stage.block(leaf,Vector3.ZERO,Vector3(1.914,1.102,.08),MINT,"wood",.031)
				_road(leaf,today,false)
				_road(back,summer,true)
	pose(0.,0.)


func poke(index: int) -> void:
	if index >= 0 and index < _hits.size():
		_hits[index] = _clock


func pose(t: float, years: float) -> void:
	if t < _clock:
		_hits.fill(-8.)
	_clock = t
	var street := smoothstep(.21,.49,years)
	var balcony := smoothstep(.608,.928,years)
	var ride := smoothstep(.418,.67,years)
	_leaves[0].rotation.x = -PI*street+_tap(t-_hits[0])
	_leaves[1].rotation.x = PI*balcony+_tap(t-_hits[1])
	_leaves[2].rotation.x = -PI*ride+_tap(t-_hits[2])
	var fan := clampf((t-_hits[1])/1.82,0.,1.)
	_impeller.rotation.x = -TAU*5.*(1.-pow(1.-fan,2.6))
	_mat.rotation.x = -.042-.097*pow(1.-fan,2.)*(1.-cos(fan*TAU*3.))
	var roll := clampf((t-_hits[2])/1.41,0.,1.)
	for wheel in _wheels:
		wheel.rotation.z = -TAU*2.*(1.-pow(1.-roll,2.3))
	for i in _sticks.size():
		var u := clampf((t-_hits[0]-.093*(i%3))/.86,0.,1.)
		_sticks[i].position.y = -.43+.268*sin(u*PI)
		_sticks[i].rotation.z = (1-i%3)*(.137+.237*sin(u*TAU))


func _tap(elapsed: float) -> float:
	return .082*sin(28.*elapsed)*pow(1.-clampf(elapsed/.59,0.,1.),3.)


func _frame() -> void:
	_stage.block(self,Vector3(0,.081,.217),Vector3(6.18,.162,1.908),WOOD,"wood",.046)
	_stage.block(self,Vector3(0,.2,.217),Vector3(6.06,.086,1.803),Color("ac724a"),"wood",.02)
	_stage.block(self,Vector3(0,.153,.217),Vector3(6.147,.029,1.874),BRASS,"metal",.005)
	var frame := Craft.new()
	for i in 3:
		var c: Vector3 = CENTERS[i]
		var half := 1.009 if i == 2 else .947
		var top := 1.143 if i == 2 else (2.53 if i == 0 else 2.655)
		for sign_x: float in [-1.,1.]:
			var x := c.x+sign_x*half
			_stage.block(self,Vector3(x,(top+.24)*.5,c.z),Vector3(.078,top-.24,.246),GREEN,"wood",.016)
			frame.box(Vector3(x,.3,c.z),Vector3(.113,.12,.272),INK)
			var pin := Vector3(x,c.y,c.z)
			frame.disk(pin-X*.065,X,.046,.13,BRASS,20)
			frame.disk(pin+.113*Z,Z,.036,.024,BRASS,20)
			frame.disk(pin+.136*Z,Z,.017,.011,WOOD,6)
		if i < 2:
			_stage.block(self,Vector3(c.x,top,c.z),Vector3(2.151,.103,.68),GREEN,"wood",.021)
			for j in 21:
				var a := Vector3(c.x-.996+.0996*j,top+.055,c.z+.356)
				frame.rod(a,a-Z*.712,.048,Color("287879").lerp(MINT,.07*(j%5)),12,-1,true)
				frame.disk(a,Z,.021,.009,BRASS,12)
	_coast(frame)
	_planter(frame)
	for sign_x: float in [-1.,1.]:
		for i in 5:
			frame.box(Vector3(sign_x*(1.238+.35*i),.246,.818),Vector3(.217,.009,.047),MILK)
	_finish(self,frame)


func _coast(frame: Craft) -> void:
	var beacon := Vector3(-.326,.243,-.521)
	frame.rod(beacon,beacon+Y*1.13,.159,MILK,36,.151,true)
	frame.rod(beacon+Y*1.13,beacon+Y*1.412,.151,RED,36,.146,true)
	frame.rod(beacon+Y*1.412,beacon+Y*1.824,.146,MILK,36,.137,true)
	frame.disk(beacon+Y*1.764,Y,.236,.075,INK)
	frame.disk(beacon+Y*1.84,Y,.102,.226,BRASS)
	for i in 8:
		var a := beacon+Y*1.829+.161*X.rotated(Y,i*TAU/8.)
		frame.rod(a,a+Y*.235,.016,GREEN,8)
	frame.rod(beacon+Y*2.059,beacon+Y*2.221,.22,RED,36,.027,true)
	frame.disk(beacon+Y*2.211,Y,.034,.113,BRASS,16)
	frame.disk(beacon+Y*1.56+Z*.125,Z,.067,.045,INK,24)
	frame.ring(beacon+Y*1.56+Z*.168,Z,.063,.011,BRASS,TAU,0,26)
	for i in 2:
		var p := Vector3(.22+.365*i,1.95-.099*i,-.524)
		frame.box(Vector3(p.x,(p.y+.24)*.5,p.z),Vector3(.274,p.y-.24,.303),MILK)
		var eave := X*.17
		var z := Z*.186
		var ridge := p+Y*.149
		for side: float in [-1.,1.]:
			var low := p+eave*side
			frame.panel(low-z,low+z,ridge+z,ridge-z,RED)
			frame.panel(low+z,low-z,low-z-Y*.028,low+z-Y*.028,WOOD)
			frame.rod(low+z,ridge+z,.015,RED,8)
			frame.panel(p+Z*.153,ridge+Z*.153,ridge+Z*.153,low+Z*.153,MILK)
		frame.rod(ridge-z,ridge+z,.022,RED,12,-1,true)
		frame.box(p-Y*.228+Z*.155,Vector3(.125,.173,.025),GREEN)
		frame.box(p-Y*.228+Z*.173,Vector3(.018,.175,.014),MINT)


func _planter(frame: Craft) -> void:
	var soil := Vector3(2.018,.455,.463)
	_stage.block(self,soil-Y*.118,Vector3(1.539,.19,.408),Color("af4a2d"),"ceramic",.034)
	frame.box(soil-Y*.01,Vector3(1.574,.043,.442),BRASS)
	frame.box(soil+Y*.012,Vector3(1.478,.022,.362),WOOD)
	for i in 9:
		var p := soil+Vector3((i-4)*.163,.019,.075*cos(2.58*i))
		var high := .201+.057*cos(i*3.51)
		frame.rod(p,p+Y*high,.011,GREEN,8)
		for j in 5:
			var angle := 1.61*i+TAU*j/5.
			var tint := GREEN.lerp(Color("879847"),.54+.41*sin(j*2.13+i))
			frame.leaf(p,X.rotated(Y,angle)*.139+Y*high*.654,.053,tint)
		if i%3 != 1:
			var c := p+Y*high
			for j in 6:
				var d := X.rotated(Z,TAU*j/6.+i)
				frame.disk(c+d*.034,Z,.026,.021,MILK if i%2 else RED,10)
			frame.disk(c+Z*.02,Z,.027,.017,BRASS,12)


func _shop(root: Node3D, old: bool) -> void:
	var g := Craft.new()
	var edge := WOOD if old else GREEN
	var counter := MINT if old else MILK
	g.box(Z*.07,Vector3(1.768,1.958,.044),edge)
	g.box(Z*.101,Vector3(1.61,1.51,.044),INK)
	for x: float in [-.824,.815,.22]:
		g.box(Vector3(x,-.086,.153),Vector3(.054,1.483,.122),edge)
	for row in 3:
		var y := .258-row*.298
		g.box(Vector3(-.29,y,.21),Vector3(.992,.035,.193),counter)
		for i in 7:
			var a := Vector3(-.718+i*.137,y+.019,.206)
			var color: Color = [MINT,RED,MILK,BRASS,BLUE][(i+row*3)%5]
			if old:
				g.rod(a,a+Y*.164,.046,color,10,.037,true)
				g.disk(a+Y*.039,Y,.047,.076,MILK,10)
				g.disk(a+Y*.161,Y,.019,.046,BRASS,10)
			else:
				g.box(a+Y*.093,Vector3(.117,.186,.126),color)
				g.box(a+Y*.072+Z*.064,Vector3(.073,.028,.011),MILK)
	for x: float in [.289,.735]:
		g.box(Vector3(x,-.085,.207),Vector3(.036,1.422,.058),counter)
	g.box(Vector3(.513,-.1,.138),Vector3(.41,1.352,.024),Color("295262"))
	for j in 5:
		g.box(Vector3(.513,.481-.212*j,.156),Vector3(.39,.017,.039),STEEL)
	g.rod(Vector3(.66,-.24,.256),Vector3(.66,.123,.256),.021,BRASS,10,-1,true)
	for y: float in [-.232,.113]:
		g.rod(Vector3(.66,y,.143),Vector3(.66,y,.256),.014,BRASS,10)
	g.box(Vector3(0,-.884,.195),Vector3(1.716,.164,.245),edge)
	g.box(Vector3(-.29,-.631,.294),Vector3(1.083,.476,.417),counter)
	g.box(Vector3(-.29,-.394,.483),Vector3(1.113,.059,.082),edge)
	g.box(Vector3(-.29,-.4,.174),Vector3(1.111,.067,.152),edge)
	g.box(Vector3(-.29,-.64,.507),Vector3(.874,.264,.017),BLUE if old else GREEN)
	for i in 3:
		var stick := _node(root,Vector3(-.553+.26*i,-.43,.376))
		stick.name = "Sweet"+str(i)
		_sticks.append(stick)
		var color: Color = [RED,BRASS,MINT][i]
		_stage.block(stick,Y*.226,Vector3(.171,.315,.114),color,"ceramic",.04)
		_stage.block(stick,-Y*.09,Vector3(.039,.372,.024),MILK)
		for x: float in [-.036,.036]:
			_stage.block(stick,Vector3(x,.238,.058),Vector3(.015,.181,.012),color.lightened(.28),"ceramic")
	if old:
		for i in 11:
			var a := Vector3(-.805+.161*i,.627,.526)
			var color := RED if i%2 == 0 else MILK
			g.panel(a-X*.081,a-X*.081+Y*.301-Z*.421,a+X*.081+Y*.301-Z*.421,a+X*.081,color)
			g.box(a-Y*.042,Vector3(.161,.084,.019),color)
			g.disk(a-Y*.078-Z*.009,Z,.0805,.019,color,20)
		for x: float in [-.814,.814]:
			g.rod(Vector3(x,.219,.17),Vector3(x,.644,.512),.015,WOOD,9)
		for i in 3:
			var p := Vector3(-.55+.26*i,-.662,.52)
			g.box(p-Y*.063,Vector3(.021,.088,.016),BRASS)
			g.box(p+Y*.025,Vector3(.079,.116,.021),MILK)
			g.disk(p+.081*Y-.011*Z,Z,.039,.021,MILK,14)
	else:
		g.box(Vector3(0,.745,.225),Vector3(1.747,.414,.282),MILK)
		for i in 3:
			g.box(Vector3(0,.909-i*.076,.37),Vector3(1.747,.075,.022),[GREEN,RED,BRASS][i])
		g.box(Vector3(0,.742,.397),Vector3(.759,.388,.088),GREEN)
		_digits(g,Vector3(0,.742,.45))
		for row in 2:
			for i in 24:
				var a := Vector3(-.648+.03*i,-.677+.087*row+.03*sin(i*.512),.523)
				var b := Vector3(-.618+.03*i,-.677+.087*row+.03*sin((i+1)*.512),.523)
				g.rod(a,b,.018,MILK if row else BRASS,7)
	_finish(root,g,"ceramic" if not old else "wood")


func _digits(g: Craft, p: Vector3, size := 1.) -> void:
	var bars := [Vector2(0,2),Vector2(1,1),Vector2(1,-1),Vector2(0,-2),Vector2(-1,-1),Vector2(-1,1),Vector2.ZERO]
	for i in 3:
		for j in 7:
			if [91,102,118][i] & (1<<j):
				var a: Vector2 = bars[j]
				var shift := X*((i-1)*.194+a.x*.062)+Y*a.y*.062
				var span := Y if a.x else X
				g.rod(p+(shift-span*.052)*size,p+(shift+span*.052)*size,.017*size,MILK,8,-1,true)


func _air(root: Node3D) -> void:
	var machine := _node(root,Vector3(.035,.226,.053))
	machine.rotation.y = -PI*.5
	machine.scale = Vector3.ONE*1.355
	var unit := Condenser.new()
	unit.bake(-1,Condenser.Model.RINGS)
	# The condenser's UV2 flag identifies the swept blades, including their normals.
	var shell := unit.g
	var fan := Craft.new()
	var static_indices := PackedInt32Array()
	for i in range(0,shell.indices.size(),3):
		if shell.response[shell.indices[i]].x > .5:
			var first := fan.vertices.size()
			for j in 3:
				var k := shell.indices[i+j]
				fan.vertex(shell.vertices[k]-Condenser.THROAT,shell.normals[k],MINT.lerp(STEEL,.45*float(j)))
			fan.triangle(first,first+1,first+2)
		else:
			static_indices.append(shell.indices[i])
			static_indices.append(shell.indices[i+1])
			static_indices.append(shell.indices[i+2])
	shell.indices = static_indices
	_stage.piece(machine,shell.bake(),Vector3.ZERO,_stage.style("ceramic",Color.WHITE))
	_impeller = _finish(machine,fan,"metal",Condenser.THROAT)
	_impeller.name = "Impeller"
	var g := Craft.new()
	for i in 9:
		g.box(Vector3(0,.744-.186*i,.056),Vector3(1.74,.009,.009),Color("9c7953"))
	for i in 8:
		for k in 4:
			g.box(Vector3(-.7+(i%2)*.186+k*.392,.651-.186*i,.056),Vector3(.01,.181,.009),Color("9c7953"))
	_finish(root,g)


func _weave(root: Node3D) -> void:
	var pole := Craft.new()
	var p := Vector3(0,.637,.312)
	pole.rod(p-X*.836,p+X*.836,.038,WOOD,16,-1,true)
	for s: float in [-1.,1.]:
		var end := p+X*.791*s
		pole.rod(end,end-Z*.267,.026,GREEN,14)
		pole.rod(end,end-Z*.267-Y*.219,.021,GREEN,10)
		pole.disk(end-Z*.267,Z,.057,.04,BRASS,12)
		for x: float in [.29,.575]:
			pole.ring(p+X*x*s,X,.063,.012,BRASS,TAU,0,21)
	_finish(root,pole)
	_mat = _node(root,p)
	_mat.name = "Bamboo"
	var g := Craft.new()
	for i in 44:
		var q := -Y*(.077+.0297*i)
		var shade := Color("bd7637").lerp(Color("ffdc88"),.46+.25*sin(i*21.73)+.12*cos(i*.73))
		g.rod(q-X*.656,q+X*.656,.016,shade,8,-1,true)
		for j in 13:
			var tie := q+X*((j-6)*.101)
			var high := .016 if (j+i)%2 else -.016
			var hue := GREEN if j%3 == 0 else WOOD
			g.rod(tie+Y*.015+Z*high,tie-Y*.015+Z*high,.0067,hue,5)
		if i in [2,4,39,41]:
			g.box(q+Z*.019,Vector3(1.322,.021,.009),RED)
	for s: float in [-1.,1.]:
		g.box(X*.66*s-Y*.714,Vector3(.043,1.338,.049),GREEN)
		g.box(X*.632*s-Y*.714+Z*.022,Vector3(.013,1.315,.011),RED)
	g.rod(Vector3(-.682,-1.377,0),Vector3(.682,-1.377,0),.034,GREEN,16,-1,true)
	_finish(_mat,g)


func _road(frame: Node3D, root: Node3D, bike: bool) -> void:
	var g := Craft.new()
	g.box(Vector3(0,-.494,.259),Vector3(1.891,.104,.481),INK)
	for i in 4:
		g.box(Vector3(0,-.546,.093+.111*i),Vector3(1.857,.01,.025),BRASS if i==1 else GREEN)
	g.box(Vector3(0,-.453,.263),Vector3(1.872,.02,.466),Color("8d8f87"))
	for i in 5:
		g.box(Vector3(-.755+.377*i,-.486,.502),Vector3(.204,.026,.012),MILK)
	for i in 10:
		g.box(Vector3(-.862+.192*i,-.32,.044),Vector3(.047,.213,.031),MILK)
	g.box(Vector3(0,-.237,.047),Vector3(1.912,.037,.033),MILK)
	_finish(frame,g)
	root.position = Vector3(0,-.443,.274)
	var center := Vector3.ZERO
	var r := .301 if bike else .178
	var half := .48 if bike else .555
	for sign_x: float in [-1.,1.]:
		var w := Craft.new()
		var at := center+X*half*sign_x+Y*r
		var wide := .022 if bike else .045
		w.ring(Vector3.ZERO,Z,r-wide,wide,TYRE,TAU,0,46)
		w.ring(Vector3.ZERO,Z,r-2.*wide,.011,STEEL,TAU,0,44)
		if not bike:
			w.disk(-Z*.019,Z,.092,.032,INK,24)
			w.disk(-Z*.33,Z,r,.076,TYRE,32)
			w.rod(-Z*.312,Vector3.ZERO,.038,INK,10)
			at.z += .148
		var spokes := 20 if bike else 6
		for j in spokes:
			var direction := X.rotated(Z,TAU*j/spokes)
			w.rod(Z*.021,direction*(r-2.*wide)+Z*.014,.004 if bike else .017,STEEL,6)
		w.disk(-Z*.031,Z,.024,.077,BRASS,14)
		w.rod(X*(r*.47)+Z*.019,X*(r*.776)+Z*.019,.012,RED,8,-1,true)
		_wheels.append(_finish(root,w,"metal",at))
		_wheels[-1].name = "WheelL" if sign_x<0. else "WheelR"
	if bike:
		_bicycle(root,center)
	else:
		_car(root,center)


func _bicycle(root: Node3D, foot: Vector3) -> void:
	var g := Craft.new()
	var a := Vector3(-.48,.301,0)
	var b := Vector3(.48,.301,0)
	var seat := Vector3(-.233,.683,0)
	var fork := Vector3(.354,.721,0)
	var axle := Vector3(-.095,.208,0)
	for s: float in [-1.,1.]:
		var gap := Z*.045*s
		g.rod(a+gap,seat,.016,GREEN,10)
		g.rod(a+gap,axle,.014,GREEN,10)
		g.rod(b+gap,fork,.019,GREEN,10)
		g.rod(a+gap,Vector3(-.55,.651,.07*s),.011,STEEL,8)
		g.rod(Vector3(-.697,.651,.07*s),Vector3(-.279,.651,.07*s),.013,WOOD,8)
		g.rod(Vector3(-.279,.651,.07*s),seat,.013,STEEL,8)
		var grip := fork+Y*.132+Z*.166*s
		g.rod(fork+Y*.132,grip,.017,STEEL,10)
		g.rod(grip,grip-X*.119,.024,WOOD,10,-1,true)
		g.rod(a+Z*.053+Y*.036*s,axle+Z*.054+Y*.069*s,.008,INK)
	for i in 5:
		var rail := Vector3(-.665+.085*i,.651,0)
		g.rod(rail-Z*.071,rail+Z*.071,.01,WOOD,8)
	for hub: Vector3 in [a,b]:
		g.ring(hub,Z,.32,.012,GREEN,2.52,-1.26,36)
		for angle: float in [-1.12,1.12]:
			g.rod(hub+Z*.04,hub+Y.rotated(Z,angle)*.32,.007,STEEL,7)
	g.rod(seat,axle,.022,GREEN,12)
	g.rod(axle,fork,.021,GREEN,12)
	g.rod(seat,fork-Y*.071,.019,GREEN,12)
	g.rod(seat,seat+Y*.102,.018,STEEL,10)
	g.rod(fork,fork+Y*.132,.02,STEEL,10)
	g.disk(fork+Y*.14+Z*.069,Y,.039,.043,BRASS,16)
	g.disk(axle,Z,.073,.062,GREEN,22)
	g.disk(axle+Z*.061,Z,.046,.013,BRASS,20)
	g.rod(axle+Z*.08,axle+Vector3(.024,-.111,.08),.013,STEEL,8)
	g.rod(axle+Vector3(.024,-.111,.08),axle+Vector3(.024,-.111,.172),.023,INK,8,-1,true)
	g.rod(axle,Vector3(-.172,0,.138),.013,INK,10)
	_finish(root,g,"metal",foot)
	_stage.oval(root,foot+seat+Y*.11,Vector3(.129,.041,.082),_stage.style("wood",WOOD))


func _car(root: Node3D, foot: Vector3) -> void:
	var at := foot+Y*.334
	_stage.block(root,at,Vector3(1.681,.352,.312),RED,"ceramic",.086)
	_stage.block(root,at-Y*.145,Vector3(1.712,.088,.307),INK,"metal",.021)
	var g := Craft.new()
	var roof := PackedVector3Array([Vector3(-.706,.163,0),Vector3(-.472,.421,0),
			Vector3(-.393,.448,0),Vector3(.174,.448,0),Vector3(.259,.427,0),Vector3(.591,.163,0)])
	for i in range(1,roof.size()):
		var a := roof[i-1]
		var b := roof[i]
		g.panel(a-Z*.142,b-Z*.142,b+Z*.142,a+Z*.142,BLUE if i in [1,5] else RED)
		for s: float in [-1.,1.]:
			g.rod(a+Z*.145*s,b+Z*.145*s,.022,RED,12,-1,true)
			g.panel(Vector3(a.x,.151,.143*s),a+Z*.143*s,b+Z*.143*s,Vector3(b.x,.151,.143*s),INK)
	g.box(Vector3(-.151,.304,.147),Vector3(.056,.28,.027),RED)
	g.box(Vector3(-.151,.023,.159),Vector3(.011,.234,.012),WOOD)
	for j in 2:
		g.box(Vector3(-.508+j*.463,.103,.167),Vector3(.126,.026,.023),MILK)
	for s: float in [-1.,1.]:
		g.box(Vector3(.785*s,.074,.146),Vector3(.126,.088,.031),MILK if s>0 else BRASS)
		g.box(Vector3(.412,.193,.155*s),Vector3(.121,.046,.115),RED)
	_finish(root,g,"ceramic",at)
