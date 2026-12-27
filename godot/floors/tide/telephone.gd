extends Node3D
## First-person call. The net and the handset hang from the same grip points
## throughout the lift, even while the lens turns to follow the surf.
const Hand := preload("res://floors/home/grip.gd")
const Melon := preload("res://shared/melon.gd")
const Clay := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SKIP := Vector2(1448,808)
const RING := 4.75
const START := [.47,2.04,5.46,9.45]
const VOICE := [&"where_phone",&"big_surf",&"no_sea",&"carry_sea"]
const LINES := ["“到哪儿啦？”","“楼下。今天浪可大了。”","“是吗？我这儿一点都听不见。”","“那我给你带上去。”"]
const SWELL := 9.24
const END := 12.51

var active := false
var answered := false
var picking_up := false
var phone := Node3D.new()
var bag: Node3D
var left := Hand.new()
var right := Hand.new()
var time := 0.
var _screen := ShaderMaterial.new()
var _ring_at := .36
var _line := -1
var _origin := Vector2.ZERO
var _slide := 0.
var _pickup := 0.
var _clock := 0.
var _finger := 0.
var _cradle: Transform3D
var _stage: Node3D


func build(host: Node3D) -> void:
	_stage = host
	bag = Melon.build(host,self)
	add_child(left)
	left.build(-1.)
	add_child(right)
	right.build(1.)
	var axis := Vector3(.487,-.96,.231).normalized()
	var up := Vector3.FORWARD.slide(axis).normalized().rotated(axis,.397)
	_cradle = Transform3D(Basis(axis,up,axis.cross(up)),Vector3(.018,-.029,.002))
	for skin in right.layers:
		skin.set_shader_parameter("phone_hold",true)
		skin.set_shader_parameter("handset",_cradle)
		skin.set_shader_parameter("pose",Vector3(.332,.803,.0))
	add_child(phone)
	_handset()
	reset()


func reset() -> void:
	hide()
	active = false
	answered = false
	picking_up = false
	time = 0.
	_slide = 0.
	_pickup = 0.
	_clock = 0.
	_finger = 0.
	_ring_at = .36
	_line = -1


func _piece(body: Mesh, paint: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = body
	model.material_override = paint
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	phone.add_child(model)
	return model


# Cross sections of the case and glass. Each arc ends at a straight side.
func _case(batch: Clay, at: float, size: Vector2, depth: float, dye: Color) -> void:
	var start := batch.vertices.size()
	var radius := .0092
	var bevel := minf(.0015,depth*.45)
	var segments := 12
	var sides := 4*(segments+1)
	var rings := [Vector3(0,at,0),Vector3(radius-bevel,at,0),
		Vector3(radius,at+bevel,1),Vector3(radius,at+depth-bevel,1),
		Vector3(radius-bevel,at+depth,0),Vector3(0,at+depth,0)]
	for j in rings.size():
		var k: Vector3 = rings[j]
		for i in sides:
			var corner := i/(segments+1)
			var angle := (float(i%(segments+1))/segments + corner)*PI*.5
			var n := Vector3(cos(angle),sin(angle),0)
			var dir := Vector2.from_angle((corner+.5)*PI*.5).sign()
			var pt := dir*(size*.5-Vector2.ONE*radius)
			var p := Vector3(pt.x,pt.y,k.y)+n*k.x if k.x>0 else Z*k.y
			var normal := n if k.z>0. else (-Z if j<2 else Z)
			batch.vertex(p,normal,dye,Vector2(.5+p.x/size.x,.5+p.y/size.y))
			if j:
				var a := start+j*sides+i
				var b := start+j*sides+(i+1)%sides
				batch.quad(a-sides,a,b,b-sides)


func _text(words: String, height: float, y: float) -> void:
	var lettering := TextMesh.new()
	lettering.font = preload("res://ui/letter.ttf")
	lettering.font_size = 132
	lettering.pixel_size = height/132.
	lettering.text = words
	lettering.depth = .00004
	lettering.curve_step = .15
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("fffae9")
	_piece(lettering,ink).position = Vector3(0,y,.00562)


func _handset() -> void:
	var trim := Clay.new()
	_case(trim,-.0053,Vector2(.079,.158),.0091,Color("bc7e43"))
	_case(trim,.0026,Vector2(.0777,.1565),.0022,Color("192d37"))
	trim.box(Vector3(.0395,.019,.0001),Vector3(.0014,.0175,.0035),Color("a56539"))
	for h: float in [.031,.017]:
		trim.box(Vector3(-.0395,h,.0001),Vector3(.0013,.0121,.0035),Color("9a6842"))
	_piece(trim.bake(),_stage.style("metal",Color.WHITE))
	var glass := Clay.new()
	_case(glass,.00475,Vector2(.0725,.1515),.00075,Color.WHITE)
	_screen.shader = preload("res://floors/tide/handset.gdshader")
	_piece(glass.bake(),_screen)
	_text("外婆",.0112,.0398)
	_text("接听",.0063,-.0594)


func ear() -> Vector2:
	return _stage.at(phone.global_position)


func press(p: Vector2) -> void:
	if answered or not phone.visible or time<.37:
		return
	var offset := p-ear()
	var size := ear().distance_to(_stage.at(phone.global_transform*(Y*.079)))
	if absf(offset.x)<size*.84 and absf(offset.y)<size*1.21:
		picking_up = true
		_origin = p


func drag(p: Vector2) -> void:
	if picking_up:
		_slide = clampf((_origin.y-p.y)/119.,0.,1.)


func cancel() -> void:
	picking_up = false


func release(p: Vector2) -> void:
	if not picking_up:
		return
	drag(p)
	picking_up = false
	if p.distance_to(_origin)>27. and _slide<.54:
		return
	_pickup = _slide
	answered = true
	time = 0.
	_stage.sound.cue(&"skip_call")


func warm_view() -> void:
	# Draw both grips and the glass during the load, without advancing
	# the call, ringing or touching the story's delivery record.
	show()
	_clock = 1.
	_hands(0.)


func _hands(dt: float) -> void:
	# A short, damped swing at the knot follows the last two steps.
	var walk := _clock
	var present := smoothstep(.0,.94,walk)*(1.-smoothstep(.53,2.42,time)*float(answered))
	var glance := smoothstep(.19,.93,walk)
	var swaying := sin(4.7*walk)*exp(-.78*walk)
	bag.visible = present>.002
	left.visible = bag.visible
	if bag.visible:
		bag.position = Vector3(-.202+.015*sin(walk*2.53),-.422+.518*present+.007*swaying,-.593)
		bag.rotation = Vector3(.379+.07*swaying,.17+.12*sin(1.3*walk),-.054+.08*swaying)
		left.place(bag.position,Vector3(-.524,-.452,.074),dt,.93,0.,.17)
	var listen := smoothstep(.19,.83,time) if answered else .0
	phone.visible = glance>.003 and listen<.998
	right.visible = phone.visible
	if not phone.visible:
		return
	var vibration := sin(walk*93.)*smoothstep(.32,.58,walk)*(1.-smoothstep(.7,1.61,walk))
	var slide := _pickup*(1.-listen) if answered else _slide
	phone.position = Vector3(.079+.004*sin(walk*2.),-.288+.281*glance+.036*slide,-.363+.002*vibration)
	phone.position += Vector3(.162,.092,.226)*listen
	phone.rotation = Vector3(-.105+.014*sin(walk*2.2),-.267-1.04*listen,.121+.012*vibration+.14*slide)
	right.transform = phone.transform*_cradle
	var down := picking_up or (answered and time<.176)
	_finger = move_toward(_finger,float(down),dt*8.)
	for skin in right.layers:
		skin.set_shader_parameter("pickup",Vector2(_finger,slide))
	_screen.set_shader_parameter("state",Vector2(walk,slide))


# Turn to the open quay when the caller mentions the waves. A single view
# follows the crest over the rail and across the paving back to the shop.
func frame(dt: float, crest: Vector3) -> void:
	var lens: Camera3D = _stage.lens
	var angle := smoothstep(.0,1.08,time) if not answered else 1.-smoothstep(.0,1.62,time)
	var seawards := smoothstep(2.03,5.37,time) if answered else .0
	var settle := smoothstep(SWELL+.65,SWELL+2.89,time) if answered else .0
	var follow := seawards*(1.-settle)
	var step := sin(time*5.4)*exp(-1.35*time) if not answered else .0
	var eye := lens.position+Vector3(.37,.022*step,-.288)*angle
	var aim := lens.position-lens.basis.z*5.78+Vector3(.31,-.84+.055*step,0.)*angle
	eye = eye.lerp(Vector3(3.12,1.587,5.39),follow)
	var pier := Vector3(8.663,1.02,-1.33)
	var wave := smoothstep(SWELL-.19,SWELL+1.14,time)*(1.-smoothstep(SWELL+1.81,SWELL+2.89,time))
	aim = aim.lerp(pier,follow).lerp(crest+Vector3(.03,.291,-.18),wave)
	lens.look_at_from_position(eye,aim)
	lens.angle += 5.77*angle+8.4*follow
	lens.force_update_transform()
	_hands(dt)


func advance(dt: float) -> void:
	_clock += dt
	time += dt
	if not answered:
		if not picking_up:
			_slide = move_toward(_slide,0.,dt*4.)
		if time>=_ring_at:
			_ring_at += RING
			_stage.sound.point(ear())
			_stage.sound.cue(&"phone")
		_stage.hint("点一下手机，接外婆的电话" if time>1.1 else "")
		return
	if _line+1<START.size() and time>=START[_line+1]:
		_line += 1
		_stage.sound.point(Vector2(1220 if _line%2==0 else 800,420))
		_stage.sound.cue(VOICE[_line])
	_stage.hint(LINES[_line] if _line>=0 else "")
