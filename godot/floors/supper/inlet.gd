extends Node3D
## The inside of the spoon. The coastline is a turned porcelain bowl.
const Ware := preload("res://floors/supper/service.gd")
const Clay := preload("res://world/details/quay_mesh.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const O := Vector3.ZERO
const BLUE := Color("195382")
const CREAM := Color("fff1bc")
const RED := Color("c74422")
const HONEY := Color("ffb243")
const VOLCANO := Vector3(-2.27,0.,-3.84)
const RING := Vector3(-2.29,0.,.10)
const HINGE := Vector3(0.,.57,-4.62)
const LID := Vector3(6.12,.062,-2.17)
const KNOB := 3.81
const PAPER := Vector3(-5.7,.11,-5.89)
const START := Vector3(-5.32,0.,.12)
const END := Vector3(6.45,0.,-1.41)
const SPECTRUM := preload("res://world/horizon/ripples.res")

var pools := preload("res://floors/supper/pools.gd").new()
var water := ShaderMaterial.new()
var steam := ShaderMaterial.new()
var bubbles := ShaderMaterial.new()
var steam_vent: MeshInstance3D
var foam: MeshInstance3D
var stopper: MeshInstance3D
var bridge := Node3D.new()
var onion := Node3D.new()
const DRAFT := .128
var mirrors: Array[MeshInstance3D] = []
var lid := Node3D.new()
var sky := ShaderMaterial.new()
var beacon := Node3D.new()
var puffs := Node3D.new()
var glaze := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()


func build(room: Node) -> void:
	_rng.seed = 30571
	visible = false
	for item in [onion,bridge,lid,beacon,puffs]:
		add_child(item)
	glaze.shader = preload("res://floors/supper/glaze.gdshader")
	glaze.set_shader_parameter("tide",.55)
	glaze.set_shader_parameter("inside",true)
	glaze.set_shader_parameter("cliffs",preload("res://materials/rock_face_03_diff_1k.jpg"))
	var edge := Ware.part(self,Ware.china(),glaze,-U*12.1)
	edge.scale = Vector3(71.,100.,39.)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(29.,23.)
	sheet.subdivide_width = 176
	sheet.subdivide_depth = 154
	var tide := MeshInstance3D.new()
	tide.mesh = sheet
	tide.custom_aabb = AABB(Vector3(-117.,-1.5,-38.),Vector3(234.,1.8,76.))
	water.shader = preload("res://floors/supper/inlet.gdshader")
	water.set_shader_parameter("waves",SPECTRUM)
	water.set_shader_parameter("boil",Vector2(VOLCANO.x,VOLCANO.z))
	tide.material_override = water
	tide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tide)
	await room.next_frame()
	_archipelago(room)
	await room.next_frame()
	add_child(pools)
	pools.build(room)
	await room.next_frame()
	_hardware(room)
	await room.next_frame()
	_volcano(room)


func _archipelago(room: Node) -> void:
	var greens := Clay.new()
	for p in [Vector3(-8.3,0.,2.5),Vector3(-6.2,0.,3.14),Vector3(-7.24,0.,-2.7),
			Vector3(-4.23,0.,-3.05),Vector3(-4.23,0.,3.64),Vector3(-.88,0.,-4.85),
			Vector3(1.57,0.,-4.13),Vector3(3.02,0.,3.14),Vector3(6.65,0.,4.62),
			Vector3(8.96,0.,2.31),Vector3(8.71,0.,-.44),Vector3(8.68,0.,-3.1)]:
		_cluster(greens,p,_rng.randf_range(.59,1.04))
	var raft := Clay.new()
	_cluster(raft,O,.93)
	# Wind-blown chives and curled bean sprouts grow from the cut edges.
	for i in 12:
		var p := Vector3(_rng.randf_range(-8.,7.),.006,_rng.randf_range(-5.,5.))
		if absf(p.z)<3.4: continue
		greens.leaf(p,X.rotated(U,i*3.47)*_rng.randf_range(.4,1.21),.16,Color("84a73f"))
	Ware.part(self,greens,room.style("ceramic",Color.WHITE,.63))
	Ware.part(onion,raft,room.style("ceramic",Color.WHITE,.37))
	var lighthouse := Clay.new()
	Ware.turn(lighthouse,[0,-.18,.37,-.12,.34,.04,.29,.079,.187,.85,.194,.93,0,.94],CREAM,O,36)
	for i in 3:
		lighthouse.disk(U*(.19+.25*i),U,.286-.029*i,.103,RED,36)
	lighthouse.disk(U*.89,U,.303,.062,BLUE)
	lighthouse.disk(U*.95,U,.15,.24,HONEY)
	for i in 7:
		var p := X.rotated(U,i*TAU/7.)*.17
		lighthouse.rod(p+U*.95,p+U*1.22,.018,BLUE,8)
	Ware.turn(lighthouse,[0,1.19,.262,1.19,.253,1.227,.045,1.385,0,1.46],RED,O,32)
	Ware.part(beacon,lighthouse,room.style("ceramic",Color.WHITE,.91))
	beacon.position = Vector3(-4.26,0.,-3.04)


func _cluster(g: Clay, base: Vector3, size: float) -> void:
	for k in 4:
		var r := size*(.86 if k==0 else _rng.randf_range(.22,.43))
		var side := X.rotated(U,TAU*k/3.+.59)
		var pos := base if k==0 else base+side*(size*.84+r*.95)
		var high := r*_rng.randf_range(.28,.59)
		var lean := _rng.randf_range(-.22,.19)
		var seed_value := _rng.randf_range(0.,TAU)
		var tone := Color("386b32").lerp(Color("77a634"),_rng.randf())
		var section := [Vector2(1.,-.23),Vector2(1.,.86),Vector2(.965,1.),
			Vector2(.84,1.03),Vector2(.73,1.),Vector2(.69,.91),Vector2(.68,-.22)]
		var first := g.vertices.size()
		for j in 49:
			var a := TAU*j/48.
			var dir := X.rotated(U,a)
			var wave := 1.+.073*sin(3.*a+seed_value)+.031*cos(6.*a-seed_value)
			var y := high*(1.+.22*sin(a+seed_value)+.09*cos(a*2.))
			var grain := .044*sin(34.*a+seed_value)+.056*sin(13.*a-seed_value)
			for h in section.size():
				var f: Vector2 = section[h]
				var tangent: Vector2 = section[mini(6,h+1)]-section[maxi(0,h-1)]
				var n := (dir*tangent.y-U*tangent.x).normalized()
				var point := pos+dir*r*wave*f.x
				point.z = pos.z+(point.z-pos.z)*.83
				point.y = -.25 if h==0 or h==6 else y*f.y+(point.x-pos.x)*lean
				var color := tone.lerp(Color("e2e883"),[.04,.25,.51,.90,.74,.62,.16][h])
				g.vertex(point,n,color.lightened(grain),Vector2(a,f.y))
				if j and h:
					var index := first+7*j+h
					g.quad(index-8,index-1,index,index-7)
		for j in 4:
			var dir := X.rotated(U,seed_value+.48*j)
			g.leaf(pos+r*dir*.84,dir*r*.69+U*r*(.81+.21*j),r*.13,tone.lightened(.07))


func _hardware(room: Node) -> void:
	# Both chopsticks rest in the notches of two glazed spoon rests.
	var blocks := Clay.new()
	for z in [-4.62,4.68]:
		var q: Vector3 = Z*z
		Ware.turn(blocks,[0.,-.3,.84,-.23,.79,.08,.67,.22,.52,.35,.5,.413,.43,.45,0.,.45],CREAM,q,48)
		blocks.ring(q+U*.22,U,.67,.026,BLUE)
		blocks.ring(q+U*.09,U,.78,.022,BLUE)
		for side in [-1.,1.]:
			var p: Vector3 = q+X*side*.483
			blocks.disk(p+U*.33,U,.104,.383,BLUE,24)
			blocks.disk(p+U*.709,U,.105,.055,HONEY,24)
	# Brass pin and ferrules keep the pair together while they pivot.
	blocks.rod(HINGE-X*.586,HINGE+X*.586,.056,HONEY,24,-1.,true)
	for side in [-1.,1.]:
		blocks.disk(HINGE+X*side*.581,X*side,.088,.041,HONEY,24)
		blocks.ring(HINGE+X*side*.211,Z,.095,.021,HONEY,TAU,0.,24)
	Ware.part(self,blocks,room.style("ceramic",Color.WHITE,2.82))
	bridge.position = HINGE
	for i in 2:
		var rod := Ware.part(bridge,Ware.chopstick(),room.style("wood",Color.WHITE,3.+i))
		rod.position = Vector3(-.211+.422*i,0.,-.94)
		rod.rotation.x = PI*.5
		rod.scale = Vector3(34.,40.,34.)
	var metal := Clay.new()
	var enamel := Clay.new()
	var handle := Clay.new()
	# Both skins meet under the rolled brass rim. The sky turns with the grip.
	var inside := Clay.new()
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in 45:
		var a := PI*.5*i/44.
		inner.append(Vector2(4.42*sin(a),3.06*cos(a)))
		outer.append(Vector2(4.54*cos(a),3.22*sin(a)))
	inside.turn(O,U,inner,Color.WHITE,112)
	enamel.turn(O,U,outer,Color("4b8c89"),112)
	sky.shader = preload("res://floors/supper/dome.gdshader")
	sky.set_shader_parameter("cloud",SPECTRUM)
	Ware.part(lid,inside,sky)
	metal.ring(U*.022,U,4.48,.092,Color("e8ba68"),TAU,0.,112)
	metal.ring(U*.32,U,4.52,.028,CREAM,TAU,0.,112)
	metal.ring(U*2.891,U,2.,.026,HONEY,TAU,0.,72)
	metal.disk(U*3.173,U,.53,.122,Color("f7d381"))
	Ware.turn(handle,[0,1.35,.30,1.35,.236,1.54,.271,1.69,.572,1.75,.616,1.85,.602,1.94,.427,2.01,0.,2.06],RED,O,54)
	handle.ring(U*1.79,U,.597,.026,HONEY)
	Ware.part(lid,enamel,room.style("ceramic",Color.WHITE,3.1))
	Ware.part(lid,metal,room.style("metal",Color.WHITE,3.13))
	Ware.part(lid,handle,room.style("wood",Color.WHITE,1.2),U*1.94)
	lid.position = LID
	var spoon := Ware.ladle().bake()
	for i in 2:
		var mirror := MeshInstance3D.new()
		mirror.mesh = spoon
		var foil := ShaderMaterial.new()
		foil.shader = preload("res://floors/supper/silver.gdshader")
		foil.set_shader_parameter("waves",SPECTRUM)
		foil.set_shader_parameter("turn",1.)
		mirror.material_override = foil
		mirror.scale = Vector3(8.4,6.2,7.7)
		mirrors.append(mirror)
		add_child(mirror)


static func scoop(i: int, z: float) -> Vector3:
	return Vector3(3.05,DRAFT,z-.92) if i==0 else Vector3(5.06,DRAFT,z+.92)


static func track(x: float, start: float, seams: Vector2) -> float:
	if x<4.: return lerpf(start,seams.x,smoothstep(1.24,4.,x))
	return lerpf(seams.y,END.z,smoothstep(4.,END.x,x))


func _volcano(room: Node) -> void:
	var rock := Clay.new()
	rock.finish = Clay.TOMATO
	Ware.turn(rock,[0,-.3,1.13,-.26,1.19,.13,1.09,.37,.83,.64,.57,.99,
		.48,1.11,.39,1.14,.29,1.08,.27,.83,0,.73],Color("d9421c"),O,64)
	for i in 11:
		var dir := X.rotated(U,i*.5712)
		rock.leaf(dir*.51+U*.95,dir*.61-U*.62,.095,Color("749a3b"))
	Ware.part(self,rock,room.style("ceramic",Color.WHITE,2.21),VOLCANO)
	var cap := Clay.new()
	Ware.turn(cap,[0.,-.36,.22,-.34,.26,-.06,.413,.012,.426,.109,.328,.199,.16,.23,0,.23],HONEY,O,48)
	cap.ring(U*.052,U,.416,.027,CREAM)
	stopper = Ware.part(self,cap,room.style("wood",Color.WHITE,2.3))
	steam.shader = preload("res://floors/supper/vapour.gdshader")
	steam.set_shader_parameter("waves",SPECTRUM)
	var bank := Clay.new()
	for i in 13:
		var height := .16+i*.227
		var r := .178+.066*i
		var q := U*height+X*(.18*sin(2.1*i)+.073*i)+Z*(.19*cos(1.7*i))
		Ware.turn(bank,[0,-r,.68*r,-.78*r,.93*r,-.31*r,r,0,.87*r,.51*r,.51*r,.89*r,0.,r],Color.WHITE,q,16)
	steam_vent = Ware.part(self,bank,steam,VOLCANO+U*1.012)
	steam_vent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:
		var jet := MeshInstance3D.new()
		jet.mesh = steam_vent.mesh
		jet.material_override = steam
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puffs.add_child(jet)
		jet.position = LID+Vector3(-2.38+1.57*i,-.57,-.29+.56*sin(i*.87))
		jet.rotation.y = i*2.31
	bubbles.shader = preload("res://floors/supper/bubbles.gdshader")
	var drops := Ware.Surface.new()
	for i in 41:
		var r := _rng.randf_range(.032,.19)
		var at := Color(_rng.randf_range(.19,.81),0.,_rng.randf_range(.18,.82),_rng.randf())
		var move := Vector2(_rng.randf(),float(i%5))
		for j in 13:
			for k in 9:
				var n := X.rotated(Z,PI*(k/8.-.5)).rotated(U,j*TAU/12.)
				drops.vertex(n*r,n,at,Vector2.ZERO,move)
				if j and k:
					var h := drops.vertices.size()-1
					drops.quad(h-10,h-1,h,h-9)
	foam = Ware.part(self,drops,bubbles,VOLCANO+U*.97)
	foam.extra_cull_margin = 5.
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func pose(t: float, hull: Vector3, red: Vector3, heat: float, raft: float, opening: float,
		cover: float, seams: Vector2, start: float, secret: float) -> void:
	onion.position = RING+Vector3(1.22*raft,.047*sin(t*2.)+.13*raft,-.26*raft)
	onion.rotation = Vector3(.037*sin(t),-1.89*raft,.072*cos(t)+.17*raft)
	bridge.rotation.x = -.92*opening
	lid.position = LID+U*(4.99*cover+.023*sin(t*1.5))+Z*(.41*sin(PI*cover))
	lid.rotation.x = -1.17*cover*cover
	sky.set_shader_parameter("lift",cover)
	sky.set_shader_parameter("clock",t)
	beacon.rotation.z = .071*sin(t*2.)+.39*secret*sin(t*10.)
	stopper.position = VOLCANO+Vector3(.46*heat,1.09+heat*(1.61+.087*sin(t*4.17)),.35*heat)
	stopper.rotation.z = (-.64+.136*sin(t*3.71))*heat
	steam_vent.scale = Vector3.ONE*(.21+.87*heat)
	puffs.scale = Vector3(1.,.24+cover,1.)
	foam.position = VOLCANO+U*.97
	foam.visible = heat>.05 or secret>.001
	if secret>0.:
		foam.position = beacon.position+U*1.12
	bubbles.set_shader_parameter("clock",t)
	bubbles.set_shader_parameter("heat",maxf(heat,secret))
	steam.set_shader_parameter("clock",t)
	steam.set_shader_parameter("heat",maxf(.15,maxf(heat,cover)))
	pools.animate(t)
	water.set_shader_parameter("port",pools.ripples)
	water.set_shader_parameter("clock",t)
	water.set_shader_parameter("hull",Vector2(hull.x,hull.z))
	water.set_shader_parameter("red",Vector2(red.x,red.z))
	water.set_shader_parameter("sun",cover)
	water.set_shader_parameter("seams",seams)
	water.set_shader_parameter("start_z",start)
	for i in 2:
		var ladle := mirrors[i]
		ladle.visible = cover>.01
		if ladle.visible:
			ladle.position = scoop(i,seams[i])+U*(.018*sin(t*1.94+i)-.58*(1.-cover))
			ladle.rotation = Vector3(.135+.013*cos(t*1.9+i),(2.88 if i==0 else 1.30)+.12*seams[i],.073*seams[i])
			ladle.material_override.set_shader_parameter("clock",t)
	water.set_shader_parameter("hoist",opening)
	water.set_shader_parameter("heat",heat)
