extends Node3D
## The screen, cradle and finger wheel share a sloping deck.
const Clay := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RED := Color("c82d21")
const LIP := Color("8f211c")
const SEAM := Color("4c2022")
const IVORY := Color("f9e5b9")
const GOLD := Color("e0aa60")
const SLOPE := .34
const DECK := Vector3(0,.073,0)
const REST := Vector3(0,.168,-.061)
const JACK := Vector3(-.145,-.032,0)
const ROUND := 13
var _body := Node3D.new()
var _dial := Node3D.new()
var _receiver := Node3D.new()
var _cradle := Node3D.new()
var _switch := Node3D.new()
var _mobile := Node3D.new()
var _glass := ShaderMaterial.new()
var _flex := ShaderMaterial.new()
var _finish: ShaderMaterial
var _clock := 0.
var _answer := -10.
var _ring_at := -10.


func peep(t: float) -> void:
	_ring_at = t


func hit(stage: Node, p: Vector2) -> bool:
	# Follow the projected case and the receiver as the camera approaches.
	var centre: Vector2 = stage.at(_body.to_global(Y*.042))
	var base_edge: Vector2 = stage.at(_body.to_global(Vector3(.12,.042,.0)))
	var base_radius := centre.distance_to(base_edge)
	if ((p-centre)/Vector2(base_radius+18.,.77*base_radius+14.)).length()<=1.:
		return true
	if not _cradle.visible:
		return false
	var a: Vector2 = stage.at(_receiver.to_global(Vector3(-.107,-.018,0.)))
	var b: Vector2 = stage.at(_receiver.to_global(Vector3(.107,-.018,0.)))
	var nearest := Geometry2D.get_closest_point_to_segment(p,a,b)
	return nearest.distance_to(p)<a.distance_to(b)*.239+12.


func build(stage: Node) -> void:
	add_child(_body)
	_body.add_child(_mobile)
	_body.add_child(_cradle)
	_body.add_child(_dial)
	_cradle.add_child(_receiver)
	_cradle.add_child(_switch)
	_finish = stage.style("ceramic",Color.WHITE).duplicate()
	_finish.set_shader_parameter("finish",Vector4(.31,.055,3.2,.028))
	_case(stage)
	_wheel(stage)
	_handset(stage)
	_cord(stage)
	pose(0.,0.)


# Each cross-section describes half width, half depth, corner radius and
# height. A vertical edge under the rolled lip keeps the case seam sharp.
func _shell(g: Clay, rings: Array, dye: Color, slope := 0., side := false) -> void:
	var start := g.vertices.size()
	var count := ROUND*4
	for j in rings.size():
		var r: Vector4 = rings[j]
		var lo: Vector4 = rings[maxi(0,j-1)]
		var hi: Vector4 = rings[mini(rings.size()-1,j+1)]
		for i in count:
			var quarter := floori(float(i)/ROUND)
			var a := PI*.5*(quarter+float(i%ROUND)/(ROUND-1))
			var v := Vector3(cos(a),0,sin(a))
			var sign_x := 1. if quarter in [0,3] else -1.
			var sign_z := 1. if quarter<2 else -1.
			var p := Vector3((r.x-r.z)*sign_x,r.w,(r.y-r.z)*sign_z)+v*r.z
			var h := slope if not side or j>=2 else 0.
			p.y -= h*p.z
			var tangent := Vector3((hi.x-lo.x)*sign_x,hi.w-lo.w,(hi.y-lo.y)*sign_z)
			var n := v*tangent.y-Y*v.dot(tangent)
			n.z += n.y*h
			if j==rings.size()-1 or j==0:
				n = Vector3(0,1,h)*(1. if j>0 else -1.)
			g.vertex(p,n.normalized(),dye,Vector2(.5+p.x/(2.*r.x),.5-p.z/(2.*r.y)))
			var k := start+j*count+i
			var b := start+j*count+(i+1)%count
			if j:
				g.quad(k-count,b-count,b,k)
			if i>1 and (j==0 or j==rings.size()-1):
				g.triangle(k-i,k if j==0 else k-1,k-1 if j==0 else k)


func _case(stage: Node) -> void:
	var g := Clay.new()
	_shell(g,[Vector4(.105,.104,.023,0),Vector4(.115,.115,.026,.003),
		Vector4(.116,.116,.026,.009),Vector4(.113,.113,.026,.013)],SEAM)
	_shell(g,[Vector4(.113,.113,.026,.009),Vector4(.118,.118,.028,.010),
		Vector4(.119,.119,.029,.013),Vector4(.118,.118,.028,.016),
		Vector4(.114,.114,.028,.017)],LIP)
	_shell(g,[Vector4(.113,.113,.026,.016),Vector4(.117,.117,.028,.019),
		Vector4(.111,.111,.027,.061),Vector4(.109,.109,.026,.068),
		Vector4(.105,.105,.025,.072),Vector4(.100,.100,.024,.073)],RED,SLOPE,true)
	stage.piece(_body,g.bake(),Vector3.ZERO,_finish)
	var frame := Clay.new()
	_shell(frame,[Vector4(.099,.099,.024,.0728),Vector4(.101,.101,.024,.074),
		Vector4(.100,.100,.024,.077),Vector4(.098,.098,.024,.078)],Color("17232e"),SLOPE)
	frame.box(Vector3(.115,.043,-.039),Vector3(.007,.017,.036),GOLD)
	stage.piece(_mobile,frame.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	var face := Clay.new()
	_shell(face,[Vector4(.091,.093,.021,.0779),Vector4(.092,.094,.021,.0784),
		Vector4(.091,.093,.021,.079)],Color.WHITE,SLOPE)
	_glass.shader = preload("res://floors/tide/handset.gdshader")
	stage.piece(_mobile,face.bake(),Vector3.ZERO,_glass)


# The two hooked numerals share one continuous stroke on the dial.
func _hook(g: Clay, p: Vector3, side: float, ink: Color) -> void:
	var center := p+Z*.002*side+Y*.01648
	g.ring(center,Y,.00291,.00090,ink,TAU,0.,32)
	var a := center-X*.00291*side
	var last := a
	for j in range(1,19):
		var point := a.bezier_interpolate(a-Z*.0065*side,
			p+Y*.01648+Vector3(-.0008,0,-.0065)*side,
			p+Y*.01648+Vector3(.00237,0,-.0051)*side,j/18.)
		g.rod(last,point,.0009,ink,10,-1.,j==18)
		last = point


func _wheel(stage: Node) -> void:
	var g := Clay.new()
	var trim := Clay.new()
	g.disk(-Y*.001,Y,.072,.004,SEAM,80)
	g.disk(Y*.002,Y,.070,.006,LIP,80)
	trim.ring(Y*.006,Y,.067,.0022,GOLD,TAU,0.,88)
	g.disk(Y*.007,Y,.064,.006,Color("692321"),80)
	g.disk(Y*.011,Y,.063,.004,RED,80)
	var ink := Color("392528")
	for i in 10:
		var p := X.rotated(Y,.35+.525*i)*.049
		g.disk(p+Y*.014,Y,.012,.0016,SEAM,32)
		g.disk(p+Y*.0155,Y,.0097,.0006,IVORY,32)
		g.ring(p+Y*.016,Y,.0112,.0015,LIP,TAU,0.,32)
		if i==5 or i==8:
			_hook(g,p,1. if i==5 else -1.,ink)
			continue
		var number := TextMesh.new()
		number.text = str((i+1)%10)
		number.font = preload("res://ui/letter.ttf")
		number.font_size = 100
		number.pixel_size = .000153
		number.depth = .00008
		var data := number.get_mesh_arrays()
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var first := g.vertices.size()
		for j in points.size():
			g.vertex(p+Y*.01645+points[j].rotated(X,-PI*.5),norms[j].rotated(X,-PI*.5),ink)
		for idx in data[Mesh.ARRAY_INDEX]:
			g.indices.append(first+idx)
	g.disk(Y*.014,Y,.0345,.004,SEAM,64)
	trim.ring(Y*.018,Y,.032,.0023,GOLD)
	g.disk(Y*.017,Y,.030,.002,IVORY,64)
	trim.ring(Y*.019,Y,.025,.00054,LIP)
	# Three small waves on the paper exchange card.
	for row in 3:
		var last := Vector3.ZERO
		for k in 25:
			var p := Vector3((k-12)*.0014,.0191,(row-1)*.005+.0016*sin(k*.5))
			if k:
				g.rod(last,p,.00082,LIP if row==2 else Color("31656b"),7)
			last = p
	var stop := Vector3(.056,.008,.039)
	trim.disk(stop,Y,.006,.013,GOLD)
	trim.rod(stop+Y*.012,stop+Vector3(-.024,.014,-.004),.0037,GOLD,20,.005,true)
	trim.disk(stop+Y*.021*.65,Y,.0022,.001,SEAM)
	stage.piece(_dial,g.bake(),Vector3.ZERO,_finish)
	stage.piece(_dial,trim.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	_dial.position = DECK+Vector3(0,-.032*SLOPE,.032)
	_dial.rotation.x = atan(SLOPE)


func _handset(stage: Node) -> void:
	var g := Clay.new()
	var stand := Clay.new()
	var buttons := Clay.new()
	# A swept oval grip rolls out into the bells at either end.
	const SIDES := 32
	for i in 65:
		var u := (i-32.)/32.
		var broad := pow(absf(u),3.)
		var center := Vector3(.108*u,-.023*u*u,0.)
		var up := Vector3(.046*u,.108,0).normalized()
		for k in SIDES:
			var a := k*TAU/SIDES
			var v := up*cos(a)
			var w := Z*sin(a)
			var p := center+v*(.015+.008*broad)+w*(.021+.009*broad)
			g.vertex(p,(v*1.3+w).normalized(),RED)
			if i:
				var q := i*SIDES+k
				var next := i*SIDES+(k+1)%SIDES
				g.quad(q-SIDES,q,next,next-SIDES)
	for s: float in [-1.,1.]:
		var p := X*s*.104-Y*.053
		g.turn(p,Y,PackedVector2Array([Vector2(0,0),Vector2(.031,0),Vector2(.036,.002),
			Vector2(.038,.005),Vector2(.038,.012),Vector2(.037,.014),Vector2(.035,.017),
			Vector2(.034,.033),Vector2(.032,.042),Vector2(.028,.049),Vector2(.022,.054),
			Vector2(.014,.057),Vector2(0,.059)]),RED,64)
		g.ring(p+Y*.014,Y,.0368,.0009,SEAM)
		g.ring(p+Y*.012,Y,.0376,.0008,LIP)
		g.ring(p,Y,.028,.0014,LIP)
		for row in 3:
			for k in 8*(row+1):
				var slot := p+X.rotated(Y,TAU*k/(8*(row+1)))*(.007+.007*row)
				g.disk(slot,-Y,.0015,.00045,SEAM,10)
		var support := Vector3(s*.084,.076,REST.z)
		stand.disk(support,Y,.021,.0376,LIP)
		stand.ring(support+Y*.035,Y,.019,.0023,RED)
		for d: float in [-1.,1.]:
			var at := Vector3(.054*s,.075,REST.z+.026*d)
			stand.rod(at,at+Y*.071,.015,RED,32,.009,true)
			stand.disk(at+Y*.067,Y,.009,.006,RED)
		stand.disk(Vector3(.054*s,.089,REST.z),Y,.010,.046,LIP)
		buttons.disk(Vector3(.054*s,.102,REST.z),Y,.008,.044,SEAM)
	var socket := JACK+X*.014
	g.rod(socket,JACK,.008,LIP,24,.005,true)
	for k in 4:
		g.ring(JACK+X*(.002+.003*k),X,.005+.00055*k,.00086,RED,TAU,0.,20)
	stage.piece(_receiver,g.bake(),Vector3.ZERO,_finish)
	stage.piece(_cradle,stand.bake(),Vector3.ZERO,_finish)
	stage.piece(_switch,buttons.bake(),Vector3.ZERO,_finish)


func _cord(stage: Node) -> void:
	var cord := Clay.new()
	var socket := Vector3(-.125,.026,.054)
	var plug := Clay.new()
	plug.rod(socket+X*.018,socket,.0075,SEAM,24,.0047,true)
	stage.piece(_cradle,plug.bake(),Vector3.ZERO,_finish)
	var start := REST+JACK
	var a := start-X*.035
	var b := Vector3(-.175,.012,-.014)
	var c := Vector3(-.157,.012,.045)
	var points := PackedVector3Array()
	for i in 361:
		var u := i/360.
		var center := start.bezier_interpolate(a,b,c,u)
		var tangent := (a-start)*(1.-u)*(1.-u)+(b-a)*2.*u*(1.-u)+(c-b)*u*u
		var r := .0081*smoothstep(.09,.19,u)
		var radial := X.slide(tangent.normalized()).normalized()
		points.append(center+radial.rotated(tangent.normalized(),u*TAU*20.)*r)
	var last := points[-1]
	for k in range(1,28):
		points.append(last.bezier_interpolate(last+Z*.021,socket-X*.027,socket,k/27.))
	var right := Y
	for i in points.size():
		var t := (points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).normalized()
		right = right.slide(t).normalized()
		for k in 9:
			var n := right.rotated(t,k*TAU/9.)
			cord.vertex(points[i]+n*.00245,n,LIP,Vector2(1.-smoothstep(.06,1.,i/360.),0))
			if i:
				var q := i*9+k
				var next := i*9+(k+1)%9
				cord.quad(q-9,q,next,next-9)
	_flex.shader = preload("res://floors/summer/cord.gdshader")
	var wire: MeshInstance3D = stage.piece(_cradle,cord.bake(),Vector3.ZERO,_flex)
	wire.extra_cull_margin = .20


func poke() -> void:
	if _clock-_answer>2.68:
		_answer = _clock


func pose(t: float, years: float) -> void:
	if t<_clock:
		_answer = -10.
		_ring_at = -10.
	_clock = t
	var elapsed := t-_answer
	var swell := smoothstep(.04,.81,years)
	var fade := smoothstep(.22,.47,years)
	var wheel := smoothstep(.365,.66,years)
	var shell := smoothstep(.23,.80,years)
	_body.rotation.y = -.36*(1.-swell)
	_body.scale = Vector3(lerpf(.414,1.,swell),lerpf(.179,1.,swell),lerpf(.823,1.,swell))
	_mobile.visible = fade<1.
	_mobile.position = (DECK+Vector3(0,.026*SLOPE,-.026))*fade
	_mobile.scale = Vector3.ONE*maxf(.001,1.-fade)
	_glass.set_shader_parameter("state",Vector2(t,0))
	_dial.visible = wheel>0.
	_dial.scale = Vector3.ONE*maxf(.001,wheel)
	_cradle.visible = shell>0.
	_cradle.scale = Vector3.ONE*maxf(.001,shell)
	# The receiver and cable unfold from the shoulder above the socket.
	_cradle.position = Vector3(-.11,.086,REST.z)*(1.-shell)
	var lift := smoothstep(.0,.48,elapsed)*(1.-smoothstep(2.13,2.68,elapsed))
	var lean := smoothstep(.2,.62,elapsed)*(1.-smoothstep(2.04,2.46,elapsed))
	_switch.position.y = .011*smoothstep(0.,.12,lift)
	_receiver.position = REST+Vector3(.021*lean,.113*lift,.061*lean)
	_receiver.rotation = Vector3(-1.03,.11,.27)*lean
	var notice := maxf(0.,t-_ring_at)
	var shake := sin(notice*76.)*exp(-notice*4.6)*(1.-lift)
	_receiver.position.y += absf(shake)*.011
	_body.rotation.y += .051*shake
	var spin := .24*sin(notice*10.)*exp(-notice*3.)
	_dial.basis = (Basis(X,atan(SLOPE))*Basis(Y,spin)).scaled(Vector3.ONE*maxf(.001,wheel))
	_flex.set_shader_parameter("pull",_receiver.transform*JACK-REST-JACK)
	_flex.set_shader_parameter("swing",.004*sin(16.*elapsed)*lift*exp(-1.34*elapsed))
