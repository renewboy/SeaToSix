shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"
uniform bool outbound;
void fragment() {
	vec2 p=stage_uv(UV);
	float x=outbound ? progress : 1.-progress;
	float distance_to_pier=(x-.56)*22.;
	float wash=exp(-distance_to_pier*distance_to_pier);
	float white=exp(-pow(abs(p.x-.61)*4.,2.));
	float q=smoothstep(.54,.575,x);
	vec3 scene=mix(departing(p),arriving(p),outbound?q:1.-q);
	scene+=wash*(white*.072+.037)*vec3(1.,.82,.6);
	COLOR=vec4(scene,1.);
	COLOR.a *= dissolve_in;
}
