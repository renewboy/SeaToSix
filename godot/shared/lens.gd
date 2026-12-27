extends Camera3D
## angle describes the central 1600 x 900 composition. The display may show
## more world on either axis. Use the same projection for both input paths.
const BASE := Vector2(1600,900)
var frame := BASE
var inspection := 0.:
	set(value):
		if is_equal_approx(value,inspection):
			return
		inspection = value
		angle = angle
var angle := 48.:
	set(value):
		angle = value
		fov = rad_to_deg(2.*atan(tan(deg_to_rad(value*.5))*frame.y/BASE.y/(1.+inspection*.32)))


func fit(size: Vector2) -> void:
	frame = size
	angle = angle


func logical(point: Vector3) -> Vector2:
	var uv := unproject_position(point)/get_viewport().get_visible_rect().size
	return (uv-Vector2(.5,.5))*frame+BASE*.5


func pixel(point: Vector2) -> Vector2:
	return ((point-BASE*.5)/frame+Vector2(.5,.5))*get_viewport().get_visible_rect().size
