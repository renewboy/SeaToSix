extends RefCounted

# Cross sections of the cast concrete follow a pair of quarter-circle corners.
# The same mesh is instanced at every balcony.
const DEPTH := 1.19
const HALF := 1.59
const TURN := 0.32
const STEPS := 5

var _surface := SurfaceTool.new()


func bake() -> ArrayMesh:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soffit := _outline(-0.01, -0.158)
	var apron := _outline(0.052, -0.100)
	var lip := _outline(0.052, 0.055)
	var floor_edge := _outline(0.034, 0.073)
	_strip(soffit, apron)
	_strip(apron, lip)
	_strip(lip, floor_edge)
	var center := Vector3(0.46, 0.0, 0.0)
	for k in soffit.size() - 1:
		_tri(center + Vector3.DOWN * 0.158, soffit[k + 1], soffit[k])
		_tri(center + Vector3.UP * 0.073, floor_edge[k], floor_edge[k + 1])
	_tri(center + Vector3.DOWN * 0.158, soffit[0], soffit[-1])
	_tri(center + Vector3.UP * 0.073, floor_edge[-1], floor_edge[0])
	_ledge(0.069, 0.155, 0.16)
	_ledge(0.847, 1.03, 0.18)
	_surface.index()
	return _surface.commit()


func _ledge(y0: float, y1: float, thickness: float) -> void:
	var cut := 0.017
	var section := [
		Vector2(-thickness + cut, y0), Vector2(-cut, y0),
		Vector2(0, y0 + cut), Vector2(0, y1 - cut), Vector2(-cut, y1),
		Vector2(-thickness + cut, y1), Vector2(-thickness, y1 - cut),
		Vector2(-thickness, y0 + cut)]
	var previous := _outline(-thickness, y0 + cut)
	for step in section:
		var contour := _outline(step.x, step.y)
		_strip(previous, contour)
		previous = contour


func _outline(expansion: float, y: float) -> PackedVector3Array:
	var path := PackedVector3Array([Vector3(0, y, -HALF - expansion)])
	for s in [-1, 1]:
		var center := Vector3(DEPTH - TURN, y, s * (HALF - TURN))
		for i in STEPS + 1:
			var angle: float = (float(i) / STEPS + minf(s, 0)) * PI * 0.5
			path.append(center + Vector3(cos(angle), 0, sin(angle)) * (TURN + expansion))
	path.append(Vector3(0, y, HALF + expansion))
	return path


func _strip(bottom: PackedVector3Array, top: PackedVector3Array) -> void:
	for k in bottom.size() - 1:
		_tri(bottom[k], bottom[k + 1], top[k])
		_tri(top[k], bottom[k + 1], top[k + 1])


func _tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	_surface.set_normal((c - a).cross(b - a).normalized())
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)
