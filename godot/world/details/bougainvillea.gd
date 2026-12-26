extends RefCounted

const Geometry = preload("res://world/details/surface.gd")
const GREEN := [Color("47602e"),Color("5b7436"),Color("9b9d35"),Color("627e28"),
		Color("3c6441"),Color("8a952d"),Color("3a592e")]
const ROSE := [Color("eb3560"),Color("e2245c"),Color("f16276"),Color("ca245b"),
		Color("f34685"),Color("f25561")]
enum Species { BOUGAINVILLEA, SPIDER, ROSETTE, DAISY, LILY, CITRUS }
enum Form { CLAY, BASIN, JADE, INDIGO, RIBBED, CROCK }

# The profiles run from the outer foot over the lip and down into the soil.
# Measurements are relative to the radius supported by the sill.
const COLORS := [Color("bc633d"),Color("567470"),Color("83aaa0"),
	Color("eee4cd"),Color("d6b179"),Color("385965")]
const SHAPES := [
	[Vector2(.64,.12),Vector2(.65,.23),Vector2(.71,.26),Vector2(.884,1.04),
		Vector2(.916,1.08),Vector2(.91,1.14),Vector2(.98,1.16),Vector2(1,1.21),
		Vector2(.98,1.29),Vector2(.90,1.31),Vector2(.85,1.27),Vector2(.84,1.11)],
	[Vector2(.49,.12),Vector2(.49,.21),Vector2(.61,.245),Vector2(.77,.325),
		Vector2(.914,.465),Vector2(.975,.59),Vector2(1,.69),Vector2(.97,.737),
		Vector2(.904,.737),Vector2(.88,.701),Vector2(.855,.54)],
	[Vector2(.53,.12),Vector2(.53,.24),Vector2(.61,.26),Vector2(.81,.42),
		Vector2(.95,.67),Vector2(.982,.91),Vector2(.93,1.15),Vector2(.81,1.28),
		Vector2(.792,1.41),Vector2(.84,1.47),Vector2(.79,1.52),Vector2(.718,1.49),Vector2(.71,1.26)],
	[Vector2(.595,.12),Vector2(.592,.20),Vector2(.65,.236),Vector2(.69,.35),
		Vector2(.714,.55),Vector2(.79,.81),Vector2(.93,.986),Vector2(.99,1.025),
		Vector2(1,1.076),Vector2(.943,1.094),Vector2(.866,1.027),Vector2(.82,.90)],
	[Vector2(.68,.12),Vector2(.703,.179),Vector2(.707,.247),Vector2(.797,.289),
		Vector2(.927,1.247),Vector2(.97,1.306),Vector2(.988,1.42),Vector2(.97,1.467),
		Vector2(.876,1.467),Vector2(.848,1.411),Vector2(.855,1.32)],
	[Vector2(.53,.12),Vector2(.58,.255),Vector2(.696,.37),Vector2(.84,.528),Vector2(.958,.804),
		Vector2(1,1.04),Vector2(.964,1.235),Vector2(.846,1.382),Vector2(.745,1.436),
		Vector2(.759,1.522),Vector2(.863,1.546),Vector2(.87,1.643),Vector2(.831,1.69),
		Vector2(.696,1.69),Vector2(.677,1.63),Vector2(.656,1.45)],
]
const MUD_LINE := [1.188,.644,1.419,.974,1.374,1.586]
const MOUTH := [.846,.882,.733,.858,.867,.69]
var form: int
var over_rail := false
var _across := Vector3.BACK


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
	var sides := 96 if form == Form.RIBBED else (64 if detailed else 48)
	var tint: Color = COLORS[form].lightened(rng.randf_range(-0.082,0.049))
	var profile := [
		Vector2(0.04,0),Vector2(0.79,0),Vector2(0.94,0.056),Vector2(0.99,0.164),
		Vector2(0.96,0.205),Vector2(0.88,0.205),Vector2(0.855,0.12)]
	var scale := 0.86 if form in [Form.BASIN,Form.CROCK] else 1.0
	for j in profile.size():
		profile[j].x *= scale
	profile.append_array(SHAPES[form])
	var fill: float = MUD_LINE[form]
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
		if j <= 6:
			tone = tint.darkened(0.24)
		elif j == profile.size()-3:
			tone = tint.lightened(0.28)
		elif j == profile.size()-1:
			tone = tint.darkened(0.17)
		var first := geo.vertices.size()
		for i in sides+1:
			var s := float(i)/sides
			var dir := X.rotated(U,TAU*s)
			for knot: Vector2 in [a,b]:
				var normal := dir*start_n.x + U*start_n.y if knot == a else dir*end_n.x + U*end_n.y
				var radial := knot.x
				if form == Form.RIBBED and knot.y > 0.27 and knot.y < 1.26:
					var angle := s * TAU * 16.0
					radial *= 0.97 + 0.03*cos(angle)
					normal = (normal + U.cross(dir)*(0.48*sin(angle))).normalized()
				geo.vertex(p+(dir*radial+U*knot.y)*radius,normal,tone,
					Vector2(s,knot.y/fill),Vector2(0,8+form))
			if i > 0:
				var k := first + 2*i
				geo.quad(k-2,k-1,k+1,k)
	var soil := p + U*fill*radius
	geo.rod(p,p+U*0.116*radius,0.18*radius,tint.darkened(0.46),sides,-1.0,true)
	geo.rod(soil-U*0.145*radius,soil,float(MOUTH[form])*radius,Color("493023"),sides,-1.0,true)
	for i in (16 if detailed else 7):
		var around := X.rotated(U,i*2.41)*radius*rng.randf_range(0.18,float(MOUTH[form])-0.087)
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
	if form == Form.CROCK:
		tint = tint.lerp(Color("ff814e"),0.61)
	for i in 3:
		var d := petiole.rotated(front, TAU*i/3.0 + rng.randf_range(-0.14,0.14))
		var stretch := d * rng.randf_range(0.79,1.08) + front*rng.randf_range(0.12,0.83)
		_blade(p,stretch * scale,front,0.55 * scale,tint.lerp(_choose(ROSE),0.36),motion,10 if detail else 7,true)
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
	bend += size*_across*.036*cos(angle)
	var previous := start
	var delta := (end-start).normalized()
	var tangent := delta.cross(U if absf(delta.y) < 0.8 else Z).normalized()
	var sway := rng.randf_range(0.009,0.022)*size
	for i in count:
		var v := float(i+1)/count
		var center := start.lerp(bend,v).lerp(bend.lerp(end,v),v)
		center += _across * (sin(PI*v)*0.017*sin(angle+v*5.4)*size)
		var movement := Vector2(sway * i / count,sway*v)
		var width := (0.0041 - 0.0024*v)*size
		var tint := Color("745029").lerp(STEM,smoothstep(0.05,0.52,v))
		geo.rod(previous,center,width+0.0024*size/count,tint,7,width,false,movement)
		previous = center
		var d := tangent.rotated(delta,angle+2.38*i)
		if v < 0.15:
			continue
		var axis := (d*0.84 + delta*0.48 + _scatter(0.21)).normalized()
		# The first pair rises from the fork. At a tip the leaves turn
		# outward and a few can point down, without cutting into the pot.
		axis.y = maxf(axis.y,lerpf(.25,-.65,v))
		axis = axis.normalized()
		var shade := _choose(GREEN).darkened(0.21*(1.0-v))
		var face := Vector3(0.45,0.90,0.36)+_scatter(0.57)
		_blade(center,axis*size*rng.randf_range(0.106,0.206),face,size*rng.randf_range(0.038,0.069),
				shade,sway*v,10 if detail else 7)
	for i in blooms:
		var spot := end + _scatter(0.070 * size)
		geo.rod(end,spot,0.0032*size,STEM,3,-1.0,false,Vector2(sway,sway))
		_bloom(spot,sway,rng.randf_range(0.043,0.078)*size,detail)


func _bougainvillea(root: Vector3, out: Vector3, r: float, bias: float, detail: bool) -> void:
	# Woody leaders stay over the root ball. Buds and side shoots grow from
	# the same forks, with a separate habit for plants on an open railing.
	var forks: Array[Vector3] = []
	for i in range(-1,2):
		var side := _across*i
		var start := root+side*r*.102
		var joint := root+r*(side*.24+U*(.65-.18*absf(i))+out*.084)
		_stalk(start, start+U*r*.46, joint, r*(.059 if i==0 else .041), 0., Color("795031"))
		forks.append(joint)
	var count := 15 if detail else 12
	for i in count:
		var level := float(i)/(count-1)
		var angle := i*2.4+bias*1.8
		var spread := cos(angle)*(.28+.90*level)
		var height := 2.76-1.49*level+rng.randf_range(-.16,.17)
		var depth := .14+.47*sin(angle)+(.108 if over_rail else 0.)
		var branch := 1 if absf(spread)<.37 else (0 if spread<0. else 2)
		var start := forks[branch]
		var tip := root+r*(U*height+_across*spread+out*depth)
		var bend := start+U*r*(.81+.30*(1.-level))+_across*r*(.18*spread)
		var flowers := rng.randi_range(2,4) if i%4!=1 else 0
		var size := r*rng.randf_range(3.18,4.00)
		_sprig(start,bend,tip,7,flowers,size,detail)
	if over_rail:
		for i in 3:
			var side := _across*(i-1)
			var tip := root+r*(out*rng.randf_range(2.40,2.92)+side*1.04-U*rng.randf_range(.63,1.73))
			var bend := root+r*(out*2.27+U*1.62+side*.52)
			_sprig(forks[i],bend,tip,11,2 if i!=1 else 0,r*3.68,detail)


func pot(base: Vector3, outward: Vector3, radius: float, plant: int, shape: int, detail: bool) -> void:
	# Derive the second horizontal axis from the ledge orientation.
	_across = outward.cross(U).normalized()
	if _across.z < 0.:
		_across = -_across
	form = shape
	var root := _vessel(base,radius,detail)
	var bias := rng.randf_range(-0.38,0.38)
	var scale := minf(radius,0.232)*rng.randf_range(0.93,1.10)
	match plant:
		Species.BOUGAINVILLEA:
			_bougainvillea(root,outward,scale,bias,detail)
		Species.SPIDER:
			_fountain(root,outward,scale,bias,true)
		Species.ROSETTE:
			_rosette(root,outward,scale,bias)
		Species.DAISY:
			_flowers(root,outward,scale,bias,false)
		Species.LILY:
			_fountain(root,outward,scale,bias,false)
			_flowers(root,outward,scale,bias,true)
		Species.CITRUS:
			_citrus(root,outward,scale,bias)


# Only the lower ring is buried. All subsequent growth shares the joint motion.
func _root(a: Vector3, b: Vector3, width: float, tip: float, tint: Color, sway: float) -> void:
	geo.rod(a,b,width,tint,5,tip,false,Vector2(0.0,sway))


func _stalk(a: Vector3, bend: Vector3, tip: Vector3, r: float, sway: float, bark: Color) -> void:
	var previous := a
	for j in 8:
		var v := (j+1)/8.0
		var p := a.lerp(bend,v).lerp(bend.lerp(tip,v),v)
		if j == 0:
			_root(a,p,r,0.95*r,bark,sway*v)
		else:
			geo.rod(previous,p,r*(1.0-j*0.05),bark,7,r*(1.0-v*0.4),false,Vector2(sway*j/8.0,sway*v))
		previous = p


func _crown(root: Vector3, r: float) -> Vector3:
	var p := root+U*0.202*r
	_root(root,p,r*0.126,r*0.095,STEM,0)
	return p


# Long strap leaves spring from one tight crown. The pale band follows the folded rib.
func _fountain(root: Vector3, out: Vector3, r: float, bias: float, spider: bool) -> void:
	var crown := _crown(root,r)
	var count := 32 if spider else 19
	var confined := r < 0.119
	for i in count:
		var low := float(i)/count
		var angle := 2.40*i+bias
		var depth := sin(angle)
		var spread := out*(0.34+depth*0.76) + _across*cos(angle)
		if confined:
			spread = out*(0.19+0.32*depth)+_across*cos(angle)*0.83
		var reach := rng.randf_range(0.90,1.16)*(0.39+1.53*low)
		var high := lerpf(2.14,-0.12,low) if spider else lerpf(2.48,0.74,low)
		var fall := low*(1.48 if spider else 0.62)
		var width := r*rng.randf_range(0.079,0.125)
		var tint := Color("486132").lerp(Color("98a83f"),rng.randf_range(0.07,0.81))
		var right := spread.cross(U).normalized()
		var start := geo.vertices.size()
		for j in 13:
			var u := j/12.0
			var p := crown + r*(spread*reach*u*(0.61+0.39*u) + U*u*(high+fall*(2.1-2.1*u)))
			var tangent := spread*reach*(0.61+0.78*u) + U*(high+fall*(2.1-4.2*u))
			var rib := right.rotated(tangent.normalized(),u*0.64*sin(angle))
			var n := rib.cross(tangent).normalized()
			for k in range(-1,2):
				var edge := rib*k + n*absf(k)*0.37
				var point := p + edge*width*pow(maxf(0,1.0-u*u),0.60)
				geo.vertex(point,(n-rib*k*0.36).normalized(),tint.lightened(0.078*u),
						Vector2(0.5+0.5*k,u),Vector2(r*u*0.103,3 if spider else 1))
			if j:
				var a := start+3*j
				geo.quad(a-3,a,a+1,a-2)
				geo.quad(a-2,a+1,a+2,a-1)


# Fleshy glaucous leaves have a convex back and a shallow trough on the sunlit side.
func _rosette(root: Vector3, out: Vector3, r: float, bias: float) -> void:
	var crown := _crown(root,r)
	for i in 28:
		var v := float(i)/28.0
		var a := 2.39996*i+bias
		var dir := out*cos(a)+_across*sin(a)
		var reach := 1.05-0.86*v
		var blade := dir*reach + U*(0.26+0.89*v) + out*0.13
		var lateral := dir.cross(U)
		var normal := lateral.cross(blade).normalized()
		var color := Color("396557").lerp(Color("9bc5a4"),v*0.81+0.16*rng.randf())
		var first := geo.vertices.size()
		for j in 9:
			var s := j/8.0
			var root_pos := crown + r*(blade*s + U*(0.31*s*s-0.16*s))
			var half := pow(maxf(0,sin(s*PI)),0.56)*(0.257-0.131*v)*(0.77+0.55*s)
			for k in 8:
				var q := Vector2.from_angle(k*TAU/8.0)
				var h := normal*(q.y*0.317 + 0.40*q.x*q.x)
				var surface := (normal*(q.y*3.1)+lateral*q.x).normalized()
				var p := root_pos + r*half*(q.x*lateral+h)
				geo.vertex(p,surface,color,Vector2(q.x,s),Vector2(r*s*0.011,4))
			if j:
				for k in 8:
					var current := first+8*j+k
					var next := first+8*j+(k+1)%8
					geo.quad(current-8,current,next,next-8)


func _oval(center: Vector3, axis: Vector3, radius: float, depth: float, tint: Color,
		sway: float, steps: int, tag: int) -> void:
	var first := geo.vertices.size()
	var across := axis.cross(Z if absf(axis.z)<0.9 else X).normalized()
	var sides := steps*2
	for row in steps+1:
		var v := row/float(steps)
		var elevation := PI*(v-0.5)
		for j in sides:
			var radial := across.rotated(axis,j*TAU/sides)
			var normal := radial*cos(elevation)+axis*sin(elevation)
			var offset := radial*radius*cos(elevation)+axis*depth*sin(elevation)
			geo.vertex(center+offset,normal,tint,Vector2(float(j)/sides,v),Vector2(sway,tag))
			if row:
				var k := first+row*sides+j
				var n := first+row*sides+(j+1)%sides
				geo.quad(k-sides,k,n,n-sides)


func _flowers(root: Vector3, out: Vector3, r: float, bias: float, lily: bool) -> void:
	var petals := 6 if lily else 12
	var heads := 4 if lily else 8
	for i in heads:
		var angle := i*2.4+bias
		var reach := out*(0.37+0.37*sin(angle)) + _across*cos(angle)*1.16
		var high := rng.randf_range(2.23,3.16) if lily else rng.randf_range(1.16,2.31)
		var point := root + r*(reach*(0.45+i*0.081) + U*high)
		var bend := root + r*(U*high*0.59 + reach*0.29)
		var sway := r*rng.randf_range(0.095,0.20)
		_stalk(root+reach*r*0.11,bend,point,r*(0.026 if lily else 0.019),sway,Color("67732d"))
		if not lily:
			for k in range(2,6):
				var t := k*0.125
				var on_stem := (root+reach*r*0.11).lerp(bend,t).lerp(bend.lerp(point,t),t)
				var direction := out*0.25+U*0.23+_across*(0.51*sin(k*3.45+angle))
				_blade(on_stem,r*direction,U,r*0.113,_choose(GREEN),sway*t,5)
		var axis := (out*(0.74+0.26*sin(angle)) + U*(0.55+0.29*cos(angle)) + _across*sin(angle)*0.89).normalized()
		var sector := axis.cross(U).normalized().rotated(axis,angle)
		var size := r*rng.randf_range(0.39,0.55) if lily else r*rng.randf_range(0.245,0.358)
		var tint := Color("f8862d").lerp(Color("ef4a1e"),rng.randf()*0.68) if lily else Color("fff7de")
		for j in petals:
			var radial := sector.rotated(axis,TAU*j/petals)
			var side := radial.cross(axis)
			var first := geo.vertices.size()
			for row in 12:
				var v := float(row)/11.0
				var cone := v*(1.39-0.72*v*v) if lily else v*(0.36-0.29*v)
				var mid := point+size*(axis*cone+radial*v*(1.0+0.07*sin(j*2.1)))
				var half := size*pow(maxf(0,sin(PI*v)),0.44)*(0.37 if lily else 0.24)
				var n := (axis-radial*(1.39-2.16*v*v) if lily else axis).normalized()
				var dye := Color("ffc340").lerp(tint,smoothstep(0.02,0.63,v))
				for k in range(-1,2):
					var q := mid + half*(side*k+n*absf(k)*0.34)
					geo.vertex(q,(n-side*k*0.34).normalized(),dye,Vector2(k*0.5+0.5,v),
							Vector2(sway+v*size*0.031,6))
				if row:
					var a := first+3*row
					geo.quad(a-3,a,a+1,a-2)
					geo.quad(a-2,a+1,a+2,a-1)
			if lily:
				var filament := point+size*(axis*0.975+radial*0.16)
				geo.rod(point,filament,0.014*size,Color("ffdb6a"),5,-1,false,Vector2(sway,sway))
				_oval(filament,radial,size*0.032,size*0.069,Color("984519"),sway,4,7)
		if not lily:
			_oval(point+axis*size*0.059,axis,size*0.263,size*0.14,Color("f6a824"),sway,6,7)


func _citrus(root: Vector3, out: Vector3, r: float, bias: float) -> void:
	var high := r*(2.91+bias)
	for i in 7:
		var a := i*2.4+bias
		var t := 0.79+0.22*sin(a*1.2)
		var tip := root + U*high*t + r*(out*(0.57+0.55*sin(a))+_across*(cos(a)*1.33))
		var bend := root+U*high*0.59 + _across*sin(a)*r*0.65
		var sway := r*rng.randf_range(0.079,0.131)
		_stalk(root,bend,tip,0.029*r,sway,Color("6e4b2d"))
		for k in range(3,9):
			var v := k*0.125
			var at := root.lerp(bend,v).lerp(bend.lerp(tip,v),v)
			var lobes := a+2.37*k
			var dir := out*(0.25+0.49*cos(lobes))+_across*0.79*sin(lobes)+U*0.29
			_blade(at,dir*r,U+out*0.45,r*0.144,Color("296546").lightened(0.144*sin(lobes)),sway*v,6)
		_blade(tip,r*(out*0.16+U*0.48+_across*0.39*sin(a)),U+out,r*0.153,
				Color("537939"),sway,7)
		if i%4 != 0:
			var fruit := tip-U*0.22*r+out*r*0.14
			geo.rod(tip,fruit,0.018*r,STEM,6,-1.0,false,Vector2(sway,sway))
			_oval(fruit,U,r*0.214,r*0.238,Color("ff9725"),sway,15,5)
