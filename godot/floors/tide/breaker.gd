extends Node3D

const Batch := preload("res://world/details/surface.gd")
const MINNOW := preload("res://cast/minnow.res")
const SCALES := preload("res://cast/minnow.gdshader")
var school: RefCounted
var wave := Node3D.new()
var foam := ShaderMaterial.new()
var glints: Array[MeshInstance3D] = []
var fish: Array[MeshInstance3D] = []
var skins: Array[ShaderMaterial] = []


func _surface() -> ArrayMesh:
	var outer := Curve3D.new()
	outer.add_point(Vector3(-.942,-.115,0),Vector3.ZERO,Vector3(.571,-.032,0))
	outer.add_point(Vector3(.008,.344,0),Vector3(-.337,.005,0),Vector3(.182,.005,0))
	outer.add_point(Vector3(.23,.063,0),Vector3(.016,.137,0))
	var undertow := Curve3D.new()
	undertow.add_point(Vector3(-.942,-.142,0),Vector3.ZERO,Vector3(.163,-.068,0))
	undertow.add_point(Vector3(.199,-.141,0),Vector3(-.404,-.115,0),Vector3(-.24,.058,0))
	undertow.add_point(Vector3(.218,.061,0),Vector3(-.084,.097,0))
	var mesh := Batch.new()
	for i in 74:
		var u := float(i)/73.
		var q := 2.*u
		var a := outer.sample(mini(1,int(q)),q-float(mini(1,int(q))))
		var b := undertow.sample(mini(1,int(q)),q-float(mini(1,int(q))))
		for j in 24:
			var theta := TAU*j/24.0
			var v := .5+.5*cos(theta)
			var dir := (a-b).normalized()
			var n := dir*cos(theta)+Vector3.BACK*sin(theta)
			var p := b.lerp(a,v)+Vector3.BACK*.127*sin(theta)*sin(PI*u)
			mesh.vertex(p,n,Color.WHITE,Vector2(u,v))
			if i:
				var k := i*24+j
				var h := i*24+(j+1)%24
				mesh.quad(k-24,k,h,h-24)
	return mesh.bake()


func build() -> void:
	add_child(wave)
	var body := MeshInstance3D.new()
	body.mesh=_surface()
	foam.shader=preload("res://floors/tide/foam.gdshader")
	body.material_override=foam
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.add_child(body)
	var drop := SphereMesh.new()
	drop.radius=.021
	drop.height=.042
	drop.radial_segments=12
	drop.rings=6
	var white := StandardMaterial3D.new()
	white.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color=Color("edffee")
	for i in 41:
		var bead := MeshInstance3D.new()
		bead.mesh=drop
		bead.material_override=white
		bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.add_child(bead)
		glints.append(bead)
	for i in 3:
		var obj := MeshInstance3D.new()
		var paint := ShaderMaterial.new()
		paint.shader=SCALES
		paint.set_shader_parameter("ordinal",i)
		obj.mesh=MINNOW
		obj.material_override=paint
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(obj)
		skins.append(paint)
		fish.append(obj)


func pose(t: float, p: Vector3, lift: float, beginning: bool, ending: bool, held: bool) -> void:
	wave.position=p+Vector3.BACK*.12
	var pulse := 1.0 if held else 0.0
	var size := .82+.22*lift+.113*pulse+.048*sin(t*2.42)
	if school:
		size *= 1.+.14*school.crest
		wave.rotation.z = -.18*school.direction.y*school.crest
	wave.scale=Vector3.ONE*size
	foam.set_shader_parameter("time",t)
	foam.set_shader_parameter("pulse",pulse)
	for i in glints.size():
		var phase := fposmod(t*(.56+.27*sin(i*8.1))+.713*i,1.)
		var v := sin(phase*PI)
		var x := -.287+.476*sin(i*3.31)+phase*(.41+.19*sin(i))
		var y := .157+.113*cos(i*4.1)+v*(.127+.129*sin(i*21.))
		glints[i].position=Vector3(x,y,.097*cos(i*1.74))
		glints[i].scale=Vector3(.66,.90,.66)*(.01+v*(.78+.43*sin(i*39.)))
	for i in 3:
		skins[i].set_shader_parameter("clock",t)
		var lag := 0.58*i
		var phase := t*2.27-lag
		var appear := smoothstep(.05,.66,lift)
		var angle := .35*sin(phase+.62*i)
		var swimmer := fish[i]
		swimmer.visible = not beginning or lift>0.06
		swimmer.scale=Vector3.ONE*(.0041-.00036*i)*appear
		swimmer.position=p+Vector3(-.54+.38*(2-i)+.19*sin(phase),.193+.102*i+.195*cos(phase*1.12),.19+.075*i)
		if school:
			var shift: Vector2 = school.swim(i)
			swimmer.position += Vector3(shift.x,-shift.y,0)*.0049
			angle-=shift.y*.005
		swimmer.rotation=Vector3(.04,0,angle)
		if ending:
			swimmer.position.x+=.32*sin(phase)
		# The shoal passes in front of the ray wings. Preserve both angular size
		# and the projected path as it swims closer to the lens.
		var camera := get_viewport().get_camera_3d()
		if camera:
			var near := .169*smoothstep(1.25,2.56,p.x)
			swimmer.position = swimmer.position.lerp(camera.position,near)
			swimmer.scale *= 1.0-near
