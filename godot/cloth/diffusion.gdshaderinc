// Sample in stage pixels. All taps carry premultiplied coverage so the pale
// halo along the back and the dark flukes blur at the same rate.
uniform sampler2D whale : source_color, hint_default_transparent, filter_linear, repeat_disable;
uniform vec4 whale_bounds;
uniform float presence;

vec4 diffuse_whale(vec2 uv, float radius) {
	vec2 px = vec2(radius)/whale_bounds.zw;
	vec4 sum = texture(whale,uv)*.112;
	// Two offset rings break up the straight lines of the hem.
	for (int i=0;i<6;i++) {
		float a = float(i)*1.04719755+.17;
		vec2 ray = vec2(cos(a),sin(a));
		vec2 other = vec2(.866025*ray.x-.5*ray.y,.5*ray.x+.866025*ray.y);
		sum += texture(whale,uv+px*ray*.48)*.094;
		sum += texture(whale,uv+px*other)*.054;
	}
	return sum;
}
