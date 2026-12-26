shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"

void fragment() {
	vec2 p=stage_uv(UV);
	// Let both render targets settle on the identical camera pose before release.
	vec3 col=progress<.993 ? departing(p) : arriving(p);
	COLOR=vec4(col,1.);
	COLOR.a *= dissolve_in;
}
