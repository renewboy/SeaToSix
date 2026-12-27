extends Node2D
## The little embroidered sail travels in the same print as the shoal.
## The hull settles on the live folds. Passing the bow into the next piece
## is enough to hand over the boat, but it cannot jump two sheets at once.
var berth := -1
var destination := -1
var towing := false
var arrivals := 0
var signed_course := 0.
var _launch := Vector2.ZERO
var _age := 0.
var _wake := 0.
var _swell := 0.
var _wind := 1.
var _clock := 0.
var _paint := Color("144b69")
const FOAM := Color("fff2c9")
const VERMILION := Color("d54a2b")
const GOLD := Color("ffb449")


func stow() -> void:
	berth = -1
	destination = -1
	towing = false
	arrivals = 0
	signed_course = 0.
	hide()


func where(sheets: Array, i: int) -> Vector2:
	var uv := Vector2(.46+.081*sin(_clock*1.55+i),.745+.027*cos(1.9*_clock))
	return sheets[i].point(uv)


func unfold(sheets: Array) -> void:
	if berth<0:
		berth = 0
		position = where(sheets,0)
		arrivals = 0
		_age = 0.
		_wind = 1.
	show()


func take(hand: Vector2) -> bool:
	if not visible or hand.distance_to(position)>93.:
		return false
	towing = true
	destination = -1
	_launch = position
	return true


func tow(delta: Vector2, sheets: Array) -> bool:
	var course := signf(delta.x)
	if absf(delta.x)>8.:
		_wind = course
	var next := clampi(berth+int(course),0,2)
	var target: Vector2 = where(sheets,next)
	var tack := minf(1.,delta.length()/maxf(86.,_launch.distance_to(target)))
	position = _launch+Vector2(delta.x,clampf(delta.y,-204.,153.))
	position.x = clampf(position.x,minf(_launch.x,target.x)-87.,maxf(_launch.x,target.x)+87.)
	position.y = clampf(position.y-58.*sin(PI*tack),206.,634.)
	rotation = .37*clampf(delta.y/176.,-1.,1.)
	destination = -1
	if next!=berth:
		var edge: float = sheets[next].edge_at_y(float(course<0.),position.y)
		var margin: float = course*(position.x-edge)
		var hem: Vector2 = sheets[next].point(Vector2(.5,1.))
		if margin>19. and position.y<hem.y-17.:
			destination = next
	return destination>=0


func dock(direction: Vector2) -> bool:
	towing = false
	if destination<0:
		_wake = 0.
		return false
	if berth==1 and destination==2:
		arrivals += 1
		signed_course = clampf(direction.y/173.,-1.,1.)
	berth = destination
	destination = -1
	_wake = 1.
	return true


func sail(dt: float, t: float, sheets: Array, active: bool, force: float) -> void:
	visible = active and berth>=0
	if not visible:
		return
	_age += dt
	_clock = t
	_wake = move_toward(_wake,0.,dt*.7)
	_swell = lerpf(_swell,force,1.-exp(-dt*9.))
	if not towing:
		position = position.lerp(where(sheets,berth),1.-exp(-dt*7.))
		rotation = lerp_angle(rotation,.078*sin(t*2.17),1.-exp(-dt*6.))
	var size_px := .931+.164*_wake+.043*sin(t*1.38)
	scale = Vector2(_wind,1.)*size_px*smoothstep(0.,.44,_age)
	queue_redraw()


func _seam(a: Vector2,b: Vector2,col: Color,width: float) -> void:
	draw_line(a,b,col.darkened(.24),width,true)
	draw_dashed_line(a,b,col.lightened(.085),width*.66,3.5,true,true)


func _draw() -> void:
	var wind := 6.*sin(_clock*2.23)+12.*_swell
	var bob := sin(_clock*3.9)
	for i in 3:
		var radius := 29.+19.*i+_wake*18.
		var c := Color(.263,.777,.891,.86-.18*i)
		draw_set_transform(Vector2(0.,8.),0.,Vector2(1.,.195))
		draw_arc(Vector2.ZERO,radius,.18,3.9+1.1*bob,46,c,5.,true)
	draw_set_transform(Vector2.ZERO)
	_seam(Vector2(-4,0),Vector2(-4,-71),_paint,4.)
	var flag := Vector2(15.+wind*.38,-66.+bob)
	draw_colored_polygon(PackedVector2Array([Vector2(-4,-71),flag,Vector2(-4,-59)]),VERMILION)
	var sail := PackedVector2Array([Vector2(0,-58),Vector2(19,-43),Vector2(34+wind*.5,-22),
		Vector2(39,-13),Vector2(3,-11)])
	draw_colored_polygon(sail,FOAM)
	for i in 5:
		_seam(sail[i],sail[(i+1)%5],_paint,2.4)
	_seam(Vector2(3,-23),Vector2(33+wind*.5,-25),VERMILION,4.)
	var jib := PackedVector2Array([Vector2(-9,-51),Vector2(-10,-14),Vector2(-42,-12)])
	draw_colored_polygon(jib,GOLD)
	for i in 3:
		_seam(jib[i],jib[(i+1)%3],_paint,2.2)
	var keel := PackedVector2Array([Vector2(-52,-10),Vector2(54,-8),Vector2(34,9),Vector2(-34,10)])
	draw_colored_polygon(keel,_paint)
	_seam(Vector2(-43,-4),Vector2(40,-3),VERMILION,4.)
	_seam(Vector2(-33,10),Vector2(31,10),FOAM,2.7)
	if berth>0:
		draw_circle(Vector2(14,-34),5.,VERMILION)
		draw_circle(Vector2(15,-34),1.8,FOAM)
