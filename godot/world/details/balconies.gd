extends Node3D

const Geometry = preload("res://world/details/surface.gd")
const Garden = preload("res://world/details/bougainvillea.gd")
const Condenser = preload("res://world/details/condenser.gd")
const FINISH := preload("res://world/details/balcony.gdshader")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK

# Building side, bay and floor identify one opening. Offsets are metres along its ledge.
const POTS := {
	Vector3i(-1,0,3): [0.83,0.12],
	Vector3i(-1,1,2): [-0.56,0.14],
	Vector3i(-1,1,3): [-0.63,0.14],
	Vector3i(-1,1,4): [0.23,0.85],
	Vector3i(-1,2,4): [-0.66],
	Vector3i(-1,3,2): [-0.42],
	Vector3i(-1,4,3): [0.56],
	Vector3i(-1,5,3): [-0.45,0.03],
	Vector3i(-1,6,2): [-0.61],
	Vector3i(-1,7,3): [0.46],
	Vector3i(-1,8,4): [-0.18,0.28],
	Vector3i(-1,9,3): [-0.81,-0.13,0.31],
	Vector3i(-1,10,3): [-0.42],
	Vector3i(-1,13,3): [0.05],
	Vector3i(-1,14,2): [0.49,-0.23],
	Vector3i(1,2,3): [0.53,-0.29],
	Vector3i(1,3,2): [-0.63,0.11],
	Vector3i(1,4,4): [0.57],
	Vector3i(1,5,2): [-0.16],
	Vector3i(1,6,3): [0.54],
	Vector3i(1,8,2): [-0.41],
	Vector3i(1,9,4): [-0.70,-0.12],
	Vector3i(1,10,3): [-0.54,0.32],
	Vector3i(1,11,3): [0.47],
	Vector3i(1,12,2): [-0.23],
	Vector3i(1,14,3): [0.62,-0.17],
}
const BLOSSOM := [Vector3i(-1,0,3),Vector3i(-1,1,3),Vector3i(-1,1,4),Vector3i(1,2,3),
	Vector3i(-1,9,3),Vector3i(1,9,4),Vector3i(1,6,3),Vector3i(-1,4,3),
	Vector3i(-1,14,2),Vector3i(1,14,3)]
const MACHINES := [
	Vector3i(-1,2,3),Vector3i(-1,3,2),Vector3i(-1,5,3),Vector3i(-1,7,4),
	Vector3i(-1,8,2),Vector3i(-1,10,3),Vector3i(-1,11,2),Vector3i(-1,13,4),
	Vector3i(1,3,3),Vector3i(1,4,3),Vector3i(1,5,2),Vector3i(1,6,4),
	Vector3i(1,7,3),Vector3i(1,9,3),Vector3i(1,10,2),Vector3i(1,13,3)]
const UNIT_ORIGIN := Vector3(0.0,1.744,1.526)

var _surface := ShaderMaterial.new()
var _coating := ShaderMaterial.new()
var _geo: Geometry
var _shade: Geometry


func setup(houses: Node3D) -> void:
	_geo = Geometry.new()
	_shade = Geometry.new()
	var plants := Garden.new(_geo)
	var mounts := {-1: PackedVector3Array(), 1: PackedVector3Array()}
	for site in houses.sites:
		var key := Vector3i(site.side,site.bay,site.floor)
		if POTS.has(key):
			_plant(site,key,plants)
		if key in MACHINES and site.kind in ["window","open"]:
			mounts[key.x].append(site.wall+UNIT_ORIGIN)
	_coating.shader = preload("res://world/details/condenser.gdshader")
	for side in mounts:
		_condenser_bank(side,mounts[side])
	var group := MeshInstance3D.new()
	group.name = "BalconyGarden"
	_surface.shader = FINISH
	group.mesh = _geo.bake()
	group.material_override = _surface
	add_child(group)
	var ambient := MeshInstance3D.new()
	ambient.name = "SaucerShadows"
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://world/details/contact.gdshader")
	ambient.mesh = _shade.bake()
	ambient.material_override = shade
	ambient.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ambient)
	_geo = null
	_shade = null


func pose(t: float, wind: float) -> void:
	_surface.set_shader_parameter("weather",Vector2(t,wind))
	_coating.set_shader_parameter("clock",t)


func _plant(site: Dictionary, key: Vector3i, garden: Garden) -> void:
	var normal := -key.x * X
	var offsets: Array = POTS[key]
	var center: Vector3
	var radius: float
	match site.kind:
		"balcony":
			center = _coping(site.rail,normal,key.y == 0,offsets)
			radius = 0.143
		"cage":
			# Behind the bars, on the steel floor which continues the inner sill.
			center = site.rail - normal*0.28
			radius = 0.113
		"window":
			center = site.sill - normal*0.096
			radius = 0.081
		_:
			return
	garden.rng.seed = 52605 + key.x*718 + key.y*61 + key.z*11
	for i in offsets.size():
		var foot := center+Z*float(offsets[i])
		var r := radius*(1.0 if i == 0 else 0.86)
		var large: bool = site.kind == "balcony" and key in BLOSSOM and (i == 0 or key.y == 0)
		garden.pot(foot,normal,r,i != 1,large,key.y == 0)
		var c := foot+U*0.002
		var a := X * minf(r*1.29,0.094 if site.kind == "window" else 0.164)
		var b := Z * (r*1.32)
		_shade.panel(c-a-b,c-a+b,c+a+b,c+a-b,Color.WHITE)


# A continuous stone cap bears directly on the flat top of the concrete balustrade.
func _coping(rail: Vector3, out: Vector3, shallow: bool, offsets: Array) -> Vector3:
	var end: float = offsets.max()
	var start: float = offsets.min()
	var length := end-start+0.44
	var line := rail-out*(0.036 if shallow else 0.073)
	var middle := line+Z*((start+end)*0.5)
	_geo.box(middle+U*0.020,Vector3(0.29,0.044,length-0.042),Color("ac957e"))
	_geo.box(middle+U*0.057,Vector3(0.338,0.032,length),Color("dcc4a6"))
	return line + U*0.073


func _condenser_bank(side: int, mounts: PackedVector3Array) -> void:
	var bank := MultiMesh.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.mesh = Condenser.new().bake(side)
	bank.instance_count = mounts.size()
	for i in mounts.size():
		bank.set_instance_transform(i,Transform3D(Basis.IDENTITY,mounts[i]))
		var c: Vector3 = mounts[i]-side*X*0.005
		var a := U*0.536
		var b := Z*0.471
		_shade.panel(c-a-b,c-a+b,c+a+b,c+a-b,Color.WHITE)
	var equipment := MultiMeshInstance3D.new()
	equipment.name = "WestCompressors" if side < 0 else "EastCompressors"
	equipment.multimesh = bank
	equipment.material_override = _coating
	add_child(equipment)
