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
var fruit := Craft.new()
var shade := Batch.new()
var curtain := ShaderMaterial.new()
var wash := ShaderMaterial.new()
var awnings: Array[ShaderMaterial] = []
var wheels: Array[Node3D] = []
var bell := Node3D.new()
var garden := Garden.new(planted)
var lamps: Array[ShaderMaterial] = []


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


func build(stage: Node3D) -> void:
	owner_stage = stage
	metal.finish=Craft.STEEL
	enamel.finish=Craft.ENAMEL
	_building()
	_bodega()
	_gate()
	_repair()
	_upstairs()
	_place(wall.bake(),stage.style("plaster",Color.WHITE))
	var timber := _shop_paint()
	_place(wood.bake(),timber)
	_place(metal.bake(),timber)
	_place(enamel.bake(),timber)
	_place(fruit.bake(),timber)
	var glazes := ShaderMaterial.new()
	glazes.shader = preload("res://world/details/balcony.gdshader")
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


func _cabinet(center: Vector3, size: Vector2, stain: Color) -> void:
	var dx := size.x*.5
	var dy := size.y*.5
	wall.box(center-Z*.068,Vector3(size.x+.148,size.y+.148,.183),Color("152c35"))
	for j: float in [-1.,1.]:
		wood.box(center+X*dx*j+Z*.058,Vector3(.119,size.y+.174,.205),stain)
		wood.box(center+U*dy*j+Z*.061,Vector3(size.x,.109,.202),stain)
		wood.box(center+U*(dy+.079)*j+Z*.088,Vector3(size.x+.28,.052,.232),MILK)
	wall.box(center-U*(dy+.155)+Z*.143,Vector3(size.x+.297,.125,.371),Color("ae8463"))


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
			var tone := Color("bba596").darkened(.095*sin(8.2*i+1.7*j))
			stone.box(Vector3(x,-.035,.361*j-.14),Vector3(.61,.07,.353),tone)
	for j in 14:
		stone.box(Vector3((j-6.5),-.091,4.21),Vector3(.98,.166,.329),Color("d0ba9e"))
	_place(stone.bake(),owner_stage.style("stone",Color.WHITE,0.82))
	for i in 9:
		var x := 5.81+i*1.13
		metal.rod(Vector3(x,-.05,-1.39),Vector3(x,.847,-1.39),.045,DARK,14,-1,true)
		metal.disk(Vector3(x,.838,-1.39),U,.057,.046,BRASS,16)
	metal.rod(Vector3(5.78,.807,-1.39),Vector3(14.87,.807,-1.39),.037,DARK,12)
	metal.rod(Vector3(5.78,.39,-1.39),Vector3(14.87,.39,-1.39),.023,OLD,10)
	for x: float in [-4.542,5.642]:
		var p := Vector3(x,0,.222)
		metal.rod(p,p+U*7.15,.064,OLD,24)
		for i in 5:
			var ring := p+U*(.27+1.49*i)
			metal.disk(ring,U,.083,.107,OLD,22)
			metal.disk(ring+U*.08,U,.088,.031,BRASS,22)
			metal.box(ring-Z*.065,Vector3(.23,.09,.103),DARK)
		metal.rod(p+U*.24,p+Z*.16+U*.077,.064,OLD,22,-1,true)


func _bodega() -> void:
	_cabinet(Vector3(-3.241,1.567,.017),Vector2(1.903,2.328),GREEN)
	for n in 4:
		var y := .604+n*.44
		wood.box(Vector3(-3.219,y,.097),Vector3(1.81,.055,.242),WOOD)
		for i in 8:
			var p := Vector3(-3.972+i*.207,y+.027,.138)
			var tint: Color = [Color("ba5937"),Color("708c56"),Color("9ec6b7"),Color("ecac47")][(i+n*5)%4]
			var size := .78+.19*cos(2.23*i+n)
			var neck := .033 if (i+n)%3 else .055
			enamel.turn(p,U,PackedVector2Array([Vector2(.058,0),Vector2(.067,.012),Vector2(.068,.055),
				Vector2(.067,.195*size),Vector2(.058,.221*size),Vector2(neck,.252*size),
				Vector2(neck,.319*size),Vector2(neck+.006,.328*size),Vector2(0,.336*size)]),tint,32)
			enamel.disk(p+U*.049,U,.069,.064,MILK,32)
			enamel.disk(p+U*.093,U,.070,.008,RED if n%2 else GREEN,32)
			enamel.disk(p+U*(.323*size),U,neck+.006,.021,RED if i%2 else GOLD,24)
	wood.box(Vector3(-3.241,1.58,.216),Vector3(.065,2.25,.096),GREEN)
	wood.box(Vector3(-3.241,2.381,.215),Vector3(1.85,.072,.093),GREEN)
	wood.box(Vector3(-3.091,2.566,.205),Vector3(.872,.257,.036),Color("a83b28"))
	_letters("冰 饮",Vector3(-3.091,2.531,.238),.172,IVORY)
	var crate := Vector3(-1.998,0,.851)
	_crate(crate,1.096,.469)
	for j in 2:
		var pos := Vector3(-3.09-j*.81,0,.564)
		_crate(pos,.721,.418+j*.266)
		for n in 3:
			for m in 2:
				var p := pos + X*(n-1)*.202+Z*(m-.5)*.206 + U*(.474+j*.266)
				fruit.finish = Craft.TOMATO if j else Craft.ORANGE
				fruit.turn(p,U,PackedVector2Array([Vector2(0,-.095),Vector2(.069,-.076),Vector2(.099,-.02),
					Vector2(.097,.031),Vector2(.06,.084),Vector2(0,.078)]),RED if j else GOLD,22)
				fruit.leaf(p+U*.075,Vector3(.073,.026,-.042),.025,Color("548135"))
	var planter := Vector3(-2.846,0,1.196)
	garden.pot(planter,Z,.193,Garden.Species.DAISY,Garden.Form.INDIGO,true)
	_patch(planter,.263,.246)


const IVORY := Color("fff0c2")


func _crate(p: Vector3, width: float, height: float) -> void:
	_patch(p,width*.68,.49)
	wood.box(p+U*height*.494,Vector3(width-.016,height*.93,.526),OAK)
	for j in 3:
		var mid := p+U*((j+.5)*height/3.0)
		wood.box(mid+Z*.281,Vector3(width,.293*height,.045),WOOD.lightened(.097*j))
		for s: float in [-1.,1.]:
			var tack := mid+X*(width*.5-.045)*s+Z*.301
			metal.disk(tack,Z,.014,.013,DARK,12)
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
	for j in 7:
		var x := 3.59+j*.198
		var p := Vector3(x,1.943,.234)
		metal.disk(p-Z*.091,Z,.019,.166,BRASS,12)
		metal.ring(p-U*.045+Z*.038,Z,.044,.011,MILK)
		metal.rod(p-U*.077+Z*.038,p-U*(.331+j*.038)+Z*.038,.023,OLD,10)
		metal.ring(p-U*(.368+j*.038)+Z*.038,Z,.049,.014,MILK,4.73,.744,24)
	for j in 2:
		var x := 2.55+j*.417
		var p := Vector3(x,1.863,.246+j*.119)
		metal.rod(p-Z*.322,p+Z*.068,.025,DARK,12)
		metal.ring(p-U*.273,Z,.348,.049,TYRE)
	enamel.box(Vector3(3.78,2.265,.159),Vector3(1.377,.41,.082),RED)
	_letters("修 车",Vector3(3.78,2.247,.235),.307,IVORY)
	for i in 3:
		var anchor := Vector3(2.662+i*1.118,2.889,.112)
		_awning(anchor,i)
	for x: float in [2.11,3.221,4.333,5.452]:
		var p := Vector3(x,2.89,.022)
		metal.rod(p,p+Z*1.07-U*.553,.025,DARK,12)
		metal.rod(p-U*.89,p+Z*.967-U*.57,.018,OLD,10)
		metal.box(p-U*.452,Vector3(.061,.996,.231),DARK)
	_bike()


func _awning(base: Vector3, index: int) -> void:
	var fabric := Batch.new()
	for i in 37:
		var u := i/36.0
		for j in 24:
			var v := j/23.0
			var x := (u-.5)*1.112
			var d := minf(1.,v*1.12)
			var y := -.542*d-.156*maxf(0.,(v-.892)*9.28)
			y += .042*cos(18.*PI*u)*d if index==0 else .018*cos(6.*PI*u)*v
			y -= .038*sin(PI*u)*sin(PI*v)
			var p := base + Vector3(x,y,d*1.076)
			fabric.vertex(p,Vector3(0,.82,.64),Color.WHITE,Vector2(u,v))
			if i and j:
				var k := i*24+j
				fabric.quad(k-25,k-1,k,k-24)
	var cloth := ShaderMaterial.new()
	cloth.shader=preload("res://floors/tide/canvas.gdshader")
	cloth.set_shader_parameter("fabric",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	awnings.append(cloth)
	_place(fabric.bake(),cloth).extra_cull_margin=1.0


func _bike() -> void:
	for i in 3:
		var center: Vector3 = owner_stage.WHEELS[i]
		var rim := Craft.new()
		var radius := .402 if i<2 else .445
		rim.finish=Craft.TYRE
		rim.ring(Vector3.ZERO,Z,radius,.03 if i<2 else .038,TYRE,TAU,0.,80)
		rim.finish=Craft.STEEL
		rim.ring(Vector3.ZERO,Z,radius-.031,.014,Color("bdd1c2"),TAU,0.,80)
		rim.ring(Vector3.ZERO,Z,radius-.043,.007,BRASS)
		for j in 28:
			var n := X.rotated(Z,TAU*j/28.0)
			var end := n*(radius-.041)
			rim.rod(Z*(.024 if j%2 else -.024),end,.0037,Color("b5b4a5"),5)
		rim.disk(-Z*.049,Z,.041,.098,DARK)
		rim.disk(Z*.042,Z,.027,.02,MILK)
		rim.rod(X*(radius-.162),X*(radius-.071),.019,GOLD,10,-1,true)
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
		metal.rod(axle+gap,axle+gap-U*.143*s,.016,MILK,10)
		metal.rod(axle+gap-U*.143*s,axle+gap*3.67-U*.143*s,.028,TYRE,12)
	metal.rod(stem,axle,.028,GREEN,14)
	metal.rod(seat,axle,.031,GREEN,14)
	metal.rod(seat,stem-U*.092,.027,GREEN,14)
	metal.rod(seat,seat+U*.137,.022,MILK,14)
	metal.turn(seat+U*.139,X,PackedVector2Array([Vector2(0,-.15),Vector2(.046,-.145),Vector2(.065,.026),Vector2(.074,.103),Vector2(0,.138)]),OAK,18)
	metal.disk(axle-Z*.078,Z,.10,.156,DARK)
	metal.ring(axle+Z*.08,Z,.083,.008,MILK)
	metal.rod(axle,axle+Z*.21+X*.12-U*.329,.014,DARK,10)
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
		metal.ring(hub,Z,.449,.017,GREEN,2.73,-1.32,42)
		for angle: float in [-1.211,1.211]:
			metal.rod(hub+Z*.059,hub+U.rotated(Z,angle)*.449,.008,MILK,7)
	metal.rod(bar-Z*.264-X*.089,bar+Z*.214+X*.073,.026,MILK,14)
	for s: float in [-1.,1.]:
		var joint := bar+s*(Z*.21+X*.069)
		metal.rod(joint,joint+X*.147+Z*.04*s,.033,OAK,12,-1,true)
	bell.position=bar
	add_child(bell)
	var brass := Craft.new()
	brass.finish=Craft.STEEL
	brass.disk(Vector3.ZERO,U,.061,.055,IRON)
	brass.turn(U*.049,U,PackedVector2Array([Vector2(0,0),Vector2(.096,.001),Vector2(.094,.021),
			Vector2(.075,.064),Vector2(.045,.084),Vector2(0,.089)]),GOLD,42)
	brass.ring(U*.051,U,.095,.01,MILK)
	brass.rod(X*.04+U*.041,X*.128+U*.068,.012,DARK,10)
	brass.disk(X*.139+U*.058,U,.025,.048,RED,10)
	_place(brass.bake(),_shop_paint(),bell)
	var c: Vector3=owner_stage.WHEELS[2]
	metal.box(Vector3(c.x,.078,.354),Vector3(.63,.153,.309),OLD)
	for s:float in [-1.,1.]:
		metal.rod(Vector3(c.x,.13,.298),Vector3(c.x+s*.255,.132,.612),.038,IRON,10)
		metal.disk(Vector3(c.x+s*.25,.035,.60),U,.051,.114,DARK,10)
	metal.rod(Vector3(c.x,.146,.366),c-Z*.41,.031,DARK,12)
	metal.rod(c-Z*.692,c+Z*.082,.036,IRON,12,-1,true)
	metal.rod(c-Z*.117,c-Z*.483-U*.337,.028,DARK,10)
	metal.box(c-Z*.585,Vector3(.14,.77,.082),IRON)


const IRON := Color("263c42")


func _upstairs() -> void:
	for i in 5:
		var x := -4.81+i*2.26
		var p := Vector3(x,4.764,.008)
		_cabinet(p,Vector2(1.356,1.65),GREEN)
		wood.box(p+Z*.108,Vector3(.063,1.627,.094),GREEN)
		for j in 14:
			wood.box(p+U*((j-6.5)*.112)+Z*.088,Vector3(1.30,.085,.048),OLD.darkened(.07*sin(j)))
		var foot := p-U*.8425+Z*.219
		var plants := [Garden.Species.ROSETTE,Garden.Species.CITRUS,Garden.Species.SPIDER,Garden.Species.DAISY,Garden.Species.SPIDER]
		garden.pot(foot,Z,.121,plants[i],i,false)
	var wall_pin := Vector3(4.87,3.635,.12)
	metal.box(Vector3(4.87,3.37,.001),Vector3(.108,.748,.329),DARK)
	metal.rod(wall_pin,wall_pin+Z*.952,.029,DARK,12)
	metal.rod(wall_pin-U*.461,wall_pin+Z*.789,.027,DARK,12)
	wood.rod(Vector3(3.66,3.635,1.085),Vector3(6.42,3.635,1.085),.04,Color("b39556"),20,-1,true)
	for j in 8:
		wood.disk(Vector3(3.82+.348*j,3.635,1.085),X,.045,.019,Color("855e36"),16)
	for x: float in [4.495,4.855,5.16]:
		wood.rod(Vector3(x,3.533,1.13),Vector3(x+.034,3.726,1.133),.018,WOOD,6)
	sunshade()


func sunshade() -> void:
	var box := Vector3(-3.263,2.966,.137)
	wood.box(box,Vector3(2.132,.142,.218),OAK)
	for i in 14:
		var p := box+X*(i-6.5)*.152
		var tint := Color("b4452b") if i%2 else Color("dac391")
		enamel.panel(p-X*.076,p+X*.076,p+X*.076+Z*.911-U*.39,p-X*.076+Z*.911-U*.39,tint)
		enamel.box(p+Z*.911-U*.458,Vector3(.151,.141,.017),tint)


func pose(t: float, wave: Vector3, lift: float, active: String, power: float, up: float, reach: float) -> void:
	wash.set_shader_parameter("air",Vector2(t,lift))
	curtain.set_shader_parameter("swell",Vector4(wave.x,wave.y,lift,t))
	for shader in lamps:
		shader.set_shader_parameter("weather",Vector2(t,lift))
	for i in 3:
		var amount := smoothstep(i*.3,i*.3+.35,power)
		var flapping := amount if active=="awning" else 0.0
		awnings[i].set_shader_parameter("weather",Vector4(t,float(i),float(active=="awning" and i==0),flapping*(1.-up)))
		var spin := amount if active=="wheels" else 0.0
		wheels[i].rotation.z = -spin*4.94 - spin*up*5.71
	bell.rotation.z = .13*sin(t*18.) if active=="wheels" and power<.16 else 0.
