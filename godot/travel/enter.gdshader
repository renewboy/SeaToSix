shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"
uniform float crop = 1.;

void fragment() {
	vec2 p = stage_uv(UV);
	vec2 q = .5 + (p-.5)/crop;
	vec3 scene = progress < .786 ? departing(p) : arriving(q);
	if (progress > .56 && any(greaterThan(abs(q-.5),vec2(.5)))) {
		scene = tide_margin(UV);
	}
	COLOR = vec4(scene,1.);
	COLOR.a *= dissolve_in;
}
