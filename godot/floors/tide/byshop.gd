extends Node3D
## Small optional gestures in front of the grocery. Fruit and water have
## separate grabs, so rolling the fruit cannot accidentally lift the gate.
const Pantry := preload("res://floors/tide/pantry.gd")
const LO := Vector3(-2.335,.087,1.293)
const HI := Vector3(-1.116,.087,1.225)
const STRIDE := HI-LO
const RADIUS := .088
var sparrows := preload("res://floors/tide/sparrows.gd").new()
var orange := MeshInstance3D.new()
var shadow := MeshInstance3D.new()
var rolling := false
var petting := false
var progress := 0.
var stop := 0.
var nuzzle := 0.
var reach := 0.
var _start := Vector2.ZERO
var _origin := 0.
var _speed := .0
var _purr := 10.
var _look := 10.
var _host: Node3D


func build(host: Node3D) -> void:
	_host = host
	add_child(sparrows)
	sparrows.build(host)
	var fruit := Pantry.new()
	fruit.fruit(Vector3.DOWN*.083,false,.0)
	orange.mesh = fruit.bake()
	var glaze := ShaderMaterial.new()
	glaze.shader = preload("res://floors/tide/pantry.gdshader")
	glaze.set_shader_parameter("citrus",true)
	orange.material_override = glaze
	add_child(orange)
	var base := PlaneMesh.new()
	base.size = Vector2(.26,.191)
	shadow.mesh = base
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://world/details/contact.gdshader")
	shadow.material_override = shade
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	reset()


func reset() -> void:
	sparrows.reset()
	petting = false
	rolling = false
	_purr = 10.
	_look = 10.
	progress = .0
	stop = .0
	_speed = .0
	pose(.0,.0)


func pet(p: Vector2) -> bool:
	var hit: Vector2 = _host.at(_host.creatures.kitten.head.global_position)
	if p.distance_to(hit)>105. and p.distance_to(hit+Vector2(-88,34))>68.:
		return false
	petting = true
	if _purr>.74:
		_host.sound.point(p)
		_host.sound.world(&"paws",_host.creatures.kitten.head.global_position)
	_purr = 0.
	_start = p
	return true


func chirrup() -> void:
	_purr = .18
	reach = .48
	_host.sound.world(&"paws",_host.creatures.kitten.head.global_position)


func roll_on() -> void:
	_host.sound.point(_host.at(orange.position))
	_host.sound.cue(&"fruit")
	stop = 1. if progress<.5 else 0.
	_speed = (stop-progress)*1.47
	_look = 0.


func press(p: Vector2) -> bool:
	if p.distance_to(_host.at(orange.position))<48.:
		rolling = true
		_origin = progress
		_start = p
		_speed = 0.
		_look = 0.
		return true
	if pet(p):
		return true
	return sparrows.touch(_host,p)


func drag(p: Vector2) -> void:
	if rolling:
		var span: Vector2 = _host.at(HI)-_host.at(LO)
		var shift := (p-_start).dot(span)/maxf(span.length_squared(),1.)
		progress = clampf(_origin+shift,.0,1.)
		if absf(shift)>.034 and _speed==.0:
			_host.sound.point(p)
			_host.sound.cue(&"fruit")
			_speed = .01
	elif petting:
		reach = clampf((p.x-_start.x)/105.,-1.,1.)


func release(p: Vector2) -> void:
	if rolling:
		drag(p)
		rolling = false
		if _speed==.0:
			roll_on()
		else:
			stop = clampf(progress+.26*(progress-_origin),.0,1.)
			_speed = stop-progress
		_look = 0.
	if petting:
		petting = false
		_purr = .36


func cancel() -> void:
	petting = false
	if rolling:
		stop = _origin
		rolling = false
		_speed = .0


func pose(t: float, dt: float) -> void:
	sparrows.pose(t,dt)
	if not rolling:
		_look += dt
		# Damp the roll as it settles into the paving seam.
		_speed += (13.*(stop-progress)-6.81*_speed)*dt
		progress = clampf(progress+_speed*dt,.0,1.)
	var pos := LO+STRIDE*progress
	orange.position = pos
	orange.basis = Basis(Vector3.FORWARD,progress*STRIDE.length()/RADIUS)*Basis(Vector3.RIGHT,1.25)
	shadow.position = Vector3(pos.x,.017,pos.z)
	if not petting:
		_purr += dt
		reach = move_toward(reach,0.,dt*3.)
	nuzzle = move_toward(nuzzle,1.-smoothstep(.51,1.6,_purr),dt*5.7)
	var kitten = _host.creatures.kitten
	kitten.petted = nuzzle
	kitten.stroke = reach
	kitten.follow_fruit = (1.-smoothstep(.94,1.73,_look))*(progress-.54)
