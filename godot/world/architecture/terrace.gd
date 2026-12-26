extends RefCounted

# The same continuous section is swept along the wall returns and both radii.
# Analytic normals meet at the tangent to each straight run.
const DEPTH := 1.19
const HALF := 1.59
const TURN := 0.32
const STEPS := 24

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _idx := PackedInt32Array()
var _path := PackedVector3Array()
var _out := PackedVector3Array()


func bake() -> ArrayMesh:
	_path.append(Vector3(0,0,-HALF))
	_out.append(Vector3.FORWARD)
	for s in [-1, 1]:
		var center := Vector3(DEPTH - TURN, 0, s * (HALF - TURN))
		for i in STEPS + 1:
			var angle := (float(i) / STEPS + minf(s, 0)) * PI * 0.5
			var direction := Vector3(cos(angle), 0, sin(angle))
			_path.append(center + TURN * direction)
			_out.append(direction)
	_path.append(Vector3(0,0,HALF))
	_out.append(Vector3.BACK)
	# The capillary break under the slab is recessed twelve millimetres.
	var bottom := _v.size()
	_sweep([
		Vector2(-0.108,-0.158), Vector2(-0.088,-0.158), Vector2(-0.086,-0.146),
		Vector2(-0.061,-0.146), Vector2(-0.059,-0.158), Vector2(-0.011,-0.158),
		Vector2(0.031,-0.136), Vector2(0.053,-0.101), Vector2(0.053,0.025),
		Vector2(0.047,0.028), Vector2(0.047,0.036), Vector2(0.053,0.039),
		Vector2(0.053,0.058), Vector2(0.038,0.073), Vector2(-0.029,0.073)], false, 0.007)
	_cap(bottom, Vector3.DOWN, -0.158)
	_cap(_v.size()-_path.size()-1, Vector3.UP, 0.073)
	_ledge(0.069, 0.155, 0.16)
	_ledge(0.847, 1.03, 0.21)
	return _bake()


func _cap(first: int, normal: Vector3, y: float) -> void:
	var center := _v.size()
	_v.append(Vector3(0.47,y,0))
	_n.append(normal)
	for i in _path.size():
		var a := first+i
		var b := first+((i+1)%_path.size())
		_idx.append(center)
		_idx.append(a if normal.y > 0.0 else b)
		_idx.append(b if normal.y > 0.0 else a)


func _ledge(bottom: float, top: float, depth: float) -> void:
	_sweep([Vector2(-depth, bottom), Vector2(-0.019, bottom), Vector2(0, bottom+0.014),
		Vector2(0,top), Vector2(-depth,top)],true,0.014)


func _sweep(points: Array, closed: bool, radius: float) -> void:
	var start := _v.size()
	for i in points.size():
		var p: Vector2 = points[i]
		var v0: Vector2 = p - points[i-1]
		var v1: Vector2 = points[(i+1)%points.size()] - p
		if not closed and i in [0,points.size()-1]:
			_rim(p, Vector2.DOWN if i == 0 else Vector2.UP)
			continue
		var cut := minf(radius,0.38*minf(v0.length(),v1.length()))
		var u := v0.normalized()
		var v := v1.normalized()
		var a := p-cut*u
		var b := p+cut*v
		var count := 4 if cut > 0.005 else 2
		for j in count+1:
			var t := float(j)/count
			var tangent := u.lerp(v,t).normalized()
			_rim(a.lerp(p,t).lerp(p.lerp(b,t),t),Vector2(tangent.y,-tangent.x))
	var stride := _path.size()
	for j in range(start,_v.size()-stride,stride):
		_strip(j,j+stride)
	if closed:
		_strip(_v.size()-stride,start)


func _rim(p: Vector2, normal: Vector2) -> void:
	for i in _path.size():
		_v.append(_path[i] + _out[i]*p.x + Vector3.UP*p.y)
		_n.append(_out[i]*normal.x + Vector3.UP*normal.y)


func _strip(a: int, b: int) -> void:
	for j in _path.size()-1:
		_idx.append_array(PackedInt32Array([a+j,a+j+1,b+j,b+j,a+j+1,b+j+1]))


# The vertex shader restores a fixed millimetre radius after instance scaling.
func joinery() -> ArrayMesh:
	var axes := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	for i in 3:
		for s in [-1.0,1.0]:
			var start := _v.size()
			var face: Vector3 = axes[i]*s
			var u: Vector3 = axes[(i+1)%3]
			var v: Vector3 = axes[(i+2)%3]*s
			for y in [-1.0,-0.8,0.8,1.0]:
				for x in [-1.0,-0.8,0.8,1.0]:
					var a: Vector3 = face+u*x+v*y
					var n := (a - a.clampf(-0.8,0.8)).normalized()
					_v.append(0.43*a.sign() + 0.07*n)
					_n.append(n)
			for y in 3:
				for x in 3:
					var a := start + y*4 + x
					_idx.append_array(PackedInt32Array([a,a+4,a+1,a+1,a+4,a+5]))
	return _bake()


func _bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_INDEX] = _idx
	var form := ArrayMesh.new()
	form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return form
