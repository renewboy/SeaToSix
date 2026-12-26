extends RefCounted
## Half a melon in a string bag, suspended from the knot in the left hand.
const Clay := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP


static func _piece(parent: Node3D, mesh: Mesh, paint: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	parent.add_child(part)


static func build(h: Node3D, parent: Node3D) -> Node3D:
	# The carrying loop knots between the player's fingers. Under the fruit,
	# the two diagonal sets of twine cross at matching latitudes.
	var carrier := Node3D.new()
	parent.add_child(carrier)
	var cut := Clay.new()
	var cord := Clay.new()
	var rim := Vector3(0.,-.226,0.)
	var radius := .138
	var profile := PackedVector2Array()
	for i in 39:
		var theta := i*PI/76.
		profile.append(Vector2(radius*sin(theta),-radius*cos(theta)))
	cut.turn(rim,Y,profile,Color("56872e"),90)
	cut.disk(rim,Y,.138,.002,Color("f5e5b5"),90)
	cut.disk(rim+Y*.002,Y,.126,.003,Color("ef453a"),90)
	var mesh := ShaderMaterial.new()
	mesh.shader = preload("res://floors/home/melon.gdshader")
	_piece(carrier,cut.bake(),mesh)
	# The flat seeds sit just above the cut surface.
	var seeds := MultiMesh.new()
	seeds.transform_format = MultiMesh.TRANSFORM_3D
	var shell := SphereMesh.new()
	shell.radius = 1.
	shell.height = 2.
	shell.radial_segments = 20
	shell.rings = 9
	seeds.mesh = shell
	seeds.instance_count = 23
	for i in seeds.instance_count:
		var spin := TAU*i/23.+.16*sin(i*5.34)
		var at := rim+Y*.005+X.rotated(Y,spin)*(.047+.050*absf(sin(i*4.66)))
		var shape := Basis(Y,spin)*Basis.from_scale(Vector3(.0062,.0029,.0035))
		seeds.set_instance_transform(i,Transform3D(shape,at))
	var pits := MultiMeshInstance3D.new()
	pits.multimesh = seeds
	pits.material_override = h.style("rubber",Color("3a1c12"))
	carrier.add_child(pits)
	var twine := Color("e9b66e")
	for i in 12:
		var angle := TAU*i/12.
		var start := rim+X.rotated(Y,angle)*.141
		for k in [-1.,1.]:
			var a := start
			for j in range(1,13):
				var u := j/12.
				var dir := X.rotated(Y,angle+k*PI*.5*u)
				var b := rim+.141*(dir*cos(u*PI*.5)-Y*sin(u*PI*.5))
				cord.rod(a,b,.0016,twine,7)
				a = b
		if i%3==0:
			# The long handles bend at the lip when the melon lands.
			var tag := start+Y*.007
			cord.rod(start,tag,.0032,twine,10)
			for j in 2:
				var knot := tag+X*(.004*j-.002)
				cord.rod(knot,Vector3(.013*signf(start.x),-.029,0.),.0021,twine,9)
	cord.ring(rim,Y,.141,.003,twine,TAU,0,88)
	cord.ring(rim-Y*.007,Y,.141,.002,twine,TAU,0,88)
	for s in [-1.,1.]:
		cord.rod(Vector3(.013*s,-.029,0.),Vector3.ZERO,.004,Color("bd5139"),12)
	cord.ring(-Y*.022,Y,.011,.003,Color("ce6346"))
	_piece(carrier,cord.bake(),h.style("cloth",Color.WHITE))
	return carrier
