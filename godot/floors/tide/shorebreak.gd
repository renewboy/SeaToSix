extends Node3D
## A sloping sheet of foam breaks over the quay, runs around the bicycle
## and drains back over the same flagstones.
const Clay := preload("res://world/details/quay_mesh.gd")
const SPAN := 2.66
const SPRAY := 76
var course := Curve3D.new()
var whitewater := ShaderMaterial.new()
var spray := MultiMesh.new()


func _where(u: float) -> Vector3:
	return course.sample_baked(course.get_baked_length()*clampf(u,0.,1.),true)


func build(lip: Vector3) -> void:
	course.add_point(Vector3(10.17,-.95,-4.48),Vector3.ZERO,Vector3(-.48,.16,.87))
	course.add_point(Vector3(8.37,1.41,-1.43),Vector3(.61,-.07,-.89),Vector3(-.6,.06,.83))
	course.add_point(Vector3(6.23,.188,1.52),Vector3(.71,.015,-.78),Vector3(-.58,0,.55))
	course.add_point(Vector3(3.72,.172,2.02),Vector3(1.,.011,.026),Vector3(-1.,-.011,-.026))
	course.add_point(Vector3(.42,.175,1.58),Vector3(.92,.015,.36),Vector3(-.55,.01,-.24))
	course.add_point(lip,Vector3(.16,-.08,.35))
	var ribbon := Clay.new()
	const W := 25
	for i in 221:
		var u := i/220.
		var p := _where(u)
		var across := (_where(u+.003)-_where(u-.003)).cross(Vector3.UP).normalized()
		for j in W:
			var v := j/float(W-1)*2.-1.
			# At the bend the inside of the arc should not overlap the front tyre.
			var width := 1.486-.769*smoothstep(.26,.52,u)-.389*smoothstep(.87,1.,u)
			if v<0.:
				width *= 1.-.54*smoothstep(.34,.56,u)
			ribbon.vertex(p+across*width*v,Vector3.UP,Color.WHITE,Vector2(u,v))
			if i and j:
				var k := i*W+j
				ribbon.quad(k-W-1,k-W,k,k-1)
	whitewater.shader = preload("res://floors/tide/inrush.gdshader")
	whitewater.set_shader_parameter("water",preload("res://world/horizon/ripples.res"))
	var sheet := MeshInstance3D.new()
	sheet.mesh = ribbon.bake()
	sheet.extra_cull_margin = 1.8
	sheet.material_override = whitewater
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var seed := SphereMesh.new()
	seed.radius = .018
	seed.height = .056
	seed.radial_segments = 8
	seed.rings = 4
	spray.transform_format = MultiMesh.TRANSFORM_3D
	spray.mesh = seed
	spray.instance_count = SPRAY
	var drops := MultiMeshInstance3D.new()
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.albedo_color = Color("e5fff8")
	drops.multimesh = spray
	drops.material_override = wet
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)
	hide()


func pose(seconds: float) -> Vector3:
	visible = seconds>0. and seconds<SPAN+.71
	var u := smoothstep(.0,SPAN,seconds)
	var crest := _where(u)
	if visible:
		whitewater.set_shader_parameter("tide",Vector2(seconds,u))
		for i in SPRAY:
			var age := fposmod(seconds*(1.64+.34*sin(i*3.71))+.489*i,1.)
			var launch := _where(smoothstep(.0,SPAN,seconds-age*.37))
			var across := Vector3(sin(i*3.53),.0,cos(i*4.71))
			var height := (.43+.33*cos(1.67*i))*(1.34-.72*smoothstep(.21,.62,u))
			var root := launch.lerp(crest,.67*age)+across*(.144+.48*age)
			root.y += .097+height*4.*age*(1.-age)
			var fade := smoothstep(.0,.61,seconds)*(1.-smoothstep(SPAN-.21,SPAN+.41,seconds))
			var size := .01+fade*sqrt(sin(PI*age))*(.911+.641*sin(31.2*i))
			var spin := Basis(Vector3.BACK,PI*(age-.5)-.682).scaled(Vector3.ONE*size)
			spray.set_instance_transform(i,Transform3D(spin,root))
	return crest
