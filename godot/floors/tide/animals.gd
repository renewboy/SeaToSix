extends Node3D
const Batch := preload("res://world/details/surface.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const MARMALADE := Color("f39139")
const WHITE := Color("ffe8c0")
const CREAM := Color("f7bb79")
const RUST := Color("b9531a")
const PINK := Color("dd8171")
const EYE := Color("2e2927")

var kitten := preload("res://floors/tide/kitten.gd").new()
var swimmers: Array[MeshInstance3D]=[]
var fabric: Array[ShaderMaterial]=[]
var stage: Node3D


func _jelly(with_strands: bool) -> Batch:
	var bell := Batch.new()
	for j in 21:
		var v := j/20.
		var a := 1.77*(1.-v)
		for i in 56:
			var u := TAU*i/56.
			var d := Vector3(cos(u),0,sin(u))
			var body := U*cos(a)*.412 + d*sin(a)*(.39+.015*cos(12.*u))
			var n := U*cos(a)+d*sin(a)
			bell.vertex(body,n,v*Color("324856"),Vector2(i/56.0,v))
			if j:
				var k := j*56+i
				var next := j*56+(i+1)%56
				bell.quad(k-56,k,next,next-56)
	if not with_strands:
		return bell
	for i in 13:
		var u := TAU*i/13.
		var p := Vector3(.229*cos(u),0,.229*sin(u))
		var previous := p
		for j in 28:
			var v := (j+1)/28.
			var q := p+Vector3(.057*sin(11.*v+i),-v*(.74+.24*sin(i*2.6)),.048*cos(7.*v+i))
			bell.rod(previous,q,.012*(1.07-v),WHITE,6,.011*(1.06-v))
			previous=q
	return bell


func _manta() -> Batch:
	var ray := Batch.new()
	for j in 35:
		var v := j/34.
		for i in 49:
			var u := i/48.
			var span := 2.*u-1.
			var reach := absf(span)
			var upper := .34-.48*pow(reach,1.4)+.13*sin(reach*PI)
			var lower := -.422+.28*reach+.117*sin(reach*PI)
			var y := lerpf(lower,upper,v)
			var z := .133*sin(PI*v)*(1.-reach)+.12*reach*reach
			ray.vertex(Vector3(span,y,z),Z,Color("547c8b"),Vector2(u,v))
			if i and j:
				var k := 49*j+i
				ray.quad(k-50,k-1,k,k-49)
	ray.rod(-U*.391,-U*1.166,.031,WHITE,9,.004,true)
	for s: float in [-1.,1.]:
		ray.rod(U*.274+X*.135*s,U*.452+X*.174*s,.053,WHITE,8,.019,true)
	return ray


func build(owner_floor: Node3D) -> void:
	stage=owner_floor
	add_child(kitten)
	await kitten.build(owner_floor)
	await owner_floor.next_frame()
	var dome := _jelly(false).bake()
	var jelly := _jelly(true).bake()
	var manta := _manta().bake()
	for i in 8:
		var node := MeshInstance3D.new()
		node.mesh=dome if i<3 else (jelly if i<5 else manta)
		var paint := ShaderMaterial.new()
		paint.shader=preload("res://floors/tide/drift.gdshader")
		paint.set_shader_parameter("manta",i>=5)
		node.material_override=paint
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		swimmers.append(node)
		fabric.append(paint)


func pose(t: float, paw: float, route: String, power: float, rise: float, reach: float,
		reverse := -1., duet := -1.) -> void:
	kitten.pose(t,paw,stage.crest,kitten.interest)
	for i in swimmers.size():
		var active := (i<5 and route=="wheels") or (i>=5 and route=="awning")
		var j := i if i<5 else (i-5)
		var root_id := mini(j,2)
		var amount := smoothstep(.08+.276*root_id,.28+.275*root_id,power) if active else 0.0
		if i>=5 and duet>=0.:
			amount = smoothstep(.08+.276*root_id,.28+.275*root_id,duet)
		if reverse>=0. and active:
			amount = stage.shop.passing(reverse-.45,(j-3)) if j>=3 else stage.shop.passing(reverse,root_id)
		if i<3:
			stage.shop.spokes[i].set_shader_parameter("uncurl",amount)
		swimmers[i].visible=amount>.001
		if amount<=.001:
			continue
		var origin: Vector3=stage.WHEELS[root_id] if i<5 else stage.SHADE[root_id]
		if j>=3:
			origin=stage.WHEELS[j-3]
		var lift := .36+.228*j if i<5 else .32+.19*j
		var pos := origin+Vector3(.11*sin(t*2.+j),lift*amount,.33+.17*amount)
		if j>=3:
			pos.x+=.51
		pos+=Vector3(.194*sin(t*1.19+i),.089*sin(t*2.44+j),0)
		pos.y+=rise*(.728 if i<5 else .16)
		pos=pos.lerp(stage.BINDING+Vector3((j-2.)*.28,.011+j*.073,.34),reach)
		fabric[i].set_shader_parameter("tide",t*3.06+.94*i)
		swimmers[i].position=pos
		swimmers[i].rotation=Vector3(.14,.31*sin(t*.81+i),.14*sin(t+i))
		swimmers[i].scale=Vector3.ONE*amount*(1.-.88*reach)*((.76-.068*j) if i<5 else (.51+.071*j))
		if i<3:
			var spokes: ShaderMaterial = stage.shop.spokes[i]
			spokes.set_shader_parameter("clock",t)
			spokes.set_shader_parameter("crown",pos-origin)
			spokes.set_shader_parameter("hull",swimmers[i].basis)
