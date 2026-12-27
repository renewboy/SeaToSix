extends Node3D
## The table, the hanging shades and the lights on the bay share one tide.
const Ware := preload("res://floors/supper/service.gd")
const Coast := preload("res://world/horizon/coast.gd")
const TONIGHT := preload("res://floors/supper/soundings.gdshader")
const FLARE := preload("res://floors/supper/flare.gdshader")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const MOON := Vector3(.024,.338,-5.9)
const POSTS := [-.43,.444,.178,-.147]
const HIGH_WATER := -.136
const BRASS := Color("efb56f")
const CORD := Color("872e24")
const SHADES := [Vector3(.16,.92,.71),Vector3(.986,.212,.317),Vector3(.217,.63,1.),Vector3(1.,.485,.098)]
const NOTES := [.16,1.07,1.55,2.67,3.56,4.27,5.14,5.59,6.13,6.93]
const ORDER := [3,0,2,1,0,3,2,1,0,3]
const DURATION := 10.
const PLUME := 14
class Leap:
	var band: MeshInstance3D
	var paint := ShaderMaterial.new()
	var source := Vector3.ZERO
	var crest := Vector3.ZERO
	var aim := Vector3.ZERO
	var end := Vector3.ZERO
	var time := -8.
	var power := .0

	func path(u: float) -> Vector3:
		return source.bezier_interpolate(crest,aim,end,u)

	func spring(origin: Vector3, lamp: Vector3, now: float, force: float) -> void:
		source = origin
		crest = source+Vector3(-lamp.x*.33,.31+.106*force,.117)
		aim = lamp+Vector3(-lamp.x*.37,.103+.04*force,.202)
		end = lamp-Z*.002
		time = now
		power = force
		paint.set_shader_parameter("source",source)
		paint.set_shader_parameter("crest",crest)
		paint.set_shader_parameter("aim",aim)
		paint.set_shader_parameter("end",end)
		paint.set_shader_parameter("power",power)

	func pose(t: float) -> void:
		var u := (t-time)/1.23
		band.visible = u>=0. and u<1.58
		if band.visible: paint.set_shader_parameter("progress",u)


var hanging: Array[Node3D] = []
var _leaps: Array[Leap] = []
var _leaders := MultiMesh.new()
var _followers := MultiMesh.new()
var _hulls := MultiMesh.new()
var _silver := MultiMesh.new()
var _red := MultiMesh.new()
var _motes := MultiMesh.new()
var _sky := ShaderMaterial.new()
var _tide := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var _coast := ShaderMaterial.new()
var _skin: Array[ShaderMaterial] = []
var _light: Array[ShaderMaterial] = []
var _bulbs: Array[OmniLight3D] = []
var _tower := ShaderMaterial.new()
var _born := Vector4(-8.,-8.,-8.,-8.)
var _when := Vector4(-8.,-8.,-8.,-8.)
var _source := Vector3.ZERO
var _time := -8.
var _touched := Vector4(-8.,-8.,-8.,-8.)
var _brightness := Vector4.ZERO
var _sun: Color
var _ambient: Color
var _played := -1.
var _sound := 0
var _next := 0
var _drop := .0
var strength := .0
var playing := false
var elapsed := .0


func point(f: Node, index: int) -> Vector2:
	if index==4: return f.at(f.HOME+MOON)
	return f.at(hanging[index].to_global(-U*.109))


func pick(f: Node, p: Vector2) -> int:
	for i in 5:
		if p.distance_to(point(f,i))<62.: return i
	return -1


func _strand(x: float) -> Vector3:
	return Vector3(x,.482+.052*pow(x/.61,2),-.344)


func _shade(f: Node, i: int) -> void:
	var hook := Node3D.new()
	hook.position = _strand(POSTS[i])
	add_child(hook)
	hanging.append(hook)
	var fittings := Ware.Clay.new()
	var body := -U*.109
	var knob := body+U*.056
	fittings.rod(Vector3.ZERO,knob,.0014,CORD,10)
	fittings.ring(knob,U.cross(Z),.008,.00131,BRASS,TAU,.0,22)
	for sign_y in [-1.,1.]:
		var cap: Vector3 = body+U*.044*sign_y
		fittings.disk(cap,U,.023,.006,CORD,36)
		for j in [-1.,1.]:
			fittings.ring(cap+U*j*.003,U,.023,.0013,BRASS,TAU,.0,36)
		fittings.disk(cap+U*.004*sign_y,U,.014,.005,BRASS,32)
	var base := body-U*.052
	fittings.rod(base,base-U*.016,.0029,BRASS,12)
	fittings.disk(base-U*.013,U,.005,.004,BRASS)
	for j in 11:
		var offset := X.rotated(U,j*TAU/11.)
		var dye := CORD.lerp(BRASS,float(j%4)*.159)
		fittings.rod(base-U*.014+offset*.003,base-U*(.042+.003*sin(2.1*j))+offset*.006,.0013,dye)
	Ware.part(hook,fittings,f.style("metal",Color.WHITE,.27))
	var paper := Ware.Clay.new()
	Ware.turn(paper,[.017,-.044,.026,-.041,.036,-.035,.042,-.025,.046,-.013,.0468,0.,
		.046,.013,.042,.025,.036,.035,.026,.041,.017,.044],Color.WHITE,Vector3.ZERO,48)
	var texture := ShaderMaterial.new()
	texture.shader = preload("res://floors/supper/lantern.gdshader")
	texture.set_shader_parameter("field",Coast._field)
	texture.set_shader_parameter("silk",SHADES[i])
	Ware.part(hook,paper,texture,body)
	_skin.append(texture)
	var lamp := OmniLight3D.new()
	lamp.position = body
	lamp.omni_range = .513
	lamp.omni_attenuation = 1.27
	var dye: Vector3 = SHADES[i]
	lamp.light_color = Color(dye.x,dye.y,dye.z)
	hook.add_child(lamp)
	_bulbs.append(lamp)
	var flare := MeshInstance3D.new()
	flare.mesh = QuadMesh.new()
	flare.position = body+Z*.052
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var aura := ShaderMaterial.new()
	aura.shader = FLARE
	aura.set_shader_parameter("core",1.)
	aura.set_shader_parameter("shade",SHADES[i])
	aura.set_shader_parameter("size",.304)
	flare.material_override = aura
	hook.add_child(flare)
	_light.append(aura)


func _atlas(mesh: Mesh, texture: Material, place: Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = texture
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position = place
	add_child(piece)
	return piece


func _bay(f: Node) -> void:
	var dome := SphereMesh.new()
	dome.radius = 22.
	dome.height = 44.
	_sky.shader = preload("res://floors/supper/moon.gdshader")
	_sky.set_shader_parameter("field",Coast._field)
	_atlas(dome,_sky,Vector3.ZERO)
	var bluff := f._sunset.bluff as Node3D
	var village := Node3D.new()
	add_child(village)
	village.scale = Vector3.ONE*4.34
	village.position = Vector3(-.55,HIGH_WATER-.084*4.34,-1.112)
	for child: MeshInstance3D in bluff.get_children():
		var mat: ShaderMaterial = child.material_override.duplicate()
		if child==f._sunset._lantern:
			_tower = mat
			mat.set_shader_parameter("size",.265)
		else:
			_coast = mat
			mat.set_shader_parameter("night",true)
			mat.set_shader_parameter("disk",MOON)
		var model := _atlas(child.mesh,mat,child.position)
		model.reparent(village,false)
	for inside in [false,true]:
		var ripples := _tide if inside else _water
		ripples.shader = TONIGHT
		ripples.set_shader_parameter("waves",f.SPECTRUM)
		ripples.set_shader_parameter("tabletop",inside)
		ripples.render_priority = -21 if inside else -46
		var plain := PlaneMesh.new()
		plain.size = Vector2(2.43,1.02) if inside else Vector2(18.,10.)
		plain.subdivide_width = 88
		plain.subdivide_depth = 70
		_atlas(plain,ripples,Vector3(0,.004,.029) if inside else Vector3(0,HIGH_WATER,-5.68))


func _batch(group: MultiMesh, count: int, mesh: Mesh, paint: Material, colour := false) -> void:
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_colors = colour
	group.mesh = mesh
	group.instance_count = count
	group.visible_instance_count = 0
	var part := MultiMeshInstance3D.new()
	part.multimesh = group
	part.material_override = paint
	part.custom_aabb = AABB(Vector3(-3,-.55,-5),Vector3(6,2,6))
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)


func _pantry(f: Node) -> void:
	# The window reveals the two ends of the counter on wide phone displays.
	var wall := Ware.Clay.new()
	var joinery := Ware.Clay.new()
	var dishes := Ware.Clay.new()
	var trim := Ware.Clay.new()
	var pine := Color("2b5e58")
	for side in [-1.,1.]:
		var x: float = .995*side
		var shelf := Vector3(x,.128,-.332)
		wall.box(Vector3(1.963*side,.398,-.448),Vector3(1.4,1.52,.094),Color("fcd9af"))
		joinery.box(Vector3(1.653*side,.015,-.361),Vector3(.65,.061,.073),pine)
		joinery.box(Vector3(1.653*side,.048,-.354),Vector3(.65,.011,.082),Color("418070"))
		joinery.box(Vector3(1.61*side,-.025,.043),Vector3(.78,.05,1.05),Color("915738"))
		joinery.box(Vector3(x,.328,-.389),Vector3(.532,.459,.027),pine)
		for j in 8:
			var offset := .062*(j-3.5)
			joinery.box(Vector3(x+offset,.329,-.376),Vector3(.059,.441,.008),pine.lightened(.078+.015*sin(j)))
		for i in range(2):
			var plank := shelf+U*(.218*i)
			joinery.box(plank,Vector3(.574,.017,.151),Color("96603c"))
			joinery.box(plank+Z*.076,Vector3(.584,.023,.009),Color("b8885d"))
			for edge in [-1.,1.]:
				var stud := plank+Vector3(.252*edge,-.003,.081)
				trim.disk(stud,Z,.003,.003,BRASS,12)
				joinery.box(plank+X*.261*edge+U*.107,Vector3(.012,.219,.13),pine)
		for j in 3:
			var stack := shelf+Vector3((j-1.)*.158*side,.0086,.023+.014*cos(j*3.02+side))
			for i in (2+j%2 if side>0 else 4-j):
				var rim := stack+U*(.021*i)
				var blue := Color("377791").lightened(.14*j) if side>0 else Color("3c8b6b").lightened(.071*j)
				Ware.turn(dishes,[.0,.0,.032,.0,.046,.024,.066,.036,.066,.039,.06,.039,.033,.021,.0,.021],Color("ecdcc5"),rim,32)
				dishes.ring(rim+U*.035,U,.064,.0018,blue,TAU,.0,32)
			var tin := stack+U*.218
			var height: float = (.088+.018*j) if side>0 else [.131,.075,.107][j]
			var pigment := Color("963f27").lerp(Color("db9554"),.317*j) if side>0 else Color("24545c").lerp(Color("96c9b3"),.42*j)
			Ware.turn(dishes,[0.,0.,.047,.0,.051,.004,.051,height-.013,.047,height,.0,height],pigment,tin,32)
			trim.disk(tin+U*height,U,.049,.005,BRASS,32)
			trim.disk(tin+U*(height+.005),U,.014,.006,BRASS,16)
			dishes.ring(tin+U*.031,U,.051,.002,Color("ffdda2"),TAU,.0,32)
			if side<0:
				dishes.ring(tin+U*.039,U,.051,.0009,Color("ffdda2"),TAU,.0,32)
	Ware.part(self,wall,f.style("plaster",Color.WHITE))
	Ware.part(self,joinery,f.style("wood",Color.WHITE,.25))
	Ware.part(self,dishes,f.style("ceramic",Color.WHITE))
	Ware.part(self,trim,f.style("metal",Color.WHITE))


func build(f: Node) -> void:
	_sun = f.sun.light_color
	_ambient = f.environment.ambient_light_color
	f.sun.light_color = Color("a6cbff")
	f.environment.ambient_light_color = Color("acbbfd")
	_bay(f)
	_pantry(f)
	var cord := Ware.Clay.new()
	for i in 48:
		cord.rod(_strand(-.614+1.228*i/48.),_strand(-.614+1.228*(i+1)/48.),.0019,CORD,8)
	for side in [-1.,1.]:
		var hook := _strand(.614*side)
		cord.rod(hook,hook-Z*.074,.0037,BRASS,14,-1.,true)
		cord.ring(hook,Z,.008,.0017,BRASS)
	Ware.part(self,cord,f.style("metal",Color.WHITE,.47))
	var stream := PlaneMesh.new()
	stream.subdivide_depth = 72
	stream.subdivide_width = 3
	for i in 4:
		_shade(f,i)
		var leap := Leap.new()
		leap.paint.shader = preload("res://floors/supper/leaping.gdshader")
		leap.paint.set_shader_parameter("tint",SHADES[i])
		leap.band = _atlas(stream,leap.paint,Vector3.ZERO)
		leap.band.extra_cull_margin = .61
		_leaps.append(leap)
	_batch(_leaders,4,f._fish[2].mesh,f._fish[2].material_override)
	_batch(_followers,12,f._fish[0].mesh,f._fish[0].material_override)
	_batch(_hulls,11,f._boat.mesh,f._sail)
	_batch(_silver,16,f._fish[1].mesh,f._fish[1].material_override)
	_batch(_red,5,f._fish[2].mesh,f._fish[2].material_override)
	var bead := SphereMesh.new()
	bead.radius = .5
	bead.height = 1.
	bead.radial_segments = 7
	bead.rings = 3
	var ink := StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo = true
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_batch(_motes,PLUME*4,bead,ink,true)


func restore(f: Node) -> void:
	stop(f)
	f.sun.light_color = _sun
	f.environment.ambient_light_color = _ambient
	f._kitchen.lace.set_shader_parameter("night",.0)
	hide()
	queue_free()


func stop(f: Node) -> void:
	if playing and _sound==f.sound.get_instance_id(): f.sound.cue(&"show_stop")
	playing = false
	strength = .0


func sing(f: Node) -> void:
	if playing:
		stop(f)
		return
	_sound = f.sound.get_instance_id()
	f.sound.cue(&"harbour_show")
	playing = true
	elapsed = .0
	_played = f.clock
	_next = 0


func knock(t: float, i: int) -> void:
	_touched[i] = t


func launch(f: Node, i: int, origin: Vector3, force: float) -> void:
	_leaps[i].spring(origin,hanging[i].to_global(-U*.109)-global_position,f.clock,force)


func arrive(f: Node, course: RefCounted, i: int) -> void:
	if _born[i]<0.: _born[i] = f.clock
	_when[i] = f.clock
	_source = course._source if i==3 else f._optics.origins[i]
	_time = f.clock
	if not playing: launch(f,i,_source,.42)


func _jump(t: float) -> void:
	var n := 0
	var tails := 0
	for leap in _leaps:
		leap.pose(t)
		if not leap.band.visible: continue
		for i in 4:
			var u := (t-leap.time-.069*i)/1.23
			if u<=.0 or u>=1.: continue
			var forward := (leap.path(u+.001)-leap.path(u)).normalized()
			var side := forward.cross(U).normalized()
			var up := side.cross(forward)
			var size := (.00062+.00037*leap.power if i==0 else .00051-.000031*i)
			size*=smoothstep(.0,.138,u)*(1.-smoothstep(.82,1.,u))
			var facing := Basis(forward,up,side).scaled(Vector3.ONE*size)
			var p := leap.path(u)+.016*sin(PI*u)*(up*cos(i*2.7)+side*sin(i*2.7))*minf(1.,i)
			var instance := Transform3D(facing,p+facing.x*46.)
			if i==0:
				_leaders.set_instance_transform(n,instance)
				n+=1
			else:
				_followers.set_instance_transform(tails,instance)
				tails+=1
	_leaders.visible_instance_count = n
	_followers.visible_instance_count = tails


func _fleet(f: Node, tide: float) -> void:
	var t: float = f.clock
	var n := 0
	for i in _hulls.instance_count:
		var size := (.016+.004*(i%4))*smoothstep(.026*i,.36+.026*i,tide)
		if size<.001: continue
		var x := fposmod(.417*i+t*.067,4.38)-2.19
		var height := HIGH_WATER+.009*sin(x*8.3+t*2.33)
		var p := Vector3(x,height,-1.92-.537*cos(i*1.871))
		var roll := Basis(Z,.09*cos(i+t*1.94))*Basis(U,.19*sin(i*1.48))
		_hulls.set_instance_transform(n,Transform3D(roll.scaled(Vector3.ONE*size),p))
		n+=1
	_hulls.visible_instance_count = n


func _lift(f: Node, course: RefCounted) -> void:
	var count := 0
	for i in 4:
		var dt: float = f.clock-_when[i]
		if dt>1.51: continue
		var start: Vector3 = course._source if i==3 else f._optics.origins[i]
		var finish := hanging[i].position-U*.089
		var ink: Vector3 = SHADES[i]
		for j in PLUME:
			var u := (dt-.038*j)/.938
			if u<0. or u>1.: continue
			var p := start.lerp(finish,u)
			var a := 12.*u+2.31*j
			p += Vector3(.023*cos(a),.114+.019*sin(a),.077)*sin(PI*u)
			var size := (.006+.0023*cos(j))*sin(PI*u)
			_motes.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3.ONE*size),p))
			_motes.set_instance_color(count,Color(ink.x,ink.y,ink.z).lightened(.25+.23*cos(a)))
			count+=1
	_motes.visible_instance_count = count


func _shoal(course: RefCounted, t: float) -> void:
	var red := 0
	var silver := 0
	for i in 20:
		var lane := i%4
		if not course.reached&(1<<lane): continue
		var arc := i/4
		var age := t-_born[lane]
		var born := smoothstep(.08+.16*arc,.56+.16*arc,age)
		if born<=.001: continue
		var a := 1.57*lane-.129*arc+t*(.937+.079*lane)
		var bob := sin(t*3.63-.63*arc+lane*1.31)
		var turn := .682*strength+.07*sin(t*.62)
		var rx := .408+.017*arc
		var rz := .229+.008*arc
		var p := Vector3(rx*cos(a),.127+.021*bob,.021+rz*sin(a))
		p.y+=.112*smoothstep(-.18,.63,-sin(a))+.048*strength*(1.+bob)+.011*arc
		p.y+=.027*sin(2.*a+arc)-.061*smoothstep(.53,.91,sin(a))
		p.z+=.052*turn*sin(a*3.61)
		var size := (.000343+.000043*(4-arc))*born
		var forward := Vector3(-rx*sin(a),.106*cos(t*3.63-.63*arc+lane*1.31),rz*cos(a)).normalized()
		var side := forward.cross(U).normalized()
		var facing := Basis(forward,side.cross(forward),side).scaled(Vector3.ONE*size)
		var transform := Transform3D(facing,p+facing.x*46.)
		if arc==0:
			_red.set_instance_transform(red,transform)
			red+=1
		else:
			_silver.set_instance_transform(silver,transform)
			silver+=1
	_red.visible_instance_count = red
	_silver.visible_instance_count = silver


func pose(f: Node, course: RefCounted, dt: float) -> void:
	f._coast.hide()
	var t: float = f.clock
	if playing:
		elapsed = maxf(elapsed,f.sound.show_time(t-_played))
		if elapsed>=DURATION:
			stop(f)
		else:
			strength = smoothstep(.0,.89,elapsed)*(1.-smoothstep(7.,10.,elapsed))
			while _next<NOTES.size() and elapsed>=NOTES[_next]:
				var lane: int = ORDER[_next]
				knock(t,lane)
				arrive(f,course,lane)
				var from: Vector3 = f.BOWL+U*.13 if lane in [1,2] else f.HARBOUR
				launch(f,lane,from,1.)
				_next+=1
	var amount := .0
	for i in 4:
		var age := t-_touched[i]
		var rise := t-_when[i]
		var pulse := exp(-4.3*age)
		var contact := exp(-6.2*maxf(.0,rise-.72))*smoothstep(.25,.72,rise)
		var lit: bool = course.reached&(1<<i)!=0
		var chosen := float(i==course.active and course.connected[i])
		var glow := .046+.125*chosen+.108*chosen*sin(4.*t)
		_brightness[i] = move_toward(_brightness[i],1. if lit else glow,dt*1.25)
		amount += .25*_brightness[i]
		hanging[i].rotation.z = .048*sin(t*1.72+i*1.13)+.42*sin(8.3*age)*exp(-1.68*age)+.18*sin(8.3*rise)*exp(-1.86*rise)
		_skin[i].set_shader_parameter("flame",_brightness[i])
		_skin[i].set_shader_parameter("pulse",pulse+contact)
		_light[i].set_shader_parameter("opacity",.41*_brightness[i]+.37*pulse+.34*contact)
		_bulbs[i].light_energy = .31*_brightness[i]+.42*pulse+.72*contact
	_drop = exp(-2.28*maxf(.0,t-_time))
	var moon: Vector3 = MOON-(f.lens.position-f.HOME)
	for mat: ShaderMaterial in [_tide,_water,_sky]:
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("moon",moon)
		mat.set_shader_parameter("tide",amount)
		mat.set_shader_parameter("chime",_drop)
	_tide.set_shader_parameter("drop",Vector3(_source.x,_source.z,_drop))
	_tide.set_shader_parameter("lamps",_brightness)
	_coast.set_shader_parameter("clock",t)
	_tower.set_shader_parameter("opacity",.36+.29*amount+.53*strength+.15*cos(t*2.41))
	_tower.set_shader_parameter("clock",t)
	f.sun.light_energy = .242+.15*amount
	f.environment.ambient_light_energy = .33+.085*amount
	f._kitchen.lace.set_shader_parameter("night",.71-.19*strength)
	f._kitchen.glass.set_shader_parameter("dusk",.11)
	f._kitchen.glass.set_shader_parameter("sun",0.)
	f._sail.set_shader_parameter("dusk",.75)
	_fleet(f,amount)
	_lift(f,course)
	_shoal(course,t)
	_jump(t)
