extends Node2D
## A single current and the same three swimmers travel with the director.
const Current := preload("res://shared/current.gd")
const FISH := preload("res://cast/minnow.res")
const SKIN := preload("res://cast/minnow.gdshader")
var offset_frame := Vector2.ZERO
var tide := Current.new()
var floor_no := 0
var _held := false
var _free := false
var _origin := Vector2.ZERO
var _cursor := Vector2(-500,-500)
var _tip := Vector2.ZERO
var _age := 0.
var _look := Vector2.ZERO
var _observing := false
var _zoom := 0.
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
	_fish.clear()
	_cursor = Vector2(-500,-500)
	if index==0:
		tide = Current.new()
		actor.tide_state = null
		return
	tide.moor()
	actor.tide_state = tide
	if index==7:
		return
	var previous: Dictionary = story.get("passages",{}).get(index-1,{})
	# Replaying a floor replaces that floor's bond and route.
	var bond := .16
	for i in range(1,index):
		var saved: Dictionary = story.get("passages",{}).get(i,{})
		bond = saved.get("trust",bond)
	tide.trust = bond
	tide.energy = previous.get("crest",.42)
	tide.direction = previous.get("direction",Vector2.RIGHT)
	if index==2:
		actor.incoming = tide.energy
		return
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if part.mesh!=FISH or part.get_viewport()!=actor.get_viewport():
			continue
		var dye := part.material_override as ShaderMaterial
		if dye and dye.shader==SKIN and dye.get_shader_parameter("ordinal")==2:
			_fish.append(part)


func remember(actor: Node, story: Dictionary) -> void:
	if not story.has("passages"):
		story.passages = {}
	if floor_no==3 and story.get("supper",{}).get("red",false):
		tide.trust = minf(1.,tide.trust+.2)
	if floor_no==2 and actor.rescued_red:
		tide.trust = minf(1.,tide.trust+.16)
	var entry := {"crest":tide.energy,"direction":tide.direction,"path":tide.route.duplicate(),
			"strokes":tide.strokes.duplicate(true),"trust":tide.trust}
	if floor_no==2:
		entry["rescued"] = actor.rescued_red
		entry["sail"] = actor.sail.arrivals
		entry["course"] = actor.course
		entry["reach"] = actor.reach
		entry["clip"] = actor.clip_found
	story.passages[floor_no] = entry


func begin(actor: Node) -> void:
	actor.wave_result = 0
	actor.wave_edge = Vector2.ZERO
	actor.wave_kind = &""


func _edge(actor: Node, hand: Vector2) -> Vector2:
	return hand if actor.wave_edge==Vector2.ZERO else actor.wave_edge


func catch_at(actor: Node, p: Vector2) -> void:
	if not floor_no in range(1,7):
		return
	_held = actor.carrying_water()
	_free = not _held and floor_no!=2 and actor.marker!=Vector2.ZERO and actor.wave_kind==&""
	if floor_no==5 and (actor.grab>=0. or actor.tokens.close>=0):
		_free = false
	if floor_no==1 and (actor.street.rolling or actor.street.petting):
		_free = false
	_origin = p
	_cursor = p
	_observing = true
	_age = 0.
	if not _held:
		return
	_tip = _edge(actor,p)
	tide.catch_edge(_tip,p)
	actor.sound.point(_tip)


func follow(actor: Node, p: Vector2) -> void:
	_cursor = p
	if _held:
		var at := _edge(actor,p)
		tide.pull(at,p)
		actor.sound.point(at)


func send(actor: Node, p: Vector2) -> void:
	_free = false
	_observing = false
	if _held:
		follow(actor,p)
		_held = false
		_tip = tide.position
		if actor.wave_result==0:
			tide.cancel()
		else:
			tide.release(actor.wave_result>0,actor.wave_kind)
			actor.sound.transfer(actor.wave_kind,actor.wave_result,tide.energy,_tip)


func cancel() -> void:
	_free = false
	_held = false
	_observing = false
	_zoom = 0.
	_cursor = Vector2(-500,-500)
	_look = Vector2.ZERO
	tide.cancel()
	hide()
	for part in _fish:
		if is_instance_valid(part):
			part.material_override.set_shader_parameter("curiosity",Vector2.ZERO)


func _red(actor: Node, guide: Vector2) -> Vector2:
	if floor_no==2:
		return actor.late_fish if not actor.looking else Vector2.ZERO
	if floor_no==6:
		if actor.phase not in [actor.MEMORY,actor.FOLD]:
			return Vector2.ZERO
		return actor.at(actor.room.position+actor.cloth_at(actor.red_at))
	var result := Vector2.ZERO
	for part in _fish:
		if not part.is_visible_in_tree() or actor.lens.is_position_behind(part.global_position):
			continue
		var center := part.global_transform*Vector3(-44,0,0)
		var p: Vector2 = actor.at(center)
		var lead := _cursor if _held else guide
		var delta := lead-p
		var how := (1.-smoothstep(22.,394.,delta.length())) if _held else .74
		var steer := Vector2(delta.x,-delta.y).normalized()*how if lead!=Vector2.ZERO else Vector2.ZERO
		part.material_override.set_shader_parameter("curiosity",steer)
		if result==Vector2.ZERO or p.distance_to(_cursor)<result.distance_to(_cursor):
			result = p
	return result


func flow(actor: Node, idle: float, dt: float) -> void:
	if not floor_no in range(1,7):
		return
	_age += dt
	if floor_no!=2:
		var inspect := smoothstep(.29,1.24,_age) if _free else .0
		var aim := (_cursor-_origin).limit_length(445.) if _free else Vector2.ZERO
		var ease := 1.-exp(-dt*9.)
		_zoom = lerpf(_zoom,inspect,ease)
		_look = _look.lerp(aim-(_origin-Vector2(800,450))*.63*inspect,ease)
		var scale := .00016 if floor_no==3 else .00065
		actor.lens.h_offset = -_look.x*scale
		actor.lens.v_offset = _look.y*scale
		actor.lens.inspection = _zoom
	var guide: Vector2 = actor.hud.guide if floor_no==2 else actor.marker
	var red := _red(actor,guide)
	if _held:
		follow(actor,_cursor)
	var hand := _cursor if _observing else Vector2(-500,-500)
	if tide.advance(dt,idle,hand,red,guide) and floor_no not in [4,6]:
		actor.sound.point(red)
		actor.sound.ripple(1.43)
		if floor_no==2:
			actor.sound.cue(&"familiar")
	_tip = _tip.lerp(tide.position,1.-exp(-dt*26.))
	position = _tip+offset_frame
	visible = tide.mode!=Current.REST and _origin.distance_to(_tip)>7.
	if visible:
		var u := 0. if _held else 1.-tide.crest
		_paint.set_shader_parameter("current",Vector4(tide.direction.x,tide.direction.y,tide.energy,u))
		_paint.set_shader_parameter("energy",Vector2(_age,tide.crest))
