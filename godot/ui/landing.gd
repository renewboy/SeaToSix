extends "res://ui/breeze.gd"
## Diegetic hints and navigation for the active camera.
const NAMES := ["回到封面","铁皮涨潮","晾衣巷","有人把落日夹走了","整栋楼是一枚海螺","把墙往回翻二十年","你拉好那头"]
const NUM := ["","一","二","三","四","五","六"]
var on_call := false
var epilogue := false
var current := 0
var edges := Vector2.ZERO
var selected := 1
var menu := false:
	set(value):
		menu = value
		_sync_directory()
var embedded := false
var hide_controls := false
var shade := ColorRect.new()
const Stitches := preload("res://shared/achievements.gd")
const Quilt := preload("res://ui/quilt/map.gd")
const BOOK := Rect2(224,13,206,92)
const SITE := Rect2(1304,22,164,80)
const SUMMER := Rect2(616,614,368,110)
var collection: Stitches
var _quilt := Quilt.new()
var _lock := -1
var _lock_time := -10.
var bonus := 0
var quiet := false:
	set(value):
		quiet = value
		_sync_directory()
var _new := -1
var _extra := -1
var _extra_time := -10.
var _time := -10.
var _branches := PackedVector2Array()
var _indicated := PackedInt32Array()
var _aimed := -1
var _on_crest := false
var _branch_opacity := .0


func _sync_directory() -> void:
	_quilt.visible = menu and not quiet
	queue_redraw()


func locked(which: int) -> void:
	_lock = which
	_lock_time = clock


func floor_center(which: int) -> Vector2:
	return Quilt.center(which,edges)


func newly_sewn(id: int) -> void:
	if current!=6 and not epilogue and not menu:
		_new = id
		_time = clock


func new_extra(id: int) -> void:
	if current!=6 and not epilogue and not menu:
		_extra = id
		_extra_time = clock



func _ready() -> void:
	super._ready()
	shade.size = Vector2(1600,900)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://ui/landing.gdshader")
	paint.set_shader_parameter("tide",preload("res://ui/quilt/tide.png"))
	shade.material = paint
	shade.show_behind_parent = true
	add_child(shade)
	_quilt.hide()
	add_child(_quilt)


func sync(actor: Node, idle: float, street: bool) -> void:
	title = false
	on_call = current==1 and actor.phone_call.active
	muted = actor.sound.muted
	done = actor.phase==actor.Phase.PLAY if street else actor.completed
	_branches.clear()
	if current==1:
		_branches = actor.fork_points()
		_indicated = actor.fork_hints()
		_aimed = actor.fork_selected()
		_on_crest = actor.holding
		_branch_opacity = 1. if _on_crest or bonus==1 else smoothstep(.0,.53,actor.age)
		done = actor.can_ascend()
	if bonus>0:
		done = bonus==7 and current==6 and actor.completed
	hide_controls = street and (actor.looking or actor.lift>.01 or actor.dolly>.01)
	if bonus==7 and current==5 and actor.walk and actor.walk.climbing>=0.:
		hide_controls = true
	get_child(0).visible = not street and not menu
	shade.visible = not hide_controls or menu
	shade.material.set_shader_parameter("expanded",float(menu))
	if _quilt.visible:
		_quilt.arrange(edges,collection.highest_floor() if collection else 1,selected,clock)
	if not street:
		message = actor.instruction
		# Story beats follow speech and cloth, even while a hand is on the screen.
		var immediate: bool = actor.immediate_hint or message.begins_with("“")
		var misses: int = actor.tide_state.losses if actor.tide_state else 0
		var active: bool = idle==0. and actor.carrying_water()
		if not _branches.is_empty():
			text_alpha = _branch_opacity
		elif immediate or done or active or actor.marker==Vector2.ZERO:
			text_alpha = 1.
		elif actor.clock < .12:
			text_alpha = 0.0
		else:
			text_alpha = smoothstep(4.13,4.81,idle) if misses==0 else smoothstep(.45,1.1,idle)
		guide = actor.marker
		# A ring identifies the material. The player chooses the landing.
		var demonstrate: bool = misses>=2 and idle>3.2 or idle>12.
		direction = actor.arrow if demonstrate or immediate else Vector2.ZERO
		glow = 0.
		if guide!=Vector2.ZERO and (not done or current==1) and not active:
			glow = .92 if immediate else smoothstep(1.64,2.8,idle+.84*minf(misses,2.))
	layout()


func row_at(p: Vector2) -> int:
	return Quilt.hit(p,edges)


func site_at(p: Vector2) -> bool:
	return embedded and menu and not quiet and SITE.has_point(p)


func _draw() -> void:
	if quiet:
		return
	if bonus==7 and current==5 and hide_controls and not menu:
		_centered(LETTER,message,Vector2(800,824),30,WHITE)
		return
	if menu or not hide_controls:
		var ink := GLINT if cursor.x<186 and cursor.y<115 else WHITE
		draw_polyline(PackedVector2Array([Vector2(50,75),Vector2(62,75),Vector2(62,64),Vector2(74,64),Vector2(74,53),Vector2(86,53),Vector2(86,42)]),ink,2.8,true)
		draw_string(LETTER,Vector2(104,70),"楼层",0,-1,26,ink)
		if collection:
			_bookmark()
		if current==0 and collection and collection.available(7) and not menu:
			_action(SUMMER.get_center(),"外婆的夏天",true)
		if menu:
			_directory()
		elif current>0 and current!=2:
			_button(AGAIN,0)
			_button(MUTE,1)
			if not _branches.is_empty():
				_fork()
			if done:
				_centered(LETTER,message,Vector2(742,824),29,WHITE)
				if current==1 and glow>0.:
					_hint()
				var caption: String = "上"+NUM[current+1]+"楼" if current<6 else ("回到封面" if epilogue else "送浪下楼")
				if bonus==7:
					caption = "回到封面"
				_action(REPLAY,caption)
			else:
				if on_call:
					_action(Vector2(1448,808),"跳过")
				if glow>0.:
					_hint()
				_centered(LETTER,message,Vector2(800,824),30,Color(WHITE,text_alpha))


func _back_link(start: Vector2, label: String, ink: Color) -> void:
	draw_polyline([start+Vector2(13,-11),start,start+Vector2(13,11)],ink,2.5,true)
	draw_line(start,start+Vector2(29,0),ink,2.5,true)
	draw_string(LETTER,start+Vector2(47,10),label,0,-1,27,ink)


func _directory() -> void:
	draw_texture_rect(WORDMARK,Rect2(644,17,312,82.37),false)
	if embedded:
		_back_link(SITE.get_center()-Vector2(64,0),"回网站",Quilt.SILK if site_at(cursor) else WHITE)
	var close := MUTE
	var cross := Quilt.SILK if cursor.distance_to(close)<44. else WHITE
	draw_line(close-Vector2(12,12),close+Vector2(12,12),cross,2.8,true)
	draw_line(close-Vector2(12,-12),close+Vector2(12,-12),cross,2.8,true)
	for i in range(1,7):
		_caption(i)
	var p := floor_center(0)
	var ink := Quilt.SILK if selected==0 else WHITE
	_back_link(p-Vector2(80,0),NAMES[0],ink)
	if selected==0:
		draw_dashed_line(p+Vector2(-80,23),p+Vector2(75,23),ink,2.,7.,true,true)
	if collection:
		_centered(LETTER,collection.mode(),Vector2(1126,p.y+9.),24,Color(WHITE,.89))


func _caption(i: int) -> void:
	var p := floor_center(i)+Vector2(0,170)
	var available := collection.can_enter(i) if collection else i==1
	if not available:
		var age := clock-_lock_time
		var touched := _lock==i and age<1.9
		var wobble := 4.5*sin(age*37.)*(1.-smoothstep(.0,.52,age)) if touched else 0.
		var ink := Quilt.SILK if touched or row_at(cursor)==i else Color("cfe8df")
		var text: String = "走完"+NUM[i-1]+"楼，打开"+NUM[i]+"楼" if touched else NUM[i]+"楼"
		var start := p.x-LETTER.get_string_size(text,0,-1,27).x*.5-19.
		var key := Vector2(start+wobble,p.y-8.)
		draw_arc(key-Vector2(0,3),7.3,PI,TAU,18,ink,2.45,true)
		draw_rect(Rect2(key-Vector2(10,3),Vector2(20,16)),ink,false,2.45,true)
		draw_line(key+Vector2(0,3),key+Vector2(0,8),ink,2.5,true)
		draw_string(LETTER,Vector2(start+32,p.y),text,0,-1,27,ink)
		return
	var ink := Quilt.SILK if selected==i else WHITE
	var width := DISPLAY.get_string_size(NAMES[i],0,-1,32).x+85.
	var left := p-Vector2(width*.5,0)
	draw_string(LETTER,left-Vector2(0,2),NUM[i]+"楼",0,-1,25,ink)
	draw_circle(left+Vector2(67,-10),3.2,ink,true,-1.,true)
	draw_string(DISPLAY,left+Vector2(85,0),NAMES[i],0,-1,32,ink)
	if current==i:
		draw_circle(left-Vector2(18,11),5.5,Color("ff9870"),true,-1.,true)
	if selected==i:
		var crest := left+Vector2(0,13)
		_stroke(crest,crest+Vector2(width*.33,-13),crest+Vector2(width*.63,13),crest+Vector2(width,-3),ink,2.35)


func _bookmark() -> void:
	var ink := Color("ffe097") if BOOK.has_point(cursor) else WHITE
	var p := Vector2(258.,59.)
	var age := clock-_time
	var recent := age<2.68 and _new>=0 and not menu and current!=6
	var lift := 6.*sin(PI*clampf(age/.68,0.,1.)) if recent else 0.
	p.y -= lift
	draw_arc(p,15.,0.,TAU,38,ink,2.25,true)
	draw_line(p+Vector2(-4,-16),p+Vector2(4,-16),ink,4.,true)
	draw_line(p+Vector2(-9,8),p+Vector2(15,-11),ink,2.2,true)
	draw_arc(p+Vector2(-13,4),7.,-.51,2.69,14,Color("ffb68b"),2.4,true)
	if not collection.unread.is_empty() or not collection.extras.unread.is_empty():
		draw_circle(p+Vector2(14,-13),5.,Color("ff8958"),true,-1.,true)
	var label := "夏天的针脚" if current==0 or menu else ("回绣册" if bonus else "绣册")
	draw_string(LETTER,p+Vector2(31,11),label,0,-1,27,ink)
	if recent:
		var page := 1
		while page<7 and _new not in Stitches.GROUPS[page]:
			page+=1
		var caption := "%s　%d / %d"%[Stitches.NAMES[_new],collection.total(page),Stitches.GROUPS[page].size()]
		var opacity := 1.-smoothstep(2.1,2.68,age)
		draw_string(LETTER,Vector2(392,71),caption,0,-1,28,Color(INK_SHADOW,opacity*.85))
		draw_string(LETTER,Vector2(390,69),caption,0,-1,28,Color(ink,opacity))
		draw_dashed_line(Vector2(390,81),Vector2(390+207.*smoothstep(0.,.62,age),81),Color("ffc98d",opacity),2.2,7.)
	elif _extra>=0 and clock-_extra_time<2.8 and not menu and current!=6 and not epilogue:
		var j = collection.extras
		var caption := "拾趣  %s　%d / 16"%[j.NAMES[_extra-j.FIRST],j.earned.size()]
		var start := 462 if current==0 else 390
		var opacity := 1.-smoothstep(2.05,2.8,clock-_extra_time)
		draw_string(LETTER,Vector2(start+2,71),caption,0,-1,27,Color(INK_SHADOW,opacity*.85))
		draw_string(LETTER,Vector2(start,69),caption,0,-1,27,Color("ffde97",opacity))
	elif current==0 or menu:
		draw_string(LETTER,Vector2(463,70),"%d / 22"%collection.earned.size(),0,-1,25,Color(ink,.92))


const INK_SHADOW := Color("123e4d")


func _fork() -> void:
	if _branch_opacity<=.01:
		return
	for i in _indicated:
		var p := _branches[i]
		var selected_now := _aimed==i
		var stitched := collection!=null and collection.earned.has(i)
		var alpha := _branch_opacity*(1. if _aimed<0 or selected_now else .38)
		var ink := Color("ffd695") if stitched else WHITE
		var radius := (39. if selected_now else 25.)+3.*sin(3.*clock+i)
		draw_arc(p,radius,0.,TAU,38,Color(INK_SHADOW,.65*alpha),4.,true)
		draw_arc(p,radius,0.,TAU,38,Color(ink,.95*alpha),2.1,true)
		for k in 3:
			var angle := .5*clock+TAU*k/3.
			draw_arc(p,radius+8.,angle,angle+1.16,13,Color(ink,.85*alpha),2.6,true)
		if stitched:
			draw_polyline(PackedVector2Array([p+Vector2(-11,0),p+Vector2(-3,8),p+Vector2(13,-10)]),ink,3.,true)
