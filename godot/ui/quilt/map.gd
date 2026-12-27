extends Node2D
## Appliqué islands joined by a running stitch. The captions and gestures
## share the resting positions, even while the selected patch lifts.
const ATLAS := preload("res://ui/quilt/islands.png")
const HEM := preload("res://ui/quilt/patch.gdshader")
const CUTS: Array[Rect2] = [
	Rect2(6,2,580,438), Rect2(588,3,595,434), Rect2(1196,3,562,442),
	Rect2(1,452,584,431), Rect2(587,440,589,444), Rect2(1181,449,589,428),
]
const TILT := [-.045,.025,-.032,.031,-.035,.044]
const COVER := Rect2(366,795,217,92)
const SILK := Color("ffdaa0")
const TEAL := Color("8ec7c5")
const SHADOW := Color("062c3b96")
var _patches: Array[ColorRect] = []
var _lift := PackedFloat32Array([0.,0.,0.,0.,0.,0.])
var _margin := Vector2.ZERO
var _open := 1
var _last := -1.


static func center(which: int, margin: Vector2) -> Vector2:
	var gap := minf(48.,margin.y*.31)
	if which==0:
		return COVER.get_center()+Vector2(0,gap)
	var col := (which-1)%3-1
	var x := 800.+col*(469.+minf(108.,margin.x*.41))
	return Vector2(x,239.+gap*.30 if which<=3 else 591.+gap)


static func hit(p: Vector2, margin: Vector2) -> int:
	var back := center(0,margin)
	if Rect2(back-COVER.size*.5,COVER.size).has_point(p):
		return 0
	for i in range(1,7):
		var d := p-center(i,margin)
		if absf(d.x)<=203. and d.y>=-136. and d.y<=201.:
			return i
	return -1


func _ready() -> void:
	show_behind_parent = true
	var size := ATLAS.get_size()
	for cut in CUTS:
		var patch := ColorRect.new()
		patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		patch.size = cut.size*1.2*(251./cut.size.y)
		patch.pivot_offset = patch.size*.5
		var material := ShaderMaterial.new()
		material.shader = HEM
		material.set_shader_parameter("atlas",ATLAS)
		material.set_shader_parameter("region",Vector4(cut.position.x/size.x,cut.position.y/size.y,cut.size.x/size.x,cut.size.y/size.y))
		patch.material = material
		add_child(patch)
		_patches.append(patch)


func arrange(margin: Vector2, highest: int, chosen: int, clock: float) -> void:
	if _open!=highest or _margin!=margin:
		_open = highest
		_margin = margin
		queue_redraw()
	var dt := clock-_last
	for k in _patches.size():
		var patch := _patches[k]
		var goal := float(k+1==chosen and chosen<=highest)
		_lift[k] = lerpf(_lift[k],goal,1.-exp(-16.*dt))
		patch.scale = Vector2.ONE*(1.+.056*_lift[k])
		patch.rotation = TILT[k]*(1.-.77*_lift[k])
		patch.position = center(k+1,margin)-patch.pivot_offset-Vector2(0,5.*_lift[k])
		patch.material.set_shader_parameter("lift",_lift[k])
		patch.material.set_shader_parameter("locked",float(k+1>highest))
	_last = clock


func _sew(curve: Curve2D, ink: Color) -> void:
	var strands := PackedVector2Array()
	var distance := 0.
	while distance<curve.get_baked_length():
		strands.append(curve.sample_baked(distance))
		strands.append(curve.sample_baked(distance+9.5))
		distance += 16.
	draw_set_transform(Vector2(.6,1.9))
	draw_multiline(strands,SHADOW,3.6,true)
	draw_set_transform(Vector2.ZERO)
	draw_multiline(strands,ink,3.,true)
	draw_set_transform(Vector2(0,-.7))
	draw_multiline(strands,Color(1.,.965,.854,.6*ink.a),1.,true)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	for i in range(1,6):
		var a := center(i,_margin)
		var b := center(i+1,_margin)
		var p := (a+b)*.5
		var curve := Curve2D.new()
		var ink := SILK if i<_open else TEAL
		match i:
			1:
				curve.add_point(a+Vector2(95,43),Vector2.ZERO,Vector2(142,92))
				curve.add_point(p-Vector2(6,58),Vector2(-53,22),Vector2(58,-24))
				curve.add_point(b-Vector2(91,7),Vector2(-132,66))
			2:
				curve.add_point(a+Vector2(85,-3),Vector2.ZERO,Vector2(180,-155))
				curve.add_point(p+Vector2(3,38),Vector2(80,-64),Vector2(-95,76))
				curve.add_point(b-Vector2(86,0),p-b+Vector2(85,-57))
			3:
				# Follow the outside of the bowl back round to the shell.
				var y := p.y+25.
				curve.add_point(a,Vector2.ZERO,Vector2(324,-94))
				curve.add_point(Vector2(a.x+138,y),Vector2(168,0),Vector2(-209,0))
				curve.add_point(Vector2(1037,y-16.),Vector2(56,0),Vector2(-65,0))
				curve.add_point(Vector2(800,y+4.),Vector2(110,0),Vector2(-109,0))
				curve.add_point(Vector2(567,y-14.),Vector2(54,0),Vector2(-65,0))
				curve.add_point(Vector2(b.x-90,y),Vector2(163,0),Vector2(-191,0))
				curve.add_point(b,Vector2(-246,12))
				ink.a = .55
			4:
				curve.add_point(a+Vector2(58,26),Vector2.ZERO,Vector2(220,88))
				curve.add_point(b-Vector2(76,6),Vector2(-98,-122))
			5:
				curve.add_point(a+Vector2(68,-28),Vector2.ZERO,Vector2(108,49))
				curve.add_point(p-Vector2(6,25),Vector2(-48,-94),Vector2(62,121))
				curve.add_point(b-Vector2(41,0),Vector2(-148,76))
		_sew(curve,ink)
