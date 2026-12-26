extends Node2D
## Chalk and graphite, printed on the plaster once at scene creation.
var rng := RandomNumberGenerator.new()
const FONT := preload("res://ui/letter.ttf")
const WATER := Color("448aac")
const INK := Color("74524a")


func line(points: PackedVector2Array, color: Color, width := 4.) -> void:
	for repeat in 5:
		var path := PackedVector2Array()
		for i in range(points.size()-1):
			var a := points[i]
			var b := points[i+1]
			for j in range(0,ceili(a.distance_to(b)),7):
				path.append(a.move_toward(b,j)+Vector2(rng.randfn(),rng.randfn())*width*.39)
		path.append(points[-1])
		draw_polyline(path,Color(color,.43),width*.57,true)


func fish(p: Vector2, radius: float, color: Color) -> void:
	var a := PackedVector2Array()
	for i in 61:
		var t := TAU*i/60.
		a.append(p+Vector2(cos(t),.53*sin(t))*radius)
	line(a,color,8.)
	var tail := p-Vector2(radius,0)
	line([tail,tail+Vector2(-.54,-.32)*radius,tail+Vector2(-.62,.41)*radius,tail],color,9.)
	draw_circle(p+Vector2(.53,-.1)*radius,7.,INK)
	for j in 3:
		var b := p+Vector2(-.55+j*.29,-.32)*radius
		line([b,b+Vector2(-.135,.28)*radius,b+Vector2(.02,.62)*radius],color)


func _draw() -> void:
	rng.seed = 8422
	draw_rect(Rect2(0,0,1200,1200),Color("f5dfb9"))
	var sun := Vector2(871,221)
	for j in 30:
		var d := Vector2.from_angle(j*TAU/30.)
		line([sun+d*81,sun+d*rng.randf_range(108.,145.)],Color("e78241"),7.)
	for j in range(-73,74,5):
		var span := sqrt(5680-j*j)
		line([sun+Vector2(-span,j),sun+Vector2(span,j-4)],Color("f2a02c"),9.)
	for i in 10:
		var path := PackedVector2Array()
		for k in 140:
			path.append(Vector2(k*9,489+sin(k*.099+i*.06)*25.+i*61.))
		line(path,Color(WATER,.65),9.)
	line([Vector2(172,395),Vector2(524,392),Vector2(461,468),Vector2(249,471),Vector2(172,395)],INK,8.)
	line([Vector2(347,388),Vector2(351,145),Vector2(187,351),Vector2(350,355),Vector2(506,350),Vector2(351,159)],Color("c85733"),10.)
	fish(Vector2(548,611),89,WATER)
	fish(Vector2(873,609),98,Color("286c88"))
	fish(Vector2(272,795),54,Color("d05834"))
	draw_string(FONT,Vector2(451,966),"外 婆 的 海",0,-1,54,Color("895748"))
	for i in 8:
		var p := Vector2(1133,938-i*79)
		line([p-Vector2(65+i*4,0),p],INK,3.)
		draw_string(FONT,p-Vector2(166,-9),str(94+6*i),0,-1,27,INK)
