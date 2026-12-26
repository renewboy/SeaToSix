shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float clock;
uniform float wind;
varying vec3 view_normal;

mat2 bend(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	float span = abs(VERTEX.z);
	float side = sign(VERTEX.z);
	float phase = INSTANCE_CUSTOM.x;
	float wingbeat = clock * INSTANCE_CUSTOM.y + phase;
	float active = .16 + .84 * smoothstep(.2,.74,cos(clock * 1.51 + phase));
	float flutter = active * (.68 + wind*.15);
	if (span > .078 && VERTEX.x > -.28) {
		vec2 wing = vec2(span,VERTEX.y);
		vec2 normal = vec2(NORMAL.z*side,NORMAL.y);
		float inner = .03 + flutter * sin(wingbeat);
		float outer = flutter * .63 * sin(wingbeat - 2.);
		if (span > .39) {
			wing = vec2(.39,.151) + bend(outer) * (wing - vec2(.39,.151));
			normal = bend(outer) * normal;
		}
		wing = vec2(.064,.047) + bend(inner) * (wing - vec2(.064,.047));
		normal = bend(inner) * normal;
		VERTEX.yz = vec2(wing.y, side * wing.x);
		NORMAL.yz = vec2(normal.y,side * normal.x);
	}
	VERTEX.y += flutter * .028 * sin(wingbeat - 2.28);
	view_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	float turn = abs(dot(normalize(view_normal),normalize(vec3(.77,.61,-.3))));
	vec3 ivory = mix(vec3(.77,.836,.937),vec3(1.1,1.065,.98),smoothstep(.21,.83,turn));
	vec3 col = ivory * COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
}
