extends Node3D
## The distance between a boat and its horizon shrinks to the span of a hand.
## These coordinates share the table's axes and the surface of the enamel basin.
const Coast := preload("res://world/horizon/coast.gd")
const Birds := preload("res://world/horizon/birds.gd")
const VAPOUR := preload("res://floors/supper/thunderheads.gdshader")
const Ware := preload("res://floors/supper/service.gd")
const AIR := preload("res://floors/supper/sunset.gdshader")
const SEA := preload("res://floors/supper/estuary.gdshader")
const EYE := Vector3(.184,.101,.079)
const AIM := Vector3(.184,.118,-.312)
const SUN := Vector3(.213,.126,-.294)
const BOAT := Vector3(.117,.084,-.111)
const ARRIVAL := Vector3(.209,.084,-.213)
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var air := ShaderMaterial.new()
var plain := MeshInstance3D.new()
var sea := ShaderMaterial.new()
var bluff := Node3D.new()
var _flock := Birds.new()
var _cloud := ShaderMaterial.new()
var _dusk := ShaderMaterial.new()
var _lantern := MeshInstance3D.new()
var school := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
var signal_at := -8.
var banking := -8.


func swell(p: Vector3, t: float) -> float:
	# Primary trains shared with the projected water grid.
	return .00061*(sin(125.*p.z+39.*p.x-t*2.8)+.39*sin(203.*p.z-77.*p.x+t*3.5))


func beacon() -> Vector3:
	return _lantern.global_position


func build(f: Node) -> void:
	var sky := SphereMesh.new()
	sky.radius = 2.4
	sky.height = 4.8
	var dome := MeshInstance3D.new()
	dome.mesh = sky
	air.shader = AIR
	air.render_priority = -53
	air.set_shader_parameter("field",Coast._field)
	f._gold.set_shader_parameter("field",Coast._field)
	dome.material_override = air
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	var inlet := PlaneMesh.new()
	inlet.size = Vector2(1.94,1.51)
	inlet.subdivide_width = 147
	inlet.subdivide_depth = 159
	plain.mesh = inlet
	plain.position = Vector3(.185,.084,-.60)
	sea.shader = SEA
	sea.render_priority = -46
	sea.set_shader_parameter("waves",f.SPECTRUM)
	plain.material_override = sea
	plain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plain)
	await f.next_frame()
	add_child(bluff)
	await _shore(f)
	add_child(_flock)
	_flock.setup()
	_flock.custom_aabb = AABB(Vector3(-.39,-.18,-.4),Vector3(1.,.64,.57))
	for i in _flock.multimesh.instance_count:
		var warmth := Color("473047").lerp(Color("7e4951"),.33+.19*sin(i))
		_flock.multimesh.set_instance_color(i,warmth)
		_flock.multimesh.set_instance_custom_data(i,Color(1.43*i,8.73+1.36*cos(i),0.,1.))
	_clouds()


func _shore(f: Node) -> void:
	var stone := Ware.Clay.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 749
	for j in 5:
		await f.next_frame()
		var sign_x := -1. if j%2 else 1.
		var prev: Array[Vector3] = []
		var land := Color("32263e").lerp(Color("a45362"),j*.155)
		for i in 175:
			var u := i/174.
			var q := u+.17*j
			var offset := (.038+.026*j+u*.57+1.18*pow(u,8))*sign_x
			var tall := .142*pow(u,1.4)*(.64+.16*sin(q*10.)+.16*cos(q*19.3))
			var peak := tall+.0021*sin(q*96.)+.0017*cos(q*121.)+.0007*sin(q*352.)
			var top := Vector3(.24+offset,.084+peak,-.816-.115*j+.018*sin(q*22.))
			var row: Array[Vector3] = []
			for k in 9:
				var v := k/8.
				var pitch := .34*pow(v,.68)+.51*v*v
				var ledge := top+Z*v*(.086+.024*sin(q*12.))
				ledge.y = .084+peak*(1.-pitch)+.0021*sin(q*105.+2.13*k)*sin(v*PI)
				if k==8: ledge.y = .031
				row.append(ledge)
				if k and i:
					stone.panel(prev[k-1],prev[k],row[k],row[k-1],land.lightened(.031*sin(q*37.+k*.12)))
			prev=row
			if u>.16 and u<.86 and rng.randf()<.64:
				var crown := rng.randf_range(.0014,.0057)*(1.-.12*j)
				var plant := top+U*(crown*.47)
				var shade := land.darkened(.1)
				stone.rod(top-U*.001,plant,crown*.8,shade,8,crown,true)
				stone.rod(plant,plant+U*.48*crown,crown,shade,8,crown*.57,true)
			if j<3 and i>28 and i<120 and i%3==0:
				var hut := row[7]
				var extent := rng.randf_range(.0028,.0061)
				var painted := land.lightened(.053)
				stone.box(hut,Vector3(extent*1.7,extent*1.5,extent),painted)
				var ridge := hut+U*extent
				for side in [-1.,1.]:
					var lip: Vector3 = hut+Vector3(extent*side,.64*extent,0.)
					stone.panel(ridge-Z*extent*.61,ridge+Z*extent*.61,lip+Z*extent*.61,lip-Z*extent*.61,land)
				if i%4!=0:
					stone.box(hut+Vector3(.001,.001,extent*.51),Vector3(.0014,.0015,.00042),Color("ffbe77"))
	var tower := Vector3(-.106,.090,-.647)
	var dark := Color("302538")
	var gold := Color("ffd294")
	for i in 32:
		var corner := tower+Vector3(.026-i*.009,-.006,.009*sin(i*.69))
		stone.rod(corner-U*.011,corner+U*rng.randf_range(.005,.012),.013,dark,8,.006,true)
	Ware.turn(stone,[0.,0.,.0091,0.,.0058,.041,.009,.043,.009,.047,.006,.047,.006,.057,0.,.063],dark,tower,44)
	for y in [.014,.031,.044]:
		stone.ring(tower+U*y,U,.008,.0007,Color("874849"),TAU,.0,36)
	stone.disk(tower+U*.048,U,.0063,.0053,gold,24)
	for i in 8:
		var stem := tower+U*.045+X.rotated(U,i*PI*.25)*.008
		stone.rod(stem,stem+U*.009,.00034,dark)
	stone.ring(tower+U*.054,U,.008,.00048,dark,TAU,.0,32)
	stone.rod(tower+U*.063,tower+U*.072,.00051,dark,10)
	_dusk.shader = preload("res://floors/supper/promontory.gdshader")
	_dusk.set_shader_parameter("rock",preload("res://materials/rock_face_03_diff_1k.jpg"))
	_dusk.set_shader_parameter("field",Coast._field)
	Ware.part(bluff,stone,_dusk).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://floors/supper/flare.gdshader")
	glow.set_shader_parameter("size",.052)
	glow.set_shader_parameter("core",.45)
	_lantern.mesh = QuadMesh.new()
	_lantern.position = tower+Vector3(.004,.051,.009)
	_lantern.material_override = glow
	_lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bluff.add_child(_lantern)


func _clouds() -> void:
	# Centres and spans are angles on the bay. Near banks drift in front
	# of the disk, while the cell towers frame it from either side.
	var banks := [
		Vector4(-.427,.24,.434,.226),Vector4(-.269,.195,.39,.136),
		Vector4(-.492,.119,.39,.18),Vector4(.463,.148,.487,.225),
		Vector4(.313,.091,.326,.066),Vector4(.612,.293,.36,.176),
		Vector4(-.678,.219,.47,.194),Vector4(-.068,.322,.424,.077),
		Vector4(-.143,.046,.34,.059),Vector4(.274,.069,.26,.063),
		Vector4(-.013,.108,.263,.034),Vector4(.160,.183,.301,.028)]
	var cells := MultiMesh.new()
	cells.transform_format = MultiMesh.TRANSFORM_3D
	cells.use_custom_data = true
	cells.mesh = BoxMesh.new()
	cells.instance_count = banks.size()
	for i in banks.size():
		var bank: Vector4 = banks[i]
		var z := .82-.039*i if i<8 else .333-.015*(i-8)
		var center := EYE+Vector3(bank.x,bank.y,-1.)*z
		var volume := Vector3(bank.z,bank.w,.89*bank.w)*z
		cells.set_instance_transform(i,Transform3D(Basis.from_scale(volume),center))
		var weight := .92 if i<7 else (.46 if i<10 else .46)
		cells.set_instance_custom_data(i,Color(.047+.0814*i,weight,smoothstep(6.,10.,i),1.))
	var vapor := MultiMeshInstance3D.new()
	vapor.multimesh = cells
	_cloud.shader = VAPOUR
	_cloud.render_priority = -49
	_cloud.set_shader_parameter("noise_field",Coast._turbulence)
	_cloud.set_shader_parameter("origin",global_position)
	vapor.material_override = _cloud
	vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vapor)


func pose(t: float, disk: Vector3, ship: Vector3, reveal: float, strength: float, elapsed: float) -> void:
	visible = reveal<1.
	if not visible: return
	for surface in [air,sea,_cloud]:
		surface.set_shader_parameter("clock",t)
		surface.set_shader_parameter("disk",disk)
		surface.set_shader_parameter("wash",1.-reveal)
	_dusk.set_shader_parameter("clock",t)
	_dusk.set_shader_parameter("disk",disk)
	_lantern.material_override.set_shader_parameter("clock",t)
	var signal_age := maxf(.0,t-signal_at)
	var pulse := maxf(.0,sin(signal_age*12.))*exp(-signal_age*1.56)
	_lantern.material_override.set_shader_parameter("size",.052+.137*pulse)
	_lantern.material_override.set_shader_parameter("opacity",.77+.38*cos(t*3.3)+.72*pulse)
	sea.set_shader_parameter("hull",Vector2(ship.x,ship.z))
	sea.set_shader_parameter("height",strength)
	sea.set_shader_parameter("shoal",school)
	plain.position.y = .084+.006*smoothstep(.0,.17,reveal)
	bluff.position.y = -.18*reveal
	_flock.material_override.set_shader_parameter("clock",t)
	_flock.material_override.set_shader_parameter("wind",.24)
	for i in _flock.multimesh.instance_count:
		var far := i>4
		var depth := (.29 if far else .214)+.019*sin(1.76*i)
		var spin := 1.24*i
		var heading := -1. if far else 1.
		var timing := fposmod(elapsed*(.021 if far else .038)+(.742 if far else .281),1.)
		var lateral := (timing-.5)*heading*1.86+.021*cos(spin)+.064*float(i%5)
		var altitude := (.211 if far else .128)+.031*sin(2.17*i)+.009*cos(.64*t+spin)
		var track := EYE+Vector3(lateral,altitude,-1.)*depth
		var bank_age := maxf(.0,t-banking-.053*i)
		var swoop := sin(PI*clampf(bank_age/1.92,.0,1.))
		track.y += .011*swoop*signf(sin(spin+.27))
		var bank := .24*sin(1.12*t+spin)+swoop*.61
		var yaw := -1.47+heading*(.39+.31*cos(elapsed*.34+spin))
		var attitude := Basis.from_euler(Vector3(bank,yaw,.124*sin(t+spin)))
		var span := depth*(.024+.006*sin(spin))*(.57 if far else 1.)*(1.-.999*reveal)
		_flock.multimesh.set_instance_transform(i,Transform3D(attitude.scaled(Vector3.ONE*span),track))
