extends Node3D
## The cut of each pattern is measured in metres along the clothesline.
## The shader bends only perpendicular to this axis. Adjacent garments keep
## their clearance even at the crest of a gust.
const IRON := Color("364c53")
const Houses := preload("res://world/architecture/houses.gd")
const Batch := preload("res://world/details/surface.gd")
const Fittings := preload("res://world/details/quay_mesh.gd")
const UP := Vector3.UP
const OAK := Color("c68e54")
const WOOD := Color("dfa661")
const STEEL := Color("54403a")
const STRAW := Color("d7ad79")
const CREAM := Color("f9eee3")
const WIRE := Color("544638")
const CUT := preload("res://world/jersey.gdshader")
enum { SINGLET, SHIRT, LINEN, STRIPE, CHECK, PANTS }

var _material := ShaderMaterial.new()
var _fittings := Fittings.new()
var _fabric := Batch.new()
var _start: Vector3
var _span: Vector3
var _width: float
var _sag: float
var _out: Vector3
var _last_end: float
var _close: bool
var clearance := INF
var garments := 0
var _grip := Vector3.ZERO
var near_clothes: AABB


func setup() -> void:
	# A steel eyebolt anchored to the balcony and a masonry fixing opposite it.
	var post := Vector3(-4.27,9.561,-1.49)
	var first := Vector3(-4.13,9.31,-1.26)
	var last := Vector3(4.16,6.545,-4.06)
	_plate(post,Vector3.RIGHT,0.148)
	_fittings.rod(post,first,0.023,IRON,18,-1,true)
	_fittings.disk(first-0.026*UP,UP,0.03,0.052,STEEL,20)
	_bolt(last,1.0)
	_line(first,last,0.21,true)
	_garment(0.29,0.96,1.08,SINGLET,Color("f8eedf"))
	_garment(1.333,0.822,0.792,SHIRT,Color("fff7ed"))
	_grip = _along(1.744)-UP*.218+_out*.036
	_garment(2.25,0.52,0.414,SHIRT,Color("c2402a"))
	# Include both panels and their travel towards the camera in a gust.
	near_clothes = AABB(_along(.29),Vector3.ZERO).expand(_along(_last_end))
	near_clothes.position -= Vector3(.17,1.08,.28)
	near_clothes.size += Vector3(.53,1.14,1.2)

	# Each distant line has its own wall lugs. Endpoints are on masonry piers,
	# clear of window leaves, planters, the moving camera and the roofline.
	_cross(-30.41,10.73,-23.70,9.88,0.58,[
		[0.10,0.47,0.53,SHIRT,"d58b43"],[0.18,0.59,0.95,STRIPE,"a1bdcc"],
		[0.26,0.74,0.64,SHIRT,"f6f0db"],[0.37,0.69,0.91,LINEN,"e3edf0"],
		[0.47,0.54,0.46,SHIRT,"c9583f"],[0.56,0.84,0.71,STRIPE,"f4ead4"],
		[0.68,0.58,0.89,PANTS,"446686"],[0.77,0.60,0.60,CHECK,"f6ebdc"],
		[0.86,0.65,0.68,SHIRT,"b4c8db"]])
	_cross(-44.6,8.18,-40.16,7.76,0.68,[
		[0.10,0.89,0.61,STRIPE,"fff2e0"],[0.22,0.57,0.49,SHIRT,"edb574"],
		[0.31,0.84,0.91,LINEN,"ece5d7"],[0.43,0.55,0.61,PANTS,"62778e"],
		[0.76,0.84,0.69,SHIRT,"efebdf"]])
	# The west-side bamboo spar has a diagonal stay and two wall shoes.
	var tip := Vector3(-2.49,7.83,-18.04)
	var pivot := Vector3(-4.87,7.83,-18.04)
	_fittings.rod(pivot,tip+Vector3.RIGHT*0.12,0.044,Color("bf8751"),12,-1.0,true)
	_fittings.rod(pivot-UP*0.82,tip-Vector3.RIGHT*0.30,0.024,IRON,8)
	for x in [0.0,0.43,0.93,1.42,1.92,2.36]:
		var pos: Vector3 = pivot+Vector3.RIGHT*x
		_fittings.rod(pos,pos+Vector3.RIGHT*0.027,0.049,OAK,12)
	_bolt(pivot,-1)
	_bolt(pivot-UP*0.82,-1)
	var origin := Vector3(-4.96,7.04,-13.52)
	_bolt(origin,-1)
	_line(origin,tip,0.33,false)
	_garment(0.57,0.63,0.76,LINEN,Color("c0d4db"))
	_garment(1.42,0.92,0.82,SHIRT,CREAM)
	_garment(2.57,0.71,1.07,CHECK,CREAM)
	_garment(3.50,0.49,0.51,SHIRT,Color("a34231"))
	_garment(4.22,0.53,0.67,PANTS,Color("435779"))
	_service_drop()
	for batch in [_fabric,_fittings]:
		var group := MeshInstance3D.new()
		group.mesh = batch.bake()
		if batch == _fabric:
			_material.shader = CUT
			_material.set_shader_parameter("loops",preload("res://materials/cotton_jersey_diff_1k.jpg"))
			_material.set_shader_parameter("weave",preload("res://materials/cotton_jersey_nor_gl_1k.jpg"))
			# Thin backlit cotton transmits light through both layers. Prevent
			# the reverse side from shadowing the front at sub-centimetre folds.
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.material_override = _material
		else:
			var coat := ShaderMaterial.new()
			coat.shader = preload("res://world/clothespin.gdshader")
			coat.set_shader_parameter("oak",preload("res://materials/wood_table_001_diff_1k.jpg"))
			coat.set_shader_parameter("wood_normal",preload("res://materials/wood_table_001_nor_gl_1k.jpg"))
			group.material_override = coat
		add_child(group)
	_fittings = null
	_fabric = null


func _plate(at: Vector3, out: Vector3, height: float) -> void:
	# Bed the plate a few millimetres into the actual face of the masonry.
	_fittings.box(at+out*.011,Vector3(.032,height,.128),IRON)
	for s: float in [-1,1]:
		var stud := at + out*.026 + UP*s*(height*.5-.031)
		_fittings.disk(stud,out,.021,.007,Color("25373b"),20)
		_fittings.rod(stud+out*.006,stud+out*.02,.014,Color("92785a"),6,-1,true)


func _wall_x(z: float, side: float) -> float:
	var bay := floori(-z/Houses.PITCH)
	return -5.2 + Houses.WEST[bay] if side < 0 else 3.8 - Houses.EAST[bay]


func _bolt(location: Vector3, sign_x: float) -> void:
	var foot := Vector3(_wall_x(location.z,sign_x),location.y,location.z)
	var out := Vector3.LEFT * sign_x
	var length := (location-foot).dot(out)
	assert(length > .04)
	_plate(foot,out,.192)
	_fittings.rod(foot,location,.026,IRON,20,-1,true)
	_fittings.disk(location-.048*out,out,.033,.065,IRON,24)
	if length > .25:
		var heel := foot - UP*clampf(.6*length,.295,.485)
		_plate(heel,out,.144)
		_fittings.rod(heel,location-.046*out,.018,IRON,16,-1,true)


func _service_drop() -> void:
	# Each bracket is on an exposed pier below the eaves. Keep the two
	# insulators coaxial with the slope of the sagging cable at the clamps.
	var a := Vector3(_wall_x(-52.33,-1)+.46,12.15,-52.33)
	var b := Vector3(_wall_x(-49.02,1)-.51,12.24,-49.02)
	var sag := .64
	_bolt(a,-1)
	_bolt(b,1)
	_line(a,b,sag,false,WIRE)
	for side: int in [-1,1]:
		var p := a if side < 0 else b
		var slope := (-side*(b-a)-4.*sag*UP).normalized()
		_fittings.rod(p-.012*slope,p+.235*slope,.019,IRON,24,-1,true)
		_fittings.finish = Fittings.ENAMEL
		_fittings.turn(p,slope,PackedVector2Array([
			Vector2(.017,.035),Vector2(.035,.038),Vector2(.04,.044),
			Vector2(.04,.061),Vector2(.032,.068),Vector2(.031,.073),
			Vector2(.059,.082),Vector2(.062,.09),Vector2(.059,.097),
			Vector2(.033,.109),Vector2(.032,.118),Vector2(.058,.128),
			Vector2(.059,.136),Vector2(.054,.142),Vector2(.029,.155),
			Vector2(.028,.165),Vector2(.016,.168)]),Color("b6c5b6"))
		_fittings.finish = Fittings.WOOD
		for d: float in [.012,.171,.212]:
			_fittings.disk(p+slope*d,slope,.026,.018,Color("896e50"),24)
		# Short drip loop from the cable grip to the ceramic wall bushing.
		var out := Vector3.LEFT*side
		var foot := p+Vector3(0,-.48,.144*side)
		foot.x = _wall_x(p.z,side)
		_fittings.disk(foot,out,.062,.054,IRON)
		_fittings.disk(foot+.05*out,out,.04,.045,Color("adac91"))
		var start := p+slope*.20
		var last := start
		for i in range(1,37):
			var point := start.bezier_interpolate(start-.88*UP+.13*slope,
				foot+.32*out-.34*UP,foot+.074*out,i/36.)
			_fittings.rod(last,point,.011,WIRE,12)
			last = point


func _cross(z0: float, y0: float, z1: float, y1: float, sag: float, items: Array) -> void:
	var west := Vector3(-4.17,y0,z0)
	var east := Vector3(2.85,y1,z1)
	_bolt(west,-1)
	_bolt(east,1)
	_line(west,east,sag,false)
	for item in items:
		_garment(item[0]*_width,item[1],item[2],item[3],Color(item[4]))


func _along(q: float) -> Vector3:
	var f := q/_width
	return _start+f*_span-UP*(4.0*_sag*f*(1.0-f))


func _line(a: Vector3,b: Vector3,sag: float,hero: bool,cord := STRAW) -> void:
	_start = a
	_span = b-a
	_width = (_span*Vector3(1,0,1)).length()
	_out = UP.cross(_span).normalized()
	if _out.z < 0:
		_out = -_out
	_sag = sag
	_last_end = 0.0
	_close = hero
	var steps := 96 if hero or cord == WIRE else 60
	for i in steps:
		var q1 := i*_width/steps
		var q2 := (i+1)*_width/steps
		_fittings.rod(_along(q1),_along(q2),0.011 if hero else 0.012,cord,8)
	if hero:
		# Braided flax is most visible against the window shadows.
		for j in 3:
			var previous := _along(0)
			for k in range(1,581):
				var travel := k*3.94/580.0
				var twist := travel*93.0 + j*TAU/3
				var strand := _along(travel) + (UP*cos(twist)+_out*sin(twist))*.009
				_fittings.rod(previous,strand,.00345,Color("d39c5d") if j==0 else Color("ffda97"),6)
				previous = strand


func _pin(q: float) -> void:
	var p := _along(q)
	var across := (_span * Vector3(1,0,1)).normalized()
	var shaft := (UP+0.21*across).normalized()
	if not _close:
		_fittings.rod(p-shaft*0.04,p+shaft*0.067,0.018,WOOD,5,0.014,true)
		return
	# Two carved jaws clasp either face of the cloth. A coil joins the jaws.
	for side: float in [1,-1]:
		var normal := side*_out
		var joint := p+0.016*normal + 0.013*shaft
		var handle := joint+shaft*0.063+normal*0.007
		_fittings.rod(p-shaft*0.040+0.009*normal,joint,0.013,WOOD,4,0.014,true)
		_fittings.rod(joint,handle,0.014,OAK,4,0.012,true)
		_fittings.rod(joint+0.011*normal,handle+0.008*normal,0.0022,Color("ffd59e"),5)
		_fittings.rod(joint+0.015*normal,joint+0.036*shaft+0.017*normal,0.002,STEEL,5)
	var axle := p + shaft*0.022
	for w in range(-2,3):
		var node := axle+across*w*0.0045
		_fittings.rod(node,node+0.004*across,0.011,STEEL,8,-1.0,true)


func _garment(q: float, width: float, length_m: float, cut: int, dye: Color) -> void:
	# Every vertex stays inside [q,q+width] when projected on the line's horizontal axis.
	clearance = minf(clearance,minf(q-_last_end,_width-q-width))
	_last_end = q+width
	garments += 1
	var shirt := cut == SHIRT
	var tank := cut == SINGLET
	var trousers := cut == PANTS
	var peg := 0.226 if shirt else (0.171 if tank else 0.063)
	for f in [peg,1.0-peg]:
		_pin(q+width*f)
	var slices := 98 if _close else 46
	var steps := 100 if _close else 48
	var layers := 2 if shirt or tank else 1
	var phase := sin(_start.z*3.2+q*2.71)
	for layer in layers:
		var front := 1.0 if layer==0 else -1.0
		var first := _fabric.vertices.size()
		for row in steps+1:
			var v := float(row)/steps
			var span := 1.0
			var underarm := 0.0
			if shirt:
				span = 0.55+0.445*sin(clampf(v/0.173,0,1)*PI*0.5)-0.08*smoothstep(.174,.295,v)-0.259*smoothstep(0.29,0.351,v)
				underarm = smoothstep(0.145,0.32,v)*(1.0-smoothstep(0.32,0.53,v))
				span += 0.037*smoothstep(0.34,1.0,v)
			for j in slices+1:
				var u := float(j)/slices
				var h := absf(2*u-1)
				var drop := v
				var seam_v := v
				if shirt:
					var neck := sqrt(maxf(0,1-pow(h/0.51,2.0)))
					# Finish the neck shaping before the sleeves taper inwards.
					var opening := (.079+.057*front)*neck
					drop += (1.-smoothstep(.0,.289,v))*opening
					# Space buttons along the actual length of the placket.
					seam_v = lerpf((drop-opening)/(1.-opening),v,smoothstep(.06,.21,h))
					drop += 0.022*h*underarm
				elif tank:
					var neck := pow(maxf(0,1-pow(h/0.69,2.0)),0.56)
					var arm := smoothstep(.863,1.,h)
					# Flare the side seam at its actual height around the armhole.
					drop += (1.-v)*arm*.37
					span = .78+.176*smoothstep(.0,.47,drop)
					drop += (1.-v)*neck*(.167+.071*front)
				else:
					drop += (1.0-v)*(0.023*sin(PI*u)-0.004)
				var along := q+width*(0.5+(u-0.5)*span)
				drop += v*v*0.023*sin(6.2*u+phase)
				if trousers:
					along += signf(u-0.5)*0.023*width*v*(1.0-h)
				var root := _along(along)
				var tension := minf(1.0,drop*3.5)
				var ripple := sin(u*18.5+3.1*v+phase)+0.22*sin(38*u-4.0*v+2.9*phase)
				var from_center := along-q-0.5*width
				var at_pin := sqrt(from_center*from_center+.00036)-width*(0.5-peg)
				# Keep the folds wider than the spacing of the shoulder vertices.
				var gathered := sin(13.*atan2(at_pin,.105+drop*length_m))*exp(-5.*drop)
				gathered *= 1.-smoothstep(.078,.24,absf(at_pin))
				var belly := 0.061*sin(PI*u) + 0.004
				var neck_face := exp(-37.0*v)
				var depth := tension*(0.020*ripple+0.017*gathered+front*belly)
				depth += front*(0.0032*neck_face + .0035*exp(-180.0*absf(v-.032)))
				var pos := root-UP*drop*length_m+_out*width*depth
				# Real double-folded hems and a ribbed trim at the neck.
				if shirt or tank:
					var lip := exp(-pow((v-.030)*99.0,2.0))+0.69*exp(-pow((v-.969)*112.0,2.0))
					pos += front*_out*tension*.0032*lip
				var movement := maxf(0.0,drop)*minf(length_m,1.0)
				# Encode the garment ordinal in the integer part, keeping the
				# same value across both panels and both pins.
				var response := Vector2(movement,8.*garments+cut+front*0.12+1.0)
				var pigment := Color(dye,0.5+0.5*_out.x)
				_fabric.vertex(pos,_out,pigment,Vector2(u,seam_v),response)
				if j>0 and row>0 and not (trousers and row>6 and j in [slices/2,slices/2+1]):
					var k := _fabric.vertices.size()-1
					_fabric.quad(k-slices-2,k-1,k,k-slices-1)
		# A continuous normal for the gathered folds. The axes are evaluated
		# on each layer separately, so the two lips of the collar stay distinct.
		var row_size := slices + 1
		for j in range(0,steps+1):
			for i in range(0,slices+1):
				var index := first + j*row_size+i
				var du := _fabric.vertices[index+int(i<slices)]-_fabric.vertices[index-int(i>0)]
				var dv := _fabric.vertices[index+row_size*int(j<steps)]-_fabric.vertices[index-row_size*int(j>0)]
				var normal: Vector3 = dv.cross(du).normalized()
				_fabric.normals[index] = normal if normal.dot(_out) > 0.0 else -normal


func pose(t: float, strength: float) -> void:
	_material.set_shader_parameter("air",Vector2(t,strength))



func print_water(shoal: Texture2D) -> void:
	_material.set_shader_parameter("swimmers",shoal)


func frame(size: Vector2) -> void:
	_material.set_shader_parameter("frame",size)


func grip() -> Vector3:
	return _grip


func relay(age: float, strength: float) -> void:
	_material.set_shader_parameter("relay",Vector2(age,strength))


func take(force: float, full: bool) -> void:
	_material.set_shader_parameter("pinch",Vector2(force,float(full)))


func light_from_below(sweep: float, force: float) -> void:
	_material.set_shader_parameter("undertow",Vector2(sweep,force))
