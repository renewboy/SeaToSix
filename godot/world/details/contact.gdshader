shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

void fragment() {
	float d = length(UV*2.0 - 1.0);
	ALBEDO = vec3(0.16,0.113,0.12);
	ALPHA = (1.0 - smoothstep(0.21,1.0,d)) * 0.49;
}
