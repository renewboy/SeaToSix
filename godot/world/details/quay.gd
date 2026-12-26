extends Node3D

const Batch := preload("res://world/details/surface.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const OAK := Color("ab633d")
const PINE := Color("d19560")
const IRON := Color("36494b")
const IVORY := Color("f6dfb0")
const TEAL := Color("228b82")
const SCARLET := Color("dd4b33")

var _things := Batch.new()
var _contacts := Batch.new()


func setup() -> void:
	_curbs()
	var left := Vector3(-3.02,0.055,-60.12)
	_parasol(left,1.31,SCARLET)
	_fruit_cart(left+Z*0.14)
	_planter(left-X*0.61+Z*1.74,0.92)
	_planter(left+X*0.11-Z*1.69,1.04)
	var right := Vector3(2.48,0.055,-64.18)
	_parasol(right,1.03,TEAL)
	_cafe_table(right)
	_planter(right-X*0.62-Z*1.72,0.83)
	_planter(Vector3(2.09,0.055,-58.82),1.25)
	_planter(Vector3(-3.35,0.055,-66.39),0.96)
	_bicycle(Vector3(0.81,0.016,-61.82),Vector3(-0.82,0,0.57).normalized())
	_bench(Vector3(-0.92,0.016,-66.78))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.89
	var detail := MeshInstance3D.new()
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
	var top := p+U*(2.48+radius*0.19)
	_shade(p,0.65,0.85)
	_things.rod(p,top,0.034,IVORY,8)
	_things.rod(p,p+U*0.13,0.236,IRON,12,0.176,true)
	_things.rod(top,top+U*0.091,0.074,PINE,8,0.031,true)
	for i in 12:
		var color := IVORY if i%2 else dye
		var spoke := float(i)*TAU/12.0
		var tip := _canopy(top,radius,spoke,1.0,0.0)
		_things.rod(top-U*0.96,tip,0.012,IRON,4)
		for j in 4:
			var a := float(j)/4.0
			var b := float(j+1)/4.0
			var u := spoke + a*TAU/12.0
			var v := spoke + b*TAU/12.0
			var c := sin(a*PI)
			var d := sin(b*PI)
			var left := _canopy(top,radius,u,0.014,c)
			var right := _canopy(top,radius,v,0.014,d)
			for k in 5:
				var r := (k+1)*0.2
				var l := _canopy(top,radius,u,r,c)
				var h := _canopy(top,radius,v,r,d)
				_things.panel(left,l,h,right,color.lightened(0.078*(1.0-r)))
				left = l
				right = h
			var hem0 := left-U*(0.109+c*0.094)
			var hem1 := right-U*(0.109+d*0.094)
			_things.panel(left,hem0,hem1,right,color.darkened(0.095))
			_things.rod(hem0,hem1,0.011,IVORY,4)


func _fruit_cart(p: Vector3) -> void:
	_shade(p,0.92,1.14)
	_things.box(p+U*0.58,Vector3(1.13,0.55,1.26),Color("2c7167"))
	for sign_id: float in [-1.0,1.0]:
		var hub := p+X*0.61*sign_id+U*0.29
		_things.rod(hub-X*0.046,hub+X*0.046,0.29,IRON,14,-1.0,true)
		_things.rod(hub-X*0.05,hub+X*0.05,0.224,PINE,14,-1.0,true)
		_things.rod(hub-X*0.06,hub+X*0.06,0.078,IRON,8,-1.0,true)
	for j in 4:
		_things.box(p+U*(0.39+j*0.129)+Z*0.644,Vector3(1.15,0.088,0.037),PINE)
	_things.box(p+U*0.86,Vector3(1.24,0.085,1.34),OAK)
	for z: float in [-0.58,0.0,0.58]:
		_things.box(p+U*0.98+Z*z,Vector3(1.24,0.16,0.038),PINE)
	for i in 5:
		for j in 4:
			var mid := p + X*((i-2)*0.226) + Z*((j-1.5)*0.30) + U*0.97
			var hue := Color("789737") if j < 2 else Color("ffa330")
			hue = hue.lightened(0.148*sin(i*2.1+j))
			_things.rod(mid-U*0.067,mid+U*0.064,0.105,hue,7,0.116)
			_things.rod(mid+U*0.064,mid+U*0.144,0.116,hue.lightened(0.09),7,0.052,true)


func _cafe_table(p: Vector3) -> void:
	_things.rod(p+U*0.84,p+U*0.91,0.46,PINE,14,-1.0,true)
	for sign_id: float in [-1.0,1.0]:
		var stool := p+Z*0.67*sign_id-X*0.28
		_shade(stool,0.32,0.38)
		_things.rod(stool+U*0.42,stool+U*0.49,0.193,SCARLET,9,-1.0,true)
		for i in 3:
			var leg := X.rotated(U,i*TAU/3.0)
			_things.rod(stool+leg*0.176,stool+U*0.42+leg*0.116,0.027,IRON,5)


func _bench(p: Vector3) -> void:
	_shade(p,1.08,0.50)
	for sign_id: float in [-1.0,1.0]:
		var base := p + X*0.656*sign_id
		_things.rod(base-Z*0.238,base+U*0.46-Z*0.153,0.046,IRON,6)
		_things.rod(base+Z*0.146,base+U*0.97+Z*0.34,0.045,IRON,6)
		_things.box(base+U*0.425,Vector3(0.086,0.064,0.514),IRON)
	for j in 4:
		_things.box(p+U*0.489+Z*((j-1.5)*0.132),Vector3(1.78,0.067,0.113),OAK.lightened(j*0.034))
	for j in 3:
		_things.box(p+U*(0.667+j*0.137)+Z*(0.243+j*0.028),Vector3(1.78,0.090,0.044),PINE.darkened(j*0.049))
	# A straw hat left on the seat.
	var hat := p+U*0.526-X*0.454-Z*0.057
	_things.rod(hat,hat+U*0.024,0.24,IVORY,14,-1.0,true)
	_things.rod(hat,hat+U*0.153,0.142,Color("e9ab58"),12,0.10,true)
	_things.rod(hat+U*0.043,hat+U*0.083,0.141,SCARLET,12,0.13)


func _bicycle(p: Vector3, heading: Vector3) -> void:
	_shade(p,1.03,0.58)
	var axis := heading.cross(U)
	var wheel := p + U*0.352
	var front := wheel+heading*0.541
	var rear := wheel-heading*0.541
	for hub: Vector3 in [front,rear]:
		for i in 24:
			var a := heading.rotated(axis,i*TAU/24.0)
			var b := heading.rotated(axis,(i+1)*TAU/24.0)
			_things.rod(hub+a*0.33,hub+b*0.33,0.027,Color("212e31"),5)
			_things.rod(hub+a*0.297,hub+b*0.297,0.012,IVORY,4)
			if i % 2 == 0:
				_things.rod(hub,hub+a*0.299,0.006,Color("8c9b99"),3)
		_things.rod(hub-axis*0.048,hub+axis*0.048,0.046,IRON,6,-1.0,true)
	var seat := wheel - heading*0.21 + U*0.47
	var stem := front - heading*0.136 + U*0.51
	var crank := wheel-heading*0.08-U*0.075
	for target: Vector3 in [rear,seat,stem]:
		_things.rod(crank,target,0.03,TEAL,6)
	_things.rod(rear,seat,0.023,TEAL,6)
	_things.rod(seat,stem,0.024,TEAL,6)
	_things.rod(front,stem+U*0.16,0.024,TEAL,6)
	_things.rod(crank-axis*0.038,crank+axis*0.038,0.099,IRON,7,-1.0,true)
	_things.rod(crank,crank+axis*0.26-U*0.274,0.014,IRON,4)
	_things.rod(stem+U*0.15-axis*0.255,stem+U*0.15+axis*0.255,0.025,IRON,6)
	_things.rod(seat,seat+U*0.12,0.025,IRON,6)
	_things.rod(seat+U*0.12-heading*0.129,seat+U*0.12+heading*0.113,0.066,Color("683c2c"),7,0.042,true)
	var basket := front+heading*0.068+U*0.375
	_things.rod(basket,basket+U*0.234,0.13,PINE,9,0.181,true)
	_things.rod(basket+U*0.214,basket+U*0.249,0.199,OAK,9,-1.0,true)


func _planter(p: Vector3, scale_factor: float) -> void:
	_shade(p,0.471,0.554)
	var soil := p + U*0.43*scale_factor
	_things.rod(p,soil,0.215*scale_factor,Color("b66441"),10,0.295*scale_factor)
	_things.rod(soil-U*0.086,soil,0.323*scale_factor,PINE,10,-1.0,true)
	for i in 16:
		var axis := X.rotated(U,2.4*i+p.z)
		var side := axis.cross(U)
		var mid := soil + (U*(0.28+0.12*sin(i))+axis*0.245)*scale_factor
		var tip := mid + (U*(0.16+0.239*sin(i*3.7)) + axis*0.197)*scale_factor
		var hue := Color("567541").lerp(Color("8b9b3c"),0.47+0.42*sin(i*2.37))
		var a := mid+side*0.106
		var b := mid-side*0.106
		_things.panel(soil,a,tip,b,hue)
		if i%3 == 0:
			_things.rod(soil,tip+U*0.126,0.014,Color("41613b"),4)
			_things.rod(tip+U*0.084,tip+U*0.211,0.048,Color("ed6071"),6,0.106,true)
