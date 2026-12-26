extends "res://shared/floor.gd"
## House coordinates are relative to the floor below the open window.
const Joinery := preload("res://world/architecture/terrace.gd")
const Craft := preload("res://world/details/quay_mesh.gd")
const Coastline := preload("res://world/horizon/coast.gd")
const Flora := preload("res://world/details/bougainvillea.gd")
const ECRU := Color("e8cfaa")
const TEAL := Color("346668")
const WALNUT := Color("8f5133")
const OAK := Color("c08252")
const BRASS := Color("d1a663")
const IRON := Color("3f504c")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var room := Node3D.new()
var bay := Coastline.new()
var foliage := ShaderMaterial.new()
var _beam := Joinery.new().joinery().surface_get_arrays(0)
var _shapes := {}


func interior(altitude: float, distance_m: float) -> void:
	add_child(bay)
	bay.setup()
	add_child(room)
	room.position = Vector3(-.48,altitude,-55.-distance_m)
	lens.position = room.position+Vector3(0,1.42,distance_m)
	lens.look_at(room.position+Vector3(0,1.38,0))
	lens.angle = 40.
	environment.ambient_light_color = Color("d5d2df")
	environment.ambient_light_energy = .76
	sun.look_at(Vector3(-.79,-.47,.62))
	sun.light_color = Color("ffddac")
	sun.light_energy = 1.42
	sun.directional_shadow_max_distance = 11.
	contact.set_shader_parameter("mist",.09)
	foliage.shader = preload("res://world/details/balcony.gdshader")
	foliage.set_shader_parameter("clay",preload("res://materials/white_plaster_rough_01_diff_1k.jpg"))
	fill_at(Vector3(-.8,2.5,2.2),Color("ffe0b6"),3.7,5.4)


func fill_at(p: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = p
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	room.add_child(lamp)
	return lamp


func piece(parent: Node3D, mesh: Mesh, pos: Vector3, finish: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.material_override = finish
	parent.add_child(m)
	return m


func block(parent: Node3D, p: Vector3, size: Vector3, hue: Color, kind := "wood", bevel := .008) -> MeshInstance3D:
	var key := [size,bevel]
	if not _shapes.has(key):
		var arrays := _beam.duplicate()
		var verts: PackedVector3Array = _beam[Mesh.ARRAY_VERTEX].duplicate()
		var normals: PackedVector3Array = _beam[Mesh.ARRAY_NORMAL]
		var radius := minf(bevel,.24*size[size.min_axis_index()])
		for i in verts.size():
			verts[i] = verts[i].sign()*(size*.5-Vector3.ONE*radius)+radius*normals[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		_shapes[key] = mesh
	return piece(parent,_shapes[key],p,style(kind,hue,float(posmod(roundi(p.y*21.+p.z*35.),7))))


func oval(parent: Node3D, pos: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	if not _shapes.has("oval"):
		var ellipsoid := SphereMesh.new()
		ellipsoid.radius = 1.
		ellipsoid.height = 2.
		ellipsoid.radial_segments = 40
		ellipsoid.rings = 23
		_shapes["oval"] = ellipsoid
	var m := piece(parent,_shapes.oval,pos,mat)
	m.scale = radii
	return m


func plant(parent: Node3D, foot: Vector3, r: float, species: int, shape: int, out := Z) -> Node3D:
	var clay := preload("res://world/details/surface.gd").new()
	var grow := Flora.new(clay)
	grow.rng.seed = 24321+shape*31+species*11
	# Shoots spread along the local ledge (Z), with X pointing into the room.
	grow.pot(Vector3.ZERO,X,r,species,shape,true)
	var pot := piece(parent,clay.bake(),foot,foliage)
	pot.rotation.y = X.signed_angle_to(out,Y)
	return pot


func window(x: float, width: float, sill: float, height: float, drape: float, gather := .0) -> Node3D:
	var frame := Node3D.new()
	room.add_child(frame)
	frame.position = Vector3(x,sill,0)
	var h := width*.5
	var rail := Craft.new()
	for s in [-1.,1.]:
		block(frame,Vector3(s*(h-.052),height*.5,.014),Vector3(.115,height,.225),TEAL)
		block(frame,Vector3(s*(h-.11),height*.5,.075),Vector3(.03,height,.074),Color("5e8e86"))
		var sash := Node3D.new()
		frame.add_child(sash)
		sash.position = Vector3(s*(h-.1),0,-.055)
		sash.rotation.y = -s*1.13
		var wide := h-.106
		for u in [.038,wide-.038]:
			block(sash,Vector3(-s*u,height*.5,0),Vector3(.077,height,.075),TEAL)
		for v in [.055,height-.055,height*.69]:
			block(sash,Vector3(-s*wide*.5,v,0),Vector3(wide,.082,.068),TEAL)
		for v in [.3,height-.24]:
			rail.rod(Vector3(s*(h-.1),v,-.046),Vector3(s*(h-.1),v+.092,-.046),.026,BRASS,24,-1,true)
		var latch := Vector3(-s*(wide-.044),height*.43,.042)
		block(sash,latch,Vector3(.041,.18,.024),BRASS,"metal")
		block(sash,latch+Vector3(.025,.017,.032),Vector3(.106,.02,.057),BRASS,"metal")
	for v in [.033,height-.033]:
		block(frame,Vector3(0,v,0),Vector3(width,.079,.178),TEAL)
	block(frame,Vector3(0,-.045,.087),Vector3(width+.19,.093,.49),ECRU,"plaster",.014)
	block(frame,Vector3(0,-.115,.13),Vector3(width+.108,.057,.263),OAK)
	rail.rod(Vector3(-h-.16,height+.082,.194),Vector3(h+.16,height+.082,.194),.017,BRASS,24,-1,true)
	for sign_x in [-1.,1.]:
		var a := Vector3(sign_x*(h+.068),height+.082,.19)
		rail.rod(a-Z*.24,a,.017,BRASS,20,-1,true)
		rail.disk(a-Z*.181,Z,.046,.021,BRASS)
		oval(frame,a+X*sign_x*.105,Vector3(.036,.026,.026),style("metal",BRASS))
	var curtain := PlaneMesh.new()
	curtain.subdivide_depth = 90
	curtain.subdivide_width = 110
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shared/sheer.gdshader")
	fabric.set_shader_parameter("weave",preload("res://materials/cotton_jersey_diff_1k.jpg"))
	fabric.set_shader_parameter("drop",height+.055)
	fabric.set_shader_parameter("hand",drape)
	fabric.set_shader_parameter("gather",gather)
	var origin := Vector3(drape*(h-.014),height+.05,.19)
	for i in 9:
		rail.ring(origin-X*drape*.065*i+Y*.032,X,.028,.005,BRASS,TAU,0,20)
	piece(frame,rail.bake(),Vector3.ZERO,style("metal",Color.WHITE))
	var silk := piece(frame,curtain,origin,fabric)
	silk.extra_cull_margin = 3.
	silk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return frame


func swimmer(i: int, length_m: float) -> MeshInstance3D:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://cast/minnow.gdshader")
	skin.set_shader_parameter("ordinal",i)
	var fish := piece(room,preload("res://cast/minnow.res"),Vector3.ZERO,skin)
	fish.scale = Vector3.ONE*length_m*.01
	fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return fish
