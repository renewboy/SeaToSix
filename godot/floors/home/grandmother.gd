extends Node3D
## Portrait in local metres. All features follow the same tilted head frame.
const Craft := preload("res://world/details/quay_mesh.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const SKIN := Color("d59471")
const CURL := Color("726967")
const SILVER := Color("c3bdb1")
const MOUTH := Color("9a4935")
const BRONZE := Color("795339")
var setpiece
var head := Node3D.new()
var blouse := ShaderMaterial.new()
var skin: ShaderMaterial
var eyes: Array[Node3D] = []
var hands: Array[Node3D] = []
var forearms: Array[Node3D] = []
var sleeves: Array[Node3D] = []
var knobs: Array[Node3D] = []
var tresses: Array[MeshInstance3D] = []
var shades: Array[Color] = []
var iris: Array[Node3D] = []


func spot(part: Node3D, p: Vector3, size: Vector3, tint: Color, kind := "rubber") -> MeshInstance3D:
	return setpiece.oval(part,p,size,setpiece.style(kind,tint))


func build(room) -> void:
	setpiece = room
	blouse.shader = preload("res://floors/home/blouse.gdshader")
	blouse.set_shader_parameter("thread",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	skin = room.style("rubber",SKIN)
	var gown := Craft.new()
	gown.turn(Vector3.ZERO,U,PackedVector2Array([
		Vector2(.21,.58),Vector2(.26,.62),Vector2(.223,.77),Vector2(.204,.91),
		Vector2(.219,1.05),Vector2(.238,1.16),Vector2(.247,1.22),Vector2(.234,1.263),
		Vector2(.198,1.295),Vector2(.104,1.325),Vector2(.05,1.324)]),Color.WHITE,64)
	room.piece(self,gown.bake(),Vector3.ZERO,blouse).scale.z=.69
	spot(self,U*1.358,Vector3(.078,.112,.082),SKIN)
	for i in 5:
		spot(self,Vector3(0,1.24-i*.077,[.169,.167,.156,.152,.146][i]),Vector3(.009,.009,.005),Color("f4cd92"),"ceramic")
	add_child(head)
	head.position = Vector3(0,1.534,.04)
	_sculpt()
	_hair()
	for tress in tresses:
		tress.material_override = tress.material_override.duplicate()
		shades.append(tress.material_override.get_shader_parameter("tint"))
	_expression()
	for s in [-1.,1.]:
		var collar: MeshInstance3D = room.oval(self,Vector3(.063*s,1.299,.085),Vector3(.091,.019,.078),room.style("cloth",Color("759497")))
		collar.rotation.z = s*.35
		collar.rotation.x = .43
		var sleeve: MeshInstance3D = room.oval(self,Vector3.ZERO,Vector3.ONE,blouse)
		sleeves.append(sleeve)
		forearms.append(spot(self,Vector3.ZERO,Vector3.ONE,SKIN))
		knobs.append(spot(self,Vector3.ZERO,Vector3(.058,.055,.056),SKIN))
		var palm := hand(s)
		add_child(palm)
		hands.append(palm)


func hand(s: float) -> Node3D:
	var node := Node3D.new()
	spot(node,Vector3(0,.005,-.011),Vector3(.067,.046,.068),SKIN)
	for i in 4:
		var x := (i-1.5)*.027*s
		var d := [.012,0.,.009,.023][i] as float
		spot(node,Vector3(x,.007,.042-d*.6),Vector3(.016,.029,.038),SKIN).rotation.x=.35
		spot(node,Vector3(x,-.022,.065-d),Vector3(.014,.038-.42*d,.016),SKIN).rotation.x=.185
		spot(node,Vector3(x,-.039,.076-d),Vector3(.009,.012,.004),Color("f5c1a2"))
	spot(node,Vector3(-s*.052,-.019,.011),Vector3(.024,.025,.055),SKIN).rotation.y=s*.31
	return node


func _z(x: float,y: float) -> float:
	var w := .157*(1.-.13*smoothstep(.043,.164,-y))
	var shell := .151*sqrt(maxf(0.,1.-x*x/(w*w)-y*y/.03349))
	var cheek := exp(-pow((absf(x)-.075)/.047,2)-pow((y+.042)/.038,2))
	var bridge := exp(-pow(x/.02,2)-pow((y+.018)/.056,2))
	var tip := exp(-pow(x/.027,2)-pow((y+.038)/.021,2))
	return shell + .017*cheek+.018*bridge+.023*tip+.009*exp(-pow(x/.061,2)-pow((y+.084)/.029,2))


func _sculpt() -> void:
	var face := Craft.new()
	for j in 87:
		var y := .183*sin(PI*(j/86.-.5))
		var w := .157*(1.-.13*smoothstep(.043,.164,-y))
		for i in 120:
			var a := TAU*i/120.
			var x := w*sin(a)*cos(PI*(j/86.-.5))
			var z := _z(x,y)
			var n := Vector3(_z(x-.00015,y)-_z(x+.00015,y),_z(x,y-.00015)-_z(x,y+.00015),.0003).normalized()
			if cos(a)<0.:
				z = .15*cos(a)*cos(PI*(j/86.-.5))
				n = Vector3(x,y,z).normalized()
			var blush := .73*exp(-pow((absf(x)-.086)/.043,2)-pow((y+.044)/.029,2))
			var dye := SKIN.lerp(Color("de6d5f"),blush)
			dye = dye.lerp(Color("bd6240"),.4*smoothstep(.17,.194,z))
			face.vertex(Vector3(x,y,z),n,dye)
			if j:
				var k := j*120+i
				var b := j*120+(i+1)%120
				face.quad(k-120,k,b,b-120)
	setpiece.piece(head,face.bake(),Vector3.ZERO,setpiece.style("rubber",Color.WHITE))


func _expression() -> void:
	var detail := Craft.new()
	for s: float in [-1.,1.]:
		spot(head,Vector3(s*.151,-.029,-.009),Vector3(.024,.039,.024),SKIN)
		spot(head,Vector3(s*.157,-.058,.011),Vector3(.008,.009,.008),Color("e3e5c4"),"ceramic")
		var eye := Node3D.new()
		head.add_child(eye)
		eye.position = Vector3(s*.059,.004,_z(.059,.004)+.003)
		eye.rotation.y = .38*s
		eyes.append(eye)
		spot(eye,Vector3.ZERO,Vector3(.021,.011,.009),Color("fff1d6"))
		var pupil := spot(eye,Vector3(-s*.003,0,.007),Vector3(.0096,.011,.006),Color("39251e"))
		iris.append(pupil)
		spot(eye,Vector3(-.005,.004,.013),Vector3.ONE*.0029,Color("fffde1"))
		for brow in 3:
			var last := Vector3.ZERO
			for j in 19:
				var t := j/18.
				var x := s*(.031+t*.061)
				var y: float = [.032+.009*sin(t*PI)-t*.012,.005+.004*sin(t*PI)-.004*t,-.017-.003*sin(t*PI)+t*.004][brow]
				var pt := Vector3(x,y,_z(x,y)+(.005 if brow==1 else .001))
				var thick: float = [.0046,.0024,.0012][brow]
				if j:
					detail.rod(last,pt,thick*(1.-.61*t),[CURL,Color("543527"),Color("b1654a")][brow],9)
				last = pt
		var facing := (Z+X*.29*s).normalized()
		var frame := Vector3(.059*s,-.008,.165)
		detail.ring(frame,facing,.047,.0023,BRONZE,TAU,0,62)
		detail.rod(frame+Vector3(.044*s,0,-.014),Vector3(.157*s,.006,-.024),.0027,BRONZE,12)
		spot(head,Vector3(.011*s,-.048,_z(.011,-.048)),Vector3(.0043,.002,.003),Color("98523d"))
	detail.rod(Vector3(-.016,-.001,.179),Vector3(.016,-.001,.179),.0024,BRONZE,10)
	for row in 2:
		var prev := Vector3.ZERO
		for i in 35:
			var t := i/17.-1.
			var y := -.084+.018*t*t-.007*row*(1.-t*t)
			var x := t*.049
			var point := Vector3(x,y,_z(x,y)+.002)
			if i:
				detail.rod(prev,point,.0038*(1.-.6*abs(t)),MOUTH if row==0 else Color("ce735d"),12)
			prev = point
	setpiece.piece(head,detail.bake(),Vector3.ZERO,setpiece.style("rubber",Color.WHITE))


func _hair() -> void:
	tresses.append(spot(head,Vector3(0,.043,-.061),Vector3(.176,.173,.155),CURL))
	tresses.append(spot(head,Vector3(.026,.099,-.185),Vector3(.098,.09,.098),SILVER))
	var lines := Craft.new()
	for i in 15:
		var t := i/14.
		var phi := lerpf(-1.94,1.89,t) + .044*sin(6.23*i)
		var at := Vector3(.142*sin(phi),.146*cos(phi)+.016+.009*sin(3.89*i),.026+.039*cos(phi)+.013*sin(i*4.1))
		var tone := CURL.lerp(SILVER,.33+.55*pow(sin(13.*phi),2.))
		var curl := spot(head,at,Vector3(.047+.014*cos(i),.055+.012*sin(i*1.3),.079),tone,"cloth")
		curl.rotation.z = -.8*phi-.83+.26*sin(i*3.25)
		tresses.append(curl)
		for j in 6:
			var prev := Vector3.ZERO
			for k in 17:
				var a := k*PI/16.
				var b := (j-2.5)*.247
				var p := at+curl.basis*Vector3(1.01*sin(b),1.01*cos(b)*cos(a),1.01*cos(b)*sin(a))
				if k:
					lines.rod(prev,p,.00071,tone.lightened(.23),7)
				prev = p
	tresses.append(setpiece.piece(head,lines.bake(),Vector3.ZERO,setpiece.style("cloth",Color.WHITE)))


func _link(m: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	m.position = (a+b)*.5
	m.quaternion = Quaternion(U,(b-a).normalized())
	m.scale = Vector3(r,a.distance_to(b)*.5+r*.57,r)


func pose(t: float, left: Vector3, right: Vector3, nod: float, young: float) -> void:
	head.rotation = Vector3(.145+nod*.164+.023*sin(t*1.8),-.206+.054*sin(t*.71),.101+.031*cos(t*1.48))
	var blink := .68-.65*pow(maxf(0.,cos(t*1.93)),164.)
	for eye in eyes:
		eye.scale.y = blink
	for j in tresses.size():
		tresses[j].material_override.set_shader_parameter("tint",shades[j].lerp(Color("47322a"),young))
	for i in 2:
		var sign_x := i*2.-1.
		var p := left if i==0 else right
		var shoulder := Vector3(sign_x*.191,1.235,0)
		var wrist := p-Vector3(.0,0,.045)
		var elbow := shoulder.lerp(wrist,.535)+Vector3(sign_x*.055,-.143+young*.093,.008)
		_link(sleeves[i],shoulder,elbow,.099)
		knobs[i].position = elbow
		_link(forearms[i],elbow,wrist,.058)
		hands[i].position = p
