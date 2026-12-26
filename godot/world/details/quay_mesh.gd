extends "res://world/details/surface.gd"

enum { WOOD, STEEL, CANVAS, TYRE, ORANGE, TOMATO, LEAF, WICKER, ENAMEL, STRAW }
var finish := WOOD


func vertex(p: Vector3, n: Vector3, col: Color, uv := Vector2.ZERO, _movement := Vector2.ZERO) -> void:
	super.vertex(p,n,col,uv,Vector2(0.0,finish))


# Profiles are radius and axial height in metres. The tangent at each profile knot
# is shared across the two adjacent rings.
func turn(p: Vector3, axis: Vector3, profile: PackedVector2Array, dye: Color,
		sides := 40, arc := TAU, offset := 0.0) -> void:
	var up := axis.normalized()
	var first := vertices.size()
	var side := (Vector3.UP if absf(up.y)<0.98 else Vector3.RIGHT).slide(up).normalized()
	for i in sides+1:
		var u := float(i)/sides
		var dir := side.rotated(up,u*arc+offset)
		for j in profile.size():
			var v := float(j)/(profile.size()-1)
			var a := profile[maxi(0,j-1)]
			var b := profile[mini(profile.size()-1,j+1)]
			var f := profile[j]
			var r := f.x
			if finish == TOMATO:
				r *= 1.0 + 0.042*sin(5.0*TAU*u + p.x*9.0)
			var point := p+dir*r+up*f.y
			var normal := (dir*(b.y-a.y)-up*(b.x-a.x)).normalized()
			vertex(point,normal,dye,Vector2(u,v))
			if i>0 and j>0:
				var k := first+i*profile.size()+j
				quad(k-profile.size()-1,k-profile.size(),k,k-1)


func ring(p: Vector3, axis: Vector3, r: float, width: float, color: Color,
		arc := TAU, offset := 0.0, sides := 56) -> void:
	var knots := PackedVector2Array()
	for i in 11:
		knots.append(Vector2(r,0)+width*Vector2.from_angle(TAU*i/10.0))
	turn(p,axis,knots,color,sides,arc,offset)


func disk(p: Vector3, axis: Vector3, r: float, h: float, dye: Color, sides := 40) -> void:
	var bevel := minf(h*0.22,r*0.13)
	turn(p,axis,PackedVector2Array([
		Vector2(0,0),Vector2(r-bevel,0),Vector2(r,bevel),Vector2(r,h-bevel),
		Vector2(r-bevel,h),Vector2(0,h)]),dye,sides)


func leaf(a: Vector3, reach: Vector3, width: float, dye: Color) -> void:
	var first := vertices.size()
	var tangent := reach.normalized()
	var tilt := tangent.cross(Vector3.UP).normalized()
	finish = LEAF
	for j in 7:
		var v := float(j)/6.0
		var mid := a+reach*v + Vector3.UP*sin(PI*v)*width*0.73
		for k in 3:
			var normal := (tilt.cross(tangent)+tilt*(1-k)*0.32).normalized()
			var edge := tilt*(k-1)+normal*0.22*absf(k-1)
			vertex(mid+width*sin(PI*v)*edge,normal,dye,Vector2(0.5*k,v))
		if j:
			var i := first+j*3
			quad(i-3,i,i+1,i-2)
			quad(i-2,i+1,i+2,i-1)
