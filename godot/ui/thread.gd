extends Node2D

## A reusable cotton label. Render its glyph coverage at twice the fabric density;
## the linen shader stitches it on the same UVs as the hem and the little red fish.
const PEN := preload("res://ui/display.ttf")


func _draw() -> void:
	_center("二 楼", 95, 46, 236)
	_center("晾衣巷", 214, 100, 245)
	for side in [-1, 1]:
		var x: float = 236.0 + side*64.0
		draw_dashed_line(Vector2(x,69),Vector2(x+48*side,69),Color.WHITE,3.0,7.0)
		draw_circle(Vector2(x,69),3.2,Color.WHITE)


func _center(s: String, baseline: float, px: int, x: float) -> void:
	var w := PEN.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(PEN,Vector2(roundf(x-0.5*w),baseline),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
