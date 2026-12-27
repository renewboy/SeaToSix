extends RefCounted
## Orthographic light maps follow the bevels, petals and thread. The alpha
## outside their silhouettes is the Cycles shadow catcher on the desk.
const SPRIG := preload("res://ui/quilt/bract.glb")
const SPOOL := preload("res://ui/quilt/spool.glb")
const BLOOMS := preload("res://ui/quilt/bract.webp")
const THREAD := preload("res://ui/quilt/spool.webp")
const LIGHT := preload("res://ui/quilt/desk.gdshader")
const WINDOW := preload("res://ui/quilt/light.webp")
const FLORAL := Rect2(-202,-224,320,448)
const WORKBOX := Rect2(-190,-134,320,320)


static func mount(parent: Node3D, model: PackedScene, tex: Texture2D) -> ShaderMaterial:
	var body := model.instantiate()
	parent.add_child(body)
	var material := ShaderMaterial.new()
	material.shader = LIGHT
	material.set_shader_parameter("finish",tex)
	material.set_shader_parameter("window_light",WINDOW)
	var mesh: MeshInstance3D = body if body is MeshInstance3D else body.find_children("*","MeshInstance3D",true,false)[0]
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return material


static func bounds(anchor: Vector2, region: Rect2, factor: float) -> Vector4:
	var top := anchor+region.position*factor
	return Vector4(top.x,top.y,region.size.x*factor,region.size.y*factor)
