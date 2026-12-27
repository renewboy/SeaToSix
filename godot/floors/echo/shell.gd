extends "res://world/details/surface.gd"
## The stair, guardrails, walls and chambers share one logarithmic helix.
## The closer turns are larger on the retina and only slightly larger in metres.

const CENTER := Vector2(1031,205)
const END := 17.27
const SPREAD := 0.153
const EYE := Vector3(0,1.38,0)
const TILT := 0.208
const F := 883.17
const BASE := Color("0b2842")
const FLOOR := Color("29506b")
const WALL := Color("123859")
const PEARL := Color("a2e3ef")
const CHALK := Color("668eab")
const SHINE := Color("d1f5ff")
var station := 0.0
var _pigment := 0.


static func ray(p: Vector2, depth: float) -> Vector3:
	return EYE + (Vector3((p.x-800.)/F,(450.-p.y)/F,-1.)*depth).rotated(Vector3.RIGHT,TILT)


static func spiral(s: float, radius := 1., relief := 0.) -> Vector3:
	var angle := 2.24-s
	var r := 501.*exp(-SPREAD*s)*radius
	r *= 1.+.031*sin(s*2.31)+.019*cos(s*3.47)
	var p := CENTER + Vector2(cos(angle)*1.312,sin(angle)*.899)*r
	var depth := 5.3*exp(.128*s)+relief
	return ray(p,maxf(1.8,depth))


func vertex(p: Vector3, n: Vector3, col: Color, uv := Vector2.ZERO, _w := Vector2.ZERO) -> void:
	super.vertex(p,n,col,uv,Vector2(station,_pigment))


func line(a: Vector3,b: Vector3,rad: float,dye: Color) -> void:
	_pigment = rad
	rod(a,b,rad,dye,7)
	_pigment = 0.


func wind(stage: Node) -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = 82
	var last := -1.52
	var divisions := 378
	var stride := (END-last)/divisions
	for i in divisions:
		if i%16==0:
			await stage.next_frame()
		var s := -1.52 + i*stride
		var t := s+stride
		station = clampf((s+1.52)/(END+1.52),0.,1.)
		var threshold := 1.-.026*(i%7)
		# Each individual flight has a riser, nosing, tread and reinforced stringer.
		var a := spiral(s,1.,-.13)
		var b := spiral(t,1.,-.13)
		var c := spiral(s,1.085,.18)
		var d := spiral(t,1.085,.18)
		panel(a,b,d,c,FLOOR.darkened(.09*rand.randf()))
		panel(a,c,spiral(s,1.085,.52),spiral(s,1.,.29),WALL)
		line(a,c,.006,CHALK)
		line(a,b,.0149,SHINE)
		line(c,d,.010,PEARL)
		line(spiral(s,1.023,-.095),spiral(t,1.023,-.095),.008,PEARL)
		# The upper rail and fine metal balusters wrap all the way to the door.
		var p := spiral(s,.848,-.156)
		var q := spiral(t,.848,-.156)
		line(p,q,.019,SHINE)
		line(spiral(s,.878,-.161),spiral(t,.878,-.161),.009,CHALK)
		line(a,p,.0091,PEARL.darkened(rand.randf_range(.0,.34)))
		if i%6==0:
			line(a,p,.015,PEARL)
			line(p,p.lerp(a,.096),.023,SHINE)
		# Polygonal strips overlap radially by one tread width under the next turn.
		var extent := exp(TAU*SPREAD)*1.035
		for k in 5:
			var v0 := k/5.
			var v1 := (k+1)/5.
			var r0 := lerpf(1.055,extent,v0)
			var r1 := lerpf(1.055,extent,v1)
			var recess := 2.03 + .91*sin(PI*v0)
			var outer := 2.03 + .91*sin(PI*v1)
			panel(spiral(s,r0,recess),spiral(s,r1,outer),spiral(t,r1,outer),spiral(t,r0,recess),
				BASE.lerp(WALL,threshold*.41+v0*.4))
		line(spiral(s,1.139,.48),spiral(t,1.139,.48),.012,CHALK)
		line(spiral(s,1.665,1.67),spiral(t,1.665,1.67),.005,CHALK)
		for ridge in [1.091,1.122,.857]:
			var edge := -.169 if ridge < 1.0 else .35
			line(spiral(s,ridge,edge),spiral(t,ridge,edge),.0046,CHALK)
		if i%3==0:
			var u := s+stride*.41
			line(spiral(s,.889,-.14),spiral(u,.961,-.14),.005,CHALK)
			line(spiral(u,.961,-.14),spiral(t,.889,-.14),.005,CHALK)
		if i%16==5:
			_vine(s,rand)
		# Fluted, curved septa tie one spiral landing to the next.
		if i%10 == 0:
			_septum(s,extent,rand)
			if i%30==0 and s < END-.55:
				_door(s+.245,rand)
			elif s < END-.54:
				_casement(s+.281,rand)


	# The last circular landing encloses the lit doorway and seals the well.
	station = 1.0
	var c := ray(CENTER,54.)
	for i in 88:
		var a := TAU*i/88.
		var b := TAU*(i+1)/88.
		var p := ray(CENTER + Vector2(cos(a)*121., sin(a)*103.),54.)
		var q := ray(CENTER + Vector2(cos(b)*121., sin(b)*103.),54.)
		panel(c,p,q,c+Vector3.UP*.002,Color("514031"))
		if i%8==0:
			line(ray(CENTER+Vector2(cos(a)*39.,sin(a)*28.),49.),p,.019,Color("967956"))


func _septum(s: float, extent: float, rng: RandomNumberGenerator) -> void:
	var direction := rng.randf_range(.85,1.035)
	var steps := 34
	for rib in 6:
		var last := Vector3.ZERO
		for j in range(steps+1):
			var v := float(j)/steps
			var delta := (.085 - .284 * sin(PI * pow(v,.74)) + .146*v)*direction
			var angle := s + delta + (.013 * rib + .004*pow(rib,1.79)) * sin(PI*v)
			var p := spiral(angle,lerpf(1.,extent,v),.135+.073*rib+.74*sin(v*PI))
			if j>0:
				var hue := SHINE if rib==0 else CHALK.darkened(.038*rib)
				line(last,p,.018 if rib==0 else .0059,hue)
			last = p


func _frame(s: float, radius: float, width: float, height: float, depth: float, color: Color) -> void:
	var points := [
		spiral(s-width,radius,depth),spiral(s-width,radius+height,depth),
		spiral(s+width,radius+height,depth),spiral(s+width,radius,depth)]
	panel(points[0],points[1],points[2],points[3],Color("061931"))
	for i in 4:
		line(points[i-1],points[i],.015,color)


func _door(s: float, rng: RandomNumberGenerator) -> void:
	_frame(s,1.105,.098,.431,1.78,CHALK)
	_frame(s,1.118,.088,.362,1.69,PEARL)
	for j in 5:
		var offset := -.084 + .032*j
		line(spiral(s+offset,1.486,1.66),spiral(s+offset+.03,1.525,1.66),.006,CHALK)
		line(spiral(s+offset,1.525,1.66),spiral(s+offset+.03,1.486,1.66),.006,CHALK)
	_frame(s,1.28,.063,.164,1.61,CHALK)
	_frame(s,1.14,.064,.104,1.59,CHALK)
	if rng.randf() > .29:
		line(spiral(s+.062,1.284,1.6),spiral(s+.062,1.284,1.51),.026,SHINE)


func _casement(s: float, rng: RandomNumberGenerator) -> void:
	var depth := 1.479
	_frame(s,1.231,.081,.248,depth,CHALK)
	line(spiral(s,1.231,depth-.02),spiral(s,1.48,depth-.02),.014,CHALK)
	line(spiral(s-.08,1.413,depth-.03),spiral(s+.08,1.413,depth-.03),.013,CHALK)
	var open := rng.randf_range(.11,.32)
	if rng.randf()>.51:
		var warm := Color("ffd996")
		var lintel := spiral(s,1.309,1.396)
		line(lintel,spiral(s,1.35,1.392),.019,warm)
		line(spiral(s-.031,1.343,1.391),spiral(s+.031,1.343,1.391),.023,warm)
		line(spiral(s-.083,1.485,1.351),spiral(s+.083,1.485,1.351),.023,warm)
	for side in [-1.,1.]:
		var a := spiral(s+.081*side,1.233,depth)
		var b := spiral(s+.081*side,1.476,depth)
		var c := spiral(s+.103*side,1.49,depth-open)
		var d := spiral(s+.103*side,1.248,depth-open)
		panel(a,b,c,d,FLOOR)
		for k in 5:
			var u := k*.155+.125
			line(a.lerp(b,u),d.lerp(c,u),.005,CHALK)
		line(a,d,.012,PEARL)
		line(c,d,.014,PEARL)
		line(b,c,.012,PEARL)


func _vine(s: float, rng: RandomNumberGenerator) -> void:
	for vine in range(4):
		var theta := s+.036*vine
		var length := rng.randf_range(.103,.425)
		var p := spiral(theta,1.053,.24)
		for k in range(9):
			var t := (k+1)/9.
			var q := spiral(theta + .03*sin(4.*t + vine),1.066+length*t,.273)
			line(p,q,.0052,CHALK)
			var leaf := q + Vector3(.075 if k%2 else -.073,-.077,-.03)
			var mid := q.lerp(leaf,.5)
			var side := Vector3(.018,.019 if k%2 else -.019,0.)
			panel(q,mid-side,leaf,mid+side,FLOOR)
			line(q,leaf,.0048,CHALK)
			p = q
