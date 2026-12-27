shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://ui/quilt/desk.gdshaderinc"
uniform sampler2D finish : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D window_light : repeat_disable,filter_linear_mipmap;
uniform vec2 extent;
uniform float clock;
varying vec2 table;
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	table=vec2(world.x,-world.y)*1000./extent+.5;
}
void fragment(){
	vec4 dye=texture(finish,UV,-.55);
	float sun=daylight_mask(window_light,table,clock);
	if(dye.a<.34) discard;
	vec3 light=mix(vec3(.73,.84,.91),vec3(1.025,1.,.968),sun);
	ALBEDO=dye.rgb*light;
}
