extends SceneTree
## Check the generated geometry in the local frames used by the wind and the downpipes.
const Houses = preload("res://world/architecture/houses.gd")
const Garden = preload("res://world/details/balconies.gd")

class Lines:
	extends "res://world/near_line.gd"
	var patterns: Array[Dictionary] = []
	var points := PackedVector3Array()
	var spans: Array[AABB] = []
	var pins := PackedVector3Array()
	var number := 0

	func _line(a: Vector3, b: Vector3, sag: float, hero: bool, cord := STRAW) -> void:
		super._line(a,b,sag,hero,cord)
		number += 1

	func _pin(q: float) -> void:
		pins.append(_along(q))
		super._pin(q)

	func _bolt(p: Vector3, sign_x: float) -> void:
		var from := _fittings.vertices.size()
		super._bolt(p,sign_x)
		points.append((_fittings.vertices[from]+_fittings.vertices[from+2])*.5-Vector3.BACK*.0475)
		var region := AABB(p,Vector3.ZERO)
		for i in range(from,_fittings.vertices.size()):
			region = region.expand(_fittings.vertices[i])
		spans.append(region)

	func _garment(q: float, width: float, height: float, cut: int, color: Color) -> void:
		var verts := _fabric.vertices.size()
		super._garment(q,width,height,cut,color)
		var tx := (_span*Vector3(1,0,1)).normalized()
		var low := INF
		var high := -INF
		var closest := [INF,INF]
		for i in range(verts,_fabric.vertices.size()):
			var position := _fabric.vertices[i]
			var along := (position-_start).dot(tx)
			# Restore the compressed axis used by the shader. Bound the residual
			# lateral displacement for all combinations of wave time and gust.
			var sx := roundf(_fabric.colors[i].a*255.0)/127.5-1.0
			var ax := Vector3(sx,0,sqrt(maxf(0.0,1.0-sx*sx)))
			var error := absf(tx.dot(ax))*(0.27*_fabric.response[i].x+0.042)
			low = minf(low,along-error)
			high = maxf(high,along+error)
			for j in 2:
				closest[j] = minf(closest[j],position.distance_to(pins[-2+j]))
		patterns.append({"line":number,"min":low,"max":high,"pin":maxf(closest[0],closest[1])})


class Drainage:
	extends "res://world/plumbing.gd"
	var groups: Array[AABB] = []
	var joints := PackedVector3Array()

	func _riser(top: float, paint: Color) -> void:
		var start := body.vertices.size()
		super._riser(top,paint)
		var box := AABB(body.vertices[start],Vector3.ZERO)
		for i in range(start,body.vertices.size()):
			box = box.expand(body.vertices[i])
		groups.append(box)
		joints.append(Vector3(top,box.position.y,box.end.y))


var faults := PackedStringArray()


func _initialize() -> void:
	var street := Houses.new()
	var lines := Lines.new()
	var rain := Drainage.new()
	for node in [street,lines,rain]:
		root.add_child(node)
	street.setup()
	lines.setup()
	rain.setup(street)
	var min_gap := INF
	var max_pin := 0.0
	for i in lines.patterns.size():
		var pat := lines.patterns[i]
		max_pin = maxf(max_pin,pat.pin)
		if i>0 and lines.patterns[i-1].line == pat.line:
			var gap: float = pat.min - lines.patterns[i-1].max
			min_gap = minf(gap,min_gap)
			if gap<=0.0:
				faults.append("Garments overlap on line %d" % pat.line)
	if max_pin>0.025 or lines.pins.size()!=2*lines.patterns.size():
		faults.append("A peg misses the cloth by %.1f mm" % (1000*max_pin))
	print("Drying lines | %d pieces | %d pegs | %.1f mm minimum gap at full sway | %.2f mm max jaw reach" %
		[lines.patterns.size(), lines.pins.size(), min_gap*1000, max_pin*1000])
	var ac := preload("res://world/details/condenser.gd")
	var casing := ac.new().bake(-1).get_aabb()
	for p in lines.points:
		var side := 1 if p.x>0 else -1
		var bay := floori(-p.z / Houses.PITCH)
		var wall: float = 3.8-Houses.EAST[bay] if side>0 else -5.2+Houses.WEST[bay]
		var roof: float = Houses.HEIGHTS[int(side>0)][bay]*Houses.STOREY - (0.97 if side<0 and bay<2 else 0.0)
		if absf(wall-p.x)>0.01 or p.y+0.09>roof:
			faults.append("Wall anchor misses pier at %s" % p)
	for site in street.sites:
		if not Vector3i(site.side,site.bay,site.floor) in Garden.MACHINES:
			continue
		var frame := Transform3D(Basis(Vector3.RIGHT*(-site.side),Vector3.UP,Vector3.BACK),site.wall+Garden.UNIT_ORIGIN)
		var unit := frame*casing
		for lug in lines.spans:
			if unit.intersects(lug):
				faults.append("Wall mount touches AC at %s" % site.wall)
		if site.bay%2 == 1 and site.wall.z+2.121-0.088 < unit.end.z:
			faults.append("Drain clamp and AC overlap at %s" % site.wall)
	for joint in rain.joints:
		if joint.y>0 or joint.z<joint.x-0.03:
			faults.append("Incomplete roof or drain connection")
	print("Rainwater | %d pipes | %d straps | %d wall lugs checked" % [rain.runs,rain.clips,lines.points.size()])
	for fault in faults:
		push_error(fault)
	print("Street checks | %d failures" % faults.size())
	quit(0 if faults.is_empty() else 1)
