extends RefCounted

## Indexed geometry shared by the balcony fittings, foliage and laundry.
## UV2 carries local wind response and the material id.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var response := PackedVector2Array()
var indices := PackedInt32Array()


func vertex(p: Vector3, n: Vector3, col: Color, uv := Vector2.ZERO, motion := Vector2.ZERO) -> void:
	vertices.append(p)
	normals.append(n)
	colors.append(col)
	uvs.append(uv)
	response.append(motion)


func triangle(a: int, b: int, c: int) -> void:
	indices.append(a)
	indices.append(b)
	indices.append(c)


func quad(a: int, b: int, c: int, d: int) -> void:
	triangle(a,b,c)
	triangle(a,c,d)


func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, kind := 0) -> void:
	var n := (d-a).cross(b-a).normalized()
	var i := vertices.size()
	var info := Vector2(0,kind)
	vertex(a,n,color,Vector2(0,0),info)
	vertex(b,n,color,Vector2(0,1),info)
	vertex(c,n,color,Vector2(1,1),info)
	vertex(d,n,color,Vector2(1,0),info)
	quad(i,i+1,i+2,i+3)


func box(p: Vector3, extent: Vector3, color: Color) -> void:
	var x := Vector3.RIGHT * extent.x * 0.5
	var y := Vector3.UP * extent.y * 0.5
	var z := Vector3.BACK * extent.z * 0.5
	panel(p-x-y+z,p-x+y+z,p+x+y+z,p+x-y+z,color)
	panel(p+x-y-z,p+x+y-z,p-x+y-z,p-x-y-z,color)
	panel(p+x-y+z,p+x+y+z,p+x+y-z,p+x-y-z,color)
	panel(p-x-y-z,p-x+y-z,p-x+y+z,p-x-y+z,color)
	panel(p-x+y+z,p-x+y-z,p+x+y-z,p+x+y+z,color)
	panel(p-x-y-z,p-x-y+z,p+x-y+z,p+x-y-z,color.darkened(0.12))


func rod(a: Vector3, b: Vector3, radius: float, color: Color, sides := 6,
		tip := -1.0, caps := false, weight := Vector2.ZERO) -> void:
	if tip < 0.0:
		tip = radius
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.92 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var start := vertices.size()
	for i in sides:
		var spin := Vector2.from_angle(TAU * i / sides)
		var n := u*spin.x + v*spin.y
		vertex(a+n*radius,n,color,Vector2.ZERO,Vector2(weight.x,0))
		vertex(b+n*tip,n,color,Vector2.ZERO,Vector2(weight.y,0))
		var k := start + 2*i
		var h := start + 2*((i+1) % sides)
		quad(k,k+1,h+1,h)
	if caps:
		for sign_id in [-1,1]:
			var center := vertices.size()
			var is_tip: bool = sign_id == 1
			var normal: Vector3 = axis * sign_id
			vertex(b if is_tip else a,normal,color)
			for i in sides:
				var j := center+1+i
				var h := center+1+((i+1) % sides)
				vertex(vertices[start+2*i+int(is_tip)],normal,color)
				triangle(center,h if is_tip else j,j if is_tip else h)


func bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = response
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
