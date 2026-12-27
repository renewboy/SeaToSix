extends Node3D
## Looking down past the two leaves of the actual fifth-floor window.
## The shop, its neighbours and the road stay in the same room coordinates.
const Craft := preload("res://world/details/quay_mesh.gd")
const Pantry := preload("res://floors/tide/pantry.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const TEAL := Color("236562")
const WALNUT := Color("773e26")
const CREAM := Color("ebd6aa")
const TERRACOTTA := Color("b85538")
const GOLD := Color("dc9e41")
const PLACES := [Vector3(-1.76,1.19,.78),Vector3(1.066,2.06,.344),Vector3(.8,.58,3.22)]
var fixtures: Array[Node3D] = []
var wheels: Array[Node3D] = []
var treats: Array[Node3D] = []
var impeller: Node3D
var plank: Node3D
var stage
var raised := -5.
var rolled := -5.
var rung := -5.
var shutter := Node3D.new()
var shades: Array[MeshInstance3D] = []
var point_light: OmniLight3D
var ice: Node3D
var bought := -5.
var hammer := Node3D.new()
var tapped := -5.
var flavours: Array[Node3D] = []
var flavour := 1


func build(host: Node, parts: Array[Node3D]) -> void:
	stage = host
	position = Vector3(5.36,-11.,-6.56)
	_ground()
	await stage.next_frame()
	_kiosk()
	await stage.next_frame()
	for i in parts.size():
		# A second instance uses the finished meshes, including wheel rims,
		# the louvres, impeller, bamboo ties and the icebox's separate sticks.
		var prop := parts[i].duplicate(0) as Node3D
		add_child(prop)
		fixtures.append(prop)
		if i<2:
			prop.position = Vector3(-1.316,1.657,.047)
			prop.scale = Vector3(1.812,1.524,1.55)
			if i==1:
				for j in 3:
					treats.append(prop.get_node("Sweet"+str(j)))
			else:
				for j in 3:
					prop.get_node("Sweet"+str(j)).hide()
		elif i<4:
			prop.position = Vector3(1.082,1.91,.011)
			prop.scale = Vector3.ONE*1.16
			if i==2:
				impeller = prop.find_child("Impeller",true,false)
			else:
				plank = prop.get_node("Bamboo")
		else:
			prop.position = Vector3(.8,0,3.22)
			prop.scale = Vector3(2.06,1.947,4.19) if i==4 else Vector3.ONE*1.227
			wheels.append(prop.get_node("WheelL"))
			wheels.append(prop.get_node("WheelR"))
	await stage.next_frame()
	_market()
	_bell()
	await stage.next_frame()
	_details()
	hide()


func _bell() -> void:
	# The knocker pivots on the brass housing on the right handlebar.
	var bike := fixtures[5]
	bike.add_child(hammer)
	hammer.position = Vector3(.354,.872,.069)
	var dome := Craft.new()
	dome.turn(hammer.position,Y,PackedVector2Array([Vector2(.043,.018),Vector2(.054,.024),
		Vector2(.052,.035),Vector2(.047,.048),Vector2(.028,.057),Vector2(.0,.061)]),GOLD,28)
	dome.ring(hammer.position+Y*.024,Y,.052,.003,CREAM,TAU,0.,30)
	stage.piece(bike,dome.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	var lever := Craft.new()
	lever.rod(Vector3.ZERO,-X*.104,.009,WALNUT,10)
	lever.disk(-X*.103-Y*.007,Y,.015,.036,TERRACOTTA,16)
	stage.piece(hammer,lever.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))


func _ground() -> void:
	var g := Craft.new()
	g.box(Vector3(0,-.144,.55),Vector3(37.,.286,14.6),Color("877e74"))
	g.box(Vector3(0,.059,-.174),Vector3(32.,.117,3.61),Color("bca888"))
	var street := ShaderMaterial.new()
	street.shader = preload("res://world/paving.gdshader")
	street.set_shader_parameter("fines",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	street.set_shader_parameter("rough_normal",preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"))
	stage.piece(self,g.bake(),Vector3.ZERO,street)
	var step := Craft.new()
	for i in 31:
		if i==10:
			continue
		var tint := Color("9d8e7f").lightened(.096+.076*sin(1.97*i))
		step.box(Vector3(-12.3+i*.836,.063,1.684),Vector3(.831,.126,.127),tint)
	for i in 13:
		step.box(Vector3(-8.4+i*1.41,.003,4.92),Vector3(.82,.005,.065),CREAM)
	for i in 4:
		var p := Vector3(-5.34+3.657*i,.002,1.896)
		step.box(p,Vector3(.52,.008,.24),Color("302b29"))
		for j in 14:
			step.box(p+Vector3(-.247+.038*j,.007,0),Vector3(.021,.011,.219),Color("6a655f"))
	stage.piece(self,step.bake(),Vector3.ZERO,stage.style("stone",Color.WHITE))


func _kiosk() -> void:
	stage.block(self,Vector3(0,1.68,-.61),Vector3(12.91,3.192,1.32),Color("d7b27e"),"plaster")
	var joints := Craft.new()
	for x in [-5.,-2.965,.347,2.127,4.38]:
		joints.box(Vector3(x,1.56,.127),Vector3(.121,2.89,.231),TEAL)
		joints.box(Vector3(x,.31,.164),Vector3(.224,.421,.272),WALNUT)
	for x in [-3.993,3.24]:
		joints.box(Vector3(x,1.571,.133),Vector3(1.81,2.84,.119),WALNUT)
		for j in 28:
			joints.box(Vector3(x,.235+j*.098,.211),Vector3(1.733,.09,.068),TEAL.lightened(.079*sin(j*2.3)+.12))
		joints.box(Vector3(x,.279,.253),Vector3(.42,.067,.052),GOLD)
	for s in [-1.,1.]:
		joints.box(Vector3(1.082+.941*s,1.91,.119),Vector3(.064,2.04,.12),CREAM)
	joints.box(Vector3(1.082,1.91,.05),Vector3(2.091,2.086,.122),Color("c29c68"))
	joints.box(Vector3(0,3.124,.083),Vector3(12.97,.189,.557),TEAL)
	stage.piece(self,joints.bake(),Vector3.ZERO,stage.style("wood",Color.WHITE))
	var tiles := Craft.new()
	for i in 93:
		var x := (i-46)*.139
		tiles.rod(Vector3(x,3.263,.392),Vector3(x,3.628,-1.42),.076,TERRACOTTA.darkened(.13+.096*sin(i*4.2)),10,-1,true)
	stage.piece(self,tiles.bake(),Vector3.ZERO,stage.style("ceramic",Color.WHITE))


func _market() -> void:
	var fruit := Pantry.new()
	var stand := Craft.new()
	for j in 2:
		var p := Vector3(.824+j*.614,.118,.659)
		stand.box(p+Y*.308,Vector3(.589,.618,.477),WALNUT)
		for row in 4:
			stand.box(p+Vector3(0,.105+.15*row,.25),Vector3(.602,.131,.045),Color("af7141"))
		for i in 2:
			for k in 3:
				fruit.fruit(p+Vector3(-.181+.18*k,.617,.091-.18*i),j==1,1.2+i*9+k,14)
	for i in 4:
		var p := Vector3(-3.631-i*.398,.119,1.026)
		stand.rod(p,p+Y*.529,.052,TEAL,12,-1,true)
		stand.disk(p+Y*.452,Y,.055,.044,GOLD,14)
	stage.piece(self,stand.bake(),Vector3.ZERO,stage.style("wood",Color.WHITE))
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://floors/tide/pantry.gdshader")
	finish.set_shader_parameter("citrus",true)
	stage.piece(self,fruit.bake(),Vector3.ZERO,finish)
	stage.plant(self,Vector3(-3.252,.118,.696),.206,stage.Flora.Species.DAISY,stage.Flora.Form.INDIGO)
	stage.plant(self,Vector3(2.212,.118,.696),.228,stage.Flora.Species.ROSETTE,stage.Flora.Form.CLAY)


func _details() -> void:
	# One continuous striped valance rolls over the windows during the change.
	add_child(shutter)
	shutter.position = Vector3(-.373,3.165,1.032)
	var fabric := Craft.new()
	for i in 27:
		var tint := CREAM if i%2==1 else TEAL
		fabric.box(Vector3((i-13)*.194,-1.476,.0),Vector3(.195,2.94,.024),tint)
		fabric.disk(Vector3((i-13)*.194,-2.94,-.013),Z,.097,.027,tint,14)
	stage.piece(shutter,fabric.bake(),Vector3.ZERO,stage.style("cloth",Color.WHITE))
	var iron := Craft.new()
	iron.rod(Vector3(-3.04,3.16,1.031),Vector3(2.28,3.16,1.031),.054,TEAL,18,-1,true)
	for x in [-2.97,2.23]:
		iron.rod(Vector3(x,3.15,.056),Vector3(x,3.16,1.076),.023,TEAL,12)
		iron.rod(Vector3(x,2.614,.129),Vector3(x,3.143,.972),.019,TEAL,12)
	stage.piece(self,iron.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	for i in 2:
		var plane := PlaneMesh.new()
		plane.size = Vector2(4.91,2.181) if i==0 else Vector2(2.39,.56)
		var contact := ShaderMaterial.new()
		contact.shader = preload("res://world/details/contact.gdshader")
		var mat: MeshInstance3D = stage.piece(self,plane,Vector3(0,.012,.0),contact)
		mat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shades.append(mat)
	# The car and the bicycle share the curb but leave different shadows.
	for item in treats:
		var copy := item.duplicate(0) as Node3D
		add_child(copy)
		copy.hide()
		flavours.append(copy)
	ice = flavours[1]
	var steel := Craft.new()
	var body := fixtures[4]
	var dark := Color("203540")
	for side: float in [-1.,1.]:
		steel.rod(Vector3(-.396,.788,.11*side),Vector3(.173,.788,.11*side),.006,dark,8)
		steel.rod(Vector3(.802,.348,.088*side),Vector3(.818,.341,.033*side),.009,CREAM,10)
		steel.rod(Vector3(.551,.521,.119*side),Vector3(.544,.529,.008*side),.005,dark,8)
		steel.rod(Vector3(.512,.534,.116*side),Vector3(.467,.586,.027*side),.004,CREAM,7)
		steel.rod(Vector3(-.622,.581,.018*side),Vector3(-.585,.622,.116*side),.005,CREAM,7)
		steel.box(Vector3(-.392,.303,.158*side),Vector3(.008,.253,.003),dark)
		steel.box(Vector3(.281,.303,.158*side),Vector3(.008,.253,.003),dark)
		steel.box(Vector3(.447,.554,.176*side),Vector3(.067,.046,.044),dark)
		steel.rod(Vector3(.45,.52,.137*side),Vector3(.45,.554,.163*side),.011,dark,8)
		steel.box(Vector3(.781,.150,.127*side),Vector3(.089,.022,.033),GOLD)
	steel.box(Vector3(.852,.302,.0),Vector3(.029,.043,.138),dark)
	steel.box(Vector3(.869,.214,.0),Vector3(.012,.057,.119),Color("285592"))
	stage.piece(body,steel.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	point_light = OmniLight3D.new()
	add_child(point_light)
	point_light.position = Vector3(-1.37,2.763,1.271)
	point_light.light_color = Color("ffdc97")
	point_light.omni_range = 5.45
	point_light.light_energy = 1.029


func point(which: int) -> Vector2:
	return stage.at(to_global(PLACES[which]))


func touch(which: int, t: float) -> void:
	match which:
		0:
			raised = t
			if fixtures[1].visible and shutter.scale.y<.36:
				bought = t
				stage.sound.cue(&"little_bell")
		1: rung = t
		2:
			rolled = t
			tapped = t


func pose(t: float, year: float) -> void:
	if not visible:
		return
	var curtain := smoothstep(.25,.459,year)*(1.-smoothstep(.526,.735,year))
	shutter.scale.y = .028+.97*curtain
	var switch := float(year>.5)
	if switch<.5:
		bought = -5.
	for i in 4:
		var old := i%2==1
		var factor := switch if old else 1.-switch
		fixtures[i].visible = factor>.001
		fixtures[i].scale.z = maxf(.001,factor)*(1.55 if i<2 else 1.16)
		fixtures[i].position.z = .064
	var elapsed := t-rung
	hammer.rotation.y = .63*sin(29.*(t-tapped))*exp(-6.*maxf(.0,t-tapped))
	impeller.rotation.x = -t*.49-TAU*5.*smoothstep(.0,1.43,elapsed)
	plank.rotation.x = -.048+.12*sin(elapsed*6.)*exp(-1.72*maxf(.0,elapsed))
	for i in 3:
		var u := clampf((t-raised-.109*i)/1.9,0.,1.)
		treats[i].position.y = -.43+.083*sin(PI*u)
		treats[i].position.z = .376+.041*sin(PI*u)
	var sale := t-bought
	ice = flavours[flavour]
	for i in 3:
		flavours[i].hide()
		treats[i].show()
	ice.visible = sale>=0. and sale<2.93 and fixtures[1].visible
	treats[flavour].visible = not ice.visible
	if ice.visible:
		var take := smoothstep(.0,1.12,sale)*(1.-smoothstep(2.35,2.92,sale))
		var give := smoothstep(.32,1.32,sale)*(1.-smoothstep(2.33,2.79,sale))
		var from := fixtures[1].transform*Vector3(-.553+.26*flavour,-.43,.376)
		var hand := to_local(stage.lens.to_global(Vector3(-.35,-.74,-2.39)))
		ice.position = from.lerp(hand,give)+Y*.62*take
		ice.scale = Vector3.ONE*(1.51-.28*take)
		ice.rotation = Vector3(-.78*take,.22*take,.23*take*sin(3.4*sale))
	var motion := .53*sin(TAU*clampf((t-rolled)/2.37,0.,1.))
	for i in 2:
		var vehicle := fixtures[4+i]
		var parked := 1.-smoothstep(.33,.554,year) if i==0 else smoothstep(.538,.774,year)
		vehicle.visible = parked>.001
		shades[i].visible = vehicle.visible
		vehicle.position.x = .8+motion+(1.-parked)*9.15*(1. if i==0 else -1.)
		shades[i].position = vehicle.position+Y*.012
		for j in 2:
			wheels[i*2+j].rotation.z = -vehicle.position.x/(.347 if i==0 else .369)
