extends RefCounted
## On the way down the sun reflects in the rooms that actually received water.
## The two overlapping views share one glint and one advancing waterline.
const Room := preload("res://shared/room.gd")
# A full answering knock has a fixed clock. The other visits follow the
# length of the hand-drawn route, with room for the whale's complete turn.
const SPAN := {5:3.98,4:3.40,3:4.92,2:4.52}
const EDGE := .56
const AT := .584
const EXIT := .761
const CROSS := 4.08
var stops: Array[Room] = []
var sequence: Array[int] = []
var duration := CROSS
var _times := PackedFloat32Array()
var _lengths := PackedFloat32Array()
var _paths: Array[Curve2D] = []
var _heat := PackedFloat32Array()
var _head := Vector2.ZERO
var _heading := Vector2.LEFT
var _clock := 0.
var _start := CROSS*AT
var _end := 0.
var _awake := {}
var _spent := {}
var _book: Dictionary
var _last := -1
var _suspended: Dictionary[SubViewport,int] = {}
var _dimmed := false


func _wake_curve(entry: Dictionary) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 6.
	var strokes: Array = entry.get("strokes",[])
	for n in range(strokes.size()-1,-1,-1):
		var stroke: Dictionary = strokes[n]
		var points: PackedVector2Array = stroke.points
		for j in range(points.size()-1,-1,-1):
			var p := points[j].clamp(Vector2(64,62),Vector2(1536,838))
			if curve.point_count==0 or curve.get_point_position(curve.point_count-1).distance_to(p)>8.:
				curve.add_point(p)
	return curve


func gather(rooms: Dictionary, story: Dictionary) -> void:
	_book = story
	for i in [5,4,3,2]:
		if rooms.has(i) and story.get("passages",{}).has(i) and rooms[i].actor.has_method("reprise"):
			stops.append(rooms[i])
			sequence.append(i)
			var entry: Dictionary = story.passages[i]
			var trace := _wake_curve(entry)
			_paths.append(trace)
			_heat.append(entry.get("crest",.42))
			_times.append(0. if _times.is_empty() else _times[-1]+_lengths[-1]-EDGE)
			var extra := .0 if i==4 else minf(2.2,trace.get_baked_length()/4600.)
			_lengths.append(SPAN[i]+extra)
	if not stops.is_empty():
		_end = _start+_times[-1]+_lengths[-1]
		duration = _end+CROSS*(1.-EXIT)


func _start_stop(i: int) -> void:
	var room := stops[i]
	room.wake_room(false,true)
	var actor: Node = room.actor
	if room.street:
		actor._restart(false)
		actor.course = _book.passages[2].course
		actor.reach = _book.passages[2].get("reach",.0)
		actor.clip_found = _book.passages[2].clip
		actor.rescued_red = _book.passages[2].get("rescued",false)
		actor.sail.arrivals = _book.passages[2].get("sail",0)
		actor.hud.hide()
	else:
		actor.enter_room(_book)
	actor.set_process(false)
	actor.reprise(0.)
	_awake[i] = true


func _end_stop(i: int) -> void:
	stops[i].sleep_room()
	stops[i].store_set()
	_awake.erase(i)
	_spent[i] = true


func _bind(mat: ShaderMaterial, i: int, slot: String) -> void:
	if i<0 or i>=stops.size():
		mat.set_shader_parameter(slot+"_kind",0)
		return
	var room := stops[i]
	mat.set_shader_parameter(slot+"_kind",2 if room.street else 1)
	if room.street:
		mat.set_shader_parameter(slot,room.actor.scenery.view.get_texture())
		mat.set_shader_parameter("linen",room.actor.laundry.get_texture())
	else:
		mat.set_shader_parameter(slot,room.view.get_texture())


func sample(mat: ShaderMaterial, fraction: float, bedroom: SubViewport) -> float:
	if stops.is_empty():
		return fraction
	var seconds := fraction*duration
	# Save the completed bedroom view once we are out beyond the sash.
	if not _dimmed and seconds>_start-.04:
		_suspend(bedroom)
		for child: SubViewport in bedroom.find_children("*","SubViewport",true,false):
			_suspend(child)
		_dimmed = true
	var t := seconds-_start
	var active := 0
	for i in stops.size():
		var local := t-_times[i]
		if local>=0.:
			active = i
		if local>=-.28 and not _awake.has(i) and not _spent.has(i):
			_start_stop(i)
		if local>_lengths[i] and _awake.has(i):
			_end_stop(i)
	if t<0.:
		return seconds/CROSS
	if seconds>=_end:
		mat.set_shader_parameter("reflection",false)
		return EXIT+(seconds-_end)/CROSS
	var i := active+int(t>_times[-1]+_lengths[-1]-EDGE)
	var entry := t-_times[i] if i<stops.size() else seconds-(_end-EDGE)
	var mix_in := smoothstep(0.,EDGE,entry)
	var u := lerpf(AT,EXIT,t/(_end-_start))
	if i!=_last:
		_bind(mat,i-1,"earlier")
		_bind(mat,i,"later")
		_last = i
	var glints: Array[Vector2] = []
	for j in [i-1,i]:
		var light := Vector2(944.,436.)
		if _awake.has(j):
			var local := clampf((t-_times[j])/_lengths[j],0.,1.)
			light = stops[j].actor.reprise(local)
			# Follow the same hand curves in reverse at the scale of this
			# camera. Rail beats and the mural tracing keep their exact sites.
			var curve := _paths[j]
			if curve.point_count>1 and sequence[j]!=4:
				var time := smoothstep(.04,.96,local)
				var trace := curve.sample_baked(time*curve.get_baked_length(),true)
				var weight := .48 if sequence[j]==2 else .29
				if sequence[j]==5 and local>.47:
					weight *= 1.-smoothstep(.47,.61,local)
				light = light.lerp(trace,weight*sin(PI*time))
			if stops[j].street:
				stops[j].actor.penumbra.hide()
			light = light.clamp(Vector2(112,111),Vector2(1488,789))
		glints.append(light)
	var tip := glints[0].lerp(glints[1],mix_in)
	var dt := maxf(0.,t-_clock)
	if _head!=Vector2.ZERO and tip.distance_to(_head)>.16:
		_heading = _heading.slerp(_head.direction_to(tip),1.-exp(-dt*13.))
	_head = tip
	_clock = t
	var strength := lerpf(_heat[maxi(i-1,0)],_heat[mini(i,_heat.size()-1)],mix_in)
	var bond: float = _book.passages.get(6,{}).get("trust",.16)
	mat.set_shader_parameter("wake",Vector4(_heading.x,_heading.y,strength,bond))
	mat.set_shader_parameter("reflection",true)
	mat.set_shader_parameter("across",mix_in)
	mat.set_shader_parameter("centres",Vector4(glints[0].x,glints[0].y,glints[1].x,glints[1].y))
	mat.set_shader_parameter("swell_time",t)
	return u


func _suspend(view: SubViewport) -> void:
	if view.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		_suspended[view] = view.render_target_update_mode
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func finish() -> void:
	for i in _awake.keys():
		_end_stop(i)
	for view in _suspended:
		view.render_target_update_mode = _suspended[view]
	_suspended.clear()
