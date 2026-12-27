extends Node3D

const Batch := preload("res://world/details/surface.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const Garden := preload("res://world/details/bougainvillea.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const GREEN := Color("24675f")
const OLD := Color("476f71")
const DARK := Color("223c42")
const WOOD := Color("ac693f")
const OAK := Color("855239")
const GOLD := Color("eaa943")
const BRASS := Color("cd803f")
const CREAM := Color("ffe8bb")
const MILK := Color("efdbc3")
const RED := Color("d7412c")
const TYRE := Color("272329")

var owner_stage: Node3D
var wall := Batch.new()
var metal := Craft.new()
var wood := Craft.new()
var enamel := Craft.new()
var planted := Batch.new()
var pantry := preload("res://floors/tide/pantry.gd").new()
var shade := Batch.new()
var curtain := ShaderMaterial.new()
var wash := ShaderMaterial.new()
var awnings: Array[Node3D] = []
var wheels: Array[Node3D] = []
var spokes: Array[ShaderMaterial] = []
var bell := Node3D.new()
var citrus: Array[MeshInstance3D] = []
var bobbing := -10.
var _signal := .0
var _fruit_positions: Array[Vector3] = []
var _pool := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var garden := Garden.new(planted)
var lamps: Array[ShaderMaterial] = []
var orchard := MultiMeshInstance3D.new()
var spill := MeshInstance3D.new()
var _bell_time := -20.
var doorbell := Node3D.new()
var fan := Node3D.new()
var balcony := Node3D.new()
var sleeves := Node3D.new()
var _look_out := -30.
const PEG_X := [3.816,4.084,4.356,4.628,5.16]
var tags: Array[MeshInstance3D] = []
var stitched := Vector4(-8.,-8.,-8.,-8.)
var spanners: Array[MeshInstance3D] = []
var _swung := PackedFloat32Array()
var _fan_at := -30.
var _fan_angle := 0.
var _last_t := 0.
var hover := -1
var _nudged := false
var _cursor := Vector2.INF
const FAN := 6
const CHIME := 7
const NEIGHBOUR := 8
const CAT := 9
const ORANGE := 10
const CRATE := 11
const SPARROWS := 12
const KEYS := [&"spanner0",&"spanner1",&"spanner2",&"spanner3",&"spanner4",&"spanner5",
		&"fan",&"bell",&"neighbour",&"cat",&"orange",&"crate",&"sparrows"]
var _pressed := -1
var _down := Vector2.ZERO


func _place(mesh: Mesh, paint: Material, parent: Node3D = self) -> MeshInstance3D:
	var object := MeshInstance3D.new()
	object.mesh = mesh
	object.material_override = paint
	parent.add_child(object)
	return object


func _shop_paint() -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://world/details/quay.gdshader")
	finish.set_shader_parameter("timber",preload("res://materials/wood_table_001_diff_1k.jpg"))
	finish.set_shader_parameter("timber_normal",preload("res://materials/wood_table_001_nor_gl_1k.jpg"))
	finish.set_shader_parameter("weave",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	return finish


func ring_at(p: Vector2,t: float) -> bool:
	if p.distance_to(owner_stage.at(doorbell.position-U*.17))>58.:
		return false
	_bell_time = t
	_look_out = t
	owner_stage.sound.point(p)
	owner_stage.sound.cue(&"little_bell")
	return true


func quiet() -> void:
	_fan_at = -30.
	_fan_angle = 0.
	_last_t = 0.
	_swung.fill(-30.)
	_cursor = Vector2.INF
	hover = -1
	_nudged = false
	_pressed = -1


func _near(p: Vector2) -> int:
	if not p.is_finite():
		return -1
	if p.distance_to(owner_stage.at(fan.position))<46.:
		return FAN
	if p.distance_to(owner_stage.at(doorbell.position-U*.17))<53.:
		return CHIME
	if p.distance_to(owner_stage.at(balcony.position+U*.41))<66.:
		return NEIGHBOUR
	if p.distance_to(owner_stage.at(owner_stage.creatures.kitten.head.global_position))<108.:
		return CAT
	if owner_stage.step in [owner_stage.Step.LIFT,owner_stage.Step.CHOOSE]:
		if p.distance_to(owner_stage.at(owner_stage.street.orange.position))<48.:
			return ORANGE
		if ((p-owner_stage.at(citrus[3].global_position))/Vector2(88.,55.)).length()<1.:
			return CRATE
		var birds: Node3D = owner_stage.street.sparrows
		var u: float = birds.along_wire(owner_stage,p)
		if p.distance_to(owner_stage.at(birds.line_at(u)+U*.055))<=57.:
			return SPARROWS
	var nearest := 42.
	var note := -1
	for i in spanners.size():
		var wrench := spanners[i]
		var pivot: Vector2 = owner_stage.at(wrench.position)
		var tip: Vector2 = owner_stage.at(wrench.to_global(Vector3.DOWN*.39))
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,pivot,tip))
		if d<nearest:
			nearest = d
			note = i
	return note


func brush(p: Vector2, linger: float) -> void:
	var thing := _near(p)
	if _pressed>=0 and thing!=_pressed:
		_pressed = -1
	if thing!=hover:
		_nudged = false
		hover = thing
	_cursor = p
	if hover<0 or _nudged or linger<.84:
		return
	_nudged = true
	_pressed = -1
	match hover:
		CAT:
			owner_stage.street.chirrup()
		ORANGE:
			owner_stage.street.roll_on()
		CRATE:
			splash(owner_stage.clock)
		SPARROWS:
			if not owner_stage.street.sparrows.touch(owner_stage,p):
				return
		_:
			_knock(hover,p,owner_stage.clock)
	owner_stage.trinket.emit(KEYS[hover],true)


func nudge(p: Vector2) -> bool:
	var thing := _near(p)
	if thing<0 or thing>=CAT:
		return false
	_down = p
	_pressed = thing
	hover = thing
	_nudged = false
	_cursor = p
	return true


func release_nudge(p: Vector2) -> bool:
	if _pressed<0:
		return false
	var slot := _pressed
	_pressed = -1
	if p.distance_to(_down)<38.:
		_knock(slot,_down,owner_stage.clock)
		touched(slot)
	return true


func touched(slot: int) -> void:
	hover = slot
	_nudged = true
	owner_stage.trinket.emit(KEYS[slot],false)


func cancel_nudge() -> void:
	_pressed = -1
	_nudged = true


func _knock(index: int,p: Vector2,t: float) -> void:
	owner_stage.sound.point(p)
	match index:
		FAN:
			_fan_at = t
			owner_stage.sound.cue(&"pin")
		CHIME:
			ring_at(p,t)
		NEIGHBOUR:
			_look_out = t
			owner_stage.sound.world(&"shutters",balcony.position)
		_:
			_swung[index] = t
			owner_stage.sound.world(&"pedal",spanners[index].position)
			owner_stage.sound.ripple(.79+.151*index)


func flotilla(t: float, active: bool, charge: float, up: float, reach: float, strength: float,
		return_x := INF, current := Vector3.ZERO) -> void:
	var flood := charge*(1.-.89*up)*(1.-reach) if active else 0.
	orchard.visible = flood>.01
	spill.visible = orchard.visible
	if not orchard.visible:
		return
	orchard.multimesh.visible_instance_count = 54 if current.x>0. else -1
	for surface in [orchard,spill]:
		surface.material_override.set_shader_parameter("swell",Vector3(t,flood,strength))
		surface.material_override.set_shader_parameter("return_x",return_x if is_finite(return_x) else 8.)
		surface.material_override.set_shader_parameter("current",current)


func _orange_sea() -> void:
	var fruit := preload("res://floors/tide/pantry.gd").new()
	fruit.fruit(-U*.078,false,.12,20)
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_custom_data = true
	field.mesh = fruit.bake()
	field.instance_count = 210
	var seeds := RandomNumberGenerator.new()
	seeds.seed = 2759
	var places: Array[Vector2] = []
	for i in field.instance_count:
		var place := Vector2.ZERO
		var best := -1.
		for attempt in 42:
			var x := seeds.randf_range(-3.024,1.89)
			var half := .764-.28*pow(absf((x+.566)/2.46),3.)+.051*sin(5.4*x)
			var spot := Vector2(x,2.451+.11*sin(2.45*x)+seeds.randf_range(-half,half))
			var spacing := 1.
			for other in places:
				spacing = minf(spacing,spot.distance_squared_to(other))
				if spacing<=best:
					break
			if spacing>best:
				place = spot
				best = spacing
			if best>.034:
				break
		places.append(place)
		var seed_value := seeds.randf()
		var scale_m := minf(.48+.35*seed_value,sqrt(best)*5.5)
		var axis := Basis(U,i*2.17).scaled(Vector3.ONE*scale_m)
		field.set_instance_transform(i,Transform3D(axis,Vector3(place.x,.013,place.y)))
		field.set_instance_custom_data(i,Color(seed_value,.0,.0))
	orchard.multimesh = field
	orchard.custom_aabb = AABB(Vector3(-3.35,-.1,1.39),Vector3(5.75,.67,2.21))
	var skin := PlaneMesh.new()
	skin.size = Vector2(5.67,2.254)
	skin.subdivide_width = 118
	skin.subdivide_depth = 50
	spill.mesh = skin
	spill.position = Vector3(-.57,.011,2.471)
	for part in [orchard,spill]:
		var pigment := ShaderMaterial.new()
		pigment.shader = preload("res://floors/tide/orchard.gdshader")
		pigment.set_shader_parameter("fruit",part==orchard)
		pigment.set_shader_parameter("chop",preload("res://world/horizon/ripples.res"))
		part.material_override = pigment
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.hide()


func build(stage: Node3D) -> void:
	owner_stage = stage
	add_child(doorbell)
	add_child(fan)
	add_child(balcony)
	add_child(orchard)
	add_child(spill)
	doorbell.position = Vector3(-2.47,2.47,.88)
	metal.finish=Craft.STEEL
	enamel.finish=Craft.ENAMEL
	await _building()
	await stage.next_frame()
	await _bodega()
	_life()
	_orange_sea()
	await stage.next_frame()
	_gate()
	_imprint()
	await stage.next_frame()
	await _repair()
	await stage.next_frame()
	await _upstairs()
	_place(wall.bake(),stage.style("plaster",Color.WHITE))
	var timber := _shop_paint()
	await owner_stage.next_frame()
	_place(wood.bake(),timber)
	await owner_stage.next_frame()
	_place(metal.bake(),timber)
	await owner_stage.next_frame()
	_place(enamel.bake(),timber)
	var labels := ShaderMaterial.new()
	labels.shader = preload("res://floors/tide/pantry.gdshader")
	await owner_stage.next_frame()
	_place(pantry.bake(),labels)
	var glazes := ShaderMaterial.new()
	glazes.shader = preload("res://world/details/balcony.gdshader")
	await owner_stage.next_frame()
	_place(planted.bake(),glazes)
	lamps.append(glazes)
	var contact := ShaderMaterial.new()
	contact.shader=preload("res://world/details/contact.gdshader")
	_place(shade.bake(),contact).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _patch(center: Vector3, width: float, depth: float) -> void:
	var p := center + U*0.004
	shade.panel(p-X*width-Z*depth,p-X*width+Z*depth,p+X*width+Z*depth,p+X*width-Z*depth,Color.WHITE)


func _letters(words: String, where: Vector3, height: float, ink: Color) -> void:
	var face := TextMesh.new()
	face.text=words
	face.font=preload("res://ui/display.ttf")
	face.font_size=144
	face.pixel_size=height/144.
	face.depth=.014
	face.curve_step=0.25
	var paint := StandardMaterial3D.new()
	paint.albedo_color = ink
	paint.emission_enabled=true
	paint.emission=ink*.165
	_place(face,paint).position=where


func _life() -> void:
	# A brass wind bell and its folded red paper tail hang from the awning.
	var copper := Craft.new()
	copper.finish = Craft.STEEL
	copper.rod(Vector3.ZERO,-U*.106,.004,OLD,8)
	copper.ring(-U*.089,Z,.019,.0038,BRASS,TAU,0.,24)
	copper.turn(-U*.181,U,PackedVector2Array([Vector2(.068,0),Vector2(.075,.006),
			Vector2(.072,.014),Vector2(.057,.029),Vector2(.053,.065),Vector2(.041,.079),
			Vector2(.03,.092),Vector2(0,.098)]),GOLD,36)
	copper.rod(-U*.117,-U*.287,.003,BRASS,7)
	copper.disk(-U*.203,U,.024,.027,RED,18)
	copper.finish = Craft.CANVAS
	copper.panel(Vector3(-.029,-.277,.002),Vector3(-.041,-.423,.018),
			Vector3(.018,-.434,-.01),Vector3(.031,-.277,-.002),RED)
	_place(copper.bake(),_shop_paint(),doorbell)
	# The fan's steel bracket sits against the upright between the shelves.
	fan.position = Vector3(-3.241,1.914,.429)
	var center := fan.position
	var blades := Craft.new()
	blades.finish = Craft.ENAMEL
	for i in 4:
		var side := X.rotated(Z,PI*.5*i)
		var turn := Z.cross(side)
		for j in 12:
			var a := j/12.
			var b := (j+1)/12.
			var p := side*(.018+.12*a)+turn*.038*a*a
			var q := side*(.018+.12*b)+turn*.038*b*b
			var near := (turn+Z*.18)*(.012+.04*sin(PI*a))
			var far := (turn+Z*.18)*(.012+.04*sin(PI*b))
			blades.panel(p-near,p+near,q+far,q-far,Color("69b9a3"))
	blades.disk(-Z*.016,Z,.037,.041,CREAM,24)
	_place(blades.bake(),_shop_paint(),fan)
	metal.box(center-U*.173-Z*.112,Vector3(.36,.031,.222),OLD)
	metal.rod(center-U*.179-Z*.087,center-U*.327-Z*.186,.013,OLD,12)
	for h in [.182,.322]:
		metal.disk(center-U*h-Z*.187,Z,.022,.024,BRASS,14)
	metal.rod(center-Z*.086-U*.168,center-Z*.086,.028,OLD,14)
	metal.disk(center-Z*.102,Z,.059,.082,IRON,30)
	for i in 4:
		metal.ring(center+Z*.046,Z,.043+i*.037,.0036,MILK,TAU,0.,48)
	metal.ring(center-Z*.03,Z,.151,.005,OLD,TAU,0.,48)
	for j in 14:
		var tip := X.rotated(Z,j*TAU/14.)
		metal.rod(center+Z*.046+tip*.02,center+Z*.046+tip*.154,.0026,MILK,6)
		metal.rod(center+Z*.046+tip*.154,center-Z*.03+tip*.151,.0029,OLD,6)
	metal.disk(center+Z*.044,Z,.028,.014,RED,24)


func _imprint() -> void:
	var stamp := SubViewport.new()
	stamp.size = Vector2i(960,166)
	stamp.disable_3d = true
	stamp.transparent_bg = true
	stamp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(stamp)
	var text := Label.new()
	text.text = "一楼　铁 皮 涨 潮"
	text.size = Vector2(stamp.size)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_override("font",preload("res://ui/display.ttf"))
	text.add_theme_font_size_override("font_size",107)
	stamp.add_child(text)
	curtain.set_shader_parameter("imprint",stamp.get_texture())


func _cabinet(center: Vector3, size: Vector2, stain: Color) -> void:
	var dx := size.x*.5
	var dy := size.y*.5
	wall.box(center-Z*.068,Vector3(size.x+.148,size.y+.148,.183),Color("152c35"))
	for j: float in [-1.,1.]:
		wood.box(center+X*dx*j+Z*.058,Vector3(.119,size.y+.174,.205),stain)
		wood.box(center+U*dy*j+Z*.061,Vector3(size.x,.109,.202),stain)
		if j>0.0:
			wood.box(center+U*(dy+.079)+Z*.088,Vector3(size.x+.28,.052,.232),MILK)
	wall.box(center-U*(dy+.155)+Z*.126,Vector3(size.x+.297,.125,.616),Color("ae8463"))


func _building() -> void:
	wall.box(Vector3(-2.55,3.65,-.675),Vector3(16.79,7.8,1.04),Color("d8b894"))
	wall.box(Vector3(-2.55,3.62,-.066),Vector3(16.90,.23,.211),Color("c29b72"))
	wall.box(Vector3(-2.55,3.722,.046),Vector3(16.96,.083,.26),CREAM)
	for x: float in [-4.443,-2.058,2.006,5.644]:
		wall.box(Vector3(x,1.72,-.025),Vector3(.257,3.56,.294),Color("d8ac80"))
		wall.box(Vector3(x,.412,.001),Vector3(.311,.817,.321),Color("5d8380"))
		wall.box(Vector3(x,.862,.041),Vector3(.325,.075,.344),MILK)
	for i in 38:
		var y := .104+i*.186
		for x: float in [-4.443,-2.058,2.006,5.644]:
			wall.box(Vector3(x,y,.126),Vector3(.251,.181,.015),Color("ba906c") if i>4 else OLD)
	var stone := Batch.new()
	stone.box(Vector3(0,-.623,2.49),Vector3(31,1.157,8.03),Color("896345"))
	for j in 12:
		for i in 43:
			var x := (i-18)*.62 + (.31 if j%2 else 0.0)
			var tone := Color("a68f7e").darkened(.095*sin(8.2*i+1.7*j))
			stone.box(Vector3(x,-.035,.361*j-.14),Vector3(.61,.07,.353),tone)
	for j in 14:
		stone.box(Vector3((j-6.5),-.091,4.21),Vector3(.98,.166,.329),Color("d0ba9e"))
	for i in 16:
		var p := Vector3(6.13+i*.599,-.034,-.924)
		stone.box(p,Vector3(.59,.071,1.184),Color("928579").lightened(.043*sin(3.732*i)))
	_place(stone.bake(),owner_stage.style("stone",Color.WHITE,0.82))
	_lifesaver()
	for i in 9:
		var x := 5.81+i*1.13
		metal.disk(Vector3(x,-.006,-1.39),U,.093,.041,DARK,20)
		metal.disk(Vector3(x,.034,-1.39),U,.061,.057,OLD,20)
		metal.rod(Vector3(x,-.05,-1.39),Vector3(x,.847,-1.39),.045,DARK,14,-1,true)
		metal.disk(Vector3(x,.838,-1.39),U,.057,.046,BRASS,16)
	metal.rod(Vector3(5.78,.807,-1.39),Vector3(14.87,.807,-1.39),.037,DARK,12)
	metal.rod(Vector3(5.78,.39,-1.39),Vector3(14.87,.39,-1.39),.023,OLD,10)
	await owner_stage.next_frame()
	for x: float in [-4.542,5.642]:
		var p := Vector3(x,0,.222)
		metal.rod(p+U*.24,p+U*7.15,.064,OLD,32)
		for i in 5:
			var ring := p+U*(.27+1.49*i)
			metal.disk(ring,U,.083,.107,OLD,22)
			metal.disk(ring+U*.08,U,.088,.031,BRASS,22)
			metal.box(ring-Z*.111,Vector3(.23,.09,.132),DARK)
			for side: float in [-1.,1.]:
				metal.disk(ring+X*.094*side-Z*.061,Z,.012,.021,BRASS,10)
		var bend := p+U*.24
		metal.ring(bend+Z*.142,X,.142,.064,OLD,PI*.5,-PI,36)
		metal.disk(p+Z*.143+U*.101,Z,.068,.06,OLD,32)
		metal.disk(p+Z*.202+U*.101,Z,.051,.003,TYRE,32)
		metal.box(p+Z*.247,Vector3(.281,.013,.284),DARK)
		for j in 7:
			metal.box(p+Z*(.139+.037*j)+U*.011,Vector3(.263,.009,.012),OLD)


func _lifesaver() -> void:
	var ring := Vector3(11.46,.462,-1.189)
	var paint := Color("d64324")
	var strap := Color("f6dec3")
	enamel.ring(ring,Z,.319,.069,paint,TAU,0.,72)
	for i in 4:
		var angle := i*PI*.5
		enamel.ring(ring,Z,.319,.071,strap,.334,angle-.167,10)
		var spoke := U.rotated(Z,angle)
		var clasp := ring+spoke*.373
		enamel.rod(clasp,clasp+spoke*.034,.013,strap,8)
		var last := clasp+spoke*.034
		for j in range(1,21):
			var v := j/20.
			var turn := U.rotated(Z,angle+v*PI*.5)
			var point := ring+turn*(.407+.027*sin(PI*v))-U*.017*sin(PI*v)
			enamel.rod(last,point,.0081,CREAM,9)
			last = point
	for side: float in [-1.,1.]:
		var hook := ring+X*(.142*side)+U*.18
		metal.rod(hook-Z*.196,hook+Z*.101,.015,OLD,12)
		metal.rod(hook+Z*.101,hook+Z*.101+U*.161,.016,OLD,12,-1,true)
		metal.rod(hook-Z*.196,hook-Z*.196+U*.166,.016,OLD,12)
		metal.ring(hook-Z*.201+U*.165,X,.043,.009,OLD)


func _bodega() -> void:
	_cabinet(Vector3(-3.241,1.567,.017),Vector2(1.903,2.328),GREEN)
	await owner_stage.next_frame()
	for n in 4:
		await owner_stage.next_frame()
		var y := .604+n*.44
		wood.box(Vector3(-3.219,y,.097),Vector3(1.81,.055,.242),WOOD)
		pantry.row(Vector3(-4.127,y+.0274,.16),n)
		for side: float in [-1.,1.]:
			var end := Vector3(-3.217+side*.884,y-.042,.11)
			metal.rod(end+Z*.088,end-U*.103-Z*.16,.012,DARK,7)
	wood.box(Vector3(-3.241,1.58,.216),Vector3(.065,2.25,.096),GREEN)
	wood.box(Vector3(-3.241,2.381,.215),Vector3(1.85,.072,.093),GREEN)
	var crate := Vector3(-1.998,0,.851)
	_crate(crate,1.096,.469)
	_patch(crate+U*.469,.551,.302)
	_patch(crate+U*.469+X*.241+Z*.079,.227,.141)
	for j in 2:
		var pos := Vector3(-3.09-j*.81,0,.564)
		await owner_stage.next_frame()
		if j==0:
			_crate(pos,.721,.418)
		else:
			_cooler(pos)
		for n in 3:
			for m in 2:
				var p := pos + X*(n-1)*.208 + Z*(m-.5)*.203 + U*(.418+j*.266)
				if j==0:
					_buoy(p,2.41*n+1.9*m)
				else:
					pantry.fruit(p,true,2.41*n+1.9*m+3.4*j)
	var pool := PlaneMesh.new()
	pool.size = Vector2(.693,.514)
	pool.subdivide_width = 42
	pool.subdivide_depth = 28
	_paint.shader = preload("res://floors/tide/buoys.gdshader")
	_paint.set_shader_parameter("water",preload("res://world/horizon/ripples.res"))
	_pool.mesh = pool
	_pool.material_override = _paint
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.position = Vector3(-3.09,.42,.564)
	add_child(_pool)
	_pool.hide()
	var planter := Vector3(-2.846,0,1.196)
	garden.pot(planter,Z,.193,Garden.Species.DAISY,Garden.Form.INDIGO,true)
	_patch(planter,.263,.246)


func _cooler(p: Vector3) -> void:
	_patch(p,.485,.464)
	enamel.box(p+U*.337,Vector3(.742,.596,.577),MILK)
	enamel.box(p+U*.362+Z*.286,Vector3(.69,.438,.034),GREEN)
	enamel.box(p+U*.64,Vector3(.764,.064,.592),DARK)
	enamel.box(p+U*.672,Vector3(.757,.024,.584),CREAM)
	_letters("冰 饮",p+U*.338+Z*.324,.176,IVORY)
	metal.rod(p+Vector3(-.143,.586,.342),p+Vector3(.143,.586,.342),.015,BRASS,16,-1.,true)
	for side: float in [-1.,1.]:
		metal.rod(p+Vector3(.128*side,.586,.285),p+Vector3(.128*side,.586,.342),.011,BRASS,12)
		for s: float in [-1.,1.]:
			metal.disk(p+X*.316*side+Z*.219*s,U,.031,.06,DARK,16)
	for i in 12:
		metal.box(p+Vector3((i-5.5)*.024,.092,.29),Vector3(.012,.035,.007),DARK)


const IVORY := Color("fff0c2")


func _buoy(foot: Vector3, seed_value: float) -> void:
	var fruit := preload("res://floors/tide/pantry.gd").new()
	fruit.fruit(-U*.083,false,seed_value)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://floors/tide/pantry.gdshader")
	paint.set_shader_parameter("citrus",true)
	var obj := _place(fruit.bake(),paint)
	obj.position = foot+U*.083
	_fruit_positions.append(obj.position)
	citrus.append(obj)


func splash(t: float, side := 1.) -> void:
	bobbing = t
	_signal = side
	owner_stage.sound.world(&"splash",_pool.global_position)


func _buoys(t: float) -> void:
	var dt := t-bobbing
	if dt>3.8 and not _pool.visible:
		var swell := .088 if owner_stage.holding and owner_stage.step==owner_stage.Step.CHOOSE else .0
		for fruit in citrus:
			fruit.rotation.z = swell*sin(t*4.12+fruit.position.x*11.)
		return
	var flow := smoothstep(.0,.47,dt)*(1.-smoothstep(2.31,3.78,dt))
	_pool.visible = flow>.001
	var wave := dt-.72*_signal
	_paint.set_shader_parameter("phase",wave)
	_paint.set_shader_parameter("swell",flow)
	for i in citrus.size():
		var uv := Vector2(.5+(.208*(i/2-1))/.693,.5+.203*(.5-i%2)/.514)
		var v := wave*7.9+uv.x*7.2+uv.y*1.44
		var angle := Vector3(.145*cos(v),.19*sin(v+.78),.27*sin(v))*flow
		citrus[i].rotation = angle
		citrus[i].position = _fruit_positions[i]+U*(.071+.037*sin(v))*flow


func _crate(p: Vector3, width: float, height: float) -> void:
	_patch(p,width*.68,.49)
	wood.box(p+U*height*.494,Vector3(width-.016,height*.93,.526),OAK)
	for j in 3:
		var mid := p+U*((j+.5)*height/3.0)
		wood.box(mid+Z*.281,Vector3(width,.293*height,.045),WOOD.lightened(.097*j))
		for s: float in [-1.,1.]:
			var tack := mid+X*(width*.5-.045)*s+Z*.301
			metal.disk(tack,Z,.014,.013,DARK,12)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			wood.box(p+U*(height*.5)+X*(width*.5-.024)*s+Z*.235*t,
				Vector3(.051,height-.021,.049),OAK.darkened(.09))
	wood.box(p+U*(height-.017),Vector3(width+.022,.034,.609),WOOD.lightened(.11))
	wood.box(p+U*.016,Vector3(width+.01,.032,.579),OAK)


func _gate() -> void:
	var water := Batch.new()
	water.panel(Vector3(-3,.012,-.069),Vector3(-3,.012,2.1),Vector3(2.35,.012,2.1),Vector3(2.35,.012,-.069),Color.WHITE)
	wash.shader=preload("res://floors/tide/wash.gdshader")
	wash.set_shader_parameter("water",preload("res://world/horizon/ripples.res"))
	_place(water.bake(),wash).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sheet := Batch.new()
	var rows := [Vector2(.0,-.011),Vector2(.064,.002),Vector2(.17,.01),Vector2(.34,.014),
			Vector2(.61,.017),Vector2(.82,.012),Vector2(.89,.019),Vector2(.965,.016),Vector2(1,-.011)]
	for i in 26:
		var first := sheet.vertices.size()
		for j in rows.size():
			var here: Vector2 = rows[j]
			var a: Vector2 = rows[maxi(0,j-1)]
			var b: Vector2 = rows[mini(rows.size()-1,j+1)]
			var n := Vector3(0.,a.y-b.y,(b.x-a.x)*.111).normalized()
			for k in 115:
				var x := (float(k)/114.-.5)*3.798
				var y := .075+.111*(i+here.x)
				var z := .041+here.y
				sheet.vertex(Vector3(x,y,z),n,Color.WHITE,Vector2(k/114.0,here.x))
				if k>0 and j>0:
					var id := first+115*j+k
					sheet.quad(id-116,id-1,id,id-115)
	curtain.shader=preload("res://floors/tide/shutter.gdshader")
	curtain.set_shader_parameter("weather",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	_place(sheet.bake(),curtain).extra_cull_margin=1.4
	for s: float in [-1.,1.]:
		var p := X*s*1.887
		metal.box(p+U*1.53+Z*.088,Vector3(.141,2.958,.131),GREEN)
		metal.box(p+U*1.53+Z*.151,Vector3(.079,2.956,.044),OLD)
		for j in 8:
			metal.disk(p+U*(.21+j*.36)+Z*.16,Z,.021,.021,BRASS,12)
	metal.box(Vector3(0,2.987,.068),Vector3(3.97,.22,.263),DARK)
	wood.box(Vector3(0,3.269,.125),Vector3(3.808,.543,.206),OAK)
	enamel.box(Vector3(0,3.278,.24),Vector3(3.75,.511,.059),Color("226760"))
	for s: float in [-1.,1.]:
		wood.box(Vector3(0,3.279+.225*s,.277),Vector3(3.688,.018,.027),GOLD)
		enamel.disk(Vector3(1.58*s,3.272,.272),Z,.161,.019,RED)
		enamel.disk(Vector3(1.58*s,3.272,.295),Z,.103,.012,GOLD)
		for j in 4:
			metal.rod(Vector3(1.29*s,3.191+j*.049,.285),Vector3(1.029*s,3.191+j*.049,.285),.0086,GOLD,8)
	_letters("海 风 杂 货",Vector3(0,3.266,.303),.373,IVORY)


func _repair() -> void:
	_cabinet(Vector3(3.779,1.526,.008),Vector2(3.217,2.352),Color("335253"))
	for i in 25:
		var p := Vector3(2.297+i*.124,1.544,.081)
		wood.box(p,Vector3(.117,2.218,.065),Color("584233").lightened(.065*sin(i*2.37)))
	wood.box(Vector3(3.77,1.877,.15),Vector3(3.172,.079,.153),OAK)
	var tools := [3.55,3.742,3.959,4.395,4.626,4.872]
	for j in tools.size():
		var p := Vector3(tools[j],1.866,.242)
		var h := [0.281,0.354,0.419,0.318,0.35,0.446][j] as float
		var handle := OLD if j%2 else Color("879695")
		metal.disk(p-Z*.064,Z,.019,.116,BRASS,16)
		metal.disk(p+Z*.044,Z,.026,.012,MILK,18)
		var tool := Craft.new()
		tool.finish = Craft.STEEL
		tool.ring(-U*.022,Z,.035,.012,MILK)
		tool.rod(-U*.055,-U*h,.022,handle,14)
		tool.ring(-U*(h+.042),Z,.045,.015,MILK,4.63,.812,44)
		var wrench := _place(tool.bake(),_shop_paint())
		wrench.position = p+Z*.018
		spanners.append(wrench)
		_swung.append(-30.)
	for j in 2:
		var p := Vector3(2.561+j*.464,1.875,.283+j*.144)
		metal.rod(p-Z*.36,p+Z*.067,.019,BRASS,16,-1.0,true)
		metal.disk(p+Z*.048,Z,.031,.042,GOLD,16)
		var radius := .321+.047*j
		var rim := Craft.new()
		rim.finish=Craft.TYRE
		rim.ring(p-U*(radius-.066),Z,radius,.047,TYRE,TAU,0.,88)
		rim.finish=Craft.STEEL
		rim.ring(p-U*(radius-.066)+Z*.042,Z,radius-.017,.004,Color("c9ac83"),TAU,0.,88)
		await owner_stage.next_frame()
		_place(rim.bake(),_shop_paint())
	enamel.box(Vector3(3.788,2.121,.159),Vector3(.818,.353,.082),RED)
	_letters("修 车",Vector3(3.788,2.100,.235),.224,IVORY)
	for i in 3:
		var anchor := Vector3(2.662+i*1.118,2.889,.112)
		var roof := preload("res://floors/tide/hood.gd").new()
		add_child(roof)
		roof.build(anchor,i,_shop_paint())
		awnings.append(roof)
	await _bike()


func _rays(center: Vector3, radius: float) -> void:
	var wires := Batch.new()
	for i in 28:
		var angle := TAU*i/28.
		var dir := X.rotated(Z,angle)
		var root := Z*(.024 if i%2 else -.024)
		var tip := dir*(radius-.041)
		for j in 19:
			var u := j/18.
			var p := root.lerp(tip,u)
			for k in 5:
				var n := Z.rotated(dir,TAU*k/5.)
				wires.vertex(p+n*.0037,n,Color.WHITE,Vector2.ZERO,Vector2(angle,u))
				if j:
					var a := wires.vertices.size()-1
					var b := a-k+(k+1)%5
					wires.quad(a-5,a,b,b-5)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://floors/tide/spokes.gdshader")
	var star := _place(wires.bake(),surface)
	star.position = center
	star.extra_cull_margin = 6.
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spokes.append(surface)


func _bike() -> void:
	for i in 3:
		await owner_stage.next_frame()
		var center: Vector3 = owner_stage.WHEELS[i]
		var rim := Craft.new()
		var radius := .402 if i<2 else .445
		rim.finish=Craft.TYRE
		rim.ring(Vector3.ZERO,Z,radius,.03 if i<2 else .038,TYRE,TAU,0.,80)
		rim.finish=Craft.STEEL
		rim.ring(Vector3.ZERO,Z,radius-.031,.014,Color("bdd1c2"),TAU,0.,80)
		rim.ring(Vector3.ZERO,Z,radius-.043,.007,BRASS)
		_rays(center,radius)
		rim.disk(-Z*.049,Z,.041,.098,DARK)
		rim.disk(Z*.042,Z,.027,.02,MILK)
		rim.rod(X*(radius-.162),X*(radius-.071),.019,GOLD,10,-1,true)
		for s: float in [-1.,1.]:
			rim.disk(Z*.048*s,Z*s,.025,.022,BRASS,16)
			rim.disk(Z*.066*s,Z*s,.019,.014,MILK,6)
		for angle in [0.36,1.85,3.42,5.12]:
			var direction := X.rotated(Z,angle)
			rim.rod(direction*(radius-.047),direction*(radius-.058),.006,DARK,10)
		var spinner := _place(rim.bake(),_shop_paint())
		spinner.position=center
		wheels.append(spinner)
		_patch(Vector3(center.x,0,center.z),.23,.183)
	var a: Vector3 = owner_stage.WHEELS[0]
	var b: Vector3 = owner_stage.WHEELS[1]
	var stem := a+X*.144+U*.595
	var seat := b-X*.244+U*.50
	var axle := b-X*.45-U*.099
	for s: float in [-1.,1.]:
		var gap := Z*.063*s
		metal.rod(a+gap,stem+gap*.38,.025,GREEN,12)
		metal.rod(b+gap,seat,.019,GREEN,12)
		metal.rod(b+gap,axle,.022,GREEN,12)
		if s<0:
			metal.rod(axle+gap,axle+gap+U*.143,.016,MILK,10)
			metal.rod(axle+gap+U*.143,axle+gap*3.67+U*.143,.028,TYRE,12)
	metal.rod(stem,axle,.028,GREEN,14)
	metal.rod(seat,axle,.031,GREEN,14)
	metal.rod(seat,stem-U*.092,.027,GREEN,14)
	metal.rod(seat,seat+U*.137,.022,MILK,14)
	await owner_stage.next_frame()
	var saddle := Craft.new()
	saddle.finish=Craft.TYRE
	saddle.turn(Vector3.ZERO,X,PackedVector2Array([Vector2(0,-.151),Vector2(.027,-.151),
		Vector2(.044,-.141),Vector2(.054,-.08),Vector2(.072,.01),Vector2(.101,.08),
		Vector2(.095,.116),Vector2(.063,.136),Vector2(0,.146)]),OAK,46)
	var leather := _place(saddle.bake(),_shop_paint())
	leather.position=seat+U*.128
	leather.scale=Vector3(1.0,.58,1.0)
	metal.rod(seat+U*.068-X*.078,seat+U*.068+X*.078,.011,DARK,12)
	for side: float in [-1.,1.]:
		metal.rod(seat+U*.068+X*.071*side,seat+U*.109+X*.092*side,.012,MILK,10)
	metal.disk(axle-Z*.075,Z,.099,.15,DARK)
	metal.disk(axle+Z*.084,Z,.047,.029,OLD)
	metal.disk(axle+Z*.109,Z,.019,.011,BRASS)
	metal.rod(axle+Z*.099,axle+Z*.099-U*.149+X*.036,.017,MILK,10)
	metal.rod(axle+Z*.099-U*.149+X*.036,axle+Z*.231-U*.149+X*.036,.026,TYRE,10,-1,true)
	metal.ring(axle+Z*.08,Z,.083,.008,MILK)
	metal.rod(axle,axle+Z*.21+X*.12-U*.311,.014,DARK,10)
	var foot := axle+Z*.21+X*.12-U*.333
	metal.disk(foot,U,.041,.027,TYRE,20)
	_patch(foot,.096,.066)
	var bar := Vector3(2.615,1.141,1.084)
	metal.rod(stem,bar,.023,MILK,12)
	metal.rod(stem-U*.056,axle+U*.086,.016,RED,12)
	for s: float in [-1.0,1.0]:
		metal.rod(axle+Z*.077+U*s*.085,b+Z*.064+U*s*.035,.008,DARK,8)
		var support := b+U*.479+Z*s*.11
		metal.rod(b+Z*.062*s,support+X*.12,.013,OLD,9)
		metal.rod(support-X*.165,support+X*.213,.016,OLD,9)
		metal.rod(seat-U*.014,support-X*.165,.013,DARK,8)
	for i in 5:
		var support := b+U*.479+X*(i-2)*.079
		metal.rod(support-Z*.11,support+Z*.11,.012,OLD,7)
	for hub: Vector3 in [a,b]:
		metal.ring(hub,Z,.453,.013,GREEN,2.73,-1.32,50)
		for angle: float in [-1.211,1.211]:
			metal.rod(hub+Z*.059,hub+U.rotated(Z,angle)*.453,.008,MILK,7)
	metal.rod(bar-Z*.264-X*.089,bar+Z*.214+X*.073,.026,MILK,14)
	for s: float in [-1.,1.]:
		var joint := bar+s*(Z*.21+X*.069)
		metal.rod(joint,joint+X*.147+Z*.04*s,.033,OAK,12,-1,true)
	bell.position=bar
	add_child(bell)
	await owner_stage.next_frame()
	var brass := Craft.new()
	brass.finish=Craft.STEEL
	brass.disk(Vector3.ZERO,U,.061,.055,IRON)
	var shell := PackedVector2Array()
	for j in 15:
		var angle := (PI*.5)*j/14.
		shell.append(Vector2(.096*cos(angle),.091*sin(angle)))
	brass.turn(U*.049,U,shell,Color("e6a135"),54)
	brass.disk(U*.137,U,.019,.012,BRASS,18)
	brass.ring(U*.075,U,.091,.004,BRASS,TAU,0.,44)
	brass.ring(U*.051,U,.095,.01,MILK)
	brass.rod(X*.04+U*.041,X*.128+U*.068,.012,DARK,10)
	brass.disk(X*.139+U*.058,U,.025,.048,RED,10)
	_place(brass.bake(),_shop_paint(),bell)
	var c: Vector3=owner_stage.WHEELS[2]
	metal.box(Vector3(c.x,.062,.354),Vector3(.63,.124,.329),OLD)
	for s:float in [-1.,1.]:
		metal.rod(Vector3(c.x,.13,.298),Vector3(c.x+s*.255,.132,.612),.038,IRON,10)
		metal.disk(Vector3(c.x+s*.25,.0,.60),U,.051,.143,DARK,10)
	metal.rod(Vector3(c.x,.104,.366),c-Z*.41,.031,DARK,12)
	metal.rod(c-Z*.414,Vector3(c.x+.232,.09,.311),.021,BRASS,12)
	metal.rod(c-Z*.414,Vector3(c.x-.232,.09,.311),.021,BRASS,12)
	metal.rod(c-Z*.692,c+Z*.082,.036,IRON,12,-1,true)
	metal.rod(c-Z*.117,c-Z*.483-U*.337,.028,DARK,10)
	metal.box(c-Z*.585-U*.11,Vector3(.14,.889,.082),IRON)
	metal.box(c-Z*.585-U*.51,Vector3(.273,.09,.168),OLD)


const IRON := Color("263c42")


func _upstairs() -> void:
	for i in 5:
		var x := -4.81+i*2.26
		var p := Vector3(x,4.764,.008)
		_cabinet(p,Vector2(1.356,1.65),GREEN)
		wood.box(p+Z*.108,Vector3(.063,1.627,.094),GREEN)
		if i==2:
			_window(p)
		for j in 14:
			if i==2 and j<10:
				continue
			wood.box(p+U*((j-6.5)*.112)+Z*.088,Vector3(1.30,.085,.048),OLD.darkened(.07*sin(j)))
		var foot := p-U*.9175+Z*.293
		var plants := [Garden.Species.ROSETTE,Garden.Species.CITRUS,Garden.Species.SPIDER,Garden.Species.DAISY,Garden.Species.SPIDER]
		await owner_stage.next_frame()
		garden.pot(foot,Z,.121,plants[i],i,false)
	var wall_pin := Vector3(4.87,3.635,.12)
	metal.box(Vector3(4.87,3.37,.001),Vector3(.108,.748,.329),DARK)
	metal.rod(wall_pin,wall_pin+Z*.952,.029,DARK,12)
	metal.rod(wall_pin-U*.461,wall_pin+Z*.789,.027,DARK,12)
	for dx: float in [-.32,.31]:
		var pos := wall_pin+X*dx
		metal.box(pos-Z*.105,Vector3(.092,.352,.362),DARK)
		metal.rod(pos+Z*.044,pos+Z*.958,.021,OLD,12)
		metal.rod(pos+Z*.048-U*.151,pos+Z*.66,.019,OLD,10)
		metal.ring(pos+Z*.963,X,.045,.011,BRASS,TAU,0.,44)
	wood.rod(Vector3(3.66,3.635,1.085),Vector3(6.42,3.635,1.085),.04,Color("b39556"),20,-1,true)
	for j in 8:
		wood.disk(Vector3(3.82+.348*j,3.635,1.085),X,.045,.019,Color("855e36"),16)
	for x: float in PEG_X:
		for side: float in [-1.,1.]:
			wood.rod(Vector3(x,3.558,1.085+.044*side),Vector3(x+.032,3.738,1.085+.026*side),.015,WOOD,8,-1,true)
		metal.rod(Vector3(x+.021,3.669,1.038),Vector3(x+.021,3.669,1.134),.011,DARK,12,-1,true)
	_stitches()
	sunshade()


func _stitches() -> void:
	var flag := Batch.new()
	for j in 21:
		for k in 13:
			var uv := Vector2(k/12.,j/20.)
			var hem := smoothstep(.85,1.,uv.y)*.057*(1.-absf(uv.x*2.-1.))
			var fold := sin(uv.x*PI*3.)*uv.y*.011
			flag.vertex(Vector3((uv.x-.5)*.224,-.374*uv.y+hem,fold),Z,Color.WHITE,uv)
			if j and k:
				var id := flag.vertices.size()-1
				flag.quad(id-14,id-1,id,id-13)
	var fabric := flag.bake()
	for i in 4:
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://floors/tide/tags.gdshader")
		ink.set_shader_parameter("design",i)
		ink.set_shader_parameter("tint",[Color("267c99"),Color("419773"),Color("c54533"),Color("dc7e23")][i])
		ink.set_shader_parameter("fabric",preload("res://materials/cotton_jersey_diff_1k.jpg"))
		var tag := _place(fabric,ink)
		tag.position = Vector3(PEG_X[i]+.001,3.576,1.107)
		tag.extra_cull_margin = .15
		tag.hide()
		tags.append(tag)


func fly_tags(t: float, marks: Dictionary) -> void:
	for i in tags.size():
		tags[i].visible = marks.has(i)
		if tags[i].visible:
			var hang := smoothstep(.0,.52,t-stitched[i])
			tags[i].material_override.set_shader_parameter("air",Vector2(t,hang))


func _window(p: Vector3) -> void:
	# In the backlit transom only the profile and the rolled-up sleeve catch light.
	var glow := Batch.new()
	glow.box(p-U*.195+Z*.032,Vector3(1.304,1.23,.016),Color.WHITE)
	var ochre := StandardMaterial3D.new()
	ochre.albedo_color = Color("d09866")
	ochre.emission_enabled = true
	ochre.emission = Color("efa05e")*.49
	_place(glow.bake(),ochre)
	balcony.position = p+Vector3(-.32,-.832,.071)
	balcony.add_child(sleeves)
	sleeves.position = Vector3(.154,.331,.013)
	var person := Craft.new()
	person.finish = Craft.CANVAS
	var cloth := Color("4e5650")
	var hair := Color("40312d")
	var face := Color("9c5f42")
	person.turn(Vector3.ZERO,U,PackedVector2Array([Vector2(.13,0),Vector2(.17,.14),Vector2(.174,.29),
			Vector2(.158,.334),Vector2(.06,.376),Vector2(.046,.418)]),cloth,32)
	person.turn(.351*U,U,PackedVector2Array([Vector2(.04,0),Vector2(.042,.07),Vector2(.062,.082),
			Vector2(.083,.125),Vector2(.082,.21),Vector2(.058,.238),Vector2(0,.251)]),face,28)
	person.turn(.503*U,U,PackedVector2Array([Vector2(.087,0),Vector2(.094,.042),
			Vector2(.069,.091),Vector2(0,.105)]),hair,28)
	person.disk(.053*X+.509*U,U,.115,.009,hair,28)
	person.rod(Vector3(.054,.485,.018),Vector3(.101,.469,.011),.019,face,10,.009)
	var shirt := Craft.new()
	shirt.finish = Craft.CANVAS
	shirt.rod(Vector3.ZERO,X*.113-U*.073,.055,cloth,20,.048,true)
	shirt.rod(X*.107-U*.073,X*.157-U*.098,.033,face,16,.025,true)
	shirt.rod(X*.157-U*.098,X*.266+U*.061,.026,face,16,.018,true)
	shirt.turn(X*.267+U*.064,Vector3(.36,.83,0.),PackedVector2Array([Vector2(.016,-.014),Vector2(.034,.024),
			Vector2(.027,.066),Vector2(.013,.084),Vector2(0,.087)]),face,20)
	_place(person.bake(),_shop_paint(),balcony)
	_place(shirt.bake(),_shop_paint(),sleeves)
	balcony.scale.z = .146
	for i in 4:
		wood.box(p-U*(.15+.188*i)+Z*.129,Vector3(1.314,.021,.052),GREEN)
	for side: float in [-1.,1.]:
		wood.box(p+Vector3(.559*side,-.194,.12),Vector3(.153,1.203,.087),Color("e6b979"))


func sunshade() -> void:
	var box := Vector3(-3.263,2.966,.137)
	wood.box(box,Vector3(2.132,.142,.218),OAK)
	for s: float in [-1.,1.]:
		var edge := box + X*.971*s
		metal.rod(edge,edge+Z*.88-U*.431,.022,DARK,12)
		metal.rod(edge-U*.722,edge+Z*.79-U*.392,.017,GREEN,12)
		metal.box(edge-U*.392-Z*.11,Vector3(.064,.711,.293),DARK)
	metal.rod(box-X*1.06+Z*.858-U*.445,box+X*1.06+Z*.858-U*.445,.016,GREEN,12)
	for i in 14:
		var p := box+X*(i-6.5)*.152
		var tint := Color("b4452b") if i%2 else Color("dac391")
		enamel.panel(p-X*.076,p+X*.076,p+X*.076+Z*.911-U*.39,p-X*.076+Z*.911-U*.39,tint)
		enamel.box(p+Z*.911-U*.458,Vector3(.151,.141,.017),tint)


func pose(t: float, wave: Vector3, lift: float, active: String, power: float, up: float, reach: float, reverse := -1.) -> void:
	var swing := t-_bell_time
	var dt := clampf(t-_last_t,.0,.1)
	_last_t = t
	var push := exp(-1.07*maxf(0.,t-_fan_at))
	var bell_pull := 0.
	if hover==CHIME:
		bell_pull = clampf((_cursor.x-owner_stage.at(doorbell.position).x)*.008,-.22,.22)
	doorbell.rotation.z = .035*sin(t*2.9)+.67*sin(11.6*swing)*exp(-2.3*swing)+.064*power*sin(6.*t)
	doorbell.rotation.z += .24*push*sin(6.4*t)+bell_pull
	_fan_angle += dt*(6.22+23.*push+float(hover==FAN)*6.8)
	fan.rotation.z = _fan_angle+.79*sin(t*3.5)+.68*power
	for i in spanners.size():
		var age := maxf(0.,t-_swung[i])
		var ring := sin((9.5+.47*i)*age)*exp(-2.76*age)
		var lean := .051*sin(t*4.2) if hover==i else 0.
		spanners[i].rotation.z = .174*ring+lean
	var answer := t-_look_out
	var greeting := smoothstep(.0,.45,answer)*(1.-smoothstep(3.,3.84,answer))
	if hover==NEIGHBOUR:
		greeting = maxf(greeting,.46)
	if active=="wire":
		greeting = maxf(greeting,power)
	balcony.position.x = -.629+.043*sin(t*1.83)+.049*greeting
	sleeves.rotation.z = -.69+greeting*(1.04+.44*sin(t*8.31))
	_buoys(t)
	wash.set_shader_parameter("air",Vector2(t,lift))
	curtain.set_shader_parameter("swell",Vector4(wave.x,wave.y,lift,t))
	for shader in lamps:
		shader.set_shader_parameter("weather",Vector2(t,lift))
	for i in 3:
		var amount := smoothstep(i*.3,i*.3+.35,power)
		if reverse>=0.:
			amount = passing(reverse,i)
		var flapping := amount if active=="awning" else 0.0
		var preview := float(active=="awning" and i==0 and reverse<0.)*(1.-smoothstep(.1,.41,power))
		awnings[i].pose(t,preview,flapping*(1.-up))
		var spin := amount if active=="wheels" else 0.0
		wheels[i].rotation.z = -spin*4.94 - spin*up*5.71
		spokes[i].set_shader_parameter("turn",wheels[i].rotation.z)
	bell.rotation.z = .13*sin(t*18.) if active=="wheels" and power<.16 and (reverse<0. or passing(reverse,0)>.13) else 0.


func passing(front: float,i: int) -> float:
	var d := front-(2.-i)
	return smoothstep(-.36,.21,d)*(1.-smoothstep(.76,1.54,d))
