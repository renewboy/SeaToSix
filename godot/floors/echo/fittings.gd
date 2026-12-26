extends "res://world/details/quay_mesh.gd"
## Millimetre-scale edge rolls, plus swept tube bends with shared tangent rings.
const Joinery := preload("res://world/architecture/terrace.gd")
var _bevel: Array


func box(p: Vector3, extent: Vector3, color: Color, radius := 0.004) -> void:
	if _bevel.is_empty():
		_bevel = Joinery.new().joinery().surface_get_arrays(0)
	var v: PackedVector3Array = _bevel[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = _bevel[Mesh.ARRAY_NORMAL]
	var first := vertices.size()
	var bevel := minf(extent[extent.min_axis_index()]*0.32,radius)
	for i in v.size():
		vertex(p + v[i].sign()*(extent*.5 - Vector3.ONE*bevel) + n[i]*bevel, n[i],color)
	for index in _bevel[Mesh.ARRAY_INDEX]:
		indices.append(first+index)


func bend(c: Vector3, start: Vector3, end: Vector3, diameter: float, hue: Color) -> void:
	var axis := start.cross(end).normalized()
	var first := vertices.size()
	const U := 27
	const V := 28
	for i in U+1:
		var spoke := start.rotated(axis,PI*.5*i/U)
		var radial := spoke.normalized()
		var q := c+spoke
		for k in V:
			var n := axis*cos(TAU*k/V)+radial*sin(TAU*k/V)
			vertex(q+n*diameter*.5,n,hue)
			if i>0:
				var a := first+i*V+k
				var b := first+i*V+(k+1)%V
				quad(a-V,a,b,b-V)


func screw(p: Vector3, direction: Vector3, radius: float, hue: Color, angle: float) -> void:
	var up := Vector3.UP if absf(direction.y)<.88 else Vector3.RIGHT
	var slot := direction.cross(up).normalized().rotated(direction,angle)
	var cap := p+direction*radius*.44
	disk(p,direction,radius,radius*.46,hue,20)
	rod(cap-slot*radius*.68,cap+slot*radius*.68,radius*.11,Color("14212d"),7)


func collar(p: Vector3, axis: Vector3, radius: float, half: float, hue: Color) -> void:
	var roll := minf(.003,radius*.11)
	turn(p,axis,PackedVector2Array([
		Vector2(radius*.8,-half),Vector2(radius-roll,-half),Vector2(radius,-half+roll),
		Vector2(radius,half-roll), Vector2(radius-roll,half),Vector2(radius*.8,half)]),hue,32)
