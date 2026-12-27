extends Node2D

## Camera-space type and gestural hints. Input stays in the scene controller.
const DISPLAY := preload("res://ui/display.ttf")
const WORDMARK := preload("res://ui/title/sign.webp")
const Sign := preload("res://ui/title/sign.gd")
const MARK_RECT := Rect2(60,676,654,172.65)
var _sign: Sign
const LETTER := preload("res://ui/letter.ttf")
const WHITE := Color("fffae9")
const GLINT := Color("d3f6fe")
const MUTE := Vector2(1533, 62)
const AGAIN := Vector2(1450, 62)
const REPLAY := Vector2(1430,786)
const SHORE := Vector2(1140,786)
const PLAY := Vector2(1402,787)
var journey := false
var title := true
var done := false
var muted := false
var clock := 0.0
var cursor := Vector2(-100,-100)
var message := ""
var text_alpha := 1.0
var glow := 0.0
var guide := Vector2.ZERO
var direction := Vector2.ZERO
var target := Vector2.ZERO
var flare := -1.0
var flare_origin := Vector2.ZERO
var sparkling := false
var curtain := 0.0
var veil := ShaderMaterial.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tint := ColorRect.new()
	tint.size = Vector2(1600,900)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.show_behind_parent = true
	veil.shader = preload("res://ui/shade.gdshader")
	tint.material = veil
	add_child(tint)


func fit_frame(margin: Vector2) -> void:
	get_child(0).position = -margin
	get_child(0).size = Vector2(1600,900)+2.*margin
	veil.set_shader_parameter("margin",margin/Vector2(1600,900))


func layout() -> void:
	if title and visible and DisplayServer.get_name()!="headless":
		if not _sign:
			_sign = Sign.new()
			add_child(_sign)
		var px := get_viewport().get_screen_transform().get_scale().x
		var width := clampi(ceili(px*MARK_RECT.size.x*1.2),900,1900)
		var target := Vector2i(width,roundi(width*.264))
		if _sign.size!=target:
			_sign.size = target
		var at := (cursor-MARK_RECT.position)/MARK_RECT.size
		_sign.sample(clock,2.,Vector3(at.x,at.y,1.) if MARK_RECT.has_point(cursor) else Vector3.ZERO)
	elif _sign:
		_sign.queue_free()
		_sign = null
	veil.set_shader_parameter("cover", float(title))
	veil.set_shader_parameter("finish", float(done))
	queue_redraw()


func response(p: Vector2, success: bool) -> void:
	flare_origin = p
	sparkling = success
	flare = clock


func _centered(font: Font, line: String, center: Vector2, px: int, color: Color) -> void:
	var point := center - Vector2(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, 0)
	draw_string(font, point.round(), line, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	if curtain < 0.98:
		if title:
			_heading()
			_action(SHORE,"看海")
			_action(PLAY, "起风")
		elif done:
			draw_string(DISPLAY, Vector2(84,775), "风还在吹。", HORIZONTAL_ALIGNMENT_LEFT, -1, 51, WHITE)
			var invitation := "再抖抖床单，鲸会陪你多游一会儿。" if message.is_empty() else message
			draw_string(LETTER, Vector2(87,839), invitation, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, WHITE)
			_action(SHORE,"去看海")
			_action(REPLAY, "上三楼" if journey else "再玩一次")
		elif not message.is_empty():
			_centered(LETTER, message, Vector2(800,826), 31, Color(WHITE, text_alpha))
		if not title and (not done or journey):
			_button(AGAIN, 0)
		_button(MUTE, 1)
		if glow > 0.01 and not title and not done:
			_hint()
		if flare >= 0 and clock - flare < 0.85:
			_rings()
	if curtain > 0.001:
		draw_rect(Rect2(0,0,1600,900), Color(1.0,0.956,0.853,curtain))


func _heading() -> void:
	var mark: Texture2D = _sign.get_texture() if _sign else WORDMARK
	draw_texture_rect(mark,Rect2(MARK_RECT.position+Vector2(2,5),MARK_RECT.size),false,Color(.05,.14,.18,.44))
	draw_texture_rect(mark,MARK_RECT,false)


func _stroke(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, weight: float) -> void:
	var path := PackedVector2Array()
	for i in 19:
		path.append(a.bezier_interpolate(b,c,d,i/18.0))
	draw_polyline(path,col,weight,true)


func _action(p: Vector2, caption: String, shadow := false) -> void:
	var over := p.distance_to(cursor) < 119
	var color := GLINT if over else WHITE
	var tip := 6.0 if over else 0.0
	var width := 98.0 if done else 74.0
	var label := caption if done else "  ".join(caption.split(""))
	if shadow:
		_centered(LETTER,label,p+Vector2(-11,6-tip),32 if done else 38,Color("123e4d"))
	_centered(LETTER,label,p+Vector2(-12,4-tip),32 if done else 38,color)
	draw_set_transform(p+Vector2(-12,22),0.0)
	var turn := 3*sin(clock*1.72)
	_stroke(Vector2(-width,2),Vector2(-28,-13+turn),Vector2(7,13+turn),Vector2(width+tip, -3),color,2.2)
	_stroke(Vector2(-width+16,7),Vector2(-9,1+turn),Vector2(3,11+turn),Vector2(width-12,5),Color(color,0.65),1.2)
	if p == SHORE:
		var hull := Vector2(width-3+turn,-3)
		draw_polyline(PackedVector2Array([hull+Vector2(-12,-6),hull+Vector2(14,-6),hull+Vector2(8,0),hull+Vector2(-8,0),hull+Vector2(-12,-6)]),color,1.8,true)
		draw_polyline(PackedVector2Array([hull+Vector2(1,-7),hull+Vector2(1,-25),hull+Vector2(-10,-9),hull+Vector2(1,-9)]),color,1.8,true)
	else:
		_stroke(Vector2(width-1,-3),Vector2(width+23+tip,-9),Vector2(width+8,-27),Vector2(width-4,-14),color,2.2)
	draw_set_transform(Vector2.ZERO)


func _button(p: Vector2, symbol: int) -> void:
	var over := p.distance_to(cursor)<37
	var col := GLINT if over else WHITE
	draw_set_transform(p,0,Vector2.ONE * (1.1 if over else 1.0))
	if symbol == 0:
		draw_arc(Vector2.ZERO,14.5,-2.89,2.26,43,col,2.65,true)
		draw_polyline(PackedVector2Array([Vector2(-17,-15),Vector2(-14,-3),Vector2(-3,-7)]),col,2.7,true)
	else:
		draw_polyline(PackedVector2Array([Vector2(-16,-5),Vector2(-10,-5),Vector2(-2,-12),Vector2(-2,12),Vector2(-10,5),Vector2(-16,5),Vector2(-16,-5)]),col,2.6,true)
		if not muted:
			for size in [9.0,16.0]:
				draw_arc(Vector2(-1,0),size,-0.85,0.85,22,col,2.8,true)
		else:
			draw_line(Vector2(4,-6),Vector2(16,6),col,2.6,true)
			draw_line(Vector2(4,6),Vector2(16,-6),col,2.6,true)
	draw_set_transform(Vector2.ZERO)


func _hint() -> void:
	var f := fmod(clock/2.35,1.0)
	var pos := guide + direction * smoothstep(0.1,0.74,f)
	var pulse := (1.0-smoothstep(0.71,1.0,f)) * glow
	var ink := Color("1f626e")
	if target != Vector2.ZERO:
		for n in 12:
			var angle := n * TAU/12.0 + 0.19 * clock
			draw_arc(target,34+3*sin(clock*3),angle,angle+0.3,6,Color(WHITE,glow),2.6,true)
	if direction.length() > 1:
		var end := guide + direction
		var d := direction.normalized()
		draw_dashed_line(guide,end,Color(ink,0.73*glow),2.4,6.0,true,true)
		draw_polyline(PackedVector2Array([end-d.rotated(-0.56)*14,end,end-d.rotated(0.56)*14]),Color(ink,0.9*glow),2.5,true)
	draw_circle(pos,11,Color(ink,0.89*pulse),false,2.4,true)
	draw_circle(pos,14,Color(WHITE,0.85*pulse),false,1.8,true)
	draw_circle(guide,19+f*17,Color(WHITE,0.84*(1-f)*glow),false,1.8,true)


func _rings() -> void:
	var age := (clock - flare) / 0.85
	var p := flare_origin
	for i in 2:
		draw_circle(p,8+age*(104+28*i), Color(WHITE,0.52*pow(1-age,2)),false,1.8,true)
	if not sparkling:
		return
	for i in 15:
		var angle := i * 4.62
		var pos := p + Vector2(cos(angle),sin(angle)-0.82) * (45 + 7*(i%7)) * age
		pos.y += 84*age*age
		var r := (2.8 + i%4)*(1.0-age)
		draw_circle(pos,r,Color("81d8e29a"),true,-1,true)
		draw_circle(pos-Vector2(0.3,0.4)*r,r*0.51,WHITE,true,-1,true)
