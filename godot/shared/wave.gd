extends Node2D
## One moving crest follows the held edge. Only an accepted grab makes water.
const FISH := preload("res://cast/minnow.res")
const SKIN := preload("res://cast/minnow.gdshader")
var offset_frame := Vector2.ZERO
var floor_no := 0
var _held := false
var _free := false
var _origin := Vector2.ZERO
var _cursor := Vector2.ZERO
var _tip := Vector2.ZERO
var _across := Vector2.RIGHT
var _age := 0.
var _force := 0.
var _travel := 0.
var _wake := 0.
var _momentum := .45
var _peak := 0.
var _look := Vector2.ZERO
var _active := false
var _paint := ShaderMaterial.new()
var _fish: Array[MeshInstance3D] = []
var _splash := ColorRect.new()


func _ready() -> void:
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash.size = Vector2(236,236)
	_splash.position = -_splash.size*.5
	_paint.shader = preload("res://shared/finger.gdshader")
	_splash.material = _paint
	add_child(_splash)
	hide()


func land(index: int, actor: Node, story: Dictionary) -> void:
	cancel()
	floor_no = index
	_peak = 0.
	_fish.clear()
	if not index in range(1,7):
		return
	var previous: Dictionary = story.get("passages",{}).get(index-1,{})
	_momentum = previous.get("crest",.45)
	if index==2:
		actor.incoming = _momentum
		return
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if part.mesh!=FISH:
			continue
		var dye := part.material_override as ShaderMaterial
		if dye and dye.shader==SKIN and dye.get_shader_parameter("ordinal")==2:
			_fish.append(part)


func remember(actor: Node, story: Dictionary) -> void:
	if not story.has("passages"):
		story.passages = {}
	var entry := {"crest":maxf(.2,_peak)}
	if floor_no==2:
		entry["course"] = actor.course
		entry["clip"] = actor.clip_found
	story.passages[floor_no] = entry


func catch_at(actor: Node, p: Vector2) -> void:
	if not floor_no in range(1,7):
		return
	var hit: bool = actor.carrying_water()
	_free = not hit and floor_no in [1,3,4,5] and actor.marker!=Vector2.ZERO
	if floor_no==5 and actor.grab>=0.:
		_free = false
	if floor_no==1 and (actor.street.rolling or actor.street.petting):
		_free = false
	_origin = p
	_cursor = p
	_tip = p
	_held = hit
	_active = hit
	_force = 0.
	_wake = 0.
	_travel = 0.
	_age = 0.


func follow(p: Vector2) -> void:
	_cursor = p
	if not _held:
		return
	var v := _cursor-_origin
	if v.length()>4.:
		_across = v.normalized()
	_travel = v.length()
	_force = smoothstep(3.,286.,_travel)


func send(p: Vector2) -> void:
	_free = false
	if _held:
		follow(p)
		_held = false
		_tip = p
		_peak = maxf(_peak,_force)
		_wake = .48 if _travel>11. else 0.


func cancel() -> void:
	_free = false
	_held = false
	_look = Vector2.ZERO
	_active = false
	_wake = 0.
	hide()
	for part in _fish:
		if is_instance_valid(part):
			part.material_override.set_shader_parameter("curiosity",Vector2.ZERO)


func flow(actor: Node, idle: float, dt: float) -> void:
	if not floor_no in range(1,7):
		return
	_age += dt
	if floor_no in [1,3,4,5]:
		var aim := (_cursor-_origin).limit_length(330.) if _free else Vector2.ZERO
		_look = _look.lerp(aim,1.-exp(-dt*9.))
		actor.lens.h_offset = -_look.x*.00017
		actor.lens.v_offset = _look.y*.00015
	if not _fish.is_empty():
		# Keep the body inside the physical route. Only the head, fins and
		# bent tail of the late swimmer turn to investigate the next contact.
		var lead: Vector2 = _cursor if _held else actor.marker
		for part in _fish:
			if not part.is_visible_in_tree():
				continue
			var delta: Vector2 = lead-actor.at(part.global_position)
			var how := (1.-smoothstep(22.,394.,delta.length())) if _held else smoothstep(1.8,3.7,idle)
			var steer := Vector2(delta.x,-delta.y).normalized()*how if lead!=Vector2.ZERO else Vector2.ZERO
			part.material_override.set_shader_parameter("curiosity",steer)
	if not _active:
		hide()
		return
	if _held:
		_tip = _tip.lerp(_cursor,1.-exp(-dt*26.))
	else:
		_wake = maxf(0.,_wake-dt)
		_tip += _across*_force*dt*76.
		_active = _wake>0.
	position = _tip+offset_frame
	visible = _active and _travel>7.
	_paint.set_shader_parameter("current",Vector4(_across.x,_across.y,_force,.0 if _held else 1.-_wake/.48))
	_paint.set_shader_parameter("energy",Vector2(_age,_momentum))
