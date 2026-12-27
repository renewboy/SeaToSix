extends Node3D
## The two cut pieces have common shoulder and side seams. At the collar,
## cuffs and hem the lips separate to leave a real opening around the swimmer.
const Batch := preload("res://world/details/surface.gd")
const COTTON := preload("res://cloth/shirt.gdshader")
const CENTRE := Vector2(1290,385)
const CUFF := CENTRE+Vector2(-264,133)
const COLLAR := CENTRE+Vector2(0,41)
const DEPTH := 5.1
const WIDTH := 104
const ROWS := 112
const SAMPLES := 33
var blouse := Node3D.new()
var animal := MeshInstance3D.new()
var skin := ShaderMaterial.new()
var cotton := ShaderMaterial.new()
var path := Curve2D.new()
var samples := PackedVector4Array()
var progress := 0.
var snout := Vector2.ZERO
var lift := 0.
var _power := -1.
var _reach := -2.


func setup() -> void:
	add_child(blouse)
	cotton.shader = COTTON
	cotton.set_shader_parameter("fabric",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	cotton.set_shader_parameter("weave",preload("res://materials/cotton_jersey_nor_gl_1k.jpg"))
	for side: int in [-1,1]:
		var panel := MeshInstance3D.new()
		panel.mesh = _panel(side)
		panel.material_override = cotton
		panel.sorting_offset = side*2.
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blouse.add_child(panel)
	animal.mesh = preload("res://cast/humpback.res")
	skin.shader = preload("res://cast/skin.gdshader")
	skin.set_shader_parameter("pigment",preload("res://cast/grain.res"))
	skin.set_shader_parameter("threaded",true)
	animal.material_override = skin
	animal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animal.custom_aabb = AABB(Vector3(-6,-12,-1),Vector3(26,14,14))
	samples.resize(SAMPLES)
	animal.position.z = DEPTH
	add_child(animal)
	animal.hide()
	blouse.hide()


func _panel(side: int) -> ArrayMesh:
	var geo := Batch.new()
	for row in ROWS+1:
		var v := float(row)/ROWS
		var half_width := 142.+122.*smoothstep(0.,.13,v)-119.*smoothstep(.437,.532,v)+13.*smoothstep(.55,1.,v)
		for col in WIDTH+1:
			var u := float(col)/WIDTH
			var r := 2.*u-1.
			var x := r*half_width
			var neck := sqrt(maxf(0.,1.-pow(x/73.,2.)))
			var cuff := sqrt(maxf(0.,1.-pow((v-.293)/.165,2.)))
			var y := 451.*v+neck*(46.+37.*side)*(1.-smoothstep(.0,.44,v))
			y += pow(absf(r),2.)*smoothstep(.0,.15,v)*(1.-smoothstep(.36,.5,v))*13.
			y -= pow(absf(r),2.)*smoothstep(.39,.46,v)*(1.-smoothstep(.46,.57,v))*12.
			y += 7.*v*v*sin(u*8.+.5)
			x -= r*side*17.*cuff*pow(absf(r),5.)
			var ease := smoothstep(0.,.132,v)
			var belly := minf(1.,(1.-absf(r))*4.5)
			var open := lerpf(neck,lerpf(belly,1.,cuff),ease)
			var depth := side*open*(76.+17.*sin(PI*v))
			depth += ease*(11.*sin(u*23.+v*4.)+5.*cos(u*43.-v*6.))
			var tension := (absf(x)-142.)/(48.+y)
			depth += 8.*sin(18.*atan(tension))*exp(-y*.013)*smoothstep(.0,.075,v)
			depth += side*2.*open*exp(-absf(v-.03)*128.)
			geo.vertex(Vector3(x,-y,depth)*.01,Vector3.BACK,Color.WHITE,Vector2(u,v),Vector2(side,cuff))
			if row and col:
				var i := geo.vertices.size()-1
				geo.quad(i-WIDTH-2,i-1,i,i-WIDTH-1)
	for i in geo.vertices.size():
		var col := i%(WIDTH+1)
		var h := WIDTH+1
		var dx := geo.vertices[i+int(col<WIDTH)]-geo.vertices[i-int(col>0)]
		var dy := geo.vertices[i+h*int(i<ROWS*h)]-geo.vertices[i-h*int(i>=h)]
		geo.normals[i] = dy.cross(dx).normalized()
	return geo.bake()


func _route(power: float, reach: float) -> void:
	if is_equal_approx(_power,power) and is_equal_approx(_reach,reach):
		return
	_power = power
	_reach = reach
	path.clear_points()
	path.bake_interval = 3.
	path.add_point(CUFF-Vector2(1360,10),Vector2.ZERO,Vector2(460,6))
	path.add_point(CUFF,Vector2(-390,23),Vector2(98,-6))
	path.add_point(CENTRE+Vector2(-89,146),Vector2(-68,1),Vector2(68,-1))
	path.add_point(COLLAR,Vector2(-6,62),Vector2(11,-102))
	path.add_point(Vector2(1481.+reach*78.,221.-power*147.),Vector2(-154.,-22.))


func _at(distance: float) -> Vector2:
	return path.sample_baked(distance,true)


func fly(t: float, power: float, reach: float, start: Vector2, end: Vector2, clock: float,
		entry_length: float, exit_length: float) -> void:
	animal.visible = t>=0. and t<4.51
	if not animal.visible:
		return
	_route(power,reach)
	var tuck := smoothstep(.0,1.11,t)
	var open := smoothstep(3.29,4.51,t)
	var entry_scale := entry_length*.001
	var exit_scale := exit_length*.001
	var scale_px := lerpf(lerpf(entry_scale,.315,tuck),exit_scale,open)
	var at_cuff := path.get_closest_offset(CUFF)
	var at_neck := path.get_closest_offset(COLLAR)
	progress = at_cuff+clampf((t-1.11)/1.05,-1.,1.)*(at_neck-at_cuff)
	if t>=2.16:
		progress = lerpf(at_neck,path.get_baked_length(),1.-pow(1.-clampf((t-2.16)/1.34,0.,1.),1.54))
	for i in SAMPLES:
		var s := i*1000./(SAMPLES-1)
		var q := progress-s*lerpf(entry_scale,.315,tuck)
		var p := _at(q)
		var dir := (_at(q+3.)-_at(q-3.)).normalized()
		p = (start-Vector2(entry_scale*s,0.)).lerp(p,tuck).lerp(end-Vector2(exit_scale*s,0.),open)
		dir = Vector2.RIGHT.lerp(dir,tuck).lerp(Vector2.RIGHT,open).normalized()
		samples[i] = Vector4(p.x,-p.y,dir.x,-dir.y)
	snout = Vector2(samples[0].x,-samples[0].y)
	skin.set_shader_parameter("backbone",samples)
	skin.set_shader_parameter("pixel_scale",scale_px)
	skin.set_shader_parameter("rise",lerpf(-.24,-.76,open))
	skin.set_shader_parameter("clock",clock)
	skin.set_shader_parameter("spine_arc",-.18*sin(t*3.))
	cotton.set_shader_parameter("tide",clampf((progress-at_cuff)/(at_neck-at_cuff),-.5,1.9))


func hoist(amount: float, clock: float, margin: Vector2) -> void:
	lift = amount
	blouse.visible = lift>.001
	if not blouse.visible:
		return
	var position_px := CENTRE+Vector2.DOWN*(1.-lift)*(542.+margin.y)
	blouse.position = Vector3(position_px.x*.01,-position_px.y*.01,DEPTH)
	cotton.set_shader_parameter("clock",clock)
	if not animal.visible:
		cotton.set_shader_parameter("tide",-.38)
