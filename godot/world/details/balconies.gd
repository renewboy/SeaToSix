extends Node3D

const Geometry = preload("res://world/details/surface.gd")
const Garden = preload("res://world/details/bougainvillea.gd")
const Condenser = preload("res://world/details/condenser.gd")
const FINISH := preload("res://world/details/balcony.gdshader")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK

# Building side, bay and floor identify one opening. Offsets are metres along its ledge.
const Plant := Garden.Species
const Pot := Garden.Form
# Offset along the sill, species and vessel. Place tall leaves beside compact rosettes.
const POTS := {
	Vector3i(-1,0,3): [[0.83,Plant.BOUGAINVILLEA,Pot.CLAY], [0.12,Plant.DAISY,Pot.INDIGO]],
	Vector3i(-1,1,2): [[-0.56,Plant.SPIDER,Pot.RIBBED], [0.14,Plant.DAISY,Pot.JADE]],
	Vector3i(-1,1,3): [[-0.63,Plant.DAISY,Pot.INDIGO], [0.14,Plant.ROSETTE,Pot.BASIN]],
	Vector3i(-1,1,4): [[0.23,Plant.CITRUS,Pot.CROCK], [0.85,Plant.SPIDER,Pot.CLAY]],
	Vector3i(-1,2,4): [[-0.66,Plant.SPIDER,Pot.INDIGO]],
	Vector3i(-1,3,2): [[-0.42,Plant.ROSETTE,Pot.BASIN]],
	Vector3i(-1,4,3): [[0.56,Plant.BOUGAINVILLEA,Pot.JADE]],
	Vector3i(-1,5,3): [[-0.45,Plant.SPIDER,Pot.INDIGO], [0.03,Plant.ROSETTE,Pot.BASIN]],
	Vector3i(-1,6,2): [[-0.61,Plant.LILY,Pot.CROCK]],
	Vector3i(-1,7,3): [[0.46,Plant.DAISY,Pot.RIBBED]],
	Vector3i(-1,8,4): [[-0.18,Plant.ROSETTE,Pot.CLAY], [0.28,Plant.DAISY,Pot.INDIGO]],
	Vector3i(-1,9,3): [[-0.81,Plant.BOUGAINVILLEA,Pot.CLAY], [-0.13,Plant.ROSETTE,Pot.BASIN], [0.31,Plant.SPIDER,Pot.INDIGO]],
	Vector3i(-1,10,3): [[-0.42,Plant.DAISY,Pot.JADE]],
	Vector3i(-1,13,3): [[0.05,Plant.SPIDER,Pot.JADE]],
	Vector3i(-1,14,2): [[0.49,Plant.BOUGAINVILLEA,Pot.CROCK], [-0.23,Plant.ROSETTE,Pot.BASIN]],
	Vector3i(1,2,3): [[0.53,Plant.BOUGAINVILLEA,Pot.INDIGO], [-0.29,Plant.LILY,Pot.JADE]],
	Vector3i(1,3,2): [[-0.63,Plant.DAISY,Pot.JADE], [0.11,Plant.ROSETTE,Pot.CLAY]],
	Vector3i(1,4,4): [[0.57,Plant.CITRUS,Pot.RIBBED]],
	Vector3i(1,5,2): [[-0.16,Plant.SPIDER,Pot.CROCK]],
	Vector3i(1,6,3): [[0.54,Plant.LILY,Pot.CLAY]],
	Vector3i(1,8,2): [[-0.41,Plant.DAISY,Pot.RIBBED]],
	Vector3i(1,9,4): [[-0.7,Plant.LILY,Pot.INDIGO], [-0.12,Plant.BOUGAINVILLEA,Pot.CROCK]],
	Vector3i(1,10,3): [[-0.54,Plant.DAISY,Pot.INDIGO], [0.32,Plant.ROSETTE,Pot.BASIN]],
	Vector3i(1,11,3): [[0.47,Plant.DAISY,Pot.CLAY]],
	Vector3i(1,12,2): [[-0.23,Plant.CITRUS,Pot.JADE]],
	Vector3i(1,14,3): [[0.62,Plant.CITRUS,Pot.CLAY], [-0.17,Plant.SPIDER,Pot.RIBBED]],
}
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
	var mounts := {}
	for site in houses.sites:
		var key := Vector3i(site.side,site.bay,site.floor)
		if POTS.has(key):
			_plant(site,key,plants)
		if key in MACHINES and site.kind in ["window","open"]:
			var bank := Vector2i(key.x,Condenser.model_for(key.x,key.y))
			if not mounts.has(bank):
				mounts[bank] = PackedVector3Array()
			mounts[bank].append(site.wall+UNIT_ORIGIN)
	_coating.shader = preload("res://world/details/condenser.gdshader")
	_coating.set_shader_parameter("powder_map",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	for bank in mounts:
		_condenser_bank(bank.x,mounts[bank],bank.y)
	var group := MeshInstance3D.new()
	group.name = "BalconyGarden"
	_surface.shader = FINISH
	_surface.set_shader_parameter("clay",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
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
	var arrangement: Array = POTS[key]
	var offsets := []
	for item in arrangement:
		offsets.append(item[0])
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
	garden.over_rail = site.kind=="balcony"
	garden.rng.seed = 52605 + key.x*718 + key.y*61 + key.z*11
	for i in offsets.size():
		var foot := center+Z*float(offsets[i])
		var r := radius*(1.0 if i == 0 else 0.86)
		var item: Array = arrangement[i]
		garden.pot(foot,normal,r,item[1],item[2],key.y == 0)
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
	var warmth := .5+.5*cos(middle.y*1.47+middle.z)
	var stone := Color("b8b9af").lerp(Color("dfbd95"),warmth)
	_slab(middle+U*.020,.29,length-.042,.044,stone.darkened(.23))
	_slab(middle+U*.057,.338,length,.032,stone)
	return line + U*0.073


# Flat bearing surface with a rounded arris and continuous quarter-round ends.
func _slab(p: Vector3, width: float, length: float, thickness: float, stone: Color) -> void:
	var first := _geo.vertices.size()
	const STEPS := 8
	const CORNER := .027
	const ROUND := .005
	const RING := (STEPS+1)*4
	for layer in 6:
		var angle := [-PI*.5,-PI*.25,0.,0.,PI*.25,PI*.5][layer] as float
		var dy := (-1. if layer<3 else 1.)*(thickness*.5-ROUND)+ROUND*sin(angle)
		for corner in 4:
			var a := (corner+.5)*PI*.5
			var center := p+X*signf(cos(a))*(width*.5-CORNER)+Z*signf(sin(a))*(length*.5-CORNER)
			for j in STEPS+1:
				var q := (corner+float(j)/STEPS)*PI*.5
				var dir := X*cos(q)+Z*sin(q)
				var n := dir*cos(angle)+U*sin(angle)
				var pt := center + dir*(CORNER-ROUND+ROUND*cos(angle)) + U*dy
				_geo.vertex(pt,n,stone)
		var base := first+layer*RING
		for i in RING:
			var b := base+i
			var c := base+(i+1)%RING
			if layer:
				_geo.quad(b-RING,c-RING,c,b)
			if layer == 0 and i>0 and i<RING-1:
				_geo.triangle(base,c,b)
			if layer == 5 and i>0 and i<RING-1:
				_geo.triangle(base,b,c)


func _condenser_bank(side: int, mounts: PackedVector3Array, model: int) -> void:
	var bank := MultiMesh.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.mesh = Condenser.new().bake(side,model)
	bank.instance_count = mounts.size()
	for i in mounts.size():
		bank.set_instance_transform(i,Transform3D(Basis.IDENTITY,mounts[i]))
		var c: Vector3 = mounts[i]-side*X*0.005
		var a := U*0.536
		var b := Z*0.471
		_shade.panel(c-a-b,c-a+b,c+a+b,c+a-b,Color.WHITE)
	var equipment := MultiMeshInstance3D.new()
	equipment.name = ("WestCompressors" if side < 0 else "EastCompressors")+str(model)
	equipment.multimesh = bank
	equipment.material_override = _coating
	add_child(equipment)
