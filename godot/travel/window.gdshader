shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D room : source_color, filter_linear, repeat_disable;
uniform vec2 center;
uniform vec2 aspect;
uniform float daylight;

void fragment() {
	vec2 q = .5 + (SCREEN_UV - center) * aspect;
	vec3 kitchen = texture(room, q).rgb;
	ALBEDO = kitchen * mix(vec3(.51,.49,.53), vec3(1.), daylight);
}
