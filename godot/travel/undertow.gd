extends RefCounted
## On the way down the sun reflects in the rooms that actually received water.
## The two overlapping views share one glint and one advancing waterline.
const Room := preload("res://shared/room.gd")
const STEP := 2.6
const EDGE := .56
const AT := .584
const EXIT := .761
const CROSS := 4.08
var stops: Array[Room] = []
var sequence: Array[int] = []
var duration := CROSS
var _start := CROSS*AT
var _end := 0.
var _awake := {}
var _spent := {}
var _book: Dictionary
var _last := -1
var _suspended: Dictionary[SubViewport,int] = {}
var _dimmed := false


func gather(rooms: Dictionary, story: Dictionary) -> void:
	_book = story
	for i in [5,4,3,2]:
		if rooms.has(i) and story.get("passages",{}).has(i) and rooms[i].actor.has_method("reprise"):
			stops.append(rooms[i])
			sequence.append(i)
	if not stops.is_empty():
		_end = _start+(STEP-EDGE)*stops.size()+EDGE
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
	var interval := STEP-EDGE
	for i in stops.size():
		var local := t-i*interval
		if local>=-.28 and not _awake.has(i) and not _spent.has(i):
			_start_stop(i)
		if local>STEP and _awake.has(i):
			_end_stop(i)
	if t<0.:
		return seconds/CROSS
	if seconds>=_end:
		mat.set_shader_parameter("reflection",false)
		return EXIT+(seconds-_end)/CROSS
	var i := mini(stops.size(),floori(t/interval))
	var entry := t-i*interval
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
			var local := clampf((t-j*interval)/STEP,0.,1.)
			light = stops[j].actor.reprise(local)
			var path: PackedVector2Array = _book.passages[sequence[j]].get("path",PackedVector2Array())
			# The moving glint bends back along the headings taken upstairs.
			if not path.is_empty():
				var span := (1.-local)*path.size()
				var step := mini(floori(span),path.size()-1)
				var cast := path[step]
				light -= Vector2.from_angle(cast.x)*(31.*cast.y*sin(PI*fposmod(span,1.)))
			if stops[j].street:
				stops[j].actor.penumbra.hide()
			light = light.clamp(Vector2(112,111),Vector2(1488,789))
		glints.append(light)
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
