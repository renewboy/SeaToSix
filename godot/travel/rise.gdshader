shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"

void fragment() {
	vec2 p = stage_uv(UV);
	vec3 street = progress < .455 ? departing(p) : alley(p);
	COLOR = vec4(linen_over(street,p),1.);
	COLOR.a *= dissolve_in;
}
