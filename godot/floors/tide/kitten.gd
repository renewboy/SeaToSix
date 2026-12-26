extends Node3D

## The head looks at the crest. Shoulder, wrist, ears and tail have separate pivots.
const Batch := preload("res://world/details/surface.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("dc8033")
const WHITE := Color("fae6c2")
const ROSE := Color("c86555")
const SEAL := Color("67302a")
const CINNAMON := Color("ac4f21")
enum Part { HAIR, FACE, FLANK, TAIL, PAW, EAR, PAD, SOCK }
var head := Node3D.new()
var shoulder := Node3D.new()
var wrist := Node3D.new()
var ears: Array[Node3D] = []
var flanks := Node3D.new()
var fur := ShaderMaterial.new()
var gaze := ShaderMaterial.new()
var interest := 0.0
var petted := 0.
var stroke := 0.
var follow_fruit := 0.


func _bind(parent: Node3D, batch: Batch, finish: Material) -> void:
	var model := MeshInstance3D.new()
	model.mesh = batch.bake()
	model.material_override = finish
	model.extra_cull_margin = .24
	parent.add_child(model)


# Parametric cheek and muzzle. The eyelids share the same curved head surface.
func _face_point(n: Vector3) -> Vector3:
	var x := n.x * (.211-.018*n.y)
	var y := n.y * .179
	var snout := exp(-pow((absf(x)-.034)/.066,2.)-pow((y+.065)/.058,2.))
	var z := n.z * (.178 + .032*snout*smoothstep(0.,.51,n.z))
	return Vector3(x,y,z)


func _surface(x: float, y: float) -> Vector3:
	var ny := y/.179
	var nx := x/(.211-.018*ny)
	return _face_point(Vector3(nx,ny,sqrt(maxf(0.,1.-nx*nx-ny*ny))))


func _mesh_ring(batch: Batch, first: int, row: int, count: int) -> void:
	if row == 0:
		return
	for i in count:
		var k := first+row*count+i
		var next := first+row*count+(i+1)%count
		batch.quad(k-count,k,next,next-count)


func _shape(batch: Batch, at: Vector3, radius: Vector3, tone: Color, part: int,
		tilt := 0., sides := 36) -> void:
	var first := batch.vertices.size()
	var rows := sides/2
	for j in rows+1:
		var v := j/float(rows)
		var a := (v-.5)*PI
		for i in sides:
			var u := i/float(sides)
			var n := Vector3(sin(TAU*u)*cos(a),sin(a),cos(TAU*u)*cos(a))
			var normal := (n/radius).normalized()
			var p := n*radius
			if part == Part.FACE:
				p = _face_point(n)
				var right := n.cross(Y if absf(n.y)<.96 else X).normalized()
				var tangent := n.cross(right)
				var a1 := _face_point((n+.003*right).normalized())-p
				var a2 := _face_point((n+.003*tangent).normalized())-p
				normal = a1.cross(a2).normalized()
			elif part == Part.FLANK:
				# A low, tucked belly with a fuller rump, rather than a round ball.
				p.z *= 1.01-.105*n.x
				p.y = maxf(-at.y,p.y+.019*maxf(-n.x,0.)-.013*n.x*n.x)
			elif part == Part.PAD and tone == ROSE:
				p.x *= 1.+.355*n.y
			batch.vertex(at+p.rotated(Z,tilt),normal.rotated(Z,tilt),tone,Vector2(u,v),Vector2(part,0))
		_mesh_ring(batch,first,j,sides)


func _ears(side: float) -> void:
	var ear := Node3D.new()
	head.add_child(ear)
	ears.append(ear)
	ear.position = Vector3(side*.113,.081,-.031)
	var shell := Batch.new()
	for j in 27:
		var v := j/26.
		var h := Vector3(side*.078*v,.179*v,-.015*v)
		var width := .093*pow(maxf(0.,1.-v),.676)
		for i in 48:
			var a := TAU*i/48.0
			var cross_section := Vector3(sin(a),0,cos(a))
			var point := h+cross_section*width*Vector3(1,0,.64)
			var inside := smoothstep(.31,.75,cross_section.z)*smoothstep(.05,.33,v)*(1.-smoothstep(.77,.975,v))
			point.z -= width*.49*inside
			var normal := Vector3(cross_section.x*(1.-1.38*inside),.31,cross_section.z*1.2).normalized()
			var clay := GOLD.lerp(CINNAMON,.52*v)
			var skin := Color("dd8069").lerp(Color("f7bd8e"),v)
			shell.vertex(point,normal,clay.lerp(skin,inside),Vector2(i/48.,v),Vector2(Part.EAR,inside))
		_mesh_ring(shell,0,j,48)
	_bind(ear,shell,fur)


func _eyes() -> void:
	var eyes := Batch.new()
	for side: float in [-1.,1.]:
		var first := eyes.vertices.size()
		for j in 27:
			var v := float(j)/26.
			for i in 43:
				var u := float(i)/42.
				var pos := Vector3(.087*side+(u-.5)*.091,(v-.5)*.092,.162)
				eyes.vertex(pos,Z,Color.WHITE,Vector2(u,v),Vector2(side,0))
				if i>0 and j>0:
					var a := first+j*43+i
					eyes.quad(a-44,a-1,a,a-43)
	gaze.shader = preload("res://floors/tide/gaze.gdshader")
	_bind(head,eyes,gaze)


func _face() -> void:
	var b := Batch.new()
	_shape(b,Vector3.ZERO,Vector3.ONE,GOLD,Part.FACE,0.,96)
	var nose := _surface(0.,-.041)
	_shape(b,nose,Vector3(.019,.012,.010),ROSE,Part.PAD,0.,40)
	for side: float in [-1.,1.]:
		_ears(side)
		var previous := nose - Y*.008
		for j in 9:
			var s := (j+1)/9.
			var p := _surface(.042*s*side,-.053-.018*sin(s*PI*.841))+Z*.001
			b.rod(previous,p,.00225,SEAL,6,.0019)
			previous = p
		for j in 4:
			var p := _surface((.072+j*.006)*side,-.048-j*.012)
			_shape(b,p,Vector3.ONE*.0027,Color("af6944"),Part.PAD,0.,12)
			for k in 10:
				var u := (k+1)*.1
				var tip := _surface((.072+j*.006)*side,-.048-j*.012)
				tip += Vector3(side*(.128+.021*j)*u,(.054-.021*j)*u-.032*u*u,.044*u+.017*sin(PI*u))
				b.rod(p,tip,.00145*(1.13-u),WHITE,5,.00145*(1.033-u))
				p = tip
	_bind(head,b,fur)
	_eyes()


# A single swept, softly tapering coat along the spine of the tail.
func _tail() -> void:
	var path := Curve3D.new()
	path.add_point(Vector3(-.31,.164,-.013),Vector3.ZERO,Vector3(-.192,.001,.019))
	path.add_point(Vector3(-.507,.088,.129),Vector3(-.014,.026,-.070),Vector3(.014,-.026,.070))
	path.add_point(Vector3(-.339,.059,.246),Vector3(-.122,-.005,-.021),Vector3(.122,.005,.021))
	path.add_point(Vector3(-.173,.121,.222),Vector3(-.033,-.059,.024))
	var tube := Batch.new()
	var length := path.get_baked_length()
	for j in 65:
		var u := j/64.
		var center := path.sample_baked(u*length,true)
		var tangent := (path.sample_baked(minf(length,u*length+.004))-path.sample_baked(maxf(0.,u*length-.004))).normalized()
		var radial := tangent.cross(Y).normalized()
		var radius := (.047-.011*u)*sqrt(1.-pow(maxf(0.,(u-.93)/.07),2.))
		for i in 32:
			var n := radial.rotated(tangent,-TAU*i/32.)
			tube.vertex(center+radius*n,n,GOLD,Vector2(u,i/32.),Vector2(Part.TAIL,0))
		_mesh_ring(tube,0,j,32)
	_bind(self,tube,fur)


func _feet() -> void:
	add_child(shoulder)
	shoulder.position=Vector3(.137,.128,-.059)
	shoulder.add_child(wrist)
	wrist.position=Vector3(.226,-.006,.029)
	var fore := Batch.new()
	_shape(fore,Vector3(.088,.018,.012),Vector3(.165,.076,.076),GOLD,Part.SOCK,-.136,52)
	_bind(shoulder,fore,fur)
	var hand := Batch.new()
	_shape(hand,Vector3(.062,.006,0),Vector3(.112,.065,.069),WHITE,Part.PAW,0.,56)
	_shape(hand,Vector3(.113,-.047,.0),Vector3(.041,.015,.039),Color("d67d68"),Part.PAD)
	for i in 4:
		var z := (i-1.5)*.037
		var joint := Vector3(.141-absf(z)*.37,.002,z)
		_shape(hand,joint,Vector3(.049,.045,.031),WHITE,Part.PAW)
		_shape(hand,joint+Vector3(.022,-.036,0),Vector3(.017,.01,.013),Color("ec9886"),Part.PAD)
	_bind(wrist,hand,fur)
	var paws := Batch.new()
	_shape(paws,Vector3(-.215,.107,.099),Vector3(.160,.116,.112),GOLD,Part.FLANK)
	_shape(paws,Vector3(-.095,.049,.138),Vector3(.138,.048,.064),Color("ffc180"),Part.PAW)
	_shape(paws,Vector3(.136,.076,.132),Vector3(.149,.071,.074),GOLD,Part.SOCK,-.094)
	_shape(paws,Vector3(.252,.053,.156),Vector3(.079,.053,.071),WHITE,Part.PAW)
	for j in 3:
		_shape(paws,Vector3(.302,.034,.166+.039*(j-1)),Vector3(.038,.034,.029),WHITE,Part.PAW)
	_bind(self,paws,fur)


func build(stage: Node3D) -> void:
	position=Vector3(-1.967,.469,.868)
	scale=Vector3.ONE*1.10
	fur.shader=preload("res://floors/tide/fur.gdshader")
	var body := Batch.new()
	_shape(body,Vector3(-.087,.158,-.01),Vector3(.351,.195,.192),GOLD,Part.FLANK,0.,80)
	_shape(body,Vector3(.149,.159,.017),Vector3(.138,.159,.137),WHITE,Part.PAW,0.,52)
	add_child(flanks)
	_bind(flanks,body,fur)
	await stage.next_frame()
	_feet()
	await stage.next_frame()
	_tail()
	await stage.next_frame()
	add_child(head)
	_face()


func palm_point() -> Vector3:
	return wrist.global_transform*Vector3(.119,-.081,.009)


func pose(t: float, paw: float, focus: Vector3, glint: float) -> void:
	var attention := clampf(1.04-(focus.x+1.28)*.32,.0,1.)
	var turn := .26+.205*attention+.038*sin(.91*t)+.072*glint
	var lift := clampf((focus.y-.751)*.27,-.19,.13)
	var following := lerpf(lift,-.178,glint)
	head.position=Vector3(.172+.019*paw,.316+.007*sin(2.77*t)-.019*glint+.031*paw,.066)
	head.rotation=Vector3(-following,turn,-.054+.074*sin(t*1.25)+.12*paw)
	head.position += Vector3(.023*stroke,.021*petted,.013*petted)
	head.rotation += Vector3(-.194*petted,.48*follow_fruit-.313*petted,.142*stroke+.115*petted)
	flanks.scale=Vector3(1.,1.+.023*sin(2.77*t),1.+.014*sin(2.77*t))
	shoulder.rotation=Vector3(0,-.37-.13*paw,-.182+.481*paw+.204*glint)
	wrist.rotation=Vector3(-.48*paw-1.13*glint,-.21,.033+.422*glint-.078*paw)
	var pulse := exp(-pow((fposmod(t+.88,5.71)-1.83)*15.,2.))
	var sleepy := .07+.115*(1.-attention)
	var squint := clampf(sleepy+pulse+.17*paw+.133*glint,.0,1.)
	var gaze_dir := Vector2(lerpf(.176+.128*attention,.231,glint),following*1.19)
	squint = lerpf(squint,.944+.037*sin(7.*t),petted)
	gaze_dir += Vector2(.41*follow_fruit,-.32*absf(follow_fruit))
	gaze.set_shader_parameter("aim",Vector4(gaze_dir.x,gaze_dir.y,squint,glint))
	fur.set_shader_parameter("motion",Vector3(t,paw,glint))
	for i in 2:
		var twitch := exp(-pow((fposmod(t+2.87*i,4.9)-.64)*5.1,2.))
		ears[i].rotation.z=(1.-2.*i)*(.134*twitch+.11*paw+.24*petted+.029*sin(1.54*t+float(i)))
