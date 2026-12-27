extends "res://world/details/surface.gd"
## Turned glass, tin and fruit share the same local, cylindrical paint coordinates.
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const PAPER := Color("f0dbae")
const STEEL := Color("9b9570")
const TURMERIC := Color("cd832f")
const SEA := Color("317a79")
const SODA := Color("7cc2aa")
const JADE := Color("637d4c")
const AZURE := Color("4181a1")
const PEACH := Color("e58848")
const CHERRY := Color("b43f27")
enum { MILK, SODA_POP, SAUCE, PRESERVES, TIN, JUG, STOPPER, CAP, CORK, FRUIT, LEAF }
const PROFILE := [
	[Vector2(.835,0),Vector2(.951,.018),Vector2(1,.086),Vector2(1,.538),
		Vector2(.934,.609),Vector2(.61,.689),Vector2(.508,.79),Vector2(.507,.893),
		Vector2(.598,.915),Vector2(.59,.953),Vector2(0,.953)],
	[Vector2(.804,0),Vector2(.955,.023),Vector2(.981,.11),Vector2(.94,.22),
		Vector2(.93,.44),Vector2(1,.51),Vector2(.976,.62),Vector2(.717,.686),
		Vector2(.39,.779),Vector2(.332,.881),Vector2(.41,.926),Vector2(.405,.967),Vector2(0,.967)],
	[Vector2(.865,0),Vector2(.951,.014),Vector2(.989,.068),Vector2(1,.56),
		Vector2(.98,.622),Vector2(.86,.659),Vector2(.46,.719),Vector2(.40,.87),
		Vector2(.432,.889),Vector2(.429,.922),Vector2(.204,.929)],
	[Vector2(.76,0),Vector2(.959,.038),Vector2(1,.166),Vector2(.974,.732),
		Vector2(.899,.811),Vector2(.781,.832),Vector2(.761,.92),Vector2(0,.92)],
	[Vector2(.904,0),Vector2(1,.017),Vector2(.997,.051),Vector2(.943,.063),
		Vector2(.943,.939),Vector2(.991,.953),Vector2(.991,.977),Vector2(.930,.993),
		Vector2(.901,.966),Vector2(0,.966)],
	[Vector2(.56,0),Vector2(.63,.025),Vector2(.611,.104),Vector2(.883,.282),
		Vector2(.996,.464),Vector2(.987,.578),Vector2(.872,.672),Vector2(.562,.741),
		Vector2(.492,.865),Vector2(.572,.885),Vector2(.571,.924),Vector2(.267,.924)]
]


func _turn(p: Vector3, radius: float, height: float, path: Array, hue: Color,
		material: int, rotation: float, seed_value: float, count := 44) -> void:
	var first := vertices.size()
	for j in path.size():
		var a: Vector2 = path[maxi(j-1,0)]
		var b: Vector2 = path[mini(j+1,path.size()-1)]
		var here: Vector2 = path[j]
		var bevel := Vector2((b.y-a.y)*height,(a.x-b.x)*radius).normalized()
		for i in count+1:
			var u := i/float(count)
			var angle := TAU*(u-.5)+rotation
			var lateral := Vector3(sin(angle),0,cos(angle))
			var normal := (bevel.x*lateral+bevel.y*U).normalized()
			var r := radius*here.x
			if material==CAP:
				r *= .974+.026*cos(24.*angle)
			elif material==FRUIT:
				r *= 1.+.024*sin(5.*angle+seed_value)
			var point := p+lateral*r+U*here.y*height
			vertex(point,normal,hue,Vector2(u,here.y),Vector2(material,seed_value))
			if i>0 and j>0:
				var k := first + (count+1)*j+i
				quad(k-count-2,k-1,k,k-count-1)


func _bottle(p: Vector3, kind: int, radius: float, height: float, hue: Color, variant: int) -> void:
	var angle := .24*sin(float(variant)*2.74)
	_turn(p,radius,height,PROFILE[kind],hue,kind,angle,variant)
	if kind == TIN:
		return
	var r: float = [.614,.437,.449,.845,.944,.355][kind]*radius
	var cap: Color = [CHERRY,STEEL,CHERRY,TURMERIC,JADE,Color("c7a264")][kind]
	var y: float = [.944,.948,.905,.875,.95,.888][kind]
	var lid := p+U*height*y
	if kind==JUG:
		_turn(lid,r,height*.12,[Vector2(.75,0),Vector2(1,1),Vector2(0,1)],cap,CORK,angle,variant)
	else:
		_turn(lid,r,height*(1.-y),[Vector2(1.,0),Vector2(1.,.14),Vector2(.963,.42),
			Vector2(.917,.86),Vector2(.81,1.),Vector2(0,1.)],cap,CAP,angle,variant,72)
	if kind==JUG:
		var last := p+X*radius*.52+U*height*.781
		for j in range(1,17):
			var f := float(j)/16.
			var at := p+X*radius*(.491+.455*f+.658*sin(PI*f))+U*height*(.784-.432*f)
			rod(last,at,.011,hue,9)
			last=at


func row(left: Vector3, shelf: int) -> void:
	var inventory := [
		[[.118,TIN,.093,.147,JADE],[.331,TIN,.094,.147,JADE],[.562,JUG,.102,.269,PEACH],
		 [1.083,PRESERVES,.096,.197,CHERRY],
		 [1.332,PRESERVES,.094,.188,TURMERIC],[1.607,SAUCE,.064,.309,CHERRY]],
		[[.113,SAUCE,.058,.305,CHERRY],[.266,SAUCE,.057,.305,CHERRY],
		 [.469,SODA_POP,.054,.334,SODA],[.663,SODA_POP,.052,.32,AZURE],
		 [1.051,MILK,.064,.295,PAPER],[1.234,MILK,.063,.295,PAPER],[1.561,JUG,.101,.291,JADE]],
		[[.102,PRESERVES,.087,.178,CHERRY],[.366,PRESERVES,.10,.217,TURMERIC],[.618,MILK,.085,.291,PAPER],
		 [1.075,TIN,.095,.173,PEACH],[1.305,TIN,.095,.173,AZURE],
		 [1.558,SODA_POP,.059,.321,SODA],[1.706,SODA_POP,.059,.321,SODA]],
		[[.166,JUG,.104,.273,SEA],[.494,PRESERVES,.098,.194,CHERRY],[.719,TIN,.088,.215,PAPER],
		 [1.065,SAUCE,.064,.316,CHERRY],[1.25,SAUCE,.06,.276,TURMERIC],
		 [1.459,MILK,.062,.268,PAPER],[1.622,MILK,.063,.268,PAPER]]
	]
	var i := 0
	for item in inventory[shelf]:
		var spot := left+X*float(item[0])
		_bottle(spot,item[1],item[2],item[3],item[4],i+3*shelf)
		if item[1]==TIN and (shelf==0 or shelf==2):
			_bottle(spot+U*float(item[3])*.992,item[1],item[2],item[3],SEA if i%2 else PEACH,7+i+shelf)
		i += 1


func fruit(p: Vector3, ripe: bool, seed_value: float, sides := 40) -> void:
	var radius := .088+.004*sin(seed_value*2.78)
	var shape := []
	var rows := sides/2
	for i in rows+1:
		var a := i*PI/rows
		shape.append(Vector2(sin(a)*(1.+.033*sin(a*7.)),.5-.5*cos(a)-.085*smoothstep(.81,1.,a/PI)))
	var tint := Color("da4724") if ripe else Color("f9b42c")
	_turn(p,radius,radius*1.895,shape,tint.lightened(.074*sin(seed_value*6.1)),FRUIT,seed_value,seed_value,sides)
	var stem := p+U*radius*1.731
	rod(stem,stem+U*.021,.005,JADE,6,.003)
	for j in (4 if ripe else 1):
		var direction := X.rotated(U,seed_value+j*1.57)
		var first := vertices.size()
		var length := .042 if ripe else .074
		for row_id in 7:
			var v := float(row_id)/6.
			var q := stem+direction*v*length+U*(.006+.019*sin(PI*v))
			for s in range(-1,2):
				vertex(q+direction.cross(U)*s*.019*sin(PI*v),U,JADE,Vector2(.5+.5*s,v),Vector2(LEAF,seed_value))
			if row_id:
				var k := first+row_id*3
				quad(k-3,k,k+1,k-2)
				quad(k-2,k+1,k+2,k-1)
