extends Node3D
## The same three envelopes that mark the recorder tracks fly up the well.
const Surface := preload("res://world/details/surface.gd")
const Shell := preload("res://floors/echo/shell.gd")
const INK := [Color("59dcff"),Color("ffac35"),Color("ff5e79")]
const STEPS := 176
const FLOCK := 9
# Mail leaves in staggered groups. The two short calls each send a pair.
const LAUNCH := [
	0.,.5,1.,4.,4.5,5.,8.,9.,10.,12.,12.75,13.5,
	16.,17.,17.75,20.,20.5,21.75,24.,25.,25.75,28.,28.5,29.,
	32.,33.,33.5,36.,36.5,37.,40.,40.5,41.5,44.,45.5,46.,
	48.,49.5,50.,52.,52.5,53.,56.,56.5,58.,58.5,60.,62.,64.,65.,65.5,68.,69.,69.5,
]
var flock := MultiMesh.new()
var paper := ShaderMaterial.new()
var path := ShaderMaterial.new()
var _mail := PackedVector3Array()
var couriers := MultiMesh.new()
var _post := MultiMeshInstance3D.new()
var _stamps := ShaderMaterial.new()
var _delivering := 0


func _fold(g: Surface, a: Vector3, b: Vector3, c: Vector3, light: float) -> void:
	var i := g.vertices.size()
	for v: Vector3 in [a,b,c]:
		g.vertex(v,Vector3.UP,Color.WHITE,Vector2(light,0.))
	g.triangle(i,i+1,i+2)


func _swallow() -> ArrayMesh:
	var g := Surface.new()
	var beak := Vector3(.484,.075,0.)
	var keel := Vector3(.12,-.092,0.)
	var spine := Vector3(-.226,.056,0.)
	for side in [-1.,1.]:
		var cheek := Vector3(.246,.033,.047*side)
		var tip := Vector3(-.22,.004,.56*side)
		var shoulder := Vector3(.143,.039,.29*side)
		var elbow := Vector3(-.191,.04,.29*side)
		var root := Vector3(-.264,.0,.047*side)
		var tail := Vector3(-.58,.138,.16*side)
		_fold(g,beak,cheek,keel,.43)
		_fold(g,beak,cheek,spine,.95)
		_fold(g,keel,root,cheek,.13)
		_fold(g,root,spine,cheek,.78)
		_fold(g,root,spine,tail,.22)
		_fold(g,root,keel,tail,.68)
		_fold(g,cheek,shoulder,root,.97)
		_fold(g,shoulder,elbow,root,.53)
		_fold(g,shoulder,tip,elbow,.84)
		_fold(g,shoulder,tip,Vector3(.09,.018,.363*side),.35)
	return g.bake()


func build(landing: RefCounted) -> void:
	for box in landing.mail: _mail.append(box.position+Vector3(.11,.046,.062))
	paper.shader = preload("res://floors/echo/origami.gdshader")
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.mesh = _swallow()
	flock.instance_count = FLOCK
	flock.visible_instance_count = 0
	var flight := MultiMeshInstance3D.new()
	flight.multimesh = flock
	flight.material_override = paper
	flight.custom_aabb = AABB(Vector3(-12,-11,-41),Vector3(38,35,45))
	flight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flight)
	_stamps.shader = paper.shader
	couriers.transform_format = MultiMesh.TRANSFORM_3D
	couriers.use_custom_data = true
	couriers.mesh = flock.mesh
	couriers.instance_count = 6
	couriers.visible_instance_count = 0
	_post.multimesh = couriers
	_post.material_override = _stamps
	_post.custom_aabb = flight.custom_aabb
	_post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(_post)
	var g := Surface.new()
	for stripe in 3:
		var col: Color = INK[stripe]
		for i in STEPS+1:
			var u := float(i)/STEPS
			var s := -.44+u*15.7
			var radius := .638+stripe*.07
			for k in 2:
				var p := Shell.spiral(s,radius+(.5-k)*(.101+.119*u),-1.86)
				g.vertex(p,Vector3.BACK,col,Vector2(u,k),Vector2(stripe,0.))
			if i>0:
				var n := g.vertices.size()-4
				g.quad(n,n+1,n+3,n+2)
	path.shader = preload("res://floors/echo/procession.gdshader")
	var staff := MeshInstance3D.new()
	staff.mesh = g.bake()
	staff.material_override = path
	staff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(staff)
	hide()


func _route(u: float, i: int) -> Vector3:
	var slot := i%3
	var s := -.025+maxf(.0,u-.355)*18.4
	var r := .593+.086*slot+.12*sin(2.32*s+i*5.12)
	var start := _mail[slot]
	var p := Shell.spiral(s,r,-1.86)
	var arch := start+Vector3(.72,.51*cos(i*1.95),.64)
	var landing := p+Vector3(-1.05,.35-.7*sin(i*2.75),1.23)
	var dest := start.bezier_interpolate(arch,landing,p,clampf(u/.355,.0,1.))
	return dest+Vector3(.02,.12,.085)*sin(21.*u+i*3.87)*sin(PI*u)


func fly(beat: float, swell: float, color: Vector3, stroke: float, front: float) -> void:
	visible = swell>.001
	if not visible: return
	paper.set_shader_parameter("stroke",stroke)
	path.set_shader_parameter("beat",beat)
	path.set_shader_parameter("swell",swell)
	path.set_shader_parameter("tint",color)
	path.set_shader_parameter("stroke",Vector2(front,stroke))
	var n := 0
	var next := LAUNCH.bsearch(beat,false)
	for i in range(maxi(0,next-FLOCK),next):
		var span := 7.46 if LAUNCH[i]<56. else 6.1
		var u: float = (beat-LAUNCH[i])/(span+.24*(i%3))
		if u<=0. or u>=1.: continue
		var p := _route(u,i)
		var direction := (_route(u+.001,i)-p).normalized()
		var side := direction.cross(Vector3.UP).normalized()
		var wings := Basis(direction,side.cross(direction),side)*Basis(Vector3.RIGHT,.52+.32*sin(u*18.+i))
		var size := (.27+.043*p.distance_to(Shell.EYE))*smoothstep(.0,.08,u)*(1.-smoothstep(.72,1.,u))*swell
		var c: Color = INK[i%3]
		flock.set_instance_transform(n,Transform3D(wings.scaled(Vector3.ONE*maxf(.00001,size)),p))
		flock.set_instance_custom_data(n,Color(i*.873,c.r,c.g,c.b))
		n+=1
	flock.visible_instance_count = n


func restore() -> void:
	_post.hide()
	_post.queue_free()
	queue_free()


func listen(t: float) -> void:
	_delivering = 0
	_stamps.set_shader_parameter("beat",t*1.81)


func deliver(slot: int, source: Vector3, progress: float) -> void:
	# A released note flies back to the chosen box in its own colour.
	var u := progress/.27
	if u<=0. or u>=1. or _delivering>=couriers.instance_count: return
	var start := source+Vector3.BACK*.139
	var end := _mail[slot]
	var bow := start+Vector3(.16,.58-.21*slot,.47)
	var landing := end+Vector3(.68,-.38+.19*slot,.48)
	var p := start.bezier_interpolate(bow,landing,end,u)
	var direction := start.bezier_derivative(bow,landing,end,u).normalized()
	var side := direction.cross(Vector3.UP).normalized()
	var wings := Basis(direction,side.cross(direction),side)*Basis(Vector3.RIGHT,-.51+.23*cos(7.*u))
	var size := (.162+.019*p.distance_to(Shell.EYE))*smoothstep(.0,.17,u)*(1.-smoothstep(.76,1.,u))
	var c: Color = INK[slot]
	couriers.set_instance_transform(_delivering,Transform3D(wings.scaled(Vector3.ONE*size),p))
	couriers.set_instance_custom_data(_delivering,Color(1.52*slot,c.r,c.g,c.b))
	_delivering+=1


func settle() -> void:
	couriers.visible_instance_count = _delivering
