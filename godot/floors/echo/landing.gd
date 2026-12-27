extends RefCounted
## A terrazzo landing at the foot of the well. All measurements are metres.

const Batch := preload("res://floors/echo/fittings.gd")
const Flora := preload("res://world/details/bougainvillea.gd")
const FOLIAGE := preload("res://world/details/balcony.gdshader")
const FONT := preload("res://ui/letter.ttf")
const Surface := preload("res://world/details/surface.gd")
const IVORY := Color("eee6cd")
const IRON := Color("426871")
const TEAL := Color("287064")
const OAK := Color("86563a")
const BLACK := Color("142934")
const RUST := Color("c15540")
const SCUFF := Color("b8c2b3")
var plaster := Batch.new()
var wood := Batch.new()
var metal := Batch.new()
var rubber := Batch.new()
var stone := Batch.new()
var enamel := Batch.new()
var paper := Batch.new()
var brass := Batch.new()
var _garden := ShaderMaterial.new()
var mail: Array[MeshInstance3D] = []
var notes := Vector3(-8.,-8.,-8.)
var pointed := -1
var peek := Vector3(-8.,-8.,-8.)
var door_leaf := Node3D.new()
var _room_light := OmniLight3D.new()
var _panel := Batch.new()
var _lock := Batch.new()
var _key := Batch.new()
var listening := preload("res://floors/echo/listening.gd").new()


func build(parent: Node3D, floor_node: Node) -> void:
	_stairs(parent)
	await floor_node.next_frame()
	_entry()
	await floor_node.next_frame()
	_pipe()
	await floor_node.next_frame()
	listening.build(parent,wood,metal,brass,stone)
	await floor_node.next_frame()
	_letterboxes(parent)
	await floor_node.next_frame()
	_planter(parent,Vector3(-1.835,.778,-3.247))
	_sandal(Vector3(-1.53,.778,-2.851),-.29)
	_sandal(Vector3(-1.309,.778,-2.857),-.06)
	var containers := [plaster,wood,metal,stone,rubber,enamel,paper,brass,_panel,_lock,_key]
	var names := ["Plaster","Wood","Metal","Stone","Rubber","Enamel","Paper","Brass","Door","Knob","Latch"]
	door_leaf.position = Vector3(1.732,1.813,-1.982)
	parent.add_child(door_leaf)
	parent.add_child(_room_light)
	_room_light.position = Vector3(1.696,1.741,-3.025)
	_room_light.omni_range = 1.32
	_room_light.light_color = Color("ffb55d")
	_room_light.light_energy = 0.
	var paints := [parent.patina.material(0),parent.patina.material(1),
		parent.patina.material(2),parent.patina.material(3),
		floor_node.style("rubber",Color.WHITE),floor_node.style("ceramic",Color.WHITE),
		floor_node.style("cloth",Color.WHITE),floor_node.style("metal",Color("ffdeaf")),
		parent.patina.material(1),floor_node.style("metal",Color("ffdeaf")),parent.patina.material(2)]
	for i in containers.size():
		var part := MeshInstance3D.new()
		if i%2==0:
			await floor_node.next_frame()
		part.name = "Stairwell_"+names[i]
		part.mesh = containers[i].bake()
		part.material_override = paints[i]
		if i>=8:
			part.position = -door_leaf.position
			door_leaf.add_child(part)
		else:
			parent.add_child(part)


func sway(t: float, power: float) -> void:
	for i in 3:
		var since := t-notes[i]
		var u := smoothstep(.0,.53,since)*(1.-smoothstep(2.17,2.98,since))
		var tease := sin(PI*clampf((t-peek[i])/1.44,.0,1.))
		u = maxf(u,.44*tease)
		if i==pointed: u = maxf(u,.152+.037*sin(t*4.3))
		mail[i].visible = u>.001
		mail[i].rotation.z = -.64*u+.12*u*sin(9.1*since)
		mail[i].scale = Vector3(maxf(.003,u),1.,1.)
	var age: float = t-listening.times[5]
	var open := smoothstep(.0,.56,age)*(1.-smoothstep(1.54,2.94,age))
	door_leaf.rotation.y = open*.274
	_room_light.light_energy = open*(1.71+.18*sin(t*7.))
	_garden.set_shader_parameter("weather",Vector2(t,power*.62))


func _stairs(host: Node3D) -> void:
	for i in range(9):
		var z := -.51-.247*i
		var top := -.485+.14*i
		stone.box(Vector3(-1.41,top-.105,z),Vector3(2.18,.21,.251),Color("9bacae"))
		stone.box(Vector3(-1.41,top-.024,z+.126),Vector3(2.18,.048,.031),Color("d2d4cb"))
		stone.rod(Vector3(-2.49,top-.044,z+.148),Vector3(-.325,top-.044,z+.148),.008,IRON,12)
	stone.box(Vector3(-1.399,.675,-3.302),Vector3(2.188,.205,1.396),Color("9aa4a3"))
	stone.box(Vector3(-1.399,.759,-2.602),Vector3(2.188,.04,.018),Color("c1c9c6"))
	for i in 11:
		var u := i/10.
		var p: Vector3 = host.path(0,u)
		var step_height := -.485+.14*clampf(round((-p.z-.51)/.247),0.,9.)
		var foot := Vector3(p.x,step_height-.037,p.z)
		metal.rod(foot,p,.019 if i not in [0,10] else .028,BLACK,24,-1.,true)
		metal.collar(foot+Vector3.UP*.085,Vector3.UP,.026,.017,IRON)
		for side in [-1.,1.]:
			metal.screw(foot+Vector3(side*.034,.063,0),Vector3.UP,.007,SCUFF,.13+i*.52)
		metal.disk(foot,Vector3.UP,.046,.064,IRON,24)
		metal.collar(p-Vector3.UP*.066,Vector3.UP,.028,.022,IRON)
		brass.ring(p-Vector3.UP*.079,Vector3.UP,.027,.0028,SCUFF,TAU,0.,32)
	# Each branch has its own rising flight and uprights, ending in the same newel.
	for branch in [1,2]:
		var last := Vector3.ZERO
		for i in range(12):
			var u := i/11.
			var top: Vector3 = host.path(branch,u)
			var foot := top-Vector3.UP*.886
			stone.box(foot+Vector3(0,-.083,-.512),Vector3(.193,.169,1.141),Color("617b86"),.009)
			stone.box(foot+Vector3(0,-.015,.059),Vector3(.186,.032,.015),SCUFF,.004)
			stone.box(foot+Vector3(0,-.032,-1.08),Vector3(.187,.057,.043),IRON)
			for ridge in range(2):
				stone.box(foot+Vector3(0,-.002,-.13-ridge*.033),Vector3(.181,.008,.012),Color("374654"))
			if i>0:
				var underside := Vector3.UP*.35
				var behind := Vector3.FORWARD*.98
				stone.panel(last-Vector3.UP*.13,foot-Vector3.UP*.13,foot-underside,last-underside,Color("39617a"))
				stone.panel(last-underside,foot-underside,foot-underside+behind,last-underside+behind,Color("233f59"))
				stone.rod(last-underside,foot-underside,.016,SCUFF,14)
			if i%2==0 or i==11:
				metal.rod(foot-Vector3.UP*.023,top,.018,IRON,20,-1.,true)
				metal.collar(top-Vector3.UP*.056,Vector3.UP,.026,.023,BLACK)
				metal.collar(foot+Vector3.UP*.314,Vector3.UP,.024,.027,IRON)
				metal.disk(foot,Vector3.UP,.038,.047,SCUFF,20)
			if i>0:
				metal.rod(last+Vector3.UP*.315,foot+Vector3.UP*.315,.013,IRON,18)
				# Thin brass anti-slip insert at the front of each riser.
				var direction := 1. if branch==1 else -1.
				brass.rod(foot+Vector3(.061*direction,.002,-.107),foot+Vector3(.061*direction,.002,-1.031),.004,Color("a58e66"),8)
			last = foot
	var hub: Vector3 = host.path(0,1.)
	metal.turn(hub,Vector3.UP,PackedVector2Array([
		Vector2(.0,-.131),Vector2(.049,-.131),Vector2(.049,-.066),
		Vector2(.071,-.049),Vector2(.071,.032),Vector2(.061,.055),Vector2(.0,.061)]),IRON,44)
	brass.ring(hub+Vector3.UP*.041,Vector3.UP,.062,.008,Color("bf9b64"),TAU,0.,48)
	brass.turn(hub+Vector3.UP*.05,Vector3.UP,PackedVector2Array([
		Vector2(.052,0),Vector2(.052,.012),Vector2(.046,.022),Vector2(.027,.033),Vector2(0,.036)]),Color("e2bd87"),40)
	# A continuous bearer follows the stair to the wall socket under the top landing.
	stone.box(Vector3(1.749,1.006,-4.709),Vector3(.463,.25,1.067),Color("3c5363"),.017)
	stone.box(Vector3(-2.15,1.237,-4.141),Vector3(.37,.264,.83),Color("394e60"),.013)
	stone.box(Vector3(-2.171,1.375,-4.175),Vector3(.482,.155,.866),Color("617b86"))
	# A narrow service doorway shares the upper landing.
	stone.box(Vector3(1.68,1.212,-4.78),Vector3(.68,.174,1.29),Color("617b85"))
	metal.rod(Vector3(1.46,1.25,-4.25),Vector3(1.46,2.186,-4.25),.032,IRON,20)
	metal.rod(Vector3(1.46,2.186,-4.25),Vector3(2.175,2.186,-4.25),.038,IRON,20)


func _entry() -> void:
	for side in [-1.,1.]:
		var x := -2.36 if side < 0 else 2.013
		plaster.box(Vector3(x,2.9,-1.986),Vector3(.162,8.4,3.91),Color("99a4a3"))
		plaster.box(Vector3(x-.09*side,.26,-1.92),Vector3(.033,3.07,3.75),TEAL)
		plaster.box(Vector3(x-.115*side,1.809,-1.92),Vector3(.058,.045,3.746),SCUFF)
		stone.box(Vector3(x-.12*side,.686,-2.96),Vector3(.08,.296,1.67),Color("748a8a"))
		plaster.box(Vector3(x-.119*side,1.752,-1.92),Vector3(.026,.026,3.74),Color("2a484a"))
		stone.box(Vector3(x-.135*side,.851,-2.96),Vector3(.075,.038,1.67),Color("536969"))
	# Return wall and iron mounting foot at the landing above.
	plaster.box(Vector3(2.012,1.812,-4.19),Vector3(.187,2.83,.926),Color("38625f"))
	metal.disk(Vector3(1.896,2.186,-4.25),Vector3.RIGHT,.106,.041,SCUFF)
	for k in 4:
		var a := k*PI*.5+.76
		metal.screw(Vector3(1.896,2.186+.083*cos(a),-4.25+.083*sin(a)),Vector3.LEFT,.012,IRON,a)
	metal.ring(Vector3(1.888,2.186,-4.25),Vector3.RIGHT,.068,.012,IRON)
	# A solid wood door, recessed panels, lintel, bronze escutcheon and faded red paper.
	var center := Vector3(1.864,1.813,-2.56)
	_panel.box(center,Vector3(.103,2.343,1.334),Color("5c4332"))
	for j in [-1.,1.]:
		wood.box(center+Vector3(-.061,0,j*.644),Vector3(.15,2.484,.147),Color("714933"))
		wood.box(center+Vector3(-.142,0,j*.627),Vector3(.026,2.448,.029),Color("a16b45"))
	wood.box(center+Vector3(-.06,1.172,0),Vector3(.15,.15,1.444),Color("82533a"))
	for y in [-.593,.494]:
		var span := .427 if y<0 else .535
		for z in [-.477,.477]:
			_panel.box(center+Vector3(-.061,y,z),Vector3(.041,span*2,.039),Color("906144"))
		for edge in [-1.,1.]:
			_panel.box(center+Vector3(-.061,y+span*edge,0),Vector3(.041,.039,.98),Color("996342"))
	for z in [-.531,.531]:
		_panel.box(center+Vector3(-.069,0,z),Vector3(.045,2.214,.028),Color("6f472f"))
	for y in [-.585,.512]:
		var span := .373 if y<0 else .461
		for sign_value in [-1.,1.]:
			_panel.box(center+Vector3(-.054,y+span*sign_value,0),Vector3(.029,.034,.837),Color("744629"))
			_panel.box(center+Vector3(-.054,y,.413*sign_value),Vector3(.029,span*2.,.032),Color("754937"))
	# The mortise plate sits over a hardwood stile. Screws align with the key barrel.
	var lock := center+Vector3(-.102,-.116,-.503)
	_panel.box(lock+Vector3(.021,0.,0.),Vector3(.066,.313,.157),OAK,.01)
	_lock.box(lock+Vector3(-.006,0.,0.),Vector3(.038,.28,.121),Color("b4814f"),.012)
	var shaft := lock+Vector3(-.022,.041,0)
	_lock.turn(shaft,Vector3.LEFT,PackedVector2Array([
		Vector2(.068,0),Vector2(.069,.013),Vector2(.061,.024),Vector2(.032,.029),
		Vector2(.027,.047),Vector2(.056,.066),Vector2(.061,.084),Vector2(.057,.099),
		Vector2(.044,.111),Vector2(.021,.121),Vector2(0,.122)]),Color("c49d6c"),56)
	_lock.ring(shaft+Vector3.LEFT*.015,Vector3.LEFT,.067,.004,Color("ffcf87"))
	var key := lock+Vector3(-.021,-.071,0)
	_lock.disk(key,Vector3.LEFT,.024,.012,Color("e2c88c"))
	_key.disk(key+Vector3.LEFT*.012,Vector3.LEFT,.009,.003,BLACK,24)
	_key.box(key+Vector3(-.013,-.011,0.),Vector3(.004,.021,.009),BLACK)
	for y in [-.116,.114]:
		for z in [-.039,.039]:
			_lock.screw(lock+Vector3(-.026,y,z),Vector3.LEFT,.007,Color("f5da9f"),y*3.+z*11.)
	for h in [-.875,.609,.913]:
		brass.disk(center+Vector3(-.132,h,.578),Vector3.UP,.018,.153,Color("ac7b4b"),28)
	# A fading paper cut with a pair of fish. The outside edge curls off the varnish.
	_paper_cut(center+Vector3(-.057,.494,0.))
	# A sliver of a warm entry with a shoe shelf is visible behind the moving leaf.
	for i in 6:
		wood.box(center+Vector3(.055,-.889+.323*i,0.),Vector3(.009,.301,1.23),Color("d27e35"))
	for y in [.798,1.072,1.337]:
		wood.box(Vector3(1.901,y,-2.91),Vector3(.043,.027,.412),OAK)
	for j in 2:
		var toe := Vector3(1.89,1.161,-3.016+j*.146)
		wood.rod(toe,toe+Vector3.BACK*.089,.064,IVORY,16)
	wood.box(center+Vector3(-.11,1.277,0),Vector3(.219,.093,1.487),Color("835835"),.01)
	for k in range(-5,6):
		wood.box(center+Vector3(-.091,1.474,k*.117),Vector3(.064,.361,.035),Color("72442f"))
	wood.box(center+Vector3(-.072,1.484,0),Vector3(.016,.341,1.402),BLACK)
	wood.box(center+Vector3(-.111,1.678,0),Vector3(.139,.055,1.48),OAK)
	stone.box(Vector3(1.62,.561,-2.7),Vector3(.86,.212,2.26),Color("667687"))
	stone.box(Vector3(1.61,.69,-2.52),Vector3(.64,.072,1.43),Color("899b9e"))


func _paper_cut(p: Vector3) -> void:
	var red := Color("af3929")
	var gold := Color("deb675")
	var front := Vector3.LEFT
	for i in 4:
		var v := Vector3.UP.rotated(front,PI*.5*i)
		var w := front.cross(v)
		var tip := p+v*.344
		var next := p+w*.344
		_panel.panel(p,tip,tip.lerp(next,.5)+front*.006,next,red)
		_panel.rod(p+v*.301+front*.009,p+w*.301+front*.009,.0035,gold,9)
		_panel.rod(p+v*.286+front*.009,p+w*.286+front*.009,.0023,gold,8)
		for j in range(4):
			var a := p+v*(.247-j*.018)+front*.008
			_panel.disk(a,front,.005,.004,gold,16)
	for side in [-1.,1.]:
		var prev := p
		var last_inner := p
		var last_outer := p
		for i in 21:
			var t := i/20.
			var a: float = side*PI*.5+.23 +t*2.36
			var dir := Vector3.UP.rotated(front,a)
			var m := p+front*.013+dir*.119
			var width := (.052-.017*t)*sin(PI*t)
			if i>0:
				_panel.rod(prev,m,.0035,gold,9)
			prev = m
			var edge := p+front*.012+dir*(.119+width)
			var inside := p+front*.012+dir*(.119-width)
			if i > 0:
				_panel.panel(last_inner,inside,edge,last_outer,gold)
			if i==5:
				_panel.disk(m+front*.005,front,.011,.003,red,20)
			last_inner = inside
			last_outer = edge
		var turn: float = side*PI*.5+.23+2.36
		var tail := Vector3.UP.rotated(front,turn)
		for k in [-1.,1.]:
			var point: Vector3 = prev+front.cross(tail)*.048+tail*(k*.031)
			_panel.rod(prev,point,.005,gold,9)
	var peephole := p+Vector3.LEFT*.015
	_lock.disk(peephole,front,.031,.019,Color("dbbd80"))
	_key.disk(peephole+front*.019,front,.017,.004,BLACK)


func _pipe() -> void:
	# Two continuous quarter-turns with rolled sockets and saddle brackets.
	var a := Vector3(-2.168,5.7,-2.853)
	var wall := Vector3(-2.284,5.7,-2.853)
	metal.disk(wall,Vector3.RIGHT,.101,.027,SCUFF)
	metal.rod(wall,a,.058,IRON,36)
	metal.collar(a,Vector3.UP,.068,.057,IRON)
	var b := Vector3(a.x,3.366,a.z)
	var c := Vector3(a.x,3.199,-3.020)
	var d := Vector3(a.x,3.199,-3.602)
	var e := Vector3(a.x,3.032,-3.769)
	var f := Vector3(a.x,.744,-3.769)
	metal.bend(Vector3(a.x,b.y,c.z),Vector3.BACK*.167,Vector3.DOWN*.167,.116,IRON)
	metal.bend(Vector3(a.x,e.y,d.z),Vector3.UP*.167,Vector3.FORWARD*.167,.116,IRON)
	for ends in [[a,b],[c,d],[e,f]]:
		var start: Vector3 = ends[0]
		var stop: Vector3 = ends[1]
		var dir := start.direction_to(stop)
		metal.rod(start,stop,.058,IRON,36)
		for joint in [start+dir*.043,stop-dir*.043]:
			metal.collar(joint,dir,.072,.043,SCUFF)
			for sign_value in [-1.,1.]:
				metal.ring(joint+dir*sign_value*.029,dir,.072,.0038,IRON,TAU,0.,36)
	var junction := Vector3(a.x,2.34,e.z)
	metal.rod(junction,Vector3(-2.04,2.34,-3.77),.063,IRON,36,-1.,true)
	metal.collar(junction,Vector3.UP,.071,.086,IRON)
	metal.collar(junction+Vector3.RIGHT*.112,Vector3.RIGHT,.076,.031,SCUFF)
	for point in [Vector3(a.x,3.583,a.z),Vector3(a.x,3.199,-3.32),Vector3(a.x,2.81,e.z),Vector3(a.x,1.45,e.z)]:
		var horizontal: bool = point==Vector3(a.x,3.199,-3.32)
		var axis := Vector3.BACK if horizontal else Vector3.UP
		var wing := Vector3.UP if horizontal else Vector3.BACK
		var plate: Vector3 = point-Vector3.RIGHT*.096
		metal.box(plate,Vector3(.047,.213,.205),Color("41636c"))
		metal.collar(point,axis,.066,.02,Color("a7bac0"))
		for sign_value in [-1.,1.]:
			var bolt: Vector3 = point + wing*(sign_value*.077)
			metal.box(bolt-Vector3.RIGHT*.043,Vector3(.103,.048,.045),IRON)
			metal.screw(bolt+Vector3.RIGHT*.011,Vector3.RIGHT,.012,SCUFF,sign_value*.56)
	metal.disk(f,Vector3.UP,.094,.068,Color("485359"))


func _letterboxes(parent: Node3D) -> void:
	metal.box(Vector3(-2.269,2.264,-3.043),Vector3(.033,.446,1.028),Color("293f49"))
	for i in 3:
		var frame := Vector3(-2.157,2.267,-2.706-.329*i)
		var door := frame+Vector3(.124,0.,0.)
		var hue: Color = [Color("566e6d"),Color("405e63"),Color("446667")][i]
		metal.box(frame,Vector3(.23,.406,.309),Color("253e49"),.008)
		metal.box(door,Vector3(.027,.365,.282),hue,.006)
		for sign_value in [-1.,1.]:
			metal.rod(door+Vector3(.013,-.179,sign_value*.139),door+Vector3(.013,.179,sign_value*.139),.004,SCUFF,10)
			metal.box(door+Vector3(.012,sign_value*.18,0.),Vector3(.013,.009,.285),Color("90a29f"))
			metal.disk(door+Vector3(.012,sign_value*.106,.147),Vector3.UP,.009,.064,IRON,20)
			for y in [-.162,.157]:
				metal.screw(door+Vector3(.014,y,sign_value*.118),Vector3.RIGHT,.0057,SCUFF,y*7.+i)
		metal.box(frame+Vector3(.022,.209,0.),Vector3(.281,.024,.318),Color("617778"))
		metal.box(frame+Vector3(.152,.201,0.),Vector3(.024,.026,.318),Color("819999"))
		metal.box(door+Vector3(.014,.098,0),Vector3(.009,.037,.189),BLACK)
		metal.box(door+Vector3(.027,.122,0),Vector3(.033,.016,.219),SCUFF)
		brass.disk(door+Vector3(.014,-.016,-.098),Vector3.RIGHT,.019,.015,Color("deb678"))
		brass.ring(door+Vector3(.029,-.016,-.098),Vector3.RIGHT,.017,.003,IVORY,TAU,0.,24)
		metal.box(door+Vector3(.03,-.016,-.098),Vector3(.003,.015,.004),BLACK)
		for j in 8:
			var a := j*TAU/8.
			var q := door+Vector3(.014,-.082+.036*cos(a),.036*sin(a))
			metal.disk(q,Vector3.RIGHT,.011,.002,BLACK,18)
			metal.ring(q+Vector3.RIGHT*.002,Vector3.RIGHT,.011,.0015,SCUFF,TAU,0.,18)
		brass.box(door+Vector3(.016,.032,0),Vector3(.008,.056,.114),Color("ae8654"))
		enamel.box(door+Vector3(.021,.032,0),Vector3(.004,.043,.102),IVORY)
		var plaque := Label3D.new()
		plaque.font = FONT
		plaque.text = str(401+i)
		plaque.modulate = Color("172c33")
		plaque.font_size = 48
		plaque.outline_size = 0
		plaque.pixel_size = .00091
		plaque.double_sided = false
		plaque.position = door+Vector3(.025,.032,.0)
		plaque.rotation.y = PI*.5
		parent.add_child(plaque)
		var tab := door+Vector3(.017,.094,.0)
		paper.box(tab,Vector3(.018,.006,.149),IVORY)
		paper.box(tab+Vector3(.008,0,.0),Vector3(.003,.008,.149),RUST)
		# A folded letter slips from each slot. The pen marks differ by household.
		var envelope := Batch.new()
		var a := Vector3(0.,0.,-.077)
		var b := Vector3(0.,0.,.077)
		var c := Vector3(.176,0.,.077)
		var d := Vector3(.176,0.,-.077)
		envelope.panel(a,b,c,d,IVORY)
		for side in [-1.,1.]:
			var colour: Color = [TEAL,RUST,Color("315b88")][i]
			var origin := Vector3(.125,side*.001,.0)
			envelope.rod(a,origin,.00177,colour,8)
			envelope.rod(b,origin,.00177,colour,8)
			envelope.rod(c,origin,.00081,colour,6)
			envelope.rod(d,origin,.00081,colour,6)
			for mark in range(i+1):
				envelope.ring(origin+Vector3(0.,0.,(mark-.5*i)*.028),Vector3.UP,.011,.002,colour,TAU,.0,16)
		var flap := MeshInstance3D.new()
		flap.mesh = envelope.bake()
		flap.position = door+Vector3(.014,.09,.0)
		var parchment := StandardMaterial3D.new()
		parchment.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		parchment.vertex_color_use_as_albedo = true
		parchment.cull_mode = BaseMaterial3D.CULL_DISABLED
		flap.material_override = parchment
		flap.visible = false
		parent.add_child(flap)
		mail.append(flap)


func mailbox(stage: Node, p: Vector2) -> int:
	var best := 63.
	var index := -1
	for i in 3:
		var slot: Vector2 = stage.at(mail[i].position)
		var d := p.distance_to(slot+Vector2(0,35))
		if d<best:
			best = d
			index = i
	return index


func _planter(parent: Node3D, p: Vector3) -> void:
	var plant := Surface.new()
	var gardener := Flora.new(plant)
	gardener.rng.seed = 4008
	gardener.pot(p,Vector3.RIGHT,.248,Flora.Species.SPIDER,Flora.Form.INDIGO,true)
	_garden.shader = FOLIAGE
	_garden.set_shader_parameter("clay",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	var m := MeshInstance3D.new()
	m.name = "SpiderPlant"
	m.mesh = plant.bake()
	m.material_override = _garden
	parent.add_child(m)


func _sandal(p: Vector3, yaw: float) -> void:
	var axis := Basis(Vector3.UP,yaw)
	var a := axis.x
	var b := axis.z
	var col := Color("4e96ce")
	var last_left := Vector3.ZERO
	var last_right := Vector3.ZERO
	var h := Vector3.UP*.023
	for i in 33:
		var u := i/32.
		var width := (.066-.017*cos(4.5*u))*sqrt(maxf(.0,sin(PI*u)))+.001
		var pos := p + b*(u-.5)*.336
		var left := pos-a*width
		var right := pos+a*width
		if i>0:
			rubber.panel(last_left+h,left+h,right+h,last_right+h,col)
			rubber.panel(last_right,right,left,last_left,col.darkened(.22))
			rubber.rod(last_left+h,left+h,.003,Color("81a6c7"),8)
			rubber.rod(last_right+h,right+h,.003,Color("81a6c7"),8)
			if i%2==0:
				rubber.rod(left+h,right+h,.0019,col.darkened(.18),6)
			rubber.panel(last_left,left,left+h,last_left+h,col.darkened(.18))
			rubber.panel(right,last_right,last_right+h,right+h,col.darkened(.18))
		last_left = left
		last_right = right
	var strap := p-b*.083+Vector3.UP*.067
	for j in [-1.,1.]:
		rubber.rod(strap,p+a*j*.061+b*.043+Vector3.UP*.023,.012,Color("9fd4e2"),12)
	rubber.rod(strap,strap-Vector3.UP*.046,.009,col,12)
