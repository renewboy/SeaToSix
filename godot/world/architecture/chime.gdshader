shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying float sun;
uniform vec2 toss;
varying vec3 rest;
void vertex() {
	rest = VERTEX;
	float t = TIME;
	float swing = sin(t * 2.5) * 0.053 + sin(t * 1.63) * 0.046;
	float tassel = max(-VERTEX.y - 0.35, 0.0);
	float tube = max(-VERTEX.y - 0.17, 0.0);
	vec3 p = VERTEX;
	p.z += tube * (0.18 + 0.11 * sin(t * 5.3 + 4.0 * p.x));
	p.x += tube * 0.12 * sin(t * 3.2 + p.z * 8.0);
	p.z += tassel * (0.26 + 0.11 * sin(t * 7.0));
	p.yz = mat2(vec2(cos(swing), sin(swing)), vec2(-sin(swing), cos(swing))) * p.yz;
	float swing_x = toss.y*(.48*sin(toss.x*9.)+.28*sin(toss.x*5.3));
	p.x += toss.y*tube*.31*sin(24.*toss.x+42.*p.x);
	p.xy = mat2(vec2(cos(swing_x),sin(swing_x)),vec2(-sin(swing_x),cos(swing_x))) * p.xy;
	VERTEX = p;
	sun = 0.5 + 0.5 * dot(NORMAL, normalize(vec3(0.7, 0.24, -0.49)));
}

void fragment() {
	float wood = texture(timber,vec2(rest.x+rest.z,rest.y*.45)*3.71).r;
	ALBEDO = COLOR.rgb * (.67 + .43*sun + wood*.56) + vec3(.22,.17,.12)*pow(sun,5.);
}
