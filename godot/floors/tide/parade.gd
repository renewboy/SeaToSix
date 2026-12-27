extends Node3D
## A moving thread of water, a school and the light left under the paw.
## Samples are equally spaced in time, including when Web misses a frame.
const Batch := preload("res://world/details/surface.gd")
const COUNT := 36
const PERIOD := .03333
const NUMBER := 21
var path := PackedVector3Array()
var _water := ShaderMaterial.new()
var _silk := MeshInstance3D.new()
var _school := MultiMeshInstance3D.new()
var _skin := ShaderMaterial.new()
var _pearl := MeshInstance3D.new()
var _gleam := MeshInstance3D.new()
var _glow := ShaderMaterial.new()
var _residue := 0.
var _last := Vector3.ZERO


func build() -> void:
	path.resize(COUNT)
	var shape := Batch.new()
	for j in 3:
		for i in 106:
			for k in 6:
				shape.vertex(Vector3.ZERO,Vector3.BACK,Color.WHITE,Vector2(i/105.,k*.2),Vector2(0.,TAU*j/3.))
				if k and i:
					var q := shape.vertices.size()-1
					shape.quad(q-7,q-1,q,q-6)
	for n in 164:
		var first := shape.vertices.size()
		var spec := Vector2(1.,n+.37)
		shape.vertex(Vector3.UP,Vector3.UP,Color.WHITE,Vector2.ZERO,spec)
		shape.vertex(Vector3.DOWN,Vector3.DOWN,Color.WHITE,Vector2.ZERO,spec)
		for i in 5:
			var side := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5.)
			shape.vertex(side,side,Color.WHITE,Vector2.ZERO,spec)
			shape.triangle(first,first+2+i,first+2+(i+1)%5)
			shape.triangle(first+1,first+2+(i+1)%5,first+2+i)
	_water.shader = preload("res://floors/tide/passage.gdshader")
	_water.set_shader_parameter("cloud",preload("res://world/horizon/ripples.res"))
	_silk.mesh = shape.bake()
	_silk.material_override = _water
	_silk.custom_aabb = AABB(Vector3(-6,-1,-1),Vector3(14,8,6))
	_school.multimesh = MultiMesh.new()
	_school.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_school.multimesh.mesh = preload("res://cast/minnow.res")
	_school.multimesh.instance_count = NUMBER
	_school.custom_aabb = _silk.custom_aabb
	_skin.shader = preload("res://cast/minnow.gdshader")
	_skin.set_shader_parameter("ordinal",1)
	_school.material_override = _skin
	var stone := SphereMesh.new()
	stone.radial_segments = 20
	stone.rings = 12
	stone.radius = .025
	stone.height = .05
	_pearl.mesh = stone
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color("ffface")
	_pearl.material_override = white
	var bloom := QuadMesh.new()
	bloom.size = Vector2.ONE*.32
	_glow.shader = preload("res://floors/tide/lantern.gdshader")
	_gleam.mesh = bloom
	_gleam.material_override = _glow
	for node in [_silk,_school,_pearl,_gleam]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	hide()


func begin(crest: Vector3) -> void:
	path.fill(crest)
	_residue = .0
	_last = crest
	show()
	for part in get_children():
		part.hide()


func stream(crest: Vector3, t: float, dt: float, water: float, flash: float, palm: Vector3, pearl: float) -> void:
	var head := crest+Vector3.BACK*.11
	_residue+=dt
	while _residue>=PERIOD:
		_residue-=PERIOD
		for i in range(COUNT-1,1,-1):
			path[i] = path[i-1]
		path[1] = _last.lerp(head,clampf(1.-_residue/maxf(dt,.001),0.,1.))
	path[0] = head
	_last = head
	_silk.visible = water>.01
	if _silk.visible:
		_water.set_shader_parameter("route",path)
		_water.set_shader_parameter("progress",Vector3(t,water,flash))
	_school.visible = water>.01 and t>2.43 and t<9.01
	if _school.visible:
		var charge := smoothstep(2.43,3.26,t)*(1.-smoothstep(8.27,9.01,t))
		_skin.set_shader_parameter("clock",t)
		for i in NUMBER:
			var j := 4+i
			var forward := (path[j-2]-path[j+2]).normalized()
			if forward.length_squared()<.9:
				forward = Vector3.RIGHT
			var back := Vector3.BACK.slide(forward).normalized()
			var offset := Vector3(.15*sin(i*1.24+t),.47*sin(i*1.91+t*3.56),.51*cos(i*2.27+t*4.52))
			var size := (.00147+.00061*cos(i*7.8))*charge
			var axes := Basis(forward,back.cross(forward),back).scaled(Vector3.ONE*maxf(.00001,size))
			_school.multimesh.set_instance_transform(i,Transform3D(axes,path[j]+offset))
	_pearl.visible = pearl>.003
	_gleam.visible = _pearl.visible
	if _pearl.visible:
		_pearl.position = palm
		_pearl.scale = Vector3.ONE*pearl
		_gleam.position = palm+Vector3(.009,.004,.021)
		_glow.set_shader_parameter("moment",t)
		_glow.set_shader_parameter("reveal",pearl)
