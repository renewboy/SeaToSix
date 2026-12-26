shader_type spatial;
render_mode unshaded, cull_disabled;

varying float shade;

vec3 pleats(vec2 uv) {
	float u = uv.x;
	float v = uv.y;
	float t = TIME * 1.32;
	float twist = sin(t - 1.61 * v + u * 3.6);
	float wave = 18.92 * u + 1.06 * twist * v;
	float crest = sin(wave) + 0.23 * sin(1.87 * wave);
	float hem = smoothstep(0.81, 1.0, v);
	float lift = v * v * (0.73 + 0.2 * sin(t) + 0.09 * sin(2.74 * t - 0.48));
	float x = 0.38 * lift + 0.04 * crest + 0.133 * hem - sin(v * 5.7) * 0.041;
	float y = -v * 1.18 + 0.23 * lift + (0.035 * crest + 0.082 * twist) * v;
	float z = -u * (0.37 + 0.14 * v) + 0.06 * twist * v - 0.11 * v;
	return vec3(x, y, z);
}

void vertex() {
	vec3 p = pleats(UV);
	vec3 du = pleats(UV + vec2(0.002,0.0)) - p;
	vec3 dv = pleats(UV + vec2(0.0,0.002)) - p;
	vec3 n = normalize(cross(dv,du));
	shade = abs(dot(n, normalize(vec3(0.8, 0.48, -0.4))));
	VERTEX = p;
}

void fragment() {
	float edge = smoothstep(0.956, 0.964, UV.y) - smoothstep(0.985, 0.998, UV.y);
	float light = 0.19 + 0.58 * shade + 0.23 * UV.y;
	ALBEDO = mix(vec3(0.56, 0.52, 0.55), vec3(1.0, 0.92, 0.79), light) - 0.065 * edge;
}
