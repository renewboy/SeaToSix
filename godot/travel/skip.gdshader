shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"
void fragment(){
	vec2 p=stage_uv(UV);
	float wash=smoothstep(.08,.92,progress);
	float k=.28*wash*(1.-wash);
	COLOR=vec4(mix(departing(p),arriving(p),wash)+k*vec3(1.,.81,.54),1.);
	COLOR.a *= dissolve_in;
}
