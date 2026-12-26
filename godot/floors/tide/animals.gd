extends Node3D
const Batch := preload("res://world/details/surface.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const MARMALADE := Color("f39139")
const WHITE := Color("ffe8c0")
const CREAM := Color("f7bb79")
const RUST := Color("b9531a")
const PINK := Color("dd8171")
const EYE := Color("2e2927")

var head := Node3D.new()
var arm := Node3D.new()
var tail := Node3D.new()
var pupils: Array[Node3D]=[]
var swimmers: Array[MeshInstance3D]=[]
var fabric: Array[ShaderMaterial]=[]
var fur := ShaderMaterial.new()
var stage: Node3D


func _attach(parent: Node3D, batch: Batch, skin: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh=batch.bake()
	model.material_override=skin
	parent.add_child(model)
	return model


func _oval(b: Batch, center: Vector3, extent: Vector3, dye: Color, slant := 0.0) -> void:
	var first := b.vertices.size()
	for i in 21:
		var q := PI*(i/20.0-0.5)
		for j in 36:
			var phase := TAU*j/36.
			var n := Vector3(cos(q)*sin(phase),sin(q),cos(q)*cos(phase))
			var pos := center+(n*extent).rotated(Z,slant)
			var normal := (n/extent).normalized().rotated(Z,slant)
			b.vertex(pos,normal,dye,Vector2(j/36.,i/20.))
			if i:
				var k := first+i*36+j
				var h := first+i*36+(j+1)%36
				b.quad(k-36,k,h,h-36)


func _ear(b: Batch, s: float) -> void:
	var first := b.vertices.size()
	for i in 13:
		var t := i/12.0
		var h := Vector3(s*(.121+.055*t),.091+.189*t,-.015-.024*t)
		var radius := .106*pow(1.-t,.76)+.004
		for j in 22:
			var a := TAU*j/22.
			var n := Vector3(cos(a),.31,sin(a))
			var p := h+n*radius*Vector3(1,.0,.63)
			var color := MARMALADE.lerp(RUST,t*.45)
			if sin(a)>.39 and t<.86 and t>.14:
				color=PINK.lerp(CREAM,absf(cos(a))*.54)
				p.z-=.014*sin(a)
			b.vertex(p,n.normalized(),color)
			if i:
				var k := first+i*22+j
				var nxt := first+i*22+(j+1)%22
				b.quad(k-22,nxt-22,nxt,k)


func _kitten() -> void:
	var cat := Node3D.new()
	cat.position=Vector3(-1.967,.469,.868)
	cat.scale=Vector3.ONE*1.10
	add_child(cat)
	fur.shader=preload("res://floors/tide/fur.gdshader")
	var coat := Batch.new()
	_oval(coat,Vector3(-.098,.169,-.011),Vector3(.348,.196,.204),MARMALADE)
	_oval(coat,Vector3(.157,.157,.002),Vector3(.179,.153,.151),WHITE)
	_oval(coat,Vector3(-.231,.133,.079),Vector3(.185,.133,.128),MARMALADE)
	_oval(coat,Vector3(-.107,.048,.151),Vector3(.15,.048,.065),CREAM)
	_oval(coat,Vector3(.188,.068,.085),Vector3(.147,.068,.071),MARMALADE)
	_oval(coat,Vector3(.287,.048,.139),Vector3(.081,.05,.064),WHITE)
	_attach(cat,coat,fur)
	cat.add_child(arm)
	arm.position=Vector3(.175,.179,-.03)
	var paw := Batch.new()
	_oval(paw,Vector3(.122,.012,.019),Vector3(.164,.073,.075),MARMALADE)
	_oval(paw,Vector3(.261,.016,.029),Vector3(.114,.063,.071),CREAM)
	_oval(paw,Vector3(.348,.013,.045),Vector3(.076,.068,.082),WHITE)
	for j in 3:
		_oval(paw,Vector3(.389,.04-j*.029,.066),Vector3(.034,.025,.042),WHITE)
	_attach(arm,paw,fur)
	cat.add_child(tail)
	tail.position=Vector3(-.36,.111,.05)
	var bush := Batch.new()
	var last := Vector3.ZERO
	for j in 17:
		var k := (j+1)/17.
		var p := Vector3(-.213*sin(PI*k),.236*k*k+.041*sin(PI*k),.145*k)
		bush.rod(last,p,.052-.014*k,RUST if j%6<2 else MARMALADE,12)
		last=p
	_oval(bush,last,Vector3(.04,.041,.041),WHITE)
	_attach(tail,bush,fur)
	cat.add_child(head)
	head.position=Vector3(.188,.315,.064)
	var face := Batch.new()
	_oval(face,Vector3.ZERO,Vector3(.214,.188,.174),MARMALADE)
	_oval(face,Vector3(0,-.098,.081),Vector3(.139,.084,.102),WHITE)
	for s: float in [-1.,1.]:
		_ear(face,s)
		_oval(face,Vector3(.059*s,-.063,.153),Vector3(.075,.056,.039),WHITE)
		_oval(face,Vector3(.094*s,.077,.138),Vector3(.043,.013,.012),RUST,-.25*s)
		var eye := Node3D.new()
		head.add_child(eye)
		eye.position=Vector3(s*.087,.012,.163)
		eye.rotation.y=.39*s
		pupils.append(eye)
		var iris := Batch.new()
		_oval(iris,Vector3.ZERO,Vector3(.038,.04,.015),EYE)
		_oval(iris,Z*.007-U*.002,Vector3(.033,.034,.015),Color("92a858"))
		_oval(iris,Z*.017+X*.006,Vector3(.021,.032,.011),Color("221411"))
		_oval(iris,Z*.028+X*.014+U*.013,Vector3.ONE*.0076,Color.WHITE)
		_attach(eye,iris,stage.style("ceramic",Color.WHITE))
		for j in 3:
			var start := Vector3(.086*s,-.065-.017*j,.176)
			var end := start+Vector3(.163*s,.018-.031*j,.024)
			face.rod(start,end,.0024,WHITE,5,.001)
	_oval(face,Vector3(0,-.042,.195),Vector3(.024,.015,.012),Color("844235"))
	face.rod(Vector3(0,-.048,.187),Vector3(0,-.09,.187),.003,EYE)
	_attach(head,face,fur)


func _jelly() -> Batch:
	var bell := Batch.new()
	for j in 21:
		var v := j/20.
		var a := 1.77*(1.-v)
		for i in 56:
			var u := TAU*i/56.
			var d := Vector3(cos(u),0,sin(u))
			var body := U*cos(a)*.412 + d*sin(a)*(.39+.015*cos(12.*u))
			var n := U*cos(a)+d*sin(a)
			bell.vertex(body,n,v*Color("324856"),Vector2(i/56.0,v))
			if j:
				var k := j*56+i
				var next := j*56+(i+1)%56
				bell.quad(k-56,k,next,next-56)
	for i in 13:
		var u := TAU*i/13.
		var p := Vector3(.229*cos(u),0,.229*sin(u))
		var previous := p
		for j in 28:
			var v := (j+1)/28.
			var q := p+Vector3(.057*sin(11.*v+i),-v*(.74+.24*sin(i*2.6)),.048*cos(7.*v+i))
			bell.rod(previous,q,.012*(1.07-v),WHITE,6,.011*(1.06-v))
			previous=q
	return bell


func _manta() -> Batch:
	var ray := Batch.new()
	for j in 35:
		var v := j/34.
		for i in 49:
			var u := i/48.
			var span := 2.*u-1.
			var reach := absf(span)
			var upper := .34-.48*pow(reach,1.4)+.13*sin(reach*PI)
			var lower := -.422+.28*reach+.117*sin(reach*PI)
			var y := lerpf(lower,upper,v)
			var z := .133*sin(PI*v)*(1.-reach)+.12*reach*reach
			ray.vertex(Vector3(span,y,z),Z,Color("547c8b"),Vector2(u,v))
			if i and j:
				var k := 49*j+i
				ray.quad(k-50,k-1,k,k-49)
	ray.rod(-U*.391,-U*1.166,.031,WHITE,9,.004,true)
	for s: float in [-1.,1.]:
		ray.rod(U*.274+X*.135*s,U*.452+X*.174*s,.053,WHITE,8,.019,true)
	return ray


func build(owner_floor: Node3D) -> void:
	stage=owner_floor
	_kitten()
	var jelly := _jelly().bake()
	var manta := _manta().bake()
	for i in 8:
		var node := MeshInstance3D.new()
		node.mesh=jelly if i<5 else manta
		var paint := ShaderMaterial.new()
		paint.shader=preload("res://floors/tide/drift.gdshader")
		paint.set_shader_parameter("manta",i>=5)
		node.material_override=paint
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		swimmers.append(node)
		fabric.append(paint)


func pose(t: float, paw: float, route: String, power: float, rise: float, reach: float) -> void:
	arm.rotation=Vector3(.06,-.28,lerpf(-.34,.49,paw))
	arm.scale.x=1.0+.17*paw
	head.rotation=Vector3(-.076+.093*sin(t*1.82),.69+.118*sin(t*1.23),-.126+.21*paw)
	tail.rotation.x=.33*sin(t*1.57)
	tail.rotation.z=.34*sin(t*1.84)
	for eye in pupils:
		eye.scale.y=maxf(.07,1.-exp(-pow((fposmod(t+1.23,4.81)-1.5)*17.,2.)))
	for i in swimmers.size():
		var active := (i<5 and route=="wheels") or (i>=5 and route=="awning")
		var j := i if i<5 else (i-5)
		var root_id := mini(j,2)
		var amount := smoothstep(.08+.276*root_id,.28+.275*root_id,power) if active else 0.0
		swimmers[i].visible=amount>.001
		if amount<=.001:
			continue
		var origin: Vector3=stage.WHEELS[root_id] if i<5 else stage.SHADE[root_id]
		if j>=3:
			origin=stage.WHEELS[j-3]
		var lift := .36+.228*j if i<5 else .32+.19*j
		var pos := origin+Vector3(.11*sin(t*2.+j),lift*amount,.33+.17*amount)
		if j>=3:
			pos.x+=.51
		pos+=Vector3(.194*sin(t*1.19+i),.089*sin(t*2.44+j),0)
		pos.y+=rise*(.728 if i<5 else .16)
		pos=pos.lerp(stage.BINDING+Vector3((j-2.)*.28,.011+j*.073,.34),reach)
		fabric[i].set_shader_parameter("tide",t*3.06+.94*i)
		swimmers[i].position=pos
		swimmers[i].rotation=Vector3(.14,.31*sin(t*.81+i),.14*sin(t+i))
		swimmers[i].scale=Vector3.ONE*amount*(1.-.88*reach)*((.76-.068*j) if i<5 else (.51+.071*j))
