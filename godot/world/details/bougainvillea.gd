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


func _plate(p: Vector3, radius: float, close: bool) -> Vector3:
	var segments := 14 if close else 8
	var tint := _choose(CLAY)
	var rim := p + U * radius * 1.38
	var height := radius * 0.21
	geo.rod(p,p+U*height,radius*0.85,tint.darkened(0.26),segments,radius*0.98,true)
	geo.rod(p+U*height,rim,radius*0.69,tint,segments,radius)
	geo.rod(rim-U*height,rim,radius*1.07,tint.lightened(0.10),segments,-1.0,true)
	geo.rod(rim,rim+U*0.006,radius*0.90,Color("513826"),segments,-1.0,true)
	if close:
		geo.rod(rim-U*height*1.55,rim-U*height*1.28,radius*0.974,tint.lightened(0.31),segments)
	return rim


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
		spread *= (0.58+v*0.83) if bract else (1.20-v*0.43)
		var axis := side.rotated(tangent,twist*v)
		var up := axis.cross(tangent)
		var mid := root + length_axis*v + front*half_width*curve*v*v
		var tint := color.darkened((1.0-v)*0.26).lightened(v * (0.11 if bract else 0.044))
		for k in [-1,0,1]:
			var pos: Vector3 = mid + (axis*k + up*absf(k)*fold)*half_width*spread
			var normal: Vector3 = (up - axis*k*fold - tangent*v*curve*0.69).normalized()
			var flutter := Vector2(motion + v*(0.012 if bract else 0.024), 2 if bract else 1)
			geo.vertex(pos,normal,tint,Vector2(0.5+k*0.5,v),flutter)
		if row > 0:
			var i := first+(row-1)*3
			geo.quad(i,i+3,i+4,i+1)
			geo.quad(i+1,i+4,i+5,i+2)


func _bloom(p: Vector3, motion: float, scale: float, detail: bool) -> void:
	var front := (Vector3(0.65,0.37,0.69)+_scatter(0.77)).normalized()
	var petiole := front.cross(U).normalized().rotated(front,rng.randf_range(-PI,PI))
	var tint := _choose(ROSE)
	for i in 3:
		var d := petiole.rotated(front, TAU*i/3.0 + rng.randf_range(-0.14,0.14))
		var stretch := d * rng.randf_range(0.79,1.08) + front*rng.randf_range(0.12,0.83)
		_blade(p,stretch * scale,front,0.55 * scale,tint.lerp(_choose(ROSE),0.36),motion,4 if detail else 2,true)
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
	var previous := start
	var delta := (end-start).normalized()
	var tangent := delta.cross(U if absf(delta.y) < 0.8 else Z).normalized()
	var angle := rng.randf_range(0,TAU)
	var sway := rng.randf_range(0.018,0.043)
	for i in count:
		var v := float(i+1)/count
		var center := start.lerp(bend,v).lerp(bend.lerp(end,v),v)
		var movement := Vector2(sway * i / count,sway*v)
		geo.rod(previous,center,0.0073*size,STEM if i > 1 else Color("845629"),
				4,0.0048*size,false,movement)
		previous = center
		var d := tangent.rotated(delta,angle+2.38*i)
		var axis := (d*0.84 + delta*0.48 + _scatter(0.21)).normalized()
		var shade := _choose(GREEN).darkened(0.21*(1.0-v))
		var face := Vector3(0.45,0.90,0.36)+_scatter(0.57)
		_blade(center,axis*size*rng.randf_range(0.106,0.206),face,size*rng.randf_range(0.038,0.069),
				shade,sway*v,5 if detail else 2)
	for i in blooms:
		var spot := end + _scatter(0.070 * size)
		geo.rod(end,spot,0.0032*size,STEM,3,-1.0,false,Vector2(sway,sway))
		_bloom(spot,sway,rng.randf_range(0.043,0.078)*size,detail)


func _holder(rail: Vector3, outward: Vector3, distance: float) -> Vector3:
	var dark := Color("706047")
	var foot := rail - U*0.37 + outward*distance
	for sign_id in [-1,1]:
		var hook: Vector3 = rail + Z*0.117*sign_id
		geo.rod(hook-outward*0.085,hook+outward*0.076,0.011,dark,5)
		geo.rod(hook+outward*0.076,hook+outward*0.076-U*0.38,0.011,dark,5)
		var bottom := hook+outward*0.076-U*0.38
		geo.rod(bottom,bottom+outward*0.28,0.011,dark,5)
		geo.rod(bottom+outward*0.28,hook+outward*0.07-U*0.08,0.008,dark,5)
	geo.box(foot-U*0.01,Vector3(0.30,0.032,0.36),Color("996038"))
	return foot


func terrace(rail: Vector3) -> void:
	# The nearest pair of hanging pots: sparse long shoots around the dense flower heads.
	for index in 2:
		var offset := (0.78 if index == 0 else 0.18)
		var rim := _plate(_holder(rail+Z*offset,X,0.218),0.186,true)
		for i in 13:
			var phi := 2.4*i + 0.97*index
			var reach := Vector3(rng.randf_range(0.033,0.349),0.0,cos(phi)*0.386)
			reach.y = 0.16 + sin(phi) * (0.36 if index == 0 else 0.30)
			var count := rng.randi_range(3,5) if i % 4 != 0 else 0
			_sprig(rim,rim+U*0.29+X*0.16,rim+reach,9,count,1.0,true)
		for i in 4:
			var droop := X*rng.randf_range(0.27,0.54)-U*rng.randf_range(0.28,0.61)
			droop += Z*rng.randf_range(-0.37,0.18)
			_sprig(rim,rim+X*0.53+U*0.18,rim+droop,12,2 if i % 2 else 0,0.79,true)
	var soil := _plate(rail-Z*0.59-X*0.085,0.145,true)
	for i in 7:
		var end := soil + Vector3(rng.randf_range(-0.08,0.23),rng.randf_range(0.10,0.45),rng.randf_range(-0.22,0.22))
		_sprig(soil,soil+U*0.16,end,6,0 if i % 3 else 2,0.87,true)


func pot(rail: Vector3, outward: Vector3, flower: bool, hanging: bool, lush: bool) -> void:
	var base := _holder(rail,outward,0.218) if hanging else rail-outward*0.098
	var rim := _plate(base,0.17 if lush else 0.133,lush)
	for i in (9 if lush else 4):
		var z := rng.randf_range(-0.29,0.31)
		var y := rng.randf_range(0.1,0.48)
		if i % 3 == 0 and hanging:
			y -= 0.59
		var offset := U*y + Z*z + outward * rng.randf_range(0.04,0.37)
		_sprig(rim,rim+U*0.21+outward*0.17,rim+offset,7 if lush else 4,
				(3 if lush else 1) if flower and i % 3 != 0 else 0, 1.04, false)


func trailing_vines(rail: Vector3, west: bool) -> void:
	# Flowering shoots extend past the broad leaves to catch the low sun.
	var out := X if west else -X
	var rim := rail + out*0.22 - U*0.11
	if west:
		rim += Z*0.78
	var bunches := [Vector3(0.37,0.19,0.05),Vector3(0.33,0.29,-0.06),Vector3(0.23,0.46,0.03),
			Vector3(0.35,0.14,0.16),Vector3(0.45,0.09,0.08),Vector3(0.44,-0.11,0.09),
			Vector3(0.48,-0.25,0.18),Vector3(0.31,0.37,-0.19),Vector3(0.31,0.12,-0.26)]
	for cluster in bunches:
		var tip: Vector3 = rim + out * cluster.x + U * cluster.y + Z * cluster.z
		var reach := rim + out*0.34 + U*rng.randf_range(0.16,0.39)
		_sprig(rim,reach,tip,6,rng.randi_range(2,4),1.12 if west else 1.38,west)
