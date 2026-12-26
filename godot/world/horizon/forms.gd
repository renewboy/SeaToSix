extends RefCounted
## Flat-painted facets for the headlands, harbour and moving props.

var zone := 0.0
var _surface := SurfaceTool.new()


func _init() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func tri(a: Vector3, b: Vector3, c: Vector3, paint: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.is_zero_approx():
		return
	_surface.set_color(paint)
	_surface.set_normal(n)
	for p in [a, b, c]:
		_surface.set_uv(Vector2(zone, p.x))
		_surface.add_vertex(p)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color) -> void:
	tri(a, b, c, paint)
	tri(a, c, d, paint)


func post(a: Vector3, b: Vector3, bottom: float, top: float, paint: Color, steps := 9) -> void:
	var axis := (b - a).normalized()
	var x := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	var prev := x
	for i in range(1, steps + 1):
		var angle := TAU * i / steps
		var q := x * cos(angle) + y * sin(angle)
		quad(a + prev * bottom, a + q * bottom, b + q * top, b + prev * top, paint)
		tri(b, b + prev * top, b + q * top, paint)
		tri(a, a + q * bottom, a + prev * bottom, paint)
		prev = q


func block(center: Vector3, size: Vector3, paint: Color) -> void:
	var dx := Vector3.RIGHT * 0.5 * size.x
	var dy := Vector3.UP * 0.5 * size.y
	var dz := Vector3.BACK * 0.5 * size.z
	for i in 3:
		for sign_value in [-1.0, 1.0]:
			var mid := center + dz * float(sign_value)
			quad(mid - dx - dy, mid + dx - dy, mid + dx + dy, mid - dx + dy, paint)
		var swap := dx
		dx = dy
		dy = dz
		dz = swap


func mesh() -> ArrayMesh:
	return _surface.commit()


func body(material: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh()
	model.material_override = material
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model

## A closed, irregular stack of stone cross-sections, with normals shared by
## neighbouring faces. The first ring is below low tide, the last caps the crown.
func stone(points: PackedVector3Array, columns: int, rows: int, paint: Color) -> void:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for j in rows:
		for i in columns:
			var next := j * columns + (i + 1) % columns
			var prior := j * columns + (i + columns - 1) % columns
			var above := mini(j + 1, rows - 1) * columns + i
			var below := maxi(j - 1, 0) * columns + i
			var a := points[above] - points[below]
			var b := points[next] - points[prior]
			normals[j * columns + i] = a.cross(b).normalized()
	_surface.set_color(paint)
	_surface.set_uv(Vector2(zone, 0))
	for j in range(1, rows):
		for i in columns:
			var a := (j - 1) * columns + i
			var b := (j - 1) * columns + (i + 1) % columns
			for index in [a, b, b + columns, a, b + columns, a + columns]:
				_surface.set_normal(normals[index])
				_surface.add_vertex(points[index])
	var top := (rows - 1) * columns
	for i in range(2, columns):
		tri(points[top], points[top + i - 1], points[top + i], paint)
