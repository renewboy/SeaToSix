extends RefCounted

const Ware := preload("res://floors/supper/service.gd")
const Clay := preload("res://world/details/quay_mesh.gd")
const Garden := preload("res://world/details/bougainvillea.gd")
const Pot := preload("res://world/architecture/kettle.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const FRAME := Color("2a6056")
const GREEN := Color("418070")
const TEA := Color("96572b")
const IVORY := Color("fff4d2")
const BRASS := Color("d99944")

var _kettle := Pot.new()
var leaves := ShaderMaterial.new()
var glass := ShaderMaterial.new()
var lace := ShaderMaterial.new()


func build(table: Node3D, scene: Node) -> void:
	var wood := Clay.new()
	var painted := Clay.new()
	var hardware := Clay.new()
	var cloth := Clay.new()
	for j in range(7):
		var z := -.405 + j*.15
		wood.box(Vector3(0,-.025,z), Vector3(2.44,.05,.1498),
			Color("c68855").lightened(.036*(j%4)))
	# Rebated timber and a ceramic sill between the dining table and the sea.
	painted.box(Vector3(0,.044,-.391),Vector3(1.53,.072,.101),FRAME)
	painted.box(Vector3(0,.088,-.385),Vector3(1.49,.017,.139),GREEN)
	painted.box(Vector3(0,.075,-.308),Vector3(1.51,.019,.013),FRAME)
	for x in [-.613,-.30,.525,.615]:
		var post := Vector3(float(x),.519,-.434)
		painted.box(post,Vector3(.031,.861,.066),FRAME)
		painted.box(post+Z*.034,Vector3(.021,.856,.012),GREEN)
		painted.box(post+Z*.041-X*.007,Vector3(.005,.852,.006),Color("82a582"))
		for y in [.16,.343,.658]:
			var p := Vector3(x+.015,y,-.404)
			hardware.rod(p,p+U*.046,.0041,BRASS,20,-1,true)
			hardware.rod(p+U*.019,p+U*.026,.0043,TEA,20)
	painted.box(Vector3(0,.537,-.434),Vector3(1.44,.023,.053),FRAME)
	painted.box(Vector3(0,.538,-.401),Vector3(1.44,.012,.014),GREEN)
	var panes := Ware.Surface.new()
	for strip in [Vector2(-.61,-.30),Vector2(-.30,.525),Vector2(.525,.615)]:
		for band in [Vector2(.087,.535),Vector2(.535,.931)]:
			var lo := Vector3(strip.x,band.x,-.428)
			var hi := Vector3(strip.y,band.y,-.428)
			panes.panel(lo,lo+U*(band.y-band.x),hi,hi-U*(band.y-band.x),Color.WHITE)
			for y in [band.x+.013,band.y-.013]:
				painted.box(Vector3((strip.x+strip.y)*.5,y,-.408),Vector3(strip.y-strip.x,.006,.017),GREEN)
	glass.shader=preload("res://floors/supper/kitchen_glass.gdshader")
	glass.set_shader_parameter("salt",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	var window := Ware.part(table,panes,glass)
	window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-.30,.525]:
		var boss := Vector3(x,.295,-.388)
		hardware.rod(boss,boss+Z*.022,.0094,BRASS,22,-1,true)
		hardware.rod(boss+Z*.024,boss+Z*.024+X*.054,.0038,BRASS,20,.0032,true)
	var wall := Clay.new()
	for direction in [-1.,1.]:
		var x := float(direction)*.944
		wall.box(Vector3(x,.398,-.448),Vector3(.638,1.52,.094),Color("fcd9af"))
		painted.box(Vector3(x,.015,-.361),Vector3(.652,.061,.073),GREEN)
		painted.box(Vector3(x,.048,-.354),Vector3(.653,.011,.082),FRAME)
	Ware.part(table,wall,scene.style("plaster",Color.WHITE))
	# Outer iron balcony rail catches the same light as the spoon.
	for x in range(-6,7):
		var p := Vector3(x*.159,.053,-1.05)
		hardware.rod(p-U*.96,p,.011,Color("33484c"),14,-1,true)
	hardware.rod(Vector3(-1,.053,-1.05),Vector3(1,.053,-1.05),.019,Color("586259"),26,-1,true)
	hardware.rod(Vector3(-1,-.063,-1.05),Vector3(1,-.063,-1.05),.0067,FRAME,16)
	# Folded cotton napkin on the near left.
	for j in 3:
		var color := Color("c4dfd1").darkened(.05*j)
		cloth.box(Vector3(-.396,.0015+j*.002,.268),Vector3(.302,.002,.216),color)
	for z in [.198,.208,.211,.347]:
		cloth.box(Vector3(-.396,.0067,z),Vector3(.301,.00053,.0038),Color("2f7786"))
	for x in [-.533,-.524,-.287,-.281]:
		cloth.box(Vector3(x,.0068,.268),Vector3(.003,.00045,.216),Color("2e7580"))
	var oak := ShaderMaterial.new()
	oak.shader = preload("res://floors/supper/oak.gdshader")
	oak.set_shader_parameter("wood",preload("res://materials/wood_table_001_diff_1k.jpg"))
	oak.set_shader_parameter("fibres",preload("res://materials/wood_table_001_nor_gl_1k.jpg"))
	Ware.part(table,wood,oak)
	Ware.part(table,painted,scene.style("wood",Color.WHITE,.25))
	Ware.part(table,hardware,scene.style("metal",Color.WHITE))
	Ware.part(table,cloth,scene.style("cloth",Color.WHITE))
	# The red kettle stands on its own solid tea board.
	await scene.next_frame()
	var kettle := _kettle
	kettle.build()
	table.add_child(kettle)
	kettle.scale = Vector3.ONE*.467
	kettle.rotation.y = -.51
	kettle.position = Vector3(-.431,.054*.467,-.191)
	await scene.next_frame()
	var leaf_geo := Ware.Surface.new()
	var garden := Garden.new(leaf_geo)
	garden.pot(Vector3.ZERO,Z,.164,Garden.Species.BOUGAINVILLEA,Garden.Form.CLAY,true)
	leaves.shader = preload("res://world/details/balcony.gdshader")
	leaves.set_shader_parameter("clay",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	var herb := Ware.part(table,leaf_geo,leaves,Vector3(.418,.0965,-.366))
	herb.scale = Vector3.ONE*.327
	var jars := Clay.new()
	for i in 2:
		var p := Vector3(.363+.105*i,.0,-.215)
		var height := .127+.07*i
		var glaze := Color("599795") if i==0 else Color("edc88d")
		Ware.turn(jars,[0.,0.,.034,0.,.04,.006,.043,.031,.042,height-.035,
				.039,height-.022,.033,height-.017,.033,height,.029,height,0,height],glaze,p,54)
		jars.ring(p+U*(height-.054),U,.042,.0014,IVORY,TAU,0.,64)
		jars.ring(p+U*(height-.061),U,.042,.00091,IVORY,TAU,0.,64)
		jars.disk(p+U*height,U,.037,.009,TEA,48)
		jars.disk(p+U*(height+.009),U,.009,.01,TEA,32)
	Ware.part(table,jars,scene.style("ceramic",Color.WHITE))
	await scene.next_frame()
	var curtain := Clay.new()
	const WIDTH := 140
	const LENGTH := 36
	for side in [-1.,1.]:
		var start := curtain.vertices.size()
		for i in LENGTH+1:
			var v := float(i)/LENGTH
			for j in WIDTH+1:
				var u := float(j)/WIDTH
				var x: float = side*(.707-u*(.32-.187*sin(2.31*v)))
				var wave := u*34.45+v*1.9
				var p := Vector3(x,.795-v*.634,-.332+.027*sin(wave))
				curtain.vertex(p,Vector3(cos(wave),0,.62).normalized(),IVORY,Vector2(u,v))
				if i>0 and j>0:
					var index := start+i*(WIDTH+1)+j
					curtain.quad(index-WIDTH-2,index-1,index,index-WIDTH-1)
	lace.shader = preload("res://floors/supper/muslin.gdshader")
	Ware.part(table,curtain,lace).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func whistle(age: float) -> void:
	var ring := sin(PI*clampf(age/1.44,.0,1.))
	_kettle.rotation.y = -.51+.037*sin(age*21.)*ring


func pose(t: float, breeze: float, sun: float) -> void:
	glass.set_shader_parameter("clock",t)
	glass.set_shader_parameter("sun",sun)
	leaves.set_shader_parameter("weather",Vector2(t,breeze))
	lace.set_shader_parameter("clock",t)
