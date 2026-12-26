extends RefCounted
## A terrazzo landing at the foot of the well. All measurements are metres.

const Batch := preload("res://world/details/quay_mesh.gd")
const IVORY := Color("eee6cd")
const IRON := Color("426871")
const TEAL := Color("287064")
const OAK := Color("86563a")
const BLACK := Color("142934")
const RUST := Color("c15540")
const SCUFF := Color("b8c2b3")
var plaster := Batch.new()
var wood := Batch.new()
var metal := Batch.new()
var rubber := Batch.new()
var stone := Batch.new()
var enamel := Batch.new()
var leaves := Batch.new()


func build(parent: Node3D, floor_node: Node) -> void:
	_stairs(parent)
	_entry()
	_pipe()
	_letterboxes()
	_planter(Vector3(-1.66,.778,-3.11),.229)
	_sandal(Vector3(-1.40,.778,-2.82),-.43)
	_sandal(Vector3(-1.17,.778,-2.85),-.11)
	var containers := [plaster,wood,metal,rubber,stone,enamel,leaves]
	var materials := ["plaster","wood","metal","rubber","stone","ceramic","cloth"]
	for i in containers.size():
		var part := MeshInstance3D.new()
		part.name = "Stairwell_"+materials[i]
		part.mesh = containers[i].bake()
		part.material_override = floor_node.style(materials[i],Color.WHITE,i/7.)
		parent.add_child(part)


func _stairs(host: Node3D) -> void:
	for i in range(9):
		var z := -.51-.247*i
		var top := -.485+.14*i
		stone.box(Vector3(-1.41,top-.105,z),Vector3(2.18,.21,.251),Color("9bacae"))
		stone.box(Vector3(-1.41,top-.024,z+.126),Vector3(2.18,.048,.031),Color("d2d4cb"))
		stone.rod(Vector3(-2.49,top-.044,z+.148),Vector3(-.325,top-.044,z+.148),.008,IRON,12)
	stone.box(Vector3(-1.399,.675,-3.302),Vector3(2.188,.205,1.396),Color("9aa4a3"))
	stone.box(Vector3(-1.399,.759,-2.602),Vector3(2.188,.04,.018),Color("c1c9c6"))
	for i in 11:
		var u := i/10.
		var p: Vector3 = host.path(0,u)
		var step_height := -.485+.14*clampf(round((-p.z-.51)/.247),0.,9.)
		var foot := Vector3(p.x,step_height-.037,p.z)
		metal.rod(foot,p,.019 if i not in [0,10] else .028,BLACK,20,-1.,true)
		metal.disk(foot,Vector3.UP,.046,.064,IRON,24)
		metal.ring(p-Vector3.UP*.075,Vector3.UP,.027,.0061,SCUFF,TAU,0.,24)
	# Each branch has its own rising flight and uprights, ending in the same newel.
	for branch in [1,2]:
		var last := Vector3.ZERO
		for i in range(12):
			var u := i/11.
			var top: Vector3 = host.path(branch,u)
			var foot := top-Vector3.UP*.886
			stone.box(foot+Vector3(0,-.083,-.512),Vector3(.193,.169,1.141),Color("617b86"))
			if i>0:
				var underside := Vector3.UP*.35
				var behind := Vector3.FORWARD*.98
				stone.panel(last-Vector3.UP*.13,foot-Vector3.UP*.13,foot-underside,last-underside,Color("39617a"))
				stone.panel(last-underside,foot-underside,foot-underside+behind,last-underside+behind,Color("233f59"))
				stone.rod(last-underside,foot-underside,.016,SCUFF,14)
			if i%2==0 or i==11:
				metal.rod(foot-Vector3.UP*.023,top,.016,IRON,16,-1.,true)
				metal.disk(foot,Vector3.UP,.038,.047,SCUFF,20)
			if i>0:
				metal.rod(last+Vector3.UP*.315,foot+Vector3.UP*.315,.016,IRON,12)
			last = foot
	var hub: Vector3 = host.path(0,1.)
	metal.turn(hub,Vector3.UP,PackedVector2Array([
		Vector2(.0,-.131),Vector2(.049,-.131),Vector2(.049,-.066),
		Vector2(.071,-.049),Vector2(.071,.032),Vector2(.061,.055),Vector2(.0,.061)]),IRON,44)
	metal.ring(hub+Vector3.UP*.041,Vector3.UP,.062,.008,Color("bf9b64"),TAU,0.,48)
	# A narrow service doorway shares the upper landing.
	stone.box(Vector3(1.68,1.212,-4.78),Vector3(.68,.174,1.29),Color("617b85"))
	metal.rod(Vector3(1.46,1.25,-4.25),Vector3(1.46,2.186,-4.25),.032,IRON,20)
	metal.rod(Vector3(1.46,2.186,-4.25),Vector3(2.175,2.186,-4.25),.038,IRON,20)


func _entry() -> void:
	for side in [-1.,1.]:
		var x := -2.36 if side < 0 else 2.013
		plaster.box(Vector3(x,2.9,-1.92),Vector3(.162,8.4,3.74),Color("818e97"))
		plaster.box(Vector3(x-.09*side,.26,-1.92),Vector3(.033,3.07,3.75),TEAL)
		plaster.box(Vector3(x-.115*side,1.809,-1.92),Vector3(.058,.045,3.746),SCUFF)
		stone.box(Vector3(x-.12*side,.686,-2.96),Vector3(.08,.296,1.67),Color("748a8a"))
	# Return wall and iron mounting foot at the landing above.
	plaster.box(Vector3(2.012,1.812,-4.19),Vector3(.187,2.83,.926),Color("38625f"))
	metal.disk(Vector3(1.896,2.186,-4.25),Vector3.RIGHT,.106,.041,SCUFF)
	metal.ring(Vector3(1.888,2.186,-4.25),Vector3.RIGHT,.068,.012,IRON)
	# A solid wood door, recessed panels, lintel, bronze escutcheon and faded red paper.
	var center := Vector3(1.864,1.813,-2.56)
	wood.box(center,Vector3(.103,2.343,1.334),Color("5c4332"))
	for j in [-1.,1.]:
		wood.box(center+Vector3(-.061,0,j*.644),Vector3(.15,2.484,.147),Color("714933"))
		wood.box(center+Vector3(-.142,0,j*.627),Vector3(.026,2.448,.029),Color("a16b45"))
	wood.box(center+Vector3(-.06,1.172,0),Vector3(.15,.15,1.444),Color("82533a"))
	for y in [-.593,.494]:
		var span := .427 if y<0 else .535
		for z in [-.477,.477]:
			wood.box(center+Vector3(-.061,y,z),Vector3(.041,span*2,.039),Color("906144"))
		for edge in [-1.,1.]:
			wood.box(center+Vector3(-.061,y+span*edge,0),Vector3(.041,.039,.98),Color("996342"))
	var lock := center+Vector3(-.124,-.105,-.48)
	metal.box(lock,Vector3(.039,.266,.094),Color("ad7746"))
	metal.disk(lock,Vector3.LEFT,.057,.082,Color("e2bd87"))
	metal.ring(lock+Vector3.LEFT*.084,Vector3.LEFT,.046,.009,Color("c89958"))
	metal.disk(lock-Vector3.UP*.084,Vector3.LEFT,.018,.022,BLACK)
	var p := center + Vector3(-.085,.494,0)
	wood.panel(p+Vector3.UP*.368,p+Vector3.BACK*.355,p-Vector3.UP*.368,p-Vector3.BACK*.355,Color("bb3523"))
	for k in 4:
		var v := Vector3.UP.rotated(Vector3.LEFT,PI*.5*k)
		var w := v.rotated(Vector3.LEFT,PI*.5)
		wood.rod(p+v*.306-Vector3.RIGHT*.008,p+w*.306-Vector3.RIGHT*.008,.005,Color("dda356"),9)
		for notch in range(8):
			var va := v.rotated(Vector3.LEFT,notch*PI/16.)
			var vb := v.rotated(Vector3.LEFT,(notch+1)*PI/16.)
			var anchor := p - Vector3.RIGHT*.007
			wood.rod(anchor+va*.175,anchor+vb*.175,.006,Color("cc954c"),10)
		wood.rod(p+v*.065-Vector3.RIGHT*.009,p+v*.132-Vector3.RIGHT*.009,.008,Color("d49849"),9)
	stone.box(Vector3(1.62,.561,-2.7),Vector3(.86,.212,2.26),Color("667687"))
	stone.box(Vector3(1.61,.69,-2.52),Vector3(.64,.072,1.43),Color("899b9e"))


func _pipe() -> void:
	var corners := [Vector3(-2.198,5.2,-2.853),Vector3(-2.198,3.184,-2.853),
		Vector3(-2.198,3.184,-3.769),Vector3(-2.198,.772,-3.769)]
	for k in 3:
		var a: Vector3 = corners[k]
		var b: Vector3 = corners[k+1]
		var dir := a.direction_to(b)
		metal.rod(a-dir*.025,b+dir*.025,.058,IRON,32,-1.,true)
		for d in [.114,a.distance_to(b)-.114]:
			metal.disk(a+dir*d,dir,.074,.066,SCUFF)
			metal.ring(a+dir*(d+.065),dir,.071,.009,Color("859ba7"))
	var junction := Vector3(-2.198,2.34,-3.769)
	metal.rod(junction,Vector3(-2.04,2.34,-3.77),.063,IRON,32,-1.,true)
	metal.disk(junction+Vector3.RIGHT*.11,Vector3.RIGHT,.077,.043,SCUFF)
	for k in [1,2]:
		metal.disk(corners[k]-Vector3.RIGHT*.074,Vector3.RIGHT,.104,.026,IRON)
		metal.disk(corners[k]-Vector3.RIGHT*.081,Vector3.RIGHT,.049,.107,IRON)


func _letterboxes() -> void:
	for i in 3:
		var frame := Vector3(-2.157,2.267,-2.706-.321*i)
		metal.box(frame,Vector3(.23,.4,.302),Color("294553"))
		metal.box(frame+Vector3(.127,.016,0),Vector3(.032,.35,.278),Color("53716c").darkened(i*.087))
		metal.box(frame+Vector3(.025,.214,0),Vector3(.281,.037,.327),SCUFF)
		metal.box(frame+Vector3(.146,.105,0),Vector3(.012,.036,.191),BLACK)
		metal.box(frame+Vector3(.157,.128,0),Vector3(.037,.016,.233),SCUFF)
		metal.disk(frame+Vector3(.143,0.,-.082),Vector3.RIGHT,.019,.013,Color("ebc695"))
		for j in 7:
			var angle := j*TAU/7.
			var q := frame+Vector3(.146,-.076+.039*cos(angle),.039*sin(angle))
			metal.disk(q,Vector3.RIGHT,.013,.006,BLACK,16)


func _planter(p: Vector3, r: float) -> void:
	enamel.turn(p,Vector3.UP,PackedVector2Array([
		Vector2(0,0),Vector2(r*.69,0),Vector2(r*.73,.02),Vector2(r*.99,.35),
		Vector2(r*1.043,.358),Vector2(r*1.061,.385),Vector2(r*1.023,.398),
		Vector2(r*.921,.398),Vector2(r*.89,.373),Vector2(r*.733,.054),Vector2(.0,.05)]),IVORY,56)
	enamel.ring(p+Vector3.UP*.385,Vector3.UP,r*1.04,.012,IRON)
	stone.disk(p+Vector3.UP*.307,Vector3.UP,r*.874,.034,Color("392819"))
	for i in 13:
		var dx := r*.13*i/13.
		var v := Vector3(cos(i*2.39),0,sin(i*2.39))
		var base := p+Vector3.UP*.332+v*dx
		var reach := v*(.217+.094*sin(i*6.7))+Vector3.UP*(.26+.218*sin(i*.88))
		var top := base+reach*.72
		leaves.rod(base,top,.006,Color("679349"),8)
		var vec := Vector3(0,.153,0)+v*.191
		leaves.leaf(top,vec,.058,Color("478a56").lightened(.14*sin(i*.61)))
		leaves.leaf(top,vec*.92+v.cross(Vector3.UP)*.172,.051,Color("78a345"))
	for i in 5:
		var q := p+Vector3(.119,.225,.181)
		var v := Vector3(.866*cos(i*TAU/5.),sin(i*TAU/5.),-.5*cos(i*TAU/5.))
		enamel.disk(q+v*.043,Vector3(.5,0,.866),.026,.009,RUST,22)
	enamel.disk(p+Vector3(.12,.226,.184),Vector3(.5,0,.866),.019,.017,Color("d19656"),20)


func _sandal(p: Vector3, yaw: float) -> void:
	var axis := Basis(Vector3.UP,yaw)
	var a := axis.x
	var b := axis.z
	var col := Color("4e96ce")
	var last_left := Vector3.ZERO
	var last_right := Vector3.ZERO
	var h := Vector3.UP*.023
	for i in 33:
		var u := i/32.
		var width := (.092-.021*cos(4.5*u))*sqrt(maxf(.0,sin(PI*u)))+.001
		var pos := p + b*(u-.5)*.336
		var left := pos-a*width
		var right := pos+a*width
		if i>0:
			rubber.panel(last_left+h,left+h,right+h,last_right+h,col)
			rubber.panel(last_left,left,left+h,last_left+h,col.darkened(.18))
			rubber.panel(right,last_right,last_right+h,right+h,col.darkened(.18))
		last_left = left
		last_right = right
	var strap := p-b*.083+Vector3.UP*.067
	for j in [-1.,1.]:
		rubber.rod(strap,p+a*j*.077+b*.043+Vector3.UP*.023,.012,Color("9fd4e2"),12)
	rubber.rod(strap,strap-Vector3.UP*.046,.009,col,12)
