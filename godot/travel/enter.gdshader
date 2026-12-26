shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"


void fragment() {
	vec2 p = stage_uv(UV);
	vec3 scene = progress < .786 ? departing(p) : arriving(p);
	COLOR = vec4(scene,1.);
	COLOR.a *= dissolve_in;
}
