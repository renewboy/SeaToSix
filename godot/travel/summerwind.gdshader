shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"
uniform sampler2D veil : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 p=stage_uv(UV);
	vec4 cloth=texture(veil,UV);
	float shadow=texture(veil,UV+vec2(.0,-.046)).a;
	vec3 base=mix(departing(p),arriving(p),smoothstep(.457,.543,progress));
	base*=1.-.13*shadow;
	COLOR=vec4(base*(1.-cloth.a)+cloth.rgb,dissolve_in);
}
