extends RefCounted
## Motifs are laid out in a 200-unit sewing frame with the origin at the centre.
var pen: Node2D
const INK := Color("173e52")
const TEAL := Color("286365")
const BLUE := Color("29758a")
const GREEN := Color("438e80")
const SEA := Color("68bbba")
const AIR := Color("b9dfd5")
const FOAM := Color("fff3d7")
const PINK := Color("ffa576")
const GOLD := Color("eba342")
const GOLDEN := Color("ffd77a")
const EMBER := Color("db5638")
const RED := Color("a9342c")
const BROWN := Color("7d4429")


const CLEAR := Color.TRANSPARENT


func sew(target: Node2D, id: int, centre: Vector2, diameter: float) -> void:
	pen = target
	pen.draw_set_transform(centre,0.,Vector2.ONE*diameter/200.)
	match id:
		0: _jelly()
		1: _awning()
		2: _sparrow()
		3: _orange()
		4: _rooftops()
		5: _shirt()
		6: _school()
		7: _sail()
		8: _volcano()
		9: _islands()
		10: _light()
		11: _visitor()
		12: _letters()
		13: _chime()
		14: _ice()
		15: _phone()
		16: _shell_boat()
		17: _wind()
		18: _answer()
		19: _frame()
		20: _hand()
		21: _paw()
		22: _crest()
		23: _waiting()
		25: _alley_view()
		26: _horizon()
		27: _tide_glass()
		28: _two_summers()
		29: _purring()
		30: _spanners()
		31: _pegs()
		32: _bamboo_threads()
		33: _tea()
		34: _at_the_door()
		35: _wax()
		36: _cool_breeze()
		37: _gaze()
		38: _touch()
		39: _treasures()
		40: _all_floors()
	pen.draw_set_transform(Vector2.ZERO)
	pen = null


func _pts(q: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0,q.size(),2):
		p.append(Vector2(q[i],q[i+1]))
	return p


func _stitch(p: PackedVector2Array, c: Color, width: float) -> void:
	pen.draw_polyline(p,c,width,true)
	pen.draw_circle(p[0],width*.5,c)
	pen.draw_circle(p[-1],width*.5,c)


func _line(q: Array, c: Color, width := 5.) -> void:
	_stitch(_pts(q),c,width)


func _shape(p: PackedVector2Array, c: Color, outline := INK, width := 5.) -> void:
	pen.draw_colored_polygon(p,c)
	if outline.a>0.:
		p.append(p[0])
		pen.draw_polyline(p,outline,width,true)


func _patch(q: Array, c: Color, outline := INK, width := 5.) -> void:
	_shape(_pts(q),c,outline,width)


func _bezier(q: Array) -> PackedVector2Array:
	var p := _pts(q)
	var curve := PackedVector2Array([p[0]])
	for i in range(0,p.size()-1,3):
		for j in range(1,15):
			curve.append(p[i].bezier_interpolate(p[i+1],p[i+2],p[i+3],j/14.))
	return curve


func _thread(q: Array, c: Color, width := 5.) -> void:
	_stitch(_bezier(q),c,width)


func _petal(q: Array, c: Color, outline := INK, width := 5.) -> void:
	_shape(_bezier(q),c,outline,width)


func _oval(x: float,y: float,rx: float,ry: float,c: Color,edge := CLEAR,width := 5.,angle := .0) -> void:
	var p := PackedVector2Array()
	for step in 44:
		var q := Vector2.from_angle(TAU*step/44.)*Vector2(rx,ry)
		p.append(Vector2(x,y)+q.rotated(angle))
	_shape(p,c,edge,width)


func _dot(x: float, y: float, radius: float, color: Color) -> void:
	pen.draw_circle(Vector2(x,y),radius,color,true,-1.,true)


func _star(x: float,y: float,r: float,c := GOLD) -> void:
	var points := PackedVector2Array()
	for j in 8:
		points.append(Vector2(x,y)+Vector2.from_angle(PI*.25*j)*r*(.32 if j%2 else 1.))
	_shape(points,c,CLEAR)


func _swash(x: float,y: float,r: float,color := BLUE,weight := 5.) -> void:
	_thread([x-r,y,x-r*.46,y-r*.38,x+r*.22,y+r*.42,x+r,y-r*.073],color,weight)


func _fish(x: float,y: float,r: float,a: float,warm := false) -> void:
	var edge := RED if warm else INK
	var dye := EMBER if warm else SEA
	var body := PackedVector2Array()
	var tail := PackedVector2Array()
	var centre := Vector2(x,y)
	for point in _bezier([-31,0,-16,-22,15,-23,39,0,16,20,-16,18,-31,0]):
		body.append(centre+(point*r).rotated(a))
	for point in _pts([-31,1,-51,-18,-44,1,-51,16,-27,2]):
		tail.append(centre+(point*r).rotated(a))
	_shape(tail,PINK if warm else BLUE,edge,3.7*r)
	_shape(body,dye,edge,4.3*r)
	var eye := centre+Vector2(19,-3).rotated(a)*r
	_dot(eye.x,eye.y,4.9*r,FOAM)
	_dot(eye.x,eye.y,2.8*r,INK)
	for j in 3:
		var u := centre+Vector2(-14+8*j,-6).rotated(a)*r
		_stitch([u,u+Vector2(-3,10).rotated(a)*r],GOLDEN if warm else FOAM,2.7*r)


func _jelly() -> void:
	for i in 5:
		var x := -43.+i*21.
		var y := 54.+24.*sin(i*2.33+1.1)
		_thread([x,3,x+11,23,x-31,27,x-13,y-8,x-8,y,x,y-4,x-4,y+6],TEAL if i%2 else BLUE,6.)
	_petal([-68,4,-62,-96,60,-107,68,-4,54,26,36,5,22,17,8,29,-8,12,-23,20,-38,27,-57,20,-68,4],SEA)
	_petal([-60,-5,-48,-85,45,-91,58,-6,30,-13,-26,-16,-60,-5],AIR,BLUE,4.)
	for i in 9:
		var p := Vector2.from_angle(PI+.29*i+.335)*55.
		_line([0,-10,p.x,p.y-11],BLUE,3.)
	_swash(.0,-3,66,TEAL,6.)
	_dot(0,-11,13,INK)
	_dot(0,-11,8,GOLD)
	_dot(-2,-14,3,FOAM)
	_dot(64,38,5,BLUE)
	_oval(77,18,5,5,AIR,BLUE,3.)
	_star(-63,-52,13)


func _awning() -> void:
	_thread([22,19,49,65,82,31,85,71],INK,5.)
	_petal([-84,-25,-53,-73,-36,-27,-10,-41,32,-64,47,-12,83,-50,77,-7,75,4,53,11,48,33,28,43,16,37,-2,61,-24,50,-30,40,-60,39,-51,7,-68,5],AIR)
	_petal([-75,-30,-32,-58,-44,-15,-15,-23,-13,-8,-41,19,-48,23,-50,-9,-67,0,-75,-30],GREEN,CLEAR)
	_petal([19,-37,38,-42,57,-17,76,-36,70,-2,45,12,37,22,36,-14,15,-18,19,-37],GREEN,CLEAR)
	_petal([-29,39,-32,-6,-15,-19,0,-42,4,-14,20,4,21,37,4,52,-18,52,-29,39],GREEN,CLEAR)
	_thread([-69,2,-54,2,-55,39,-29,40,-11,57,7,52,18,37,35,46,50,28,55,10],INK,6.)
	_thread([-63,-31,-39,-46,-26,-12,4,-36,26,-48,44,-17,66,-35],FOAM,5.)
	_swash(-20,72,35,SEA)
	_star(-53,52,8,BLUE)
	_star(60,-65,11)


func _sparrow() -> void:
	_thread([-85,31,-49,53,22,64,84,16],INK,6.)
	_line([-14,14,-2,43,-11,51],BROWN)
	_line([10,13,22,37,14,46],BROWN)
	_patch([-37,6,-84,-18,-70,8,-83,16,-36,25],TEAL)
	_petal([-61,1,-45,-25,0,-20,15,-42,44,-75,82,-40,62,-16,54,27,-15,64,-61,1],GOLDEN)
	_petal([-55,-1,-24,-9,-47,-42,-51,-74,-19,-61,18,-34,5,-7,-5,24,-41,25,-55,-1],BROWN)
	for i in 3:
		_thread([-40+12*i,-47+i*11,-33+8*i,-25,-26+11*i,-14,-22+8*i,3],PINK,4.)
	_oval(37,-30,26,22,INK)
	_oval(47,-33,13,11,FOAM)
	_dot(50,-35,5,INK)
	_dot(35,-14,7,EMBER)
	_patch([65,-37,85,-26,65,-21],GOLD,INK,3.)
	_swash(-7,70,63,BLUE)
	_star(-71,-45,11)


func _orange() -> void:
	_oval(-5,8,59,57,GOLD,RED,5.)
	_petal([-48,20,-22,55,22,45,50,1,50,50,-21,83,-48,20],EMBER,CLEAR)
	_thread([-45,-9,-42,-24,-26,-34,-13,-34],GOLDEN,8.)
	_thread([-2,-38,-11,-59,1,-67,-4,-81],TEAL,6.)
	_petal([-3,-58,16,-91,46,-83,64,-74,43,-50,19,-40,-3,-58],GREEN,TEAL,4.)
	_thread([0,-58,14,-57,25,-63,44,-69],AIR,3.)
	for i in 6:
		_dot(5+(i%3)*12,4+floorf(i/3.)*11-i*2.1,2.7,EMBER)
	_swash(1,47,82,INK,11.)
	_swash(1,45,81,SEA,5.)
	_swash(-13,66,45)
	_star(-64,-47,13)
	_star(68,22,9,TEAL)


func _rooftops() -> void:
	_patch([-80,79,-80,49,-40,25,1,53,37,34,77,54,77,79],GOLDEN,BROWN,4.)
	_line([-87,51,-40,20,1,49,37,30,85,52],EMBER,9.)
	for i in 6:
		_line([-64+i*25,57,-64+i*25,72],TEAL,7.)
	_petal([-70,24,-41,13,-49,-67,19,-63,54,-60,83,-32,69,-13,51,11,18,4,-10,-1,-47,-2,-33,28,-70,24],BLUE)
	_petal([67,-19,50,6,12,-6,-11,-6,3,-22,44,-21,67,-19],AIR,CLEAR)
	_petal([-29,3,-52,12,-80,-15,-84,0,-85,28,-57,36,-50,29],TEAL)
	_dot(38,-34,6,INK)
	_dot(40,-36,2.4,FOAM)
	_thread([-1,-58,-6,-78,-12,-76,-19,-77],SEA,5.)
	_thread([6,-60,9,-72,19,-77,23,-76],SEA,5.)
	_star(67,17,11)


func _shirt() -> void:
	_patch([-83,-35,-42,-70,-19,-76,24,-75,49,-61,84,-27,59,1,40,-11,49,68,-44,67,-38,-13,-61,-1],AIR,INK,6.)
	_patch([-18,-75,-1,-42,23,-74],TEAL)
	_line([-79,-26,-58,-7],BLUE)
	_line([56,-6,78,-28],BLUE)
	_line([-39,55,42,57],BLUE,4.)
	_line([0,-40,-3,5],BLUE,4.)
	_dot(-1,-25,3,EMBER)
	_dot(-1,-11,3,EMBER)
	_thread([-65,5,-39,9,-8,48,36,16,61,-2,76,24,85,12],TEAL,10.)
	_thread([-58,21,-24,22,-2,62,45,27],BLUE,4.)
	_petal([45,25,38,5,47,-9,60,-20,63,-6,64,1,59,10,70,5,82,9,87,21,72,27,62,31,45,25],BLUE)
	_star(-61,46,11)


func _school() -> void:
	_fish(27,-51,1.15,-.13)
	_fish(3,1,1.16,.04)
	_fish(-38,56,.85,-.13,true)
	_dot(73,-9,6,SEA)
	_oval(65,17,5,5,CLEAR,SEA,3.)
	_star(-47,-44,11)
	_thread([13,53,36,57,60,39,79,36],TEAL,4.)


func _sail() -> void:
	_patch([-70,-67,67,-62,79,72,-81,67],AIR,TEAL)
	for side in [-1,1]:
		_line([side*60,-54,side*67,56],GREEN,3.)
		_line([-60,side*52,60,side*54],GREEN,3.)
	_patch([-44,19,49,19,31,38,-30,38],EMBER,RED,4.)
	_patch([-39,10,-4,-33,-4,10],FOAM,BLUE,4.)
	_patch([9,-37,37,10,9,10],GOLD,RED,4.)
	_line([1,-47,1,16],INK,4.)
	_swash(0,44,44)
	_line([38,70,69,34],BROWN,5.)
	_thread([63,42,82,26,94,59,81,81],RED,4.)


func _volcano() -> void:
	_oval(0,3,78,21,SEA,INK)
	_patch([-47,9,-19,-46,17,-47,46,8],BROWN,RED,5.)
	_patch([-20,-47,-31,-21,-18,-28,-9,-15,3,-38,18,-29,30,-20,18,-46],EMBER,RED,3.)
	_oval(0,-46,18,6,GOLDEN,EMBER,4.)
	_thread([-7,-56,-20,-69,-23,-76,-36,-75],EMBER,7.)
	_thread([9,-56,15,-76,32,-64,31,-80],GOLD,6.)
	_dot(3,-77,6,EMBER)
	_petal([-79,3,-71,84,70,86,79,3,42,22,-41,23,-79,3],FOAM)
	_thread([-65,21,-48,37,56,35,68,20],BLUE,5.)
	for i in 5:
		_oval((i-2)*20,45-absf(i-2)*4,5,7,BLUE)
	_line([-27,69,27,69],TEAL,7.)


func _islands() -> void:
	_oval(-19,21,65,33,SEA,BLUE)
	_oval(-19,16,63,29,GREEN,TEAL,4.)
	_oval(-19,16,38,14,AIR,TEAL,4.)
	_oval(38,-29,39,24,GREEN,INK,4.,-.23)
	_oval(38,-30,21,10,AIR,TEAL,3.,-.23)
	_oval(52,46,30,18,GREEN,TEAL)
	_oval(52,46,15,7,AIR)
	_line([-34,17,-34,-64],BROWN,5.)
	_patch([-34,-63,8,-50,-34,-35],EMBER,RED,3.)
	_swash(-27,66,49,BLUE)
	_star(71,11,10)


func _light() -> void:
	_patch([-19,-57,5,-66,79,-50,77,-19,11,-44],GOLDEN,GOLD,3.)
	_patch([-60,46,-44,-40,-17,-41,0,46],FOAM)
	_patch([-53,14,-50,-6,-11,-21,-7,1],EMBER,RED,3.)
	_patch([-48,-40,-48,-64,-13,-64,-13,-39],GOLDEN)
	_patch([-55,-65,-31,-85,-5,-65],EMBER,BROWN,4.)
	_line([-55,-37,-5,-37],TEAL,6.)
	_line([-30,-61,-30,-44],BROWN,4.)
	_line([-70,46,10,46],INK,8.)
	_patch([-8,12,74,15,51,42,17,39],FOAM,BLUE,4.)
	_patch([9,13,42,-12,54,15],AIR,BLUE,4.)
	_swash(14,57,74,TEAL,6.)
	_swash(-29,72,46,BLUE,4.)


func _visitor() -> void:
	_thread([-80,40,-67,19,-34,24,-25,43,-14,67,50,48,74,37],TEAL,8.)
	_thread([-45,64,-14,83,15,68,32,68],SEA,5.)
	_fish(4,-9,1.66,-.47,true)
	_thread([-43,24,-46,2,-73,0,-76,10],BLUE,5.)
	_oval(54,-62,7,7,AIR,BLUE,3.)
	_dot(29,-68,4,TEAL)
	_star(-30,-50,12)


func _letters() -> void:
	for i in 3:
		var y := -71+i*35.
		var x := (i-1)*11.
		_patch([x-60,y,x+60,y,x+60,y+73,x-60,y+73],FOAM if i!=1 else AIR)
		_line([x-58,y+2,x,y+42,x+58,y+2],TEAL,5.)
		_line([x-58,y+71,x-13,y+36],BLUE,3.)
		_line([x+58,y+71,x+13,y+36],BLUE,3.)
		_line([x-44,y+13,x-12,y+13],GOLD,4.)
	_line([-68,15,81,58],RED,5.)
	_oval(11,39,14,14,EMBER,RED,4.)
	_star(11,39,10,GOLDEN)


func _chime() -> void:
	_thread([-28,-73,-2,-79,-2,-68,-2,-59],BROWN,5.)
	_petal([-53,8,-55,-31,-39,-57,-2,-57,37,-57,49,-31,52,6,23,-4,-30,-4,-53,8],SEA)
	_thread([-37,-14,-37,-33,-23,-41,-11,-44],AIR,6.)
	_oval(0,6,54,13,BLUE,INK,4.)
	_dot(2,9,9,GOLDEN)
	_line([2,10,10,36],BROWN,4.)
	_patch([-4,33,22,29,38,72,9,81],PINK,RED,4.)
	_line([7,44,16,42],RED,3.)
	_line([12,55,21,51],RED,3.)
	for d: float in [-1.,1.]:
		_thread([60*d,-30,68*d,-23,67*d,-12,64*d,-6],GOLD,5.)
		_thread([71*d,-41,81*d,-30,83*d,-12,78*d,-2],TEAL,4.)
	_star(-32,48,14)


func _ice() -> void:
	_petal([6,17,16,5,26,6,30,14,34,27,48,61,45,71,42,81,29,80,26,72],GOLDEN,BROWN,5.)
	_petal([-34,45,-40,45,-45,38,-47,28,-49,16,-62,-40,-55,-51,-40,-80,12,-92,26,-57,31,-40,38,12,43,19,50,37,16,30,7,36],GOLD,RED,6.)
	_thread([-38,-40,-33,-20,-27,-1,-23,16],GOLDEN,9.)
	_thread([-6,-49,-4,-31,5,-6,9,5],GOLDEN,9.)
	_thread([-31,17,-16,43,0,15,22,18],EMBER,6.)
	_petal([-50,50,-58,62,-64,67,-59,74,-46,81,-43,68,-50,50],SEA,BLUE,3.)
	_star(60,-26,16)
	_star(68,4,7,TEAL)


func _phone() -> void:
	_thread([53,-34,98,-23,96,4,62,14,16,29,25,52,60,56],INK,5.)
	_patch([-46,-22,45,-22,72,31,74,57,63,66,-65,66,-73,57,-72,31],EMBER,RED,6.)
	_line([-64,51,62,51],RED,6.)
	_oval(0,15,38,28,FOAM,RED,5.)
	for i in 9:
		var a := Vector2.from_angle(TAU*i/10.)
		_dot(28*a.x,14+20*a.y,4,RED)
	_oval(0,15,13,9,GOLD,RED,3.)
	_petal([-75,-25,-75,-69,-38,-67,1,-67,47,-67,76,-65,76,-23,72,-12,46,-15,43,-23,39,-44,-42,-44,-43,-23,-47,-9,-75,-14,-75,-25],EMBER,RED,6.)
	_thread([-61,-42,-52,-62,-3,-58,21,-59],PINK,5.)
	_line([-70,-31,-46,-31],RED,5.)
	_line([46,-31,71,-31],RED,5.)


func _shell_boat() -> void:
	_petal([-23,-26,-65,-24,-74,-64,-38,-72,-5,-82,10,-51,5,-27,6,-10,14,-4,17,1,-5,-15,-14,-10,-23,-26],GOLDEN,BROWN,4.)
	_thread([-15,-35,-8,-67,-56,-72,-54,-47,-56,-32,-33,-31,-33,-44,-28,-54,-43,-55,-41,-48],EMBER,5.)
	_line([5,-33,5,23],TEAL,5.)
	_patch([16,-39,64,11,16,11],EMBER,RED,4.)
	_patch([-5,-15,-46,12,-5,12],FOAM,TEAL,4.)
	_patch([-58,22,73,22,43,52,-41,52],BLUE,INK)
	_line([-47,32,57,32],AIR,4.)
	_swash(-9,60,72,TEAL,7.)
	_swash(14,74,34,SEA,4.)
	_star(61,-44,10)


func _wind() -> void:
	_dot(23,-31,34,GOLD)
	for j in 6:
		var v := Vector2.from_angle(PI+.56*j)
		_line([23+v.x*41,-31+v.y*41,23+v.x*51,-31+v.y*51],GOLD,5.)
	_petal([-77,-6,-56,5,-38,-35,-6,-17,21,-2,38,6,74,-19,74,21,63,27,82,34,39,66,21,21,-23,47,-34,56,-61,44,-76,57,-67,27,-64,1,-77,-6],AIR,TEAL)
	_thread([-60,7,-32,-23,13,29,51,4],SEA,5.)
	_thread([-57,42,-31,30,-5,39,13,29,36,20,55,45,68,30],BLUE,4.)
	_thread([-87,-28,-63,-31,-31,-42,-52,-58,-62,-64,-76,-48,-65,-44],BLUE,6.)
	_thread([78,53,50,74,-8,42,-4,67,-2,83,29,84,24,67],TEAL,6.)


func _answer() -> void:
	_petal([-24,12,-64,9,-73,-49,-31,-61,6,-71,29,-52,38,-26,47,-2,26,22,22,35,6,33,-11,18,-24,12],AIR,TEAL)
	_thread([13,9,57,-57,-43,-76,-49,-24,-53,11,2,9,3,-21,4,-49,-31,-44,-28,-23,-26,-14,-13,-13,-12,-24],BLUE,6.)
	_line([-80,60,71,28],BROWN,17.)
	_line([-78,57,70,25],GOLD,7.)
	for k in 3:
		_dot(-57+k*26,45-k*5,6,FOAM)
	_star(59,-3,18,EMBER)
	_dot(63,45,7,EMBER)
	_swash(4,71,40,SEA,4.)


func _frame() -> void:
	_patch([-82,-64,79,-64,79,66,-82,66],GOLD,BROWN,5.)
	_patch([-67,-52,66,-52,66,52,-67,52],AIR,TEAL,4.)
	_dot(-40,-23,14,GOLD)
	_swash(-3,20,55,BLUE,4.)
	_swash(5,35,52,SEA,4.)
	_fish(14,-15,.77,-.14,true)
	_line([-81,-62,-68,-52],BROWN,3.)
	_line([79,-62,67,-52],BROWN,3.)
	for i in 4:
		_line([-57,9-i*8,-47,9-i*8],TEAL,3.)
	_star(68,57,15,GOLDEN)


func _hand() -> void:
	_fish(-3,-42,1.19,.14,true)
	_petal([-76,66,-50,24,-37,30,-8,11,9,4,15,17,3,26,32,28,39,16,60,-8,68,-16,83,-11,77,4,66,26,43,50,18,56,-1,61,-25,49,-37,78],PINK,BROWN,5.)
	_thread([-15,32,-2,21,2,28,30,23,44,22,51,25,54,31],BROWN,4.)
	_patch([-86,67,-65,42,-31,66,-43,83],TEAL,INK,4.)
	_star(-57,-10,10)
	_star(49,-14,8)


func _paw() -> void:
	_petal([-62,72,-56,49,-71,36,-67,7,-63,-19,-42,-24,-20,-11,-19,-47,21,-55,35,-25,69,-51,87,-16,72,13,65,53,39,46,36,74],GOLD,BROWN,6.)
	_oval(-44,8,12,16,EMBER,RED,3.,-.23)
	_oval(4,-10,13,16,PINK,RED,3.,.14)
	_oval(49,-4,12,16,EMBER,RED,3.,.29)
	_petal([-27,51,-42,35,-8,8,6,11,26,13,51,46,21,50,4,39,-16,61,-27,51],EMBER,RED,3.)
	_star(1,29,20,FOAM)
	_star(-31,-51,17)
	_star(36,-63,10,SEA)


func _crest() -> void:
	_oval(32,-36,40,40,GOLDEN,GOLD,3.)
	_petal([-87,39,-60,37,-63,-60,-4,-52,17,-52,31,-31,26,-18,11,-33,-8,-24,-10,-9,-17,25,32,41,70,16,37,85,-42,84,-87,39],SEA,INK,5.)
	_thread([-74,40,-46,16,-43,-47,-8,-42,13,-38,9,-24,3,-24],FOAM,7.)
	_thread([-66,48,-45,24,-50,9,-35,-5,-39,21,9,81,59,33],BLUE,9.)
	_fish(41,-9,.83,.25,true)
	_star(-49,-50,11)
	_star(53,54,12)


func _waiting() -> void:
	for i in 13:
		var a := i*TAU/13.
		pen.draw_arc(Vector2.ZERO,61.,a,a+.26,9,Color("729a91"),5.,true)
	_thread([-36,47,-22,19,43,55,35,10,29,-21,-20,-13,-12,8,1,42,56,49,69,14],Color("b57952"),5.)
	_line([-24,-33,32,25],TEAL,8.)
	_line([-23,-33,-14,-25],FOAM,3.)


func _alley_view() -> void:
	# The two banks of the alley frame a strip of sunset and a little sail.
	_oval(7,16,24,24,GOLDEN,GOLD,4.)
	_patch([-80,-64,-42,-52,-42,59,-79,76],PINK,BROWN)
	_patch([83,-69,57,-48,57,51,82,67],SEA,TEAL)
	for j in 3:
		var y := -32.+31.*j
		_patch([-73,y-1,-56,y+2,-56,y+17,-73,y+16],FOAM,TEAL,3.)
		_line([-76,y+16,-52,y+18],RED,4.)
		_line([67,y+5,75,y+2],INK,6.)
	_line([-86,-63,-38,-47],RED,7.)
	_line([50,-45,85,-72],INK,7.)
	_thread([-64,-59,-11,-33,27,-31,76,-62],BROWN,4.)
	_patch([-38,-47,-11,-42,-12,-10,-44,-14],FOAM,BLUE,4.)
	_patch([13,-42,35,-45,43,-21,19,-16],EMBER,RED,4.)
	for x in [-33,-14,18,33]:
		_line([x-1,-52,x+1,-41],GOLD,4.)
	_swash(-1,30,60,BLUE,6.)
	_swash(-6,57,54,SEA,5.)
	_patch([-18,37,21,37,14,46,-11,46],TEAL)
	_patch([-13,31,6,7,6,31],FOAM,INK,3.)
	_star(9,-66,11)


func _horizon() -> void:
	# Brass spyglass aimed at the far shore.
	_oval(49,-47,28,28,GOLDEN,GOLD,4.)
	_patch([-68,8,29,-72,54,-35,-51,27],SEA,INK)
	_patch([-45,-16,5,-57,28,-18,-25,14],TEAL,INK,4.)
	_line([-33,-21,-3,-43],AIR,4.)
	_patch([-68,1,-54,-9,-35,19,-52,30],GOLD,BROWN,4.)
	_oval(38,-54,15,30,GOLD,BROWN,4.,-.62)
	_oval(42,-56,10,23,BLUE,INK,3.,-.62)
	_oval(39,-62,3,8,FOAM,CLEAR,1.,-.62)
	_line([-77,46,80,46],BLUE,5.)
	_petal([-11,44,6,40,4,26,17,27,31,11,47,19,51,29,72,28,67,38,80,45],GREEN,TEAL,4.)
	_swash(-29,64,47,SEA,6.)
	_thread([-76,-50,-68,-55,-59,-52,-54,-46,-52,-55,-44,-58,-37,-56],INK,4.)
	_star(73,-4,9)


func _tide_glass() -> void:
	_patch([-52,-65,53,-65,53,-31,10,1,53,36,53,68,-52,68,-52,36,-10,1,-52,-31],AIR,TEAL)
	_petal([-44,-42,-11,-54,20,-26,44,-43,41,-26,3,-10,1,3,-2,-12,-42,-27,-44,-42],SEA,BLUE,4.)
	_petal([-45,50,-17,57,-10,25,9,36,28,43,35,32,45,47,48,55,45,62,45,62,-6,62,-32,63,-45,62],BLUE,INK,4.)
	_swash(-4,51,31,AIR,4.)
	_dot(0,13,4,TEAL)
	_dot(0,26,3,GOLD)
	_patch([-62,-75,62,-75,62,-62,-62,-62],GOLD,BROWN,4.)
	_patch([-62,64,62,64,62,77,-62,77],GOLD,BROWN,4.)
	for s: float in [-1.,1.]:
		_line([s*62,-57,s*62,60],BROWN,4.)
	_star(-34,1,10,GOLD)
	_star(32,-8,8,EMBER)


func _two_summers() -> void:
	# Two different instants of the same view, like a pair of postage stamps.
	_patch([-82,-45,21,-78,53,18,-52,51],FOAM,BROWN)
	_patch([-70,-39,16,-66,42,12,-47,40],GOLDEN,GOLD,4.)
	_dot(-29,-22,17,EMBER)
	_thread([-60,2,-34,8,-25,-6,-12,-9],TEAL,5.)
	_line([-67,16,-35,10],SEA,5.)
	_patch([-23,-41,79,-27,67,75,-39,61],FOAM,TEAL)
	_patch([-13,-29,68,-18,57,63,-27,51],BLUE,INK,4.)
	_petal([13,-17,-6,-5,3,16,24,15,5,32,-15,8,0,-10],GOLDEN,CLEAR)
	_star(40,-3,10,GOLDEN)
	_star(51,12,5,FOAM)
	_thread([-22,34,2,21,14,49,57,30],AIR,6.)
	_swash(13,44,28,SEA,4.)
	_line([-32,31,-16,33],RED,4.)
	_line([-33,39,-17,41],RED,4.)


func _purring() -> void:
	_petal([-60,8,-74,-15,-65,-47,-63,-57,-47,-52,-36,-41,-27,-31,-11,-39,12,-36,24,-33,46,-52,53,-46,65,-53,72,-37,71,-5,62,6,87,84,-74,95,-60,8],GOLD,BROWN,6.)
	_patch([-56,-39,-40,-24,-55,-13],PINK,RED,3.)
	_patch([53,-36,39,-21,55,-12],PINK,RED,3.)
	for j in 3:
		_line([-15+j*15,-31,-12+j*13,-18+(j%2)*8],EMBER,6.)
	for s: float in [-1.,1.]:
		_thread([s*15,10,s*20,3,s*31,1,s*39,8],INK,6.)
		_oval(s*12,34,16,12,FOAM)
		_thread([0,31,s*2,40,s*10,43,s*17,36],BROWN,4.)
		_line([s*41,24,s*83,17],BROWN,4.)
		_line([s*42,34,s*80,41],BROWN,4.)
	_patch([-9,24,8,24,0,32],RED,RED,3.)
	for i in 3:
		var a := -28.+i*28.
		var b := -62.-12.*(i%2)
		_petal([a,b+10,a-5,b+4,a-15,b-1,a-9,b-8,a-6,b-12,a-1,b-10,a,b-6,
			a+3,b-13,a+11,b-11,a+11,b-5,a+12,b,a+6,b+4,a,b+10],EMBER,RED,2.)


func _spanners() -> void:
	_line([-82,-57,77,-57],BROWN,14.)
	_line([-77,-60,77,-60],GOLD,5.)
	for j in 6:
		var x := -68.+26.*j
		var y: float = [15,29,47,24,40,61][j]
		var metal := TEAL if j%2 else BLUE
		var end := x+6.*sin(j*2.63)
		_line([x,-45,end,y-8],INK,12.)
		_line([x,-45,end,y-8],SEA if j%2 else AIR,6.)
		_oval(x,-49,8,9,FOAM,metal,5.)
		_dot(x,-50,3.5,GOLD)
		pen.draw_arc(Vector2(end,y),9.,2.29,7.12,28,metal,6.,true)
	_star(-69,53,9,GOLD)
	_star(72,-18,7,EMBER)


func _pegs() -> void:
	_thread([-86,-4,-31,29,32,24,85,-9],BROWN,6.)
	for j in 3:
		var x := (j-1)*53.
		var slant := (j-1)*.195
		var y := -8. if j==1 else -19.
		var tint: Color = [GOLD,SEA,EMBER][j]
		var edge: Color = [BROWN,TEAL,RED][j]
		for s: float in [-1.,1.]:
			var points := PackedVector2Array()
			for p in [Vector2(16,-46),Vector2(6,-45),Vector2(0,6),Vector2(2,21),Vector2(0,52),Vector2(12,52),Vector2(14,10)]:
				points.append(Vector2(x,y)+Vector2(p.x*s,p.y).rotated(slant))
			_shape(points,tint,edge,4.)
		var spring := Vector2(x,y)+Vector2(0,6).rotated(slant)
		_oval(spring.x,spring.y,8,8,FOAM,INK,4.)
		_dot(spring.x,spring.y,3,TEAL)
	_star(-36,54,9,GOLD)
	_thread([2,56,7,65,19,70,28,62],BLUE,5.)
	_line([35,46,49,52],SEA,5.)


func _bamboo_threads() -> void:
	_line([-21,-84,-21,-65],RED,4.)
	_petal([-70,-47,-63,-78,19,-79,32,-47,17,-42,-44,-40,-70,-47],GOLD,BROWN,5.)
	for i in 4:
		var x := -55.+23.*i
		var y: float = [33,9,24,0][i]
		_line([x,-45,x,-26],BROWN,3.)
		_patch([x-7,-28,x+6,-28,x+8,y,x-5,y+5],GOLDEN if i%2 else GOLD,BROWN,4.)
		_line([x-5,-16,x+5,-16],RED,3.)
	_patch([3,12,70,4,79,65,9,78],FOAM,TEAL,5.)
	_line([11,19,63,12,70,58,16,68,11,19],SEA,3.)
	_fish(42,41,.57,-.24,true)
	_star(56,-27,11)
	_swash(-44,60,29,BLUE,4.)


func _tea() -> void:
	# The blue enamel kettle has a brass handle and a simmering reflection.
	_thread([-38,-25,-61,-93,42,-99,33,-23],TEAL,13.)
	_thread([-38,-25,-61,-93,42,-99,33,-23],GOLD,6.)
	_patch([-47,-6,-83,-26,-81,-43,-59,-41,-54,-28,-25,-16,-36,23],SEA,INK)
	_petal([-40,-30,-55,-12,-69,25,-46,51,-31,66,30,66,46,51,61,31,57,-11,39,-30],AIR,INK)
	_oval(-1,-27,43,11,TEAL,INK,4.)
	_oval(-1,-36,12,8,GOLD,BROWN,4.)
	_thread([-48,34,-29,49,24,45,43,34],BLUE,5.)
	_oval(-9,-1,11,14,FOAM)
	_line([76,-59,19,50],INK,10.)
	_line([75,-59,20,49],GOLDEN,4.)
	_oval(15,52,20,28,BLUE,INK,4.,.51)
	_thread([2,47,1,59,3,66,13,69],AIR,4.)
	_star(63,25,14)
	_thread([-75,-52,-58,-62,-76,-68,-66,-78],BLUE,4.)


func _at_the_door() -> void:
	_patch([-68,65,-68,-67,29,-67,29,65],GOLDEN,TEAL,6.)
	_patch([-60,-58,1,-33,1,79,-60,59],GREEN,INK,5.)
	_line([-49,-40,-10,-24,-10,61,-49,48,-49,-40],SEA,4.)
	_oval(-14,18,6,8,GOLDEN,BROWN,3.)
	_line([-74,68,55,68],TEAL,6.)
	for j in 3:
		var r := 15.+15.*j
		pen.draw_arc(Vector2(36,-3),r,-1.15,1.15,30,BLUE if j%2 else TEAL,5.,true)
	_star(46,-48,9,GOLD)
	_dot(35,-3,5,EMBER)


func _wax() -> void:
	_thread([-66,70,-18,47,27,83,74,33],BLUE,6.)
	_thread([-60,79,-2,65,24,88,80,48],EMBER,5.)
	for i in 4:
		var base := Vector2(-58.+30.*i,51.-7.*i)
		var ink: Color = [GREEN,GOLD,EMBER,BLUE][i]
		var length: float = [91.,114.,103.,82.][i]
		var angle := -.09+.207*i
		var v := Vector2.UP.rotated(angle)
		var h := Vector2.RIGHT.rotated(angle)
		var a := base-v*4.
		var b := base+v*length
		_shape([a-h*11,a+h*11,b+h*11,b+v*20,b-h*11],ink,INK,4.)
		_shape([a-h*10+v*12,a+h*10+v*12,b+h*10-v*13,b-h*10-v*13],ink.lightened(.39),CLEAR)
		for strip in [19.,length-18.]:
			_stitch([a-h*9+v*strip,a+h*9+v*strip],ink,4.)
		_stitch([b-v*9-h*8,b-v*9+h*8],FOAM,3.)


func _cool_breeze() -> void:
	_patch([-62,70,-56,55,-34,50,-27,5,-12,8,-12,51,11,60,17,70],GREEN,TEAL,5.)
	_oval(-21,-16,59,59,AIR,TEAL,5.)
	for j in 3:
		var rot := j*TAU/3.-.46
		var wing := PackedVector2Array()
		for pt in _bezier([0,-3,-6,-22,9,-54,32,-36,55,-16,25,-17,3,5]):
			wing.append(Vector2(-21,-16)+pt.rotated(rot))
		_shape(wing,BLUE,INK,3.)
	_oval(-21,-16,45,45,CLEAR,TEAL,2.5)
	_oval(-21,-16,11,11,GOLD,BROWN,4.)
	_petal([4,20,2,95,85,89,87,20],GREEN,TEAL,5.)
	_petal([11,22,14,77,75,78,80,22],EMBER,FOAM,4.)
	for i in 4:
		_oval(27.+i*12,36.+8.*sin(i),2.5,4.7,INK,CLEAR,1.,.24*i-.4)
	_thread([48,-31,66,-35,65,-54,79,-49],TEAL,5.)
	_thread([49,-14,63,-9,71,-16,79,-24],SEA,4.)


func _gaze() -> void:
	_petal([-87,2,-52,-44,-6,-61,44,-32,61,-23,74,-10,87,1,31,63,-36,66,-87,2],FOAM,TEAL,6.)
	_oval(0,0,42,42,SEA,BLUE,5.)
	_oval(0,-2,25,25,INK)
	_dot(11,-11,8,FOAM)
	_dot(-10,8,4,AIR)
	for j in 5:
		var v := Vector2.from_angle(-PI*.5+(j-2)*.45)
		_stitch([v*57.,v*72.],TEAL,5.)
	_star(73,-39,11,GOLD)
	_swash(.0,66,54,BLUE,5.)


func _touch() -> void:
	for ring in 3:
		var r := 27.+15.*ring
		pen.draw_arc(Vector2(-17,-19),r,.92,6.35,52,[GOLD,SEA,BLUE][ring],6.,true)
	_dot(-17,-19,12,EMBER)
	_petal([3,79,-7,60,-17,47,-31,36,-41,25,-32,15,-22,19,-13,22,-8,31,-2,32,-10,9,-32,-13,-20,-21,-9,-31,-2,-9,15,7,22,-2,32,-6,40,6,51,0,59,8,61,20,73,18,77,24,76,40,76,50,62,62,59,67],PINK,BROWN,4.)
	_line([14,7,21,18],BROWN,4.)
	_line([39,6,44,17],BROWN,4.)
	_patch([-2,74,60,55,68,71,7,88],BLUE,INK,4.)
	_star(58,-54,9,GOLD)


func _treasures() -> void:
	# Three souvenirs peeking out from a cloth bag.
	_line([-17,4,-27,-54],GREEN,6.)
	_petal([-23,-21,-38,-21,-57,-26,-60,-41,-35,-47,-26,-39,-23,-21],GREEN,TEAL,4.)
	for i in 5:
		var v := Vector2(-27,-54)+Vector2.from_angle(i*TAU/5.)*16.
		_oval(v.x,v.y,12,12,FOAM,TEAL,3.)
	_dot(-27,-54,10,GOLD)
	_patch([15,-5,15,-49,39,-63,62,-59,68,-36,52,-5],GOLDEN,BROWN,4.)
	_line([27,-8,35,-36,38,-51],GOLD,4.)
	_line([44,-7,54,-48],GOLD,4.)
	_line([64,-43,58,-32],GOLD,4.)
	_line([23,-23,53,-12],BROWN,4.)
	_petal([-72,-12,-11,-1,47,-28,71,-12,76,15,66,49,59,69,22,81,-21,76,-56,69,-75,38,-75,21,-72,-12],PINK,RED,5.)
	_thread([-64,6,-39,14,21,-4,63,5],FOAM,5.)
	_fish(0,40,1.02,-.05)
	_star(5,-41,10,TEAL)
	_star(-72,-62,8)


func _all_floors() -> void:
	_patch([-45,75,-45,-69,40,-69,40,75],FOAM,BROWN)
	_patch([-54,-67,-39,-80,29,-80,45,-67],EMBER,RED,4.)
	_line([-51,-65,47,-65],TEAL,6.)
	for i in 6:
		var y := 59.-21.*i
		var left := -34. if i%2 else -8.
		_patch([left,y-11,left+28,y-11,left+28,y+3,left,y+3],GOLDEN if i%2 else SEA,TEAL,3.)
		_line([left-5,y+5,left+33,y+5],TEAL,4.)
		_line([left+13,y-10,left+13,y+2],TEAL,2.4)
	_thread([-73,65,-81,32,-59,34,-58,7,-56,-21,-79,-37,-65,-60],BLUE,5.)
	_thread([75,42,47,19,76,-21,53,-53],EMBER,6.)
	_star(56,-71,12,GOLD)
	_swash(.0,76,68,TEAL,6.)
