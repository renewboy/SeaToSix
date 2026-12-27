extends Node2D
## A transparent plate of satin stitches. Keep the same coordinates for
## the sampler, the small hoop and the cotton carried by the player.
const Designs := preload("res://ui/stitch_motifs.gd")
const INK := Color("23535e")
const SEA := Color("34797d")
const RED := Color("b74532")
const GOLD := Color("c7904d")
const LETTER := preload("res://ui/letter.ttf")
var _size := Vector2.ZERO
var _set := {}
var _ids: Array = []
var _labels: Array = []
var _show_slots := false
var _sampler := false
var _focus := -1
var _alone := -1
var _press := Designs.new()


func compose(earned: Dictionary, size: Vector2) -> void:
	_set = earned.duplicate()
	_size = size
	_ids = range(22)
	_labels.clear()
	_sampler = false
	_alone = -1
	queue_redraw()


func single(id: int, size: Vector2) -> void:
	_size = size
	_alone = id
	_sampler = false
	queue_redraw()


func sampler(earned: Dictionary, size: Vector2, ids: Array, labels: Array, focus: int, show_slots: bool) -> void:
	_size = size
	_set = earned.duplicate()
	_ids = ids.duplicate()
	_labels = labels.duplicate()
	_show_slots = show_slots
	_focus = focus
	_alone = -1
	_sampler = true
	queue_redraw()


static func slot(i: int, total := 22) -> Vector2:
	if total==2:
		return Vector2(.29+.42*i,.44+.037*sin(3.95*i))
	if total==4:
		return Vector2(.274+.452*(i%2),.237+.413*floorf(i/2.))
	var row := floori(i/8.)
	var x := .111+.111*(i%8)
	if row==1:
		x = 1.-x
	elif row==2:
		x = .174+.13*(i-16)
	return Vector2(x,.192+.3*row+.023*sin(2.09*i+.5))


func _knot(p: Vector2, r: float, dye: Color) -> void:
	draw_circle(p+Vector2(.24,.65)*r,r*1.1,Color("522f1c49"))
	draw_circle(p,r,dye)
	draw_circle(p+Vector2(-.18,-.26)*r,.43*r,dye.lightened(.33))


func _stars(p: Vector2, r: float, ink: Color) -> void:
	for i in 4:
		var a := Vector2.from_angle(i*PI*.5)
		draw_line(p+a*r*.13,p+a*r,ink,r*.23,true)
	_knot(p,r*.23,ink)


func _thread(a: Vector2, b: Vector2, hue: Color, width: float) -> void:
	var side := (b-a).normalized().orthogonal()
	var bow := minf(16.,a.distance_to(b)*.093)
	var pull := side*bow
	var path := PackedVector2Array([a])
	for j in range(1,24):
		var u := j/23.
		path.append(a.lerp(b,u)+pull*sin(TAU*u))
	draw_polyline(path,hue,width,true)


func _trail() -> void:
	var previous := Vector2.ZERO
	var count := _ids.size()
	var s := minf(_size.x*.5,_size.y)
	for j in count:
		var i: int = _ids[j]
		if not _sampler and not _set.has(i):
			previous = Vector2.ZERO
			continue
		var point := slot(j,count)*_size
		var dy: float = .088 if count==22 else .0
		var dest := point+Vector2(0,_size.y*dy)
		if previous!=Vector2.ZERO and count==22:
			var alive := _set.has(i) and _set.has(i-1)
			var color := RED if alive else Color("b794645a")
			if j in [8,16]:
				var swing := (1. if j==8 else -1.)*_size.x*.102
				var curve := PackedVector2Array([previous])
				for k in range(1,42):
					var u := k/41.
					curve.append(previous.bezier_interpolate(previous+Vector2(swing,.0),dest+Vector2(swing,.0),dest,u))
				draw_polyline(curve,color,s*.005,true)
			else:
				_thread(previous,dest,color,s*.0046)
		previous = dest
		if count==22:
			_knot(dest,s*.007,RED if _set.has(i) else Color("ac885958"))


func _border() -> void:
	var d := _size
	var w := d.y*.0053
	for mirror in [false,true]:
		var y := d.y*(.052 if not mirror else .948)
		var x := d.x*(.035 if not mirror else .965)
		draw_dashed_line(Vector2(d.x*.061,y),Vector2(d.x*.939,y),SEA,w*.76,w*2.24,true,true)
		draw_dashed_line(Vector2(x,d.y*.11),Vector2(x,d.y*.89),SEA,w*.76,w*2.24,true,true)
		for flip in [false,true]:
			var v := Vector2(d.x*(.049 if not flip else .951),y)
			_stars(v,w*3.,RED)
			_stars(v+Vector2(0.,w*(6. if not mirror else -6.)),w*1.76,GOLD)
	for direction: float in [-1.,1.]:
		var u := .5+direction*.061
		var a := Vector2(u*d.x,.947*d.y)
		for k in 3:
			_knot(a+Vector2(k*direction*3.6*w,0.),w*(1.36-.27*k),GOLD)


func _draw() -> void:
	if _size.x<=0. or _size.y<=0.:
		return
	var s := minf(_size.x,_size.y)
	if _alone>=0:
		_press.sew(self,_alone,_size*.5,s*.85)
		return
	if _sampler:
		_border()
	if _ids.size()==22:
		_trail()
	for j in _ids.size():
		var i: int = _ids[j]
		var p := slot(j,_ids.size())*_size
		var owned := _set.has(i)
		var visible_slot := _show_slots and _sampler and j<_labels.size() and _labels[j]!=null
		var large := _ids.size()!=22
		var diameter := minf(_size.x*.106,_size.y*.191)
		if large:
			diameter = s*(.476 if _ids.size()==2 else .283)
		if not owned and not visible_slot:
			continue
		if owned:
			_press.sew(self,i,p,diameter)
		elif i>=25 or (i>=18 and _ids.size()==4):
			_press.sew(self,i,p,diameter*.82)
			draw_circle(p,diameter*.46,Color("fff1cbae"),true,-1.,true)
			for k in 24:
				var a := TAU*k/24.
				draw_arc(p,diameter*.46,a,a+.123,5,Color("87694094"),s*.0029,true)
		else:
			_press.sew(self,23,p,diameter*.68)
		if _sampler and _focus==i:
			var reach := diameter*(.57 if large else .549)
			for a in [.17,PI+.17]:
				draw_arc(p,reach,a,a+1.14,33,RED,s*.004,true)
				draw_arc(p,reach,a+1.56,a+2.7,33,RED,s*.004,true)
			_knot(p+Vector2(reach,0.),s*.0075,RED)
		if large and visible_slot:
			var caption: String = _labels[j]
			var size_px := roundi(s*.048)
			var width := LETTER.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
			var baseline := p+Vector2(-width*.5,diameter*.62+size_px*.95)
			draw_string(LETTER,baseline.round(),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,INK if owned else SEA)
