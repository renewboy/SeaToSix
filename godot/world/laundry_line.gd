extends Node2D

## Lines run through the pin positions returned by the same mesh the player touches.
var sheets := []
var kerchief_loose := 0.0
var top_left := Vector2.ZERO
var top_right := Vector2.ZERO


func setup(panels: Array) -> void:
	sheets = panels
	top_left = panels[3].peg(false)
	top_right = panels[3].peg(true)


func _draw() -> void:
	if sheets.is_empty():
		return
	var p0: Vector2 = sheets[0].peg(false)
	var p1: Vector2 = sheets[2].peg(true)
	_rope(Vector2(-10, p0.y - 72), p0, 3)
	for i in 2:
		_rope(sheets[i].peg(true), sheets[i+1].peg(false), 2)
	_rope(p1, Vector2(1608, p1.y - 31), 1)
	var lift := Vector2(0, -12.0 * kerchief_loose)
	_rope(Vector2(790, -9), top_left + lift, 5.0)
	_rope(top_right + lift, Vector2(1608, -14), 2.0)
	if kerchief_loose > 0.01:
		_rope(top_left + lift, top_right + lift, 3.0)

	for i in 3:
		for right in [false, true]:
			_clip(sheets[i].peg(right), 0.20 * sin(2.4 * i + (2.9 if right else 1.0)), 1.05)
	for right in [false, true]:
		_clip((top_right if right else top_left) + lift, 0.12 if right else -0.21, 0.76)


func _rope(a: Vector2, b: Vector2, dip: float) -> void:
	var pts := PackedVector2Array()
	var count := maxi(3, int(a.distance_to(b) / 12.0))
	for j in count + 1:
		var f := float(j) / count
		pts.append(a.lerp(b, f) + Vector2(0, 4.0 * f * (1.0 - f) * dip))
	for i in 3:
		draw_polyline(pts, [Color("663c3066"), Color("b57848"), Color("ffe5ae")][i], [5.7, 3.4, 1.75][i], true)
		if i == 1:
			for k in pts.size():
				pts[k].y -= 0.87


func _clip(p: Vector2, angle: float, amount: float) -> void:
	draw_set_transform(p, angle, Vector2.ONE * amount)
	draw_line(Vector2(-4, 0), Vector2(-7, 19), Color("562c243c"), 8.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-5,-19), Vector2(5,-18), Vector2(5,14),
		Vector2(2,17), Vector2(-5,16)]), Color("88512d"))
	draw_rect(Rect2(-4.5,-18.0,7.7,33.0), Color("df9d61"))
	draw_line(Vector2(3,-18), Vector2(3,14), Color("ffdf9f"), 2.4, true)
	draw_line(Vector2(-4,-19), Vector2(3,-19), Color("fff2be"), 1.9, true)
	draw_line(Vector2(-2.3,-17), Vector2(-2,11), Color("b772418c"), 0.92, true)
	draw_line(Vector2(-4.7,-5), Vector2(4.4,-5.1), Color("533e38"), 2.4, true)
	draw_line(Vector2(-5,-6), Vector2(4.4,-6), Color("e5d4af"), 1.0, true)
	draw_circle(Vector2(-4, -1), 2.7, Color("614839"), true, -1.0, true)
	draw_circle(Vector2(-4, -1), 1.8, Color("a9a299"), false, 1.2, true)
	draw_set_transform(Vector2.ZERO)
