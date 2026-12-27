extends RefCounted

const Craft := preload("res://world/details/quay_mesh.gd")
const FONT := preload("res://ui/letter.ttf")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const OAK := Color("b8794b")
const WALNUT := Color("6f402e")
const BRASS := Color("cc9955")
const CREAM := Color("ede4c5")
const TEAL := Color("276468")
const PENCILS := [Color("d64832"),Color("235078"),Color("efb435"),Color("317662"),Color("8e4531"),Color("4998ad")]
var stage
var room: Node3D
var date := Label3D.new()
var dust := ShaderMaterial.new()
var calendar := Node3D.new()


func build(host: Node) -> void:
	stage = host
	room = host.room
	_ledge()
	_desk()
	_calendar()
	_mounts()
	_specks()


func _ledge() -> void:
	# Skirting and tongue-and-groove panelling below the sill.
	stage.block(room,Vector3(.08,.027,1.2),Vector3(6.,.053,2.62),WALNUT)
	for i in 14:
		var paint := TEAL.lerp(Color("73947c"),.24+.104*sin(i*2.1))
		stage.block(room,Vector3(.105+i*.194,.229,.022),Vector3(.191,.44,.042),paint)
	stage.block(room,Vector3(1.266,.395,.043),Vector3(2.56,.059,.074),WALNUT)
	stage.block(room,Vector3(1.266,.082,.043),Vector3(2.56,.103,.079),OAK)
	for x in [-2.421,-.08]:
		stage.block(room,Vector3(x,1.386,.118),Vector3(.037,2.29,.023),Color("d1a169"))
		for y in [.31,2.46]:
			stage.oval(room,Vector3(x,y,.136),Vector3(.012,.012,.005),stage.style("metal",BRASS))
	stage.block(room,Vector3(-1.255,2.626,.07),Vector3(2.51,.032,.16),OAK)
	stage.block(room,Vector3(-1.255,2.609,.153),Vector3(2.53,.048,.028),WALNUT)


func _desk() -> void:
	var wood := Craft.new()
	var brass := Craft.new()
	var paper := Craft.new()
	var porcelain := Craft.new()
	var top := .446
	for x in [-2.43,-.731]:
		for z in [.423,.946]:
			stage.block(room,Vector3(x,.215,z),Vector3(.067,.43,.064),WALNUT)
		stage.block(room,Vector3(x,.149,.68),Vector3(.045,.063,.581),OAK)
	stage.block(room,Vector3(-1.586,.345,.694),Vector3(1.814,.127,.618),WALNUT)
	stage.block(room,Vector3(-1.586,top-.031,.694),Vector3(1.956,.062,.681),OAK,"wood",.016)
	for x in [-2.015,-1.155]:
		stage.block(room,Vector3(x,.344,1.009),Vector3(.812,.09,.028),OAK)
		brass.disk(Vector3(x,.344,1.023),Z,.026,.026,BRASS,24)

	# The pencils actually enter an open tin. Small ferrules hold the erasers.
	var p := Vector3(-2.034,top,.661)
	porcelain.turn(p,Y,PackedVector2Array([Vector2(0,0),Vector2(.105,0),Vector2(.112,.019),
		Vector2(.117,.204),Vector2(.123,.214),Vector2(.12,.224),Vector2(.107,.225),
		Vector2(.102,.212),Vector2(.095,.021),Vector2(0,.016)]),TEAL,72)
	for y in [.015,.030,.206,.217]:
		brass.ring(p+Y*y,Y,.113 if y<.2 else .123,.0034,BRASS)
	for i in 9:
		var a := i*TAU/9.
		var dir := X.rotated(Y,a)
		var point := p+dir*.013+Y*.022
		var axis := (Y+dir*(.263+.066*sin(i*8.))).normalized()
		var end := point+axis*(.36+.081*cos(4.08*i))
		var tint: Color = PENCILS[i%6]
		wood.rod(point,end,.0128,tint,6,-1,true)
		wood.rod(end,end+axis*.034,.0128,CREAM,12,.004)
		wood.rod(end+axis*.034,end+axis*.048,.004,tint,12,.0004,true)
		brass.rod(end-axis*.071,end-axis*.061,.0136,BRASS,12)
	# Bound exercise books with a paper fore-edge and folded linen spines.
	for i in 3:
		var base := Vector3(-.935,top+.015+i*.035,.692+.016*sin(i*3.7))
		var tint: Color = [Color("3e6a70"),Color("a65032"),Color("43556f")][i]
		stage.block(room,base,Vector3(.397,.031,.301),tint,"cloth",.004)
		paper.box(base+Z*.006,Vector3(.377,.02,.296),CREAM.darkened(.11*i))
		paper.box(base+Y*.016,Vector3(.135,.001,.09),CREAM)
		brass.box(base-X*.15+Z*.153,Vector3(.013,.031,.001),BRASS)

	# A blank, bent-open spread. The spine is below the two turned page roots.
	for s in [-1.,1.]:
		var start := paper.vertices.size()
		for j in 25:
			var t := j/24.
			for k in 2:
				var rise := sin(t*2.83)*.027+.007
				var v := Vector3(-1.542+s*.268*t,top+rise,.553+.343*k+.041*s*t)
				paper.vertex(v,Vector3(-s*.27*cos(t*2.83),1,0).normalized(),CREAM)
				if j and k:
					var q := start+j*2+k
					paper.quad(q-3,q-2,q,q-1)
		# Graphite lines follow the curve of the paper, including the gathered spine.
		for row in 7:
			var prev := Vector3.ZERO
			for n in 13:
				var t := .136 + n*(.055+.005*cos(row*3.16))
				var v := Vector3(-1.542+s*.268*t,top+.0081+.027*sin(t*2.83),.618+.029*row+.041*s*t)
				if n>0:
					paper.rod(prev,v,.0016,Color("739598"),5)
				prev=v
		var p0 := Vector3(-1.542,top+.003,.724)
		stage.block(room,p0+X*s*.14,Vector3(.277,.006,.39),Color("714632"),"cloth",.002)
	for i in 2:
		var tip := Vector3(-1.444+.076*i,top+.013,.969-.019*i)
		wood.rod(tip,tip+X*.16+Z*.023,.0108,PENCILS[i],10,-1,true)
		paper.rod(tip+X*.032,tip+X*.107+Z*.011,.0115,CREAM,10)
	stage.piece(room,wood.bake(),Vector3.ZERO,stage.style("wood",Color.WHITE,.47))
	stage.piece(room,porcelain.bake(),Vector3.ZERO,stage.style("ceramic",Color.WHITE))
	stage.piece(room,brass.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	stage.piece(room,paper.bake(),Vector3.ZERO,stage.style("cloth",Color.WHITE))


func _calendar() -> void:
	room.add_child(calendar)
	calendar.position = Vector3(1.052,.558,.20)
	var g := Craft.new()
	stage.block(calendar,Vector3(0,.017,0),Vector3(.429,.034,.214),WALNUT)
	stage.block(calendar,Vector3(0,.157,0),Vector3(.37,.264,.045),OAK)
	stage.block(calendar,Vector3(0,.152,.036),Vector3(.361,.234,.036),CREAM,"cloth",.004)
	stage.block(calendar,Vector3(0,.242,.057),Vector3(.359,.046,.009),Color("bd3e28"))
	for i in 8:
		var p := Vector3((i-3.5)*.043,.271,.034)
		g.ring(p,X,.031,.003,BRASS,TAU,0,26)
	stage.piece(calendar,g.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	calendar.add_child(date)
	date.font = FONT
	date.font_size = 88
	date.pixel_size = .00135
	date.position = Vector3(0,.134,.057)
	date.modulate = Color("6a3427")
	date.outline_size = 0
	date.text = "2026"


func _mounts() -> void:
	var oak := Craft.new()
	var brass := Craft.new()
	for side in [-1.,1.]:
		var x := -.044 if side<0 else 2.251
		var depth := .208 if side<0 else .315
		var lo := Vector3(x,.647,depth)
		var hi := Vector3(x,2.206,depth)
		brass.rod(lo,hi,.017,BRASS,24,-1,true)
		for p in [lo,hi]:
			var anchor: Vector3 = p
			# Bosses and anchor plates connect the sliders to the timber.
			brass.disk(anchor-Z*(depth-.048),Z,.057,.045,BRASS)
			brass.rod(anchor-Z*(depth-.08),anchor,.03,WALNUT,28,-1,true)
			brass.disk(anchor,Z,.046,.026,BRASS)
			brass.disk(anchor+Z*.026,Z,.019,.011,OAK)
		oak.box((lo+hi)*.5-Z*(depth-.025),Vector3(.109,1.69,.08),WALNUT)
	stage.piece(room,oak.bake(),Vector3.ZERO,stage.style("wood",Color.WHITE))
	stage.piece(room,brass.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))


func _specks() -> void:
	var g := Craft.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 54
	for i in 112:
		var p := Vector3(rng.randf_range(-2.24,1.81),rng.randf_range(.52,2.46),rng.randf_range(.32,1.26))
		var size := rng.randf_range(.002,.0072)
		g.panel(p+Y*size,p+X*size,p-Y*size,p-X*size,Color.WHITE)
	dust.shader = preload("res://floors/summer/light.gdshader")
	stage.piece(room,g.bake(),Vector3.ZERO,dust).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func pose(time: float, amount: float) -> void:
	date.text = str(2026-roundi(20.*clampf((amount-.202)/.793,0.,1.)))
	dust.set_shader_parameter("clock",time)
	dust.set_shader_parameter("glow",amount)
