extends Node3D
## Clothes closest to the lens are built in the alley world at graded depths.
const Batch := preload("res://world/details/surface.gd")
var _material := ShaderMaterial.new()
var _camera: Camera3D


func _loom(x: float) -> Vector3:
	var depth := 2.78 + 0.0025*x
	var pos := Vector2(x, 536 + 0.359*x + 38.0*sin(x*0.002))
	return _camera.project_position(pos,depth)


func _pin(b: Batch, x: float) -> void:
	var loc := _loom(x)
	var v := Vector3(-0.038,0.11,-0.023)
	var oak := Color("d6945c")
	b.rod(loc-v*0.43,loc+v*0.54,0.025,oak,5,0.02,true)
	b.rod(loc-v*0.41+Vector3(.016,0,.018),loc+v*0.6+Vector3(.027,0,.019),0.014,Color("ffc77e"),5,0.017,true)
	b.rod(loc+0.11*v,loc+0.17*v,0.036,Color("473c35"))


func _jersey(batch: Batch, x: float, size: float, color: Color, shirt: bool) -> void:
	var nx := 42
	var ny := 36
	for u in [0.17,0.83]:
		_pin(batch, x+u*size)
	var a := _loom(x+0.17*size)
	var b := _loom(x+0.83*size)
	var start := batch.vertices.size()
	for iy in ny+1:
		var v := float(iy)/ny
		for ix in nx+1:
			var u := float(ix)/nx
			var h := absf(u-0.5)*2.0
			var center := (a+b)*0.5
			var flare := 0.28*smoothstep(0.35,0.54,v)
			var sleeve := (0.74+0.24*smoothstep(0.0,0.19,v)+0.19*(1.0-smoothstep(0.35,0.39,v))) if shirt else 0.74+0.19*smoothstep(0.28,0.53,v)
			var width := sleeve-flare if shirt else sleeve
			var pos := center.lerp(b,(u-0.5)/0.33*width)
			var neckline := exp(-pow(h/0.41,3.0))
			var k := (0.135 if shirt else 0.28)*neckline
			var arm := (0.17 if shirt else 0.44)*smoothstep(0.72,1.0,h)
			pos.y -= size*0.0044*(v*(0.91 if shirt else 1.15)+(1.0-v)*(k+arm))
			pos.z += size*0.00015*sin(u*PI*6+v*2.2)*sin(v*3.04)
			batch.vertex(pos,Vector3.BACK,color,Vector2(u,v),Vector2(v,1.0))
	for iy in ny:
		for ix in nx:
			var i := start+iy*(nx+1)+ix
			batch.quad(i,i+1,i+nx+2,i+nx+1)


func setup(camera: Camera3D) -> void:
	_camera = camera
	var rope := Batch.new()
	for x in range(-160,960,10):
		rope.rod(_loom(x),_loom(x+10),0.011,Color("d9a171"),6)
	var cloth := Batch.new()
	_jersey(cloth,-148,323,Color("fff0d6"),false)
	_jersey(cloth,128,200,Color("eee7db"),false)
	_jersey(cloth,304,121,Color("ec6746"),true)
	for bundle in [rope,cloth]:
		var prop := MeshInstance3D.new()
		prop.mesh = bundle.bake()
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_material.shader = preload("res://world/jersey.gdshader")
		prop.material_override = _material
		add_child(prop)


func pose(t: float, strength: float) -> void:
	_material.set_shader_parameter("air",Vector2(t,strength))
