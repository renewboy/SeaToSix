extends RefCounted
## All chapters use metre-scale lighting and the same contact pass.
const OCCLUSION := preload("res://world/occlusion.gdshader")
const SURFACE := preload("res://shared/surface.gdshader")
const FINISH := {
	"wood": [preload("res://materials/wood_table_001_diff_1k.jpg"),preload("res://materials/wood_table_001_nor_gl_1k.jpg"),.63,.02,1.04,.16],
	"plaster": [preload("res://materials/white_plaster_rough_01_diff_1k.jpg"),preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"),.86,.0,1.,.29],
	"stone": [preload("res://materials/rock_face_03_diff_1k.jpg"),preload("res://materials/rock_face_03_nor_gl_1k.jpg"),.73,.02,.76,.26],
	"cloth": [preload("res://materials/cotton_jersey_diff_1k.jpg"),preload("res://materials/cotton_jersey_nor_gl_1k.jpg"),.91,.0,3.15,.18],
	"metal": [preload("res://materials/white_plaster_rough_01_diff_1k.jpg"),preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"),.34,.54,1.5,.058],
	"ceramic": [preload("res://materials/white_plaster_rough_01_diff_1k.jpg"),preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"),.24,.06,2.,.035],
	"rubber": [preload("res://materials/white_plaster_rough_01_diff_1k.jpg"),preload("res://materials/white_plaster_rough_01_nor_gl_1k.jpg"),.79,.02,2.4,.093]
}
var _paints := {}


func style(kind: String, dye: Color, seed_value := 0.0) -> ShaderMaterial:
	var key := [kind,dye,seed_value]
	if not _paints.has(key):
		var recipe: Array = FINISH[kind]
		var mat := ShaderMaterial.new()
		mat.shader = SURFACE
		mat.set_shader_parameter("tint",dye)
		mat.set_shader_parameter("pigment",recipe[0])
		mat.set_shader_parameter("grain",recipe[1])
		mat.set_shader_parameter("finish",Vector4(recipe[2],recipe[3],recipe[4],recipe[5]))
		mat.set_shader_parameter("offset",Vector3(.31,.79,.57)*seed_value)
		mat.set_shader_parameter("timber",kind=="wood")
		_paints[key] = mat
	return _paints[key]


static func daylight(parent: Node, sun: DirectionalLight3D) -> Environment:
	var world := WorldEnvironment.new()
	var light := Environment.new()
	light.background_mode = Environment.BG_COLOR
	light.background_color = Color("a4c9fa")
	light.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	light.ambient_light_color = Color("b7d2fa")
	light.ambient_light_energy = 0.68
	world.environment = light
	parent.add_child(world)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 51.0
	sun.light_color = Color("ffdfa8")
	sun.light_energy = 1.2
	sun.shadow_bias = 0.021
	sun.shadow_normal_bias = 0.50
	parent.add_child(sun)
	sun.look_at(Vector3(-0.8,-0.65,0.40))
	return light


static func occlusion(lens: Camera3D, amount := 1.) -> ShaderMaterial:
	var plane := QuadMesh.new()
	plane.size = Vector2(2,2)
	var contact := ShaderMaterial.new()
	contact.shader = OCCLUSION
	contact.set_shader_parameter("mist",amount)
	contact.render_priority = -122
	var pass_node := MeshInstance3D.new()
	pass_node.mesh = plane
	pass_node.material_override = contact
	pass_node.extra_cull_margin = 100.0
	pass_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.add_child(pass_node)
	return contact


static func resolution(px: Vector2i) -> Vector2i:
	var short_side := mini(px.y, floori(px.x * 9.0 / 16.0))
	var cap := 2160 if not OS.has_feature("web") else 1620
	if portable():
		cap = 1080
	return Vector2i(16,9)*clampi(ceili(short_side/9.),100,cap/9)


static func portable() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func fit(view: SubViewport, stage: Sprite2D, extent: Vector2i) -> void:
	var size := extent
	if not portable() and extent.x < 2560:
		var extra := 16 if OS.has_feature("web") else 30
		size = Vector2i(16,9) * mini(160,extent.x/16+extra)
	view.size = size
	view.msaa_3d = Viewport.MSAA_4X if size.x <= 2880 and not portable() else Viewport.MSAA_2X
	stage.scale = Vector2(1600,900)/Vector2(size)
