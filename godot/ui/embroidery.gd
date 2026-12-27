extends Node2D
## The sampler and the hoop share one set of motifs with the bed sheet.
## Inputs are in the central 1600 x 900 composition.
signal close_requested()
signal page_changed(section: int)
signal revisit(floor_no: int)
signal reward(floor_no: int)

const Book := preload("res://shared/achievements.gd")
const Journal := preload("res://shared/exploration.gd")
const EXTRA_TAB := Rect2(639,14,409,110)
const FIRST_PAGE := 8
var extras := Journal.new()
const Workshop := preload("res://ui/stitch_stage.gd")
const Art := preload("res://ui/stitch_art.gd")
const DISPLAY := preload("res://ui/display.ttf")
const LETTER := preload("res://ui/letter.ttf")
const COTTON := Color("fff6df")
const GOLD := Color("ffd796")
const PALE := Color("b5d4ce")
const MINT := Color("8ae2d8")
const RED := Color("ca4d32")
const OPEN := Vector2(1316,704)
const RETURN := Vector2(1316,809)
const EXIT := Vector2(1501,72)
const TABS := ["全景","一楼","二楼","三楼","四楼","五楼","六楼","回忆"]
const TITLES := ["","铁皮涨潮","晾衣巷","有人把落日夹走了","整栋楼是一枚海螺","把墙往回翻二十年","你拉好那头",""]
const NOTES := [
	"铃声落进辐条里，水母游出来了。",
	"雨棚拍了拍翅膀，街上起了风。",
	"一行麻雀，踩着浪尖起飞。",
	"这一箱橘子，漂到了街的另一头。",
	"一头鲸跃过了晾衣绳。",
	"袖口里的海，通往另一件衣裳。",
	"回头看，小红鱼果然还在。",
	"三张布，接成一条小船的航道。",
	"一锅热汤，沸腾成一座火山。",
	"一圈圈葱花，围出了避风的港。",
	"纸船出海，岸上为它亮了一盏灯。",
	"你停了停，它就游到了身边。",
	"三户人家的信，都带着海风。",
	"门窗和风铃，各有各的回声。",
	"那年夏天，冰棍儿五毛一根。",
	"红色听筒里，又传来那句问候。",
	"一转身，船和海螺都在布下。",
	"你们一起抖，海光就漫过了屋子。",
	"楼梯间多出来的一声，是外婆。",
	"你留在墙上的夏天，被她裱进了画框。",
	"小红鱼绕了个弯，回来蹭蹭指尖。",
	"橘猫摊开爪子，留下了一点光。"
]
var page := 0
var selected := -1
var _earned := {}
var _visited := {}
var _margin := Vector2.ZERO
var _ids: Array = []
var _stage: Workshop
var _cursor := Vector2(-100,-100)
var _over := -1
var _hover_time := 0.
var _preview := -1
var _clock := 0.
var _answer_time := 5.
var _total := 0


func _ready() -> void:
	hide()
	set_process(false)


func present(earned: Dictionary, visited: Dictionary, first: int, margin: Vector2) -> void:
	_earned = earned.duplicate()
	_visited = visited.duplicate()
	_total = 0
	for i in Book.NAMES.size():
		_total += int(_earned.has(i))
	if _stage==null:
		_stage = Workshop.new()
		add_child(_stage)
		_stage.build()
	show()
	fit(margin)
	set_process(true)
	_flip(first)
	_stage.tick(.0,_cursor)


func update_book(earned: Dictionary, visited: Dictionary) -> void:
	if not visible:
		return
	_earned = earned.duplicate()
	_visited = visited.duplicate()
	_total = 0
	for i in Book.NAMES.size():
		_total += int(_earned.has(i))
	_rebuild(false)


func fit(margin: Vector2) -> void:
	_margin = margin
	position = margin
	if _stage!=null and visible:
		_stage.fit(Vector2(1600,900)+margin*2.)
	queue_redraw()


func dismiss() -> void:
	if _stage!=null:
		_stage.stop()
	set_process(false)
	hide()


func _known(id: int) -> bool:
	if id>=Journal.FIRST or (page==7 and id in Book.GROUPS[7]):
		return true
	if _earned.has(id):
		return true
	var floor_no := group_of(id)
	return floor_no in range(1,7) and _visited.has(floor_no)


static func group_of(id: int) -> int:
	for k in range(1,8):
		if id in Book.GROUPS[k]:
			return k
	return 0


func _have(section: int) -> int:
	var tally := 0
	for id in Book.GROUPS[section]:
		tally += int(_earned.has(id))
	return tally


func _completed(section: int) -> bool:
	if section in [0,7]:
		return _total==Book.NAMES.size()
	return _have(section)==Book.GROUPS[section].size()


func _flip(section: int,id := -1) -> void:
	page = section
	if page>=FIRST_PAGE:
		var first := Journal.FIRST+4*(page-FIRST_PAGE)
		_ids = range(first,first+4)
		for entry in _ids:
			extras.unread.erase(entry)
	else:
		_ids = range(Book.NAMES.size()) if page==0 else Book.GROUPS[page]
	_cursor = Vector2(-100,-100)
	_over = -1
	_hover_time = 0.
	_preview = -1
	_answer_time = 3.
	selected = id
	if selected<0 and page>=FIRST_PAGE:
		selected = _ids[0]
		for entry in _ids:
			if not extras.earned.has(entry):
				selected = entry
				break
	elif selected<0 and page>0:
		for choice in _ids:
			if _earned.has(choice):
				selected = choice
				break
		if selected<0 and _known(_ids[0]):
			selected = _ids[0]
	_rebuild(true)
	if page<FIRST_PAGE:
		page_changed.emit(page)


func _sample(id: int) -> int:
	if id>=Journal.FIRST:
		return id
	if id<0:
		return 22 if page==0 else 24
	return id if _earned.has(id) else 23


func _thread(id: int) -> void:
	var stitched := 1.
	if id>=Journal.FIRST:
		stitched = float(extras.amount(id))/Journal.GOALS[id-Journal.FIRST]
	_stage.cotton.set_shader_parameter("stitched",stitched)


func _rebuild(turn: bool) -> void:
	var labels := []
	_thread(selected)
	if page>=FIRST_PAGE:
		for id in _ids:
			var slot: int = id-Journal.FIRST
			labels.append(Journal.NAMES[slot] if extras.earned.has(id) else Journal.WHISPERS[slot])
		_stage.display(extras.earned,_ids,labels,selected,_sample(selected),turn)
		queue_redraw()
		return
	for id in _ids:
		if not _known(id):
			labels.append(null)
		else:
			labels.append(Book.NAMES[id] if _earned.has(id) or page==7 else "")
	_stage.display(_earned,_ids,labels,selected,_sample(selected),turn)
	queue_redraw()


func _see(id: int) -> void:
	if id==_preview:
		return
	_preview = id
	_thread(id if id>=0 else selected)
	_stage.medal.single(_sample(id if id>=0 else selected),_stage.detail.size)
	_stage.detail.render_target_update_mode = SubViewport.UPDATE_ONCE


static func tab_point(section: int) -> Vector2:
	return Vector2(124+126*section,816)


func motif_point(id: int) -> Vector2:
	var spot := _ids.find(id)
	if spot<0:
		return Vector2(-100,-100)
	return Workshop.RECT.position+Art.slot(spot,_ids.size())*Workshop.RECT.size


func _hit(p: Vector2) -> int:
	if not Workshop.RECT.has_point(p):
		return -1
	for id in _ids:
		if not _known(id):
			continue
		var delta := p-motif_point(id)
		if page==0:
			if absf(delta.x)<55. and absf(delta.y)<74.:
				return id
		elif absf(delta.x)<190. and delta.y>=(-116. if _ids.size()==4 else -164.) and delta.y<(134. if _ids.size()==4 else 207.):
			return id
	return -1


func hover(p: Vector2) -> void:
	_cursor = p
	var hit := _hit(p)
	if _over!=hit:
		_hover_time = 0.
		_over = hit
		if hit<0:
			_see(-1)


func _action_hit(p: Vector2,where: Vector2) -> bool:
	return absf(p.x-where.x)<196. and absf(p.y-where.y)<42.


func flip(direction: int) -> void:
	if not visible:
		return
	if page>=FIRST_PAGE:
		_flip(FIRST_PAGE+posmod(page-FIRST_PAGE+direction,Journal.HEADINGS.size()))
	else:
		_flip(posmod(page+direction,FIRST_PAGE))


static func extra_point(section: int) -> Vector2:
	return Vector2(194+245*section,816)


func _next_page() -> int:
	for i in range(1,7):
		if not _completed(i):
			return i
	return 7


func press(p: Vector2) -> void:
	if not visible:
		return
	if Rect2(1419,21,168,99).has_point(p):
		close_requested.emit()
		return
	if Rect2(58,18,500,106).has_point(p):
		_flip(0)
		return
	if EXTRA_TAB.has_point(p):
		var first := FIRST_PAGE
		if not extras.unread.is_empty():
			first += (int(extras.unread.keys()[0])-Journal.FIRST)/4
		_flip(first)
		return
	if page>=FIRST_PAGE:
		for i in Journal.HEADINGS.size():
			if Rect2(extra_point(i)-Vector2(108,48),Vector2(216,96)).has_point(p):
				_flip(FIRST_PAGE+i)
				return
	else:
		for i in TABS.size():
			if Rect2(tab_point(i)-Vector2(60,46),Vector2(120,94)).has_point(p):
				_flip(i)
				return
	if p.distance_to(Vector2(1121,310))<42.:
		flip(-1)
		return
	if p.distance_to(Vector2(1511,310))<42.:
		flip(1)
		return
	if page>=FIRST_PAGE:
		if _action_hit(p,RETURN):
			_flip(0)
			return
		if _action_hit(p,OPEN):
			return
	if _action_hit(p,OPEN):
		if _completed(page):
			reward.emit(page if page!=0 else 7)
		elif page==0:
			_flip(_next_page())
		elif page==7:
			_flip(0)
		else:
			revisit.emit(page)
		return
	if _action_hit(p,RETURN):
		if page>0 and page<7 and _completed(page):
			revisit.emit(page)
		elif page>0:
			_flip(0)
		return
	var hit := _hit(p)
	if hit>=0:
		if page==0:
			_flip(group_of(hit),hit)
		else:
			_preview = -1
			_over = -1
			selected = hit
			_answer_time = .0
			_rebuild(false)
			_stage.tap(p)
	elif p.distance_to(Workshop.HOOP)<153.:
		_see(-1)
		if page==0:
			_flip(_next_page())
		else:
			var from := _ids.find(selected)
			for n in range(1,_ids.size()+1):
				var id: int = _ids[(from+n)%_ids.size()]
				if _known(id):
					selected = id
					_answer_time = .0
					_rebuild(false)
					break
	elif Workshop.RECT.has_point(p):
		_stage.tap(p)


func _process(dt: float) -> void:
	if not visible:
		return
	_clock += dt
	_hover_time += dt
	_answer_time += dt
	if _over>=0 and _hover_time>.34:
		_see(_over)
	_stage.tick(dt,motif_point(_over) if _over>=0 else _cursor)
	queue_redraw()


func _center(font: Font, line: String, p: Vector2, px: int, col: Color) -> void:
	var width := font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,(p-Vector2(width*.5,0)).round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)


func _text(line: String, y: float) -> void:
	var width := LETTER.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	if width<387.:
		_center(LETTER,line,Vector2(OPEN.x,y),26,PALE)
	else:
		var comma := line.find("，")
		var split := comma+1 if comma>=5 and comma<=12 else ceili(line.length()*.5)
		_center(LETTER,line.left(split),Vector2(OPEN.x,y-12),26,PALE)
		_center(LETTER,line.substr(split),Vector2(OPEN.x,y+25),26,PALE)


func _button(label: String, where: Vector2, reward_ready := false, small := false) -> void:
	var over := _action_hit(_cursor,where)
	var px := 26 if small else (30 if label.length()>9 else 33)
	var color := MINT if over else (GOLD if reward_ready else (PALE if small else COTTON))
	var width := LETTER.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var p := where-Vector2(4,4. if over else 0.)
	_center(LETTER,label,p+Vector2(0,8),px,color)
	var r := width*.5+13.
	var line := PackedVector2Array()
	for i in 39:
		var u := float(i)/38.
		line.append(p+Vector2(lerpf(-r,r,u),26.+3.2*sin(u*TAU+_clock*.95)))
	draw_polyline(line,color,1.9,true)
	var tip := p+Vector2(r+3,26.+3.2*sin(_clock*.95))
	draw_polyline([tip-Vector2(8,8),tip,tip-Vector2(9,-6)],color,2.2,true)
	if reward_ready:
		var marker := p-Vector2(r+15.,.0)
		var shine := .5+.5*cos(_clock*2.41)
		draw_arc(marker,17.,.32,TAU-.17,45,color,2.1,true)
		draw_polyline([marker+Vector2(-4,-8),marker+Vector2(8,0),marker+Vector2(-4,8),marker+Vector2(-4,-8)],color,2.1,true)
		_star(marker+Vector2(16,-12),3.+shine*2.,color)


func _star(p: Vector2,r: float,ink: Color) -> void:
	for i in 4:
		var dir := Vector2.from_angle(PI*.5*i)
		draw_line(p+dir*r*.15,p+dir*r,ink,2.7,true)


func _heading() -> void:
	var side := page>=FIRST_PAGE
	var main_ink := PALE if side else COTTON
	var extra_ink := COTTON if side or EXTRA_TAB.has_point(_cursor) else PALE
	draw_string(DISPLAY,Vector2(78,91),"夏天的针脚",0,-1,48,main_ink)
	_center(LETTER,"%d / 22"%_total,Vector2(410,86),30,main_ink if side else GOLD)
	draw_string(DISPLAY,Vector2(690,91),"夏日拾趣",0,-1,46,extra_ink)
	_center(LETTER,"%d / 16"%extras.earned.size(),Vector2(965,86),30,GOLD if side else extra_ink)
	draw_dashed_line(Vector2(690 if side else 78,110),Vector2(1012 if side else 457,110),GOLD,2.4,9.,true,true)
	if not extras.unread.is_empty():
		draw_circle(Vector2(670,62),6.,Color("ff9068"),true,-1.,true)
	var over := Rect2(1419,21,168,99).has_point(_cursor)
	var ink := MINT if over else COTTON
	_center(LETTER,"收起",EXIT+Vector2(-20,10),28,ink)
	for y: float in [-1.,1.]:
		draw_line(EXIT+Vector2(27,-11*y),EXIT+Vector2(49,11*y),ink,2.7,true)


func _tabs() -> void:
	if page>=FIRST_PAGE:
		for i in Journal.HEADINGS.size():
			var p := extra_point(i)
			var active := page==i+FIRST_PAGE
			var ink := GOLD if active else (MINT if _cursor.distance_to(p)<98. else COTTON)
			_center(DISPLAY,"%s   %d/4"%[Journal.HEADINGS[i],extras.total(i)],p+Vector2(0,10),29,ink)
			if active:
				draw_line(p+Vector2(-73,28),p+Vector2(73,28),GOLD,2.5,true)
			for n in 4:
				if extras.unread.has(Journal.FIRST+4*i+n):
					draw_circle(p+Vector2(88,-14),5.,Color("ff9068"),true,-1.,true)
					break
		return
	for i in TABS.size():
		var center := tab_point(i)
		var selected_tab := i==page
		var over := _cursor.distance_to(center)<57.
		var ink := MINT if over else (GOLD if selected_tab else COTTON)
		var p := center-Vector2(0,4 if over else 0)
		_center(DISPLAY if selected_tab else LETTER,TABS[i],p+Vector2(0,9),31,ink)
		if selected_tab:
			draw_line(p-Vector2(35,34),p-Vector2(-35,34),ink,2.6,true)
			draw_circle(p+Vector2(39,-34),3.,ink)
		if i!=0:
			var seen: bool = (i!=7 and _visited.has(i)) or _have(i)>0
			var slots: Array = Book.GROUPS[i]
			for k in slots.size():
				var a := p+Vector2((k-.5*(slots.size()-1))*15.,30.)
				if _earned.has(slots[k]):
					draw_circle(a,4.2,GOLD,true,-1.,true)
				elif seen and i!=7:
					draw_circle(a,3.6,PALE,false,1.5,true)


func _story() -> void:
	var id := _preview if _preview>=0 else selected
	if page>=FIRST_PAGE:
		_extra_story(id)
		return
	var title := ""
	var line := ""
	var caption: String = "整幅绣布" if page==0 else TABS[page]
	if page in range(1,7) and (_visited.has(page) or _have(page)>0):
		caption += "　"+TITLES[page]
	if id>=0 and _known(id):
		title = Book.NAMES[id] if _earned.has(id) or page==7 else "找找看"
		line = NOTES[id] if _earned.has(id) else Book.HINTS[id]
	elif page==0:
		if _completed(0):
			title = "满满一片海"
			line = "二十二针，绣出了那年夏天。"
		elif _total>0:
			title = "沿着浪花找一找"
			line = "轻点绣布上的图案，回看这一针。"
		else:
			title = "第一针"
			line = "从街口出发，把海送上六楼。"
	elif page==7:
		title = "还有一段回忆"
		line = "有些针脚，要走过几层才看得见。"
	else:
		title = "一块素布"
		line = "去这层走走，看看有什么发现。"
	_center(LETTER,caption,Vector2(1316,123),27,PALE)
	_center(DISPLAY,title,Vector2(1316,538),42,COTTON)
	_text(line,597)
	for s: float in [-1.,1.]:
		var p := Workshop.HOOP+Vector2(195*s,0)
		var over := p.distance_to(_cursor)<42.
		var d := 3.*s if over else .0
		draw_polyline([p+Vector2(-9*s,-16),p+Vector2(5*s+d,0),p+Vector2(-9*s,16)],MINT if over else COTTON,2.8,true)
	if _completed(page):
		_button(("第七章　" if page in [0,7] else "")+Book.REWARDS[7 if page==0 else page],OPEN,true)
	elif page==0:
		_button("去看"+TABS[_next_page()],OPEN)
	elif page==7:
		_button("回到全景",OPEN)
	else:
		_button("去"+TABS[page]+"看看",OPEN)
	if page in range(1,7) and _completed(page):
		_button("再去"+TABS[page],RETURN,false,true)
	elif page in range(1,7) or (page==7 and _completed(page)):
		_button("回到全景",RETURN,false,true)


func _extra_story(id: int) -> void:
	var slot := id-Journal.FIRST
	var done := extras.earned.has(id)
	_center(LETTER,Journal.HEADINGS[page-FIRST_PAGE],Vector2(1316,123),28,PALE)
	_center(DISPLAY,Journal.NAMES[slot] if done else Journal.WHISPERS[slot],Vector2(1316,533),40,COTTON)
	_text(Journal.NOTES[slot] if done else Journal.HINTS[slot],592)
	for s: float in [-1.,1.]:
		var p := Workshop.HOOP+Vector2(195*s,0)
		draw_polyline([p+Vector2(-9*s,-16),p+Vector2(5*s,0),p+Vector2(-9*s,16)],MINT if p.distance_to(_cursor)<42. else PALE,2.7,true)
	var ink := GOLD if done else PALE
	for side in [-1.,1.]:
		draw_dashed_line(Vector2(1316+side*24.,695),Vector2(1316+side*139.,695),Color(ink,.58),1.6,7.,true,true)
	_star(Vector2(1316,695),10. if done else 7.,ink)
	_button("回到针脚",RETURN,false,true)


func _draw() -> void:
	if not visible or _stage==null:
		return
	draw_texture_rect(_stage.get_texture(),Rect2(-_margin,Vector2(1600,900)+_margin*2.),false)
	_heading()
	_tabs()
	_story()
	if _over>=0:
		var point := motif_point(_over)
		var r := (47. if page==0 else (99. if _ids.size()==4 else 158.))
		var n := smoothstep(.0,.47,_hover_time)
		for i in 3:
			var a := _clock*.31+TAU*i/3.
			draw_arc(point,r+5.*n,a,a+n*1.14,24,RED,2.,true)
	if _answer_time<.85:
		var t := _answer_time/.85
		draw_arc(Workshop.HOOP,158.+14.*t,-PI,PI,112,Color(GOLD,(1.-t)*.78),2.4,true)
