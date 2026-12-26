extends RefCounted
## A tree rooted in the alley and two lines bolted to different flats.
const Surface := preload("res://world/details/surface.gd")
const Flora := preload("res://world/details/bougainvillea.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const LEAVES := [Color("486633"),Color("688535"),Color("8d9c35"),Color("236246"),Color("b0af41")]
const BARK := Color("70503b")
var tree := Node3D.new()
var fabric := ShaderMaterial.new()


func build(stage: Node) -> void:
	stage.room.add_child(tree)
	tree.position = Vector3(1.15,-11.,-4.72)
	var g := Surface.new()
	var grow := Flora.new(g)
	grow.rng.seed = 76542
	var base := Vector3(-.33,8.,0)
	var fork := Vector3(.05,11.19,.13)
	g.rod(Vector3.ZERO,base,.345,BARK,17,.18)
	g.rod(base,fork,.18,BARK,15,.12)
	for i in 14:
		var axis := X.rotated(Y,i*2.4)
		var root := base.lerp(fork,1.-i*.027)
		var knuckle := root+Y*.83+axis*(.18+.026*i)
		var end := knuckle+Y*grow.rng.randf_range(.43,.95)+axis*(.25+.056*i)
		g.rod(root,knuckle,.077,BARK,10,.054)
		g.rod(knuckle,end,.054,BARK,9,.017,false,Vector2(0,.008))
		for j in 9:
			var a := knuckle.lerp(end,.26+.092*j)
			var side := axis.rotated(Y,2.4*j)
			var b := a+side*grow.rng.randf_range(.23,.52)+Y*grow.rng.randf_range(.16,.48)
			g.rod(a,b,.016,BARK,7,.006,false,Vector2(.002+.0007*j,.024))
			for k in 14:
				var angle := side.rotated(Y,k*2.39)
				var start := a.lerp(b,.3+.053*k)
				var reach := angle*grow.rng.randf_range(.175,.319)+Y*grow.rng.randf_range(-.13,.15)
				var hue: Color = LEAVES[grow.rng.randi_range(0,4)]
				grow._blade(start,reach,(Z+Y*.32).normalized(),.073,hue.darkened(.21-.014*k),.009+k*.0012,4)
	stage.piece(tree,g.bake(),Vector3.ZERO,stage.foliage)
	fabric.shader = preload("res://floors/summer/washing.gdshader")
	fabric.set_shader_parameter("cotton",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	var house: Node3D = stage.apartments.get_child(0)
	var line := Node3D.new()
	house.add_child(line)
	line.rotation.y = -house.rotation.y
	# The west elevation is turned across the window. Its face is at x = -5.83.
	line.position = Vector3(-5.83,0.,-33.08)
	_laundry(stage,line,13.13,[Color("fff1cb"),Color("ce5835"),Color("588a8e")])
	_laundry(stage,line,16.15,[Color("e7b842"),Color("ffe2bf"),Color("6888ad")])


func _peg(x: float, y: float) -> Vector3:
	return Vector3(x,y-.208*sin((x-.19)*PI/4.04),1.58)


func _laundry(stage: Node, house: Node, level: float, palette: Array) -> void:
	var rack := Surface.new()
	var sheets := Surface.new()
	for end in [.19,4.23]:
		var p := _peg(end,level)
		rack.rod(p-Z*1.62,p+Z*.058,.029,Color("476261"),12,-1,true)
		rack.rod(p-Z*1.59-Y*.43,p-Z*.32,.018,Color("476261"),11)
		rack.box(p-Z*1.564-Y*.207,Vector3(.13,.61,.064),Color("495659"))
	for i in 40:
		rack.rod(_peg(.19+4.04*i/40.,level),_peg(.19+4.04*(i+1)/40.,level),.011,Color("d2ac78"),8)
	for n in 3:
		var left := .54+n*1.19
		var width := .685+.18*n
		var high := .69+.14*n+.27*sin(3.5*n+level)
		for edge in [left+.038,left+width-.038]:
			var p := _peg(edge,level)
			rack.box(p+Z*.014,Vector3(.033,.128,.044),Color("bb8447"))
			rack.box(p+Z*.014,Vector3(.041,.022,.049),Color("69614e"))
		for i in 21:
			var u := i/20.
			for j in 15:
				var t := j/14.
				var curl := sin(u*16.5+n+t)*.048*t
				var p := _peg(left+width*u,level)+Z*(.012+curl)-Y*(high*t)
				var q := sheets.vertices.size()
				sheets.vertex(p,Z,palette[n],Vector2(u,t),Vector2(n,level))
				if i>0 and j>0:
					sheets.quad(q-16,q-1,q,q-15)
	stage.piece(house,rack.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	stage.piece(house,sheets.bake(),Vector3.ZERO,fabric)


func pose(t: float, amount: float) -> void:
	var age := 1.-smoothstep(.19,.94,amount)
	tree.scale = Vector3(.49+.51*age,.51+.49*age,.49+.51*age)
	fabric.set_shader_parameter("clock",t)


static func storeys(amount: float, index: int) -> float:
	var progress := 4.*clampf((amount-.191-index*.056)/(.55+.04*index),0.,1.)
	return floorf(progress)+smoothstep(.045,.955,fposmod(progress,1.))
