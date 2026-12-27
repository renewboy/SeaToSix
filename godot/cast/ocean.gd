extends Node2D
## Pose a humpback from its nose and three minnows from their screen-space centres.

const HUMPBACK := preload("res://cast/humpback.res")
const SKIN := preload("res://cast/skin.gdshader")
const PIGMENT := preload("res://cast/grain.res")
const STAGE := Vector2i(1540, 980)
const SCALE := 1.4
const SHOAL := preload("res://cast/shoal.gd")

var _stage: SubViewport
var _whale: Sprite2D
var _density := 1.0
var _separate := false
var _skin: ShaderMaterial
var _fish: Node2D
var _mother: MeshInstance3D
var calves: Array[MeshInstance3D] = []
const RESTS := [
	Vector3(-642.,95.,164.),Vector3(-353.,136.,-207.),Vector3(-64.,93.,167.),
	Vector3(-646.,-121.,-226.),Vector3(-162.,-112.,197.)
]
const LENGTHS := [.263,.204,.224,.233,.314]


func setup() -> void:
	_stage = SubViewport.new()
	_stage.size = STAGE
	_stage.transparent_bg = true
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_2X
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stage)

	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = STAGE.y / SCALE
	lens.position = Vector3(-500, 0, 850)
	lens.far = 1500
	_stage.add_child(lens)
	lens.current = true

	_skin = ShaderMaterial.new()
	_skin.shader = SKIN
	_skin.set_shader_parameter("pigment", PIGMENT)
	var animal := MeshInstance3D.new()
	animal.mesh = HUMPBACK
	animal.material_override = _skin
	animal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animal.custom_aabb = AABB(Vector3(-1080, -350, -340), Vector3(1100, 700, 680))
	_stage.add_child(animal)
	_mother = animal

	var composite := CanvasItemMaterial.new()
	composite.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_whale = Sprite2D.new()
	_whale.material = composite
	_whale.texture = _stage.get_texture()
	_whale.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_whale.centered = false
	_whale.offset = Vector2(-1050, -350) * SCALE
	_whale.hide()
	add_child(_whale)
	_fish = SHOAL.new()
	add_child(_fish)


func resize(density: float) -> void:
	_density = clampf(density,1.0,1.82)
	_stage.size = Vector2i(Vector2(STAGE) * _density)
	_whale.offset = Vector2(-1050, -350) * (SCALE*_density)


func pose(t: float, nose: Vector2, length_px: float, rise: float,
		presence: float, fish: Array, blink: float) -> void:
	var active := presence > 0.001 and length_px > 0.0
	_whale.visible = active and not _separate
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	if active:
		_whale.position = nose
		_whale.scale = Vector2.ONE * (length_px / (1000.0 * SCALE * _density))
		# A viewport texture stores premultiplied colour, including MSAA edges.
		var alpha := clampf(presence, 0.0, 1.0)
		_whale.self_modulate = Color(alpha, alpha, alpha, alpha)
		_skin.set_shader_parameter("clock", t)
		_skin.set_shader_parameter("rise", clampf(rise, -1.0, 1.0))
		var tick := fposmod(t + 1.6, 10.2)
		var natural := smoothstep(0.0, 0.16, tick) * (1.0 - smoothstep(0.2, 0.52, tick))
		_skin.set_shader_parameter("blink", maxf(blink, natural))
	_fish.pose(t, fish)



func arch_whale(bend: float) -> void:
	_skin.set_shader_parameter("spine_arc",bend)


func gather() -> void:
	# Share the existing orthographic projection and skinned mesh. The
	# calves can cross in depth without another render target or cloth pass.
	if calves.is_empty():
		for i in RESTS.size():
			var calf := MeshInstance3D.new()
			calf.mesh = HUMPBACK
			calf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			calf.custom_aabb = _mother.custom_aabb
			var dye := _skin.duplicate() as ShaderMaterial
			dye.set_shader_parameter("opal",.34+.13*i)
			calf.material_override = dye
			_stage.add_child(calf)
			calves.append(calf)
	for calf in calves:
		calf.show()


func scatter() -> void:
	_mother.transform = Transform3D.IDENTITY
	for calf in calves:
		calf.hide()


# The crown at x = -213 on the shared mesh is forward of the tail
# deformation. Follow its breathing and bend in the same units as skin.
func spout(index: int) -> Vector2:
	var body := _mother if index==5 else calves[index]
	var pigment := body.material_override as ShaderMaterial
	var t: float = pigment.get_shader_parameter("clock")
	var rise: float = pigment.get_shader_parameter("rise")
	var arch: float = pigment.get_shader_parameter("spine_arc")
	var y := 20.70119
	y += (sin(t*.94-.426)+.15*sin(t*1.88))*(3.+.032*(y+45.))
	y += 213.*rise*.13+arch*82.*sin(PI*.213)
	var p: Vector3 = body.transform*Vector3(-213.,y-3.,0.)
	return _whale.position+Vector2(p.x,-p.y)*(_whale.scale.x*SCALE*_density)


# Keep the vent inside the projected water when the player lifts a hem.
# The two rows swim along opposite sides of the moving cloth.
func follow_linen(sheets: Array) -> void:
	var scale_px := _whale.scale.x*SCALE*_density
	for i in calves.size():
		var upper := i<3
		var sheet: Node3D = sheets[i if upper else (i-3)*2]
		var vent := spout(i)
		var edge := 0. if upper else 1.
		var left: Vector2 = sheet.point(Vector2(0.,edge))
		var right: Vector2 = sheet.point(Vector2(1.,edge))
		var u := clampf(inverse_lerp(left.x,right.x,vent.x),.0,1.)
		var border: Vector2 = sheet.point(Vector2(u,edge))
		var depth := vent.y-border.y if upper else border.y-vent.y
		var rest := 36. if upper else 54.
		var clearance := rest-depth
		# Ease through the last few centimetres to avoid a hard stop.
		var drift := clearance if clearance>14. else pow(maxf(.0,clearance+14.),2.)/56.
		calves[i].position.y += drift*(-1. if upper else 1.)/scale_px


func school(t: float, origin: float, wave_age: float, cast: Vector2, tow: Vector2) -> void:
	var beat := sin(t*1.05)
	var lift := sin(PI*clampf(wave_age/2.48,0.,1.))
	var up := -cast.y*lift
	_mother.position = Vector3(-142.+41.*beat+27.*tow.x,-6.+14.*sin(t*1.32)+33.*up-26.*tow.y,0.)
	_mother.basis = Basis(Vector3.BACK,.053*beat+.19*up-.12*tow.y).scaled(Vector3.ONE*.698)
	for i in calves.size():
		var calf := calves[i]
		var home: Vector3 = RESTS[i]
		var delay := absf(origin-(1406.+home.x*1.24))/1380.
		var age := maxf(.0,wave_age-delay)
		var arc := sin(PI*clampf(age/(1.64+i*.13),0.,1.))
		var breath := t*(1.26+.136*i)+i*1.571
		var interest := 1.-smoothstep(.0,.49,delay)
		var motion := tow*interest+cast*arc
		var speed := .86+.36*motion.length()
		var offset := Vector3(30.*sin(breath)+motion.x*48.,14.*sin(breath*1.1)-72.*motion.y,23.*cos(breath*.73))
		calf.position = home+offset
		var tilt := .12*sin(breath*1.19)-motion.y*.28+.19*sin(PI*arc)
		var roll := Basis(Vector3.RIGHT,.18*cos(breath+.75))
		calf.basis = (Basis(Vector3.BACK,tilt)*roll).scaled(Vector3.ONE*(LENGTHS[i]+.021*arc))
		var dye := calf.material_override as ShaderMaterial
		dye.set_shader_parameter("clock",breath+age*speed*.21)
		dye.set_shader_parameter("rise",tilt*1.76)
		dye.set_shader_parameter("spine_arc",.38*beat-.94*motion.y)
		dye.set_shader_parameter("blink",smoothstep(.8,1.,arc))


# A fabric receiving the two projections separately can diffuse only the
# whale at a hem. The shoal stays in the canvas at its original resolution.
func separate_whale() -> Texture2D:
	_separate = true
	_whale.hide()
	return _stage.get_texture()


func whale_bounds() -> Vector4:
	var corner := _whale.position+_whale.offset*_whale.scale
	var extent := Vector2(_stage.size)*_whale.scale
	return Vector4(corner.x,corner.y,extent.x,extent.y)


func copy_projection(target: Sprite2D) -> void:
	# Draw the very same viewport at the cloth's optical scale during a breach.
	target.texture = _whale.texture
	target.centered = false
	target.offset = _whale.offset
	target.position = _whale.position
	target.scale = _whale.scale
