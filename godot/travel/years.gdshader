shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"

uniform vec2 aperture;

void fragment() {
	vec2 p=stage_uv(UV);
	vec3 c;
	if(progress<=.38 || any(lessThan(p,vec2(0.))) || any(greaterThan(p,vec2(1.)))){
		c=departing(p);
	} else if(progress>=.579){
		c=arriving(p);
	} else {
		vec2 q=(p-.5)/aperture;
		float rim=max(abs(q.x),abs(q.y));
		float glass=1.-smoothstep(.987,1.,rim);
		float beam=q.x-.51*q.y+1.91-3.82*smoothstep(.454,.577,progress);
		float reflection=exp(-10.*beam*beam)+.32*exp(-200.*pow(abs(beam-.52),2.));
		vec3 print_color=departing(p)*(1.-.23*smoothstep(.86,1.,rim));
		c=mix(arriving(p),print_color,glass*smoothstep(-.235,.245,beam));
		c+=glass*reflection*vec3(.25,.194,.113);
	}
	COLOR=vec4(c,1.);
	COLOR.a *= dissolve_in;
}
