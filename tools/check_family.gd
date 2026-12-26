extends SceneTree
## Probe the same skinned vertices that the camera sees at both sheet corners.
const Home := preload("res://floors/home/home.gd")
const Bones := preload("res://floors/home/bones.gd")
var level := Home.new()
var samples: Array[Array] = [[],[]]
var frames := 0
var farthest := 0.
var most_separation := 0.
var longest := 0.
var arm_length_error := 0.
var chest_motion := 0.
var chest_samples: Array[Array] = []
var max_turn := 0.
var prior: Array[Basis] = []
var faults := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	if not ok:
		faults+=1
		push_error(label)


func capture_pads() -> void:
	var actor := level.grandma
	var shirt := actor.figure.find_child("tripo_part_1",true,false) as MeshInstance3D
	var torso := shirt.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = torso[Mesh.ARRAY_VERTEX]
	var weights_body: PackedFloat32Array = torso[Mesh.ARRAY_WEIGHTS]
	var ids: PackedInt32Array = torso[Mesh.ARRAY_BONES]
	for i in points.size():
		for k in range(i*4,i*4+4):
			if weights_body[k]>.001 and ids[k] not in [Bones.ROOT,Bones.CHEST,Bones.NECK,13,14]:
				check(false,"Upper arm has influence over the torso")
				return
		# Sample the side seams below both armpits in the moving chest frame.
		if absf(points[i].x)>.097 and points[i].y>.63 and points[i].y<.675 and i%15==0:
			chest_samples.append([points[i],ids.slice(4*i,4*i+4),weights_body.slice(4*i,4*i+4)])
	check(not chest_samples.is_empty(),"Missing side seam samples")
	for i in 2:
		var id := 5-i
		var piece := actor.figure.find_child("tripo_part_"+str(id),true,false) as MeshInstance3D
		check(piece!=null and piece.get_node(piece.skeleton)==actor.rig,"Unbound forearm")
		var data := piece.mesh.surface_get_arrays(0)
		var p: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var joints: PackedInt32Array = data[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
		# Every triangle beyond the finger webs should follow one digit.
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var crossing := 0
		for j in range(0,indices.size(),3):
			var a := indices[j]
			var b := indices[j+1]
			var c := indices[j+2]
			if maxf(maxf(p[a].y,p[b].y),p[c].y)>.459:
				continue
			if joints[a*4+1]!=joints[b*4+1] or joints[b*4+1]!=joints[c*4+1]:
				crossing+=1
		check(crossing==0,"%d triangles pulled between different fingers" % crossing)
		var s := i*2.-1.
		for coord: Vector3 in [Vector3(.293*s,.460,.076),Vector3(.321*s,.442,.077)]:
			var d := INF
			var idx := -1
			for j in p.size():
				if p[j].distance_squared_to(coord)<d:
					d=p[j].distance_squared_to(coord)
					idx=j
			check(sqrt(d)<.0025,"Grip landmark off the hand")
			samples[i].append([p[idx],joints.slice(4*idx,4*idx+4),weights.slice(4*idx,4*idx+4)])


func skinned(sample: Array, transforms: Array[Transform3D]) -> Vector3:
	var location := Vector3.ZERO
	for j in 4:
		location += (transforms[sample[1][j]]*sample[0])*sample[2][j]
	return location


func measure(dt: float) -> void:
	level._process(dt)
	var actor := level.grandma
	var rig := actor.rig
	for i in 2:
		var first := Bones.RIGHT if i==0 else Bones.LEFT
		for j in range(first,first+2):
			var length_now := rig.get_bone_global_pose(j).origin.distance_to(rig.get_bone_global_pose(j+1).origin)
			var length_rest := rig.get_bone_rest(j+1).origin.length()
			arm_length_error = maxf(arm_length_error,absf(length_now-length_rest)*actor.HEIGHT)
	var transforms: Array[Transform3D] = []
	for j in rig.get_bone_count():
		var bone := rig.get_bone_global_pose(j)*rig.get_bone_global_rest(j).affine_inverse()
		transforms.append(bone)
		if prior.size()>j:
			var angle := prior[j].get_rotation_quaternion().angle_to(bone.basis.get_rotation_quaternion())
			max_turn = maxf(max_turn,rad_to_deg(angle))
			prior[j] = bone.basis
		else:
			prior.append(bone.basis)
	var torso := transforms[Bones.CHEST].affine_inverse()
	for sample in chest_samples:
		var p := torso*skinned(sample,transforms)
		chest_motion = maxf(chest_motion,absf(p.x-sample[0].x)*actor.HEIGHT)
	for i in 2:
		var contact: Vector3 = level.cloth.get_shader_parameter("far_left" if i==0 else "far_right")
		var actual: Array[Vector3] = []
		for sample in samples[i]:
			actual.append(actor.position+actor.figure.transform*skinned(sample,transforms))
		var near_corner: Vector3 = level.cloth.get_shader_parameter("near_left" if i==0 else "near_right")
		var hand := level.hands[i]
		check(hand.position.is_equal_approx(near_corner),"First-person grip slipped")
		check(hand.basis.is_conformal() and is_equal_approx(absf(hand.basis.determinant()),1.),"Player wrist scaled")
		farthest = maxf(farthest,actual[0].lerp(actual[1],.49).distance_to(contact))
		most_separation = maxf(most_separation,actual[0].distance_to(actual[1]))
		longest = maxf(longest,contact.distance_to(actor.position+actor.elbows[i]))
	frames+=1


func advance(seconds: float) -> void:
	for i in ceili(seconds*60):
		measure(1./60.)


func run() -> void:
	root.add_child(level)
	level.set_process(false)
	capture_pads()
	var corner := Vector2(269,672)
	advance(.7)
	for i in 2:
		level.press(corner)
		for j in 36:
			level.drag(corner-Vector2(0.,5.*j))
			measure(1./60.)
		level.release(corner-Vector2(0,174))
		advance(4.4 if i==0 else 7.)
	for side in [1,-1]:
		var point := Vector2(800-side*496,692)
		level.press(point)
		level.drag(point+Vector2(side*346,0))
		advance(.34)
		level.cancel()
		advance(.63)
	level.press(corner)
	level.release(corner+Vector2(480,0))
	advance(3.7)
	print("Rig | %d poses | %.2f mm far corner error | %.2f mm pad separation | %.3f m elbow to grip | %.2f degrees per frame" %
		[frames,1000.*farthest,1000.*most_separation,longest,max_turn])
	check(level.completed,"Fold did not complete")
	print("Maximum lateral motion at the side seams | %.2f mm" % (1000.*chest_motion))
	check(chest_motion<.008,"Chest widens during the lift")
	check(arm_length_error<.0001,"Arm stretched across a joint")
	check(farthest<.002,"Fabric is outside the grip")
	check(most_separation<.007,"Finger pads are too far apart")
	check(max_turn<22.,"Joint rotation discontinuity")
	# All 1,138 poses run within one iteration. Let the mixer receive
	# the last cloth and chime cues before removing their players.
	await process_frame
	await process_frame
	level.queue_free()
	await process_frame
	await create_timer(.55).timeout
	quit(1 if faults else 0)
