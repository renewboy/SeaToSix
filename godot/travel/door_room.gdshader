shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D room : source_color,filter_linear,repeat_disable;
uniform float progress;
varying float height;

void vertex() {
	height=VERTEX.y;
}

void fragment() {
	if (height>.665) discard;
	vec3 color=texture(room,SCREEN_UV).rgb;
	float warmth=1.-smoothstep(.41,.652,progress);
	ALBEDO=mix(color,color*vec3(.94,.83,.68)+vec3(.16,.114,.067),warmth);
	ALPHA=smoothstep(.33,.51,progress);
}
