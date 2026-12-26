extends Node3D

const Batch := preload("res://world/details/surface.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const Garden := preload("res://world/details/bougainvillea.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const OAK := Color("98592d")
const PINE := Color("d7a26a")
const IRON := Color("394549")
const IVORY := Color("fff0cc")
const TEAL := Color("177579")
const SCARLET := Color("dd4426")
const WALK := 0.055
const LANE := 0.016

var _things := Craft.new()
var _contacts := Batch.new()


func setup() -> void:
	_curbs()
	var left := Vector3(-3.45,WALK,-60.56)
	var right := Vector3(2.53,WALK,-64.18)
	_parasol(left+X*0.16-Z*0.777,1.22,SCARLET)
	_fruit_cart(left)
	_parasol(right,1.03,TEAL)
	_cafe_table(right)
	_planters()
	_bicycle(Vector3(0.66,LANE,-61.82),Vector3(-0.82,0,0.57).normalized())
	_bench(Vector3(-0.92,LANE,-66.78))
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://world/details/quay.gdshader")
	paint.set_shader_parameter("timber",preload("res://materials/wood_table_001_diff_1k.jpg"))
	paint.set_shader_parameter("timber_normal",preload("res://materials/wood_table_001_nor_gl_1k.jpg"))
	paint.set_shader_parameter("weave",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	var detail := MeshInstance3D.new()
	detail.name = "Market"
	detail.mesh = _things.bake()
	detail.material_override = paint
	add_child(detail)
	var ambient := MeshInstance3D.new()
	var falloff := ShaderMaterial.new()
	falloff.shader = preload("res://world/details/contact.gdshader")
	ambient.mesh = _contacts.bake()
	ambient.material_override = falloff
	ambient.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ambient)
	_things = null
	_contacts = null


func _planters() -> void:
	var green := Batch.new()
	var nursery := Garden.new(green)
	_populate(nursery)
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("res://world/details/balcony.gdshader")
	leaves.set_shader_parameter("clay",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	var beds := MeshInstance3D.new()
	beds.name = "Flowerpots"
	beds.mesh = green.bake()
	beds.material_override = leaves
	add_child(beds)


func _populate(nursery: Garden) -> void:
	var pots := [
		[Vector3(-3.66,WALK,-58.56),0.295,Garden.Species.LILY,Garden.Form.JADE],
		[Vector3(-3.14,WALK,-62.25),0.235,Garden.Species.SPIDER,Garden.Form.RIBBED],
		[Vector3(2.10,WALK,-65.97),0.236,Garden.Species.DAISY,Garden.Form.CLAY],
		[Vector3(2.12,WALK,-58.79),0.289,Garden.Species.CITRUS,Garden.Form.INDIGO],
		[Vector3(-3.48,WALK,-66.66),0.252,Garden.Species.ROSETTE,Garden.Form.BASIN]]
	for entry in pots:
		var p: Vector3 = entry[0]
		nursery.rng.seed = 1354 + int(-p.z*7)
		_shade(p,0.46,0.47)
		nursery.pot(p,-signf(p.x)*X,entry[1],entry[2],entry[3],true)


func _shade(p: Vector3, width: float, depth: float) -> void:
	var a := X * width
	var b := Z * depth
	var c := p + U*0.005
	_contacts.panel(c-a-b,c-a+b,c+a+b,c+a-b,Color.WHITE)


func _curbs() -> void:
	# The strip down the middle of the lane stays clear for the walk to the water.
	for x: float in [-2.65,1.56]:
		for i in 16:
			var edge := Vector3(x,0.052,-68.18 + i*1.34)
			_things.box(edge,Vector3(0.144,0.096,1.294),Color("c6b096").darkened(0.063*sin(i*2.81)))
			if i in [3,9,14]:
				var drain := edge - signf(x) * X*0.21-U*0.030
				_things.box(drain,Vector3(0.242,0.010,0.49),Color("43474b"))
				for j in 6:
					_things.box(drain+Z*(j-2.5)*0.078+U*0.01,Vector3(0.256,0.016,0.026),Color("898078"))


func _canopy(center: Vector3, radius: float, angle: float, v: float, ridge: float) -> Vector3:
	var sink := 0.40*v*v + 0.15*v + 0.055*ridge*v
	var reach := radius * v * (1.0 - 0.045 * ridge)
	return center + Vector3(cos(angle)*reach,-sink,sin(angle)*reach)


func _parasol(p: Vector3, radius: float, dye: Color) -> void:
	var top := p+U*(2.46+radius*0.19)
	_shade(p,0.48,0.49)
	_things.finish = Craft.STEEL
	_things.rod(p,top,0.028,IVORY,18)
	_things.disk(p,U,0.229,0.113,IRON)
	_things.disk(p+U*0.105,U,0.089,0.123,TEAL)
	_things.disk(top-U*0.99,U,0.053,0.102,IRON,18)
	_things.disk(top-U*0.065,U,0.105,0.079,IVORY,26)
	_things.disk(top,U,0.064,0.066,PINE,20)
	for i in 12:
		var color := IVORY if i%2 else dye
		var spoke := float(i)*TAU/12.0
		var elbow := _canopy(top,radius,spoke,0.58,0.0)-U*0.021
		_things.finish = Craft.STEEL
		_things.rod(top-U*0.93,elbow,0.011,IRON,6)
		_things.rod(elbow-U*0.015,elbow+U*0.016,0.012,IRON,8)
		_things.finish = Craft.CANVAS
		var first := _things.vertices.size()
		var seam := top+U*0.007
		for j in 11:
			var t := float(j)/10.0
			var angle := spoke+t*TAU/12.0
			var edge := sin(PI*t)
			for k in 11:
				var r := 0.021+0.979*k/10.0
				var point := _canopy(top,radius,angle,r,edge)
				var normal := (U+Vector3(cos(angle),0,sin(angle))*(0.19+0.61*r)).normalized()
				var uv := Vector2((i+t)/12.0,r)
				_things.vertex(point,normal,color,uv)
				if j and k:
					var a := first+j*11+k
					_things.quad(a-12,a-1,a,a-11)
		for k in 11:
			var next := _things.vertices[first+k]+U*0.007
			_things.rod(seam,next,0.009,IVORY,8)
			_things.rod(seam-U*0.037,next-U*0.037,0.011,IRON,6)
			seam = next
		for j in 10:
			var r0 := first + j*11+10
			var left := _things.vertices[r0]
			var right := _things.vertices[r0+11]
			var hem0 := left-U*(0.104+0.09*sin(j*PI/10.0))
			var hem1 := right-U*(0.104+0.09*sin((j+1)*PI/10.0))
			_things.panel(left,hem0,hem1,right,color.darkened(0.085))
			_things.rod(hem0,hem1,0.007,IVORY,6)
		_things.disk(seam-U*0.055,U,0.017,0.063,PINE,12)


func _fruit_cart(p: Vector3) -> void:
	_shade(p,0.85,1.08)
	_things.finish = Craft.STEEL
	var axle := p+U*0.30+Z*0.14
	_things.rod(axle-X*0.698,axle+X*0.698,0.033,IRON,12,-1.0,true)
	for sign_id: float in [-1.0,1.0]:
		var hub := axle+X*0.62*sign_id
		_shade(hub-U*0.30,0.156,0.291)
		_things.finish = Craft.TYRE
		_things.ring(hub,X,0.261,0.039,Color("222829"))
		_things.finish = Craft.STEEL
		_things.disk(hub-X*0.019,X,0.23,0.038,TEAL)
		_things.ring(hub,X,0.233,0.018,IVORY)
		_things.disk(hub-X*0.063,X,0.068,0.126,PINE)
		_things.box(axle+X*0.441*sign_id+U*0.065,Vector3(0.12,0.21,0.122),IRON)
		var caster := p+X*0.409*sign_id+Z*0.524
		_shade(caster,0.158,0.196)
		_things.finish = Craft.TYRE
		_things.ring(caster+U*0.093,X,0.072,0.021,Color("1b2529"),TAU,0.0,24)
		_things.finish = Craft.STEEL
		_things.disk(caster+U*0.093-X*0.018,X,0.058,0.036,IRON,18)
		_things.disk(caster+U*0.093-X*0.058,X,0.019,0.116,PINE,14)
		for fork: float in [-1.0,1.0]:
			_things.rod(caster+U*0.093+X*0.044*fork,caster+U*0.259+X*0.044*fork,0.018,IRON,7)
		_things.box(caster+U*0.291,Vector3(0.136,0.104,0.14),IRON)
		var rear := p+X*0.40*sign_id-Z*0.51
		_things.rod(rear,rear+U*0.39,0.036,IRON,10)
		_things.disk(rear,U,0.063,0.042,IRON,14)
		_things.rod(rear+Z*0.08+U*0.686,rear-Z*0.39+U*0.87,0.027,IRON,10)
	_things.rod(p-Z*0.9+U*0.87-X*0.437,p-Z*0.9+U*0.87+X*0.437,0.034,OAK,12,-1.0,true)
	_things.finish = Craft.ENAMEL
	_things.box(p+U*0.59,Vector3(1.11,0.54,1.26),Color("286157"))
	_things.finish = Craft.WOOD
	for j in 4:
		_things.box(p+U*(0.395+j*0.127)+Z*0.644,Vector3(1.12,0.113,0.035),PINE.darkened(0.024*j))
		for s: float in [-1.0,1.0]:
			_things.disk(p+U*(0.395+j*0.127)+Z*0.658+X*0.504*s,Z,0.015,0.014,IRON,10)
	_things.finish = Craft.STEEL
	for s: float in [-1.0,1.0]:
		var pull := p+U*0.665+X*0.116*s
		_things.rod(pull+Z*0.636,pull+Z*0.712,0.019,IRON,10)
		_things.disk(pull+Z*0.657,Z,0.038,0.012,IRON,18)
	_things.rod(p+U*0.665+Z*0.71-X*0.127,p+U*0.665+Z*0.71+X*0.127,0.021,IRON,12,-1,true)
	_things.finish = Craft.WOOD
	_things.box(p+U*0.866,Vector3(1.19,0.093,1.34),OAK)
	for z: float in [-0.554,0.0,0.57]:
		_things.box(p+U*0.985+Z*z,Vector3(1.137,0.151,0.038),PINE)
	for s: float in [-1.0,1.0]:
		_things.box(p+U*0.99+X*0.55*s,Vector3(0.041,0.16,1.133),PINE)
	for j in 4:
		for i in 5:
			var mid := p+X*((i-2)*0.209)+Z*((j-1.5)*0.269)+U*1.008
			_fruit(mid,0.097,j<2,i*3.2+j)
	for j in 2:
		for i in 4:
			var at := p+X*((i-1.5)*0.209)+Z*(j*2-1)*0.269+U*1.086
			_fruit(at,0.095,j==0,i*2.1-j)


func _fruit(mid: Vector3, radius: float, tomato: bool, phase: float) -> void:
	var hue := Color("ee341b") if tomato else Color("ff9a12")
	hue = hue.lightened(0.091*sin(phase))
	var axis := (U+0.17*Vector3(cos(phase),0,sin(phase))).normalized()
	_things.finish = Craft.TOMATO if tomato else Craft.ORANGE
	var profile := PackedVector2Array()
	for i in 19:
		var a := -PI*0.5+PI*i/18.0
		var dent := 0.18*smoothstep(0.76,1.0,sin(a)) if tomato else 0.09*smoothstep(0.92,1.0,sin(a))
		profile.append(radius*Vector2(cos(a),sin(a)-dent))
	_things.turn(mid,axis,profile,hue,28)
	var top := mid+axis*radius*(0.823 if tomato else 0.926)
	_things.rod(top-U*0.004,top+axis*0.019,0.006,Color("57721f"),6,0.003,true)
	for i in (5 if tomato else 1):
		var toward := X.rotated(U,phase+TAU*i/5.0)
		_things.leaf(top,toward*0.053+axis*0.011,0.01 if tomato else 0.018,Color("46782c"))


func _cafe_table(p: Vector3) -> void:
	_shade(p,0.55,0.57)
	_things.finish = Craft.STEEL
	_things.disk(p+U*0.711,U,0.081,0.18,IRON,20)
	for i in 4:
		var radial := X.rotated(U,i*PI/2)
		_things.rod(p+U*0.74,p+U*0.851+radial*0.314,0.016,IRON,7)
	_things.finish = Craft.WOOD
	_things.disk(p+U*0.846,U,0.452,0.061,PINE,56)
	_things.ring(p+U*0.871,U,0.452,0.012,OAK)
	_things.finish = Craft.STEEL
	_things.disk(p+U*0.904,U,0.077,0.032,IRON,20)
	for s: float in [-1.0,1.0]:
		var stool := p+Z*0.67*s-X*(0.29 if s>0 else 0.37)
		_shade(stool,0.35,0.32)
		_things.finish = Craft.STEEL
		_things.ring(stool+U*0.184,U,0.159,0.014,IRON,TAU,0.0,24)
		_things.disk(stool+U*0.419,U,0.179,0.034,IRON,24)
		for i in 3:
			var leg := X.rotated(U,i*TAU/3.0)
			_things.rod(stool+leg*0.191+U*0.017,stool+U*0.43+leg*0.122,0.019,IRON,8)
			_things.disk(stool+leg*0.191,U,0.026,0.038,Color("30241e"),8)
		_things.finish = Craft.ENAMEL
		_things.disk(stool+U*0.445,U,0.201,0.062,SCARLET)
		var cup := p-X*0.151+Z*0.219*s+U*0.906
		_things.disk(cup,U,0.079,0.017,IVORY,24)
		_things.rod(cup+U*0.013,cup+U*0.107,0.036,IVORY,24,0.056,true)
		_things.disk(cup+U*0.106,U,0.047,0.003,Color("833e20"),24)
		_things.ring(cup+U*0.064+X*0.051,Z,0.026,0.006,IVORY,TAU,0.0,14)


func _bench(p: Vector3) -> void:
	_shade(p,1.08,0.50)
	_things.finish = Craft.STEEL
	for s: float in [-1.0,1.0]:
		var base := p+X*0.656*s
		_things.rod(base-Z*0.238+U*0.015,base+U*0.46-Z*0.153,0.041,IRON,10)
		_things.rod(base+Z*0.146+U*0.015,base+U*0.97+Z*0.34,0.043,IRON,10)
		_things.box(base+U*0.425,Vector3(0.086,0.064,0.514),IRON)
		for z: float in [-0.238,0.146]:
			_things.disk(base+Z*z,U,0.073,0.031,IRON,12)
	_things.finish = Craft.WOOD
	for j in 4:
		_things.box(p+U*0.489+Z*((j-1.5)*0.132),Vector3(1.78,0.067,0.113),OAK.lightened(j*0.034))
	for j in 3:
		var slat := p+U*(0.667+j*0.137)+Z*(0.243+j*0.028)
		_things.box(slat,Vector3(1.78,0.090,0.044),PINE.darkened(j*0.049))
		for s: float in [-1.0,1.0]:
			_things.disk(slat+X*0.656*s-Z*0.025,Z,0.016,0.006,IRON,10)
	var hat := p+U*0.523-X*0.454-Z*0.057
	_things.finish = Craft.STRAW
	_things.turn(hat,U,PackedVector2Array([Vector2(0,0),Vector2(0.21,0),Vector2(0.235,0.013),
		Vector2(0.224,0.021),Vector2(0.144,0.027),Vector2(0.121,0.138),Vector2(0.099,0.154),
		Vector2(0,0.156)]),IVORY)
	_things.rod(hat+U*0.043,hat+U*0.083,0.145,SCARLET,40,0.135)


func _bicycle(p: Vector3, heading: Vector3) -> void:
	_shade(p,1.03,0.58)
	var axis := heading.cross(U)
	var wheel := p+U*0.355
	var front := wheel+heading*0.541
	var rear := wheel-heading*0.541
	for hub: Vector3 in [front,rear]:
		_shade(hub-U*0.355,0.156,0.134)
		_things.finish = Craft.TYRE
		_things.ring(hub,axis,0.328,0.027,Color("1e2325"),TAU,0,64)
		_things.finish = Craft.STEEL
		_things.ring(hub,axis,0.302,0.012,IVORY)
		for i in 20:
			var rim := hub+heading.rotated(axis,i*TAU/20.0)*0.301
			var nipple := hub+axis*(0.035 if i%2 else -0.035)
			_things.rod(nipple,rim,0.0038,Color("a8b6b5"),4)
		_things.disk(hub-axis*0.052,axis,0.039,0.104,IRON,16)
		_things.ring(hub,axis,0.378,0.014,TEAL,2.49,-1.23,28)
		for angle: float in [-1.19,1.19]:
			_things.rod(hub-axis*0.043,hub+U.rotated(axis,angle)*0.377,0.0078,IRON,5)
	var seat := wheel-heading*0.21+U*0.47
	var stem := front-heading*0.136+U*0.51
	var crank := wheel-heading*0.08-U*0.075
	for point: Vector3 in [rear,seat,stem]:
		_things.rod(crank,point,0.022,TEAL,12)
	_things.rod(seat,stem,0.025,TEAL,12)
	for s: float in [-1.0,1.0]:
		_things.rod(rear+axis*s*0.044,seat,0.015,TEAL,10)
		_things.rod(front+axis*s*0.044,stem,0.017,TEAL,10)
		var arm := crank+axis*0.077*s
		var pedal := arm+(U*0.119+heading*0.057)*s
		_things.rod(arm,pedal,0.017,IRON,8)
		_things.rod(pedal,pedal+axis*0.127*s,0.022,Color("6b482c"),8,-1.0,true)
	_things.disk(crank-axis*0.073,axis,0.087,0.146,IRON,24)
	_things.ring(crank-axis*0.079,axis,0.068,0.008,IVORY,TAU,0,20)
	for s: float in [-1.0,1.0]:
		_things.rod(crank-axis*0.067+U*0.076*s,rear-axis*0.048+U*0.032*s,0.009,IRON,6)
	# A sprung support on the camera side has its own flat rubber shoe.
	var kick := p-axis*0.251-heading*0.263
	_things.rod(crank-axis*0.049,kick+U*0.014,0.019,IRON,8)
	_things.disk(kick,U,0.043,0.033,IRON,12)
	_shade(kick,0.125,0.12)
	_things.rod(stem,stem+U*0.177,0.021,IRON,10)
	var bar := stem+U*0.173
	for s: float in [-1.0,1.0]:
		var elbow := bar+axis*s*0.17
		_things.rod(bar,elbow,0.018,IRON,10)
		_things.rod(elbow,elbow-heading*0.11+axis*0.091*s,0.025,OAK,10,-1.0,true)
	_things.disk(bar-axis*0.112,U,0.037,0.045,IVORY,14)
	_things.rod(seat,seat+U*0.12,0.022,IRON,10)
	var rack := rear+U*0.42
	for s: float in [-1.0,1.0]:
		var rail := rack+axis*s*0.106
		_things.rod(rail+heading*0.19,rail-heading*0.218,0.015,IRON,8)
		_things.rod(rail-heading*0.14,rear+axis*0.044*s,0.013,IRON,8)
		_things.rod(rail+heading*0.19,seat-U*0.059,0.011,IRON,8)
	for i in 5:
		var support := rack+heading*(i*0.09-0.194)
		_things.rod(support-axis*0.11,support+axis*0.11,0.012,IRON,8)
	_things.disk(rack-heading*0.185,-heading,0.042,0.021,SCARLET,16)
	_things.finish = Craft.TYRE
	_things.turn(seat+U*0.12,heading,PackedVector2Array([Vector2(0,-0.13),
		Vector2(0.059,-0.113),Vector2(0.071,-0.07),Vector2(0.055,0.01),
		Vector2(0.034,0.109),Vector2(0,0.118)]),Color("6f3c21"),22)
	var basket := front+heading*0.105+U*0.417
	_things.finish = Craft.STEEL
	_things.rod(basket,stem,0.014,IRON,8)
	for s: float in [-1.0,1.0]:
		_things.rod(basket+axis*0.107*s,front+axis*0.043*s,0.012,IRON,7)
	_things.rod(front-axis*0.06,front+axis*0.06,0.018,IRON,8)
	_things.finish = Craft.WICKER
	_things.turn(basket,U,PackedVector2Array([Vector2(0,0),Vector2(0.116,0),
		Vector2(0.138,0.021),Vector2(0.186,0.223),Vector2(0.176,0.223),
		Vector2(0.122,0.029),Vector2(0,0.029)]),PINE)
	_things.ring(basket+U*0.22,U,0.181,0.013,OAK)
	for i in 12:
		var dir := X.rotated(U,TAU*i/12.0)
		_things.rod(basket+dir*0.129+U*0.01,basket+dir*0.185+U*0.221,0.005,OAK,5)
