extends SceneTree

# From the repository root, run godot --headless --path godot --script "$PWD/tools/inspect_garden.gd".
# Capture transforms during construction: the headless renderer returns identity transforms for MultiMesh.
const Planters := preload("./check_planters.gd")
const UNIT := AABB(Vector3.ONE*-0.5,Vector3.ONE)
const EPS := 0.0005
# Bounds of sway*breeze in balcony.gdshader for every time and wind in [0,1].
const WIND_LOW := Planters.MINIMUM
const WIND_HIGH := Planters.MAXIMUM


class Buildings:
	extends "res://world/architecture/houses.gd"
	var masonry: Array[Transform3D] = []
	var terraces: Array[Transform3D] = []
	var rail_faces := PackedVector3Array()

	func _batch(parts: Array[Transform3D], pigments: PackedColorArray, shape: Mesh,
			surface: Material, glass := false) -> void:
		if parts == _terraces:
			terraces.append_array(parts)
			rail_faces = shape.get_faces()
		else:
			masonry.append_array(parts)
		super._batch(parts,pigments,shape,surface,glass)


class Nursery:
	extends "res://world/details/bougainvillea.gd"
	var items: Array[Dictionary] = []
	var soil: AABB
	var roots := PackedVector3Array()
	var site: Dictionary
	var cap: AABB

	func _vessel(p: Vector3, radius: float, detailed: bool) -> Vector3:
		var first := geo.vertices.size()
		var origin := super._vessel(p,radius,detailed)
		soil = AABB(origin, Vector3.ZERO)
		for i in range(first,geo.vertices.size()):
			if geo.colors[i] == Color("493023"):
				soil = soil.expand(geo.vertices[i])
		return origin

	func _root(a: Vector3, b: Vector3, width: float, tip: float, tint: Color, sway: float) -> void:
		var first := geo.vertices.size()
		super._root(a,b,width,tip,tint,sway)
		# The first five-sided stem ring lies in soil and has zero wind weight.
		for i in 5:
			roots.append(geo.vertices[first+i*2])

	func pot(base: Vector3, out: Vector3, radius: float, plant: int, shape: int, detail: bool) -> void:
		var first := geo.vertices.size()
		roots.clear()
		super.pot(base,out,radius,plant,shape,detail)
		items.append({"site":site,"cap":cap,"base":base,"radius":radius,"soil":soil,
			"plant":plant,"shape":shape,"roots":roots.duplicate(),"first":first,"end":geo.vertices.size()})


class Quay:
	extends "res://world/details/quay.gd"
	var probe: Nursery
	var contacts := {}

	func _populate(nursery: Garden) -> void:
		probe = Nursery.new(nursery.geo)
		probe.site = {"kind":"street","rail":Vector3.UP*WALK}
		super._populate(probe)

	func _parasol(p: Vector3, radius: float, dye: Color) -> void:
		var first := _things.vertices.size()
		super._parasol(p,radius,dye)
		_measure("Canopy %s" % p,first,WALK)

	func _fruit_cart(p: Vector3) -> void:
		var first := _things.vertices.size()
		super._fruit_cart(p)
		_measure("Cart",first,WALK)

	func _cafe_table(p: Vector3) -> void:
		var first := _things.vertices.size()
		super._cafe_table(p)
		_measure("Stools",first,WALK)

	func _bench(p: Vector3) -> void:
		var first := _things.vertices.size()
		super._bench(p)
		_measure("Bench",first,LANE)

	func _bicycle(p: Vector3, heading: Vector3) -> void:
		var first := _things.vertices.size()
		super._bicycle(p,heading)
		_measure("Bicycle",first,LANE)

	func _measure(label: String, first: int, height: float) -> void:
		var low := INF
		var feet := PackedVector3Array()
		for i in range(first,_things.vertices.size()):
			var v := _things.vertices[i]
			low = minf(low,v.y)
			if absf(v.y-height) < 0.0005:
				feet.append(v)
		contacts[label] = {"gap":low-height,"points":feet,"vertices":_things.vertices.slice(first)}


class Fittings:
	extends "res://world/details/balconies.gd"
	var probe: Nursery
	var units: Array[Dictionary] = []

	func _plant(site: Dictionary, key: Vector3i, garden: Garden) -> void:
		if not probe:
			probe = Nursery.new(_geo)
		probe.site = site
		super._plant(site,key,probe)

	func _coping(rail: Vector3, out: Vector3, shallow: bool, offsets: Array) -> Vector3:
		var first := _geo.vertices.size()
		var top := super._coping(rail,out,shallow,offsets)
		probe.cap = AABB(top,Vector3.ZERO)
		for i in range(first,_geo.vertices.size()):
			probe.cap = probe.cap.expand(_geo.vertices[i])
		return top

	func _condenser_bank(side: int, mounts: PackedVector3Array, model: int) -> void:
		super._condenser_bank(side,mounts,model)
		var bank := (get_child(-1) as MultiMeshInstance3D).multimesh
		var vertices: PackedVector3Array = bank.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for origin in mounts:
			units.append({"origin":origin,"side":side,"vertices":vertices})


var houses := Buildings.new()
var details := Fittings.new()
var street := Quay.new()
var faults := PackedStringArray()
var roots := 0
var min_depth := INF
var largest_gap := 0.0


func _initialize() -> void:
	root.add_child(houses)
	root.add_child(details)
	houses.setup()
	details.setup(houses)
	root.add_child(street)
	street.setup()
	var expected := 0
	for row in details.POTS.values():
		expected += row.size()
	var pots: Array[Dictionary] = details.probe.items.duplicate()
	var distribution := {}
	if expected != pots.size() or details.MACHINES.size() != details.units.size():
		faults.append("A requested location could not be built.")
	pots.append_array(street.probe.items)
	for label in street.contacts:
		var gap: float = street.contacts[label].gap
		var vertices: PackedVector3Array = street.contacts[label].vertices
		var region := AABB(vertices[0],Vector3.ZERO)
		for v in vertices:
			region = region.expand(v)
		var nearby := _nearby(region)
		for v in vertices:
			if _solid(v,nearby):
				faults.append("%s intersects a building at %s" % [label,v])
				break
		var expected_feet := {"Cart":6,"Stools":6,"Bicycle":3,"Bench":4}
		if _supports(street.contacts[label].points) < expected_feet.get(label,1):
			faults.append("Missing ground support under %s" % label)
		if absf(gap) > EPS:
			faults.append("%s floor gap %.2f mm" % [label,1000*gap])
		for p: Vector3 in street.contacts[label].points:
			var on_walk := p.x < -2.722 or p.x > 1.632
			if on_walk != (p.y > 0.04):
				faults.append("Contact crosses curb under %s at %s" % [label,p])
				break
	for i in pots.size():
		var p := pots[i]
		distribution[p.site.kind] = distribution.get(p.site.kind,0)+1
		_inspect_pot(p)
		for j in i:
			if p.base.distance_to(pots[j].base) < p.radius + pots[j].radius:
				faults.append("Overlapping pots at %s" % p.base)
	_diversity(pots)
	for unit in details.units:
		_inspect_unit(unit)
	print("Garden | %d pots %s | %d roots | %.2f mm minimum burial | %.4f mm maximum base gap" %
		[pots.size(),distribution,roots,min_depth*1000.0,largest_gap*1000.0])
	print("Condensers | %d units | %d wall brackets | %d rubber feet" %
		[details.units.size(),details.units.size()*2,details.units.size()*4])
	for fault in faults:
		push_error(fault)
	print("Geometry checks | %d failures" % faults.size())
	quit(0 if faults.is_empty() else 1)


# Multiple vertices on one tyre or rubber shoe represent a single contact.
func _supports(points: PackedVector3Array) -> int:
	var remaining := points.duplicate()
	var total := 0
	while not remaining.is_empty():
		var group := [remaining[-1]]
		remaining.remove_at(remaining.size()-1)
		while not group.is_empty():
			var pivot: Vector3 = group.pop_back()
			for j in range(remaining.size()-1,-1,-1):
				if remaining[j].distance_to(pivot) < 0.10:
					group.append(remaining[j])
					remaining.remove_at(j)
		total += 1
	return total


func _nearby(bounds: AABB) -> Array[Transform3D]:
	var local: Array[Transform3D] = []
	for transform in houses.masonry:
		if bounds.intersects(transform*UNIT):
			local.append(transform.affine_inverse())
	return local


func _solid(point: Vector3, inverses: Array[Transform3D]) -> bool:
	for m in inverses:
		if UNIT.has_point(m*point):
			return true
	return false


func _rail_below(p: Vector3) -> bool:
	for terrace in houses.terraces:
		if (terrace.origin-p).length() > 2.5:
			continue
		var from := terrace.affine_inverse() * (p+Vector3.UP*0.01)
		var triangles := houses.rail_faces
		for i in range(0,triangles.size(),3):
			var hit = Geometry3D.segment_intersects_triangle(from,from-Vector3.UP*0.011,
					triangles[i],triangles[i+1],triangles[i+2])
			if hit != null:
				return true
	return false


# Compare the meshes themselves. The pot signature uses its real height relative
# to the radius, so scaling and changing the colour cannot create another shape.
func _diversity(pots: Array[Dictionary]) -> void:
	var profiles := {}
	var stems := {}
	var pairings := {}
	var styles := {}
	var species := {}
	for p in pots:
		var geo := street.probe.geo if p.site.kind == "street" else details.probe.geo
		var high := 0.0
		var tissues := 0
		var petal_points := 0
		for i in range(p.first,p.end):
			var tag := int(geo.response[i].y)
			if tag >= 8:
				high = maxf(high,(geo.vertices[i].y-p.base.y)/p.radius)
				styles[tag] = true
			elif tag > 0:
				tissues |= 1 << tag
				petal_points += int(tag == 6)
		profiles[roundi(high*100.0)] = true
		# Leaf surfaces, corolla topology and root counts separate equal-height crowns.
		stems[Vector3i(tissues,petal_points,p.roots.size())] = true
		pairings[Vector2i(p.plant,p.shape)] = true
		species[p.plant] = true
	var palette := details.Garden.Form.size()
	var varieties := details.Garden.Species.size()
	if profiles.size() < palette or styles.size() < palette:
		faults.append("Missing vessel silhouettes or glaze finishes")
	if species.size() < varieties or stems.size() < varieties:
		faults.append("Missing species or distinct plant geometry")
	if pairings.size() < varieties*2:
		faults.append("Plant and vessel pairings have collapsed")
	print("Diversity | %d vessel profiles | %d finishes | %d species | %d pairings" %
		[profiles.size(),styles.size(),species.size(),pairings.size()])


func _inspect_pot(p: Dictionary) -> void:
	var origin: Vector3 = p.base
	var geo := street.probe.geo if p.site.kind == "street" else details.probe.geo
	faults.append_array(Planters.check_crown(p.site.kind,geo.vertices,geo.response,p.first,p.end))
	var nearby := _nearby(AABB(origin-Vector3.ONE,Vector3.ONE*2.0))
	var mounted: bool = p.site.kind == "balcony"
	var touch := false
	var floor_y: float = p.cap.end.y if mounted else p.site.rail.y
	if mounted and not _rail_below(Vector3(origin.x,p.cap.position.y,origin.z)):
		faults.append("Stone cap clear of railing at %s" % origin)
	for index in range(p.first,p.end):
		var v := geo.vertices[index]
		var uv := geo.response[index]
		if uv.y >= 8.0 and geo.uvs[index].y == 0.0:
			var under := v-Vector3.UP*EPS
			var supported: bool = p.cap.has_point(under) if mounted else _solid(under,nearby)
			largest_gap = maxf(largest_gap,absf(v.y-floor_y))
			if p.site.kind == "street":
				supported = v.x < -2.722 or v.x > 1.632
			if not supported or absf(v.y-floor_y) > EPS:
				faults.append("Saucer unsupported at %s" % v)
				break
			touch = true
		if uv.x > 0.0:
			var box := AABB(v+WIND_LOW*uv.x,(WIND_HIGH-WIND_LOW)*uv.x)
			if mounted and box.intersects(p.cap):
				faults.append("Wind can take a shoot into its ledge at %s" % origin)
				break
			for inv in nearby:
				if UNIT.intersects(inv*box):
					faults.append("Wind can take a shoot into the building at %s" % origin)
					return
	if not touch or p.roots.is_empty():
		faults.append("No foot or roots at %s" % origin)
	roots += p.roots.size()/5
	for root_point: Vector3 in p.roots:
		var soil: AABB = p.soil
		min_depth = minf(min_depth,soil.end.y-root_point.y)
		if not soil.has_point(root_point) or soil.end.y-root_point.y < EPS:
			faults.append("Root outside soil at %s" % root_point)
			break


func _inspect_unit(unit: Dictionary) -> void:
	var pos: Vector3 = unit.origin
	var nearby := _nearby(AABB(pos-Vector3.ONE,Vector3.ONE*2.0))
	var foot_levels := [Vector2(INF,-INF),Vector2(INF,-INF),Vector2(INF,-INF),Vector2(INF,-INF)]
	var mounts := [0,0]
	for v: Vector3 in unit.vertices:
		var depth: float = -unit.side*v.x
		if depth < 0 and absf(absf(v.z)-0.307) < 0.041:
			if _solid(pos+v,nearby):
				mounts[int(v.z>0)] += 1
		elif depth > EPS and _solid(pos+v,nearby):
			faults.append("Unit crosses wall, trim or sash at %s" % (pos+v))
			break
		if v.y > -0.346 and v.y < -0.297 and absf(absf(v.z)-0.307) <= 0.042:
			if absf(depth-0.129) < 0.043 or absf(depth-0.379) < 0.043:
				var i := int(v.z > 0)*2 + int(depth > 0.25)
				foot_levels[i].x = minf(foot_levels[i].x,v.y)
				foot_levels[i].y = maxf(foot_levels[i].y,v.y)
	if mounts.min() < 4:
		faults.append("Mounting plate clear of masonry at %s" % pos)
	for levels: Vector2 in foot_levels:
		if levels.x > -0.3445+EPS or levels.y < -0.299-EPS:
			faults.append("Isolator clear of bracket or shell at %s" % pos)
