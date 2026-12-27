extends SceneTree
## Check the generated geometry in the local frames used by the wind and the downpipes.
const Garden = preload("res://world/details/balconies.gd")

class Facades:
	extends "res://world/architecture/houses.gd"
	var geometry: Array[Dictionary] = []

	# Keep CPU transforms available for the headless renderer too.
	func _batch(parts: Array[Transform3D], pigments: PackedColorArray, shape: Mesh,
			surface: Material, glass := false) -> void:
		geometry.append({"shape":shape,"frames":parts.duplicate()})
		super._batch(parts,pigments,shape,surface,glass)


class Lines:
	extends "res://world/near_line.gd"
	var patterns: Array[Dictionary] = []
	var points := PackedVector3Array()
	var cable := PackedVector3Array()
	var contacts := PackedVector3Array()
	var spans: Array[AABB] = []
	var pins := PackedVector3Array()
	var number := 0

	func _line(a: Vector3, b: Vector3, sag: float, hero: bool, cord := STRAW) -> void:
		super._line(a,b,sag,hero,cord)
		number += 1
		if cord == WIRE:
			for i in 101:
				cable.append(_along(_width*i/100.0))

	func _pin(q: float) -> void:
		pins.append(_along(q))
		super._pin(q)

	func _plate(at: Vector3, out: Vector3, height: float) -> void:
		var start := _fittings.vertices.size()
		super._plate(at,out,height)
		var plate := AABB(_fittings.vertices[start],Vector3.ZERO)
		for i in range(start,start+24):
			plate = plate.expand(_fittings.vertices[i])
		# Probe behind both screws on the back face of each actual plate.
		for s: int in [-1,1]:
			contacts.append(plate.get_center()-out*.5*plate.size.x+UP*s*(.5*plate.size.y-.031))

	func _bolt(p: Vector3, sign_x: float) -> void:
		var from := _fittings.vertices.size()
		super._bolt(p,sign_x)
		points.append(p)
		var region := AABB(p,Vector3.ZERO)
		for i in range(from,_fittings.vertices.size()):
			region = region.expand(_fittings.vertices[i])
		spans.append(region)

	func _garment(q: float, width: float, height: float, cut: int, color: Color) -> void:
		var verts := _fabric.vertices.size()
		var start := _fabric.indices.size()
		super._garment(q,width,height,cut,color)
		var tx := (_span*Vector3(1,0,1)).normalized()
		# Project onto the hanging pattern. A reversed triangle folds the
		# collar or armhole through the neighbouring row even in still air.
		var facing := tx.cross(Vector3.UP)
		var flipped := 0
		for i in range(start,_fabric.indices.size(),3):
			var a := _fabric.vertices[_fabric.indices[i]]
			var b := _fabric.vertices[_fabric.indices[i+1]]
			var c := _fabric.vertices[_fabric.indices[i+2]]
			if (b-a).cross(c-a).dot(facing)<=0.:
				flipped+=1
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
		patterns.append({"line":number,"min":low,"max":high,"pin":maxf(closest[0],closest[1]),"flipped":flipped})


class Drainage:
	extends "res://world/plumbing.gd"
	var groups: Array[AABB] = []
	var joints := PackedVector3Array()
	var finishes := {}
	var profiles := {}

	func _riser(top: float, paint: Color) -> void:
		finishes[paint.to_html(false)] = true
		profiles[_roll] = true
		var start := body.vertices.size()
		super._riser(top,paint)
		var box := AABB(body.vertices[start],Vector3.ZERO)
		for i in range(start,body.vertices.size()):
			box = box.expand(body.vertices[i])
		groups.append(box)
		joints.append(Vector3(top,box.position.y,box.end.y))


var faults := PackedStringArray()


func _initialize() -> void:
	var street := Facades.new()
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
		if pat.flipped:
			faults.append("Garment %d has %d inverted triangles" % [i+1,pat.flipped])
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
	var casings: Array[AABB] = []
	for model in ac.Model.size():
		casings.append(ac.new().bake(-1,model).get_aabb())
	_check_anchors(street,lines)
	for site in street.sites:
		if not Vector3i(site.side,site.bay,site.floor) in Garden.MACHINES:
			continue
		var frame := Transform3D(Basis(Vector3.RIGHT*(-site.side),Vector3.UP,Vector3.BACK),site.wall+Garden.UNIT_ORIGIN)
		var unit := frame*casings[ac.model_for(site.side,site.bay)]
		for lug in lines.spans:
			if unit.intersects(lug):
				faults.append("Wall mount touches AC at %s" % site.wall)
		if site.bay%2 == 1 and site.wall.z+2.121-0.088 < unit.end.z:
			faults.append("Drain clamp and AC overlap at %s" % site.wall)
	for joint in rain.joints:
		if joint.y>0 or joint.z<joint.x-0.03:
			faults.append("Incomplete roof or drain connection")
	if rain.runs == 0 or rain.finishes.size() < 4 or rain.profiles.size() < 2:
		faults.append("Missing downpipe finishes or profiles")
	print("Rainwater | %d pipes | %d straps | %d enamels | %d socket profiles" %
		[rain.runs,rain.clips,rain.finishes.size(),rain.profiles.size()])
	for fault in faults:
		push_error(fault)
	print("Street checks | %d failures" % faults.size())
	quit(0 if faults.is_empty() else 1)


# Intersect the rendered geometry, including the curved coping of the first
# balcony. Wall-centre coordinates alone don't detect an opening or a recess.
func _check_anchors(street: Facades, lines: Lines) -> void:
	var supported := {}
	var blocked := false
	if lines.cable.size() < 2:
		faults.append("Missing service cable")
		return
	var envelope := AABB(lines.cable[0],Vector3.ZERO)
	for point in lines.cable:
		envelope = envelope.expand(point)
	envelope = envelope.grow(.025)
	for part in street.geometry:
		var shape: AABB = part.shape.get_aabb()
		var triangles: TriangleMesh = part.shape.generate_triangle_mesh()
		for transform: Transform3D in part.frames:
			var box := transform*shape
			if box.intersects(envelope):
				for point in lines.cable:
					if box.grow(.025).has_point(point):
						blocked = true
			# Only the actual wall and the balcony slab can carry an anchor.
			if box.size.z < 1. or box.size.x < .9:
				continue
			for p in lines.contacts:
				if not box.grow(.012).has_point(p):
					continue
				var local := transform.affine_inverse()
				var outside := Vector3.LEFT * signf(p.x)
				var hit := triangles.intersect_segment(local*(p+outside*.08),local*p)
				if not hit.is_empty() and (transform*hit.position).distance_to(p) <= .012:
					supported[p] = true
	if blocked:
		faults.append("The service cable is missing or intersects the facade")
	for p in lines.contacts:
		if not supported.has(p):
			faults.append("Plate misses masonry at %s" % p)
	for idx in [0,-1]:
		var end := lines.cable[idx]
		if not Array(lines.points).any(func(p: Vector3): return p.distance_to(end)<.001):
			faults.append("Unsecured wire at %s" % end)
	print("Anchors | %d/%d screw positions on masonry | %d cable samples" %
		[supported.size(),lines.contacts.size(),lines.cable.size()])
