shader_type spatial;
render_mode unshaded,cull_front,fog_disabled,depth_draw_never;
#include "res://floors/supper/afterglow.gdshaderinc"
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform vec3 disk;
uniform float wash;
varying vec3 ray;
varying flat vec3 solar;
void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	ray = VERTEX-eye;
	solar = disk-eye;
}
void fragment() {
	ALBEDO = evening(ray,solar,clock,field);
	ALPHA = wash;
}
