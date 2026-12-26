extends Node3D
## One full figure, one deformation skeleton. Cloth follows the fingertips.
const Anatomy := preload("res://floors/home/bones.gd")
const MODEL := preload("res://floors/home/models/Grandmother.scn")
const FINISH := preload("res://floors/home/portrait.gdshader")
const WEAVE := preload("res://materials/cotton_jersey_diff_1k.jpg")
const HEIGHT := 1.766
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var figure := MODEL.instantiate() as Node3D
var rig: Skeleton3D
var paints: Array[ShaderMaterial] = []
var eyes := Vector2.ZERO
var focus := Vector2.ZERO
var smile := .49
var inclination := Vector3.ZERO
var grips: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var elbows: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var glance := 0.
var beckon := 0.
var wave := 0.
var voice := 0.
var cover := 0.
var resting_wrist := Vector3.ZERO
var sewing := 0.
var draw_thread := 0.


func build() -> void:
	add_child(figure)
	rig = figure.get_node("Family")
	figure.scale = Vector3.ONE*HEIGHT
	for node in figure.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		var id := int(part.name.get_slice("part_",1))
		var surface := ShaderMaterial.new()
		surface.shader = FINISH
		surface.set_shader_parameter("pigment",part.mesh.surface_get_material(0).albedo_texture)
		surface.set_shader_parameter("jersey",WEAVE)
		surface.set_shader_parameter("skin",id in [0,4,5,11,14,15,18,19,20])
		surface.set_shader_parameter("portrait",id in [0,11,14,15,18,19,20])
		surface.set_shader_parameter("cotton",id in [1,6,7,9])
		surface.set_shader_parameter("sleeve",id in [7,9])
		if id==4:
			surface.set_shader_parameter("age_detail",preload("res://floors/home/age_left.png"))
		elif id==5:
			surface.set_shader_parameter("age_detail",preload("res://floors/home/age_right.png"))
		part.material_override = surface
		if id in [0,1,4,5,6,7,9,11,14,15,18,19,20]:
			paints.append(surface)


func _bone(index: int, parent: Basis, absolute: Basis) -> void:
	rig.set_bone_pose_rotation(index,(parent.inverse()*absolute).get_rotation_quaternion())


func _palm(axis: Vector3, dorsal: Vector3) -> Basis:
	var z := axis.normalized()
	var y := dorsal.slide(z).normalized()
	return Basis(y.cross(z),y,z)


func _hand(index: int, intended: Vector3, chest: Transform3D, lift: float, fold: float, squeeze: float) -> void:
	var s := index*2.-1.
	var offset := Anatomy.RIGHT if index==0 else Anatomy.LEFT
	var joints := Anatomy.landmarks(s)
	# Scapular rotation contributes to overhead reach. Spread the same
	# lift across the inner edge of the sleeve and its matching shirt seam.
	var raise_arm := Vector3(-.004*s,.019,.002)*lift
	var root := chest*(joints[0]+raise_arm)
	rig.set_bone_pose_position(offset,rig.get_bone_rest(offset).origin+raise_arm)
	var target := (intended-figure.position)/HEIGHT
	var u := joints[1]-joints[0]
	var v := joints[2]-joints[1]
	# Measured in the rest space of the textured figure, after mesh reduction.
	var thumb := Vector3(.292680,.460491,.075887) if index else Vector3(-.292361,.460842,.075713)
	var fore := Vector3(.320602,.442103,.077147) if index else Vector3(-.321894,.442322,.076635)
	var flex := Vector3(.02060,-.10788*s,-.89203*s)
	var curl := Vector3(.047216,-.1219*s,.03292*s)
	var point := Vector3(.04076,-.01536*s,-1.05046*s)
	var pressure := .976+.045*squeeze
	var close := Basis(flex.normalized(),flex.length()*pressure)
	var oppose := Basis(curl.normalized(),curl.length()*pressure)
	var distal := Basis(point.normalized(),point.length()*pressure)
	var hinge := Anatomy.fore_tip(s)
	var tip := hinge+distal*(fore-hinge)
	var pad := (joints[4]+oppose*(thumb-joints[4])).lerp(joints[3]+close*(tip-joints[3]),.49)
	# Solve shoulder to elbow, then elbow to finger pads. The triangle at
	# the wrist limits flexion, even when the two sides of the sheet meet.
	var axis := (target-root).normalized()
	var a := u.length()
	var b := v.length()
	var h := (pad-joints[2]).length()
	var flexion := deg_to_rad(37.-13.*fold-7.*lift)
	var fore_length := sqrt(b*b+h*h+2.*b*h*cos(flexion))
	var d := clampf(target.distance_to(root),absf(a-fore_length)+.015,a+fore_length-.006)
	var plane := Vector3(s*(.666+.82*fold),-1.,-.155).lerp(Vector3(.81*s,-.41,-.25),lift)
	var direction := plane.slide(axis).normalized()
	var along := (a*a+d*d-fore_length*fore_length)/(2.*d)
	var elbow := root+axis*along+direction*sqrt(maxf(.0,a*a-along*along))
	var grip := root+axis*d
	var lower := (grip-elbow).normalized()
	var tip_dir := Vector3(s*(-.205-1.03*fold),-.34+1.184*lift+.073*fold,1.)
	var toward := tip_dir.slide(lower)
	var tangent := toward.normalized()
	var arc := asin(b*sin(flexion)/fore_length)
	var forward := lower*cos(arc)+tangent*sin(arc)
	var wrist := grip-h*forward
	var hand_frame := _palm(pad-joints[2],Vector3(s,.36,.02))
	var hand := _palm(forward,Vector3((.42+.53*fold)*s,1.,-.2))*hand_frame.inverse()
	if index==0:
		# Roll the needle between the thumb and forefinger without lifting
		# either pad off the hem. The three free fingers follow the pull.
		hand = Basis(forward,sewing*(-.17+.44*draw_thread))*hand
	var reach := cover if index==0 else 0.
	if reach>0.:
		# Open the pinch and pass ABOVE the knuckles before lowering four pads.
		# The forearm triangle pivots at the shoulder, keeping both bones rigid.
		var open := smoothstep(.0,.65,reach)
		var sweep := sin(PI*reach)
		var rest := _palm(Vector3(-.042,-.091,.026),Vector3(-1.,.37,.02))
		var palm := Basis.from_euler(Vector3(.27074,-.16529,.51781),EULER_ORDER_ZYX)*rest.inverse()
		hand = hand.slerp(palm,smoothstep(.0,.94,reach))
		close = close.slerp(Basis(Z,.568-.28*sweep),open)
		oppose = oppose.slerp(Basis(Vector3(-.38534,0.,-.477).normalized(),.6132),open)
		distal = distal.slerp(Basis(Z,.3234-.21*sweep),open)
		tip = hinge+distal*(fore-hinge)
		pad = (joints[4]+oppose*(thumb-joints[4])).lerp(joints[3]+close*(tip-joints[3]),.49)
		wrist = wrist.lerp((resting_wrist-figure.position)/HEIGHT,reach)+Vector3(-.009,.051,.002)*sweep
		axis = (wrist-root).normalized()
		d = clampf(wrist.distance_to(root),absf(a-b)+.002,a+b-.002)
		wrist = root+axis*d
		along = (a*a+d*d-b*b)/(2.*d)
		direction = (elbow-root).slide(axis).normalized()
		elbow = root+axis*along+direction*sqrt(maxf(.0,a*a-along*along))
	var upper := Basis(Quaternion(u.normalized(),(elbow-root).normalized()))
	var forearm := Basis(Quaternion((upper*v).normalized(),(wrist-elbow).normalized()))*upper
	# Distribute pronation through the elbow so the wrist keeps its volume.
	var fore_axis := (wrist-elbow).normalized()
	var roll := (forearm*Z).slide(fore_axis).normalized().signed_angle_to((hand*Z).slide(fore_axis).normalized(),fore_axis)
	forearm = Basis(fore_axis,roll*.49)*forearm
	var clavicle := 13+index
	var cuff := 15+index
	var rise := Vector3(.003*s,.017,.004)*lift
	var collar := Basis(Z,.055*s*lift)*chest.basis.slerp(upper,.132-.114*lift)
	var slide := chest.basis.inverse()*(upper*u.normalized())*(-.022*lift-.004*fold)
	rig.set_bone_pose_position(clavicle,rig.get_bone_rest(clavicle).origin+rise)
	rig.set_bone_pose_position(cuff,rig.get_bone_rest(cuff).origin+raise_arm+slide)
	_bone(clavicle,chest.basis,collar)
	_bone(cuff,chest.basis,upper)
	_bone(offset,chest.basis,upper)
	_bone(offset+1,upper,forearm)
	_bone(offset+2,forearm,hand)
	rig.set_bone_pose_rotation(offset+3,close.get_rotation_quaternion())
	rig.set_bone_pose_rotation(offset+4,oppose.get_rotation_quaternion())
	rig.set_bone_pose_rotation(29+index,distal.get_rotation_quaternion())
	for j in 3:
		var bone := 17+6*index+j*2
		var inward := (.46+.068*j+.128*squeeze+.151*fold)*(1.-.33*lift)
		var bend := (.455+.112*j+.162*squeeze+.184*fold)*(1.-.17*lift)
		if index==0:
			inward += wave*(.16+.046*j)
			bend += wave*.148
			inward += sewing*(.14+.17*draw_thread)
			bend += sewing*.14
		if reach>0.:
			var open := smoothstep(.0,.68,reach)
			inward = lerpf(inward,[.44592,.21894,.51871][j]-.31*sin(PI*reach),open)
			bend = lerpf(bend,[.33805,.25555,.3379][j]-.26*sin(PI*reach),open)
		rig.set_bone_pose_rotation(bone,Quaternion(Z,-s*inward))
		rig.set_bone_pose_rotation(bone+1,Quaternion(Z,-s*bend))
	grips[index] = figure.position+(wrist+hand*(pad-joints[2]))*HEIGHT
	elbows[index] = figure.position+elbow*HEIGHT


func _blink(t: float) -> float:
	return smoothstep(.0,.084,t)*(1.-smoothstep(.129,.282,t))


func pose(t: float, dt: float, left: Vector3, right: Vector3, beat: float, youth: float,
		fold: float, pull: float, return_wave: float) -> void:
	var breath := sin(t*1.62)+.21*sin(t*3.28)
	var down := clampf(.12+pull*.76+fold*.64+beat*.24+return_wave*.61,0.,1.)
	var sway := .021*sin(t*.81)+.011*cos(t*1.7)
	var attention := Vector2(-.042+sway+.38*(right.y-left.y),-.038+.192*down)
	attention = attention.lerp(Vector2(-.53,.28),glance)
	attention = attention.lerp(Vector2(-.07,-.06),beckon)
	attention = attention.lerp(Vector2(-.192,.143),cover*(1.-beckon))
	attention = attention.lerp(Vector2(-.53+.19*draw_thread,-.13),sewing)
	focus = focus.lerp(attention,1.-exp(-dt*14.))
	var goal := Vector3(focus.y+.057*beat-.058*youth,focus.x-.037,-.019+.035*breath+.033*fold-.054*return_wave)
	inclination = inclination.lerp(goal,1.-exp(-dt*5.1))
	var joy := clampf(.57-.28*down+.35*return_wave+.465*youth+.39*fold+.088*breath+.51*beckon,.0,1.)
	smile = lerpf(smile,joy,1.-exp(-dt*4.))
	var period := fposmod(t,11.67)
	for i in 2:
		var u := period-.012*i
		eyes[i] = _blink(u-2.04)+_blink(u-5.87)+_blink(u-6.22)*.56+_blink(u-10.17)
	var trunk := Basis.from_euler(Vector3(.027+.042*down+.091*fold+.11*cover+.011*breath-.092*youth,
		-.022-.092*glance-.085*sewing,.012*breath+.053*sewing))
	var chest := Transform3D(trunk,Anatomy.SPINE-trunk*Anatomy.SPINE)
	var nod := Basis.from_euler(inclination)
	rig.set_bone_pose_rotation(Anatomy.CHEST,trunk.get_rotation_quaternion())
	rig.set_bone_pose_position(Anatomy.NECK,rig.get_bone_rest(Anatomy.NECK).origin+Vector3(0,.009,-.006)*youth)
	rig.set_bone_pose_rotation(Anatomy.NECK,nod.get_rotation_quaternion())
	var emotion := Vector4(eyes.x,eyes.y,smile,clampf(focus.x*7.,-1.,1.))
	for paint in paints:
		paint.set_shader_parameter("turn",trunk*nod)
		paint.set_shader_parameter("chest",trunk)
		paint.set_shader_parameter("face",emotion)
		paint.set_shader_parameter("youth",youth)
		paint.set_shader_parameter("voice",voice)
	for i in 2:
		_hand(i,left if i==0 else right,chest,youth,fold,.53+.13*sin(t*2.+i)+.27*beat)
