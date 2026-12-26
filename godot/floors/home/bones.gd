extends RefCounted
## Rest positions in the full figure's unscaled GLB coordinates. Both arms
## use identical weights on either side of the sleeve boundary.
const HEAD := Vector3(-.002,.801,-.012)
const SPINE := Vector3(0,.488,-.022)
const ROOT := 0
const CHEST := 1
const NECK := 2
const RIGHT := 3
const LEFT := 8


static func landmarks(s: float) -> Array[Vector3]:
	return [Vector3(.097*s,.746,-.024),Vector3(.203*s,.615,-.006),
			Vector3(.279*s,.53,.031),Vector3(.313*s,.474,.072),Vector3(.289*s,.49,.065)]


static func fore_tip(s: float) -> Vector3:
	return Vector3(.323*s,.453,.077)


static func binding(root: Node3D) -> Skeleton3D:
	var bones := Skeleton3D.new()
	bones.name = "Family"
	root.add_child(bones)
	bones.owner = root
	_joint(bones,"Pelvis",-1,Vector3.ZERO)
	_joint(bones,"Spine",ROOT,SPINE)
	_joint(bones,"Neck",CHEST,HEAD)
	for i in 2:
		var joints := landmarks(i*2.-1.)
		var side := "R" if i==0 else "L"
		var names := ["Arm","Elbow","Wrist","Index","Thumb"]
		var start := bones.get_bone_count()
		for j in joints.size():
			_joint(bones,names[j]+side,CHEST if j==0 else start+mini(j-1,2),joints[j])
	# The clavicles follow the first part of the lift. Each deltoid turns in
	# two steps, retaining volume when the sheet goes above the head.
	_joint(bones,"ClavicleR",CHEST,landmarks(-1.)[0])
	_joint(bones,"ClavicleL",CHEST,landmarks(1.)[0])
	for i in 2:
		var joint := landmarks(i*2.-1.)[0]
		_joint(bones,"Cuff"+str(i),CHEST,joint)
	for i in 2:
		var side := "R" if i==0 else "L"
		var s := i*2.-1.
		var wrist := RIGHT+5*i+2
		for j in 3:
			var z := .059-.016*j
			var name: String = ["Middle","Ring","Little"][j]+side
			var base := Vector3((.306-.003*j)*s,.476,z)
			_joint(bones,name,wrist,base)
			_joint(bones,name+"Tip",bones.get_bone_count()-1,base+Vector3(.016*s,-.023,.002))
	_joint(bones,"IndexRTip",RIGHT+3,fore_tip(-1.))
	_joint(bones,"IndexLTip",LEFT+3,fore_tip(1.))
	bones.reset_bone_poses()
	return bones


static func _joint(bones: Skeleton3D, label: String, parent: int, at: Vector3) -> void:
	var i := bones.add_bone(label)
	if parent>=0:
		bones.set_bone_parent(i,parent)
		at -= bones.get_bone_global_rest(parent).origin
	bones.set_bone_rest(i,Transform3D(Basis.IDENTITY,at))


static func weight(p: Vector3, part: int, ids: PackedInt32Array, w: PackedFloat32Array, k: int) -> void:
	var x := absf(p.x)
	var y := p.y
	var a := RIGHT if p.x<0 else LEFT
	var first := ROOT
	var second := CHEST
	var amount := smoothstep(.435,.628,y)
	if part in [4,5] or (part in [1,7,9] and x>.062 and y>.56):
		# Distances are projected onto the upper arm, not just its height.
		var elbow := (x-.203)*.65+(.615-y)*.74+.21*(p.z+.006)
		var wrist := (x-.279)*.48+(.530-y)*.81+.24*(p.z-.031)
		if y<.492 and part in [4,5]:
			# The thumb separates near the wrist. Blend across the webbing
			# before the four fingers diverge, with a hinge at each distal pad.
			if x<.298:
				first = a+2
				second = a+4
				amount = 1.-smoothstep(.470,.492,y)
			else:
				var side := int(a==LEFT)
				# Midpoints of the three gaps between the connected digit
				# surfaces below y=.461. Use a wider blend across the web.
				var digit := -1
				var next := -1
				var mix_weight := 0.
				var span := .00026+.0056*smoothstep(.460,.470,y)
				for gap in [.06785,.05140,.0351]:
					if p.z>gap+span:
						break
					if p.z>=gap-span:
						next = 17+side*6+2*(digit+1)
						mix_weight = 1.-smoothstep(gap-span,gap+span,p.z)
						break
					digit+=1
				var start := a+3 if digit==-1 else 17+side*6+2*digit
				var end := 29+side if digit==-1 else start+1
				var root := 1.-smoothstep(.463,.489,y)
				var distal := 1.-smoothstep(.446,.461,y)
				if digit>=0:
					distal = 1.-smoothstep(.443,.462,y)
				ids[k] = a+2
				ids[k+1] = start
				ids[k+2] = end
				ids[k+3] = maxi(0,next)
				w[k] = 1.-root
				w[k+1] = root*(1.-distal)*(1.-mix_weight)
				w[k+2] = root*distal*(1.-mix_weight)
				w[k+3] = root*mix_weight
				return
		elif part in [4,5] and wrist>-.042:
			first = a+1
			second = a+2
			amount = smoothstep(-.042,.021,wrist)
		elif part in [4,5] and elbow>-.058:
			var flex := smoothstep(-.046,.045,elbow)
			var slide := smoothstep(-.058,-.029,elbow)
			first = a
			second = a+1
			ids[k+2] = 15+int(a==LEFT)
			w[k+2] = 1.-slide
			w[k] = slide*(1.-flex)
			w[k+1] = slide*flex
			ids[k] = first
			ids[k+1] = second
			return
		else:
			first = CHEST
			var clavicle := 13+int(a==LEFT)
			# Body fabric follows breathing and clavicle lift only. Sleeve
			# weights reach the humerus at the seam above the arm opening.
			var cap := smoothstep(.056,.105,x)*smoothstep(.639,.733,y)
			cap *= 1.-smoothstep(.043,.092,absf(p.z+.025))
			if part==1 or x<=.1153:
				second = clavicle
				amount = cap
			else:
				# Use axial distance along the sleeve, keeping the return
				# beneath the cuff and the first strip of arm together.
				first = clavicle
				second = 15+int(a==LEFT)
				var projection := (x-.108)*.674+(.724-y)*.739
				var axis := smoothstep(.018,.079,projection)
				amount = maxf(axis*smoothstep(.1153,.139,x),smoothstep(.1153,.159,x))
				w[k+2] = (1.-amount)*(1.-cap)
				ids[k+2] = CHEST
				w[k] = cap*(1.-amount)
				w[k+1] = amount
				ids[k] = first
				ids[k+1] = second
				return
	elif y>.736:
		first = CHEST
		second = NECK
		amount = smoothstep(.767,.84,y)
	ids[k] = first
	ids[k+1] = second
	w[k] = 1.-amount
	w[k+1] = amount


static func skin_part(part: MeshInstance3D, rig: Skeleton3D, skin: Skin) -> void:
	var tag := int(part.name.get_slice("part_",1))
	var data := part.mesh.surface_get_arrays(0)
	var paint := part.mesh.surface_get_material(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var joints := PackedInt32Array()
	var weights := PackedFloat32Array()
	var neutral := PackedVector2Array()
	var depth := PackedColorArray()
	joints.resize(points.size()*4)
	weights.resize(points.size()*4)
	for i in points.size():
		var p := points[i]
		weight(p,tag,joints,weights,4*i)
		neutral.append(Vector2(p.x,p.y))
		depth.append(Color(1.,1.,.5+p.z,1.))
	data[Mesh.ARRAY_BONES] = joints
	data[Mesh.ARRAY_WEIGHTS] = weights
	data[Mesh.ARRAY_TEX_UV2] = neutral
	data[Mesh.ARRAY_COLOR] = depth
	var form := ArrayMesh.new()
	form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	form.surface_set_material(0,paint)
	part.mesh = form
	part.skeleton = part.get_path_to(rig)
	part.skin = skin
	part.extra_cull_margin = 1.
