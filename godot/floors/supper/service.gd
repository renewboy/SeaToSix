extends RefCounted

# Profiles are in metres. Every vessel is turned through its lip and back
# down the inner surface so there is a visible wall where the soup ends.
const Clay := preload("res://world/details/quay_mesh.gd")
const Surface := preload("res://world/details/surface.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const O := Vector3.ZERO
const MILK := Color("fff3d8")
const NAVY := Color("284d83")
const COPPER := Color("b26a36")

static func part(parent: Node3D, geo: Surface, material: Material, origin := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = geo.bake()
	item.material_override = material
	item.position = origin
	parent.add_child(item)
	return item


static func turn(geo: Clay, profile: Array, color: Color, p := Vector3.ZERO, count := 128) -> void:
	var curve := PackedVector2Array()
	for i in range(0,profile.size(),2):
		curve.append(Vector2(profile[i],profile[i+1]))
	geo.turn(p,U,curve,color,count)


static func china() -> Clay:
	var g := Clay.new()
	turn(g,[0,.009, .056,.009, .057,.002, .059,0, .064,0, .067,.002, .067,.013,
		.068,.017, .084,.021, .099,.028, .115,.037, .132,.050, .147,.066,
		.161,.085, .173,.106, .180,.121, .184,.131, .185,.135, .184,.137,
		.181,.138, .178,.136, .177,.132, .168,.111, .154,.088, .14,.070,
		.126,.057, .107,.044, .094,.038, .072,.031, .041,.027, 0,.026],Color.WHITE)
	return g


static func basin() -> Clay:
	var g := Clay.new()
	turn(g,[0,.002,.093,.002,.096,0,.106,0,.111,.003,.118,.011,.127,.026,.154,.087,
		.157,.093,.163,.097,.168,.097,.171,.094,.171,.091,.173,.090,.174,.094,
		.171,.098,.166,.101,.161,.102,.156,.101,.151,.096,.145,.084,.121,.026,
		.111,.014,.093,.009,0,.007],Color("fff3d5"))
	g.ring(U*.0965,U,.170,.0033,Color("ba3522"),TAU,0,128)
	g.ring(U*.079,U,.150,.0011,Color("2a6663"),TAU,0,128)
	return g


static func saucer() -> Clay:
	var g := Clay.new()
	turn(g,[0,.004,.048,.004,.05,0,.057,0,.059,.005,.071,.007,.091,.02,
		.098,.027,.098,.031,.094,.031,.084,.024,.069,.015,.052,.011,0,.011], MILK)
	g.ring(U*.03,U,.096,.0016,NAVY,TAU,0,108)
	g.ring(U*.012,U,.054,.001,NAVY,TAU,0,96)
	return g


static func soup(radius: float) -> Surface:
	var g := Surface.new()
	const RINGS := 42
	const SEGMENTS := 120
	for i in RINGS+1:
		for j in SEGMENTS+1:
			var v := float(i)/RINGS
			var dir := X.rotated(U,TAU*j/SEGMENTS)
			g.vertex(dir*radius*v,U,Color.WHITE,Vector2(dir.x,dir.z)*v)
			if i>0 and j>0:
				var k := i*(SEGMENTS+1)+j
				g.quad(k-SEGMENTS-2,k-1,k,k-SEGMENTS-1)
	return g


static func garnish() -> Clay:
	var g := Clay.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 61482
	for i in 16:
		var a := rng.randf_range(.17,2.84) if i<11 else rng.randf_range(-1.3,-.31)
		var r := rng.randf_range(.096,.151)
		var p := Vector3(cos(a)*r,.00065,-sin(a)*r)
		var radius := rng.randf_range(.004,.008)
		var angle := rng.randf_range(0,TAU)
		var tint := Color("669044").lerp(Color("a4c447"),rng.randf())
		g.ring(p,U,radius,.00155,tint,TAU,angle,19)
		g.ring(p+U*.001,U,radius-.00067,.00065,Color("d6dd77"),TAU,angle,19)
		if i%2 == 0:
			g.leaf(p,p.normalized().rotated(U,PI*.37)*.019,.0042,Color("5d8c31"))
	return g


static func ladle() -> Surface:
	var g := Surface.new()
	# Outer and inner bowls share a rolled edge. The inner arc has real curvature.
	var curve := PackedVector2Array()
	for i in 25:
		var r := float(i)/24
		curve.append(Vector2(r,-.0238*(1.0-r*r)))
	curve.append_array(PackedVector2Array([Vector2(1.017,.00045),Vector2(1.03,.0),
		Vector2(1.035,-.0012),Vector2(1.027,-.0025)]))
	for i in range(24,-1,-1):
		var r := float(i)/24
		curve.append(Vector2(r,-.0236*(1.0-r*r)-.0029))
	var size := curve.size()
	for j in 113:
		var a := TAU*j/112.
		var radius := Vector3(.046*cos(a)*(1.-.14*sin(a)),0,.063*sin(a))
		var da := Vector3(-.046*(sin(a)+.14*cos(2.*a)),0,.063*cos(a))
		for i in size:
			var k := curve[i]
			var t := curve[mini(i+1,size-1)] - curve[maxi(0,i-1)]
			var normal := da.cross(radius*t.x + U*t.y).normalized()
			g.vertex(radius*k.x+U*k.y,normal,Color.WHITE,Vector2(k.x,0.))
			if i>0 and j>0:
				var idx := j*size+i
				g.quad(idx-size-1,idx-size,idx,idx-1)
	var first := g.vertices.size()
	for i in 64:
		var v := i/63.
		var half := .0104+.008*smoothstep(.37,.92,v)+.004*exp(-9.*v)
		var radius := sqrt(maxf(0.0,1.-pow(maxf(0.,(v-.92)/.08),2.)))
		var base := Vector3(0,.0001+.033*v+.0036*sin(4.1*v),.059+.222*v)
		for j in 25:
			var a := TAU*j/24.
			var p := base+radius*(X*half*cos(a)+U*.003*sin(a))
			var n := Vector3(cos(a)*.003/half,sin(a),-.204*sin(a)+2.*smoothstep(.92,1.,v)).normalized()
			g.vertex(p,n,Color.WHITE,Vector2(cos(a),1.+v))
			if i and j:
				var idx := first+i*25+j
				g.quad(idx-26,idx-1,idx,idx-25)
	return g


static func half_egg() -> Clay:
	var g := Clay.new()
	turn(g,[0.,-.035,.009,-.033,.018,-.029,.027,-.022,.033,-.014,.036,-.006,
		.037,-.002,.036,.0002,.034,.001,.026,.0012,.022,.0009,0,.001],Color("fff2cf"),O,80)
	turn(g,[0,-.001,.02,0.,.021,.0019,.020,.0032,.017,.0048,.009,.006,0,.0069],
		Color("f49012"),Vector3(.001,0,-.003),80)
	return g


static func chopstick() -> Clay:
	var g := Clay.new()
	turn(g,[0,0,.0024,.001,.0029,.024,.0043,.172,.005,.234,.005,.269,
		.0048,.271,0,.271],Color("6f3220"),O,26)
	for y in [.18,.187,.259,.266]:
		g.ring(U*y,U,.0049,.00084,Color("edbe62"),TAU,0.,26)
	g.rod(U*.192,U*.255,.005, Color("ab3025"),26,.00523)
	return g


static func minnow(red: bool) -> Surface:
	var g := Surface.new()
	var col := Color("e04322") if red else Color("88ddea")
	for j in 33:
		var t := float(j)/32.
		var width := .0065 * pow(maxf(0.,sin(PI*t)),.68)*(.55+.75*t)
		for i in 21:
			var a := TAU*i/20.
			var radial := U*cos(a)+Z*sin(a)
			var c := col.lerp(Color("fff8cb"),.73*smoothstep(-.77,.57,-cos(a)))
			g.vertex(X*((t-.46)*.040) + width*(U*cos(a)+Z*sin(a)*.65),radial,c)
			if i and j:
				var k := 21*j+i
				g.quad(k-22,k-1,k,k-21)
	for sign_y in [-1.,1.]:
		var h := float(sign_y)
		var p := X*(-.014)
		g.panel(p-U*.001,p+U*.001,p-X*.014+h*U*.008,p-X*.010+U*.0001,col)
	for s in [-1.,1.]:
		var side := Z*float(s)
		var eye := Vector3(.013,.0016,0) + side*.00245
		g.rod(eye,eye+side*.0009,.001,Color("163c4c"),10,-1,true)
	return g
