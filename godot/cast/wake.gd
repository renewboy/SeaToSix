extends Node2D
## Surface spray, a glimpse of the animal beyond the cloth and falling bracts.
const Batch := preload("res://world/details/surface.gd")
var whale := Sprite2D.new()
var skin := ShaderMaterial.new()
var petals: Array[MeshInstance3D] = []
var chime: Node3D
var strike := AudioStreamPlayer.new()
var clock := -1.0
var leap := false
var energy := 0.0
var _rang := false
var _height := 0.
var _reach := 0.


func setup(facade: Node3D) -> void:
	skin.shader=preload("res://cast/surface.gdshader")
	whale.material=skin
	whale.z_index=-1
	add_child(whale)
	for prop in facade.get_children():
		if prop.has_method("ring"):
			chime=prop
			break
	# A short decaying impact in four hollow bamboo tubes.
	var samples := PackedByteArray()
	var click := AudioStreamWAV.new()
	click.format = AudioStreamWAV.FORMAT_16_BITS
	click.mix_rate = 24000
	samples.resize(2*click.mix_rate)
	for j in click.mix_rate:
		var t := float(j)/click.mix_rate
		var air := 0.0
		for k in 4:
			var x: float = t - [0.0,.063,.192,.411][k]
			if x>0:
				var phase := x*TAU*(932.0+float(k)*156.0)
				air += (sin(phase)+.38*sin(phase*2.73))*(1.-exp(-x*720.))*exp(-x*10.5)
		samples.encode_s16(j*2,int(12000*air))
	click.data=samples
	strike.stream=click
	strike.volume_db=-8.
	add_child(strike)
	var leaf := Batch.new()
	for i in 10:
		var u := float(i)/9.
		var width := pow(maxf(0.0,sin(PI*u)),.53)*(.33+.41*u)
		for j in range(-1,2):
			var pos := Vector3(j*width,u*2.-1.,u*u*.52+absf(j)*width*.37)
			leaf.vertex(pos,Vector3(-j*.26,-u*.51,1.).normalized(),Color.WHITE)
		if i:
			var n := i*3
			leaf.quad(n-3,n,n+1,n-2)
			leaf.quad(n-2,n+1,n+2,n-1)
	var mesh := leaf.bake()
	for i in 31:
		var petal := MeshInstance3D.new()
		var dye := StandardMaterial3D.new()
		dye.cull_mode=BaseMaterial3D.CULL_DISABLED
		dye.albedo_color=[Color("f6506a"),Color("ea3260"),Color("ffa184")][i%3]
		dye.emission_enabled=true
		dye.emission=dye.albedo_color*.76
		dye.roughness=.81
		petal.mesh=mesh
		petal.material_override=dye
		petal.visible=false
		get_parent().add_child(petal)
		petals.append(petal)
	visible=false


func pose(t: float, rise: bool, force: float, ocean: Node2D, height: float, aim: float) -> void:
	if t<0. and clock<0.:
		return
	clock=t
	_height = height
	_reach = aim
	whale.visible = rise
	leap=rise
	energy=force
	visible = t>=0.
	var kicker := 0.0
	if leap and visible:
		kicker = smoothstep(.25,.83,t)*(1.-smoothstep(1.1,3.6,t))
		if t >= .61 and not _rang:
			strike.play()
			_rang = true
	if not visible:
		_rang=false
	if chime:
		chime.ring(t,kicker)
	for i in petals.size():
		var u := (t-.49-fposmod(i*.278,1.37))/(2.26+.57*sin(i*7.73))
		var petal := petals[i]
		petal.visible=leap and u>0 and u<1
		if petal.visible:
			var x := 91.0+58.0*sin(i*2.27)+u*(385.+364.*sin(i*4.29))+167.*sin(PI*u)
			var y := 317.+86.*sin(i*7.1)-357.*sin(PI*u)+531.*u*u
			petal.position=Vector3(.01*x,-.01*y,3.85+.21*sin(i))
			petal.rotation=Vector3(u*9+i*.11,sin(12*u+i*7.5),u*12.7+i*4.34)
			petal.scale=Vector3.ONE*(.062+.043*sin(i*6.88))*smoothstep(0.,.13,u)*(1.-smoothstep(.78,1.,u))
	if visible:
		var frame := Vector2(get_viewport().size)
		var density := float(ocean.get_viewport().size.x)/1600.
		scale = Vector2.ONE*density
		position = .5*(frame-Vector2(1600.,900.)*density)
		skin.set_shader_parameter("stage_height",frame.y/density)
		ocean.copy_projection(whale)
		skin.set_shader_parameter("weight",force*(.94 if leap else .69))
		skin.set_shader_parameter("leap",leap)
		queue_redraw()


func _arc(c: Vector2, size: Vector2, start: float, stop: float, tint: Color, width: float) -> void:
	var line := PackedVector2Array()
	for i in 81:
		var angle := lerpf(start,stop,i/80.0)
		line.append(c+Vector2(cos(angle),sin(angle))*size)
	draw_polyline(line,tint,width,true)


func _draw() -> void:
	var t := clock
	var tint := Color("cbfcff")
	if leap:
		var ring := fposmod(maxf(0,t-.52),.53)/.53
		if t>.52 and t<2.8:
			_arc(Vector2(174,78),Vector2.ONE*(13.+47.*ring),.17,2.93,Color(1,.9,.57,.83*(1.-ring)),2.3)
		var c := Vector2(863.+116.*_reach,339)
		for i in 4:
			var span := Vector2(531.+i*15,134.+159.*_height+i*5)
			var end := PI*lerpf(1.05,1.998,smoothstep(.43,2.62,t))
			var start := minf(end,PI*lerpf(1.02,1.99,smoothstep(1.68,3.75,t)))
			tint.a=energy*(.47-.07*i)
			_arc(c,span,start,end,tint,1.55+i*.51)
		for i in 195:
			var u := (t-fposmod(i*.1557,2.09)-.157)/1.39
			if u<0 or u>1:
				continue
			var h := (68.+122.*(.5+.5*sin(i*2.7)))*(.49+.65*_height)
			var x := 475.+fposmod(i*371.33,845.)+u*(79.+95.*sin(i*1.8))
			var y := 232.+33.*cos(i*7.5)-h*sin(u*PI)+107.*u*u
			tint.a=sin(PI*u)*energy*.83
			draw_circle(Vector2(x,y),1.97+1.55*sin(i*5.19),tint,true,-1.,true)
	else:
		for j in 4:
			var u := (t-.31-.39*j)/2.24
			if u<0 or u>1:
				continue
			var c := Vector2(908.-38.*j,631.+j*18.)
			var large := Vector2(128.+412.*u,24.+97.*u)
			for k in 3:
				tint.a=.71*energy*sin(u*PI)*(1.-.27*k)
				_arc(c,large-Vector2(16,5)*k,-.16+k*.24,3.82+.38*k,tint,1.9-.27*k)
		for i in 116:
			var u := (t-fposmod(i*1.71,2.44)-.23)/1.63
			if u<0 or u>1:
				continue
			var pos := Vector2(361.+fposmod(i*112.3,956.)+19.*sin(i+u*7.),661.+68.*sin(i*3.54)-u*209.)
			tint.a=.77*energy*sin(PI*u)
			draw_arc(pos,1.41+4.6*absf(sin(i)),.21,5.31,13,tint,1.15,true)
