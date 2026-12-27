extends Node2D
## Thread on the underside of the cotton, in sheet coordinates. The marks
## rotate with the folds and illuminate in the order heard on the stairs.
var rings := PackedVector2Array()
var trace := PackedVector2Array()
var route := ""
var height := -1
var paint := Color("ffd98b")
var beats: Array[float] = []
var lift := 0.
var moment := 0.
var glint := .0
var trust := .0
var echo_at := -10.


func summon(t: float) -> void:
	echo_at = t


func prepare(memory: Dictionary) -> void:
	echo_at = -10.
	route = memory.get("route","")
	var wall: Dictionary = memory.get("summer",{})
	height = wall.get("height",-1)
	var strokes: Array = wall.get("drawings",[])
	trace.clear()
	if not strokes.is_empty():
		var points: PackedVector2Array = strokes[-1].points
		paint = strokes[-1].color.lightened(.34)
		var bounds := Rect2(points[0],Vector2.ZERO)
		for p in points:
			bounds = bounds.expand(p)
		var size := maxf(52.,maxf(bounds.size.x,bounds.size.y))
		for i in range(0,points.size(),maxi(1,ceili(points.size()/200.))):
			trace.append((points[i]-bounds.get_center())*(267./size)+Vector2(1220,561))
	rings.clear()
	for i in 139:
		var t := float(i)/138.
		var a := t*TAU*2.37
		rings.append(Vector2(1263,552)+Vector2(cos(a),sin(a))*(9.+t*166.))
	hide()


func pose(youth: float, dream: float, clock: float, rhythm: Array[float], friendship: float) -> void:
	visible = youth>.005
	if not visible:
		return
	lift = youth
	moment = dream
	glint = clock
	trust = friendship
	beats = rhythm
	queue_redraw()


func _draw() -> void:
	var sunlight := Color("ffd792")
	var foam := Color("d9ffff")
	var t := fposmod(glint-echo_at,beats[-1]+1.97)
	var fade := lift*(1.-smoothstep(3.36,4.09,moment))
	draw_polyline(rings,Color(foam,.66*fade),5.7,true)
	for i in beats.size():
		var age := t-beats[i]
		if age<0. or age>1.64:
			continue
		var end := mini(rings.size()-1,roundi(age*102.))
		var first := maxi(0,end-29)
		if end<=first:
			continue
		var hue := sunlight if i==beats.size()-1 else foam
		draw_polyline(rings.slice(first,end+1),Color(hue,.92*fade),9.1,true)
		draw_circle(rings[end],7.,Color(hue,.91*fade))
	if height>0:
		var p := Vector2(1325.,271.+(height-90.)*2.3)
		draw_line(p,p+Vector2(143,0),Color(sunlight,.91*lift),6.)
		draw_set_transform(p+Vector2(12,12),0.,Vector2(1.,-1.))
		draw_string(preload("res://ui/letter.ttf"),Vector2.ZERO,str(height),HORIZONTAL_ALIGNMENT_LEFT,-1,55,Color(foam,.94*lift))
		draw_set_transform(Vector2.ZERO)
	if trace.size()>1:
		draw_polyline(trace,Color(paint,.93*lift*smoothstep(3.41,4.02,moment)),7.,true)
	# The marks from the street become a scalloped border on the cotton.
	for i in 10:
		var p := Vector2(133.+i*141.,807.+17.*cos(1.04*i+glint))
		var outline := Color(sunlight,lift*(.59+.14*sin(2.*glint-i)))
		match route:
			"wheels":
				draw_arc(p,29.,0.,TAU,28,outline,4.,true)
				for spoke in 6:
					draw_line(p,p+Vector2.from_angle(TAU*spoke/6.+glint*.52)*27.,outline,2.6,true)
			"fruit":
				draw_circle(p,21.,outline)
				draw_line(p-Vector2(4,16),p+Vector2(17,-29),Color(foam,lift),5.)
			"wire":
				for s in [-1.,1.]:
					draw_line(p,p+Vector2(s*29.,22.+12.*sin(3.*glint-i)),outline,5.)
			_:
				draw_arc(p,42.,.18,PI-.18,21,outline,4.,true)
	if trust>.33:
		draw_arc(Vector2(1461,791),71.,.55,TAU-.55,32,Color(sunlight,.72*lift*trust),5.,true)
