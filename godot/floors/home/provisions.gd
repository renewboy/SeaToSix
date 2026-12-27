extends RefCounted

const Clay := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const OAK := Color("a2643d")
const DARK := Color("603720")
const TEAL := Color("336260")
const BRASS := Color("c79858")
const MILK := Color("ecd9b4")
var books_today: MeshInstance3D
var yesterday := Node3D.new()
var blind := Node3D.new()
var apron := Node3D.new()
var h
var room: Node3D
var fruit := ShaderMaterial.new()


func _init(stage):
	h = stage
	room = h.room


func timber(p: Vector3, span: Vector3, dye := OAK) -> void:
	h.block(room,p,span,dye,"wood",.008)


func _table(x: float,z: float,width: float,depth: float,height: float) -> void:
	timber(Vector3(x,height-.035,z),Vector3(width,.07,depth))
	timber(Vector3(x,height-.087,z),Vector3(width-.059,.052,depth-.062),DARK)
	for dx in [-1.,1.]:
		var px: float = x+dx*(width*.5-.083)
		for dz in [-1.,1.]:
			var p := Vector3(px,0,z+dz*(depth*.5-.083))
			timber(p+Y*((height-.11)*.5),Vector3(.065,height-.11,.065),DARK)
			timber(p+Y*.058,Vector3(.074,.092,.074))
		timber(Vector3(px,.16,z),Vector3(.039,.046,depth-.15))
	timber(Vector3(x,.16,z-depth*.5+.08),Vector3(width-.158,.054,.044))


func furniture() -> void:
	_table(-1.306,.791,.79,.694,.676)
	_table(.792,.338,.429,.479,.915)
	_table(-1.603,1.38,.37,.352,.404)
	for x in [-1.748,-1.458]:
		timber(Vector3(x,.589,1.511),Vector3(.039,.43,.041),DARK)
	for y in [.775,.687]:
		timber(Vector3(-1.603,y,1.511),Vector3(.321,.072,.032))
	timber(Vector3(.05,.50,1.873),Vector3(2.126,.367,1.48),DARK)
	var trim := Clay.new()
	# A short rail at the pillow end. Its top is level with the underside
	# of the curled fingers at each impact, clear of the sheet to its right.
	for x in [-.737,-.293]:
		timber(Vector3(x,.785,1.096),Vector3(.054,.368,.06),DARK)
		timber(Vector3(x,.94,1.163),Vector3(.055,.046,.178),OAK)
		trim.disk(Vector3(x,.97,1.269),Z,.011,.005,BRASS,22)
	for i in 5:
		timber(Vector3(-.663+i*.074,.828,1.096),Vector3(.033,.27,.033),OAK)
	timber(Vector3(-.515,.964,1.151),Vector3(.54,.043,.154),DARK)
	timber(Vector3(-.515,.977,1.231),Vector3(.586,.046,.076),OAK)
	timber(Vector3(-.515,.969,1.27),Vector3(.545,.008,.006),DARK)
	for sign_x in [-1.,1.]:
		for side in [-1.,1.]:
			var foot := Vector3(.05+1.001*sign_x,0,1.873+.671*side)
			timber(foot+Y*.207,Vector3(.111,.414,.114),DARK)
			trim.disk(foot,Y,.079,.039,BRASS)
	h.block(room,Vector3(.05,.718,1.88),Vector3(2.12,.146,1.51),Color("64837e"),"cloth",.045)
	for y in [.677,.754]:
		for x in [-1.008,1.108]:
			trim.rod(Vector3(x,y,1.157),Vector3(x,y,2.598),.0054,TEAL,10)
		trim.rod(Vector3(-.984,y,1.129),Vector3(1.081,y,1.129),.0054,TEAL,10)
	h.piece(room,trim.bake(),Vector3.ZERO,h.style("metal",Color.WHITE))
	await h.next_frame()
	_sleeping_mat()
	await h.next_frame()
	_melon()
	await h.next_frame()
	_fan()


func cabinet() -> void:
	# Inset shelves, plinth, panelled drawers and inset brass hardware.
	timber(Vector3(1.545,.991,.084),Vector3(1.012,1.946,.098),DARK)
	timber(Vector3(1.545,.326,.263),Vector3(1.022,.636,.404),DARK)
	for x in [1.052,1.546,2.036]:
		timber(Vector3(x,1.315,.293),Vector3(.044,1.336,.414))
		timber(Vector3(x,1.315,.504),Vector3(.024,1.29,.017),DARK)
	for y in [.082,.667,1.036,1.467,1.954]:
		timber(Vector3(1.543,y,.29),Vector3(1.053,.039,.447),OAK)
		timber(Vector3(1.543,y-.012,.517),Vector3(1.046,.014,.016),DARK)
	var metal := Clay.new()
	for x in [1.295,1.792]:
		for y in [.225,.505]:
			var p := Vector3(x,y,.474)
			timber(p,Vector3(.483,.246,.058))
			timber(p+Z*.037,Vector3(.431,.185,.023),DARK)
			metal.disk(p+Z*.051,Z,.036,.009,BRASS)
			metal.rod(p+Z*.06,p+Z*.083,.011,BRASS,16)
			metal.ring(p+Z*.086-Y*.019,Z,.026,.004,BRASS,TAU,0.,28)
	for side in [0,1]:
		var x: float = 1.293+.495*side
		for shelf in 3:
			await h.next_frame()
			var foot: float = [.687,1.056,1.487][shelf]
			if side==0 and shelf==2:
				_book_row(x,foot)
			elif side==1 and shelf==1:
				var base := Vector3(x,foot,.332)
				timber(base+Y*.084,Vector3(.36,.168,.25),Color("593a2a"))
				timber(base+Y*.189,Vector3(.377,.051,.271),OAK)
				metal.box(base+Y*.161+Z*.137,Vector3(.057,.054,.012),BRASS)
			else:
				for j in (3 if shelf==0 else 4):
					_fold(x+.013*sin(j*4.+shelf),foot+.043+j*.085,j+side*3+shelf*2)
	h.piece(room,metal.bake(),Vector3.ZERO,h.style("metal",Color.WHITE))
	timber(Vector3(1.542,1.997,.27),Vector3(1.116,.067,.522))
	timber(Vector3(1.542,2.042,.27),Vector3(1.151,.035,.564),DARK)
	_school_shelf()
	await h.next_frame()
	_sewing_box()


func _sleeping_mat() -> void:
	var ribs := Clay.new()
	var ties := Clay.new()
	# Woven bindings follow the split bamboo from the headboard to the foot.
	for i in 76:
		var shade := Color("b37f44").lerp(Color("f1ca8c"),.44+.16*sin(13.7*i)+.09*cos(5.*i))
		var mid := Vector3(.05,.794,1.166+.0188*i)
		ribs.box(mid,Vector3(2.019,.005,.0182),shade)
	for i in 12:
		var centre := Vector3(-.927+.177*i,.797,1.871)
		ties.box(centre,Vector3(.002,.001,1.419),DARK)
		ties.box(centre+X*.003,Vector3(.001,.001,1.419),MILK)
	for side in [-1.,1.]:
		ties.box(Vector3(.05,.795,1.871+.723*side),Vector3(2.052,.008,.031),TEAL)
		ties.box(Vector3(.05+1.011*side,.795,1.871),Vector3(.031,.009,1.457),TEAL)
	h.piece(room,ribs.bake(),Vector3.ZERO,h.style("wood",Color.WHITE,.43))
	h.piece(room,ties.bake(),Vector3.ZERO,h.style("cloth",Color.WHITE))


func _sewing_box() -> void:
	# The bobbins sit in a lacquered tray on the right of the fan.
	var tray := Clay.new()
	var silk := Clay.new()
	var at := Vector3(1.792,1.267,.337)
	tray.box(at+Y*.008,Vector3(.347,.016,.227),DARK)
	for s in [-1.,1.]:
		tray.box(at+Vector3(.168*s,.026,0),Vector3(.011,.052,.228),OAK)
		tray.box(at+Vector3(0,.026,.108*s),Vector3(.328,.052,.011),OAK)
	for i in 8:
		var p := at+Vector3(-.118+.079*(i%4),.016,.044 if i<4 else -.044)
		var dye: Color = [Color("b94131"),MILK,TEAL,Color("46516d")][i%4]
		var dy := .087+.019*sin(i*3.45)+.022*float(i>=4)
		tray.disk(p,Y,.035,.009,OAK,20)
		tray.disk(p+Y*dy,Y,.035,.008,BRASS,20)
		silk.disk(p+Y*.009,Y,.029,dy-.009,dye,24)
		for j in 9:
			silk.ring(p+Y*(.012+(dy-.017)*j/9.),Y,.029,.001,dye.darkened(.18),TAU,0,18)
	h.piece(room,tray.bake(),Vector3.ZERO,h.style("wood",Color.WHITE))
	h.piece(room,silk.bake(),Vector3.ZERO,h.style("cloth",Color.WHITE))


func _book_row(x: float, y: float) -> void:
	var books := Clay.new()
	for i in 7:
		var height := .264+.09*absf(cos(i*2.11))
		var p := Vector3(x-.176+.055*i,y,.322+.012*sin(i))
		var dye: Color = [TEAL,Color("ac4430"),MILK,Color("544334"),Color("637877")][i%5]
		books.box(p+Y*height*.5,Vector3(.054,height,.244),dye)
		for offset in [.049,.061,.224]:
			books.box(p+Y*offset+Z*.123,Vector3(.048,.006,.004),BRASS)
	books_today = h.piece(room,books.bake(),Vector3.ZERO,h.style("cloth",Color.WHITE))


func _school_shelf() -> void:
	# A roll-top slides over the shelf while the contents change. The upper
	# and lower face strips sit in grooves behind the two corner uprights.
	room.add_child(blind)
	blind.position = Vector3(1.296,1.937,.583)
	for side in [-1.,1.]:
		timber(Vector3(1.296+.236*side,1.311,.54),Vector3(.026,1.253,.108),DARK)
	var bamboo := Clay.new()
	for i in 27:
		var p := Vector3(0,-.0232-i*.0464,0)
		bamboo.box(p,Vector3(.45,.044,.018),TEAL.lerp(OAK,.14+.095*sin(4.7*i)))
		bamboo.box(p+Y*.018+Z*.01,Vector3(.448,.003,.003),Color("799886"))
	bamboo.box(Vector3(0,-1.228,.017),Vector3(.167,.021,.022),BRASS)
	h.piece(blind,bamboo.bake(),Vector3.ZERO,h.style("wood",Color.WHITE))
	room.add_child(apron)
	apron.position = Vector3(1.296,1.447,.523)
	for i in 2:
		var p := Vector3(0,-.188-.407*i,0)
		h.block(apron,p,Vector3(.444,.372,.02),TEAL)
		h.block(apron,p+Z*.012,Vector3(.397,.311,.013),Color("638478"))
		h.block(apron,p+Z*.031,Vector3(.151,.024,.029),BRASS,"metal")
	room.add_child(yesterday)
	yesterday.position = Vector3(1.292,1.487,.361)
	# A portable radio, with a cloth-covered speaker and glass tuning scale.
	var shell := Color("914028")
	h.block(yesterday,Y*.127,Vector3(.403,.254,.159),shell,"wood",.022)
	h.block(yesterday,Vector3(0,.125,.081),Vector3(.373,.222,.018),MILK,"rubber",.012)
	h.block(yesterday,Vector3(-.067,.125,.093),Vector3(.203,.185,.009),DARK,"cloth")
	h.block(yesterday,Vector3(.108,.182,.093),Vector3(.122,.063,.013),TEAL,"ceramic")
	var face := Clay.new()
	for i in 18:
		face.box(Vector3(-.065,.041+.01*i,.099),Vector3(.203,.0037,.005),BRASS)
	for i in 13:
		face.box(Vector3(.055+i*.0087,.195,.101),Vector3(.002,.011 if i%3 else .021,.002),MILK)
	face.box(Vector3(.137,.182,.103),Vector3(.003,.055,.002),Color("e34424"))
	for x in [.076,.144]:
		face.disk(Vector3(x,.086,.095),Z,.031,.019,DARK,36)
		face.disk(Vector3(x,.086,.114),Z,.025,.004,BRASS,36)
		face.box(Vector3(x,.099,.119),Vector3(.004,.012,.003),MILK)
	for s in [-1.,1.]:
		face.box(Vector3(.14*s,.283,0),Vector3(.021,.065,.022),DARK)
	face.box(Vector3(0,.317,0),Vector3(.3,.021,.023),DARK)
	h.piece(yesterday,face.bake(),Vector3.ZERO,h.style("metal",Color.WHITE))


func childhood(t: float) -> void:
	var closed := smoothstep(.09,.48,t)*(1.-smoothstep(.54,.91,t))
	blind.visible = closed>.001
	blind.scale.y = maxf(.001,closed)
	books_today.visible = t<.51
	yesterday.visible = t>=.51
	apron.visible = yesterday.visible


func _fold(x: float,y: float,id: int) -> void:
	var fabric := Clay.new()
	var width := .182+.016*sin(id*1.68)
	var ink: Color = [Color("dfbd99"),Color("617d80"),Color("ce8763"),Color("a1b29b"),Color("eed7b5")][id%5]
	# Continuous rolls close at both ends and tuck into the shelf.
	for i in 49:
		var u := 2.*i/48.-1.
		var tip := smoothstep(.908,1.,absf(u))
		var end := sqrt(maxf(0.,1.-tip*tip))
		var tilt := sin(5.*u+id)*.003
		for j in 45:
			var a := j*TAU/44.
			var cy := signf(cos(a))*pow(absf(cos(a)),.61)
			var cz := signf(sin(a))*pow(absf(sin(a)),.32)
			var p := Vector3(width*u,.042*cy*end+tilt,.129*cz*end+.008*sin(3.*u+id))
			var n := Vector3(tip*u,cos(a),.46*sin(a)).normalized()
			var col := ink.darkened(.052+.08*absf(cy))
			if (i==6 or i==9) and id%2==0:
				col = MILK
			if j==12:
				col = ink.darkened(.27)
			fabric.vertex(p,n,col)
			if i*j>0:
				var k := fabric.vertices.size()-1
				fabric.quad(k-46,k-1,k,k-45)
	h.piece(room,fabric.bake(),Vector3(x,y,.333),h.style("cloth",Color.WHITE,float(id)))


func _fan() -> void:
	var base := Vector3(.801,1.252,.426)
	var fan := Clay.new()
	var mount := Vector3(.801,.915,.326)
	fan.disk(mount,Y,.149,.034,TEAL,60)
	fan.disk(mount+Y*.034,Y,.128,.012,Color("729287"),64)
	fan.rod(mount+Y*.039,base-Z*.107,.032,TEAL,32,.026)
	fan.disk(base-Z*.191,Z,.076,.118,TEAL,46)
	fan.ring(base-Z*.124,Z,.077,.0051,BRASS)
	fan.rod(base-Z*.08,base,.016,BRASS,18)
	for side in [-1.,1.]:
		var depth := float(side)
		for r in [.054,.108,.164,.20]:
			fan.ring(base+Z*depth*(.085-.047*r/.2),Z,r,.0029,BRASS,TAU,0,66)
		for j in 28:
			var ray := X.rotated(Z,TAU*j/28.)
			fan.rod(base+Z*depth*.085,base+Z*depth*.038+.20*ray,.00195,BRASS,7)
			if side==1:
				fan.rod(base+Z*.038+.2*ray,base-Z*.038+.2*ray,.0022,BRASS,8)
	fan.ring(base,Z,.20,.0039,TEAL,TAU,0,74)
	fan.disk(base+Z*.066,Z,.049,.023,TEAL,42)
	fan.ring(base+Z*.091,Z,.04,.003,BRASS)
	fan.disk(base+Z*.092,Z,.014,.007,BRASS)
	h.piece(room,fan.bake(),Vector3.ZERO,h.style("metal",Color.WHITE))
	room.add_child(h.spin)
	h.spin.position = base
	for i in 3:
		var p := X.rotated(Z,i*TAU/3.)*.096
		h.oval(h.spin,p,Vector3(.091,.059,.012),h.style("metal",TEAL)).rotation.z=i*TAU/3.-.35


func _melon() -> void:
	var dish := Clay.new()
	var top := Vector3(-1.278,.676,.779)
	dish.turn(Vector3.ZERO,Y,PackedVector2Array([Vector2(.0,.0),Vector2(.201,0),Vector2(.223,.011),Vector2(.262,.04),Vector2(.255,.048),Vector2(.209,.021),Vector2(.16,.014),Vector2(.0,.014)]),MILK,88)
	dish.ring(Y*.043,Y,.259,.005,TEAL,TAU,0,88)
	h.piece(room,dish.bake(),top,h.style("ceramic",Color.WHITE)).scale.x=1.36
	var cut := Clay.new()
	var normal := Vector3(.33,.74,.57).normalized()
	var center := top + Vector3(-.109,.181,-.027)
	var profile := PackedVector2Array()
	for i in 33:
		var a := i*PI/64.
		profile.append(Vector2(.166*sin(a),-.166*cos(a)))
	cut.turn(center,normal,profile,Color("4e822a"),88)
	cut.disk(center,normal,.165,.0038,Color("f3e7b6"),88)
	cut.disk(center+normal*.0038,normal,.151,.0025,Color("ed4034"),88)
	for i in 2:
		var p := top+Vector3(.132+i*.046,.177,.034-i*.113)
		var out := Vector3(.25,.04,.967).normalized()
		var across := Vector3(out.z,0,-out.x).normalized()
		var up := out.cross(across)
		for j in 38:
			var a := lerpf(-.68,.68,j/38.)
			var b := lerpf(-.68,.68,(j+1)/38.)
			var d0 := across*sin(a)-up*cos(a)
			var d1 := across*sin(b)-up*cos(b)
			for band in 3:
				var inner: float = [0.,.139,.15][band]
				var outer: float = [.139,.15,.157][band]
				var dye: Color = [Color("f34b3b"),Color("f6e7a8"),Color("458735")][band]
				for s in [-1.,1.]:
					var start: Vector3 = p+out*.027*s
					cut.panel(start+d0*inner,start+d0*outer,start+d1*outer,start+d1*inner,dye)
				for k in [-.68,.68]:
					if j==0:
						var d := across*sin(k)-up*cos(k)
						cut.panel(p+d*inner-out*.027,p+d*outer-out*.027,p+d*outer+out*.027,p+d*inner+out*.027,dye)
			cut.panel(p+d0*.157-out*.027,p+d0*.157+out*.027,p+d1*.157+out*.027,p+d1*.157-out*.027,Color("4d893b"))
		for j in 7:
			var v := p + across*(-.051+j*.016)-up*(.082+.018*sin(j*2.1))+out*.028
			h.oval(room,v,Vector3(.004,.007,.003),h.style("rubber",Color("3d1d14")))
	for j in 22:
		var q := normal.cross(X).normalized().rotated(normal,j*2.412)
		var seed := center+normal*.0068+q*(.073+.051*absf(sin(j*5.1)))
		h.oval(room,seed,Vector3(.0045,.007,.0036),h.style("rubber",Color("391a14"))).rotation.z = sin(j*2.1)
	fruit.shader=preload("res://floors/home/melon.gdshader")
	h.piece(room,cut.bake(),Vector3.ZERO,fruit)


func bring_melon() -> Node3D:
	return preload("res://shared/melon.gd").build(h,room)


func summer_flags() -> Node3D:
	# Cotton pennants strung between the two ends of the curtain pole.
	var strand := Node3D.new()
	room.add_child(strand)
	strand.position = Vector3(-1.29,2.463,.213)
	var sewing := Clay.new()
	var end := Vector3(-.972,0,0)
	for i in 81:
		var u := i/80.
		var next := Vector3(1.944*(u-.5),-.239*sin(PI*u),.073*sin(PI*u))
		if i>0:
			sewing.rod(end,next,.0039,MILK,10)
		end = next
	h.piece(strand,sewing.bake(),Vector3.ZERO,h.style("cloth",Color.WHITE))
	for i in 7:
		var u := (i+1.)/8.
		var root := Vector3(1.944*(u-.5),-.239*sin(PI*u),.073*sin(PI*u))
		var cloth := Clay.new()
		var dye: Color = [TEAL,BRASS,Color("b94833"),MILK,Color("5795ab"),Color("d9855b"),TEAL][i]
		for k in 13:
			var t := k/12.
			for j in 11:
				var s := j/5.-1.
				var p := Vector3(s*(1.-t)*.087,-t*(.159+.048*absf(sin(i*3.7))),.013*sin(5.*s+1.73*i+t)*(1.-t)+.032*t*t)
				cloth.vertex(p,Z,MILK if k==2 or k==4 else dye)
				var n := cloth.vertices.size()-1
				if k*j>0:
					cloth.quad(n-12,n-1,n,n-11)
					cloth.quad(n-11,n,n-1,n-12)
		var flag: MeshInstance3D = h.piece(strand,cloth.bake(),root,h.style("cloth",Color.WHITE,float(i)))
		flag.rotation.z = atan(-.239*PI/1.944*cos(u*PI))
	return strand
