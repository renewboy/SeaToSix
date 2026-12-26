extends RefCounted
## Check the foliage on the actual batched meshes, including rotated sills.
const FOLIAGE := preload("res://world/details/balcony.gdshader")
# The balcony material's displacement per unit of wind weight.
const MINIMUM := Vector3(-1.7284,-.2204,-.638)
const MAXIMUM := Vector3(-.0308,.2204,.638)


static func inspect(room: Node, label: String) -> PackedStringArray:
	var faults := PackedStringArray()
	var count := 0
	for part: MeshInstance3D in room.find_children("*","MeshInstance3D",true,false):
		var material := part.material_override as ShaderMaterial
		if not material or material.shader!=FOLIAGE:
			continue
		var data := part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var weights: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		# A shared fittings batch can start with unglazed rails and brackets.
		# Each planter begins at its glazed foot and ends after its canopy.
		var first := -1
		var inside := false
		for i in points.size():
			var glaze := weights[i].y>=8.
			if glaze and not inside:
				if first>=0:
					faults.append_array(check_crown(label,points,weights,first,i,part.transform))
					count+=1
				first=i
			inside=glaze
		if first>=0:
			faults.append_array(check_crown(label,points,weights,first,points.size(),part.transform))
			count+=1
	if count==0:
		faults.append("No planters found in "+label)
	print(label," | ",count," planted vessels")
	return faults


static func check_crown(label: String, points: PackedVector3Array, weights: PackedVector2Array,
		first: int, end: int, placement := Transform3D.IDENTITY) -> PackedStringArray:
	var faults := PackedStringArray()
	var pot := AABB(points[first],Vector3.ZERO)
	var crown := AABB()
	var leaves := 0
	var sum := Vector3.ZERO
	var wind := 0.
	var near_glass := INF
	for i in range(first,end):
		var kind := int(weights[i].y)
		if kind>=8:
			pot=pot.expand(points[i])
		elif kind>0:
			crown = AABB(points[i],Vector3.ZERO) if leaves==0 else crown.expand(points[i])
			sum += points[i]
			wind += weights[i].x
			if label=="supper":
				near_glass = minf(near_glass,(placement*(points[i]+MINIMUM*weights[i].x)).z)
			leaves+=1
	if leaves==0:
		faults.append("Bare vessel in "+label)
		return faults
	# Bound the centre of all blade and petal vertices even if every gust
	# peaks in the same direction. Trailing individual tips may cross the lip.
	var radius := pot.size.x*.5
	var mass := sum/leaves-pot.get_center()
	var low := mass+MINIMUM*wind/leaves
	var high := mass+MAXIMUM*wind/leaves
	var offset := Vector2(maxf(absf(mass.x),absf(low.x)),maxf(absf(low.z),absf(high.z)))
	if offset.length()>radius:
		faults.append("%s crown off balance at %s (%.2f radii)" % [label,pot.get_center(),offset.length()/radius])
	if minf(crown.size.x,crown.size.z)<radius*.55:
		faults.append("%s leaves collapsed onto one axis at %s" % [label,pot.get_center()])
	if label=="supper" and near_glass<-.428:
		faults.append("Supper foliage reaches the window pane")
	return faults
