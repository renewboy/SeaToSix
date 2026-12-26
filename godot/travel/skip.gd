extends RefCounted
## A direct directory jump has no shared physical doorway.
const SHADER := preload("res://travel/skip.gdshader")
const SECONDS := .76
var _from: Camera3D
var _to: Camera3D
var _a := 0.
var _b := 0.


func begin(a: Node,b: Node,_mat: ShaderMaterial) -> void:
	_from = a.scenery.lens if a.has_method("_frame") else a.lens
	_to = b.scenery.lens if b.has_method("_frame") else b.lens
	_a = _from.fov
	_b = _to.fov


func sample(_first: Node,_last: Node,_mat: ShaderMaterial,u: float) -> void:
	_from.fov = _a-2.*smoothstep(0.,.7,u)
	_to.fov = _b+2.*(1.-smoothstep(.3,1.,u))


func finish(_first: Node,_last: Node) -> void:
	_from.fov = _a
	_to.fov = _b
