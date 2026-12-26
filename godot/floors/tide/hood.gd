extends Node3D
## Each canopy rotates about a wall axle. The sliding stay shares its lower bolt
## with the wall plate and its upper bolt with the front of the swinging rail.
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("284340")
const BRASS := Color("b1874d")
const KNEE := Vector3(0,-.541,.914)
const FOOT := Vector3(0,-.913,.034)
var axle := Node3D.new()
var skin := ShaderMaterial.new()
var arms: Array[MeshInstance3D] = []
var index: int


func _child(parent: Node3D, geo: Craft, surface: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = geo.bake()
	model.material_override=surface
	parent.add_child(model)
	return model


func build(anchor: Vector3, number: int, finish: Material) -> void:
	position=anchor
	index=number
	add_child(axle)
	var steel := Craft.new()
	steel.finish=Craft.STEEL
	var plate := Craft.new()
	plate.finish=Craft.STEEL
	var brace := Craft.new()
	brace.finish=Craft.STEEL
	brace.rod(Vector3.ZERO,U*.59,.021,IRON,16,-1.,true)
	brace.rod(U*.55,U*.61,.024,BRASS,16,-1.,true)
	brace.rod(U*.59,U,.014,Color("abb8a5"),14,-1.,true)
	for side: float in [-1.,1.]:
		var root := X*.492*side
		plate.box(root+Vector3(0,-.465,-.083),Vector3(.079,1.041,.375),IRON)
		for point in [root,root+FOOT]:
			plate.disk(point-X*.057,X,.041,.114,BRASS,22)
			plate.disk(point-X*.068,X,.023,.136,IRON,16)
		steel.rod(root-U*.023,root+Z*1.012-U*.602,.019,IRON,14)
		steel.disk(root+KNEE-X*.043,X,.035,.086,BRASS,20)
		arms.append(_child(self,brace,finish))
	plate.rod(-X*.549,X*.549,.036,IRON,16,-1.,true)
	steel.rod(-X*.552+Z*1.012-U*.602,X*.552+Z*1.012-U*.602,.023,IRON,14,-1.,true)
	_child(self,plate,finish)
	_child(axle,steel,finish)
	var cloth := Craft.new()
	var nx := 112
	for j in 29:
		var row := j / 28.0
		for i in nx+1:
			var u := float(i)/nx
			var d := minf(1.,j/24.)
			var drop := maxf(0.,(j-24)/4.)
			var edge := .5-.5*cos(u*TAU*4.)
			var scallop := .024*edge if index==0 else .058*pow(edge,.46)
			var sag := .027*cos(16.*PI*u)*d if index==0 else .009*cos(8.*PI*u)*d
			var y := -.53*d + sag - (.101+scallop)*drop
			var point := Vector3((u-.5)*1.108,y,1.087*d+.022*drop)
			# The upper fold and bottom lip turn back around the front rod.
			if j==24:
				point.z-=.023
			cloth.vertex(point,Vector3(0,.8,.6),Color.WHITE,Vector2(u,row))
			if i>0 and j>0:
				var q := j*(nx+1)+i
				cloth.quad(q-nx-2,q-nx-1,q,q-1)
	skin.shader = preload("res://floors/tide/canvas.gdshader")
	skin.set_shader_parameter("fabric",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	skin.set_shader_parameter("thread",preload("res://materials/cotton_jersey_nor_gl_1k.jpg"))
	_child(axle,cloth,skin).extra_cull_margin=.18


func pose(t: float, preview: float, lift: float) -> void:
	axle.rotation.x=-.079*preview-.427*lift
	skin.set_shader_parameter("weather",Vector4(t,index,preview,lift))
	var axis := axle.basis*KNEE-FOOT
	for i in arms.size():
		var stay := arms[i]
		stay.position=FOOT + X*((i-.5)*.984)
		stay.basis=Basis(X,axis,X.cross(axis).normalized())
