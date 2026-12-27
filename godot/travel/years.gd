extends RefCounted
## The child's drawing fills the lens, then recedes inside the frame above the bed.
const SHADER := preload("res://travel/years.gdshader")
const SECONDS := 4.2
const TURN := .38
const PRINT := Vector3(-.086,1.756,.0795)
const FOCUS := Vector3(-1.399,1.344,.027)
const MAGNIFICATION := 5.55
const CLOSE := .236
const MINNOW := preload("res://cast/minnow.res")
# Crayon centres and radii in the wall's 1200 px drawing.
const SCHOOL := [Vector3(716,512,95),Vector3(443,556,86),Vector3(246,683,52)]
var _wall: Vector3
var _fish: Dictionary[MeshInstance3D,Transform3D] = {}
var _start: Transform3D
var _end: Transform3D
var _last := 0.


func begin(a: Node, b: Node, _mat: ShaderMaterial) -> void:
	_fish.clear()
	_wall = a.BOARD
	_start = a.lens.transform
	_end = b.lens.transform
	_last = 0.
	for node in b.room.get_children():
		if node is MeshInstance3D and node.mesh==MINNOW:
			_fish[node] = node.transform


func _swim(u: float, depth: float) -> void:
	# Ease the reliefs out of their drawn contours. The last little fish
	# swims underneath both blue ones before finding its place on the right.
	for fish in _fish:
		var i: int = fish.material_override.get_shader_parameter("ordinal")
		var ink: Vector3 = SCHOOL[i]
		var home: Transform3D = _fish[fish]
		var plane := Vector3(ink.x+ink.z-600.,600.-ink.y,0.)*(2.24/1200.)
		var delta := _wall+plane-FOCUS
		var factor := (1.-(home.origin.z-PRINT.z)/depth)/MAGNIFICATION
		var start := PRINT+delta*factor
		start.z = home.origin.z
		var t := smoothstep(.531+.016*i,.677+.036*i,u)
		var length_m := 2.58*ink.z*(2.24/1200.)*factor
		fish.position = start.lerp(home.origin,t)
		fish.position.y += sin(PI*t)*(-.034 if i==2 else .012)
		fish.scale = (Vector3.ONE*length_m*.01).lerp(home.basis.get_scale(),t)
		fish.rotation.z = sin(TAU*t)*(-.21 if i==2 else .13)
		fish.material_override.set_shader_parameter("clock",sin(PI*t)*.51)


func sample(a: Node, b: Node, mat: ShaderMaterial, u: float) -> void:
	var turn := smoothstep(0.,TURN,u)
	var pull := smoothstep(TURN,1.,u)
	var depth := CLOSE*pow((_end.origin.z-b.room.position.z-PRINT.z)/CLOSE,pull)
	# Both film planes see the same part of the paper at the turn. The wall
	# keeps receding with the print until the reflection has crossed its glass.
	var gap := minf(depth,.6)*MAGNIFICATION*tan(deg_to_rad(b.lens.angle*.5))/tan(deg_to_rad(a.lens.angle*.5))
	var centre: Vector3 = a.room.position+FOCUS
	var eye := _start.origin.lerp(centre+Vector3.BACK*gap,turn)
	var look := (_start.origin-_start.basis.z*4.32).lerp(centre,turn)
	a.lens.look_at_from_position(eye,look)
	var elapsed := maxf(0.,u-TURN)*SECONDS
	if elapsed>_last:
		b._process(elapsed-_last)
	_last = elapsed
	_swim(u,depth)
	var drift := smoothstep(.579,.756,u)*(1.-smoothstep(.756,1.,u))
	var face := smoothstep(.71,1.,u)
	var origin: Vector3 = b.room.position+PRINT
	var pose := origin+Vector3.BACK*depth
	pose.x += -.41*drift+.086*face
	pose.y += (_end.origin.y-origin.y)*face
	var target := origin.lerp(b.room.position+Vector3(0,1.042,0),face)
	target.x -= .071*drift
	b.lens.look_at_from_position(pose,target)
	b.lens.force_update_transform()
	var corner: Vector2 = b.at(origin+Vector3(.165,-.1125,0))
	mat.set_shader_parameter("aperture",corner/Vector2(1600,900)-Vector2(.5,.5))
	if u>=1.:
		b.lens.transform = _end


func finish(a: Node, b: Node) -> void:
	for fish in _fish:
		fish.transform = _fish[fish]
		fish.material_override.set_shader_parameter("clock",0.)
	a.lens.transform = _start
	b.lens.transform = _end
