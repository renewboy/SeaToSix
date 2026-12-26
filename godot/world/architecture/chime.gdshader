shader_type spatial;
render_mode unshaded, cull_disabled;

varying float sun;
void vertex() {
	float t = TIME;
	float swing = sin(t * 2.5) * 0.053 + sin(t * 1.63) * 0.046;
	float tassel = max(-VERTEX.y - 0.35, 0.0);
	float tube = max(-VERTEX.y - 0.17, 0.0);
	vec3 p = VERTEX;
	p.z += tube * (0.18 + 0.11 * sin(t * 5.3 + 4.0 * p.x));
	p.x += tube * 0.12 * sin(t * 3.2 + p.z * 8.0);
	p.z += tassel * (0.26 + 0.11 * sin(t * 7.0));
	p.yz = mat2(vec2(cos(swing), sin(swing)), vec2(-sin(swing), cos(swing))) * p.yz;
	VERTEX = p;
	sun = 0.5 + 0.5 * dot(NORMAL, normalize(vec3(0.7, 0.24, -0.49)));
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.86 + 0.36 * sun) + vec3(0.21, 0.17, 0.12) * pow(sun, 5.0);
}
