// All positions and em sizes use the game's 1600 x 900 camera plane.
// The extra canvas on a wide or tall display continues the material.
uniform float time_s; // directed movement and lettering
uniform float air_s; // wind and water continue at real time
uniform float coverage;
uniform vec2 margin;
uniform sampler2D surface : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D type_strip : filter_linear, repeat_disable;

vec2 page(vec2 uv) {
	return (uv - 0.5) * (vec2(1600.0, 900.0) + margin * 2.0) + vec2(800.0, 450.0);
}

vec2 turn(vec2 p, float a) {
	float c = cos(a), s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float speck(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 h = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(speck(i), speck(i + vec2(1, 0)), h.x),
		mix(speck(i + vec2(0, 1)), speck(i + 1.0), h.x), h.y);
}

// Each 192px cell has a 176px em. Keep a blank rim to isolate neighbours.
float glyph(vec2 q, int i, float em) {
	vec2 uv = q * (176.0 / (192.0 * em)) + 0.5;
	if (any(greaterThan(abs(uv - 0.5), vec2(0.492)))) return 0.0;
	uv.x = (uv.x + float(i)) * 0.1;
	return texture(type_strip, uv).a;
}

vec4 print_page(vec3 col, vec2 p) {
	float a = coverage;
	if (a < 1.0) {
		vec2 uv = (p + margin) / (vec2(1600.0, 900.0) + 2.0 * margin);
		float front = 0.60 * (1.0 - uv.y) + 0.27 * uv.x;
		front += 0.075 * sin(uv.x * 7.9 + uv.y * 2.1) + 0.10 * grain(p / 157.0);
		front += 0.028 * grain(p / 24.0);
		front = clamp(front, 0.0, 1.0);
		if (time_s > 0.0) front = 1.0 - front;
		a = smoothstep(0.0, 0.55, 1.55 * coverage - front);
	}
	return vec4(col + (speck(floor(p)) - 0.5) * 0.017, a);
}
