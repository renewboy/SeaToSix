extends RefCounted

const Geometry = preload("res://world/details/surface.gd")
const GREEN := [Color("47602e"),Color("5b7436"),Color("9b9d35"),Color("627e28"),
		Color("3c6441"),Color("8a952d"),Color("3a592e")]
const ROSE := [Color("eb3560"),Color("e2245c"),Color("f16276"),Color("ca245b"),
		Color("f34685"),Color("f25561")]
const CLAY := [Color("b56645"),Color("d48458"),Color("73989c"),Color("e2cfad"),Color("a4573f")]
const STEM := Color("66712b")
const U := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT

var geo: Geometry
var rng := RandomNumberGenerator.new()


func _init(geometry: Geometry) -> void:
	geo = geometry
	rng.seed = 763514


func _choose(colors: Array) -> Color:
	return colors[rng.randi_range(0,colors.size()-1)]


func _scatter(amount: float) -> Vector3:
	return Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))*amount


# A turned foot rests flat on the sill. The saucer, glaze bands and rolled lip have
# their own profiles so the profile reads from above and from underneath.
func _vessel(p: Vector3, radius: float, detailed: bool) -> Vector3:
	var sides := 64 if detailed else 40
	var tint := _choose(CLAY)
	var profile := [
		Vector2(0.04,0),Vector2(0.79,0),Vector2(0.94,0.056),Vector2(0.99,0.164),
		Vector2(0.96,0.205),Vector2(0.88,0.205),Vector2(0.855,0.121),
		Vector2(0.638,0.121),Vector2(0.646,0.231),Vector2(0.708,0.255),
		Vector2(0.882,1.061),Vector2(0.910,1.084),Vector2(0.908,1.138),
		Vector2(0.978,1.155),Vector2(1.0,1.213),Vector2(0.978,1.292),
		Vector2(0.904,1.306),Vector2(0.85,1.27),Vector2(0.842,1.116)]
	for j in range(1,profile.size()):
		var a: Vector2 = profile[j-1]
		var b: Vector2 = profile[j]
		var n := Vector2(b.y-a.y,a.x-b.x).normalized()
		var start_n := n
		var end_n := n
		if j > 1:
			var before: Vector2 = a-profile[j-2]
			var left := Vector2(before.y,-before.x).normalized()
			if n.dot(left) > 0.41:
				start_n = (n+left).normalized()
		if j+1 < profile.size():
			var after: Vector2 = profile[j+1]-b
			var right := Vector2(after.y,-after.x).normalized()
			if n.dot(right) > 0.41:
				end_n = (n+right).normalized()
		var tone := tint
		if j <= 7:
			tone = tint.darkened(0.24)
		elif j in [11,14,16]:
			tone = tint.lightened(0.28)
		elif j >= 17:
			tone = tint.darkened(0.17)
		var first := geo.vertices.size()
		for i in sides+1:
			var s := float(i)/sides
			var dir := X.rotated(U,TAU*s)
			for knot: Vector2 in [a,b]:
				var normal := dir*start_n.x + U*start_n.y if knot == a else dir*end_n.x + U*end_n.y
				geo.vertex(p+(dir*knot.x+U*knot.y)*radius,normal,tone,
					Vector2(s,knot.y),Vector2(0,8))
			if i > 0:
				var k := first + 2*i
				geo.quad(k-2,k-1,k+1,k)
	var soil := p + U*1.188*radius
	geo.rod(p,p+U*0.116*radius,0.18*radius,tint.darkened(0.46),sides,-1.0,true)
	geo.rod(soil-U*0.145*radius,soil,0.855*radius,Color("493023"),sides,-1.0,true)
	for i in (16 if detailed else 7):
		var around := X.rotated(U,i*2.41)*radius*rng.randf_range(0.18,0.77)
		var chip := radius*rng.randf_range(0.038,0.072)
		geo.rod(soil+around-U*0.001,soil+around+U*0.6*chip,chip,
			Color("724931").lightened(rng.randf_range(0.0,0.25)),5,chip*0.55,true)
	return soil - U*minf(0.011,radius*0.06)


# A folded, tapered blade with a curved spine and separately lit halves.
func _blade(root: Vector3, length_axis: Vector3, facing: Vector3, half_width: float,
		color: Color, motion: float, steps: int, bract := false) -> void:
	var tangent := length_axis.normalized()
	var side := tangent.cross(facing).normalized()
	var front := side.cross(tangent)
	var fold := rng.randf_range(0.21,0.54)
	var curve := rng.randf_range(-0.7,0.2) if not bract else rng.randf_range(0.16,0.61)
	var twist := rng.randf_range(-0.35,0.43)
	var first := geo.vertices.size()
	for row in (steps+1):
		var v := float(row) / steps
		var spread := pow(maxf(0.012, sin(PI*v)),0.62 if bract else 0.8)
		spread *= (0.63+v*0.73) if bract else (1.20-v*0.43)
		var axis := side.rotated(tangent,twist*v)
		var up := axis.cross(tangent)
		var mid := root + length_axis*v + front*half_width*curve*v*v
		var tint := color.darkened((1.0-v)*0.26).lightened(v * (0.11 if bract else 0.044))
		for k in [-1,0,1]:
			var pos: Vector3 = mid + (axis*k + up*absf(k)*fold)*half_width*spread
			var normal: Vector3 = (up - axis*k*fold - tangent*v*curve*0.69).normalized()
			var flutter := Vector2(motion + v*half_width*(0.23 if bract else 0.34), 2 if bract else 1)
			geo.vertex(pos,normal,tint,Vector2(0.5+k*0.5,v),flutter)
		if row > 0:
			var i := first+(row-1)*3
			geo.quad(i,i+3,i+4,i+1)
			geo.quad(i+1,i+4,i+5,i+2)


func _bloom(p: Vector3, motion: float, scale: float, detail: bool) -> void:
	var front := (Vector3(0.65 if p.x < 0.0 else -0.65,0.37,0.69)+_scatter(0.77)).normalized()
	var petiole := front.cross(U).normalized().rotated(front,rng.randf_range(-PI,PI))
	var tint := _choose(ROSE)
	for i in 3:
		var d := petiole.rotated(front, TAU*i/3.0 + rng.randf_range(-0.14,0.14))
		var stretch := d * rng.randf_range(0.79,1.08) + front*rng.randf_range(0.12,0.83)
		_blade(p,stretch * scale,front,0.55 * scale,tint.lerp(_choose(ROSE),0.36),motion,6 if detail else 4,true)
	if detail:
		var core := p + front * (0.49 * scale)
		geo.rod(p,core,0.045*scale,Color("ffbc49"),4,-1.0,false,Vector2(motion,motion))
		for i in 5:
			var edge := petiole.rotated(front, TAU*i/5.0)
			var midpoint := core + 0.04*scale*front
			var normal := edge.cross(front)
			var a := geo.vertices.size()
			for v in [core,midpoint+(edge*0.12+normal*0.077)*scale,midpoint+(edge*0.12-normal*0.077)*scale]:
				geo.vertex(v,front,Color("fff1b4"),Vector2.ZERO,Vector2(motion,0))
			geo.triangle(a,a+1,a+2)


func _sprig(start: Vector3, bend: Vector3, end: Vector3, count: int,
		blooms: int, size: float, detail: bool) -> void:
	var angle := rng.randf_range(0,TAU)
	start += X.rotated(U,angle) * (0.034*size)
	bend += size*(Z*0.093*cos(angle)+X*0.037*sin(angle))
	var previous := start
	var delta := (end-start).normalized()
	var tangent := delta.cross(U if absf(delta.y) < 0.8 else Z).normalized()
	var sway := rng.randf_range(0.018,0.043)*size
	for i in count:
		var v := float(i+1)/count
		var center := start.lerp(bend,v).lerp(bend.lerp(end,v),v)
		center += Z * (sin(PI*v)*0.017*sin(angle+v*5.4)*size)
		var movement := Vector2(sway * i / count,sway*v)
		var width := (0.0041 - 0.0024*v)*size
		var tint := Color("745029").lerp(STEM,smoothstep(0.05,0.52,v))
		geo.rod(previous,center,width+0.0024*size/count,tint,5,width,false,movement)
		previous = center
		var d := tangent.rotated(delta,angle+2.38*i)
		if v < 0.15:
			continue
		var axis := (d*0.84 + delta*0.48 + _scatter(0.21)).normalized()
		if size < 0.60:
			axis = Vector3(0.39 * axis.x,0.48+absf(axis.y),axis.z).normalized()
		var shade := _choose(GREEN).darkened(0.21*(1.0-v))
		var face := Vector3(0.45,0.90,0.36)+_scatter(0.57)
		_blade(center,axis*size*rng.randf_range(0.106,0.206),face,size*rng.randf_range(0.038,0.069),
				shade,sway*v,7 if detail else 4)
	for i in blooms:
		var spot := end + _scatter(0.070 * size)
		geo.rod(end,spot,0.0032*size,STEM,3,-1.0,false,Vector2(sway,sway))
		_bloom(spot,sway,rng.randf_range(0.043,0.078)*size,detail)


func pot(base: Vector3, outward: Vector3, radius: float, flower: bool, lush: bool, detail: bool) -> void:
	var root := _vessel(base,radius,detail)
	if lush:
		_trailing(root,outward,detail)
		return
	if radius > 0.115:
		for i in 7:
			var tip := root + U*rng.randf_range(0.069,0.34) + Z*rng.randf_range(-0.19,0.19)
			tip += outward*rng.randf_range(0.06,0.26)
			_sprig(root,root+outward*0.071+U*(0.18+0.05*sin(i*2.2)),tip,6,2 if flower and i%2 else 0,0.86,false)
	else:
		# Upright varieties stay clear of the window and of the bars around a deep sill.
		var cage := radius > 0.094
		for i in 7:
			var size := 0.50 if cage else 0.42
			var base_height := (0.31 if cage else 0.18) + 0.11*cos(i*2.74)
			var reach := 0.035*sin(2.17*i) if cage else 0.099
			var tip := root+U*base_height + Z*rng.randf_range(-0.096,0.10)+outward*reach
			var bend := root+outward*(reach*0.66)+U*(base_height*0.58)
			_sprig(root,bend,tip,5,int(flower and i%2 == 0),size,false)


func _trailing(root: Vector3, out: Vector3, detail: bool) -> void:
	# Every trail begins in this pot's soil, rises above the edge, then spills down.
	for i in (15 if detail else 11):
		var phi := 2.4*i
		var reach := out*rng.randf_range(0.21,0.55)+Z*cos(phi)*0.37
		reach.y = 0.04 + sin(phi)*0.24
		reach += out * maxf(0.0,0.20-reach.y)*0.49
		var count := rng.randi_range(2,5) if i%4 != 0 else 0
		_sprig(root,root+U*0.31+out*0.30,root+reach,8,count,1.0,detail)
	for i in (7 if detail else 4):
		var droop := out*rng.randf_range(0.46,0.67)-U*rng.randf_range(0.37,0.76)
		droop += Z*rng.randf_range(-0.32,0.29)
		_sprig(root,root+out*0.63+U*0.32,root+droop,11,2 if i%2 else 0,0.88,detail)
	for i in (7 if detail else 4):
		var tip := root+out*0.59+Z*0.24*sin(2.4*i)+U*0.22*cos(i*2.6)
		_sprig(root,root+out*0.35+U*0.27,tip,8,4,1.05,detail)


func street_pot(base: Vector3, size: float) -> void:
	var root := _vessel(base,0.27*size,true)
	for i in 16:
		var dir := X.rotated(U,i*2.4)
		var tip := root + size*(dir*(0.19+0.14*sin(i*1.71)) + U*(0.40+0.19*cos(i*2.1)))
		var bend := root+size*(U*0.37+dir*0.08)
		_sprig(root,bend,tip,7,2 if i%3 else 0,0.91*size,false)
