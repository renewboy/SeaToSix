extends "res://ui/breeze.gd"
## Floor navigation and the close-up that carries each chapter title.
const NAMES := ["回到封面","铁皮涨潮","晾衣巷","有人把落日夹走了","整栋楼是一枚海螺","把墙往回翻二十年","你拉好那头"]
const NUM := ["","一","二","三","四","五","六"]
const Page := preload("res://ui/chapters/page.gd")
var epilogue := false
var current := 0
var edges := Vector2.ZERO
var selected := 1
var menu := false
var hide_controls := false
var wash := 0.
var entrance := 0.0
var duration := 2.45
var transition_to := 0
var shade := ColorRect.new()
var page := Page.new()


func _ready() -> void:
	super._ready()
	shade.size = Vector2(1600,900)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://ui/landing.gdshader")
	shade.material = paint
	shade.show_behind_parent = true
	add_child(shade)
	add_child(page)


func sync(actor: Node, idle: float, street: bool) -> void:
	title = false
	muted = actor.sound.muted
	done = actor.phase==actor.Phase.PLAY if street else actor.completed
	hide_controls = street and (actor.looking or actor.lift>.01 or actor.dolly>.01)
	get_child(0).visible = not street and not menu
	shade.visible = not hide_controls or menu
	shade.material.set_shader_parameter("expanded",float(menu))
	if not street:
		message = actor.instruction
		if not done and actor.marker!=Vector2.ZERO and idle>0.:
			text_alpha = smoothstep(4.13,4.81,idle)
		else:
			text_alpha = 1.
		if current==1 and actor.clock<4.6 and actor.step==0 and idle>.05:
			message = "“到哪儿啦？”" if actor.clock<2.13 else "“楼下。今天浪可大了。”"
			text_alpha = smoothstep(.16,.56,actor.clock)*(1.-smoothstep(4.12,4.57,actor.clock))
		if wash > 0.0 or (actor.clock < 0.12 and idle <= 0.05):
			text_alpha = 0.0
		guide = actor.marker
		direction = actor.arrow
		glow = smoothstep(.9,2.,idle) if guide!=Vector2.ZERO else 0.
	layout()


func layout() -> void:
	super.layout()
	if wash > 0.0 and transition_to > 0:
		var caption: String = "尾声回浪" if transition_to == 7 else NUM[transition_to] + "楼" + NAMES[transition_to]
		var moment := entrance if entrance > 0.0 else -0.35 * (1.0 - wash)
		page.sample_at(transition_to, caption, edges, moment, wash, duration)
	elif page.visible:
		page.close()


func row_at(p: Vector2) -> int:
	if p.x < 38. or p.x > 620.:
		return -1
	if p.y>=742. and p.y<850.:
		return 0
	var k := roundi((p.y-196.)/91.)
	return k+1 if k>=0 and k<6 and absf(p.y-(196.+91.*k))<43 else -1


func _draw() -> void:
	if menu or not hide_controls:
		var ink := GLINT if cursor.x<186 and cursor.y<115 else WHITE
		draw_polyline(PackedVector2Array([Vector2(50,75),Vector2(62,75),Vector2(62,64),Vector2(74,64),Vector2(74,53),Vector2(86,53),Vector2(86,42)]),ink,2.8,true)
		draw_string(LETTER,Vector2(104,70),"楼层",0,-1,26,ink)
		if menu:
			_directory()
		elif current>0 and current!=2:
			draw_line(Vector2(183,48),Vector2(183,73),Color(WHITE,.62),1.5,true)
			draw_string(DISPLAY,Vector2(210,71),"尾声　回浪" if epilogue else NUM[current]+"楼　"+NAMES[current],0,-1,28,WHITE)
			_button(AGAIN,0)
			_button(MUTE,1)
			if done:
				_centered(LETTER,message,Vector2(742,824),29,WHITE)
				_action(REPLAY,"上"+NUM[current+1]+"楼" if current<6 else ("回到封面" if epilogue else "送浪下楼"))
			else:
				if glow>0.:
					_hint()
				_centered(LETTER,message,Vector2(800,824),30,Color(WHITE,text_alpha))
	if wash > 0. and transition_to == 0:
		draw_rect(Rect2(-edges,Vector2(1600,900)+edges*2.),Color("fff4da",wash))


func _directory() -> void:
	for i in range(1,7):
		var h := 196.+(i-1)*91.
		var p := Vector2(90,h)
		var ink := Color("ffdb9d") if i==selected else Color(WHITE,.88)
		if i==current:
			draw_circle(p-Vector2(41,0),4.,Color("ffb481"),true,-1.,true)
		draw_string(LETTER,p+Vector2(0,9),NUM[i]+"楼",0,-1,24,ink)
		draw_string(DISPLAY,p+Vector2(98,12),NAMES[i],0,-1,34,ink)
		if i==selected:
			_stroke(p+Vector2(-8,27),p+Vector2(143,15),p+Vector2(238,37),p+Vector2(421,22),ink,2.)
	draw_string(LETTER,Vector2(90,804),NAMES[0],0,-1,27,Color("ffdb9d") if selected==0 else WHITE)
