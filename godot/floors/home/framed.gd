extends Node2D
## Wax on the paper behind the three wooden fish. The strokes remain in
## their original positions relative to one another on a 1200-unit wall.
const PAPER := Color("f5e3b5")
const RED := Color("be462f")
const BLUE := Color("2a6573")
const FONT := preload("res://ui/letter.ttf")
var strokes: Array = []
var height := -1
var visits := 0


func set_picture(memory: Dictionary) -> void:
	var wall: Dictionary = memory.get("summer",{})
	strokes = wall.get("drawings",[])
	height = wall.get("height",-1)
	visits = wall.get("visits",0)
	queue_redraw()


func _line(points: PackedVector2Array, shade: Color, thickness: float) -> void:
	if points.size()==1:
		draw_circle(points[0],thickness,shade,true,-1.,true)
	elif points.size()>1:
		draw_polyline(points,Color(shade,.34),thickness*1.64,true)
		draw_polyline(points,shade,thickness*.69,true)


func _draw() -> void:
	draw_rect(Rect2(0,0,768,512),Color("9ec5c5"))
	draw_circle(Vector2(140,141),65.,Color("f7cd80"),true,-1.,true)
	for i in 11:
		var v := Vector2.from_angle(.16+i*TAU/11.)
		_line([Vector2(140,141)+v*72.,Vector2(140,141)+v*93.],Color("f5d49b"),7.)
	for i in 15:
		var wave := PackedVector2Array()
		for j in 258:
			var u := j*.2
			wave.append(Vector2(15.*u,252.+18.*i+10.*sin(i*.4+u*.53)+3.*cos(1.74*u)))
		_line(wave,PAPER if i%4==0 else Color("5d9da9"),4.)
	# The print also carries tiny souvenirs from the year on the telephone.
	if visits&1:
		var ice := Rect2(572,318,61,107)
		draw_line(Vector2(602,395),Vector2(602,454),PAPER,13.,true)
		draw_rect(ice,Color("ed925d"),true,-1.,true)
		draw_line(Vector2(587,337),Vector2(587,403),PAPER,6.,true)
	if visits&2:
		for i in 6:
			draw_line(Vector2(81,307+i*12),Vector2(167,307+i*12),Color("c28b54"),10.,true)
		for side in [95.,149.]:
			draw_line(Vector2(side,299),Vector2(side,376),BLUE,4.,true)
	if visits&4:
		for x in [96,222]:
			draw_arc(Vector2(x,435),42.,0.,TAU,40,BLUE,8.,true)
		_line([Vector2(96,435),Vector2(137,384),Vector2(161,435),Vector2(96,435)],RED,8.)
		_line([Vector2(161,435),Vector2(207,389),Vector2(222,435)],RED,7.)
		_line([Vector2(137,384),Vector2(207,389),Vector2(202,361),Vector2(184,355)],BLUE,7.)
	if visits&8:
		draw_arc(Vector2(353,509),69.,PI+.15,TAU-.15,48,RED,42.,true)
		_line([Vector2(276,445),Vector2(288,416),Vector2(397,416),Vector2(418,445)],RED,16.)
		draw_circle(Vector2(352,469),21.,PAPER,true,-1.,true)
		draw_circle(Vector2(352,469),12.,BLUE,true,-1.,true)
	if height>0:
		for i in 5:
			draw_line(Vector2(662,79+i*73),Vector2(728,79+i*73),BLUE,3.,true)
		var y := 89.+(135-height)*5.7
		draw_line(Vector2(598,y),Vector2(735,y),RED,7.,true)
		draw_string(FONT,Vector2(605,y-9),str(height),HORIZONTAL_ALIGNMENT_LEFT,-1,44,RED)
	if not strokes.is_empty():
		var canvas := Rect2(strokes[0].points[0],Vector2.ZERO)
		for stroke in strokes:
			for p in stroke.points:
				canvas = canvas.expand(p)
		var fit := minf(531./maxf(139.,canvas.size.x),427./maxf(139.,canvas.size.y))
		for stroke in strokes:
			var ink := PackedVector2Array()
			for p in stroke.points:
				ink.append((p-canvas.get_center())*fit+Vector2(322,255))
			_line(ink,stroke.color,8.)
