shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://ui/title/motion.gdshaderinc"
uniform sampler2D letters : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ornaments : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float time_s;
uniform float arrival;
uniform vec3 aim;
varying vec3 direction;
varying vec3 original;
varying float letter;

void vertex() {
	vec3 n = NORMAL;
	letter = UV2.x;
	original = VERTEX;
	VERTEX = pose_mark(VERTEX,n,letter,time_s,aim,arrival)*.001;
	direction = n;
}

void fragment() {
	vec4 base = texture(letters,UV);
	vec4 top = texture(ornaments,UV);
	ALBEDO = enamel(letter>9. ? top : base,direction,original,letter,time_s);
}
