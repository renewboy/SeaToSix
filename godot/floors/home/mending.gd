extends Node3D
## A pinched needle and a slack strand. The free end crosses the same
## punctures as the red satin stitches drawn on the cotton.
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CORNER := Vector2(.126,.143)
const BODY := Vector2(.176,.143)
const PIECES := 20
var needle: MeshInstance3D
var yarn := MultiMesh.new()
var last_segment := Transform3D.IDENTITY
var tip := Vector3.ZERO
var puncture := Vector3.ZERO


func build() -> void:
	var silver := Craft.new()
	var steel := Color("e7dbb0")
	silver.rod(-X*.029,X*.038,.0019,steel,16,.0014)
	silver.rod(-X*.029,-X*.048,.0019,steel,16,.00006)
	silver.ring(X*.042,Z,.0039,.00133,steel,TAU,0,24)
	var polish := StandardMaterial3D.new()
	polish.albedo_color = steel
	polish.roughness = .23
	polish.metallic = .48
	polish.emission_enabled = true
	polish.emission = Color("9f907e")
	needle = MeshInstance3D.new()
	needle.mesh = silver.bake()
	needle.material_override = polish
	add_child(needle)
	var twist := CylinderMesh.new()
	twist.radial_segments = 9
	twist.rings = 1
	twist.height = 1.
	twist.top_radius = .0024
	twist.bottom_radius = .0024
	var dye := StandardMaterial3D.new()
	dye.albedo_color = Color("cb2c16")
	dye.roughness = .68
	dye.emission_enabled = true
	dye.emission = Color("a01a0e")
	twist.material = dye
	yarn.mesh = twist
	yarn.transform_format = MultiMesh.TRANSFORM_3D
	yarn.instance_count = PIECES
	var skein := MultiMeshInstance3D.new()
	skein.multimesh = yarn
	add_child(skein)
	hide()


func pose(stage: Node, strength: float, stitch: float, pull: float) -> void:
	visible = strength>.01
	if not visible:
		return
	var corner: Vector3 = stage.draped
	var pierce := CORNER+Vector2(.033*stitch,.023*(1.-stitch))
	puncture = stage.cloth_at(pierce)
	var axis := (puncture-corner+Vector3(0,-.162+.061*pull,.031)).normalized()
	var front := Z.slide(axis).normalized()
	needle.transform = Transform3D(Basis(axis,front.cross(axis),front).scaled(Vector3.ONE*strength),corner)
	tip = needle.transform*(X*.042)
	var previous := tip
	var fall := Vector3(.018,-.112+.077*pull,.068-.047*pull)
	for i in PIECES:
		var u := (i+1.)/PIECES
		var p := tip.lerp(puncture,u)+fall*sin(u*PI)
		p.x += .034*(1.-pull)*sin(TAU*u)
		var dy := (p-previous).normalized()
		var dx := dy.cross(Z).normalized()
		var basis_thread := Basis(dx*strength,(p-previous)*1.07,dx.cross(dy)*strength)
		last_segment = Transform3D(basis_thread,(p+previous)*.5)
		yarn.set_instance_transform(i,last_segment)
		previous = p
