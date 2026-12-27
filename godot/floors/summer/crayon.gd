extends Node2D
## The mural is rendered just once, in the same coordinates as the old plaster.
const FONT := preload("res://ui/letter.ttf")
const SEA := Color("368aaa")
const INK := Color("62463c")
const ORANGE := Color("df6837")
const PENCIL := Color("655649")
const FIGURES := [
	[Vector2(1,0),Vector2(0,0),Vector2(-.07,1.4),Vector2(.25,1.98),Vector2(.93,1.84),Vector2(1,0)],
	[Vector2(0,.48),Vector2(.52,0),Vector2(.49,2)],
	[Vector2(0,.45),Vector2(.31,0),Vector2(.81,.03),Vector2(1,.42),Vector2(0,1.96),Vector2(1.17,1.89)],
	[Vector2(0,.05),Vector2(1,0),Vector2(.41,.84),Vector2(.94,1.23),Vector2(.86,1.82),Vector2(.24,2),Vector2(0,1.75)],
	[Vector2(.72,0),Vector2(-.04,1.3),Vector2(1.19,1.24),Vector2(.78,1.28),Vector2(.81,.17),Vector2(.83,2)],
	[Vector2(1,0),Vector2(.08,0),Vector2(0,.88),Vector2(.72,.79),Vector2(1,1.18),Vector2(.83,1.86),Vector2(.22,2)],
	[Vector2(.79,0),Vector2(.15,.72),Vector2(.04,1.42),Vector2(.33,2),Vector2(.9,1.84),Vector2(.98,1.19),Vector2(.62,.94),Vector2(0,1.15)],
	[Vector2(0,.06),Vector2(1,0),Vector2(.22,2)],
	[Vector2(.44,.92),Vector2(.98,.38),Vector2(.76,0),Vector2(.08,.12),Vector2(.03,.58),Vector2(.97,1.55),Vector2(.87,1.95),Vector2(.24,1.98),Vector2(0,1.51),Vector2(.44,.92)],
	[Vector2(.94,.73),Vector2(.56,1),Vector2(.02,.78),Vector2(.05,.11),Vector2(.82,.01),Vector2(.94,.71),Vector2(.64,2)]
]
var rng := RandomNumberGenerator.new()


func _pencil(p: Vector2, value: int, scale_ink: float, dye: Color) -> void:
	for digit in str(value):
		var points := PackedVector2Array()
		for v in FIGURES[int(digit)]:
			points.append(p+Vector2(v.x-.11*v.y,v.y)*scale_ink)
		_line(points,dye,2.3)
		p += Vector2(scale_ink*1.47,rng.randf_range(-1.3,1.4))


func _line(points: PackedVector2Array, color: Color, width := 4.) -> void:
	for pass_id in 4:
		var path := PackedVector2Array()
		for i in range(points.size()-1):
			var a := points[i]
			var b := points[i+1]
			for j in range(0,ceili(a.distance_to(b)),6):
				path.append(a.move_toward(b,j)+Vector2(rng.randfn(),rng.randfn())*width*.133)
		path.append(points[-1])
		draw_polyline(path,Color(color,color.a*.49),width*.61,true)


func _fish(p: Vector2, r: float, ink: Color, little := false) -> void:
	var outline := PackedVector2Array()
	for i in 61:
		var t := TAU*i/60.
		outline.append(p+Vector2(cos(t),.51*sin(t)+.09*sin(2.*t))*r)
	_line(outline,ink,7.)
	var tail := p-Vector2(r,0)
	var tip := tail+Vector2(-.47,-.52 if little else -.32)*r
	_line([tail,tip,tail+Vector2(-.58,.36)*r,tail],ink,8.)
	for j in 13:
		var start := p+Vector2(.68-j*.11,-.19)*r
		_line([start,start+Vector2(-.22,.42)*r],Color(ink,.38),4.)
	draw_circle(p+Vector2(.54,-.1)*r,r*.072,INK)
	for j in 3:
		var b := p+Vector2(-.55+j*.29,-.32)*r
		_line([b,b+Vector2(-.135,.28)*r,b+Vector2(.02,.62)*r],ink)
	var fin := p+Vector2(-.27,-.43)*r
	_line([fin,fin+Vector2(-.29,-.23)*r,fin+Vector2(.37,-.10)*r],ink,5.)


func _draw() -> void:
	rng.seed = 8422
	draw_rect(Rect2(0,0,1200,1200),Color("f1ddae"))
	var sun := Vector2(741,192)
	for j in 24:
		var d := Vector2.from_angle(j*TAU/24.)
		_line([sun+d*83,sun+d*rng.randf_range(107.,138.)],Color("eb8432"),6.)
	for j in range(-74,75,5):
		var span := sqrt(5700-j*j)
		_line([sun+Vector2(-span,j),sun+Vector2(span,j-5)],Color("f8ad37") if j%3 else Color("ed8435"),9.)
	for p in [Vector2(533,167),Vector2(603,245),Vector2(812,331)]:
		_line([p+Vector2(-26,-7),p+Vector2(-10,-11),p+Vector2(0,0),p+Vector2(9,-12),p+Vector2(23,-16)],INK,5.1)
	for i in 17:
		var path := PackedVector2Array()
		var y := 437+28*i
		for k in 130:
			var x := k*7
			var a := k*.13 + .11*i
			path.append(Vector2(x,y+sin(a)*17.+11.*cos(.227*k-.78*i)))
		_line(path,Color(SEA,.79 if i%3==0 else .35),5.4 if i%3==0 else 3.1)
	var boat := Color("aa4628")
	for i in 21:
		_line([Vector2(310,155+i*10),Vector2(308-7*i,153+i*10)],Color(ORANGE,.5),7.)
	_line([Vector2(118,387),Vector2(491,381),Vector2(412,453),Vector2(198,447),Vector2(118,387)],boat,9.)
	_line([Vector2(318,385),Vector2(319,119),Vector2(154,356),Vector2(313,359),Vector2(479,345),Vector2(346,184)],ORANGE,8.)
	_line([Vector2(321,118),Vector2(256,102),Vector2(318,83),Vector2(319,127)],boat,6.)
	for p in [Vector2(227,413),Vector2(312,415),Vector2(385,412)]:
		draw_arc(p,14.,0.,TAU,19,INK,5.,true)
	_fish(Vector2(443,556),86.,SEA)
	_fish(Vector2(716,512),95.,Color("265b79"))
	_fish(Vector2(246,683),52.,Color("d85332"),true)
	draw_string(FONT,Vector2(524,783),"外 婆 的 海",0,-1,52,Color("965032"))
	# The long pencil ticks and the pencilled year belong to the same measure.
	for i in 7:
		var p := Vector2(1121,834-i*98)
		var drift := rng.randf_range(-3.,3.)
		_line([p-Vector2(176,drift),p+Vector2(18,0)],PENCIL,3.)
		_line([p+Vector2(-6,-9),p+Vector2(-3,7)],PENCIL,3.2)
		_pencil(p-Vector2(157,36),94+6*i,11.5,PENCIL)
		_pencil(p-Vector2(76,34),2000+i,9.,Color(PENCIL,.88))
	_shore()
	for j in 3300:
		var q := Vector2(rng.randf_range(0,1200),rng.randf_range(0,1200))
		draw_line(q,q+Vector2(1.8,.5),Color(INK,.087),.93)


# The little summer on the shore sits below the part used by the photo.
func _shore() -> void:
	for j in 5:
		var p := Vector2(68+180*j,922+15*sin(j*3.))
		var points := PackedVector2Array()
		for k in 30:
			points.append(p+Vector2(k*6,sin(k*PI/29.)*23))
		_line(points,Color("29889f"),5.2)
	for i in 39:
		var p := Vector2(rng.randf_range(74,1140),rng.randf_range(976,1152))
		_line([p,p+Vector2(6,-2)],Color("c4803d"),3.3)
	for x in [300,470]:
		var p := Vector2(x,1083)
		_line([p,p+Vector2(13,-96),p+Vector2(28,-99),p+Vector2(29,-81),
			p+Vector2(53,-80),p+Vector2(55,-96),p+Vector2(73,-96),p+Vector2(84,0)],ORANGE,6.)
	_line([Vector2(273,1086),Vector2(403,1080),Vector2(582,1088)],ORANGE,6.)
	_line([Vector2(378,1013),Vector2(479,1010)],ORANGE,5.)
	_line([Vector2(339,999),Vector2(337,942),Vector2(394,959),Vector2(338,974)],Color("bf3529"),7.)
	_line([Vector2(407,1084),Vector2(406,1046),Vector2(428,1027),Vector2(446,1049),Vector2(446,1084)],INK,5.)
	# Two hands and one little sheet of sea.
	for j in 2:
		var p := Vector2(698+j*334,976+55*j)
		var r := 31.-j*6.
		var dye := Color("246985") if j==0 else ORANGE
		var h := 97.-j*41.
		draw_arc(p,r,0.,TAU,34,INK,5.,true)
		for sign_x in [-1.,1.]:
			draw_circle(p+Vector2(sign_x*r*.39,-1),2.9,INK)
			_line([p+Vector2(0,r),p+Vector2(sign_x*h*.43,h),p+Vector2(0,h)],dye,7.)
			_line([p+Vector2(sign_x*h*.18,h),p+Vector2(sign_x*h*.2,h+36)],INK,5.)
			_line([p+Vector2(0,r+14),p+Vector2(sign_x*68,26)],INK,5.)
		draw_arc(p+Vector2(0,3),r*.33,.18,2.81,13,INK,3.,true)
		draw_arc(p,r+4,PI-.2,TAU+.28,22,INK,8.,true)
	for k in 5:
		_line([Vector2(766,1002+k*8),Vector2(854,1050+k*9),Vector2(964,1057+k*8)],Color(SEA,.86),4.)


class Marks extends Node2D:
	var strokes: Array = []
	var current := PackedVector2Array()
	var color := Color.WHITE
	var centimetres := -1
	var retrace := -1.

	func reset() -> void:
		strokes = []
		current.clear()
		centimetres = -1
		retrace = -1.

	func _wax(points: PackedVector2Array, dye: Color) -> void:
		if points.size()>=2:
			draw_polyline(points,Color(dye,.73),9.,true)
			draw_polyline(points,Color(dye,.92),4.,true)
		if points.size()>0:
			draw_circle(points[-1],4.4,dye)

	func _draw() -> void:
		for stroke in strokes:
			_wax(stroke.points,stroke.color)
		if retrace>=0.:
			var path := PackedVector2Array([Vector2(251,681),Vector2(490,572),Vector2(728,506)])
			if not strokes.is_empty():
				path = strokes[-1].points
			var i := roundi((path.size()-1)*retrace)
			var light := Color("ffd481")
			if i>0:
				draw_polyline(path.slice(0,i+1),Color(light,.68),11.,true)
			draw_circle(path[i],14.,Color(light,.49))
			draw_circle(path[i],7.,Color("fff8de"))
		_wax(current,color)
		if centimetres>=0:
			var v := Vector2(1121,834-(centimetres-94)*98./6.)
			var red := Color("c44c2b")
			draw_line(v+Vector2(-205,-1),v+Vector2(43,1),red,5.,true)
			draw_line(v+Vector2(12,-10),v+Vector2(15,13),red,5.,true)
			draw_string(FONT,v-Vector2(242,7),str(centimetres),HORIZONTAL_ALIGNMENT_LEFT,-1,34,red)
