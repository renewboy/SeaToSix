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
var bedside_axes: Array[Vector3] = []
var overhead_elbows: Array[Vector3] = []
var folds: Array[Array] = []
var fold_offset := 0.
var faults := 0
var resting: Array[Array] = []
var knuckle: Array = []
var strikes := 0
var touches := 0
var nearest := INF
var widest := 0.
# Thumb, index, middle, ring and heel of the palm. These rest-space points
# map to the actual skinned mesh, and to the bent first-person hand at its
# relaxed grip pressure in grip.gdshader, in metres from the pinched hem.
const PADS := [
	Vector3(-.2799461,.4736796,.0714072),Vector3(-.3242085,.4381885,.0761018),
	Vector3(-.3281342,.4361461,.0606329),Vector3(-.318157,.4318973,.0466124),
	Vector3(-.2755091,.4875613,.0609644)]
const BACK := [
	Vector3(.0424268,.0762558,-.0155092),Vector3(.1019306,.0646438,.0028756),
	Vector3(.1259818,.0603265,-.0170396),Vector3(.1344631,.0580442,-.0399167),
	Vector3(.024844,.0661948,-.0508794)]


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
		var probes := [Vector3(.293*s,.460,.076),Vector3(.321*s,.442,.077)]
		if i==0:
			probes.append_array(PADS)
			probes.append(Vector3(-.322896,.43024,.045255))
		# Sample the centre of the inner fold on each textured forearm.
		probes.append(Vector3(.18575*s,.62845,.00590))
		for coord: Vector3 in probes:
			var d := INF
			var idx := -1
			for j in p.size():
				if p[j].distance_squared_to(coord)<d:
					d=p[j].distance_squared_to(coord)
					idx=j
			check(sqrt(d)<.0025,"Grip landmark off the hand")
			var point := [p[idx],joints.slice(4*idx,4*idx+4),weights.slice(4*idx,4*idx+4)]
			if coord==probes.back():
				folds.append(point)
			elif samples[i].size()<2:
				samples[i].append(point)
			elif resting.size()==PADS.size():
				knuckle = point
			else:
				check(sqrt(d)<.00001,"Missing contact vertex")
				resting.append(point)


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
	if level.phase==level.LISTEN and level.flash==level.clock:
		strikes += 1
		var point := actor.position+actor.figure.transform*skinned(knuckle,transforms)
		check(point.x>-.808 and point.x<-.222 and point.z>1.193 and point.z<1.269,"Missed wooden rail")
		check(point.y>=1. and point.y<1.002,"Knuckle off the rail")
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
		if level.dive>.38:
			var endpoint := level.hem_point(i)
			check(Rect2(78,65,1444,750).has_point(endpoint),"Child hand out of frame at "+str(level.dream))
		if level.dive>.99:
			check(not level.street.visible and level.skiff.visible!=level.childhood,"Incorrect boat or skyline under the sheet")
			var pivot: Vector4 = actor.arms[i].get_shader_parameter("elbow")
			var arm: Vector4 = actor.arms[i].get_shader_parameter("arm_axis")
			var axis := Vector3(arm.x,arm.y,arm.z)
			var fold := skinned(folds[i],transforms)-Vector3(pivot.x,pivot.y,pivot.z)
			var t := fold.dot(axis)
			var span := .042 if t<-.020 else .082
			var weight := 1.-smoothstep(0.,span,absf(t+.020))
			fold_offset = maxf(fold_offset,absf(t+weight*arm.w)*actor.HEIGHT)
			check(axis.is_normalized(),"Missing elbow direction")
		if i==0 and level.gift>=0. and level.gift<5.66:
			if level.gift<4.52:
				check(hand.position.is_equal_approx(level.carrier.position),"Loose carrying knot")
		else:
			check(hand.position.is_equal_approx(near_corner),"First-person grip slipped")
		check(hand.basis.is_conformal() and is_equal_approx(absf(hand.basis.determinant()),1.),"Player wrist scaled")
		if i==0 and actor.cover>0.:
			# She has let go of this corner. The other hand still holds it.
			if actor.cover>=.99999:
				touches+=1
				for j in resting.size():
					var point := actor.position+actor.figure.transform*skinned(resting[j],transforms)
					var delta: Vector3 = hand.transform.affine_inverse()*point-BACK[j]
					nearest = minf(nearest,delta.y)
					widest = maxf(widest,delta.length())
			continue
		farthest = maxf(farthest,actual[0].lerp(actual[1],.49).distance_to(contact))
		most_separation = maxf(most_separation,actual[0].distance_to(actual[1]))
		longest = maxf(longest,contact.distance_to(actor.position+actor.elbows[i]))
	frames+=1


func advance(seconds: float) -> void:
	for i in ceili(seconds*60):
		measure(1./60.)


func mend_by_hand(replay: bool) -> void:
	if replay:
		var knot := level.thread_point()
		level.press(knot)
		level.release(knot)
		check(level.phase==level.MEMORY,"The little patch did not reopen the memory")
		advance(6.2)
	advance(2.1)
	check(level.immediate_hint and level.instruction.contains("牵住红线"),"Inaccessible stitch hint")
	check(level.escort==0. and not level.joined and level.catch_time<0.,"Memory proceeded without a pull")
	check(level.mend.visible and level.cabinet.yesterday.visible and not level.cabinet.books_today.visible,
		"The childhood room was not revealed")
	var hand := level.grandma
	check(is_equal_approx(hand.sewing,1.) and level.mend.needle.position.is_equal_approx(level.draped),
		"Needle is outside the grip")
	var last := level.mend.last_segment
	check((last.origin+last.basis.y*.5).distance_to(level.mend.puncture)<.002,
		"Strand misses the stitch")
	level.press(Vector2(61,702))
	check(not level.guiding,"A miss grabbed the thread")
	var p := level.stitch_mark
	var stop := level.dream
	var pull := Vector2(259,-134)
	level.press(p)
	level.drag(p+pull*.57)
	advance(.48)
	var midway := level.stitch
	advance(5.2)
	check(level.guiding and level.carrying_water() and level.phase==level.MEMORY and
		is_equal_approx(level.dream,stop) and absf(level.stitch-midway)<.002,
		"Stitch did not wait with the finger")
	check(hand.voice==0.,"Held memory repeated the voice")
	level.drag(p)
	advance(.46)
	check(level.stitch<midway-.3,"The thread could not loosen")
	level.cancel()
	advance(.22)
	check(not level.guiding and not level.joined and level.catch_time<0.,"Cancel launched the fish")
	p = level.stitch_mark
	level.press(p)
	level.release(p+pull*.3)
	advance(.15)
	check(not level.guiding and not level.joined,"Short pull launched the fish")
	p = level.stitch_mark
	check(not level.joined and level.wave_result<0,"Short pull was accepted")
	level.press(p)
	for i in 42:
		level.drag(p+pull*(i/41.))
		measure(1./60.)
	level.release(p+pull)
	check(level.joined and not level.guiding and level.wave_result==1,"The fish missed the pull")
	advance(1.44)
	var flick := level.catch_time
	check(flick>0. and level.escort>.2,"No extra wave for the late fish")
	advance(.87)
	check(level.catch_time==flick and level.escort>.99 and level.red_at.x>.54,
		"The little fish did not catch up with the other two")
	advance(2.95)
	check(level.phase==level.FOLD and not level.mend.visible and level.cabinet.books_today.visible,
		"Memory did not release the hem")


func childhood() -> void:
	level.enter_room({})
	level.prepare_childhood()
	level.start_childhood()
	prior.clear()
	advance(3.9)
	var actor := level.grandma
	check(actor.arm_lift<.01 and level.dive<.01,"Arms raised before the child lifted the cloth")
	for dye in actor.paints:
		if dye.get_shader_parameter("portrait"):
			check(dye.get_shader_parameter("summer_skin")!=null,"Missing summer skin")
			check(dye.get_shader_parameter("youth")==1.,"Wrong age while waiting for the child")
	for side in 2:
		check(bedside_axes[side].angle_to(level.hands[side].basis.x)<deg_to_rad(4.),"The child bent a wrist away from the bedside grip")
		var p := level.hem_point(side)
		var lift := Vector2(0,175)
		level.press(p)
		for i in 21:
			level.drag(p-lift*float(i+1)/21.)
			measure(1./60.)
		var hand := level.hands[side]
		var raised := hand.position
		if side==0:
			level.cancel()
		else:
			level.release(p-lift)
		measure(1./60.)
		check(raised.distance_to(hand.position)<.045,"The wrist jumped when the child let go")
		advance(.71)
	advance(4.3)
	check(level.phase==level.MEMORY and actor.arm_lift>.99,"The hands did not raise the sheet")
	for side in 2:
		check(actor.elbows[side].distance_to(overhead_elbows[side])<.03,"The raised elbows differ between the two memories")
	for i in 3:
		var point: Vector2 = level._placed[i]
		level.press(point)
		level.release(point)
		advance(.37)
	advance(5.1)
	check(level.completed and actor.arm_lift<.01,"The hands did not settle at the end of the summer")
	check(level.draped.y<1.2 and level.final_corner.y<1.2,"The sheet obstructs the last smile")


func run() -> void:
	root.add_child(level)
	level.set_process(false)
	capture_pads()
	var corner := Vector2(269,672)
	level.enter_room({"watermelon":true,"rhythm":[]})
	level.invite()
	advance(8.59)
	for hand in level.hands:
		bedside_axes.append(hand.basis.x)
	check(level.beats.size()==2 and is_equal_approx(level.beats[1],.99),"Single knock lost")
	check(level.carrier.position.y<1.16,"Watermelon never set down")
	for i in 2:
		level.press(corner)
		for j in 36:
			level.drag(corner-Vector2(0.,5.*j))
			measure(1./60.)
		level.release(corner-Vector2(0,174))
		advance(4.4 if i==0 else 7.)
	overhead_elbows.assign(level.grandma.elbows)
	mend_by_hand(false)
	mend_by_hand(true)
	for side in [1,-1]:
		var point := Vector2(800-side*496,692)
		level.press(point)
		level.drag(point+Vector2(side*346,0))
		advance(.34)
		level.cancel()
		advance(.63)
	level.press(corner)
	level.release(corner+Vector2(480,0))
	advance(.65)
	check(level.gathered and level.phase==level.FOLD,"Gathering triggered the hand-off")
	corner = level.hem_point(0)
	var target := level.receive_point(0)
	level.press(corner)
	for j in 40:
		level.drag(corner.lerp(target,j/39.))
		measure(1./60.)
	advance(.38)
	for side in 2:
		check(level.hem_point(side).distance_to(level.receive_point(side))<40.,"Corners do not meet at the hand")
	level.release(target)
	advance(3.7)
	print("Rig | %d poses | %.2f mm far corner error | %.2f mm pad separation | %.3f m elbow to grip | %.2f degrees per frame" %
		[frames,1000.*farthest,1000.*most_separation,longest,max_turn])
	check(level.completed,"Fold did not complete")
	check(strikes==2,"Single knock must have exactly one reply and a softer extra tap")
	print("Resting palm | %d frames | %.2f mm normal clearance | %.2f mm widest contact" %
		[touches,1000.*nearest,1000.*widest])
	check(touches>=108,"No pause at the end of the fold")
	check(nearest>0. and widest<.002,"Hand contact lost or penetrating")
	var knot := level.thread_point()
	check(knot.x>700. and knot.x<1040. and knot.y>420. and knot.y<757.,"Repair outside the lens")
	level.enter_room({})
	level.invite()
	check(level.carrier.visible and level.beats.size()==4 and level.grandma.cover==0.,"Incomplete rewind")
	preload("res://floors/home/playtest.gd").new().run(level)
	check(level.completed,"Replay did not complete")
	var story_frames := frames
	childhood()
	print("Childhood | %d poses | %.2f mm widest grip | %.2f degrees per frame" %
		[frames-story_frames,1000.*most_separation,max_turn])
	print("Maximum lateral motion at the side seams | %.2f mm" % (1000.*chest_motion))
	check(chest_motion<.008,"Chest widens during the lift")
	check(arm_length_error<.0001,"Arm stretched across a joint")
	print("Raised elbow | %.2f mm maximum fold offset" % (1000.*fold_offset))
	check(fold_offset<.003,"Elbow crease slid away from the joint")
	check(farthest<.002,"Fabric is outside the grip")
	check(most_separation<.007,"Finger pads are too far apart")
	check(max_turn<22.,"Joint rotation discontinuity")
	# All poses run within one iteration. Let the mixer receive
	# the last cloth and chime cues before removing their players.
	await process_frame
	await process_frame
	level.queue_free()
	await process_frame
	await create_timer(.55).timeout
	quit(1 if faults else 0)
